/* R201: native, typed SSE2 scalar conversion pair.
 *   76 FLOAT64_I64:  i64 -> f64, round using active MXCSR
 *   77 TRUNC_I64:    f64 -> i64, trunc toward zero; NaN/infinities and
 *                      out-of-range values trap status 101.
 * The conversion ABI is INTERNAL bit-carrying GPR and is not an external
 * SysV floating-point ABI. No AVX or libc; no software rounding emulation.
 */
.section .text
ws_float64i64_expr201:
    cmp dword ptr [rip+ws_expect],10
    je .L201_float_compatible
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
.L201_float_compatible:
    mov edi,76
    mov esi,10
    mov edx,2
    jmp ws_float_cast_core189
ws_trunci64_expr201:
    cmp dword ptr [rip+ws_expect],2
    je .L201_trunc_compatible
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
.L201_trunc_compatible:
    mov edi,77
    mov esi,2
    mov edx,10
    jmp ws_float_cast_core189

/* Emit cvtsi2sd xmm0,rax ; movq rax,xmm0 (64-bit signed input). */
gen_float64i64_201:
    call emit_load_a_peep
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2a; BYTE 0xc0
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0
    jmp gen_store

/* cvttsd2si yields INT64_MIN for overflow/NaN, identical to a legitimate
 * result from -2^63. Test this ambiguous sentinel against the exact source
 * double -2^63. Every other ambiguous case must trap; JP rejects NaN.
 * Since the next representable binary64 below -2^63 is >= 2048 away,
 * there are no ambiguous in-range fractional double values to preserve. */
gen_trunci64_201:
    call emit_load_a_peep
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc0  /* movq xmm0,rax */
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2c; BYTE 0xc0  /* cvttsd2si rax,xmm0 */
    BYTE 0x48; BYTE 0xb9                 /* movabs rcx,INT64_MIN */
    mov rax,0x8000000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x39; BYTE 0xc8    /* cmp rax,rcx */
    BYTE 0x0f; BYTE 0x85                /* jne .valid */
    push r15
    mov dword ptr [r15],0
    add r15,4
    BYTE 0x48; BYTE 0xb9                 /* movabs rcx, binary64(-2^63) */
    mov rax,0xc3e0000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc9 /* movq xmm1,rcx */
    BYTE 0x66; BYTE 0x0f; BYTE 0x2e; BYTE 0xc1 /* ucomisd xmm0,xmm1 */
    BYTE 0x0f; BYTE 0x8a                 /* jp trap101 */
    mov eax,-1
    call record_fixup
    BYTE 0x0f; BYTE 0x85                 /* jne trap101 */
    mov eax,-1
    call record_fixup
    pop rcx                              /* assembler-time target location */
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    jmp gen_store
