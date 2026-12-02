/* R202: typed, checked unsigned 64-bit <-> IEEE binary64 conversions.
 * Opcode 78: float64u64(u64) -> f64; SSE2 with jammed half-width conversion
 * for high-bit u64 inputs (default MXCSR round-to-nearest-even semantics).
 * Opcode 79: truncu64(f64) -> u64; truncate toward zero, trap 101 for
 * negative, NaN, infinities, or values >= 2^64. -0.0 is valid zero.
 * No runtime library, C, Python, LLVM, FPU stack, AVX, or host helper.
 */
.section .text
ws_float64u64_expr202:
    cmp dword ptr [rip+ws_expect],10
    je .L202_u64_fp_ok
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
.L202_u64_fp_ok:
    mov edi,78
    mov esi,10
    mov edx,3
    jmp ws_float_cast_core189
ws_truncu64_expr202:
    cmp dword ptr [rip+ws_expect],3
    je .L202_fp_u64_ok
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
.L202_fp_u64_ok:
    mov edi,79
    mov esi,3
    mov edx,10
    jmp ws_float_cast_core189

/* Treat the most-significant bit explicitly, so CVTSI2SD never interprets
 * the high half of unsigned u64 as negative. Sticky LSB prevents loss of the
 * tie bit before the second shift; this is specified for default RN-even. */
gen_float64u64_202:
    call emit_load_a_peep
    BYTE 0x48; BYTE 0x85; BYTE 0xc0   /* test rax,rax */
    BYTE 0x0f; BYTE 0x89             /* jns .L202_small */
    push r15
    mov dword ptr [r15],0
    add r15,4
    BYTE 0x48; BYTE 0x89; BYTE 0xc1  /* mov rcx,rax */
    BYTE 0x48; BYTE 0x83; BYTE 0xe1; BYTE 1  /* and rcx,1 */
    BYTE 0x48; BYTE 0xd1; BYTE 0xe8  /* shr rax,1 */
    BYTE 0x48; BYTE 0x09; BYTE 0xc8  /* or rax,rcx */
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2a; BYTE 0xc0 /* cvtsi2sd xmm0,rax */
    BYTE 0xf2; BYTE 0x0f; BYTE 0x58; BYTE 0xc0 /* addsd xmm0,xmm0 */
    BYTE 0xe9                           /* jmp .L202_done */
    push r15
    mov dword ptr [r15],0
    add r15,4
    /* Compile-time patch the forward JNS to the small path. */
    mov rcx,[rsp+8]
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2a; BYTE 0xc0 /* cvtsi2sd xmm0,rax */
    pop rcx                            /* forward JMP patch */
    pop rdx                            /* prior JNS patch */
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0 /* movq rax,xmm0 */
    jmp gen_store

/* Convert a double to u64 after checking the full range. Values in
 * [2^63,2^64) are handled by subtraction and restoration of the high bit. */
gen_truncu64_202:
    call emit_load_a_peep
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc0 /* movq xmm0,rax */
    BYTE 0x66; BYTE 0x0f; BYTE 0xef; BYTE 0xc9 /* pxor xmm1,xmm1: +0.0 */
    BYTE 0x66; BYTE 0x0f; BYTE 0x2e; BYTE 0xc1 /* ucomisd xmm0,xmm1 */
    BYTE 0x0f; BYTE 0x8a                   /* jp trap101 for NaN */
    mov eax,-1
    call record_fixup
    BYTE 0x0f; BYTE 0x82                   /* jb trap101 for x < 0 */
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0xb9                   /* movabs rcx,double(2^64) */
    mov rax,0x43f0000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc9 /* movq xmm1,rcx */
    BYTE 0x66; BYTE 0x0f; BYTE 0x2e; BYTE 0xc1 /* ucomisd xmm0,xmm1 */
    BYTE 0x0f; BYTE 0x83                   /* jae trap101 x >= 2^64 */
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0xb9                   /* movabs rcx,double(2^63) */
    mov rax,0x43e0000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc9 /* movq xmm1,rcx */
    BYTE 0x66; BYTE 0x0f; BYTE 0x2e; BYTE 0xc1 /* ucomisd xmm0,xmm1 */
    BYTE 0x0f; BYTE 0x82                   /* jb .L202_low */
    push r15
    mov dword ptr [r15],0
    add r15,4
    BYTE 0xf2; BYTE 0x0f; BYTE 0x5c; BYTE 0xc1 /* subsd xmm0,xmm1 */
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2c; BYTE 0xc0 /* cvttsd2si rax,xmm0 */
    BYTE 0x48; BYTE 0x0f; BYTE 0xba; BYTE 0xe8; BYTE 63 /* bts rax,63 */
    BYTE 0xe9                               /* jmp .L202_done */
    push r15
    mov dword ptr [r15],0
    add r15,4
    mov rcx,[rsp+8]
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2c; BYTE 0xc0 /* cvttsd2si rax,xmm0 */
    pop rcx
    pop rdx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    jmp gen_store
