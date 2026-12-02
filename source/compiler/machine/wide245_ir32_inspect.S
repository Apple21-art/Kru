/* R245: native no-narrowing structural verifier for KRMIR242/KRMTYP42.
 * This is deliberately NOT a semantic Machine IR verifier or codegen path.
 * It accepts 32-bit record counts and register identifiers when the packet
 * fits the explicitly configured source-input budget.  O(1) extra memory.
 */
.section .text
r245_inspect_ir32:
    lea r14,[r12+r8]
    cmp r8d,32
    jb r245_inspect_failure
    mov eax,[r12+8]
    test eax,eax
    jz r245_inspect_failure
    cmp eax,KRU_MAX_FUNCTIONS
    ja r245_inspect_failure
    mov [rip+r245_total_functions],eax
    mov eax,[r12+12]
    test eax,eax
    jz r245_inspect_failure
    mov [rip+r245_total_records],eax
    /* All arithmetic uses unsigned 64-bit widths.  Size checks precede
     * pointer computations and dereferences, even for adversarial u32s. */
    mov eax,[rip+r245_total_functions]
    shl rax,4
    mov edx,[rip+r245_total_records]
    imul rdx,rdx,20
    add rax,rdx
    add rax,32
    cmp rax,r8
    ja r245_inspect_failure
    lea r13,[r12+16]
    xor r11d,r11d                 /* next record number */
    xor ebx,ebx
.L245_directory:
    cmp ebx,[rip+r245_total_functions]
    jae .L245_directory_done
    mov eax,[r13]
    cmp eax,r11d
    jne r245_inspect_failure
    cmp dword ptr [r13+12],0
    jne r245_inspect_failure
    mov eax,[r13+4]
    test eax,eax
    jz r245_inspect_failure
    add r11,rax                   /* no u32 overflow accepted */
    cmp r11d,[rip+r245_total_records]
    ja r245_inspect_failure
    mov eax,0xffffffff
    cmp r11,rax
    ja r245_inspect_failure
    mov eax,[r13+8]
    cmp eax,16
    ja r245_inspect_failure
    test ebx,ebx
    jne .L245_dir_ok
    cmp eax,1
    ja r245_inspect_failure
.L245_dir_ok:
    add r13,16
    inc ebx
    jmp .L245_directory
.L245_directory_done:
    cmp r11d,[rip+r245_total_records]
    jne r245_inspect_failure
    /* Each function has a final RET, as required by the existing Machine
     * container contract; validate 32-bit offsets without narrowing. */
    mov esi,[rip+r245_total_functions]
    lea rdi,[r12+16]
.L245_end_record:
    mov eax,[rdi]
    add eax,[rdi+4]
    jc r245_inspect_failure
    dec eax
    imul rax,rax,20
    cmp byte ptr [r13+rax],6
    je .L270_inspect_terminal_ok
    cmp byte ptr [r13+rax],110  /* pair-return packet, semantic checks later */
    jne r245_inspect_failure
.L270_inspect_terminal_ok:
    add rdi,16
    dec rsi
    jnz .L245_end_record
    /* Verify each record's structural reserved bits and lexical range.
     * Opcode-specific legality and SSA dominance are NOT implied. */
    mov ecx,[rip+r245_total_records]
.L245_record:
    test ecx,ecx
    jz .L245_record_done
    cmp word ptr [r13+2],0
    jne r245_inspect_failure
    cmp byte ptr [r13+1],64
    ja r245_inspect_failure
    mov eax,[r13+4]           /* inspect the actual 32-bit operand fields */
    cmp eax,[rip+r245_max_field]
    jbe .L245_field_a
    mov [rip+r245_max_field],eax
.L245_field_a:
    mov eax,[r13+8]
    cmp eax,[rip+r245_max_field]
    jbe .L245_field_b
    mov [rip+r245_max_field],eax
.L245_field_b:
    mov eax,[r13+12]
    cmp eax,[rip+r245_max_field]
    jbe .L245_field_done
    mov [rip+r245_max_field],eax
.L245_field_done:
    add r13,20
    dec ecx
    jmp .L245_record
.L245_record_done:
    lea rdx,[r13+16]
    cmp rdx,r14
    ja r245_inspect_failure
    mov rax,0x32345059544d524b /* KRMTYP42 */
    cmp qword ptr [r13],rax
    jne r245_inspect_failure
    mov eax,[r13+8]
    cmp eax,[rip+r245_total_functions]
    jne r245_inspect_failure
    mov eax,[r13+12]
    cmp eax,[rip+r245_total_records]
    jne r245_inspect_failure
    add r13,16
    xor ebx,ebx
.L245_type:
    cmp ebx,[rip+r245_total_functions]
    jae .L245_type_done
    lea rdx,[r13+22]
    cmp rdx,r14
    ja r245_inspect_failure
    movzx eax,byte ptr [r13]       /* return type */
    cmp eax,1
    jb r245_inspect_failure
    cmp eax,10
    ja r245_inspect_failure
    mov edx,[r13+17]              /* 32-bit live register count */
    test edx,edx
    jz r245_inspect_failure
    cmp edx,[rip+r245_max_vregs]
    jbe .L245_max_ok
    mov [rip+r245_max_vregs],edx
.L245_max_ok:
    lea rax,[r13+rdx+22]
    cmp rax,r14
    ja r245_inspect_failure
    cmp byte ptr [rax-1],0       /* sentinel */
    jne r245_inspect_failure
    /* All 16 declared param tags are 0 or valid typed tags. */
    lea rsi,[r13+1]
    mov ecx,16
.L245_param_tag:
    movzx eax,byte ptr [rsi]
    cmp eax,10
    ja r245_inspect_failure
    inc rsi
    dec ecx
    jnz .L245_param_tag
    /* All register type tags are <=10, including optional unknown=0. */
    mov ecx,edx
    lea rsi,[r13+21]
.L245_reg_tag:
    movzx eax,byte ptr [rsi]
    cmp eax,10
    ja r245_inspect_failure
    inc rsi
    dec ecx
    jnz .L245_reg_tag
    lea r13,[rsi+1]
    inc ebx
    jmp .L245_type
.L245_type_done:
    cmp r13,r14
    je .L245_success
    lea rdx,[r13+12]
    cmp rdx,r14
    ja r245_inspect_failure
    mov rax,0x37385254534d524b /* KRMSTR87 */
    cmp qword ptr [r13],rax
    jne r245_inspect_failure
    mov ecx,[r13+8]
    test ecx,ecx
    jz r245_inspect_failure
    cmp ecx,KRU_MAX_STRING_BYTES
    ja r245_inspect_failure
    lea rdx,[r13+rcx+12]
    cmp rdx,r14
    jne r245_inspect_failure
.L245_success:
    lea rsi,[rip+r245_message1]
    mov edx,r245_message1_end-r245_message1
    call ws_diag_write192
    mov eax,[rip+r245_total_functions]
    call ws_diag_decimal192
    lea rsi,[rip+r245_message2]
    mov edx,r245_message2_end-r245_message2
    call ws_diag_write192
    mov eax,[rip+r245_total_records]
    call ws_diag_decimal192
    lea rsi,[rip+r245_message3]
    mov edx,r245_message3_end-r245_message3
    call ws_diag_write192
    mov eax,[rip+r245_max_vregs]
    call ws_diag_decimal192
    lea rsi,[rip+r245_message4]
    mov edx,r245_message4_end-r245_message4
    call ws_diag_write192
    mov eax,[rip+r245_max_field]
    call ws_diag_decimal192
    lea rsi,[rip+r240_line_end]
    mov edx,r240_line_end_end-r240_line_end
    call ws_diag_write192
    ret
r245_inspect_failure:
    lea rsi,[rip+r245_invalid]
    mov edx,r245_invalid_end-r245_invalid
    call ws_diag_write192
    jmp fail_bad
.section .rodata
r245_message1: .ascii "kru IR32 structure: functions="
r245_message1_end:
r245_message2: .ascii " records="
r245_message2_end:
r245_message3: .ascii " max-vregs="
r245_message3_end:
r245_message4: .ascii " max-operand-field="
r245_message4_end:
r245_invalid: .ascii "kru IR32 structural inspection failed\n"
r245_invalid_end:
.section .bss
r245_inspect_flag: .skip 4
r245_total_functions: .skip 4
r245_total_records: .skip 4
r245_max_vregs: .skip 4
r245_max_field: .skip 4
