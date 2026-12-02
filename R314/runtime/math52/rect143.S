/* R143: checked rectangular schoolbook product, SysV six-register public ABI.
 * RDI=a RSI=an RDX=b RCX=bn R8=out R9=out_capacity, uint64_t limbs.
 * Inputs may alias, full declared output capacity must be disjoint.
 * Either count zero: no memory access, return0. Errors never write output.
 * No calls, allocation, scratch, optional ISA or external dependencies.
 * Caller owns mapped readable/writable memory; span checks detect arithmetic
 * overflow/null/overlap, not whether arbitrary numeric addresses are mapped.
 */
.intel_syntax noprefix
.text
.globl kru_mp52_mul_rect
.type kru_mp52_mul_rect,@function
kru_mp52_mul_rect:
 test rsi,rsi
 jz .Lrect143_zero
 test rcx,rcx
 jz .Lrect143_zero
 /* Each declared byte span and product extent must fit size_t. */
 mov rax,rsi
 or rax,rcx
 or rax,r9
 shr rax,61
 jnz .Lrect143_bad
 lea r10,[rsi+rcx]
 mov rax,r10
 shr rax,61
 jnz .Lrect143_bad
 test rdi,rdi
 jz .Lrect143_bad
 test rdx,rdx
 jz .Lrect143_bad
 test r8,r8
 jz .Lrect143_bad
 cmp r9,r10
 jb .Lrect143_capacity
 lea r10,[rsi*8]
 add r10,rdi
 jc .Lrect143_bad
 lea r11,[rcx*8]
 add r11,rdx
 jc .Lrect143_bad
 lea rax,[r9*8]
 add rax,r8
 jc .Lrect143_bad
 /* Half-open declared output/input interval intersections. */
 cmp r8,r10
 jae .Lrect143_check_b
 cmp rdi,rax
 jb .Lrect143_alias
.Lrect143_check_b:
 cmp r8,r11
 jae .Lrect143_valid
 cmp rdx,rax
 jb .Lrect143_alias
.Lrect143_valid:
 push rbx
 push rbp
 push r12
 push r15
 mov r12,rdi
 mov rbx,rsi
 mov r9,rdx
 mov r15,rcx
 mov r10,r8
 /* Short operand outside, long sequential row inside. */
 cmp rbx,r15
 jbe .Lrect143_ordered
 xchg r12,r9
 xchg rbx,r15
.Lrect143_ordered:
 mov rbp,r15
 and rbp,-4
 mov rdi,qword ptr [r12]
 xor esi,esi
 xor ecx,ecx
 test rbp,rbp
 jz .Lrect143_first_tail_check
.Lrect143_first_group:
 BASE140_FIRST 0
 BASE140_FIRST 8
 BASE140_FIRST 16
 BASE140_FIRST 24
 add rcx,4
 cmp rcx,rbp
 jb .Lrect143_first_group
.Lrect143_first_tail_check:
 cmp rcx,r15
 jae .Lrect143_first_done
.Lrect143_first_tail:
 BASE140_FIRST 0
 inc rcx
 cmp rcx,r15
 jb .Lrect143_first_tail
.Lrect143_first_done:
 mov qword ptr [r10+r15*8],rsi
 dec rbx
 jz .Lrect143_done
.Lrect143_next_row:
 add r12,8
 add r10,8
 mov rdi,qword ptr [r12]
 xor esi,esi
 xor ecx,ecx
 test rbp,rbp
 jz .Lrect143_add_tail_check
.Lrect143_add_group:
 BASE140_ADD 0
 BASE140_ADD 8
 BASE140_ADD 16
 BASE140_ADD 24
 add rcx,4
 cmp rcx,rbp
 jb .Lrect143_add_group
.Lrect143_add_tail_check:
 cmp rcx,r15
 jae .Lrect143_row_done
.Lrect143_add_tail:
 BASE140_ADD 0
 inc rcx
 cmp rcx,r15
 jb .Lrect143_add_tail
.Lrect143_row_done:
 mov qword ptr [r10+r15*8],rsi
 dec rbx
 jnz .Lrect143_next_row
.Lrect143_done:
 pop r15
 pop r12
 pop rbp
 pop rbx
.Lrect143_zero:
 xor eax,eax
 ret
.Lrect143_bad:
 mov eax,-1
 ret
.Lrect143_alias:
 mov eax,-2
 ret
.Lrect143_capacity:
 mov eax,-4
 ret
.size kru_mp52_mul_rect,.-kru_mp52_mul_rect
