/* Capacity fallback for verified typed SSA. Across forward edges, textual
   order is a topological order. [definition,last use] is a conservative
   live interval across all paths. Multiple paths may extend it, never
   shorten it. Parameters and outgoing call scratch have separate homes. */
.section .text
r309_forward_slots:
 cmp dword ptr [rip+typed_mode],0
 je fail_machine_register_capacity
 xor ebx,ebx
.L309_phi:
 cmp ebx,[rip+np]
 jae .L309_uses_init
 lea rdx,[rip+pnode]
 mov ecx,[rdx+rbx*4]
 cmp ecx,[rip+lo]
 jb .L309_next_phi
 cmp ecx,[rip+hi]
 jae .L309_next_phi
 lea eax,[rbx+2048]
 call resolve
 lea ecx,[rbx+2048]
 cmp eax,ecx
 jne .L309_next_phi
.ifdef KRU_R312_SPARSE
 cmp dword ptr [rip+sd_enabled],1
 jne r312_block_slots
 lea rdx,[rip+sd_live]
 cmp byte ptr [rdx+rax],0
 jne r312_block_slots
.else
 cmp dword ptr [rip+sd_enabled],1
 jne fail_machine_register_capacity
 lea rdx,[rip+sd_live]
 cmp byte ptr [rdx+rax],0
 jne fail_machine_register_capacity
.endif
.L309_next_phi:
 inc ebx
 jmp .L309_phi
.L309_uses_init:
 lea rdi,[rip+r309_last]
 xor eax,eax
 mov ecx,512
 rep stosd
 mov ebx,[rip+lo]
.L309_scan:
 cmp ebx,[rip+hi]
 jae .L309_assign_init
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+rbx],0
 je .L309_scan_next
 imul eax,ebx,96
 lea r14,[rip+records]
 add r14,rax
 mov r15d,[r14+4]
 /* Two-result call lanes have a distinct adjacency contract. */
 cmp r15d,40
 jb .L309_scalar_ops
 cmp r15d,42
 jbe fail_machine_register_capacity
.L309_scalar_ops:
 cmp r15d,1
 je .L309_scan_next
 cmp r15d,24
 je .L309_scan_next
 cmp r15d,5
 je .L309_call_uses
 cmp r15d,7
 je .L309_forward_edge
 cmp r15d,8
 jne .L309_operands
.L309_forward_edge:
 cmp [r14+20],ebx
.ifdef KRU_R312_SPARSE
 jbe r312_block_slots
.else
 jbe fail_machine_register_capacity
.endif
 cmp r15d,7
 je .L309_scan_next
.L309_operands:
 mov eax,[r14+12]
 call .L309_use
 cmp r15d,6
 je .L309_scan_next
 cmp r15d,8
 je .L309_scan_next
 cmp r15d,11
 je .L309_scan_next
 mov eax,[r14+16]
 call .L309_use
 jmp .L309_scan_next
.L309_call_uses:
 xor r12d,r12d
.L309_arg:
 cmp r12d,[r14+24]
 jae .L309_scan_next
 mov eax,[r14+r12*4+32]
 call .L309_use
 inc r12d
 jmp .L309_arg
.L309_scan_next:
 inc ebx
 jmp .L309_scan
.L309_use:
 call resolve
 cmp eax,1024
 jae .L309_param
 dec eax
 cmp eax,[rip+lo]
 jb fail_machine_register_capacity
 cmp eax,ebx
 jae fail_machine_register_capacity
 lea rdx,[rip+r309_last]
 mov [rdx+rax*4],ebx
 ret
.L309_param:
 cmp eax,2048
 jae fail_machine_register_capacity
 ret

.L309_assign_init:
 mov r13d,[rip+lf]
 lea rax,[rip+argc]
 mov r12d,[rax+r13*4]
 mov [rip+nv],r12d
 mov eax,r13d
 shl eax,8
 lea r9,[rip+machtypes]
 add r9,rax
 lea rdi,[r9+r12]
 mov ecx,256
 sub ecx,r12d
 xor eax,eax
 rep stosb
 mov ebx,[rip+lo]
.L309_assign:
 cmp ebx,[rip+hi]
 jae .L309_assigned
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+rbx],0
 je .L309_assign_next
 lea rdx,[rip+node_dst]
 movzx edx,byte ptr [rdx+rbx]
 cmp edx,255
 je .L309_assign_next
 mov eax,r13d
 shl eax,8
 add eax,edx
 mov rdx,[rip+typed_maps]
 movzx r8d,byte ptr [rdx+rax]
 test r8d,r8d
 jz fail_machine_register_capacity
 mov edx,r12d
 lea r10,[rip+r309_busy]
.L309_choose:
 cmp edx,[rip+nv]
 jae .L309_new
 cmp [r9+rdx],r8b
 jne .L309_another
 cmp [r10+rdx*4],ebx
 jb .L309_chosen
.L309_another:
 inc edx
 jmp .L309_choose
.L309_new:
 cmp edx,254
 jae fail_machine_register_capacity
 inc dword ptr [rip+nv]
 mov [r9+rdx],r8b
.L309_chosen:
 lea rdi,[rip+vmap]
 mov [rdi+rbx*4+4],edx
 lea rdi,[rip+r309_last]
 mov eax,[rdi+rbx*4]
 cmp eax,ebx
 cmovb eax,ebx
 mov [r10+rdx*4],eax
.L309_assign_next:
 inc ebx
 jmp .L309_assign
.L309_assigned:
 mov eax,[rip+nv]
 mov [rip+tempbase],eax
 add eax,[rip+maxtemp]
 cmp dword ptr [rip+hasmul],0
 je .L309_done
 mov [rip+zerov],eax
 inc eax
.L309_done:
 cmp eax,254
 ja fail_machine_register_capacity
 ret

.section .bss
.balign 4
r309_last: .skip 2048
r309_busy: .skip 1016
.section .text

.ifdef KRU_R312_SPARSE
.include "compiler/ssa/block_slots312.S"
.endif
