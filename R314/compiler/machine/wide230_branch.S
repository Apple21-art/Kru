/* Branch on the preceding integer CMP's flags when every execution of
 * BRZ comes from that comparison. SETcc, MOVZX and the emitted scalar
 * store preserve those flags, as does an optional intervening copy.
 * Keep materializing the boolean for subsequent uses and other edges.
 */
.section .text
r230_emit_compare_branch:
    cmp dword ptr [rip+r230_scalar],0
    jne .L230_branch_scalar
    lea rsi,[rip+r209_target_bits]
    bt qword ptr [rsi],r8
    jc .L230_branch_scalar
    lea rsi,[rip+first_rec]
    cmp r8d,[rsi+rbx*4]
    jbe .L230_branch_scalar
    lea eax,[r8-1]
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+rax],0
    jne .L230_branch_scalar
    movzx edi,word ptr [r14+3]
    call rec_address
    cmp word ptr [rax+1],di
    jne .L230_branch_scalar
    cmp byte ptr [rax],11
    jne .L230_branch_classify

    /* The copy also has only the fallthrough predecessor. */
    lea edx,[r8-1]
    lea rsi,[rip+r209_target_bits]
    bt qword ptr [rsi],rdx
    jc .L230_branch_scalar
    lea rsi,[rip+first_rec]
    cmp edx,[rsi+rbx*4]
    jbe .L230_branch_scalar
    movzx edi,word ptr [rax+3]
    lea eax,[rdx-1]
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+rax],0
    jne .L230_branch_scalar
    call rec_address
    cmp word ptr [rax+1],di
    jne .L230_branch_scalar
.L230_branch_classify:
    movzx eax,byte ptr [rax]
    mov dl,0x85                  /* JNE: equality result is false */
    cmp eax,9
    je .L230_branch_emit
    cmp eax,14
    je .L230_branch_emit
    mov dl,0x8d                  /* JGE: signed less-than is false */
    cmp eax,12
    je .L230_branch_emit
    cmp eax,24
    je .L230_branch_emit
    mov dl,0x83                  /* JAE: unsigned less-than is false */
    cmp eax,33
    je .L230_branch_emit
    cmp eax,37
    jne .L230_branch_scalar
.L230_branch_emit:
    BYTE 0x0f; BYTE dl
    mov eax,[r14+7]
    call record_fixup
    stc
    ret
.L230_branch_scalar:
    clc
    ret
