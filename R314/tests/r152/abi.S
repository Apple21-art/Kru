.intel_syntax noprefix
.text
.global la152_mxcsr
la152_mxcsr:
 sub rsp,8
 stmxcsr [rsp]
 mov eax,[rsp]
 add rsp,8
 ret
.global la152_set_mxcsr
la152_set_mxcsr:
 sub rsp,8
 mov [rsp],edi
 ldmxcsr [rsp]
 add rsp,8
 ret
.global la152_abi
la152_abi:
 push rbx
 push rbp
 push r12
 push r13
 push r14
 push r15
 sub rsp,8
 mov rbx,0x123456789abcdef0
 mov rbp,0x23456789abcdef01
 mov r12,0x3456789abcdef012
 mov r13,0x456789abcdef0123
 mov r14,0x56789abcdef01234
 mov r15,0x6789abcdef012345
 call kru_la_f64_matmul@PLT
 test eax,eax
 jnz .bad
 mov rax,0x123456789abcdef0
 cmp rbx,rax
 jne .bad
 mov rax,0x23456789abcdef01
 cmp rbp,rax
 jne .bad
 mov rax,0x3456789abcdef012
 cmp r12,rax
 jne .bad
 mov rax,0x456789abcdef0123
 cmp r13,rax
 jne .bad
 mov rax,0x56789abcdef01234
 cmp r14,rax
 jne .bad
 mov rax,0x6789abcdef012345
 cmp r15,rax
 jne .bad
 xor eax,eax
 jmp .end
.bad:
 mov eax,-99
.end:
 add rsp,8
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
 ret
.section .note.GNU-stack,"",@progbits
