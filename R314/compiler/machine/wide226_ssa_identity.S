/* R226 SSA value-identity optimization. Only proven identical SSA versions,
 * never merely equal source register numbers, may justify these rewrites.
 * Opcodes: SUB64 3, EQ64 9, LT32 12, EQ32 14, SUB32 16, XOR32 20.
 *
 * x-x == 0, x^x == 0, x<x == false, x==x == true for modular integers.
 * No memory, ownership, f64, trapping op, or effect token is speculated.
 * Executes after CFG/dominator/type/effect proof, before Machine optimization.
 */
.section .text
r226_identity_fn:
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
.L226_id_node:
 cmp r13d,ebp
 jae .L226_id_done
 imul rax,r13,24
 mov r14,[rip+r223_nodes_ptr]
 add r14,rax
 cmp byte ptr [r14],2
 jne .L226_id_next
 movzx r15d,byte ptr [r14+1]
 cmp r15d,3
 je .L226_id_zero
 cmp r15d,9
 je .L226_id_one
 cmp r15d,12
 je .L226_id_zero
 cmp r15d,14
 je .L226_id_one
 cmp r15d,16
 je .L226_id_zero
 cmp r15d,20
 jne .L226_id_next
.L226_id_zero:
 xor r12d,r12d
 jmp .L226_id_edges
.L226_id_one:
 mov r12d,1
.L226_id_edges:
 /* Exactly two scalar uses. PHI and effect operands cannot masquerade as
  * normal arithmetic inputs. The builder serializes ordinal 0, 1. */
 cmp dword ptr [r14+16],2
 jne .L226_id_next
 call r226_identity_proof
 jnc .L226_id_next
 /* SSA identity is proved. Use the source's real typed record. */
 mov eax,[r14+8]
 cmp eax,[rip+nr]
 jae fail_bad
 push r12
 mov r12,[rip+r226_input_ptr]
 call rec_address
 pop r12
 cmp byte ptr [rax],r15b
 jne .L226_id_next  /* earlier R224 constant pass already rewrote it */
 mov byte ptr [rax],1
 mov dword ptr [rax+3],0
 mov dword ptr [rax+7],r12d
 inc dword ptr [rip+r226_identity_count]
.L226_id_next:
 inc r13d
 jmp .L226_id_node
.L226_id_done:
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 ret

/* r14 points to a two-operand integer instruction. CF=1 proves that the
 * operands denote the same value, even when their SSA IDs differ. */
r226_identity_proof:
 mov eax,[r14+12]
 test eax,eax
 jz .L226_identity_no
 cmp eax,[rip+r223_edge_count]
 ja .L226_identity_no
 imul rax,rax,12
 mov r11,[rip+r223_edges_ptr]
 add r11,rax
 cmp dword ptr [r11+4],0
 jne .L226_identity_no
 mov edi,[r11]
 test edi,edi
 jz .L226_identity_no
 cmp edi,[rip+r223_node_count]
 ja .L226_identity_no
 mov eax,[r11+8]
 test eax,eax
 jz .L226_identity_no
 cmp eax,[rip+r223_edge_count]
 ja .L226_identity_no
 imul rax,rax,12
 mov r11,[rip+r223_edges_ptr]
 add r11,rax
 cmp dword ptr [r11+4],1
 jne .L226_identity_no
 cmp dword ptr [r11],edi
 je .L226_id_equal
 /* Different SSA nodes may nevertheless be the same value through
  * typed COPY instructions or a PHI whose incoming identities agree.
  * Resolve both, conservatively, with bounded recursive canonicalization. */
 mov [rip+r226_id_first],edi
 mov eax,[r11]
 mov [rip+r226_id_second],eax
 push r11
 mov edi,[rip+r226_id_first]
 xor edx,edx
 mov dword ptr [rip+r226_id_budget],256
 call r226_identity_canon
 mov [rip+r226_id_candidate],eax
 mov edi,[rip+r226_id_second]
 xor edx,edx
 mov dword ptr [rip+r226_id_budget],256
 call r226_identity_canon
 pop r11
 cmp eax,[rip+r226_id_candidate]
 jne .L226_identity_no
.L226_id_equal:
 cmp dword ptr [r11+8],0
 jne .L226_identity_no
 stc
 ret
.L226_identity_no:
 clc
 ret
/* edi = SSA node ID, edx = recursion depth. Returns an SSA ID that
 * denotes exactly the same scalar value. A bounded fallback always returns
 * the input itself; it never guesses when a PHI has differing inputs.
 */
r226_identity_canon:
 push rbp
 push r12
 push r13
 push r14
 push r15
 mov r15d,edi
 test edi,edi
 jz .L226_can_fallback
 cmp edi,[rip+r223_node_count]
 ja .L226_can_fallback
 /* Semantic equivalence of an already proven canonical SSA ID is stable
  * within this verified, immutable input graph, including PHI joins. */
 cmp dword ptr [rip+r253_id_cache_enabled],0
 je .L253_id_uncached
 mov r10,[rip+r228_live_queue]
 mov eax,[r10+r15*4]
 test eax,eax
 jnz .L226_can_finish
.L253_id_uncached:
 cmp edx,16
 ja .L226_can_fallback
 sub dword ptr [rip+r226_id_budget],1
 jbe .L226_can_fallback
 imul rax,rdi,24
 mov r12,[rip+r223_nodes_ptr]
 add r12,rax
 cmp byte ptr [r12],2
 je .L226_can_instruction
 cmp byte ptr [r12],3
 je .L226_can_phi
 jmp .L226_can_fallback
.L226_can_instruction:
 cmp byte ptr [r12+1],11 /* canonical typed copy */
 jne .L226_can_fallback
 cmp dword ptr [r12+16],1
 jne .L226_can_fallback
 mov eax,[r12+12]
 test eax,eax
 jz .L226_can_fallback
 imul rax,rax,12
 mov r13,[rip+r223_edges_ptr]
 add r13,rax
 cmp dword ptr [r13+4],0
 jne .L226_can_fallback
 mov edi,[r13]
 cmp edi,r15d
 je .L226_can_fallback
 inc edx
 call r226_identity_canon
 jmp .L226_can_finish
.L226_can_phi:
 cmp word ptr [r12+4],65535 /* effect token: not a scalar */
 je .L226_can_fallback
 cmp dword ptr [r12+16],2
 jb .L226_can_fallback
 mov r13d,[r12+12]
 xor r14d,r14d
 xor ebp,ebp
.L226_can_phi_loop:
 test r13d,r13d
 jz .L226_can_phi_complete
 cmp ebp,[r12+16]
 jae .L226_can_fallback
 cmp r13d,[rip+r223_edge_count]
 ja .L226_can_fallback
 imul rax,r13,12
 mov r11,[rip+r223_edges_ptr]
 add r11,rax
 mov edi,[r11]
 push r11
 push rdx
 inc edx
 call r226_identity_canon
 pop rdx
 pop r11
 test eax,eax
 jz .L226_can_fallback
 test ebp,ebp
 jz .L226_can_phi_seed
 cmp eax,r14d
 jne .L226_can_fallback
 jmp .L226_can_phi_next
.L226_can_phi_seed:
 mov r14d,eax
.L226_can_phi_next:
 inc ebp
 mov r13d,[r11+8]
 jmp .L226_can_phi_loop
.L226_can_phi_complete:
 cmp ebp,[r12+16]
 jne .L226_can_fallback
 mov eax,r14d
 jmp .L226_can_finish
.L226_can_fallback:
 mov eax,r15d
.L226_can_finish:
 /* Even a budget-limited fallback equals its source node; caching a
  * conservative identity can at worst suppress later optimization. */
 cmp dword ptr [rip+r253_id_cache_enabled],0
 je .L253_id_no_store
 test r15d,r15d
 jz .L253_id_no_store
 cmp r15d,[rip+r223_node_count]
 ja .L253_id_no_store
 mov r10,[rip+r228_live_queue]
 mov [r10+r15*4],eax
.L253_id_no_store:
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 ret

.section .bss
r226_identity_count: .skip 4
r226_id_first: .skip 4
r226_id_second: .skip 4
r226_id_candidate: .skip 4
r226_id_budget: .skip 4
