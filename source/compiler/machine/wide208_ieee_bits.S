/* R208. Bitexact IEEE binary64 successor/predecessor and totalOrder, plus
 * classification and count-leading-zeros builtins. All generated encodings
 * are x86-64-v1 integer instructions: no SSE arithmetic, FENV or libraries.
 * Pure operations are validated by KRMTYP78 and folded only after type/DA
 * verification. For NaN operands stepping returns the original payload
 * bit-for-bit; no FP invalid exception is raised, even for signaling NaNs.
 * These are bitwise nextUp/nextDown and not IEEE nextafter with fenv flags.
 */
.section .text
ws208_nextup:
    mov edi,90
    mov esi,10
    mov edx,10
    jmp ws_float_cast_core189
ws208_nextdown:
    mov edi,91
    mov esi,10
    mov edx,10
    jmp ws_float_cast_core189
ws208_isnormal:
    mov edi,93
    mov esi,1
    mov edx,10
    jmp ws_float_cast_core189
ws208_issubnormal:
    mov edi,94
    mov esi,1
    mov edx,10
    jmp ws_float_cast_core189
ws208_iszero:
    mov edi,95
    mov esi,1
    mov edx,10
    jmp ws_float_cast_core189
ws208_clz32:
    mov edi,96
    mov esi,1
    mov edx,4
    jmp ws_float_cast_core189
ws208_clz64:
    mov edi,97
    mov esi,1
    mov edx,3
    jmp ws_float_cast_core189
ws208_totalorder:
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],10
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],10
    jne fail_bad
    push rax
    mov dil,','
    call ws_char
    mov dword ptr [rip+ws_expect],10
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],10
    jne fail_bad
    push rax
    mov dil,')'
    call ws_char
    pop rdx
    pop rsi
    mov edi,92
    mov ecx,1
    call ws_bin
    mov dword ptr [rip+ws_lasttype],1
    mov dword ptr [rip+ws_expect],1
    ret

/* compiler-only exact bit fact evaluators. */
r208_fold_unary:
    cmp r10d,90
    je .L208_fold_step
    cmp r10d,91
    je .L208_fold_step
    cmp r10d,96
    je .L208_fold_clz
    cmp r10d,97
    je .L208_fold_clz
    shl rax,1
    cmp r10d,95
    je .L208_fold_zero
    cmp r10d,94
    je .L208_fold_subnormal
    mov rcx,0x0020000000000000
    cmp rax,rcx
    setae dl
    mov rcx,0xffe0000000000000
    cmp rax,rcx
    setb al
    and al,dl
    movzx eax,al
    ret
.L208_fold_zero:
    test rax,rax
    setz al
    movzx eax,al
    ret
.L208_fold_subnormal:
    test rax,rax
    setnz dl
    mov rcx,0x0020000000000000
    cmp rax,rcx
    setb al
    and al,dl
    movzx eax,al
    ret
.L208_fold_step:
    mov rdx,rax
    shl rdx,1
    mov rcx,0xffe0000000000000
    cmp rdx,rcx
    ja .L208_fold_end
    cmp r10d,90
    je .L208_fold_up
    test rax,rax
    jz .L208_fold_down_zero
    js .L208_fold_down_negative
    dec rax
    jmp .L208_fold_end
.L208_fold_down_zero:
    mov rax,0x8000000000000001
    jmp .L208_fold_end
.L208_fold_down_negative:
    mov rcx,0xfff0000000000000
    cmp rax,rcx
    je .L208_fold_end
    inc rax
    jmp .L208_fold_end
.L208_fold_up:
    test rdx,rdx
    jz .L208_fold_up_zero
    test rax,rax
    js .L208_fold_up_negative
    mov rcx,0x7ff0000000000000
    cmp rax,rcx
    je .L208_fold_end
    inc rax
    jmp .L208_fold_end
.L208_fold_up_negative:
    dec rax
    jmp .L208_fold_end
.L208_fold_up_zero:
    mov eax,1
.L208_fold_end:
    ret
.L208_fold_clz:
    cmp r10d,96
    jne .L208_fold_clz64
    mov eax,eax
    test eax,eax
    jz .L208_fold_zero32
    bsr eax,eax
    xor eax,31
    ret
.L208_fold_zero32:
    mov eax,32
    ret
.L208_fold_clz64:
    test rax,rax
    jz .L208_fold_zero64
    bsr rax,rax
    xor eax,63
    ret
.L208_fold_zero64:
    mov eax,64
    ret

r208_fold_totalorder:
    mov rcx,0x8000000000000000
    mov r8,rax
    sar r8,63
    or r8,rcx
    xor rax,r8
    mov r8,rdx
    sar r8,63
    or r8,rcx
    xor rdx,r8
    cmp rax,rdx
    setbe al
    movzx eax,al
    ret

/* Emitter helper: compiler-only Jcc rel32 forward patch, without emitting
 * a runtime helper. Called by the compiler, not by the generated program. */
gen208_step:
    call emit_load_a_peep
    BYTE 0x48; BYTE 0x89; BYTE 0xc1      /* mov rcx,rax */
    BYTE 0x48; BYTE 0xd1; BYTE 0xe1      /* shl rcx,1 */
    BYTE 0x48; BYTE 0xba                  /* movabs rdx,2*INF */
    mov rax,0xffe0000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x39; BYTE 0xd1     /* cmp rcx,rdx */
    BYTE 0x0f; BYTE 0x87                  /* ja skip all for NaN */
    push r15
    mov dword ptr [r15],0
    add r15,4
    BYTE 0x48; BYTE 0x8d; BYTE 0x50; BYTE 0xff /* lea rdx,[rax-1] */
    BYTE 0x4c; BYTE 0x8d; BYTE 0x40; BYTE 0x01 /* lea r8,[rax+1] */
    BYTE 0x48; BYTE 0x85; BYTE 0xc0      /* test rax,rax */
    cmp r10d,90
    jne .L208_em_down
    BYTE 0x49; BYTE 0x0f; BYTE 0x49; BYTE 0xd0 /* cmovns rdx,r8 */
    BYTE 0x48; BYTE 0x85; BYTE 0xc9      /* test rcx,rcx */
    BYTE 0x41; BYTE 0xb8; BYTE 1; BYTE 0; BYTE 0; BYTE 0 /* mov r8d,1 */
    BYTE 0x49; BYTE 0x0f; BYTE 0x44; BYTE 0xd0 /* cmovz rdx,r8 */
    BYTE 0x49; BYTE 0xb8                 /* movabs r8,+INF */
    mov rax,0x7ff0000000000000
    mov [r15],rax
    add r15,8
    jmp .L208_em_select
.L208_em_down:
    BYTE 0x49; BYTE 0x0f; BYTE 0x48; BYTE 0xd0 /* cmovs rdx,r8 */
    BYTE 0x48; BYTE 0x85; BYTE 0xc0      /* test rax,rax */
    BYTE 0x49; BYTE 0xb8                  /* movabs r8,-minsub */
    mov rax,0x8000000000000001
    mov [r15],rax
    add r15,8
    BYTE 0x49; BYTE 0x0f; BYTE 0x44; BYTE 0xd0 /* cmovz rdx,r8 */
    BYTE 0x49; BYTE 0xb8                  /* movabs r8,-INF */
    mov rax,0xfff0000000000000
    mov [r15],rax
    add r15,8
.L208_em_select:
    BYTE 0x4c; BYTE 0x39; BYTE 0xc0      /* cmp rax,r8 */
    BYTE 0x48; BYTE 0x0f; BYTE 0x44; BYTE 0xd0 /* cmove rdx,rax */
    BYTE 0x48; BYTE 0x89; BYTE 0xd0      /* mov rax,rdx */
    /* Compiler patch jumps over any changes for NaNs; the original RAX
     * was never touched by the emitted instruction sequence before here. */
    pop rcx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    jmp gen_store

gen208_totalorder:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    BYTE 0x49; BYTE 0xb8                  /* movabs r8, signbit */
    mov rax,0x8000000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x89; BYTE 0xc2       /* mov rdx,rax */
    BYTE 0x48; BYTE 0xc1; BYTE 0xfa; BYTE 63 /* sar rdx,63 */
    BYTE 0x4c; BYTE 0x09; BYTE 0xc2       /* or rdx,r8 */
    BYTE 0x48; BYTE 0x31; BYTE 0xd0       /* xor rax,rdx */
    BYTE 0x48; BYTE 0x89; BYTE 0xca       /* mov rdx,rcx */
    BYTE 0x48; BYTE 0xc1; BYTE 0xfa; BYTE 63
    BYTE 0x4c; BYTE 0x09; BYTE 0xc2
    BYTE 0x48; BYTE 0x31; BYTE 0xd1       /* xor rcx,rdx */
    BYTE 0x48; BYTE 0x39; BYTE 0xc8       /* cmp rax,rcx */
    BYTE 0x0f; BYTE 0x96; BYTE 0xc0       /* setbe al */
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0       /* movzx eax,al */
    jmp gen_store

gen208_classify:
    call emit_load_a_peep
    BYTE 0x48; BYTE 0xd1; BYTE 0xe0       /* shl rax,1 */
    cmp r10d,95
    je .L208_em_zero
    BYTE 0x48; BYTE 0xb9                 /* movabs rcx,minnormal<<1 */
    mov rax,0x0020000000000000
    mov [r15],rax
    add r15,8
    cmp r10d,93
    jne .L208_em_sub
    BYTE 0x48; BYTE 0x39; BYTE 0xc8       /* cmp rax,rcx */
    BYTE 0x0f; BYTE 0x93; BYTE 0xc2       /* setae dl */
    BYTE 0x48; BYTE 0xb9                 /* movabs rcx,INF<<1 */
    mov rax,0xffe0000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x39; BYTE 0xc8
    BYTE 0x0f; BYTE 0x92; BYTE 0xc0       /* setb al */
    jmp .L208_em_join
.L208_em_sub:
    BYTE 0x48; BYTE 0x85; BYTE 0xc0       /* test rax,rax */
    BYTE 0x0f; BYTE 0x95; BYTE 0xc2       /* setnz dl */
    BYTE 0x48; BYTE 0x39; BYTE 0xc8
    BYTE 0x0f; BYTE 0x92; BYTE 0xc0       /* setb al */
.L208_em_join:
    BYTE 0x20; BYTE 0xd0                 /* and al,dl */
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
    jmp gen_store
.L208_em_zero:
    BYTE 0x48; BYTE 0x85; BYTE 0xc0
    BYTE 0x0f; BYTE 0x94; BYTE 0xc0
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
    jmp gen_store

gen208_clz:
    call emit_load_a_peep
    cmp r10d,96
    je .L208_em_clz32
    BYTE 0x48; BYTE 0x0f; BYTE 0xbd; BYTE 0xc0 /* bsr rax,rax */
    jmp .L208_em_clz_tail64
.L208_em_clz32:
    BYTE 0x0f; BYTE 0xbd; BYTE 0xc0      /* bsr eax,eax */
.L208_em_clz_tail64:
    BYTE 0x75; BYTE 0x07                  /* jnz nonzero: skip MOV+JMP */
    BYTE 0xb8                             /* mov eax,width */
    mov eax,64
    cmp r10d,96
    jne .L208_em_clz_width
    mov eax,32
.L208_em_clz_width:
    DWORD_EAX
    BYTE 0xeb; BYTE 0x03                  /* skip xor */
    BYTE 0x83; BYTE 0xf0                  /* xor eax,width-1 */
    mov eax,63
    cmp r10d,96
    jne .L208_em_clz_nonzero
    mov eax,31
.L208_em_clz_nonzero:
    BYTE al
    jmp gen_store

/* R208 native fenv: MXCSR controls + exception flags, no libc/PLT.  The
 * low six sticky bits are returned in x86 architectural order. For RC the
 * bit order is 0 nearest-even, 1 down, 2 up, 3 toward zero. Only RC[14:13]
 * is modified by fpsetround; all other control and sticky bits are left
 * untouched. On malformed rounding selector the program traps status 101.
 */
ws208_fpgetround:
    mov edi,98
    jmp ws208_fpenv_noargs
ws208_fpflags:
    mov edi,100
    jmp ws208_fpenv_noargs
ws208_fpclearflags:
    mov edi,101
ws208_fpenv_noargs:
    push rdi
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
    mov dil,'('
    call ws_char
    mov dil,')'
    call ws_char
    mov edi,1
    call ws_newreg
    push rax
    mov esi,eax
    pop rax
    pop rdi
    push rax
    xor edx,edx
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rax
    mov dword ptr [rip+ws_lasttype],1
    mov dword ptr [rip+ws_expect],1
    ret
ws208_fpsetround:
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
    mov edi,99
    mov esi,1
    mov edx,1
    jmp ws_float_cast_core189

gen208_fpgetround:
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 16 /* sub rsp,16 */
    BYTE 0x0f; BYTE 0xae; BYTE 0x1c; BYTE 0x24 /* stmxcsr [rsp] */
    BYTE 0x8b; BYTE 0x04; BYTE 0x24  /* mov eax,[rsp] */
    BYTE 0xc1; BYTE 0xe8; BYTE 13   /* shr eax,13 */
    BYTE 0x83; BYTE 0xe0; BYTE 3   /* and eax,3 */
    BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 16 /* add rsp,16 */
    jmp gen_store

gen208_fpsetround:
    call emit_load_a_peep
    BYTE 0x83; BYTE 0xf8; BYTE 3    /* cmp eax,3 */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup             /* ja status 101 */
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 16
    BYTE 0x0f; BYTE 0xae; BYTE 0x1c; BYTE 0x24
    BYTE 0x8b; BYTE 0x0c; BYTE 0x24  /* mov ecx,[rsp] */
    BYTE 0x89; BYTE 0xca             /* mov edx,ecx */
    BYTE 0xc1; BYTE 0xea; BYTE 13  /* shr edx,13 */
    BYTE 0x83; BYTE 0xe2; BYTE 3   /* and edx,3 */
    BYTE 0x81; BYTE 0xe1          /* and ecx,0xffff9fff */
    mov eax,0xffff9fff
    DWORD_EAX
    BYTE 0xc1; BYTE 0xe0; BYTE 13  /* shl eax,13 */
    BYTE 0x09; BYTE 0xc1            /* or ecx,eax */
    BYTE 0x89; BYTE 0x0c; BYTE 0x24 /* mov [rsp],ecx */
    BYTE 0x0f; BYTE 0xae; BYTE 0x14; BYTE 0x24 /* ldmxcsr [rsp] */
    BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 16
    BYTE 0x89; BYTE 0xd0            /* mov eax,edx */
    jmp gen_store

gen208_fpflags:
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 16
    BYTE 0x0f; BYTE 0xae; BYTE 0x1c; BYTE 0x24
    BYTE 0x8b; BYTE 0x04; BYTE 0x24
    BYTE 0x83; BYTE 0xe0; BYTE 63
    BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 16
    jmp gen_store

gen208_fpclearflags:
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 16
    BYTE 0x0f; BYTE 0xae; BYTE 0x1c; BYTE 0x24
    BYTE 0x8b; BYTE 0x04; BYTE 0x24  /* mov eax,[rsp] */
    BYTE 0x89; BYTE 0xc2            /* mov edx,eax */
    BYTE 0x83; BYTE 0xe2; BYTE 63  /* and edx,63 */
    BYTE 0x83; BYTE 0xe0; BYTE 0xc0 /* and eax,-64 */
    BYTE 0x89; BYTE 0x04; BYTE 0x24
    BYTE 0x0f; BYTE 0xae; BYTE 0x14; BYTE 0x24
    BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 16
    BYTE 0x89; BYTE 0xd0
    jmp gen_store
