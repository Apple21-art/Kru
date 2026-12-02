/* R266: by-value *internal* flat nominal arguments, scalar-replaced before
 * Machine IR. Not an external C/SysV aggregate ABI and not a struct return.
 * At most 16 flattened scalar argument slots per function. Original source
 * identifiers are compared exactly; continuation slots cannot be a source
 * argument head. */
.section .text
/* Reject nominal declarations that reuse the scalar type keywords. The
 * source type system must not depend on whether a type name is resolved as a
 * nominal or a builtin in one particular parser context. */
ws266_reject_builtin_struct:
 cmp ecx,2
 je .L266_builtin_2
 cmp ecx,3
 je .L266_builtin_3
 cmp ecx,4
 je .L266_builtin_4
 cmp ecx,5
 je .L266_builtin_5
 cmp ecx,6
 je .L266_builtin_6
 ret
.L266_builtin_2:
 cmp word ptr [rbx],0x3869  /* i8 */
 je fail_bad
 cmp word ptr [rbx],0x3875  /* u8 */
 je fail_bad
 ret
.L266_builtin_3:
 cmp word ptr [rbx+1],0x3233 /* 32 */
 je .L266_builtin_3_pref
 cmp word ptr [rbx+1],0x3436 /* 64 */
 je .L266_builtin_3_pref
 cmp word ptr [rbx+1],0x3631 /* 16 */
 je .L266_builtin_3_pref
 cmp word ptr [rbx+1],0x3436 /* f64 */
 je .L266_builtin_3_pref
 ret
.L266_builtin_3_pref:
 cmp byte ptr [rbx],'i'
 je fail_bad
 cmp byte ptr [rbx],'u'
 je fail_bad
 cmp byte ptr [rbx],'f'
 je fail_bad
 ret
.L266_builtin_4:
 cmp dword ptr [rbx],0x6c6f6f62 /* bool */
 je fail_bad
 ret
.L266_builtin_5:
 cmp dword ptr [rbx],0x7a697369 /* isiz */
 je .L266_builtin_5_e
 cmp dword ptr [rbx],0x7a697375 /* usiz */
 je .L266_builtin_5_e
 ret
.L266_builtin_5_e:
 cmp byte ptr [rbx+4],'e'
 je fail_bad
 ret
.L266_builtin_6:
 cmp dword ptr [rbx],0x66667562 /* buff */
 jne .L266_builtin_return
 cmp word ptr [rbx+4],0x7265 /* er */
 je fail_bad
.L266_builtin_return:
 ret

/* After parsing a source parameter name and colon. */
ws266_scan_param:
.ifdef KRU_R314_ARRAYS
 call ws314_peek
 cmp al,'['
 jne .L314_named_param
 call ws314_array_type
 jmp .L314_flatten_param
.L314_named_param:
.endif
 mov rax,[rip+ws_cur]
 mov [rip+ws266_type_cursor],rax
 call ws_ident
 call ws265_find_type
 jc .L266_scan_scalar
.ifdef KRU_R314_ARRAYS
.L314_flatten_param:
.endif
 cmp dword ptr [rip+ws217_scan_own],0
 jne fail_bad
 mov [rip+ws266_scan_type],eax
 mov dword ptr [rip+ws266_field],0
.L266_scan_struct_loop:
 mov eax,[rip+ws266_scan_type]
 imul rax,rax,WS265_TYPE_SIZE
 lea r10,[rip+ws265_types]
 add r10,rax
 mov edx,[rip+ws266_field]
 cmp edx,[r10+12]
 jae .L266_scan_struct_end
 mov eax,edx
 shl eax,4
 mov eax,[r10+rax+28]  /* scalar type of this field */
 mov edx,[rip+ws266_scan_type]
 inc edx
 cmp dword ptr [rip+ws266_field],0
 je .L266_first_field
 mov edx,-1           /* continuation in flattened signature */
.L266_first_field:
 call ws266_add_flat_param
 inc dword ptr [rip+ws266_field]
 jmp .L266_scan_struct_loop
.L266_scan_struct_end:
 ret
.L266_scan_scalar:
 mov rax,[rip+ws266_type_cursor]
 mov [rip+ws_cur],rax
 call ws_type
 cmp dword ptr [rip+ws217_scan_own],0
 je .L266_nonowner
 cmp eax,9
 jne fail_bad
.L266_nonowner:
 xor edx,edx
 call ws266_add_flat_param
 ret

/* EAX scalar type, EDX kind (0 scalar, type+1 first, -1 continuation).
 * Publishes exactly one signature slot, with its source name and owner bit. */
ws266_add_flat_param:
 mov [rip+ws266_add_tag],eax
 mov [rip+ws266_add_kind],edx
 mov edx,[rip+ws185_scanning]
 imul edx,edx,32
 mov r11,[rip+ws185_functions]
 add r11,rdx
 mov ecx,[r11+16]
 cmp ecx,16
 jae fail_bad
 /* Capture the source-name spelling at each flattened ABI position. */
 mov rbx,[rip+ws266_sig_ptr]
 mov ecx,[rip+ws266_sig_len]
 call dbg204_capture_arg_name
 mov eax,[rip+ws185_scanning]
 imul eax,eax,32
 mov r11,[rip+ws185_functions]
 add r11,rax
 mov ecx,[r11+16]
 mov eax,[rip+ws185_scanning]
 shl eax,4
 add eax,ecx
 lea r10,[rip+ws266_arg_kind]
 mov edx,[rip+ws266_add_kind]
 mov [r10+rax*4],edx
 lea r10,[rip+ws217_argown]
 xor edx,edx
 cmp dword ptr [rip+ws217_scan_own],0
 je .L266_arg_owner_done
 cmp dword ptr [rip+ws266_add_kind],0
 jne fail_bad
 mov edx,1
.L266_arg_owner_done:
 mov byte ptr [r10+rax],dl
 mov eax,[rip+ws185_scanning]
 imul eax,eax,256
 shl ecx,4
 add eax,ecx
 mov r10,[rip+ws185_args]
 add r10,rax
 mov rax,[rip+ws266_sig_ptr]
 mov [r10],rax
 mov eax,[rip+ws266_sig_len]
 mov [r10+8],eax
 mov eax,[rip+ws266_add_tag]
 mov [r10+12],eax
 inc dword ptr [r11+16]
 ret

/* Called for the first flattened slot of a struct formal. Creates a fresh
 * typed incoming register for every field, then binds one nominal local. */
ws266_bind_formal:
 mov eax,[rip+ws185_current]
 shl eax,4
 add eax,[rip+ws185_argpos]
 lea r10,[rip+ws266_arg_kind]
 mov eax,[r10+rax*4]
 test eax,eax
 jle fail_bad
 dec eax
 mov [rip+ws266_bind_type],eax
 mov dword ptr [rip+ws266_field],0
.L266_bind_next:
 mov eax,[rip+ws266_bind_type]
 imul eax,eax,WS265_TYPE_SIZE
 lea r10,[rip+ws265_types]
 add r10,rax
 mov ecx,[rip+ws266_field]
 cmp ecx,[r10+12]
 jae .L266_bind_finish
 mov eax,[rip+ws185_argpos]
 add eax,ecx
 cmp eax,16
 jae fail_bad
 mov edx,[rip+ws185_current]
 shl edx,4
 add edx,eax
 lea r11,[rip+ws266_arg_kind]
 mov edx,[r11+rdx*4]
 cmp ecx,0
 je .L266_check_head
 cmp edx,-1
 jne fail_bad
 jmp .L266_kind_ok
.L266_check_head:
 mov eax,[rip+ws266_bind_type]
 inc eax
 cmp edx,eax
 jne fail_bad
.L266_kind_ok:
 mov eax,[rip+ws185_current]
 imul eax,eax,256
 mov edx,[rip+ws185_argpos]
 add edx,[rip+ws266_field]
 shl edx,4
 add eax,edx
 mov r10,[rip+ws185_args]
 mov edi,[r10+rax+12]
 call ws_newreg
 lea r10,[rip+ws265_temp_regs]
 mov ecx,[rip+ws266_field]
 mov [r10+rcx*4],eax
 inc dword ptr [rip+ws266_field]
 jmp .L266_bind_next
.L266_bind_finish:
 mov eax,[rip+ws185_current]
 imul eax,eax,256
 mov ecx,[rip+ws185_argpos]
 shl ecx,4
 add eax,ecx
 mov r10,[rip+ws185_args]
 mov rbx,[r10+rax]
 mov ecx,[r10+rax+8]
 mov edx,[rip+ws265_temp_regs]
 mov edi,1          /* inert aggregate placeholder */
 xor r8d,r8d       /* immutable by-value local */
 call ws_local
 mov eax,[rip+ws_nlocal]
 dec eax
 mov ecx,[rip+ws266_bind_type]
 inc ecx
 lea r10,[rip+ws265_instance_type]
 mov [r10+rax*4],ecx
 shl eax,6
 lea r10,[rip+ws265_instance_regs]
 add r10,rax
 lea r11,[rip+ws265_temp_regs]
 xor ecx,ecx
.L266_bind_copy:
 mov edx,[r11+rcx*4]
 mov [r10+rcx*4],edx
 inc ecx
 cmp ecx,WS265_MAX_FIELDS
 jb .L266_bind_copy
 mov eax,[rip+ws185_argpos]
 add eax,[rip+ws266_field]
 mov [rip+ws185_argpos],eax
 ret

/* EDI callee ordinal, ECX flattened slot, RDX typed-id staging array.
 * Accept only existing same-nominal-type locals as by-value parameters.
 * Caller handles commas, parentheses, and 16-slot limit. Returns N fields. */
ws266_collect_struct_arg:
 mov [rip+ws266_collect_func],edi
 mov [rip+ws266_collect_pos],ecx
 mov [rip+ws266_collect_dest],rdx
 mov eax,edi
 shl eax,4
 add eax,ecx
 lea r10,[rip+ws266_arg_kind]
 mov eax,[r10+rax*4]
 test eax,eax
 jle fail_bad
 mov [rip+ws266_collect_type],eax
.ifdef KRU_R314_ARRAYS
 call ws314_peek
 cmp al,'['
 je ws314_argument_literal
.endif
 call ws_ident
 call ws_lookup
 jc ws269_collect_constructor_argument
 lea r10,[rip+ws265_instance_type]
 mov edx,[r10+rax*4]
 cmp edx,[rip+ws266_collect_type]
 jne fail_bad
 mov [rip+ws266_collect_local],eax
 mov eax,[rip+ws266_collect_type]
 dec eax
 imul eax,eax,WS265_TYPE_SIZE
 lea r10,[rip+ws265_types]
 mov ecx,[r10+rax+12]
 mov [rip+ws266_collect_count],ecx
 mov eax,[rip+ws266_collect_pos]
 add eax,ecx
 cmp eax,16
 ja fail_bad
 xor ecx,ecx
.L266_collect_each:
 cmp ecx,[rip+ws266_collect_count]
 jae .L266_collect_done
 mov eax,[rip+ws266_collect_func]
 shl eax,4
 add eax,[rip+ws266_collect_pos]
 add eax,ecx
 lea r10,[rip+ws266_arg_kind]
 mov eax,[r10+rax*4]
 test ecx,ecx
 je .L266_collect_check_first
 cmp eax,-1
 jne fail_bad
 jmp .L266_collect_kind_ok
.L266_collect_check_first:
 cmp eax,[rip+ws266_collect_type]
 jne fail_bad
.L266_collect_kind_ok:
 mov eax,[rip+ws266_collect_local]
 shl eax,6
 lea r10,[rip+ws265_instance_regs]
 add r10,rax
 mov eax,[r10+rcx*4]
 mov rdx,[rip+ws266_collect_dest]
 mov edi,[rip+ws266_collect_pos]
 add edi,ecx
 mov [rdx+rdi*8],rax
 inc ecx
 jmp .L266_collect_each
.L266_collect_done:
 mov eax,[rip+ws266_collect_count]
 ret

.section .bss
.p2align 4
ws266_arg_kind: .skip KRU_MAX_FUNCTIONS*16*4
ws266_sig_ptr: .skip 8
ws266_sig_len: .skip 4
ws266_type_cursor: .skip 8
ws266_scan_type: .skip 4
ws266_field: .skip 4
ws266_add_tag: .skip 4
ws266_add_kind: .skip 4
ws266_bind_type: .skip 4
ws266_collect_type: .skip 4
ws266_collect_local: .skip 4
ws266_collect_pos: .skip 4
ws266_collect_func: .skip 4
ws266_collect_count: .skip 4
ws266_collect_dest: .skip 8
