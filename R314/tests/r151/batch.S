/* Development-only amortized benchmark. ctx,data,len,count,out -> checksum. */
.intel_syntax noprefix
.text
.global sha151_batch
sha151_batch:
 push rbx
 push rbp
 push r12
 push r13
 push r14
 push r15
 sub rsp,8
 mov rbx,rdi
 mov r12,rsi
 mov r13,rdx
 mov r14,rcx
 mov r15,r8
 xor ebp,ebp
 test r14,r14
 jz .done
.loop:
 mov rdi,rbx
 call kru_sha256_init@PLT
 mov rdi,rbx
 mov rsi,r12
 mov rdx,r13
 call kru_sha256_update@PLT
 cmp eax,1
 jne .bad
 mov rdi,rbx
 mov rsi,r15
 call kru_sha256_final@PLT
 add rbp,qword ptr [r15]
 dec r14
 jnz .loop
.done:
 mov rax,rbp
 add rsp,8
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
 ret
.bad:
 ud2
.section .note.GNU-stack,"",@progbits
