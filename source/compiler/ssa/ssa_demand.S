/* R89: SSA-demand lowering (experimental on validated KRSSA059 input).
 * The canonical SSA record/PHI identities are handles for this analysis;
 * it does NOT claim persistent generation-stable handles across rewrites.
 * Roots: all instructions except classified nontrapping, pure producers.
 * Demand follows resolved instruction values and PHI incoming edges to a
 * fixed point; no HIR records or canonical SSA data are rewritten.
 */
.text
/* EAX=1 iff r15d opcode is a classified safe producer. */
sd_is_pure:
 xor eax,eax
 cmp r15d,60                    /* exact unsigned high multiply */
 je .Lsd_pure
 cmp r15d,1
 je .Lsd_pure
 cmp r15d,24
 je .Lsd_pure
 cmp r15d,11
 je .Lsd_pure
 cmp r15d,2
 jb .Lsd_not
 cmp r15d,4
 jbe .Lsd_pure
 cmp r15d,9
 je .Lsd_pure
 cmp r15d,12
 je .Lsd_pure
 cmp r15d,14
 jb .Lsd_not
 cmp r15d,16
 jbe .Lsd_pure
 cmp r15d,19
 jb .Lsd_not
 cmp r15d,21
 jbe .Lsd_pure
 cmp r15d,25
 jb .Lsd_not
 cmp r15d,29
 jbe .Lsd_pure
 cmp r15d,34
 je .Lsd_pure
.Lsd_not:
 ret
.Lsd_pure:
 mov eax,1
 ret

/* EDI: resolved or aliased SSA value ID. Enqueue each valid value once. */
sd_push:
 push rdx
 push rcx
 mov eax,edi
 cmp eax,4096
 jae fail
 test eax,eax
 jz fail
 call resolve
 cmp eax,4096
 jae fail
 lea rdx,[rip+sd_live]
 cmp byte ptr [rdx+rax],0
 jne .Lsd_push_done
 mov byte ptr [rdx+rax],1
 mov ecx,dword ptr [rip+sd_top]
 cmp ecx,4096
 jae fail
 lea rdx,[rip+sd_queue]
 mov dword ptr [rdx+rcx*4],eax
 inc dword ptr [rip+sd_top]
.Lsd_push_done:
 pop rcx
 pop rdx
 ret

/* R14 is canonical SSA record pointer. Uses are typed and dominance-checked
 * by verify() before this procedure is called. */
sd_push_operands:
 push r12
 push rbx
 mov ebx,dword ptr [r14+4]
 cmp ebx,1
 je .Lsd_operands_done
 cmp ebx,24
 je .Lsd_operands_done
 cmp ebx,7
 je .Lsd_operands_done
 cmp ebx,5
 je .Lsd_call
 mov edi,dword ptr [r14+12]
 call sd_push
 cmp ebx,6
 je .Lsd_operands_done
 cmp ebx,8
 je .Lsd_operands_done
 cmp ebx,11
 je .Lsd_operands_done
 mov edi,dword ptr [r14+16]
 call sd_push
 jmp .Lsd_operands_done
.Lsd_call:
 xor r12d,r12d
.Lsd_call_arg:
 cmp r12d,dword ptr [r14+24]
 jae .Lsd_operands_done
 mov edi,dword ptr [r14+r12*4+32]
 call sd_push
 inc r12d
 jmp .Lsd_call_arg
.Lsd_operands_done:
 pop rbx
 pop r12
 ret

sd_analyze:
 lea rdi,[rip+sd_live]
 xor eax,eax
 mov ecx,4096
 rep stosb
 mov dword ptr [rip+sd_top],0
 xor r13d,r13d
.Lsd_roots:
 cmp r13d,dword ptr [rip+nn]
 jae .Lsd_process
 imul eax,r13d,96
 lea r14,[rip+records]
 add r14,rax
 mov r15d,dword ptr [r14+4]
 test r15d,r15d
 jz .Lsd_next_root
 call sd_is_pure
 test eax,eax
 jnz .Lsd_next_root
 call sd_push_operands
.Lsd_next_root:
 inc r13d
 jmp .Lsd_roots
.Lsd_process:
 cmp dword ptr [rip+sd_top],0
 je .Lsd_end
 dec dword ptr [rip+sd_top]
 mov eax,dword ptr [rip+sd_top]
 lea rdx,[rip+sd_queue]
 mov r13d,dword ptr [rdx+rax*4]
 cmp r13d,1024
 jb .Lsd_insn
 cmp r13d,2048
 jb .Lsd_process /* ABI parameter */
 lea ebx,[r13-2048]
 cmp ebx,dword ptr [rip+np]
 jae fail
 xor r12d,r12d
.Lsd_phi_edges:
 cmp r12d,512
 jae .Lsd_process
 mov eax,ebx
 shl eax,9
 add eax,r12d
 lea rdx,[rip+pval]
 mov edi,dword ptr [rdx+rax*4]
 test edi,edi
 jz .Lsd_phi_next
 call sd_push
.Lsd_phi_next:
 inc r12d
 jmp .Lsd_phi_edges
.Lsd_insn:
 test r13d,r13d
 jz fail
 dec r13d
 cmp r13d,dword ptr [rip+nn]
 jae fail
 imul eax,r13d,96
 lea r14,[rip+records]
 add r14,rax
 call sd_push_operands
 jmp .Lsd_process
.Lsd_end:
 ret
