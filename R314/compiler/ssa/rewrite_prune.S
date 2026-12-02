/* R85/R88: optional, transactional typed-HIR deletion and record reclamation.
 * The caller may delete only a classified pure producer whose destination has no
 * syntactic reads anywhere in its owning function. The deliberately broad
 * use scan includes unreachable instructions and all call arguments: it is
 * conservative under arbitrary CFG edges and register reuse.
 *
 * We relocate branch targets, function intervals, and the complete typed
 * witness without changing the eight-byte record encoding. Every result
 * still goes through canonical SSA construction and its verifiers.
 */
.text
rw_prune_unused_constants:
 cmp dword ptr [rip+rw_prune_enabled],1
 jne .Lrp_finished
 cmp dword ptr [rip+typed_mode],1
 jne .Lrp_finished
 mov r13d,dword ptr [rip+nf]
.Lrp_fn:
 dec r13d
 js .Lrp_finished
 lea rdx,[rip+fend]
 mov r12d,dword ptr [rdx+r13*4]
.Lrp_node:
 dec r12d
 lea rdx,[rip+fstart]
 cmp r12d,dword ptr [rdx+r13*4]
 jl .Lrp_fn
 call rw_is_dead_pure
 test eax,eax
 jz .Lrp_node
 call rw_delete_checked
 jmp .Lrp_node
.Lrp_finished:
 ret

/* Inputs r12d=record, r13d=owner. EAX=1 iff a pure producer's destination
 * has zero syntactic reads in the whole owner. Preserves r12 and r13.
 * Unknown opcodes always reject, never infer a read-free instruction. */
rw_is_dead_pure:
 mov eax,r12d
 call rec
 cmp byte ptr [rdx],1
 je .Lrp_candidate
 cmp byte ptr [rdx],24
 je .Lrp_candidate
 cmp byte ptr [rdx],11
 je .Lrp_candidate
 /* R88: explicit effect classification. The complete source program has
  * already passed validation. Arithmetic here is modular or comparison,
  * never a trap. Divide/remainder, shifts, calls and unknown opcodes are
  * deliberately excluded; the value must still have no syntactic readers. */
 cmp dword ptr [rip+rw_effects_enabled],1
 jne .Lrp_no
 movzx eax,byte ptr [rdx]
 cmp eax,60
 je .Lrp_candidate
 cmp eax,2
 jb .Lrp_no
 cmp eax,4
 jbe .Lrp_candidate
 cmp eax,9
 je .Lrp_candidate
 cmp eax,12
 je .Lrp_candidate
 cmp eax,14
 jb .Lrp_no
 cmp eax,16
 jbe .Lrp_candidate
 cmp eax,19
 jb .Lrp_no
 cmp eax,21
 jbe .Lrp_candidate
 cmp eax,25
 jb .Lrp_no
 cmp eax,29
 jbe .Lrp_candidate
 cmp eax,34
 je .Lrp_candidate
 jmp .Lrp_no
.Lrp_candidate:
 movzx ebx,byte ptr [rdx+1]
 lea rdx,[rip+fstart]
 mov r14d,dword ptr [rdx+r13*4]
 lea rdx,[rip+fend]
 mov r15d,dword ptr [rdx+r13*4]
.Lrp_use_loop:
 cmp r14d,r15d
 jae .Lrp_yes
 mov eax,r14d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,60
 je .Lrp_bin
 cmp ecx,1
 je .Lrp_next
 cmp ecx,24
 je .Lrp_next
 cmp ecx,2
 jb .Lrp_no
 cmp ecx,4
 jbe .Lrp_bin
 cmp ecx,5
 je .Lrp_call
 cmp ecx,6
 je .Lrp_ret
 cmp ecx,7
 je .Lrp_next
 cmp ecx,8
 je .Lrp_cond
 cmp ecx,9
 je .Lrp_bin
 cmp ecx,11
 je .Lrp_mov
 cmp ecx,12
 je .Lrp_bin
 cmp ecx,14
 jb .Lrp_no
 cmp ecx,23
 jbe .Lrp_bin
 cmp ecx,25
 jb .Lrp_no
 cmp ecx,38
 jbe .Lrp_bin
 jmp .Lrp_no
.Lrp_bin:
 movzx eax,byte ptr [rdx+2]
 cmp eax,ebx
 je .Lrp_no
 movzx eax,byte ptr [rdx+3]
 cmp eax,ebx
 je .Lrp_no
 jmp .Lrp_next
.Lrp_mov:
 movzx eax,byte ptr [rdx+2]
 cmp eax,ebx
 je .Lrp_no
 jmp .Lrp_next
.Lrp_ret:
 movzx eax,byte ptr [rdx+1]
 cmp eax,ebx
 je .Lrp_no
 jmp .Lrp_next
.Lrp_cond:
 movzx eax,byte ptr [rdx+2]
 cmp eax,ebx
 je .Lrp_no
 jmp .Lrp_next
.Lrp_call:
 /* CALL encodes an argument register interval [base,base+arity). */
 movzx eax,byte ptr [rdx+3]
 cmp ebx,eax
 jb .Lrp_next
 add eax,dword ptr [rdx+4]
 cmp ebx,eax
 jb .Lrp_no
.Lrp_next:
 inc r14d
 jmp .Lrp_use_loop
.Lrp_yes:
 mov eax,1
 ret
.Lrp_no:
 xor eax,eax
 ret

/* Checked deletion of one dead, pure HIR node. No side effects before the
 * staged records and all relocated edges have been prepared. As with R84,
 * the validated type sidecar moves in one bulk copy at publish time. */
rw_delete_checked:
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
 /* Check the liveness obligation again in the reusable API. */
 call rw_is_dead_pure
 test eax,eax
 jz fail
 /* Stage prefix and suffix, omitting the deleted node. */
 lea rsi,[rip+hir]
 add rsi,qword ptr [rip+ioff]
 lea rdi,[rip+rw_arena]
 mov ecx,r12d
 rep movsq
 lea rsi,[rip+hir]
 add rsi,qword ptr [rip+ioff]
 lea rsi,[rsi+r12*8+8]
 lea rdi,[rip+rw_arena]
 lea rdi,[rdi+r12*8]
 mov ecx,dword ptr [rip+nn]
 sub ecx,r12d
 dec ecx
 rep movsq
 /* Remap target >= removed record. An edge *to* the removed pure
  * instruction now enters its fallthrough successor at the same index. */
 xor r14d,r14d
.Lrp_edges:
 mov r15d,dword ptr [rip+nn]
 dec r15d
 cmp r14d,r15d
 jae .Lrp_publish
 lea rdx,[rip+rw_arena]
 lea rdx,[rdx+r14*8]
 cmp byte ptr [rdx],7
 je .Lrp_edge
 cmp byte ptr [rdx],8
 jne .Lrp_edge_next
.Lrp_edge:
 mov eax,dword ptr [rdx+4]
 cmp eax,r12d
 jbe .Lrp_edge_next
 dec eax
 mov dword ptr [rdx+4],eax
.Lrp_edge_next:
 inc r14d
 jmp .Lrp_edges
.Lrp_publish:
 /* Sidecar shifts 8 bytes toward the beginning, with no overlapping
  * forward-copy hazard. Copying the original suffix includes KRTYP059. */
 lea rsi,[rip+hir]
 add rsi,qword ptr [rip+ioff]
 mov eax,dword ptr [rip+nn]
 lea rsi,[rsi+rax*8]
 lea rdi,[rsi-8]
 mov ecx,dword ptr [rip+hir_size]
 mov eax,dword ptr [rip+nn]
 shl eax,3
 add eax,dword ptr [rip+ioff]
 sub ecx,eax
 rep movsb
 lea rdi,[rip+hir]
 add rdi,qword ptr [rip+ioff]
 lea rsi,[rip+rw_arena]
 mov ecx,dword ptr [rip+nn]
 dec ecx
 rep movsq
 dec dword ptr [rip+nn]
 sub dword ptr [rip+hir_size],8
 lea rdx,[rip+hir]
 mov eax,dword ptr [rip+nn]
 mov dword ptr [rdx+12],eax
 xor r14d,r14d
.Lrp_desc:
 cmp r14d,dword ptr [rip+nf]
 jae .Lrp_witness
 lea rdx,[rip+fstart]
 mov eax,dword ptr [rdx+r14*4]
 cmp eax,r12d
 jbe .Lrp_desc_end
 dec eax
 mov dword ptr [rdx+r14*4],eax
.Lrp_desc_end:
 lea rdx,[rip+fend]
 mov eax,dword ptr [rdx+r14*4]
 cmp eax,r12d
 jbe .Lrp_desc_write
 dec eax
 mov dword ptr [rdx+r14*4],eax
.Lrp_desc_write:
 lea rdx,[rip+hir+16]
 lea rdx,[rdx+r14*8]
 lea rsi,[rip+fstart]
 mov ecx,dword ptr [rsi+r14*4]
 mov word ptr [rdx],cx
 sub eax,ecx
 mov word ptr [rdx+2],ax
 inc r14d
 jmp .Lrp_desc
.Lrp_witness:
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
 ret
