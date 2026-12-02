/* R271 draft: exactly two field nominal return on native wide-source path. */
.section .text
ws271_finish_pair_return:
    /* ESI and EDX are both independently typed scalar registers. */
    push rsi
    push rdx
    mov dil,';'
    call ws_char
    xor edi,edi
    call ws_defer_emit_from214
    pop rdx
    pop rsi
    mov edi,110
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov dword ptr [rip+ws_has_ret],1
    ret
/* Two-field constructor in a nominal return expression. Evaluation order
 * follows written source order, while ABI slots follow declaration order. */
ws271_return_constructor_pair:
    push rbp
    mov rbp,rsp
    sub rsp,96
    mov eax,[rip+ws265_cur_type]
    mov [rbp-8],eax
    mov dword ptr [rbp-16],0
    mov dil,'{'
    call ws_char
.L271_constructor_next:
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],'}'
    je .L271_constructor_done
    call ws_ident
    mov eax,[rbp-8]
    mov [rip+ws265_cur_type],eax
    call ws265_find_field
    cmp eax,2
    jae fail_bad
    mov [rbp-24],eax
    bt dword ptr [rbp-16],eax
    jc fail_bad
    bts dword ptr [rbp-16],eax
    mov eax,[rbp-8]
    imul eax,eax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    add r10,rax
    mov eax,[rbp-24]
    shl eax,4
    mov eax,[r10+rax+28]
    mov [rbp-28],eax
    mov dil,':'
    call ws_char
    mov eax,[rbp-28]
    mov [rip+ws_expect],eax
    call ws_expr
    cmp eax,65535
    jae fail_bad
    cmp dword ptr [rip+ws_lasttype],0
    je fail_bad
    mov ecx,[rbp-28]
    cmp [rip+ws_lasttype],ecx
    jne fail_bad
    mov ecx,[rbp-24]
    mov [rbp+rcx*8-64],eax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],'}'
    je .L271_constructor_done
    cmp byte ptr [rax],','
    jne fail_bad
    inc rax
    mov [rip+ws_cur],rax
    jmp .L271_constructor_next
.L271_constructor_done:
    cmp dword ptr [rbp-16],3
    jne fail_bad
    mov dil,'}'
    call ws_char
    mov esi,[rbp-64]
    mov edx,[rbp-56]
    leave
    jmp ws271_finish_pair_return
.section .bss
.p2align 4
ws271_pair_source_seen: .skip 4
ws271_call_second: .skip 4
ws271_return_source_local: .skip 4
