/* Capacity-only typed SSA lowering. An ordinary value may share a home
 * only if every use follows its definition in the same basic block, and
 * no PHI takes it as an incoming value. Parameters, PHIs and other live
 * ranges occupy permanently distinct slots. Edge and call staging stay
 * above the entire assignment. No input validation is bypassed. */
.section .text
r312_block_slots:
 mov byte ptr [rip+r312_block_mode],1
 cmp dword ptr [rip+typed_mode],0
 je fail_machine_register_capacity
 lea rdi,[rip+r312_leader]
 mov ecx,128
 xor eax,eax
 rep stosd
 lea rdi,[rip+r312_pinned]
 mov ecx,128
 rep stosd
 lea rdi,[rip+r309_last]
 mov ecx,512
 rep stosd
 mov ebx,[rip+lo]
.L312_leaders:
 cmp ebx,[rip+hi]
 jae .L312_phi_init
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+rbx],0
 je .L312_next_leader
 imul eax,ebx,96
 lea rdx,[rip+records]
 add rdx,rax
 mov eax,[rdx+4]
 cmp eax,40
 jb .L312_scalar
 cmp eax,42
 jbe fail_machine_register_capacity
.L312_scalar:
 cmp eax,7
 je .L312_split
 cmp eax,8
 jne .L312_next_leader
.L312_split:
 mov ecx,[rdx+20]
 lea rdx,[rip+r312_leader]
 mov byte ptr [rdx+rcx],1
 mov byte ptr [rdx+rbx+1],1
.L312_next_leader:
 inc ebx
 jmp .L312_leaders
.L312_phi_init:
 /* Rebuild types and vmap for this function alone. Parameter homes were
    already installed in low_params. Calls and edge copies see original tags. */
 mov r13d,[rip+lf]
 mov eax,r13d
 shl eax,8
 lea r9,[rip+machtypes]
 add r9,rax
 lea rdx,[rip+argc]
 mov r12d,[rdx+r13*4]
 mov [rip+nv],r12d
 lea rdi,[r9+r12]
 mov ecx,256
 sub ecx,r12d
 xor eax,eax
 rep stosb
 xor ebx,ebx
.L312_phi:
 cmp ebx,[rip+np]
 jae .L312_blocks_init
 lea rdx,[rip+pnode]
 mov r14d,[rdx+rbx*4]
 cmp r14d,[rip+lo]
 jb .L312_phi_next
 cmp r14d,[rip+hi]
 jae .L312_phi_next
 lea eax,[rbx+2048]
 call resolve
 lea ecx,[rbx+2048]
 cmp eax,ecx
 jne .L312_phi_next
 cmp dword ptr [rip+sd_enabled],1
 jne .L312_phi_keep
 lea rdx,[rip+sd_live]
 cmp byte ptr [rdx+rax],0
 je .L312_phi_next
.L312_phi_keep:
 lea rdx,[rip+r312_leader]
 mov byte ptr [rdx+r14],1
 lea rdx,[rip+pvar]
 mov ecx,[rdx+rbx*4]
 call .L312_type
 call .L312_new_slot
 lea rdx,[rip+vmap]
 mov [rdx+rbx*4+8192],eax
 mov eax,ebx
 shl eax,11
 lea r15,[rip+pval]
 add r15,rax
 xor esi,esi
.L312_phi_input:
 mov eax,[r15+rsi*4]
 test eax,eax
 jz .L312_phi_input_next
 call resolve
 cmp eax,1024
 jae .L312_phi_input_next
 dec eax
 cmp eax,[rip+lo]
 jb fail_machine_register_capacity
 cmp eax,[rip+hi]
 jae fail_machine_register_capacity
 lea rdx,[rip+r312_pinned]
 mov byte ptr [rdx+rax],1
.L312_phi_input_next:
 inc esi
 cmp esi,512
 jb .L312_phi_input
.L312_phi_next:
 inc ebx
 jmp .L312_phi
.L312_blocks_init:
 mov ebx,[rip+lo]
 mov ecx,ebx
 lea rdx,[rip+r312_leader]
 lea rdi,[rip+r312_block]
.L312_blocks:
 cmp ebx,[rip+hi]
 jae .L312_use_init
 cmp byte ptr [rdx+rbx],0
 cmovne ecx,ebx
 mov [rdi+rbx*4],ecx
 inc ebx
 jmp .L312_blocks
.L312_use_init:
 mov ebx,[rip+lo]
.L312_uses:
 cmp ebx,[rip+hi]
 jae .L312_assign_init
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+rbx],0
 je .L312_use_next
 imul eax,ebx,96
 lea r14,[rip+records]
 add r14,rax
 mov r15d,[r14+4]
 cmp r15d,1
 je .L312_use_next
 cmp r15d,24
 je .L312_use_next
 cmp r15d,7
 je .L312_use_next
 cmp r15d,5
 je .L312_call
 mov eax,[r14+12]
 call .L312_use
 cmp r15d,6
 je .L312_use_next
 cmp r15d,8
 je .L312_use_next
 cmp r15d,11
 je .L312_use_next
 mov eax,[r14+16]
 call .L312_use
 jmp .L312_use_next
.L312_call:
 xor esi,esi
.L312_call_arg:
 cmp esi,[r14+24]
 jae .L312_use_next
 mov eax,[r14+rsi*4+32]
 call .L312_use
 inc esi
 jmp .L312_call_arg
.L312_use_next:
 inc ebx
 jmp .L312_uses
.L312_use:
 call resolve
 cmp eax,1024
 jae .L312_use_done
 dec eax
 cmp eax,[rip+lo]
 jb fail_machine_register_capacity
 cmp eax,[rip+hi]
 jae fail_machine_register_capacity
 cmp eax,ebx
 jae .L312_escapes
 lea rdx,[rip+r312_block]
 mov ecx,[rdx+rax*4]
 cmp ecx,[rdx+rbx*4]
 jne .L312_escapes
 lea rdx,[rip+r309_last]
 mov [rdx+rax*4],ebx
 ret
.L312_escapes:
 lea rdx,[rip+r312_pinned]
 mov byte ptr [rdx+rax],1
.L312_use_done:
 ret
.L312_assign_init:
 mov r15d,1                       /* reserve escaping definitions first */
.L312_pass:
 mov ebx,[rip+lo]
.L312_def:
 cmp ebx,[rip+hi]
 jae .L312_pass_done
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+rbx],0
 je .L312_def_next
 lea rdx,[rip+node_dst]
 movzx ecx,byte ptr [rdx+rbx]
 cmp ecx,255
 je .L312_def_next
 lea rdx,[rip+r312_pinned]
 cmp byte ptr [rdx+rbx],r15b
 jne .L312_def_next
 call .L312_type
 test r15d,r15d
 jnz .L312_def_new
 mov eax,r12d
 lea rdi,[rip+r309_busy]
.L312_available:
 cmp eax,[rip+nv]
 jae .L312_def_new
 cmp [r9+rax],r8b
 jne .L312_another
 cmp [rdi+rax*4],ebx
 jb .L312_def_store
.L312_another:
 inc eax
 jmp .L312_available
.L312_def_new:
 call .L312_new_slot
.L312_def_store:
 lea rdx,[rip+vmap]
 mov [rdx+rbx*4+4],eax
 lea rdx,[rip+r309_last]
 mov ecx,[rdx+rbx*4]
 cmp ecx,ebx
 cmovb ecx,ebx
 lea rdx,[rip+r309_busy]
 mov [rdx+rax*4],ecx
.L312_def_next:
 inc ebx
 jmp .L312_def
.L312_pass_done:
 test r15d,r15d
 jz .L309_assigned
 mov r12d,[rip+nv]                 /* local reuse starts above permanent homes */
 xor r15d,r15d
 jmp .L312_pass
.L312_type:
 mov eax,r13d
 shl eax,8
 add eax,ecx
 mov rdx,[rip+typed_maps]
 movzx r8d,byte ptr [rdx+rax]
 test r8d,r8d
 jz fail_machine_register_capacity
 ret
.L312_new_slot:
 mov eax,[rip+nv]
 cmp eax,254
 jae fail_machine_register_capacity
 inc dword ptr [rip+nv]
 mov [r9+rax],r8b
 ret

/* Schedule the simultaneous PHI edge transfers. A destination can be
 * overwritten when no outstanding move reads it. On a cycle save one old
 * destination to a disjoint, untyped staging register. Replacing every read
 * of it breaks the cycle, including any fan-out. Emit all newly available
 * moves before reusing the staging register for another cycle. */
r312_commit_edge:
 lea r12,[rip+copydest]
 lea r13,[rip+r312_copysrc]
 mov ebx,r15d
.L312_edge_scan:
 test ebx,ebx
 jz ce_done
 xor r8d,r8d
 mov r14d,-1
.L312_edge_candidate:
 cmp r8d,r15d
 jae .L312_edge_cycle
 mov edi,[r12+r8*4]
 cmp edi,-1
 je .L312_edge_next
 mov r14d,edi
 xor r10d,r10d
.L312_edge_readers:
 cmp r10d,r15d
 jae .L312_edge_move
 cmp edi,[r13+r10*4]
 je .L312_edge_next
 inc r10d
 jmp .L312_edge_readers
.L312_edge_move:
 mov esi,[r13+r8*4]
 call emit_move
 mov dword ptr [r12+r8*4],-1
 mov dword ptr [r13+r8*4],-1
 dec ebx
 jmp .L312_edge_scan
.L312_edge_next:
 inc r8d
 jmp .L312_edge_candidate
.L312_edge_cycle:
 mov edi,[rip+tempbase]
 mov esi,r14d
 call emit_move
 mov ecx,[rip+tempbase]
 xor r8d,r8d
.L312_redirect:
 cmp r8d,r15d
 jae .L312_edge_scan
 cmp r14d,[r13+r8*4]
 jne .L312_redirect_next
 mov [r13+r8*4],ecx
.L312_redirect_next:
 inc r8d
 jmp .L312_redirect

.section .bss
r312_block_mode: .skip 1
.balign 4
r312_copysrc: .skip 1024
.balign 4
r312_block: .skip 2048
r312_leader: .skip 512
r312_pinned: .skip 512
.section .text
