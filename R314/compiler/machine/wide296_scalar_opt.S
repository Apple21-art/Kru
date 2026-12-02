/* R296: typed constant rematerialization, immediate instruction selection,
 * direct allocated-destination ALU encoding, and proven compare/branch fusion.
 * Canonical SSA is retained. Effectful operations and invalid shifts never fold.
 */
.section .bss
c296_const: .skip C295_MAX
c296_value: .skip C295_MAX*8
c296_uses: .skip C295_MAX*4
c296_flags: .skip C295_MAX
c296_pending: .skip 4
c296_target: .skip 4
c296_lhs: .skip 4
c296_rhs: .skip 4
c296_rhs_value: .skip 8
c296_rex: .skip 4
c296_literal_target: .skip 4
c296_literal_value: .skip 8
.section .text
c296_prepare:
1:  mov dword ptr [rip+c294_changed],0
    xor ebx,ebx
c296_fold_record:
    cmp ebx,[rip+c294_n]
    jae c296_fold_done
    imul rax,rbx,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    mov edi,[r14+4]
    test edi,edi
    jz c296_fold_next
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rdi],0
    jne c296_fold_next
    mov r10d,[r14]
    cmp r10d,1
    je c296_fold_literal
    cmp r10d,25
    je c296_fold_high
    cmp r10d,11
    je c296_fold_next
    cmp r10d,38
    je c296_fold_next
    cmp r10d,43
    je c296_fold_next
.ifdef KRU_R313_DIV
    /* A quotient can trap even if unused. Never enter the shift or
       other generic folding paths for this operation. */
.ifdef KRU_R314_ARRAYS
    cmp r10d,112
    je c296_fold_next
.endif
    cmp r10d,35
    je c296_fold_next
.endif
    mov eax,[r14+8]
    test eax,eax
    jz c296_fold_next
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je c296_fold_next
    lea rdx,[rip+c296_value]
    mov r8,[rdx+rax*8]
    mov eax,[r14+12]
    test eax,eax
    jz c296_fold_next
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je c296_fold_next
    lea rdx,[rip+c296_value]
    mov r9,[rdx+rax*8]
    lea rdx,[rip+c294_stag]
    movzx r11d,byte ptr [rdx+rdi]
    mov rax,r8
    mov rdx,r9
    cmp r10d,2
    je c296_fold_add
    cmp r10d,3
    je c296_fold_sub
    cmp r10d,4
    je c296_fold_mul
    cmp r10d,19
    je c296_fold_and
    cmp r10d,26
    je c296_fold_and
    cmp r10d,20
    je c296_fold_xor
    cmp r10d,27
    je c296_fold_xor
    cmp r10d,21
    je c296_fold_or
    cmp r10d,28
    je c296_fold_or
    cmp r10d,9
    je c296_fold_eq
    cmp r10d,14
    je c296_fold_eq
    cmp r10d,12
    je c296_fold_slt32
    cmp r10d,24
    je c296_fold_slt64
    cmp r10d,37
    je c296_fold_ult
    cmp r10d,33
    je c296_fold_ult
    mov ecx,32
    cmp r11d,2
    je 2f
    cmp r11d,3
    jne 3f
2:  mov ecx,64
3:  cmp r9,rcx
    jae c296_fold_next /* preserve the runtime trap even when result is dead */
    mov ecx,r9d
    cmp r11d,2
    je c296_fold_shift64
    cmp r11d,3
    je c296_fold_shift64
    cmp r10d,22
    je 4f
    cmp r10d,23
    je 5f
    shr eax,cl
    jmp c296_fold_normalize
4:  shl eax,cl
    jmp c296_fold_normalize
5:  sar eax,cl
    jmp c296_fold_normalize
c296_fold_shift64:
    cmp r10d,29
    je 4f
    cmp r10d,30
    je 5f
    shr rax,cl
    jmp c296_fold_normalize
4:  shl rax,cl
    jmp c296_fold_normalize
5:  sar rax,cl
    jmp c296_fold_normalize
c296_fold_add:
    add rax,rdx
    jmp c296_fold_normalize
c296_fold_sub:
    sub rax,rdx
    jmp c296_fold_normalize
c296_fold_mul:
    imul rax,rdx
    jmp c296_fold_normalize
c296_fold_and:
    and rax,rdx
    jmp c296_fold_normalize
c296_fold_xor:
    xor rax,rdx
    jmp c296_fold_normalize
c296_fold_or:
    or rax,rdx
    jmp c296_fold_normalize
c296_fold_eq:
    cmp rax,rdx
    sete al
    movzx eax,al
    jmp c296_fold_normalize
c296_fold_slt32:
    cmp eax,edx
    setl al
    movzx eax,al
    jmp c296_fold_normalize
c296_fold_slt64:
    cmp rax,rdx
    setl al
    movzx eax,al
    jmp c296_fold_normalize
c296_fold_ult:
    cmp rax,rdx
    setb al
    movzx eax,al
c296_fold_normalize:
    cmp r11d,1
    je 1f
    cmp r11d,4
    jne c296_fold_commit
1:  mov eax,eax
    jmp c296_fold_commit
c296_fold_literal:
    lea rdx,[rip+c294_stag]
    movzx ecx,byte ptr [rdx+rdi]
    mov eax,[r14+16]
    cmp ecx,2
    je 1f
    cmp ecx,3
    jne c296_fold_commit
1:  movsxd rax,eax
    jmp c296_fold_commit
c296_fold_high:
    mov eax,[r14+16]
    shl rax,32
c296_fold_commit:
    lea rdx,[rip+c296_value]
    mov [rdx+rdi*8],rax
    lea rdx,[rip+c296_const]
    mov byte ptr [rdx+rdi],1
    mov dword ptr [rip+c294_changed],1
c296_fold_next:
    inc ebx
    jmp c296_fold_record
c296_fold_done:
    cmp dword ptr [rip+c294_changed],0
    jne c296_prepare
    /* Root use cardinality includes actual predecessor PHI inputs. */
    xor ebx,ebx
1:  cmp ebx,[rip+c294_n]
    jae c296_count_edges
    lea rdx,[rip+c294_owner]
    mov eax,[rdx+rbx*4]
    imul rax,rax,20
    lea rdx,[rip+c294_blocks]
    cmp dword ptr [rdx+rax+16],0
    je 2f
    imul rax,rbx,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    cmp dword ptr [r14],11
    je 2f
    mov eax,[r14+8]
    call c296_count_use
    mov eax,[r14+12]
    call c296_count_use
2:  inc ebx
    jmp 1b
c296_count_use:
    test eax,eax
    jz 1f
    call c294_root
    lea rdx,[rip+c296_uses]
    inc dword ptr [rdx+rax*4]
1:  ret
c296_count_edges:
    xor ebx,ebx
c296_count_block:
    cmp ebx,[rip+c294_b]
    jae c296_find_fusions
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je 4f
    xor r11d,r11d
1:  cmp r11d,2
    jae 4f
    mov r8d,[rdi+r11*4+8]
    cmp r8d,-1
    je 3f
    imul r8d,dword ptr [rip+c294_v]
    mov r9d,ebx
    imul r9d,dword ptr [rip+c294_v]
    xor r10d,r10d
2:  cmp r10d,[rip+c294_v]
    jae 3f
    lea eax,[r8+r10]
    lea rdx,[rip+c294_phi]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz 5f
    lea rdx,[rip+c294_alias]
    cmp [rdx+rax*4],eax
    jne 5f
    lea eax,[r9+r10]
    lea rdx,[rip+c294_out]
    mov eax,[rdx+rax*4]
    call c296_count_use
5:  inc r10d
    jmp 2b
3:  inc r11d
    jmp 1b
4:  inc ebx
    jmp c296_count_block
c296_find_fusions:
    xor ebx,ebx
1:  lea eax,[ebx+1]
    cmp eax,[rip+c294_n]
    jae 4f
    lea rdx,[rip+c294_owner]
    mov eax,[rdx+rbx*4]
    cmp eax,[rdx+rbx*4+4]
    jne 3f /* branch must be in the same basic block */
    imul rax,rbx,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    mov ecx,[r14]
    cmp ecx,9
    je 2f
    cmp ecx,14
    je 2f
    cmp ecx,12
    je 2f
    cmp ecx,24
    je 2f
    cmp ecx,33
    je 2f
    cmp ecx,37
    jne 3f
2:  mov r8d,[r14+4]
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+r8],0
    jne 3f
    lea rdx,[rip+c296_uses]
    cmp dword ptr [rdx+r8*4],1
    jne 3f
    cmp dword ptr [r14+20],8
    jne 3f
    mov eax,[r14+28]
    call c294_root
    cmp eax,r8d
    jne 3f
    lea rdx,[rip+c296_flags]
    mov byte ptr [rdx+r8],1
3:  inc ebx
    jmp 1b
4:  jmp c296_find_bool_chains
/* Emit a rematerialized literal to any physical target (EDX). */
c296_literal:
    mov [rip+c296_literal_target],edx
    lea rdx,[rip+c296_value]
    mov rax,[rdx+rax*8]
    mov [rip+c296_literal_value],rax
    mov edx,eax
    cmp rax,rdx
    jne c296_literal_wide
    mov edx,[rip+c296_literal_target]
    cmp edx,8
    jb 1f
    C294_BYTE 0x41
1:  and edx,7
    add edx,0xb8
    C294_BYTE dl
    C294_DWORD eax
    ret
c296_literal_wide:
    movsxd rdx,eax
    cmp rax,rdx
    jne 2f
    mov edx,[rip+c296_literal_target]
    shr edx,3
    or edx,0x48
    C294_BYTE dl
    C294_BYTE 0xc7
    mov edx,[rip+c296_literal_target]
    and edx,7
    or edx,0xc0
    C294_BYTE dl
    C294_DWORD eax
    ret
2:  mov edx,[rip+c296_literal_target]
    shr edx,3
    or edx,0x48
    C294_BYTE dl
    mov edx,[rip+c296_literal_target]
    and edx,7
    add edx,0xb8
    C294_BYTE dl
    mov [r15],rax
    add r15,8
    ret
c296_literal_rax:
    xor edx,edx
    jmp c296_literal
c296_literal_rcx:
    mov edx,1
    jmp c296_literal
.section .bss
c296_rhs_memory: .skip 4
c296_rhs_reg: .skip 4
c296_rhs_home: .skip 4
c296_compare_reverse: .skip 4
c296_alu_opcode: .skip 4
c296_alu_group: .skip 4
.section .text
c296_resolve_operands:
    mov eax,[r14+8]
    call c294_root
    mov [rip+c296_lhs],eax
    mov eax,[r14+12]
    call c294_root
    mov [rip+c296_rhs],eax
    ret
c296_emit_binary:
    call c296_resolve_operands
    /* Commute a literal LHS into the immediate position when valid. */
    mov eax,[rip+c296_lhs]
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je 2f
    mov ecx,[rip+c296_rhs]
    cmp byte ptr [rdx+rcx],0
    jne 2f
    cmp r10d,3
    je 2f
    cmp r10d,22
    je 2f
    cmp r10d,23
    je 2f
    cmp r10d,41
    je 2f
    cmp r10d,29
    je 2f
    cmp r10d,30
    je 2f
    cmp r10d,34
    je 2f
    mov [rip+c296_rhs],eax
    mov [rip+c296_lhs],ecx
2:  mov eax,[r14+4]
    lea rdx,[rip+c295_phys]
    movzx eax,byte ptr [rdx+rax]
    lea rdx,[rip+c295_regs]
    movzx eax,byte ptr [rdx+rax]
    mov [rip+c296_target],eax /* register zero is RAX for a spilled result */
    call c300_preserve_rhs
    mov eax,[rip+c296_lhs]
    call c296_load_target
    call c296_operation
    cmp dword ptr [rip+c296_target],0
    jne c294_emit_skip_copy
    jmp c294_emit_store
/* Targeted MOV handles a literal, a persistent GPR, or a real spill. */
c296_load_target:
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je 1f
    mov edx,[rip+c296_target]
    jmp c296_literal
1:  lea rdx,[rip+c295_phys]
    movzx edx,byte ptr [rdx+rax]
    test edx,edx
    jz 3f
    lea rax,[rip+c295_regs]
    movzx r8d,byte ptr [rax+rdx]
    mov ecx,[rip+c296_target]
    cmp r8d,ecx
    je 5f
    mov eax,r8d
    shr eax,3
    shl eax,2
    mov edx,ecx
    shr edx,3
    or eax,edx
    or eax,0x48
    C294_BYTE al
    C294_BYTE 0x89
    mov eax,r8d
    and eax,7
    shl eax,3
    and ecx,7
    or eax,ecx
    or eax,0xc0
    C294_BYTE al
    ret
3:  lea rdx,[rip+c294_home]
    mov r8d,[rdx+rax*4]
    test r8d,r8d
    jz c294_bad
    mov ecx,[rip+c296_target]
    mov eax,ecx
    shr eax,3
    shl eax,2
    or eax,0x49
    C294_BYTE al
    C294_BYTE 0x8b
    and ecx,7
    shl ecx,3
    or ecx,0x84
    C294_BYTE cl
    C294_BYTE 0x24
    mov eax,r8d
    shl eax,3
    C294_DWORD eax
5:  ret
c296_select_alu:
    mov eax,0x39
    mov edx,0xf8 /* CMP */
    cmp r10d,9
    je 9f
    cmp r10d,14
    je 9f
    cmp r10d,12
    je 9f
    cmp r10d,24
    je 9f
    cmp r10d,33
    je 9f
    cmp r10d,37
    je 9f
    mov eax,0x01
    mov edx,0xc0
    cmp r10d,2
    je 9f
    mov eax,0x29
    mov edx,0xe8
    cmp r10d,3
    je 9f
    mov eax,0x21
    mov edx,0xe0
    cmp r10d,19
    je 9f
    cmp r10d,26
    je 9f
    mov eax,0x31
    mov edx,0xf0
    cmp r10d,20
    je 9f
    cmp r10d,27
    je 9f
    mov eax,0x09
    mov edx,0xc8
9:  mov [rip+c296_alu_opcode],eax
    mov [rip+c296_alu_group],edx
    ret
c296_operation:
    cmp r10d,22
    je c296_target_shift
    cmp r10d,23
    je c296_target_shift
    cmp r10d,41
    je c296_target_shift
    cmp r10d,29
    je c296_target_shift
    cmp r10d,30
    je c296_target_shift
    cmp r10d,34
    je c296_target_shift
    mov eax,[rip+c296_rhs]
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je c296_rhs_location
    lea rdx,[rip+c296_value]
    mov rax,[rdx+rax*8]
    mov [rip+c296_rhs_value],rax
    cmp r10d,4
    jne .L302_original_constant
    call c302_multiply
    test eax,eax
    jz .L302_reload_constant
    ret
.L302_reload_constant:
    mov rax,[rip+c296_rhs_value]
.L302_original_constant:
    cmp r13d,2
    je 1f
    cmp r13d,3
    jne c296_target_immediate
1:  movsxd rdx,eax
    cmp rax,rdx
    je c296_target_immediate
    /* A 64-bit value not expressible by sign-extended imm32 uses RCX. */
    mov eax,[rip+c296_rhs]
    call c295_load_rcx
    mov dword ptr [rip+c296_rhs_reg],1
    mov dword ptr [rip+c296_rhs_memory],0
    jmp c296_target_register
c296_rhs_location:
    cmp dword ptr [rip+c300_rhs_saved],0
    je 8f
    mov dword ptr [rip+c296_rhs_reg],1
    mov dword ptr [rip+c296_rhs_memory],0
    jmp c296_target_register
8:
    lea rdx,[rip+c295_phys]
    movzx edx,byte ptr [rdx+rax]
    test edx,edx
    jz 2f
    lea rax,[rip+c295_regs]
    movzx eax,byte ptr [rax+rdx]
    mov [rip+c296_rhs_reg],eax
    mov dword ptr [rip+c296_rhs_memory],0
    jmp c296_target_register
2:  lea rdx,[rip+c294_home]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz c294_bad
    mov [rip+c296_rhs_home],eax
    mov dword ptr [rip+c296_rhs_memory],1
c296_target_register:
    call c296_select_alu
    cmp dword ptr [rip+c296_rhs_memory],0
    jne c296_target_memory
    mov ecx,[rip+c296_target]
    mov r8d,[rip+c296_rhs_reg]
    mov eax,0x40
    cmp r13d,2
    je 1f
    cmp r13d,3
    jne 2f
1:  or eax,8
2:  cmp r10d,4
    je c296_multiply_register
    mov edx,r8d
    shr edx,3
    shl edx,2
    or eax,edx
    mov edx,ecx
    shr edx,3
    or eax,edx
    cmp eax,0x40
    je 3f
    C294_BYTE al
3:  mov eax,[rip+c296_alu_opcode]
    C294_BYTE al
    and r8d,7
    shl r8d,3
    and ecx,7
    or r8d,ecx
    or r8d,0xc0
    C294_BYTE r8b
    ret
c296_multiply_register:
    mov edx,ecx
    shr edx,3
    shl edx,2
    or eax,edx
    mov edx,r8d
    shr edx,3
    or eax,edx
    cmp eax,0x40
    je 3f
    C294_BYTE al
3:  C294_BYTE 0x0f
    C294_BYTE 0xaf
    and ecx,7
    shl ecx,3
    and r8d,7
    or ecx,r8d
    or ecx,0xc0
    C294_BYTE cl
    ret
c296_target_memory:
    mov ecx,[rip+c296_target]
    mov eax,0x41 /* R12 base */
    cmp r13d,2
    je 1f
    cmp r13d,3
    jne 2f
1:  or eax,8
2:  mov edx,ecx
    shr edx,3
    shl edx,2
    or eax,edx
    C294_BYTE al
    cmp r10d,4
    je 3f
    mov eax,[rip+c296_alu_opcode]
    add eax,2
    C294_BYTE al
    jmp 4f
3:  C294_BYTE 0x0f
    C294_BYTE 0xaf
4:  and ecx,7
    shl ecx,3
    or ecx,0x84
    C294_BYTE cl
    C294_BYTE 0x24
    mov eax,[rip+c296_rhs_home]
    shl eax,3
    C294_DWORD eax
    ret
/* Target REX for unary/imm operations: W by scalar width, B by target. */
c296_target_rex:
    mov eax,[rip+c296_target]
    shr eax,3
    or eax,0x40
    cmp r13d,2
    je 1f
    cmp r13d,3
    jne 2f
1:  or eax,8
2:  cmp eax,0x40
    je 3f
    C294_BYTE al
3:  ret
c296_target_immediate:
    cmp r10d,4
    je c296_multiply_immediate
    call c296_select_alu
    call c296_target_rex
    mov eax,[rip+c296_rhs_value]
    movsx edx,al
    cmp eax,edx
    jne 1f
    C294_BYTE 0x83
    mov edx,[rip+c296_target]
    and edx,7
    or edx,[rip+c296_alu_group]
    C294_BYTE dl
    C294_BYTE al
    ret
1:  cmp dword ptr [rip+c296_target],0
    jne 2f
    /* Accumulator opcodes are one byte shorter than group-1 imm32. */
    mov edx,[rip+c296_alu_opcode]
    add edx,4
    C294_BYTE dl
    C294_DWORD eax
    ret
2:  C294_BYTE 0x81
    mov edx,[rip+c296_target]
    and edx,7
    or edx,[rip+c296_alu_group]
    C294_BYTE dl
    C294_DWORD eax
    ret
c296_multiply_immediate:
    /* IMUL reg,reg,imm has target in BOTH ModRM fields. */
    mov eax,[rip+c296_target]
    shr eax,3
    mov edx,eax
    shl edx,2
    or eax,edx
    or eax,0x40
    cmp r13d,2
    je 1f
    cmp r13d,3
    jne 2f
1:  or eax,8
2:  cmp eax,0x40
    je 3f
    C294_BYTE al
3:  mov eax,[rip+c296_rhs_value]
    movsx edx,al
    cmp eax,edx
    jne 4f
    C294_BYTE 0x6b
    jmp 5f
4:  C294_BYTE 0x69
5:  mov edx,[rip+c296_target]
    and edx,7
    mov ecx,edx
    shl edx,3
    or edx,ecx
    or edx,0xc0
    C294_BYTE dl
    movsx edx,al
    cmp eax,edx
    jne 6f
    C294_BYTE al
    ret
6:  C294_DWORD eax
    ret
c296_target_shift:
    mov eax,[rip+c296_rhs]
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je c296_variable_shift
    lea rdx,[rip+c296_value]
    mov rax,[rdx+rax*8]
    mov [rip+c296_rhs_value],rax
    mov edx,32
    cmp r13d,2
    je 1f
    cmp r13d,3
    jne 2f
1:  mov edx,64
2:  cmp rax,rdx
    jae c296_shift_trap
    call c296_target_rex
    C294_BYTE 0xc1
    call c296_shift_modrm
    mov eax,[rip+c296_rhs_value]
    C294_BYTE al
    ret
c296_variable_shift:
    cmp dword ptr [rip+c300_rhs_saved],0
    jne 8f
    mov eax,[rip+c296_rhs]
    call c295_load_rcx
8:
    call c294_width_prefix
    C294_BYTE 0x83
    C294_BYTE 0xf9
    mov eax,32
    cmp r13d,2
    je 1f
    cmp r13d,3
    jne 2f
1:  mov eax,64
2:  C294_BYTE al
    C294_BYTE 0x72
    C294_BYTE 12
    call c296_shift_trap
    call c296_target_rex
    C294_BYTE 0xd3
    call c296_shift_modrm
    ret
c296_shift_modrm:
    mov eax,0xe0
    cmp r10d,22
    je 2f
    cmp r10d,29
    je 2f
    mov eax,0xf8
    cmp r10d,23
    je 2f
    cmp r10d,30
    je 2f
    mov eax,0xe8
2:  mov edx,[rip+c296_target]
    and edx,7
    or eax,edx
    C294_BYTE al
    ret
c296_shift_trap:
    C294_BYTE 0xbf
    mov eax,101
    C294_DWORD eax
    C294_BYTE 0xb8
    mov eax,60
    C294_DWORD eax
    C294_BYTE 0x0f
    C294_BYTE 0x05
    ret
/* Comparisons target an existing LHS register whenever possible. Reversing
 * a constant LHS also reverses ordered SETcc/Jcc, preserving signedness. */
c296_emit_compare:
    mov dword ptr [rip+c300_rhs_saved],0
    call c296_resolve_operands
    mov dword ptr [rip+c296_compare_reverse],0
    mov eax,[rip+c296_lhs]
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je 1f
    mov ecx,[rip+c296_rhs]
    cmp byte ptr [rdx+rcx],0
    jne 1f
    mov [rip+c296_lhs],ecx
    mov [rip+c296_rhs],eax
    mov dword ptr [rip+c296_compare_reverse],1
1:  mov eax,[rip+c296_lhs]
    lea rdx,[rip+c294_stag]
    movzx r13d,byte ptr [rdx+rax]
    lea rdx,[rip+c295_phys]
    movzx edx,byte ptr [rdx+rax]
    test edx,edx
    jz 2f
    lea rax,[rip+c295_regs]
    movzx eax,byte ptr [rax+rdx]
    mov [rip+c296_target],eax
    jmp 3f
2:  mov dword ptr [rip+c296_target],0
    mov eax,[rip+c296_lhs]
    call c295_load_rax
3:  call c296_operation
    mov eax,[r14+4]
    lea rdx,[rip+c296_flags]
    cmp byte ptr [rdx+rax],0
    je c296_materialize_bool
    mov eax,0x85 /* false edge of EQ */
    cmp r10d,9
    je 5f
    cmp r10d,14
    je 5f
    mov eax,0x8d
    cmp r10d,12
    je 4f
    cmp r10d,24
    je 4f
    mov eax,0x83
    cmp dword ptr [rip+c296_compare_reverse],0
    je 5f
    mov eax,0x86
    jmp 5f
4:  cmp dword ptr [rip+c296_compare_reverse],0
    je 5f
    mov eax,0x8e
5:  mov ecx,[r14+4]
    lea rdx,[rip+c296_invert]
    cmp byte ptr [rdx+rcx],0
    je 6f
    xor eax,1
6:  mov [rip+c296_pending],eax
    jmp c294_emit_skip_copy
c296_materialize_bool:
    C294_BYTE 0x0f
    mov eax,0x94
    cmp r10d,9
    je 5f
    cmp r10d,14
    je 5f
    mov eax,0x9c
    cmp r10d,12
    je 4f
    cmp r10d,24
    je 4f
    mov eax,0x92
    cmp dword ptr [rip+c296_compare_reverse],0
    je 5f
    mov eax,0x97
    jmp 5f
4:  cmp dword ptr [rip+c296_compare_reverse],0
    je 5f
    mov eax,0x9f
5:  C294_BYTE al
    C294_BYTE 0xc0
    C294_BYTE 0x0f
    C294_BYTE 0xb6
    C294_BYTE 0xc0
    jmp c294_emit_store
/* Layout-aware branches: omit jumps to the next emitted block. A false
 * edge without physical copies branches directly to its final target. */
c296_next_block:
    jmp c301_next_block
    mov r8d,eax
    mov ecx,[rip+c294_block]
1:  inc ecx
    cmp ecx,[rip+c294_b]
    jae 3f
    lea rdx,[rip+c297_skip_body]
    cmp byte ptr [rdx+rcx],0
    jne 1b
    imul rax,rcx,20
    lea rdx,[rip+c294_blocks]
    cmp dword ptr [rdx+rax+16],0
    je 1b
    xor eax,eax
    cmp ecx,r8d
    sete al
    ret
3:  xor eax,eax
    ret
c296_emit_selected_edge:
    mov [rip+c294_succ],eax
    call c295_schedule_edge
    mov eax,[rip+c294_succ]
    call c296_next_block
    test eax,eax
    jnz c294_emit_next_block
    call c294_edge_jump
    jmp c294_emit_next_block
c296_edge_empty:
    mov r8d,eax
    imul r8d,dword ptr [rip+c294_v]
    mov r9d,[rip+c294_block]
    imul r9d,dword ptr [rip+c294_v]
    xor r10d,r10d
1:  cmp r10d,[rip+c294_v]
    jae 4f
    lea eax,[r8+r10]
    lea rdx,[rip+c294_phi]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz 3f
    lea rdx,[rip+c294_alias]
    cmp [rdx+rax*4],eax
    jne 3f
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne 3f
    call c295_location
    mov r11d,eax
    lea eax,[r9+r10]
    lea rdx,[rip+c294_out]
    mov eax,[rdx+rax*4]
    call c295_location
    cmp eax,r11d
    jne 5f
3:  inc r10d
    jmp 1b
4:  mov eax,1
    ret
5:  xor eax,eax
    ret
c296_emit_cond:
    mov eax,[r14+8]
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je 2f
    lea rdx,[rip+c296_value]
    cmp qword ptr [rdx+rax*8],0
    mov eax,[rdi+8]
    jne c296_emit_selected_edge
    mov eax,[rdi+12]
    jmp c296_emit_selected_edge
2:  jmp c301_cond
c301_cond_legacy:
    mov eax,[rdi+12]
    call c296_edge_empty
    test eax,eax
    jz c296_cond_legacy
    cmp dword ptr [rip+c296_pending],0
    je 3f
    C294_BYTE 0x0f
    mov eax,[rip+c296_pending]
    C294_BYTE al
    mov dword ptr [rip+c296_pending],0
    jmp 4f
3:  mov eax,[r14+8]
    call c295_load_rax
    C294_BYTE 0x85
    C294_BYTE 0xc0
    C294_BYTE 0x0f
    C294_BYTE 0x84
4:  mov eax,[rdi+12]
    call c296_branch_fixup
    mov eax,[rdi+8]
    jmp c296_emit_selected_edge
c296_branch_fixup:
    mov ecx,[rip+c294_fixn]
    cmp ecx,C294_B*2
    jae c294_bad
    lea rdx,[rip+c294_fixtarget]
    mov [rdx+rcx*4],eax
    mov rax,r15
    lea rdx,[rip+c294_output]
    sub rax,rdx
    lea rdx,[rip+c294_fixpos]
    mov [rdx+rcx*4],eax
    inc dword ptr [rip+c294_fixn]
    xor eax,eax
    C294_DWORD eax
    ret
/* Direct physical copies avoid routing every GPR/stack transfer via RAX. */
c296_move_locations:
    mov [rip+c295_move_dest],edx
    test edx,0x20000000
    jnz c294_bad
    test edx,0x10000000
    jnz c296_move_to_stack
    lea rcx,[rip+c295_regs]
    movzx r9d,byte ptr [rcx+rdx]
    test eax,0x20000000
    jnz c296_move_literal
    test eax,0x10000000
    jnz c296_move_from_stack
    lea rdx,[rip+c295_regs]
    movzx r8d,byte ptr [rdx+rax]
    mov eax,r8d
    shr eax,3
    shl eax,2
    mov edx,r9d
    shr edx,3
    or eax,edx
    or eax,0x48
    C294_BYTE al
    C294_BYTE 0x89
    and r8d,7
    shl r8d,3
    and r9d,7
    or r8d,r9d
    or r8d,0xc0
    C294_BYTE r8b
    ret
c296_move_literal:
    and eax,0x1fffffff
    mov edx,r9d
    jmp c296_literal
c296_move_from_stack:
    and eax,0x0fffffff
    mov r8d,eax
    mov eax,r9d
    shr eax,3
    shl eax,2
    or eax,0x49
    C294_BYTE al
    C294_BYTE 0x8b
    and r9d,7
    shl r9d,3
    or r9d,0x84
    C294_BYTE r9b
    C294_BYTE 0x24
    mov eax,r8d
    shl eax,3
    C294_DWORD eax
    ret
c296_move_to_stack:
    test eax,0x30000000
    jnz 1f
    lea rdx,[rip+c295_regs]
    movzx r8d,byte ptr [rdx+rax]
    mov eax,r8d
    shr eax,3
    shl eax,2
    or eax,0x49
    C294_BYTE al
    C294_BYTE 0x89
    and r8d,7
    shl r8d,3
    or r8d,0x84
    C294_BYTE r8b
    C294_BYTE 0x24
    mov eax,[rip+c295_move_dest]
    and eax,0x0fffffff
    shl eax,3
    C294_DWORD eax
    ret
1:  call c295_load_location
    mov eax,[rip+c295_move_dest]
    jmp c295_store_location
.section .bss
c296_invert: .skip C295_MAX
c296_skip: .skip C295_MAX
.section .text
/* Collapse same-block boolean EQ chains ending in the proven sole BRZ.
 * EQ(predicate,0) inverts; EQ(predicate,1) preserves the predicate. */
c296_find_bool_chains:
    mov ebx,[rip+c294_n]
1:  test ebx,ebx
    jz 9f
    dec ebx
    imul rax,rbx,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    mov r9d,[r14+4]
    lea rdx,[rip+c296_flags]
    cmp byte ptr [rdx+r9],0
    je 1b
    cmp dword ptr [r14],9
    je 2f
    cmp dword ptr [r14],14
    jne 1b
2:  mov eax,[r14+8]
    call c294_root
    mov r8d,eax
    mov eax,[r14+12]
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne 3f
    xchg eax,r8d
    cmp byte ptr [rdx+rax],0
    je 1b
3:  lea rdx,[rip+c296_value]
    mov r11,[rdx+rax*8]
    cmp r11,1
    ja 1b
    lea rdx,[rip+c296_uses]
    cmp dword ptr [rdx+r8*4],1
    jne 1b
    test r8d,r8d
    jz 1b
    lea ecx,[r8-1]
    cmp ecx,ebx
    jae 1b
    lea rdx,[rip+c294_owner]
    mov eax,[rdx+rcx*4]
    cmp eax,[rdx+rbx*4]
    jne 1b
    imul rax,rcx,20
    lea rsi,[rip+c294_ssa]
    add rsi,rax
    mov eax,[rsi]
    cmp eax,9
    je 4f
    cmp eax,14
    je 4f
    cmp eax,12
    je 4f
    cmp eax,24
    je 4f
    cmp eax,33
    je 4f
    cmp eax,37
    jne 1b
4:  inc ecx
5:  cmp ecx,ebx
    jae 7f
    imul rax,rcx,20
    lea rsi,[rip+c294_ssa]
    add rsi,rax
    cmp dword ptr [rsi],11
    je 6f
    mov eax,[rsi+4]
    test eax,eax
    jz 1b
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je 1b
6:  inc ecx
    jmp 5b
7:  lea rdx,[rip+c296_flags]
    mov byte ptr [rdx+r8],1
    lea rdx,[rip+c296_skip]
    mov byte ptr [rdx+r9],1
    lea rdx,[rip+c296_invert]
    movzx eax,byte ptr [rdx+r9]
    xor r11d,1
    xor eax,r11d
    mov [rdx+r8],al
    jmp 1b
9:  ret
