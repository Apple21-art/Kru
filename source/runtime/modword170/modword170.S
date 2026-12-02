/* Kru R170: small exact single-word arithmetic substrate.
 * SysV AMD64, freestanding x86-64, no libc, SSE, heap, or CPU feature dispatch.
 * All checked operations report 0 on success, -22 on invalid arguments.
 * Inputs and outputs are native unsigned 64-bit words; no floating point.
 * Division-based operations are variable-time, NOT secret-key-safe.
 * GNU as/ld are development-time object originators only.
 */
.intel_syntax noprefix
.section .text
.p2align 4
.global kru_u64_mulmod170
.type kru_u64_mulmod170,@function
/* int mulmod(u64 a, u64 b, u64 m, u64 *out); exact 128/64 remainder. */
kru_u64_mulmod170:
    test rdx,rdx
    jz .Linvalid
    test rcx,rcx
    jz .Linvalid
    mov rax,rcx
    add rax,8                /* checked output range, fail before writing */
    jc .Linvalid
    cmp rdx,1
    je .Lzero_out
    mov r8,rdx                 /* modulus */
    mov r9,rcx                 /* output */
    mov rax,rdi
    mul rsi                    /* RDX:RAX = a*b exact */
    cmp rdx,r8
    jb .Lmulmod_div
    /* DIV requires high word < divisor; first reduce product's high word.
       In the usual full-width modulus case we skip this extra divide. */
    mov r10,rax
    mov rax,rdx
    xor edx,edx
    div r8
    mov rax,r10
.Lmulmod_div:
    div r8
    mov [r9],rdx
    xor eax,eax
    ret
.Lzero_out:
    mov qword ptr [rcx],0
    xor eax,eax
    ret
.Linvalid:
    mov eax,-22
    ret
.size kru_u64_mulmod170,.-kru_u64_mulmod170

.p2align 4
.global kru_u64_addmod_reduced170
.type kru_u64_addmod_reduced170,@function
/* Requires a,b < m; not cryptographic constant-time. */
kru_u64_addmod_reduced170:
    test rdx,rdx
    jz .Linvalid
    test rcx,rcx
    jz .Linvalid
    mov rax,rcx
    add rax,8                /* checked output range, fail before writing */
    jc .Linvalid
    cmp rdi,rdx
    jae .Linvalid
    cmp rsi,rdx
    jae .Linvalid
    mov rax,rdi
    add rax,rsi
    jc .Ladd_sub
    cmp rax,rdx
    jb .Ladd_done
.Ladd_sub:
    sub rax,rdx
.Ladd_done:
    mov [rcx],rax
    xor eax,eax
    ret
.size kru_u64_addmod_reduced170,.-kru_u64_addmod_reduced170

.p2align 4
.global kru_u64_submod_reduced170
.type kru_u64_submod_reduced170,@function
/* Requires a,b < m; handles full-width subtraction without overflow. */
kru_u64_submod_reduced170:
    test rdx,rdx
    jz .Linvalid
    test rcx,rcx
    jz .Linvalid
    mov rax,rcx
    add rax,8                /* checked output range, fail before writing */
    jc .Linvalid
    cmp rdi,rdx
    jae .Linvalid
    cmp rsi,rdx
    jae .Linvalid
    mov rax,rdi
    sub rax,rsi
    jnc .Lsub_done
    add rax,rdx
.Lsub_done:
    mov [rcx],rax
    xor eax,eax
    ret
.size kru_u64_submod_reduced170,.-kru_u64_submod_reduced170

.p2align 4
.global kru_u64_powmod170
.type kru_u64_powmod170,@function
/* int powmod(u64 base, u64 exponent, u64 modulus, u64 *out)
 * Explicit caller-owned output; small dependency-closed kernel; variable-time.
 * Supports modulus=1 and exponent=0. Computation is entirely exact. */
kru_u64_powmod170:
    test rdx,rdx
    jz .Linvalid
    test rcx,rcx
    jz .Linvalid
    mov rax,rcx
    add rax,8                /* checked output range, fail before writing */
    jc .Linvalid
    cmp rdx,1
    je .Lzero_out
    push r12
    mov r12,rcx                /* output pointer */
    mov r8,rdx                 /* modulus */
    mov r9,rsi                 /* exponent */
    mov rax,rdi
    xor edx,edx
    div r8                     /* base reduced, even for full-word input */
    mov r11,rdx                /* current base */
    mov r10,1                  /* accumulator */
.Lpow_loop:
    test r9,r9
    jz .Lpow_done
    test r9,1
    jz .Lpow_square
    mov rax,r10
    mul r11
    cmp rdx,r8
    jb .Lpow_mul_reduced_high
    mov rdi,rax
    mov rax,rdx
    xor edx,edx
    div r8
    mov rax,rdi
.Lpow_mul_reduced_high:
    div r8
    mov r10,rdx
.Lpow_square:
    shr r9,1
    jz .Lpow_done
    mov rax,r11
    mul r11
    cmp rdx,r8
    jb .Lpow_sq_reduced_high
    mov rdi,rax
    mov rax,rdx
    xor edx,edx
    div r8
    mov rax,rdi
.Lpow_sq_reduced_high:
    div r8
    mov r11,rdx
    jmp .Lpow_loop
.Lpow_done:
    mov [r12],r10
    pop r12
    xor eax,eax
    ret
.size kru_u64_powmod170,.-kru_u64_powmod170

.p2align 4
.global kru_u64_divrem170
.type kru_u64_divrem170,@function
/* int divrem(u64 numerator, u64 divisor, u64 *q, u64 *r);
 * two outputs must be distinct and nonnull; errors never modify either. */
kru_u64_divrem170:
    test rsi,rsi
    jz .Linvalid
    test rdx,rdx
    jz .Linvalid
    test rcx,rcx
    jz .Linvalid
    /* Reject overlapping eight-byte outputs and overflow of either span. */
    mov r8,rdx
    add r8,8
    jc .Linvalid
    mov r9,rcx
    add r9,8
    jc .Linvalid
    cmp rdx,r9
    jae .Ldiv_outputs_ok
    cmp rcx,r8
    jb .Linvalid
.Ldiv_outputs_ok:
    mov r8,rdx
    mov rax,rdi
    xor edx,edx
    div rsi
    mov [r8],rax
    mov [rcx],rdx
    xor eax,eax
    ret
.size kru_u64_divrem170,.-kru_u64_divrem170

.p2align 4
.global kru_u64_gcd170
.type kru_u64_gcd170,@function
/* u64 gcd(u64 a, u64 b), including gcd(0,0)=0. */
kru_u64_gcd170:
    mov rax,rdi
    mov rcx,rsi
.Lgcd_next:
    test rcx,rcx
    jz .Lgcd_done
    xor edx,edx
    div rcx
    mov rax,rcx
    mov rcx,rdx
    jmp .Lgcd_next
.Lgcd_done:
    ret
.size kru_u64_gcd170,.-kru_u64_gcd170

.p2align 4
.global kru_u64_isqrt170
.type kru_u64_isqrt170,@function
/* u64 floor(sqrt(u64 n)); restoring base-4, no division or FP. */
kru_u64_isqrt170:
    mov rax,rdi
    xor ecx,ecx
    mov rdx,0x4000000000000000
.Lsqrt_select:
    cmp rdx,rax
    jbe .Lsqrt_loop
    shr rdx,2
    jmp .Lsqrt_select
.Lsqrt_loop:
    test rdx,rdx
    jz .Lsqrt_done
    lea r8,[rcx+rdx]
    cmp rax,r8
    jb .Lsqrt_no_sub
    sub rax,r8
    shr rcx,1
    add rcx,rdx
    jmp .Lsqrt_step
.Lsqrt_no_sub:
    shr rcx,1
.Lsqrt_step:
    shr rdx,2
    jmp .Lsqrt_loop
.Lsqrt_done:
    mov rax,rcx
    ret
.size kru_u64_isqrt170,.-kru_u64_isqrt170
/* R171: exact full-width multiply for BigInt limb and carry pipelines.
 * int mulwide(u64 a,u64 b,u64 *lo,u64 *hi); fail-atomic on invalid spans. */
.p2align 4
.global kru_u64_mulwide171
.type kru_u64_mulwide171,@function
kru_u64_mulwide171:
    test rdx,rdx
    jz .Lwide_invalid
    test rcx,rcx
    jz .Lwide_invalid
    mov r8,rdx
    add r8,8
    jc .Lwide_invalid
    mov r9,rcx
    add r9,8
    jc .Lwide_invalid
    cmp rdx,r9
    jae .Lwide_ok
    cmp rcx,r8
    jb .Lwide_invalid
.Lwide_ok:
    mov r8,rdx
    mov rax,rdi
    mul rsi
    mov [r8],rax
    mov [rcx],rdx
    xor eax,eax
    ret
.Lwide_invalid:
    mov eax,-22
    ret
.size kru_u64_mulwide171,.-kru_u64_mulwide171

/* R171: deterministic full u64 Miller-Rabin (not probabilistic).
 * Witnesses (2,325,9375,28178,450775,9780504,1795265022) cover
 * every n < 2^64. Reuses existing exact modular routines without
 * duplicating the divq reduction loop. Input-dependent, non-cryptographic. */
.p2align 4
.global kru_u64_isprime171
.type kru_u64_isprime171,@function
kru_u64_isprime171:
    cmp rdi,2
    jb .Lprime_early_no
    je .Lprime_early_yes
    test dil,1
    jz .Lprime_early_no
    cmp rdi,3
    je .Lprime_early_yes
    cmp rdi,5
    je .Lprime_early_yes
    cmp rdi,7
    je .Lprime_early_yes
    /* Low-cost rejection before expensive modular powers. */
    mov r8,rdi
    mov rax,rdi
    xor edx,edx
    mov ecx,3
    div rcx
    test edx,edx
    jz .Lprime_early_no
    mov rax,r8
    xor edx,edx
    mov ecx,5
    div rcx
    test edx,edx
    jz .Lprime_early_no
    mov rax,r8
    xor edx,edx
    mov ecx,7
    div rcx
    test edx,edx
    jz .Lprime_early_no
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp,32                 /* aligned; x, witness index, squaring index */
    mov r12,r8                  /* n */
    lea rbx,[rip+.Lprime_witnesses]
    lea r14,[r12-1]            /* n-1 */
    bsf r15,r14                /* s = ctz(n-1), s>=1 for odd n */
    mov r13,r14
    mov ecx,r15d
    shr r13,cl                 /* d = (n-1) >> s */
    mov qword ptr [rsp+8],0
.Lprime_base:
    mov rax,[rsp+8]
    mov rdi,[rbx+rax*8]
    mov rsi,r13
    mov rdx,r12
    lea rcx,[rsp]
    call kru_u64_powmod170
    test eax,eax
    jne .Lprime_no
    mov rax,[rsp]
    cmp rax,1
    je .Lprime_next
    cmp rax,r14
    je .Lprime_next
    /* A witness that is 0 mod n is inconclusive, not a composite proof.
       This matters for small primes dividing one of the fixed witnesses. */
    test rax,rax
    jne .Lprime_try_squares
    mov rax,[rsp+8]
    mov rax,[rbx+rax*8]
    xor edx,edx
    div r12
    test rdx,rdx
    jz .Lprime_next
.Lprime_try_squares:
    mov qword ptr [rsp+16],1
.Lprime_square:
    mov rax,[rsp+16]
    cmp rax,r15
    jae .Lprime_no
    mov rdi,[rsp]
    mov rsi,rdi
    mov rdx,r12
    lea rcx,[rsp]
    call kru_u64_mulmod170
    test eax,eax
    jne .Lprime_no
    mov rax,[rsp]
    cmp rax,r14
    je .Lprime_next
    cmp rax,1
    je .Lprime_no
    inc qword ptr [rsp+16]
    jmp .Lprime_square
.Lprime_next:
    inc qword ptr [rsp+8]
    cmp qword ptr [rsp+8],7
    jb .Lprime_base
    mov eax,1
    jmp .Lprime_done
.Lprime_no:
    xor eax,eax
.Lprime_done:
    add rsp,32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.Lprime_early_no:
    xor eax,eax
    ret
.Lprime_early_yes:
    mov eax,1
    ret
.size kru_u64_isprime171,.-kru_u64_isprime171

.section .rodata
.p2align 3
.Lprime_witnesses:
    .quad 2,325,9375,28178,450775,9780504,1795265022

.section .note.GNU-stack,"",@progbits
