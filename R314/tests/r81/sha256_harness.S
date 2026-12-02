/* Development-only SysV nonvolatile-register witness, not part of kru. */
.intel_syntax noprefix
.global sha256_abi_check
.text
sha256_abi_check: /* ctx, data, length, digest -> 1 if all nonvolatiles survive */
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,40
    mov [rsp],rdi
    mov [rsp+8],rsi
    mov [rsp+16],rdx
    mov [rsp+24],rcx
    mov rbx,0x1122334455667788
    mov rbp,0x2233445566778899
    mov r12,0x33445566778899aa
    mov r13,0x445566778899aabb
    mov r14,0x5566778899aabbcc
    mov r15,0x66778899aabbccdd
    call kru_sha256_init@PLT
    mov rdi,[rsp]
    mov rsi,[rsp+8]
    mov rdx,[rsp+16]
    call kru_sha256_update@PLT
    cmp eax,1
    jne .Labi_bad
    mov rdi,[rsp]
    mov rsi,[rsp+24]
    call kru_sha256_final@PLT
    mov rax,0x1122334455667788
    cmp rbx,rax
    jne .Labi_bad
    mov rax,0x2233445566778899
    cmp rbp,rax
    jne .Labi_bad
    mov rax,0x33445566778899aa
    cmp r12,rax
    jne .Labi_bad
    mov rax,0x445566778899aabb
    cmp r13,rax
    jne .Labi_bad
    mov rax,0x5566778899aabbcc
    cmp r14,rax
    jne .Labi_bad
    mov rax,0x66778899aabbccdd
    cmp r15,rax
    jne .Labi_bad
    mov eax,1
    jmp .Labi_done
.Labi_bad:
    xor eax,eax
.Labi_done:
    add rsp,40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.section .note.GNU-stack,"",@progbits
