/* Linux SysV entry for a native kru link smoke test. No libc or external data. */
.text
.globl _start
.type _start,@function
_start:
    subq $160, %rsp
    movq %rsp, %rbp
    # Kernel [3, -4], one-sample input [2]. N=2, plan=8, plan work=4.
    movl $1, %edi
    movl $2, %esi
    leaq 96(%rbp), %rdx
    leaq 104(%rbp), %rcx
    leaq 112(%rbp), %r8
    call kru_sci160_convolve_fft_sizes
    testl %eax, %eax
    jne .Lfail
    cmpq $8, 96(%rbp)
    jne .Lfail
    cmpq $4, 104(%rbp)
    jne .Lfail
    cmpq $2, 112(%rbp)
    jne .Lfail
    movabsq $0x4008000000000000, %rax
    movq %rax, 0(%rbp)
    movabsq $0xc010000000000000, %rax
    movq %rax, 8(%rbp)
    movabsq $0x4000000000000000, %rax
    movq %rax, 16(%rbp)
    leaq 0(%rbp), %rdi
    movl $2, %esi
    movl $1, %edx
    leaq 32(%rbp), %rcx
    movl $8, %r8d
    leaq 96(%rbp), %r9
    subq $16, %rsp
    movq $4, 0(%rsp)
    call kru_sci160_convolve_fft_plan
    addq $16, %rsp
    testl %eax, %eax
    jne .Lfail
    leaq 16(%rbp), %rdi
    movl $1, %esi
    leaq 32(%rbp), %rdx
    movl $8, %ecx
    leaq 128(%rbp), %r8
    movl $2, %r9d
    subq $16, %rsp
    leaq 144(%rbp), %rax
    movq %rax, 0(%rsp)
    movq $2, 8(%rsp)
    call kru_sci160_convolve_fft
    addq $16, %rsp
    testl %eax, %eax
    jne .Lfail
    movabsq $0x4018000000000000, %rax
    cmpq %rax, 128(%rbp)
    jne .Lfail
    movabsq $0xc020000000000000, %rax
    cmpq %rax, 136(%rbp)
    jne .Lfail
    xorl %edi, %edi
    jmp .Lexit
.Lfail:
    movl $1, %edi
.Lexit:
    movl $60, %eax
    syscall
.size _start,.-_start
.section .note.GNU-stack,"",@progbits
