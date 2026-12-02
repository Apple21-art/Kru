/* R275 opt-in native SSA32 proof for acyclic control-flow graphs.
 * Runs only after the existing strict IR32/ABI/definite-assignment verifier.
 * A topological CFG walk constructs a separately numbered definition for
 * every write, plus an independent PHI value for each differing join slot.
 * PHI inputs retain predecessor ordinals; liveness recursively traces both
 * ordinary instruction dependencies and edge-indexed PHI operands.
 * This remains a PROOF layer. The checked IR32 emitter emits final ELF.
 * Cycles, unreachable blocks, >16 incoming edges/join, budget overruns,
 * ownership and unsupported operations fail closed. No C/LLVM/Python runtime.
 */
.section .text
r275_verify_cfg:
    mov dword ptr [rip+r275_any_capture],0
    xor r12d,r12d
.L275_fn:
    cmp r12d,[rip+r247_functions]
    jae .L275_all_done
    mov rbx,r12
    shl rbx,6
    add rbx,[rip+r247_table]
    mov eax,[rbx+4]
    cmp eax,65536           /* cap per-function CFG worklist + predecessor matrix */
    ja r246_bad
    mov [rip+r275_n],eax
    mov eax,[rbx+24]
    mov [rip+r275_v],eax
    test eax,eax
    jz r246_bad
    mov ecx,[rip+r275_n]
    imul rax,rcx             /* N*V <= 262144 (bounded CFG proof budget) */
    cmp rax,262144
    ja r246_bad
    mov [rip+r275_cells],eax
    mov edx,[rip+r275_v]
    shl rdx,2
    mov [rip+r275_stride],rdx
    mov r8,rax
    add r8,rcx
    add r8,17                /* params + records + all possible PHIs */
    cmp r8,0x7fffffff
    ja r246_bad
    mov [rip+r275_limit],r8d
    mov r9,rax
    shl r9,4                 /* up to 16 input edges per PHI cell */
    cmp r9,1048576
    jbe .L275_cap_ready
    mov r9,1048576
.L275_cap_ready:
    mov [rip+r275_edge_cap],r9d
    /* Single zeroed mmap for all CFG, SSA, PHI and liveness metadata.
     * 8*C + 143*N + 14*ID + 12*edgeCap + 64 <= ~29 MiB
     * for N<=65536, C=N*V<=262144. Demand-zero physical pages are touched
     * only for actual graphs/PHI edges; straight-line R274 has no cost. */
    mov rsi,rax
    shl rsi,3
    mov rdx,rcx
    imul rdx,143
    add rsi,rdx
    mov rdx,r8
    imul rdx,14
    add rsi,rdx
    mov rdx,r9
    imul rdx,12
    add rsi,rdx
    add rsi,64
    mov [rip+r275_size],rsi
    xor edi,edi
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js r246_bad
    mov [rip+r275_map],rax
    mov rcx,[rip+r275_cells]
    lea rax,[rax+rcx*4]
    mov [rip+r275_phi_cell],rax
    lea rax,[rax+rcx*4]
    mov [rip+r275_indeg],rax
    mov ecx,[rip+r275_n]
    lea rax,[rax+rcx*4]
    mov [rip+r275_seen],rax
    lea rax,[rax+rcx*4]
    mov [rip+r275_queue],rax
    lea rax,[rax+rcx*4]
    mov [rip+r275_preds],rax
    shl rcx,6
    add rax,rcx
    mov [rip+r275_rec_edges],rax
    add rax,rcx
    mov [rip+r275_rec_counts],rax
    mov ecx,[rip+r275_n]
    add rax,rcx
    mov [rip+r275_roots],rax
    add rax,rcx
    mov [rip+r275_origins],rax
    mov ecx,[rip+r275_limit]
    lea rax,[rax+rcx*4]
    mov [rip+r275_types],rax
    add rax,rcx
    mov [rip+r275_phi_heads],rax
    lea rax,[rax+rcx*4]
    mov [rip+r275_live],rax
    add rax,rcx
    mov [rip+r275_work],rax
    lea rax,[rax+rcx*4]
    mov [rip+r275_phi_edges],rax
    mov dword ptr [rip+r275_next_id],0
    mov dword ptr [rip+r275_edge_used],0
    mov dword ptr [rip+r275_stack_count],0
    mov dword ptr [rip+r275_queue_head],0
    mov dword ptr [rip+r275_queue_tail],1
    mov rdx,[rip+r275_queue]
    mov dword ptr [rdx],0
    mov eax,[rbx]
    mov [rip+r275_first],eax
    /* Construct incoming edge counts. Branch targets are absolute ordinals.
     * Each function's entry must have no incoming CFG edge. */
    xor r15d,r15d
.L275_build:
    cmp r15d,[rip+r275_n]
    jae .L275_build_complete
    call r275_set_record
    movzx eax,byte ptr [r14]
    cmp eax,7
    je .L275_branch_edge
    cmp eax,8
    je .L275_branch_edge
    cmp eax,6
    je .L275_build_next
    cmp eax,110
    je .L275_build_next
    jmp .L275_fall_edge
.L275_branch_edge:
    mov edi,[r14+16]
    sub edi,[rip+r275_first]
    jc r246_bad
    cmp edi,[rip+r275_n]
    jae r246_bad
    call r275_count_edge
    cmp byte ptr [r14],7
    je .L275_build_next
.L275_fall_edge:
    lea edi,[r15+1]
    cmp edi,[rip+r275_n]
    jae r246_bad
    call r275_count_edge
.L275_build_next:
    inc r15d
    jmp .L275_build
.L275_build_complete:
    mov rdx,[rip+r275_indeg]
    cmp dword ptr [rdx],0
    jne r246_bad
    /* Entry holds all formals, independently typed and SSA-numbered. */
    mov rdx,[rip+r275_map]
    mov [rip+r275_row],rdx
    xor r15d,r15d
.L275_params:
    cmp r15d,[rbx+8]
    jae .L275_walk
    mov edi,r15d
    mov esi,-1
    call r275_new_value
    inc r15d
    jmp .L275_params
.L275_walk:
    mov ecx,[rip+r275_queue_head]
    cmp ecx,[rip+r275_queue_tail]
    jae .L275_topo_complete
    mov rdx,[rip+r275_queue]
    mov r15d,[rdx+rcx*4]
    inc ecx
    mov [rip+r275_queue_head],ecx
    call r275_set_record
    /* The map for this node contains the join-specific incoming IDs. */
    mov eax,r15d
    imul rax,[rip+r275_stride]
    add rax,[rip+r275_map]
    mov [rip+r275_row],rax
    call r275_dispatch
    /* Export post-state along every successor; a branch is an effect root. */
    movzx eax,byte ptr [r14]
    cmp eax,6
    je .L275_walk
    cmp eax,110
    je .L275_walk
    cmp eax,7
    je .L275_export_branch
    cmp eax,8
    je .L275_export_branch
    jmp .L275_export_fall
.L275_export_branch:
    mov edi,[r14+16]
    sub edi,[rip+r275_first]
    call r275_merge_edge
    cmp byte ptr [r14],7
    je .L275_walk
.L275_export_fall:
    lea edi,[r15+1]
    call r275_merge_edge
    jmp .L275_walk
.L275_topo_complete:
    mov eax,[rip+r275_queue_head]
    cmp eax,[rip+r275_n]      /* reject cycles and unreachable regions */
    jne r246_bad
    /* Independently revalidate every PHI edge against its predecessor's
     * final out-state and the exact typed incoming value, even when dead. */
    call r275_verify_phis
    /* Reachability of values/PHIs from observable returns/effects. */
    xor r15d,r15d
.L275_seed:
    cmp r15d,[rip+r275_n]
    jae .L275_trace
    mov rdx,[rip+r275_roots]
    cmp byte ptr [rdx+r15],0
    je .L275_seed_next
    mov edi,r15d
    call r275_demand_record
.L275_seed_next:
    inc r15d
    jmp .L275_seed
.L275_trace:
    mov ecx,[rip+r275_stack_count]
    test ecx,ecx
    jz .L275_fn_done
    dec ecx
    mov [rip+r275_stack_count],ecx
    mov rdx,[rip+r275_work]
    mov eax,[rdx+rcx*4]
    mov rdx,[rip+r275_origins]
    mov edi,[rdx+rax*4]
    cmp edi,-1
    je .L275_trace
    cmp edi,-2
    je .L275_trace_phi
    cmp edi,[rip+r275_n]
    jae r246_bad
    call r275_demand_record
    jmp .L275_trace
.L275_trace_phi:
    mov rdx,[rip+r275_phi_heads]
    mov r15d,[rdx+rax*4]
    test r15d,r15d
    jz r246_bad                /* a live PHI cannot have zero incoming edges */
.L275_phi_follow:
    test r15d,r15d
    jz .L275_trace
    cmp r15d,[rip+r275_edge_used]
    ja r246_bad
    mov rdx,[rip+r275_phi_edges]
    lea ecx,[r15+r15*2]
    lea rdx,[rdx+rcx*4-12]
    mov eax,[rdx+4]
    mov r15d,[rdx+8]
    call r275_demand_value
    jmp .L275_phi_follow
.L275_fn_done:
    cmp dword ptr [rip+r277_dce],0
    je .L277_dag_no_dce
    mov rdi,[rip+r275_origins]
    mov rsi,[rip+r275_live]
    mov ecx,[rip+r275_next_id]
    mov r8d,[rip+r275_first]
    mov r9d,[rip+r275_n]
    mov r10d,1 /* local origin ordinal */
    call r277_collect
.L277_dag_no_dce:
    cmp dword ptr [rip+r280_emit_edges],0
    je .L280_skip_1
    mov edi,1
    call r280_collect_function
.L280_skip_1:
    mov rdi,[rip+r275_map]
    mov rsi,[rip+r275_size]
    mov eax,11                  /* munmap: no accumulation across functions */
    syscall
    cmp rax,0
    jne r246_bad
    inc r12d
    jmp .L275_fn
.L275_all_done:
    cmp dword ptr [rip+r275_any_capture],0
    je r246_bad
    ret

/* Per-record pointer; local ordinal r15. Preserve r15/rbx/r12. */
r275_set_record:
    mov eax,[rip+r275_first]
    add eax,r15d
    mov rdx,rax
    imul rdx,20
    add rdx,[rip+r247_record_start]
    mov r14,rdx
    ret
r275_count_edge:
    mov rdx,[rip+r275_indeg]
    add dword ptr [rdx+rdi*4],1
    jc r246_bad
    ret
r275_dispatch:
    movzx eax,byte ptr [r14]
    cmp eax,7
    je .L275_d_jump
    cmp eax,8
    je .L275_d_branch
    cmp eax,1
    je .L275_d_definition
    cmp eax,25
    je .L275_d_definition
    cmp eax,43             /* getc is effectful */
    je .L275_d_effect_definition
    cmp eax,42             /* puts returns scalar status */
    je .L275_d_effect_definition
    cmp eax,5
    je .L275_d_call
    cmp eax,111
    je .L275_d_capture
    cmp eax,6
    je .L275_d_return
    cmp eax,110
    je .L275_d_pair_return
    cmp eax,38             /* putc has an operand and an effect */
    je .L275_d_effect_unary
    cmp eax,11             /* copy */
    je .L275_d_unary
    cmp eax,55             /* f64 bitcast */
    je .L275_d_unary
    cmp eax,56             /* integer-to-f64 */
    je .L275_d_unary
    cmp eax,61             /* sqrt */
    je .L275_d_unary
    cmp eax,76
    jb .L275_d_try_binary
    cmp eax,83
    jbe .L275_d_unary
    cmp eax,90
    je .L275_d_unary
    cmp eax,91
    je .L275_d_unary
    cmp eax,92
    je .L275_d_binary
    cmp eax,93
    jb .L275_d_try_binary
    cmp eax,97
    jbe .L275_d_unary
    cmp eax,98
    je .L275_d_effect_definition
    cmp eax,99
    je .L275_d_effect_unary
    cmp eax,100
    je .L275_d_effect_definition
    cmp eax,101
    je .L275_d_effect_definition
.L275_d_try_binary:
    /* Typed scalar integer/f64 operations; no heap, buffer, owner or
     * raw syscall operations until effect/ownership proof is integrated. */
    cmp eax,2
    jb r246_bad
    cmp eax,4
    jbe .L275_d_binary
    cmp eax,9
    je .L275_d_binary
    cmp eax,12
    je .L275_d_binary
    cmp eax,14
    je .L275_d_binary
    cmp eax,17
    jb r246_bad
    cmp eax,41
    jbe .L275_d_binary
    cmp eax,44
    jb r246_bad
    cmp eax,51
    jbe .L275_d_binary
    cmp eax,57
    jb r246_bad
    cmp eax,59
    jbe .L275_d_binary
    jmp r246_bad
.L275_d_effect_unary:
    call r275_mark_effect
.L275_d_unary:
    mov edi,[r14+8]
    call r275_use_value
    jmp .L275_d_definition
.L275_d_binary:
    /* Possible trap and MXCSR-status instructions are effect roots even
     * when their produced scalar is not demanded by a return. */
    movzx eax,byte ptr [r14]
    cmp eax,17
    je .L275_d_trapping_binary
    cmp eax,18
    je .L275_d_trapping_binary
    cmp eax,22
    je .L275_d_trapping_binary
    cmp eax,23
    je .L275_d_trapping_binary
    cmp eax,29
    je .L275_d_trapping_binary
    cmp eax,30
    je .L275_d_trapping_binary
    cmp eax,31
    je .L275_d_trapping_binary
    cmp eax,32
    je .L275_d_trapping_binary
    cmp eax,35
    je .L275_d_trapping_binary
    cmp eax,36
    je .L275_d_trapping_binary
    cmp eax,39
    je .L275_d_trapping_binary
    cmp eax,40
    je .L275_d_trapping_binary
    cmp eax,44
    jb .L275_d_nontrapping_binary
    cmp eax,47
    jbe .L275_d_trapping_binary
    cmp eax,57
    jb .L275_d_nontrapping_binary
    cmp eax,59
    jbe .L275_d_trapping_binary
    jmp .L275_d_nontrapping_binary
.L275_d_trapping_binary:
    call r275_mark_effect
.L275_d_nontrapping_binary:
    mov edi,[r14+8]
    call r275_use_value
    mov edi,[r14+12]
    call r275_use_value
    jmp .L275_d_definition
.L275_d_effect_definition:
    call r275_mark_effect
.L275_d_definition:
    mov edi,[r14+4]
    mov esi,r15d
    call r275_new_value
    jmp .L275_d_advance
.L275_d_call:
    call r275_mark_effect
    /* CALL arguments are u32 register IDs in a contiguous verified range.
     * Their operand associations are independent SSA use edges. */
    xor esi,esi
.L275_d_call_arguments:
    cmp esi,[r14+16]
    jae .L275_d_call_result
    mov edi,[r14+12]
    add edi,esi
    jc r246_bad
    call r275_use_value
    inc esi
    jmp .L275_d_call_arguments
.L275_d_call_result:
    mov edi,[r14+4]
    mov esi,r15d
    call r275_new_value
    jmp .L275_d_advance
.L275_d_capture:
    /* The independent typed IR32 verifier proved a preceding CALL and
     * forbids incoming branches that could bypass its paired capture. */
    cmp byte ptr [r14-20],5
    jne r246_bad
    mov edi,[r14-16]          /* CALL first-result source vreg */
    call r275_use_value       /* provenance edge to first call definition */
    mov edi,[r14+4]
    mov esi,r15d
    call r275_new_value
    inc dword ptr [rip+r275_any_capture]
    jmp .L275_d_advance
.L275_d_return:
    call r275_mark_effect
    mov edi,[r14+4]
    call r275_use_value
    jmp .L275_d_advance
.L275_d_pair_return:
    call r275_mark_effect
    mov edi,[r14+4]
    call r275_use_value
    mov edi,[r14+8]
    call r275_use_value
    jmp .L275_d_advance
.L275_d_jump:
    call r275_mark_effect     /* branch is an observable control root */
    jmp .L275_d_advance
.L275_d_branch:
    call r275_mark_effect
    mov edi,[r14+8]
    call r275_use_value
.L275_d_advance:
    ret

/* EDI source vreg, current row reflects this exact CFG predecessor state. */
r275_use_value:
    cmp edi,[rip+r275_v]
    jae r246_bad
    mov rdx,[rip+r275_row]
    mov eax,[rdx+rdi*4]
    test eax,eax
    jz r246_bad
    cmp eax,[rip+r275_next_id]
    ja r246_bad
    mov rdx,[rip+r275_types]
    movzx ecx,byte ptr [rdx+rax]
    mov rdx,[rbx+16]
    movzx edx,byte ptr [rdx+rdi]
    cmp ecx,edx
    jne r246_bad
    jmp r275_append_record_edge

/* EDI vreg, ESI origin: -1 formal, -2 PHI, or local record ordinal.
 * The newly allocated u32 identity is never an alias for an old write. */
r275_new_value:
    cmp edi,[rip+r275_v]
    jae r246_bad
    mov eax,[rip+r275_next_id]
    inc eax
    cmp eax,[rip+r275_limit]
    jae r246_bad
    mov [rip+r275_next_id],eax
    mov rdx,[rbx+16]
    movzx ecx,byte ptr [rdx+rdi]
    test ecx,ecx
    jz r246_bad
    mov rdx,[rip+r275_types]
    mov [rdx+rax],cl
    mov rdx,[rip+r275_origins]
    mov [rdx+rax*4],esi
    cmp esi,-2
    je .L275_new_no_write
    mov rdx,[rip+r275_row]
    mov [rdx+rdi*4],eax
.L275_new_no_write:
    ret

/* EAX use SSA ID. Up to 16 semantically explicit operands per IR record. */
r275_append_record_edge:
    mov rdx,[rip+r275_rec_counts]
    movzx ecx,byte ptr [rdx+r15]
    cmp ecx,16
    jae r246_bad
    inc byte ptr [rdx+r15]
    mov rdx,[rip+r275_rec_edges]
    mov r10,r15
    shl r10,6
    add rdx,r10
    mov [rdx+rcx*4],eax
    ret
r275_mark_effect:
    mov rdx,[rip+r275_roots]
    mov byte ptr [rdx+r15],1
    ret

/* Merge one CFG edge current-record -> EDI target.
 * A PHI is created precisely on the second distinct reaching SSA ID,
 * and its per-edge list is backfilled using earlier predecessors' out maps.
 * Undefined on ANY path propagates undefined (zero), never a forged PHI. */
r275_merge_edge:
    cmp edi,[rip+r275_n]
    jae r246_bad
    mov [rip+r275_target],edi
    mov rdx,[rip+r275_seen]
    mov ecx,[rdx+rdi*4]
    cmp ecx,16
    jae r246_bad
    mov [rip+r275_prior],ecx
    mov rdx,[rip+r275_preds]
    mov eax,edi
    shl eax,4
    add eax,ecx
    mov [rdx+rax*4],r15d
    mov eax,edi
    imul rax,[rip+r275_stride]
    add rax,[rip+r275_map]
    mov [rip+r275_target_row],rax
    test ecx,ecx
    jnz .L275_join
    mov rdi,rax
    mov rsi,[rip+r275_row]
    mov ecx,[rip+r275_v]
    rep movsd
    jmp .L275_edge_complete
.L275_join:
    mov dword ptr [rip+r275_slot],0
.L275_merge_slot:
    mov edi,[rip+r275_slot]
    cmp edi,[rip+r275_v]
    jae .L275_edge_complete
    mov rdx,[rip+r275_row]
    mov edx,[rdx+rdi*4]
    mov [rip+r275_input],edx
    mov r10,[rip+r275_target_row]
    mov ecx,[r10+rdi*4]
    /* Reaching-undef must not accidentally become reaching-defined. */
    test ecx,ecx
    jz .L275_merge_next
    test edx,edx
    jnz .L275_merge_defined
    mov dword ptr [r10+rdi*4],0
    jmp .L275_merge_next
.L275_merge_defined:
    mov r10,[rip+r275_phi_cell]
    mov eax,[rip+r275_target]
    mov ecx,[rip+r275_v]
    imul rax,rcx
    add rax,rdi
    mov [rip+r275_cell_index],rax
    mov eax,[r10+rax*4]
    test eax,eax
    jnz .L275_phi_exists
    cmp ecx,edx
    je .L275_merge_next
    /* First conflict: create PHI and reconstruct EVERY earlier incoming
     * predecessor operand (including duplicate identities). */
    mov esi,-2
    call r275_new_value
    mov [rip+r275_phi_id],eax
    mov r10,[rip+r275_phi_cell]
    mov rcx,[rip+r275_cell_index]
    mov [r10+rcx*4],eax
    mov r10,[rip+r275_target_row]
    mov ecx,[rip+r275_slot]
    mov [r10+rcx*4],eax
    mov dword ptr [rip+r275_prior_index],0
.L275_backfill:
    mov eax,[rip+r275_prior_index]
    cmp eax,[rip+r275_prior]
    jae .L275_append_current
    mov ecx,[rip+r275_target]
    shl rcx,4
    add rcx,rax
    mov rdx,[rip+r275_preds]
    mov ecx,[rdx+rcx*4]       /* predecessor local ordinal */
    mov [rip+r275_phi_pred],ecx
    mov eax,ecx
    imul rax,[rip+r275_stride]
    add rax,[rip+r275_map]
    mov ecx,[rip+r275_slot]
    mov edx,[rax+rcx*4]
    mov eax,[rip+r275_phi_id]
    mov ecx,[rip+r275_phi_pred]
    call r275_append_phi_edge
    inc dword ptr [rip+r275_prior_index]
    jmp .L275_backfill
.L275_phi_exists:
    mov [rip+r275_phi_id],eax
.L275_append_current:
    mov eax,[rip+r275_phi_id]
    mov edx,[rip+r275_input]
    mov ecx,r15d
    call r275_append_phi_edge
.L275_merge_next:
    inc dword ptr [rip+r275_slot]
    jmp .L275_merge_slot
.L275_edge_complete:
    mov edi,[rip+r275_target]
    mov rdx,[rip+r275_seen]
    inc dword ptr [rdx+rdi*4]
    mov rdx,[rip+r275_indeg]
    sub dword ptr [rdx+rdi*4],1
    jc r246_bad
    jne .L275_edge_return
    mov rdx,[rip+r275_queue]
    mov ecx,[rip+r275_queue_tail]
    cmp ecx,[rip+r275_n]
    jae r246_bad
    mov [rdx+rcx*4],edi
    inc dword ptr [rip+r275_queue_tail]
.L275_edge_return:
    ret

/* Independent PHI verification: each incoming edge must correspond 1:1
 * with its recorded predecessor, matching the exact reaching SSA ID and type.
 * No unjustified PHI operand, missing edge or duplicated edge may survive. */
r275_verify_phis:
    xor r15d,r15d
.L275_check_cell:
    cmp r15,[rip+r275_cells]
    jae .L275_check_complete
    mov rdx,[rip+r275_phi_cell]
    mov eax,[rdx+r15*4]
    test eax,eax
    jz .L275_check_next
    mov [rip+r275_phi_id],eax
    mov rdx,[rip+r275_origins]
    cmp dword ptr [rdx+rax*4],-2
    jne r246_bad
    mov eax,r15d
    xor edx,edx
    div dword ptr [rip+r275_v]
    mov [rip+r275_target],eax
    mov [rip+r275_slot],edx
    mov rdx,[rip+r275_map]
    mov ecx,[rdx+r15*4]
    cmp ecx,[rip+r275_phi_id]
    jne r246_bad
    mov rdx,[rip+r275_seen]
    mov ecx,[rdx+rax*4]
    cmp ecx,2
    jb r246_bad
    mov [rip+r275_prior_index],ecx
    mov rdx,[rip+r275_phi_heads]
    mov eax,[rip+r275_phi_id]
    mov eax,[rdx+rax*4]
    mov [rip+r275_verify_link],eax
.L275_check_incoming:
    mov eax,[rip+r275_prior_index]
    test eax,eax
    jz .L275_check_last
    dec eax
    mov [rip+r275_prior_index],eax
    mov ecx,[rip+r275_verify_link]
    test ecx,ecx
    jz r246_bad
    cmp ecx,[rip+r275_edge_used]
    ja r246_bad
    lea rdx,[rcx+rcx*2]
    lea r10,[rip+r275_phi_edges]
    mov r10,[r10]
    lea r10,[r10+rdx*4-12]
    mov ecx,[r10]             /* PHI predecessor ordinal */
    mov edx,[r10+4]           /* PHI incoming value ID */
    mov eax,[r10+8]
    mov [rip+r275_verify_link],eax
    mov eax,[rip+r275_target]
    shl eax,4
    add eax,[rip+r275_prior_index]
    mov r9,[rip+r275_preds]
    cmp ecx,[r9+rax*4]
    jne r246_bad
    cmp ecx,[rip+r275_n]
    jae r246_bad
    mov rax,rcx
    imul rax,[rip+r275_stride]
    add rax,[rip+r275_map]
    mov ecx,[rip+r275_slot]
    cmp edx,[rax+rcx*4]
    jne r246_bad
    test edx,edx
    jz r246_bad
    cmp edx,[rip+r275_next_id]
    ja r246_bad
    mov r10,[rip+r275_types]
    movzx eax,byte ptr [r10+rdx]
    mov edx,[rip+r275_phi_id]
    movzx ecx,byte ptr [r10+rdx]
    cmp eax,ecx
    jne r246_bad
    jmp .L275_check_incoming
.L275_check_last:
    cmp dword ptr [rip+r275_verify_link],0
    jne r246_bad
.L275_check_next:
    inc r15d
    jmp .L275_check_cell
.L275_check_complete:
    ret

/* EAX PHI identity, EDX incoming value, ECX predecessor record ordinal.
 * One element for EVERY CFG incoming edge, even if two values are identical. */
r275_append_phi_edge:
    cmp ecx,[rip+r275_n]
    jae r246_bad
    test edx,edx
    jz r246_bad
    cmp edx,[rip+r275_next_id]
    ja r246_bad
    cmp eax,[rip+r275_next_id]
    ja r246_bad
    mov r10,[rip+r275_origins]
    cmp dword ptr [r10+rax*4],-2
    jne r246_bad
    mov r10,[rip+r275_types]
    movzx r8d,byte ptr [r10+rax]
    movzx r9d,byte ptr [r10+rdx]
    cmp r8d,r9d
    jne r246_bad
    mov r8d,[rip+r275_edge_used]
    cmp r8d,[rip+r275_edge_cap]
    jae r246_bad
    inc r8d
    mov [rip+r275_edge_used],r8d
    mov r10,[rip+r275_phi_edges]
    lea r9,[r8+r8*2]
    lea r10,[r10+r9*4-12]
    mov [r10],ecx
    mov [r10+4],edx
    mov r9,[rip+r275_phi_heads]
    mov ecx,[r9+rax*4]
    mov [r10+8],ecx
    mov [r9+rax*4],r8d
    ret

/* Demand every dependency of a value-producing or observable record. */
r275_demand_record:
    push rbx
    mov ebx,edi
    xor esi,esi
.L275_demand_loop:
    mov rdx,[rip+r275_rec_counts]
    movzx ecx,byte ptr [rdx+rbx]
    cmp esi,ecx
    jae .L275_demand_done
    mov rdx,[rip+r275_rec_edges]
    mov eax,ebx
    shl rax,6
    add rdx,rax
    mov eax,[rdx+rsi*4]
    call r275_demand_value
    inc esi
    jmp .L275_demand_loop
.L275_demand_done:
    pop rbx
    ret
r275_demand_value:
    test eax,eax
    jz r246_bad
    cmp eax,[rip+r275_next_id]
    ja r246_bad
    mov r10,[rip+r275_live]
    cmp byte ptr [r10+rax],0
    jne .L275_live_already
    mov byte ptr [r10+rax],1
    mov edx,[rip+r275_stack_count]
    cmp edx,[rip+r275_limit]
    jae r246_bad
    mov r10,[rip+r275_work]
    mov [r10+rdx*4],eax
    inc dword ptr [rip+r275_stack_count]
.L275_live_already:
    ret
.section .bss
.p2align 3
r275_map: .skip 8
r275_phi_cell: .skip 8
r275_indeg: .skip 8
r275_seen: .skip 8
r275_queue: .skip 8
r275_preds: .skip 8
r275_rec_edges: .skip 8
r275_rec_counts: .skip 8
r275_roots: .skip 8
r275_origins: .skip 8
r275_types: .skip 8
r275_phi_heads: .skip 8
r275_live: .skip 8
r275_work: .skip 8
r275_phi_edges: .skip 8
r275_row: .skip 8
r275_target_row: .skip 8
r275_size: .skip 8
r275_stride: .skip 8
r275_cells: .skip 8
r275_cell_index: .skip 8
r275_n: .skip 4
r275_v: .skip 4
r275_first: .skip 4
r275_limit: .skip 4
r275_next_id: .skip 4
r275_edge_cap: .skip 4
r275_edge_used: .skip 4
r275_queue_head: .skip 4
r275_queue_tail: .skip 4
r275_stack_count: .skip 4
r275_any_capture: .skip 4
r275_target: .skip 4
r275_prior: .skip 4
r275_prior_index: .skip 4
r275_slot: .skip 4
r275_input: .skip 4
r275_phi_id: .skip 4
r275_phi_pred: .skip 4
r275_verify_link: .skip 4
