.intel_syntax noprefix
.text
.global mxcsr_mask
mxcsr_mask:
    push rbp
    mov rbp,rsp
    sub rsp,528
    and rsp,-16
    fxsave [rsp]
    mov eax,[rsp+28]
    leave
    ret

/* uint32_t reference(uint64_t input, uint32_t mxcsr, uint64_t *result) */
.global reference
reference:
    sub rsp,16
    stmxcsr [rsp]
    mov [rsp+4],esi
    ldmxcsr [rsp+4]
    movq xmm1,rdi
    sqrtsd xmm2,xmm1
    movq [rdx],xmm2
    stmxcsr [rsp+4]
    mov eax,[rsp+4]
    ldmxcsr [rsp]
    add rsp,16
    ret

/* uint32_t invoke(void *fn, uint64_t input, uint32_t mxcsr, uint64_t *result) */
.global invoke
invoke:
    push rbx
    sub rsp,16
    mov rbx,rcx
    stmxcsr [rsp]
    mov [rsp+4],edx
    ldmxcsr [rsp+4]
    mov rax,rdi
    mov rdi,rsi
    call rax
    mov [rbx],rax
    stmxcsr [rsp+4]
    mov eax,[rsp+4]
    ldmxcsr [rsp]
    add rsp,16
    pop rbx
    ret
.section .note.GNU-stack,"",@progbits
