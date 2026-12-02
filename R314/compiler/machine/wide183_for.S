/* R183 native source-level counted range loop.
 * for IDENT in START..END { BODY }
 * Half-open; START and END are each evaluated exactly once. The loop index
 * is immutable in the source scope, and continue jumps to increment.
 * Supported integer tags: i32, i64, u64. No new IR instructions.
 */
.section .text
ws_for:
    mov eax,[rip+ws_loop_depth]
    cmp eax,64
    jae fail_bad
    /* Capture lexical scope BEFORE inserting the implicit loop variable. */
    lea r10,[rip+ws_for_localbase]
    mov ecx,[rip+ws_nlocal]
    mov [r10+rax*4],ecx
    call ws_ident
    mov eax,[rip+ws_loop_depth]
    lea r10,[rip+ws_for_nameptr]
    mov [r10+rax*8],rbx
    lea r10,[rip+ws_for_namelen]
    mov [r10+rax*4],ecx
    lea rdi,[rip+ws_kw_in]
    call ws_word
    test eax,eax
    jz fail_bad
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    mov ecx,[rip+ws_loop_depth]
    lea r10,[rip+ws_for_initial]
    mov [r10+rcx*4],eax
    mov edx,[rip+ws_lasttype]
    cmp edx,1
    je .f_type_ok
    cmp edx,2
    je .f_type_ok
    cmp edx,3
    jne fail_bad
.f_type_ok:
    lea r10,[rip+ws_for_type]
    mov [r10+rcx*4],edx
    mov dil,'.'
    call ws_char
    mov dil,'.'
    call ws_char
    mov eax,[rip+ws_loop_depth]
    lea r10,[rip+ws_for_type]
    mov edi,[r10+rax*4]
    mov [rip+ws_expect],edi
    call ws_expr
    mov ecx,[rip+ws_loop_depth]
    lea r10,[rip+ws_for_type]
    cmp [r10+rcx*4],dword ptr 0
    je fail_bad
    mov edx,[r10+rcx*4]
    cmp edx,[rip+ws_lasttype]
    jne fail_bad
    lea r10,[rip+ws_for_last]
    mov [r10+rcx*4],eax
    /* The index and end bound each have a distinct runtime snapshot. */
    mov eax,[rip+ws_loop_depth]
    lea r10,[rip+ws_for_type]
    mov edi,[r10+rax*4]
    call ws_newreg
    mov ecx,[rip+ws_loop_depth]
    lea r10,[rip+ws_for_index]
    mov [r10+rcx*4],eax
    mov esi,eax
    lea r10,[rip+ws_for_initial]
    mov edx,[r10+rcx*4]
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov eax,[rip+ws_loop_depth]
    lea r10,[rip+ws_for_type]
    mov edi,[r10+rax*4]
    call ws_newreg
    mov ecx,[rip+ws_loop_depth]
    lea r10,[rip+ws_for_bound]
    mov [r10+rcx*4],eax
    mov esi,eax
    lea r10,[rip+ws_for_last]
    mov edx,[r10+rcx*4]
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    /* Add an immutable loop-local shadowing binding. Never expose it after
     * the loop, even when the body has its own lexical locals. */
    mov eax,[rip+ws_nlocal]
    cmp eax,KRU_MAX_LOCALS
    jae r239_locals_capacity
    imul rax,rax,24
    lea r10,[rip+ws_locals]
    add r10,rax
    mov eax,[rip+ws_loop_depth]
    lea rdx,[rip+ws_for_nameptr]
    mov rdx,[rdx+rax*8]
    mov [r10],rdx
    lea rdx,[rip+ws_for_namelen]
    mov edx,[rdx+rax*4]
    mov [r10+8],edx
    lea rdx,[rip+ws_for_index]
    mov edx,[rdx+rax*4]
    mov [r10+12],edx
    lea rdx,[rip+ws_for_type]
    mov edx,[rdx+rax*4]
    mov [r10+16],edx
    mov dword ptr [r10+20],0
    inc dword ptr [rip+ws_nlocal]
    /* Counted-for iteration binding obeys the same shadow index as let. */
    call ws260_local_add
    mov eax,[rip+ws_loop_depth]
    lea rdx,[rip+ws_loop_kind]
    mov dword ptr [rdx+rax*4],1
    lea rdx,[rip+ws_loop_heads]
    mov ecx,[rip+ws_nrec]
    mov [rdx+rax*4],ecx
    lea rdx,[rip+ws_loop_breaks]
    mov ecx,[rip+ws_nbreak]
    mov [rdx+rax*4],ecx
    lea rdx,[rip+ws_for_contstart]
    mov ecx,[rip+ws_ncontinue]
    mov [rdx+rax*4],ecx
    /* Compare the snapshotted index and bound. */
    lea rdx,[rip+ws_for_type]
    mov edi,[rdx+rax*4]
    cmp edi,1
    je .f_i32
    cmp edi,2
    je .f_i64
    mov edi,33                  /* unsigned64 < */
    jmp .f_compare
.f_i32:
    mov edi,12                  /* signed32 < */
    jmp .f_compare
.f_i64:
    mov edi,24                  /* signed64 < */
.f_compare:
    lea rdx,[rip+ws_for_index]
    mov esi,[rdx+rax*4]
    lea rdx,[rip+ws_for_bound]
    mov edx,[rdx+rax*4]
    mov ecx,1                   /* boolean result carried as i32 */
    call ws_bin
    mov edx,eax
    mov edi,8                   /* BRZ to exit */
    xor esi,esi
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov ecx,[rip+ws_loop_depth]
    lea rdx,[rip+ws_for_exitbr]
    mov [rdx+rcx*4],eax
    mov eax,[rip+ws_loop_depth]
    lea rdx,[rip+ws_loop_scope214]
    mov ecx,[rip+ws_block_depth]
    mov [rdx+rax*4],ecx
    inc dword ptr [rip+ws_loop_depth]
    call ws_block
    /* All continues from this for-body enter its increment, not the test. */
    mov ecx,[rip+ws_loop_depth]
    dec ecx
    lea rdx,[rip+ws_for_contstart]
    mov r9d,[rdx+rcx*4]
.f_contpatch:
    cmp r9d,[rip+ws_ncontinue]
    jae .f_continue_done
    lea rdx,[rip+ws_continue_records]
    mov esi,[rdx+r9*4]
    mov edi,[rip+ws_nrec]
    push r9
    call ws_patch
    pop r9
    inc r9d
    jmp .f_contpatch
.f_continue_done:
    mov eax,[rip+ws_loop_depth]
    dec eax
    lea rdx,[rip+ws_for_contstart]
    mov ecx,[rdx+rax*4]
    mov [rip+ws_ncontinue],ecx
    /* index += 1 after the body, without source-level mutability. */
    lea rdx,[rip+ws_for_type]
    mov edi,[rdx+rax*4]
    mov esi,1
    call ws_const
    mov edx,eax
    mov eax,[rip+ws_loop_depth]
    dec eax
    lea r10,[rip+ws_for_index]
    mov esi,[r10+rax*4]
    lea r10,[rip+ws_for_type]
    mov ecx,[r10+rax*4]
    mov edi,2
    call ws_bin
    mov edx,eax
    mov eax,[rip+ws_loop_depth]
    dec eax
    lea r10,[rip+ws_for_index]
    mov esi,[r10+rax*4]
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov eax,[rip+ws_loop_depth]
    dec eax
    lea rdx,[rip+ws_loop_heads]
    mov r8d,[rdx+rax*4]
    mov edi,7                   /* JMP condition */
    xor esi,esi
    xor edx,edx
    xor ecx,ecx
    call ws_emit
    /* Patch exit and all breaks to the instruction after the tail jump. */
    mov eax,[rip+ws_loop_depth]
    dec eax
    lea rdx,[rip+ws_for_exitbr]
    mov esi,[rdx+rax*4]
    mov edi,[rip+ws_nrec]
    call ws_patch
    mov eax,[rip+ws_loop_depth]
    dec eax
    lea rdx,[rip+ws_loop_breaks]
    mov r9d,[rdx+rax*4]
.f_breakpatch:
    cmp r9d,[rip+ws_nbreak]
    jae .f_breakdone
    lea rdx,[rip+ws_break_records]
    mov esi,[rdx+r9*4]
    mov edi,[rip+ws_nrec]
    push r9
    call ws_patch
    pop r9
    inc r9d
    jmp .f_breakpatch
.f_breakdone:
    mov eax,[rip+ws_loop_depth]
    dec eax
    lea rdx,[rip+ws_loop_breaks]
    mov ecx,[rdx+rax*4]
    mov [rip+ws_nbreak],ecx
    lea rdx,[rip+ws_for_localbase]
    mov ecx,[rdx+rax*4]
    mov eax,ecx
    call ws260_local_pop_to
    mov [rip+ws_nlocal],eax
    dec dword ptr [rip+ws_loop_depth]
    ret

/* Separate from while's direct backedge; fixed up when the for tail is known. */
ws_for_continue:
    mov dil,';'
    call ws_char
    mov ecx,[rip+ws_loop_depth]
    dec ecx
    lea rdx,[rip+ws_loop_scope214]
    mov edi,[rdx+rcx*4]
    call ws_defer_emit_to_depth214
    mov edi,7
    xor esi,esi
    xor edx,edx
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov ecx,[rip+ws_ncontinue]
    cmp ecx,32767
    jae fail_bad
    lea rdx,[rip+ws_continue_records]
    mov [rdx+rcx*4],eax
    inc dword ptr [rip+ws_ncontinue]
    ret
.section .rodata
ws_kw_in: .asciz "in"
.section .bss
.p2align 4
ws_loop_kind: .skip 64*4
ws_for_localbase: .skip 64*4
ws_for_nameptr: .skip 64*8
ws_for_namelen: .skip 64*4
ws_for_initial: .skip 64*4
ws_for_last: .skip 64*4
ws_for_type: .skip 64*4
ws_for_index: .skip 64*4
ws_for_bound: .skip 64*4
ws_for_contstart: .skip 64*4
ws_for_exitbr: .skip 64*4
ws_ncontinue: .skip 4
ws_scope_start: .skip 64*4
ws_continue_records: .skip 32767*4
