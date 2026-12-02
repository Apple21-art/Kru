/* Kru R195: bounded native GPR location assignment for colored frame values.
 *
 * After R194 liveness/stack-slot coloring, count references to each remaining
 * physical slot and promote up to three hot slots to callee-saved SysV GPRs:
 * RBX, R14, R15.  Other values remain in the already-verified frame map.
 * Every function saves/restores ONLY the registers selected for that function;
 * caller- and callee-side calls, recursive functions, branches and loops retain
 * proper values. The compiler (not the generated executable) runs this pass.
 * No heap allocation, runtime allocator, CPU extensions, C or LLVM.
 *
 * This is intentionally an interval-colored register location pass, not full
 * SSA-aware global linear scan, register coalescing or an eviction scheduler.
 */
.section .text
r195_choose_gprs:
    mov dword ptr [rip+r195_count],0
    mov dword ptr [rip+r195_selected],-1
    mov dword ptr [rip+r195_selected+4],-1
    mov dword ptr [rip+r195_selected+8],-1
    lea rdi,[rip+r195_scores]
    mov ecx,[rip+slot_count]
    xor eax,eax
    rep stosd
    mov dword ptr [rip+r195_weight],1
    /* The R194 backedge list provides a cheap source-order loop heuristic.
     * A delta sweep gives O(records+edges) loop weighting, not O(N*edges).
     * This affects performance heuristics ONLY, never semantic correctness. */
    lea rsi,[rip+first_rec]
    mov eax,[rsi+rbx*4]
    lea rdi,[rip+r195_delta]
    lea rdi,[rdi+rax*4]
    lea rsi,[rip+end_rec]
    mov ecx,[rsi+rbx*4]
    sub ecx,eax
    inc ecx
    xor eax,eax
    rep stosd
    xor r11d,r11d
.L195_edges:
    cmp r11d,[rip+r194_loop_count]
    jae .L195_edges_done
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
    jmp .L195_edges
.L195_edges_done:
    mov dword ptr [rip+r195_hot_depth],0
    /* Formals are definitions; count them for placement and call-heavy code. */
    xor r11d,r11d
.L195_formals:
    lea rsi,[rip+argcount]
    cmp r11d,[rsi+rbx*4]
    jae .L195_start_scan
    mov edi,r11d
    call r195_add_score
    inc r11d
    jmp .L195_formals
.L195_start_scan:
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L195_scan:
    cmp r8d,r9d
    jae .L195_pick_start
    lea rsi,[rip+r195_delta]
    mov eax,[rsi+r8*4]
    add dword ptr [rip+r195_hot_depth],eax
    mov dword ptr [rip+r195_weight],1
    cmp dword ptr [rip+r195_hot_depth],0
    je .L195_weight_ready
    mov dword ptr [rip+r195_weight],16
.L195_weight_ready:
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+r8],0
    jne .L195_next
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx edi,word ptr [r14+1]
    call r195_add_score
    movzx edi,word ptr [r14+3]
    call r195_add_score
    movzx edi,word ptr [r14+5]
    call r195_add_score
    movzx eax,byte ptr [r14]
    call r214_has_third_value
    test eax,eax
    jz .L214_no_third_score195
    mov edi,[r14+7]
    call r195_add_score
.L214_no_third_score195:
    cmp byte ptr [r14],103
    je .L218_195_sysstage
    cmp byte ptr [r14],5
    jne .L195_next
    movzx r11d,word ptr [r14+5]
    mov r10d,[r14+7]
    add r10d,r11d
.L195_call_args:
    cmp r11d,r10d
    jae .L195_next
    mov edi,r11d
    call r195_add_score
    inc r11d
    jmp .L195_call_args
.L218_195_sysstage:
    xor r11d,r11d
    movzx r10d,word ptr [r14+5]
    inc r10d
.L218_wide195_gpr_loop:
    cmp r11d,r10d
    jae .L195_next
    movzx edi,word ptr [r14+3]
    add edi,r11d
    call r195_add_score
    inc r11d
    jmp .L218_wide195_gpr_loop
.L195_next:
    inc r8d
    jmp .L195_scan
.L195_pick_start:
    call r205_block_debug_slot_scores
    xor r8d,r8d
.L195_pick:
    cmp r8d,3
    jae .L195_done
    xor r9d,r9d                        /* max references */
    mov r10d,-1                       /* winning physical stack slot */
    xor ecx,ecx
.L195_find:
    cmp ecx,[rip+slot_count]
    jae .L195_found
    lea rsi,[rip+r195_scores]
    mov edx,[rsi+rcx*4]
    cmp edx,r9d
    jbe .L195_find_next
    mov r9d,edx
    mov r10d,ecx
.L195_find_next:
    inc ecx
    jmp .L195_find
.L195_found:
    /* A few accesses cannot amortize prologue/epilogue save/restore. */
    cmp r9d,8
    jb .L195_done
    lea rsi,[rip+r195_selected]
    mov [rsi+r8*4],r10d
    lea rsi,[rip+r195_scores]
    mov dword ptr [rsi+r10*4],0
    inc r8d
    jmp .L195_pick
.L195_done:
    mov [rip+r195_count],r8d
    /* Remove the promoted home locations from the real stack frame.
     * Keep slot_value mapped to the original color for register matching;
     * frame_map converts any remaining slot to a compact spill index. */
    xor ecx,ecx
    xor edx,edx
.L195_repack:
    cmp ecx,[rip+slot_count]
    jae .L195_repack_done
    mov eax,-1
    cmp dword ptr [rip+r195_count],0
    je .L195_spill
    cmp ecx,[rip+r195_selected]
    je .L195_save_map
    cmp dword ptr [rip+r195_count],1
    jbe .L195_spill
    cmp ecx,[rip+r195_selected+4]
    je .L195_save_map
    cmp dword ptr [rip+r195_count],2
    jbe .L195_spill
    cmp ecx,[rip+r195_selected+8]
    je .L195_save_map
.L195_spill:
    mov eax,edx
    inc edx
.L195_save_map:
    lea rsi,[rip+r195_frame_map]
    mov [rsi+rcx*4],eax
    inc ecx
    jmp .L195_repack
.L195_repack_done:
    mov [rip+r195_frame_slots],edx
    ret

/* EDI=virtual value ID, version-stamped slot map already is colored. */
r195_add_score:
    lea rsi,[rip+slot_value]
    movzx eax,word ptr [rsi+rdi*2]
    lea rsi,[rip+r195_scores]
    mov edx,[rip+r195_weight]
    add dword ptr [rsi+rax*4],edx
    ret

/* Both functions emit instructions in the target, not in the compiler.
 * Frame locals use rbp-8 .. -8*slot_count; callee saves are immediately below.
 * The frame reservation rounds (slot_count + gpr_count) up to an even count. */
r195_save_gprs:
    cmp dword ptr [rip+r195_count],0
    je .L195_save_done
    BYTE 0x48; BYTE 0x89; BYTE 0x9d       /* mov [rbp+disp32],rbx */
    mov eax,[rip+r195_frame_slots]
    inc eax
    shl eax,3
    neg eax
    DWORD_EAX
    cmp dword ptr [rip+r195_count],1
    jbe .L195_save_done
    BYTE 0x4c; BYTE 0x89; BYTE 0xb5       /* mov [rbp+disp32],r14 */
    mov eax,[rip+r195_frame_slots]
    add eax,2
    shl eax,3
    neg eax
    DWORD_EAX
    cmp dword ptr [rip+r195_count],2
    jbe .L195_save_done
    BYTE 0x4c; BYTE 0x89; BYTE 0xbd       /* mov [rbp+disp32],r15 */
    mov eax,[rip+r195_frame_slots]
    add eax,3
    shl eax,3
    neg eax
    DWORD_EAX
.L195_save_done:
    ret

r195_restore_gprs:
    cmp dword ptr [rip+r195_count],0
    je .L195_restore_done
    BYTE 0x48; BYTE 0x8b; BYTE 0x9d       /* mov rbx,[rbp+disp32] */
    mov eax,[rip+r195_frame_slots]
    inc eax
    shl eax,3
    neg eax
    DWORD_EAX
    cmp dword ptr [rip+r195_count],1
    jbe .L195_restore_done
    BYTE 0x4c; BYTE 0x8b; BYTE 0xb5       /* mov r14,[rbp+disp32] */
    mov eax,[rip+r195_frame_slots]
    add eax,2
    shl eax,3
    neg eax
    DWORD_EAX
    cmp dword ptr [rip+r195_count],2
    jbe .L195_restore_done
    BYTE 0x4c; BYTE 0x8b; BYTE 0xbd       /* mov r15,[rbp+disp32] */
    mov eax,[rip+r195_frame_slots]
    add eax,3
    shl eax,3
    neg eax
    DWORD_EAX
.L195_restore_done:
    ret
