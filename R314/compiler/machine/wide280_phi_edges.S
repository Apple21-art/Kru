/* Kru R280 -- opt-in SSA32 predecessor-edge extraction.
 * Consumes VERIFIED, live PHI identities and exact predecessor outgoing
 * identities after the complete R275/R276 demand walk, while their arenas
 * are still mapped. No unverified data is read. Does NOT change codegen.
 *
 * stdout, only after successful native ELF publication:
 *   KSED280! (8), version u32=1, record_count u32,
 *   records: fn u32, pred_record u32, succ_record u32,
 *            split_edge_id u32 (0=no critical edge),
 *            dest_SSA u32, source_SSA u32, bank u32 (1=GPR,2=XMM).
 * Values are identities, NOT physical registers. Split IDs are per-function
 * synthetic labels: succ-local*16 + incoming-predecessor-index + 1.
 * Record output capped to 4096; over-limit compilation FAILS CLOSED.
 */
.section .text
r280_collect_function:
    mov [rip+r280_mode],edi
    mov rax,[rip+r275_map]
    cmp edi,2
    jne .L280_base_ready
    mov rax,[rip+r276_outmap]
.L280_base_ready:
    mov [rip+r280_source_rows],rax
    mov dword ptr [rip+r280_target],0
.L280_target_loop:
    mov eax,[rip+r280_target]
    cmp eax,[rip+r275_n]
    jae .L280_collection_done
    mov rdx,[rip+r275_seen]
    cmp dword ptr [rdx+rax*4],2
    jb .L280_next_target
    mov dword ptr [rip+r280_slot],0
.L280_slot_loop:
    mov ecx,[rip+r280_slot]
    cmp ecx,[rip+r275_v]
    jae .L280_next_target
    mov eax,[rip+r280_target]
    imul eax,[rip+r275_v]
    add eax,ecx
    mov rdx,[rip+r275_phi_cell]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz .L280_next_slot
    cmp eax,[rip+r275_next_id]
    ja r246_bad
    /* DAG verifier independently rechecks *all* PHIs, including dead ones.
     * Cyclic verifier validates only demanded PHIs, so filter those. */
    cmp dword ptr [rip+r280_mode],1
    je .L280_live_ok
    mov rdx,[rip+r275_live]
    cmp byte ptr [rdx+rax],1
    jne .L280_next_slot
.L280_live_ok:
    mov [rip+r280_dest],eax
    mov rdx,[rip+r275_types]
    movzx eax,byte ptr [rdx+rax]
    test eax,eax
    jz r246_bad
    mov [rip+r280_tag],eax
    mov dword ptr [rip+r280_bank],1
    cmp eax,10
    jne .L280_bank_ready
    mov dword ptr [rip+r280_bank],2
.L280_bank_ready:
    mov dword ptr [rip+r280_incoming],0
.L280_edge_loop:
    mov ecx,[rip+r280_incoming]
    mov eax,[rip+r280_target]
    mov rdx,[rip+r275_seen]
    cmp ecx,[rdx+rax*4]
    jae .L280_next_slot
    cmp ecx,16
    jae r246_bad
    shl eax,4
    add eax,ecx
    mov rdx,[rip+r275_preds]
    mov eax,[rdx+rax*4]
    cmp eax,[rip+r275_n]
    jae r246_bad
    mov [rip+r280_pred],eax
    mov rdx,[rip+r280_source_rows]
    imul rax,[rip+r275_stride]
    add rdx,rax
    mov ecx,[rip+r280_slot]
    mov eax,[rdx+rcx*4]
    test eax,eax
    jz r246_bad
    cmp eax,[rip+r275_next_id]
    ja r246_bad
    mov rdx,[rip+r275_types]
    movzx ecx,byte ptr [rdx+rax]
    cmp ecx,[rip+r280_tag]
    jne r246_bad
    cmp eax,[rip+r280_dest]
    je .L280_next_edge  /* a self-copy needs no Machine operation */
    mov [rip+r280_src],eax
    mov eax,[rip+r280_count]
    cmp eax,4096
    jae r246_bad
    imul eax,28
    lea rdi,[rip+r280_records]
    add rdi,rax
    mov eax,r12d
    mov [rdi],eax
    mov eax,[rip+r280_pred]
    add eax,[rip+r275_first]
    mov [rdi+4],eax
    mov eax,[rip+r280_target]
    add eax,[rip+r275_first]
    mov [rdi+8],eax
    mov dword ptr [rdi+12],0
    /* An edge from a two-successor conditional branch into a join is
     * critical: materialize this PHI on an edge-local split block. */
    mov eax,[rip+r280_pred]
    add eax,[rip+r275_first]
    imul rax,20
    add rax,[rip+r247_record_start]
    cmp byte ptr [rax],8
    jne .L280_not_critical
    mov eax,[rip+r280_target]
    shl eax,4
    add eax,[rip+r280_incoming]
    inc eax
    mov [rdi+12],eax
.L280_not_critical:
    mov eax,[rip+r280_dest]
    mov [rdi+16],eax
    mov eax,[rip+r280_src]
    mov [rdi+20],eax
    mov eax,[rip+r280_bank]
    mov [rdi+24],eax
    inc dword ptr [rip+r280_count]
.L280_next_edge:
    inc dword ptr [rip+r280_incoming]
    jmp .L280_edge_loop
.L280_next_slot:
    inc dword ptr [rip+r280_slot]
    jmp .L280_slot_loop
.L280_next_target:
    inc dword ptr [rip+r280_target]
    jmp .L280_target_loop
.L280_collection_done:
    ret

/* Emit the completed manifest ONLY after the ELF has been committed. */
r280_write_manifest:
    mov rax,0x213038324445534b /* KSED280! little endian */
    mov [rip+r280_header],rax
    mov dword ptr [rip+r280_header+8],1
    mov eax,[rip+r280_count]
    mov [rip+r280_header+12],eax
    imul eax,28
    add eax,16
    mov [rip+r280_bytes],eax
    mov dword ptr [rip+r280_written],0
.L280_write_loop:
    mov eax,[rip+r280_written]
    cmp eax,[rip+r280_bytes]
    jae .L280_write_done
    lea rsi,[rip+r280_header]
    add rsi,rax
    mov edx,[rip+r280_bytes]
    sub edx,eax
    mov edi,1
    mov eax,1
    syscall
    cmp eax,-4
    je .L280_write_loop   /* EINTR */
    test eax,eax
    jle fail_io
    add [rip+r280_written],eax
    jmp .L280_write_loop
.L280_write_done:
    ret

.section .bss
.p2align 4
r280_header: .skip 16
r280_records: .skip 114688
r280_count: .skip 4
r280_bytes: .skip 4
r280_written: .skip 4
r280_mode: .skip 4
r280_target: .skip 4
r280_slot: .skip 4
r280_dest: .skip 4
r280_tag: .skip 4
r280_bank: .skip 4
r280_incoming: .skip 4
r280_pred: .skip 4
r280_src: .skip 4
r280_source_rows: .skip 8
