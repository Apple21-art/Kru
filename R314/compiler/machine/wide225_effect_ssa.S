/* R225: conservative, native effect-order SSA verifier.
 * Enforces exactly one sequencing input for each instruction whose opcode
 * is not provably pure. Effect tokens occupy a reserved synthetic register
 * (65535), separate from source variables. An effect input has edge ordinal
 * 0xfffffffe. PHI predecessor verification is handled by r224_verify_fn.
 * This verifier executes in the freestanding production compiler.
 */
.section .text
r225_verify_fn:
 push rbp
 push r12
 push r13
 push r14
 push r15
 mov eax,ebx
 shl eax,4
 lea r10,[rip+r223_dirs]
 add r10,rax
 mov r13d,[r10+8]
 mov ebp,[r10+12]
 add ebp,r13d
 mov dword ptr [rip+r225_root_seen],0 /* exactly one root per function */
.L225_v_node:
 cmp r13d,ebp
 jae .L225_v_done
 imul rax,r13,24
 mov r14,[rip+r223_nodes_ptr]
 add r14,rax
 cmp byte ptr [r14],4
 jne .L225_v_instr
 inc dword ptr [rip+r225_root_seen]
 cmp dword ptr [rip+r225_root_seen],1
 jne fail_bad
 cmp word ptr [r14+4],65535
 jne fail_bad
 cmp dword ptr [r14+8],-1
 jne fail_bad
 cmp byte ptr [r14+2],0
 jne fail_bad
 cmp dword ptr [r14+16],0
 jne fail_bad
 jmp .L225_v_next
.L225_v_instr:
 cmp byte ptr [r14],3
 jne .L225_v_maybe_instruction
 cmp word ptr [r14+4],65535
 jne .L225_v_next
 cmp byte ptr [r14+2],0
 jne fail_bad
 jmp .L225_v_next
.L225_v_maybe_instruction:
 cmp byte ptr [r14],2
 jne .L225_v_next
 movzx eax,byte ptr [r14+1]
 call r225_is_effectful
 mov r12d,eax                 /* 1 if opcode requires effect input */
 xor r9d,r9d                  /* number of effect dependency edges */
 xor r8d,r8d                  /* number of all edges visited */
 mov r15d,[r14+12]
.L225_v_edges:
 test r15d,r15d
 jz .L225_v_edges_done
 cmp r15d,[rip+r223_edge_count]
 ja fail_bad
 inc r8d
 cmp r8d,[r14+16]
 ja fail_bad
 imul rax,r15,12
 mov r11,[rip+r223_edges_ptr]
 add r11,rax
 cmp dword ptr [r11+4],0xfffffffe
 jne .L225_v_edge_next
.ifdef R225_NEGATIVE_EFFECT_TEST
 /* Intentional test-only corruption. The native verifier must fail closed
  * before any exported SSA or ELF file is published. */
 mov dword ptr [r11],0
.endif
 inc r9d
 cmp r9d,1
 ja fail_bad
 mov eax,[r11]
 test eax,eax
 jz fail_bad
 cmp eax,[rip+r223_node_count]
 ja fail_bad
 imul rax,rax,24
 mov r10,[rip+r223_nodes_ptr]
 add r10,rax
 movzx eax,word ptr [r10+6]
 cmp eax,ebx
 jne fail_bad
 cmp byte ptr [r10],4
 je .L225_v_is_root
 cmp byte ptr [r10],3
 je .L225_v_is_phi
 cmp byte ptr [r10],2
 jne fail_bad
 movzx eax,byte ptr [r10+1]
 /* Preserve R12 and R9: classifier only writes EAX. */
 call r225_is_effectful
 test eax,eax
 jz fail_bad
 jmp .L225_v_edge_next
.L225_v_is_root:
 cmp word ptr [r10+4],65535
 jne fail_bad
 jmp .L225_v_edge_next
.L225_v_is_phi:
 cmp word ptr [r10+4],65535
 jne fail_bad
 cmp byte ptr [r10+2],0
 jne fail_bad
.L225_v_edge_next:
 mov r15d,[r11+8]
 jmp .L225_v_edges
.L225_v_edges_done:
 cmp r8d,[r14+16]
 jne fail_bad
 cmp r9d,r12d
 jne fail_bad
.L225_v_next:
 inc r13d
 jmp .L225_v_node
.L225_v_done:
 /* Ensure exactly one root in the function and prove that its ID is
  * the one used by the forward SSA constructor. */
 cmp dword ptr [rip+r225_root_seen],1
 jne fail_bad
 mov eax,[rip+r225_effect_root]
 test eax,eax
 jz fail_bad
 imul rax,rax,24
 mov r10,[rip+r223_nodes_ptr]
 add r10,rax
 cmp byte ptr [r10],4
 jne fail_bad
 cmp word ptr [r10+6],bx
 jne fail_bad
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 ret

.section .bss
.p2align 4
r225_root_seen: .skip 4
