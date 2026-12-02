/* R269: type-checked constructor literals as by-value internal aggregate
 * arguments. This is a source-only convenience, not an aggregate return ABI.
 * Parse and evaluate fields in source order, then stage them in declared
 * field order before the existing flattened Machine-IR CALL. Nested calls
 * must not clobber this parser's state, so all live data is stack-local. */
.section .text
/* Entry: ws266_collect_struct_arg parsed an identifier absent from the local
 * table. rbx/ecx = name, ws266_collect_* describe the expected formal. */
ws269_collect_constructor_argument:
    call ws265_find_type
    jc ws268_collect_nominal_result  /* preserve existing returned-call case */
    mov edx,[rip+ws266_collect_type]
    lea edx,[rdx-1]
    cmp eax,edx
    jne fail_bad
    push rbp
    mov rbp,rsp
    sub rsp,208
    mov [rbp-8],eax             /* nominal type index */
    mov edx,[rip+ws266_collect_pos]
    mov [rbp-16],edx           /* flattened argument position */
    mov rdx,[rip+ws266_collect_dest]
    mov [rbp-24],rdx           /* caller's staging vector */
    mov eax,[rip+ws266_collect_func]
    mov [rbp-72],eax           /* preserve callee across nested calls */
    mov eax,[rip+ws_expect]
    mov [rbp-32],eax
    mov eax,[rbp-8]
    imul eax,eax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    mov eax,[r10+rax+12]
    test eax,eax
    jz fail_bad
    cmp eax,WS265_MAX_FIELDS
    ja fail_bad
    mov [rbp-40],eax           /* field count */
    add eax,[rbp-16]
    cmp eax,16
    ja fail_bad
    mov dword ptr [rbp-48],0  /* seen fields */
    mov dil,'{'
    call ws_char
.L269_next_field:
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],'}'
    je .L269_finished_fields
    call ws_ident
    mov eax,[rbp-8]
    mov [rip+ws265_cur_type],eax
    call ws265_find_field
    mov [rbp-56],eax           /* field index */
    mov ecx,eax
    bt dword ptr [rbp-48],ecx
    jc fail_bad
    bts dword ptr [rbp-48],ecx
    mov eax,[rbp-8]
    imul eax,eax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    add r10,rax
    mov eax,[rbp-56]
    shl eax,4
    mov eax,[r10+rax+28]
    mov [rbp-64],eax           /* scalar field type */
    mov dil,':'
    call ws_char
    mov eax,[rbp-64]
    mov [rip+ws_expect],eax
    call ws_expr
    cmp eax,65535
    jae fail_bad
    cmp [rip+ws_lasttype],dword ptr 0
    je fail_bad
    cmp [rbp-64],dword ptr 0
    je fail_bad
    mov ecx,[rip+ws_lasttype]
    cmp ecx,[rbp-64]
    jne fail_bad
    mov ecx,[rbp-56]
    mov [rbp+rcx*8-208],rax   /* scalar virtual ID, source order agnostic */
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],','
    je .L269_comma
    cmp byte ptr [rax],'}'
    jne fail_bad
    jmp .L269_finished_fields
.L269_comma:
    inc rax
    mov [rip+ws_cur],rax
    jmp .L269_next_field
.L269_finished_fields:
    mov ecx,[rbp-40]
    mov eax,1
    shl eax,cl
    dec eax
    cmp eax,[rbp-48]
    jne fail_bad
    mov dil,'}'
    call ws_char
    /* Check continuation signatures and scalar tags independently of the
     * nominal type table before exposing staged values to CALL lowering. */
    xor r9d,r9d
.L269_copy_fields:
    cmp r9d,[rbp-40]
    jae .L269_done
    mov eax,[rbp-72]
    shl eax,4
    add eax,[rbp-16]
    add eax,r9d
    lea r10,[rip+ws266_arg_kind]
    mov edx,[r10+rax*4]
    test r9d,r9d
    jnz .L269_continuation
    mov ecx,[rbp-8]
    inc ecx
    cmp edx,ecx
    jne fail_bad
    jmp .L269_signature_ok
.L269_continuation:
    cmp edx,-1
    jne fail_bad
.L269_signature_ok:
    mov eax,[rbp-8]
    imul eax,eax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    add r10,rax
    mov eax,r9d
    shl eax,4
    mov ecx,[r10+rax+28]
    mov eax,[rbp-72]
    imul eax,eax,256
    mov edx,[rbp-16]
    add edx,r9d
    shl edx,4
    add eax,edx
    mov r10,[rip+ws185_args]
    cmp ecx,[r10+rax+12]
    jne fail_bad
    mov rdx,[rbp-24]
    mov ecx,[rbp-16]
    add ecx,r9d
    mov eax,[rbp+r9*8-208]
    mov [rdx+rcx*8],rax
    inc r9d
    jmp .L269_copy_fields
.L269_done:
    mov eax,[rbp-32]
    mov [rip+ws_expect],eax
    mov eax,[rbp-40]
    leave
    ret
