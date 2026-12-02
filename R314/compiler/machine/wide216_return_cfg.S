/* R216: CFG proof of total `->own buffer` returns.
 * A syntactic final-ret check rejected legal if/else owners and did not
 * reason about control-flow joins.  This pass walks actual native Machine
 * records after source lowering, starting at record zero.  RET terminates;
 * BR takes its target; CBR takes target and fallthrough; other records fall
 * through. Reaching the synthetic record `nrec` is a compile-time error.
 * Each instruction is enqueued at most once; 16-bit slots are sufficient for
 * the documented 32,767-record maximum. This allocates no host heap and
 * introduces no code into generated binaries on already-terminal programs.
 */
.section .text
ws216_verify_owned_returns:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d,[rip+ws_nrec]
    test r12d,r12d
    jz fail_bad
    cmp r12d,32767
    ja fail_bad
    lea rdi,[rip+ws216_seen]
    xor eax,eax
    mov ecx,32768
    rep stosb
    xor r13d,r13d                 /* queue head */
    mov r14d,1                   /* queue tail */
    mov byte ptr [rip+ws216_seen],1
    mov word ptr [rip+ws216_queue],0
.L216_next:
    cmp r13d,r14d
    jae .L216_proved
    lea rbx,[rip+ws216_queue]
    movzx r15d,word ptr [rbx+r13*2]
    inc r13d
    cmp r15d,r12d
    jae fail_bad                /* missing reachable return */
    lea rbx,[r15+r15*2]
    shl rbx,2
    mov rax,qword ptr [rip+ws_records]
    add rbx,rax
    movzx eax,byte ptr [rbx]
    cmp eax,6                   /* RET */
    je .L216_next
    cmp eax,7                   /* BR */
    je .L216_branch
    cmp eax,8                   /* CBR */
    je .L216_conditional
.L216_fallthrough:
    lea edi,[r15+1]
    call ws216_enqueue
    jmp .L216_next
.L216_conditional:
    mov edi,[rbx+7]
    call ws216_enqueue
    jmp .L216_fallthrough
.L216_branch:
    mov edi,[rbx+7]
    call ws216_enqueue
    jmp .L216_next
.L216_proved:
    /* An unreachable top-level lexical cleanup can remain after a fully
     * returning conditional. The native module format requires a terminal
     * RET record; add one only when the final record is not already RET.
     * Reuse an existing, correctly typed transfer ID, never forge a buffer
     * constant (forbidden by the Machine verifier). The CFG proof ensures
     * that this dummy terminator is unreachable. */
    mov eax,r12d
    dec eax
    lea rdx,[rax+rax*2]
    shl rdx,2
    mov rbx,qword ptr [rip+ws_records]
    cmp byte ptr [rbx+rdx],6
    je .L216_done
    mov esi,[rip+ws216_terminal_value]
    call ws_ret
.L216_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

/* EDI = reachable successor record; duplicates are suppressed. */
ws216_enqueue:
    cmp edi,r12d
    jae fail_bad
    lea rax,[rip+ws216_seen]
    cmp byte ptr [rax+rdi],0
    jne .L216_already
    mov byte ptr [rax+rdi],1
    cmp r14d,32768
    jae fail_bad
    lea rax,[rip+ws216_queue]
    mov word ptr [rax+r14*2],di
    inc r14d
.L216_already:
    ret

.section .bss
.p2align 4
ws216_seen:  .skip 32768
ws216_queue: .skip 32768*2
ws216_terminal_value: .skip 4
ws216_allow_shadow: .skip 4

/* R216: a local owner may be moved into a fresh `own` declaration in the
 * SAME lexical scope, where the move statement itself is unconditional.
 * Earlier source exits have already lowered their original cleanup; later
 * exits will skip that cleanup and release the new binding instead.
 * A nested/conditional move is conservatively rejected: it would need
 * path-dependent owner state. The moved-from binding is tombstoned so
 * subsequent uses are compile-time errors rather than dangling borrows.
 * EAX = original value ID; ws_lasttype=buffer.
 */
.section .text
ws216_move_initializer:
    mov dil,'('
    call ws_char
    call ws_ident
    call ws_lookup
    jc fail_bad
    push rax
    mov dil,')'
    call ws_char
    pop rax
    mov edx,[rip+ws_block_depth]
    test edx,edx
    jz fail_bad
    dec edx
    lea r10,[rip+ws_scope_start]
    cmp eax,[r10+rdx*4]
    jae .L217_scope_valid
    /* A function's owned formal lives before the outer block. It may
     * transfer only from that top-level block, never from nested paths. */
    cmp dword ptr [rip+ws_block_depth],1
    jne fail_bad
    mov edx,[rip+ws185_current]
    shl edx,4
    add edx,eax
    cmp edx,4096
    jae fail_bad
    lea r10,[rip+ws217_argown]
    cmp byte ptr [r10+rdx],1
    jne fail_bad
.L217_scope_valid:
    lea r10,[rip+ws215_owner_index]
    movzx r11d,word ptr [r10+rax*2]
    test r11d,r11d
    jz fail_bad               /* borrowed, already moved, or non-owner */
    dec r11d
    lea rdx,[rip+ws_defer_kind214]
    cmp dword ptr [rdx+r11*4],0
    jne fail_bad
    imul rcx,rax,24
    lea rdx,[rip+ws_locals]
    add rdx,rcx
    cmp dword ptr [rdx+16],9
    jne fail_bad
    mov ecx,[rdx+12]
    mov dword ptr [rdx+16],0 /* original source name now inaccessible */
    mov word ptr [r10+rax*2],0
    lea rdx,[rip+ws_defer_kind214]
    mov dword ptr [rdx+r11*4],-1
    mov dword ptr [rip+ws_lasttype],9
    mov eax,ecx
    ret
