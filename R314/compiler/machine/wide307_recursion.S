/* Prove a pure unary recurrence over the modular integer ring:
 * base(n)=M*n+B for n<T, F(n)=P*F(n-1)+Q*F(n-2) otherwise.
 * The verifier and SSA coalescer have already checked every instruction.
 * Local symbolic rows hold coefficients of n, F(n-1), F(n-2), and 1.
 * Only reads of explicitly modeled roots can contribute to a proof. */
.equ C307_LIMIT,64
.section .bss
.balign 8
c307_threshold: .skip 8
c307_base_m:    .skip 8
c307_base_b:    .skip 8
c307_p:         .skip 8
c307_q:         .skip 8
c307_seen:      .skip 4
c307_guard:     .skip 4
c307_used:      .skip 4      /* module-wide, outside the per-function arena */
c307_disabled:  .skip 4
.section .rodata
c307_size_msg: .ascii "kru: module output limit reached with recurrence lowering; retrying general recursive code\n"
c307_size_msg_end:
.section .text
c307_recurrence:
    cmp dword ptr [rip+c307_disabled],0
    jne .L306_normal
    mov rax,[rip+c303_fn]
    cmp dword ptr [rax+8],1
    jne .L306_normal
    mov rdx,[rax+16]
    movzx r14d,byte ptr [rdx]
    cmp r14d,[rax+12]
    jne .L306_normal
    cmp dword ptr [rip+c294_n],C307_LIMIT
    ja .L306_normal
    lea rdi,[rip+c294_blocks]
    cmp dword ptr [rdi+8],1        /* true falls through to the base return */
    jne .L306_normal
    cmp dword ptr [rdi+12],2
    jne .L306_normal
    cmp qword ptr [rdi+20+8],-1   /* both arms are terminal */
    jne .L306_normal
    cmp qword ptr [rdi+40+8],-1
    jne .L306_normal
    mov rbp,rsp
    sub rsp,(C307_LIMIT+1)*32
    mov r12,rsp
    mov rdi,rsp
    mov ecx,(C307_LIMIT+1)*4
    xor eax,eax
    rep stosq
    mov [rip+c307_seen],eax
    mov [rip+c307_guard],eax
    mov qword ptr [r12+2*32],1     /* unary formal has SSA id 2 */
    lea r13,[rip+c294_ssa+40]
    mov ebx,2

.L307_instruction:
    mov r10d,[r13]
    cmp r10d,11                   /* COPY uses its earlier canonical root */
    je .L307_next
    cmp r10d,6
    je .L307_return
    cmp r10d,8
    je .L307_branch
    cmp r10d,C303_ARG
    je .L307_argument
    cmp r10d,C303_CALL
    je .L307_call
    cmp r10d,12
    je .L307_compare
    cmp r10d,24
    je .L307_compare
    cmp r10d,33
    je .L307_compare
    cmp r10d,37
    je .L307_compare
    /* Admit only pure arithmetic/bit operators. Constant propagation only
     * marks checked shifts constant when they cannot trap. */
    cmp r10d,1
    jb .L307_decline
    cmp r10d,4
    jbe .L307_expression
    cmp r10d,19
    jb .L307_decline
    cmp r10d,23
    jbe .L307_expression
    cmp r10d,25
    jb .L307_decline
    cmp r10d,30
    jbe .L307_expression
    cmp r10d,34
    je .L307_expression
    cmp r10d,41
    jne .L307_decline
.L307_expression:
    mov eax,[r13+4]
    lea rdx,[rip+c294_stag]
    cmp byte ptr [rdx+rax],r14b
    jne .L307_decline
    mov r15d,eax
    shl r15d,5
    add r15,r12
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je .L307_linear
    lea rdx,[rip+c296_value]
    mov rax,[rdx+rax*8]
    mov [r15+24],rax
    jmp .L307_normalize
.L307_linear:
    cmp r10d,2
    jb .L307_decline
    cmp r10d,4
    ja .L307_decline
    mov eax,[r13+8]
    call .L307_row
    mov rsi,rax
    mov eax,[r13+12]
    call .L307_row
    mov rdi,rax
    cmp r10d,4
    jne .L307_accumulate
    /* Accept multiplication with a constant operand. */
    mov rax,[rdi]
    or rax,[rdi+8]
    or rax,[rdi+16]
    jz .L307_scale
    xchg rdi,rsi
    mov rax,[rdi]
    or rax,[rdi+8]
    or rax,[rdi+16]
    jnz .L307_decline
.L307_scale:
    mov rdx,[rdi+24]
    xor ecx,ecx
1:  mov rax,[rsi+rcx*8]
    imul rax,rdx
    mov [r15+rcx*8],rax
    inc ecx
    cmp ecx,4
    jb 1b
    jmp .L307_normalize
.L307_accumulate:
    xor ecx,ecx
1:  mov rax,[rsi+rcx*8]
    mov rdx,[rdi+rcx*8]
    cmp r10d,2
    je 2f
    neg rdx
2:  add rax,rdx
    mov [r15+rcx*8],rax
    inc ecx
    cmp ecx,4
    jb 1b
.L307_normalize:
    cmp r14d,2
    je .L307_next
    cmp r14d,3
    je .L307_next
    xor ecx,ecx                  /* common signed representative mod 2^32 */
1:  movsxd rax,dword ptr [r15+rcx*8]
    mov [r15+rcx*8],rax
    inc ecx
    cmp ecx,4
    jb 1b
    jmp .L307_next

.L307_compare:
    mov eax,[rip+c294_blocks+4]
    sub eax,2
    cmp eax,ebx
    jne .L307_decline
    mov eax,[r13+8]
    call c294_root
    cmp eax,2
    jne .L307_decline
    mov eax,[r13+12]
    call .L307_row
    mov rcx,[rax]
    or rcx,[rax+8]
    or rcx,[rax+16]
    jnz .L307_decline
    mov rax,[rax+24]
    cmp rax,2
    jb .L307_decline
    cmp rax,0x7fffffff
    ja .L307_decline
    mov [rip+c307_threshold],rax
    mov eax,[r13+4]
    mov [rip+c307_guard],eax
    jmp .L307_next
.L307_branch:
    mov eax,[r13+8]
    call c294_root
    cmp eax,[rip+c307_guard]
    jne .L307_decline
    test eax,eax
    jz .L307_decline
    jmp .L307_next
.L307_argument:
    cmp ebx,[rip+c294_blocks+40]
    jb .L307_decline
    cmp dword ptr [r13+16],256   /* only argument of a unary call */
    jne .L307_decline
    cmp dword ptr [r13+20],C303_CALL
    jne .L307_decline
    mov eax,[r13+8]
    call .L307_row
    cmp qword ptr [rax],1
    jne .L307_decline
    mov rdx,[rax+8]
    or rdx,[rax+16]
    jnz .L307_decline
    mov rcx,[rax+24]
    neg rcx
    dec rcx
    cmp rcx,1                    /* 0 for n-1, 1 for n-2 */
    ja .L307_decline
    bts dword ptr [rip+c307_seen],ecx
    jc .L307_decline
    mov eax,[r13+24]             /* verified next CALL's destination */
    shl eax,5
    lea rdi,[r12+rax+8]
    mov qword ptr [rdi+rcx*8],1
    jmp .L307_next
.L307_call:
    mov eax,[rip+c303_function]
    cmp [r13+16],eax
    jne .L307_decline
    cmp dword ptr [r13-20],C303_ARG
    jne .L307_decline
    jmp .L307_next
.L307_return:
    mov eax,[r13+8]
    call .L307_row
    cmp ebx,[rip+c294_blocks+40]
    jae .L307_recursive_return
    mov rcx,[rax]
    mov [rip+c307_base_m],rcx
    mov rcx,[rax+24]
    mov [rip+c307_base_b],rcx
    jmp .L307_next
.L307_recursive_return:
    cmp dword ptr [rip+c307_seen],3
    jne .L307_decline
    cmp dword ptr [rip+c307_guard],0
    je .L307_decline
    mov rcx,[rax]
    or rcx,[rax+24]
    jnz .L307_decline
    mov rcx,[rax+8]
    mov [rip+c307_p],rcx
    mov rcx,[rax+16]
    mov [rip+c307_q],rcx
    mov rsp,rbp
    jmp .L307_emit
.L307_next:
    inc ebx
    add r13,20
    cmp ebx,[rip+c294_n]
    jb .L307_instruction
.L307_decline:
    mov rsp,rbp
    jmp .L306_normal
.L307_row:
    call c294_root
    test eax,eax
    jz .L307_decline
    cmp eax,[rip+c294_n]
    ja .L307_decline
    cmp eax,[rip+c307_guard]    /* branch truth is not an affine variable */
    je .L307_decline
    shl eax,5
    add rax,r12
    ret

/* Copy position-independent runtime blocks, including internal branches.
 * One bit of k = n-(T-2) per iteration; the leading 1 initializes (u,v).
 * Squaring u*x+v modulo x*x=P*x+Q gives (u*(P*u+2*v), Q*u*u+v*v).
 * A set bit multiplies this pair by x. The final result is u*F(T-1)+v*F(T-2). */
.macro C307_KERNEL name, weighted, predicated=0
.L307_\name:
    bsr rcx,rdi
    mov eax,1
    xor edx,edx
    jmp 3f
1:  mov rsi,rax
    imul rsi,rax
.if \weighted
.L307_square_q_\name:
    imul rsi,r11
    .if (. - .L307_square_q_\name) != 4
    .error "R307 scale template width"
    .endif
.endif
    mov r8,rdx
    imul r8,rdx
    add r8,rsi
.if \weighted
    mov rsi,rax
.L307_square_p_\name:
    imul rsi,r10
    .if (. - .L307_square_p_\name) != 4
    .error "R307 scale template width"
    .endif
    lea rsi,[rsi+rdx*2]
.else
    lea rsi,[rax+rdx*2]
.endif
    imul rax,rsi
.if \weighted
.if \predicated
    mov rsi,rax
.L307_bit_p_\name:
    imul rsi,r10
    .if (. - .L307_bit_p_\name) != 4
    .error "R307 scale template width"
    .endif
    add rsi,r8
    mov rdx,rax
.L307_bit_q_\name:
    imul rdx,r11
    .if (. - .L307_bit_q_\name) != 4
    .error "R307 scale template width"
    .endif
    bt rdi,rcx
    cmovnc rdx,r8
    cmovc rax,rsi
.else
    mov rdx,r8
    bt rdi,rcx
    jnc 3f
    mov rsi,rax
.L307_bit_p_\name:
    imul rsi,r10
    .if (. - .L307_bit_p_\name) != 4
    .error "R307 scale template width"
    .endif
    add rdx,rsi
    xchg rax,rdx
.L307_bit_q_\name:
    imul rdx,r11
    .if (. - .L307_bit_q_\name) != 4
    .error "R307 scale template width"
    .endif
.endif
.else
    lea rsi,[rax+r8]
    mov rdx,r8
    bt rdi,rcx
    cmovc rdx,rax
    cmovc rax,rsi
.endif
3:  dec ecx
    jns 1b
.L307_end_\name:
.endm
.section .rodata
C307_KERNEL unit,0
C307_KERNEL weighted,1
C307_KERNEL cheap,1,1
.section .text

.L307_emit:
    mov dword ptr [rip+c307_used],1
    lea r15,[rip+c294_output]
    /* Normalize dirty upper ABI bits, then compare at the proven width. */
    cmp r14d,1
    jne 1f
    C294_BYTE 0x48
    C294_BYTE 0x63
    C294_BYTE 0xff               /* movsxd rdi,edi */
1:  cmp r14d,4
    jne 2f
    C294_BYTE 0x89
    C294_BYTE 0xff               /* mov edi,edi */
2:  mov eax,[rip+c307_threshold]
    mov edx,0xff               /* cmp rdi,T */
    call .L307_group_imm
    mov eax,0x7d                 /* signed jge */
    cmp r14d,3
    jb 3f
    mov eax,0x73                 /* unsigned jae */
3:  C294_BYTE al
    mov rbx,r15
    inc r15
    C294_BYTE 0x48
    C294_BYTE 0x89
    C294_BYTE 0xf8               /* mov rax,rdi */
    mov rax,[rip+c307_base_m]
    mov edx,0xc0
    call .L307_scale_reg
    mov rax,[rip+c307_base_b]
    test rax,rax
    jz 4f
    mov r13d,64
    mov edx,0x05
    call c297_emit_alu
4:  call .L307_ret
    mov rax,r15
    sub rax,rbx
    dec eax
    mov [rbx],al
    mov eax,[rip+c307_threshold]
    sub eax,2
    jz 5f
    mov edx,0xef               /* sub rdi,T-2 */
    call .L307_group_imm
5:  cmp qword ptr [rip+c307_p],1
    jne .L307_emit_weighted
    cmp qword ptr [rip+c307_q],1
    jne .L307_emit_weighted
    lea rsi,[rip+.L307_unit]
    mov ecx,.L307_end_unit-.L307_unit
    jmp .L307_copy_kernel
.L307_emit_weighted:
    /* Strength-reduce constant multiplications inside the hot kernel.
     * The selected shift/LEA and template IMUL all occupy four bytes. */
    mov rax,[rip+c307_p]
    mov esi,6                   /* RSI destination */
    call .L307_scale_encoding
    mov r8d,eax
    test eax,eax
    jnz 1f
    mov rax,[rip+c307_p]
    mov edx,0xba
    call .L307_weight
1:  mov rax,[rip+c307_q]
    mov esi,6
    call .L307_scale_encoding
    mov r9d,eax
    test eax,eax
    jnz 2f
    mov rax,[rip+c307_q]
    mov edx,0xbb
    call .L307_weight
    jmp 3f
2:  mov rax,[rip+c307_q]
    mov esi,2                   /* second Q site scales RDX */
    call .L307_scale_encoding
    mov r11d,eax
3:  test r8d,r8d
    jz .L307_general_weights
    test r9d,r9d
    jz .L307_general_weights
    /* Both weights fit one shift or LEA. Using conditional moves is
     * inexpensive here and avoids a branch on each bit of the argument. */
    lea rsi,[rip+.L307_cheap]
    mov ecx,.L307_end_cheap-.L307_cheap
    mov rbx,r15
    mov rdi,r15
    rep movsb
    mov r15,rdi
    mov [rbx+.L307_square_p_cheap-.L307_cheap],r8d
    mov [rbx+.L307_bit_p_cheap-.L307_cheap],r8d
    mov [rbx+.L307_square_q_cheap-.L307_cheap],r9d
    mov [rbx+.L307_bit_q_cheap-.L307_cheap],r11d
    jmp .L307_combine
.L307_general_weights:
    lea rsi,[rip+.L307_weighted]
    mov ecx,.L307_end_weighted-.L307_weighted
    mov rbx,r15
    mov rdi,r15
    rep movsb
    mov r15,rdi
    test r8d,r8d
    jz 4f
    mov [rbx+.L307_square_p_weighted-.L307_weighted],r8d
    mov [rbx+.L307_bit_p_weighted-.L307_weighted],r8d
4:  test r9d,r9d
    jz .L307_combine
    mov [rbx+.L307_square_q_weighted-.L307_weighted],r9d
    mov [rbx+.L307_bit_q_weighted-.L307_weighted],r11d
    jmp .L307_combine
.L307_copy_kernel:
    mov rdi,r15
    rep movsb
    mov r15,rdi
.L307_combine:
    mov eax,[rip+c307_threshold]
    sub eax,2
    imul rax,[rip+c307_base_m]
    add rax,[rip+c307_base_b]
    mov rbx,rax                  /* F(T-2) */
    add rax,[rip+c307_base_m]
    mov edx,0xc0
    call .L307_scale_reg
    test rbx,rbx
    jz 6f
    cmp rbx,1
    je 7f
    mov rax,rbx
    mov edx,0xd2                 /* imul rdx,rdx,constant */
    call .L307_scale_reg
7:  C294_BYTE 0x48
    C294_BYTE 0x01
    C294_BYTE 0xd0               /* add rax,rdx */
6:  call .L307_ret
    jmp c303_finish_code
.L307_scale_encoding:
    /* Return the little-endian instruction for x*k in EAX, or zero.
     * RSI's or RDX's register number is in ESI. Require the full coefficient
     * to match before narrowing, including for 64-bit modular arithmetic. */
    cmp rax,2
    jb 9f
    cmp rax,9
    ja 9f
    cmp eax,2
    je 1f
    cmp eax,4
    je 1f
    cmp eax,8
    je 1f
    cmp eax,7
    je 9f
    cmp eax,6
    je 9f
    dec eax                     /* 3,5,9 -> scaled index 2,4,8 */
    bsf ecx,eax
    shl ecx,6
    lea eax,[rsi+rsi*8]
    or ecx,eax
    shl ecx,24
    lea eax,[rsi*8+4]
    shl eax,16
    or eax,0x8d48
    or eax,ecx
    ret
1:  bsf ecx,eax
    shl ecx,24
    lea eax,[rsi+0xe0]          /* register form of SHL, extension /4 */
    shl eax,16
    or eax,0xc148
    or eax,ecx
    ret
9:  xor eax,eax
    ret
.L307_group_imm:
    C294_BYTE 0x48
    cmp eax,127
    ja 1f
    C294_BYTE 0x83
    C294_BYTE dl
    C294_BYTE al
    ret
1:  C294_BYTE 0x81
    C294_BYTE dl
    C294_DWORD eax
    ret
.L307_weight:
    cmp r14d,1
    je 1f
    cmp r14d,4
    je 1f
    mov ecx,eax
    cmp rcx,rax
    jne 2f
1:  C294_BYTE 0x41               /* mov r10d/r11d,imm32 */
    C294_BYTE dl
    C294_DWORD eax
    ret
2:  C294_BYTE 0x49
    C294_BYTE dl
    mov [r15],rax
    add r15,8
    ret
.L307_scale_reg:
    /* EDX selects RAX or RDX. Narrow products only consume low bits. */
    cmp r14d,1
    je 1f
    cmp r14d,4
    jne 2f
1:  movsxd rax,eax
2:  cmp rax,1
    je 6f
    test rax,rax
    jnz 3f
    C294_BYTE 0x31
    C294_BYTE dl                  /* xor eax,eax or edx,edx */
    ret
3:  movsxd rcx,eax
    cmp rcx,rax
    jne 5f
    C294_BYTE 0x48
    movsx ecx,al
    cmp eax,ecx
    jne 4f
    C294_BYTE 0x6b
    C294_BYTE dl
    C294_BYTE al
    ret
4:  C294_BYTE 0x69
    C294_BYTE dl
    C294_DWORD eax
    ret
5:  call c297_literal_rcx
    C294_BYTE 0x48
    C294_BYTE 0x0f
    C294_BYTE 0xaf
    and edx,0xf8
    or edx,1                     /* same destination, RCX source */
    C294_BYTE dl
6:  ret
.L307_ret:
    cmp r14d,2
    je 1f
    cmp r14d,3
    je 1f
    C294_BYTE 0x89
    C294_BYTE 0xc0               /* zero-extend narrow result */
1:  C294_BYTE 0xc3
    ret
