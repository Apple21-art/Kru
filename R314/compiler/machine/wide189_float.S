/* R189: first-class f64 in the native source subset.
 * f64bits(u64) reinterprets exact IEEE-754 bits; bits64(f64) is the inverse;
 * float64(i32) performs signed integer -> f64 conversion using SSE2.
 * Internal Machine values retain f64 bits in integer carriers; R205 uses
 * SysV XMM registers at typed function call/return boundaries.
 * This intentionally does not claim general decimal-to-binary literal parsing.
 */
.section .text
ws_f64bits_expr189:
    cmp dword ptr [rip+ws_expect],10
    je .f64bits_ok
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
.f64bits_ok:
    mov edi,55
    mov esi,10
    mov edx,3
    jmp ws_float_cast_core189
ws_bits64_expr189:
    cmp dword ptr [rip+ws_expect],3
    je .bits64_ok
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
.bits64_ok:
    mov edi,55
    mov esi,3
    mov edx,10
    jmp ws_float_cast_core189
ws_float64_expr189:
    cmp dword ptr [rip+ws_expect],10
    je .float64_ok
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
.float64_ok:
    mov edi,56
    mov esi,10
    mov edx,1
    jmp ws_float_cast_core189
ws_float_cast_core189:
    push rbp
    mov rbp,rsp
    sub rsp,32
    mov [rbp-8],edi     /* opcode */
    mov [rbp-12],esi    /* result tag */
    mov [rbp-16],edx    /* arg tag */
    mov dil,'('
    call ws_char
    mov eax,[rbp-16]
    mov [rip+ws_expect],eax
    call ws_expr
    mov ecx,[rbp-16]
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    mov [rbp-24],eax
    mov dil,')'
    call ws_char
    mov edi,[rbp-12]
    call ws_newreg
    mov esi,eax
    mov edx,[rbp-24]
    mov edi,[rbp-8]
    xor ecx,ecx
    /* Legacy raw sqrtbits opcode has a canonical repeated source in b;
     * all other cast/classification intrinsics keep b=0. */
    cmp edi,61
    jne .L218_no_sqrt_b
    mov ecx,edx
.L218_no_sqrt_b:
    xor r8d,r8d
    push rsi
    call ws_emit
    pop rax
    mov ecx,[rbp-12]
    mov [rip+ws_lasttype],ecx
    mov [rip+ws_expect],ecx
    leave
    ret

/* On arrival from the regular typed comparator: r9d is the operator
 * including bit 8 for a two-byte <=, >= or !=; ESI/EDX are f64 registers.
 * Ordered IEEE comparisons reject NaN as true, including <=/>=. */
ws_compare_f64_189:
    mov eax,r9d
    and eax,255
    cmp eax,'='
    je .fc_eq
    cmp eax,'!'
    je .fc_eq
    cmp eax,'<'
    je .fc_less
    cmp eax,'>'
    je .fc_greater
    jmp fail_bad
.fc_eq:
    mov edi,57
    jmp .fc_emit
.fc_less:
    test r9d,0x100
    jz .fc_lt
    mov edi,59                  /* f64 <= */
    jmp .fc_clear_flag
.fc_greater:
    xchg esi,edx
    test r9d,0x100
    jz .fc_lt
    mov edi,59                  /* f64 >=, operands swapped */
.fc_clear_flag:
    xor r9d,r9d                /* direct ordered comparison, not inversion */
    jmp .fc_emit
.fc_lt:
    mov edi,58
.fc_emit:
    push r9
    mov ecx,1
    call ws_bin
    pop r9
    test r9d,0x100
    jz .fc_done
    /* Only != arrives with inversion still enabled. */
    push rax
    mov edi,1
    xor esi,esi
    call ws_const
    mov edx,eax
    pop rsi
    mov edi,14
    mov ecx,1
    call ws_bin
.fc_done:
    mov dword ptr [rip+ws_lasttype],1
    ret

/* Native x86 emitter. No AVX instructions; all floating operations use
 * SSE2 guaranteed by the x86-64 baseline. */
gen_f64_cast189:
    call emit_load_a_peep
    jmp gen_store

gen_f64_from_i32_189:
    call emit_load_a_peep
    BYTE 0xf2; BYTE 0x0f; BYTE 0x2a; BYTE 0xc0  /* cvtsi2sd xmm0,eax */
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0 /* movq rax,xmm0 */
    jmp gen_store

gen_f64_cmp189:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    call r218_emit_xmm0_from_rax /* reuse prior math result when legal */
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc9 /* movq xmm1,rcx */
    BYTE 0x66; BYTE 0x0f; BYTE 0x2e; BYTE 0xc1  /* ucomisd xmm0,xmm1 */
    BYTE 0x0f; BYTE 0x9b; BYTE 0xc2  /* setnp dl (not unordered) */
    cmp r10d,57
    je .fc_emit_eq
    cmp r10d,58
    je .fc_emit_lt
    BYTE 0x0f; BYTE 0x96; BYTE 0xc0  /* setbe al */
    jmp .fc_finalize
.fc_emit_eq:
    BYTE 0x0f; BYTE 0x94; BYTE 0xc0  /* sete al */
    jmp .fc_finalize
.fc_emit_lt:
    BYTE 0x0f; BYTE 0x92; BYTE 0xc0  /* setb al */
.fc_finalize:
    BYTE 0x20; BYTE 0xd0               /* and al,dl */
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0    /* movzx eax,al */
    jmp gen_store
