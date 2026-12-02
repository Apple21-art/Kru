/* Kru R198: bounded native jump-chain threading over verified Machine IR.
 * Runs BEFORE native constant propagation, so R182 recomputes all CFG target
 * entries from the changed branches. Only jumps with no data/effect semantics
 * are bypassed; a 64-hop cap and self-jump test leave cycles untouched.
 * Original record indices and ABI remain unchanged, enabling the existing
 * reachability/DVE pass to prune skipped unconditional jumps safely. */
.section .text
wide198_thread_jumps:
    xor ebx,ebx
.L198_next_fn:
    cmp ebx,[rip+nf]
    jae .L198_done
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L198_scan:
    cmp r8d,r9d
    jae .L198_advance
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx edx,byte ptr [r14]
    cmp edx,7
    je .L198_candidate
    cmp edx,8
    jne .L198_scan_next
.L198_candidate:
    mov edi,[r14+7]
    xor r11d,r11d
.L198_follow:
    cmp r11d,64
    jae .L198_scan_next
    mov eax,edi
    call rec_address
    cmp byte ptr [rax],7
    jne .L198_replace
    mov edx,[rax+7]
    cmp edx,edi
    je .L198_scan_next
    mov edi,edx
    inc r11d
    jmp .L198_follow
.L198_replace:
    mov [r14+7],edi
.L198_scan_next:
    inc r8d
    jmp .L198_scan
.L198_advance:
    inc ebx
    jmp .L198_next_fn
.L198_done:
    ret
