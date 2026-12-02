/* Development-only observer/timing bridge. All math executes compiled .kru.
 * f takes two Complex164 pairs in rdi/rsi and rdx/rcx, returns rax/rdx.
 * Scalar kernels return rax; their observed rdx slot is ignored. */
.intel_syntax noprefix
.text
.globl complex164_call
.type complex164_call,@function
complex164_call:
 push rbx
 push r12
 sub rsp,8
 mov r12,rdi
 mov rbx,rdx
 mov r10,rsi
 mov rdi,[r10]
 mov rsi,[r10+8]
 mov rdx,[r10+16]
 mov rcx,[r10+24]
 call r12
 mov [rbx],rax
 mov [rbx+8],rdx
 add rsp,8
 pop r12
 pop rbx
 ret
.globl complex164_bench
.type complex164_bench,@function
complex164_bench:
 push rbx
 push r12
 push r13
 push r14
 push r15
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 mov r15,rcx
 xor ebx,ebx
 test r14,r14
 jz 2f
1:
 mov rdi,[r13]
 mov rsi,[r13+8]
 mov rdx,[r13+16]
 mov rcx,[r13+24]
 call r12
 add rbx,rax
 dec r14
 jnz 1b
 mov [r15],rax
 mov [r15+8],rdx
2:
 mov rax,rbx
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
.section .note.GNU-stack,"",@progbits
