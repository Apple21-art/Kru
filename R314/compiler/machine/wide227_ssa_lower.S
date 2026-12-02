/* Kru R227: executable, SSA-def/use driven Machine lowering for strict
 * straight-line integer functions. Each SSA instruction definition receives
 * a distinct Machine virtual register; uses refer to the *exact* verified
 * reaching SSA definition, not a mutable source-register name. This is a
 * conservative first lowering path, NOT general PHI elimination. Functions
 * with branches, calls, effects, unreachable records, or insufficient register
 * capacity retain the previously verified Machine IR byte-for-byte.
 *
 * Dynamic scratch is mapped only on --ssa-lower requests; no generated
 * runtime, libc, C, Python or LLVM dependency is introduced. The verifier
 * and optimizer still audit the rewritten Machine IR before publication.
 */
/* R259: one u32 per possible SSA node ID, *including* the last ID.
 * R258 widened the graph in configurable builds but left this separate
 * SSA-definition-to-Machine map hard-coded for the 131072-node profile.
 * In an expanded compiler that could overlap the seen bitmap and tag arena,
 * silently corrupting subsequent functions. Keep all offsets in this
 * scratch allocation derived from the same R223_MAX_NODES contract. */
.equ R227_NODEMAP_BYTES, (R223_MAX_NODES+1)*4
.if R227_NODEMAP_BYTES < (R223_MAX_NODES+1)*4
 .error "SSA remap arena smaller than advertised node capacity"
.endif
.equ R227_SEEN_BYTES, 65536          /* source-vreg first-definition bitmap */
.equ R227_TAGS_BYTES, 5242880        /* per-function rewritten scalar tags */
.equ R227_ARENA_BYTES, ((R227_NODEMAP_BYTES+R227_SEEN_BYTES+R227_TAGS_BYTES+4095)&-4096)
.section .text
r227_reserve:
 push rcx
 push rdx
 push r8
 push r9
 push r10
 push r11
 xor edi,edi
 mov esi,R227_ARENA_BYTES
 mov edx,3
 mov r10d,0x22
 mov r8,-1
 xor r9d,r9d
 mov eax,9
 syscall
 test rax,rax
 js fail_bad
 mov [rip+r227_arena],rax
 lea rdx,[rax+R227_NODEMAP_BYTES+R227_SEEN_BYTES]
 mov [rip+r227_tags_cursor],rdx
 lea rdx,[rdx+R227_TAGS_BYTES]
 mov [rip+r227_tags_end],rdx
.ifdef R259_LAYOUT_PROBE
 /* Compare the independently selected graph bound against the actual
  * memory layout; the old hard-coded R258 map fails at expanded profiles. */
 lea r11,[rax+(R223_MAX_NODES+1)*4+R227_SEEN_BYTES]
 cmp r11,[rip+r227_tags_cursor]
 jne fail_bad
.endif
 pop r11
 pop r10
 pop r9
 pop r8
 pop rdx
 pop rcx
 ret

/* Called after SSA dominance, provenance and effect verification for each
 * function. Returns unchanged for functions requiring general CFG/PHI or
 * effect lowering. Since the preflight precedes all mutation, fallback
 * cannot leave behind partially rewritten IR. */
r227_lower_fn:
 push rbp
 push r12
 push r13
 push r14
 push r15
 cmp qword ptr [rip+r227_arena],0
 jne .L227_arena_ok
 call r227_reserve
.L227_arena_ok:
 mov eax,[rip+r223_fn_len]
 lea r10,[rip+reg_count]
 mov r11d,[r10+rbx*4]
 lea edx,[rax+r11]
 cmp edx,32768
 jae .L227_done /* stay inside verifier / allocator 16K value capacity */
 /* Skip unsupported instructions and nontrivial control flow entirely. */
 xor r13d,r13d
.L227_preflight:
 cmp r13d,[rip+r223_fn_len]
 jae .L227_preflight_done
 lea r10,[rip+v179_reach]
 cmp byte ptr [r10+r13],1
 jne .L227_done
 mov eax,[rip+r223_fn_first]
 add eax,r13d
 call rec_address
 movzx ecx,byte ptr [rax]
 cmp ecx,105
 ja .L227_done
 lea r10,[rip+r227_kind]
 movzx ecx,byte ptr [r10+rcx]
 test ecx,ecx
 jz .L227_done
 cmp ecx,4
 je .L227_preflight_ret
 jmp .L227_preflight_next
.L227_preflight_ret:
 mov eax,[rip+r223_fn_len]
 dec eax
 cmp eax,r13d
 jne .L227_done
.L227_preflight_next:
 inc r13d
 jmp .L227_preflight
.L227_preflight_done:
 /* The original source-tag array is immutable input. Replicate it into a
  * private per-function tag table before creating SSA-versioned registers. */
 lea r10,[rip+reg_count]
 mov ebp,[r10+rbx*4]  /* next available Machine virtual register */
 mov rdi,[rip+r227_tags_cursor]
 mov [rip+r227_fn_tags],rdi
 mov rax,rdi
 add rax,rbp
 mov edx,[rip+r223_fn_len]
 add rax,rdx
 cmp rax,[rip+r227_tags_end]
 ja .L227_done
 lea r10,[rip+tagptr]
 mov r14,[r10+rbx*8]
 mov rdi,[rip+r227_fn_tags]
 mov rsi,r14
 mov ecx,ebp
 rep movsb
 /* First-definition bits are per-function, mapping of SSA node IDs is
  * global. Parameter nodes use their original ABI vregs. */
 mov rdi,[rip+r227_arena]
 add rdi,R227_NODEMAP_BYTES
 xor eax,eax
 mov ecx,R227_SEEN_BYTES/8
 rep stosq
 xor r13d,r13d
.L227_param:
 lea r10,[rip+argcount]
 cmp r13d,[r10+rbx*4]
 jae .L227_records
 mov r10,[rip+r227_arena]
 lea r11,[rip+r223_params]
 mov eax,[r11+r13*4]
 test eax,eax
 jz fail_bad
 cmp eax,R223_MAX_NODES
 ja fail_bad
 mov edx,r13d
 inc edx
 mov [r10+rax*4],edx
 mov r10,[rip+r227_arena]
 mov byte ptr [r10+r13+R227_NODEMAP_BYTES],1
 inc r13d
 jmp .L227_param
.L227_records:
 xor r13d,r13d
.L227_record_loop:
 cmp r13d,[rip+r223_fn_len]
 jae .L227_commit
 mov eax,[rip+r223_fn_first]
 add eax,r13d
 call rec_address
 mov r14,rax /* native Machine record, 12 bytes */
 lea r10,[rip+r223_record_node]
 mov eax,[r10+r13*4]
 test eax,eax
 jz fail_bad
 cmp eax,R223_MAX_NODES
 ja fail_bad
 imul rax,rax,24
 mov r15,[rip+r223_nodes_ptr]
 add r15,rax
 movzx eax,byte ptr [r14]
 lea r10,[rip+r227_kind]
 movzx eax,byte ptr [r10+rax]
 cmp eax,4
 je .L227_return
 cmp eax,1
 je .L227_define
 cmp eax,2
 je .L227_unary
 /* Ordinary integer operations have two operands in ordinal order. */
 mov edi,0
 call r227_remap_operand
 mov [r14+3],ax
 mov edi,1
 call r227_remap_operand
 mov [r14+5],ax
 jmp .L227_define
.L227_unary:
 xor edi,edi
 call r227_remap_operand
 mov [r14+3],ax
 jmp .L227_define
.L227_return:
 xor edi,edi
 call r227_remap_operand
 mov [r14+1],ax
 jmp .L227_record_next
.L227_define:
 movzx edx,word ptr [r14+1]  /* source virtual register */
 mov r10,[rip+r227_arena]
 cmp byte ptr [r10+rdx+R227_NODEMAP_BYTES],0
 je .L227_first_def
 /* Every further definition becomes a new vreg holding exactly one
  * SSA definition. Old source register never aliases the new version. */
 mov ecx,ebp
 inc ebp
 mov r10,[rip+r227_fn_tags]
 movzx eax,byte ptr [r10+rdx]
 mov [r10+rcx],al
 jmp .L227_set_def
.L227_first_def:
 mov byte ptr [r10+rdx+R227_NODEMAP_BYTES],1
 mov ecx,edx
.L227_set_def:
 mov [r14+1],cx
 mov eax,[r15+8]
 /* Provenance of graph instruction must still be the exact record. */
 mov edx,[rip+r223_fn_first]
 add edx,r13d
 cmp eax,edx
 jne fail_bad
 mov eax,[r15+16]
 /* Scalar opcodes may also have one independently verified SSA
  * sequencing token (e.g. IEEE exception flags or trapping operations). */
 cmp eax,3
 ja fail_bad
 mov eax,r13d
 /* SSA node ID for this record, stored as a version-to-register map. */
 lea r10,[rip+r223_record_node]
 mov eax,[r10+rax*4]
 test eax,eax
 jz fail_bad
 cmp eax,[rip+r223_node_count]
 ja fail_bad
 mov r10,[rip+r227_arena]
 inc ecx
 mov [r10+rax*4],ecx
.L227_record_next:
 inc r13d
 jmp .L227_record_loop
.L227_commit:
 lea r10,[rip+reg_count]
 mov [r10+rbx*4],ebp
 lea r10,[rip+tagptr]
 mov rax,[rip+r227_fn_tags]
 mov [r10+rbx*8],rax
 mov r10,[rip+r227_tags_cursor]
 mov eax,ebp
 add r10,rax
 mov [rip+r227_tags_cursor],r10
.ifdef R227_NEGATIVE_LOWER_TEST
 /* Fault injection: a forged definition register must fail the independent
  * SSA -> Machine correspondence check before ELF publication. */
 mov eax,[rip+r223_fn_first]
 call rec_address
 mov word ptr [rax+1],65535
.endif
.ifdef R259_BAD_NODE_TEST
 /* Deliberately corrupt a once-verified remapping handle immediately
  * before the independent Machine correspondence audit. The audit must
  * diagnose it before the ELF file is opened; SIGSEGV is not acceptable. */
 lea r10,[rip+r223_record_node]
 mov dword ptr [r10],R223_MAX_NODES+1
.endif
 call r227_assert_lowered_fn
 inc dword ptr [rip+r227_lowered_functions]
.L227_done:
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 ret

/* Independent correspondence proof, run AFTER rewrites and BEFORE Machine
 * optimization. Every native operand must equal the physical virtual register
 * assigned to its verified reaching SSA definition. Check the SSA value tag
 * as well as each destination's allocation. Corrupted records fail before
 * opening an executable. */
r227_assert_lowered_fn:
 push r13
 push r14
 push r15
 xor r13d,r13d
.L227_assert_loop:
 cmp r13d,[rip+r223_fn_len]
 jae .L227_assert_done
 mov eax,[rip+r223_fn_first]
 add eax,r13d
 call rec_address
 mov r14,rax
 lea r10,[rip+r223_record_node]
 mov eax,[r10+r13*4]
 test eax,eax
 jz fail_bad
 cmp eax,[rip+r223_node_count]
 ja fail_bad             /* audit untrusted/modified SSA node handles */
 imul rax,rax,24
 mov r15,[rip+r223_nodes_ptr]
 add r15,rax
 movzx ecx,byte ptr [r14]
 cmp ecx,6
 je .L227_assert_ret
 movzx edx,word ptr [r14+1]
 lea r10,[rip+reg_count]
 cmp edx,[r10+rbx*4]
 jae fail_bad
 lea r10,[rip+tagptr]
 mov r10,[r10+rbx*8]
 movzx eax,byte ptr [r10+rdx]
 cmp al,byte ptr [r15+2]
 jne fail_bad
 mov eax,[rip+r223_fn_first]
 add eax,r13d
 cmp eax,[r15+8]
 jne fail_bad
 lea r11,[rip+r223_record_node]
 mov eax,[r11+r13*4]
 mov r11,[rip+r227_arena]
 mov eax,[r11+rax*4]
 test eax,eax
 jz fail_bad
 dec eax
 cmp ax,word ptr [r14+1]
 jne fail_bad
 lea r10,[rip+r227_kind]
 movzx ecx,byte ptr [r10+rcx]
 cmp ecx,1
 je .L227_assert_next
 cmp ecx,2
 je .L227_assert_unary
 xor edi,edi
 call r227_remap_operand
 cmp ax,word ptr [r14+3]
 jne fail_bad
 mov edi,1
 call r227_remap_operand
 cmp ax,word ptr [r14+5]
 jne fail_bad
 jmp .L227_assert_next
.L227_assert_unary:
 xor edi,edi
 call r227_remap_operand
 cmp ax,word ptr [r14+3]
 jne fail_bad
 jmp .L227_assert_next
.L227_assert_ret:
 xor edi,edi
 call r227_remap_operand
 cmp ax,word ptr [r14+1]
 jne fail_bad
.L227_assert_next:
 inc r13d
 jmp .L227_assert_loop
.L227_assert_done:
 pop r15
 pop r14
 pop r13
 ret

/* Input edi = normal operand ordinal. r15 points to verified SSA
 * instruction node, r227_arena stores (new Machine register + 1) for
 * every already-processed SSA parameter/instruction definition. */
r227_remap_operand:
 mov eax,[r15+12]
.L227_edge_search:
 test eax,eax
 jz fail_bad
 cmp eax,[rip+r223_edge_count]
 ja fail_bad
 imul rax,rax,12
 mov r11,[rip+r223_edges_ptr]
 add r11,rax
 cmp dword ptr [r11+4],edi
 je .L227_edge_valid
 mov eax,[r11+8]
 jmp .L227_edge_search
.L227_edge_valid:
 mov eax,[r11]
 test eax,eax
 jz fail_bad
 cmp eax,R223_MAX_NODES
 ja fail_bad
 mov r11,[rip+r227_arena]
 mov eax,[r11+rax*4]
 test eax,eax
 jz fail_bad /* SSA graph claims use before materialized def */
 dec eax
 cmp eax,65535
 jae fail_bad
 ret

.section .rodata
/* 0 unsupported/effectful; 1 scalar def, 2 unary, 3 binary, 4 ret. */
r227_kind:
 .byte 0,1,3,3,3,0,4,0,0,3,0,2,3,0,3,3
 .byte 3,3,3,3,3,3,3,3,3,0,3,3,3,3,3,3
 .byte 3,3,3,3,3,3,2,3,3,3,0,0,3,3,3,3
 .byte 3,3,3,3,0,0,0,2,2,3,3,3,0,2,0,0
 .byte 0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2
 .byte 2,2,2,2,2,2,2,2,2,3,2,2,3,2,2,2
 .byte 2,2,0,0,0,0,0,0,0,0

.section .bss
r227_arena: .skip 8
r227_fn_tags: .skip 8
r227_tags_cursor: .skip 8
r227_tags_end: .skip 8
r227_lowered_functions: .skip 4
