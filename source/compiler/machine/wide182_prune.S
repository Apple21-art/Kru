/* R182 native dead-value elimination (DVE).
 * Reverse dependency pruning over verified typed records. Global-per-function
 * use counts avoid unsound elimination at control-flow joins or loop backedges.
 * Mutable names can be defined more than once; such definitions are kept
 * whenever the register has any surviving use. Trapping/effectful operations
 * are retained unconditionally. Dead records preserve original indices and
 * branch targets; emission and stack-slot reservation skip them sideband.
 */
.section .text
wide182_prune:
    /* Reuse constant-propagation memory for reach and use-count tables. */
    lea rdi,[rip+o182_dead]
    xor eax,eax
    mov ecx,65536/8
    rep stosq
    lea rdi,[rip+p182_reach]
    mov ecx,65536/8
    rep stosq
    xor ebx,ebx
.p_fn:
    cmp ebx,[rip+nf]
    jae .p_done
    lea eax,[rbx+0x40000000]
    mov [rip+p182_version],eax
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    mov [rip+p182_fn_first],r8d
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
    mov [rip+p182_fn_end],r9d
    /* Reachability after constant-branch specialization, before liveness.
     * A compact 32767-entry worklist handles arbitrary loops and join order. */
    mov dword ptr [rip+p182_qhead],0
    mov dword ptr [rip+p182_qtail],0
    mov edi,r8d
    call p182_visit
.p_bfs:
    mov eax,[rip+p182_qhead]
    cmp eax,[rip+p182_qtail]
    jae .p_bfs_finished
    lea rsi,[rip+p182_queue]
    mov r11d,[rsi+rax*4]
    inc dword ptr [rip+p182_qhead]
    mov eax,r11d
    call rec_address
    mov r14,rax
    movzx r10d,byte ptr [r14]
    cmp r10d,6
    je .p_bfs
    cmp r10d,7
    je .p_bfs_jump
    cmp r10d,8
    je .p_bfs_branch
    lea edi,[r11+1]
    call p182_visit
    jmp .p_bfs
.p_bfs_jump:
    mov edi,[r14+7]
    call p182_visit
    jmp .p_bfs
.p_bfs_branch:
    mov edi,[r14+7]
    call p182_visit
    lea edi,[r11+1]
    call p182_visit
    jmp .p_bfs
.p_bfs_finished:
    mov r8d,[rip+p182_fn_first]
.p_reach_scan:
    cmp r8d,[rip+p182_fn_end]
    jae .p_reach_finished
    lea rsi,[rip+p182_reach]
    cmp byte ptr [rsi+r8],0
    jne .p_reach_next
    lea rsi,[rip+o182_dead]
    mov byte ptr [rsi+r8],1
.p_reach_next:
    inc r8d
    jmp .p_reach_scan
.p_reach_finished:
    /* Reinitialize reach marks only for next function, after use scan. */
    mov r8d,[rip+p182_fn_first]
.p_use_scan:
    cmp r8d,r9d
    jae .p_backward_start
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+r8],0
    jne .p_next_use
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx r10d,byte ptr [r14]
    cmp r10d,1
    je .p_next_use
    cmp r10d,25
    je .p_next_use
    cmp r10d,10
    je .p_next_use
    cmp r10d,7
    je .p_next_use
    cmp r10d,6
    je .p_use_dst
    cmp r10d,8
    je .p_use_a
    cmp r10d,5
    je .p_use_call
    cmp r10d,103
    je .p_use_syscall218
    cmp r10d,104
    je .p_use_three189
    cmp r10d,105
    je .p_use_three189
    cmp r10d,11
    je .p_use_a
    cmp r10d,61
    je .p_use_a
    cmp r10d,38
    je .p_use_a
    cmp r10d,42
    je .p_next_use
    cmp r10d,43
    je .p_next_use
    cmp r10d,52
    je .p_use_a
    cmp r10d,53
    je .p_use_pair189
    cmp r10d,54
    je .p_use_three189
    cmp r10d,60
    je .p_use_a
    cmp r10d,62
    je .p_use_pair189
    cmp r10d,63
    je .p_use_pair189
    cmp r10d,64
    je .p_use_three189
    cmp r10d,65
    je .p_use_three189
    cmp r10d,66
    je .p_use_three189
    cmp r10d,67
    je .p_use_a
    cmp r10d,68
    je .p_use_a
    cmp r10d,69
    je .p_use_pair189
    cmp r10d,70
    je .p_use_three189
    cmp r10d,71
    je .p_use_three189
    cmp r10d,72
    je .p_use_three189
    cmp r10d,73
    je .p_use_three189
    cmp r10d,74
    je .p_use_pair189
    cmp r10d,75
    je .p_use_pair189
    cmp r10d,76
    je .p_use_a
    cmp r10d,77
    je .p_use_a
    cmp r10d,78
    je .p_use_a
    cmp r10d,79
    je .p_use_a
    cmp r10d,80
    je .p_use_a
    cmp r10d,81
    je .p_use_a
    cmp r10d,82
    je .p_use_a
    cmp r10d,83
    je .p_use_a
    cmp r10d,84
    jb .p_old_use207
    cmp r10d,88
    jbe .p_use_a
    cmp r10d,90
    je .p_use_a
    cmp r10d,91
    je .p_use_a
    cmp r10d,93
    je .p_use_a
    cmp r10d,94
    je .p_use_a
    cmp r10d,95
    je .p_use_a
    cmp r10d,96
    je .p_use_a
    cmp r10d,97
    je .p_use_a
    cmp r10d,99
    je .p_use_a
    cmp r10d,98
    je .p_next_use
    cmp r10d,100
    je .p_next_use
    cmp r10d,101
    je .p_next_use
    cmp r10d,102
    je .p_use_a
.p_old_use207:
    movzx edi,word ptr [r14+3]
    call p182_inc
    movzx edi,word ptr [r14+5]
    call p182_inc
    jmp .p_next_use
.p_use_three189:
    movzx edi,word ptr [r14+7]
    call p182_inc
.p_use_pair189:
    movzx edi,word ptr [r14+3]
    call p182_inc
    movzx edi,word ptr [r14+5]
    call p182_inc
    jmp .p_next_use
.p_use_dst:
    movzx edi,word ptr [r14+1]
    call p182_inc
    jmp .p_next_use
.p_use_a:
    movzx edi,word ptr [r14+3]
    call p182_inc
    jmp .p_next_use
.p_use_call:
    movzx r11d,word ptr [r14+5]
    add r11d,[r14+7]
    movzx r10d,word ptr [r14+5]
.p_call_loop:
    cmp r10d,r11d
    jae .p_next_use
    mov edi,r10d
    call p182_inc
    inc r10d
    jmp .p_call_loop
.p_use_syscall218:
    xor r11d,r11d
    movzx r10d,word ptr [r14+5]
    inc r10d
.L218_sysuse:
    cmp r11d,r10d
    jae .p_next_use
    movzx edi,word ptr [r14+3]
    add edi,r11d
    call p182_inc
    inc r11d
    jmp .L218_sysuse
.p_next_use:
    inc r8d
    jmp .p_use_scan
.p_backward_start:
    dec r8d
.p_backward:
    lea rsi,[rip+first_rec]
    cmp r8d,[rsi+rbx*4]
    jb .p_next_fn
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+r8],0
    jne .p_backward_next
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx r10d,byte ptr [r14]
    cmp r10d,1
    je .p_pure_const
    cmp r10d,25
    je .p_pure_const
    cmp r10d,10
    je .p_pure_const
    cmp r10d,11
    je .p_pure_unary
    cmp r10d,80
    je .p_pure_unary
    cmp r10d,81
    je .p_pure_unary
    cmp r10d,82
    je .p_pure_unary
    cmp r10d,83
    je .p_pure_unary
    cmp r10d,84
    jb .p_old_pure207
    cmp r10d,88
    jbe .p_pure_unary
    cmp r10d,90
    je .p_pure_unary
    cmp r10d,91
    je .p_pure_unary
    cmp r10d,93
    je .p_pure_unary
    cmp r10d,94
    je .p_pure_unary
    cmp r10d,95
    je .p_pure_unary
    cmp r10d,96
    je .p_pure_unary
    cmp r10d,97
    je .p_pure_unary
.p_old_pure207:
    cmp r10d,89
    je .p_pure_binary
    cmp r10d,92
    je .p_pure_binary
    cmp r10d,2
    jb .p_backward_next
    cmp r10d,4
    jbe .p_pure_binary
    cmp r10d,9
    je .p_pure_binary
    cmp r10d,12
    je .p_pure_binary
    cmp r10d,14
    je .p_pure_binary
    cmp r10d,15
    je .p_pure_binary
    cmp r10d,16
    je .p_pure_binary
    cmp r10d,19
    jb .p_backward_next
    cmp r10d,21
    jbe .p_pure_binary
    cmp r10d,24
    je .p_pure_binary
    cmp r10d,26
    jb .p_backward_next
    cmp r10d,28
    jbe .p_pure_binary
    cmp r10d,33
    je .p_pure_binary
    cmp r10d,37
    je .p_pure_binary
    cmp r10d,48
    jb .p_backward_next
    cmp r10d,51
    jbe .p_pure_binary
    jmp .p_backward_next
.p_pure_const:
.p_pure_unary:
.p_pure_binary:
    movzx edi,word ptr [r14+1]
    call p182_get
    test eax,eax
    jnz .p_backward_next
    lea rsi,[rip+o182_dead]
    mov byte ptr [rsi+r8],1
    cmp r10d,1
    je .p_backward_next
    cmp r10d,25
    je .p_backward_next
    cmp r10d,10
    je .p_backward_next
    movzx edi,word ptr [r14+3]
    call p182_dec
    cmp r10d,11
    je .p_backward_next
    cmp r10d,80
    je .p_backward_next
    cmp r10d,81
    je .p_backward_next
    cmp r10d,82
    je .p_backward_next
    cmp r10d,83
    je .p_backward_next
    cmp r10d,84
    jb .p_old_dec207
    cmp r10d,88
    jbe .p_backward_next
    cmp r10d,90
    je .p_backward_next
    cmp r10d,91
    je .p_backward_next
    cmp r10d,93
    je .p_backward_next
    cmp r10d,94
    je .p_backward_next
    cmp r10d,95
    je .p_backward_next
    cmp r10d,96
    je .p_backward_next
    cmp r10d,97
    je .p_backward_next
.p_old_dec207:
    movzx edi,word ptr [r14+5]
    call p182_dec
.p_backward_next:
    lea rsi,[rip+first_rec]
    cmp r8d,[rsi+rbx*4]
    je .p_next_fn
    dec r8d
    jmp .p_backward
.p_next_fn:
    /* Reach markers are per-program-index and functions have disjoint records. */
    inc ebx
    jmp .p_fn
.p_done:
    ret
/* Versioned counts: no O(65536) clear for a small function. */
/* Queue membership is set at enqueue time. Bounded by 4095 records. */
p182_visit:
    cmp edi,[rip+p182_fn_end]
    jae .p_visit_done
    cmp edi,[rip+p182_fn_first]
    jb fail_bad
    lea rsi,[rip+p182_reach]
    cmp byte ptr [rsi+rdi],0
    jne .p_visit_done
    mov byte ptr [rsi+rdi],1
    mov eax,[rip+p182_qtail]
    cmp eax,32767
    jae fail_bad
    lea rsi,[rip+p182_queue]
    mov [rsi+rax*4],edi
    inc dword ptr [rip+p182_qtail]
.p_visit_done:
    ret
p182_inc:
    lea rsi,[rip+p182_stamp]
    mov eax,[rsi+rdi*4]
    cmp eax,[rip+p182_version]
    je .i_existing
    mov eax,[rip+p182_version]
    mov [rsi+rdi*4],eax
    lea rsi,[rip+p182_count]
    mov dword ptr [rsi+rdi*4],1
    ret
.i_existing:
    lea rsi,[rip+p182_count]
    inc dword ptr [rsi+rdi*4]
    ret
p182_get:
    lea rsi,[rip+p182_stamp]
    mov eax,[rsi+rdi*4]
    cmp eax,[rip+p182_version]
    jne .g_absent
    lea rsi,[rip+p182_count]
    mov eax,[rsi+rdi*4]
    ret
.g_absent:
    xor eax,eax
    ret
p182_dec:
    lea rsi,[rip+p182_count]
    dec dword ptr [rsi+rdi*4]
    ret
.section .bss
.p2align 4
p182_version: .skip 4
p182_fn_first: .skip 4
p182_fn_end: .skip 4
p182_qhead: .skip 4
p182_qtail: .skip 4
p182_queue: .skip 32767*4
