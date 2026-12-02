/* Developer timing loop over 256 four-register Complex164 operand rows.
 * Same caller/return convention for every timed kernel. */
.intel_syntax noprefix
.text
.globl complex166_batch
.type complex166_batch,@function
complex166_batch:
 push rbx
 push r12
 push r13
 push r14
 push r15
 mov r12,rdi
 mov r13,rsi
 lea r14,[rsi+8192]
 mov r15,rdx
 xor ebx,ebx
 test r15,r15
 jz .done
 sub rsp,16
.round:
 mov [rsp],r13
.row:
 mov r10,[rsp]
 mov rdi,[r10]
 mov rsi,[r10+8]
 mov rdx,[r10+16]
 mov rcx,[r10+24]
 add r10,32
 mov [rsp],r10
 call r12
 add rbx,rax
 cmp [rsp],r14
 jne .row
 dec r15
 jnz .round
 add rsp,16
.done:
 mov rax,rbx
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
.size complex166_batch,.-complex166_batch
.section .note.GNU-stack,"",@progbits
