/* R265: bounded, typed scalar replacement of locally constructed flat
 * nominal aggregates. No aggregate ABI is inferred or exposed. Structs may
 * contain 1..16 scalar fields; a local immutable literal is initialized once
 * and each field has its own, independently typed SSA/Machine virtual reg.
 * These tables are compiler-only. Unsupported escapes fail closed. */
.equ WS265_MAX_TYPES, 64
.equ WS265_MAX_FIELDS, 16
.equ WS265_TYPE_SIZE, 272  /* name ptr, len, field count; sixteen 16B fields */
.section .text
/* rbx points to a type identifier, ecx is byte length. EAX type index, CF=0
 * on an exact match; CF=1 when missing. */
ws265_find_type:
 xor r9d,r9d
.L265_find_type_loop:
 cmp r9d,[rip+ws265_type_count]
 jae .L265_find_type_miss
 imul r10,r9,WS265_TYPE_SIZE
 lea r11,[rip+ws265_types]
 add r11,r10
 cmp dword ptr [r11+8],ecx
 jne .L265_find_type_next
 push rcx
 mov rsi,[r11]
 mov rdi,rbx
 repe cmpsb
 pop rcx
 jne .L265_find_type_next
 mov eax,r9d
 clc
 ret
.L265_find_type_next:
 inc r9d
 jmp .L265_find_type_loop
.L265_find_type_miss:
 stc
 ret

/* Called by the source signature scanner after consuming 'struct'. */
ws265_scan_struct:
 call ws_ident
 call ws266_reject_builtin_struct
 call ws265_find_type
 jnc fail_bad
 mov eax,[rip+ws265_type_count]
 cmp eax,WS265_MAX_TYPES
 jae fail_bad
 imul rax,rax,WS265_TYPE_SIZE
 lea r10,[rip+ws265_types]
 add r10,rax
 mov [r10],rbx
 mov [r10+8],ecx
 mov dword ptr [r10+12],0
 mov [rip+ws265_scan_meta],r10
 inc dword ptr [rip+ws265_type_count]
 mov dil,'{'
 call ws_char
.L265_scan_field:
 call ws_skip
 mov rax,[rip+ws_cur]
 cmp rax,[rip+ws_end]
 jae fail_bad
 cmp byte ptr [rax],'}'
 je .L265_scan_close
 mov r10,[rip+ws265_scan_meta]
 mov eax,[r10+12]
 cmp eax,WS265_MAX_FIELDS
 jae fail_bad
 call ws_ident
 /* Exact duplicate field names are forbidden; hash collisions irrelevant. */
 mov [rip+ws265_scan_field_ptr],rbx
 mov [rip+ws265_scan_field_len],ecx
 mov r10,[rip+ws265_scan_meta]
 xor r9d,r9d
.L265_scan_unique:
 cmp r9d,[r10+12]
 jae .L265_scan_unique_ok
 mov eax,r9d
 shl eax,4
 lea r11,[r10+rax+16]
 cmp ecx,[r11+8]
 jne .L265_scan_unique_next
 push r10
 push r9
 push rcx
 mov rdi,rbx
 mov rsi,[r11]
 repe cmpsb
 pop rcx
 pop r9
 pop r10
 je fail_bad
.L265_scan_unique_next:
 inc r9d
 jmp .L265_scan_unique
.L265_scan_unique_ok:
 mov dil,':'
 call ws_char
 call ws_type
 /* Buffer ownership and compound field ABIs are not yet representable. */
 cmp eax,1
 jb fail_bad
 cmp eax,10
 ja fail_bad
 cmp eax,9
 je fail_bad
 mov r10,[rip+ws265_scan_meta]
 mov ecx,[r10+12]
 shl ecx,4
 lea r11,[r10+rcx+16]
 mov rdx,[rip+ws265_scan_field_ptr]
 mov [r11],rdx
 mov edx,[rip+ws265_scan_field_len]
 mov [r11+8],edx
 mov [r11+12],eax
 inc dword ptr [r10+12]
 call ws_skip
 mov rax,[rip+ws_cur]
 cmp rax,[rip+ws_end]
 jae fail_bad
 cmp byte ptr [rax],','
 je .L265_scan_comma
 cmp byte ptr [rax],'}'
 je .L265_scan_close
 jmp fail_bad
.L265_scan_comma:
 inc rax
 mov [rip+ws_cur],rax
 jmp .L265_scan_field
.L265_scan_close:
 mov r10,[rip+ws265_scan_meta]
 cmp dword ptr [r10+12],0
 je fail_bad
 mov dil,'}'
 call ws_char
 ret

/* ecx length, rbx field name, ws265_cur_type type index. EAX field index.
 * This is an exact comparison; malformed input never aliases another field. */
ws265_find_field:
 mov eax,[rip+ws265_cur_type]
 imul rax,rax,WS265_TYPE_SIZE
 lea r10,[rip+ws265_types]
 add r10,rax
 xor r9d,r9d
.L265_find_field_loop:
 cmp r9d,[r10+12]
 jae fail_bad
 mov eax,r9d
 shl eax,4
 lea r11,[r10+rax+16]
 cmp ecx,[r11+8]
 jne .L265_find_field_next
 push rcx
 mov rdi,rbx
 mov rsi,[r11]
 repe cmpsb
 pop rcx
 je .L265_find_field_hit
.L265_find_field_next:
 inc r9d
 jmp .L265_find_field_loop
.L265_find_field_hit:
 mov eax,r9d
 ret

/* Return 1 if a local flat struct literal or value-copy is completely
 * parsed and installed; else return 0 and restore the source cursor.
 * Caller owns four qwords: expected tag, local len, name ptr, mutable.
 * Grammar: let/var name:=Type{field:expr,...}; or let/var name:=old; . */
ws265_try_initializer:
 /* No aggregate metadata means no speculative identifier parse. */
 cmp dword ptr [rip+ws265_type_count],0
 je .L265_no_initializer
 cmp dword ptr [rip+ws265_can_aggregate],1
 jne .L265_no_initializer
 cmp dword ptr [rip+ws_own214],0
 jne .L265_no_initializer
 mov rax,[rip+ws_cur]
 mov [rip+ws265_probe_cursor],rax
 call ws_skip
 mov rax,[rip+ws_cur]
 cmp rax,[rip+ws_end]
 jae .L265_probe_restore
 movzx edx,byte ptr [rax]
 call ws_alpha
 test eax,eax
 jz .L265_probe_restore
 call ws_ident
 call ws265_find_type
 jc .L265_try_copy
 mov [rip+ws265_build_type],eax
 call ws_skip
 mov rax,[rip+ws_cur]
 cmp rax,[rip+ws_end]
 jae .L265_probe_restore
 cmp byte ptr [rax],'{'
 jne .L265_try_copy
 /* The constructor is now committed; errors are syntax/type errors. */
 mov dword ptr [rip+ws265_seen],0
 mov dil,'{'
 call ws_char
.L265_initializer_field:
 call ws_skip
 mov rax,[rip+ws_cur]
 cmp rax,[rip+ws_end]
 jae fail_bad
 cmp byte ptr [rax],'}'
 je .L265_initializer_end
 call ws_ident
 mov eax,[rip+ws265_build_type]
 mov [rip+ws265_cur_type],eax
 call ws265_find_field
 mov [rip+ws265_cur_field],eax
 bt dword ptr [rip+ws265_seen],eax
 jc fail_bad
 bts dword ptr [rip+ws265_seen],eax
 mov dil,':'
 call ws_char
 mov eax,[rip+ws265_build_type]
 imul rax,rax,WS265_TYPE_SIZE
 lea r10,[rip+ws265_types]
 add r10,rax
 mov eax,[rip+ws265_cur_field]
 shl eax,4
 mov eax,[r10+rax+28]
 mov [rip+ws265_cur_tag],eax
 mov [rip+ws_expect],eax
 call ws_expr
 cmp eax,65535
 jae fail_bad
 cmp dword ptr [rip+ws_lasttype],0
 je fail_bad
 mov ecx,[rip+ws265_cur_tag]
 cmp [rip+ws_lasttype],ecx
 jne fail_bad
 push rax
 mov edi,ecx
 call ws_newreg
 pop rdx
 push rax
 mov esi,eax
 mov edi,11
 xor ecx,ecx
 xor r8d,r8d
 call ws_emit
 pop rdx
 mov eax,[rip+ws265_cur_field]
 lea r10,[rip+ws265_temp_regs]
 mov [r10+rax*4],edx
 call ws_skip
 mov rax,[rip+ws_cur]
 cmp rax,[rip+ws_end]
 jae fail_bad
 cmp byte ptr [rax],','
 je .L265_initializer_comma
 cmp byte ptr [rax],'}'
 je .L265_initializer_end
 jmp fail_bad
.L265_initializer_comma:
 inc rax
 mov [rip+ws_cur],rax
 jmp .L265_initializer_field
.L265_initializer_end:
 mov eax,[rip+ws265_build_type]
 imul rax,rax,WS265_TYPE_SIZE
 lea r10,[rip+ws265_types]
 mov ecx,[r10+rax+12]
 mov eax,1
 shl eax,cl
 dec eax
 cmp eax,[rip+ws265_seen]
 jne fail_bad
 mov dil,'}'
 call ws_char
 mov dil,';'
 call ws_char
 jmp .L265_register_instance
.L265_try_copy:
 /* Source-name must resolve to an existing aggregate local, not a scalar.
  * Only a bare identifier followed by a semicolon is a value copy. */
 call ws_lookup
 jc ws267_try_call_initializer
 mov [rip+ws265_copy_source],eax
 lea r10,[rip+ws265_instance_type]
 mov ecx,[r10+rax*4]
 test ecx,ecx
 jz .L265_probe_restore
 dec ecx
 mov [rip+ws265_build_type],ecx
 call ws_skip
 mov rax,[rip+ws_cur]
 cmp rax,[rip+ws_end]
 jae .L265_probe_restore
 cmp byte ptr [rax],';'
.ifdef KRU_R314_ARRAYS
 je .L314_copy_terminated
 call ws314_newline_before
 jnc .L265_probe_restore
.L314_copy_terminated:
.else
 jne .L265_probe_restore
.endif
 mov dword ptr [rip+ws265_copy_field],0
.L265_copy_one:
 mov eax,[rip+ws265_build_type]
 imul rax,rax,WS265_TYPE_SIZE
 lea r10,[rip+ws265_types]
 add r10,rax
 mov eax,[rip+ws265_copy_field]
 cmp eax,[r10+12]
 jae .L265_copy_complete
 shl eax,4
 mov edi,[r10+rax+28]    /* type of field */
 call ws_newreg
 mov [rip+ws265_copy_dst],eax
 mov eax,[rip+ws265_copy_source]
 shl eax,6
 lea r10,[rip+ws265_instance_regs]
 add r10,rax
 mov ecx,[rip+ws265_copy_field]
 mov edx,[r10+rcx*4]      /* source field virtual register */
 mov esi,[rip+ws265_copy_dst]
 mov edi,11
 xor ecx,ecx
 xor r8d,r8d
 call ws_emit
 mov eax,[rip+ws265_copy_field]
 mov edx,[rip+ws265_copy_dst]
 lea r10,[rip+ws265_temp_regs]
 mov [r10+rax*4],edx
 inc dword ptr [rip+ws265_copy_field]
 jmp .L265_copy_one
.L265_copy_complete:
 mov dil,';'
 call ws_char
.L265_register_instance:
 /* Install the local only once the entire initializer is proven valid. */
 mov rbx,[rsp+24]
 mov ecx,[rsp+16]
 mov edx,[rip+ws265_temp_regs]
 mov edi,1      /* inert placeholder: bare aggregate reads are rejected */
 mov r8d,[rsp+32]    /* preserve let/var mutability */
 call ws_local
 mov eax,[rip+ws_nlocal]
 dec eax
 mov ecx,[rip+ws265_build_type]
 inc ecx
 lea r10,[rip+ws265_instance_type]
 mov [r10+rax*4],ecx
 mov ecx,eax
 shl ecx,6
 lea r10,[rip+ws265_instance_regs]
 add r10,rcx
 lea r11,[rip+ws265_temp_regs]
 xor ecx,ecx
.L265_copy_field_regs:
 mov edx,[r11+rcx*4]
 mov [r10+rcx*4],edx
 inc ecx
 cmp ecx,WS265_MAX_FIELDS
 jb .L265_copy_field_regs
 mov eax,1
 ret
.L265_probe_restore:
 mov rax,[rip+ws265_probe_cursor]
 mov [rip+ws_cur],rax
.L265_no_initializer:
 xor eax,eax
 ret

/* EAX: index of an aggregate local. Must read exactly one existing field.
 * The resulting SSA/Machine register has the field's scalar type. */
ws265_load_field:
.ifdef KRU_R314_ARRAYS
 lea rdx,[rip+ws265_instance_type]
 mov ecx,[rdx+rax*4]
 dec ecx
 imul ecx,ecx,WS265_TYPE_SIZE
 lea rdx,[rip+ws265_types]
 add rdx,rcx
 xor ecx,ecx                 /* read context */
 cmp dword ptr [rdx+8],0
 je ws314_access
.endif
 mov [rip+ws265_active_local],eax
 mov ecx,eax
 lea r10,[rip+ws265_instance_type]
 mov eax,[r10+rcx*4]
 test eax,eax
 jz fail_bad
 dec eax
 mov [rip+ws265_cur_type],eax
 mov dil,'.'
 call ws_char
 call ws_ident
 call ws265_find_field
 mov edx,eax
 mov ecx,[rip+ws265_active_local]
 shl ecx,6
 lea r10,[rip+ws265_instance_regs]
 add r10,rcx
 mov ecx,[r10+rdx*4]
 mov [rip+ws265_result_reg],ecx
 mov eax,[rip+ws265_cur_type]
 imul rax,rax,WS265_TYPE_SIZE
 lea r10,[rip+ws265_types]
 add r10,rax
 shl edx,4
 mov ecx,[r10+rdx+28]
 mov [rip+ws_lasttype],ecx
 mov eax,[rip+ws265_result_reg]
 ret

/* Prepare one mutable aggregate-field assignment for the existing ws_stmt
 * checked =/+=/-= paths. The temporary slot is never visible to ws_lookup;
 * it only gives the old statement parser an existing scalar field register. */
ws265_prepare_assign:
 mov [rip+ws265_active_local],eax
 imul rdx,rax,24
 lea r10,[rip+ws_locals]
 cmp dword ptr [r10+rdx+20],1
 jne fail_bad
 mov eax,[rip+ws265_active_local]
 call ws265_load_field
 mov r10d,eax
 lea r11,[rip+ws265_assign_slot]
 mov [r11+12],r10d
 mov edx,[rip+ws_lasttype]
 mov [r11+16],edx
 mov dword ptr [r11+20],1
 lea r10,[rip+ws265_assign_slot]
 ret

.section .rodata
ws265_kw_struct: .asciz "struct"
ws265_kw_pub: .asciz "pub"
.section .bss
.p2align 4
ws265_type_count: .skip 4
ws265_types: .skip WS265_MAX_TYPES*WS265_TYPE_SIZE
ws265_scan_meta: .skip 8
ws265_scan_field_ptr: .skip 8
ws265_scan_field_len: .skip 4
ws265_can_aggregate: .skip 4
ws265_probe_cursor: .skip 8
ws265_cur_type: .skip 4
ws265_build_type: .skip 4
ws265_cur_field: .skip 4
ws265_cur_tag: .skip 4
ws265_seen: .skip 4
ws265_temp_regs: .skip WS265_MAX_FIELDS*4
ws265_instance_type: .skip KRU_MAX_LOCALS*4
ws265_instance_regs: .skip KRU_MAX_LOCALS*WS265_MAX_FIELDS*4
ws265_active_local: .skip 4
ws265_result_reg: .skip 4
ws265_copy_source: .skip 4
ws265_copy_field: .skip 4
ws265_copy_dst: .skip 4
ws265_assign_slot: .skip 24
