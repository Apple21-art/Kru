/* R82: bounded CFG-wide must-facts for R79's record-preserving algebra.
 * 0=possibly uninitialized, 1=zero, 2=one, 3=initialized unknown.
 * Node readiness is separate from register facts. No HIR is changed here;
 * only a converged solution may be consumed by the rewrite pass.
 * State declarations live in ssa37.S's reset-covered BSS, not this include.
 */
.text
propagate_cfg_bricks:
 mov dword ptr [rip+gb_active],0
 cmp dword ptr [rip+typed_mode],1
 jne .Lgb_done
 /* Earlier loop passes can change destinations/control records. Refresh
  * validated metadata before constructing the unchanged final CFG. */
 call validate
 call validate_typed
 call cfg
 lea rdi,[rip+gb_in]
 xor eax,eax
 mov ecx,32768                    /* two 512*256-byte tables */
 rep stosq
 lea rdi,[rip+gb_ready]
 mov ecx,64
 rep stosq
 mov dword ptr [rip+gb_rounds],0
.Lgb_round:
 mov dword ptr [rip+gb_changed],0
 xor r12d,r12d
.Lgb_node:
 cmp r12d,dword ptr [rip+nn]
 jae .Lgb_round_end
 lea rdx,[rip+reachable]
 cmp byte ptr [rdx+r12],0
 je .Lgb_next
 lea rdi,[rip+gb_state]
 xor eax,eax
 mov ecx,32
 rep stosq
 xor r14d,r14d                   /* has an incoming analysis state */
 lea rdx,[rip+owner]
 movzx eax,byte ptr [rdx+r12]
 lea rdx,[rip+fstart]
 cmp r12d,dword ptr [rdx+rax*4]
 jne .Lgb_preds
 lea rdx,[rip+argc]
 mov ecx,dword ptr [rdx+rax*4]
 lea rdi,[rip+gb_state]
 mov al,3
 rep stosb                       /* synthetic ABI entry */
 mov r14d,1
.Lgb_preds:
 mov eax,r12d
 shl eax,6
 lea r15,[rip+pred]
 add r15,rax
 xor r13d,r13d
.Lgb_pred:
 /* R139: share sparse ascending bitset iteration; R14 is the live
    incoming-state flag, so preserve it while supplying the row pointer. */
 push r14
 mov r14,r15
 mov eax,r13d
 call next_pred
 pop r14
 cmp eax,dword ptr [rip+nn]      /* excludes synthetic predecessor511 */
 jae .Lgb_input
 mov r13d,eax
 lea rdx,[rip+gb_ready]
 cmp byte ptr [rdx+r13],0
 je .Lgb_pred_next
 mov eax,r13d
 shl eax,8
 lea rsi,[rip+gb_out]
 add rsi,rax
 lea rdi,[rip+gb_state]
 test r14d,r14d
 jnz .Lgb_join_start
 mov ecx,32
 rep movsq
 mov r14d,1
 jmp .Lgb_pred_next
.Lgb_join_start:
 mov ecx,256
.Lgb_join:
 mov al,byte ptr [rdi]
 cmp al,byte ptr [rsi]
 je .Lgb_join_next
 test al,al                      /* uninitialized dominates every join */
 jz .Lgb_join_next
 cmp byte ptr [rsi],0
 je .Lgb_join_zero
 mov al,3                        /* conflicting initialized values */
 jmp .Lgb_join_store
.Lgb_join_zero:
 xor eax,eax
.Lgb_join_store:
 mov byte ptr [rdi],al
.Lgb_join_next:
 inc rsi
 inc rdi
 dec ecx
 jnz .Lgb_join
.Lgb_pred_next:
 inc r13d
 jmp .Lgb_pred
.Lgb_input:
 test r14d,r14d
 jz .Lgb_next
 mov eax,r12d
 shl eax,8
 lea rdi,[rip+gb_in]
 add rdi,rax
 lea rsi,[rip+gb_state]
 mov ecx,32
 rep movsq
 call gb_transfer
 lea rdx,[rip+gb_ready]
 cmp byte ptr [rdx+r12],0
 je .Lgb_out_changed
 mov eax,r12d
 shl eax,8
 lea rdi,[rip+gb_out]
 add rdi,rax
 lea rsi,[rip+gb_state]
 mov ecx,32
 repe cmpsq
 je .Lgb_next
.Lgb_out_changed:
 lea rdx,[rip+gb_ready]
 mov byte ptr [rdx+r12],1
 mov dword ptr [rip+gb_changed],1
 mov eax,r12d
 shl eax,8
 lea rdi,[rip+gb_out]
 add rdi,rax
 lea rsi,[rip+gb_state]
 mov ecx,32
 rep movsq
.Lgb_next:
 inc r12d
 jmp .Lgb_node
.Lgb_round_end:
 cmp dword ptr [rip+gb_changed],0
 je .Lgb_converged
 inc dword ptr [rip+gb_rounds]
 cmp dword ptr [rip+gb_rounds],1024
 jb .Lgb_round
 ret                             /* no global rewrites on budget exhaustion */
.Lgb_converged:
 mov dword ptr [rip+gb_active],1
.Lgb_done:
 ret

/* r12d=node; update scratch state only. Never removes a producer or trap. */
gb_transfer:
 lea rdx,[rip+node_dst]
 movzx ebp,byte ptr [rdx+r12]
 cmp ebp,255
 je .Lgb_transfer_done
 mov eax,r12d
 call rec
 mov rbx,rdx
 movzx ecx,byte ptr [rbx]
 cmp ecx,1
 je .Lgb_constant
 movzx r10d,byte ptr [rbx+2]
 movzx r11d,byte ptr [rbx+3]
 cmp ecx,11
 je .Lgb_copy
 cmp ecx,2
 je .Lgb_binary
 cmp ecx,3
 je .Lgb_binary
 cmp ecx,4
 je .Lgb_binary
 cmp ecx,15
 je .Lgb_binary
 cmp ecx,16
 je .Lgb_binary
 cmp ecx,19
 jb .Lgb_unknown
 cmp ecx,21
 jbe .Lgb_binary
 cmp ecx,25
 je .Lgb_binary
 cmp ecx,27
 jb .Lgb_unknown
 cmp ecx,29
 ja .Lgb_unknown
.Lgb_binary:
 lea rdi,[rip+gb_state]
 movzx r8d,byte ptr [rdi+r10]
 movzx r9d,byte ptr [rdi+r11]
 test r8d,r8d
 jz .Lgb_undefined
 test r9d,r9d
 jz .Lgb_undefined
 /* validate_typed has already checked all arithmetic source/dest tags. */
 cmp ecx,2
 je .Lgb_add
 cmp ecx,15
 je .Lgb_add
 cmp ecx,3
 je .Lgb_sub
 cmp ecx,16
 je .Lgb_sub
 cmp ecx,4
 je .Lgb_mul
 cmp ecx,25
 je .Lgb_mul
 cmp ecx,19
 je .Lgb_and
 cmp ecx,27
 je .Lgb_and
 cmp ecx,20
 je .Lgb_xor
 cmp ecx,28
 je .Lgb_xor
 /* OR */
 cmp r10d,r11d
 je .Lgb_use_a
 cmp r8d,2
 jne .Lgb_add
 cmp r9d,2
 je .Lgb_one
.Lgb_add:
 cmp r8d,1
 je .Lgb_use_b
 cmp r9d,1
 je .Lgb_use_a
 jmp .Lgb_unknown
.Lgb_sub:
 cmp r10d,r11d
 je .Lgb_zero
 cmp r9d,1
 je .Lgb_use_a
 cmp r8d,2
 jne .Lgb_unknown
 cmp r9d,2
 je .Lgb_zero
 jmp .Lgb_unknown
.Lgb_mul:
 cmp r8d,1
 je .Lgb_zero
 cmp r9d,1
 je .Lgb_zero
 cmp r8d,2
 je .Lgb_use_b
 cmp r9d,2
 je .Lgb_use_a
 jmp .Lgb_unknown
.Lgb_and:
 cmp r10d,r11d
 je .Lgb_use_a
 cmp r8d,1
 je .Lgb_zero
 cmp r9d,1
 je .Lgb_zero
 cmp r8d,2
 jne .Lgb_unknown
 cmp r9d,2
 je .Lgb_one
 jmp .Lgb_unknown
.Lgb_xor:
 cmp r10d,r11d
 je .Lgb_zero
 cmp r8d,2
 jne .Lgb_add
 cmp r9d,2
 je .Lgb_zero
 jmp .Lgb_add
.Lgb_copy:
 lea rdx,[rip+owner]
 movzx eax,byte ptr [rdx+r12]
 shl eax,8
 mov rdi,qword ptr [rip+typed_maps]
 add rdi,rax
 mov al,byte ptr [rdi+rbp]
 cmp al,byte ptr [rdi+r10]
 jne .Lgb_unknown                 /* checked casts do not transmit facts */
 lea rdi,[rip+gb_state]
 movzx eax,byte ptr [rdi+r10]
 jmp .Lgb_store
.Lgb_constant:
 mov eax,dword ptr [rbx+4]
 cmp eax,1
 ja .Lgb_unknown
 inc eax
 jmp .Lgb_store
.Lgb_use_a:
 mov eax,r8d
 jmp .Lgb_store
.Lgb_use_b:
 mov eax,r9d
 jmp .Lgb_store
.Lgb_zero:
 mov eax,1
 jmp .Lgb_store
.Lgb_one:
 mov eax,2
 jmp .Lgb_store
.Lgb_undefined:
 xor eax,eax
 jmp .Lgb_store
.Lgb_unknown:
 mov eax,3
.Lgb_store:
 lea rdi,[rip+gb_state]
 mov byte ptr [rdi+rbp],al
.Lgb_transfer_done:
 ret

/* R79 r13d is the current instruction. Supply converged INPUT facts, not
 * facts discovered during a partial iteration. Preserves R79's loop regs. */
gb_load:
 cmp dword ptr [rip+gb_active],1
 jne .Lgb_load_done
 mov eax,r13d
 shl eax,8
 lea rsi,[rip+gb_in]
 add rsi,rax
 lea rdi,[rip+ab_known]
 lea rdx,[rip+ab_seen]
 mov ecx,256
.Lgb_load_loop:
 mov al,byte ptr [rsi]
 test al,al
 setne byte ptr [rdx]
 cmp al,2
 jbe .Lgb_load_known
 xor eax,eax
.Lgb_load_known:
 mov byte ptr [rdi],al
 inc rsi
 inc rdi
 inc rdx
 dec ecx
 jnz .Lgb_load_loop
.Lgb_load_done:
 ret
