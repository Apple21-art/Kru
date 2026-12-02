/* Short System V integer returns for complete functions covered by one
 * verified affine loop summary. No code has been emitted on rejection.
 * The caller has already verified SSA, allocation and all loop exits. */
.section .text
c306_module_return:
    cmp dword ptr [rip+c295_stack_only],0
    jne .L306_normal
    cmp dword ptr [rip+c303_function],0
    je .L306_normal
    cmp dword ptr [rip+c294_b],3
    je c307_recurrence
    cmp dword ptr [rip+c294_b],4
    jne .L306_normal
    cmp dword ptr [rip+c297_count],1
    jne .L306_normal
    lea r12,[rip+c294_blocks]
    cmp dword ptr [r12+12],-1     /* unique edge from the entry */
    jne .L306_normal
    mov eax,[r12+8]
    cmp eax,3
    ja .L306_normal
    test eax,eax
    jz .L306_normal
    imul ecx,eax,72
    lea r14,[rip+c297_plans]
    add r14,rcx
    cmp dword ptr [r14+24],1     /* verified modular affine recurrence */
    jne .L306_normal
    cmp dword ptr [r14+4],0
    je .L306_normal
    mov ecx,[r14+8]
    test ecx,ecx
    jz .L306_normal
    imul ecx,ecx,20
    lea rbp,[r12+rcx]           /* plan exit, distinct from header and body */

    /* An effect, checked shift or call in the entry must still execute.
     * Only parameter binding, literals, copies and unconditional flow can
     * be skipped. The default validator has already checked their fields. */
    xor ecx,ecx
    lea rsi,[rip+c294_ssa]
.L306_entry:
    cmp ecx,[r12+4]
    jae .L306_exit_start
    mov eax,[rsi]
    cmp eax,C303_ENTRY
    je .L306_entry_next
    cmp eax,C303_PARAM
    je .L306_entry_next
    cmp eax,1
    je .L306_entry_next
    cmp eax,25
    je .L306_entry_next
    cmp eax,11
    je .L306_entry_next
    cmp eax,7
    jne .L306_normal
.L306_entry_next:
    inc ecx
    add rsi,20
    jmp .L306_entry
.L306_exit_start:
    mov ecx,[rbp]
    imul eax,ecx,20
    lea rsi,[rip+c294_ssa]
    add rsi,rax
.L306_exit:
    mov eax,[rsi]
    cmp eax,6
    je .L306_result
    cmp eax,11
    je .L306_exit_next
    cmp eax,1
    je .L306_exit_next
    cmp eax,25
    jne .L306_normal
.L306_exit_next:
    add rsi,20
    inc ecx
    cmp ecx,[rbp+4]
    jb .L306_exit
    jmp .L306_normal
.L306_result:
    inc ecx
    cmp ecx,[rbp+4]
    jne .L306_normal
    mov eax,[rsi+8]
    call c294_root
    cmp eax,[r14+16]           /* return the accumulator, not the counter */
    jne .L306_normal

    /* Find the accumulator's vreg by its canonical header PHI ID. Read
     * the input on edge entry -> header, not the value on the backedge. */
    mov ecx,[rip+c294_v]
    mov edx,[r14]
    imul edx,ecx
    lea rdi,[rip+c294_phi]
    lea rdi,[rdi+rdx*4]
    repne scasd
    jne .L306_normal
    mov edx,[rip+c294_v]
    sub edx,ecx
    dec edx
    lea rdi,[rip+c294_out]
    mov eax,[rdi+rdx*4]
    test eax,eax
    jz .L306_normal
    call c294_root
    mov r13d,[r14+28]          /* 32 or 64, validated by c297 */
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne .L306_constant_seed
    cmp eax,[rip+c294_n]
    ja .L306_normal
    dec eax
    imul eax,eax,20
    lea rsi,[rip+c294_ssa]
    add rsi,rax
    cmp dword ptr [rsi],C303_PARAM
    jne .L306_normal
    mov ecx,[rsi+16]           /* verified formal ordinal */
    lea r15,[rip+c294_output]
    cmp qword ptr [r14+48],0
    je .L306_offset_only
    /* Build the source ModRM for MOV or three-operand immediate IMUL.
     * Stack arguments address the incoming frame before any adjustment. */
    xor r8d,r8d                /* REX.B for R8/R9 */
    xor r9d,r9d                /* optional incoming stack offset */
    cmp ecx,6
    jae .L306_stack_input
    lea rdx,[rip+c303_arg_regs]
    movzx edx,byte ptr [rdx+rcx]
    mov r8d,edx
    shr r8d,3
    and edx,7
    or edx,0xc0
    jmp .L306_prefix
.L306_stack_input:
    lea r9d,[rcx*8-40]         /* ordinal 6 -> [rsp+8] */
    mov edx,0x44               /* [rsp+disp8], SIB follows */
.L306_prefix:
    cmp r13d,64
    jne .L306_rex
    or r8d,8
.L306_rex:
    test r8d,r8d
    jz .L306_mul
    or r8d,0x40
    C294_BYTE r8b
.L306_mul:
    mov rax,[r14+48]
    cmp rax,1
    je .L306_move
    movsxd rsi,eax
    cmp r13d,32
    je .L306_small_mul
    cmp rax,rsi
    jne .L306_move
.L306_small_mul:
    movsx esi,al
    cmp eax,esi
    jne .L306_mul32
    C294_BYTE 0x6b
    call .L306_operand
    C294_BYTE al
    jmp .L306_add
.L306_mul32:
    C294_BYTE 0x69
    call .L306_operand
    C294_DWORD eax
    jmp .L306_add
.L306_move:
    C294_BYTE 0x8b
    call .L306_operand
    cmp rax,1
    je .L306_add
    call c297_literal_rcx
    C294_BYTE 0x48
    C294_BYTE 0x0f
    C294_BYTE 0xaf
    C294_BYTE 0xc1
.L306_add:
    mov rax,[r14+56]
    test rax,rax
    jz .L306_ret
    mov edx,0x05               /* ADD EAX/RAX, immediate or RCX */
    call c297_emit_alu
    jmp .L306_ret
.L306_operand:
    C294_BYTE dl
    test r9d,r9d
    jz 1f
    C294_BYTE 0x24
    C294_BYTE r9b
1:  ret
.L306_constant_seed:
    lea rdx,[rip+c296_value]
    mov rax,[rdx+rax*8]
    imul rax,[r14+48]
    add rax,[r14+56]
    lea r15,[rip+c294_output]
    jmp .L306_literal
.L306_offset_only:
    mov rax,[r14+56]
.L306_literal:
    cmp r13d,32
    je .L306_word
    mov edx,eax
    cmp rax,rdx
    je .L306_word
    C294_BYTE 0x48
    C294_BYTE 0xb8
    mov [r15],rax
    add r15,8
    jmp .L306_ret
.L306_word:
    test eax,eax
    jnz 1f
    C294_BYTE 0x31
    C294_BYTE 0xc0
    jmp .L306_ret
1:  C294_BYTE 0xb8
    C294_DWORD eax
.L306_ret:
    C294_BYTE 0xc3
    jmp c303_finish_code
.L306_normal:
    call c301_layout
    jmp c303_prologue
