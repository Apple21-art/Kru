/* R267/R271: internally typed nominal returns (one or two scalar fields).
 * The field follows the already-verified scalar Machine IR return ABI;
 * the checked R270 two-value direct IR32 ABI. Nominal metadata is retained. Multi-
 * field results above two, ownership-bearing returns, or FFI aggregates fail
 * before output publication. No hidden legacy backend call. */
.section .text
/* Called for a nominal-return function's `ret local;`. Exact type and
 * complete-token checking prevent a scalar field from masquerading as a
 * different nominal type. The ordinary return/defer path is preserved. */
ws267_return_local:
    call ws_ident
    call ws_lookup
    jc .L267_return_call
    lea r10,[rip+ws265_instance_type]
    mov edx,[r10+rax*4]
    cmp edx,[rip+ws267_return_active]
    jne fail_bad
    mov [rip+ws271_return_source_local],eax
    shl eax,6
    lea r10,[rip+ws265_instance_regs]
    mov esi,[r10+rax]
    mov eax,[rip+ws267_return_active]
    dec eax
    imul eax,eax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    cmp dword ptr [r10+rax+12],2
    jne .L267_finish_return
    mov eax,[rip+ws267_return_active]
    dec eax
    mov edx,[rip+ws271_return_source_local]
    shl edx,6
    lea r10,[rip+ws265_instance_regs]
    add r10,rdx
    mov edx,[r10+4]
    jmp ws271_finish_pair_return
.L267_return_call:
    /* Direct single-field constructor returns preserve nominal identity. */
    call ws265_find_type
    jc .L267_return_function
    jmp ws268_return_constructor
.L267_return_function:
    /* Tail expression `ret f(args);` may forward a matching nominal
     * single-field result. It is still a scalar Machine IR CALL+RET and
     * must not cross a nominal boundary or alias unrelated types. */
    call ws185_find
    jc fail_bad
    lea r10,[rip+ws267_return_kind]
    mov edx,[r10+rax*4]
    cmp edx,[rip+ws267_return_active]
    jne fail_bad
    mov [rip+ws267_allow_call],eax
    inc dword ptr [rip+ws267_allow_call]
    call ws185_call_expr
    mov esi,eax
    mov eax,[rip+ws267_return_active]
    dec eax
    imul eax,eax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    cmp dword ptr [r10+rax+12],2
    jne .L267_finish_return
    mov edx,[rip+ws271_call_second]
    jmp ws271_finish_pair_return
.L267_finish_return:
    push rsi
    mov dil,';'
    call ws_char
    xor edi,edi
    call ws_defer_emit_from214
    pop rsi
    call ws_ret
    ret

/* Invoked after a `let x := NAME ...` speculative parse when NAME is
 * not a visible local. If it is a function with a one-field nominal
 * result, compile a normal typed scalar CALL and re-box the result as a
 * fresh nominal local. Other names must restore the parser position. */
ws267_try_call_initializer:
    call ws185_find
    jc .L267_not_call
    mov ecx,eax
    lea r10,[rip+ws267_return_kind]
    mov edx,[r10+rcx*4]
    test edx,edx
    jz .L267_not_call
    dec edx
    mov [rip+ws265_build_type],edx
    mov eax,ecx
    inc eax
    mov [rip+ws267_allow_call],eax
    dec eax
    call ws185_call_expr
    mov [rip+ws267_call_value],eax
    mov dil,';'
    call ws_char
    mov eax,[rip+ws265_build_type]
    imul rax,rax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    mov edi,[r10+rax+28]
    call ws_newreg
    mov [rip+ws267_call_dest],eax
    mov esi,eax
    mov edx,[rip+ws267_call_value]
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov edx,[rip+ws267_call_dest]
    lea r10,[rip+ws265_temp_regs]
    mov [r10],edx
    mov eax,[rip+ws265_build_type]
    imul eax,eax,WS265_TYPE_SIZE
    lea r11,[rip+ws265_types]
    cmp dword ptr [r11+rax+12],2
    jne .L271_one_field_initializer
    mov edi,[r11+rax+44]
    call ws_newreg
    mov esi,eax
    mov edx,[rip+ws271_call_second]
    push rax
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rdx
    lea r10,[rip+ws265_temp_regs]
    mov [r10+4],edx
    mov ecx,1
    jmp .L267_clear_unused
.L271_one_field_initializer:
    xor ecx,ecx
.L267_clear_unused:
    inc ecx
    cmp ecx,WS265_MAX_FIELDS
    jae .L267_register
    mov dword ptr [r10+rcx*4],0
    jmp .L267_clear_unused
.L267_register:
    jmp .L265_register_instance
.L267_not_call:
    jmp .L265_probe_restore

.section .bss
.p2align 4
ws267_return_kind: .skip KRU_MAX_FUNCTIONS*4
ws267_return_active: .skip 4
ws267_return_cursor: .skip 8
ws267_call_value: .skip 4
ws267_allow_call: .skip 4
ws267_call_dest: .skip 4
