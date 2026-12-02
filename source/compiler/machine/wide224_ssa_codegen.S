/* R224: conservative SSA-driven join-constant lowering.
 *
 * The R223 SSA graph is built from the already verified, original typed
 * Machine IR.  Only a proof that ALL reachable incoming PHI values are
 * identical scalar constants can change an instruction.  The conversion
 * happens BEFORE the normal Machine optimization/code generation pipeline,
 * so emitted native instructions consume SSA-derived facts.
 *
 * This is NOT a general out-of-SSA lowering: it transforms a rigorously
 * restricted class of scalar pure computations and BRZ uses, leaving ownership, calls, syscalls,
 * FP environment, trapped arithmetic, and all other effectful operations
 * in their original order.  No C/LLVM/runtime dependency is introduced.
 */
.section .text
/* edi: SSA node ID; esi: exact expected scalar tag; edx: recursion depth.
 * Carry set and rax=full normalized scalar value on proof; carry clear if
 * value cannot be established.  The fixed visit budget prevents exponential
 * work on malicious/cyclic PHI graphs; a missed fold is always safe.
 */
r224_eval_constant:
 push rbp
 push r12
 push r13
 push r14
 push r15
 mov r15d,esi
 cmp edx,18
 ja .L224_eval_unknown
 sub dword ptr [rip+r224_visit_budget],1
 jbe .L224_eval_unknown
 test edi,edi
 jz .L224_eval_unknown
 cmp edi,[rip+r223_node_count]
 ja .L224_eval_unknown
 imul r10,rdi,24
 mov r12,[rip+r223_nodes_ptr]
 add r12,r10
 cmp byte ptr [r12+2],r15b
 jne .L224_eval_unknown
 cmp byte ptr [r12],2
 je .L224_eval_instruction
 cmp byte ptr [r12],3
 je .L224_eval_phi
 jmp .L224_eval_unknown
.L224_eval_instruction:
 cmp byte ptr [r12+1],1    /* canonical constant */
 je .L224_eval_literal
 /* Only nontrapping, pure scalar operations are eligible for symbolic
  * evaluation. No division, shifts, memory loads, calls or FP operations. */
 movzx eax,byte ptr [r12+1]
 cmp eax,2
 jb .L224_eval_test_move
 cmp eax,4
 jbe .L224_eval_binary
 cmp eax,9
 je .L224_eval_binary
 cmp eax,12
 je .L224_eval_binary
 cmp eax,14
 je .L224_eval_binary
 cmp eax,15
 je .L224_eval_binary
 cmp eax,16
 je .L224_eval_binary
 cmp eax,19
 jb .L224_eval_test_move
 cmp eax,21
 jbe .L224_eval_binary
.L224_eval_test_move:
 cmp byte ptr [r12+1],11   /* copy preserving full type */
 jne .L224_eval_unknown
 cmp dword ptr [r12+16],1
 jne .L224_eval_unknown
 mov eax,[r12+12]
 test eax,eax
 jz .L224_eval_unknown
 imul r10,rax,12
 mov r13,[rip+r223_edges_ptr]
 add r13,r10
 cmp dword ptr [r13+4],0   /* first operand */
 jne .L224_eval_unknown
 mov edi,[r13]
 mov esi,r15d
 inc edx
 call r224_eval_constant
 jmp .L224_eval_done
/* Exact arithmetic on known, normalized integer SSA values.  The
 * operation classifier excludes all traps and effects; the verifier
 * has already checked operand tags, and we independently check them. */
.L224_eval_binary:
 cmp dword ptr [r12+16],2
 jne .L224_eval_unknown
 mov r14d,[r12+12]
 test r14d,r14d
 jz .L224_eval_unknown
 imul r10,r14,12
 mov r11,[rip+r223_edges_ptr]
 add r11,r10
 cmp dword ptr [r11+4],0
 jne .L224_eval_unknown
 mov r14d,[r11+8]
 test r14d,r14d
 jz .L224_eval_unknown
 mov edi,[r11]
 cmp edi,[rip+r223_node_count]
 ja .L224_eval_unknown
 test edi,edi
 jz .L224_eval_unknown
 imul r10,rdi,24
 mov r11,[rip+r223_nodes_ptr]
 add r11,r10
 movzx r13d,byte ptr [r11+2]  /* left operand scalar type */
 cmp r13d,1
 jb .L224_eval_unknown
 cmp r13d,4
 ja .L224_eval_unknown
 mov esi,r13d
 push rdx
 inc edx
 call r224_eval_constant
 pop rdx
 jnc .L224_eval_unknown
 mov rbp,rax
 imul r10,r14,12
 mov r11,[rip+r223_edges_ptr]
 add r11,r10
 cmp dword ptr [r11+4],1
 jne .L224_eval_unknown
 cmp dword ptr [r11+8],0
 jne .L224_eval_unknown
 mov edi,[r11]
 cmp edi,[rip+r223_node_count]
 ja .L224_eval_unknown
 test edi,edi
 jz .L224_eval_unknown
 imul r10,rdi,24
 mov r11,[rip+r223_nodes_ptr]
 add r11,r10
 movzx esi,byte ptr [r11+2]
 cmp esi,r13d
 jne .L224_eval_unknown
 push rdx
 inc edx
 call r224_eval_constant
 pop rdx
 jnc .L224_eval_unknown
 movzx ecx,byte ptr [r12+1]
 cmp ecx,9
 je .L224_bin_eq64
 cmp ecx,12
 je .L224_bin_lt32
 cmp ecx,14
 je .L224_bin_eq32
 /* Arithmetic and bitwise values preserve the exact scalar type. */
 cmp r15d,r13d
 jne .L224_eval_unknown
 cmp ecx,2
 je .L224_bin_add
 cmp ecx,3
 je .L224_bin_sub
 cmp ecx,4
 je .L224_bin_mul
 cmp r15d,1
 je .L224_bin_narrow
 cmp r15d,4
 jne .L224_eval_unknown
.L224_bin_narrow:
 cmp ecx,15
 je .L224_bin_add
 cmp ecx,16
 je .L224_bin_sub
 cmp ecx,19
 je .L224_bin_and
 cmp ecx,20
 je .L224_bin_xor
 cmp ecx,21
 je .L224_bin_or
 jmp .L224_eval_unknown
.L224_bin_add:
 add rax,rbp
 jmp .L224_bin_normalize
.L224_bin_sub:
 mov rcx,rbp
 sub rcx,rax
 mov rax,rcx
 jmp .L224_bin_normalize
.L224_bin_mul:
 imul rax,rbp
 jmp .L224_bin_normalize
.L224_bin_and:
 and eax,ebp
 jmp .L224_bin_known
.L224_bin_xor:
 xor eax,ebp
 jmp .L224_bin_known
.L224_bin_or:
 or eax,ebp
 jmp .L224_bin_known
.L224_bin_normalize:
 cmp r15d,1
 je .L224_bin_force32
 cmp r15d,4
 jne .L224_bin_known
.L224_bin_force32:
 mov eax,eax
 jmp .L224_bin_known
.L224_bin_eq64:
 /* Equality has a boolean result but operands are independently typed. */
 cmp r15d,10
 je .L224_eq64_type_ok
 cmp r15d,1
 jne .L224_eval_unknown
.L224_eq64_type_ok:
 cmp rax,rbp
 sete al
 movzx eax,al
 jmp .L224_bin_known
.L224_bin_eq32:
 cmp r15d,10
 je .L224_eq32_type_ok
 cmp r15d,1
 jne .L224_eval_unknown
.L224_eq32_type_ok:
 cmp eax,ebp
 sete al
 movzx eax,al
 jmp .L224_bin_known
.L224_bin_lt32:
 cmp r15d,10
 je .L224_lt32_type_ok
 cmp r15d,1
 jne .L224_eval_unknown
.L224_lt32_type_ok:
 cmp r13d,1
 jne .L224_eval_unknown
 cmp ebp,eax
 setl al
 movzx eax,al
.L224_bin_known:
 jmp .L224_eval_known

.L224_eval_literal:
 /* The u32/i32/i64/u64/bool scalar CONST1 uses a 32-bit immediate.  Never
  * reinterpret opcode 25 (upper 32-bit placement) or an f64 bit carrier. */
 mov eax,[r12+8]
 cmp eax,[rip+nr]
 jae .L224_eval_unknown
 push r12
 lea r12,[rip+inbuf]
 call rec_address
 pop r12
 cmp byte ptr [rax],1
 jne .L224_eval_unknown
 movsxd rax,dword ptr [rax+7]
 cmp r15d,1
 je .L224_literal_32
 cmp r15d,4
 jne .L224_eval_known
.L224_literal_32:
 mov eax,eax
 jmp .L224_eval_known
.L224_eval_phi:
 mov dword ptr [rip+r224_seen_phi],1
 /* Multi-pred, fully sealed PHI with independently proven equal literals.
  * Exact type agreement is enforced recursively on EVERY incoming edge. */
 cmp dword ptr [r12+16],2
 jb .L224_eval_unknown
 mov r14d,[r12+12]
 xor r13d,r13d
.L224_phi_loop:
 test r14d,r14d
 jz .L224_eval_known_phi
 cmp r14d,[rip+r223_edge_count]
 ja .L224_eval_unknown
 imul r10,r14,12
 mov r12,[rip+r223_edges_ptr]
 add r12,r10
 mov edi,[r12]
 mov esi,r15d
 push rdx
 inc edx
 call r224_eval_constant
 pop rdx
 jnc .L224_eval_unknown
 test r13d,r13d
 jnz .L224_phi_compare
 mov rbp,rax
 mov r13d,1
 jmp .L224_phi_advance
.L224_phi_compare:
 cmp rax,rbp
 jne .L224_eval_unknown
.L224_phi_advance:
 mov r14d,[r12+8]
 jmp .L224_phi_loop
.L224_eval_known_phi:
 test r13d,r13d
 jz .L224_eval_unknown
 mov rax,rbp
.L224_eval_known:
 stc
 jmp .L224_eval_done
.L224_eval_unknown:
 clc
.L224_eval_done:
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 ret

/* rbx = current function. All SSA inputs are from one verified CFG epoch.
 * Only uses whose FIRST input is an explicit PHI are candidates; ordinary
 * straight-line operations remain completely unchanged. */
r224_apply_fn:
 cmp dword ptr [rip+r224_fn_has_phi],0
 je .L224_no_phi_return
 push rbp
 push r13
 push r14
 push r15
 mov eax,ebx
 shl eax,4
 lea r14,[rip+r223_dirs]
 add r14,rax
 mov r13d,[r14+8]
 mov eax,[r14+12]
 add eax,r13d
 mov ebp,eax
.L224_node_loop:
 cmp r13d,ebp
 jae .L224_apply_done
 imul r10,r13,24
 mov r14,[rip+r223_nodes_ptr]
 add r14,r10
 cmp byte ptr [r14],2
 jne .L224_next_node
 movzx r15d,byte ptr [r14+1]
 cmp r15d,8
 je .L224_candidate_branch
 cmp r15d,11
 je .L224_candidate_value
 cmp r15d,2
 jb .L224_next_node
 cmp r15d,4
 jbe .L224_candidate_value
 cmp r15d,9
 je .L224_candidate_value
 cmp r15d,12
 je .L224_candidate_value
 cmp r15d,14
 je .L224_candidate_value
 cmp r15d,15
 je .L224_candidate_value
 cmp r15d,16
 je .L224_candidate_value
 cmp r15d,19
 jb .L224_next_node
 cmp r15d,21
 ja .L224_next_node
.L224_candidate_value:
 movzx esi,byte ptr [r14+2]
 cmp esi,1
 jb .L224_next_node
 cmp esi,4
 jbe .L224_try_value
 cmp esi,10
 jne .L224_next_node
 cmp r15d,9
 je .L224_try_value
 cmp r15d,12
 je .L224_try_value
 cmp r15d,14
 jne .L224_next_node
.L224_try_value:
 mov edi,r13d             /* evaluate this entire SSA instruction */
 jmp .L224_eval_candidate
.L224_candidate_branch:
 /* A mode-7 branch first carries an effect dependency, then its scalar
  * condition. Never interpret the effect edge as a data operand. */
 cmp dword ptr [rip+r225_effect_mode],0
 je .L225_branch_legacy
 cmp dword ptr [r14+16],2
 jne .L224_next_node
 mov eax,[r14+12]
 test eax,eax
 jz .L224_next_node
 imul r10,rax,12
 mov r11,[rip+r223_edges_ptr]
 add r11,r10
 cmp dword ptr [r11+4],0xfffffffe
 jne .L224_next_node
 mov eax,[r11+8]
 jmp .L225_branch_operand
.L225_branch_legacy:
 cmp dword ptr [r14+16],1
 jne .L224_next_node
 mov eax,[r14+12]
.L225_branch_operand:
 test eax,eax
 jz .L224_next_node
 imul r10,rax,12
 mov r11,[rip+r223_edges_ptr]
 add r11,r10
 cmp dword ptr [r11+4],0
 jne .L224_next_node
 mov edi,[r11]
 test edi,edi
 jz .L224_next_node
 cmp edi,[rip+r223_node_count]
 ja .L224_next_node
 imul r10,rdi,24
 mov r11,[rip+r223_nodes_ptr]
 add r11,r10
 movzx esi,byte ptr [r11+2]
 cmp esi,1
 jb .L224_next_node
 cmp esi,4
 jbe .L224_eval_candidate
 cmp esi,10
 jne .L224_next_node
.L224_eval_candidate:
 mov dword ptr [rip+r224_seen_phi],0
 mov dword ptr [rip+r224_visit_budget],256
 xor edx,edx
 call r224_eval_constant
 jnc .L224_next_node
 cmp dword ptr [rip+r224_seen_phi],0
 je .L224_next_node
 /* Only a sign-extended 32-bit immediate is representable in CONST1
  * for 64-bit scalar destinations. Never narrow arbitrary SSA constants. */
 mov r15,rax
 cmp byte ptr [r14+1],8
 je .L224_no_const_range
 movzx ecx,byte ptr [r14+2]
 cmp ecx,2
 je .L224_check_64range
 cmp ecx,3
 jne .L224_no_const_range
.L224_check_64range:
 movsxd rdx,r15d
 cmp rdx,r15
 jne .L224_next_node
.L224_no_const_range:
 mov eax,[r14+8]
 cmp eax,[rip+nr]
 jae fail_bad
 call rec_address
 /* Re-check original opcode (the SSA proof never trusts guessed record
  * layouts). Only write fields that the original validator permits. */
 movzx ecx,byte ptr [rax]
 cmp ecx,8
 je .L224_rewrite_branch
 movzx edx,byte ptr [r14+1]
 cmp ecx,edx
 jne fail_bad
 /* The evaluator whitelist above forbids effects, traps, and FP values. */
.L224_rewrite_copy:
 mov byte ptr [rax],1
 mov dword ptr [rax+3],0
 mov [rax+7],r15d
 inc dword ptr [rip+r224_copy_count]
 jmp .L224_next_node
.L224_rewrite_branch:
 /* BRZ x,t becomes JUMP t for x==0, else JUMP fallthrough.
  * The next record must stay inside the containing function. */
 test r15,r15
 jz .L224_branch_taken
 mov ecx,[r14+8]
 inc ecx
 lea r10,[rip+end_rec]
 cmp ecx,[r10+rbx*4]
 jae .L224_next_node
 mov [rax+7],ecx
.L224_branch_taken:
 mov byte ptr [rax],7
 inc dword ptr [rip+r224_branch_count]
.L224_next_node:
 inc r13d
 jmp .L224_node_loop
.L224_apply_done:
 pop r15
 pop r14
 pop r13
 pop rbp
.L224_no_phi_return:
 ret

.section .bss
.p2align 4
r224_visit_budget: .skip 4
r224_copy_count: .skip 4
r224_branch_count: .skip 4
r224_seen_phi: .skip 4
r224_fn_has_phi: .skip 4
r228_entry_pending: .skip 4

/* The SSA optimizer must prove that each PHI source really corresponds to
 * an incoming edge in the verified CFG.  O(P+E) per PHI with generation
 * stamped predecessor IDs; duplicate, missing or fabricated edges fail
 * closed. This check is native, not delegated to a development oracle.
 * The predecessor stamp array reuses R223 linear-map storage AFTER SSA
 * graph construction, adding no 64 KiB BSS reservation. Epochs live in
 * the high-bit range, disjoint from the <=131072 linear-map node IDs. */
.section .text
r224_verify_fn:
 mov dword ptr [rip+r224_fn_has_phi],0
 cmp dword ptr [rip+r224_pred_epoch],0
 jne .L224_epoch_seeded
 mov dword ptr [rip+r224_pred_epoch],0x80000000
.L224_epoch_seeded:
 push rbp
 push r13
 push r14
 push r15
 mov eax,ebx
 shl eax,4
 lea r14,[rip+r223_dirs]
 add r14,rax
 mov r13d,[r14+8]
 mov ebp,[r14+12]
 add ebp,r13d
.L224_v_node:
 cmp r13d,ebp
 jae .L224_v_done
 imul r10,r13,24
 mov r14,[rip+r223_nodes_ptr]
 add r14,r10
 cmp byte ptr [r14],3
 je .L228_check_phi
 cmp byte ptr [r14],6
 jne .L224_v_next
.L228_check_phi:
 mov dword ptr [rip+r224_fn_has_phi],1
 mov eax,[r14+8]
 sub eax,[rip+r223_fn_first]
 jc fail_bad
 cmp eax,[rip+r223_fn_len]
 jae fail_bad
 mov r15d,eax              /* local join record */
 mov dword ptr [rip+r228_entry_pending],0
 test eax,eax
 jnz .L228_regular_phi
 cmp dword ptr [rip+r222_mode],10
 jb .L228_regular_phi
 mov dword ptr [rip+r228_entry_pending],1
.L228_regular_phi:
 inc dword ptr [rip+r224_pred_epoch]
 mov eax,[rip+r228_entry_pending]
 mov [rip+r224_pred_count],eax
 lea r10,[rip+v179_pred_head]
 movzx r15d,word ptr [r10+r15*2]
.L224_v_collect:
 cmp r15d,65535
 je .L224_v_edges
 lea r10,[rip+v179_pred_from]
 movzx eax,word ptr [r10+r15*2]
 cmp eax,[rip+r223_fn_len]
 jae fail_bad
 lea r10,[rip+r223_linear_map]
 mov edx,[rip+r224_pred_epoch]
 cmp [r10+rax*4],edx
 je fail_bad                 /* duplicate verified CFG predecessor */
 mov [r10+rax*4],edx
 inc dword ptr [rip+r224_pred_count]
 lea r10,[rip+v179_pred_next]
 movzx r15d,word ptr [r10+r15*2]
 jmp .L224_v_collect
.L224_v_edges:
 mov eax,[rip+r224_pred_count]
 cmp [r14+16],eax
 jne fail_bad               /* missing or excess PHI inputs */
 mov r15d,[r14+12]
.ifdef R224_NEGATIVE_PHI_TEST
 /* Deliberately forge an impossible CFG predecessor; only for the
  * independent fail-closed regression, never assembled in production. */
 imul r10,r15,12
 mov r11,[rip+r223_edges_ptr]
 mov dword ptr [r11+r10+4],0xffffffff
.endif
 mov dword ptr [rip+r224_seen_edges],0
.L224_v_edge:
 test r15d,r15d
 jz .L224_v_end_phi
 cmp r15d,[rip+r223_edge_count]
 ja fail_bad
 inc dword ptr [rip+r224_seen_edges]
 mov eax,[rip+r224_seen_edges]
 cmp eax,[r14+16]
 ja fail_bad
 imul r10,r15,12
 mov r11,[rip+r223_edges_ptr]
 add r11,r10
 mov eax,[r11+4]           /* global predecessor instruction */
 cmp eax,-1
 jne .L228_regular_pred
 cmp dword ptr [rip+r228_entry_pending],1
 jne fail_bad
 mov dword ptr [rip+r228_entry_pending],0
 jmp .L228_phi_value
.L228_regular_pred:
 sub eax,[rip+r223_fn_first]
 jc fail_bad
 cmp eax,[rip+r223_fn_len]
 jae fail_bad
 lea r10,[rip+r223_linear_map]
 mov edx,[rip+r224_pred_epoch]
 cmp [r10+rax*4],edx
 jne fail_bad               /* invented or repeated predecessor */
 mov dword ptr [r10+rax*4],0 /* consume this expected incoming edge */
.L228_phi_value:
 mov eax,[r11]             /* referenced SSA value */
 test eax,eax
 jz fail_bad
 cmp eax,[rip+r223_node_count]
 ja fail_bad
 imul r10,rax,24
 mov rax,[rip+r223_nodes_ptr]
 add rax,r10
 movzx ecx,word ptr [rax+6]
 cmp ecx,ebx
 jne fail_bad               /* no cross-function SSA references */
 /* R225: effect PHIs use a synthetic zero-tag token. Their incoming
  * instruction may also define a typed scalar value, but its sequencing
  * token is independent of that scalar type. Validate the token instead. */
 cmp byte ptr [r14],6
 je .L225_phi_input_done      /* memory provenance audited independently */
 cmp word ptr [r14+4],65535
 jne .L225_regular_phi_input
 cmp dword ptr [rip+r225_effect_mode],0
 je fail_bad
 cmp byte ptr [r14+2],0
 jne fail_bad
 cmp byte ptr [rax],4
 je .L225_check_effect_root
 cmp byte ptr [rax],3
 je .L225_check_effect_phi
 cmp byte ptr [rax],2
 jne fail_bad
 movzx eax,byte ptr [rax+1]
 call r225_is_effectful
 test eax,eax
 jz fail_bad
 jmp .L225_phi_input_done
.L225_check_effect_phi:
 cmp word ptr [rax+4],65535
 jne fail_bad
 cmp byte ptr [rax+2],0
 jne fail_bad
 jmp .L225_phi_input_done
.L225_check_effect_root:
 cmp word ptr [rax+4],65535
 jne fail_bad
 jmp .L225_phi_input_done
.L225_regular_phi_input:
 movzx edx,byte ptr [rax+2]
 cmp dl,byte ptr [r14+2]
 jne fail_bad               /* ordinary PHI inputs agree in scalar type */
.L225_phi_input_done:
 mov r15d,[r11+8]
 jmp .L224_v_edge
.L224_v_end_phi:
 cmp dword ptr [rip+r228_entry_pending],0
 jne fail_bad
 mov eax,[rip+r224_seen_edges]
 cmp eax,[r14+16]
 jne fail_bad
 /* Exactly [node.edge_count] incoming edges were consumed by the
  * count equality and uniqueness proof above. */
.L224_v_next:
 inc r13d
 jmp .L224_v_node
.L224_v_done:
 pop r15
 pop r14
 pop r13
 pop rbp
 ret

.section .bss
.p2align 4
r224_pred_epoch: .skip 4
r224_pred_count: .skip 4
r224_seen_edges: .skip 4
