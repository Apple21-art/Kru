/* u[n+1] -= q*v[n], return outgoing borrow. Baseline SysV x86-64.
 * One stream combines multiplication carry and subtraction borrow.
 * Invariant carry<=q. q*(B-1)+carry<=q*B; when high==q the low
 * word is zero and cannot borrow, so the next carry also fits64 bits.
 * No allocation, optional ISA, calls, stack or callee-saved clobbers.
 */
.intel_syntax noprefix
.text
.macro SUBMUL148 offset
 mov rax,QWORD PTR [rsi+\offset]
 mul rcx
 add rax,r10
 adc rdx,0
 sub QWORD PTR [rdi+\offset],rax
 adc rdx,0
 mov r10,rdx
.endm
.globl kru_submul148_baseline
.hidden kru_submul148_baseline
.type kru_submul148_baseline,@function
kru_submul148_baseline:
 test rdx,rdx
 jz .L148_empty
 mov r8,rdx
 xor r10d,r10d
 cmp r8,4
 jb .L148_tail
.L148_group:
 SUBMUL148 0
 SUBMUL148 8
 SUBMUL148 16
 SUBMUL148 24
 add rdi,32
 add rsi,32
 sub r8,4
 cmp r8,4
 jae .L148_group
.L148_tail:
 test r8,r8
 jz .L148_top
.L148_one:
 SUBMUL148 0
 add rdi,8
 add rsi,8
 dec r8
 jnz .L148_one
.L148_top:
 sub QWORD PTR [rdi],r10
 setc al
 movzx eax,al
 ret
.L148_empty:
 xor eax,eax
 ret
.size kru_submul148_baseline,.-kru_submul148_baseline
.section .note.GNU-stack,"",@progbits
