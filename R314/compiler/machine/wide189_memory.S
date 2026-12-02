/* R189: freestanding, typed, bounds-carrying byte buffers.
 * Type 9 is an opaque buffer handle, constructed only by opcode 52.
 * 52 buf(i32 len)->buffer; 53 get(buffer,i32 index)->i32;
 * 54 set(buffer,i32 index,i32 byte)->i32 (side effect).
 * All memory comes from anonymous mmap. Each result points 8 bytes past
 * an allocation header containing the checked byte length. No libc, GC,
 * external linker, virtual machine, or CPU feature beyond x86-64-v1.
 */
.section .text
ws_buf_new_expr189:
    cmp dword ptr [rip+ws_expect],9
    jne fail_bad
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    push rax
    mov dil,')'
    call ws_char
    mov edi,9
    call ws_newreg
    pop rdx
    push rax
    mov esi,eax
    mov edi,52
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rax
    mov dword ptr [rip+ws_lasttype],9
    ret
ws_buf_get_expr189:
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    push rax
    mov dil,','
    call ws_char
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    push rax
    mov dil,')'
    call ws_char
    pop rdx
    pop rsi
    mov edi,53
    mov ecx,1
    call ws_bin
    mov dword ptr [rip+ws_lasttype],1
    ret
ws_buf_set_stmt189:
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    push rax
    mov dil,','
    call ws_char
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    push rax
    mov dil,','
    call ws_char
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    push rax
    mov dil,')'
    call ws_char
    mov dil,';'
    call ws_char
    mov edi,1
    call ws_newreg
    mov esi,eax
    pop r8                   /* third operand ID in imm low 16 bits */
    pop rcx                  /* index ID */
    pop rdx                  /* buffer ID */
    mov edi,54
    call ws_emit
    ret

/* Compile-time emitter helpers; generated operations use the kernel syscall
 * ABI and don't leave temporary registers in a long-lived state. */
gen_buf_new189:
    movzx edi,word ptr [r14+3]
    call emit_load_rax
    /* i32 values are zero-extended. This also rejects negative lengths. */
    BYTE 0x3d
    mov eax,2147483647
    DWORD_EAX                         /* cmp eax,INT32_MAX */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup                  /* ja trap101 */
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 0x10  /* sub rsp,16 */
    BYTE 0x48; BYTE 0x89; BYTE 0x04; BYTE 0x24  /* mov [rsp],rax */
    BYTE 0x48; BYTE 0x8d; BYTE 0x70; BYTE 8   /* lea rsi,[rax+8] */
    BYTE 0x31; BYTE 0xff                     /* xor edi,edi */
    BYTE 0xba; BYTE 3; BYTE 0; BYTE 0; BYTE 0 /* PROT_READ|PROT_WRITE */
    BYTE 0x41; BYTE 0xba; BYTE 0x22; BYTE 0; BYTE 0; BYTE 0 /* MAP_PRIVATE|ANON */
    BYTE 0x45; BYTE 0x31; BYTE 0xc0           /* xor r8d,r8d */
    BYTE 0x45; BYTE 0x31; BYTE 0xc9           /* xor r9d,r9d */
    BYTE 0xb8; BYTE 9; BYTE 0; BYTE 0; BYTE 0 /* mmap syscall */
    BYTE 0x0f; BYTE 0x05
    BYTE 0x48; BYTE 0x85; BYTE 0xc0           /* test rax,rax */
    BYTE 0x0f; BYTE 0x88
    mov eax,-1
    call record_fixup                        /* js trap101 */
    jmp gen_buf_root213  /* revocable owner descriptor */

gen_buf_get189:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    call gen_buf_guard189
    BYTE 0x0f; BYTE 0xb6; BYTE 0x04; BYTE 0x08 /* movzx eax,[rax+rcx] */
    jmp gen_store

gen_buf_set189:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    movzx edi,word ptr [r14+7]
    call emit_load_rdx189
    call gen_buf_guard189
    BYTE 0x81; BYTE 0xfa; BYTE 255; BYTE 0; BYTE 0; BYTE 0  /* cmp edx,255 */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup              /* reject out-of-range byte, including negatives */
    BYTE 0x88; BYTE 0x14; BYTE 0x08 /* mov byte ptr [rax+rcx],dl */
    BYTE 0x31; BYTE 0xc0           /* xor eax,eax */
    jmp gen_store

/* RAX: typed handle, RCX: 32-bit index in a full 64-bit slot. */
gen_buf_guard189:
    /* i32 negative values are zero-extended; don't mistake -1 for
     * offset 4294967295 inside a large mapping. */
    BYTE 0x81; BYTE 0xf9; BYTE 0xff; BYTE 0xff; BYTE 0xff; BYTE 0x7f
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    call gen_buf_resolve191       /* RAX actual data, R9 capacity */
    BYTE 0x4c; BYTE 0x39; BYTE 0xc9 /* cmp rcx,r9 */
    BYTE 0x0f; BYTE 0x83
    mov eax,-1
    call record_fixup               /* out of bounds -> trap */
    ret
emit_load_rdx189:
    call reserve_slot179
    lea rsi,[rip+r196_value_reg]
    movzx edx,byte ptr [rsi+rdi]
    cmp edx,1
    je .L195_rdx_rbx
    cmp edx,2
    je .L195_rdx_r14
    cmp edx,3
    je .L195_rdx_r15
.L195_rdx_frame:
    BYTE 0x48; BYTE 0x8b; BYTE 0x95
 lea rsi,[rip+r195_frame_map]
 mov eax,[rsi+rax*4]
    inc eax
    shl eax,3
    neg eax
    DWORD_EAX
    ret
.L195_rdx_rbx:
    BYTE 0x48; BYTE 0x89; BYTE 0xda  /* mov rdx,rbx */
    ret
.L195_rdx_r14:
    BYTE 0x4c; BYTE 0x89; BYTE 0xf2  /* mov rdx,r14 */
    ret
.L195_rdx_r15:
    BYTE 0x4c; BYTE 0x89; BYTE 0xfa  /* mov rdx,r15 */
    ret
/* Natural indexed buffer syntax: buf[index] = i32_value; and buf[index]
 * compile to the same checked byte opcodes as get/set. */
ws_buf_index_assign189:
    push rdi                 /* buffer ID */
    mov dil,'['
    call ws_char
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    push rax                 /* index ID */
    mov dil,']'
    call ws_char
    mov dil,'='
    call ws_char
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    push rax                 /* value ID */
    mov dil,';'
    call ws_char
    mov edi,1
    call ws_newreg
    mov esi,eax
    pop r8
    pop rcx
    pop rdx
    mov edi,54
    call ws_emit
    ret
