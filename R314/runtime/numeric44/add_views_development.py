#!/usr/bin/env python3
"""Development-only generator of two auditable R44 view-ledger entrypoints.

Copies the already verified R42 view validator and traversal, uses R44 native
workers on dense 2D views, and adds overlap/pointer checks for both paths.
Generated text is frozen into kru_numeric44_parallel.S, *not* run at build time.
"""
from pathlib import Path
import re
src=Path('runtime/numeric42/kru_numeric42.S').read_text()
start=src.index('.global kru_f64_add_broadcast2')
end=src.index('.size kru_f64_add_broadcast2,.-kru_f64_add_broadcast2')+len('.size kru_f64_add_broadcast2,.-kru_f64_add_broadcast2')
template=src[start:end]
# Global helper has local label targets but no conflicting global symbols.
for opname,inst in [('add','addsd'),('mul','mulsd')]:
    code=template.replace('kru_f64_add_broadcast2',f'kru_f64_{opname}_broadcast2_mt')
    code=code.replace('.Lbr_',f'.Lr44v{opname}_')
    if opname=='mul':code=code.replace('addsd','mulsd')
    code=code.replace(' call kru_f64_add\n',f' mov r8,[rsp] /* worker limit, 0 = automatic */\n call kru_f64_{opname}_mt\n test eax,eax\n jnz .Lr44v{opname}_badbounds\n')
    code=code.replace(' push r15\n mov r12,rdi',' push r15\n sub rsp,16\n mov [rsp],rcx /* preserve requested thread count */\n mov r12,rdi')
    code=code.replace(' pop r15\n pop r14\n pop r13\n pop r12\n pop rbx',' add rsp,16\n pop r15\n pop r14\n pop r13\n pop r12\n pop rbx')
    # Parent call has five pushes +16 bytes, preserving SysV stack alignment.
    inject=f''' /* R44: validate pointer extents and output-vs-input overlap,
  * before doing even a single element store. Input views are read-only. */
 mov rdi,r12
 mov rsi,r13
 call .Lr44_check_view_overlap
 test eax,eax
 jnz .Lr44v{opname}_badbounds
 mov rdi,r12
 mov rsi,r14
 call .Lr44_check_view_overlap
 test eax,eax
 jnz .Lr44v{opname}_badbounds
'''
    key=' /* A singleton broadcasting in-place would feed back into later elements. */'
    assert key in code
    code=code.replace(key,inject+key)
    code=code.replace(f'.size kru_f64_{opname}_broadcast2_mt,.-kru_f64_{opname}_broadcast2_mt',
                      f'.size kru_f64_{opname}_broadcast2_mt,.-kru_f64_{opname}_broadcast2_mt')
    if opname=='add':out=code
    else:out+='\n'+code
helper='''
/* int check_view_overlap(KruF64View2 *dst, KruF64View2 *input).
 * Descriptors have already passed R42 shape/stride/capacity checks.
 * Conservative interval validation: a sparse view may be rejected if its
 * covering address interval overlaps output even when logical elements do not.
 * The pointer/offset arithmetic is checked against 64-bit wraparound.
 */
.Lr44_check_view_overlap:
 mov r8,[rdi]                   /* dst pointer */
 mov r9,[rdi+16]                /* dst rows */
 imul r9,[rdi+24]               /* validated rows*cols */
 shl r9,3
 mov r10,r8                    /* dst end exclusive */
 add r10,r9
 jc .Lr44_overlap_bad
 mov r11,[rsi]                  /* input start */
 mov rax,[rsi+16]
 dec rax
 mul qword ptr [rsi+32]
 test rdx,rdx
 jnz .Lr44_overlap_bad
 mov rcx,rax
 mov rax,[rsi+24]
 dec rax
 mul qword ptr [rsi+40]
 test rdx,rdx
 jnz .Lr44_overlap_bad
 add rcx,rax
 jc .Lr44_overlap_bad
 inc rcx
 jz .Lr44_overlap_bad
 mov rax,0x1fffffffffffffff
 cmp rcx,rax
 ja .Lr44_overlap_bad
 shl rcx,3
 mov rax,r11
 add rax,rcx
 jc .Lr44_overlap_bad
 /* Exact in-place output allowed ONLY for identically dense layouts. */
 cmp r8,r11
 je .Lr44_overlap_exact
 cmp r8,rax
 jae .Lr44_overlap_ok
 cmp r11,r10
 jb .Lr44_overlap_bad
 jmp .Lr44_overlap_ok
.Lr44_overlap_exact:
 mov rcx,[rsi+16]
 cmp rcx,[rdi+16]
 jne .Lr44_overlap_bad
 mov rcx,[rsi+24]
 cmp rcx,[rdi+24]
 jne .Lr44_overlap_bad
 cmp qword ptr [rsi+40],1
 jne .Lr44_overlap_bad
 cmp rcx,[rsi+32]
 jne .Lr44_overlap_bad
.Lr44_overlap_ok:
 xor eax,eax
 ret
.Lr44_overlap_bad:
 mov eax,-1
 ret
'''
p=Path('runtime/numeric44/kru_numeric44_parallel.S')
s=p.read_text()
assert 'R44_NUMERIC_VIEW_BEGIN' not in s
needle='.section .note.GNU-stack,"",@progbits'
assert needle in s
s=s.replace(needle,'/* R44_NUMERIC_VIEW_BEGIN: generated and frozen developer ledger */\n'+out+'\n'+helper+'\n/* R44_NUMERIC_VIEW_END */\n'+needle)
p.write_text(s)
print('R44 view ledgers generated')
