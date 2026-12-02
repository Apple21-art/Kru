/* R223 native typed SSA dataflow graph. Freestanding x86-64 assembly.
 * Input is independently verified KRMAC178/KRMTYP78 Machine IR. Graph
 * construction occurs at the exact point where the original function CFG
 * and per-function definite-assignment proof have already been built.
 *
 * This is a real, sparse, demand-driven version graph with multi-predecessor
 * phi nodes, including loop backedges. The original backend is retained for
 * ELF emission while this graph is independently proven and exported.
 * No host toolchain/foreign runtime is needed during compilation. */
.equ R226_DOM_BYTES, 557056 /* 9 compact per-record CFG/dominator arrays */
/* R258: reserve SSA graph address space according to an explicit build
 * profile; committed pages are still charged against KRU_SSA_BUDGET_KIB.
 * Hash size remains a power of two and at least as large as the node budget.
 * Fixed per-function SSA encoding limits are NOT lifted by this setting. */
.ifndef KRU_SSA_NODES
 .equ KRU_SSA_NODES,131072
.endif
.ifndef KRU_SSA_EDGES
 .equ KRU_SSA_EDGES,524288
.endif
.if KRU_SSA_NODES != 131072 && KRU_SSA_NODES != 262144 && KRU_SSA_NODES != 524288
 .error "KRU_SSA_NODES must be 131072, 262144 or 524288"
.endif
.if KRU_SSA_EDGES != 524288 && KRU_SSA_EDGES != 1048576 && KRU_SSA_EDGES != 2097152
 .error "KRU_SSA_EDGES must be 524288, 1048576 or 2097152"
.endif
.equ R223_MAX_NODES, KRU_SSA_NODES
.equ R223_MAX_EDGES, KRU_SSA_EDGES
.equ R223_HASH_SIZE, KRU_SSA_NODES
.if R223_HASH_SIZE == 131072
 .equ R258_HASH_SHIFT,15
.elseif R223_HASH_SIZE == 262144
 .equ R258_HASH_SHIFT,14
.else
 .equ R258_HASH_SHIFT,13
.endif
.equ R223_MEMO_BYTES, R223_HASH_SIZE*12
.equ R223_NODES_BYTES, (R223_MAX_NODES+1)*24
.equ R223_EDGES_BYTES, (R223_MAX_EDGES+1)*12
/* R241: preserve stable 32-bit SSA handles while mapping memory only as
 * needed. The virtual address ranges are reserved without physical pages;
 * 64 KiB blocks are committed with mprotect on first use. The memo and
 * dominator tables stay separately mapped, since they are accessed randomly
 * during proofs. No compiler-generated binary contains these mappings. */
.equ R241_BLOCK_SIZE, 65536
.equ R241_STATIC_BYTES, (R223_MEMO_BYTES+R226_DOM_BYTES+4095)&-4096
.equ R241_NODES_RESERVE, (R223_NODES_BYTES+R241_BLOCK_SIZE-1)&-R241_BLOCK_SIZE
.equ R241_EDGES_RESERVE, (R223_EDGES_BYTES+R241_BLOCK_SIZE-1)&-R241_BLOCK_SIZE
.section .text
r223_reserve_arena:
 push rcx
 push rdx
 push r10
 push r11
 push r8
 push r9
 /* Memo table + dominator proofs: fixed but demand-paged mmap. */
 xor edi,edi
 mov esi,R241_STATIC_BYTES
 mov edx,3
 mov r10d,0x22
 mov r8,-1
 xor r9d,r9d
 mov eax,9
 syscall
 test rax,rax
 js r241_arena_oom
 mov [rip+r223_memo_ptr],rax
 lea rdx,[rax+R223_MEMO_BYTES]
 mov [rip+r226_dom_ptr],rdx
 /* Nodes and edges use separate virtual-address reservations, with no
  * committed writable pages before the first insert.  MAP_NORESERVE means
  * the kernel need not promise physical backing for the whole range. */
 xor edi,edi
 mov esi,R241_NODES_RESERVE
 xor edx,edx          /* PROT_NONE */
 mov r10d,0x4022      /* MAP_PRIVATE|MAP_ANONYMOUS|MAP_NORESERVE */
 mov r8,-1
 xor r9d,r9d
 mov eax,9
 syscall
 test rax,rax
 js r241_arena_oom
 mov [rip+r223_nodes_ptr],rax
 xor edi,edi
 mov esi,R241_EDGES_RESERVE
 xor edx,edx
 mov r10d,0x4022
 mov r8,-1
 xor r9d,r9d
 mov eax,9
 syscall
 test rax,rax
 js r241_arena_oom
 mov [rip+r223_edges_ptr],rax
 pop r9
 pop r8
 pop r11
 pop r10
 pop rdx
 pop rcx
 ret

/* All source-visible caller registers are preserved (including rax).
 * Caller already bounds the new count against R223_MAX_NODES/EDGES. */
r241_commit_nodes:
 push rax
 push rdi
 push rsi
 push rdx
 push rcx
 push r11
 mov eax,r13d
 inc rax
 imul rax,rax,24
 add rax,R241_BLOCK_SIZE-1
 and rax,-R241_BLOCK_SIZE
 cmp rax,[rip+r241_node_committed]
 jbe .L241_nodes_ready
 mov rdx,rax
 add rdx,[rip+r241_edge_committed]
 add rdx,R223_MEMO_BYTES
 add rdx,[rip+r243_dom_charge]
 cmp rdx,R241_SSA_BUDGET_BYTES
 ja r241_arena_budget_exceeded
 mov rsi,rax
 sub rsi,[rip+r241_node_committed]
 mov rdi,[rip+r223_nodes_ptr]
 add rdi,[rip+r241_node_committed]
 mov [rip+r241_node_committed],rax
 mov edx,3
 mov eax,10                   /* mprotect next 64KiB block(s) */
 syscall
 test eax,eax
 jnz r241_arena_oom
.L241_nodes_ready:
 pop r11
 pop rcx
 pop rdx
 pop rsi
 pop rdi
 pop rax
 ret

r241_commit_edges:
 push rax
 push rdi
 push rsi
 push rdx
 push rcx
 push r11
 mov eax,[rip+r223_edge_count]
 inc rax
 imul rax,rax,12
 add rax,R241_BLOCK_SIZE-1
 and rax,-R241_BLOCK_SIZE
 cmp rax,[rip+r241_edge_committed]
 jbe .L241_edges_ready
 mov rdx,rax
 add rdx,[rip+r241_node_committed]
 add rdx,R223_MEMO_BYTES
 add rdx,[rip+r243_dom_charge]
 cmp rdx,R241_SSA_BUDGET_BYTES
 ja r241_arena_budget_exceeded
 mov rsi,rax
 sub rsi,[rip+r241_edge_committed]
 mov rdi,[rip+r223_edges_ptr]
 add rdi,[rip+r241_edge_committed]
 mov [rip+r241_edge_committed],rax
 mov edx,3
 mov eax,10
 syscall
 test eax,eax
 jnz r241_arena_oom
.L241_edges_ready:
 pop r11
 pop rcx
 pop rdx
 pop rsi
 pop rdi
 pop rax
 ret

r241_arena_budget_exceeded:
 lea rsi,[rip+r241_budget_error]
 mov edx,r241_budget_error_end-r241_budget_error
 jmp fail_with_text
r241_arena_oom:
 lea rsi,[rip+r241_memory_error]
 mov edx,r241_memory_error_end-r241_memory_error
 jmp fail_with_text
.section .rodata
r241_budget_error: .ascii "kru: SSA node/edge arena commit budget exceeded; increase --ssa-kib in rebuild_r241.sh\n"
r241_budget_error_end:
r241_memory_error: .ascii "kru: could not commit SSA arena memory; available process memory exhausted\n"
r241_memory_error_end:
.section .text

/* edi kind (1 parameter, 2 instruction, 3 phi), esi register or 0xffff,
 * edx global record or -1 for parameter, ecx opcode; eax new SSA node ID. */
r223_new_node:
 push r13
 mov r13d,[rip+r223_node_count]
 cmp r13d,R223_MAX_NODES
 jae r228_capacity
 inc r13d
 mov [rip+r223_node_count],r13d
 call r241_commit_nodes
 imul rax,r13,24
 mov r10,[rip+r223_nodes_ptr]
 add r10,rax
 cmp esi,R228_MEMORY_REG
 jne .L228_store_node_kind
 cmp edi,3
 jne .L228_store_memory_reg
 mov edi,6                   /* memory PHI has its own kind */
.L228_store_memory_reg:
 mov esi,65535
.L228_store_node_kind:
 mov byte ptr [r10],dil
 mov byte ptr [r10+1],cl
 mov byte ptr [r10+3],0
 mov word ptr [r10+4],si
 mov word ptr [r10+6],bx
 mov [r10+8],edx
 mov dword ptr [r10+12],0
 mov dword ptr [r10+16],0
 mov dword ptr [r10+20],0
 xor eax,eax
 cmp esi,65535
 je .L223_no_type
 lea r11,[rip+tagptr]
 mov r11,[r11+rbx*8]
 movzx eax,byte ptr [r11+rsi]
.L223_no_type:
 mov byte ptr [r10+2],al
 mov eax,r13d
 pop r13
 ret

/* Append a linked edge in insertion order (deterministic across platforms).
 * edi = destination SSA node, esi = source SSA node, edx = operand ordinal
 * or global predecessor record for a phi. The list is flattened on export. */
r223_add_edge:
 test edi,edi
 jz fail_bad
 cmp edi,[rip+r223_node_count]
 ja fail_bad
 test esi,esi
 jz fail_bad
 cmp esi,[rip+r223_node_count]
 ja fail_bad
 mov eax,[rip+r223_edge_count]
 cmp eax,R223_MAX_EDGES
 jae r228_capacity
 inc eax
 mov [rip+r223_edge_count],eax
 call r241_commit_edges
 imul r10,rax,12
 mov r11,[rip+r223_edges_ptr]
 add r11,r10
 mov [r11],esi
 mov [r11+4],edx
 mov dword ptr [r11+8],0
 imul r10,rdi,24
 mov rcx,[rip+r223_nodes_ptr]
 add rcx,r10
 mov r10d,[rcx+20]
 test r10d,r10d
 jz .L223_first_edge
 imul r10,r10,12
 mov r11,[rip+r223_edges_ptr]
 mov [r11+r10+8],eax
 jmp .L223_edge_stored
.L223_first_edge:
 mov [rcx+12],eax
.L223_edge_stored:
 mov [rcx+20],eax
 inc dword ptr [rcx+16]
 ret

/* R244 collision-free wide memo key within the existing 12-byte entry.
 * Caller rdi: (exit_flag<<32 | local_record<<17 | 17-bit vreg).
 * Internally OR a 31-bit epoch in bits 33..63. Input vregs 0..65535,
 * memory token 65536, records 0..32767, exit namespace disjoint.
 * Memo entry: u64 key_with_epoch, u32 node_id. Epoch must be nonzero.
 * Unlike R243, crossing local record 16383 cannot alias an exit flag. */
r223_lookup:
 mov r9d,[rip+r223_epoch]
 test r9d,r9d
 jz fail_bad
 cmp r9d,0x7fffffff
 ja r228_capacity
 shl r9,33
 or rdi,r9
 mov rax,rdi
 shr rax,32
 xor eax,edi
 imul eax,eax,0x9e3779b1
 shr eax,R258_HASH_SHIFT
.L223_hash_probe:
 lea r10d,[rax+rax*2]
 shl r10d,2
 mov rdx,[rip+r223_memo_ptr]
 add rdx,r10
 cmp qword ptr [rdx],rdi
 je .L223_hash_found
 cmp qword ptr [rdx],0
 je .L223_hash_insert
 /* A prior function's epoch is also a free slot. */
 mov r11,[rdx]
 shr r11,33
 mov r10,r9
 shr r10,33
 cmp r11,r10
 jne .L223_hash_insert
 inc eax
 and eax,R223_HASH_SIZE-1
 jmp .L223_hash_probe
.L223_hash_insert:
 mov r10d,[rip+r223_memo_used]
 cmp r10d,R223_HASH_SIZE-1
 jae r228_capacity
 inc dword ptr [rip+r223_memo_used]
 mov [rdx],rdi
 mov dword ptr [rdx+8],-1
 mov ecx,1
 ret
.L223_hash_found:
 xor ecx,ecx
 ret

/* Return definition visible at entry to local record edi, for vreg esi.
 * A join is lazily sealed with a PHI before visiting predecessors, making
 * loop-carried values and self-loop backedges well-defined graph cycles.
 * Recursion terminates via that provisional PHI and the verifier's graph.
 */
r223_read_in:
 cmp dword ptr [rip+r222_mode],10
 jae .L223_generic_read
 /* R225 effect token is not an ordinary linear-map source value. */
 cmp esi,65535
 je .L223_generic_read
 cmp esi,R228_MEMORY_REG
 je .L223_generic_read
 cmp dword ptr [rip+r223_linear_mode],0
 je .L223_generic_read
 lea r10,[rip+r223_linear_map]
 mov eax,[r10+rsi*4]
 test eax,eax
 jz fail_bad
 ret
.L223_generic_read:
 push rbp
 push r13
 push r14
 push r15
 mov r13d,edi
 mov r14d,esi
 cmp r13d,[rip+r223_fn_len]
 jae fail_bad
 mov edi,r13d
 shl rdi,17                /* record: 15 bits, vreg: 17 bits */
 or edi,r14d               /* memory token 65536 stays distinct */
 call r223_lookup
 mov rbp,rdx
 test ecx,ecx
 jnz .L223_read_new
 mov eax,[rbp+8]
 cmp eax,-1
 jne .L223_read_done
 /* A loop may revisit a single-predecessor query while the definition
  * is being resolved through a later multi-predecessor header. Create a
  * provisional cycle PHI and fill its edge on the unwinding path. */
 mov edi,3
 mov esi,r14d
 mov edx,[rip+r223_fn_first]
 add edx,r13d
 xor ecx,ecx
 call r223_new_node
 mov [rbp+8],eax
 jmp .L223_read_done
.L223_read_new:
 test r13d,r13d
 jnz .L223_read_preds
 cmp r14d,R228_MEMORY_REG
 jne .L228_not_memory_root
 mov eax,[rip+r228_memory_root]
 test eax,eax
 jz fail_bad
 jmp .L228_entry_root
.L228_not_memory_root:
 /* Synthetic entry: ABI parameters and the R225 effect token are roots.
  * The effect token is not a user register and cannot alias typed values. */
 cmp r14d,65535
 jne .L225_entry_argument
 mov eax,[rip+r225_effect_root]
 test eax,eax
 jz fail_bad
 jmp .L228_entry_root
.L225_entry_argument:
 lea r10,[rip+argcount]
 cmp r14d,[r10+rbx*4]
 jae fail_bad
 lea r10,[rip+r223_params]
 mov eax,[r10+r14*4]
 test eax,eax
 jz fail_bad
.L228_entry_root:
 /* A raw packet can branch to record zero. In the CFG pipeline, record
  * zero then merges the synthetic ABI entry with the real predecessors. */
 cmp dword ptr [rip+r222_mode],10
 jb .L228_entry_direct
 lea r10,[rip+v179_pred_head]
 movzx r15d,word ptr [r10]
 cmp r15d,65535
 je .L228_entry_direct
 push rax
 mov edi,3
 mov esi,r14d
 mov edx,[rip+r223_fn_first]
 xor ecx,ecx
 call r223_new_node
 mov [rbp+8],eax
 mov edi,eax
 pop rsi
 mov edx,-1
 call r223_add_edge
 jmp .L223_phi_pred_loop
.L228_entry_direct:
 mov [rbp+8],eax
 jmp .L223_read_done
.L223_read_preds:
 lea r10,[rip+v179_pred_head]
 movzx r15d,word ptr [r10+r13*2]
 cmp r15d,65535
 je fail_bad
 lea r10,[rip+v179_pred_next]
 cmp word ptr [r10+r15*2],65535
 jne .L223_read_phi
 /* Straight-line predecessor, memoized for linear-time long chains. */
 lea r10,[rip+v179_pred_from]
 movzx edi,word ptr [r10+r15*2]
 mov esi,r14d
 call r223_read_out
 cmp dword ptr [rbp+8],-1
 jne .L223_finish_cycle
 mov [rbp+8],eax
 jmp .L223_read_done
.L223_finish_cycle:
 mov esi,eax
 mov edi,[rbp+8]
 lea r10,[rip+v179_pred_from]
 movzx edx,word ptr [r10+r15*2]
 add edx,[rip+r223_fn_first]
 call r223_add_edge
 mov eax,[rbp+8]
 jmp .L223_read_done
.L223_read_phi:
 /* Multiple incoming CFG edges: introduce an explicit SSA PHI. */
 mov edi,3
 mov esi,r14d
 mov edx,[rip+r223_fn_first]
 add edx,r13d
 xor ecx,ecx
 call r223_new_node
 mov [rbp+8],eax
.L223_phi_pred_loop:
 cmp r15d,65535
 je .L223_phi_complete
 lea r10,[rip+v179_pred_from]
 movzx edi,word ptr [r10+r15*2]
 mov esi,r14d
 call r223_read_out
 mov esi,eax
 mov edi,[rbp+8]
 lea r10,[rip+v179_pred_from]
 movzx edx,word ptr [r10+r15*2]
 add edx,[rip+r223_fn_first]
 call r223_add_edge
 lea r10,[rip+v179_pred_next]
 movzx r15d,word ptr [r10+r15*2]
 jmp .L223_phi_pred_loop
.L223_phi_complete:
 mov eax,[rbp+8]
.L223_read_done:
 pop r15
 pop r14
 pop r13
 pop rbp
 ret

/* Return value visible at the EXIT of a record. Explicit instruction
 * definitions take precedence; otherwise consult its entry value. */
r223_read_out:
 push r13
 push r14
 push r15
 mov r13d,edi
 mov r14d,esi
 cmp r13d,[rip+r223_fn_len]
 jae fail_bad
 cmp dword ptr [rip+r222_mode],10
 jb .L229_read_record_exit
 call r229_block_start
 mov r13d,edi
 call r229_exit_key
 call r229_find_exit
 test eax,eax
 jnz .L223_out_done
 jmp .L223_out_in
.L229_read_record_exit:
 mov eax,[rip+r223_fn_first]
 add eax,r13d
 call rec_address
 movzx ecx,byte ptr [rax]
 cmp r14d,R228_MEMORY_REG
 jne .L228_out_not_memory
 mov eax,ecx
 call r228_memory_kind
 cmp eax,2
 je .L228_out_instruction
 jmp .L223_out_in
.L228_out_not_memory:
 /* A sequencing/effect use has a disjoint reserved vreg, 0xffff.
  * Each potentially effectful instruction defines a new effect token,
  * while pure instructions transparently forward the previous one. */
 cmp dword ptr [rip+r225_effect_mode],0
 je .L225_out_regular
 cmp r14d,65535
 jne .L225_out_regular
 mov eax,ecx
 call r225_is_effectful
 test eax,eax
 jz .L223_out_in
.L228_out_instruction:
 lea r10,[rip+r223_record_node]
 mov eax,[r10+r13*4]
 test eax,eax
 jz fail_bad
 jmp .L223_out_done
.L225_out_regular:
 cmp ecx,6
 je .L223_out_in
 cmp ecx,7
 je .L223_out_in
 cmp ecx,8
 je .L223_out_in
 movzx edx,word ptr [rax+1]
 cmp edx,r14d
 jne .L223_out_in
 lea r10,[rip+r223_record_node]
 mov eax,[r10+r13*4]
 test eax,eax
 jz fail_bad
 jmp .L223_out_done
.L223_out_in:
 mov edi,r13d
 mov esi,r14d
 call r223_read_in
.L223_out_done:
 pop r15
 pop r14
 pop r13
 ret

/* r13 local record, esi used register, edx ordinal. */
r223_add_use:
 push rdx
 mov edi,r13d
 cmp dword ptr [rip+r222_mode],10
 jb .L229_resolve_input
 call r229_block_start
 mov eax,[rip+r223_fn_first]
 lea eax,[rax+rdi+1]
 lea r10,[rip+r229_stamp]
 cmp ax,[r10+rsi*2]
 jne .L229_resolve_input
 lea r10,[rip+r229_value]
 mov eax,[r10+rsi*4]
 jmp .L229_have_input
.L229_resolve_input:
 call r223_read_in
.L229_have_input:
 pop rdx
 mov esi,eax
 lea r10,[rip+r223_record_node]
 mov edi,[r10+r13*4]
 call r223_add_edge
 ret

/* Called after a successful complete must-definition verifier pass.
 * The verifier has supplied the current function's reachable CFG and
 * precise predecessor lists. This analysis does not alter code generation. */
r223_build_fn:
 cmp qword ptr [rip+r223_memo_ptr],0
 jne .L223_arena_ready
 call r223_reserve_arena
.L223_arena_ready:
 mov dword ptr [rip+r223_linear_mode],1
 push rbp
 push r13
 push r14
 push r15
 inc dword ptr [rip+r223_epoch]
 mov dword ptr [rip+r223_memo_used],0
 lea r10,[rip+first_rec]
 mov eax,[r10+rbx*4]
 mov [rip+r223_fn_first],eax
 lea r10,[rip+end_rec]
 mov ecx,[r10+rbx*4]
 sub ecx,eax
 mov [rip+r223_fn_len],ecx
 /* R243: the 32K-capacity dominator workspace is only *reserved*. Linux
  * backs its writable anonymous pages on first touch; the strict SSA budget
  * charges a safe per-page upper bound for the active function, not all
  * 32K records in every tiny build. The nine arrays are independent 4KiB-
  * aligned regions, totaling 17 bytes/record plus at most nine page tails.
  * Keep a high-water charge across functions to avoid undercounting pages. */
 mov eax,ecx
 imul eax,17
 add eax,9*4095
 add eax,4095
 and eax,-4096
 cmp eax,R226_DOM_BYTES
 jbe .L243_dom_bound_ok
 mov eax,R226_DOM_BYTES
.L243_dom_bound_ok:
 cmp eax,[rip+r243_dom_charge]
 jbe .L243_dom_charged
 mov [rip+r243_dom_charge],eax
 mov rdx,[rip+r241_node_committed]
 add rdx,[rip+r241_edge_committed]
 add rdx,R223_MEMO_BYTES
 add rdx,rax
 cmp rdx,R241_SSA_BUDGET_BYTES
 ja r241_arena_budget_exceeded
.L243_dom_charged:
 /* Directory (first source record, count, first node, node count). */
 mov eax,ebx
 shl eax,4
 lea r14,[rip+r223_dirs]
 add r14,rax
 mov eax,[rip+r223_fn_first]
 mov [r14],eax
 mov eax,[rip+r223_fn_len]
 mov [r14+4],eax
 mov eax,[rip+r223_node_count]
 inc eax
 mov [r14+8],eax
 /* The verifier records two outgoing edges for a branch even when its
  * taken and fallthrough targets coincide. SSA PHI predecessor labels are
  * SETS, not multisets: coalesce consecutive duplicate predecessor edges
  * before constructing value versions (the edges are appended together). */
 xor r13d,r13d
.L223_dedup_rec:
 cmp r13d,[rip+r223_fn_len]
 jae .L223_dedup_done
 lea r10,[rip+v179_pred_head]
 movzx r14d,word ptr [r10+r13*2]
.L223_dedup_edge:
 cmp r14d,65535
 je .L223_dedup_next_record
 lea r10,[rip+v179_pred_next]
 movzx r15d,word ptr [r10+r14*2]
 cmp r15d,65535
 je .L223_dedup_next_record
 lea r10,[rip+v179_pred_from]
 movzx eax,word ptr [r10+r14*2]
 cmp ax,word ptr [r10+r15*2]
 jne .L223_dedup_advance
 lea r10,[rip+v179_pred_next]
 movzx eax,word ptr [r10+r15*2]
 mov word ptr [r10+r14*2],ax
 jmp .L223_dedup_edge
.L223_dedup_advance:
 mov r14d,r15d
 jmp .L223_dedup_edge
.L223_dedup_next_record:
 inc r13d
 jmp .L223_dedup_rec
.L223_dedup_done:
 /* Each ABI parameter is a unique SSA entry definition. */
 xor r13d,r13d
.L223_param_loop:
 lea r10,[rip+argcount]
 cmp r13d,[r10+rbx*4]
 jae .L223_make_records
 mov edi,1
 mov esi,r13d
 mov edx,-1
 xor ecx,ecx
 call r223_new_node
 lea r10,[rip+r223_params]
 mov [r10+r13*4],eax
 inc r13d
 jmp .L223_param_loop
.L223_make_records:
 /* Per-function synthetic root for conservative memory/IO/ownership order. */
 mov dword ptr [rip+r225_effect_root],0
 cmp dword ptr [rip+r225_effect_mode],0
 je .L225_no_effect_root
 mov edi,4                   /* sequenced entry token */
 mov esi,65535               /* never a source vreg */
 mov edx,-1
 xor ecx,ecx
 call r223_new_node
 mov [rip+r225_effect_root],eax
 cmp dword ptr [rip+r222_mode],10
 jb .L225_no_effect_root
 mov edi,5                  /* live-on-entry memory state */
 mov esi,R228_MEMORY_REG
 mov edx,-1
 xor ecx,ecx
 call r223_new_node
 mov [rip+r228_memory_root],eax
.L225_no_effect_root:
 xor r13d,r13d
.L223_record_loop:
 cmp r13d,[rip+r223_fn_len]
 jae .L223_use_loop_start
 lea r10,[rip+v179_reach]
 cmp byte ptr [r10+r13],0
 je .L223_record_next
 mov eax,[rip+r223_fn_first]
 add eax,r13d
 call rec_address
 mov r14,rax
 movzx ecx,byte ptr [r14]
 mov esi,65535
 cmp ecx,6
 je .L223_make_opcode
 cmp ecx,7
 je .L223_make_opcode
 cmp ecx,8
 je .L223_make_opcode
 movzx esi,word ptr [r14+1]
.L223_make_opcode:
 cmp ecx,7
 je .L223_mark_nonlin
 cmp ecx,8
 jne .L223_record_is_lin
.L223_mark_nonlin:
 mov dword ptr [rip+r223_linear_mode],0
.L223_record_is_lin:
 mov edi,2
 mov edx,[rip+r223_fn_first]
 add edx,r13d
 call r223_new_node
 lea r10,[rip+r223_record_node]
 mov [r10+r13*4],eax
 cmp dword ptr [rip+r222_mode],10
 jb .L223_record_next
 xor edi,edi
 call r229_record_defs
.L223_record_next:
 inc r13d
 jmp .L223_record_loop
.L223_use_loop_start:
 cmp dword ptr [rip+r222_mode],10
 jae .L223_skip_linear_setup
 cmp dword ptr [rip+r223_linear_mode],0
 je .L223_skip_linear_setup
 lea rdi,[rip+r223_linear_map]
 xor eax,eax
 mov ecx,65536
 rep stosd
 xor r13d,r13d
.L223_linear_formals:
 lea r10,[rip+argcount]
 cmp r13d,[r10+rbx*4]
 jae .L223_skip_linear_setup
 lea r10,[rip+r223_params]
 mov eax,[r10+r13*4]
 lea r10,[rip+r223_linear_map]
 mov [r10+r13*4],eax
 inc r13d
 jmp .L223_linear_formals
.L223_skip_linear_setup:
 xor r13d,r13d
.L223_use_loop:
 cmp r13d,[rip+r223_fn_len]
 jae .L223_fn_complete
 lea r10,[rip+v179_reach]
 cmp byte ptr [r10+r13],0
 je .L223_next_iter
 mov eax,[rip+r223_fn_first]
 add eax,r13d
 call rec_address
 mov r14,rax
 movzx eax,byte ptr [r14]
 /* R225: order conservative side effects through a distinct SSA token.
  * 0xfffffffe is a reserved edge ordinal, never an ordinary operand.
  * This is a new graph format; legacy KRSSA223 is byte-for-byte stable. */
 cmp dword ptr [rip+r225_effect_mode],0
 je .L225_no_effect_use
 call r225_is_effectful
 test eax,eax
 jz .L225_no_effect_use
 mov esi,65535
 mov edx,0xfffffffe
 call r223_add_use
.L225_no_effect_use:
 cmp dword ptr [rip+r222_mode],10
 jb .L228_no_memory_use
 movzx eax,byte ptr [r14]
 call r228_memory_kind
 test eax,eax
 jz .L228_no_memory_use
 mov esi,R228_MEMORY_REG
 mov edx,R228_MEMORY_USE
 call r223_add_use
.L228_no_memory_use:
 movzx eax,byte ptr [r14]
 /* Exact same use classifications as the native definite-assignment
  * verifier. No SSA input may be inferred from unused legacy fields. */
 cmp eax,1
 je .L223_use_next
 cmp eax,10
 je .L223_use_next
 cmp eax,25
 je .L223_use_next
 cmp eax,7
 je .L223_use_next
 cmp eax,6
 je .L223_use_dst
 cmp eax,8
 je .L223_use_a
 cmp eax,5
 je .L223_use_call
 cmp eax,103
 je .L223_use_syscall
 cmp eax,104
 je .L223_use_three
 cmp eax,105
 je .L223_use_three
 cmp eax,11
 je .L223_use_a
 cmp eax,61
 je .L223_use_a
 cmp eax,38
 je .L223_use_a
 cmp eax,42
 je .L223_use_next
 cmp eax,43
 je .L223_use_next
 cmp eax,52
 je .L223_use_a
 cmp eax,53
 je .L223_use_pair
 cmp eax,54
 je .L223_use_three
 cmp eax,60
 je .L223_use_a
 cmp eax,62
 je .L223_use_pair
 cmp eax,63
 je .L223_use_pair
 cmp eax,64
 je .L223_use_three
 cmp eax,65
 je .L223_use_three
 cmp eax,66
 je .L223_use_three
 cmp eax,67
 je .L223_use_a
 cmp eax,68
 je .L223_use_a
 cmp eax,69
 je .L223_use_pair
 cmp eax,70
 je .L223_use_three
 cmp eax,71
 je .L223_use_three
 cmp eax,72
 je .L223_use_three
 cmp eax,73
 je .L223_use_three
 cmp eax,74
 je .L223_use_pair
 cmp eax,75
 je .L223_use_pair
 cmp eax,76
 je .L223_use_a
 cmp eax,77
 je .L223_use_a
 cmp eax,78
 je .L223_use_a
 cmp eax,79
 je .L223_use_a
 cmp eax,80
 je .L223_use_a
 cmp eax,81
 je .L223_use_a
 cmp eax,82
 je .L223_use_a
 cmp eax,83
 je .L223_use_a
 cmp eax,84
 jb .L223_use_old
 cmp eax,88
 jbe .L223_use_a
 cmp eax,90
 je .L223_use_a
 cmp eax,91
 je .L223_use_a
 cmp eax,93
 je .L223_use_a
 cmp eax,94
 je .L223_use_a
 cmp eax,95
 je .L223_use_a
 cmp eax,96
 je .L223_use_a
 cmp eax,97
 je .L223_use_a
 cmp eax,99
 je .L223_use_a
 cmp eax,98
 je .L223_use_next
 cmp eax,100
 je .L223_use_next
 cmp eax,101
 je .L223_use_next
 cmp eax,102
 je .L223_use_a
.L223_use_old:
 cmp eax,55
 je .L223_use_a
 cmp eax,56
 je .L223_use_a
 jmp .L223_use_pair
.L223_use_three:
 movzx esi,word ptr [r14+3]
 xor edx,edx
 call r223_add_use
 movzx esi,word ptr [r14+5]
 mov edx,1
 call r223_add_use
 movzx esi,word ptr [r14+7]
 mov edx,2
 call r223_add_use
 jmp .L223_use_next
.L223_use_pair:
 movzx esi,word ptr [r14+3]
 xor edx,edx
 call r223_add_use
 movzx esi,word ptr [r14+5]
 mov edx,1
 call r223_add_use
 jmp .L223_use_next
.L223_use_a:
 movzx esi,word ptr [r14+3]
 xor edx,edx
 call r223_add_use
 jmp .L223_use_next
.L223_use_dst:
 movzx esi,word ptr [r14+1]
 xor edx,edx
 call r223_add_use
 jmp .L223_use_next
.L223_use_call:
 xor r15d,r15d
.L223_call_loop:
 cmp r15d,dword ptr [r14+7]
 jae .L223_use_next
 movzx eax,word ptr [r14+5]
 mov edx,r15d
 call r228_arg_value
 mov esi,eax
 call r223_add_use
 inc r15d
 jmp .L223_call_loop
.L223_use_syscall:
 xor r15d,r15d
.L223_sys_loop:
 movzx eax,word ptr [r14+5]
 inc eax
 cmp r15d,eax
 jae .L223_use_next
 movzx eax,word ptr [r14+3]
 mov edx,r15d
 call r228_arg_value
 mov esi,eax
 call r223_add_use
 inc r15d
 jmp .L223_sys_loop
.L223_use_next:
 cmp dword ptr [rip+r222_mode],10
 jb .L229_legacy_use_next
 mov edi,1
 call r229_record_defs
 jmp .L223_next_iter
.L229_legacy_use_next:
 cmp dword ptr [rip+r223_linear_mode],0
 je .L223_next_iter
 mov eax,[rip+r223_fn_first]
 add eax,r13d
 call rec_address
 movzx ecx,byte ptr [rax]
 cmp ecx,6
 je .L223_next_iter
 cmp ecx,7
 je .L223_next_iter
 cmp ecx,8
 je .L223_next_iter
 movzx edx,word ptr [rax+1]
 lea r10,[rip+r223_record_node]
 mov eax,[r10+r13*4]
 lea r10,[rip+r223_linear_map]
 mov [r10+rdx*4],eax
.L223_next_iter:
 inc r13d
 jmp .L223_use_loop
.L223_fn_complete:
 /* Use a stable directory address, not the last instruction pointer. */
 mov ecx,ebx
 shl ecx,4
 lea r10,[rip+r223_dirs]
 add r10,rcx
 mov eax,[rip+r223_node_count]
 inc eax
 sub eax,[r10+8]
 mov [r10+12],eax
 pop r15
 pop r14
 pop r13
 pop rbp
 ret

/* Serialize verified SSA graph. Compact node + ordered edge sections.
 * The format is inspectable without executing code and is not executable. */
r223_publish_ssa:
 mov eax,[rip+r223_node_count]
 imul rax,rax,20
 mov edx,[rip+nf]
 shl edx,4
 add rax,rdx
 mov edx,[rip+r223_edge_count]
 lea rdx,[rdx*8]
 add rax,rdx
 add rax,32
 cmp rax,MAX_OUTPUT
 ja fail_bad
 mov [rip+output_size],eax
 lea rdi,[rip+outbuf]
 mov rax,0x333232415353524b /* KRSSA223 */
 cmp dword ptr [rip+r225_effect_mode],0
 je .L225_legacy_header
 mov rax,0x353232415353524b /* KRSSA225 */
.L225_legacy_header:
 cmp dword ptr [rip+r222_mode],13
 jne .L228_ssa_magic_ready
 mov rax,0x383232415353524b /* KRSSA228 */
.L228_ssa_magic_ready:
 mov [rdi],rax
 mov eax,1
 cmp dword ptr [rip+r225_effect_mode],0
 je .L225_legacy_version
 mov eax,2
.L225_legacy_version:
 cmp dword ptr [rip+r222_mode],13
 jne .L228_ssa_version_ready
 mov eax,3
.L228_ssa_version_ready:
 mov [rdi+8],eax
 mov eax,[rip+nf]
 mov [rdi+12],eax
 mov eax,[rip+r223_node_count]
 mov [rdi+16],eax
 mov eax,[rip+r223_edge_count]
 mov [rdi+20],eax
 mov dword ptr [rdi+24],32
 mov eax,[rip+nf]
 shl eax,4
 add eax,32
 mov [rdi+28],eax
 lea rsi,[rip+r223_dirs]
 mov ecx,[rip+nf]
 shl ecx,2
 lea rdi,[rip+outbuf+32]
 rep movsd
 /* Node section begins at the address determined by header+directory. */
 mov eax,[rip+nf]
 shl eax,4
 add eax,32
 lea rdi,[rip+outbuf]
 add rdi,rax
 mov r13d,1
 xor r14d,r14d   /* next flattened edge index */
.L223_ser_nodes:
 cmp r13d,[rip+r223_node_count]
 ja .L223_ser_edges_start
 imul rax,r13,24
 mov rsi,[rip+r223_nodes_ptr]
 add rsi,rax
 mov eax,[rsi]
 mov [rdi],eax
 mov eax,[rsi+4]
 mov [rdi+4],eax
 mov eax,[rsi+8]
 mov [rdi+8],eax
 mov [rdi+12],r14d
 mov eax,[rsi+16]
 mov [rdi+16],eax
 add r14d,eax
 add rdi,20
 inc r13d
 jmp .L223_ser_nodes
.L223_ser_edges_start:
 cmp r14d,[rip+r223_edge_count]
 jne fail_bad
 /* All edge lists are serialized in node ID order, preserving argument
  * ordinal and each PHI's concrete predecessor label. */
 mov r13d,1
 mov edi,[rip+output_size]
 mov eax,[rip+r223_edge_count]
 shl eax,3
 sub rdi,rax
 lea r10,[rip+outbuf]
 add rdi,r10
 xor r14d,r14d
.L223_ser_nodes_edges:
 cmp r13d,[rip+r223_node_count]
 ja .L223_ser_complete
 imul rax,r13,24
 mov r10,[rip+r223_nodes_ptr]
 add r10,rax
 mov r15d,[r10+12]
.L223_ser_edge_loop:
 test r15d,r15d
 jz .L223_ser_next_node
 cmp r15d,[rip+r223_edge_count]
 ja fail_bad
 imul rax,r15,12
 mov r10,[rip+r223_edges_ptr]
 add r10,rax
 mov eax,[r10+4]
 mov [rdi],eax
 mov eax,[r10]
 test eax,eax
 jz fail_bad
 cmp eax,[rip+r223_node_count]
 ja fail_bad
 mov [rdi+4],eax
 add rdi,8
 inc r14d
 mov r15d,[r10+8]
 jmp .L223_ser_edge_loop
.L223_ser_next_node:
 inc r13d
 jmp .L223_ser_nodes_edges
.L223_ser_complete:
 cmp r14d,[rip+r223_edge_count]
 jne fail_bad
 jmp r222_publish

.section .bss
.p2align 4
r223_linear_mode: .skip 4
r223_linear_map: .skip 65536*4
r223_epoch: .skip 4
r223_memo_used: .skip 4
r223_fn_first: .skip 4
r223_fn_len: .skip 4
r223_node_count: .skip 4
r223_edge_count: .skip 4
r223_dirs: .skip KRU_MAX_FUNCTIONS*16
r223_params: .skip 16*4
r223_record_node: .skip 32768*4
.p2align 4
r223_memo_ptr: .skip 8
r223_nodes_ptr: .skip 8
r223_edges_ptr: .skip 8
r241_node_committed: .skip 8
r241_edge_committed: .skip 8
r243_dom_charge: .skip 8

r223_probe_counter: .skip 4
r223_read_count: .skip 4

.section .rodata
r223_dot: .ascii "."

/* R225: conservative effect classifier. Every opcode is effectful unless
 * listed here as a known pure, nontrapping value operation. This includes
 * branches, returns, allocations, syscalls, I/O, FP environment changes,
 * buffer access, release and ownership calls. Over-classifying is safe.
 * Input eax=Machine opcode; output eax=1 effectful, else 0. */
.section .text
r225_is_effectful:
 cmp eax,1
 je .L225_pure
 cmp eax,2
 je .L225_pure
 cmp eax,3
 je .L225_pure
 cmp eax,4
 je .L225_pure
 cmp eax,9
 je .L225_pure
 cmp eax,11
 je .L225_pure
 cmp eax,12
 je .L225_pure
 cmp eax,14
 je .L225_pure
 cmp eax,15
 je .L225_pure
 cmp eax,16
 je .L225_pure
 cmp eax,19
 je .L225_pure
 cmp eax,20
 je .L225_pure
 cmp eax,21
 je .L225_pure
 cmp eax,25
 je .L225_pure
 mov eax,1
 ret
.L225_pure:
 xor eax,eax
 ret
.section .bss
.p2align 4
r225_effect_root: .skip 4
r225_effect_mode: .skip 4

.include "compiler/machine/wide229_ssa_blocks.S"
