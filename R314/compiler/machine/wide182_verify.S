/* R182 verification gate: validate ALL original IR values before any
 * constant folding/reachability pruning, using the independent R179 native
 * must-definite-assignment verifier. It must reserve all raw register IDs
 * (including otherwise dead IDs) so sparse, invalid references cannot alias
 * through unmapped slot_value entries. Codegen later uses distinct stamps
 * to compact the still-live subset into its own independent stack frame. */
.section .text
wide182_verify_input:
    xor ebx,ebx
.v_fn:
    cmp ebx,[rip+nf]
    jae .v_complete
    mov eax,ebx
    /* R221: a second verifier walk must use a fresh dense-slot epoch.
     * Otherwise old 16-bit slot stamps survive while slot_count resets,
     * under-sizing the bitset arena and invalidating the proof. */
    cmp dword ptr [rip+v221_post_mode],0
    je .L221_original_epoch
    add eax,1025
    jmp .L221_set_epoch
.L221_original_epoch:
    cmp dword ptr [rip+r228_ready],0
    je .L228_original_epoch
    add eax,1537
    jmp .L221_set_epoch
.L228_original_epoch:
    add eax,257
.L221_set_epoch:
    mov [rip+map_version],eax
    mov dword ptr [rip+slot_count],0
    xor r11d,r11d
.v_args:
    lea rsi,[rip+argcount]
    cmp r11d,[rsi+rbx*4]
    jae .v_begin_records
    mov edi,r11d
    call reserve_slot179
    inc r11d
    jmp .v_args
.v_begin_records:
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.v_record:
    cmp r8d,r9d
    jae .v_check
    cmp dword ptr [rip+v221_post_mode],0
    je .L229_reserve_live
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+r8],0
    jne .v_next
.L229_reserve_live:
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx edi,word ptr [r14+1]
    call reserve_slot179
    movzx edi,word ptr [r14+3]
    call reserve_slot179
    movzx edi,word ptr [r14+5]
    call reserve_slot179
    /* One canonical operand-3 classifier for raw verifier, liveness,
     * frame coloring, and register scoring (R214+); avoid diverging lists. */
    movzx eax,byte ptr [r14]
    call r214_has_third_value
    test eax,eax
    jz .v_no_third189
.v_third189:
    movzx edi,word ptr [r14+7]
    call reserve_slot179
.v_no_third189:
    cmp byte ptr [r14],103
    je .L218_stage_sys
    cmp byte ptr [r14],5
    jne .v_next
    xor r11d,r11d
.v_stage:
    cmp r11d,[r14+7]
    jae .v_next
    movzx eax,word ptr [r14+5]
    mov edx,r11d
    call r228_arg_value
    mov edi,eax
    call reserve_slot179
    inc r11d
    jmp .v_stage
.L218_stage_sys:
    xor r11d,r11d
    movzx r10d,word ptr [r14+5]
    inc r10d
.L218_stage_loop:
    cmp r11d,r10d
    jae .v_next
    movzx eax,word ptr [r14+3]
    mov edx,r11d
    push r10
    call r228_arg_value
    pop r10
    mov edi,eax
    call reserve_slot179
    inc r11d
    jmp .L218_stage_loop
.v_next:
    inc r8d
    jmp .v_record
.v_check:
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    call wide179_verify_current
    /* Build a real SSA value graph for export or opt-in verified ELF.
     * The R221 second CFG walk is against a sideband-pruned Machine stream;
     * the SSA graph here is intentionally built only from original IR. */
    mov eax,[rip+r222_mode]
    cmp eax,3
    je .L223_ssa_build
    cmp eax,4
    je .L223_ssa_build
    cmp eax,5
    je .L223_ssa_build
    cmp eax,6
    je .L223_ssa_build
    cmp eax,7
    je .L223_ssa_build
    cmp eax,8
    je .L223_ssa_build
    cmp eax,12
    je .L223_no_ssa
    cmp eax,9
    jae .L223_ssa_build
    jmp .L223_no_ssa
.L223_ssa_build:
    cmp dword ptr [rip+v221_post_mode],0
    jne .L223_no_ssa
    cmp dword ptr [rip+r228_ready],0
    jne .L223_no_ssa
    call r223_build_fn
    /* R226: PHI edge, scalar use, and effect-use dominance proof. */
    call r224_verify_fn
    call r226_verify_fn
    cmp dword ptr [rip+r222_mode],9
    jae .L225_run_effect_verifier
    cmp dword ptr [rip+r222_mode],8
    je .L225_run_effect_verifier
    cmp dword ptr [rip+r222_mode],6
    je .L225_run_effect_verifier
    cmp dword ptr [rip+r222_mode],7
    jne .L225_no_effect_verifier
.L225_run_effect_verifier:
    call r225_verify_fn
.L225_no_effect_verifier:
    cmp dword ptr [rip+r222_mode],10
    jb .L228_no_cfg
    call r228_verify_memory_fn
    cmp dword ptr [rip+r222_mode],13
    je .L223_no_ssa
    call r228_lower_fn
    jmp .L223_no_ssa
.L228_no_cfg:
    cmp dword ptr [rip+r222_mode],9
    jne .L227_no_lower
    call r227_lower_fn
.L227_no_lower:
    cmp dword ptr [rip+r222_mode],5
    je .L225_apply_ssa
    cmp dword ptr [rip+r222_mode],7
    jne .L223_no_ssa
    call r224_apply_fn   /* mode 7 already verified above */
    call r226_identity_fn /* verified nonconstant SSA identity rewrite */
    jmp .L223_no_ssa
.L225_apply_ssa:
    call r224_verify_fn
    call r224_apply_fn
    call r226_identity_fn
.L223_no_ssa:
    inc ebx
    jmp .v_fn
.v_complete:
    ret
