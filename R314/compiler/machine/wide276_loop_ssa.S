/* R276: opt-in loop-capable SSA32 verification for source-owned IR32 pairs.
 * This remains a proof over the independently checked original IR32 stream;
 * the existing native IR32 code generator performs final emission.
 *
 * The R275 DAG verifier is unchanged. This verifier is selected if a CFG
 * has at least one backward branch. Every join with >=2 incoming CFG edges
 * gets a stable, typed PHI identity for each typed vreg. Reachable blocks
 * are visited once: PHI identities break backedge dependencies, while
 * single-predecessor blocks inherit their predecessor's outgoing state.
 * Root-driven backward tracing validates ALL incoming edges and types of
 * EVERY LIVE PHI, including loop-carried and self-referential PHIs.
 * The already established IR32 verifier handles definite assignment and
 * the pair-call/capture adjacency contract. Undemanded, possibly undefined
 * PHIs are deliberately not treated as defined source uses.
 * No C/LLVM/Python in the production compiler path.
 */
.section .text
r276_select_cfg:
    /* Every cyclic CFG contains a non-forward branch, because ordinary
     * fallthrough strictly advances record ordinals. False positives merely
     * select the conservative loop verifier for an acyclic backward edge. */
    mov rdx,[rip+r247_record_start]
    xor r11d,r11d
.L276_select_next:
    cmp r11d,[rip+r246_records]
    jae r275_verify_cfg
    movzx eax,byte ptr [rdx]
    cmp eax,7
    je .L276_select_jump
    cmp eax,8
    je .L276_select_jump
.L276_select_advance:
    add rdx,20
    inc r11d
    jmp .L276_select_next
.L276_select_jump:
    mov eax,[rdx+16]
    cmp eax,r11d
    jbe r276_verify_cfg
    jmp .L276_select_advance

r276_verify_cfg:
    mov dword ptr [rip+r275_any_capture],0
    xor r12d,r12d
.L276_fn:
    cmp r12d,[rip+r247_functions]
    jae .L276_done
    mov rbx,r12
    shl rbx,6
    add rbx,[rip+r247_table]
    mov eax,[rbx+4]
    test eax,eax
    jz r246_bad
    cmp eax,65536
    ja r246_bad
    mov [rip+r275_n],eax
    mov eax,[rbx+24]
    test eax,eax
    jz r246_bad
    mov [rip+r275_v],eax
    mov ecx,[rip+r275_n]
    imul rax,rcx
    cmp rax,262144
    ja r246_bad
    mov [rip+r275_cells],eax
    mov edx,[rip+r275_v]
    shl rdx,2
    mov [rip+r275_stride],rdx
    /* Max IDs: all join-slot PHIs + one per instruction + parameters.
     * Unlike R275, reserve the full V parameters, not just 16. */
    mov r8,rax
    add r8,rcx
    mov edx,[rip+r275_v]
    add r8,rdx
    add r8,17
    cmp r8,0x7fffffff
    ja r246_bad
    mov [rip+r275_limit],r8d
    mov r9,rax
    shl r9,4
    cmp r9,1048576
    jbe .L276_edge_cap
    mov r9,1048576
.L276_edge_cap:
    mov [rip+r275_edge_cap],r9d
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
    /* Reuse the large R275 PHI-edge reservation for loop-specific
     * outgoing rows and reverse PHI origins. This is bounded and checked. */
    mov [rip+r276_outmap],rax
    mov ecx,[rip+r275_cells]
    lea rax,[rax+rcx*4]
    mov [rip+r276_phi_home],rax
    mov ecx,[rip+r275_limit]
    lea rax,[rax+rcx*4]
    mov [rip+r276_phi_slot],rax
    lea rax,[rax+rcx*4]
    mov [rip+r276_visited],rax
    mov ecx,[rip+r275_n]
    add rax,rcx
    mov rdx,[rip+r275_map]
    add rdx,[rip+r275_size]
    cmp rax,rdx
    ja r246_bad
    mov dword ptr [rip+r275_next_id],0
    mov dword ptr [rip+r275_stack_count],0
    mov dword ptr [rip+r275_queue_head],0
    mov dword ptr [rip+r275_queue_tail],1
    mov rdx,[rip+r275_queue]
    mov dword ptr [rdx],0
    mov eax,[rbx]
    mov [rip+r275_first],eax
    /* Precount exact predecessor edges, including double edges. */
    xor r15d,r15d
.L276_build:
    cmp r15d,[rip+r275_n]
    jae .L276_build_done
    call r275_set_record
    movzx eax,byte ptr [r14]
    cmp eax,7
    je .L276_build_branch
    cmp eax,8
    je .L276_build_branch
    cmp eax,6
    je .L276_build_next
    cmp eax,110
    je .L276_build_next
    jmp .L276_build_fall
.L276_build_branch:
    mov edi,[r14+16]
    sub edi,[rip+r275_first]
    jc r246_bad
    cmp edi,[rip+r275_n]
    jae r246_bad
    call r275_count_edge
    cmp byte ptr [r14],7
    je .L276_build_next
.L276_build_fall:
    lea edi,[r15+1]
    cmp edi,[rip+r275_n]
    jae r246_bad
    call r275_count_edge
.L276_build_next:
    inc r15d
    jmp .L276_build
.L276_build_done:
    mov rdx,[rip+r275_indeg]
    cmp dword ptr [rdx],0
    jne r246_bad
    /* Stable PHIs are allocated before the walk. All typed slots at a
     * genuine join have a potential PHI; only demanded PHIs are checked
     * for defined source inputs after all predecessor states are known. */
    xor r15d,r15d
.L276_phi_node:
    cmp r15d,[rip+r275_n]
    jae .L276_formals
    mov rdx,[rip+r275_indeg]
    cmp dword ptr [rdx+r15*4],2
    jb .L276_phi_node_next
    mov rax,r15
    imul rax,[rip+r275_stride]
    add rax,[rip+r275_map]
    mov [rip+r275_row],rax
    mov dword ptr [rip+r276_slot_counter],0
.L276_phi_slot:
    mov edi,[rip+r276_slot_counter]
    cmp edi,[rip+r275_v]
    jae .L276_phi_node_next
    mov rdx,[rbx+16]
    cmp byte ptr [rdx+rdi],0
    je .L276_phi_slot_next
    mov esi,-2
    call r275_new_value
    mov rdx,[rip+r276_phi_home]
    mov [rdx+rax*4],r15d
    mov rdx,[rip+r276_phi_slot]
    mov ecx,[rip+r276_slot_counter]
    mov [rdx+rax*4],ecx
    mov rdx,[rip+r275_row]
    mov [rdx+rcx*4],eax
    mov rdx,[rip+r275_phi_cell]
    mov edi,r15d
    mov r10d,[rip+r275_v]
    imul rdi,r10
    add rdi,rcx
    mov [rdx+rdi*4],eax
.L276_phi_slot_next:
    inc dword ptr [rip+r276_slot_counter]
    jmp .L276_phi_slot
.L276_phi_node_next:
    inc r15d
    jmp .L276_phi_node
.L276_formals:
    mov rax,[rip+r275_map]
    mov [rip+r275_row],rax
    xor r15d,r15d
.L276_param:
    cmp r15d,[rbx+8]
    jae .L276_walk
    mov edi,r15d
    mov esi,-1
    call r275_new_value
    inc r15d
    jmp .L276_param
.L276_walk:
    mov ecx,[rip+r275_queue_head]
    cmp ecx,[rip+r275_queue_tail]
    jae .L276_walk_done
    mov rdx,[rip+r275_queue]
    mov r15d,[rdx+rcx*4]
    inc ecx
    mov [rip+r275_queue_head],ecx
    call r275_set_record
    mov rax,r15
    imul rax,[rip+r275_stride]
    add rax,[rip+r275_map]
    mov [rip+r275_row],rax
    call r275_dispatch
    /* Record the full outgoing state separately from entry-state PHIs.
     * Each record receives stable result IDs and is visited only once. */
    mov rdi,r15
    imul rdi,[rip+r275_stride]
    add rdi,[rip+r276_outmap]
    mov rsi,[rip+r275_row]
    mov ecx,[rip+r275_v]
    rep movsd
    mov rdx,[rip+r276_visited]
    mov byte ptr [rdx+r15],1
    movzx eax,byte ptr [r14]
    cmp eax,6
    je .L276_walk
    cmp eax,110
    je .L276_walk
    cmp eax,7
    je .L276_export_branch
    cmp eax,8
    je .L276_export_branch
    jmp .L276_export_fall
.L276_export_branch:
    mov edi,[r14+16]
    sub edi,[rip+r275_first]
    call r276_export_edge
    cmp byte ptr [r14],7
    je .L276_walk
.L276_export_fall:
    lea edi,[r15+1]
    call r276_export_edge
    jmp .L276_walk
.L276_walk_done:
    mov eax,[rip+r275_queue_head]
    cmp eax,[rip+r275_n]
    jne r246_bad            /* no disconnected/unreachable regions */
    xor r15d,r15d
.L276_validate_reach:
    cmp r15d,[rip+r275_n]
    jae .L276_seed
    mov rdx,[rip+r276_visited]
    cmp byte ptr [rdx+r15],1
    jne r246_bad
    mov rdx,[rip+r275_indeg]
    mov ecx,[rdx+r15*4]
    mov rdx,[rip+r275_seen]
    cmp ecx,[rdx+r15*4]
    jne r246_bad
    inc r15d
    jmp .L276_validate_reach
.L276_seed:
    xor r15d,r15d
.L276_seed_next:
    cmp r15d,[rip+r275_n]
    jae .L276_trace
    mov rdx,[rip+r275_roots]
    cmp byte ptr [rdx+r15],0
    je .L276_seed_skip
    mov edi,r15d
    call r275_demand_record
.L276_seed_skip:
    inc r15d
    jmp .L276_seed_next
.L276_trace:
    mov ecx,[rip+r275_stack_count]
    test ecx,ecx
    jz .L276_fn_done
    dec ecx
    mov [rip+r275_stack_count],ecx
    mov rdx,[rip+r275_work]
    mov eax,[rdx+rcx*4]
    mov rdx,[rip+r275_origins]
    mov edi,[rdx+rax*4]
    cmp edi,-1
    je .L276_trace
    cmp edi,-2
    je .L276_trace_phi
    cmp edi,[rip+r275_n]
    jae r246_bad
    call r275_demand_record
    jmp .L276_trace
.L276_trace_phi:
    /* Decode immutable reverse PHI mapping. Validate every exact incoming
     * predecessor edge against its final out-state, then demand it. */
    mov rdx,[rip+r276_phi_home]
    mov ecx,[rdx+rax*4]
    mov [rip+r276_trace_home],ecx
    cmp ecx,[rip+r275_n]
    jae r246_bad
    mov rdx,[rip+r276_phi_slot]
    mov ecx,[rdx+rax*4]
    mov [rip+r276_trace_slot],ecx
    cmp ecx,[rip+r275_v]
    jae r246_bad
    mov rdx,[rip+r275_phi_cell]
    mov edi,[rip+r276_trace_home]
    mov r10d,[rip+r275_v]
    imul rdi,r10
    add rdi,rcx
    cmp eax,[rdx+rdi*4]
    jne r246_bad
    mov rdx,[rip+r275_types]
    movzx ecx,byte ptr [rdx+rax]
    test ecx,ecx
    jz r246_bad
    mov [rip+r276_trace_type],ecx
    mov dword ptr [rip+r276_trace_index],0
.L276_phi_input:
    mov ecx,[rip+r276_trace_index]
    mov rdx,[rip+r275_indeg]
    mov edi,[rip+r276_trace_home]
    cmp ecx,[rdx+rdi*4]
    jae .L276_trace
    cmp ecx,16
    jae r246_bad
    mov eax,edi
    shl eax,4
    add eax,ecx
    mov rdx,[rip+r275_preds]
    mov eax,[rdx+rax*4]
    cmp eax,[rip+r275_n]
    jae r246_bad
    mov rdx,[rip+r276_visited]
    cmp byte ptr [rdx+rax],1
    jne r246_bad
    imul rax,[rip+r275_stride]
    add rax,[rip+r276_outmap]
    mov ecx,[rip+r276_trace_slot]
    mov eax,[rax+rcx*4]
    test eax,eax
    jz r246_bad
    cmp eax,[rip+r275_next_id]
    ja r246_bad
    mov rdx,[rip+r275_types]
    movzx ecx,byte ptr [rdx+rax]
    cmp ecx,[rip+r276_trace_type]
    jne r246_bad
    call r275_demand_value
    inc dword ptr [rip+r276_trace_index]
    jmp .L276_phi_input
.L276_fn_done:
    cmp dword ptr [rip+r277_dce],0
    je .L277_loop_no_dce
    mov rdi,[rip+r275_origins]
    mov rsi,[rip+r275_live]
    mov ecx,[rip+r275_next_id]
    mov r8d,[rip+r275_first]
    mov r9d,[rip+r275_n]
    mov r10d,1 /* local origin ordinal */
    call r277_collect
.L277_loop_no_dce:
    cmp dword ptr [rip+r280_emit_edges],0
    je .L280_skip_2
    mov edi,2
    call r280_collect_function
.L280_skip_2:
    mov rdi,[rip+r275_map]
    mov rsi,[rip+r275_size]
    mov eax,11
    syscall
    cmp rax,0
    jne r246_bad
    inc r12d
    jmp .L276_fn
.L276_done:
    cmp dword ptr [rip+r275_any_capture],0
    je r246_bad
    ret

/* EDI target of an edge from local ordinal R15. If this is the first
 * incoming edge, enqueue exactly once; on single-predecessor targets copy
 * current outgoing state. Joins already contain stable PHI definitions. */
r276_export_edge:
    cmp edi,[rip+r275_n]
    jae r246_bad
    test edi,edi
    jz r246_bad
    mov [rip+r276_edge_target],edi
    mov rdx,[rip+r275_seen]
    mov ecx,[rdx+rdi*4]
    mov r10,[rip+r275_indeg]
    cmp ecx,[r10+rdi*4]
    jae r246_bad
    cmp ecx,16
    jae r246_bad
    mov eax,edi
    shl eax,4
    add eax,ecx
    mov r10,[rip+r275_preds]
    mov [r10+rax*4],r15d
    inc dword ptr [rdx+rdi*4]
    test ecx,ecx
    jnz .L276_edge_return
    mov rdx,[rip+r275_indeg]
    cmp dword ptr [rdx+rdi*4],1
    jne .L276_enqueue
    /* Only non-join targets require state copying. */
    mov rax,r15
    imul rax,[rip+r275_stride]
    add rax,[rip+r276_outmap]
    mov rsi,rax
    mov edi,[rip+r276_edge_target]
    imul rdi,[rip+r275_stride]
    add rdi,[rip+r275_map]
    mov ecx,[rip+r275_v]
    rep movsd
.L276_enqueue:
    mov edi,[rip+r276_edge_target]
    mov rdx,[rip+r275_queue]
    mov ecx,[rip+r275_queue_tail]
    cmp ecx,[rip+r275_n]
    jae r246_bad
    mov [rdx+rcx*4],edi
    inc dword ptr [rip+r275_queue_tail]
.L276_edge_return:
    ret

.section .bss
.p2align 3
r276_outmap: .skip 8
r276_phi_home: .skip 8
r276_phi_slot: .skip 8
r276_visited: .skip 8
r276_slot_counter: .skip 4
r276_trace_home: .skip 4
r276_trace_slot: .skip 4
r276_trace_type: .skip 4
r276_trace_index: .skip 4
r276_edge_target: .skip 4
