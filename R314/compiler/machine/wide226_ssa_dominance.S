/* Kru R226 — independent native SSA dominance verifier.
 *
 * R223 builds SSA values from verified source Machine records. R224/R225
 * check PHI predecessor sets and effect tokens. This pass additionally
 * proves every scalar/effect use is dominated by its defining instruction,
 * using a function-local CFG, reverse-postorder immediate dominators and
 * compact dominator-tree entry/exit intervals. PHI operands are checked on
 * their *incoming predecessor edge*, rather than at the PHI itself.
 *
 * This proof is required before SSA-guided native codegen and export.
 * No per-use reachability search, no O(N^2) dominator matrix, no generated
 * runtime data: the 544-KiB scratch area is demand-mapped only for SSA mode.
 */
.equ R226_VISIT,    0      /* 32768 u8: iterative DFS state */
.equ R226_STACK,    32768  /* 32768 u16 */
.equ R226_POST,     98304  /* 32768 u16; reused for tree child cursors */
.equ R226_RANK,     163840  /* 32768 u16 RPO ranks */
.equ R226_IDOM,     229376 /* 32768 u16 immediate dominators */
.equ R226_CHILD,    294912 /* 32768 u16 child list head */
.equ R226_SIB,      360448 /* 32768 u16 next sibling */
.equ R226_TIN,      425984 /* 32768 u16 enter time */
.equ R226_TOUT,     491520 /* 32768 u16 exit time */
.section .text
r226_verify_fn:
 push rbp
 push r12
 push r13
 push r14
 push r15
 push r8
 push r9
 mov [rip+r226_input_ptr],r12 /* immutable source/typed-Machine packet */
 call r226_build_dominators
 call r226_verify_edges
 pop r9
 pop r8
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 ret

/* Iterative CFG DFS from entry zero. Uses the *existing verified* successor
 * lists from the R211 reachability and definite-assignment verifier. */
r226_build_dominators:
 mov r10,[rip+r226_dom_ptr]
 test r10,r10
 jz fail_bad
 lea rdi,[r10+R226_VISIT]
 xor eax,eax
 mov ecx,[rip+r223_fn_len]
 rep stosb
 mov word ptr [r10+R226_STACK],0
 mov byte ptr [r10+R226_VISIT],1
 mov dword ptr [rip+r226_depth],1
 mov dword ptr [rip+r226_count],0
.L226_cfg_dfs:
 mov eax,[rip+r226_depth]
 test eax,eax
 jz .L226_cfg_done
 dec eax
 mov r10,[rip+r226_dom_ptr]
 movzx r12d,word ptr [r10+rax*2+R226_STACK]
 movzx eax,byte ptr [r10+r12+R226_VISIT]
 cmp eax,1
 je .L226_succ_a
 cmp eax,2
 je .L226_succ_b
 cmp eax,3
 jne fail_bad
 mov eax,[rip+r226_count]
 cmp eax,[rip+r223_fn_len]
 jae fail_bad
 mov [r10+rax*2+R226_POST],r12w
 inc dword ptr [rip+r226_count]
 dec dword ptr [rip+r226_depth]
 jmp .L226_cfg_dfs
.L226_succ_a:
 mov byte ptr [r10+r12+R226_VISIT],2
 lea r11,[rip+v179_succ_a]
 jmp .L226_try_succ
.L226_succ_b:
 mov byte ptr [r10+r12+R226_VISIT],3
 lea r11,[rip+v179_succ_b]
.L226_try_succ:
 movzx eax,word ptr [r11+r12*2]
 cmp eax,65535
 je .L226_cfg_dfs
 cmp eax,[rip+r223_fn_len]
 jae fail_bad
 lea r11,[rip+v179_reach]
 cmp byte ptr [r11+rax],1
 jne fail_bad
 cmp byte ptr [r10+rax+R226_VISIT],0
 jne .L226_cfg_dfs
 cmp dword ptr [rip+r226_depth],32767
 jae fail_bad
 mov byte ptr [r10+rax+R226_VISIT],1
 mov edx,[rip+r226_depth]
 mov [r10+rdx*2+R226_STACK],ax
 inc dword ptr [rip+r226_depth]
 jmp .L226_cfg_dfs
.L226_cfg_done:
 mov r10,[rip+r226_dom_ptr]
 xor r12d,r12d
 xor r13d,r13d
.L226_cfg_count_reach:
 cmp r12d,[rip+r223_fn_len]
 jae .L226_cfg_counted
 lea r11,[rip+v179_reach]
 cmp byte ptr [r11+r12],0
 je .L226_cfg_unseen
 inc r13d
 cmp byte ptr [r10+r12+R226_VISIT],0
 je fail_bad
.L226_cfg_unseen:
 inc r12d
 jmp .L226_cfg_count_reach
.L226_cfg_counted:
 test r13d,r13d
 jz fail_bad
 cmp r13d,[rip+r226_count]
 jne fail_bad
 /* Reverse postorder rank: 1 entry, strictly higher for later records. */
 xor r12d,r12d
.L226_rank_loop:
 cmp r12d,r13d
 jae .L226_rank_done
 movzx eax,word ptr [r10+r12*2+R226_POST]
 mov edx,r13d
 sub edx,r12d
 mov [r10+rax*2+R226_RANK],dx
 inc r12d
 jmp .L226_rank_loop
.L226_rank_done:
 /* Unknown idom = 0xffff; entry dominates itself. */
 lea rdi,[r10+R226_IDOM]
 mov ecx,[rip+r223_fn_len]
 mov ax,65535
 rep stosw
 mov word ptr [r10+R226_IDOM],0
 mov dword ptr [rip+r226_sweeps],0
.L226_idom_sweep:
 inc dword ptr [rip+r226_sweeps]
 mov eax,[rip+r226_sweeps]
 cmp eax,[rip+r223_fn_len]
 ja fail_bad
 xor r12d,r12d      /* convergence bit */
 mov r13d,[rip+r226_count]
 sub r13d,2        /* postorder[count-1] = entry */
.L226_idom_node:
 test r13d,r13d
 js .L226_idom_sweep_done
 mov r10,[rip+r226_dom_ptr]
 movzx ebp,word ptr [r10+r13*2+R226_POST]
 mov r14d,65535      /* current idom candidate */
 lea r11,[rip+v179_pred_head]
 movzx r15d,word ptr [r11+rbp*2]
.L226_idom_preds:
 cmp r15d,65535
 je .L226_idom_merge_done
 lea r11,[rip+v179_pred_from]
 movzx esi,word ptr [r11+r15*2]
 cmp esi,[rip+r223_fn_len]
 jae fail_bad
 mov r10,[rip+r226_dom_ptr]
 cmp word ptr [r10+rsi*2+R226_IDOM],65535
 je .L226_idom_next_pred
 cmp r14d,65535
 je .L226_idom_seed
 mov edi,r14d
 call r226_intersect
 mov r14d,eax
 jmp .L226_idom_next_pred
.L226_idom_seed:
 mov r14d,esi
.L226_idom_next_pred:
 lea r11,[rip+v179_pred_next]
 movzx r15d,word ptr [r11+r15*2]
 jmp .L226_idom_preds
.L226_idom_merge_done:
 cmp r14d,65535
 je fail_bad
 mov r10,[rip+r226_dom_ptr]
 cmp word ptr [r10+rbp*2+R226_IDOM],r14w
 je .L226_idom_no_change
 mov [r10+rbp*2+R226_IDOM],r14w
 mov r12d,1
.L226_idom_no_change:
 dec r13d
 jmp .L226_idom_node
.L226_idom_sweep_done:
 test r12d,r12d
 jnz .L226_idom_sweep
 /* Tree adjacency, never linked through the entry root itself. */
 mov r10,[rip+r226_dom_ptr]
 lea rdi,[r10+R226_CHILD]
 mov ecx,[rip+r223_fn_len]
 mov ax,65535
 rep stosw
 lea rdi,[r10+R226_SIB]
 mov ecx,[rip+r223_fn_len]
 rep stosw
 xor r12d,r12d
.L226_link_tree:
 cmp r12d,[rip+r223_fn_len]
 jae .L226_link_done
 test r12d,r12d
 jz .L226_link_next
 lea r11,[rip+v179_reach]
 cmp byte ptr [r11+r12],0
 je .L226_link_next
 movzx eax,word ptr [r10+r12*2+R226_IDOM]
 cmp eax,[rip+r223_fn_len]
 jae fail_bad
 cmp eax,r12d
 je fail_bad
 mov dx,[r10+rax*2+R226_CHILD]
 mov [r10+r12*2+R226_SIB],dx
 mov [r10+rax*2+R226_CHILD],r12w
.L226_link_next:
 inc r12d
 jmp .L226_link_tree
.L226_link_done:
 /* Reuse postorder array as per-node child iterator to avoid another slab. */
 xor r12d,r12d
.L226_cursor_init:
 cmp r12d,[rip+r223_fn_len]
 jae .L226_dfs_tree_init
 mov ax,[r10+r12*2+R226_CHILD]
 mov [r10+r12*2+R226_POST],ax
 mov byte ptr [r10+r12+R226_VISIT],0
 inc r12d
 jmp .L226_cursor_init
.L226_dfs_tree_init:
 mov word ptr [r10+R226_STACK],0
 mov dword ptr [rip+r226_depth],1
 mov dword ptr [rip+r226_clock],0
 xor r12d,r12d
.L226_tree_dfs:
 mov eax,[rip+r226_depth]
 test eax,eax
 jz .L226_tree_done
 dec eax
 mov r10,[rip+r226_dom_ptr]
 movzx ebp,word ptr [r10+rax*2+R226_STACK]
 cmp byte ptr [r10+rbp+R226_VISIT],0
 jne .L226_tree_children
 mov byte ptr [r10+rbp+R226_VISIT],1
 inc dword ptr [rip+r226_clock]
 mov eax,[rip+r226_clock]
 mov [r10+rbp*2+R226_TIN],ax
 inc r12d
.L226_tree_children:
 movzx eax,word ptr [r10+rbp*2+R226_POST]
 cmp eax,65535
 je .L226_tree_finish
 cmp eax,[rip+r223_fn_len]
 jae fail_bad
 mov dx,[r10+rax*2+R226_SIB]
 mov [r10+rbp*2+R226_POST],dx
 cmp dword ptr [rip+r226_depth],32767
 jae fail_bad
 mov edx,[rip+r226_depth]
 mov [r10+rdx*2+R226_STACK],ax
 inc dword ptr [rip+r226_depth]
 jmp .L226_tree_dfs
.L226_tree_finish:
 mov byte ptr [r10+rbp+R226_VISIT],2
 inc dword ptr [rip+r226_clock]
 mov eax,[rip+r226_clock]
 mov [r10+rbp*2+R226_TOUT],ax
 dec dword ptr [rip+r226_depth]
 jmp .L226_tree_dfs
.L226_tree_done:
 cmp r12d,[rip+r226_count]
 jne fail_bad
 mov eax,[rip+r226_count]
 add eax,eax
 cmp eax,[rip+r226_clock]
 jne fail_bad
 ret

/* Intersect two already-defined immediate-dominator chains by reverse
 * postorder rank (Cooper-Harvey-Kennedy). edi/esi local record IDs, eax root. */
r226_intersect:
 mov r10,[rip+r226_dom_ptr]
.L226_intersect_loop:
 cmp edi,esi
 je .L226_intersect_equal
 movzx eax,word ptr [r10+rdi*2+R226_RANK]
 movzx ecx,word ptr [r10+rsi*2+R226_RANK]
 cmp eax,ecx
 ja .L226_raise_a
 jb .L226_raise_b
 jmp fail_bad
.L226_raise_a:
 movzx edi,word ptr [r10+rdi*2+R226_IDOM]
 cmp edi,[rip+r223_fn_len]
 jae fail_bad
 jmp .L226_intersect_loop
.L226_raise_b:
 movzx esi,word ptr [r10+rsi*2+R226_IDOM]
 cmp esi,[rip+r223_fn_len]
 jae fail_bad
 jmp .L226_intersect_loop
.L226_intersect_equal:
 mov eax,edi
 ret

/* All SSA instruction/PHI use edges must originate from a dominating
 * definition. In a PHI, the use occurs at the end of the predecessor edge.
 * A PHI definition is available at its own block entry, while ordinary
 * instruction results are not available until *after* their record. */
r226_verify_edges:
 mov eax,ebx
 shl eax,4
 lea r10,[rip+r223_dirs]
 add r10,rax
 mov r13d,[r10+8]
 mov ebp,[r10+12]
 add ebp,r13d
.L226_node_loop:
 cmp r13d,ebp
 jae .L226_verify_done
 imul rax,r13,24
 mov r14,[rip+r223_nodes_ptr]
 add r14,rax
 movzx eax,byte ptr [r14]
 cmp eax,1
 je .L226_parameter
 cmp eax,4
 je .L226_effect_root
 cmp eax,5
 je .L228_verify_memory_root
 cmp eax,6
 je .L228_verify_memory_phi
 cmp eax,2
 je .L226_instruction
 cmp eax,3
 je .L226_phi_node
 jmp fail_bad
.L226_parameter:
 cmp dword ptr [r14+8],-1
 jne fail_bad
 cmp byte ptr [r14+1],0
 jne fail_bad
 movzx eax,word ptr [r14+4]
 lea r10,[rip+argcount]
 cmp eax,[r10+rbx*4]
 jae fail_bad
 jmp .L226_check_type_and_no_uses
.L228_verify_memory_root:
 cmp dword ptr [rip+r222_mode],10
 jb fail_bad
 jmp .L226_effect_root
.L226_effect_root:
 cmp word ptr [r14+4],65535
 jne fail_bad
.L226_root_fields:
 cmp dword ptr [rip+r225_effect_mode],1
 jne fail_bad
 cmp dword ptr [r14+8],-1
 jne fail_bad
 cmp byte ptr [r14+1],0
 jne fail_bad
 cmp byte ptr [r14+2],0
 jne fail_bad
 cmp dword ptr [r14+16],0
 jne fail_bad
 jmp .L226_next_node
.L226_instruction:
 mov eax,[r14+8]
 cmp eax,[rip+nr]
 jae fail_bad
 push r12
 mov r12,[rip+r226_input_ptr]
 call rec_address
 pop r12
 movzx ecx,byte ptr [rax]
.ifdef R226_NEGATIVE_OPCODE_TEST
 /* Intentional forged SSA instruction opcode; independent native audit
  * must reject before export or native ELF emission. */
 mov byte ptr [r14+1],255
.endif
 cmp cl,byte ptr [r14+1]
 jne fail_bad
 cmp ecx,6
 je .L226_control_instruction
 cmp ecx,7
 je .L226_control_instruction
 cmp ecx,8
 je .L226_control_instruction
 movzx edx,word ptr [rax+1]
 cmp dx,word ptr [r14+4]
 jne fail_bad
 jmp .L226_check_record_type
.L226_control_instruction:
 cmp word ptr [r14+4],65535
 jne fail_bad
.L226_check_record_type:
 /* The graph opcode and result must match the original, typed Machine
  * record, rather than merely matching a synthesized PHI edge. */
 movzx eax,word ptr [r14+4]
 cmp eax,65535
 je .L226_zero_type
 lea r10,[rip+tagptr]
 mov r10,[r10+rbx*8]
 mov al,[r10+rax]
 cmp al,byte ptr [r14+2]
 jne fail_bad
 jmp .L226_record_node
.L226_zero_type:
 cmp byte ptr [r14+2],0
 jne fail_bad
 jmp .L226_record_node
.L228_verify_memory_phi:
 cmp dword ptr [rip+r222_mode],10
 jb fail_bad
 cmp word ptr [r14+4],65535
 jne fail_bad
.L226_phi_node:
 cmp byte ptr [r14+1],0
 jne fail_bad
 movzx eax,word ptr [r14+4]
 cmp eax,65535
 je .L226_phi_effect
 /* Scalar PHI must retain its exact canonical type. */
 lea r10,[rip+tagptr]
 mov r10,[r10+rbx*8]
 mov al,[r10+rax]
 cmp al,byte ptr [r14+2]
 jne fail_bad
 jmp .L226_record_node
.L226_phi_effect:
 cmp dword ptr [rip+r225_effect_mode],1
 jne fail_bad
 cmp byte ptr [r14+2],0
 jne fail_bad
 jmp .L226_record_node
.L226_check_type_and_no_uses:
 lea r10,[rip+tagptr]
 mov r10,[r10+rbx*8]
 mov al,[r10+rax]
 cmp al,byte ptr [r14+2]
 jne fail_bad
 cmp dword ptr [r14+16],0
 jne fail_bad
 jmp .L226_next_node
.L226_record_node:
 mov eax,[r14+8]
 sub eax,[rip+r223_fn_first]
 jc fail_bad
 cmp eax,[rip+r223_fn_len]
 jae fail_bad
 mov r12d,eax
 lea r10,[rip+v179_reach]
 cmp byte ptr [r10+r12],1
 jne fail_bad
 mov r15d,[r14+12]
 mov dword ptr [rip+r226_edge_seen],0
.L226_edge_loop:
 test r15d,r15d
 jz .L226_end_edges
 cmp r15d,[rip+r223_edge_count]
 ja fail_bad
 inc dword ptr [rip+r226_edge_seen]
 mov eax,[rip+r226_edge_seen]
 cmp eax,[r14+16]
 ja fail_bad
 imul rax,r15,12
 mov r11,[rip+r223_edges_ptr]
 add r11,rax
 .ifdef R226_NEGATIVE_DOM_TEST
 /* Test-only: forge a same-instruction def-use cycle, with the same
  * function and generally the same scalar type. Earlier PHI-only
  * verification misses this; the dominance verifier must reject it. */
 cmp byte ptr [r14],2
 jne .L226_no_test_mutation
 cmp dword ptr [r11+4],0xfffffffe
 je .L226_no_test_mutation
 mov [r11],r13d
.L226_no_test_mutation:
 .endif
 mov r8d,[r11]
 test r8d,r8d
 jz fail_bad
 cmp r8d,[rip+r223_node_count]
 ja fail_bad
 imul rax,r8,24
 mov r9,[rip+r223_nodes_ptr]
 add r9,rax
 movzx eax,word ptr [r9+6]
 cmp eax,ebx
 jne fail_bad
 mov r10d,r12d      /* use position for regular instruction */
 cmp byte ptr [r14],3
 je .L228_phi_location
 cmp byte ptr [r14],6
 jne .L226_source_kind
.L228_phi_location:
 mov eax,[r11+4]     /* PHI edge is labelled by global predecessor */
 cmp eax,-1
 jne .L228_actual_predecessor
 cmp dword ptr [rip+r222_mode],10
 jb fail_bad
 test r12d,r12d
 jnz fail_bad
 mov ax,[r14+4]
 cmp ax,[r9+4]
 jne fail_bad
 cmp byte ptr [r14],6
 je .L228_entry_memory
 cmp ax,65535
 je .L228_entry_effect
 cmp byte ptr [r9],1
 jne fail_bad
 jmp .L226_edge_next
.L228_entry_memory:
 cmp byte ptr [r9],5
 jne fail_bad
 jmp .L226_edge_next
.L228_entry_effect:
 cmp byte ptr [r9],4
 jne fail_bad
 jmp .L226_edge_next
.L228_actual_predecessor:
 sub eax,[rip+r223_fn_first]
 jc fail_bad
 cmp eax,[rip+r223_fn_len]
 jae fail_bad
 mov r10d,eax
.L226_source_kind:
 cmp byte ptr [r9],1
 je .L226_edge_next  /* ABI parameter, defined at entry */
 cmp byte ptr [r9],4
 je .L226_edge_next  /* effect root, defined at entry */
 cmp byte ptr [r9],5
 je .L226_edge_next  /* memory root, defined at entry */
 cmp byte ptr [r9],2
 je .L226_source_record
 cmp byte ptr [r9],3
 je .L226_source_record
 cmp byte ptr [r9],6
 jne fail_bad
.L226_source_record:
 mov eax,[r9+8]
 sub eax,[rip+r223_fn_first]
 jc fail_bad
 cmp eax,[rip+r223_fn_len]
 jae fail_bad
 lea rdx,[rip+v179_reach]
 cmp byte ptr [rdx+rax],1
 jne fail_bad
 cmp eax,r10d
 jne .L226_check_dom
 /* PHI values exist at block entry; machine instructions define only at
  * block exit. An instruction result is valid on its own predecessor edge,
  * never as its own in-instruction operand. */
 cmp byte ptr [r14],3
 je .L226_edge_next
 cmp byte ptr [r14],6
 je .L226_edge_next
 cmp byte ptr [r9],3
 je .L226_edge_next
 cmp byte ptr [r9],6
 je .L226_edge_next
 jmp fail_bad
.L226_check_dom:
 mov rdx,[rip+r226_dom_ptr]
 movzx esi,word ptr [rdx+rax*2+R226_TIN]
 movzx edi,word ptr [rdx+r10*2+R226_TIN]
 cmp esi,edi
 ja fail_bad
 movzx esi,word ptr [rdx+rax*2+R226_TOUT]
 movzx edi,word ptr [rdx+r10*2+R226_TOUT]
 cmp esi,edi
 jb fail_bad
.L226_edge_next:
 mov r15d,[r11+8]
 jmp .L226_edge_loop
.L226_end_edges:
 mov eax,[rip+r226_edge_seen]
 cmp eax,[r14+16]
 jne fail_bad
.L226_next_node:
 inc r13d
 jmp .L226_node_loop
.L226_verify_done:
 ret

.section .bss
.p2align 4
r226_dom_ptr: .skip 8
r226_input_ptr: .skip 8
r226_depth: .skip 4
r226_count: .skip 4
r226_clock: .skip 4
r226_sweeps: .skip 4
r226_edge_seen: .skip 4
