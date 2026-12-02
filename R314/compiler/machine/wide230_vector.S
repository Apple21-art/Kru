/* Widen verified, single-entry byte-buffer loops with an integer sum or
 * a loop-invariant fill value, proven inline byte literal, or disjoint forward copy. Work is bounded by the allocator's existing
 * backedge list. The recognized loop has a signed i32/i64 < test and step +1.
 * Bounds and descriptors are loop-invariant. Scratch values cannot escape.
 *
 * A SIMD prefix runs only after checking the trip count, entire span and
 * checked byte value. The ordinary scalar loop processes the tail and
 * preserves incremental effects on any out-of-range input.
 */
.section .text
/* R231: keep independent recognized loops in source order rather than
 * disabling SIMD for every function containing more than one backedge.
 * Retain at most sixty-four accepted independent candidate proofs; functions
 * with more edges remain partially optimized. Overlapping/nested candidates
 * keep the verified scalar path. The active candidate is advanced only
 * AFTER its scalar-tail backedge has been emitted and relocated. */
r230_vec_scan:
 mov dword ptr [rip+r231_vec_count],0
 mov dword ptr [rip+r231_unroll_cursor],0
 mov dword ptr [rip+r233_unroll_emitted],0
 mov dword ptr [rip+r234_unroll_bytes_used],0
 /* R235: budget scalar cloning according to actual native spill-frame
  * demand. This is a conservative frame-pressure estimate, NOT a per-loop
  * register-interference graph or a claim of perfect profitability. */
 mov dword ptr [rip+r235_unroll_budget],3072
 mov eax,[rip+r195_frame_slots]
 cmp eax,64
 jb .L235_budget_medium
 mov dword ptr [rip+r235_unroll_budget],768
 jmp .L235_budget_ready
.L235_budget_medium:
 cmp eax,16
 jb .L235_budget_ready
 mov dword ptr [rip+r235_unroll_budget],1536
.L235_budget_ready:
 mov dword ptr [rip+r231_vec_at],0
 mov dword ptr [rip+r230_vec_head],-1
 cmp dword ptr [rip+r230_scalar],0
 jne .L231_vec_empty
 cmp dword ptr [rip+r234_no_vector],0
 jne .L231_vec_empty
 cmp dword ptr [rip+r194_intervals_valid],0
 je .L231_vec_empty
 mov eax,[rip+r194_loop_count]
 test eax,eax
 jz .L231_vec_empty
 mov dword ptr [rip+r235_index_ready],0
 /* R233: scan the loop list even when there are >64 backedges; cap
  * accepted transformations, rather than disabling the entire function. */
.L231_vec_candidate:
 mov dword ptr [rip+r230_vec_head],-1
 call r231_vec_scan_one
 cmp dword ptr [rip+r230_vec_head],-1
 je .L231_vec_continue
 /* A second backedge to the same header, or any intersecting interval,
  * cannot become an independent vector prefix. */
 mov ecx,[rip+r231_vec_count]
 lea rdi,[rip+r231_vec_table]
 xor edx,edx
.L231_vec_overlap_check:
 cmp edx,ecx
 jae .L231_vec_keep
 mov eax,edx
 shl eax,5
 lea rsi,[rdi+rax]
 mov eax,[rip+r230_vec_head]
 cmp eax,[rsi+4]
 ja .L231_vec_next_old
 mov eax,[rip+r230_vec_latch]
 cmp eax,[rsi]
 jb .L231_vec_next_old
 jmp .L231_vec_continue
.L231_vec_next_old:
 inc edx
 jmp .L231_vec_overlap_check
.L231_vec_keep:
 mov eax,ecx
 shl eax,5
 add rdi,rax
 mov eax,[rip+r230_vec_head]
 mov [rdi],eax
 mov eax,[rip+r230_vec_latch]
 mov [rdi+4],eax
 mov eax,[rip+r230_vec_idx]
 mov [rdi+8],eax
 mov eax,[rip+r230_vec_bound]
 mov [rdi+12],eax
 mov eax,[rip+r230_vec_buf]
 mov [rdi+16],eax
 mov eax,[rip+r230_vec_value]
 mov [rdi+20],eax
 mov eax,[rip+r230_vec_kind]
 mov [rdi+24],eax
 mov eax,[rip+r230_vec_wide]
 mov [rdi+28],eax
 /* R236: supplemental mask virtual ID for elementwise map candidates. */
 mov eax,[rip+r236_vec_mask]
 lea rsi,[rip+r236_vec_masks]
 mov [rsi+rcx*4],eax
 mov eax,[rip+r236_vec_literal_mode]
 lea rsi,[rip+r236_vec_modes]
 mov [rsi+rcx*4],eax
 mov eax,[rip+r236_vec_immediate]
 lea rsi,[rip+r236_vec_immediates]
 mov [rsi+rcx*4],eax
 /* R236: proof metadata for optional second elementwise ALU node. */
 mov eax,[rip+r236_chain_mask2]
 lea rsi,[rip+r236_chain_masks]
 mov [rsi+rcx*4],eax
 mov eax,[rip+r236_chain_first_op]
 lea rsi,[rip+r236_chain_first_ops]
 mov [rsi+rcx*4],eax
 mov eax,[rip+r236_chain_second_op]
 lea rsi,[rip+r236_chain_second_ops]
 mov [rsi+rcx*4],eax
 /* R237: retained third node of an independently proven 3-ALU chain. */
 mov eax,[rip+r237_chain_mask3]
 lea rsi,[rip+r237_chain_masks]
 mov [rsi+rcx*4],eax
 mov eax,[rip+r237_chain_third_op]
 lea rsi,[rip+r237_chain_third_ops]
 mov [rsi+rcx*4],eax
 /* Independently proven second source buffer and lane operation. */
 mov eax,[rip+r237_dual_src2]
 lea rsi,[rip+r237_dual_sources]
 mov [rsi+rcx*4],eax
 mov eax,[rip+r237_dual_op]
 lea rsi,[rip+r237_dual_ops]
 mov [rsi+rcx*4],eax
 inc dword ptr [rip+r231_vec_count]
.L231_vec_continue:
 /* Fixed 64-entry worklist: no table overrun even with 16,383 backedges. */
 cmp dword ptr [rip+r231_vec_count],64
 jae .L231_vec_finalize
 inc dword ptr [rip+r231_vec_at]
 mov eax,[rip+r231_vec_at]
 cmp eax,[rip+r194_loop_count]
 jb .L231_vec_candidate
.L231_vec_finalize:
 mov dword ptr [rip+r231_vec_active],0
 cmp dword ptr [rip+r231_vec_count],0
 je .L231_vec_empty
 call r231_vec_activate
 ret
.L231_vec_empty:
 mov dword ptr [rip+r230_vec_head],-1
 ret

/* Load the next saved proof without touching the compiler's active
 * ordinal, function, output cursor, or record pointers. */
r231_vec_activate:
 mov eax,[rip+r231_vec_active]
 shl eax,5
 lea rdi,[rip+r231_vec_table]
 add rdi,rax
 mov eax,[rdi]
 mov [rip+r230_vec_head],eax
 mov eax,[rdi+4]
 mov [rip+r230_vec_latch],eax
 mov eax,[rdi+8]
 mov [rip+r230_vec_idx],eax
 mov eax,[rdi+12]
 mov [rip+r230_vec_bound],eax
 mov eax,[rdi+16]
 mov [rip+r230_vec_buf],eax
 mov eax,[rdi+20]
 mov [rip+r230_vec_value],eax
 mov eax,[rdi+24]
 mov [rip+r230_vec_kind],eax
 mov eax,[rdi+28]
 mov [rip+r230_vec_wide],eax
 mov eax,[rip+r231_vec_active]
 lea rsi,[rip+r236_vec_masks]
 mov eax,[rsi+rax*4]
 mov [rip+r236_vec_mask],eax
 mov eax,[rip+r231_vec_active]
 lea rsi,[rip+r236_vec_modes]
 mov eax,[rsi+rax*4]
 mov [rip+r236_vec_literal_mode],eax
 mov eax,[rip+r231_vec_active]
 lea rsi,[rip+r236_vec_immediates]
 mov eax,[rsi+rax*4]
 mov [rip+r236_vec_immediate],eax
 mov eax,[rip+r231_vec_active]
 lea rsi,[rip+r236_chain_masks]
 mov eax,[rsi+rax*4]
 mov [rip+r236_chain_mask2],eax
 mov eax,[rip+r231_vec_active]
 lea rsi,[rip+r236_chain_first_ops]
 mov eax,[rsi+rax*4]
 mov [rip+r236_chain_first_op],eax
 mov eax,[rip+r231_vec_active]
 lea rsi,[rip+r236_chain_second_ops]
 mov eax,[rsi+rax*4]
 mov [rip+r236_chain_second_op],eax
 mov eax,[rip+r231_vec_active]
 lea rsi,[rip+r237_chain_masks]
 mov eax,[rsi+rax*4]
 mov [rip+r237_chain_mask3],eax
 mov eax,[rip+r231_vec_active]
 lea rsi,[rip+r237_chain_third_ops]
 mov eax,[rsi+rax*4]
 mov [rip+r237_chain_third_op],eax
 mov eax,[rip+r231_vec_active]
 lea rsi,[rip+r237_dual_sources]
 mov eax,[rsi+rax*4]
 mov [rip+r237_dual_src2],eax
 mov eax,[rip+r231_vec_active]
 lea rsi,[rip+r237_dual_ops]
 mov eax,[rsi+rax*4]
 mov [rip+r237_dual_op],eax
 ret

r231_vec_advance:
 inc dword ptr [rip+r231_vec_active]
 mov eax,[rip+r231_vec_active]
 cmp eax,[rip+r231_vec_count]
 jae .L231_vec_finished
 call r231_vec_activate
 ret
.L231_vec_finished:
 mov dword ptr [rip+r230_vec_head],-1
 ret

r231_vec_scan_one:
 mov dword ptr [rip+r230_vec_head],-1
 mov dword ptr [rip+r236_vec_literal_mode],0
 mov dword ptr [rip+r236_vec_immediate],0
 mov dword ptr [rip+r237_chain_mask3],0
 mov dword ptr [rip+r237_chain_third_op],0
 mov dword ptr [rip+r237_dual_src2],0
 mov dword ptr [rip+r237_dual_op],0
 cmp dword ptr [rip+r230_scalar],0
 jne .L230_vec_return
 cmp dword ptr [rip+r194_intervals_valid],0
 je .L230_vec_return
 mov ecx,[rip+r231_vec_at]
 lea rax,[rip+r194_loop_from]
 mov r8d,[rax+rcx*4]
 dec r8d
 lea rax,[rip+r194_loop_to]
 mov r9d,[rax+rcx*4]
 dec r9d
 mov eax,r9d
 sub eax,r8d
 cmp eax,16
 ja .L230_vec_return
 /* Gather the live records in source order. An alternate entry at any
  * interior ordinal, even if dead, invalidates the widened prefix. */
 xor r10d,r10d
 mov r11d,r8d
 lea rdi,[rip+r230_vec_records]
 lea rdx,[rip+o182_dead]
 lea rcx,[rip+r209_target_bits]
.L230_vec_collect:
 cmp r11d,r9d
 ja .L230_vec_gathered
 cmp r11d,r8d
 je .L230_vec_first
 bt qword ptr [rcx],r11
 jc .L230_vec_return
.L230_vec_first:
 cmp byte ptr [rdx+r11],0
 jne .L230_vec_collect_next
 cmp r10d,11
 jae .L230_vec_return
 mov eax,r11d
 call rec_address
 mov [rdi+r10*8],rax
 inc r10d
.L230_vec_collect_next:
 inc r11d
 jmp .L230_vec_collect
.L230_vec_gathered:
 cmp r10d,11
 jne .L237_not_three
 call r237_vec_scan_chain3
 ret
.L237_not_three:
 cmp r10d,10
 jne .L236_map_not_literal
 mov rax,[rdi+24]
 cmp byte ptr [rax],1
 je .L236_literal_matched
 cmp byte ptr [rax],53
 je .L237_dual_matched
 cmp byte ptr [rax],69
 jne .L236_map_two_alu
.L237_dual_matched:
 call r237_vec_scan_dualload
 ret
.L236_literal_matched:
 call r236_vec_scan_map_literal
 ret
.L236_map_two_alu:
 call r236_vec_scan_chain
 ret
.L236_map_not_literal:
 cmp r10d,9
 jne .L230_vec_legacy_shape
 call r236_vec_scan_map
 ret
.L230_vec_legacy_shape:
 cmp r10d,7
 jb .L230_vec_return
 /* CMP, BRZ, access, [sum], one, ADD, COPY, JMP. */
 mov rax,[rdi]
 xor edx,edx
 cmp byte ptr [rax],12
 je .L230_vec_compare
 cmp byte ptr [rax],24
 jne .L230_vec_return
 inc edx
.L230_vec_compare:
 mov [rip+r230_vec_wide],edx
 movzx ecx,word ptr [rax+3]
 movzx edx,word ptr [rax+5]
 cmp ecx,edx
 je .L230_vec_return
 mov [rip+r230_vec_idx],ecx
 mov [rip+r230_vec_bound],edx
 movzx esi,word ptr [rax+1]
 mov rax,[rdi+8]
 cmp byte ptr [rax],8
 jne .L230_vec_return
 cmp [rax+3],si
 jne .L230_vec_return
 lea r11d,[r9+1]
 cmp [rax+7],r11d
 jb .L230_vec_return
 call r230_vec_local
 jc .L230_vec_return
 /* R233: a source literal b[i]=113 adds a live CONST before the store.
  * Prove the value is an in-range byte and its temporary ends within
  * this loop. The SIMD prefix materializes the immediate itself, since
  * the scalar CONST has not yet run when the prefix is entered. */
 mov dword ptr [rip+r230_vec_kind],0
 mov rax,[rdi+16]
 cmp byte ptr [rax],1
 jne .L233_vec_access
 cmp r10d,8
 jne .L230_vec_return
 mov edx,[rax+7]
 cmp edx,255
 ja .L230_vec_return
 mov [rip+r230_vec_value],edx
 movzx esi,word ptr [rax+1]
 call r230_vec_local
 jc .L230_vec_return
 mov rax,[rdi+24]
 mov edx,54                        /* byte store (i32 index) */
 cmp dword ptr [rip+r230_vec_wide],0
 je .L233_lit_width
 mov edx,70                        /* byte store (i64 index) */
.L233_lit_width:
 cmp byte ptr [rax],dl
 jne .L230_vec_return
 cmp [rax+7],esi                   /* store must consume this CONST */
 jne .L230_vec_return
 mov dword ptr [rip+r230_vec_kind],3
 add rdi,8                        /* normalize body offset for 8 records */
.L233_vec_access:
 mov rax,[rdi+16]
 cmp [rax+5],cx
 jne .L230_vec_return
 movzx edx,word ptr [rax+3]
 mov [rip+r230_vec_buf],edx
 movzx esi,word ptr [rax+1]
 call r230_vec_local
 jc .L230_vec_return
 mov edx,53
 cmp dword ptr [rip+r230_vec_wide],0
 je .L230_vec_access_width
 mov edx,69
.L230_vec_access_width:
 cmp [rax],dl
 je .L230_vec_reduce_or_copy
 inc edx
 cmp [rax],dl
 jne .L230_vec_return
 jmp .L230_vec_fill
.L230_vec_reduce_or_copy:
 cmp r10d,8
 jne .L230_vec_return
 mov rax,[rdi+24]
 inc edx
 cmp [rax],dl
 je .L230_vec_copy_match
 cmp byte ptr [rax],2
 je .L230_vec_sum_add
 cmp byte ptr [rax],15
 jne .L230_vec_return
.L230_vec_sum_add:
 movzx edx,word ptr [rax+1]
 cmp dx,[rax+3]
 jne .L230_vec_return
 cmp si,[rax+5]
 jne .L230_vec_return
 cmp edx,esi
 je .L230_vec_return
 mov [rip+r230_vec_value],edx
 mov dword ptr [rip+r230_vec_kind],0
 add rdi,8
 jmp .L230_vec_step
.L230_vec_copy_match:
 cmp [rax+5],cx
 jne .L230_vec_return
 cmp [rax+7],esi
 jne .L230_vec_return
 movzx edx,word ptr [rax+1]
 cmp edx,esi
 je .L230_vec_return
 mov esi,edx
 call r230_vec_local
 jc .L230_vec_return
 movzx edx,word ptr [rax+3]
 mov [rip+r230_vec_value],edx     /* second descriptor */
 mov dword ptr [rip+r230_vec_kind],2
 add rdi,8
 jmp .L230_vec_step
.L230_vec_fill:
 cmp dword ptr [rip+r230_vec_kind],3
 je .L233_vec_fill_literal
 cmp r10d,7
 jne .L230_vec_return
 mov edx,[rax+7]
 cmp edx,esi
 je .L230_vec_return
 mov [rip+r230_vec_value],edx
 mov dword ptr [rip+r230_vec_kind],1
 jmp .L230_vec_step
.L233_vec_fill_literal:
 cmp r10d,8
 jne .L230_vec_return
 mov edx,[rax+7]                  /* temporary ID, not literal value */
 cmp edx,esi
 je .L230_vec_return
.L230_vec_step:
 /* Every definition of an invariant must be outside the loop. Compare
  * all scratch destination IDs against the index, bound, buffer and
  * reduction accumulator/fill value. Use separate checks for recurrence. */
 cmp edx,ecx
 je .L230_vec_return
 cmp edx,[rip+r230_vec_bound]
 je .L230_vec_return
 cmp dword ptr [rip+r230_vec_kind],0
 jne .L230_vec_step_start
 lea r10,[rip+tagptr]
 mov r10,[r10+rbx*8]
 cmp byte ptr [r10+rdx],1
 jne .L230_vec_return
.L230_vec_step_start:
 mov rax,[rdi+24]
 cmp byte ptr [rax],1
 jne .L230_vec_return
 cmp dword ptr [rax+7],1
 jne .L230_vec_return
 movzx esi,word ptr [rax+1]
 call r230_vec_local
 jc .L230_vec_return
 mov rax,[rdi+32]
 cmp byte ptr [rax],2
 je .L230_vec_step_add
 cmp byte ptr [rax],15
 jne .L230_vec_return
.L230_vec_step_add:
 cmp [rax+3],cx
 jne .L230_vec_return
 cmp [rax+5],si
 jne .L230_vec_return
 movzx esi,word ptr [rax+1]
 call r230_vec_local
 jc .L230_vec_return
 mov rax,[rdi+40]
 cmp byte ptr [rax],11
 jne .L230_vec_return
 cmp [rax+1],cx
 jne .L230_vec_return
 cmp [rax+3],si
 jne .L230_vec_return
 mov rax,[rdi+48]
 cmp byte ptr [rax],7
 jne .L230_vec_return
 cmp [rax+7],r8d
 jne .L230_vec_return

 /* Verify scratch destinations are pairwise distinct as well. In raw
  * packets, reusing one could replace the value intended by an ADD. */
 lea rdi,[rip+r230_vec_records]
 mov rax,[rdi]
 movzx r10d,word ptr [rax+1]
 mov rax,[rdi+16]
 cmp dword ptr [rip+r230_vec_kind],3
 jne .L233_vec_scratch
 mov rax,[rdi+24]                /* literal fill's store follows CONST */
.L233_vec_scratch:
 movzx r11d,word ptr [rax+1]
 cmp r10d,r11d
 je .L230_vec_return
 cmp dword ptr [rip+r230_vec_kind],1
 je .L230_vec_step_ids
 add rdi,8
.L230_vec_step_ids:
 mov rax,[rdi+24]
 movzx edx,word ptr [rax+1]
 cmp edx,r10d
 je .L230_vec_return
 cmp edx,r11d
 je .L230_vec_return
 cmp esi,r10d
 je .L230_vec_return
 cmp esi,r11d
 je .L230_vec_return
 cmp esi,edx
 je .L230_vec_return
 /* Kind 3 stores an immediate, not a virtual ID; comparing its numeric
  * value to scratch register IDs would reject valid programs arbitrarily. */
 cmp dword ptr [rip+r230_vec_kind],3
 je .L230_vec_select
 mov eax,[rip+r230_vec_value]
 cmp eax,r10d
 je .L230_vec_return
 cmp eax,r11d
 je .L230_vec_return
 cmp eax,edx
 je .L230_vec_return
 cmp eax,esi
 je .L230_vec_return
 cmp dword ptr [rip+r230_vec_kind],2
 jne .L230_vec_select
 mov rax,[rip+r230_vec_records+24]
 movzx eax,word ptr [rax+1]
 cmp eax,r10d
 je .L230_vec_return
 cmp eax,edx
 je .L230_vec_return
 cmp eax,esi
 je .L230_vec_return
.L230_vec_select:
 /* A literal small signed bound can never satisfy the generated 32-byte
  * vector guard (negative starts also fall back). Avoid its entire SSE2
  * prefix and leave the ordinary scalar semantics untouched. */
 /* Analyze constants only if a loop has already passed *all* SIMD
  * shape/alias/escape checks. Large arithmetic-only functions therefore
  * never pay for the 64-KiB index. */
 cmp dword ptr [rip+r194_loop_count],8
 jb .L235_vec_direct_proof
 cmp dword ptr [rip+r235_index_ready],0
 jne .L235_vec_index_ready
 push r8
 push r9
 call r235_index_small_constant_bounds
 mov dword ptr [rip+r235_index_ready],1
 pop r9
 pop r8
.L235_vec_index_ready:
 lea rsi,[rip+r235_small_bounds]
 mov eax,[rip+r230_vec_bound]
 cmp byte ptr [rsi+rax],1
 je .L230_vec_return
 jmp .L235_vec_ready
.L235_vec_direct_proof:
 call r235_vec_short_constant_bound
 jc .L230_vec_return
.L235_vec_ready:
 mov [rip+r230_vec_head],r8d
 mov [rip+r230_vec_latch],r9d
.L230_vec_return:
 ret

/* R236: a checked, single-store byte elementwise loop:
 *   for i in start..end { dst[i] = src[i] (XOR|AND|OR) mask; }
 * This is the first native per-element SIMD DAG: LOAD -> binary i32
 * operation -> STORE, with loop-invariant mask, independent induction and
 * no side effects elsewhere in the body. Both array descriptors and the
 * full span are checked at runtime; harmful forward overlap falls back to
 * the original scalar iteration order. Other expressions are not widened.
 *
 * The nine live records must be exactly CMP/BRZ/LOAD/ALU/STORE/CONST/
 * ADD/COPY/JMP. The existing gather has already excluded interior entries
 * and dead alternate branches. Scratch IDs are checked for local lifetimes
 * and disjoint from induction, bound, buffers and mask.
 */
/* Two-node vector expression: dst[i] = (src[i] OP mask1) OP mask2.
 * First validate the second operation, then normalize a ten-record proof
 * into the existing nine-record LOAD/ALU/STORE validator using a private,
 * synthetic STORE descriptor. No source Machine records are changed.
 * The original STORE is proved to consume the second ALU result.
 */
r236_vec_scan_chain:
 lea rdi,[rip+r230_vec_records]
 mov rax,[rdi+24]
 movzx edx,byte ptr [rax]
 cmp edx,19
 jb .L236_chain_reject
 cmp edx,21
 ja .L236_chain_reject
 movzx esi,word ptr [rax+1]
 mov [rip+r236_chain_first_result],esi
 mov rax,[rdi+32]
 movzx edx,byte ptr [rax]
 cmp edx,19
 jb .L236_chain_reject
 cmp edx,21
 ja .L236_chain_reject
 sub edx,15
 mov [rip+r236_chain_second_op],edx
 movzx esi,word ptr [rax+1]
 mov [rip+r236_chain_second_result],esi
 movzx ecx,word ptr [rax+3]
 movzx edx,word ptr [rax+5]
 movzx esi,word ptr [rip+r236_chain_first_result]
 cmp ecx,esi
 jne .L236_chain_reverse
 mov [rip+r236_chain_mask2],edx
 jmp .L236_chain_mask_ready
.L236_chain_reverse:
 cmp edx,esi
 jne .L236_chain_reject
 mov [rip+r236_chain_mask2],ecx
.L236_chain_mask_ready:
 /* The original store, not the synthetic one, must consume ALU2. */
 mov rax,[rdi+40]
 movzx esi,word ptr [rax+7]
 cmp esi,[rip+r236_chain_second_result]
 jne .L236_chain_reject
 /* Copy the actual STORE instruction as an immutable proof witness. */
 mov rsi,rax
 lea rdi,[rip+r236_chain_shadow_store]
 mov ecx,12
 rep movsb
 movzx eax,word ptr [rip+r236_chain_first_result]
 mov dword ptr [rip+r236_chain_shadow_store+7],eax
 lea rdi,[rip+r230_vec_records]
 mov rax,[rdi+48]
 mov [rdi+40],rax
 mov rax,[rdi+56]
 mov [rdi+48],rax
 mov rax,[rdi+64]
 mov [rdi+56],rax
 mov rax,[rdi+72]
 mov [rdi+64],rax
 lea rax,[rip+r236_chain_shadow_store]
 mov [rdi+32],rax
 mov r10d,9
 call r236_vec_scan_map
 cmp dword ptr [rip+r230_vec_head],-1
 je .L236_chain_reject
 /* The second output cannot escape and must not alias any proof scratch. */
 mov esi,[rip+r236_chain_second_result]
 call r230_vec_local
 jc .L236_chain_reject
 mov eax,[rip+r236_chain_mask2]
 lea rdx,[rip+tagptr]
 mov rdx,[rdx+rbx*8]
 cmp byte ptr [rdx+rax],1
 jne .L236_chain_reject
 mov edx,[rip+r236_chain_second_result]
 cmp edx,eax
 je .L236_chain_reject
 cmp edx,[rip+r230_vec_idx]
 je .L236_chain_reject
 cmp edx,[rip+r230_vec_bound]
 je .L236_chain_reject
 cmp edx,[rip+r230_vec_buf]
 je .L236_chain_reject
 cmp edx,[rip+r230_vec_value]
 je .L236_chain_reject
 cmp edx,[rip+r236_vec_mask]
 je .L236_chain_reject
 cmp eax,[rip+r230_vec_idx]
 je .L236_chain_reject
 cmp eax,[rip+r230_vec_bound]
 je .L236_chain_reject
 cmp eax,[rip+r230_vec_buf]
 je .L236_chain_reject
 cmp eax,[rip+r230_vec_value]
 je .L236_chain_reject
 lea r11,[rip+r236_vec_scratch]
 xor ecx,ecx
.L236_chain_scratch:
 cmp ecx,6
 jae .L236_chain_success
 movzx esi,word ptr [r11+rcx*2]
 cmp esi,edx
 je .L236_chain_reject
 cmp esi,eax
 je .L236_chain_reject
 inc ecx
 jmp .L236_chain_scratch
.L236_chain_success:
 mov eax,[rip+r230_vec_kind]
 mov [rip+r236_chain_first_op],eax
 mov dword ptr [rip+r230_vec_kind],7
 ret
.L236_chain_reject:
 mov dword ptr [rip+r230_vec_head],-1
 ret

/* R237: two independent byte-array reads feeding a commutative lane op.
 * Shape: CMP/BRZ/LOAD(src1)/LOAD(src2)/AND|XOR|OR/STORE/ONE/ADD/
 * COPY/JMP. Prove the second load and then reuse the exact R236 one-node
 * proof against a nine-record projection (the bitwise ALU and original
 * store remain unchanged). The apparent mask value is NOT invariant: only
 * this special kind ever uses it, via a second vector buffer resolution.
 * Runtime range/alias proofs are required independently for both sources.
 */
r237_vec_scan_dualload:
 lea rdi,[rip+r230_vec_records]
 mov rax,[rdi+24]
 movzx edx,byte ptr [rax]
 cmp edx,53
 je .L237_dual_load32
 cmp edx,69
 jne .L237_dual_fail
.L237_dual_load32:
 mov [rip+r237_dual_load_opcode],edx
 movzx esi,word ptr [rax+1]
 mov [rip+r237_dual_load_id],esi
 movzx edx,word ptr [rax+3]
 mov [rip+r237_dual_src2],edx
 movzx edx,word ptr [rax+5]
 mov [rip+r237_dual_idx],edx
 /* Drop the second load pointer; ALU and following instructions are
  * unchanged and run through the proven single-node verifier. */
 mov rax,[rdi+32]
 mov [rdi+24],rax
 mov rax,[rdi+40]
 mov [rdi+32],rax
 mov rax,[rdi+48]
 mov [rdi+40],rax
 mov rax,[rdi+56]
 mov [rdi+48],rax
 mov rax,[rdi+64]
 mov [rdi+56],rax
 mov rax,[rdi+72]
 mov [rdi+64],rax
 mov r10d,9
 call r236_vec_scan_map
 cmp dword ptr [rip+r230_vec_head],-1
 je .L237_dual_fail
 /* The projection's mask must equal the value defined by LOAD2; unlike
  * a broadcast mask, its virtual value must end within the loop. */
 mov esi,[rip+r237_dual_load_id]
 cmp esi,[rip+r236_vec_mask]
 jne .L237_dual_fail
 call r230_vec_local
 jc .L237_dual_fail
 mov eax,[rip+r237_dual_idx]
 cmp eax,[rip+r230_vec_idx]
 jne .L237_dual_fail
 mov eax,[rip+r237_dual_load_opcode]
 cmp dword ptr [rip+r230_vec_wide],0
 jne .L237_dual_wide
 cmp eax,53
 jne .L237_dual_fail
 jmp .L237_dual_width_ok
.L237_dual_wide:
 cmp eax,69
 jne .L237_dual_fail
.L237_dual_width_ok:
 mov eax,[rip+r237_dual_src2]
 cmp eax,[rip+r230_vec_idx]
 je .L237_dual_fail
 cmp eax,[rip+r230_vec_bound]
 je .L237_dual_fail
 /* The Machine opcode's type check proves this is a buffer handle. */
 cmp eax,[rip+r236_vec_mask]
 je .L237_dual_fail
 mov eax,[rip+r230_vec_kind]
 mov [rip+r237_dual_op],eax
 mov dword ptr [rip+r230_vec_kind],9
 ret
.L237_dual_fail:
 mov dword ptr [rip+r230_vec_head],-1
 ret

/* R237: prove a third independently invariant mask and a third lane-wise
 * bitwise ALU. An eleven-live-record loop has CMP/BRZ/LOAD/ALU1/ALU2/
 * ALU3/STORE/CONST/ADD/COPY/JMP. First prove ALU3 consumes ALU2, and the
 * actual store consumes ALU3. Then normalize with a private synthetic STORE
 * whose source is ALU2, and reuse the complete R236 two-node checker. The
 * original Machine IR remains unchanged. No floating-point or trapping ops.
 */
r237_vec_scan_chain3:
 lea rdi,[rip+r230_vec_records]
 mov rax,[rdi+32]
 movzx edx,byte ptr [rax]
 cmp edx,19
 jb .L237_three_reject
 cmp edx,21
 ja .L237_three_reject
 movzx esi,word ptr [rax+1]
 mov [rip+r237_chain_mid_result],esi
 mov rax,[rdi+40]
 movzx edx,byte ptr [rax]
 cmp edx,19
 jb .L237_three_reject
 cmp edx,21
 ja .L237_three_reject
 sub edx,15
 mov [rip+r237_chain_third_op],edx
 movzx esi,word ptr [rax+1]
 mov [rip+r237_chain_third_result],esi
 movzx ecx,word ptr [rax+3]
 movzx edx,word ptr [rax+5]
 mov esi,[rip+r237_chain_mid_result]
 cmp ecx,esi
 jne .L237_three_reverse
 mov [rip+r237_chain_mask3],edx
 jmp .L237_three_mask_ready
.L237_three_reverse:
 cmp edx,esi
 jne .L237_three_reject
 mov [rip+r237_chain_mask3],ecx
.L237_three_mask_ready:
 mov rax,[rdi+48]
 movzx esi,word ptr [rax+7]
 cmp esi,[rip+r237_chain_third_result]
 jne .L237_three_reject
 /* Copy original STORE to independent scratch witness. */
 mov rsi,rax
 lea rdi,[rip+r237_chain_shadow_store]
 mov ecx,12
 rep movsb
 mov eax,[rip+r237_chain_mid_result]
 mov dword ptr [rip+r237_chain_shadow_store+7],eax
 lea rdi,[rip+r230_vec_records]
 /* Shift tail back by one, then substitute an ALU2-consuming STORE. */
 mov rax,[rdi+56]
 mov [rdi+48],rax
 mov rax,[rdi+64]
 mov [rdi+56],rax
 mov rax,[rdi+72]
 mov [rdi+64],rax
 mov rax,[rdi+80]
 mov [rdi+72],rax
 lea rax,[rip+r237_chain_shadow_store]
 mov [rdi+40],rax
 mov r10d,10
 call r236_vec_scan_chain
 cmp dword ptr [rip+r230_vec_kind],7
 jne .L237_three_reject
 cmp dword ptr [rip+r230_vec_head],-1
 je .L237_three_reject
 /* The third result is local, not an input, index, descriptor or any
  * previously defined scratch. Likewise mask3 must be invariant, i32,
  * and never alias an output defined inside the loop. */
 mov esi,[rip+r237_chain_third_result]
 call r230_vec_local
 jc .L237_three_reject
 mov eax,[rip+r237_chain_mask3]
 lea rdx,[rip+tagptr]
 mov rdx,[rdx+rbx*8]
 cmp byte ptr [rdx+rax],1
 jne .L237_three_reject
 mov edx,[rip+r237_chain_third_result]
 cmp edx,eax
 je .L237_three_reject
 cmp edx,[rip+r237_chain_mid_result]
 je .L237_three_reject
 cmp edx,[rip+r236_chain_first_result]
 je .L237_three_reject
 cmp eax,[rip+r237_chain_mid_result]
 je .L237_three_reject
 cmp eax,[rip+r236_chain_first_result]
 je .L237_three_reject
 cmp edx,[rip+r230_vec_idx]
 je .L237_three_reject
 cmp edx,[rip+r230_vec_bound]
 je .L237_three_reject
 cmp edx,[rip+r230_vec_buf]
 je .L237_three_reject
 cmp edx,[rip+r230_vec_value]
 je .L237_three_reject
 cmp edx,[rip+r236_vec_mask]
 je .L237_three_reject
 cmp edx,[rip+r236_chain_mask2]
 je .L237_three_reject
 cmp eax,[rip+r230_vec_idx]
 je .L237_three_reject
 cmp eax,[rip+r230_vec_bound]
 je .L237_three_reject
 cmp eax,[rip+r230_vec_buf]
 je .L237_three_reject
 cmp eax,[rip+r230_vec_value]
 je .L237_three_reject
 lea r11,[rip+r236_vec_scratch]
 xor ecx,ecx
.L237_three_scratch:
 cmp ecx,6
 jae .L237_three_success
 movzx esi,word ptr [r11+rcx*2]
 cmp esi,edx
 je .L237_three_reject
 cmp esi,eax
 je .L237_three_reject
 inc ecx
 jmp .L237_three_scratch
.L237_three_success:
 mov dword ptr [rip+r230_vec_kind],8
 ret
.L237_three_reject:
 mov dword ptr [rip+r230_vec_head],-1
 ret

r236_vec_scan_map_literal:
 /* The inline constant is the fourth live record, before the binary op.
  * Do not load its virtual slot in the SIMD preheader: the scalar CONST
  * has not executed yet. Emit its exact checked immediate instead. */
 mov rax,[rip+r230_vec_records+24]
 cmp byte ptr [rax],1
 jne .L236_literal_fail
 cmp dword ptr [rax+7],255
 ja .L236_literal_fail
 mov edx,[rax+7]
 mov [rip+r236_vec_immediate],edx
 movzx esi,word ptr [rax+1]
 mov [rip+r236_vec_literal_temp],esi
 call r230_vec_local
 jc .L236_literal_fail
 mov dword ptr [rip+r236_vec_literal_mode],1
 lea rdi,[rip+r230_vec_records]
 /* Shift the six following instructions down one slot, preserving order. */
 mov rax,[rdi+32]
 mov [rdi+24],rax
 mov rax,[rdi+40]
 mov [rdi+32],rax
 mov rax,[rdi+48]
 mov [rdi+40],rax
 mov rax,[rdi+56]
 mov [rdi+48],rax
 mov rax,[rdi+64]
 mov [rdi+56],rax
 mov rax,[rdi+72]
 mov [rdi+64],rax
 mov r10d,9
 call r236_vec_scan_map
.L236_literal_fail:
 ret

r236_vec_scan_map:
 cmp r10d,9
 jne .L236_map_fail
 lea rdi,[rip+r230_vec_records]
 mov rax,[rdi]
 xor edx,edx
 cmp byte ptr [rax],12
 je .L236_map_cmp
 cmp byte ptr [rax],24
 jne .L236_map_fail
 inc edx
.L236_map_cmp:
 mov [rip+r230_vec_wide],edx
 movzx ecx,word ptr [rax+3]
 movzx edx,word ptr [rax+5]
 cmp ecx,edx
 je .L236_map_fail
 mov [rip+r230_vec_idx],ecx
 mov [rip+r230_vec_bound],edx
 movzx esi,word ptr [rax+1]
 mov [rip+r236_vec_scratch],si
 call r230_vec_local
 jc .L236_map_fail
 mov rax,[rdi+8]
 cmp byte ptr [rax],8
 jne .L236_map_fail
 cmp word ptr [rax+3],si
 jne .L236_map_fail
 lea edx,[r9+1]
 cmp dword ptr [rax+7],edx
 jb .L236_map_fail
 mov rax,[rdi+16]
 mov edx,53
 cmp dword ptr [rip+r230_vec_wide],0
 je .L236_map_load_width
 mov edx,69
.L236_map_load_width:
 cmp byte ptr [rax],dl
 jne .L236_map_fail
 cmp word ptr [rax+5],cx
 jne .L236_map_fail
 movzx edx,word ptr [rax+3]
 mov [rip+r230_vec_buf],edx /* source descriptor: reuse copy resolver */
 movzx esi,word ptr [rax+1]
 mov [rip+r236_vec_scratch+2],si
 call r230_vec_local
 jc .L236_map_fail
 mov rax,[rdi+24]
 movzx edx,byte ptr [rax]
 cmp edx,19
 jb .L236_map_fail
 cmp edx,21
 ja .L236_map_fail
 sub edx,15                /* XOR=5? opcode 20 -> kind 5 */
 /* Kind 4 = AND, 5 = XOR, 6 = OR; distinct from fill/copy. */
 mov [rip+r230_vec_kind],edx
 movzx esi,word ptr [rax+1]
 mov [rip+r236_vec_scratch+4],si
 call r230_vec_local
 jc .L236_map_fail
 mov rax,[rdi+24]
 movzx edx,word ptr [rax+3]
 movzx eax,word ptr [rax+5]
 movzx esi,word ptr [rip+r236_vec_scratch+2]
 cmp eax,esi
 jne .L236_map_try_reverse
 mov [rip+r236_vec_mask],edx
 jmp .L236_map_mask_ok
.L236_map_try_reverse:
 cmp edx,esi
 jne .L236_map_fail
 mov [rip+r236_vec_mask],eax
.L236_map_mask_ok:
 /* Allow either source operand to be the loaded byte (commutative ops). */
 movzx esi,word ptr [rip+r236_vec_scratch+2]
 cmp edx,esi
 je .L236_map_mask_type
 cmp eax,esi
 jne .L236_map_fail
.L236_map_mask_type:
 cmp dword ptr [rip+r236_vec_literal_mode],0
 je .L236_map_mask_invariant
 mov eax,[rip+r236_vec_mask]
 cmp eax,[rip+r236_vec_literal_temp]
 jne .L236_map_fail
.L236_map_mask_invariant:
 mov esi,[rip+r236_vec_mask]
 lea rdx,[rip+tagptr]
 mov rdx,[rdx+rbx*8]
 cmp byte ptr [rdx+rsi],1
 jne .L236_map_fail
 mov rax,[rdi+32]
 mov edx,54
 cmp dword ptr [rip+r230_vec_wide],0
 je .L236_map_store_width
 mov edx,70
.L236_map_store_width:
 cmp byte ptr [rax],dl
 jne .L236_map_fail
 cmp word ptr [rax+5],cx
 jne .L236_map_fail
 movzx edx,word ptr [rax+7]
 movzx esi,word ptr [rip+r236_vec_scratch+4]
 cmp edx,esi
 jne .L236_map_fail
 movzx edx,word ptr [rax+3]
 mov [rip+r230_vec_value],edx /* destination descriptor: copy resolver */
 movzx esi,word ptr [rax+1]
 mov [rip+r236_vec_scratch+6],si
 call r230_vec_local
 jc .L236_map_fail
 mov rax,[rdi+40]
 cmp byte ptr [rax],1
 jne .L236_map_fail
 cmp dword ptr [rax+7],1
 jne .L236_map_fail
 movzx esi,word ptr [rax+1]
 mov [rip+r236_vec_scratch+8],si
 call r230_vec_local
 jc .L236_map_fail
 mov rax,[rdi+48]
 cmp byte ptr [rax],2
 je .L236_map_add
 cmp byte ptr [rax],15
 jne .L236_map_fail
.L236_map_add:
 cmp word ptr [rax+3],cx
 jne .L236_map_fail
 movzx esi,word ptr [rip+r236_vec_scratch+8]
 cmp word ptr [rax+5],si
 jne .L236_map_fail
 movzx esi,word ptr [rax+1]
 mov [rip+r236_vec_scratch+10],si
 call r230_vec_local
 jc .L236_map_fail
 mov rax,[rdi+56]
 cmp byte ptr [rax],11
 jne .L236_map_fail
 cmp word ptr [rax+1],cx
 jne .L236_map_fail
 movzx esi,word ptr [rip+r236_vec_scratch+10]
 cmp word ptr [rax+3],si
 jne .L236_map_fail
 mov rax,[rdi+64]
 cmp byte ptr [rax],7
 jne .L236_map_fail
 cmp dword ptr [rax+7],r8d
 jne .L236_map_fail
 /* Verify all scratch definitions are unique, and cannot alias the
  * invariant operands. The value IDs are densely validated upstream. */
 xor r10d,r10d
 lea r11,[rip+r236_vec_scratch]
.L236_map_check_scratch:
 cmp r10d,6
 je .L236_map_success
 movzx edx,word ptr [r11+r10*2]
 cmp edx,[rip+r230_vec_idx]
 je .L236_map_fail
 cmp edx,[rip+r230_vec_bound]
 je .L236_map_fail
 cmp edx,[rip+r230_vec_buf]
 je .L236_map_fail
 cmp edx,[rip+r230_vec_value]
 je .L236_map_fail
 cmp edx,[rip+r236_vec_mask]
 je .L236_map_fail
 lea esi,[r10+1]
.L236_map_check_pair:
 cmp esi,6
 jae .L236_map_next_scratch
 movzx eax,word ptr [r11+rsi*2]
 cmp eax,edx
 je .L236_map_fail
 inc esi
 jmp .L236_map_check_pair
.L236_map_next_scratch:
 inc r10d
 jmp .L236_map_check_scratch
.L236_map_success:
 /* Apply the same proven short-trip exclusion as the fill/copy/reduce
  * recognizer. A vector prefix cannot execute for end <= 31. */
 cmp dword ptr [rip+r194_loop_count],8
 jb .L236_map_direct_proof
 cmp dword ptr [rip+r235_index_ready],0
 jne .L236_map_index_ready
 push r8
 push r9
 call r235_index_small_constant_bounds
 mov dword ptr [rip+r235_index_ready],1
 pop r9
 pop r8
.L236_map_index_ready:
 lea rsi,[rip+r235_small_bounds]
 mov eax,[rip+r230_vec_bound]
 cmp byte ptr [rsi+rax],1
 je .L236_map_fail
 jmp .L236_map_enable
.L236_map_direct_proof:
 call r235_vec_short_constant_bound
 jc .L236_map_fail
.L236_map_enable:
 mov [rip+r230_vec_head],r8d
 mov [rip+r230_vec_latch],r9d
.L236_map_fail:
 ret

/* R235: for fewer than eight backedges it costs less to prove a bound
 * directly than to initialize a dense table. Identical eligibility rules
 * to the per-function index below; no change to generated semantics.
 */
r235_vec_short_constant_bound:
 mov edi,[rip+r230_vec_bound]
 lea rsi,[rip+argcount]
 cmp edi,[rsi+rbx*4]
 jb .L235_direct_no
 lea rsi,[rip+first_rec]
 mov r10d,[rsi+rbx*4]
 lea rsi,[rip+end_rec]
 mov r11d,[rsi+rbx*4]
 xor edx,edx
.L235_direct_scan:
 cmp r10d,r11d
 jae .L235_direct_finish
 mov eax,r10d
 call rec_address
 movzx ecx,byte ptr [rax]
 cmp ecx,6
 je .L235_direct_next
 cmp ecx,7
 je .L235_direct_next
 cmp ecx,8
 je .L235_direct_next
 cmp word ptr [rax+1],di
 jne .L235_direct_next
 cmp edx,0
 jne .L235_direct_unknown
 cmp ecx,1
 jne .L235_direct_unknown
 mov ecx,[rax+7]
 cmp ecx,32
 jae .L235_direct_unknown
 mov edx,1
 jmp .L235_direct_next
.L235_direct_unknown:
 mov edx,2
.L235_direct_next:
 inc r10d
 jmp .L235_direct_scan
.L235_direct_finish:
 cmp edx,1
 je .L235_direct_yes
.L235_direct_no:
 clc
 ret
.L235_direct_yes:
 stc
 ret

/* R235 single-pass static-bound index for cheap SIMD profitability.
 * Each verified native value ID (0..65535) is classified per function:
 * 0 unseen, 1 one signed i32 CONST in [0,31], 2 any other/multiple def.
 * Parameters are always unknown. A skipped SIMD prefix NEVER changes
 * semantics: the ordinary scalar loop remains the complete fallback.
 * Build cost O(native records + 65536) instead of rescanning the function
 * independently for every eligible vector loop.
 */
r235_index_small_constant_bounds:
 lea rdi,[rip+r235_small_bounds]
 mov ecx,65536/8
 xor eax,eax
 rep stosq
 lea rsi,[rip+argcount]
 mov r8d,[rsi+rbx*4]
 xor edi,edi
 lea rsi,[rip+r235_small_bounds]
.L235_formal:
 cmp edi,r8d
 jae .L235_defs_begin
 mov byte ptr [rsi+rdi],2
 inc edi
 jmp .L235_formal
.L235_defs_begin:
 lea rsi,[rip+first_rec]
 mov r10d,[rsi+rbx*4]
 lea rsi,[rip+end_rec]
 mov r11d,[rsi+rbx*4]
.L235_defs:
 cmp r10d,r11d
 jae .L235_done
 mov eax,r10d
 call rec_address
 movzx ecx,byte ptr [rax]
 cmp ecx,6
 je .L235_def_next
 cmp ecx,7
 je .L235_def_next
 cmp ecx,8
 je .L235_def_next
 movzx edi,word ptr [rax+1]
 lea rsi,[rip+r235_small_bounds]
 cmp byte ptr [rsi+rdi],0
 jne .L235_unknown
 cmp ecx,1
 jne .L235_unknown
 mov ecx,[rax+7]
 cmp ecx,32
 jae .L235_unknown
 mov byte ptr [rsi+rdi],1
 jmp .L235_def_next
.L235_unknown:
 mov byte ptr [rsi+rdi],2
.L235_def_next:
 inc r10d
 jmp .L235_defs
.L235_done:
 ret

/* ESI scratch value ID. Local values may share physical slots according
 * to the allocator, but their abstract Machine values cannot escape. */
r230_vec_local:
 cmp esi,[rip+r230_vec_idx]
 je .L230_vec_not_local
 cmp esi,[rip+r230_vec_bound]
 je .L230_vec_not_local
 /* The buffer/value have different types or are checked again below. */
 /* The interval uses the original dense ID. */
 lea r11,[rip+r196_dense_index]
 movzx r11d,word ptr [r11+rsi*2]
 push rax
 lea rax,[rip+r194_last]
 mov r11d,[rax+r11*4]
 lea eax,[r9+1]
 cmp eax,r11d
 pop rax
 jb .L230_vec_not_local
 clc
 ret
.L230_vec_not_local:
 stc
 ret

/* Caller has saved the code offset of the ordinary loop header already;
 * the backedge therefore repeats the range gate only while in the tail.
 * Keep the scalar latch targeted at the actual scalar header instead, so
 * each tail iteration pays no SIMD guard overhead. Retargeting uses the
 * ordinary backend record position after emitting the prefix; the latch
 * uses a separate direct relocation when there is a SIMD prefix. */
r230_vec_emit:
 lea rax,[rip+outbuf+MAX_OUTPUT-512]
 cmp r15,rax
 ja .L230_vec_disable
 cmp dword ptr [rip+fix_count],65529
 ja .L230_vec_disable
 mov edi,[rip+r230_vec_idx]
 call emit_load_rcx
 mov edi,[rip+r230_vec_bound]
 call emit_load_rax
 /* RCX start, EDX bound. A negative start or fewer than 32 iterations
  * goes through the existing header before any descriptor resolution. */
 lea rsi,[rip+r230_vec_gate]
 mov ecx,r230_vec_gate_end-r230_vec_gate
 cmp dword ptr [rip+r230_vec_wide],0
 je .L230_vec_copy_gate
 lea rsi,[rip+r230_vec_gate64]
 mov ecx,r230_vec_gate64_end-r230_vec_gate64
.L230_vec_copy_gate:
 mov [rip+r230_vec_gate_ptr],r15
 call r230_vec_bytes
 cmp dword ptr [rip+r230_vec_kind],1
 je .L230_vec_fill_vreg
 cmp dword ptr [rip+r230_vec_kind],3
 jne .L230_vec_resolve
 mov eax,[rip+r230_vec_value]
 BYTE 0xbe                           /* mov esi, verified imm32 */
 DWORD_EAX
 jmp .L230_vec_resolve
.L230_vec_fill_vreg:
 mov edi,[rip+r230_vec_value]
 call emit_load_rax
 BYTE 0x3d; BYTE 0xff; BYTE 0; BYTE 0; BYTE 0 /* cmp eax,255 */
 BYTE 0x0f; BYTE 0x87
 mov [rip+r230_vec_bad_value],r15
 add r15,4
 BYTE 0x89; BYTE 0xc6                        /* mov esi,eax */
 .L230_vec_resolve:
 cmp dword ptr [rip+r230_vec_kind],9
 je .L236_emit_mask_done
 cmp dword ptr [rip+r230_vec_kind],4
 jb .L236_emit_mask_done
 /* Source mask is i32. A mask wider than one byte cannot safely
  * participate in this opt-in SIMD path. Keep scalar error ordering. */
 cmp dword ptr [rip+r236_vec_literal_mode],0
 je .L236_emit_load_mask
 mov eax,[rip+r236_vec_immediate]
 BYTE 0xb8
 DWORD_EAX
 jmp .L236_emit_mask_check
.L236_emit_load_mask:
 mov edi,[rip+r236_vec_mask]
 call emit_load_rax
.L236_emit_mask_check:
 BYTE 0x3d; BYTE 0xff; BYTE 0; BYTE 0; BYTE 0
 BYTE 0x0f; BYTE 0x87
 mov [rip+r236_vec_bad_mask],r15
 add r15,4
 lea rsi,[rip+r236_vec_mask_code]
 mov ecx,r236_vec_mask_end-r236_vec_mask_code
 call r230_vec_bytes
 /* Second operand for verified two- and three-ALU byte-map DAGs. */
 cmp dword ptr [rip+r230_vec_kind],7
 jb .L236_emit_mask_done
 mov edi,[rip+r236_chain_mask2]
 call emit_load_rax
 BYTE 0x3d; BYTE 0xff; BYTE 0; BYTE 0; BYTE 0
 BYTE 0x0f; BYTE 0x87
 mov [rip+r236_chain_bad_mask2],r15
 add r15,4
 lea rsi,[rip+r236_chain_mask2_code]
 mov ecx,r236_chain_mask2_end-r236_chain_mask2_code
 call r230_vec_bytes
 /* Third verified loop-invariant mask, broadcast to xmm5. */
 cmp dword ptr [rip+r230_vec_kind],8
 jne .L236_emit_mask_done
 mov edi,[rip+r237_chain_mask3]
 call emit_load_rax
 BYTE 0x3d; BYTE 0xff; BYTE 0; BYTE 0; BYTE 0
 BYTE 0x0f; BYTE 0x87
 mov [rip+r237_chain_bad_mask3],r15
 add r15,4
 lea rsi,[rip+r237_chain_mask3_code]
 mov ecx,r237_chain_mask3_end-r237_chain_mask3_code
 call r230_vec_bytes
.L236_emit_mask_done:
 mov edi,[rip+r230_vec_buf]
 call emit_load_rax
 call gen_buf_resolve191
 /* Valid descriptor, even when the range goes out of bounds. Leave
  * partial-write and ordered fault behavior to the original loop. */
 BYTE 0x4c; BYTE 0x39; BYTE 0xca              /* cmp rdx,r9 */
 BYTE 0x0f; BYTE 0x87
 mov [rip+r230_vec_bad_extent],r15
 add r15,4
 cmp dword ptr [rip+r230_vec_kind],9
 je .L237_dual_resolve
 cmp dword ptr [rip+r230_vec_kind],2
 je .L230_vec_copy_resolve
 cmp dword ptr [rip+r230_vec_kind],4
 jae .L230_vec_copy_resolve
 lea rsi,[rip+r230_vec_sum_code]
 mov ecx,r230_vec_sum_end-r230_vec_sum_code
 cmp dword ptr [rip+r230_vec_kind],0
 je .L230_vec_append
 lea rsi,[rip+r230_vec_fill_code]
 mov ecx,r230_vec_fill_end-r230_vec_fill_code
 jmp .L230_vec_append
/* Resolve second source before destination, keeping both validated base
 * pointers. The ordinary record order remains available on any rejection. */
.L237_dual_resolve:
 BYTE 0x48; BYTE 0x89; BYTE 0xc6              /* mov rsi,rax src1 */
 mov edi,[rip+r237_dual_src2]
 call emit_load_rax
 call gen_buf_resolve191
 BYTE 0x4c; BYTE 0x39; BYTE 0xca              /* cmp rdx,r9 */
 BYTE 0x0f; BYTE 0x87
 mov [rip+r237_dual_bad_extent2],r15
 add r15,4
 BYTE 0x49; BYTE 0x89; BYTE 0xc3              /* mov r11,rax src2 */
 mov edi,[rip+r230_vec_value]
 call emit_load_rax
 call gen_buf_resolve191
 BYTE 0x4c; BYTE 0x39; BYTE 0xca
 BYTE 0x0f; BYTE 0x87
 mov [rip+r230_vec_bad_value],r15
 add r15,4
 mov [rip+r230_vec_copy_ptr],r15
 lea rsi,[rip+r237_vec_dual_code]
 mov ecx,r237_vec_dual_end-r237_vec_dual_code
 jmp .L230_vec_append

.L230_vec_copy_resolve:
 BYTE 0x48; BYTE 0x89; BYTE 0xc6              /* mov rsi,rax, src base */
 mov edi,[rip+r230_vec_value]
 call emit_load_rax
 call gen_buf_resolve191
 BYTE 0x4c; BYTE 0x39; BYTE 0xca              /* cmp rdx,r9 */
 BYTE 0x0f; BYTE 0x87
 mov [rip+r230_vec_bad_value],r15
 add r15,4
 mov [rip+r230_vec_copy_ptr],r15
 cmp dword ptr [rip+r230_vec_kind],4
 jb .L236_emit_plain_copy
 cmp dword ptr [rip+r230_vec_kind],7
 jb .L236_emit_one_op
 cmp dword ptr [rip+r230_vec_kind],8
 jne .L236_emit_two_op
 lea rsi,[rip+r237_vec_chain3_code]
 mov ecx,r237_vec_chain3_end-r237_vec_chain3_code
 jmp .L230_vec_append
.L236_emit_two_op:
 lea rsi,[rip+r236_vec_chain_code]
 mov ecx,r236_vec_chain_end-r236_vec_chain_code
 jmp .L230_vec_append
.L236_emit_one_op:
 lea rsi,[rip+r236_vec_map_code]
 mov ecx,r236_vec_map_end-r236_vec_map_code
 jmp .L230_vec_append
.L236_emit_plain_copy:
 lea rsi,[rip+r230_vec_copy_code]
 mov ecx,r230_vec_copy_end-r230_vec_copy_code
.L230_vec_append:
 call r230_vec_bytes
 cmp dword ptr [rip+r230_vec_kind],4
 jb .L236_map_op_patched
 /* Map SSE2 register opcodes: AND=db, XOR=ef, OR=eb. */
 cmp dword ptr [rip+r230_vec_kind],9
 jne .L237_patch_not_dual
 mov eax,[rip+r237_dual_op]
 call r236_chain_opcode
 mov rdi,[rip+r230_vec_copy_ptr]
 mov byte ptr [rdi+r237_dual_op0-r237_vec_dual_code],al
 mov byte ptr [rdi+r237_dual_op1-r237_vec_dual_code],al
 jmp .L236_map_op_patched
.L237_patch_not_dual:
 cmp dword ptr [rip+r230_vec_kind],8
 jne .L237_patch_not_three
 mov eax,[rip+r236_chain_first_op]
 call r236_chain_opcode
 mov rdi,[rip+r230_vec_copy_ptr]
 mov byte ptr [rdi+r237_chain_op0-r237_vec_chain3_code],al
 mov byte ptr [rdi+r237_chain_op1-r237_vec_chain3_code],al
 mov eax,[rip+r236_chain_second_op]
 call r236_chain_opcode
 mov rdi,[rip+r230_vec_copy_ptr]
 mov byte ptr [rdi+r237_chain_op2-r237_vec_chain3_code],al
 mov byte ptr [rdi+r237_chain_op3-r237_vec_chain3_code],al
 mov eax,[rip+r237_chain_third_op]
 call r236_chain_opcode
 mov rdi,[rip+r230_vec_copy_ptr]
 mov byte ptr [rdi+r237_chain_op4-r237_vec_chain3_code],al
 mov byte ptr [rdi+r237_chain_op5-r237_vec_chain3_code],al
 jmp .L236_map_op_patched
.L237_patch_not_three:
 cmp dword ptr [rip+r230_vec_kind],7
 jne .L236_patch_single_map
 mov eax,[rip+r236_chain_first_op]
 call r236_chain_opcode
 mov rdi,[rip+r230_vec_copy_ptr]
 mov byte ptr [rdi+r236_chain_op0-r236_vec_chain_code],al
 mov byte ptr [rdi+r236_chain_op1-r236_vec_chain_code],al
 mov eax,[rip+r236_chain_second_op]
 call r236_chain_opcode
 mov rdi,[rip+r230_vec_copy_ptr]
 mov byte ptr [rdi+r236_chain_op2-r236_vec_chain_code],al
 mov byte ptr [rdi+r236_chain_op3-r236_vec_chain_code],al
 jmp .L236_map_op_patched
.L236_patch_single_map:
 mov al,0xdb
 cmp dword ptr [rip+r230_vec_kind],4
 je .L236_map_set_op
 mov al,0xef
 cmp dword ptr [rip+r230_vec_kind],5
 je .L236_map_set_op
 mov al,0xeb
.L236_map_set_op:
 mov rdi,[rip+r230_vec_copy_ptr]
 mov byte ptr [rdi+r236_vec_map_op0-r236_vec_map_code],al
 mov byte ptr [rdi+r236_vec_map_op1-r236_vec_map_code],al
.L236_map_op_patched:
 cmp dword ptr [rip+r230_vec_kind],0
 jne .L230_vec_store_idx
 mov edi,[rip+r230_vec_value]
 call emit_load_rax
 BYTE 0x01; BYTE 0xd0                        /* add eax,edx */
 call emit_store_rax
.L230_vec_store_idx:
 BYTE 0x48; BYTE 0x89; BYTE 0xc8             /* mov rax,rcx */
 mov edi,[rip+r230_vec_idx]
 call emit_store_rax
 /* The two home loads are variable length. The gate address is saved
  * by the code copier before advancing the output cursor. */
 mov rax,[rip+r230_vec_gate_ptr]
 cmp dword ptr [rip+r230_vec_wide],0
 jne .L230_vec_patch64
 lea rdi,[rax+r230_vec_neg-r230_vec_gate]
 call r230_vec_patch
 lea rdi,[rax+r230_vec_short-r230_vec_gate]
 call r230_vec_patch
 lea rdi,[rax+r230_vec_few-r230_vec_gate]
 jmp .L230_vec_patch_gate
.L230_vec_patch64:
 lea rdi,[rax+r230_vec_neg64-r230_vec_gate64]
 call r230_vec_patch
 lea rdi,[rax+r230_vec_short64-r230_vec_gate64]
 call r230_vec_patch
 lea rdi,[rax+r230_vec_few64-r230_vec_gate64]
.L230_vec_patch_gate:
 call r230_vec_patch
 mov rdi,[rip+r230_vec_bad_extent]
 call r230_vec_patch
 cmp dword ptr [rip+r230_vec_kind],0
 je .L230_vec_done
 cmp dword ptr [rip+r230_vec_kind],3
 je .L230_vec_done               /* proven immediate has no bad-value edge */
 mov rdi,[rip+r230_vec_bad_value]
 call r230_vec_patch
 cmp dword ptr [rip+r230_vec_kind],9
 jne .L237_patch_not_dual_extent
 mov rdi,[rip+r237_dual_bad_extent2]
 call r230_vec_patch
 jmp .L236_patch_overlap
.L237_patch_not_dual_extent:
 cmp dword ptr [rip+r230_vec_kind],4
 jb .L236_patch_old_overlap
 mov rdi,[rip+r236_vec_bad_mask]
 call r230_vec_patch
 cmp dword ptr [rip+r230_vec_kind],7
 jb .L236_patch_overlap
 mov rdi,[rip+r236_chain_bad_mask2]
 call r230_vec_patch
 cmp dword ptr [rip+r230_vec_kind],8
 jne .L236_patch_overlap
 mov rdi,[rip+r237_chain_bad_mask3]
 call r230_vec_patch
 jmp .L236_patch_overlap
.L236_patch_old_overlap:
 cmp dword ptr [rip+r230_vec_kind],2
 jne .L230_vec_done
.L236_patch_overlap:
 mov rax,[rip+r230_vec_copy_ptr]
 cmp dword ptr [rip+r230_vec_kind],4
 jae .L236_map_patch_overlap
 lea rdi,[rax+r230_vec_overlap-r230_vec_copy_code]
 jmp .L236_map_patch_final
.L236_map_patch_overlap:
 cmp dword ptr [rip+r230_vec_kind],9
 jne .L237_patch_not_dual_overlap
 lea rdi,[rax+r237_vec_dual_overlap1-r237_vec_dual_code]
 call r230_vec_patch
 mov rax,[rip+r230_vec_copy_ptr]
 lea rdi,[rax+r237_vec_dual_overlap2-r237_vec_dual_code]
 jmp .L236_map_patch_final
.L237_patch_not_dual_overlap:
 cmp dword ptr [rip+r230_vec_kind],8
 jne .L237_overlap_not_three
 lea rdi,[rax+r237_vec_chain3_overlap-r237_vec_chain3_code]
 jmp .L236_map_patch_final
.L237_overlap_not_three:
 cmp dword ptr [rip+r230_vec_kind],7
 jne .L236_map_patch_single_overlap
 lea rdi,[rax+r236_vec_chain_overlap-r236_vec_chain_code]
 jmp .L236_map_patch_final
.L236_map_patch_single_overlap:
 lea rdi,[rax+r236_vec_map_overlap-r236_vec_map_code]
.L236_map_patch_final:
 call r230_vec_patch
.L230_vec_done:
 mov rax,r15
 lea rdx,[rip+outbuf]
 sub eax,edx
 mov [rip+r230_vec_tail],eax
 ret
.L230_vec_disable:
 mov dword ptr [rip+r230_vec_head],-1
 ret

/* Latch target is the scalar tail header, other entries start at the
 * regular Machine header for a fresh full-width prefix. CF of normal
 * record_fixup is immaterial to the caller. */
r230_vec_jump:
 mov eax,[r14+7]
 cmp r8d,[rip+r230_vec_latch]
 jne record_fixup
 cmp eax,[rip+r230_vec_head]
 jne record_fixup
 mov eax,[rip+r230_vec_tail]
 or eax,0x10000000
 call record_fixup
 /* The candidate is no longer needed after the scalar backedge is
  * resolved. Advance so the next disjoint header gets its own prefix. */
 call r231_vec_advance
 ret

/* ABI-private conversion of proven kind 4/5/6 to SSE2 byte-op code. */
r236_chain_opcode:
 mov edx,0xdb
 cmp eax,4
 je .L236_chain_opcode_ready
 mov edx,0xef
 cmp eax,5
 je .L236_chain_opcode_ready
 mov edx,0xeb
.L236_chain_opcode_ready:
 mov eax,edx
 ret

r230_vec_bytes:
 mov rdi,r15
 rep movsb
 mov r15,rdi
 ret
r230_vec_patch:
 mov rdx,r15
 sub rdx,rdi
 sub edx,4
 mov [rdi],edx
 ret

/* Templates are copied into the output ELF. Internal labels are relative
 * to each template. Conditional jumps out to the scalar tail are rel32
 * and patched once the length of the emitted prefix is known. */
.section .rodata
r230_vec_gate:
 mov edx,eax
 test ecx,ecx
 .byte 0x0f,0x88
r230_vec_neg: .long 0
 cmp edx,ecx
 .byte 0x0f,0x8e
r230_vec_short: .long 0
 sub edx,ecx
 cmp edx,32
 .byte 0x0f,0x82
r230_vec_few: .long 0
 add edx,ecx
r230_vec_gate_end:

r230_vec_gate64:
 mov rdx,rax
 test rcx,rcx
 .byte 0x0f,0x88
r230_vec_neg64: .long 0
 cmp rdx,rcx
 .byte 0x0f,0x8e
r230_vec_short64: .long 0
 sub rdx,rcx
 cmp rdx,32
 .byte 0x0f,0x82
r230_vec_few64: .long 0
 add rdx,rcx
r230_vec_gate64_end:

r230_vec_sum_code:
 sub rdx,rcx
 and rdx,-32
 add rcx,rdx
 lea rdi,[rax+rcx]
 sub rdi,rdx
 lea r8,[rax+rcx]
 pxor xmm0,xmm0
 pxor xmm1,xmm1
 pxor xmm2,xmm2
.L230_vec_sum_step:
 movdqu xmm3,[rdi]
 movdqu xmm4,[rdi+16]
 psadbw xmm3,xmm0
 psadbw xmm4,xmm0
 paddq xmm1,xmm3
 paddq xmm2,xmm4
 add rdi,32
 cmp rdi,r8
 jb .L230_vec_sum_step
 paddq xmm1,xmm2
 pshufd xmm2,xmm1,0x4e
 paddq xmm1,xmm2
 movd edx,xmm1
r230_vec_sum_end:

r230_vec_fill_code:
 sub rdx,rcx
 and rdx,-32
 add rcx,rdx
 lea rdi,[rax+rcx]
 sub rdi,rdx
 lea r8,[rax+rcx]
 movd xmm0,esi
 punpcklbw xmm0,xmm0
 punpcklwd xmm0,xmm0
 pshufd xmm0,xmm0,0
.L230_vec_fill_step:
 movdqu [rdi],xmm0
 movdqu [rdi+16],xmm0
 add rdi,32
 cmp rdi,r8
 jb .L230_vec_fill_step
r230_vec_fill_end:

r230_vec_copy_code:
 /* Version the entire range. Equal bases and a lower destination are
  * safe for a forward copy, even with overlap. A higher destination is
  * safe only when base distance covers the full span, including the tail. */
 sub rdx,rcx
 mov rdi,rax
 sub rdi,rsi
 jbe .L230_vec_copy_start
 cmp rdi,rdx
 .byte 0x0f,0x82
r230_vec_overlap: .long 0
.L230_vec_copy_start:
 and rdx,-32
 add rax,rcx
 add rsi,rcx
 add rcx,rdx
 lea r8,[rax+rdx]
.L230_vec_copy_step:
 movdqu xmm0,[rsi]
 movdqu xmm1,[rsi+16]
 movdqu [rax],xmm0
 movdqu [rax+16],xmm1
 add rsi,32
 add rax,32
 cmp rax,r8
 jb .L230_vec_copy_step
r230_vec_copy_end:

/* Runtime byte mask, broadcast to all sixteen SSE2 lanes. */
r236_vec_mask_code:
 movd xmm7,eax
 punpcklbw xmm7,xmm7
 punpcklwd xmm7,xmm7
 pshufd xmm7,xmm7,0
r236_vec_mask_end:

/* Source-order-preserving elementwise byte map. Mask op is patched in the
 * emitted ELF, never in the native compiler's read-only template. */
r236_vec_map_code:
 sub rdx,rcx
 mov rdi,rax
 sub rdi,rsi
 jbe .L236_vec_map_start
 cmp rdi,rdx
 .byte 0x0f,0x82
r236_vec_map_overlap: .long 0
.L236_vec_map_start:
 and rdx,-32
 add rax,rcx
 add rsi,rcx
 add rcx,rdx
 lea r8,[rax+rdx]
.L236_vec_map_step:
 movdqu xmm0,[rsi]
 movdqu xmm1,[rsi+16]
 .byte 0x66,0x0f
r236_vec_map_op0: .byte 0xef,0xc7 /* patched AND/XOR/OR xmm0,xmm7 */
 .byte 0x66,0x0f
r236_vec_map_op1: .byte 0xef,0xcf /* patched AND/XOR/OR xmm1,xmm7 */
 movdqu [rax],xmm0
 movdqu [rax+16],xmm1
 add rsi,32
 add rax,32
 cmp rax,r8
 jb .L236_vec_map_step
r236_vec_map_end:

r236_chain_mask2_code:
 movd xmm6,eax
 punpcklbw xmm6,xmm6
 punpcklwd xmm6,xmm6
 pshufd xmm6,xmm6,0
r236_chain_mask2_end:

r237_chain_mask3_code:
 movd xmm5,eax
 punpcklbw xmm5,xmm5
 punpcklwd xmm5,xmm5
 pshufd xmm5,xmm5,0
r237_chain_mask3_end:

/* Two independent lane-wise bitwise ALU stages over an array of bytes. */
r236_vec_chain_code:
 sub rdx,rcx
 mov rdi,rax
 sub rdi,rsi
 jbe .L236_vec_chain_start
 cmp rdi,rdx
 .byte 0x0f,0x82
r236_vec_chain_overlap: .long 0
.L236_vec_chain_start:
 and rdx,-32
 add rax,rcx
 add rsi,rcx
 add rcx,rdx
 lea r8,[rax+rdx]
.L236_vec_chain_step:
 movdqu xmm0,[rsi]
 movdqu xmm1,[rsi+16]
 .byte 0x66,0x0f
r236_chain_op0: .byte 0xef,0xc7 /* ALU1 xmm0,xmm7 */
 .byte 0x66,0x0f
r236_chain_op1: .byte 0xef,0xcf /* ALU1 xmm1,xmm7 */
 .byte 0x66,0x0f
r236_chain_op2: .byte 0xdb,0xc6 /* ALU2 xmm0,xmm6 */
 .byte 0x66,0x0f
r236_chain_op3: .byte 0xdb,0xce /* ALU2 xmm1,xmm6 */
 movdqu [rax],xmm0
 movdqu [rax+16],xmm1
 add rsi,32
 add rax,32
 cmp rax,r8
 jb .L236_vec_chain_step
r236_vec_chain_end:

/* Three distinct bitwise ALUs, each with a verified invariant i32 mask.
 * The same byte-wise overlap guard and scalar-tail semantics apply. */
r237_vec_chain3_code:
 sub rdx,rcx
 mov rdi,rax
 sub rdi,rsi
 jbe .L237_vec_chain3_start
 cmp rdi,rdx
 .byte 0x0f,0x82
r237_vec_chain3_overlap: .long 0
.L237_vec_chain3_start:
 and rdx,-32
 add rax,rcx
 add rsi,rcx
 add rcx,rdx
 lea r8,[rax+rdx]
.L237_vec_chain3_step:
 movdqu xmm0,[rsi]
 movdqu xmm1,[rsi+16]
 .byte 0x66,0x0f
r237_chain_op0: .byte 0xef,0xc7 /* ALU1 xmm0,xmm7 */
 .byte 0x66,0x0f
r237_chain_op1: .byte 0xef,0xcf /* ALU1 xmm1,xmm7 */
 .byte 0x66,0x0f
r237_chain_op2: .byte 0xdb,0xc6 /* ALU2 xmm0,xmm6 */
 .byte 0x66,0x0f
r237_chain_op3: .byte 0xdb,0xce /* ALU2 xmm1,xmm6 */
 .byte 0x66,0x0f
r237_chain_op4: .byte 0xeb,0xc5 /* ALU3 xmm0,xmm5 */
 .byte 0x66,0x0f
r237_chain_op5: .byte 0xeb,0xcd /* ALU3 xmm1,xmm5 */
 movdqu [rax],xmm0
 movdqu [rax+16],xmm1
 add rsi,32
 add rax,32
 cmp rax,r8
 jb .L237_vec_chain3_step
r237_vec_chain3_end:

/* Two separate byte-array sources: per-lane op is patched from the
 * verified Machine instruction. Both source/destination overlap distances
 * are independently checked across the FULL span, including scalar tail. */
r237_vec_dual_code:
 sub rdx,rcx
 mov rdi,rax
 sub rdi,rsi
 jbe .L237_dual_check_src2
 cmp rdi,rdx
 .byte 0x0f,0x82
r237_vec_dual_overlap1: .long 0
.L237_dual_check_src2:
 mov rdi,rax
 sub rdi,r11
 jbe .L237_dual_start
 cmp rdi,rdx
 .byte 0x0f,0x82
r237_vec_dual_overlap2: .long 0
.L237_dual_start:
 and rdx,-32
 add rax,rcx
 add rsi,rcx
 add r11,rcx
 add rcx,rdx
 lea r8,[rax+rdx]
.L237_dual_step:
 movdqu xmm0,[rsi]
 movdqu xmm1,[rsi+16]
 movdqu xmm2,[r11]
 movdqu xmm3,[r11+16]
 .byte 0x66,0x0f
r237_dual_op0: .byte 0xef,0xc2 /* xmm0 op xmm2 */
 .byte 0x66,0x0f
r237_dual_op1: .byte 0xef,0xcb /* xmm1 op xmm3 */
 movdqu [rax],xmm0
 movdqu [rax+16],xmm1
 add rsi,32
 add r11,32
 add rax,32
 cmp rax,r8
 jb .L237_dual_step
r237_vec_dual_end:

.section .bss
.p2align 3
r230_vec_head: .skip 4
r230_vec_tail: .skip 4
r230_vec_latch: .skip 4
r230_vec_idx: .skip 4
r230_vec_bound: .skip 4
r230_vec_buf: .skip 4
r230_vec_value: .skip 4
r230_vec_kind: .skip 4
r230_vec_wide: .skip 4
r230_vec_gate_ptr: .skip 8
r230_vec_copy_ptr: .skip 8
r230_vec_bad_extent: .skip 8
r230_vec_bad_value: .skip 8
/* Eleven live records cover a 3-node map. Preserve separate space for
 * all collected proof pointers; no writes into subsequent metadata. */
r230_vec_records: .skip 88

/* R233: exact 32-byte proof records (eight 32-bit fields).
 * 64 accepted loops fit in 2 KiB instead of 4 KiB; each native table lookup
 * and overlap test still uses constant-time shift/add addressing. */
.p2align 5
r231_vec_table: .skip 2048
r231_vec_count: .skip 4
r231_vec_at: .skip 4
r231_vec_active: .skip 4
/* Up to 64 independent elementwise masks, keyed by proof-table slot. */
r236_vec_masks: .skip 256
r236_vec_modes: .skip 256
r236_vec_immediates: .skip 256
r236_chain_masks: .skip 256
r236_chain_first_ops: .skip 256
r236_chain_second_ops: .skip 256
r237_chain_masks: .skip 256
r237_chain_third_ops: .skip 256
r237_dual_sources: .skip 256
r237_dual_ops: .skip 256
r237_dual_src2: .skip 4
r237_dual_op: .skip 4
r237_dual_load_id: .skip 4
r237_dual_idx: .skip 4
r237_dual_load_opcode: .skip 4
r237_dual_bad_extent2: .skip 8
r237_chain_mask3: .skip 4
r237_chain_third_op: .skip 4
r237_chain_third_result: .skip 4
r237_chain_mid_result: .skip 4
r237_chain_bad_mask3: .skip 8
r237_chain_shadow_store: .skip 12
r236_chain_mask2: .skip 4
r236_chain_first_op: .skip 4
r236_chain_second_op: .skip 4
r236_chain_first_result: .skip 4
r236_chain_second_result: .skip 4
r236_chain_bad_mask2: .skip 8
r236_chain_shadow_store: .skip 12
r236_vec_mask: .skip 4
r236_vec_literal_mode: .skip 4
r236_vec_literal_temp: .skip 4
r236_vec_immediate: .skip 4
r236_vec_bad_mask: .skip 8
r236_vec_scratch: .skip 12
.p2align 4
r235_small_bounds: .skip 65536
r235_index_ready: .skip 4
