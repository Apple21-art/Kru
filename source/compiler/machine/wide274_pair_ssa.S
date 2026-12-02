/* R274 — opt-in SSA32 multi-result proof for straight-line, source-owned IR32.
 *
 * This pass runs AFTER the independent typed IR32/ABI/definite-assignment
 * verifier and BEFORE machine code emission. Its graph is private to the
 * native compiler and does not alter the verified original bytecode.
 *
 * Each instruction definition, including CALL and CAPTURE_PAIR, receives a
 * NEW full u32 SSA identity. All supported operand uses resolve through a
 * separately allocated source-register -> SSA-value table, with typed
 * value and per-definition use-count tables. CALL remains an effect root even
 * when either field is dead. The paired capture must immediately follow its
 * producer and is independently typed/identified. Phi construction, branch
 * joins, ownership and aggregate FFI are NOT supported: fail closed.
 *
 * mmap arena is sized from actual verified record+slot counts. The 16-bit
 * parser still limits input sources; this 32-bit identity model does NOT
 * claim a wide source parser, nor a general register allocator. */
.section .text
r274_verify_pair_ssa:
    cmp dword ptr [rip+r270_has_pair],1
    jne r246_bad
    /* Branch-bearing source packets use the R275 CFG/PHI proof; the
     * proven R274 straight-line path and its allocation profile stay intact. */
    mov rdx,[rip+r247_record_start]
    xor ecx,ecx
.L275_detect_cfg:
    cmp ecx,[rip+r246_records]
    jae .L275_no_cfg
    movzx eax,byte ptr [rdx]
    cmp eax,7
    je r276_select_cfg
    cmp eax,8
    je r276_select_cfg
    add rdx,20
    inc ecx
    jmp .L275_detect_cfg
.L275_no_cfg:
    mov eax,[rip+r247_total_slots]
    mov edx,[rip+r246_records]
    lea r8,[rax+rdx+1]          /* max unique IDs: one per param + record */
    cmp r8,0x7fffffff
    ja r246_bad
    mov [rip+r274_id_limit],r8d
    /* slot->id u32; use_count[id] u32; type[id] u8. */
    lea rsi,[rax*4]
    lea rcx,[r8*4]
    add rsi,rcx
    add rsi,r8
    jc r246_bad
    mov [rip+r274_arena_size],rsi
    xor edi,edi
    mov edx,3                   /* PROT_READ | PROT_WRITE */
    mov r10d,0x22              /* MAP_PRIVATE | MAP_ANONYMOUS */
    mov r8,-1
    xor r9d,r9d
    mov eax,9                   /* mmap */
    syscall
    test rax,rax
    js r246_bad
    mov [rip+r274_slots],rax
    mov ecx,[rip+r247_total_slots]
    lea rdx,[rax+rcx*4]
    mov [rip+r274_uses],rdx
    mov ecx,[rip+r274_id_limit]
    lea rdx,[rdx+rcx*4]
    mov [rip+r274_types],rdx
    mov dword ptr [rip+r274_next_id],0
    mov dword ptr [rip+r274_capture_count],0
    mov dword ptr [rip+r274_effect_roots],0
    mov dword ptr [rip+r274_pending_call],0
    /* Sparse def-use edges: <=16 operands/record; only source-proven
     * straight-line graphs are admitted. Value origins, liveness bits and
     * worklist are indexed by native u32 SSA value identities. */
    mov eax,[rip+r274_id_limit]
    mov ecx,[rip+r246_records]
    lea rsi,[rax*8+rax]
    mov edx,ecx
    shl rdx,6
    add rsi,rdx
    lea rdx,[rcx*2]
    add rsi,rdx
    jc r246_bad
    xor edi,edi
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js r246_bad
    mov [rip+r274_origins],rax
    mov ecx,[rip+r274_id_limit]
    lea rdx,[rax+rcx*4]
    mov [rip+r274_live],rdx
    add rdx,rcx
    mov [rip+r274_work],rdx
    lea rdx,[rdx+rcx*4]
    mov [rip+r274_edges],rdx
    mov ecx,[rip+r246_records]
    shl rcx,6
    add rdx,rcx
    mov [rip+r274_edge_counts],rdx
    mov ecx,[rip+r246_records]
    add rdx,rcx
    mov [rip+r274_roots],rdx
    mov dword ptr [rip+r274_param_flag],0
    mov dword ptr [rip+r274_stack_count],0
    mov r14,[rip+r247_record_start]
    xor r11d,r11d              /* global IR32 record ordinal */
    xor r12d,r12d              /* function index */
.L274_fn:
    cmp r12d,[rip+r247_functions]
    jae .L274_success
    mov rbx,r12
    shl rbx,6
    add rbx,[rip+r247_table]
    mov ebp,[rbx+4]            /* per-function record count */
    mov dword ptr [rip+r274_param_flag],1
    xor esi,esi
.L274_parameters:
    cmp esi,[rbx+8]
    jae .L274_records
    mov edi,esi
    call r274_new_value        /* one SSA definition per ABI parameter */
    inc esi
    jmp .L274_parameters
.L274_records:
    mov dword ptr [rip+r274_param_flag],0
    test ebp,ebp
    jz .L274_next_function
    movzx eax,byte ptr [r14]
    /* No unstated phi semantics. A branch or loop needs an edge-indexed
     * SSA construction, which is a separate release gate. */
    cmp eax,7
    je r246_bad
    cmp eax,8
    je r246_bad
    cmp dword ptr [rip+r274_pending_call],0
    je .L274_dispatch
    cmp eax,111
    jne r246_bad
.L274_dispatch:
    cmp eax,1
    je .L274_definition
    cmp eax,25
    je .L274_definition
    cmp eax,43             /* getc is effectful */
    je .L274_effect_definition
    cmp eax,42             /* puts returns scalar status */
    je .L274_effect_definition
    cmp eax,5
    je .L274_call
    cmp eax,111
    je .L274_capture
    cmp eax,6
    je .L274_return
    cmp eax,110
    je .L274_pair_return
    cmp eax,38             /* putc has an operand and an effect */
    je .L274_effect_unary
    cmp eax,11             /* copy */
    je .L274_unary
    cmp eax,55             /* f64 bitcast */
    je .L274_unary
    cmp eax,56             /* integer-to-f64 */
    je .L274_unary
    cmp eax,61             /* sqrt */
    je .L274_unary
    cmp eax,76
    jb .L274_try_binary
    cmp eax,83
    jbe .L274_unary
    cmp eax,90
    je .L274_unary
    cmp eax,91
    je .L274_unary
    cmp eax,92
    je .L274_binary
    cmp eax,93
    jb .L274_try_binary
    cmp eax,97
    jbe .L274_unary
    cmp eax,98
    je .L274_effect_definition
    cmp eax,99
    je .L274_effect_unary
    cmp eax,100
    je .L274_effect_definition
    cmp eax,101
    je .L274_effect_definition
.L274_try_binary:
    /* Typed scalar integer/f64 operations; no heap, buffer, owner or
     * raw syscall operations until effect/ownership proof is integrated. */
    cmp eax,2
    jb r246_bad
    cmp eax,4
    jbe .L274_binary
    cmp eax,9
    je .L274_binary
    cmp eax,12
    je .L274_binary
    cmp eax,14
    je .L274_binary
    cmp eax,17
    jb r246_bad
    cmp eax,41
    jbe .L274_binary
    cmp eax,44
    jb r246_bad
    cmp eax,51
    jbe .L274_binary
    cmp eax,57
    jb r246_bad
    cmp eax,59
    jbe .L274_binary
    jmp r246_bad
.L274_effect_unary:
    call r274_mark_effect
.L274_unary:
    mov edi,[r14+8]
    call r274_use_value
    jmp .L274_definition
.L274_binary:
    /* Possible trap and MXCSR-status instructions are effect roots even
     * when their produced scalar is not demanded by a return. */
    movzx eax,byte ptr [r14]
    cmp eax,17
    je .L274_trapping_binary
    cmp eax,18
    je .L274_trapping_binary
    cmp eax,22
    je .L274_trapping_binary
    cmp eax,23
    je .L274_trapping_binary
    cmp eax,29
    je .L274_trapping_binary
    cmp eax,30
    je .L274_trapping_binary
    cmp eax,31
    je .L274_trapping_binary
    cmp eax,32
    je .L274_trapping_binary
    cmp eax,35
    je .L274_trapping_binary
    cmp eax,36
    je .L274_trapping_binary
    cmp eax,39
    je .L274_trapping_binary
    cmp eax,40
    je .L274_trapping_binary
    cmp eax,44
    jb .L274_nontrapping_binary
    cmp eax,47
    jbe .L274_trapping_binary
    cmp eax,57
    jb .L274_nontrapping_binary
    cmp eax,59
    jbe .L274_trapping_binary
    jmp .L274_nontrapping_binary
.L274_trapping_binary:
    call r274_mark_effect
.L274_nontrapping_binary:
    mov edi,[r14+8]
    call r274_use_value
    mov edi,[r14+12]
    call r274_use_value
    jmp .L274_definition
.L274_effect_definition:
    call r274_mark_effect
.L274_definition:
    mov edi,[r14+4]
    call r274_new_value
    jmp .L274_advance
.L274_call:
    call r274_mark_effect
    /* CALL arguments are u32 register IDs in a contiguous verified range.
     * Their operand associations are independent SSA use edges. */
    xor esi,esi
.L274_call_arguments:
    cmp esi,[r14+16]
    jae .L274_call_result
    mov edi,[r14+12]
    add edi,esi
    jc r246_bad
    call r274_use_value
    inc esi
    jmp .L274_call_arguments
.L274_call_result:
    mov edi,[r14+4]
    call r274_new_value
    mov [rip+r274_last_call_first],eax
    mov eax,[r14+8]
    cmp eax,[rip+r247_functions]
    jae r246_bad
    shl rax,6
    add rax,[rip+r247_table]
    cmp dword ptr [rax+32],0
    je .L274_advance
    mov eax,[rip+r274_last_call_first]
    mov [rip+r274_pending_call],eax
    jmp .L274_advance
.L274_capture:
    mov eax,[rip+r274_pending_call]
    test eax,eax
    jz r246_bad
    /* The captured second field depends on the unique CALL producer;
     * that edge remains even if the first field is otherwise unused. */
    call r274_append_edge
    mov edi,[r14+4]
    call r274_new_value
    cmp eax,[rip+r274_pending_call] /* distinct definitions, never aliases */
    je r246_bad
    inc dword ptr [rip+r274_capture_count]
    mov dword ptr [rip+r274_pending_call],0
    jmp .L274_advance
.L274_return:
    call r274_mark_effect
    mov edi,[r14+4]
    call r274_use_value
    jmp .L274_advance
.L274_pair_return:
    call r274_mark_effect
    mov edi,[r14+4]
    call r274_use_value
    mov edi,[r14+8]
    call r274_use_value
.L274_advance:
    add r14,20
    inc r11d
    dec ebp
    jmp .L274_records
.L274_next_function:
    cmp dword ptr [rip+r274_pending_call],0
    jne r246_bad
    inc r12d
    jmp .L274_fn
.L274_success:
    /* At least one verified producer/capture was transformed into two
     * independent SSA definitions, not two aliases for a physical register. */
    cmp dword ptr [rip+r274_capture_count],0
    je r246_bad
    cmp dword ptr [rip+r274_effect_roots],0
    je r246_bad
    /* Demand-driven backward liveness, rooted at returns, calls, I/O,
     * fenv and potentially trapping operations. Unused pair fields can be
     * dead while their CALL effect and live sibling remain present. */
    xor r12d,r12d
.L274_seed_roots:
    cmp r12d,[rip+r246_records]
    jae .L274_trace_work
    mov rdx,[rip+r274_roots]
    cmp byte ptr [rdx+r12],0
    je .L274_next_seed
    mov edi,r12d
    call r274_demand_record
.L274_next_seed:
    inc r12d
    jmp .L274_seed_roots
.L274_trace_work:
    mov eax,[rip+r274_stack_count]
    test eax,eax
    jz .L274_proof_complete
    dec eax
    mov [rip+r274_stack_count],eax
    mov rdx,[rip+r274_work]
    mov eax,[rdx+rax*4]
    cmp eax,[rip+r274_next_id]
    ja r246_bad
    mov rdx,[rip+r274_origins]
    mov edi,[rdx+rax*4]
    cmp edi,-1                 /* formal params have no definition record */
    je .L274_trace_work
    cmp edi,[rip+r246_records]
    jae r246_bad
    call r274_demand_record
    jmp .L274_trace_work
.L274_proof_complete:
    cmp dword ptr [rip+r277_dce],0
    je .L274_proof_ret
    mov rdi,[rip+r274_origins]
    mov rsi,[rip+r274_live]
    mov ecx,[rip+r274_next_id]
    xor r8d,r8d
    mov r9d,[rip+r246_records]
    xor r10d,r10d /* global origin record ordinal */
    call r277_collect
.L274_proof_ret:
    ret

/* EDI = verified source-function-local u32 vreg, RBX = function table.
 * Return EAX = current independently numbered SSA definition. */
r274_use_value:
    cmp edi,[rbx+24]
    jae r246_bad
    mov edx,[rbx+28]
    add edx,edi
    jc r246_bad
    mov rcx,[rip+r274_slots]
    mov eax,[rcx+rdx*4]
    test eax,eax
    jz r246_bad
    cmp eax,[rip+r274_next_id]
    ja r246_bad
    mov r10,[rip+r274_uses]
    add dword ptr [r10+rax*4],1
    jc r246_bad
    /* Re-check the graph's type annotation independently of the Machine
     * source-use verifier; no use can silently reinterpret a value. */
    mov rcx,[rip+r274_types]
    movzx edx,byte ptr [rcx+rax]
    mov rcx,[rbx+16]
    movzx ecx,byte ptr [rcx+rdi]
    cmp edx,ecx
    jne r246_bad
    call r274_append_edge
    ret

/* EDI = verified source register; assigns a NEW u32 SSA identity and its
 * independently typed definition, irrespective of prior assignments. */
r274_new_value:
    cmp edi,[rbx+24]
    jae r246_bad
    mov eax,[rip+r274_next_id]
    inc eax
    cmp eax,[rip+r274_id_limit]
    jae r246_bad
    mov [rip+r274_next_id],eax
    mov edx,[rbx+28]
    add edx,edi
    jc r246_bad
    mov rcx,[rip+r274_slots]
    mov [rcx+rdx*4],eax
    mov rcx,[rbx+16]
    movzx edx,byte ptr [rcx+rdi]
    test edx,edx
    jz r246_bad
    mov rcx,[rip+r274_types]
    mov [rcx+rax],dl
    mov rcx,[rip+r274_origins]
    mov edx,r11d
    cmp dword ptr [rip+r274_param_flag],0
    je .L274_origin_ready
    mov edx,-1
.L274_origin_ready:
    mov [rcx+rax*4],edx
    ret

/* R11 = current record index, EAX = semantic SSA use-value identity.
 * Each record has at most 16 explicit operands (matching checked call ABI). */
r274_append_edge:
    mov r10,[rip+r274_edge_counts]
    movzx ecx,byte ptr [r10+r11]
    cmp ecx,16
    jae r246_bad
    inc byte ptr [r10+r11]
    mov rdx,[rip+r274_edges]
    mov r10,r11
    shl r10,6
    add rdx,r10
    mov [rdx+rcx*4],eax
    ret

/* Mark a sequence/effect root. No DCE is performed by this experimental
 * mode: the original call and capture are lowered only by validated IR32. */
r274_mark_effect:
    mov r10,[rip+r274_roots]
    mov byte ptr [r10+r11],1
    inc dword ptr [rip+r274_effect_roots]
    ret

/* For root or a live definition, demand all semantic SSA operands. */
r274_demand_record:
    push rbx
    mov ebx,edi
    xor esi,esi
.L274_edge_loop:
    mov rdx,[rip+r274_edge_counts]
    movzx ecx,byte ptr [rdx+rbx]
    cmp esi,ecx
    jae .L274_edge_done
    mov rdx,[rip+r274_edges]
    mov eax,ebx
    shl rax,6
    add rdx,rax
    mov eax,[rdx+rsi*4]
    call r274_demand_value
    inc esi
    jmp .L274_edge_loop
.L274_edge_done:
    pop rbx
    ret

/* Each value becomes live once; worklist is O(number of live definitions),
 * bounded by the precomputed max-value capacity. */
r274_demand_value:
    test eax,eax
    jz r246_bad
    cmp eax,[rip+r274_next_id]
    ja r246_bad
    mov r10,[rip+r274_live]
    cmp byte ptr [r10+rax],0
    jne .L274_already_live
    mov byte ptr [r10+rax],1
    mov edx,[rip+r274_stack_count]
    cmp edx,[rip+r274_id_limit]
    jae r246_bad
    mov r10,[rip+r274_work]
    mov [r10+rdx*4],eax
    inc dword ptr [rip+r274_stack_count]
.L274_already_live:
    ret
.section .bss
.p2align 3
r274_slots: .skip 8
r274_uses: .skip 8
r274_types: .skip 8
r274_arena_size: .skip 8
r274_id_limit: .skip 4
r274_next_id: .skip 4
r274_capture_count: .skip 4
r274_effect_roots: .skip 4
r274_pending_call: .skip 4
r274_last_call_first: .skip 4
r274_origins: .skip 8
r274_live: .skip 8
r274_work: .skip 8
r274_edges: .skip 8
r274_edge_counts: .skip 8
r274_roots: .skip 8
r274_param_flag: .skip 4
r274_stack_count: .skip 4
