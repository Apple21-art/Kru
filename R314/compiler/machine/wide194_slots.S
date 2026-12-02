/* Kru R194: conservative native frame-slot interval coloring.
 *
 * The typed Machine verifier has already checked all definitions, types and
 * control-flow edges. The R182 reachability/pruning pass ran before mapping.
 * This routine colors virtual value IDs to canonical 8-byte stack locations.
 *
 * We begin with conservative source-order mention intervals. Each backward
 * CFG edge from E to T closes EVERY intersecting interval over [T,E]. This
 * is repeated to a fixed point so nested/overlapping loops are handled, too.
 * Any two values with disjoint, closed intervals cannot both be live at one
 * point. Conservative forward jumps only make intervals bigger. There is a
 * hard convergence gate, with lossless fallback to the original frame map.
 *
 * The interval covers destinations, explicit operands and CALL argument
 * ranges (plus conservative phantom operands already reserved by R179).
 * This intentionally does NOT claim to be a real GPR allocator or SSA.
 * The emitted code and runtime ABI remain unchanged, and the original
 * unique-slot mapping stays in place when coloring is unsafe.
 */
.section .text
r194_color_stack:
    mov dword ptr [rip+r194_intervals_valid],0
    /* DWARF parameter locations require stable homes across the complete
     * function. In debug builds retain unique virtual slots rather than
     * recycling an argument slot after its last Machine use. */
    cmp dword ptr [rip+dbg202_enabled],0
    jne .L194_debug_unique
    push r8
    push r9
    mov dword ptr [rip+r194_loop_count],0
    /* Entry parameters exist before the first instruction. */
    xor edi,edi
.L194_formal:
    lea rsi,[rip+argcount]
    cmp edi,[rsi+rbx*4]
    jae .L194_scan_begin
    lea rsi,[rip+r194_first]
    mov dword ptr [rsi+rdi*4],0
    lea rsi,[rip+r194_last]
    mov dword ptr [rsi+rdi*4],0
    inc edi
    jmp .L194_formal
.L194_scan_begin:
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L194_scan:
    cmp r8d,r9d
    jae .L194_color_begin
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+r8],0
    jne .L194_scan_next
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx eax,byte ptr [r14]
    cmp eax,7
    je .L194_edge
    cmp eax,8
    jne .L194_touches
.L194_edge:
    mov eax,[r14+7]
    cmp eax,r8d
    ja .L194_touches
    mov ecx,[rip+r194_loop_count]
    cmp ecx,32767
    jae .L194_finish        /* bound loop edge storage */
    lea rsi,[rip+r194_loop_from]
    lea eax,[rax+1]
    mov [rsi+rcx*4],eax
    lea rsi,[rip+r194_loop_to]
    lea eax,[r8+1]
    mov [rsi+rcx*4],eax
    inc dword ptr [rip+r194_loop_count]
.L194_touches:
    lea edx,[r8+1]
    movzx edi,word ptr [r14+1]
    call r194_touch
    movzx edi,word ptr [r14+3]
    call r194_touch
    movzx edi,word ptr [r14+5]
    call r194_touch
    movzx eax,byte ptr [r14]
    call r214_has_third_value
    test eax,eax
    jz .L214_no_third_touch
    mov edi,[r14+7]
    call r194_touch
.L214_no_third_touch:
    cmp byte ptr [r14],103
    je .L218_194_sysstage
    cmp byte ptr [r14],5
    jne .L194_scan_next
    mov r10d,[r14+7]
    movzx r11d,word ptr [r14+5]
    add r10d,r11d
.L194_call_args:
    cmp r11d,r10d
    jae .L194_scan_next
    mov edi,r11d
    call r194_touch
    inc r11d
    jmp .L194_call_args
.L218_194_sysstage:
    xor r11d,r11d
    movzx r10d,word ptr [r14+5]
    inc r10d
.L218_wide194_slots_loop:
    cmp r11d,r10d
    jae .L194_scan_next
    movzx edi,word ptr [r14+3]
    add edi,r11d
    call r194_touch
    inc r11d
    jmp .L218_wide194_slots_loop
.L194_scan_next:
    inc r8d
    jmp .L194_scan

.L194_color_begin:
    call r194_close_loops
    jc .L194_finish
    /* R199: stable counting-sort by final closed-interval start. Reordered
     * loop spans no longer cause unnecessary greedy frame-slot inflation. */
    call r199_order_slots
    jc .L194_finish
    mov dword ptr [rip+r194_phys_count],0
    cmp dword ptr [rip+slot_count],128
    jb .L229_small_colors
    /* Leaves begin unused. Use first-free search with exact leftmost
     * priority, so every spill color agrees with the original algorithm. */
    lea rdi,[rip+r229_slot_min]
    mov ecx,65536
    mov eax,-1
    rep stosd
.L229_small_colors:
    xor r8d,r8d
.L194_color_next:
    cmp r8d,[rip+slot_count]
    jae .L194_color_done
    lea rsi,[rip+r199_order]
    mov r11d,[rsi+r8*4]
    lea rsi,[rip+r194_first]
    mov edx,[rsi+r11*4]
    cmp dword ptr [rip+slot_count],128
    jae .L229_find_tree
    xor ecx,ecx
.L194_find_slot:
    cmp ecx,[rip+r194_phys_count]
    jae .L194_new_slot
    lea rsi,[rip+r194_phys_end]
    cmp dword ptr [rsi+rcx*4],edx
    jb .L194_assign
    inc ecx
    jmp .L194_find_slot
.L229_find_tree:
    lea rsi,[rip+r229_slot_min]
    mov eax,1
    cmp [rsi+4],edx
    jae .L229_tree_new
.L229_tree_descend:
    add eax,eax
    cmp [rsi+rax*4],edx
    jb .L229_tree_child
    inc eax
.L229_tree_child:
    cmp eax,32768
    jb .L229_tree_descend
    lea ecx,[rax-32768]
    jmp .L194_assign
.L229_tree_new:
    mov ecx,[rip+r194_phys_count]
.L194_new_slot:
    inc dword ptr [rip+r194_phys_count]
.L194_assign:
    lea rsi,[rip+r194_last]
    mov eax,[rsi+r11*4]
    lea rsi,[rip+r194_phys_end]
    mov [rsi+rcx*4],eax
    cmp dword ptr [rip+slot_count],128
    jb .L229_store_color
    lea rsi,[rip+r229_slot_min]
    lea edi,[rcx+32768]
.L229_update_tree:
    mov [rsi+rdi*4],eax
    cmp edi,1
    je .L229_store_color
    xor edi,1
    mov edx,[rsi+rdi*4]
    cmp eax,edx
    cmova eax,edx
    shr edi,1
    jmp .L229_update_tree
.L229_store_color:
    lea rsi,[rip+r194_slot_ids]
    movzx edi,word ptr [rsi+r11*2]
    lea rsi,[rip+slot_value]
    mov word ptr [rsi+rdi*2],cx
    inc r8d
    jmp .L194_color_next
.L194_color_done:
    mov dword ptr [rip+r194_intervals_valid],1
    mov eax,[rip+r194_phys_count]
    mov [rip+slot_count],eax
.L194_finish:
    pop r9
    pop r8
    ret
.L194_debug_unique:
    mov dword ptr [rip+r194_loop_count],0
    ret

/* edx=monotonic record ordinal (>=1), edi=virtual ID;
 * slot_value still holds the original dense mapping during this pass. */
r194_touch:
    lea rsi,[rip+slot_value]
    movzx eax,word ptr [rsi+rdi*2]
    lea rsi,[rip+r194_first]
    cmp dword ptr [rsi+rax*4],edx
    jbe .L194_first_ok
    mov [rsi+rax*4],edx
.L194_first_ok:
    lea rsi,[rip+r194_last]
    cmp dword ptr [rsi+rax*4],edx
    jae .L194_last_ok
    mov [rsi+rax*4],edx
.L194_last_ok:
    ret

/* Extend all value intervals through source-order loop regions; iterating
 * handles nested/overlapping backedges. CF=1 requests original-slot fallback.
 * A bounded fixed-point pass prevents pathological compile-time blowups. */
r194_close_loops:
    /* No matter how adversarial the CFG is, do not turn a small source
     * file into hundreds of millions of analysis steps. A safe fallback
     * simply retains each virtual ID's original unique frame location. */
    mov eax,[rip+slot_count]
    imul eax,dword ptr [rip+r194_loop_count]
    cmp eax,1000000
    ja .L194_budget_exhausted
    xor r8d,r8d
.L194_round:
    xor r11d,r11d              /* any interval changed? */
    xor r9d,r9d
.L194_edge_next:
    cmp r9d,[rip+r194_loop_count]
    jae .L194_round_end
    lea rsi,[rip+r194_loop_from]
    mov edx,[rsi+r9*4]        /* start of closed region */
    lea rsi,[rip+r194_loop_to]
    mov ecx,[rsi+r9*4]        /* end of closed region */
    xor r10d,r10d
.L194_interval_next:
    cmp r10d,[rip+slot_count]
    jae .L194_edge_advance
    lea rsi,[rip+r194_first]
    cmp dword ptr [rsi+r10*4],ecx
    ja .L194_interval_advance
    lea rdi,[rip+r194_last]
    cmp dword ptr [rdi+r10*4],edx
    jb .L194_interval_advance
    cmp dword ptr [rsi+r10*4],edx
    jbe .L194_first_closed
    mov [rsi+r10*4],edx
    mov r11d,1
.L194_first_closed:
    cmp dword ptr [rdi+r10*4],ecx
    jae .L194_interval_advance
    mov [rdi+r10*4],ecx
    mov r11d,1
.L194_interval_advance:
    inc r10d
    jmp .L194_interval_next
.L194_edge_advance:
    inc r9d
    jmp .L194_edge_next
.L194_round_end:
    test r11d,r11d
    jz .L194_converged
    inc r8d
    cmp r8d,16
    jb .L194_round
    stc                         /* preserve unique-slot map on overflow */
    ret
.L194_converged:
    clc
    ret
.L194_budget_exhausted:
    stc
    ret

.section .bss
.p2align 4
r229_slot_min: .skip 65536*4
