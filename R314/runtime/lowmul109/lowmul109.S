/* R109: first-party x86-64 machine-code low product.
 * This optional human-readable mnemonic ledger is assembled ONCE in the
 * development workbench, not by the production Kru toolchain.
 * Production uses SHA-256 pinned R0/R2 native ELF bytes.
 * SysV AMD64; baseline x86-64; no C, libc, heap, GMP or syscalls.
 */
.intel_syntax noprefix
.text
.p2align 4
.global kru109_mullo_scratch_limbs
.type kru109_mullo_scratch_limbs,@function
kru109_mullo_scratch_limbs:
    mov rax, 0x0fffffffffffffff
    cmp rdi, rax
    ja .Lsz_invalid
    cmp rdi, 32
    ja .Lsz_large_check
    xor eax, eax
    ret
.Lsz_invalid:
    xor eax, eax
    ret
 .Lsz_large_check:
    cmp rdi, 1024
    jae .Lsz_toom
    jmp .Lsz_recurse
.Lsz_toom:
    push rbx
    push r12
    push r13
    mov r13,rdi
    lea r12,[rdi+2]
    xor edx,edx
    mov rax,r12
    mov ecx,3
    div rcx
    mov r12,rax                      /* k=ceil(n/3) */
    mov rdi,r13
    lea rax,[r12*2]
    sub rdi,rax
    call kru109_mullo_scratch_limbs  /* recursive tail width t */
    mov rbx,rax
    mov rdi,r12
    call kru_mp52_scratch_limbs
    cmp rbx,rax
    cmovb rbx,rax
    lea rdi,[r12+1]
    call kru_mp52_scratch_limbs
    cmp rbx,rax
    cmovb rbx,rax
    mov rax,r12
    shl rax,3
    add rax,r13
    lea rdx,[r12*2]
    sub rax,rdx                   /* 8k + (n-2k) = 6k+n */
    add rax,4
    add rax,rbx
    pop r13
    pop r12
    pop rbx
    ret
.Lsz_recurse:
    push rbx
    push r12
    push r13
    mov r13, rdi
    lea r12, [rdi+1]
    shr r12, 1                     /* m=ceil(n/2) */
    mov rdi, r12
    call kru_mp52_scratch_limbs
    mov rbx, rax
    mov rdi, r13
    sub rdi, r12                    /* t=floor(n/2) */
    call kru109_mullo_scratch_limbs
    cmp rbx, rax
    cmova rax, rbx                 /* max(need(t), mp_need(m)) */
    add rax, r13
    add rax, r12                    /* 2*m+t+child = n+m+child */
    pop r13
    pop r12
    pop rbx
    ret
.size kru109_mullo_scratch_limbs, .-kru109_mullo_scratch_limbs

/* Internal triangular schoolbook base case, exactly low n limbs.
 * rdi=a, rsi=b, rdx=out, rcx=n. Validated nonoverlap by public entry.
 */
.p2align 4
.type kru109_small,@function
kru109_small:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    mov r15, rcx
    xor r8d, r8d
.Lsmall_zero:
    cmp r8, r15
    jae .Lsmall_outer_start
    mov QWORD PTR [r14+r8*8], 0
    inc r8
    jmp .Lsmall_zero
.Lsmall_outer_start:
    xor r8d, r8d                  /* i */
.Lsmall_outer:
    cmp r8, r15
    jae .Lsmall_done
    xor r9d, r9d                  /* j */
    xor r11d, r11d                /* carry */
    mov r10, r15
    sub r10, r8                   /* j < n-i */
.Lsmall_inner:
    cmp r9, r10
    jae .Lsmall_next
    mov rax, [r12+r8*8]
    mul QWORD PTR [r13+r9*8]      /* rdx:rax=a[i]*b[j] */
    lea rbx, [r8+r9]
    add rax, [r14+rbx*8]
    adc rdx, 0
    add rax, r11
    adc rdx, 0
    mov [r14+rbx*8], rax
    mov r11, rdx
    inc r9
    jmp .Lsmall_inner
.Lsmall_next:
    inc r8
    jmp .Lsmall_outer
.Lsmall_done:
    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.size kru109_small, .-kru109_small

/* Internal recursive truncated product.
 * Six SysV args a,b,out,n,scratch,cap. 3 products of half-width or smaller.
 * Recursion never enters the high-high quadrant, which is outside low n bits.
 */
.p2align 4
.type kru109_core,@function
kru109_core:
    cmp rcx, 32
    jbe kru109_small
    cmp rcx, 1024
    jae kru109_toom3
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 104                   /* 16-byte aligned for nested calls */
    mov r12, rdi                   /* a */
    mov r13, rsi                   /* b */
    mov r14, rdx                   /* out */
    mov r15, rcx                   /* n */
    mov rbx, r8                    /* scratch; full[2*m] */
    lea rax, [r15+1]
    shr rax, 1
    mov [rbp-48], rax              /* m */
    mov rdx, r15
    sub rdx, rax
    mov [rbp-56], rdx              /* t */
    lea rdx, [rbx+rax*8]
    lea rdx, [rdx+rax*8]
    mov [rbp-64], rdx              /* cross[t] */
    mov rcx, [rbp-56]
    lea r8, [rdx+rcx*8]
    mov [rbp-72], r8               /* workspace */
    mov rax, [rbp-48]
    lea rax, [rax*2]
    add rax, [rbp-56]
    sub r9, rax
    mov [rbp-80], r9               /* remaining cap */
    mov rdi, r12
    mov rsi, r13
    mov rdx, rbx
    mov rcx, [rbp-48]
    call kru_mp52_mul
    test eax,eax
    jne .Lcore_return
    xor ecx, ecx
.Lcore_copy:
    cmp rcx, r15
    jae .Lcore_first
    mov rax, [rbx+rcx*8]
    mov [r14+rcx*8], rax
    inc rcx
    jmp .Lcore_copy
.Lcore_first:
    mov rdi, r12
    mov rsi, [rbp-48]
    lea rsi, [r13+rsi*8]
    mov rdx, [rbp-64]
    mov rcx, [rbp-56]
    mov r8, [rbp-72]
    mov r9, [rbp-80]
    call kru109_core
    test eax, eax
    jne .Lcore_return
    call .Lcore_add_cross
    mov rdi, [rbp-48]
    lea rdi, [r12+rdi*8]
    mov rsi, r13
    mov rdx, [rbp-64]
    mov rcx, [rbp-56]
    mov r8, [rbp-72]
    mov r9, [rbp-80]
    call kru109_core
    test eax, eax
    jne .Lcore_return
    call .Lcore_add_cross
    xor eax, eax
.Lcore_return:
    add rsp,104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
/* Local helper, called only from recursive parent, callee-save registers stable.
 * Correct modular addition, discarding carry above the truncated n limbs.
 */
.Lcore_add_cross:
    mov rcx, [rbp-48]
    lea rdi, [r14+rcx*8]
    mov rsi, [rbp-64]
    mov rcx, [rbp-56]
    xor edx, edx
    xor r8d,r8d
.Lcore_add_loop:
    cmp r8,rcx
    jae .Lcore_add_done
    bt rdx,0                      /* previous carry -> CF */
    mov rax,[rdi+r8*8]
    adc rax,[rsi+r8*8]
    setc dl
    movzx edx,dl
    mov [rdi+r8*8],rax
    inc r8
    jmp .Lcore_add_loop
.Lcore_add_done:
    ret
.size kru109_core, .-kru109_core


/* Internal limb vector primitives. No carry is written beyond requested n. */
.p2align 4
.type kru109_add_words,@function
kru109_add_words:
    xor r8d,r8d
    xor r9d,r9d
.Ladd_loop:
    cmp r9,rcx
    jae .Ladd_done
    bt r8,0
    mov rax,[rdi+r9*8]
    adc rax,[rsi+r9*8]
    setc r8b
    movzx r8,r8b
    mov [rdi+r9*8],rax
    inc r9
    jmp .Ladd_loop
.Ladd_done:
    ret
.size kru109_add_words, .-kru109_add_words
.p2align 4
.type kru109_sub_words,@function
kru109_sub_words:
    xor r8d,r8d
    xor r9d,r9d
.Lsub_loop:
    cmp r9,rcx
    jae .Lsub_done
    bt r8,0
    mov rax,[rdi+r9*8]
    sbb rax,[rsi+r9*8]
    setc r8b
    movzx r8,r8b
    mov [rdi+r9*8],rax
    inc r9
    jmp .Lsub_loop
.Lsub_done:
    ret
.size kru109_sub_words, .-kru109_sub_words
/* n-limb addition of two disjoint k-limb sequences, with upper carry. */
.p2align 4
.type kru109_sum_words,@function
kru109_sum_words:
    xor r8d,r8d
    xor r9d,r9d
.Lsum_loop:
    cmp r9,rcx
    jae .Lsum_done
    bt r8,0
    mov rax,[rsi+r9*8]
    adc rax,[rdx+r9*8]
    setc r8b
    movzx r8,r8b
    mov [rdi+r9*8],rax
    inc r9
    jmp .Lsum_loop
.Lsum_done:
    mov [rdi+rcx*8],r8
    ret
.size kru109_sum_words, .-kru109_sum_words

/* Truncated Toom-3: three complete size-k products, only two truncated
 * size-t cross terms. No unnecessary c3/c4 or high-high product.
 */
.p2align 4
.type kru109_toom3,@function
kru109_toom3:
    push rbp
    mov rbp,rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp,120
    mov r12,rdi                    /* a */
    mov r13,rsi                    /* b */
    mov r14,rdx                    /* out */
    mov r15,rcx                    /* n */
    mov rbx,r8                     /* scratch */
    mov [rbp-120],r9               /* original cap */
    lea rax,[r15+2]
    xor edx,edx
    mov ecx,3
    div rcx
    mov [rbp-48],rax               /* k */
    mov rdx,r15
    lea rcx,[rax*2]
    sub rdx,rcx
    mov [rbp-56],rdx               /* t */
    mov [rbp-64],rbx               /* p0[2k] */
    lea rdi,[rbx+rax*8]
    lea rdi,[rdi+rax*8]
    mov [rbp-72],rdi               /* p1[2k] */
    lea rdi,[rdi+rax*8]
    lea rdi,[rdi+rax*8]
    mov [rbp-80],rdi               /* p2[2k+2] */
    lea rdi,[rdi+rax*8]
    lea rdi,[rdi+rax*8+16]
    mov [rbp-88],rdi               /* sa[k+1] */
    lea rdi,[rdi+rax*8+8]
    mov [rbp-96],rdi               /* sb[k+1] */
    lea rdi,[rdi+rax*8+8]
    mov [rbp-104],rdi              /* cross[t] */
    mov rcx,[rbp-56]
    lea rdi,[rdi+rcx*8]
    mov [rbp-112],rdi              /* work */
    /* rest = cap - (8*k+t+4) */
    mov rcx,[rbp-48]
    shl rcx,3
    add rcx,[rbp-56]
    add rcx,4
    sub r9,rcx
    mov [rbp-120],r9
    mov rdi,r12
    mov rsi,r13
    mov rdx,[rbp-64]
    mov rcx,[rbp-48]
    mov r8,[rbp-112]
    call kru_mp52_mul
    test eax,eax
    jne .Ltoom_return
    mov rdi,[rbp-48]
    lea rdi,[r12+rdi*8]
    mov rsi,[rbp-48]
    lea rsi,[r13+rsi*8]
    mov rdx,[rbp-72]
    mov rcx,[rbp-48]
    mov r8,[rbp-112]
    mov r9,[rbp-120]
    call kru_mp52_mul
    test eax,eax
    jne .Ltoom_return
    /* sa = a0+a1; sb=b0+b1, both with extra carry limb */
    mov rdi,[rbp-88]
    mov rsi,r12
    mov rdx,[rbp-48]
    lea rdx,[r12+rdx*8]
    mov rcx,[rbp-48]
    call kru109_sum_words
    mov rdi,[rbp-96]
    mov rsi,r13
    mov rdx,[rbp-48]
    lea rdx,[r13+rdx*8]
    mov rcx,[rbp-48]
    call kru109_sum_words
    mov rdi,[rbp-88]
    mov rsi,[rbp-96]
    mov rdx,[rbp-80]
    mov rcx,[rbp-48]
    inc rcx
    mov r8,[rbp-112]
    mov r9,[rbp-120]
    call kru_mp52_mul
    test eax,eax
    jne .Ltoom_return
    mov rdi,[rbp-80]
    mov rsi,[rbp-64]
    mov rcx,[rbp-48]
    shl rcx,1
    call kru109_sub_words
    mov rdi,[rbp-80]
    mov rsi,[rbp-72]
    mov rcx,[rbp-48]
    shl rcx,1
    call kru109_sub_words
    /* out[0..2k]=p0; clear out[2k..n] */
    xor ecx,ecx
    mov rsi,[rbp-64]
    mov rdx,[rbp-48]
    shl rdx,1
.Ltoom_copy:
    cmp rcx,rdx
    jae .Ltoom_zero_init
    mov rax,[rsi+rcx*8]
    mov [r14+rcx*8],rax
    inc rcx
    jmp .Ltoom_copy
.Ltoom_zero_init:
    cmp rcx,r15
    jae .Ltoom_c1
    mov QWORD PTR [r14+rcx*8],0
    inc rcx
    jmp .Ltoom_zero_init
.Ltoom_c1:
    mov rdi,[rbp-48]
    lea rdi,[r14+rdi*8]
    mov rsi,[rbp-80]
    mov rcx,[rbp-48]
    add rcx,[rbp-56]               /* k+t surviving limbs */
    call kru109_add_words
    mov rdi,[rbp-48]
    lea rdi,[r14+rdi*8]
    mov rax,[rbp-48]
    lea rdi,[r14+rax*8]
    lea rdi,[rdi+rax*8]           /* out+2k */
    mov rsi,[rbp-72]
    mov rcx,[rbp-56]
    call kru109_add_words
    /* truncated c2 cross products: a0*b2 and a2*b0 */
    mov rdi,r12
    mov rsi,[rbp-48]
    lea rsi,[rsi+rsi]
    lea rsi,[r13+rsi*8]
    mov rdx,[rbp-104]
    mov rcx,[rbp-56]
    mov r8,[rbp-112]
    mov r9,[rbp-120]
    call kru109_core
    test eax,eax
    jne .Ltoom_return
    call .Ltoom_add_cross
    mov rdi,[rbp-48]
    lea rdi,[rdi+rdi]
    lea rdi,[r12+rdi*8]
    mov rsi,r13
    mov rdx,[rbp-104]
    mov rcx,[rbp-56]
    mov r8,[rbp-112]
    mov r9,[rbp-120]
    call kru109_core
    test eax,eax
    jne .Ltoom_return
    call .Ltoom_add_cross
    xor eax,eax
.Ltoom_return:
    add rsp,120
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
.Ltoom_add_cross:
    mov rax,[rbp-48]
    lea rdi,[r14+rax*8]
    lea rdi,[rdi+rax*8]
    mov rsi,[rbp-104]
    mov rcx,[rbp-56]
    jmp kru109_add_words          /* tail return directly to parent */
.size kru109_toom3, .-kru109_toom3

/* Validated API matching R108's return/status/alias policy.
 * -1 invalid, -2 overlap, -4 insufficient workspace; zero length succeeds.
 */
.p2align 4
.global kru109_mullo
.type kru109_mullo,@function
kru109_mullo:
    test rcx,rcx
    je .Lapi_ok
    mov rax,0x0fffffffffffffff
    cmp rcx,rax
    ja .Lapi_bad
    push rbp
    mov rbp,rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp,104
    mov r12,rdi                    /* a */
    mov r13,rsi                    /* b */
    mov r14,rdx                    /* out */
    mov r15,rcx                    /* n */
    mov rbx,r8                     /* scratch */
    mov [rbp-48],r9               /* cap */
    mov rdi,r15
    call kru109_mullo_scratch_limbs
    mov [rbp-56],rax              /* need */
    cmp [rbp-48],rax
    jb .Lapi_cap
    test r12,r12
    jz .Lapi_invalid
    test r13,r13
    jz .Lapi_invalid
    test r14,r14
    jz .Lapi_invalid
    mov r9,r15
    shl r9,3                      /* input / output bytes */
    mov r10,r12
    add r10,r9
    jc .Lapi_invalid
    mov [rbp-64],r10              /* a end */
    mov r10,r13
    add r10,r9
    jc .Lapi_invalid
    mov [rbp-72],r10              /* b end */
    mov r10,r14
    add r10,r9
    jc .Lapi_invalid
    mov [rbp-80],r10              /* out end */
    /* input/output overlap */
    cmp r12,r10
    jae .Lapi_check_b
    cmp r14,[rbp-64]
    jb .Lapi_alias
.Lapi_check_b:
    cmp r13,[rbp-80]
    jae .Lapi_check_scratch
    cmp r14,[rbp-72]
    jb .Lapi_alias
.Lapi_check_scratch:
    mov rax,[rbp-56]
    test rax,rax
    je .Lapi_execute
    test rbx,rbx
    jz .Lapi_invalid
    shl rax,3
    mov r10,rbx
    add r10,rax
    jc .Lapi_invalid
    /* scratch against a,b,out */
    cmp rbx,[rbp-64]
    jae .Lapi_sb
    cmp r12,r10
    jb .Lapi_alias
.Lapi_sb:
    cmp rbx,[rbp-72]
    jae .Lapi_so
    cmp r13,r10
    jb .Lapi_alias
.Lapi_so:
    cmp rbx,[rbp-80]
    jae .Lapi_execute
    cmp r14,r10
    jb .Lapi_alias
.Lapi_execute:
    mov rdi,r12
    mov rsi,r13
    mov rdx,r14
    mov rcx,r15
    mov r8,rbx
    mov r9,[rbp-48]
    call kru109_core
    jmp .Lapi_finish
.Lapi_cap:
    mov eax,-4
    jmp .Lapi_finish
.Lapi_alias:
    mov eax,-2
    jmp .Lapi_finish
.Lapi_invalid:
    mov eax,-1
.Lapi_finish:
    add rsp,104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
.Lapi_bad:
    mov eax,-1
    ret
.Lapi_ok:
    xor eax,eax
    ret
.size kru109_mullo, .-kru109_mullo
.section .note.GNU-stack,"",@progbits
