/* R193 — explicit 64-bit native buffer extents and indexed operations.
 * Native Machine opcodes:
 *  67 buf64(i64)->buffer             signed nonnegative length
 *  68 buflen64(buffer)->i64
 *  69 get64(buffer,i64)->i32
 *  70 set64(buffer,i64,i32)->i32     side effect, returns 0
 *  71 subbuf64(buffer,i64,i64)->buffer, 16-byte pooled descriptor
 *  72 fillbuf64(buffer,i32,i64)->i64
 *  73 copybuf64(buffer,buffer,i64)->i64, memmove direction
 * All indices and lengths are verified at runtime and no legacy i32
 * operation may treat a negative number as a large unsigned index.
 * Length stays a full u64 header, but constructor permits <=INT64_MAX-8.
 * Linux mmap is used, no host runtime/VM, and sparse mappings do not
 * promise that this physical memory can be committed or touched.
 */
.section .text

/* Source parser functions. */
ws_buf_new193:
    /* The expression's caller validates its final type. Avoid rejecting
     * this operand prematurely in a comparison expecting bool/i32. */
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],2
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],2
    jne fail_bad
    push rax
    mov dil,')'
    call ws_char
    mov edi,9
    call ws_newreg
    pop rdx
    push rax
    mov esi,eax
    mov edi,67
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rax
    mov dword ptr [rip+ws_lasttype],9
    ret

ws_buflen193:
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    push rax
    mov dil,')'
    call ws_char
    mov edi,2
    call ws_newreg
    pop rdx
    push rax
    mov esi,eax
    mov edi,68
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rax
    mov dword ptr [rip+ws_lasttype],2
    ret

ws_buf_get193:
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    push rax
    mov dil,','
    call ws_char
    mov dword ptr [rip+ws_expect],2
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],2
    jne fail_bad
    push rax
    mov dil,')'
    call ws_char
    pop rdx
    pop rsi
    mov edi,69
    mov ecx,1
    call ws_bin
    mov dword ptr [rip+ws_lasttype],1
    ret

/* edi opcode. Source 2nd and 3rd operands depend on operation.
 * set64: (buf,i64,i32)->i32; subbuf64: (buf,i64,i64)->buffer;
 * fillbuf64: (buf,i32,i64)->i64; copybuf64: (buf,buf,i64)->i64. */
ws_buf_three193:
    push rbp
    mov rbp,rsp
    sub rsp,32
    mov [rbp-4],edi
    mov edi,1
    cmp dword ptr [rbp-4],71
    jne .not_view
    mov edi,9
    jmp .opened_result
.not_view:
    cmp dword ptr [rbp-4],70
    je .opened_result
    mov edi,2
.opened_result:
    /* Result tags are checked after expression parsing, including calls. */
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    mov [rbp-8],eax
    mov dil,','
    call ws_char
    mov eax,[rbp-4]
    mov edi,2
    cmp eax,72
    je .second_i32
    cmp eax,73
    je .second_buffer
    jmp .second_ready
.second_i32:
    mov edi,1
    jmp .second_ready
.second_buffer:
    mov edi,9
.second_ready:
    mov [rbp-20],edi
    mov [rip+ws_expect],edi
    call ws_expr
    mov ecx,[rbp-20]
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    mov [rbp-12],eax
    mov dil,','
    call ws_char
    mov edi,2
    cmp dword ptr [rbp-4],70
    jne .third_ready
    mov edi,1
.third_ready:
    mov [rbp-24],edi
    mov [rip+ws_expect],edi
    call ws_expr
    mov ecx,[rbp-24]
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    mov [rbp-16],eax
    mov dil,')'
    call ws_char
    mov edi,2
    cmp dword ptr [rbp-4],70
    jne .result_view
    mov edi,1
    jmp .result_ready
.result_view:
    cmp dword ptr [rbp-4],71
    jne .result_ready
    mov edi,9
.result_ready:
    call ws_newreg
    push rax
    mov esi,eax
    mov edx,[rbp-8]
    mov ecx,[rbp-12]
    mov r8d,[rbp-16]
    mov edi,[rbp-4]
    call ws_emit
    pop rax
    mov ecx,2
    cmp dword ptr [rbp-4],70
    jne .last_view
    mov ecx,1
    jmp .last_ready
.last_view:
    cmp dword ptr [rbp-4],71
    jne .last_ready
    mov ecx,9
.last_ready:
    mov [rip+ws_lasttype],ecx
    leave
    ret

/* Compile-time emission helper: positive or zero signed i64 length in RAX;
 * permit only sizes with no signed overflow on the eight-byte header. */
gen_buf_new193:
    movzx edi,word ptr [r14+3]
    call emit_load_rax
    BYTE 0x48; BYTE 0x85; BYTE 0xc0  /* test rax,rax */
    BYTE 0x0f; BYTE 0x88
    mov eax,-1
    call record_fixup                    /* reject negatives */
    /* mov rsi,rax; add rsi,8; js trap. Nonnegative RAX and negative
     * final size imply signed overflow above INT64_MAX-8. */
    BYTE 0x48; BYTE 0x89; BYTE 0xc6
    BYTE 0x48; BYTE 0x83; BYTE 0xc6; BYTE 8
    BYTE 0x0f; BYTE 0x88
    mov eax,-1
    call record_fixup
    jmp gen_buf_map193

/* Shared safe mmap body. RAX=buffer len, RSI=len+8. */
gen_buf_map193:
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 0x10  /* sub rsp,16 */
    BYTE 0x48; BYTE 0x89; BYTE 0x04; BYTE 0x24  /* mov [rsp],rax */
    BYTE 0x31; BYTE 0xff                     /* xor edi,edi */
    BYTE 0xba; BYTE 3; BYTE 0; BYTE 0; BYTE 0
    BYTE 0x41; BYTE 0xba; BYTE 0x22; BYTE 0; BYTE 0; BYTE 0
    BYTE 0x45; BYTE 0x31; BYTE 0xc0
    BYTE 0x45; BYTE 0x31; BYTE 0xc9
    BYTE 0xb8; BYTE 9; BYTE 0; BYTE 0; BYTE 0
    BYTE 0x0f; BYTE 0x05                     /* syscall mmap */
    BYTE 0x48; BYTE 0x85; BYTE 0xc0
    BYTE 0x0f; BYTE 0x88
    mov eax,-1
    call record_fixup
    jmp gen_buf_root213  /* revocable owner descriptor */

gen_buflen193:
    call emit_load_a_peep
    call gen_buf_resolve191
    BYTE 0x4c; BYTE 0x89; BYTE 0xc8 /* mov rax,r9 */
    jmp gen_store

gen_bufget193:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    /* unsigned capacity check also rejects negative i64 indices */
    call gen_buf_guard193
    BYTE 0x0f; BYTE 0xb6; BYTE 0x04; BYTE 0x08
    jmp gen_store

gen_bufset193:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    movzx edi,word ptr [r14+7]
    call emit_load_rdx189
    call gen_buf_guard193
    BYTE 0x81; BYTE 0xfa; BYTE 255; BYTE 0; BYTE 0; BYTE 0
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    BYTE 0x88; BYTE 0x14; BYTE 0x08
    BYTE 0x31; BYTE 0xc0
    jmp gen_store

/* rax handle; rcx unsigned i64 index; r9 length after resolve. */
gen_buf_guard193:
    call gen_buf_resolve191
    BYTE 0x4c; BYTE 0x39; BYTE 0xc9 /* cmp rcx,r9 */
    BYTE 0x0f; BYTE 0x83
    mov eax,-1
    call record_fixup
    ret

/* Same bits as 191, but all offset+length operands are validated as
 * signed 64-bit by unsigned comparisons against <=INT64_MAX-8 extent. */
gen_bufslice193:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    movzx edi,word ptr [r14+7]
    call emit_load_rdx189
    jmp gen_bufslice191_core

/* Legacy and wide bulk fill share the verified bounds/byte checks. */
gen_buffill193:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    movzx edi,word ptr [r14+7]
    call emit_load_rdx189
    call gen_buf_check64_193
    BYTE 0x81; BYTE 0xf9; BYTE 255; BYTE 0; BYTE 0; BYTE 0
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0x89; BYTE 0xc7
    BYTE 0x88; BYTE 0xc8
    BYTE 0x48; BYTE 0x89; BYTE 0xd1
    BYTE 0xfc
    BYTE 0xf3; BYTE 0xaa
    BYTE 0x48; BYTE 0x89; BYTE 0xd0  /* 64-bit full count return */
    jmp gen_store

gen_bufcopy193:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    movzx edi,word ptr [r14+7]
    call emit_load_rdx189
    call gen_buf_check64_193
    call gen_buf_resolve_rcx191
    BYTE 0x4c; BYTE 0x39; BYTE 0xca
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0x89; BYTE 0xc7
    BYTE 0x48; BYTE 0x89; BYTE 0xce
    BYTE 0x48; BYTE 0x89; BYTE 0xd1
    /* length<=INT64_MAX-8, so source+length cannot wrap within valid
     * mmap allocation. Do not reverse zero-count transfers. */
    BYTE 0x48; BYTE 0x39; BYTE 0xf7
    BYTE 0x76; BYTE 0x19
    BYTE 0x4c; BYTE 0x8d; BYTE 0x04; BYTE 0x0e
    BYTE 0x4c; BYTE 0x39; BYTE 0xc7
    BYTE 0x73; BYTE 0x10
    BYTE 0x48; BYTE 0x8d; BYTE 0x7c; BYTE 0x0f; BYTE 0xff
    BYTE 0x48; BYTE 0x8d; BYTE 0x74; BYTE 0x0e; BYTE 0xff
    BYTE 0xfd
    BYTE 0xf3; BYTE 0xa4
    BYTE 0xfc
    BYTE 0xeb; BYTE 0x03
    BYTE 0xfc
    BYTE 0xf3; BYTE 0xa4
    BYTE 0x48; BYTE 0x89; BYTE 0xd0
    jmp gen_store

gen_buf_check64_193:
    call gen_buf_resolve191
    BYTE 0x4c; BYTE 0x39; BYTE 0xca /* cmp rdx,r9 */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    ret

/* 74/75: wide lengths for Linux read(0) and write(1). The kernel limits one
 * transfer to MAX_RW_COUNT=0x7ffff000, so cap explicitly and return the
 * actual signed result (bytes transferred, zero EOF, or negative errno).
 * No hidden repeated syscalls, preserving partial transfer semantics. */
ws_buf_io193:
    push rbp
    mov rbp,rsp
    sub rsp,32
    mov [rbp-4],edi
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    mov [rbp-8],eax
    mov dil,','
    call ws_char
    mov dword ptr [rip+ws_expect],2
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],2
    jne fail_bad
    mov [rbp-12],eax
    mov dil,')'
    call ws_char
    mov edi,2
    call ws_newreg
    push rax
    mov esi,eax
    mov edx,[rbp-8]
    mov ecx,[rbp-12]
    mov edi,[rbp-4]
    xor r8d,r8d
    call ws_emit
    pop rax
    mov dword ptr [rip+ws_lasttype],2
    leave
    ret

gen_bufread193:
    xor r11d,r11d
    jmp gen_bufio193
gen_bufwrite193:
    mov r11d,1
gen_bufio193:
    push r11
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    call gen_buf_resolve191
    BYTE 0x4c; BYTE 0x39; BYTE 0xc9 /* cmp rcx,r9 */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0x89; BYTE 0xc6 /* mov rsi,rax */
    BYTE 0x48; BYTE 0x89; BYTE 0xca /* mov rdx,rcx */
    BYTE 0x48; BYTE 0x81; BYTE 0xfa; BYTE 0x00; BYTE 0xf0; BYTE 0xff; BYTE 0x7f
    BYTE 0x76; BYTE 0x07             /* jbe within MAX_RW_COUNT */
    BYTE 0x48; BYTE 0xc7; BYTE 0xc2; BYTE 0x00; BYTE 0xf0; BYTE 0xff; BYTE 0x7f
    pop r11
    mov eax,r11d
    BYTE 0xb8; DWORD_EAX
    BYTE 0xbf; DWORD_EAX
    BYTE 0x0f; BYTE 0x05                 /* syscall */
    /* Interrupted without transferring bytes: retry in place.  The
     * two 5-byte MOV imm32 sysno/fd instructions plus 2-byte syscall,
     * 3-byte compare and 2-byte JE form a fixed 17-byte loop.  A short
     * backwards jump avoids a relocation or runtime support routine.
     * Preserve ordinary partial transfer / EOF / -errno semantics. */
    BYTE 0x83; BYTE 0xf8; BYTE 0xfc   /* cmp eax,-EINTR */
    BYTE 0x74; BYTE 0xef              /* je -17 (syscall setup) */
    jmp gen_store
