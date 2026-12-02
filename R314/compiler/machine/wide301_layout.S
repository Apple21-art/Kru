/* R301: physical block permutation and layout-aware conditional inversion.
 * SSA IDs, liveness, PHI copies and semantic edges are never rewritten. */
.section .bss
c301_order: .skip C294_B*4
c301_position: .skip 4
.section .text
c301_layout:
    xor ebx,ebx
    lea rsi,[rip+c301_order]
1:  cmp ebx,[rip+c294_b]
    jae 9f
    mov [rsi+rbx*4],ebx
    inc ebx
    jmp 1b
9:  mov ebx,1 /* entry block zero must stay first */
c301_candidate:
    cmp ebx,[rip+c294_b]
    jae c301_layout_done
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je c301_layout_next
    imul rax,rbx,72
    lea rdx,[rip+c297_plans]
    cmp dword ptr [rdx+rax+24],0
    jne c301_layout_next
    lea eax,[ebx+1]
    cmp [rdi+8],eax
    jne c301_layout_next
    mov r8d,[rdi+12] /* zero/exit successor */
    cmp r8d,eax
    jbe c301_layout_next
    cmp r8d,[rip+c294_b]
    jae c301_layout_next
    lea r9d,[r8-1] /* latch immediately before forward exit */
    lea rdx,[rip+c297_skip_body]
    cmp byte ptr [rdx+r9],0
    jne c301_layout_next
    imul rax,r9,20
    lea rdx,[rip+c294_blocks]
    add rdx,rax
    cmp dword ptr [rdx+16],0
    je c301_layout_next
    cmp [rdx+8],ebx
    jne c301_layout_next
    cmp dword ptr [rdx+12],-1
    jne c301_layout_next
    push r8
    push r9
    call c301_guard_policy
    pop r9
    pop r8
    test eax,eax
    jz c301_layout_next
    /* Rotate this disjoint source interval: body...latch,header.
     * Purely a permutation: even side-effecting headers retain semantics. */
    lea rsi,[rip+c301_order]
    mov ecx,ebx
1:  cmp ecx,r9d
    jae 2f
    lea eax,[ecx+1]
    mov [rsi+rcx*4],eax
    inc ecx
    jmp 1b
2:  mov [rsi+r9*4],ebx
    mov ebx,r8d
    jmp c301_candidate
c301_layout_next:
    inc ebx
    jmp c301_candidate
c301_layout_done:
.ifdef C301_TEST_LAYOUT_REPORT
    /* Development-only bounded permutation report; absent in production. */
    mov eax,1
    mov edi,1
    lea rsi,[rip+c301_order]
    mov edx,[rip+c294_b]
    shl edx,2
    syscall
.endif
    ret
/* EAX=target; return whether it is the next actual emitted block. */
c301_next_block:
    mov r8d,eax
    mov ecx,[rip+c301_position]
1:  inc ecx
    cmp ecx,[rip+c294_b]
    jae 3f
    lea rdx,[rip+c301_order]
    mov eax,[rdx+rcx*4]
    lea rdx,[rip+c297_skip_body]
    cmp byte ptr [rdx+rax],0
    jne 1b
    mov r9d,eax
    imul rax,rax,20
    lea rdx,[rip+c294_blocks]
    cmp dword ptr [rdx+rax+16],0
    je 1b
    xor eax,eax
    cmp r9d,r8d
    sete al
    ret
3:  xor eax,eax
    ret
/* Branch to the nonzero edge only if it needs no copies and the zero
 * edge is physically next. Copies on that fallthrough still execute. */
c301_cond:
    mov eax,[rdi+12]
    call c301_next_block
    test eax,eax
    jz c301_cond_legacy
    mov eax,[rdi+8]
    call c296_edge_empty
    test eax,eax
    jz c301_cond_legacy
    cmp dword ptr [rip+c296_pending],0
    je 1f
    C294_BYTE 0x0f
    mov eax,[rip+c296_pending]
    xor eax,1
    C294_BYTE al
    mov dword ptr [rip+c296_pending],0
    jmp 2f
1:  mov eax,[r14+8]
    call c295_load_rax
    C294_BYTE 0x85
    C294_BYTE 0xc0
    C294_BYTE 0x0f
    C294_BYTE 0x85
2:  mov eax,[rdi+8]
    call c296_branch_fixup
    mov eax,[rdi+12]
    jmp c296_emit_selected_edge
.section .bss
.balign 8
c301_allowed: .skip C295_WORDS*8
c301_seen: .skip ((C294_N+64)/64)*8
c301_stack: .skip (C294_N*2+2)*4
c301_depth: .skip 4
c301_collect: .skip 4
c301_header: .skip 4
c301_exit: .skip 4
c301_check_block: .skip 4
.section .text
/* Profitability policy, not a semantic rewrite: additional body predicates
 * may depend on values in the header guard's dependency closure or ordinary
 * definitions outside the selected source interval. New PHI/effect roots
 * decline rotation. Irreducible CFGs gain no invariant/performance guarantee. */
c301_guard_policy:
    mov [rip+c301_header],ebx
    mov [rip+c301_exit],r8d
    lea rdi,[rip+c301_allowed]
    xor eax,eax
    mov ecx,C295_WORDS
    rep stosq
    mov dword ptr [rip+c301_collect],1
    mov eax,ebx
    call c301_block_condition
    call c301_walk
    test eax,eax
    jz 9f
    mov dword ptr [rip+c301_collect],0
    lea eax,[ebx+1]
    mov [rip+c301_check_block],eax
1:  mov eax,[rip+c301_check_block]
    cmp eax,[rip+c301_exit]
    jae 8f
    lea rdx,[rip+c297_skip_body]
    cmp byte ptr [rdx+rax],0
    jne 7f
    imul rcx,rax,72
    lea rdx,[rip+c297_plans]
    cmp dword ptr [rdx+rcx+24],0
    jne 7f
    imul rcx,rax,20
    lea rdx,[rip+c294_blocks]
    cmp dword ptr [rdx+rcx+12],-1
    je 7f
    call c301_block_condition
    call c301_walk
    test eax,eax
    jz 9f
7:  inc dword ptr [rip+c301_check_block]
    jmp 1b
8:  mov eax,1
9:  ret
c301_block_condition:
    imul rax,rax,20
    lea rdx,[rip+c294_blocks]
    mov eax,[rdx+rax+4]
    dec eax
    imul rax,rax,20
    lea rdx,[rip+c294_ssa]
    mov eax,[rdx+rax+8]
    ret
c301_walk:
    mov [rip+c301_stack],eax
    mov dword ptr [rip+c301_depth],1
    lea rdi,[rip+c301_seen]
    xor eax,eax
    mov ecx,(C294_N+64)/64
    rep stosq
1:  cmp dword ptr [rip+c301_depth],0
    je 8f
    dec dword ptr [rip+c301_depth]
    mov ecx,[rip+c301_depth]
    lea rdx,[rip+c301_stack]
    mov eax,[rdx+rcx*4]
    test eax,eax
    jz 1b
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne 1b
    lea rdx,[rip+c301_allowed]
    cmp dword ptr [rip+c301_collect],0
    jne 2f
    bt qword ptr [rdx],rax
    jc 1b
    cmp eax,[rip+c294_n]
    ja 9f /* unproved PHI dependency */
    jmp 3f
2:  bts qword ptr [rdx],rax
    cmp eax,[rip+c294_n]
    ja 1b /* PHI leaves are part of the header guard closure */
3:  dec eax
    lea rdx,[rip+c294_owner]
    mov ecx,[rdx+rax*4]
    cmp ecx,[rip+c301_header]
    jb 1b
    cmp ecx,[rip+c301_exit]
    jae 1b
    lea rdx,[rip+c301_seen]
    bts qword ptr [rdx],rax
    jc 1b
    imul rax,rax,20
    lea rdx,[rip+c294_ssa]
    add rdx,rax
    cmp dword ptr [rip+c301_collect],0
    jne 4f
    cmp dword ptr [rdx],43
    je 9f
    cmp dword ptr [rdx],38
    je 9f
4:  mov r10d,[rdx+8]
    mov r11d,[rdx+12]
    mov ecx,[rip+c301_depth]
    cmp ecx,C294_N*2
    ja 9f
    lea rdx,[rip+c301_stack]
    mov [rdx+rcx*4],r10d
    mov [rdx+rcx*4+4],r11d
    add ecx,2
    mov [rip+c301_depth],ecx
    jmp 1b
8:  mov eax,1
    ret
9:  xor eax,eax
    ret
