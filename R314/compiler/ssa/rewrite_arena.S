/* R84: transactional, checked growth of typed HIR before SSA construction.
 * The scratch arena owns a complete prospective record array; nothing in the
 * live HIR is changed until all capacity/type/edge preflights succeed. The
 * existing CFG, typed HIR, SSA and Machine verifiers are mandatory afterward.
 * The backend still has 511 nodes: this mechanism does NOT lift that limit.
 *
 * First client: 3*x or x*3 -> (x+x)+x, modulo the scalar width, using one
 * fresh typed virtual register and one newly inserted record. Only immediately
 * preceding, dominating literal-three producers qualify. In particular, no
 * explicit edge may enter the MUL directly and bypass its literal producer.
 * This is intentionally a small proven rewrite, not unchecked reordering of
 * effectful operations or general SSA use-def mutation.
 */
.text
rewrite_arena_three:
 cmp dword ptr [rip+rw_enabled],1
 jne .Lrw_done
 cmp dword ptr [rip+typed_mode],1
 jne .Lrw_done
 mov r12d,dword ptr [rip+nn]
.Lrw_scan:
 dec r12d
 js .Lrw_done
 mov eax,r12d
 call rec
 movzx eax,byte ptr [rdx]
 cmp eax,4
 je .Lrw_op32
 cmp eax,25
 je .Lrw_op64
 jmp .Lrw_scan
.Lrw_op32:
 mov dword ptr [rip+rw_add_opcode],15
 jmp .Lrw_op_found
.Lrw_op64:
 mov dword ptr [rip+rw_add_opcode],2
.Lrw_op_found:
 cmp dword ptr [rip+nn],511
 jae .Lrw_scan
 mov eax,dword ptr [rip+hir_size]
 add eax,8
 cmp eax,12600
 ja .Lrw_scan
 /* Identify owning function and the constant immediately before MUL. */
 xor r13d,r13d
.Lrw_owner:
 cmp r13d,dword ptr [rip+nf]
 jae .Lrw_scan
 lea rdx,[rip+fstart]
 mov eax,dword ptr [rdx+r13*4]
 cmp r12d,eax
 jb .Lrw_next_owner
 cmp r12d,eax
 je .Lrw_scan
 lea rdx,[rip+fend]
 cmp r12d,dword ptr [rdx+r13*4]
 jb .Lrw_owner_found
.Lrw_next_owner:
 inc r13d
 jmp .Lrw_owner
.Lrw_owner_found:
 mov eax,r12d
 call rec
 movzx eax,byte ptr [rdx+1]
 mov dword ptr [rip+rw_dest],eax
 movzx eax,byte ptr [rdx+2]
 mov dword ptr [rip+rw_x],eax
 movzx eax,byte ptr [rdx+3]
 mov dword ptr [rip+rw_factor],eax
 mov eax,r12d
 dec eax
 call rec
 cmp byte ptr [rdx],1             /* one-record, low-word CONST */
 jne .Lrw_scan
 cmp dword ptr [rdx+4],3
 jne .Lrw_scan
 movzx eax,byte ptr [rdx+1]
 cmp eax,dword ptr [rip+rw_factor]
 jne .Lrw_scan
 /* Check both argument widths, and seek an otherwise untyped vreg. */
 mov eax,r13d
 shl eax,8
 mov rdi,qword ptr [rip+typed_maps]
 add rdi,rax
 mov eax,dword ptr [rip+rw_dest]
 movzx r14d,byte ptr [rdi+rax]
 test r14d,r14d
 jz .Lrw_scan
 cmp dword ptr [rip+rw_add_opcode],15
 jne .Lrw_type64
 cmp r14d,1
 je .Lrw_type_ok
 cmp r14d,4
 jne .Lrw_scan
 jmp .Lrw_type_ok
.Lrw_type64:
 cmp r14d,2
 je .Lrw_type_ok
 cmp r14d,3
 jne .Lrw_scan
.Lrw_type_ok:
 mov eax,dword ptr [rip+rw_x]
 cmp byte ptr [rdi+rax],r14b
 jne .Lrw_scan
 mov eax,dword ptr [rip+rw_factor]
 cmp byte ptr [rdi+rax],r14b
 jne .Lrw_scan
 mov r15d,253
 lea rdx,[rip+argc]
 mov ebx,dword ptr [rdx+r13*4]
.Lrw_free:
 cmp r15d,ebx
 jb .Lrw_scan
 cmp byte ptr [rdi+r15],0
 je .Lrw_free_found
 dec r15d
 jmp .Lrw_free
.Lrw_free_found:
 mov dword ptr [rip+rw_temp],r15d
 /* A branch into the original MUL would bypass the CONST. Reject it. */
 lea rdx,[rip+fstart]
 mov r14d,dword ptr [rdx+r13*4]
 lea rdx,[rip+fend]
 mov r15d,dword ptr [rdx+r13*4]
.Lrw_edges:
 cmp r14d,r15d
 jae .Lrw_build
 mov eax,r14d
 call rec
 cmp byte ptr [rdx],7
 je .Lrw_check_target
 cmp byte ptr [rdx],8
 jne .Lrw_next_edge
.Lrw_check_target:
 cmp dword ptr [rdx+4],r12d
 je .Lrw_scan
.Lrw_next_edge:
 inc r14d
 jmp .Lrw_edges
 .Lrw_build:
 /* Prepare two complete wire records; commit path is shape-independent. */
 mov eax,r12d
 call rec
 mov rax,qword ptr [rdx]
 mov qword ptr [rip+rw_replace_record],rax
 mov eax,dword ptr [rip+rw_add_opcode]
 mov byte ptr [rip+rw_replace_record],al
 mov eax,dword ptr [rip+rw_temp]
 mov byte ptr [rip+rw_replace_record+2],al
 mov eax,dword ptr [rip+rw_x]
 mov byte ptr [rip+rw_replace_record+3],al
 mov qword ptr [rip+rw_insert_record],0
 mov eax,dword ptr [rip+rw_add_opcode]
 mov byte ptr [rip+rw_insert_record],al
 mov eax,dword ptr [rip+rw_temp]
 mov byte ptr [rip+rw_insert_record+1],al
 mov eax,dword ptr [rip+rw_x]
 mov byte ptr [rip+rw_insert_record+2],al
 mov byte ptr [rip+rw_insert_record+3],al
 call rw_insert_checked
 jmp .Lrw_scan

/* Reusable one-node insertion kernel. Inputs: r12d=old insertion index,
 * r13d=owner, rw_insert_record/rewrite_record, rw_temp/rw_dest tags.
 * Full prospective records live in rw_arena until the single commit point.
 * All old control edges and descriptors are relocated, and type witness
 * sidecar moves atomically with records. No runtime allocation/host calls. */
rw_insert_checked:
 cmp dword ptr [rip+nn],511
 jae fail
 mov eax,dword ptr [rip+hir_size]
 add eax,8
 cmp eax,12600
 ja fail
 cmp r12d,dword ptr [rip+nn]
 jae fail
 cmp r13d,dword ptr [rip+nf]
 jae fail
 lea rdx,[rip+fstart]
 cmp r12d,dword ptr [rdx+r13*4]
 jb fail
 lea rdx,[rip+fend]
 cmp r12d,dword ptr [rdx+r13*4]
 jae fail
 /* Arena: copy original records into a prospective +1 sequence. */
 lea rsi,[rip+hir]
 add rsi,qword ptr [rip+ioff]
 lea rdi,[rip+rw_arena]
 mov ecx,r12d
 rep movsq
 /* Slot at insertion point; original suffix moves forward one record. */
 mov rax,r12
 shl rax,3
 lea rdi,[rip+rw_arena]
 add rdi,rax
 mov rax,qword ptr [rip+rw_insert_record]
 mov qword ptr [rdi],rax
 lea rsi,[rip+hir]
 add rsi,qword ptr [rip+ioff]
 mov rax,r12
 shl rax,3
 add rsi,rax
 lea rdi,[rip+rw_arena]
 add rdi,rax
 add rdi,8
 mov ecx,dword ptr [rip+nn]
 sub ecx,r12d
 rep movsq
 /* Replace shifted node only in the arena, not in the live HIR. */
 lea rdx,[rip+rw_arena]
 mov eax,r12d
 inc eax
 shl eax,3
 add rdx,rax
 mov rax,qword ptr [rip+rw_replace_record]
 mov qword ptr [rdx],rax
 /* All old control-flow edges, including backedges. Edges to the original
  * MUL enter the freshly inserted ADD; higher target IDs shift by one. */
 xor r14d,r14d
.Lrw_targets:
 mov r15d,dword ptr [rip+nn]
 inc r15d
 cmp r14d,r15d
 jae .Lrw_commit
 cmp r14d,r12d
 je .Lrw_target_next
 mov eax,r14d
 shl eax,3
 lea rdx,[rip+rw_arena]
 add rdx,rax
 cmp byte ptr [rdx],7
 je .Lrw_target_check
 cmp byte ptr [rdx],8
 jne .Lrw_target_next
.Lrw_target_check:
 mov eax,dword ptr [rdx+4]
 cmp eax,r12d
 jbe .Lrw_target_next
 inc eax
 mov dword ptr [rdx+4],eax
.Lrw_target_next:
 inc r14d
 jmp .Lrw_targets
.Lrw_commit:
 /* Shift the complete typed sidecar once; old tags are never overwritten. */
 lea rsi,[rip+hir]
 add rsi,qword ptr [rip+ioff]
 mov eax,dword ptr [rip+nn]
 shl eax,3
 add rsi,rax
 mov ecx,dword ptr [rip+hir_size]
 mov rax,qword ptr [rip+ioff]
 mov edx,dword ptr [rip+nn]
 lea eax,[rax+rdx*8]
 sub ecx,eax
 lea rsi,[rsi+rcx-1]
 lea rdi,[rsi+8]
 std
 rep movsb
 cld
 /* Publish all records from the checked arena. */
 lea rdi,[rip+hir]
 add rdi,qword ptr [rip+ioff]
 lea rsi,[rip+rw_arena]
 mov ecx,dword ptr [rip+nn]
 inc ecx
 rep movsq
 inc dword ptr [rip+nn]
 add dword ptr [rip+hir_size],8
 lea rdx,[rip+hir]
 mov eax,dword ptr [rip+nn]
 mov dword ptr [rdx+12],eax
 /* Keep both cached descriptors and HIR descriptors in sync. */
 xor r14d,r14d
.Lrw_descriptors:
 cmp r14d,dword ptr [rip+nf]
 jae .Lrw_sidecar
 lea rdx,[rip+fstart]
 mov eax,dword ptr [rdx+r14*4]
 cmp eax,r12d
 jbe .Lrw_desc_end
 inc eax
 mov dword ptr [rdx+r14*4],eax
.Lrw_desc_end:
 lea rdx,[rip+fend]
 mov eax,dword ptr [rdx+r14*4]
 cmp eax,r12d
 jbe .Lrw_desc_next
 inc eax
 mov dword ptr [rdx+r14*4],eax
 lea rdx,[rip+hir+16]
 lea rdx,[rdx+r14*8]
 lea rsi,[rip+fstart]
 mov ecx,dword ptr [rsi+r14*4]
 mov word ptr [rdx],cx
 sub eax,ecx
 mov word ptr [rdx+2],ax
.Lrw_desc_next:
 inc r14d
 jmp .Lrw_descriptors
.Lrw_sidecar:
 mov eax,dword ptr [rip+nf]
 shl eax,3
 add eax,16
 mov ecx,dword ptr [rip+nn]
 lea eax,[rax+rcx*8]
 lea rdx,[rip+hir]
 add rdx,rax
 mov ecx,dword ptr [rip+nn]
 mov dword ptr [rdx+12],ecx
 lea rax,[rdx+16]
 mov qword ptr [rip+typed_returns],rax
 mov eax,dword ptr [rip+nf]
 add rax,qword ptr [rip+typed_returns]
 mov qword ptr [rip+typed_maps],rax
 mov eax,r13d
 shl eax,8
 add rax,qword ptr [rip+typed_maps]
 mov ecx,dword ptr [rip+rw_temp]
 mov edx,dword ptr [rip+rw_dest]
 mov dl,byte ptr [rax+rdx]   /* typed result tag, validated by caller */
 mov byte ptr [rax+rcx],dl
 /* The current scan descends; inserted at r12 and original moved to r12+1. */
 ret
.Lrw_done:
 ret
