/* R199: rigorously conservative extra-register eligibility.
 * The generated x86-64 scalar integer instructions touch RAX/RCX/RDX;
 * R10/R11 are never touched by them. CALL and every potentially
 * syscall-producing, buffer, floating or evolving effectful opcode exclude
 * the additional caller-saved bank. Functions with calls cannot hold live
 * values in a caller-clobbered register without explicit spill/reload.
 * Unknown future opcodes fail eligibility, never guessed safe.
 */
.section .text
r199_analyze_leaf:
    mov dword ptr [rip+r199_leaf_safe],1
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L199_scan:
    cmp r8d,r9d
    jae .L199_end
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+r8],0
    jne .L199_next
    mov eax,r8d
    call rec_address
    movzx edx,byte ptr [rax]
    cmp edx,1
    je .L199_next
    cmp edx,2
    jb .L199_disallow
    cmp edx,4
    jbe .L199_next
    cmp edx,5                  /* interprocedural call */
    je .L199_disallow
    cmp edx,12                 /* ret, brz, jmp, eq, align, copy, less */
    jbe .L199_next
    cmp edx,14
    jb .L199_disallow
    cmp edx,37
    jbe .L199_next
    cmp edx,39
    jb .L199_disallow        /* opcode 38 is putc syscall */
    cmp edx,41
    jbe .L199_next
    cmp edx,48
    jb .L199_disallow
    cmp edx,51                 /* pure integer rotates */
    jbe .L199_next
.L199_disallow:
    mov dword ptr [rip+r199_leaf_safe],0
    ret
.L199_next:
    inc r8d
    jmp .L199_scan
.L199_end:
    ret

/* O(values + instruction records) stable interval ordering for R194.
 * Bucket zero holds entry parameters; bucket N holds values whose final
 * first mention is instruction N-1. Closure across backward edges can
 * move first-mentions backwards, making naive virtual-ID-order coloring
 * significantly less effective. The sort changes allocation order only;
 * all interval conflicts remain checked by the original allocator.
 * CF=1 on unexpected interval metadata -> unique-slot fallback. */
r199_order_slots:
    lea rsi,[rip+first_rec]
    mov edx,[rsi+rbx*4]
    mov [rip+r199_fn_first],edx
    lea rsi,[rip+end_rec]
    mov ecx,[rsi+rbx*4]
    sub ecx,edx
    inc ecx                      /* include parameter bucket zero */
    lea rdi,[rip+r199_bucket]
    xor eax,eax
    rep stosd
    xor r8d,r8d
.L199_count:
    cmp r8d,[rip+slot_count]
    jae .L199_prefix_begin
    mov edi,r8d
    call r199_bucket_of
    jc .L199_invalid
    lea rsi,[rip+r199_bucket]
    inc dword ptr [rsi+rax*4]
    inc r8d
    jmp .L199_count
.L199_prefix_begin:
    xor r8d,r8d                 /* bucket index */
    xor edx,edx                 /* prefix sum */
    lea rsi,[rip+end_rec]
    mov ecx,[rsi+rbx*4]
    sub ecx,[rip+r199_fn_first]
    inc ecx
.L199_prefix:
    cmp r8d,ecx
    jae .L199_place_begin
    lea rsi,[rip+r199_bucket]
    mov eax,[rsi+r8*4]
    mov [rsi+r8*4],edx
    add edx,eax
    inc r8d
    jmp .L199_prefix
.L199_place_begin:
    xor r8d,r8d
.L199_place:
    cmp r8d,[rip+slot_count]
    jae .L199_success
    mov edi,r8d
    call r199_bucket_of
    jc .L199_invalid
    lea rsi,[rip+r199_bucket]
    mov edx,[rsi+rax*4]
    inc dword ptr [rsi+rax*4]
    cmp edx,[rip+slot_count]
    jae .L199_invalid
    lea rsi,[rip+r199_order]
    mov [rsi+rdx*4],r8d
    inc r8d
    jmp .L199_place
.L199_success:
    clc
    ret
.L199_invalid:
    stc
    ret
/* edi=dense interval ID; eax=local bucket (0 for function argument). */
r199_bucket_of:
    lea rsi,[rip+r194_first]
    mov eax,[rsi+rdi*4]
    test eax,eax
    jz .L199_bucket_good
    sub eax,[rip+r199_fn_first]
    jbe .L199_bucket_bad
    lea rsi,[rip+end_rec]
    mov edx,[rsi+rbx*4]
    sub edx,[rip+r199_fn_first]
    cmp eax,edx
    ja .L199_bucket_bad
.L199_bucket_good:
    clc
    ret
.L199_bucket_bad:
    stc
    ret
