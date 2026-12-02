/* u[n+1] -= q*v[n], return outgoing borrow. Baseline SysV x86-64.
 * One stream combines multiplication carry and subtraction borrow.
 * Invariant carry<=q. q*(B-1)+carry<=q*B; when high==q the low
 * word is zero and cannot borrow, so the next carry also fits64 bits.
 * Scalar body: no allocation, optional ISA, calls or stack. The entry
 * dispatcher below preserves RBX and arguments with24 temporary stack
 * bytes during its first CPUID check; cached dispatch uses no stack.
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
.globl kru_submul148
.hidden kru_submul148
.type kru_submul148,@function
kru_submul148:
 cmp rdx,32
 jb kru_submul148_baseline
 mov eax,DWORD PTR [rip+.L157_cap]
 test eax,eax
 js .L157_detect
 jnz kru_submul157_adx
 jmp kru_submul148_baseline
.L157_detect:
 push rbx
 push rdx
 push rcx
 xor eax,eax
 cpuid
 cmp eax,7
 jb .L157_unavailable
 mov eax,7
 xor ecx,ecx
 cpuid
 and ebx,0x80100
 xor eax,eax
 cmp ebx,0x80100
 sete al
 jmp .L157_detected
.L157_unavailable:
 xor eax,eax
.L157_detected:
 mov DWORD PTR [rip+.L157_cap],eax
 pop rcx
 pop rdx
 pop rbx
 test eax,eax
 jnz kru_submul157_adx
 jmp kru_submul148_baseline
.size kru_submul148,.-kru_submul148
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
.data
.p2align 2
.L157_cap: .long -1
.section .note.GNU-stack,"",@progbits
