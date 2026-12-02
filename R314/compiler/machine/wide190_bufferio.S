/* R190: first-party, assembly-native buffer length and bulk console I/O.
 * Native KRMAC178 opcodes:
 *   60: len(buffer) -> i32
 *   62: readbuf(buffer, i32 count) -> i32 bytes read, 0 EOF, -errno
 *   63: writebuf(buffer, i32 count) -> i32 bytes written, -errno
 * Check counts BEFORE entering the kernel. No libc, allocator, VM or
 * non-baseline x86 instructions. Count may be 0. Partial writes are reported,
 * not silently retried. There is no ownership transfer of the buffer.
 */
.section .text
ws_buflen_expr190:
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    push rax
    mov dil,')'
    call ws_char
    mov edi,1
    call ws_newreg
    mov esi,eax
    pop rdx
    push rax
    mov edi,60
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rax
    mov dword ptr [rip+ws_lasttype],1
    ret
ws_rwbuf_expr190:
    push rbp
    mov rbp,rsp
    sub rsp,32
    mov dword ptr [rbp-4],edi
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    mov dword ptr [rbp-8],eax
    mov dil,','
    call ws_char
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    mov dword ptr [rbp-12],eax
    mov dil,')'
    call ws_char
    mov edi,1
    call ws_newreg
    push rax
    mov esi,eax
    mov edx,dword ptr [rbp-8]
    mov ecx,dword ptr [rbp-12]
    mov edi,dword ptr [rbp-4]
    xor r8d,r8d
    call ws_emit
    pop rax
    mov dword ptr [rip+ws_lasttype],1
    leave
    ret

/* Generator: RAX=buffer handle from a typed SSA value; no raw pointer casts. */
gen_buflen190:
    call emit_load_a_peep
    call gen_buf_resolve191
    /* Avoid truncating a large length into a misleading i32. */
    BYTE 0x49; BYTE 0x81; BYTE 0xf9
    mov eax,2147483647
    DWORD_EAX                         /* cmp r9,INT32_MAX */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    BYTE 0x44; BYTE 0x89; BYTE 0xc8   /* mov eax,r9d */
    jmp gen_store

gen_bufread190:
    xor r11d,r11d                    /* read(0, ...) */
    jmp gen_bufio190
gen_bufwrite190:
    mov r11d,1                       /* write(1, ...) */
    jmp gen_bufio190
gen_bufio190:
    push r11                         /* helper may clobber scratch */
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    BYTE 0x81; BYTE 0xf9; BYTE 0xff; BYTE 0xff; BYTE 0xff; BYTE 0x7f
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup                 /* legacy i32 count must be >= 0 */
    /* Same non-null and bounds check as get/set, but count == len is valid. */
    call gen_buf_resolve191
    BYTE 0x4c; BYTE 0x39; BYTE 0xc9  /* cmp rcx,r9 */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    /* Avoid relying on RCX after syscall: kernel clobbers it. */
    BYTE 0x48; BYTE 0x89; BYTE 0xc6      /* mov rsi,rax */
    BYTE 0x89; BYTE 0xca                 /* mov edx,ecx */
    pop r11
    mov eax,r11d                          /* compile-time syscall/fd constant */
    BYTE 0xb8; DWORD_EAX                 /* mov eax,0 or 1 */
    BYTE 0xbf; DWORD_EAX                 /* mov edi,0 or 1 */
    BYTE 0x0f; BYTE 0x05                 /* syscall */
    /* Interrupted without transferring bytes: retry in place.  The
     * two 5-byte MOV imm32 sysno/fd instructions plus 2-byte syscall,
     * 3-byte compare and 2-byte JE form a fixed 17-byte loop.  A short
     * backwards jump avoids a relocation or runtime support routine.
     * Preserve ordinary partial transfer / EOF / -errno semantics. */
    BYTE 0x83; BYTE 0xf8; BYTE 0xfc   /* cmp eax,-EINTR */
    BYTE 0x74; BYTE 0xef              /* je -17 (syscall setup) */
    jmp gen_store

/* Prefix bulk-memory operations. Byte count and bytes are checked; the
 * existing opaque handle type prohibits integer-to-pointer forging. */
ws_bulk3_expr190:
    push rbp
    mov rbp,rsp
    sub rsp,32
    mov dword ptr [rbp-4],edi
    cmp dword ptr [rbp-4],66
    je .bulk_require_buffer
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
    jmp .bulk_open
.bulk_require_buffer:
    cmp dword ptr [rip+ws_expect],9
    jne fail_bad
.bulk_open:
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    mov dword ptr [rbp-8],eax
    mov dil,','
    call ws_char
    mov eax,dword ptr [rbp-4]
    cmp eax,65
    je .bulk_copy_second
    mov dword ptr [rip+ws_expect],1
    jmp .bulk_second
.bulk_copy_second:
    mov dword ptr [rip+ws_expect],9
.bulk_second:
    call ws_expr
    mov ecx,dword ptr [rip+ws_expect]
    cmp ecx,dword ptr [rip+ws_lasttype]
    jne fail_bad
    mov dword ptr [rbp-12],eax
    mov dil,','
    call ws_char
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    mov dword ptr [rbp-16],eax
    mov dil,')'
    call ws_char
    mov edi,1
    cmp dword ptr [rbp-4],66
    jne .bulk_result_type
    mov edi,9
.bulk_result_type:
    call ws_newreg
    push rax
    mov esi,eax
    mov edx,dword ptr [rbp-8]
    mov ecx,dword ptr [rbp-12]
    mov r8d,dword ptr [rbp-16]
    mov edi,dword ptr [rbp-4]
    call ws_emit
    pop rax
    mov r10d,1
    cmp dword ptr [rbp-4],66
    jne .bulk_last_type
    mov r10d,9
.bulk_last_type:
    mov dword ptr [rip+ws_lasttype],r10d
    leave
    ret

/* fillbuf/copybuf return the number of bytes processed. R191 views can
 * overlap inside one allocation, so copybuf uses memmove-style direction
 * selection after validating both extents. subbuf returns a typed view. */
gen_buffill190:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    movzx edi,word ptr [r14+7]
    call emit_load_rdx189
    call gen_buf_check3_190
    BYTE 0x81; BYTE 0xf9; BYTE 0xff; BYTE 0; BYTE 0; BYTE 0 /* cmp ecx,255 */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0x89; BYTE 0xc7            /* mov rdi,rax */
    BYTE 0x88; BYTE 0xc8                       /* mov al,cl */
    BYTE 0x48; BYTE 0x89; BYTE 0xd1            /* mov rcx,rdx */
    BYTE 0xfc                                  /* cld */
    BYTE 0xf3; BYTE 0xaa                       /* rep stosb */
    BYTE 0x89; BYTE 0xd0                       /* mov eax,edx */
    jmp gen_store

gen_bufcopy190:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    movzx edi,word ptr [r14+7]
    call emit_load_rdx189
    call gen_buf_check3_190
    call gen_buf_resolve_rcx191
    BYTE 0x4c; BYTE 0x39; BYTE 0xca /* cmp rdx,r9 */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0x89; BYTE 0xc7 /* mov rdi,rax */
    BYTE 0x48; BYTE 0x89; BYTE 0xce /* mov rsi,rcx */
    BYTE 0x48; BYTE 0x89; BYTE 0xd1 /* mov rcx,rdx */
    /* Overlap-aware memmove. If destination is inside source range, reverse. */
    BYTE 0x48; BYTE 0x39; BYTE 0xf7   /* cmp rdi,rsi */
    BYTE 0x76; BYTE 0x19             /* jbe forward */
    BYTE 0x4c; BYTE 0x8d; BYTE 0x04; BYTE 0x0e /* lea r8,[rsi+rcx] */
    BYTE 0x4c; BYTE 0x39; BYTE 0xc7  /* cmp rdi,r8 */
    BYTE 0x73; BYTE 0x10             /* jae forward */
    BYTE 0x48; BYTE 0x8d; BYTE 0x7c; BYTE 0x0f; BYTE 0xff /* lea rdi,[rdi+rcx-1] */
    BYTE 0x48; BYTE 0x8d; BYTE 0x74; BYTE 0x0e; BYTE 0xff /* lea rsi,[rsi+rcx-1] */
    BYTE 0xfd                       /* std */
    BYTE 0xf3; BYTE 0xa4            /* rep movsb backward */
    BYTE 0xfc                       /* cld */
    BYTE 0xeb; BYTE 0x03            /* jmp done */
    BYTE 0xfc                       /* forward: cld */
    BYTE 0xf3; BYTE 0xa4            /* rep movsb forward */
    BYTE 0x89; BYTE 0xd0            /* done: mov eax,edx */
    jmp gen_store

gen_buf_check3_190:
    BYTE 0x81; BYTE 0xfa; BYTE 0xff; BYTE 0xff; BYTE 0xff; BYTE 0x7f
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup                 /* negative i32 count */
    call gen_buf_resolve191
    BYTE 0x4c; BYTE 0x39; BYTE 0xca /* cmp rdx,r9 */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    ret
