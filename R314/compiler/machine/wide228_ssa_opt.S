/* SSA value optimization. Only integer identities and operations already
 * proven pure may be folded or dropped. Branches, calls, buffer operations,
 * traps and floating-point environment changes remain ordering roots. */
.section .text
r228_optimize_fn:
 /* R253: reuse the liveness worklist as a temporary u32 canonical-ID
  * memo during constant/identity folding. This avoids the same PHI/COPY
  * proof being recursively repeated at each later SSA use. The cache is
  * cleared per function and disabled before the liveness walk takes over. */
 /* Function ranges are disjoint in the SSA arena. Touch only this
  * function's IDs, not the entire ever-grown multi-function graph. */
 mov edx,ebx
 shl edx,4
 lea r10,[rip+r223_dirs]
 mov eax,[r10+rdx+8]          /* first SSA node of this function */
 mov ecx,[r10+rdx+12]        /* nodes belonging to this function */
 mov rdi,[rip+r228_live_queue]
 lea rdi,[rdi+rax*4]
 xor eax,eax
 rep stosd
 mov dword ptr [rip+r253_id_cache_enabled],1
 push rbp
 push r13
 push r14
 push r15
 mov eax,ebx
 shl eax,4
 lea r10,[rip+r223_dirs]
 mov r13d,[r10+rax+8]
 mov ebp,[r10+rax+12]
 add ebp,r13d
 mov r15d,r13d
.L228_find_folds:
 cmp r13d,ebp
 jae .L228_live_roots
 imul rax,r13,24
 add rax,[rip+r223_nodes_ptr]
 mov r14,rax
 /* Internal flags use the spare byte of each arena node. */
 mov byte ptr [r14+3],0
 cmp byte ptr [r14],2
 jne .L228_next_fold
 movzx eax,byte ptr [r14+1]
 call r225_is_effectful
 test eax,eax
 jnz .L228_next_fold
 movzx esi,byte ptr [r14+2]
 sub esi,1
 cmp esi,3
 ja .L228_next_fold
 inc esi
 movzx eax,byte ptr [r14+1]
 cmp eax,1
 je .L228_next_fold
 cmp eax,25
 je .L228_next_fold
 cmp dword ptr [r14+16],2
 jne .L228_try_ssa_constant
 cmp eax,3
 je .L228_identity_zero
 cmp eax,9
 je .L228_identity_one
 cmp eax,12
 je .L228_identity_zero
 cmp eax,14
 je .L228_identity_one
 cmp eax,16
 je .L228_identity_zero
 cmp eax,20
 jne .L228_try_ssa_constant
.L228_identity_zero:
 mov r10d,0
 jmp .L228_test_ssa_identity
.L228_identity_one:
 mov r10d,1
.L228_test_ssa_identity:
 push r10
 call r226_identity_proof
 pop rax
 jc .L228_mark_constant
.L228_try_ssa_constant:
 movzx esi,byte ptr [r14+2]
 mov edi,r13d
 xor edx,edx
 mov dword ptr [rip+r224_visit_budget],256
 call r224_eval_constant
 jnc .L228_next_fold
 cmp byte ptr [r14+2],2
 je .L228_check_const_range
 cmp byte ptr [r14+2],3
 jne .L228_mark_constant
.L228_check_const_range:
 movsxd rdx,eax
 cmp rax,rdx
 jne .L228_next_fold
.L228_mark_constant:
 mov byte ptr [r14+3],1
 mov [r14+20],eax         /* tail link is unused after construction */
.L228_next_fold:
 inc r13d
 jmp .L228_find_folds

.L228_live_roots:
 mov dword ptr [rip+r253_id_cache_enabled],0
 /* Queue each live node at most once. */
 mov qword ptr [rip+r228_live_tail],0
 mov r13d,r15d
.L228_root_loop:
 cmp r13d,ebp
 jae .L228_walk_live
 imul rax,r13,24
 add rax,[rip+r223_nodes_ptr]
 cmp byte ptr [rax],1
 je .L228_root
 cmp byte ptr [rax],2
 jne .L228_next_root
 movzx eax,byte ptr [rax+1]
 call r225_is_effectful
 test eax,eax
 jz .L228_next_root
.L228_root:
 mov eax,r13d
 call r228_mark_live
.L228_next_root:
 inc r13d
 jmp .L228_root_loop
.L228_walk_live:
 mov rax,[rip+r228_live_tail]
 test rax,rax
 jz .L228_opt_done
 dec rax
 mov [rip+r228_live_tail],rax
 mov r10,[rip+r228_live_queue]
 mov eax,[r10+rax*4]
 imul rax,rax,24
 add rax,[rip+r223_nodes_ptr]
 test byte ptr [rax+3],1
 jnz .L228_walk_live       /* a folded value no longer consumes operands */
 mov r13d,[rax+12]
.L228_live_edges:
 test r13d,r13d
 jz .L228_walk_live
 imul rax,r13,12
 add rax,[rip+r223_edges_ptr]
 mov r13d,[rax+8]
 mov eax,[rax]
 call r228_mark_live
 jmp .L228_live_edges
.L228_opt_done:
 pop r15
 pop r14
 pop r13
 pop rbp
 ret

r228_mark_live:
 imul r10,rax,24
 add r10,[rip+r223_nodes_ptr]
 test byte ptr [r10+3],2
 jnz .L228_live_marked
 or byte ptr [r10+3],2
 mov rdx,[rip+r228_live_tail]
 cmp rdx,R223_MAX_NODES
 jae fail_bad
 mov r10,[rip+r228_live_queue]
 mov [r10+rdx*4],eax
 inc qword ptr [rip+r228_live_tail]
.L228_live_marked:
 ret

.section .bss
.p2align 3
r228_live_tail: .skip 8
r228_live_queue: .skip 8
r253_id_cache_enabled: .skip 4
