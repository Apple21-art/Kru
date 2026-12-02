/* Fixed scalar arrays reuse the internal, by-value flattened argument ABI.
 * A zero name length distinguishes structural array shapes from nominal types.
 * No source identifier or field name can have zero length. */
.section .text
ws314_peek:
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    movzx eax,byte ptr [rax]
    ret

/* A nonempty unsigned decimal token bounded by the flattened ABI limit.
 * Bound each digit before multiplying again, including on arbitrarily long input. */
ws314_decimal:
    call ws314_peek
    mov rdx,[rip+ws_cur]
    mov rsi,rdx
    xor eax,eax
.L314_digit:
    cmp rdx,[rip+ws_end]
    jae .L314_digits_done
    movzx ecx,byte ptr [rdx]
    sub ecx,'0'
    cmp ecx,9
    ja .L314_digits_done
    imul eax,eax,10
    add eax,ecx
    cmp eax,WS265_MAX_FIELDS
    ja fail_bad
    inc rdx
    jmp .L314_digit
.L314_digits_done:
    cmp rsi,rdx
    je fail_bad
    mov [rip+ws_cur],rdx
    ret

ws314_array_type:
    mov dil,'['
    call ws_char
    call ws_type
    cmp eax,4
    ja fail_bad
    push rax
    call ws314_peek
    cmp al,';'
    jne fail_bad                 /* separator inside the array type */
    mov dil,';'
    call ws_char
    call ws314_decimal
    test eax,eax
    jz fail_bad
    push rax
    mov dil,']'
    call ws_char
    pop rcx
    pop rdi
/* edi = scalar tag, ecx = length, eax = interned type index. */
ws314_shape:
    xor eax,eax
    lea r10,[rip+ws265_types]
.L314_shape_find:
    cmp eax,[rip+ws265_type_count]
    jae .L314_shape_new
    cmp dword ptr [r10+8],0
    jne .L314_shape_next
    cmp [r10+12],ecx
    jne .L314_shape_next
    cmp [r10+28],edi
    je .L314_shape_done
.L314_shape_next:
    add r10,WS265_TYPE_SIZE
    inc eax
    jmp .L314_shape_find
.L314_shape_new:
    cmp eax,WS265_MAX_TYPES
    jae fail_bad
    inc dword ptr [rip+ws265_type_count]
    mov dword ptr [r10+8],0
    mov [r10+12],ecx
.L314_shape_slot:
    mov dword ptr [r10+24],0
    mov [r10+28],edi
    add r10,16
    dec ecx
    jnz .L314_shape_slot
.L314_shape_done:
    ret

/* Called instead of the ordinary initializer with exactly its caller frame.
 * Keep all in-progress fields on our own stack across nested source expressions. */
ws314_initializer:
    call ws314_peek
    cmp al,'['
    je .L314_literal
    cmp dword ptr [rip+ws314_decl_type],0
    je ws265_try_initializer
    call ws_ident
    call ws_lookup
    jc fail_bad
    lea r10,[rip+ws265_instance_type]
    mov edx,[r10+rax*4]
    cmp edx,[rip+ws314_decl_type]
    jne fail_bad
    mov [rip+ws265_copy_source],eax
    dec edx
    mov [rip+ws265_build_type],edx
    mov dword ptr [rip+ws265_copy_field],0
    jmp .L265_copy_one
.L314_literal:
    cmp dword ptr [rip+ws265_can_aggregate],1
    jne fail_bad
    cmp dword ptr [rip+ws_own214],0
    jne fail_bad
    mov eax,[rip+ws314_decl_type]
    xor edx,edx
    jmp ws314_literal_fields

ws314_argument_literal:
    mov eax,[rip+ws266_collect_type]
    dec eax
    imul ecx,eax,WS265_TYPE_SIZE
    lea r10,[rip+ws265_types]
    add r10,rcx
    cmp dword ptr [r10+8],0
    jne fail_bad
    mov ecx,[rip+ws266_collect_pos]
    mov edx,[r10+12]
    add edx,ecx
    cmp edx,16
    ja fail_bad
    mov rdx,[rip+ws266_collect_dest]
    lea rdx,[rdx+rcx*8]
    inc eax
ws314_literal_fields:
    push rbp
    mov rbp,rsp
    sub rsp,96
    mov [rbp-88],rdx
    mov ecx,[rip+ws_expect]
    mov [rbp-92],ecx
    /* slots [rbp-80..-20], element tag, cap, count, explicit shape */
    mov dword ptr [rbp-4],0
    mov dword ptr [rbp-8],WS265_MAX_FIELDS
    mov dword ptr [rbp-12],1
    mov [rbp-16],eax
    test eax,eax
    jz .L314_literal_open
    dec eax
    imul eax,eax,WS265_TYPE_SIZE
    lea rdx,[rip+ws265_types]
    mov ecx,[rdx+rax+12]
    mov [rbp-8],ecx
    mov ecx,[rdx+rax+28]
    mov [rbp-12],ecx
.L314_literal_open:
    mov dil,'['
    call ws_char
.L314_element:
    call ws314_peek
    cmp al,']'
    je .L314_close
    mov ecx,[rbp-4]
    cmp ecx,[rbp-8]
    jae fail_bad
    mov eax,[rbp-12]
    mov [rip+ws_expect],eax
    call ws_expr
    mov edi,[rip+ws_lasttype]
    cmp edi,1
    jb fail_bad
    cmp edi,4
    ja fail_bad
    cmp dword ptr [rbp-16],0
    jne .L314_check_element
    cmp dword ptr [rbp-4],0
    jne .L314_check_element
    mov [rbp-12],edi
.L314_check_element:
    cmp edi,[rbp-12]
    jne fail_bad
    push rax
    call ws_newreg
    pop rdx
    mov ecx,[rbp-4]
    mov [rbp+rcx*4-80],eax
    mov esi,eax
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    inc dword ptr [rbp-4]
    call ws314_peek
    cmp al,']'
    je .L314_close
    mov dil,','
    call ws_char
    jmp .L314_element
.L314_close:
    mov dil,']'
    call ws_char
    mov eax,[rbp-16]
    test eax,eax
    jnz .L314_fill
    mov ecx,[rbp-4]
    test ecx,ecx
    jz fail_bad
    mov edi,[rbp-12]
    call ws314_shape
    inc eax
    mov [rbp-16],eax
    jmp .L314_install
.L314_fill:
    mov ecx,[rbp-4]
    cmp ecx,[rbp-8]
    jae .L314_install
    mov edi,[rbp-12]
    xor esi,esi
    call ws_const
    mov ecx,[rbp-4]
    mov [rbp+rcx*4-80],eax
    inc dword ptr [rbp-4]
    jmp .L314_fill
.L314_install:
    mov rdi,[rbp-88]
    test rdi,rdi
    jz .L314_local_literal
    xor ecx,ecx
.L314_pass_element:
    mov eax,[rbp+rcx*4-80]
    mov [rdi+rcx*8],rax
    inc ecx
    cmp ecx,[rbp-4]
    jb .L314_pass_element
    mov eax,[rbp-92]
    mov [rip+ws_expect],eax
    mov eax,ecx
    leave
    ret
.L314_local_literal:
    mov dil,';'
    call ws_char
    mov eax,[rbp-16]
    dec eax
    mov [rip+ws265_build_type],eax
    mov ecx,[rbp-4]
    lea rsi,[rbp-80]
    lea rdi,[rip+ws265_temp_regs]
    rep movsd
    leave
    jmp .L265_register_instance

/* Resolve a constant index straight to a typed virtual register. */
ws314_access:
    push rcx                         /* read or assignment */
    push rax                         /* local index */
    push rdx                         /* shape descriptor */
    call ws314_peek
    cmp al,'.'
    jne .L314_subscript
    mov dil,'.'
    call ws_char
    lea rdi,[rip+ws314_len]
    call ws_word
    test eax,eax
    jz fail_bad
    pop rdx
    pop rax
    pop rcx
    mov esi,[rdx+12]
    mov edi,1
    call ws_const
    mov dword ptr [rip+ws_lasttype],1
    ret
.L314_subscript:
    mov dil,'['
    call ws_char
    pop rdx
    pop rax
    pop rcx
    push rbp
    mov rbp,rsp
    sub rsp,40
    mov [rbp-40],ecx
    mov [rbp-8],rax
    mov [rbp-16],rdx
    mov ecx,[rip+ws_expect]
    mov [rbp-20],ecx
    call ws314_peek
    mov rsi,[rip+ws_cur]
    mov rdi,rsi
.L314_probe_index:
    cmp rdi,[rip+ws_end]
    jae fail_bad
    movzx ecx,byte ptr [rdi]
    sub ecx,'0'
    cmp ecx,9
    ja .L314_probe_end
    inc rdi
    jmp .L314_probe_index
.L314_probe_end:
    cmp rsi,rdi
    je .L314_dynamic
    push rsi
    mov [rip+ws_cur],rdi
    call ws314_peek
    pop rsi
    mov [rip+ws_cur],rsi
    cmp al,']'
    jne .L314_dynamic
    call ws314_decimal
    mov [rbp-24],eax
    mov dil,']'
    call ws_char
    mov rdx,[rbp-16]
    mov ecx,[rbp-24]
    cmp ecx,[rdx+12]
    jae fail_bad
    mov eax,[rdx+28]
    mov [rip+ws_lasttype],eax
    mov eax,[rbp-8]
    shl eax,6
    lea rdx,[rip+ws265_instance_regs]
    add rax,rdx
    mov eax,[rax+rcx*4]
    mov edx,-1
    leave
    ret
.L314_dynamic:
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    push rax
    mov dil,']'
    call ws_char
    mov edi,1
    call ws_newreg
    mov [rbp-24],eax
    mov esi,eax
    pop rdx
    mov rax,[rbp-16]
    mov r8d,[rax+12]
    mov edi,112
    xor ecx,ecx
    call ws_emit
    mov dword ptr [rip+ws314_bounds_used],1
    mov rdx,[rbp-16]
    mov edi,[rdx+28]
    call ws_newreg
    mov [rbp-28],eax
    cmp dword ptr [rbp-40],0
    je .L314_gather
    call ws314_peek
    cmp al,'='
    je .L314_result
.L314_gather:
    mov esi,[rbp-28]
    mov eax,[rbp-8]
    shl eax,6
    lea rdx,[rip+ws265_instance_regs]
    mov edx,[rdx+rax]
    call ws314_move
    mov dword ptr [rbp-32],1
    mov dword ptr [rbp-36],0
    call ws314_select
.L314_result:
    mov edx,[rbp-20]
    mov [rip+ws_expect],edx
    mov rdx,[rbp-16]
    mov eax,[rdx+28]
    mov [rip+ws_lasttype],eax
    mov eax,[rbp-28]
    mov edx,[rbp-24]
    leave
    ret

ws314_move:
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    jmp ws_emit

/* rbp belongs to the read or write. Emit one equality-guarded copy
 * per selectable element. Single evaluation of index and RHS across calls. */
ws314_select:
    mov rdx,[rbp-16]
    mov esi,[rbp-32]
    cmp esi,[rdx+12]
    jae .L314_select_done
    mov edi,1
    call ws_const
    mov edx,eax
    mov esi,[rbp-24]
    mov edi,9
    mov ecx,1
    call ws_bin
    mov edx,eax
    mov edi,8
    xor esi,esi
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    push rax
    mov eax,[rbp-8]
    shl eax,6
    lea rdx,[rip+ws265_instance_regs]
    add rdx,rax
    mov eax,[rbp-32]
    mov edx,[rdx+rax*4]
    mov esi,[rbp-28]
    cmp dword ptr [rbp-36],0
    je .L314_copy_selected
    xchg edx,esi
.L314_copy_selected:
    call ws314_move
    pop rsi
    mov edi,[rip+ws_nrec]
    call ws_patch
    inc dword ptr [rbp-32]
    jmp ws314_select
.L314_select_done:
    ret

ws314_assignment:
    push rbp
    mov rbp,rsp
    sub rsp,72
    mov [rbp-8],rax
    mov [rbp-16],rdx
    imul ecx,eax,24
    lea rdx,[rip+ws_locals]
    cmp dword ptr [rdx+rcx+20],1
    jne fail_bad
    call ws314_peek
    cmp al,'['
    jne fail_bad
    mov rax,[rbp-8]
    mov rdx,[rbp-16]
    mov ecx,1
    call ws314_access
    mov [rbp-28],eax
    mov [rbp-24],edx
    lea r10,[rbp-72]
    mov [r10+12],eax
    mov ecx,[rip+ws_lasttype]
    mov [r10+16],ecx
    mov dword ptr [r10+20],1
    call .Lws_stmt_not_indexed189
    cmp dword ptr [rbp-24],-1
    je .L314_assignment_done
    mov dword ptr [rbp-32],0
    mov dword ptr [rbp-36],1
    call ws314_select
.L314_assignment_done:
    leave
    ret

/* EAX holds the index at runtime. An unsigned compare rejects all negative
 * i32 indices as well. Both emitters check the immediate before this point. */
ws314_emit_bounds:
    mov word ptr [r15],0xf883       /* cmp eax,imm8 */
    mov al,[r14+16]
    mov [r15+2],al
    add r15,3
    mov rax,[r9]
    test rax,rax
    jnz .L314_existing_trap
    lea rax,[r15+2]
    mov [r9],rax
    mov byte ptr [r15],0x72         /* jb over the cold bounds diagnostic */
    mov byte ptr [r15+1],.L314_trap_end-.L314_trap
    add r15,2
    lea rsi,[rip+.L314_trap]
    mov ecx,.L314_trap_end-.L314_trap
    mov rdi,r15
    rep movsb
    mov r15,rdi
    ret
.L314_existing_trap:
    mov word ptr [r15],0x830f      /* jae rel32 */
    sub rax,r15
    sub eax,6
    mov [r15+2],eax
    add r15,6
    ret

/* A missing statement terminator is valid only when the exact whitespace
 * or comment span ending at the next token contains a line break. */
ws314_newline_before:
    cmp rax,[rip+ws314_gap_end]
    jne .L314_same_line
    mov rcx,[rip+ws314_gap_begin]
.L314_gap_byte:
    cmp rcx,rax
    jae .L314_same_line
    cmp byte ptr [rcx],10
    je .L314_new_line
    inc rcx
    jmp .L314_gap_byte
.L314_same_line:
    clc
    ret
.L314_new_line:
    stc
    ret

.section .rodata
ws314_len: .asciz "len"
.section .bss
.p2align 2
ws314_decl_type: .skip 4

ws314_bounds_used: .skip 4
.p2align 3
ws314_gap_begin: .skip 8
ws314_gap_end: .skip 8
.section .rodata
.L314_trap:
    mov edi,2
    lea rsi,[rip+.L314_message]
    mov edx,.L314_trap_end-.L314_message
    mov eax,1
    syscall
    mov edi,101
    mov eax,60
    syscall
.L314_message:
    .ascii "kru: array index out of bounds\n"
.L314_trap_end:
