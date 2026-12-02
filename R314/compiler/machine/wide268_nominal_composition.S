/* R268: typed single-field nominal call values may be passed directly to a
 * same-nominal by-value Kru parameter. This retains the existing checked
 * scalar call/return transport; no external aggregate ABI is asserted. */
.section .text
/* Branch from ws266_collect_struct_arg after ws_ident and a failed local
 * lookup. rbx/ecx still identify the parsed callee name. */
ws268_collect_nominal_result:
    call ws185_find
    jc fail_bad
    mov ecx,[rip+ws266_collect_type]
    lea r10,[rip+ws267_return_kind]
    cmp [r10+rax*4],ecx
    jne fail_bad
    dec ecx
    imul ecx,ecx,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    mov ecx,[r10+rcx+12]
    cmp ecx,1
    jb fail_bad
    cmp ecx,2
    ja fail_bad
    push rcx
    mov ecx,[rip+ws266_collect_pos]
    add ecx,[rsp]
    cmp ecx,16
    ja fail_bad
    mov ecx,[rip+ws266_collect_pos]
    push rcx
    mov rdx,[rip+ws266_collect_dest]
    push rdx
    lea edx,[rax+1]
    mov [rip+ws267_allow_call],edx
    call ws185_call_expr
    pop rdx
    pop rcx
    pop r9
    mov [rdx+rcx*8],rax
    cmp r9d,2
    jne .L268_one_value_arg
    mov eax,[rip+ws271_call_second]
    mov [rdx+rcx*8+8],rax
.L268_one_value_arg:
    mov eax,r9d
    ret

 .section .text
/* `ret Point{x: expression};` is a single-field nominal constructor, not
 * an unchecked scalar coercion. Called with the exact type ID in eax. */
ws268_return_constructor:
    mov edx,eax
    inc edx
    cmp edx,[rip+ws267_return_active]
    jne fail_bad
    mov [rip+ws265_cur_type],eax
    imul eax,eax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    cmp dword ptr [r10+rax+12],2
    je ws271_return_constructor_pair
    mov dil,'{'
    call ws_char
    call ws_ident
    call ws265_find_field
    test eax,eax
    jne fail_bad
    mov dil,':'
    call ws_char
    mov eax,[rip+ws265_cur_type]
    imul rax,rax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    mov ecx,[r10+rax+28]
    mov [rip+ws268_constructor_tag],ecx
    mov [rip+ws_expect],ecx
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],0
    je fail_bad
    mov ecx,[rip+ws268_constructor_tag]
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    push rax
    mov dil,'}'
    call ws_char
    pop rsi
    jmp .L267_finish_return
.section .bss
.p2align 4
ws268_constructor_tag: .skip 4
.section .text

/* `make(args).field` reads an exactly validated scalar field of a returned
 * one-field nominal value. A naked nominal CALL is still never an ordinary
 * scalar expression: the dot and the declared field name are mandatory. */
ws268_nominal_call_field:
    lea r10,[rip+ws267_return_kind]
    mov edx,[r10+rax*4]
    test edx,edx
    jz fail_bad
    push rdx
    inc eax
    mov [rip+ws267_allow_call],eax
    dec eax
    call ws185_call_expr
    push rax
    mov dil,'.'
    call ws_char
    call ws_ident
    mov rax,[rsp+8]   /* nominal type+1 from the signature */
    dec eax
    mov [rip+ws265_cur_type],eax
    call ws265_find_field
    test eax,eax
    je .L271_returned_first_field
    cmp eax,1
    jne fail_bad
    mov eax,[rip+ws265_cur_type]
    imul eax,eax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    cmp dword ptr [r10+rax+12],2
    jne fail_bad
    mov ecx,[r10+rax+44]
    mov [rip+ws_lasttype],ecx
    mov eax,[rip+ws271_call_second]
    add rsp,16
    ret
.L271_returned_first_field:
    pop rax
    pop rdx
    ret
