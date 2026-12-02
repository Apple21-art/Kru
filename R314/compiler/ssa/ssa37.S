/* R58 native 64-bit scalar extension: see R58_ENGINEERING_REPORT.md.
 * The preserved historical implementation commentary below predates R58. */
/* R37: hand-authored native x86-64 HIR -> pruned SSA -> mutable Machine IR.
 * Development assembler ledger; released R0/R2 images need no host toolchain.
 * All storage/recursion bounds are explicit. Linux x86-64 syscall-only. */
.intel_syntax noprefix
.global _start
.section .text
_start:
 /* Growth is currently opt-in for native stage experimentation. R83 already
  * selects one LEA for *3; expanding it into two ADDs regresses most scalar
  * workloads. Keep production code generation on the established fast path. */
 mov dword ptr [rip+rw_enabled],0
 mov dword ptr [rip+rw_prune_enabled],0
 mov dword ptr [rip+rw_effects_enabled],0
 mov dword ptr [rip+sd_enabled],0
 mov dword ptr [rip+sg_enabled],0
 mov dword ptr [rip+sc_enabled],0
 mov dword ptr [rip+st_enabled],0
 mov dword ptr [rip+st_check_enabled],0
 cmp qword ptr [rsp],2
 jne .Lrw_args_done
 mov rdi,qword ptr [rsp+16]
 test rdi,rdi
 jz .Lrw_args_done
 lea rsi,[rip+rw_flag]
 mov ecx,OFFSET rw_flag_len
 repe cmpsb
 jne .Lrw_check_prune
 mov dword ptr [rip+rw_enabled],1
 jmp .Lrw_args_done
.Lrw_check_prune:
 mov rdi,qword ptr [rsp+16]
 lea rsi,[rip+rw_prune_flag]
 mov ecx,OFFSET rw_prune_flag_len
 repe cmpsb
 jne .Lrw_check_mutate
 mov dword ptr [rip+rw_prune_enabled],1
 jmp .Lrw_args_done
.Lrw_check_mutate:
 mov rdi,qword ptr [rsp+16]
 lea rsi,[rip+rw_mutate_flag]
 mov ecx,OFFSET rw_mutate_flag_len
 repe cmpsb
 jne .Lrw_check_effects
 mov dword ptr [rip+rw_prune_enabled],1
 mov dword ptr [rip+rw_enabled],1
 jmp .Lrw_args_done
.Lrw_check_effects:
 mov rdi,qword ptr [rsp+16]
 lea rsi,[rip+rw_effects_flag]
 mov ecx,OFFSET rw_effects_flag_len
 repe cmpsb
 jne .Lrw_check_demand
 mov dword ptr [rip+rw_prune_enabled],1
 mov dword ptr [rip+rw_effects_enabled],1
 jmp .Lrw_args_done
.Lrw_check_demand:
 mov rdi,qword ptr [rsp+16]
 lea rsi,[rip+sd_flag]
 mov ecx,OFFSET sd_flag_len
 repe cmpsb
 jne .Lrw_check_graph
 mov dword ptr [rip+sd_enabled],1
 jmp .Lrw_args_done
.Lrw_check_graph:
 mov rdi,qword ptr [rsp+16]
 lea rsi,[rip+sg_flag]
 mov ecx,OFFSET sg_flag_len
 repe cmpsb
 jne .Lrw_check_cse
 mov dword ptr [rip+sg_enabled],1
 jmp .Lrw_args_done
.Lrw_check_cse:
 mov rdi,qword ptr [rsp+16]
 lea rsi,[rip+sc_flag]
 mov ecx,OFFSET sc_flag_len
 repe cmpsb
 jne .Lrw_check_txgraph
 mov dword ptr [rip+sc_enabled],1
 jmp .Lrw_args_done
.Lrw_check_txgraph:
 mov rdi,qword ptr [rsp+16]
 lea rsi,[rip+st_flag]
 mov ecx,OFFSET st_flag_len
 repe cmpsb
 jne .Lrw_check_handle
 mov dword ptr [rip+st_enabled],1
 jmp .Lrw_args_done
.Lrw_check_handle:
 mov rdi,qword ptr [rsp+16]
 lea rsi,[rip+st_check_flag]
 mov ecx,OFFSET st_check_flag_len
 repe cmpsb
 jne .Lrw_args_done
 mov dword ptr [rip+st_check_enabled],1
.Lrw_args_done:
 .ifndef KRU_FUSED_ONEPASS
 cmp qword ptr [rsp],2
 jne .Lfn150_arg_done
 mov rdi,qword ptr [rsp+16]
 lea rsi,[rip+fn150_flag]
 mov ecx,14
 repe cmpsb
 jne .Lfn150_arg_done
 mov dword ptr [rip+fn150_emit],1
.Lfn150_arg_done:
 .endif
 lea r12,[rip+input]
 xor r13d,r13d
read_more:
 xor eax,eax
 xor edi,edi
 lea rsi,[r12+r13]
 .ifdef KRU_FUSED_ONEPASS
 mov edx,1048577
 .else
 mov edx,1056769
 .endif
 sub edx,r13d
 syscall
 test eax,eax
 js fail
 jz read_done
 add r13d,eax
 .ifdef KRU_FUSED_ONEPASS
 cmp r13d,1048576
 .else
 cmp r13d,1056768
 .endif
 ja fail
 jmp read_more
read_done:
 cmp r13d,8
 jb .Lfn161_not_unit
 movabs rax,0x313631524948524b /* KRHIR161 */
 cmp qword ptr [r12],rax
 je fn161_hir_input
 .ifndef KRU_FUSED_ONEPASS
 movabs rax,0x313631304e46524b /* KRFN0161 */
 cmp qword ptr [r12],rax
 je fn161_receipt_input
 .endif
.Lfn161_not_unit:
 .ifndef KRU_FUSED_ONEPASS
 cmp r13d,8
 jb .Lfn150_not_local
 movabs rax,0x303531304e46524b
 cmp qword ptr [r12],rax
 jne .Lfn150_not_local
 call fn150_decode
 lea r12,[rip+input]
 mov r13d,dword ptr [rip+fn150_size]
.Lfn150_not_local:
 .endif
 mov dword ptr [rip+input_size],r13d
 cmp dword ptr [rip+st_check_enabled],1
 jne .Lst_not_checker
 call st_check_handle
 lea rsi,[rip+st_check_result]
 mov edx,1
 jmp write_all
.Lst_not_checker:
 cmp r13d,16
 jb fail
 mov rax,0x373330524948524b /* KRHIR037 */
 cmp qword ptr [r12],rax
 je mode_hir
 mov rax,0x393530524948524b /* KRHIR059 */
 cmp qword ptr [r12],rax
 je mode_hir
 mov rax,0x323630524948524b /* KRHIR062: explicit source pair returns */
 cmp qword ptr [r12],rax
 je mode_hir
 mov rax,0x383530415353524b /* KRSSA058 */
 cmp qword ptr [r12],rax
 je .Lold_ssa
 mov rax,0x393530415353524b /* KRSSA059 */
 cmp qword ptr [r12],rax
 je .Lold_ssa
 mov rax,0x323630415353524b /* KRSSA062 */
 cmp qword ptr [r12],rax
 jne fail
.Lold_ssa:
 /* R110: verified SSA-demand is on by default ONLY for canonical typed
  * KRSSA059 replay. Legacy KRSSA058 stays byte-for-byte compatible.
  * The HIR->SSA stage does not discard any definitions. The canonical
  * input is checked before demand-driven machine lowering. */
 movabs rax,0x393530415353524b
 cmp qword ptr [r12],rax
 jne .Lssa_legacy_compat
 mov dword ptr [rip+sd_enabled],1
 mov dword ptr [rip+sc_enabled],1  /* R110 verified dominance-safe CSE */
.Lssa_legacy_compat:
 cmp r13d,48
 jb fail
 mov dword ptr [rip+mode],1
 mov eax,dword ptr [r12+8]
 cmp eax,24
 jb fail
 cmp eax,32768
 ja fail
 mov dword ptr [rip+hir_size],eax
 add eax,32
 cmp eax,r13d
 ja fail
 add r12,32
 jmp copy_hir
mode_hir:
 mov dword ptr [rip+hir_size],r13d
copy_hir:
 cmp dword ptr [rip+hir_size],32768
 ja fail
 lea rdi,[rip+hir]
 mov rsi,r12
 mov ecx,dword ptr [rip+hir_size]
 rep movsb
 call validate
 call validate_typed
 /* R133 binary64 bit operations must not enter integer algebra/CSE passes.
    They still receive complete CFG, SSA, and machine validation. */
 cmp dword ptr [rip+float_bits_mode],1
 je .Lssa_no_rewrite
 /* Pair return experiments use the checked SSA path without the
    scalar-only rewrite/inliner pass family. This is fail-closed, not an
    optimization of a value with a hidden second definition. */
 cmp dword ptr [rip+pair_mode],1
 je .Lssa_no_rewrite
 /* SSA input is already canonical lowered HIR: verify, never re-optimize
  * embedded HIR on the SSA -> Machine IR validation pass. Otherwise an
  * interprocedural inlining chain can transform once more and invalidate
  * the original canonical SSA against its own HIR. */
 cmp dword ptr [rip+mode],0
 jne .Lssa_no_rewrite
 call inline_leaf
 call inline_copy_chains
 call inline_cfg
 mov dword ptr [rip+lh_extended],0
 call hoist_loop_invariants              /* preserve R70 counted-loop witness */
 call fold_counted_accumulation
 mov dword ptr [rip+lh_extended],1
 call hoist_loop_invariants              /* R71 repeated arithmetic/copy LICM */
 call fold_multi_accumulation             /* R72 multi-term counted-loop reduction */
 call fold_affine_polynomial               /* R78 composable affine bricks */
 call fold_affine_short                    /* R78 two-term recurrence bricks */
 call fold_affine_index_sum               /* R77 exact scalar-evolution index sum */
 call rw_prune_unused_constants           /* R85 opt-in reclamation of dead constants */
 call rewrite_arena_three                 /* R84 checked insert-node arena, then SSA rebuild */
 call rw_prune_unused_constants           /* R85 reclaim newly unreferenced factors */
 call propagate_cfg_bricks                /* R82 converged CFG-wide must-facts */
 call simplify_modular_bricks              /* R79 verified composable modular algebra */
 call r174_fold_local                     /* R174 constant expression + branch folds */
 call eliminate_local_recomputation       /* R76 bounded typed local arithmetic CSE */
 call validate
 call validate_typed
.Lssa_no_rewrite:
 call cfg
 call construct
 call simplify
 call dominators
 call verify
 call verify_typed_phis
 cmp dword ptr [rip+sd_enabled],1
 jne .Lsd_no_analyze
 cmp dword ptr [rip+mode],1
 jne .Lsd_no_analyze
 call sd_analyze
.Lsd_no_analyze:
 /* R119 fused compiler: the verified in-memory SSA is lowered directly,
  * with no serialized SSA intermediate and no second verifier execution.
  * Independent standalone replay remains the oracle for byte equivalence. */
.ifdef KRU_FUSED_ONEPASS
 cmp dword ptr [rip+mode],0
 jne .Lonepass_not_hir
 cmp dword ptr [rip+typed_mode],1
 jne .Lonepass_not_hir
 cmp dword ptr [rip+pair_mode],1
 je .Lonepass_pair_mode
 cmp dword ptr [rip+float_bits_mode],1
 je .Lonepass_pair_mode
 mov dword ptr [rip+sd_enabled],1
 mov dword ptr [rip+sc_enabled],1
 /* R119: release optimizer-only CFG fact grids before machine lowering.
  * The entire pair is page-aligned, never touched again after HIR rewrite. */
 mov eax,28                         /* madvise */
 lea rdi,[rip+gb_in]
 mov esi,262144                     /* two 128-KiB grids */
 mov edx,4                          /* MADV_DONTNEED */
 syscall /* real kernel madvise, not stage I/O emulation */
 test eax,eax
 js fail
 call sc_rewrite
 call sd_analyze
 call lower
 lea rsi,[rip+mach]
 mov edx,dword ptr [rip+mach_size]
 jmp write_all
.Lonepass_pair_mode:
 /* Verified pair HIR is not scalar-CSE-rewritten. */
 call lower
 lea rsi,[rip+mach]
 mov edx,dword ptr [rip+mach_size]
 jmp write_all
.Lonepass_not_hir:
.endif
 call serialize
 cmp dword ptr [rip+mode],0
 je write_ssa
 mov eax,dword ptr [rip+ssa_size]
 cmp eax,dword ptr [rip+input_size]
 jne fail_ssa_replay
 mov ecx,eax
 lea rsi,[rip+input]
 lea rdi,[rip+ssa]
 repe cmpsb
 jne fail_ssa_replay
 .ifndef KRU_FUSED_ONEPASS
 cmp dword ptr [rip+fn150_emit],0
 jne fn150_write
 .endif
 cmp dword ptr [rip+sg_enabled],1
 jne .Lsg_normal_machine
 movabs rax,0x393530415353524b /* only canonical KRSSA059 */
 cmp qword ptr [rip+input],rax
 jne fail
 call sg_build
 lea rsi,[rip+input]
 mov edx,dword ptr [rip+sg_outsize]
 jmp write_all
.Lsg_normal_machine:
 cmp dword ptr [rip+st_enabled],1
 jne .Lst_normal_machine
 movabs rax,0x393530415353524b /* canonical KRSSA059 only */
 cmp qword ptr [rip+input],rax
 jne fail
 call sc_rewrite           /* R91 exact, dominance-checked staged commit */
 call sg_build             /* R92 rewritten resolved use-edges and journal */
 lea rsi,[rip+input]
 mov edx,dword ptr [rip+sg_outsize]
 jmp write_all
.Lst_normal_machine:
 cmp dword ptr [rip+sc_enabled],1
 jne .Lsc_normal_machine
 movabs rax,0x393530415353524b /* R91 accepts canonical typed SSA only */
 cmp qword ptr [rip+input],rax
 jne fail
 call sc_rewrite
 mov dword ptr [rip+sd_enabled],1
 call sd_analyze
.Lsc_normal_machine:
 call lower
 lea rsi,[rip+mach]
 mov edx,dword ptr [rip+mach_size]
 jmp write_all
write_ssa:
 .ifndef KRU_FUSED_ONEPASS
 cmp dword ptr [rip+fn150_emit],0
 jne fn150_write
 .endif
 lea rsi,[rip+ssa]
 mov edx,dword ptr [rip+ssa_size]
write_all:
 test edx,edx
 jz success
 mov eax,1
 mov edi,1
 syscall
 test eax,eax
 jle fail
 add rsi,rax
 sub edx,eax
 jmp write_all
success:
 mov eax,60
 xor edi,edi
 syscall
fail:
 lea rsi,[rip+error_msg]
 mov edx,OFFSET error_len
 jmp fail_message
fail_machine_register_capacity:
 lea rsi,[rip+machine_register_capacity_msg]
 mov edx,OFFSET machine_register_capacity_len
 jmp fail_message
fail_machine_body_capacity:
 lea rsi,[rip+machine_body_capacity_msg]
 mov edx,OFFSET machine_body_capacity_len
 jmp fail_message
fail_machine_module_capacity:
 lea rsi,[rip+machine_module_capacity_msg]
 mov edx,OFFSET machine_module_capacity_len
 jmp fail_message
fail_phi_capacity:
 lea rsi,[rip+phi_capacity_msg]
 mov edx,OFFSET phi_capacity_len
 jmp fail_message
fail_ssa_replay:
 lea rsi,[rip+ssa_replay_msg]
 mov edx,OFFSET ssa_replay_len
 jmp fail_message
fail_replay_digest:
 lea rsi,[rip+replay_digest_msg]
 mov edx,OFFSET replay_digest_len
fail_message:
 mov eax,1
 mov edi,2
 syscall
 mov eax,60
 mov edi,1
 syscall
/* Global HIR access: record index eax -> rdx, preserving eax. */
rec:
 /* Keep full pointer throughout address arithmetic. */
 lea rdx,[rip+hir]
 add rdx,qword ptr [rip+ioff]
 lea rdx,[rdx+rax*8]
 ret
validate:
 lea r12,[rip+hir]
 mov rax,0x373330524948524b
 cmp qword ptr [r12],rax
 je .Lvalid_hir_header
 mov rax,0x393530524948524b /* KRHIR059 */
 cmp qword ptr [r12],rax
 je .Lvalid_typed_hir
 mov rax,0x323630524948524b /* KRHIR062 */
 cmp qword ptr [r12],rax
 jne fail
 mov dword ptr [rip+pair_mode],1
.Lvalid_typed_hir:
 mov dword ptr [rip+typed_mode],1
.Lvalid_hir_header:
 mov eax,dword ptr [r12+8]
 test eax,eax
 jz fail
 cmp eax,64
 ja fail
 mov dword ptr [rip+nf],eax
 mov ecx,dword ptr [r12+12]
 test ecx,ecx
 jz fail
 cmp ecx,511
 ja fail
 mov dword ptr [rip+nn],ecx
 lea eax,[rax*8+16]
 mov qword ptr [rip+ioff],rax
 lea eax,[rax+rcx*8]
 cmp dword ptr [rip+typed_mode],0
 je .Llegacy_hir_size
 mov edx,dword ptr [rip+nf]
 imul edx,edx,257
 lea eax,[rax+rdx+16]
 cmp dword ptr [rip+pair_mode],0
 je .Llegacy_hir_size
 add eax,dword ptr [rip+nf]
.Llegacy_hir_size:
 cmp eax,dword ptr [rip+hir_size]
 jne fail
 lea rdi,[rip+node_dst]
 mov ecx,512
 mov al,255
 rep stosb
 xor r13d,r13d
 xor r14d,r14d
vf:
 cmp r13d,dword ptr [rip+nf]
 jae vf_done
 lea rbx,[r12+r13*8+16]
 movzx eax,word ptr [rbx]
 cmp eax,r14d
 jne fail
 movzx ecx,word ptr [rbx+2]
 test ecx,ecx
 jz fail
 add ecx,eax
 cmp ecx,dword ptr [rip+nn]
 ja fail
 mov r15d,ecx
 mov eax,dword ptr [rbx+4]
 cmp eax,16
 ja fail
 test r13d,r13d
 jnz vf_param
 cmp dword ptr [rip+fn161_active],0
 je .Lfn161_check_main
 cmp dword ptr [rip+fn161_function],0
 jne vf_param
.Lfn161_check_main:
 cmp eax,1
 ja fail
vf_param:
 lea rdx,[rip+fstart]
 mov dword ptr [rdx+r13*4],r14d
 lea rdx,[rip+fend]
 mov dword ptr [rdx+r13*4],r15d
 lea rdx,[rip+argc]
 mov dword ptr [rdx+r13*4],eax
 mov eax,r15d
 dec eax
 call rec
 cmp byte ptr [rdx],6
 je vi
 cmp byte ptr [rdx],40
 jne fail
 cmp dword ptr [rip+pair_mode],1
 jne fail
vi:
 cmp r14d,r15d
 jae vf_next
 lea rdx,[rip+owner]
 mov byte ptr [rdx+r14],r13b
 mov eax,r14d
 call rec
 mov rbx,rdx
 movzx eax,byte ptr [rbx]
 movzx edi,byte ptr [rbx+1]
 movzx esi,byte ptr [rbx+2]
 movzx edx,byte ptr [rbx+3]
 cmp eax,1
 je vd_const
 cmp eax,2
 je vd_bin
 cmp eax,3
 je vd_bin
 cmp eax,4
 je vd_bin
 cmp eax,9
 je vd_bin
 cmp eax,24
 je vd_const
 cmp eax,25
 je vd_bin
 cmp eax,26
 je vd_bin
 cmp eax,27
 je vd_bin
 cmp eax,28
 je vd_bin
 cmp eax,29
 je vd_bin
 cmp eax,30
 je vd_bin
 cmp eax,31
 je vd_bin
 cmp eax,32
 je vd_bin
 cmp eax,33
 je vd_bin
 cmp eax,34
 je vd_bin
 cmp eax,35
 je vd_bin
 cmp eax,36
 je vd_bin
 cmp eax,37
 je vd_bin
 cmp eax,38
 je vd_bin
 cmp eax,60
 je .Lr164_mul_hi_shape
 cmp eax,61
 je .Lr166_sqrt_shape
 cmp eax,44
 jb .Lr133_not_binary64
 cmp eax,47
 jbe .Lmark_f64_bits
 cmp eax,59
 ja .Lr133_not_binary64
 cmp eax,52
 jb .Lr138_bits_shape_done
 cmp esi,edx                 /* canonical unary duplicated-use carrier */
 jne fail
.Lr164_mul_hi_shape:
.Lr138_bits_shape_done:
 cmp dword ptr [rip+typed_mode],1
 jne fail
 mov dword ptr [rip+rotate_mode],1
 jmp vd_bin
.Lr166_sqrt_shape:
 cmp dword ptr [rip+typed_mode],1
 jne fail
 cmp esi,edx                 /* canonical unary duplicated-use carrier */
 jne fail
.Lmark_f64_bits:
 mov dword ptr [rip+float_bits_mode],1
 jmp vd_bin
.Lr133_not_binary64:
 cmp eax,12
 je vd_bin
 cmp eax,14
 je vd_bin
 cmp eax,15
 je vd_bin
 cmp eax,16
 je vd_bin
 cmp eax,17
 je vd_bin
 cmp eax,18
 je vd_bin
 cmp eax,19
 je vd_bin
 cmp eax,20
 je vd_bin
 cmp eax,21
 je vd_bin
 cmp eax,22
 je vd_bin
 cmp eax,23
 je vd_bin
 cmp eax,11
 je vd_mov
 cmp eax,5
 je vd_call
 cmp eax,41
 je vd_call_two
 cmp eax,42
 je vd_high_result
 cmp eax,6
 je vd_ret
 cmp eax,40
 je vd_ret_two
 cmp eax,7
 je vd_jump
 cmp eax,8
 je vd_branch
 jmp fail
vd_const:
 cmp word ptr [rbx+2],0
 jne fail
 jmp vd_dst
vd_bin:
 cmp esi,254
 jae fail
 cmp edx,254
 jae fail
 cmp dword ptr [rbx+4],0
 jne fail
 jmp vd_dst
vd_mov:
 cmp esi,254
 jae fail
 cmp byte ptr [rbx+3],0
 jne fail
 cmp dword ptr [rbx+4],0
 jne fail
 jmp vd_dst
vd_call_two:
 cmp dword ptr [rip+pair_mode],1
 jne fail
 jmp vd_call
vd_high_result:
 cmp dword ptr [rip+pair_mode],1
 jne fail
 cmp r14d,0
 je fail
 cmp edi,254
 jae fail
 cmp esi,254
 jae fail
 cmp edi,esi
 jbe fail
 lea eax,[r14-1]
 call rec
 cmp byte ptr [rdx],41
 jne fail
 cmp byte ptr [rdx+1],sil
 jne fail
 lea eax,[rsi+1]
 cmp edi,eax
 jne fail
 cmp byte ptr [rbx+3],0
 jne fail
 cmp dword ptr [rbx+4],0
 jne fail
 jmp vd_dst
vd_call:
 mov eax,dword ptr [rip+nf]
 cmp dword ptr [rip+fn161_active],0
 je .Lfn161_call_bound
 mov eax,dword ptr [rip+fn161_nf]
.Lfn161_call_bound:
 cmp esi,eax
 jae fail
 mov ecx,dword ptr [rbx+4]
 cmp ecx,16
 ja fail
 lea eax,[rdx+rcx]
 cmp eax,254
 ja fail
 lea rax,[r12+rsi*8+16]
 cmp dword ptr [rip+fn161_active],0
 je .Lfn161_call_signature
 mov rax,qword ptr [rip+fn161_hir]
 lea rax,[rax+rsi*8+16]
.Lfn161_call_signature:
 cmp dword ptr [rax+4],ecx
 jne fail
vd_dst:
 cmp edi,254
 jae fail
 lea rdx,[rip+node_dst]
 mov byte ptr [rdx+r14],dil
 jmp vi_next
vd_ret:
 cmp edi,254
 jae fail
 cmp word ptr [rbx+2],0
 jne fail
 cmp dword ptr [rbx+4],0
 jne fail
 jmp vi_next
vd_ret_two:
 cmp dword ptr [rip+pair_mode],1
 jne fail
 cmp edi,254
 jae fail
 cmp esi,254
 jae fail
 cmp byte ptr [rbx+3],0
 jne fail
 cmp dword ptr [rbx+4],0
 jne fail
 jmp vi_next
vd_jump:
 cmp word ptr [rbx+1],0
 jne fail
 cmp byte ptr [rbx+3],0
 jne fail
 jmp vd_target
vd_branch:
 cmp byte ptr [rbx+1],0
 jne fail
 cmp byte ptr [rbx+3],0
 jne fail
 cmp esi,254
 jae fail
 mov eax,r14d
 inc eax
 cmp eax,r15d
 jae fail
vd_target:
 mov ecx,dword ptr [rbx+4]
 lea rdx,[rip+fstart]
 cmp ecx,dword ptr [rdx+r13*4]
 jb fail
 cmp ecx,r15d
 jae fail
vi_next:
 movzx eax,byte ptr [rbx]
 cmp eax,6
 je vi_ok
 cmp eax,40
 je vi_ok
 cmp eax,7
 je vi_ok
 lea eax,[r14+1]
 cmp eax,r15d
 jae fail
vi_ok:
 inc r14d
 jmp vi
vf_next:
 inc r13d
 jmp vf
vf_done:
 cmp r14d,dword ptr [rip+nn]
 jne fail
 ret
/* Validate canonical type consistency across actual SSA PHI edges.
 * SSA value IDs are not byte vregs: instruction (1..511), ABI params
 * (1024..1535), and PHIs (2048..3071) are independently resolved. */
ssa_type_of_value:
 call resolve
 cmp eax,1
 jb fail
 cmp eax,dword ptr [rip+nn]
 jbe .Lst_instruction
 cmp eax,1024
 jb fail
 cmp eax,1536
 jb .Lst_param
 cmp eax,2048
 jb fail
 mov ecx,eax
 sub ecx,2048
 cmp ecx,dword ptr [rip+np]
 jae fail
 lea rdx,[rip+pnode]
 mov edi,dword ptr [rdx+rcx*4]
 lea rdx,[rip+owner]
 movzx edi,byte ptr [rdx+rdi]
 shl edi,8
 lea rdx,[rip+pvar]
 add edi,dword ptr [rdx+rcx*4]
 jmp .Lst_lookup
.Lst_instruction:
 mov ecx,eax
 dec ecx
 lea rdx,[rip+owner]
 movzx edi,byte ptr [rdx+rcx]
 shl edi,8
 lea rdx,[rip+node_dst]
 movzx edx,byte ptr [rdx+rcx]
 cmp edx,254
 jae fail
 add edi,edx
 jmp .Lst_lookup
.Lst_param:
 sub eax,1024
 mov ecx,eax
 shr ecx,4
 cmp ecx,dword ptr [rip+nf]
 jae fail
 and eax,15
 shl ecx,8
 lea edi,[rcx+rax]
.Lst_lookup:
 mov rdx,qword ptr [rip+typed_maps]
 movzx eax,byte ptr [rdx+rdi]
 test eax,eax
 jz fail
 ret
verify_typed_phis:
 cmp dword ptr [rip+typed_mode],0
 je .Lst_complete
 xor r13d,r13d
.Lst_phi:
 cmp r13d,dword ptr [rip+np]
 jae .Lst_complete
 lea eax,[r13+2048]
 call resolve
 lea ecx,[r13+2048]
 cmp eax,ecx
 jne .Lst_phi_next
 call ssa_type_of_value
 mov r14d,eax
 xor r15d,r15d
.Lst_edge:
 cmp r15d,512
 jae .Lst_phi_next
 mov eax,r13d
 shl eax,9
 add eax,r15d
 lea rdx,[rip+pval]
 mov eax,dword ptr [rdx+rax*4]
 test eax,eax
 jz .Lst_edge_next
 call ssa_type_of_value
 cmp eax,r14d
 jne fail
.Lst_edge_next:
 inc r15d
 jmp .Lst_edge
.Lst_phi_next:
 inc r13d
 jmp .Lst_phi
.Lst_complete:
 ret
/* R58.6 opt-in typed HIR integrity gate. On KRHIR059 check the
 * complete scalar ID sidecar before SSA construction. Keep legacy KRHIR037
 * accepted for reproducibility. Type IDs: i32=1,i64=2,u64=3,u32=4.
 * Cast/boolean copies remain a known limitation of opcode 11. */
validate_typed:
 cmp dword ptr [rip+typed_mode],0
 je .Lt_done
 lea r12,[rip+hir]
 mov eax,dword ptr [rip+nf]
 shl eax,3
 add eax,16
 mov ecx,dword ptr [rip+nn]
 lea eax,[rax+rcx*8]
 lea rbx,[r12+rax]
 mov rax,0x393550595448524b /* KRHTYP59 */
 cmp dword ptr [rip+pair_mode],0
 je .Ltype_hir_magic_ready
 mov rax,0x323650595448524b /* KRHTYP62 */
.Ltype_hir_magic_ready:
 cmp qword ptr [rbx],rax
 jne fail
 mov eax,dword ptr [rip+nf]
 cmp dword ptr [rbx+8],eax
 jne fail
 mov eax,dword ptr [rip+nn]
 cmp dword ptr [rbx+12],eax
 jne fail
 lea rax,[rbx+16]
 mov qword ptr [rip+typed_returns],rax
 mov eax,dword ptr [rip+nf]
 lea rax,[rbx+rax+16]
 mov qword ptr [rip+typed_maps],rax
 mov eax,dword ptr [rip+nf]
 shl eax,8
 add rax,qword ptr [rip+typed_maps]
 mov qword ptr [rip+typed_return_hi],rax
 /* A local R161 body owns local type maps, while calls retain global IDs. */
 mov rdx,qword ptr [rip+typed_returns]
 mov qword ptr [rip+callee_returns],rdx
 mov rdx,qword ptr [rip+typed_maps]
 mov qword ptr [rip+callee_maps],rdx
 mov qword ptr [rip+callee_return_hi],rax
 cmp dword ptr [rip+fn161_active],0
 je .Lfn161_callee_types_ready
 mov rdx,qword ptr [rip+fn161_returns]
 mov qword ptr [rip+callee_returns],rdx
 mov rdx,qword ptr [rip+fn161_maps]
 mov qword ptr [rip+callee_maps],rdx
 mov rdx,qword ptr [rip+fn161_highs]
 mov qword ptr [rip+callee_return_hi],rdx
.Lfn161_callee_types_ready:
 xor r8d,r8d
.Lt_function:
 cmp r8d,dword ptr [rip+nf]
 jae .Lt_done
 mov rax,qword ptr [rip+typed_returns]
 movzx r10d,byte ptr [rax+r8]
 cmp r10d,1
 jb fail
 cmp r10d,4
 ja fail
 cmp dword ptr [rip+pair_mode],0
 je .Lt_no_hi_expected
 mov rax,qword ptr [rip+typed_return_hi]
 movzx eax,byte ptr [rax+r8]
 cmp eax,4
 ja fail
.Lt_no_hi_expected:
 mov r9,qword ptr [rip+typed_maps]
 mov eax,r8d
 shl eax,8
 add r9,rax
 /* Every metadata byte is either unknown (0) or a valid scalar ID. */
 xor ecx,ecx
.Lt_types:
 movzx eax,byte ptr [r9+rcx]
 cmp eax,4
 ja fail
 inc ecx
 cmp ecx,256
 jb .Lt_types
 cmp byte ptr [r9+254],0
 jne fail
 cmp byte ptr [r9+255],0
 jne fail
 lea rbx,[r12+r8*8+16]
 movzx ecx,byte ptr [rbx+4]
 xor edx,edx
.Lt_params:
 cmp edx,ecx
 jae .Lt_records_start
 movzx eax,byte ptr [r9+rdx]
 test eax,eax
 jz fail
 inc edx
 jmp .Lt_params
.Lt_records_start:
 movzx r11d,word ptr [rbx]
 movzx r15d,word ptr [rbx+2]
 add r15d,r11d
.Lt_record:
 cmp r11d,r15d
 jae .Lt_next_fn
 mov rax,qword ptr [rip+ioff]
 lea rbx,[r12+rax]
 lea rbx,[rbx+r11*8]
 movzx eax,byte ptr [rbx]
 movzx esi,byte ptr [rbx+1]
 movzx edi,byte ptr [rbx+2]
 movzx edx,byte ptr [rbx+3]
 /* No check on the mutable copy opcode: R58.1's checked casts use
  * that same opcode after a dominating range guard. Future IR will
  * encode explicit, independently verifiable cast effects. */
 cmp eax,7
 je .Lt_advance
 cmp eax,8
 je .Lt_branch
 cmp eax,6
 je .Lt_ret
 cmp eax,40
 je .Lt_ret_two
 cmp eax,11
 je .Lt_copy
 cmp eax,42
 je .Lt_pair_high
 cmp eax,5
 je .Lt_call
 cmp eax,41
 je .Lt_call_two
 movzx ecx,byte ptr [r9+rsi]
 test ecx,ecx
 jz fail
 cmp eax,1
 je .Lt_advance
 cmp eax,24
 je .Lt_consthi
 cmp eax,60
 je .Lt_exact_u64
 cmp eax,61
 je .Lt_exact_u64
 cmp eax,52
 jb .Lt_not_native_bits
 cmp eax,59
 ja fail
 cmp edi,edx
 jne fail
 mov ecx,eax
 and ecx,1
 mov ebp,4
 sub ebp,ecx
 cmp byte ptr [r9+rsi],bpl
 jne fail
 cmp byte ptr [r9+rdi],bpl
 jne fail
 jmp .Lt_advance
 /* High product and square root use exact u64 sources and result. */
.Lt_exact_u64:
 cmp byte ptr [r9+rsi],3
 jne fail
 cmp byte ptr [r9+rdi],3
 jne fail
 cmp byte ptr [r9+rdx],3
 jne fail
 jmp .Lt_advance
.Lt_not_native_bits:
 mov r14d,eax /* preserve opcode while checking operand types */
 movzx ecx,byte ptr [r9+rdi] /* source A defines operand width */
 test ecx,ecx
 jz fail
 movzx ebp,byte ptr [r9+rdx]
 cmp ecx,ebp
 jne fail
 movzx ebp,byte ptr [r9+rsi] /* independently check destination */
 cmp ecx,ebp
 jne .Lt_checked_trap
 /* Width constraints for nonoverloaded HIR operations. */
 cmp eax,2
 je .Lt_wide
 cmp eax,3
 je .Lt_wide
 cmp eax,9
 je .Lt_wide
 cmp eax,25
 jb .Lt_32bit
 cmp eax,33
 jbe .Lt_wide
 cmp eax,34
 je .Lt_unsigned
 cmp eax,35
 je .Lt_u64
 cmp eax,36
 je .Lt_unsigned
 cmp eax,37
 je .Lt_unsigned
 cmp eax,38
 je .Lt_u32
 /* SSE2 arithmetic requires exact raw-u64 representation. */
 cmp eax,44
 jb fail
 cmp eax,47
 jbe .Lt_u64
 cmp eax,49
 jbe .Lt_u32
 cmp eax,51
 jbe .Lt_u64
 jmp fail
/* Checked-cast exceptional exit: its irreducible always-failing divide
 * currently retags its own result to match the function return ABI. We
 * permit ONLY the exact two-CONST-zero, DIV, RET pattern. */
.Lt_checked_trap:
 cmp ebp,r10d
 jne fail
 cmp r14d,17
 je .Lt_trap_shape
 cmp r14d,32
 je .Lt_trap_shape
 cmp r14d,36
 jne fail
.Lt_trap_shape:
 cmp r11d,2
 jb fail
 lea rbp,[rbx-16]
 cmp byte ptr [rbp],1
 jne fail
 cmp byte ptr [rbp+8],1
 jne fail
 cmp dword ptr [rbp+4],0
 jne fail
 cmp dword ptr [rbp+12],0
 jne fail
 mov al,byte ptr [rbp+1]
 cmp al,dil
 jne fail
 mov al,byte ptr [rbp+9]
 cmp al,dl
 jne fail
 lea eax,[r11+1]
 cmp eax,r15d
 jae fail
 cmp byte ptr [rbx+8],6
 jne fail
 mov al,byte ptr [rbx+9]
 cmp al,sil
 jne fail
 jmp .Lt_advance
.Lt_consthi:
 /* The frontend uses high-half constants while constructing u32
  * 0xffff_ffff as well as true 64-bit values. Its declared result
  * register retains the source scalar tag in both cases. */
 cmp ecx,2
 je .Lt_advance
 cmp ecx,3
 je .Lt_advance
 cmp ecx,4
 je .Lt_advance
 jmp fail
.Lt_wide:
 cmp ecx,2
 je .Lt_advance
 cmp ecx,3
 je .Lt_advance
 jmp fail
.Lt_32bit:
 cmp ecx,1
 je .Lt_advance
 cmp ecx,4
 je .Lt_advance
 jmp fail
.Lt_unsigned:
 cmp ecx,3
 je .Lt_advance
 cmp ecx,4
 je .Lt_advance
 jmp fail
.Lt_u64:
 cmp ecx,3
 jne fail
 jmp .Lt_advance
.Lt_u32:
 cmp ecx,4
 jne fail
 jmp .Lt_advance
.Lt_copy:
 movzx ecx,byte ptr [r9+rsi]
 test ecx,ecx
 jz fail
 movzx ecx,byte ptr [r9+rdi]
 test ecx,ecx
 jz fail
 jmp .Lt_advance
.Lt_branch:
 movzx ecx,byte ptr [r9+rdi]
 test ecx,ecx
 jz fail
 jmp .Lt_advance
.Lt_ret:
 cmp dword ptr [rip+pair_mode],0
 je .Lt_scalar_ret
 mov rax,qword ptr [rip+typed_return_hi]
 cmp byte ptr [rax+r8],0
 jne fail
.Lt_scalar_ret:
 movzx ecx,byte ptr [r9+rsi]
 cmp ecx,r10d
 jne fail
 jmp .Lt_advance
.Lt_ret_two:
 cmp dword ptr [rip+pair_mode],1
 jne fail
 mov rax,qword ptr [rip+typed_return_hi]
 movzx eax,byte ptr [rax+r8]
 test eax,eax
 jz fail
 movzx ecx,byte ptr [r9+rsi]
 cmp ecx,r10d
 jne fail
 movzx ecx,byte ptr [r9+rdi]
 cmp ecx,eax
 jne fail
 jmp .Lt_advance
.Lt_pair_high:
 /* The previous CALL2 must own the low register. The second return
    tag belongs to the declared callee, not to a guessed SSA operand. */
 cmp r11d,0
 je fail
 cmp byte ptr [rbx-8],41
 jne fail
 movzx eax,byte ptr [rbx-7]
 cmp eax,edi
 jne fail /* previous CALL2 destination must be source A */
 movzx eax,byte ptr [rbx-6] /* callee index */
 mov rcx,qword ptr [rip+callee_return_hi]
 movzx ecx,byte ptr [rcx+rax]
 test ecx,ecx
 jz fail
 movzx eax,byte ptr [r9+rsi]
 cmp eax,ecx
 jne fail
 jmp .Lt_advance
.Lt_call_two:
 cmp dword ptr [rip+pair_mode],1
 jne fail
 mov rax,qword ptr [rip+callee_return_hi]
 movzx ecx,byte ptr [rax+rdi]
 test ecx,ecx
 jz fail
 jmp .Lt_call_common
.Lt_call:
 mov rax,qword ptr [rip+callee_return_hi]
 cmp dword ptr [rip+pair_mode],1
 jne .Lt_call_common
 cmp byte ptr [rax+rdi],0
 jne fail
.Lt_call_common:
 movzx ecx,byte ptr [r9+rsi]
 test ecx,ecx
 jz fail
 /* Callee parameter and result types are checked using its sidecar. */
 mov eax,edi
 mov rbp,qword ptr [rip+callee_returns]
 movzx ebp,byte ptr [rbp+rax]
 cmp ecx,ebp
 jne fail
 mov rbp,qword ptr [rip+callee_maps]
 shl eax,8
 add rbp,rax
 mov ecx,dword ptr [rbx+4]
 xor eax,eax
.Lt_call_args:
 cmp eax,ecx
 jae .Lt_advance
 movzx esi,byte ptr [rbx+3]
 add esi,eax
 movzx edi,byte ptr [r9+rsi]
 movzx edx,byte ptr [rbp+rax]
 cmp edi,edx
 jne fail
 inc eax
 jmp .Lt_call_args
.Lt_advance:
 inc r11d
 jmp .Lt_record
.Lt_next_fn:
 inc r8d
 jmp .Lt_function
.Lt_done:
 ret
/* R66: conservative, zero-growth native leaf inlining before CFG SSA.
 * A callee is eligible only when its entry is `ret formal`, or a single
 * CONST/binop/MOV producing the value of the immediately following RET.
 * This is intentionally effect-aware: no branches, calls, stores or
 * execution of omitted instructions may precede the returned value.
 * Call argument registers already hold independently evaluated actuals;
 * replacing the call with an expression on those registers preserves order.
 * The mutable HIR is re-checked by validate_typed and the normal SSA
 * dominance/PHI verifier after rewriting. No new records or host tools. */
inline_leaf:
 xor r12d,r12d
.Lil_fn:
 cmp r12d,dword ptr [rip+nf]
 jae .Lil_done
 lea rdx,[rip+fstart]
 mov r13d,dword ptr [rdx+r12*4]
 lea rdx,[rip+fend]
 mov r14d,dword ptr [rdx+r12*4]
.Lil_node:
 cmp r13d,r14d
 jae .Lil_next_fn
 mov eax,r13d
 call rec
 cmp byte ptr [rdx],5
 jne .Lil_next_node
 mov rbx,rdx
 movzx r8d,byte ptr [rbx+2]      /* callee function index */
 cmp r8d,r12d                     /* direct recursion cannot be inlined */
 je .Lil_next_node
 lea rdx,[rip+fstart]
 mov eax,dword ptr [rdx+r8*4]
 lea rdx,[rip+fend]
 mov ecx,dword ptr [rdx+r8*4]
 cmp eax,ecx
 jae .Lil_next_node
 mov r11d,dword ptr [rbx+4]     /* evaluated actual count */
 movzx r10d,byte ptr [rbx+3]   /* actuals are consecutive HIR registers */
 call rec
 mov r9,rdx                      /* first callee instruction */
 cmp byte ptr [r9],6
 je .Lil_direct_ret
 lea rdx,[rip+fstart]
 mov eax,dword ptr [rdx+r8*4]
 inc eax
 lea rdx,[rip+fend]
 cmp eax,dword ptr [rdx+r8*4]
 jae .Lil_next_node
 call rec
 cmp byte ptr [rdx],6          /* next instruction must be RET */
 jne .Lil_next_node
 mov al,byte ptr [r9+1]        /* first instruction destination */
 cmp byte ptr [rdx+1],al       /* it is exactly the returned value */
 jne .Lil_next_node
 movzx eax,byte ptr [r9]
 cmp eax,1
 je .Lil_constant
 cmp eax,11
 je .Lil_single_mov
 cmp eax,2
 jb .Lil_next_node
 cmp eax,4
 jbe .Lil_binary
 cmp eax,9
 je .Lil_binary
 cmp eax,12
 je .Lil_binary
 cmp eax,14
 jb .Lil_next_node
 cmp eax,23
 jbe .Lil_binary
 cmp eax,25
 jb .Lil_next_node
 cmp eax,38
 jbe .Lil_binary
 cmp eax,48
 jb .Lil_next_node
 cmp eax,60
 jbe .Lil_binary
 jmp .Lil_next_node
.Lil_binary:
 cmp dword ptr [r9+4],0
 jne .Lil_next_node
 movzx eax,byte ptr [r9+2]
 cmp eax,r11d
 jae .Lil_next_node
 movzx ecx,byte ptr [r9+3]
 cmp ecx,r11d
 jae .Lil_next_node
 add eax,r10d
 add ecx,r10d
 mov dl,byte ptr [r9]
 mov byte ptr [rbx],dl
 mov byte ptr [rbx+2],al
 mov byte ptr [rbx+3],cl
 mov dword ptr [rbx+4],0
 jmp .Lil_next_node
.Lil_single_mov:
 cmp dword ptr [r9+4],0
 jne .Lil_next_node
 cmp byte ptr [r9+3],0
 jne .Lil_next_node
 movzx eax,byte ptr [r9+2]
 cmp eax,r11d
 jae .Lil_next_node
 add eax,r10d
 mov byte ptr [rbx],11
 mov byte ptr [rbx+2],al
 mov byte ptr [rbx+3],0
 mov dword ptr [rbx+4],0
 jmp .Lil_next_node
.Lil_constant:
 mov byte ptr [rbx],1
 mov byte ptr [rbx+2],0
 mov byte ptr [rbx+3],0
 mov eax,dword ptr [r9+4]
 mov dword ptr [rbx+4],eax
 jmp .Lil_next_node
.Lil_direct_ret:
 movzx eax,byte ptr [r9+1]
 cmp eax,r11d
 jae .Lil_next_node
 add eax,r10d
 mov byte ptr [rbx],11
 mov byte ptr [rbx+2],al
 mov byte ptr [rbx+3],0
 mov dword ptr [rbx+4],0
.Lil_next_node:
 inc r13d
 jmp .Lil_node
.Lil_next_fn:
 inc r12d
 jmp .Lil_fn
.Lil_done:
 ret
/* R67: bounded straight-line value-chain leaf inlining.
 * Collapse a callee containing a sequence of same-typed MOV operations,
 * optionally with ONE arithmetic operation, into one caller HIR record.
 * Formals are read-only, intermediate destinations are local registers,
 * and the return must depend on the retained operation.  In particular,
 * source casts (MOV with different type tags), CFG, calls, spare trapping
 * arithmetic, and unknown effects are NOT eliminated. No IR growth.
 * This is not arbitrary multi-block CFG inlining. */
inline_copy_chains:
 cmp dword ptr [rip+typed_mode],1
 jne .Lic_done
 xor r12d,r12d
.Lic_fn:
 cmp r12d,dword ptr [rip+nf]
 jae .Lic_done
 lea rdx,[rip+fstart]
 mov r13d,dword ptr [rdx+r12*4]
.Lic_node:
 lea rdx,[rip+fend]
 cmp r13d,dword ptr [rdx+r12*4]
 jae .Lic_next_fn
 mov eax,r13d
 call rec
 cmp byte ptr [rdx],5
 jne .Lic_next_node
 mov rbx,rdx
 movzx r8d,byte ptr [rbx+2]   /* called function */
 cmp r8d,r12d
 je .Lic_next_node
 lea rdx,[rip+fstart]
 mov r14d,dword ptr [rdx+r8*4]
 lea rdx,[rip+fend]
 mov r15d,dword ptr [rdx+r8*4]
 mov eax,r15d
 sub eax,r14d
 cmp eax,3                       /* at least two ops + return */
 jb .Lic_next_node
 cmp eax,17                      /* bounded scan cost */
 ja .Lic_next_node
 lea rdx,[rip+argc]
 mov r10d,dword ptr [rdx+r8*4]
 cmp r10d,dword ptr [rbx+4]
 jne .Lic_next_node
 lea rdi,[rip+chain_alias]
 mov ecx,256
 mov eax,0xffffffff
 rep stosb
 xor eax,eax
 lea rdi,[rip+chain_alias]
.Lic_init_params:
 cmp eax,r10d
 jae .Lic_start
 mov byte ptr [rdi+rax],al
 inc eax
 jmp .Lic_init_params
.Lic_start:
 xor r11d,r11d                 /* arithmetic operation count */
.Lic_scan:
 mov eax,r14d
 call rec
 mov r9,rdx
 cmp byte ptr [r9],6
 je .Lic_return
 movzx eax,byte ptr [r9]
 cmp eax,11
 je .Lic_move
 cmp r11d,0
 jne .Lic_next_node
 cmp dword ptr [r9+4],0
 jne .Lic_next_node
 cmp eax,2
 jb .Lic_next_node
 cmp eax,4
 jbe .Lic_binary
 cmp eax,9
 je .Lic_binary
 cmp eax,12
 je .Lic_binary
 cmp eax,14
 jb .Lic_next_node
 cmp eax,23
 jbe .Lic_binary
 cmp eax,25
 jb .Lic_next_node
 cmp eax,38
 jbe .Lic_binary
 cmp eax,60
 jne .Lic_next_node
.Lic_binary:
 movzx ecx,byte ptr [r9+1]
 cmp ecx,r10d                    /* no mutation of a parameter */
 jb .Lic_next_node
 movzx edx,byte ptr [r9+2]
 lea rdi,[rip+chain_alias]
 movzx edx,byte ptr [rdi+rdx]
 cmp edx,r10d
 jae .Lic_next_node
 movzx esi,byte ptr [r9+3]
 movzx esi,byte ptr [rdi+rsi]
 cmp esi,r10d
 jae .Lic_next_node
 mov byte ptr [rip+chain_op],al
 mov byte ptr [rip+chain_a],dl
 mov byte ptr [rip+chain_b],sil
 mov byte ptr [rdi+rcx],254
 mov r11d,1
 inc r14d
 jmp .Lic_scan
.Lic_move:
 cmp dword ptr [r9+4],0
 jne .Lic_next_node
 cmp byte ptr [r9+3],0
 jne .Lic_next_node
 movzx eax,byte ptr [r9+1]
 cmp eax,r10d
 jb .Lic_next_node
 movzx ecx,byte ptr [r9+2]
 lea rdi,[rip+chain_alias]
 movzx edx,byte ptr [rdi+rcx]
 cmp edx,255
 je .Lic_next_node
 /* A mismatched source/destination type signals a cast. Preserve it. */
 mov rsi,qword ptr [rip+typed_maps]
 mov ecx,r8d
 shl ecx,8
 add rsi,rcx
 movzx ecx,byte ptr [r9+2]
 movzx ecx,byte ptr [rsi+rcx]
 cmp cl,byte ptr [rsi+rax]
 jne .Lic_next_node
 mov byte ptr [rdi+rax],dl
 inc r14d
 jmp .Lic_scan
.Lic_return:
 cmp byte ptr [r9],6
 jne .Lic_next_node
 movzx eax,byte ptr [r9+1]
 lea rdi,[rip+chain_alias]
 movzx eax,byte ptr [rdi+rax]
 cmp r11d,0
 je .Lic_return_move
 cmp eax,254                    /* the only arithmetic is returned */
 jne .Lic_next_node
 mov al,byte ptr [rip+chain_op]
 mov byte ptr [rbx],al
 movzx eax,byte ptr [rip+chain_a]
 movzx ecx,byte ptr [rip+chain_b]
 movzx edx,byte ptr [rbx+3]
 add eax,edx
 add ecx,edx
 mov byte ptr [rbx+2],al
 mov byte ptr [rbx+3],cl
 mov dword ptr [rbx+4],0
 jmp .Lic_next_node
.Lic_return_move:
 cmp eax,r10d
 jae .Lic_next_node
 movzx ecx,byte ptr [rbx+3]
 add eax,ecx
 mov byte ptr [rbx],11
 mov byte ptr [rbx+2],al
 mov byte ptr [rbx+3],0
 mov dword ptr [rbx+4],0
.Lic_next_node:
 inc r13d
 jmp .Lic_node
.Lic_next_fn:
 inc r12d
 jmp .Lic_fn
.Lic_done:
 ret
/* R68: bounded CFG-aware HIR graph cloning and register renaming.
 * The renamed graph is rebuilt as SSA by the existing typed verifier;
 * no C/LLVM/Python participates in production. Each callee instruction
 * executes in the same order and on the same CFG edges; every return is
 * translated to a value copy and an edge to the caller continuation.
 * Limitations: no calls inside the callee, no parameter mutation, max 16
 * source records, no cross-function references, enough free typed vregs,
 * and no more than 511 combined HIR nodes. Supports forward CFG edges;
 * internal backward branches conservatively retain ordinary calls.
 * The pass runs backwards so inserted nodes are not reprocessed. */
inline_cfg:
 cmp dword ptr [rip+typed_mode],1
 jne .Lci_done
 mov r12d,dword ptr [rip+nn]
.Lci_scan:
 dec r12d
 js .Lci_done
 mov eax,r12d
 call rec
 cmp byte ptr [rdx],5
 jne .Lci_scan
 mov dword ptr [rip+ci_at],r12d
 movzx eax,byte ptr [rdx+1]
 mov byte ptr [rip+ci_result],al
 movzx eax,byte ptr [rdx+2]
 mov dword ptr [rip+ci_callee],eax
 movzx eax,byte ptr [rdx+3]
 mov byte ptr [rip+ci_args],al
 mov eax,dword ptr [rdx+4]
 mov dword ptr [rip+ci_argc],eax
 /* Identify the calling function from current, shifted descriptors. */
 xor r13d,r13d
.Lci_find_owner:
 cmp r13d,dword ptr [rip+nf]
 jae .Lci_scan
 lea rdx,[rip+fstart]
 cmp r12d,dword ptr [rdx+r13*4]
 jb .Lci_owner_next
 lea rdx,[rip+fend]
 cmp r12d,dword ptr [rdx+r13*4]
 jb .Lci_owner_found
.Lci_owner_next:
 inc r13d
 jmp .Lci_find_owner
.Lci_owner_found:
 mov dword ptr [rip+ci_caller],r13d
 mov r14d,dword ptr [rip+ci_callee]
 cmp r14d,r13d
 je .Lci_scan
 lea rdx,[rip+argc]
 mov eax,dword ptr [rdx+r14*4]
 cmp eax,dword ptr [rip+ci_argc]
 jne .Lci_scan
 mov dword ptr [rip+ci_param_count],eax
 lea rdx,[rip+fstart]
 mov eax,dword ptr [rdx+r14*4]
 mov dword ptr [rip+ci_callee_start],eax
 lea rdx,[rip+fend]
 mov ecx,dword ptr [rdx+r14*4]
 mov dword ptr [rip+ci_callee_end],ecx
 sub ecx,eax
 cmp ecx,3
 jb .Lci_scan
 cmp ecx,40
 ja .Lci_scan
 mov dword ptr [rip+ci_body_len],ecx
 /* Preflight: only supported operations; at least two binary instructions;
  * the last node must return, and formal registers are immutable. */
 mov r15d,eax
 xor r8d,r8d                  /* binary count */
 xor r9d,r9d                  /* return count */
.Lci_preflight:
 mov eax,r15d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,6
 je .Lci_pre_ret
 cmp ecx,7
 je .Lci_pre_control
 cmp ecx,8
 je .Lci_pre_control
 cmp ecx,1
 je .Lci_pre_write
 cmp ecx,24
 je .Lci_pre_write
 cmp ecx,11
 je .Lci_pre_move
 /* Only typed scalar arithmetic already supported by the SSA stage. */
 cmp ecx,2
 jb .Lci_scan
 cmp ecx,4
 jbe .Lci_pre_bin
 cmp ecx,9
 je .Lci_pre_bin
 cmp ecx,12
 je .Lci_pre_bin
 cmp ecx,14
 jb .Lci_scan
 cmp ecx,23
 jbe .Lci_pre_bin
 cmp ecx,25
 jb .Lci_scan
 cmp ecx,38
 jbe .Lci_pre_bin
 /* R139: clone native bit carriers with both input IDs renamed. */
 cmp ecx,52
 jb .Lci_scan
 cmp ecx,60
 ja .Lci_scan
 jmp .Lci_pre_bin
/* Avoid inlining an internal loop until the compiler has a loop-aware
  * profitability model. A backward edge can increase register pressure and
  * was a measured loss in the initial R68 branch-and-loop experiment. */
.Lci_pre_control:
 mov eax,dword ptr [rdx+4]
 cmp eax,r15d
 jbe .Lci_scan
 jmp .Lci_pre_next
.Lci_pre_bin:
 inc r8d
 jmp .Lci_pre_write
.Lci_pre_move:
 /* Keep guarded conversions out: their exceptional DIV/RET encoding
    must remain recognizable by the downstream verifier. Only an exact
    immediately preceding native count can admit a cross-type MOVE. */
 mov rdi,qword ptr [rip+typed_maps]
 mov eax,r14d
 shl eax,8
 add rdi,rax
 movzx eax,byte ptr [rdx+1]
 movzx esi,byte ptr [rdx+2]
 mov al,byte ptr [rdi+rax]
 cmp al,byte ptr [rdi+rsi]
 je .Lci_pre_write
 cmp al,1
 jb .Lci_scan
 cmp al,4
 ja .Lci_scan
 cmp r15d,dword ptr [rip+ci_callee_start]
 jbe .Lci_scan
 cmp byte ptr [rdx-8],52
 jb .Lci_scan
 cmp byte ptr [rdx-8],57
 ja .Lci_scan
 cmp byte ptr [rdx-7],sil
 jne .Lci_scan
 mov al,byte ptr [rdx-6]
 cmp al,byte ptr [rdx-5]
 jne .Lci_scan
 cmp dword ptr [rdx-4],0
 jne .Lci_scan
.Lci_pre_write:
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+ci_param_count]
 jb .Lci_scan
.Lci_pre_next:
 inc r15d
 cmp r15d,dword ptr [rip+ci_callee_end]
 jb .Lci_preflight
 jmp .Lci_pre_done
.Lci_pre_ret:
 inc r9d
 inc r15d
 cmp r15d,dword ptr [rip+ci_callee_end]
 jb .Lci_preflight
.Lci_pre_done:
 cmp r8d,2
 jae .Lci_arithmetic_ok
 /* The bounded count/MOVE/RET wrapper needs one operation. Other bodies
    keep the established profitability threshold. No name-based magic. */
 cmp r8d,1
 jne .Lci_scan
 cmp dword ptr [rip+ci_body_len],3
 je .Lci_count_leaf_shape
 /* Frontend appends an unreachable zero/RET default tail. Clone it too. */
 cmp dword ptr [rip+ci_body_len],5
 jne .Lci_scan
 mov eax,dword ptr [rip+ci_callee_start]
 call rec
 cmp byte ptr [rdx+24],1
 jne .Lci_scan
 cmp dword ptr [rdx+28],0
 jne .Lci_scan
 cmp byte ptr [rdx+32],6
 jne .Lci_scan
 mov al,byte ptr [rdx+25]
 cmp al,byte ptr [rdx+33]
 jne .Lci_scan
.Lci_count_leaf_shape:
 mov eax,dword ptr [rip+ci_callee_start]
 call rec
 cmp byte ptr [rdx],52
 jb .Lci_scan
 cmp byte ptr [rdx],57
 ja .Lci_scan
 cmp byte ptr [rdx+8],11
 jne .Lci_scan
 cmp byte ptr [rdx+16],6
 jne .Lci_scan
.Lci_arithmetic_ok:
 test r9d,r9d
 jz .Lci_scan
 mov dword ptr [rip+ci_ret_count],r9d
 mov eax,dword ptr [rip+ci_body_len]
 add eax,r9d              /* each RET emits MOV + JMP */
 mov dword ptr [rip+ci_new_len],eax
 dec eax
 mov dword ptr [rip+ci_delta],eax
 /* R171: do not let a speculative inline exhaust the Machine vreg
    namespace. Each HIR definition can require its own post-SSA vreg,
    and PHI / call-edge staging requires additional capacity. Limiting
    the *caller's local body*, not the whole module, preserves cheap
    inlining in small functions and stops the R167 over-budget failure.
    This is a temporary guard, NOT a lifting of the 254-register limit. */
 mov eax,dword ptr [rip+ci_caller]
 lea rdx,[rip+fend]
 mov ecx,dword ptr [rdx+rax*4]
 lea rdx,[rip+fstart]
 sub ecx,dword ptr [rdx+rax*4]
 add ecx,dword ptr [rip+ci_delta]
 cmp ecx,190
 ja .Lci_scan
 mov eax,dword ptr [rip+ci_delta]
 add eax,dword ptr [rip+nn]
 cmp eax,511
 ja .Lci_scan
 mov eax,dword ptr [rip+hir_size]
 mov ecx,dword ptr [rip+ci_delta]
 lea eax,[rax+rcx*8]
 cmp eax,32768
 ja .Lci_scan
 /* Build a mapping of callee registers to caller registers; use only
  * unassigned caller vregs so no live value can be overwritten. */
 lea rdi,[rip+ci_vmap]
 mov ecx,256
 mov al,255
 rep stosb
 lea rdi,[rip+ci_reserved]
 mov ecx,256
 xor eax,eax
 rep stosb
 xor r15d,r15d
.Lci_init_formals:
 cmp r15d,dword ptr [rip+ci_param_count]
 jae .Lci_alloc_begin
 movzx eax,byte ptr [rip+ci_args]
 add eax,r15d
 cmp eax,254
 jae .Lci_scan
 lea rdx,[rip+ci_vmap]
 mov byte ptr [rdx+r15],al
 inc r15d
 jmp .Lci_init_formals
.Lci_alloc_begin:
 mov eax,dword ptr [rip+ci_caller]
 shl eax,8
 mov rdi,qword ptr [rip+typed_maps]
 add rdi,rax
 mov qword ptr [rip+ci_caller_types],rdi
 mov eax,r14d
 shl eax,8
 mov rdi,qword ptr [rip+typed_maps]
 add rdi,rax
 mov qword ptr [rip+ci_callee_types],rdi
 mov r15d,dword ptr [rip+ci_callee_start]
.Lci_alloc_record:
 mov eax,r15d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,6
 je .Lci_alloc_next
 cmp ecx,7
 je .Lci_alloc_next
 cmp ecx,8
 je .Lci_alloc_next
 movzx ecx,byte ptr [rdx+1]
 lea rdi,[rip+ci_vmap]
 cmp byte ptr [rdi+rcx],255
 jne .Lci_alloc_next
 /* Search from highest free scalar register downward. */
 mov r8d,253
 mov rsi,qword ptr [rip+ci_caller_types]
.Lci_find_free:
 cmp r8d,dword ptr [rip+ci_param_count]
 jb .Lci_scan
 cmp byte ptr [rsi+r8],0
 jne .Lci_no_free
 lea rdx,[rip+ci_reserved]
 cmp byte ptr [rdx+r8],0
 je .Lci_claim
.Lci_no_free:
 dec r8d
 jmp .Lci_find_free
.Lci_claim:
 mov byte ptr [rdi+rcx],r8b
 lea rdi,[rip+ci_reserved]
 mov byte ptr [rdi+r8],1
.Lci_alloc_next:
 inc r15d
 cmp r15d,dword ptr [rip+ci_callee_end]
 jb .Lci_alloc_record
 /* Build the complete renamed callee in a temporary buffer, before
  * moving any original records or their type sidecar. */
 xor r15d,r15d                 /* clone output record */
 mov r14d,dword ptr [rip+ci_callee_start]
.Lci_clone:
 mov eax,r14d
 call rec
 mov rbx,rdx
 lea rdi,[rip+ci_records]
 lea rdi,[rdi+r15*8]
 mov rax,qword ptr [rbx]
 mov qword ptr [rdi],rax
 movzx eax,byte ptr [rbx]
 cmp eax,6
 je .Lci_clone_ret
 cmp eax,7
 je .Lci_clone_jump
 cmp eax,8
 je .Lci_clone_branch
 movzx ecx,byte ptr [rbx+1]
 lea rdx,[rip+ci_vmap]
 movzx ecx,byte ptr [rdx+rcx]
 cmp ecx,254
 jae .Lci_scan
 mov byte ptr [rdi+1],cl
 cmp eax,1
 je .Lci_clone_next
 cmp eax,24
 je .Lci_clone_next
 movzx ecx,byte ptr [rbx+2]
 movzx ecx,byte ptr [rdx+rcx]
 cmp ecx,254
 jae .Lci_scan
 mov byte ptr [rdi+2],cl
 cmp eax,11
 je .Lci_clone_next
 movzx ecx,byte ptr [rbx+3]
 movzx ecx,byte ptr [rdx+rcx]
 cmp ecx,254
 jae .Lci_scan
 mov byte ptr [rdi+3],cl
 jmp .Lci_clone_next
.Lci_clone_branch:
 movzx ecx,byte ptr [rbx+2]
 lea rdx,[rip+ci_vmap]
 movzx ecx,byte ptr [rdx+rcx]
 cmp ecx,254
 jae .Lci_scan
 mov byte ptr [rdi+2],cl
.Lci_clone_jump:
 mov eax,dword ptr [rbx+4]
 call ci_target_offset
 add eax,dword ptr [rip+ci_at]
 mov dword ptr [rdi+4],eax
 jmp .Lci_clone_next
.Lci_clone_ret:
 movzx ecx,byte ptr [rbx+1]
 lea rdx,[rip+ci_vmap]
 movzx ecx,byte ptr [rdx+rcx]
 cmp ecx,254
 jae .Lci_scan
 mov byte ptr [rdi],11       /* MOV result, mapped return */
 mov al,byte ptr [rip+ci_result]
 mov byte ptr [rdi+1],al
 mov byte ptr [rdi+2],cl
 mov byte ptr [rdi+3],0
 mov dword ptr [rdi+4],0
 inc r15d
 lea rdi,[rip+ci_records]
 lea rdi,[rdi+r15*8]
 mov qword ptr [rdi],7       /* JMP continuation */
 mov eax,dword ptr [rip+ci_at]
 add eax,dword ptr [rip+ci_new_len]
 mov dword ptr [rdi+4],eax
.Lci_clone_next:
 inc r15d
 inc r14d
 cmp r14d,dword ptr [rip+ci_callee_end]
 jb .Lci_clone
 cmp r15d,dword ptr [rip+ci_new_len]
 jne fail
 /* Commit all reserved type tags only after successful cloning. */
 mov rsi,qword ptr [rip+ci_caller_types]
 mov rdi,qword ptr [rip+ci_callee_types]
 mov ecx,dword ptr [rip+ci_param_count]
.Lci_assign_tags:
 cmp ecx,254
 jae .Lci_tags_done
 lea rdx,[rip+ci_vmap]
 movzx eax,byte ptr [rdx+rcx]
 cmp eax,254
 jae .Lci_tags_next
 mov dl,byte ptr [rdi+rcx]
 mov byte ptr [rsi+rax],dl
.Lci_tags_next:
 inc ecx
 jmp .Lci_assign_tags
.Lci_tags_done:
 /* Shift old record suffix AND typed sidecar upward, from last byte
  * down to the byte after the CALL. rep movsb backwards handles overlap. */
 mov ecx,dword ptr [rip+hir_size]
 mov edx,dword ptr [rip+ci_at]
 shl edx,3
 add edx,dword ptr [rip+ioff]
 add edx,8
 sub ecx,edx
 lea rsi,[rip+hir]
 add rsi,rdx
 lea rdi,[rsi+rcx]
 dec rdi
 lea rsi,[rsi+rcx-1]
 mov eax,dword ptr [rip+ci_delta]
 shl eax,3
 add rdi,rax
 std
 rep movsb
 cld
 mov eax,dword ptr [rip+ci_delta]
 lea eax,[rax*8]
 add dword ptr [rip+hir_size],eax
 mov eax,dword ptr [rip+ci_delta]
 add dword ptr [rip+nn],eax
 mov eax,dword ptr [rip+nn]
 lea rdx,[rip+hir]
 mov dword ptr [rdx+12],eax
 /* Update HIR per-function starts and lengths in addition to cached
  * fstart/fend, preserving the contiguous-function partition invariant. */
 xor r13d,r13d
.Lci_descriptors:
 cmp r13d,dword ptr [rip+nf]
 jae .Lci_adjust_branches
 lea rbx,[rip+hir+16]
 lea rbx,[rbx+r13*8]
 lea rdx,[rip+fstart]
 mov eax,dword ptr [rdx+r13*4]
 cmp eax,dword ptr [rip+ci_at]
 jbe .Lci_desc_end
 add eax,dword ptr [rip+ci_delta]
 mov dword ptr [rdx+r13*4],eax
 mov word ptr [rbx],ax
.Lci_desc_end:
 lea rdx,[rip+fend]
 mov eax,dword ptr [rdx+r13*4]
 cmp eax,dword ptr [rip+ci_at]
 jbe .Lci_desc_next
 add eax,dword ptr [rip+ci_delta]
 mov dword ptr [rdx+r13*4],eax
 lea rdx,[rip+fstart]
 sub eax,dword ptr [rdx+r13*4]
 mov word ptr [rbx+2],ax
.Lci_desc_next:
 inc r13d
 jmp .Lci_descriptors
.Lci_adjust_branches:
 /* Shift original targets strictly AFTER the replaced node. Targets
  * ON the node must reach the beginning of the inline body. */
 xor r13d,r13d
.Lci_adjust_loop:
 cmp r13d,dword ptr [rip+nn]
 jae .Lci_install
 cmp r13d,dword ptr [rip+ci_at]
 jb .Lci_adjust_real
 mov eax,dword ptr [rip+ci_at]
 add eax,dword ptr [rip+ci_new_len]
 cmp r13d,eax
 jb .Lci_adjust_next
.Lci_adjust_real:
 mov eax,r13d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,7
 je .Lci_adjust_target
 cmp ecx,8
 jne .Lci_adjust_next
.Lci_adjust_target:
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+ci_at]
 jbe .Lci_adjust_next
 add eax,dword ptr [rip+ci_delta]
 mov dword ptr [rdx+4],eax
.Lci_adjust_next:
 inc r13d
 jmp .Lci_adjust_loop
.Lci_install:
 lea rdi,[rip+hir]
 mov eax,dword ptr [rip+ci_at]
 shl eax,3
 add rdi,qword ptr [rip+ioff]
 add rdi,rax
 lea rsi,[rip+ci_records]
 mov ecx,dword ptr [rip+ci_new_len]
 shl ecx,3
 rep movsb
 /* The moved typed sidecar still has old nn. Recompute both pointers,
  * leaving allocated register tags at their moved locations. */
 mov eax,dword ptr [rip+nf]
 shl eax,3
 add eax,16
 mov ecx,dword ptr [rip+nn]
 lea eax,[rax+rcx*8]
 lea rbx,[rip+hir]
 add rbx,rax
 mov dword ptr [rbx+12],ecx
 lea rax,[rbx+16]
 mov qword ptr [rip+typed_returns],rax
 mov eax,dword ptr [rip+nf]
 add rax,qword ptr [rip+typed_returns]
 mov qword ptr [rip+typed_maps],rax
 /* Next backwards scan; don't retry inserted records. */
 jmp .Lci_scan
.Lci_done:
 ret
/* Map a branch target from callee record index to the cloned offset.
 * Include one extra JMP per preceding RET. Input eax; output eax.
 * This is bounded to 16 records and is used before in-place mutation. */
ci_target_offset:
 push rbx
 push rcx
 push rdx
 push r8
 push r9
 mov ebx,eax
 sub ebx,dword ptr [rip+ci_callee_start]
 mov r9d,ebx
 xor r8d,r8d
.Lci_target_count:
 cmp r8d,ebx
 jae .Lci_target_done
 mov ecx,dword ptr [rip+ci_callee_start]
 add ecx,r8d
 lea rdx,[rip+hir]
 mov rax,qword ptr [rip+ioff]
 lea rdx,[rdx+rax]
 cmp byte ptr [rdx+rcx*8],6
 jne .Lci_target_no_ret
 inc r9d
.Lci_target_no_ret:
 inc r8d
 jmp .Lci_target_count
.Lci_target_done:
 mov eax,r9d
 pop r9
 pop r8
 pop rdx
 pop rcx
 pop rbx
 ret
/* R70/R71: exact loop-invariant scalar arithmetic/copy motion, with no IR growth.
 * Natural while-shape only: preheader falls through to a comparison,
 * immediately followed by BRZ to after the backward latch. The FIRST
 * body instruction is a modular ADD/SUB/MUL using read-only formal inputs.
 * Rotate that instruction to the preheader and retarget only backedges to
 * the old header, thereby executing the operation exactly once. Any
 * ambiguous CFG edge, parameter write, competing destination definition,
 * potential panic, or noncanonical shape retains original code.
 * This is deliberately not general-purpose LICM; broader cases require
 * alias/effect analysis and loop-aware register-pressure accounting. */
hoist_loop_invariants:
 cmp dword ptr [rip+typed_mode],1
 jne .Llh_done
 xor r12d,r12d
.Llh_fn:
 cmp r12d,dword ptr [rip+nf]
 jae .Llh_done
 cmp dword ptr [rip+lh_extended],0
 je .Llh_fn_active
 lea rdx,[rip+fl_folded]
 cmp byte ptr [rdx+r12],0       /* never rewrite a proven folded loop */
 jne .Llh_next_fn
.Llh_fn_active:
 lea rdx,[rip+fstart]
 mov r13d,dword ptr [rdx+r12*4]
 lea rdx,[rip+fend]
 mov r14d,dword ptr [rdx+r12*4]
 mov r15d,r13d
.Llh_tail:
 cmp r15d,r14d
 jae .Llh_next_fn
 mov eax,r15d
 call rec
 cmp byte ptr [rdx],7               /* backward JUMP latch */
 jne .Llh_tail_next
 mov eax,dword ptr [rdx+4]
 cmp eax,r13d
 jbe .Llh_tail_next
 lea ecx,[rax+3]                  /* header, BRZ, body operation */
 cmp ecx,r15d
 jae .Llh_tail_next
 mov dword ptr [rip+lh_header],eax
 mov dword ptr [rip+lh_tail],r15d
 lea ecx,[rax-1]
 cmp ecx,r13d
 jb .Llh_tail_next
 mov eax,ecx
 call rec
 movzx eax,byte ptr [rdx]
 cmp eax,6                         /* preheader must fall through */
 je .Llh_tail_next
 cmp eax,7
 je .Llh_tail_next
 cmp eax,8
 je .Llh_tail_next
 mov eax,dword ptr [rip+lh_header]
 inc eax
 call rec
 cmp byte ptr [rdx],8
 jne .Llh_tail_next
 mov eax,dword ptr [rdx+4]
 cmp eax,r15d                      /* exit must be beyond latch */
 jbe .Llh_tail_next
 cmp eax,r14d
 jae .Llh_tail_next
 mov eax,dword ptr [rip+lh_header]
 add eax,2
 mov dword ptr [rip+lh_candidate],eax
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,2                         /* modular ADD64 */
 je .Llh_safe_op
 cmp ecx,3                         /* modular SUB64 */
 je .Llh_safe_op
 cmp ecx,4                         /* modular MUL32 */
 je .Llh_safe_op
 cmp ecx,25                        /* modular MUL64 */
 je .Llh_safe_op
 cmp ecx,15                        /* modular ADD32 */
 je .Llh_safe_op
 cmp ecx,11                        /* pure register copy, extended pass only */
 jne .Llh_check_sub32
 cmp dword ptr [rip+lh_extended],0
 je .Llh_tail_next
 jmp .Llh_safe_op
.Llh_check_sub32:
 cmp ecx,16                        /* modular SUB32 */
 jne .Llh_tail_next
.Llh_safe_op:
 cmp dword ptr [rdx+4],0
 jne .Llh_tail_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+lh_dst],eax
 movzx eax,byte ptr [rdx+2]
 mov dword ptr [rip+lh_src_a],eax
 movzx eax,byte ptr [rdx+3]
 cmp byte ptr [rdx],11           /* MOV has only a single source */
 jne .Llh_record_sources
 mov eax,dword ptr [rip+lh_src_a]
.Llh_record_sources:
 mov dword ptr [rip+lh_src_b],eax
 /* The record immediately before the header is a dominating, already
  * executed definition on this canonical fallthrough. It may be another
  * safely hoisted expression; the global scan below rejects any later write
  * to its result, and the edge check rejects paths skipping its definition. */
 mov eax,dword ptr [rip+lh_header]
 dec eax
 call rec
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+lh_prev_dst],eax
 mov dword ptr [rip+lh_uses_prev],0
 lea rdx,[rip+argc]
 mov ecx,dword ptr [rdx+r12*4]
 cmp dword ptr [rip+lh_dst],ecx   /* never overwrite input formal */
 jb .Llh_tail_next
 cmp dword ptr [rip+lh_dst],eax   /* never rewrite the previous definition */
 je .Llh_tail_next
 cmp dword ptr [rip+lh_src_a],ecx
 jb .Llh_source_b
 cmp dword ptr [rip+lh_src_a],eax
 jne .Llh_tail_next
 mov dword ptr [rip+lh_uses_prev],1
.Llh_source_b:
 cmp dword ptr [rip+lh_src_b],ecx
 jb .Llh_check_begin
 cmp dword ptr [rip+lh_src_b],eax
 jne .Llh_tail_next
 mov dword ptr [rip+lh_uses_prev],1
.Llh_check_begin:
 cmp dword ptr [rip+lh_extended],0
 jne .Llh_check_extended
 cmp dword ptr [rip+lh_uses_prev],0
 jne .Llh_tail_next             /* original phase uses only formals */
.Llh_check_extended:
 /* Reject any other def of the result or mutation of either source,
  * and any explicit entry into the rotated comparison/BRZ/body. */
 mov ebx,r13d
.Llh_check:
 cmp ebx,r14d
 jae .Llh_rotate
 mov eax,ebx
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,7
 je .Llh_check_edge
 cmp ecx,8
 jne .Llh_check_def
.Llh_check_edge:
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+lh_header]
 ja .Llh_check_mid_edge
 cmp eax,dword ptr [rip+lh_header]
 jne .Llh_check_def
 cmp ebx,dword ptr [rip+lh_header]
 jae .Llh_check_def              /* the backedge enters the compare */
 cmp dword ptr [rip+lh_uses_prev],0
 jne .Llh_tail_next              /* may bypass the previous definition */
 jmp .Llh_check_def
.Llh_check_mid_edge:
 cmp eax,dword ptr [rip+lh_candidate]
 jbe .Llh_tail_next              /* no explicit mid-header entry */
.Llh_check_def:
 cmp ecx,6
 je .Llh_check_next
 cmp ecx,7
 je .Llh_check_next
 cmp ecx,8
 je .Llh_check_next
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+lh_src_a]
 je .Llh_source_def
 cmp eax,dword ptr [rip+lh_src_b]
 jne .Llh_check_dest
.Llh_source_def:
 mov esi,dword ptr [rip+lh_header]
 dec esi
 cmp ebx,esi
 jne .Llh_tail_next
 cmp eax,dword ptr [rip+lh_prev_dst]
 jne .Llh_tail_next              /* only previous dominating definition */
.Llh_check_dest:
 cmp eax,dword ptr [rip+lh_dst]
 jne .Llh_check_next
 cmp ebx,dword ptr [rip+lh_candidate]
 jne .Llh_tail_next
.Llh_check_next:
 inc ebx
 jmp .Llh_check
.Llh_rotate:
 /* Save the candidate's 8 bytes. Shift header and BRZ to the right,
  * giving the candidate its old destination and type identity. */
 mov eax,dword ptr [rip+lh_candidate]
 call rec
 mov rax,qword ptr [rdx]
 mov qword ptr [rip+lh_saved_record],rax
 mov eax,dword ptr [rip+lh_header]
 call rec
 mov rax,qword ptr [rdx+8]
 mov qword ptr [rdx+16],rax
 mov rax,qword ptr [rdx]
 mov qword ptr [rdx+8],rax
 mov rax,qword ptr [rip+lh_saved_record]
 mov qword ptr [rdx],rax
 /* Original edges to the header inside the loop must skip the hoist,
  * while external entries must perform it. Branch exits are unchanged. */
 mov ebx,r13d
.Llh_fix:
 cmp ebx,r14d
 jne .Llh_fix_continue
 cmp dword ptr [rip+lh_extended],0
 je .Llh_next_fn
 jmp .Llh_tail                  /* R71: continue hoisting along this latch */
.Llh_fix_continue:
 mov eax,ebx
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,7
 je .Llh_fix_edge
 cmp ecx,8
 jne .Llh_fix_next
.Llh_fix_edge:
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+lh_header]
 jne .Llh_fix_middle
 cmp ebx,dword ptr [rip+lh_header]
 jb .Llh_fix_next                 /* external edge enters preheader */
 cmp ebx,dword ptr [rip+lh_tail]
 ja .Llh_fix_next
 inc eax                          /* backedge bypasses invariant */
 mov dword ptr [rdx+4],eax
 jmp .Llh_fix_next
.Llh_fix_middle:
 cmp eax,dword ptr [rip+lh_header]
 jbe .Llh_fix_next
 cmp eax,dword ptr [rip+lh_candidate]
 jae .Llh_fix_next
 inc eax
 mov dword ptr [rdx+4],eax
.Llh_fix_next:
 inc ebx
 jmp .Llh_fix
.Llh_tail_next:
 inc r15d
 jmp .Llh_tail
.Llh_next_fn:
 inc r12d
 jmp .Llh_fn
.Llh_done:
 ret
/* R72: exact 2-/3-term modular counted-loop strength reduction.
 * After R71 LICM, recognizes a canonical zero-initialized while with
 * consecutive sum += immutable_term operations and a unit index step.
 * Preserves the loop's comparison and zero-iteration semantics; on the
 * taken edge executes sum = count * (term0 + term1 [+ term2]) modulo width.
 * No new records, no new register IDs, and no speculative trapping work.
 * Unsupported or ambiguous CFGs are never rewritten. */
fold_multi_accumulation:
 cmp dword ptr [rip+typed_mode],1
 jne .Lfm_done
 xor r12d,r12d
.Lfm_fn:
 cmp r12d,dword ptr [rip+nf]
 jae .Lfm_done
 lea rdx,[rip+fstart]
 mov r13d,dword ptr [rdx+r12*4]
 lea rdx,[rip+fend]
 mov r14d,dword ptr [rdx+r12*4]
 mov r15d,r13d
.Lfm_latch:
 cmp r15d,r14d
 jae .Lfm_next_fn
 mov eax,r15d
 call rec
 cmp byte ptr [rdx],7
 jne .Lfm_advance
 mov eax,dword ptr [rdx+4]
 mov dword ptr [rip+fm_head],eax
 cmp eax,r13d
 jb .Lfm_advance
 mov ecx,r15d
 sub ecx,eax
 cmp ecx,9            /* 2 terms: header+9 is latch */
 je .Lfm_two
 cmp ecx,11           /* 3 terms: header+11 is latch */
 jne .Lfm_advance
 mov dword ptr [rip+fm_terms_count],3
 jmp .Lfm_shape
.Lfm_two:
 mov dword ptr [rip+fm_terms_count],2
.Lfm_shape:
 lea ecx,[r13+4]
 cmp eax,ecx
 jb .Lfm_advance
 lea ecx,[r15+1]
 cmp ecx,r14d
 jae .Lfm_advance
 mov dword ptr [rip+fm_exit],ecx
 /* Start of the function must initialize two distinct mutable values to zero. */
 mov eax,r13d
 call rec
 cmp byte ptr [rdx],1
 jne .Lfm_advance
 cmp dword ptr [rdx+4],0
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fm_sum_zero],eax
 mov eax,r13d
 inc eax
 call rec
 cmp byte ptr [rdx],11
 jne .Lfm_advance
 movzx ecx,byte ptr [rdx+2]
 cmp ecx,dword ptr [rip+fm_sum_zero]
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fm_sum],eax
 mov eax,r13d
 add eax,2
 call rec
 cmp byte ptr [rdx],1
 jne .Lfm_advance
 cmp dword ptr [rdx+4],0
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fm_index_zero],eax
 mov eax,r13d
 add eax,3
 call rec
 cmp byte ptr [rdx],11
 jne .Lfm_advance
 movzx ecx,byte ptr [rdx+2]
 cmp ecx,dword ptr [rip+fm_index_zero]
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fm_index],eax
 cmp eax,dword ptr [rip+fm_sum]
 je .Lfm_advance
 /* Header: typed index < immutable bound, with fallthrough into body. */
 mov eax,dword ptr [rip+fm_head]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,12
 je .Lfm_cmp_ok
 cmp ecx,26
 je .Lfm_cmp_ok
 cmp ecx,34
 jne .Lfm_advance
.Lfm_cmp_ok:
 movzx ecx,byte ptr [rdx+2]
 cmp ecx,dword ptr [rip+fm_index]
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+3]
 mov dword ptr [rip+fm_bound],eax
 lea rdx,[rip+argc]
 cmp eax,dword ptr [rdx+r12*4] /* immutable formal */
 jae .Lfm_advance
 mov eax,dword ptr [rip+fm_head]
 call rec
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fm_condition],eax
 mov eax,dword ptr [rip+fm_head]
 inc eax
 call rec
 cmp byte ptr [rdx],8
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fm_condition]
 jne .Lfm_advance
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+fm_exit]
 jne .Lfm_advance
 /* Check 2 or 3 consecutive typed ADD/MOV pairs, summing into one variable. */
 xor r8d,r8d
.Lfm_term:
 cmp r8d,dword ptr [rip+fm_terms_count]
 jae .Lfm_step_check
 mov eax,dword ptr [rip+fm_head]
 lea eax,[rax+r8*2+2]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lfm_add_ok
 cmp ecx,15
 jne .Lfm_advance
.Lfm_add_ok:
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fm_sum]
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+fm_sum]
 je .Lfm_advance
 cmp eax,dword ptr [rip+fm_index]
 je .Lfm_advance
 lea rsi,[rip+fm_terms]
 mov byte ptr [rsi+r8],al
 movzx eax,byte ptr [rdx+1]
 lea rsi,[rip+fm_temps]
 mov byte ptr [rsi+r8],al
 mov eax,dword ptr [rip+fm_head]
 lea eax,[rax+r8*2+3]
 call rec
 cmp byte ptr [rdx],11
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+fm_sum]
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+2]
 lea rsi,[rip+fm_temps]
 movzx ecx,byte ptr [rsi+r8]
 cmp eax,ecx
 jne .Lfm_advance
 inc r8d
 jmp .Lfm_term
.Lfm_step_check:
 mov eax,dword ptr [rip+fm_head]
 mov ecx,dword ptr [rip+fm_terms_count]
 lea eax,[rax+rcx*2+2]
 call rec
 cmp byte ptr [rdx],1
 jne .Lfm_advance
 cmp dword ptr [rdx+4],1
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fm_one],eax
 mov eax,dword ptr [rip+fm_head]
 mov ecx,dword ptr [rip+fm_terms_count]
 lea eax,[rax+rcx*2+3]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lfm_step_op
 cmp ecx,15
 jne .Lfm_advance
.Lfm_step_op:
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fm_index]
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+fm_one]
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fm_step_temp],eax
 mov eax,dword ptr [rip+fm_head]
 mov ecx,dword ptr [rip+fm_terms_count]
 lea eax,[rax+rcx*2+4]
 call rec
 cmp byte ptr [rdx],11
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+fm_index]
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fm_step_temp]
 jne .Lfm_advance
 mov eax,dword ptr [rip+fm_exit]
 call rec
 cmp byte ptr [rdx],6
 jne .Lfm_advance
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+fm_sum]
 jne .Lfm_advance
 /* Multiplying by the bound needs precisely the same scalar width/type. */
 mov rdx,qword ptr [rip+typed_maps]
 mov eax,r12d
 shl eax,8
 mov ecx,eax
 add eax,dword ptr [rip+fm_sum]
 add ecx,dword ptr [rip+fm_bound]
 movzx eax,byte ptr [rdx+rax]
 movzx ecx,byte ptr [rdx+rcx]
 cmp eax,ecx
 jne .Lfm_advance
 /* Entire loop CFG must be canonical, RHS terms must be invariant.
  * Conservatively reject any extra branch, formal mutation, sum/index
  * preheader redefinition, and body-local RHS. */
 mov ebx,r13d
.Lfm_scan:
 cmp ebx,r14d
 jae .Lfm_commit
 mov eax,ebx
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,7
 je .Lfm_branch
 cmp ecx,8
 jne .Lfm_definition
.Lfm_branch:
 mov eax,dword ptr [rip+fm_head]
 inc eax
 cmp ebx,eax
 je .Lfm_ok_branch
 cmp ebx,r15d
 jne .Lfm_advance
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+fm_head]
 jne .Lfm_advance
 jmp .Lfm_scan_next
.Lfm_ok_branch:
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+fm_exit]
 jne .Lfm_advance
 jmp .Lfm_scan_next
.Lfm_definition:
 cmp ecx,6
 je .Lfm_scan_next
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+fm_bound]
 je .Lfm_advance
 cmp ebx,dword ptr [rip+fm_head]
 jae .Lfm_body_def
 lea esi,[r13+4]
 cmp ebx,esi
 jb .Lfm_scan_next
 cmp eax,dword ptr [rip+fm_sum]
 je .Lfm_advance
 cmp eax,dword ptr [rip+fm_index]
 je .Lfm_advance
 jmp .Lfm_scan_next
.Lfm_body_def:
 cmp ebx,r15d
 jae .Lfm_scan_next
 xor r8d,r8d
.Lfm_compare_term:
 cmp r8d,dword ptr [rip+fm_terms_count]
 jae .Lfm_scan_next
 lea rsi,[rip+fm_terms]
 movzx esi,byte ptr [rsi+r8]
 cmp eax,esi
 je .Lfm_advance
 inc r8d
 jmp .Lfm_compare_term
.Lfm_scan_next:
 inc ebx
 jmp .Lfm_scan
.Lfm_commit:
 /* Rewrite only the taken path, using existing same-typed temp registers.
  * term0+term1 -> sum; optionally sum+term2 -> sum;
  * bound*sum -> sum; then jump over original induction updates. */
 mov eax,dword ptr [rip+fm_head]
 add eax,2
 call rec
 lea rsi,[rip+fm_terms]
 mov al,byte ptr [rsi]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rsi+1]
 mov byte ptr [rdx+3],al
 cmp dword ptr [rip+fm_terms_count],3
 jne .Lfm_after_third
 mov eax,dword ptr [rip+fm_head]
 add eax,4
 call rec
 lea rsi,[rip+fm_terms]
 mov al,byte ptr [rsi+2]
 mov byte ptr [rdx+3],al
.Lfm_after_third:
 mov ecx,dword ptr [rip+fm_terms_count]
 lea eax,[rcx*2+0]
 add eax,dword ptr [rip+fm_head]  /* multiplication slot: head+4/6 */
 call rec
 mov rsi,qword ptr [rip+typed_maps]
 mov ecx,r12d
 shl ecx,8
 add ecx,dword ptr [rip+fm_sum]
 movzx ecx,byte ptr [rsi+rcx]
 mov byte ptr [rdx],25
 cmp ecx,1
 je .Lfm_mul32
 cmp ecx,4
 jne .Lfm_mul_ready
.Lfm_mul32:
 mov byte ptr [rdx],4
.Lfm_mul_ready:
 mov al,byte ptr [rip+fm_bound]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+fm_sum]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 mov eax,dword ptr [rip+fm_head]
 mov ecx,dword ptr [rip+fm_terms_count]
 lea eax,[rax+rcx*2+2]   /* old CONST one => JMP exit */
 call rec
 mov byte ptr [rdx],7
 mov dword ptr [rdx+4],r15d
 inc dword ptr [rdx+4]
 mov byte ptr [rdx+1],0
 mov word ptr [rdx+2],0
.Lfm_advance:
 inc r15d
 jmp .Lfm_latch
.Lfm_next_fn:
 inc r12d
 jmp .Lfm_fn
.Lfm_done:
 ret

/* R78: typed affine recurrence bricks, release 1.
 * Algebraic form:   accumulator += coefficient * induction + offset
 * Commutative ADD/MUL operands are normalized by operand identity instead
 * of source-text order. Inputs are independently typed and guarded.
 * This is a conservative algebraic DAG recognizer for one canonical loop
 * shape, not a general symbolic simplifier or unrestricted scalar evolution.
 * Canonical zero-based modular unit-stride induction is provably rewritten as
 *   coefficient * triangular(bound) + bound * offset (mod 2^width).
 * Invariant term bound*offset is precomputed in the unused induction-zero
 * slot, and index initialization is redirected to the accumulator's zero.
 * No IR-size growth, ABI changes, traps, or extra runtime dependencies.
 * All matches are verified again by the typed SSA verifier. */
fold_affine_polynomial:
 cmp dword ptr [rip+typed_mode],1
 jne .Lap_done
 xor r12d,r12d
.Lap_fn:
 cmp r12d,dword ptr [rip+nf]
 jae .Lap_done
 lea rdx,[rip+argc]
 cmp dword ptr [rdx+r12*4],3
 jb .Lap_next_fn
 lea rdx,[rip+fstart]
 mov r13d,dword ptr [rdx+r12*4]
 lea rdx,[rip+fend]
 mov r14d,dword ptr [rdx+r12*4]
 lea eax,[r13+15]
 cmp eax,r14d
 jae .Lap_next_fn
 lea r15d,[r13+4]
 /* Prefix: two typed zero values, each copied into a mutable local. */
 mov eax,r13d
 call rec
 cmp byte ptr [rdx],1
 jne .Lap_next_fn
 cmp dword ptr [rdx+4],0
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ap_zero_sum],eax
 lea eax,[r13+1]
 call rec
 cmp byte ptr [rdx],11
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ap_zero_sum]
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ap_sum],eax
 lea eax,[r13+2]
 call rec
 cmp byte ptr [rdx],1
 jne .Lap_next_fn
 cmp dword ptr [rdx+4],0
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ap_zero_index],eax
 lea eax,[r13+3]
 call rec
 cmp byte ptr [rdx],11
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ap_zero_index]
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ap_index],eax
 /* Original loop guard, including the negative signed zero-trip case. */
 mov eax,r15d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,12
 je .Lap_cmp
 cmp ecx,26
 je .Lap_cmp
 cmp ecx,34
 jne .Lap_next_fn
.Lap_cmp:
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ap_index]
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+3]
 mov dword ptr [rip+ap_bound],eax
 lea rdx,[rip+argc]
 cmp eax,dword ptr [rdx+r12*4]
 jae .Lap_next_fn
 mov eax,r15d
 call rec
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ap_condition],eax
 lea eax,[r15+1]
 call rec
 cmp byte ptr [rdx],8
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ap_condition]
 jne .Lap_next_fn
 mov eax,dword ptr [rdx+4]
 lea ecx,[r15+10]
 cmp eax,ecx
 jne .Lap_next_fn
 /* Algebra brick 1: coefficient * index in either operand order. */
 lea eax,[r15+2]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,4
 je .Lap_mul
 cmp ecx,25
 jne .Lap_next_fn
.Lap_mul:
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ap_product],eax
 movzx eax,byte ptr [rdx+2]
 movzx esi,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+ap_index]
 je .Lap_coeff_second
 cmp esi,dword ptr [rip+ap_index]
 jne .Lap_next_fn
 mov dword ptr [rip+ap_coefficient],eax
 jmp .Lap_coeff_valid
.Lap_coeff_second:
 mov dword ptr [rip+ap_coefficient],esi
.Lap_coeff_valid:
 mov eax,dword ptr [rip+ap_coefficient]
 lea rdx,[rip+argc]
 cmp eax,dword ptr [rdx+r12*4]
 jae .Lap_next_fn
 /* Algebra brick 2: product + offset in either order. */
 lea eax,[r15+3]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lap_add
 cmp ecx,15
 jne .Lap_next_fn
.Lap_add:
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ap_affine],eax
 movzx eax,byte ptr [rdx+2]
 movzx esi,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+ap_product]
 je .Lap_offset_second
 cmp esi,dword ptr [rip+ap_product]
 jne .Lap_next_fn
 mov dword ptr [rip+ap_offset],eax
 jmp .Lap_offset_valid
.Lap_offset_second:
 mov dword ptr [rip+ap_offset],esi
.Lap_offset_valid:
 mov eax,dword ptr [rip+ap_offset]
 lea rdx,[rip+argc]
 cmp eax,dword ptr [rdx+r12*4]
 jae .Lap_next_fn
 /* Algebra brick 3: accumulator + affine term (both orders). */
 lea eax,[r15+4]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lap_sumadd
 cmp ecx,15
 jne .Lap_next_fn
.Lap_sumadd:
 movzx eax,byte ptr [rdx+2]
 movzx esi,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+ap_sum]
 jne .Lap_reverse_sum
 cmp esi,dword ptr [rip+ap_affine]
 jne .Lap_next_fn
 jmp .Lap_sumadd_valid
.Lap_reverse_sum:
 cmp esi,dword ptr [rip+ap_sum]
 jne .Lap_next_fn
 cmp eax,dword ptr [rip+ap_affine]
 jne .Lap_next_fn
.Lap_sumadd_valid:
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ap_sumtmp],eax
 lea eax,[r15+5]
 call rec
 cmp byte ptr [rdx],11
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+ap_sum]
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ap_sumtmp]
 jne .Lap_next_fn
 /* Unit step is observed, not assumed. */
 lea eax,[r15+6]
 call rec
 cmp byte ptr [rdx],1
 jne .Lap_next_fn
 cmp dword ptr [rdx+4],1
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ap_one],eax
 lea eax,[r15+7]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lap_step
 cmp ecx,15
 jne .Lap_next_fn
.Lap_step:
 movzx eax,byte ptr [rdx+2]
 movzx esi,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+ap_index]
 jne .Lap_step_reverse
 cmp esi,dword ptr [rip+ap_one]
 jne .Lap_next_fn
 jmp .Lap_step_valid
.Lap_step_reverse:
 cmp esi,dword ptr [rip+ap_index]
 jne .Lap_next_fn
 cmp eax,dword ptr [rip+ap_one]
 jne .Lap_next_fn
.Lap_step_valid:
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ap_step],eax
 lea eax,[r15+8]
 call rec
 cmp byte ptr [rdx],11
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+ap_index]
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ap_step]
 jne .Lap_next_fn
 lea eax,[r15+9]
 call rec
 cmp byte ptr [rdx],7
 jne .Lap_next_fn
 mov eax,dword ptr [rdx+4]
 cmp eax,r15d
 jne .Lap_next_fn
 lea eax,[r15+10]
 call rec
 cmp byte ptr [rdx],6
 jne .Lap_next_fn
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+ap_sum]
 jne .Lap_next_fn
 /* All rewritten byte registers, both formal coefficients, and the bound
  * must have precisely the same integer width and signedness. */
 mov rdi,qword ptr [rip+typed_maps]
 mov ecx,r12d
 shl ecx,8
 mov eax,dword ptr [rip+ap_bound]
 add eax,ecx
 movzx esi,byte ptr [rdi+rax]
 cmp esi,1
 je .Lap_type32
 cmp esi,4
 je .Lap_type32
 cmp esi,2
 je .Lap_type64
 cmp esi,3
 jne .Lap_next_fn
.Lap_type64:
 mov dword ptr [rip+ap_subop],3
 mov dword ptr [rip+ap_orop],29
 mov dword ptr [rip+ap_mulop],25
 mov dword ptr [rip+ap_addop],2
 mov dword ptr [rip+ap_shiftop],31
 cmp esi,3
 jne .Lap_type_ready
 mov dword ptr [rip+ap_shiftop],35
 jmp .Lap_type_ready
.Lap_type32:
 mov dword ptr [rip+ap_subop],16
 mov dword ptr [rip+ap_orop],21
 mov dword ptr [rip+ap_mulop],4
 mov dword ptr [rip+ap_addop],15
 mov dword ptr [rip+ap_shiftop],23
 cmp esi,4
 jne .Lap_type_ready
 mov dword ptr [rip+ap_shiftop],38
.Lap_type_ready:
 mov dword ptr [rip+ap_tag],esi
 xor r8d,r8d
 lea rbx,[rip+ap_zero_sum]
.Lap_type_loop:
 cmp r8d,13
 jae .Lap_distinct
 cmp r8d,4     /* comparison result is boolean, not the scalar width */
 je .Lap_type_advance
 mov eax,dword ptr [rbx+r8*4]
 add eax,ecx
 movzx eax,byte ptr [rdi+rax]
 cmp eax,dword ptr [rip+ap_tag]
 jne .Lap_next_fn
.Lap_type_advance:
 inc r8d
 jmp .Lap_type_loop
.Lap_distinct:
 /* No aliasing between locals/temps, bound and coefficients; otherwise a
  * scratch register may overwrite a live input in the closed-form code. */
 xor r8d,r8d
 lea rbx,[rip+ap_zero_sum]
.Lap_uniq_outer:
 cmp r8d,10
 jae .Lap_scan
 mov eax,dword ptr [rbx+r8*4]
 cmp eax,dword ptr [rip+ap_bound]
 je .Lap_next_fn
 cmp eax,dword ptr [rip+ap_coefficient]
 je .Lap_next_fn
 cmp eax,dword ptr [rip+ap_offset]
 je .Lap_next_fn
 mov r9d,r8d
 inc r9d
.Lap_uniq_inner:
 cmp r9d,10
 jae .Lap_uniq_next
 cmp eax,dword ptr [rbx+r9*4]
 je .Lap_next_fn
 inc r9d
 jmp .Lap_uniq_inner
.Lap_uniq_next:
 inc r8d
 jmp .Lap_uniq_outer
.Lap_scan:
 /* Scan for external branch entry, calls/effects, formal writes, and
  * references to the displaced index-zero scratch after initialization. */
 mov ebx,r13d
.Lap_scan_next:
 cmp ebx,r14d
 jae .Lap_commit
 mov eax,ebx
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,5
 je .Lap_next_fn
 cmp ecx,7
 je .Lap_branch
 cmp ecx,8
 je .Lap_branch
 cmp ecx,6
 je .Lap_scan_inc
 /* Ignore post-return unreachable cleanup only if CONST. */
 lea eax,[r15+10]
 cmp ebx,eax
 jbe .Lap_check_write
 cmp ecx,1
 jne .Lap_next_fn
 jmp .Lap_scan_inc
.Lap_check_write:
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+ap_bound]
 je .Lap_next_fn
 cmp eax,dword ptr [rip+ap_coefficient]
 je .Lap_next_fn
 cmp eax,dword ptr [rip+ap_offset]
 je .Lap_next_fn
 lea eax,[r13+3]
 cmp ebx,eax
 je .Lap_scan_inc /* original index-zero MOV is deliberately rewired */
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ap_zero_index]
 je .Lap_next_fn
 movzx eax,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+ap_zero_index]
 je .Lap_next_fn
 jmp .Lap_scan_inc
.Lap_branch:
 lea eax,[r15+1]
 cmp ebx,eax
 je .Lap_chk_cond
 lea eax,[r15+9]
 cmp ebx,eax
 jne .Lap_next_fn
 cmp ecx,7
 jne .Lap_next_fn
 mov eax,dword ptr [rdx+4]
 cmp eax,r15d
 jne .Lap_next_fn
 jmp .Lap_scan_inc
.Lap_chk_cond:
 cmp ecx,8
 jne .Lap_next_fn
 mov eax,dword ptr [rdx+4]
 lea esi,[r15+10]
 cmp eax,esi
 jne .Lap_next_fn
.Lap_scan_inc:
 inc ebx
 jmp .Lap_scan_next
.Lap_commit:
 /* Move invariant bound*offset into the original zero-index definition.
  * Index initialization now copies the sum-zero register, preserving 0. */
 lea eax,[r13+2]
 call rec
 mov al,byte ptr [rip+ap_mulop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ap_bound]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ap_offset]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r13+3]
 call rec
 mov al,byte ptr [rip+ap_zero_sum]
 mov byte ptr [rdx+2],al
 /* Body: one, n-1, (n-1)|1, n>>1, triangular, coeff*triangle,
  * plus offset*n and one jump to the exact original exit. */
 lea eax,[r15+2]
 call rec
 mov byte ptr [rdx],1
 mov al,byte ptr [rip+ap_product]
 mov byte ptr [rdx+1],al
 mov word ptr [rdx+2],0
 mov dword ptr [rdx+4],1
 lea eax,[r15+3]
 call rec
 mov al,byte ptr [rip+ap_subop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ap_affine]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+ap_bound]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ap_product]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+4]
 call rec
 mov al,byte ptr [rip+ap_orop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ap_sumtmp]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+ap_affine]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ap_product]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+5]
 call rec
 mov al,byte ptr [rip+ap_shiftop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ap_one]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+ap_bound]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ap_product]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+6]
 call rec
 mov al,byte ptr [rip+ap_mulop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ap_step]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+ap_one]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ap_sumtmp]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+7]
 call rec
 mov al,byte ptr [rip+ap_mulop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ap_sum]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+ap_step]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ap_coefficient]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+8]
 call rec
 mov al,byte ptr [rip+ap_addop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ap_sum]
 mov byte ptr [rdx+1],al
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ap_zero_index]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+9]
 call rec
 mov byte ptr [rdx],7
 mov word ptr [rdx+1],0
 mov byte ptr [rdx+3],0
 lea eax,[r15+10]
 mov dword ptr [rdx+4],eax
.Lap_next_fn:
 inc r12d
 jmp .Lap_fn
.Lap_done:
 ret

/* R78 additive algebra bricks: A*i and i+B with commutative operands.
 * Shares the modular triangular recurrence proof and the original exit
 * guard with the three-term affine pass. Each candidate must pass the
 * full typed HIR scan, immutable-formal test and CFG edge proof. */
fold_affine_short:
 cmp dword ptr [rip+typed_mode],1
 jne .Lsp_done
 xor r12d,r12d
.Lsp_fn:
 cmp r12d,dword ptr [rip+nf]
 jae .Lsp_done
 lea rdx,[rip+argc]
 cmp dword ptr [rdx+r12*4],2
 jb .Lsp_next
 lea rdx,[rip+fstart]
 mov r13d,dword ptr [rdx+r12*4]
 lea rdx,[rip+fend]
 mov r14d,dword ptr [rdx+r12*4]
 lea eax,[r13+14]
 cmp eax,r14d
 jae .Lsp_next
 lea r15d,[r13+4]
 mov eax,r13d
 call rec
 cmp byte ptr [rdx],1
 jne .Lsp_next
 cmp dword ptr [rdx+4],0
 jne .Lsp_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+sp_zero_sum],eax
 lea eax,[r13+1]
 call rec
 cmp byte ptr [rdx],11
 jne .Lsp_next
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+sp_zero_sum]
 jne .Lsp_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+sp_sum],eax
 lea eax,[r13+2]
 call rec
 cmp byte ptr [rdx],1
 jne .Lsp_next
 cmp dword ptr [rdx+4],0
 jne .Lsp_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+sp_zero_index],eax
 lea eax,[r13+3]
 call rec
 cmp byte ptr [rdx],11
 jne .Lsp_next
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+sp_zero_index]
 jne .Lsp_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+sp_index],eax
 mov eax,r15d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,12
 je .Lsp_cond
 cmp ecx,26
 je .Lsp_cond
 cmp ecx,34
 jne .Lsp_next
.Lsp_cond:
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+sp_index]
 jne .Lsp_next
 movzx eax,byte ptr [rdx+3]
 mov dword ptr [rip+sp_bound],eax
 lea rdx,[rip+argc]
 cmp eax,dword ptr [rdx+r12*4]
 jae .Lsp_next
 mov eax,r15d
 call rec
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+sp_condition],eax
 lea eax,[r15+1]
 call rec
 cmp byte ptr [rdx],8
 jne .Lsp_next
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+sp_condition]
 jne .Lsp_next
 mov eax,dword ptr [rdx+4]
 lea ecx,[r15+9]
 cmp eax,ecx
 jne .Lsp_next
 /* Match one pure modular term, either coefficient*index or index+offset.
  * Same typed arithmetic brick; only the final algebra differs. */
 lea eax,[r15+2]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,4
 je .Lsp_mul
 cmp ecx,25
 je .Lsp_mul
 cmp ecx,2
 je .Lsp_add
 cmp ecx,15
 jne .Lsp_next
.Lsp_add:
 mov dword ptr [rip+sp_kind],2
 jmp .Lsp_term
.Lsp_mul:
 mov dword ptr [rip+sp_kind],1
.Lsp_term:
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+sp_term],eax
 movzx eax,byte ptr [rdx+2]
 movzx esi,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+sp_index]
 je .Lsp_formal_second
 cmp esi,dword ptr [rip+sp_index]
 jne .Lsp_next
 mov dword ptr [rip+sp_formal],eax
 jmp .Lsp_formal_check
.Lsp_formal_second:
 mov dword ptr [rip+sp_formal],esi
.Lsp_formal_check:
 mov eax,dword ptr [rip+sp_formal]
 lea rdx,[rip+argc]
 cmp eax,dword ptr [rdx+r12*4]
 jae .Lsp_next
 lea eax,[r15+3]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lsp_sumadd
 cmp ecx,15
 jne .Lsp_next
.Lsp_sumadd:
 movzx eax,byte ptr [rdx+2]
 movzx esi,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+sp_sum]
 jne .Lsp_rev
 cmp esi,dword ptr [rip+sp_term]
 jne .Lsp_next
 jmp .Lsp_sumadd_ok
.Lsp_rev:
 cmp esi,dword ptr [rip+sp_sum]
 jne .Lsp_next
 cmp eax,dword ptr [rip+sp_term]
 jne .Lsp_next
.Lsp_sumadd_ok:
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+sp_sumtemp],eax
 lea eax,[r15+4]
 call rec
 cmp byte ptr [rdx],11
 jne .Lsp_next
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+sp_sum]
 jne .Lsp_next
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+sp_sumtemp]
 jne .Lsp_next
 lea eax,[r15+5]
 call rec
 cmp byte ptr [rdx],1
 jne .Lsp_next
 cmp dword ptr [rdx+4],1
 jne .Lsp_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+sp_one],eax
 lea eax,[r15+6]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lsp_step
 cmp ecx,15
 jne .Lsp_next
.Lsp_step:
 movzx eax,byte ptr [rdx+2]
 movzx esi,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+sp_index]
 jne .Lsp_step_reverse
 cmp esi,dword ptr [rip+sp_one]
 jne .Lsp_next
 jmp .Lsp_step_ok
.Lsp_step_reverse:
 cmp esi,dword ptr [rip+sp_index]
 jne .Lsp_next
 cmp eax,dword ptr [rip+sp_one]
 jne .Lsp_next
.Lsp_step_ok:
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+sp_step],eax
 lea eax,[r15+7]
 call rec
 cmp byte ptr [rdx],11
 jne .Lsp_next
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+sp_index]
 jne .Lsp_next
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+sp_step]
 jne .Lsp_next
 lea eax,[r15+8]
 call rec
 cmp byte ptr [rdx],7
 jne .Lsp_next
 mov eax,dword ptr [rdx+4]
 cmp eax,r15d
 jne .Lsp_next
 lea eax,[r15+9]
 call rec
 cmp byte ptr [rdx],6
 jne .Lsp_next
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+sp_sum]
 jne .Lsp_next
 /* Same-width signed/unsigned type check for *every* arithmetic register;
  * the boolean comparison destination is deliberately excluded. */
 mov rdi,qword ptr [rip+typed_maps]
 mov ecx,r12d
 shl ecx,8
 mov eax,dword ptr [rip+sp_bound]
 add eax,ecx
 movzx esi,byte ptr [rdi+rax]
 cmp esi,1
 je .Lsp_type32
 cmp esi,4
 je .Lsp_type32
 cmp esi,2
 je .Lsp_type64
 cmp esi,3
 jne .Lsp_next
.Lsp_type64:
 mov dword ptr [rip+sp_subop],3
 mov dword ptr [rip+sp_orop],29
 mov dword ptr [rip+sp_mulop],25
 mov dword ptr [rip+sp_addop],2
 mov dword ptr [rip+sp_shiftop],31
 cmp esi,3
 jne .Lsp_type_ready
 mov dword ptr [rip+sp_shiftop],35
 jmp .Lsp_type_ready
.Lsp_type32:
 mov dword ptr [rip+sp_subop],16
 mov dword ptr [rip+sp_orop],21
 mov dword ptr [rip+sp_mulop],4
 mov dword ptr [rip+sp_addop],15
 mov dword ptr [rip+sp_shiftop],23
 cmp esi,4
 jne .Lsp_type_ready
 mov dword ptr [rip+sp_shiftop],38
.Lsp_type_ready:
 mov dword ptr [rip+sp_tag],esi
 lea rbx,[rip+sp_zero_sum]
 xor r8d,r8d
.Lsp_type_loop:
 cmp r8d,11
 jae .Lsp_unique
 cmp r8d,4
 je .Lsp_type_advance
 mov eax,dword ptr [rbx+r8*4]
 add eax,ecx
 movzx eax,byte ptr [rdi+rax]
 cmp eax,dword ptr [rip+sp_tag]
 jne .Lsp_next
.Lsp_type_advance:
 inc r8d
 jmp .Lsp_type_loop
.Lsp_unique:
 xor r8d,r8d
.Lsp_uni_outer:
 cmp r8d,9
 jae .Lsp_edges
 mov eax,dword ptr [rbx+r8*4]
 cmp eax,dword ptr [rip+sp_bound]
 je .Lsp_next
 cmp eax,dword ptr [rip+sp_formal]
 je .Lsp_next
 mov r9d,r8d
 inc r9d
.Lsp_uni_inner:
 cmp r9d,9
 jae .Lsp_uni_advance
 cmp eax,dword ptr [rbx+r9*4]
 je .Lsp_next
 inc r9d
 jmp .Lsp_uni_inner
.Lsp_uni_advance:
 inc r8d
 jmp .Lsp_uni_outer
.Lsp_edges:
 mov ebx,r13d
.Lsp_scan:
 cmp ebx,r14d
 jae .Lsp_commit
 mov eax,ebx
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,5
 je .Lsp_next
 cmp ecx,7
 je .Lsp_branch
 cmp ecx,8
 je .Lsp_branch
 cmp ecx,6
 je .Lsp_incr
 lea eax,[r15+9]
 cmp ebx,eax
 jbe .Lsp_write
 cmp ecx,1
 jne .Lsp_next
 jmp .Lsp_incr
.Lsp_write:
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+sp_bound]
 je .Lsp_next
 cmp eax,dword ptr [rip+sp_formal]
 je .Lsp_next
 lea eax,[r13+3]
 cmp ebx,eax
 je .Lsp_incr
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+sp_zero_index]
 je .Lsp_next
 movzx eax,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+sp_zero_index]
 je .Lsp_next
 jmp .Lsp_incr
.Lsp_branch:
 lea eax,[r15+1]
 cmp ebx,eax
 je .Lsp_bcond
 lea eax,[r15+8]
 cmp ebx,eax
 jne .Lsp_next
 cmp ecx,7
 jne .Lsp_next
 mov eax,dword ptr [rdx+4]
 cmp eax,r15d
 jne .Lsp_next
 jmp .Lsp_incr
.Lsp_bcond:
 cmp ecx,8
 jne .Lsp_next
 mov eax,dword ptr [rdx+4]
 lea esi,[r15+9]
 cmp eax,esi
 jne .Lsp_next
.Lsp_incr:
 inc ebx
 jmp .Lsp_scan
.Lsp_commit:
 cmp dword ptr [rip+sp_kind],2
 jne .Lsp_body
 /* Preserve the zero induction variable while using the redundant index
  * constant slot to compute the invariant n*offset. */
 lea eax,[r13+2]
 call rec
 mov al,byte ptr [rip+sp_mulop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+sp_bound]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+sp_formal]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r13+3]
 call rec
 mov al,byte ptr [rip+sp_zero_sum]
 mov byte ptr [rdx+2],al
.Lsp_body:
 lea eax,[r15+2]
 call rec
 mov byte ptr [rdx],1
 mov al,byte ptr [rip+sp_term]
 mov byte ptr [rdx+1],al
 mov word ptr [rdx+2],0
 mov dword ptr [rdx+4],1
 lea eax,[r15+3]
 call rec
 mov al,byte ptr [rip+sp_subop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+sp_sumtemp]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+sp_bound]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+sp_term]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+4]
 call rec
 mov al,byte ptr [rip+sp_orop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+sp_sum]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+sp_sumtemp]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+sp_term]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+5]
 call rec
 mov al,byte ptr [rip+sp_shiftop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+sp_one]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+sp_bound]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+sp_term]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+6]
 call rec
 mov al,byte ptr [rip+sp_mulop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+sp_step]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+sp_one]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+sp_sum]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+7]
 call rec
 mov al,byte ptr [rip+sp_mulop]
 cmp dword ptr [rip+sp_kind],1
 je .Lsp_last
 mov al,byte ptr [rip+sp_addop]
.Lsp_last:
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+sp_sum]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+sp_step]
 mov byte ptr [rdx+2],al
 mov eax,dword ptr [rip+sp_formal]
 cmp dword ptr [rip+sp_kind],1
 je .Lsp_lastarg
 mov eax,dword ptr [rip+sp_zero_index]
.Lsp_lastarg:
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 lea eax,[r15+8]
 call rec
 mov byte ptr [rdx],7
 mov word ptr [rdx+1],0
 mov byte ptr [rdx+3],0
 lea eax,[r15+9]
 mov dword ptr [rdx+4],eax
.Lsp_next:
 inc r12d
 jmp .Lsp_fn
.Lsp_done:
 ret

/* R77: exact scalar-evolution fold of canonical modular index sums.
 *    var sum := 0; var i := 0
 *    while i < n { sum += i; i += 1 }; ret sum
 * n is a same-width, never-assigned formal, and only the original loop
 * guard can enter its body.  Both zero-trip behavior and sign are preserved.
 * For n > 0, sum = (n >> 1) * ((n - 1) | 1) mod 2^width.
 * The division-by-two happens before multiplication: unlike n*(n-1)>>1,
 * this remains exact even when the final modular multiplication overflows.
 * Reuse six body record slots, existing typed registers, and the original
 * guard; no new IR, arithmetic traps, allocator dependency, or ABI changes.
 * Failed matches leave the original typed HIR byte-for-byte intact. */
fold_affine_index_sum:
 cmp dword ptr [rip+typed_mode],1
 jne .Lai_done
 xor r12d,r12d
.Lai_function:
 cmp r12d,dword ptr [rip+nf]
 jae .Lai_done
 lea rdx,[rip+fstart]
 mov r13d,dword ptr [rdx+r12*4]
 lea rdx,[rip+fend]
 mov r14d,dword ptr [rdx+r12*4]
 /* Four initialization records, one comparison, one branch, five body
  * operations, one backedge, and one result return are mandatory. */
 lea eax,[r13+13]
 cmp eax,r14d
 jae .Lai_next
 lea eax,[r13+4]
 mov dword ptr [rip+ai_head],eax
 lea eax,[r13+12]
 mov dword ptr [rip+ai_exit],eax
 /* Two distinct zero-valued locals, each initialized once. */
 mov eax,r13d
 call rec
 cmp byte ptr [rdx],1
 jne .Lai_next
 cmp dword ptr [rdx+4],0
 jne .Lai_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ai_sum_zero],eax
 mov eax,r13d
 inc eax
 call rec
 cmp byte ptr [rdx],11
 jne .Lai_next
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ai_sum_zero]
 jne .Lai_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ai_sum],eax
 mov eax,r13d
 add eax,2
 call rec
 cmp byte ptr [rdx],1
 jne .Lai_next
 cmp dword ptr [rdx+4],0
 jne .Lai_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ai_index_zero],eax
 mov eax,r13d
 add eax,3
 call rec
 cmp byte ptr [rdx],11
 jne .Lai_next
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ai_index_zero]
 jne .Lai_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ai_index],eax
 cmp eax,dword ptr [rip+ai_sum]
 je .Lai_next
 /* Same-width index < direct immutable formal. */
 mov eax,dword ptr [rip+ai_head]
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,12
 je .Lai_cmp_ok
 cmp ecx,26
 je .Lai_cmp_ok
 cmp ecx,34
 jne .Lai_next
.Lai_cmp_ok:
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ai_index]
 jne .Lai_next
 movzx eax,byte ptr [rdx+3]
 mov dword ptr [rip+ai_bound],eax
 lea rdx,[rip+argc]
 cmp eax,dword ptr [rdx+r12*4]
 jae .Lai_next
 cmp eax,dword ptr [rip+ai_sum]
 je .Lai_next
 cmp eax,dword ptr [rip+ai_index]
 je .Lai_next
 mov eax,dword ptr [rip+ai_head]
 call rec
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ai_cond],eax
 mov eax,dword ptr [rip+ai_head]
 inc eax
 call rec
 cmp byte ptr [rdx],8
 jne .Lai_next
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ai_cond]
 jne .Lai_next
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+ai_exit]
 jne .Lai_next
 /* Body must be sum += index; index += 1, with no other effects. */
 mov eax,dword ptr [rip+ai_head]
 add eax,2
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lai_sum_op
 cmp ecx,15
 jne .Lai_next
.Lai_sum_op:
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ai_sum]
 jne .Lai_next
 movzx eax,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+ai_index]
 jne .Lai_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ai_tmp],eax
 mov eax,dword ptr [rip+ai_head]
 add eax,3
 call rec
 cmp byte ptr [rdx],11
 jne .Lai_next
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+ai_sum]
 jne .Lai_next
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ai_tmp]
 jne .Lai_next
 mov eax,dword ptr [rip+ai_head]
 add eax,4
 call rec
 cmp byte ptr [rdx],1
 jne .Lai_next
 cmp dword ptr [rdx+4],1
 jne .Lai_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ai_one],eax
 mov eax,dword ptr [rip+ai_head]
 add eax,5
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lai_step_op
 cmp ecx,15
 jne .Lai_next
.Lai_step_op:
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ai_index]
 jne .Lai_next
 movzx eax,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+ai_one]
 jne .Lai_next
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ai_step],eax
 mov eax,dword ptr [rip+ai_head]
 add eax,6
 call rec
 cmp byte ptr [rdx],11
 jne .Lai_next
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+ai_index]
 jne .Lai_next
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+ai_step]
 jne .Lai_next
 mov eax,dword ptr [rip+ai_head]
 add eax,7
 call rec
 cmp byte ptr [rdx],7
 jne .Lai_next
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+ai_head]
 jne .Lai_next
 mov eax,dword ptr [rip+ai_exit]
 call rec
 cmp byte ptr [rdx],6
 jne .Lai_next
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+ai_sum]
 jne .Lai_next
 /* HIR register typing: all reused registers must have exactly the
  * type of the formal bound; this includes the moved shift-count value. */
 mov rdi,qword ptr [rip+typed_maps]
 mov ecx,r12d
 shl ecx,8
 mov eax,dword ptr [rip+ai_bound]
 add eax,ecx
 movzx esi,byte ptr [rdi+rax]
 cmp esi,1
 je .Lai_width32
 cmp esi,4
 je .Lai_width32
 cmp esi,2
 je .Lai_width64
 cmp esi,3
 jne .Lai_next
.Lai_width64:
 mov dword ptr [rip+ai_subop],3
 mov dword ptr [rip+ai_orop],29
 mov dword ptr [rip+ai_mulop],25
 mov dword ptr [rip+ai_shiftop],31 /* arithmetic right shift */
 cmp esi,3
 jne .Lai_types
 mov dword ptr [rip+ai_shiftop],35 /* unsigned right shift */
 jmp .Lai_types
.Lai_width32:
 mov dword ptr [rip+ai_subop],16
 mov dword ptr [rip+ai_orop],21
 mov dword ptr [rip+ai_mulop],4
 mov dword ptr [rip+ai_shiftop],23
 cmp esi,4
 jne .Lai_types
 mov dword ptr [rip+ai_shiftop],38
.Lai_types:
 mov dword ptr [rip+ai_tag],esi
 lea rbx,[rip+ai_sum]
 xor r8d,r8d
.Lai_types_loop:
 cmp r8d,5
 jae .Lai_distinct
 mov eax,dword ptr [rbx+r8*4]
 cmp eax,dword ptr [rip+ai_bound]
 je .Lai_next
 add eax,ecx
 movzx eax,byte ptr [rdi+rax]
 cmp eax,dword ptr [rip+ai_tag]
 jne .Lai_next
 inc r8d
 jmp .Lai_types_loop
.Lai_distinct:
 /* ai_sum, ai_index, ai_tmp, ai_one, ai_step are laid out contiguously
  * below. Avoid clobbering either source zero or the condition. */
 lea rbx,[rip+ai_sum]
 mov r9d,dword ptr [rip+ai_bound]
 mov r10d,dword ptr [rip+ai_sum_zero]
 mov r11d,dword ptr [rip+ai_index_zero]
 mov edi,dword ptr [rip+ai_cond]
 xor r8d,r8d
.Lai_distinct_outer:
 cmp r8d,5
 jae .Lai_edges
 mov eax,dword ptr [rbx+r8*4]
 cmp eax,r9d
 je .Lai_next
 cmp eax,r10d
 je .Lai_next
 cmp eax,r11d
 je .Lai_next
 cmp eax,edi
 je .Lai_next
 mov esi,r8d
 inc esi
.Lai_distinct_inner:
 cmp esi,5
 jae .Lai_distinct_next
 cmp eax,dword ptr [rbx+rsi*4]
 je .Lai_next
 inc esi
 jmp .Lai_distinct_inner
.Lai_distinct_next:
 inc r8d
 jmp .Lai_distinct_outer
.Lai_edges:
 /* Reject any noncanonical explicit branch in this function and any
  * write to n. Unreachable cleanup CONST+RET records are harmless. */
 mov ebx,r13d
.Lai_edge_scan:
 cmp ebx,r14d
 jae .Lai_commit
 mov eax,ebx
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,7
 je .Lai_branch
 cmp ecx,8
 je .Lai_branch
 cmp ecx,6
 je .Lai_edge_next
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+ai_bound]
 je .Lai_next
 jmp .Lai_edge_next
.Lai_branch:
 mov eax,dword ptr [rip+ai_head]
 inc eax
 cmp ebx,eax
 je .Lai_expected_cond
 mov eax,dword ptr [rip+ai_head]
 add eax,7
 cmp ebx,eax
 jne .Lai_next
 cmp ecx,7
 jne .Lai_next
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+ai_head]
 jne .Lai_next
 jmp .Lai_edge_next
.Lai_expected_cond:
 cmp ecx,8
 jne .Lai_next
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+ai_exit]
 jne .Lai_next
.Lai_edge_next:
 inc ebx
 jmp .Lai_edge_scan
.Lai_commit:
 /* Six slots: CONST 1; SUB bound-1; OR with 1; SHIFT bound>>1;
  * MUL pair; JMP the original return. Never evaluate on zero-trip. */
 mov eax,dword ptr [rip+ai_head]
 add eax,2
 call rec
 mov byte ptr [rdx],1
 mov al,byte ptr [rip+ai_tmp]
 mov byte ptr [rdx+1],al
 mov word ptr [rdx+2],0
 mov dword ptr [rdx+4],1
 mov eax,dword ptr [rip+ai_head]
 add eax,3
 call rec
 mov al,byte ptr [rip+ai_subop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ai_step]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+ai_bound]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ai_tmp]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 mov eax,dword ptr [rip+ai_head]
 add eax,4
 call rec
 mov al,byte ptr [rip+ai_orop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ai_step]
 mov byte ptr [rdx+1],al
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ai_tmp]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 mov eax,dword ptr [rip+ai_head]
 add eax,5
 call rec
 mov al,byte ptr [rip+ai_shiftop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ai_tmp]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+ai_bound]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ai_tmp]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 mov eax,dword ptr [rip+ai_head]
 add eax,6
 call rec
 mov al,byte ptr [rip+ai_mulop]
 mov byte ptr [rdx],al
 mov al,byte ptr [rip+ai_sum]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+ai_tmp]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+ai_step]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 mov eax,dword ptr [rip+ai_head]
 add eax,7
 call rec
 mov byte ptr [rdx],7
 mov eax,dword ptr [rip+ai_exit]
 mov dword ptr [rdx+4],eax
 /* Loop latch is head+7; original return is at head+8. */
 mov dword ptr [rdx],7  /* opcode=7, all operands zero */
.Lai_next:
 inc r12d
 jmp .Lai_function
.Lai_done:
 ret

/* R79: composable, type-safe modular algebra bricks.  This is a general
 * straight-line simplifier, independent of source expression shape or loop
 * form: it tracks typed zero/one constants, propagates through same-typed
 * copies, and repeatedly removes algebraic neutral elements.  It resets
 * all facts at every CFG target and at control boundaries (including calls).
 * A read is never discarded unless its register was defined in this basic
 * block or is a function parameter; this preserves uninitialized-read
 * diagnostics on the rejected path. The existing typed HIR and SSA verifier
 * rechecks all output. No floats, trapping operations, new IR or growth. */
simplify_modular_bricks:
 cmp dword ptr [rip+typed_mode],1
 jne .Lab_done
 xor r12d,r12d
.Lab_fn:
 cmp r12d,dword ptr [rip+nf]
 jae .Lab_done
 lea rdx,[rip+fstart]
 mov r14d,dword ptr [rdx+r12*4]
 lea rdx,[rip+fend]
 mov r15d,dword ptr [rdx+r12*4]
 /* Control-flow boundaries and incoming edges invalidate local facts. */
 lea rdi,[rip+ab_barrier]
 mov ecx,512
 xor eax,eax
 rep stosb
 mov r13d,r14d
.Lab_mark:
 cmp r13d,r15d
 jae .Lab_scan_setup
 mov eax,r13d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,7
 je .Lab_mark_edge
 cmp ecx,8
 je .Lab_mark_edge
 cmp ecx,6
 je .Lab_mark_next
 cmp ecx,5
 jne .Lab_mark_advance
.Lab_mark_next:
 lea eax,[r13+1]
 cmp eax,r15d
 jae .Lab_mark_advance
 lea rdi,[rip+ab_barrier]
 mov byte ptr [rdi+rax],1
 jmp .Lab_mark_advance
.Lab_mark_edge:
 mov eax,dword ptr [rdx+4]
 lea rdi,[rip+ab_barrier]
 mov byte ptr [rdi+rax],1
 jmp .Lab_mark_next
.Lab_mark_advance:
 inc r13d
 jmp .Lab_mark
.Lab_scan_setup:
 call ab_reset
 mov r13d,r14d
.Lab_scan:
 cmp r13d,r15d
 jae .Lab_next_fn
 lea rdi,[rip+ab_barrier]
 cmp byte ptr [rdi+r13],0
 je .Lab_get
 call ab_reset
.Lab_get:
 call gb_load                            /* no-op on analysis budget fallback */
 mov eax,r13d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,1
 je .Lab_const
 cmp ecx,11
 je .Lab_copy
 /* Pure modular integer arithmetic and bitwise operations only. */
 cmp ecx,2
 je .Lab_add
 cmp ecx,15
 je .Lab_add
 cmp ecx,3
 je .Lab_sub
 cmp ecx,16
 je .Lab_sub
 cmp ecx,4
 je .Lab_mul
 cmp ecx,25
 je .Lab_mul
 cmp ecx,19
 je .Lab_and
 cmp ecx,27
 je .Lab_and
 cmp ecx,20
 je .Lab_xor
 cmp ecx,28
 je .Lab_xor
 cmp ecx,21
 je .Lab_or
 cmp ecx,29
 je .Lab_or
 /* Other operations may define destinations but have no value fact. */
 cmp ecx,6
 je .Lab_advance
 cmp ecx,7
 je .Lab_advance
 cmp ecx,8
 je .Lab_advance
 movzx eax,byte ptr [rdx+1]
 jmp .Lab_unknown
.Lab_const:
 movzx eax,byte ptr [rdx+1]
 mov ecx,dword ptr [rdx+4]
 cmp ecx,1
 ja .Lab_unknown
 lea rdi,[rip+ab_known]
 inc ecx                             /* 1=zero, 2=one, 0=unknown */
 mov byte ptr [rdi+rax],cl
 jmp .Lab_record_seen
.Lab_copy:
 movzx eax,byte ptr [rdx+1]
 movzx ecx,byte ptr [rdx+2]
 mov rdi,qword ptr [rip+typed_maps]
 mov ebx,r12d
 shl ebx,8
 add rdi,rbx
 mov bl,byte ptr [rdi+rcx]
 cmp bl,byte ptr [rdi+rax]        /* checked casts are NOT fact copies */
 jne .Lab_unknown
 lea rdi,[rip+ab_known]
 mov cl,byte ptr [rdi+rcx]
 mov byte ptr [rdi+rax],cl
 jmp .Lab_record_seen
.Lab_add:
 mov dword ptr [rip+ab_kind],1
 jmp .Lab_bin
.Lab_sub:
 mov dword ptr [rip+ab_kind],2
 jmp .Lab_bin
.Lab_mul:
 mov dword ptr [rip+ab_kind],3
 jmp .Lab_bin
.Lab_and:
 mov dword ptr [rip+ab_kind],4
 jmp .Lab_bin
.Lab_xor:
 mov dword ptr [rip+ab_kind],5
 jmp .Lab_bin
.Lab_or:
 mov dword ptr [rip+ab_kind],6
.Lab_bin:
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ab_dest],eax
 movzx eax,byte ptr [rdx+2]
 mov dword ptr [rip+ab_a],eax
 movzx eax,byte ptr [rdx+3]
 mov dword ptr [rip+ab_b],eax
 lea rdi,[rip+ab_known]
 mov eax,dword ptr [rip+ab_a]
 movzx ecx,byte ptr [rdi+rax]
 mov dword ptr [rip+ab_ka],ecx
 mov eax,dword ptr [rip+ab_b]
 movzx ecx,byte ptr [rdi+rax]
 mov dword ptr [rip+ab_kb],ecx
 /* A zero/one brick is sufficient for the identity rules. */
 mov eax,dword ptr [rip+ab_kind]
 cmp eax,1
 je .Lab_add_rule
 cmp eax,2
 je .Lab_sub_rule
 cmp eax,3
 je .Lab_mul_rule
 cmp eax,4
 je .Lab_and_rule
 cmp eax,5
 je .Lab_xor_rule
 /* OR: x | x == x, x | 0 == x. */
 mov eax,dword ptr [rip+ab_a]
 cmp eax,dword ptr [rip+ab_b]
 je .Lab_same_copy
 jmp .Lab_comm_zero
.Lab_add_rule:
 /* Commutative addition: zero is neutral. */
 jmp .Lab_comm_zero
.Lab_sub_rule:
 mov eax,dword ptr [rip+ab_a]
 cmp eax,dword ptr [rip+ab_b]
 je .Lab_prove_read
 cmp dword ptr [rip+ab_kb],1
 jne .Lab_unmodified
 mov eax,dword ptr [rip+ab_a]
 jmp .Lab_emit_copy
.Lab_comm_zero:
 cmp dword ptr [rip+ab_ka],1
 je .Lab_use_b
 cmp dword ptr [rip+ab_kb],1
 jne .Lab_unmodified
 mov eax,dword ptr [rip+ab_a]
 jmp .Lab_emit_copy
.Lab_use_b:
 mov eax,dword ptr [rip+ab_b]
 jmp .Lab_emit_copy
.Lab_mul_rule:
 cmp dword ptr [rip+ab_ka],1
 je .Lab_mul_zero_a
 cmp dword ptr [rip+ab_kb],1
 je .Lab_mul_zero_b
 cmp dword ptr [rip+ab_ka],2
 je .Lab_use_b
 cmp dword ptr [rip+ab_kb],2
 jne .Lab_unmodified
 mov eax,dword ptr [rip+ab_a]
 jmp .Lab_emit_copy
.Lab_mul_zero_a:
 mov eax,dword ptr [rip+ab_b]
 jmp .Lab_prove_read
.Lab_mul_zero_b:
 mov eax,dword ptr [rip+ab_a]
.Lab_prove_read:
 /* Do not hide a potentially uninitialized source operand. */
 lea rdi,[rip+ab_seen]
 cmp byte ptr [rdi+rax],0
 je .Lab_unmodified
 xor eax,eax
 jmp .Lab_emit_const
.Lab_xor_rule:
 mov eax,dword ptr [rip+ab_a]
 cmp eax,dword ptr [rip+ab_b]
 je .Lab_prove_read
 jmp .Lab_comm_zero
.Lab_and_rule:
 mov eax,dword ptr [rip+ab_a]
 cmp eax,dword ptr [rip+ab_b]
 je .Lab_emit_copy
 cmp dword ptr [rip+ab_ka],1
 je .Lab_and_zero_a
 cmp dword ptr [rip+ab_kb],1
 je .Lab_and_zero_b
 jmp .Lab_unmodified
.Lab_and_zero_a:
 mov eax,dword ptr [rip+ab_b]
 jmp .Lab_prove_read
.Lab_and_zero_b:
 mov eax,dword ptr [rip+ab_a]
 jmp .Lab_prove_read
.Lab_same_copy:
 mov eax,dword ptr [rip+ab_a]
.Lab_emit_copy:
 /* Destination inherits the source's fact (if any). */
 mov ecx,eax
 mov eax,r13d
 call rec
 mov byte ptr [rdx],11
 mov byte ptr [rdx+2],cl
 mov byte ptr [rdx+3],0
 mov dword ptr [rdx+4],0
 lea rdi,[rip+ab_known]
 movzx eax,cl
 mov cl,byte ptr [rdi+rax]
 mov eax,dword ptr [rip+ab_dest]
 mov byte ptr [rdi+rax],cl
 jmp .Lab_record_seen
.Lab_emit_const:
 mov ecx,eax
 mov eax,r13d
 call rec
 mov byte ptr [rdx],1
 mov word ptr [rdx+2],0
 mov dword ptr [rdx+4],ecx
 mov eax,dword ptr [rip+ab_dest]
 lea rdi,[rip+ab_known]
 inc ecx
 mov byte ptr [rdi+rax],cl
 jmp .Lab_record_seen
.Lab_unmodified:
 mov eax,dword ptr [rip+ab_dest]
.Lab_unknown:
 lea rdi,[rip+ab_known]
 mov byte ptr [rdi+rax],0
.Lab_record_seen:
 lea rdi,[rip+ab_seen]
 mov byte ptr [rdi+rax],1
.Lab_advance:
 inc r13d
 jmp .Lab_scan
.Lab_next_fn:
 inc r12d
 jmp .Lab_fn
.Lab_done:
 ret
ab_reset:
 lea rdi,[rip+ab_known]
 mov ecx,256
 xor eax,eax
 rep stosb
 lea rdi,[rip+ab_seen]
 mov ecx,256
 rep stosb
 lea rdx,[rip+argc]
 mov ecx,dword ptr [rdx+r12*4]
 lea rdi,[rip+ab_seen]
 xor eax,eax
.Lab_params:
 cmp eax,ecx
 jae .Lab_params_done
 mov byte ptr [rdi+rax],1
 inc eax
 jmp .Lab_params
.Lab_params_done:
 ret

.include "compiler/ssa/r174_constfold.S"
.include "compiler/ssa/cfg_bricks.S"
.include "compiler/ssa/rewrite_arena.S"
.include "compiler/ssa/rewrite_prune.S"
.include "compiler/ssa/ssa_demand.S"
.include "compiler/ssa/ssa_use_graph.S"
.include "compiler/ssa/ssa_cse.S"
.include "compiler/ssa/ssa_txn92.S"

/* R76: within-one-basic-block common subexpression elimination.
 * Match modular i32/i64/u32/u64 MUL on equal operand registers,
 * including swapped operands. Cheap ADD/SUB are excluded: measured move and
 * register-pressure costs can outweigh recomputation. Reject every edge,
 * call, source write, clobbered candidate result, and mismatched value type.
 * Replace the redundant operation by a same-typed MOV.  No new records,
 * CFG edges or register IDs; canonical SSA is rebuilt and verified below.
 * This deliberately does NOT assume memory aliasing, trap freedom of any
 * other opcode, or expression equivalence across blocks. */
eliminate_local_recomputation:
 cmp dword ptr [rip+typed_mode],1
 jne .Lec_done
 /* A branch target begins a block even when the preceding record is a
  * non-control instruction. A linear scan alone misses else-to-join edges. */
 lea rdi,[rip+ec_leaders]
 xor eax,eax
 mov ecx,8
 rep stosq
 lea rdi,[rip+ec_leaders]
.Lec_find_leader:
 cmp eax,dword ptr [rip+nn]
 jae .Lec_start
 call rec
 movzx ecx,byte ptr [rdx]
 sub ecx,7
 cmp ecx,1
 ja .Lec_next_leader
 mov ecx,dword ptr [rdx+4]
 cmp ecx,dword ptr [rip+nn]
 jae fail
 bts qword ptr [rdi],rcx
.Lec_next_leader:
 inc eax
 jmp .Lec_find_leader
.Lec_start:
 xor r12d,r12d
.Lec_fn:
 cmp r12d,dword ptr [rip+nf]
 jae .Lec_done
 lea rdx,[rip+fstart]
 mov r14d,dword ptr [rdx+r12*4]
 lea rdx,[rip+fend]
 mov r15d,dword ptr [rdx+r12*4]
 mov r13d,r14d
.Lec_node:
 inc r13d
 cmp r13d,r15d
 jae .Lec_next_fn
 mov eax,r13d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,4                        /* i32/u32 modular multiply */
 je .Lec_select
 cmp ecx,25                       /* i64/u64 modular multiply */
 jne .Lec_node
.Lec_select:
 mov dword ptr [rip+ec_opcode],ecx
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+ec_dest],eax
 movzx eax,byte ptr [rdx+2]
 mov dword ptr [rip+ec_left],eax
 movzx eax,byte ptr [rdx+3]
 mov dword ptr [rip+ec_right],eax
 /* No reuse of an operand as the candidate's destination.  This rejects
  * self-incrementing expressions, which would otherwise be non-equivalent. */
 lea rdi,[rip+ec_written]
 mov ecx,256
 xor eax,eax
 rep stosb
 mov ebx,r13d
 mov ebp,24                        /* bounded backward window */
.Lec_back:
 cmp ebx,r14d
 jbe .Lec_node
 bt qword ptr [rip+ec_leaders],rbx
 jc .Lec_node
 test ebp,ebp
 jz .Lec_node
 dec ebx
 dec ebp
 mov eax,ebx
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,5                       /* calls are effect barriers */
 je .Lec_node
 cmp ecx,6                       /* return */
 je .Lec_node
 cmp ecx,7                       /* jump */
 je .Lec_node
 cmp ecx,8                       /* conditional jump */
 je .Lec_node
 /* A matching prior expression must still have its original result. */
 cmp ecx,dword ptr [rip+ec_opcode]
 jne .Lec_written
 movzx edi,byte ptr [rdx+1]
 cmp edi,dword ptr [rip+ec_left]
 je .Lec_written
 cmp edi,dword ptr [rip+ec_right]
 je .Lec_written
 lea rsi,[rip+ec_written]
 cmp byte ptr [rsi+rdi],0
 jne .Lec_written
 movzx eax,byte ptr [rdx+2]
 movzx esi,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+ec_left]
 jne .Lec_swapped
 cmp esi,dword ptr [rip+ec_right]
 je .Lec_type
.Lec_swapped:
 cmp eax,dword ptr [rip+ec_right]
 jne .Lec_written
 cmp esi,dword ptr [rip+ec_left]
 jne .Lec_written
.Lec_type:
 mov rsi,qword ptr [rip+typed_maps]
 mov eax,r12d
 shl eax,8
 mov ecx,eax
 add eax,edi
 add ecx,dword ptr [rip+ec_dest]
 mov al,byte ptr [rsi+rax]
 cmp al,byte ptr [rsi+rcx]
 jne .Lec_written
 /* Earlier expression dominates in this block and its destination is
  * untouched; turn the current computation into an ordinary value copy. */
 mov eax,r13d
 call rec
 mov byte ptr [rdx],11
 mov byte ptr [rdx+2],dil
 mov byte ptr [rdx+3],0
 mov dword ptr [rdx+4],0
 jmp .Lec_node
.Lec_written:
 /* Every non-control instruction defines byte 1. If the scan reaches
  * a write to either operand, no earlier equivalent value is valid. */
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+ec_left]
 je .Lec_node
 cmp eax,dword ptr [rip+ec_right]
 je .Lec_node
 lea rdi,[rip+ec_written]
 mov byte ptr [rdi+rax],1
 jmp .Lec_back
.Lec_next_fn:
 inc r12d
 jmp .Lec_fn
.Lec_done:
 ret

/* R70b: proven counted modular accumulation reduction.
 * Pattern after R70 invariant hoisting:
 *   sum=0; index=0; p=op(formals); while index<bound {
 *     sum += p; index += 1;
 *   }; ret sum
 * with no alternate CFG entries. The loop's exact mathematical value is
 * 0 for bound<=0, otherwise bound*p modulo 2^width. Preserve the original
 * loop condition (which handles signed negative bounds). On the positive
 * branch replace the body with MUL/MOV/JMP to the original return.
 * No newly allocated SSA registers or records, no runtime helper, and
 * no elimination of observable checks. All other loops remain untouched. */
fold_counted_accumulation:
 cmp dword ptr [rip+typed_mode],1
 jne .Lfl_done
 xor r12d,r12d
.Lfl_fn:
 cmp r12d,dword ptr [rip+nf]
 jae .Lfl_done
 lea rdx,[rip+fstart]
 mov r13d,dword ptr [rdx+r12*4]
 lea rdx,[rip+fend]
 mov r14d,dword ptr [rdx+r12*4]
 mov r15d,r13d
.Lfl_latch:
 cmp r15d,r14d
 jae .Lfl_next_fn
 mov eax,r15d
 call rec
 cmp byte ptr [rdx],7
 jne .Lfl_advance
 mov eax,dword ptr [rdx+4]
 mov dword ptr [rip+fl_head],eax
 lea ecx,[rax+8]
 cmp ecx,r15d                 /* latch exactly head+8 */
 jne .Lfl_advance
 cmp eax,r13d
 jb .Lfl_advance
 cmp eax,5                      /* avoid unsigned preheader underflow */
 jb .Lfl_advance
 lea ecx,[rax-5]
 cmp ecx,r13d                 /* five-record preheader must fit */
 jb .Lfl_advance
 lea eax,[r15+1]
 cmp eax,r14d
 jae .Lfl_advance
 mov dword ptr [rip+fl_exit],eax
 /* Verify each slot by its exact opcode, source and destination. */
 mov eax,dword ptr [rip+fl_head]
 sub eax,5
 call rec                      /* CONST zero for sum */
 cmp byte ptr [rdx],1
 jne .Lfl_advance
 cmp dword ptr [rdx+4],0
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fl_sum_zero],eax
 mov eax,dword ptr [rip+fl_head]
 sub eax,4
 call rec                      /* MOV sum <- zero */
 cmp byte ptr [rdx],11
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fl_sum_zero]
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fl_sum],eax
 mov eax,dword ptr [rip+fl_head]
 sub eax,3
 call rec                      /* CONST zero for index */
 cmp byte ptr [rdx],1
 jne .Lfl_advance
 cmp dword ptr [rdx+4],0
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fl_index_zero],eax
 mov eax,dword ptr [rip+fl_head]
 sub eax,2
 call rec                      /* MOV index <- zero */
 cmp byte ptr [rdx],11
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fl_index_zero]
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fl_index],eax
 mov eax,dword ptr [rip+fl_head]
 dec eax
 call rec                      /* nontrapping invariant p */
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lfl_op_ok
 cmp ecx,3
 je .Lfl_op_ok
 cmp ecx,4
 je .Lfl_op_ok
 cmp ecx,15
 je .Lfl_op_ok
 cmp ecx,16
 je .Lfl_op_ok
 cmp ecx,25
 jne .Lfl_advance
.Lfl_op_ok:
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fl_product],eax
 mov eax,dword ptr [rip+fl_head]
 call rec                      /* index<bound */
 movzx ecx,byte ptr [rdx]
 cmp ecx,12                  /* signed LT32 */
 je .Lfl_cmp_ok
 cmp ecx,26                  /* signed LT64 */
 je .Lfl_cmp_ok
 cmp ecx,34                  /* unsigned LT64/u32 */
 jne .Lfl_advance
.Lfl_cmp_ok:
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fl_index]
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+3]
 mov dword ptr [rip+fl_bound],eax
 cmp eax,dword ptr [rip+fl_sum]
 je .Lfl_advance               /* bound must remain immutable */
 cmp eax,dword ptr [rip+fl_index]
 je .Lfl_advance
 lea rdx,[rip+argc]
 cmp eax,dword ptr [rdx+r12*4]  /* direct immutable formal bound */
 jae .Lfl_advance
 mov eax,dword ptr [rip+fl_head]
 inc eax
 call rec                      /* BRZ to immediate return */
 cmp byte ptr [rdx],8
 jne .Lfl_advance
 mov eax,dword ptr [rdx+4]
 cmp eax,dword ptr [rip+fl_exit]
 jne .Lfl_advance
 mov eax,dword ptr [rip+fl_head]
 call rec
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fl_condition],eax
 mov eax,dword ptr [rip+fl_head]
 inc eax
 call rec
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fl_condition]
 jne .Lfl_advance
 mov eax,dword ptr [rip+fl_head]
 add eax,2
 call rec                      /* MOV tmp <- product */
 cmp byte ptr [rdx],11
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fl_product]
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fl_tmp],eax
 mov eax,dword ptr [rip+fl_head]
 add eax,3
 call rec                      /* ADD acc_tmp <- sum + tmp */
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lfl_acc_ok
 cmp ecx,15
 jne .Lfl_advance
.Lfl_acc_ok:
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fl_sum]
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+fl_tmp]
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fl_acc_tmp],eax
 mov eax,dword ptr [rip+fl_head]
 add eax,4
 call rec                      /* MOV sum <- acc_tmp */
 cmp byte ptr [rdx],11
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+fl_sum]
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fl_acc_tmp]
 jne .Lfl_advance
 mov eax,dword ptr [rip+fl_head]
 add eax,5
 call rec                      /* CONST one */
 cmp byte ptr [rdx],1
 jne .Lfl_advance
 cmp dword ptr [rdx+4],1
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fl_one],eax
 mov eax,dword ptr [rip+fl_head]
 add eax,6
 call rec                      /* ADD index_tmp <- index + 1 */
 movzx ecx,byte ptr [rdx]
 cmp ecx,2
 je .Lfl_step_ok
 cmp ecx,15
 jne .Lfl_advance
.Lfl_step_ok:
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fl_index]
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+3]
 cmp eax,dword ptr [rip+fl_one]
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+fl_step],eax
 mov eax,dword ptr [rip+fl_head]
 add eax,7
 call rec                      /* MOV index <- increment */
 cmp byte ptr [rdx],11
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+fl_index]
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+2]
 cmp eax,dword ptr [rip+fl_step]
 jne .Lfl_advance
 mov eax,dword ptr [rip+fl_exit]
 call rec                      /* RETURN sum */
 cmp byte ptr [rdx],6
 jne .Lfl_advance
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+fl_sum]
 jne .Lfl_advance
 /* A loop may count in a different scalar width from its accumulator.
  * Never synthesize a mixed-type multiplication: retain the original loop. */
 mov rdx,qword ptr [rip+typed_maps]
 mov eax,r12d
 shl eax,8
 mov ecx,eax
 add eax,dword ptr [rip+fl_product]
 add ecx,dword ptr [rip+fl_bound]
 movzx eax,byte ptr [rdx+rax]
 movzx ecx,byte ptr [rdx+rcx]
 cmp eax,ecx
 jne .Lfl_advance
 /* No other explicit branch may enter this region. */
 mov ebx,r13d
.Lfl_edges:
 cmp ebx,r14d
 jae .Lfl_commit
 mov eax,ebx
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,7
 je .Lfl_edge
 cmp ecx,8
 jne .Lfl_edges_next
.Lfl_edge:
 mov eax,dword ptr [rdx+4]
 mov esi,dword ptr [rip+fl_head]
 sub esi,5
 cmp eax,esi
 jb .Lfl_edges_next
 cmp eax,dword ptr [rip+fl_exit]
 ja .Lfl_edges_next
 cmp ebx,r15d
 je .Lfl_expected_backedge
 mov esi,dword ptr [rip+fl_head]
 inc esi
 cmp ebx,esi
 jne .Lfl_advance
 cmp eax,dword ptr [rip+fl_exit]
 jne .Lfl_advance
 jmp .Lfl_edges_next
.Lfl_expected_backedge:
 cmp eax,dword ptr [rip+fl_head]
 jne .Lfl_advance
.Lfl_edges_next:
 inc ebx
 jmp .Lfl_edges
.Lfl_commit:
 lea rdx,[rip+fl_folded]
 mov byte ptr [rdx+r12],1       /* R71: do not reprocess dead folded latch */
 /* Determine modular multiply opcode from checked scalar witness. */
 mov rdx,qword ptr [rip+typed_maps]
 mov eax,r12d
 shl eax,8
 add eax,dword ptr [rip+fl_sum]
 movzx ecx,byte ptr [rdx+rax]
 mov edi,25                   /* 64-bit MUL HIR */
 cmp ecx,1
 je .Lfl_mul32
 cmp ecx,4
 jne .Lfl_mul_ready
.Lfl_mul32:
 mov edi,4
.Lfl_mul_ready:
 mov eax,dword ptr [rip+fl_head]
 add eax,2
 call rec
 mov byte ptr [rdx],dil        /* replace MOV temp <- p with MUL temp <- bound*p */
 mov al,byte ptr [rip+fl_bound]
 mov byte ptr [rdx+2],al
 mov al,byte ptr [rip+fl_product]
 mov byte ptr [rdx+3],al
 mov dword ptr [rdx+4],0
 mov eax,dword ptr [rip+fl_head]
 add eax,3
 call rec
 mov byte ptr [rdx],11         /* replace ADD sum+tmp with MOV sum <- tmp */
 mov al,byte ptr [rip+fl_sum]
 mov byte ptr [rdx+1],al
 mov al,byte ptr [rip+fl_tmp]
 mov byte ptr [rdx+2],al
 mov byte ptr [rdx+3],0
 mov dword ptr [rdx+4],0
 mov eax,dword ptr [rip+fl_head]
 add eax,4
 call rec
 mov byte ptr [rdx],7          /* JUMP straight to original RET */
 mov word ptr [rdx+1],0
 mov byte ptr [rdx+3],0
 mov eax,dword ptr [rip+fl_exit]
 mov dword ptr [rdx+4],eax
 jmp .Lfl_next_fn
.Lfl_advance:
 inc r15d
 jmp .Lfl_latch
.Lfl_next_fn:
 inc r12d
 jmp .Lfl_fn
.Lfl_done:
 ret
/* Reachability followed by compact predecessor bitsets. Synthetic source
 *511 denotes each function ABI entry and participates in entry PHIs. */
cfg:
 /* R175: CFG can be built once for the R82 must-fact pass and again
  * after branch specialization. Recompute reachability and predecessor
  * edges from the FINAL HIR, never from stale pre-optimization edges.
  * Otherwise SSA serialization can disagree with canonical replay. */
 lea rdi,[rip+reachable]
 xor eax,eax
 mov ecx,64
 rep stosq
 lea rdi,[rip+pred]
 mov ecx,4096
 rep stosq
 xor r13d,r13d
cfg_entries:
 cmp r13d,dword ptr [rip+nf]
 jae cfg_repeat
 lea rdx,[rip+fstart]
 mov eax,dword ptr [rdx+r13*4]
 lea rdx,[rip+reachable]
 mov byte ptr [rdx+rax],1
 inc r13d
 jmp cfg_entries
cfg_repeat:
 mov dword ptr [rip+changed],0
 xor r13d,r13d
cfg_scan:
 cmp r13d,dword ptr [rip+nn]
 jae cfg_again
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+r13],0
 je cfg_next
 mov eax,r13d
 call rec
 movzx ebx,byte ptr [rdx]
 cmp ebx,6
 je cfg_next
 cmp ebx,40
 je cfg_next
 cmp ebx,7
 je cfg_target
 lea eax,[r13+1]
 call mark_reach
 cmp ebx,8
 jne cfg_next
 mov eax,r13d
 call rec
cfg_target:
 mov eax,dword ptr [rdx+4]
 call mark_reach
cfg_next:
 inc r13d
 jmp cfg_scan
cfg_again:
 cmp dword ptr [rip+changed],0
 jne cfg_repeat
 xor r13d,r13d
pred_entries:
 cmp r13d,dword ptr [rip+nf]
 jae pred_scan_start
 lea rdx,[rip+fstart]
 mov eax,dword ptr [rdx+r13*4]
 shl eax,6
 lea rdx,[rip+pred]
 add rdx,rax
 bts qword ptr [rdx+56],63
 inc r13d
 jmp pred_entries
pred_scan_start:
 xor r13d,r13d
pred_scan:
 cmp r13d,dword ptr [rip+nn]
 jae cfg_done
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+r13],0
 je pred_next
 mov eax,r13d
 call rec
 movzx ebx,byte ptr [rdx]
 cmp ebx,6
 je pred_next
 cmp ebx,40
 je pred_next
 cmp ebx,7
 je pred_target
 lea eax,[r13+1]
 call set_pred
 cmp ebx,8
 jne pred_next
 mov eax,r13d
 call rec
pred_target:
 mov eax,dword ptr [rdx+4]
 call set_pred
pred_next:
 inc r13d
 jmp pred_scan
cfg_done:
 ret
mark_reach:
 lea rcx,[rip+reachable]
 cmp byte ptr [rcx+rax],0
 jne mr_done
 mov byte ptr [rcx+rax],1
 mov dword ptr [rip+changed],1
mr_done:
 ret
set_pred:
 shl eax,6
 lea rcx,[rip+pred]
 add rcx,rax
 bts qword ptr [rcx],r13
 ret
/* R139: next predecessor >= EAX in the512-bit row R14;512 if none.
   Iterate set bits in ascending order without touching512 byte flags.
   Clobbers only RAX/RCX/RDX; baseline BSF is called only on nonzero words. */
next_pred:
 cmp eax,512
 jae .Lnp_none
 mov ecx,eax
 and ecx,63
 mov edx,eax
 shr edx,6
 mov rax,qword ptr [r14+rdx*8]
 shr rax,cl
 test rax,rax
 jnz .Lnp_found
.Lnp_next_word:
 inc edx
 cmp edx,8
 jae .Lnp_none
 xor ecx,ecx
 mov rax,qword ptr [r14+rdx*8]
 test rax,rax
 jz .Lnp_next_word
.Lnp_found:
 bsf rax,rax
 shl edx,6
 add edx,ecx
 add eax,edx
 ret
.Lnp_none:
 mov eax,512
 ret
/* Recursive variable read. A join is sealed (all predecessors known) and its
 * provisional PHI cached before descending, breaking loop recursion. */
getout:
 lea rax,[rip+node_dst]
 cmp byte ptr [rax+rdi],sil
 jne getin
 lea eax,[rdi+1]
 ret
getparam:
 lea rax,[rip+owner]
 movzx eax,byte ptr [rax+rdi]
 lea rdx,[rip+argc]
 cmp esi,dword ptr [rdx+rax*4]
 jae fail
 shl eax,4
 lea eax,[rax+rsi+1024]
 ret
getin:
 push rbx
 push r12
 push r13
 push r14
 push r15
 mov r12d,edi
 mov r13d,esi
 mov ebx,edi
 shl ebx,8
 add ebx,esi
 lea rax,[rip+cache]
 mov eax,dword ptr [rax+rbx*4]
 test eax,eax
 jnz gi_done
 mov eax,edi
 shl eax,6
 lea r14,[rip+pred]
 add r14,rax
 xor eax,eax
 call next_pred
 cmp eax,512
 jae fail
 mov r15d,eax
 inc eax
 call next_pred
 cmp eax,512
 jb gi_phi
 cmp r15d,511
 je gi_param
 mov edi,r15d
 mov esi,r13d
 call getout
 jmp gi_cache
 gi_param:
 mov edi,r12d
 mov esi,r13d
 call getparam
 jmp gi_cache
 gi_phi:
 mov r15d,dword ptr [rip+np]
 cmp r15d,1024
 jae fail_phi_capacity
 inc dword ptr [rip+np]
 lea eax,[r15+2048]
 lea rdx,[rip+cache]
 mov dword ptr [rdx+rbx*4],eax
 lea rdx,[rip+pnode]
 mov dword ptr [rdx+r15*4],r12d
 lea rdx,[rip+pvar]
 mov dword ptr [rdx+r15*4],r13d
 /* Reused R161 workspace: every edge slot, including synthetic ABI511,
  * must be zero before descending recursively into incoming PHIs. Legacy
  * one-shot SSA keeps its demand-zero BSS behavior. */
 cmp dword ptr [rip+fn161_active],0
 je .Lfn163_phi_ready
 lea rdi,[rip+pval]
 mov eax,r15d
 shl eax,11
 add rdi,rax
 xor eax,eax
 mov ecx,512
 rep stosd
.Lfn163_phi_ready:
 xor ebx,ebx
 gi_incoming:
 mov eax,ebx
 call next_pred
 cmp eax,512
 jae gi_incoming_done
 mov ebx,eax
 mov edi,ebx
 mov esi,r13d
 cmp ebx,511
 jne gi_get_edge
 mov edi,r12d
 call getparam
 jmp gi_store_edge
 gi_get_edge:
 call getout
 gi_store_edge:
 mov edx,r15d
 shl edx,9
 add edx,ebx
 lea rcx,[rip+pval]
 mov dword ptr [rcx+rdx*4],eax
 gi_inc_next:
 inc ebx
 jmp gi_incoming
 gi_incoming_done:
 lea eax,[r15+2048]
 jmp gi_done
 gi_cache:
 lea rdx,[rip+cache]
 mov dword ptr [rdx+rbx*4],eax
 gi_done:
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
/* Canonical SSA records retain original node indices. Unreachable records are
 * exactly zero. Each reachable record is 96 bytes including 16 call-use slots. */
construct:
 xor r13d,r13d
con_loop:
 cmp r13d,dword ptr [rip+nn]
 jae con_done
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+r13],0
 je con_next
 mov eax,r13d
 call rec
 mov r12,rdx
 imul eax,r13d,96
 lea r14,[rip+records]
 add r14,rax
 mov dword ptr [r14],r13d
 movzx eax,byte ptr [r12]
 mov dword ptr [r14+4],eax
 lea rdx,[rip+node_dst]
 cmp byte ptr [rdx+r13],255
 je con_no_dst
 lea edx,[r13+1]
 mov dword ptr [r14+8],edx
con_no_dst:
 mov edx,dword ptr [r12+4]
 mov dword ptr [r14+20],edx
 cmp eax,1
 je con_next
 cmp eax,24
 je con_next
 cmp eax,7
 je con_next
 cmp eax,5
 je con_call
 cmp eax,41
 je con_call
 cmp eax,6
 je con_ret
 cmp eax,40
 je con_ret_two
 movzx esi,byte ptr [r12+2]
 mov edi,r13d
 call getin
 mov dword ptr [r14+12],eax
 cmp byte ptr [r12],8
 je con_next
 cmp byte ptr [r12],11
 je con_next
 cmp byte ptr [r12],42
 je con_next
 movzx esi,byte ptr [r12+3]
 mov edi,r13d
 call getin
 mov dword ptr [r14+16],eax
 jmp con_next
con_ret_two:
 movzx esi,byte ptr [r12+1]
 mov edi,r13d
 call getin
 mov dword ptr [r14+12],eax
 movzx esi,byte ptr [r12+2]
 mov edi,r13d
 call getin
 mov dword ptr [r14+16],eax
 jmp con_next
con_ret:
 movzx esi,byte ptr [r12+1]
 mov edi,r13d
 call getin
 mov dword ptr [r14+12],eax
 jmp con_next
con_call:
 movzx eax,byte ptr [r12+2]
 mov dword ptr [r14+16],eax /* callee index, not a value */
 mov eax,dword ptr [r12+4]
 mov dword ptr [r14+24],eax
 xor r15d,r15d
con_arg:
 cmp r15d,dword ptr [r14+24]
 jae con_next
 movzx esi,byte ptr [r12+3]
 add esi,r15d
 mov edi,r13d
 call getin
 mov dword ptr [r14+r15*4+32],eax
 inc r15d
 jmp con_arg
con_next:
 inc r13d
 jmp con_loop
con_done:
 xor eax,eax
 lea rdx,[rip+alias]
con_alias:
 mov dword ptr [rdx+rax*4],eax
 inc eax
 cmp eax,4096
 jb con_alias
 ret
resolve:
 lea rdx,[rip+alias]
res_loop:
 mov ecx,dword ptr [rdx+rax*4]
 cmp ecx,eax
 je res_done
 mov eax,ecx
 jmp res_loop
res_done:
 ret
simplify:
 mov dword ptr [rip+changed],0
 xor r13d,r13d
simp_phi:
 cmp r13d,dword ptr [rip+np]
 jae simp_again
 lea eax,[r13+2048]
 call resolve
 lea edx,[r13+2048]
 cmp eax,edx
 jne simp_next
 xor r14d,r14d
 xor r15d,r15d
simp_edge:
 mov eax,r13d
 shl eax,9
 add eax,r14d
 lea rdx,[rip+pval]
 mov eax,dword ptr [rdx+rax*4]
 test eax,eax
 jz simp_edge_next
 call resolve
 lea edx,[r13+2048]
 cmp eax,edx
 je simp_edge_next
 test r15d,r15d
 jz simp_candidate
 cmp r15d,eax
 jne simp_next
 jmp simp_edge_next
simp_candidate:
 mov r15d,eax
simp_edge_next:
 inc r14d
 cmp r14d,512
 jb simp_edge
 test r15d,r15d
 jz fail
 lea edx,[r13+2048]
 lea rax,[rip+alias]
 mov dword ptr [rax+rdx*4],r15d
 mov dword ptr [rip+changed],1
simp_next:
 inc r13d
 jmp simp_phi
simp_again:
 cmp dword ptr [rip+changed],0
 jne simplify
 ret
/* Classic iterative dominators. The synthetic ABI predecessor has empty dom
 * set. Bits name instruction CFG nodes, and every block contains one node. */
dominators:
 lea rdi,[rip+dom]
 mov ecx,32768
 mov al,255
 rep stosb
dom_repeat:
 mov dword ptr [rip+changed],0
 xor r13d,r13d
dom_node:
 cmp r13d,dword ptr [rip+nn]
 jae dom_again
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+r13],0
 je dom_next
 lea rdi,[rip+domtemp]
 mov ecx,8
 mov rax,-1
 rep stosq
 mov eax,r13d
 shl eax,6
 lea r14,[rip+pred]
 add r14,rax
 xor r15d,r15d
dom_pred:
 mov eax,r15d
 call next_pred
 cmp eax,512
 jae dom_pred_done
 mov r15d,eax
 cmp r15d,511
 je dom_synth
 mov eax,r15d
 shl eax,6
 lea rdx,[rip+dom]
 add rdx,rax
 lea rdi,[rip+domtemp]
 xor ecx,ecx
dom_and:
 mov rax,qword ptr [rdx+rcx*8]
 and qword ptr [rdi+rcx*8],rax
 inc ecx
 cmp ecx,8
 jb dom_and
 jmp dom_pred_next
dom_synth:
 lea rdi,[rip+domtemp]
 mov ecx,8
 xor eax,eax
 rep stosq
dom_pred_next:
 inc r15d
 jmp dom_pred
dom_pred_done:
 lea rdx,[rip+domtemp]
 bts dword ptr [rdx],r13d
 mov eax,r13d
 shl eax,6
 lea rdi,[rip+dom]
 add rdi,rax
 xor ecx,ecx
dom_update:
 mov rax,qword ptr [rdx+rcx*8]
 cmp qword ptr [rdi+rcx*8],rax
 je dom_update_next
 mov qword ptr [rdi+rcx*8],rax
 mov dword ptr [rip+changed],1
dom_update_next:
 inc ecx
 cmp ecx,8
 jb dom_update
dom_next:
 inc r13d
 jmp dom_node
dom_again:
 cmp dword ptr [rip+changed],0
 jne dom_repeat
 ret
/* Verify a resolved SSA use: edi value, esi CFG-use node, edx 1 for edge use
 * (definition at predecessor itself allowed). Returns canonical value eax. */
verifyuse:
 push rbx
 push r12
 push r14
 mov ebx,esi
 mov r12d,edx
 mov eax,edi
 cmp eax,4096
 jae fail
 call resolve
 mov r14d,eax
 cmp eax,1024
 jb vu_insn
 cmp eax,2048
 jb vu_param
 sub eax,2048
 cmp eax,dword ptr [rip+np]
 jae fail
 lea rdx,[rip+pnode]
 mov edi,dword ptr [rdx+rax*4]
 mov r12d,1 /* PHI is defined before its node instruction. */
 jmp vu_dom
vu_param:
 sub eax,1024
 mov edx,eax
 shr eax,4
 and edx,15
 lea rcx,[rip+owner]
 cmp al,byte ptr [rcx+rbx]
 jne fail
 lea rcx,[rip+argc]
 cmp edx,dword ptr [rcx+rax*4]
 jae fail
 jmp vu_ok
vu_insn:
 test eax,eax
 jz fail
 dec eax
 cmp eax,dword ptr [rip+nn]
 jae fail
 lea rdx,[rip+node_dst]
 cmp byte ptr [rdx+rax],255
 je fail
 mov edi,eax
vu_dom:
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+rdi],0
 je fail
 cmp edi,ebx
 jne vu_bit
 test r12d,r12d
 jz fail
vu_bit:
 mov eax,ebx
 shl eax,6
 lea rdx,[rip+dom]
 add rdx,rax
 bt dword ptr [rdx],edi
 jnc fail
vu_ok:
 mov eax,r14d
 pop r14
 pop r12
 pop rbx
 ret
verify:
 xor r13d,r13d
ver_node:
 cmp r13d,dword ptr [rip+nn]
 jae ver_phis
 imul eax,r13d,96
 lea r14,[rip+records]
 add r14,rax
 mov eax,dword ptr [r14+4]
 test eax,eax
 jz ver_next
 cmp eax,1
 je ver_next
 cmp eax,24
 je ver_next
 cmp eax,7
 je ver_next
 cmp eax,5
 je ver_call
 cmp eax,41
 je ver_call
 mov edi,dword ptr [r14+12]
 mov esi,r13d
 xor edx,edx
 call verifyuse
 mov dword ptr [r14+12],eax
 mov eax,dword ptr [r14+4]
 cmp eax,6
 je ver_next
 cmp eax,8
 je ver_next
 cmp eax,11
 je ver_next
 cmp eax,42
 je ver_next
 mov edi,dword ptr [r14+16]
 mov esi,r13d
 xor edx,edx
 call verifyuse
 mov dword ptr [r14+16],eax
 jmp ver_next
ver_call:
 xor r15d,r15d
ver_arg:
 cmp r15d,dword ptr [r14+24]
 jae ver_next
 mov edi,dword ptr [r14+r15*4+32]
 mov esi,r13d
 xor edx,edx
 call verifyuse
 mov dword ptr [r14+r15*4+32],eax
 inc r15d
 jmp ver_arg
ver_next:
 inc r13d
 jmp ver_node
ver_phis:
 xor r13d,r13d
ver_phi:
 cmp r13d,dword ptr [rip+np]
 jae ver_done
 lea eax,[r13+2048]
 call resolve
 lea edx,[r13+2048]
 cmp eax,edx
 jne ver_phi_next
 xor r15d,r15d
ver_edge:
 mov eax,r13d
 shl eax,9
 add eax,r15d
 lea rdx,[rip+pval]
 lea r14,[rdx+rax*4]
 mov edi,dword ptr [r14]
 test edi,edi
 jz ver_edge_next
 cmp r15d,511
 je ver_entry_edge
 mov esi,r15d
 mov edx,1
 call verifyuse
 jmp ver_edge_store
ver_entry_edge:
 /* Synthetic edge may carry only this function's parameter. */
 mov eax,edi
 call resolve
 cmp eax,1024
 jb fail
 cmp eax,2048
 jae fail
 lea rdx,[rip+pnode]
 mov ecx,dword ptr [rdx+r13*4]
 lea rdx,[rip+owner]
 movzx edx,byte ptr [rdx+rcx]
 mov ecx,eax
 sub ecx,1024
 shr ecx,4
 cmp ecx,edx
 jne fail
ver_edge_store:
 mov dword ptr [r14],eax
ver_edge_next:
 inc r15d
 cmp r15d,512
 jb ver_edge
ver_phi_next:
 inc r13d
 jmp ver_phi
ver_done:
 ret
serialize:
 lea r15,[rip+ssa]
 mov rax,0x383530415353524b
 cmp dword ptr [rip+typed_mode],0
 je .Lserial_magic
 mov rax,0x393530415353524b /* KRSSA059 */
 cmp dword ptr [rip+pair_mode],0
 je .Lserial_magic
 mov rax,0x323630415353524b /* KRSSA062 */
.Lserial_magic:
 mov qword ptr [r15],rax
 mov eax,dword ptr [rip+hir_size]
 mov dword ptr [r15+8],eax
 mov eax,dword ptr [rip+nn]
 mov dword ptr [r15+12],eax
 mov eax,dword ptr [rip+np]
 add eax,2048
 mov dword ptr [r15+20],eax
 add r15,32
 lea rsi,[rip+hir]
 mov rdi,r15
 mov ecx,dword ptr [rip+hir_size]
 rep movsb
 mov r15,rdi
 lea rsi,[rip+records]
 mov eax,dword ptr [rip+nn]
 imul ecx,eax,96
 rep movsb
 mov r15,rdi
 xor r13d,r13d
 xor r12d,r12d
ser_phi:
 cmp r13d,dword ptr [rip+np]
 jae ser_done
 lea eax,[r13+2048]
 call resolve
 lea edx,[r13+2048]
 cmp eax,edx
 jne ser_next
 lea rdx,[rip+ssa+1048560]
 cmp r15,rdx
 ja fail
 inc r12d
 mov dword ptr [r15],eax
 lea rdx,[rip+pnode]
 mov eax,dword ptr [rdx+r13*4]
 mov dword ptr [r15+4],eax
 lea rdx,[rip+pvar]
 mov eax,dword ptr [rdx+r13*4]
 mov dword ptr [r15+8],eax
 mov r14,r15
 add r15,16
 xor ebx,ebx
 xor r11d,r11d
ser_edge:
 mov eax,r13d
 shl eax,9
 add eax,ebx
 lea rdx,[rip+pval]
 mov eax,dword ptr [rdx+rax*4]
 test eax,eax
 jz ser_edge_next
 lea rdx,[rip+ssa+1048568]
 cmp r15,rdx
 ja fail
 inc r11d
 mov dword ptr [r15],ebx
 mov dword ptr [r15+4],eax
 add r15,8
ser_edge_next:
 inc ebx
 cmp ebx,512
 jb ser_edge
 mov dword ptr [r14+12],r11d
ser_next:
 inc r13d
 jmp ser_phi
ser_done:
 lea rdx,[rip+ssa]
 mov dword ptr [rdx+16],r12d
 cmp dword ptr [rip+typed_mode],0
 je .Lser_plain
 call ser_type_values
.Lser_plain:
 lea rdx,[rip+ssa]
 sub r15,rdx
 cmp r15,1048576
 ja fail
 mov dword ptr [rdx+24],r15d
 mov dword ptr [rip+ssa_size],r15d
 ret
/* R58.6 versioned, canonical SSA value/type table.
 * Every reachable SSA instruction definition, ABI parameter and allocated
 * PHI has one scalar ID. This table is recomputed from KRHIR059 metadata
 * and compared byte-for-byte on incoming KRSSA059, never trusted alone.
 * Wire suffix: "KRTYP059", nn(u32), nf(u32), np(u32), reserved(u32),
 *              nn node-type bytes, nf*16 parameter-type bytes,
 *              np allocated-PHI type bytes (including aliased PHIs). */
ser_type_values:
 mov eax,dword ptr [rip+nf]
 shl eax,4
 add eax,dword ptr [rip+nn]
 add eax,dword ptr [rip+np]
 add eax,24
 lea rdx,[r15+rax]
 lea rcx,[rip+ssa+1048576]
 cmp rdx,rcx
 ja fail
 mov rax,0x393530505954524b /* KRTYP059 */
 mov qword ptr [r15],rax
 mov eax,dword ptr [rip+nn]
 mov dword ptr [r15+8],eax
 mov eax,dword ptr [rip+nf]
 mov dword ptr [r15+12],eax
 mov eax,dword ptr [rip+np]
 mov dword ptr [r15+16],eax
 mov dword ptr [r15+20],0
 add r15,24
 xor r13d,r13d
.Ltser_insn:
 cmp r13d,dword ptr [rip+nn]
 jae .Ltser_param_fn
 xor eax,eax
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+r13],0
 je .Ltser_insn_emit
 lea rdx,[rip+node_dst]
 movzx ecx,byte ptr [rdx+r13]
 cmp ecx,255
 je .Ltser_insn_emit
 lea rdx,[rip+owner]
 movzx eax,byte ptr [rdx+r13]
 shl eax,8
 add eax,ecx
 mov rdx,qword ptr [rip+typed_maps]
 movzx eax,byte ptr [rdx+rax]
.Ltser_insn_emit:
 mov byte ptr [r15],al
 inc r15
 inc r13d
 jmp .Ltser_insn
.Ltser_param_fn:
 xor r13d,r13d
.Ltser_pf:
 cmp r13d,dword ptr [rip+nf]
 jae .Ltser_phi_start
 lea rdx,[rip+argc]
 mov r14d,dword ptr [rdx+r13*4]
 mov rdx,qword ptr [rip+typed_maps]
 mov eax,r13d
 shl eax,8
 add rdx,rax
 xor ecx,ecx
.Ltser_ps:
 cmp ecx,16
 jae .Ltser_pf_next
 xor eax,eax
 cmp ecx,r14d
 jae .Ltser_ps_emit
 mov al,byte ptr [rdx+rcx]
.Ltser_ps_emit:
 mov byte ptr [r15],al
 inc r15
 inc ecx
 jmp .Ltser_ps
.Ltser_pf_next:
 inc r13d
 jmp .Ltser_pf
.Ltser_phi_start:
 xor r13d,r13d
.Ltser_phi:
 cmp r13d,dword ptr [rip+np]
 jae .Ltser_end
 lea rdx,[rip+pnode]
 mov eax,dword ptr [rdx+r13*4]
 lea rdx,[rip+owner]
 movzx eax,byte ptr [rdx+rax]
 shl eax,8
 lea rdx,[rip+pvar]
 add eax,dword ptr [rdx+r13*4]
 mov rdx,qword ptr [rip+typed_maps]
 mov al,byte ptr [rdx+rax]
 mov byte ptr [r15],al
 inc r15
 inc r13d
 jmp .Ltser_phi
.Ltser_end:
 ret
/* PHI lowering assigns one byte-sized vreg to every surviving SSA definition.
 * Edge copies first stage ALL source values in private temps, then overwrite
 * destinations. The same temp range stages noncontiguous call arguments. */
mapval:
 call resolve
 lea rdx,[rip+vmap]
 mov eax,dword ptr [rdx+rax*4]
 cmp eax,254
 jae fail
 ret
emit:
 mov eax,dword ptr [rip+nm]
 cmp eax,dword ptr [rip+mach_capacity]
 jae fail
 lea rdx,[rip+mach]
 add rdx,qword ptr [rip+ioff]
 mov dword ptr [rdx+rax*8],edi
 mov dword ptr [rdx+rax*8+4],esi
 inc dword ptr [rip+nm]
 ret
emit_move:
 shl edi,8
 shl esi,16
 or edi,esi
 or edi,11
 xor esi,esi
 jmp emit
/* edi predecessor (511 synthetic), esi successor. */
edge_count:
 push rbx
 push r12
 push r13
 mov r12d,edi
 mov r13d,esi
 xor ebx,ebx
 xor r8d,r8d
ec_loop:
 cmp ebx,dword ptr [rip+np]
 jae ec_done
 lea eax,[rbx+2048]
 call resolve
 lea edx,[rbx+2048]
 cmp eax,edx
 jne ec_next
 cmp dword ptr [rip+sd_enabled],1
 jne .Lsd_count_phi
 lea rdx,[rip+sd_live]
 cmp byte ptr [rdx+rax],0
 je ec_next
.Lsd_count_phi:
 lea rdx,[rip+pnode]
 cmp dword ptr [rdx+rbx*4],r13d
 jne ec_next
 inc r8d
ec_next:
 inc ebx
 jmp ec_loop
ec_done:
 mov eax,r8d
 pop r13
 pop r12
 pop rbx
 ret
copy_edge:
 push rbx
 push r12
 push r13
 push r14
 push r15
 mov r12d,edi
 mov r13d,esi
 xor ebx,ebx
 xor r15d,r15d
ce_phi:
 cmp ebx,dword ptr [rip+np]
 jae ce_commit
 lea eax,[rbx+2048]
 call resolve
 lea edx,[rbx+2048]
 cmp eax,edx
 jne ce_next
 cmp dword ptr [rip+sd_enabled],1
 jne .Lsd_copy_phi
 lea rdx,[rip+sd_live]
 cmp byte ptr [rdx+rax],0
 je ce_next
.Lsd_copy_phi:
 lea rdx,[rip+pnode]
 cmp dword ptr [rdx+rbx*4],r13d
 jne ce_next
 mov eax,ebx
 shl eax,9
 add eax,r12d
 lea rdx,[rip+pval]
 mov eax,dword ptr [rdx+rax*4]
 test eax,eax
 jz fail
 call mapval
 mov r14d,eax
 lea eax,[rbx+2048]
 call mapval
 lea rdx,[rip+copydest]
 mov dword ptr [rdx+r15*4],eax
.ifdef KRU_R312_SPARSE
 cmp byte ptr [rip+r312_block_mode],0
 je .L312_old_stage
 cmp eax,r14d
 je ce_next
 lea rdx,[rip+r312_copysrc]
 mov [rdx+r15*4],r14d
 inc r15d
 jmp ce_next
.L312_old_stage:
.endif
 mov edi,dword ptr [rip+tempbase]
 add edi,r15d
 mov esi,r14d
 call emit_move
 inc r15d
ce_next:
 inc ebx
 jmp ce_phi
ce_commit:
.ifdef KRU_R312_SPARSE
 cmp byte ptr [rip+r312_block_mode],0
 jne r312_commit_edge
.endif
 xor ebx,ebx
ce_commit_loop:
 cmp ebx,r15d
 jae ce_done
 lea rdx,[rip+copydest]
 mov edi,dword ptr [rdx+rbx*4]
 mov esi,dword ptr [rip+tempbase]
 add esi,ebx
 call emit_move
 inc ebx
 jmp ce_commit_loop
ce_done:
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
lower:
 /* A legacy HIR unit may expand past 511 Machine records after call and
    PHI edge staging. Keep the checked local body limit while permitting
    aggregate records in the existing bounded private Machine buffer. */
 mov eax,511
 cmp dword ptr [rip+typed_mode],0
 je .Llow_capacity_ready
 mov eax,dword ptr [rip+nf]
 imul eax,eax,274            /* reserve promoted KRMAC161 high-return tags */
 add eax,16
 add eax,dword ptr [rip+ioff]
 mov ecx,32768
 sub ecx,eax
 jc fail
 shr ecx,3
 mov eax,ecx
.Llow_capacity_ready:
 mov dword ptr [rip+mach_capacity],eax
 lea rdi,[rip+vmap]
 mov ecx,4096
 mov eax,255
 rep stosd
 lea rdx,[rip+mach]
 mov rax,0x31334843414d524b
 mov qword ptr [rdx],rax
 mov eax,dword ptr [rip+nf]
 mov dword ptr [rdx+8],eax
 mov dword ptr [rip+lf],0
 lea rdi,[rip+machtypes]
 xor eax,eax
 mov ecx,16384
 rep stosb
low_fun:
.ifdef KRU_R312_SPARSE
 mov byte ptr [rip+r312_block_mode],0
.endif
 mov r13d,dword ptr [rip+lf]
 cmp r13d,dword ptr [rip+nf]
 jae low_finish
 lea rdx,[rip+fstart]
 mov eax,dword ptr [rdx+r13*4]
 mov dword ptr [rip+lo],eax
 lea rdx,[rip+fend]
 mov eax,dword ptr [rdx+r13*4]
 mov dword ptr [rip+hi],eax
 lea rdx,[rip+argc]
 mov eax,dword ptr [rdx+r13*4]
 mov dword ptr [rip+nv],eax
 lea rdx,[rip+mach]
 lea rdx,[rdx+r13*8+16]
 mov ecx,dword ptr [rip+nm]
 mov word ptr [rdx],cx
 mov dword ptr [rdx+4],eax
 xor ecx,ecx
low_params:
 cmp ecx,eax
 jae low_defs_start
 mov edx,r13d
 shl edx,4
 lea edx,[rdx+rcx+1024]
 lea rdi,[rip+vmap]
 mov dword ptr [rdi+rdx*4],ecx
 cmp dword ptr [rip+typed_mode],0
 je .Lmach_no_param_type
 mov eax,r13d
 shl eax,8
 add eax,ecx
 mov rdi,qword ptr [rip+typed_maps]
 mov dl,byte ptr [rdi+rax]
 lea rdi,[rip+machtypes]
 mov eax,r13d
 shl eax,8
 add eax,ecx
 mov byte ptr [rdi+rax],dl
 mov eax,dword ptr [rip+nv]
.Lmach_no_param_type:
 inc ecx
 jmp low_params
low_defs_start:
 mov r14d,dword ptr [rip+lo]
low_defs:
 cmp r14d,dword ptr [rip+hi]
 jae low_phi_start
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+r14],0
 je low_defs_next
 lea rdx,[rip+node_dst]
 cmp byte ptr [rdx+r14],255
 je low_defs_next
 cmp dword ptr [rip+sd_enabled],1
 jne .Lsd_keep_def
 imul eax,r14d,96
 lea rdx,[rip+records]
 mov r15d,dword ptr [rdx+rax+4]
 call sd_is_pure
 test eax,eax
 jz .Lsd_keep_def
 lea rdx,[rip+sd_live]
 lea eax,[r14+1]
 cmp byte ptr [rdx+rax],0
 je low_defs_next
.Lsd_keep_def:
 mov eax,dword ptr [rip+nv]
 lea rdx,[rip+vmap]
 lea ecx,[r14+1]
 mov dword ptr [rdx+rcx*4],eax
 cmp dword ptr [rip+typed_mode],0
 je .Lmach_no_def_type
.ifdef KRU_R309_CAPACITY
 cmp eax,254
 jae .Lmach_no_def_type
.endif
 mov r10d,eax
 lea rdx,[rip+owner]
 movzx eax,byte ptr [rdx+r14]
 shl eax,8
 lea rdx,[rip+node_dst]
 movzx edx,byte ptr [rdx+r14]
 add eax,edx
 mov rdx,qword ptr [rip+typed_maps]
 mov dl,byte ptr [rdx+rax]
 mov eax,r13d
 shl eax,8
 add eax,r10d
 lea rdi,[rip+machtypes]
 mov byte ptr [rdi+rax],dl
.Lmach_no_def_type:
 inc dword ptr [rip+nv]
low_defs_next:
 inc r14d
 jmp low_defs
low_phi_start:
 xor r14d,r14d
low_phi:
 cmp r14d,dword ptr [rip+np]
 jae low_temp_start
 lea eax,[r14+2048]
 call resolve
 lea edx,[r14+2048]
 cmp eax,edx
 jne low_phi_next
 cmp dword ptr [rip+sd_enabled],1
 jne .Lsd_keep_phi_def
 lea rdx,[rip+sd_live]
 cmp byte ptr [rdx+rax],0
 je low_phi_next
.Lsd_keep_phi_def:
 lea rdx,[rip+pnode]
 mov ecx,dword ptr [rdx+r14*4]
 cmp ecx,dword ptr [rip+lo]
 jb low_phi_next
 cmp ecx,dword ptr [rip+hi]
 jae low_phi_next
 mov edx,dword ptr [rip+nv]
 lea rdi,[rip+vmap]
 mov dword ptr [rdi+rax*4],edx
 cmp dword ptr [rip+typed_mode],0
 je .Lmach_no_phi_type
.ifdef KRU_R309_CAPACITY
 cmp edx,254
 jae .Lmach_no_phi_type
.endif
 mov r10d,edx
 lea rdx,[rip+pnode]
 mov eax,dword ptr [rdx+r14*4]
 lea rdx,[rip+owner]
 movzx eax,byte ptr [rdx+rax]
 shl eax,8
 lea rdx,[rip+pvar]
 add eax,dword ptr [rdx+r14*4]
 mov rdx,qword ptr [rip+typed_maps]
 mov dl,byte ptr [rdx+rax]
 mov eax,r13d
 shl eax,8
 add eax,r10d
 lea rdi,[rip+machtypes]
 mov byte ptr [rdi+rax],dl
.Lmach_no_phi_type:
 inc dword ptr [rip+nv]
low_phi_next:
 inc r14d
 jmp low_phi
low_temp_start:
 mov eax,dword ptr [rip+nv]
 mov dword ptr [rip+tempbase],eax
 mov dword ptr [rip+maxtemp],0
 mov dword ptr [rip+hasmul],0
 mov dword ptr [rip+zerov],255
 mov r14d,dword ptr [rip+lo]
low_temp:
 cmp r14d,dword ptr [rip+hi]
 jae low_temp_done
 mov edi,511
 mov esi,r14d
 call edge_count
 imul edx,r14d,96
 lea rcx,[rip+records]
 lea rcx,[rcx+rdx]
 cmp dword ptr [rcx+4],4
 jne low_temp_nomul
 mov dword ptr [rip+hasmul],1
low_temp_nomul:
 mov ecx,dword ptr [rcx+24]
 cmp ecx,eax
 cmova eax,ecx
 cmp eax,dword ptr [rip+maxtemp]
 jbe low_temp_next
 mov dword ptr [rip+maxtemp],eax
low_temp_next:
 inc r14d
 jmp low_temp
low_temp_done:
 mov eax,dword ptr [rip+tempbase]
 add eax,dword ptr [rip+maxtemp]
 cmp dword ptr [rip+hasmul],0
 je low_temp_check
 mov dword ptr [rip+zerov],eax
 inc eax
low_temp_check:
 cmp eax,254
.ifdef KRU_R309_CAPACITY
 jbe .L309_slots_ready
 call r309_forward_slots
.L309_slots_ready:
.else
 ja fail_machine_register_capacity
.endif
 mov dword ptr [rip+nedges],0
 mov dword ptr [rip+npatch],0
 cmp dword ptr [rip+hasmul],0
 je low_zero_done
 mov edi,dword ptr [rip+zerov]
 shl edi,8
 or edi,1
 xor esi,esi
 call emit
low_zero_done:
 mov edi,511
 mov esi,dword ptr [rip+lo]
 call copy_edge
 mov r13d,dword ptr [rip+lo]
low_node:
 cmp r13d,dword ptr [rip+hi]
 jae low_tramp_start
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+r13],0
 je low_next
 mov eax,dword ptr [rip+nm]
 lea rdx,[rip+inspos]
 mov dword ptr [rdx+r13*4],eax
 imul eax,r13d,96
 lea r14,[rip+records]
 add r14,rax
 mov r15d,dword ptr [r14+4]
 cmp dword ptr [rip+sd_enabled],1
 jne .Lsd_keep_insn
 call sd_is_pure
 test eax,eax
 jz .Lsd_keep_insn
 lea rdx,[rip+sd_live]
 lea eax,[r13+1]
 cmp byte ptr [rdx+rax],0
 je low_fallthrough
.Lsd_keep_insn:
 mov dword ptr [rip+packed],r15d
 cmp r15d,24
 jne .Lr58_not_hi
 mov dword ptr [rip+packed],25 /* Machine: high-half const */
.Lr58_not_hi:
 cmp r15d,25
 jne .Lr58_not_mul
 mov dword ptr [rip+packed],4  /* Machine: true i64 mul */
.Lr58_not_mul:
 cmp r15d,26
 jne .Lr58_not_lt
 mov dword ptr [rip+packed],24 /* Machine: signed i64 less-than */
.Lr58_not_lt:
 cmp r15d,27
 jb .Lr58_wideop_mapped
 cmp r15d,33
 ja .Lr58_wideop_mapped
 lea eax,[r15-1] /* HIR27..33 -> Machine26..32 */
 mov dword ptr [rip+packed],eax
.Lr58_wideop_mapped:
 cmp r15d,34
 jb .Lr58_unsignedop_mapped
 cmp r15d,37
 ja .Lr58_unsignedop_mapped
 lea eax,[r15-1] /* HIR34..37 -> Machine33..36 */
 mov dword ptr [rip+packed],eax
.Lr58_unsignedop_mapped:
 cmp r15d,38
 jne .Lr583_u32_shift_mapped
 mov dword ptr [rip+packed],37 /* HIR38: u32 logical SHR */
.Lr583_u32_shift_mapped:
 cmp r15d,40
 jne .Lr128_map_call
 mov dword ptr [rip+packed],38 /* Machine RET2 */
.Lr128_map_call:
 cmp r15d,41
 jne .Lr128_op_mapped
 mov dword ptr [rip+packed],39 /* Machine CALL2 */
.Lr128_op_mapped:
 mov eax,dword ptr [r14+8]
 test eax,eax
 jz low_no_dst
 call mapval
 shl eax,8
 or dword ptr [rip+packed],eax
low_no_dst:
 cmp r15d,1
 je low_const
 cmp r15d,24
 je low_const
 cmp r15d,5
 je low_call
 cmp r15d,41
 je low_call
 cmp r15d,42
 je low_fallthrough /* paired high value materializes in CALL2 dst+1 */
 cmp r15d,7
 je low_jump
 mov eax,dword ptr [r14+12]
 call mapval
 cmp r15d,6
 je low_ret
 cmp r15d,40
 je low_ret_two
 shl eax,16
 or dword ptr [rip+packed],eax
 cmp r15d,8
 je low_branch
 cmp r15d,11
 je low_emit
 mov eax,dword ptr [r14+16]
 call mapval
 shl eax,24
 or dword ptr [rip+packed],eax
low_emit:
 mov edi,dword ptr [rip+packed]
 xor esi,esi
 call emit
 cmp r15d,4
 jne low_fallthrough
 mov eax,dword ptr [r14+8]
 call mapval
 mov edi,eax
 shl edi,8
 shl eax,16
 or edi,eax
 mov eax,dword ptr [rip+zerov]
 shl eax,24
 or edi,eax
 or edi,15
 xor esi,esi
 call emit
 jmp low_fallthrough
low_const:
 mov edi,dword ptr [rip+packed]
 mov esi,dword ptr [r14+20]
 call emit
 jmp low_fallthrough
low_ret_two:
 shl eax,8
 or dword ptr [rip+packed],eax
 mov eax,dword ptr [r14+16]
 call mapval
 shl eax,16
 or eax,dword ptr [rip+packed]
 mov edi,eax
 xor esi,esi
 call emit
 jmp low_next
low_ret:
 shl eax,8
 or eax,6
 mov edi,eax
 xor esi,esi
 call emit
 jmp low_next
low_jump:
 mov edi,r13d
 mov esi,dword ptr [r14+20]
 call copy_edge
 mov edi,7
 mov esi,dword ptr [r14+20]
 call emit
 call add_patch
 jmp low_next
low_branch:
 mov edi,dword ptr [rip+packed]
 mov esi,dword ptr [r14+20]
 call emit
 mov dword ptr [rip+branch_patch],eax
 mov edi,r13d
 mov esi,dword ptr [r14+20]
 call edge_count
 test eax,eax
 jz low_branch_direct
 mov eax,dword ptr [rip+nedges]
 cmp eax,511
 jae fail
 lea rdx,[rip+edge_source]
 mov dword ptr [rdx+rax*4],r13d
 lea rdx,[rip+edge_target]
 mov ecx,dword ptr [r14+20]
 mov dword ptr [rdx+rax*4],ecx
 lea rdx,[rip+edge_patch]
 mov ecx,dword ptr [rip+branch_patch]
 mov dword ptr [rdx+rax*4],ecx
 inc dword ptr [rip+nedges]
 jmp low_fallthrough
low_branch_direct:
 mov eax,dword ptr [rip+branch_patch]
 call add_patch
 jmp low_fallthrough
low_call:
 xor ebx,ebx
low_call_arg:
 cmp ebx,dword ptr [r14+24]
 jae low_call_emit
 mov eax,dword ptr [r14+rbx*4+32]
 call mapval
 mov esi,eax
 mov edi,dword ptr [rip+tempbase]
 add edi,ebx
 call emit_move
 inc ebx
 jmp low_call_arg
low_call_emit:
 mov eax,dword ptr [r14+16]
 shl eax,16
 or dword ptr [rip+packed],eax
 mov eax,dword ptr [rip+tempbase]
 shl eax,24
 or dword ptr [rip+packed],eax
 mov edi,dword ptr [rip+packed]
 mov esi,dword ptr [r14+24]
 call emit
low_fallthrough:
 mov edi,r13d
 lea esi,[r13+1]
 call copy_edge
low_next:
 inc r13d
 jmp low_node
low_tramp_start:
 xor r13d,r13d
low_tramp:
 cmp r13d,dword ptr [rip+nedges]
 jae low_patch_start
 lea rdx,[rip+edge_patch]
 mov eax,dword ptr [rdx+r13*4]
 lea rdx,[rip+mach]
 add rdx,qword ptr [rip+ioff]
 mov ecx,dword ptr [rip+nm]
 mov dword ptr [rdx+rax*8+4],ecx
 lea rdx,[rip+edge_source]
 mov edi,dword ptr [rdx+r13*4]
 lea rdx,[rip+edge_target]
 mov esi,dword ptr [rdx+r13*4]
 call copy_edge
 lea rdx,[rip+edge_target]
 mov esi,dword ptr [rdx+r13*4]
 mov edi,7
 call emit
 call add_patch
 inc r13d
 jmp low_tramp
low_patch_start:
 /* The legacy function table requires a final RET even after trampolines. */
 mov eax,dword ptr [rip+nm]
 dec eax
 lea rdx,[rip+mach]
 add rdx,qword ptr [rip+ioff]
 cmp byte ptr [rdx+rax*8],6
 je low_patch_init
 cmp byte ptr [rdx+rax*8],38
 je low_patch_init
 /* PHI trampolines are emitted after executable returns. Their unreachable
    terminating witness must still match a pair function's declared ABI.
    Use private, initialized, exactly typed registers; never retag a live
    parameter or weaken the Machine return verifier. */
 cmp dword ptr [rip+pair_mode],0
 je .Llow_scalar_dummy
 mov ecx,dword ptr [rip+lf]
 mov rdx,qword ptr [rip+typed_return_hi]
 cmp byte ptr [rdx+rcx],0
 je .Llow_scalar_dummy
 mov r10d,dword ptr [rip+tempbase]
 add r10d,dword ptr [rip+maxtemp]
 add r10d,dword ptr [rip+hasmul]
 cmp r10d,252
 ja fail_machine_register_capacity
 mov eax,ecx
 shl eax,8
 add eax,r10d
 lea rdi,[rip+machtypes]
 mov rdx,qword ptr [rip+typed_returns]
 mov dl,byte ptr [rdx+rcx]
 mov byte ptr [rdi+rax],dl
 mov rdx,qword ptr [rip+typed_return_hi]
 mov dl,byte ptr [rdx+rcx]
 mov byte ptr [rdi+rax+1],dl
 mov edi,r10d
 shl edi,8
 or edi,1
 xor esi,esi
 call emit
 lea edi,[r10+1]
 shl edi,8
 or edi,1
 call emit
 lea edi,[r10+1]
 shl edi,16
 mov eax,r10d
 shl eax,8
 or edi,eax
 or edi,38
 call emit
 jmp low_patch_init
.Llow_scalar_dummy:
 mov edi,1
 xor esi,esi
 call emit
 mov edi,6
 xor esi,esi
 call emit
low_patch_init:
 xor r13d,r13d
low_patch:
 cmp r13d,dword ptr [rip+npatch]
 jae low_fun_done
 lea rdx,[rip+patches]
 mov eax,dword ptr [rdx+r13*4]
 lea rdx,[rip+mach]
 add rdx,qword ptr [rip+ioff]
 lea rdx,[rdx+rax*8+4]
 mov ecx,dword ptr [rdx]
 lea rdi,[rip+inspos]
 mov ecx,dword ptr [rdi+rcx*4]
 mov dword ptr [rdx],ecx
 inc r13d
 jmp low_patch
low_fun_done:
 mov r13d,dword ptr [rip+lf]
 lea rdx,[rip+mach]
 lea rdx,[rdx+r13*8+16]
 movzx eax,word ptr [rdx]
 mov ecx,dword ptr [rip+nm]
 sub ecx,eax
 cmp ecx,511
 ja fail_machine_body_capacity
 mov word ptr [rdx+2],cx
 inc dword ptr [rip+lf]
 jmp low_fun
low_finish:
 mov eax,dword ptr [rip+nm]
 lea rdx,[rip+mach]
 mov dword ptr [rdx+12],eax
 lea eax,[rax*8]
 add eax,dword ptr [rip+ioff]
 mov dword ptr [rip+mach_size],eax
 /* R58.7: type-bearing machine witness. Each function retains its ABI
    signature and all SSA-defined virtual register scalar identities. Edge
    copy/call staging scratch vregs have tag 0 (not yet register-classified). */
 cmp dword ptr [rip+typed_mode],0
 je .Lmach_complete
 lea rdi,[rip+mach]
 mov rax,0x30364843414d524b /* KRMACH60 */
 cmp dword ptr [rip+nm],511
 ja .Lmach_use62
 cmp dword ptr [rip+pair_mode],0
 jne .Lmach_use62
 cmp dword ptr [rip+rotate_mode],0
 jne .Lmach_use62
 cmp dword ptr [rip+float_bits_mode],0
 je .Lmach_abi_magic_ready
.Lmach_use62:
 mov rax,0x32364843414d524b /* KRMACH62 */
.Lmach_abi_magic_ready:
 cmp dword ptr [rip+nm],511
 jbe .Lmach_aggregate_magic_ready
 movabs rax,0x31363143414d524b /* KRMAC161, checked per-function bodies */
.Lmach_aggregate_magic_ready:
 mov qword ptr [rdi],rax
 mov edx,dword ptr [rip+mach_size]
 add rdi,rdx
 mov rax,0x30365059544d524b /* KRMTYP60 */
 cmp dword ptr [rip+nm],511
 ja .Lmach_type_use62
 cmp dword ptr [rip+pair_mode],0
 jne .Lmach_type_use62
 cmp dword ptr [rip+rotate_mode],0
 jne .Lmach_type_use62
 cmp dword ptr [rip+float_bits_mode],0
 je .Lmach_type_magic_ready
.Lmach_type_use62:
 mov rax,0x32365059544d524b /* KRMTYP62 */
.Lmach_type_magic_ready:
 mov qword ptr [rdi],rax
 mov eax,dword ptr [rip+nf]
 mov dword ptr [rdi+8],eax
 mov eax,dword ptr [rip+nm]
 mov dword ptr [rdi+12],eax
 add rdi,16
 xor ecx,ecx
.Lmach_fn:
 cmp ecx,dword ptr [rip+nf]
 jae .Lmach_witness_done
 mov rdx,qword ptr [rip+typed_returns]
 mov al,byte ptr [rdx+rcx]
 mov byte ptr [rdi],al
 inc rdi
 mov eax,ecx
 shl eax,8
 mov rdx,qword ptr [rip+typed_maps]
 add rdx,rax
 lea r8,[rip+argc]
 mov r9d,dword ptr [r8+rcx*4]
 xor r8d,r8d
.Lmach_args:
 cmp r8d,16
 jae .Lmach_fn_next
 xor eax,eax
 cmp r8d,r9d
 jae .Lmach_arg_store
 mov al,byte ptr [rdx+r8]
.Lmach_arg_store:
 mov byte ptr [rdi],al
 inc rdi
 inc r8d
 jmp .Lmach_args
.Lmach_fn_next:
 mov eax,ecx
 shl eax,8
 lea rsi,[rip+machtypes]
 add rsi,rax
 push rcx
 mov ecx,256
 rep movsb
 pop rcx
 inc ecx
 jmp .Lmach_fn
.Lmach_witness_done:
 cmp dword ptr [rip+pair_mode],0
 jne .Lmach_witness_pair_tail
 cmp dword ptr [rip+nm],511
 ja .Lmach_zero_second_tags
 cmp dword ptr [rip+rotate_mode],0
 jne .Lmach_zero_second_tags
 cmp dword ptr [rip+float_bits_mode],0
 je .Lmach_witness_tail_done
.Lmach_zero_second_tags:
 /* KRMTYP62 includes one high-return tag per function. For pure
    binary64-bit arithmetic there is no second return: all zeros. */
 mov ecx,dword ptr [rip+nf]
 xor eax,eax
 rep stosb
 jmp .Lmach_witness_tail_done
.Lmach_witness_pair_tail:
 mov rsi,qword ptr [rip+typed_return_hi]
 mov ecx,dword ptr [rip+nf]
 rep movsb
.Lmach_witness_tail_done:
 lea rdx,[rip+mach]
 sub rdi,rdx
 cmp rdi,32768
 ja fail
 mov dword ptr [rip+mach_size],edi
.Lmach_complete:
 ret
add_patch:
 mov ecx,dword ptr [rip+npatch]
 cmp ecx,511
 jae fail
 lea rdx,[rip+patches]
 mov dword ptr [rdx+rcx*4],eax
 inc dword ptr [rip+npatch]
 ret
.section .rodata
rw_flag: .asciz "--experimental-growth"
.set rw_flag_len,.-rw_flag
rw_prune_flag: .asciz "--experimental-prune"
.set rw_prune_flag_len,.-rw_prune_flag
rw_mutate_flag: .asciz "--experimental-mutate"
.set rw_mutate_flag_len,.-rw_mutate_flag
rw_effects_flag: .asciz "--experimental-effects"
.set rw_effects_flag_len,.-rw_effects_flag
sc_flag: .asciz "--experimental-ssa-cse"
.set sc_flag_len,.-sc_flag
st_check_flag: .asciz "--experimental-ssa-check-handle"
.set st_check_flag_len,.-st_check_flag
st_flag: .asciz "--experimental-ssa-txn-graph"
.set st_flag_len,.-st_flag
sg_flag: .asciz "--experimental-ssa-graph"
.set sg_flag_len,.-sg_flag
sd_flag: .asciz "--experimental-ssa-demand"
.set sd_flag_len,.-sd_flag
error_msg: .ascii "ssa37: invalid, undefined, noncanonical, or capacity-exceeding IR\n"
.set error_len,.-error_msg
machine_register_capacity_msg: .ascii "ssa37: compiler capacity: maximum 254 Machine virtual registers per function during SSA lowering\n"
.set machine_register_capacity_len,.-machine_register_capacity_msg
machine_body_capacity_msg: .ascii "ssa37: compiler capacity: maximum 511 lowered Machine records per function\n"
.set machine_body_capacity_len,.-machine_body_capacity_msg
machine_module_capacity_msg: .ascii "ssa37: compiler capacity: maximum 65535 lowered Machine records per module\n"
.set machine_module_capacity_len,.-machine_module_capacity_msg
phi_capacity_msg: .ascii "ssa37: compiler capacity: maximum 1024 provisional PHIs in the SSA workspace\n"
.set phi_capacity_len,.-phi_capacity_msg
ssa_replay_msg: .ascii "ssa37: SSA replay differs from the canonical reconstruction\n"
.set ssa_replay_len,.-ssa_replay_msg
replay_digest_msg: .ascii "ssa37: SSA replay digest mismatch\n"
.set replay_digest_len,.-replay_digest_msg
.section .bss
.align 16
input:
 .ifdef KRU_FUSED_ONEPASS
 .skip 1048584
 .else
 .skip 1056776
 .endif
hir: .skip 32768
ssa: .skip 1048584
mach: .skip 32768
fn161_core_begin:
input_size: .long 0
hir_size: .long 0
ssa_size: .long 0
mach_size: .long 0
mode: .long 0
typed_mode: .long 0
typed_returns: .quad 0
typed_return_hi: .quad 0
pair_mode: .long 0
float_bits_mode: .long 0
typed_maps: .quad 0
callee_returns: .quad 0
callee_return_hi: .quad 0
callee_maps: .quad 0
nf: .long 0
nn: .long 0
np: .long 0
nm: .long 0
mach_capacity: .long 0
ioff: .quad 0
changed: .long 0
fstart: .skip 256
fend: .skip 256
argc: .skip 256
owner: .skip 512
node_dst: .skip 512
reachable: .skip 512
pred: .skip 32768 /*512 rows x512 bits; synthetic predecessor511 */
cache: .skip 524288
records: .skip 49152
pnode: .skip 4096
pvar: .skip 4096
pval: .skip 2097152
alias: .skip 16384
dom: .skip 32768
domtemp: .skip 64
vmap: .skip 16384
machtypes: .skip 16384
ci_at: .long 0
ci_result: .byte 0
ci_args: .byte 0
ci_callee: .long 0
ci_caller: .long 0
ci_argc: .long 0
ci_param_count: .long 0
ci_callee_start: .long 0
ci_callee_end: .long 0
ci_body_len: .long 0
ci_ret_count: .long 0
ci_new_len: .long 0
ci_delta: .long 0
ci_caller_types: .quad 0
ci_callee_types: .quad 0
ci_vmap: .skip 256
ci_reserved: .skip 256
ci_records: .skip 1024
.align 8
rw_enabled: .long 0
rw_prune_enabled: .long 0
rw_effects_enabled: .long 0
st_enabled: .long 0
st_check_enabled: .long 0
st_check_result: .byte 0
sc_enabled: .long 0
sc_merges: .long 0
sc_plan: .skip 16384
sg_enabled: .long 0
sg_nvalues: .long 0
sg_nedges: .long 0
sg_outsize: .long 0
sg_valid: .skip 4096
sg_counts: .skip 16384
sg_values: .skip 49152
sg_hash: .quad 0
sd_enabled: .long 0
sd_top: .long 0
sd_live: .skip 4096
sd_queue: .skip 16384
rw_arena: .skip 4096             /* 511+1 prospective typed-HIR nodes */
rw_add_opcode: .long 0
rw_dest: .long 0
rw_x: .long 0
rw_factor: .long 0
rw_temp: .long 0
rw_insert_record: .quad 0
rw_replace_record: .quad 0
ab_barrier: .skip 512
r174_values: .skip 1024 /* 256 local constant values, reuse R79 fact bytes */
ab_known: .skip 256
r175_known64: .skip 256
ab_seen: .skip 256
ab_kind: .long 0
ab_dest: .long 0
ab_a: .long 0
ab_b: .long 0
ab_ka: .long 0
ab_kb: .long 0
.align 8
.ifdef KRU_FUSED_ONEPASS
.balign 4096
.endif
gb_in: .skip 131072
gb_out: .skip 131072
.ifdef KRU_FUSED_ONEPASS
.balign 4096
.endif
gb_ready: .skip 512
gb_state: .skip 256
gb_active: .long 0
gb_rounds: .long 0
gb_changed: .long 0
ec_opcode: .long 0
ec_dest: .long 0
ec_left: .long 0
ec_right: .long 0
ec_written: .skip 256
.balign 8
ec_leaders: .skip 64
/* R78 state: first ten values are contiguous for nonalias proof. */
/* R78 two-term affine bricks (first 9 scalar regs contiguous). */
sp_zero_sum: .long 0
sp_sum: .long 0
sp_zero_index: .long 0
sp_index: .long 0
sp_condition: .long 0
sp_term: .long 0
sp_sumtemp: .long 0
sp_one: .long 0
sp_step: .long 0
sp_bound: .long 0
sp_formal: .long 0
sp_kind: .long 0
sp_tag: .long 0
sp_subop: .long 0
sp_orop: .long 0
sp_mulop: .long 0
sp_addop: .long 0
sp_shiftop: .long 0
ap_zero_sum: .long 0
ap_sum: .long 0
ap_zero_index: .long 0
ap_index: .long 0
ap_condition: .long 0
ap_product: .long 0
ap_affine: .long 0
ap_sumtmp: .long 0
ap_one: .long 0
ap_step: .long 0
ap_bound: .long 0
ap_coefficient: .long 0
ap_offset: .long 0
ap_subop: .long 0
ap_orop: .long 0
ap_mulop: .long 0
ap_addop: .long 0
ap_shiftop: .long 0
ap_tag: .long 0
ai_sum: .long 0
ai_index: .long 0
ai_tmp: .long 0
ai_one: .long 0
ai_step: .long 0
ai_sum_zero: .long 0
ai_index_zero: .long 0
ai_head: .long 0
ai_exit: .long 0
ai_bound: .long 0
ai_cond: .long 0
ai_subop: .long 0
ai_orop: .long 0
ai_mulop: .long 0
ai_shiftop: .long 0
ai_tag: .long 0
fm_head: .long 0
fm_exit: .long 0
fm_terms_count: .long 0
fm_sum_zero: .long 0
fm_sum: .long 0
fm_index_zero: .long 0
fm_index: .long 0
fm_condition: .long 0
fm_bound: .long 0
fm_one: .long 0
fm_step_temp: .long 0
fm_terms: .zero 4
fm_temps: .zero 4
fl_head: .long 0
fl_exit: .long 0
fl_sum_zero: .long 0
fl_sum: .long 0
fl_index_zero: .long 0
fl_index: .long 0
fl_product: .long 0
fl_bound: .long 0
fl_condition: .long 0
fl_tmp: .long 0
fl_acc_tmp: .long 0
fl_one: .long 0
fl_step: .long 0
lh_header: .long 0
lh_tail: .long 0
lh_candidate: .long 0
lh_dst: .long 0
lh_src_a: .long 0
lh_src_b: .long 0
lh_saved_record: .quad 0
lh_prev_dst: .long 0
lh_uses_prev: .long 0
lh_extended: .long 0
fl_folded: .zero 64
chain_alias: .skip 256
chain_op: .byte 0
chain_a: .byte 0
chain_b: .byte 0
copydest: .skip 1024
inspos: .skip 2048
patches: .skip 2048
edge_source: .skip 2048
edge_target: .skip 2048
edge_patch: .skip 2048
lf: .long 0
lo: .long 0
hi: .long 0
nv: .long 0
tempbase: .long 0
maxtemp: .long 0
hasmul: .long 0
zerov: .long 0
nedges: .long 0
npatch: .long 0
branch_patch: .long 0
packed: .long 0
rotate_mode: .long 0
fn161_core_end:
.section .note.GNU-stack,"",@progbits

.include "compiler/ssa/function161.S"

.ifndef KRU_FUSED_ONEPASS
.include "compiler/ssa/fnir150.S"
.include "compiler/native_driver/sha256.S"
.endif

.ifdef KRU_R309_CAPACITY
.include "compiler/ssa/forward_slots309.S"
.endif
