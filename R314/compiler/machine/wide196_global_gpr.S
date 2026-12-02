/* Kru R196/R212: value-granular, live-interval register reuse.
 *
 * R194 produces conservative closed intervals for each dense virtual value.
 * Unlike R195, this pass assigns a register to a *value*, not the physical
 * stack color it happens to share with other (nonoverlapping) values.
 * The same RBX/R14/R15 register may be recycled across disjoint intervals.
 *
 * Safety: intervals are closed across backedges before this pass; if their
 * fixed-point gate is exhausted, this pass performs no register promotion.
 * Spill colors come from R194 and are densely repacked after promotion.
 * R212 replaces the original fixed 96-candidate selection with a score
 * heap, interval occupancy and adaptive saturation budget.
 */
.section .text
r196_choose_gprs:
    /* Seed the exact R195 global color promotion for non-regression. */
    xor ecx,ecx
.L196_seed:
    cmp ecx,[rip+r196_dense_count]
    jae .L196_seed_done
    lea rsi,[rip+r194_slot_ids]
    movzx edi,word ptr [rsi+rcx*2]
    lea rsi,[rip+slot_value]
    movzx edx,word ptr [rsi+rdi*2]
    mov eax,0
    cmp dword ptr [rip+r195_count],0
    je .L196_seed_store
    cmp edx,[rip+r195_selected]
    jne .L196_seed_two
    mov eax,1
    jmp .L196_seed_store
.L196_seed_two:
    cmp dword ptr [rip+r195_count],1
    jbe .L196_seed_store
    cmp edx,[rip+r195_selected+4]
    jne .L196_seed_three
    mov eax,2
    jmp .L196_seed_store
.L196_seed_three:
    cmp dword ptr [rip+r195_count],2
    jbe .L196_seed_store
    cmp edx,[rip+r195_selected+8]
    jne .L196_seed_store
    mov eax,3
.L196_seed_store:
    lea rsi,[rip+r196_value_reg]
    mov byte ptr [rsi+rdi],al
    inc ecx
    jmp .L196_seed
.L196_seed_done:
    /* Dense-score and live-reg arrays cleared for only reserved values. */
    lea rdi,[rip+r196_scores]
    mov ecx,[rip+r196_dense_count]
    xor eax,eax
    rep stosd
    lea rdi,[rip+r195_delta]
    lea rsi,[rip+first_rec]
    mov eax,[rsi+rbx*4]
    lea rdi,[rdi+rax*4]
    lea rsi,[rip+end_rec]
    mov ecx,[rsi+rbx*4]
    sub ecx,eax
    inc ecx
    xor eax,eax
    rep stosd
    /* R194 can decline to close irreducible/pathological loops. Its unique
     * stack slots remain semantically safe, but the unclosed intervals must
     * not be used for register sharing. */
    cmp dword ptr [rip+r194_intervals_valid],0
    je .L196_no_registers
    xor r11d,r11d
.L196_edges:
    cmp r11d,[rip+r194_loop_count]
    jae .L196_edges_done
    lea rsi,[rip+r194_loop_from]
    mov eax,[rsi+r11*4]
    dec eax
    lea rsi,[rip+r195_delta]
    inc dword ptr [rsi+rax*4]
    lea rsi,[rip+r194_loop_to]
    mov eax,[rsi+r11*4]
    lea rsi,[rip+r195_delta]
    dec dword ptr [rsi+rax*4]
    inc r11d
    jmp .L196_edges
.L196_edges_done:
    mov dword ptr [rip+r195_weight],1
    mov dword ptr [rip+r195_hot_depth],0
    xor r11d,r11d
.L196_formals:
    lea rsi,[rip+argcount]
    cmp r11d,[rsi+rbx*4]
    jae .L196_scan_begin
    mov edi,r11d
    call r196_add_score
    inc r11d
    jmp .L196_formals
.L196_scan_begin:
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L196_scan:
    cmp r8d,r9d
    jae .L196_choose_start
    lea rsi,[rip+r195_delta]
    mov eax,[rsi+r8*4]
    add dword ptr [rip+r195_hot_depth],eax
    mov dword ptr [rip+r195_weight],1
    cmp dword ptr [rip+r195_hot_depth],0
    je .L196_weight_done
    mov dword ptr [rip+r195_weight],16
.L196_weight_done:
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+r8],0
    jne .L196_next
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx edi,word ptr [r14+1]
    call r196_add_score
    movzx edi,word ptr [r14+3]
    call r196_add_score
    movzx edi,word ptr [r14+5]
    call r196_add_score
    movzx eax,byte ptr [r14]
    call r214_has_third_value
    test eax,eax
    jz .L214_no_third_score196
    mov edi,[r14+7]
    call r196_add_score
.L214_no_third_score196:
    cmp byte ptr [r14],103
    je .L218_196_sysstage
    cmp byte ptr [r14],5
    jne .L196_next
    movzx r11d,word ptr [r14+5]
    mov r10d,[r14+7]
    add r10d,r11d
.L196_call_args:
    cmp r11d,r10d
    jae .L196_next
    mov edi,r11d
    call r196_add_score
    inc r11d
    jmp .L196_call_args
.L218_196_sysstage:
    xor r11d,r11d
    movzx r10d,word ptr [r14+5]
    inc r10d
.L218_wide196_global_gpr_loop:
    cmp r11d,r10d
    jae .L196_next
    movzx edi,word ptr [r14+3]
    add edi,r11d
    call r196_add_score
    inc r11d
    jmp .L218_wide196_global_gpr_loop
.L196_next:
    inc r8d
    jmp .L196_scan
.L196_choose_start:
    /* Already promoted by R195: do not consider for extra selection. */
    xor ecx,ecx
.L196_seed_scores:
    cmp ecx,[rip+r196_dense_count]
    jae .L196_seed_scores_done
    lea rsi,[rip+r194_slot_ids]
    movzx edi,word ptr [rsi+rcx*2]
    lea rsi,[rip+r196_value_reg]
    cmp byte ptr [rsi+rdi],0
    je .L196_seed_scores_next
    lea rsi,[rip+r196_scores]
    mov dword ptr [rsi+rcx*4],0
.L196_seed_scores_next:
    inc ecx
    jmp .L196_seed_scores
.L196_seed_scores_done:
    /* R212: replace the 96-candidate quadratic winner search with a bounded
     * binary max heap of all useful values. The occupied ranges are tracked
     * per real register, rather than scanning every dense value for each
     * interference query. No new CPU instructions or target runtime code. */
    call r212_occupancy_init
    call r212_heap_build
    mov dword ptr [rip+r212_stall],0
.L196_choose:
    /* A long streak of rejected low-value candidates signals register
     * saturation. Stop chasing diminishing returns on large functions.
     * Successful assignments reset the budget, permitting >96 useful
     * promotions without imposing quadratic compile time. */
    cmp dword ptr [rip+r212_stall],96
    jae .L196_finish
    call r212_heap_pop
    cmp eax,-1
    je .L196_finish
    mov r10d,eax                      /* highest-score dense value */
    xor r11d,r11d                     /* candidate physical register */
.L196_try_reg:
    mov eax,3
    cmp dword ptr [rip+r199_leaf_safe],0
    je .L199_reg_limit
    mov eax,5
.L199_reg_limit:
    cmp r11d,eax
    jae .L196_candidate_done
    mov edi,r11d
    lea rsi,[rip+r194_first]
    mov esi,[rsi+r10*4]
    lea rdx,[rip+r194_last]
    mov edx,[rdx+r10*4]
    call r212_interval_local
    jc .L196_candidate_done           /* invalid/unused interval */
    call r212_occupancy_test
    test eax,eax
    jne .L196_conflict
    /* The entire conservative interval is free. Mark it before promoting
     * the value; R194 already expands intervals across backedges. */
    mov edi,r11d
    lea rsi,[rip+r194_first]
    mov esi,[rsi+r10*4]
    lea rdx,[rip+r194_last]
    mov edx,[rdx+r10*4]
    call r212_interval_local
    jc .L196_candidate_done
    call r212_occupancy_mark
    lea rsi,[rip+r194_slot_ids]
    movzx edi,word ptr [rsi+r10*2]
    lea rsi,[rip+r196_value_reg]
    mov eax,r11d
    inc eax
    mov byte ptr [rsi+rdi],al
    cmp eax,[rip+r195_count]
    jbe .L196_assigned
    mov [rip+r195_count],eax
.L196_assigned:
    mov dword ptr [rip+r212_stall],0
    jmp .L196_choose
.L196_conflict:
    inc r11d
    jmp .L196_try_reg
.L196_candidate_done:
    inc dword ptr [rip+r212_stall]
    jmp .L196_choose
.L196_no_registers:
.L196_finish:
    /* A physical frame color needs one spill slot only if some value using
     * that color was not selected for a register. */
    lea rdi,[rip+r195_frame_map]
    mov ecx,[rip+slot_count]
    xor eax,eax
    rep stosd
    xor ecx,ecx
.L196_spill_scan:
    cmp ecx,[rip+r196_dense_count]
    jae .L196_spill_assign
    lea rsi,[rip+r194_slot_ids]
    movzx edi,word ptr [rsi+rcx*2]
    lea rsi,[rip+r196_value_reg]
    cmp byte ptr [rsi+rdi],0
    jne .L196_spill_next
    lea rsi,[rip+slot_value]
    movzx eax,word ptr [rsi+rdi*2]
    lea rsi,[rip+r195_frame_map]
    mov dword ptr [rsi+rax*4],1
.L196_spill_next:
    inc ecx
    jmp .L196_spill_scan
.L196_spill_assign:
    xor ecx,ecx
    xor edx,edx
.L196_spill_compact:
    cmp ecx,[rip+slot_count]
    jae .L196_end
    lea rsi,[rip+r195_frame_map]
    cmp dword ptr [rsi+rcx*4],0
    je .L196_elided
    mov [rsi+rcx*4],edx
    inc edx
    jmp .L196_spill_next_color
.L196_elided:
    mov dword ptr [rsi+rcx*4],-1
.L196_spill_next_color:
    inc ecx
    jmp .L196_spill_compact
.L196_end:
    mov [rip+r195_frame_slots],edx
    ret

/* EDI=virtual ID, first mapped to its original dense (pre-color) value. */
r196_add_score:
    lea rsi,[rip+r196_dense_index]
    movzx eax,word ptr [rsi+rdi*2]
    lea rsi,[rip+r196_scores]
    mov edx,[rip+r195_weight]
    add dword ptr [rsi+rax*4],edx
    ret
