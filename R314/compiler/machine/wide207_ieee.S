/* R207: freestanding IEEE binary64 bit operations, exact for all 2^64
 * patterns including signaling/quiet NaNs, signed zero, infinity and
 * subnormals.  No FP arithmetic, MXCSR changes or host math library.
 * Opcode 84 isnan64, 85 isinf64, 86 isfinite64, 87 signbit64,
 * 88 abs64, 89 copysign64.  Source syntax is ordinary builtins.
 * The compiler emits baseline x86-64 integer instructions only.
 */
.section .text
ws207_isnan:
    mov edi,84
    jmp ws207_classify
ws207_isinf:
    mov edi,85
    jmp ws207_classify
ws207_isfinite:
    mov edi,86
    jmp ws207_classify
ws207_signbit:
    mov edi,87
    jmp ws207_classify
ws207_classify:
    mov esi,1                 /* source boolean = i32 */
    mov edx,10                /* argument f64 */
    jmp ws_float_cast_core189
ws207_abs:
    mov edi,88
    mov esi,10
    mov edx,10
    jmp ws_float_cast_core189

ws207_copysign:
    /* Exactly two f64 operands; an ordinary pure binary Machine record. */
    cmp dword ptr [rip+ws_expect],10
    je .L207_expected
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
.L207_expected:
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
    mov edi,89
    mov ecx,10
    call ws_bin
    mov dword ptr [rip+ws_lasttype],10
    mov dword ptr [rip+ws_expect],10
    ret

/* Pure, exact constant evaluation in the verified native Machine pass.
 * This is intentionally integer-only: even signaling NaNs and signed zero
 * retain their exact bit patterns and cannot trigger host FP exceptions. */
r207_fold_ieee_unary:
    cmp r10d,87
    je .L207_fold_sign
    cmp r10d,88
    je .L207_fold_abs
    shl rax,1
    mov rcx,0xffe0000000000000
    cmp r10d,84
    je .L207_fold_nan
    cmp r10d,85
    je .L207_fold_inf
    cmp rax,rcx
    setb al
    movzx eax,al
    ret
.L207_fold_nan:
    cmp rax,rcx
    seta al
    movzx eax,al
    ret
.L207_fold_inf:
    cmp rax,rcx
    sete al
    movzx eax,al
    ret
.L207_fold_sign:
    shr rax,63
    ret
.L207_fold_abs:
    shl rax,1
    shr rax,1
    ret
r207_fold_ieee_binary:
    shl rax,1
    shr rax,1
    shr rdx,63
    shl rdx,63
    or rax,rdx
    ret

/* Compile-time code emitter: RAX contains the f64 bitcarrier.  Magnitude
 * times two is monotonic in the UNSIGNED domain and maps +/-infinity to
 * 0xffe0000000000000. Thus a single compare distinguishes isNaN/Inf/finite
 * without a floating comparison that could raise an invalid exception. */
gen207_classify:
    call emit_load_a_peep
    cmp r10d,87
    je .L207_signbit
    BYTE 0x48; BYTE 0xd1; BYTE 0xe0 /* shl rax,1: clear sign */
    BYTE 0x48; BYTE 0xb9            /* movabs rcx, infinity<<1 */
    mov rax,0xffe0000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x39; BYTE 0xc8 /* cmp rax,rcx */
    /* cmp rax,rcx reads 64-bit unsigned magnitude; don't clobber flags
     * between compare and SETcc. */
    cmp r10d,84
    je .L207_isnan
    cmp r10d,85
    je .L207_isinf
    BYTE 0x0f; BYTE 0x92; BYTE 0xc0 /* setb al: finite */
    jmp .L207_finish
.L207_isnan:
    BYTE 0x0f; BYTE 0x97; BYTE 0xc0 /* seta al: NaN */
    jmp .L207_finish
.L207_isinf:
    BYTE 0x0f; BYTE 0x94; BYTE 0xc0 /* sete al: infinity */
.L207_finish:
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0 /* movzx eax,al */
    jmp gen_store
.L207_signbit:
    BYTE 0x48; BYTE 0xc1; BYTE 0xe8; BYTE 63 /* shr rax,63 */
    jmp gen_store

gen207_abs:
    call emit_load_a_peep
    BYTE 0x48; BYTE 0xd1; BYTE 0xe0 /* shl rax,1 */
    BYTE 0x48; BYTE 0xd1; BYTE 0xe8 /* shr rax,1 */
    jmp gen_store

gen207_copysign:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    BYTE 0x48; BYTE 0xd1; BYTE 0xe0 /* shl rax,1 */
    BYTE 0x48; BYTE 0xd1; BYTE 0xe8 /* shr rax,1: magnitude */
    BYTE 0x48; BYTE 0xc1; BYTE 0xe9; BYTE 63 /* shr rcx,63 */
    BYTE 0x48; BYTE 0xc1; BYTE 0xe1; BYTE 63 /* shl rcx,63 */
    BYTE 0x48; BYTE 0x09; BYTE 0xc8 /* or rax,rcx */
    jmp gen_store
