/* R302: bounded constant multiply selection, modulo the actual word width.
 * The allocated target already holds the LHS. RCX is nonpersistent scratch.
 * Kind 0 retains IMUL; 1 zero, 2 identity, 3 NEG, 4 power, 5 LEA,
 * 6 (2^k+1), 7 (2^k-1), 8 negative power (magnitude >= 256). */
.section .bss
.balign 8
c302_value: .skip 8
c302_kind: .skip 4
c302_shift: .skip 4
c302_report: .skip 32
.section .text
c302_multiply:
    call c302_select
.ifdef C302_TEST_PLAN_REPORT
    call c302_dump_decision
.endif
    mov eax,[rip+c302_kind]
    test eax,eax
    jz 9f
    cmp eax,1
    je c302_zero
    cmp eax,2
    je c302_identity
    cmp eax,3
    je c302_negate
    cmp eax,5
    je c302_lea
    cmp eax,6
    je c302_sum_power
    cmp eax,7
    je c302_sum_power
    call c302_emit_shift
    cmp dword ptr [rip+c302_kind],8
    je c302_negate
8:  mov eax,1
9:  ret
c302_select:
    mov dword ptr [rip+c302_kind],0
    mov dword ptr [rip+c302_shift],0
    mov rax,[rip+c296_rhs_value]
    mov r8,-1
    cmp r13d,2
    je 1f
    cmp r13d,3
    je 1f
    mov eax,eax
    mov r8d,-1
1:  mov [rip+c302_value],rax
    test rax,rax
    jz c302_choose_zero
    cmp rax,1
    je c302_choose_identity
    cmp rax,r8
    je c302_choose_negative_one
    lea rdx,[rax-1]
    test rdx,rax
    jz c302_choose_power
    cmp rax,3
    je c302_choose_lea1
    cmp rax,5
    je c302_choose_lea2
    cmp rax,9
    je c302_choose_lea3
    /* Try positive word representations before signed-negative aliases. */
    lea rdx,[rax-1]
    lea rcx,[rdx-1]
    test rdx,rcx
    jz c302_choose_plus
    lea rdx,[rax+1]
    and rdx,r8
    test rdx,rdx
    jz 2f
    lea rcx,[rdx-1]
    test rdx,rcx
    jz c302_choose_minus
2:  mov rdx,rax
    neg rdx
    and rdx,r8
    cmp rdx,256
    jb 9f
    lea rcx,[rdx-1]
    test rdx,rcx
    jnz 9f
    mov dword ptr [rip+c302_kind],8
    bsf rcx,rdx
    mov [rip+c302_shift],ecx
9:  ret
c302_choose_zero:
    mov dword ptr [rip+c302_kind],1
    ret
c302_choose_identity:
    mov dword ptr [rip+c302_kind],2
    ret
c302_choose_negative_one:
    mov dword ptr [rip+c302_kind],3
    ret
c302_choose_power:
    mov dword ptr [rip+c302_kind],4
    bsf rcx,rax
    mov [rip+c302_shift],ecx
    ret
c302_choose_lea1:
    mov ecx,1
    jmp c302_choose_lea
c302_choose_lea2:
    mov ecx,2
    jmp c302_choose_lea
c302_choose_lea3:
    mov ecx,3
c302_choose_lea:
    mov dword ptr [rip+c302_kind],5
    mov [rip+c302_shift],ecx
    ret
c302_choose_plus:
    mov ecx,6
    jmp 1f
c302_choose_minus:
    mov ecx,7
1:  /* Keep compact IMUL for small adjacent coefficients. Only expand
     * word64 values that otherwise need a full MOVABS materialization. */
    cmp r13d,2
    je 2f
    cmp r13d,3
    jne 9f
2:  mov r9d,-1
    cmp rax,r9
    jbe 9f
    mov [rip+c302_kind],ecx
    bsf rcx,rdx
    mov [rip+c302_shift],ecx
9:
    ret
/* Emit a self-register ModRM. EAX=group/opcode high field. */
c302_self_modrm:
    mov edx,[rip+c296_target]
    and edx,7
    mov ecx,edx
    shl edx,3
    or edx,ecx
    or eax,edx
    C294_BYTE al
    ret
c302_zero:
    /* XOR r32,r32 also gives the complete 64-bit zero. */
    mov eax,[rip+c296_target]
    shr eax,3
    imul eax,eax,5
    or eax,0x40
    cmp eax,0x40
    je 1f
    C294_BYTE al
1:  C294_BYTE 0x31
    mov eax,0xc0
    call c302_self_modrm
    jmp 8b
c302_identity:
    cmp r13d,2
    je 8b
    cmp r13d,3
    je 8b
    /* Preserve the canonical zero-extended representation for word32. */
    mov eax,[rip+c296_target]
    shr eax,3
    imul eax,eax,5
    or eax,0x40
    cmp eax,0x40
    je 1f
    C294_BYTE al
1:  C294_BYTE 0x89
    mov eax,0xc0
    call c302_self_modrm
    jmp 8b
c302_negate:
    call c296_target_rex
    C294_BYTE 0xf7
    mov eax,[rip+c296_target]
    and eax,7
    or eax,0xd8
    C294_BYTE al
    jmp 8b
c302_emit_shift:
    cmp dword ptr [rip+c302_shift],1
    jne 1f
    /* Doubling uses a shorter ADD, with width-correct wrap. */
    mov eax,[rip+c296_target]
    shr eax,3
    imul eax,eax,5
    or eax,0x40
    cmp r13d,2
    je 2f
    cmp r13d,3
    jne 3f
2:  or eax,8
3:  cmp eax,0x40
    je 4f
    C294_BYTE al
4:  C294_BYTE 0x01
    mov eax,0xc0
    jmp c302_self_modrm
1:  call c296_target_rex
    C294_BYTE 0xc1
    mov eax,[rip+c296_target]
    and eax,7
    or eax,0xe0
    C294_BYTE al
    mov eax,[rip+c302_shift]
    C294_BYTE al
    ret
c302_lea:
    /* LEA r{32,64},[r64+r64*scale]. No memory is read. RBP/R13
     * bases need an explicit zero displacement; RSP/R12 aren't targets. */
    mov r8d,[rip+c296_target]
    mov eax,r8d
    shr eax,3
    imul eax,eax,7
    or eax,0x40
    cmp r13d,2
    je 1f
    cmp r13d,3
    jne 2f
1:  or eax,8
2:  cmp eax,0x40
    je 3f
    C294_BYTE al
3:  C294_BYTE 0x8d
    and r8d,7
    mov eax,r8d
    shl eax,3
    or eax,4
    cmp r8d,5
    jne 4f
    or eax,0x40
4:  C294_BYTE al
    mov eax,[rip+c302_shift]
    shl eax,6
    mov edx,r8d
    shl edx,3
    or eax,edx
    or eax,r8d
    C294_BYTE al
    cmp r8d,5
    jne 8b
    C294_BYTE 0
    jmp 8b
c302_sum_power:
    /* Save the original target in reserved RCX before destructive SHL. */
    mov r8d,[rip+c296_target]
    mov eax,r8d
    shr eax,3
    shl eax,2
    or eax,0x40
    cmp r13d,2
    je 1f
    cmp r13d,3
    jne 2f
1:  or eax,8
2:  cmp eax,0x40
    je 3f
    C294_BYTE al
3:  C294_BYTE 0x89
    mov eax,r8d
    and eax,7
    shl eax,3
    or eax,0xc1
    C294_BYTE al
    call c302_emit_shift
    call c296_target_rex
    cmp dword ptr [rip+c302_kind],6
    jne 4f
    C294_BYTE 0x01
    jmp 5f
4:  C294_BYTE 0x29
5:  mov eax,[rip+c296_target]
    and eax,7
    or eax,0xc8 /* ADD/SUB target,RCX */
    C294_BYTE al
    jmp 8b
.ifdef C302_TEST_PLAN_REPORT
c302_dump_decision:
    push rdi
    push rsi
    push rdx
    push rcx
    push r11
    push r10
    lea rsi,[rip+c302_report]
    mov eax,[rip+c294_index]
    mov [rsi],eax
    mov [rsi+4],r13d
    mov eax,[rip+c296_target]
    mov [rsi+8],eax
    mov eax,[rip+c302_kind]
    mov [rsi+12],eax
    mov rax,[rip+c302_value]
    mov [rsi+16],rax
    mov eax,[rip+c302_shift]
    mov [rsi+24],eax
    mov rax,r15
    lea rdx,[rip+c294_output]
    sub rax,rdx
    mov [rsi+28],eax /* generated instruction start, never a host pointer */
    mov eax,1
    mov edi,1
    mov edx,32
    syscall
    pop r10
    pop r11
    pop rcx
    pop rdx
    pop rsi
    pop rdi
    ret
.endif
