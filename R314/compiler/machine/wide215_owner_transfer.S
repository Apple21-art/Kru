/* R215: statically checked transfer of explicitly owned buffer roots.
 * `fn make()->own buffer { own b:buffer=buf(16); ret moveown(b); }`
 * `own b:buffer=make();` establishes a new lexical lifetime at the caller.
 * Only a named `own` local may be transferred on an owned return path.
 * Ownership effects are encoded in the source-signature metadata and are
 * erased after lowering; Machine IR, existing SysV ABI, and runtime stay
 * unchanged. This is a checked, deliberately narrow form of move semantics,
 * not a general borrow checker or inference for arbitrary aliases.
 */
.section .text
/* Source cursor points at `buf(...)`, `buf64(...)`, or named owned-call.
 * Validate provenance before normal expression parsing and restore cursor.
 */
ws215_check_initializer:
    mov rax,[rip+ws_cur]
    push rax
    lea rdi,[rip+ws_kw_buf214]
    call ws_word
    test eax,eax
    jnz .L215_owner_valid
    lea rdi,[rip+ws_kw_buf64_214]
    call ws_word
    test eax,eax
    jnz .L215_owner_valid
    lea rdi,[rip+ws_kw_moveown215]
    call ws_word
    test eax,eax
    jnz .L215_owner_valid
    call ws_ident
    call ws185_find
    jc fail_bad
    shl eax,5
    mov rdx,qword ptr [rip+ws185_functions]
    cmp dword ptr [rdx+rax+20],1
    jne fail_bad
    cmp dword ptr [rdx+rax+12],9
    jne fail_bad
.L215_owner_valid:
    pop rax
    mov [rip+ws_cur],rax
    ret

/* Only `ret moveown(local_owner);` satisfies the owning-return contract.
 * Skip that specific owner's pending scope cleanup for this return path;
 * every other defer still executes, in normal LIFO order. Because the path
 * terminates immediately, no runtime owner flag or conditional release is
 * needed. Other return paths keep their independent cleanup behavior.
 */
ws215_return_owned:
    lea rdi,[rip+ws_kw_moveown215]
    call ws_word
    test eax,eax
    jz fail_bad
    mov dil,'('
    call ws_char
    call ws_ident
    call ws_lookup
    jc fail_bad
    lea rdx,[rip+ws215_owner_index]
    movzx ecx,word ptr [rdx+rax*2]
    test ecx,ecx
    jz fail_bad
    dec ecx
    mov [rip+ws215_skip_defer],ecx
    imul rax,rax,24
    lea rdx,[rip+ws_locals]
    cmp dword ptr [rdx+rax+16],9
    jne fail_bad
    mov eax,[rdx+rax+12]
    push rax
    mov dil,')'
    call ws_char
    mov dil,';'
    call ws_char
    xor edi,edi
    call ws_defer_emit_from214
    /* Runtime contract check after all other deferred effects: buflen64
     * validates that the transferred root has not been revoked. Opcode 68
     * is effectful/trapping in R182's optimizer and is not dead-code removed;
     * it is emitted only at an explicit ownership-transfer boundary. */
    mov edi,2                     /* i64 length result, intentionally unused */
    call ws_newreg
    pop rdx                       /* original owner virtual register */
    push rdx
    mov esi,eax
    mov edi,68
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rsi
    mov [rip+ws216_terminal_value],esi
    mov dword ptr [rip+ws215_skip_defer],-1
    cmp dword ptr [rip+ws_block_depth],1
    jne .L215_nested_return
    mov dword ptr [rip+ws215_top_last_return],1
.L215_nested_return:
    call ws_ret
    ret

.section .rodata
ws_kw_moveown215: .asciz "moveown"
.section .bss
.p2align 4
ws215_scan_own: .skip 4
ws215_owned_ret: .skip 4
ws215_skip_defer: .skip 4
ws215_top_last_return: .skip 4
ws215_owner_index: .skip KRU_MAX_LOCALS*2
