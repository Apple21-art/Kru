/* Conservative whole-memory SSA. Loads get a reaching memory version;
 * writes, ownership allocation/release, calls and raw syscalls advance
 * that version. Aliased slices share their parent's state automatically.
 * The separate effect chain still orders trapping reads, FP and I/O. */
.section .text
/* eax opcode -> eax 0 none, 1 read, 2 clobber. */
r228_memory_kind:
 cmp eax,5
 je .L228_mem_write
 cmp eax,52
 jb .L228_mem_none
 cmp eax,54
 ja .L228_mem_later
 cmp eax,53
 je .L228_mem_read
 jmp .L228_mem_write
.L228_mem_later:
 cmp eax,60
 jb .L228_mem_none
 cmp eax,60
 je .L228_mem_read
 cmp eax,62
 jb .L228_mem_none
 cmp eax,75
 ja .L228_mem_end
 cmp eax,63
 je .L228_mem_read
 cmp eax,68
 je .L228_mem_read
 cmp eax,69
 je .L228_mem_read
 cmp eax,75
 je .L228_mem_read
 jmp .L228_mem_write
.L228_mem_end:
 cmp eax,102
 jb .L228_mem_none
 cmp eax,105
 ja .L228_mem_none
 cmp eax,105
 je .L228_mem_read
.L228_mem_write:
 mov eax,2
 ret
.L228_mem_read:
 mov eax,1
 ret
.L228_mem_none:
 xor eax,eax
 ret

/* Independently verify memory use cardinality and version provenance.
 * The existing PHI predecessor and dominance checks already ran. */
r228_verify_memory_fn:
 push rbp
 push r12
 push r13
 push r14
 push r15
 mov eax,ebx
 shl eax,4
 lea r10,[rip+r223_dirs]
 mov r13d,[r10+rax+8]
 mov ebp,[r10+rax+12]
 add ebp,r13d
 xor r12d,r12d
.L228_mem_node:
 cmp r13d,ebp
 jae .L228_mem_proved
 imul rax,r13,24
 add rax,[rip+r223_nodes_ptr]
 mov r14,rax
 cmp byte ptr [r14],5
 je .L228_mem_root
 cmp byte ptr [r14],2
 je .L228_mem_instruction
 cmp byte ptr [r14],6
 jne .L228_mem_next
 mov r15d,[r14+12]
.L228_mem_phi_input:
 test r15d,r15d
 jz .L228_mem_next
 call r228_memory_edge
 jmp .L228_mem_phi_input
.L228_mem_root:
 cmp r13d,[rip+r228_memory_root]
 jne fail_bad
 inc r12d
 jmp .L228_mem_next
.L228_mem_instruction:
 movzx eax,byte ptr [r14+1]
 call r228_memory_kind
 mov r9d,eax
 xor r8d,r8d
 mov r15d,[r14+12]
.L228_mem_operand:
 test r15d,r15d
 jz .L228_mem_operands_end
 imul rax,r15,12
 add rax,[rip+r223_edges_ptr]
 cmp dword ptr [rax+4],R228_MEMORY_USE
 je .L228_mem_operand_found
 mov r15d,[rax+8]
 jmp .L228_mem_operand
.L228_mem_operand_found:
 inc r8d
 call r228_memory_edge
 jmp .L228_mem_operand
.L228_mem_operands_end:
 test r9d,r9d
 setnz al
 movzx eax,al
 cmp eax,r8d
 jne fail_bad
.L228_mem_next:
 inc r13d
 jmp .L228_mem_node
.L228_mem_proved:
 cmp r12d,1
 jne fail_bad
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 ret

/* r15 edge ID, advances r15 to the next edge. */
r228_memory_edge:
 imul rax,r15,12
 add rax,[rip+r223_edges_ptr]
 mov r15d,[rax+8]
.ifdef R228_NEGATIVE_MEMORY_TEST
 /* A sequencing token is not a reaching memory definition. */
 mov edx,[rip+r225_effect_root]
 mov [rax],edx
.endif
 mov eax,[rax]
 imul rax,rax,24
 add rax,[rip+r223_nodes_ptr]
 cmp byte ptr [rax],5
 je .L228_check_memory_reg
 cmp byte ptr [rax],6
 je .L228_check_memory_reg
 cmp byte ptr [rax],2
 jne fail_bad
 movzx eax,byte ptr [rax+1]
 call r228_memory_kind
 cmp eax,2
 jne fail_bad
 ret
.L228_check_memory_reg:
 cmp word ptr [rax+4],65535
 jne fail_bad
 ret

.section .bss
.p2align 2
r228_memory_root: .skip 4
