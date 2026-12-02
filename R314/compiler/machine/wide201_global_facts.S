/* R201 — whole-function immutable-value propagation over verified Machine IR.
 *
 * R200's local constant pass intentionally forgets facts at every CFG edge.
 * This pass proves a stronger, CFG-independent property for a subset of the
 * existing typed virtual IDs: an ID with exactly one definition (and not a
 * formal argument) is immutable for this function. The independent R179
 * must-def verifier has already proved that every reachable use is defined
 * along EVERY incoming path; hence that unique definition dominates its
 * reachable uses, including across joins and backedges. No guessed PHIs.
 *
 * Compute integer constants on this single-definition subgraph, bounded to
 * 16 fixed-point sweeps (never rejects a valid program on budget exhaust).
 * Rewrites are limited to exact representable constant records and BRZ
 * conditions; no effects, memory reads, I/O, traps, or floating operations
 * are made speculative. Mutable values (multiple definitions) and argument
 * values categorically have no global constant facts. 16-bit IDs retained.
 *
 * This is a useful SSA-like analysis, NOT general SSA construction.
 */
.section .text
wide201_global_facts:
    xor ebx,ebx
.L201_function:
    cmp ebx,[rip+nf]
    jae .L201_done
    /* One-shot compiler. Arrays reset per function; bounded memory. */
    /* Only IDs below this function's verified tag count can be used;
     * clearing the entire 65,536-ID arena per small function is wasteful. */
    lea rsi,[rip+reg_count]
    mov ecx,[rsi+rbx*4]
    lea rdi,[rip+g201_defs]
    xor eax,eax
    rep stosw
    lea rsi,[rip+reg_count]
    mov ecx,[rsi+rbx*4]
    lea rdi,[rip+g201_known]
    rep stosb
    lea rsi,[rip+argcount]
    xor ecx,ecx
.L201_formal:
    cmp ecx,[rsi+rbx*4]
    jae .L201_defscan_start
    lea rdi,[rip+g201_defs]
    mov word ptr [rdi+rcx*2],2
    inc ecx
    jmp .L201_formal
.L201_defscan_start:
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L201_defscan:
    cmp r8d,r9d
    jae .L201_sweeps_start
    mov eax,r8d
    call rec_address
    movzx edx,byte ptr [rax]
    cmp edx,6             /* RET: dst is an input */
    je .L201_defnext
    cmp edx,7             /* JMP */
    je .L201_defnext
    cmp edx,8             /* BRZ */
    je .L201_defnext
    movzx edi,word ptr [rax+1]
    lea rsi,[rip+g201_defs]
    cmp word ptr [rsi+rdi*2],2
    jae .L201_defnext
    inc word ptr [rsi+rdi*2]
.L201_defnext:
    inc r8d
    jmp .L201_defscan
.L201_sweeps_start:
    mov dword ptr [rip+g201_round],0
.L201_sweep:
    mov dword ptr [rip+g201_changed],0
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L201_record:
    cmp r8d,r9d
    jae .L201_sweep_end
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx r10d,byte ptr [r14]
    cmp r10d,6
    je .L201_next
    cmp r10d,7
    je .L201_next
    cmp r10d,8
    je .L201_next
    movzx edi,word ptr [r14+1]
    lea rsi,[rip+g201_defs]
    cmp word ptr [rsi+rdi*2],1
    jne .L201_next
    lea rsi,[rip+g201_known]
    cmp byte ptr [rsi+rdi],0
    jne .L201_next
    lea rsi,[rip+tagptr]
    mov rsi,[rsi+rbx*8]
    movzx ecx,byte ptr [rsi+rdi]
    cmp ecx,1
    jb .L201_next
    cmp ecx,4           /* scalar integers only, never float/buffer */
    ja .L201_next
    cmp r10d,1
    je .L201_const
    cmp r10d,25
    je .L201_upper
    cmp r10d,11
    je .L201_copy
    /* Pure/evaluable integer binary ops; the preexisting evaluator returns
     * CF=0 for unknown, trapping, or unsupported expressions. Do not ever
     * fold an effectful operation, even if its operands are constants. */
    cmp r10d,2
    jb .L201_next
    cmp r10d,4
    jbe .L201_binary
    cmp r10d,9
    je .L201_binary
    cmp r10d,12
    je .L201_binary
    cmp r10d,14
    je .L201_binary
    cmp r10d,15
    jb .L201_next
    cmp r10d,37
    jbe .L201_binary
    cmp r10d,39
    jb .L201_next
    cmp r10d,41
    jbe .L201_binary
    cmp r10d,48
    jb .L201_next
    cmp r10d,51
    jbe .L201_binary
    jmp .L201_next
.L201_const:
    movsxd rax,dword ptr [r14+7]
    jmp .L201_normalize
.L201_upper:
    mov eax,[r14+7]
    shl rax,32
    jmp .L201_normalize
.L201_copy:
    movzx edi,word ptr [r14+3]
    call g201_read
    jnc .L201_next
    jmp .L201_normalize
.L201_binary:
    movzx edi,word ptr [r14+3]
    call g201_read
    jnc .L201_next
    mov [rip+g201_left],rax
    movzx edi,word ptr [r14+5]
    call g201_read
    jnc .L201_next
    mov rdx,rax
    mov rax,[rip+g201_left]
    call o182_evaluate
    jnc .L201_next
.L201_normalize:
    /* Exact original emitter semantics for 32-bit scalar definitions. */
    call o182_dsttag
    cmp ecx,1
    je .L201_clip32
    cmp ecx,4
    jne .L201_store
.L201_clip32:
    mov eax,eax
.L201_store:
    movzx edi,word ptr [r14+1]
    lea rsi,[rip+g201_values]
    mov [rsi+rdi*8],rax
    lea rsi,[rip+g201_known]
    mov byte ptr [rsi+rdi],1
    mov dword ptr [rip+g201_changed],1
.L201_next:
    inc r8d
    jmp .L201_record
.L201_sweep_end:
    cmp dword ptr [rip+g201_changed],0
    je .L201_rewrite_start
    inc dword ptr [rip+g201_round]
    cmp dword ptr [rip+g201_round],16
    jb .L201_sweep
.L201_rewrite_start:
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L201_rewrite:
    cmp r8d,r9d
    jae .L201_next_fn
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx r10d,byte ptr [r14]
    cmp r10d,8
    je .L201_branch
    cmp r10d,6
    je .L201_rewrite_next
    cmp r10d,7
    je .L201_rewrite_next
    /* Never rewrite any operation that could have externally visible effects
     * or runtime exceptions; only entries for supported pure operators
     * receive a fact in the sweep above. */
    movzx edi,word ptr [r14+1]
    lea rsi,[rip+g201_defs]
    cmp word ptr [rsi+rdi*2],1
    jne .L201_rewrite_next
    lea rsi,[rip+g201_known]
    cmp byte ptr [rsi+rdi],0
    je .L201_rewrite_next
    cmp r10d,1
    je .L201_rewrite_next
    cmp r10d,25
    je .L201_rewrite_next
    cmp r10d,11
    je .L201_write_const
    cmp r10d,2
    jb .L201_rewrite_next
    cmp r10d,4
    jbe .L201_write_const
    cmp r10d,9
    je .L201_write_const
    cmp r10d,12
    je .L201_write_const
    cmp r10d,14
    je .L201_write_const
    cmp r10d,15
    jb .L201_rewrite_next
    cmp r10d,37
    jbe .L201_write_const
    cmp r10d,39
    jb .L201_rewrite_next
    cmp r10d,41
    jbe .L201_write_const
    cmp r10d,48
    jb .L201_rewrite_next
    cmp r10d,51
    ja .L201_rewrite_next
.L201_write_const:
    lea rsi,[rip+g201_values]
    mov rax,[rsi+rdi*8]
    call o182_rewrite_const
    jmp .L201_rewrite_next
.L201_branch:
    /* The unique definition must dominate any reachable use by the native
     * definite-assignment verifier. A skipped-path def could only occur in
     * unreachable code, removed later by existing reachability pruning. */
    movzx edi,word ptr [r14+3]
    lea rsi,[rip+g201_defs]
    cmp word ptr [rsi+rdi*2],1
    jne .L201_rewrite_next
    lea rsi,[rip+g201_known]
    cmp byte ptr [rsi+rdi],0
    je .L201_rewrite_next
    lea rsi,[rip+g201_values]
    cmp qword ptr [rsi+rdi*8],0
    je .L201_branch_zero
    lea eax,[r8+1]
    mov dword ptr [r14+7],eax
.L201_branch_zero:
    mov byte ptr [r14],7
.L201_rewrite_next:
    inc r8d
    jmp .L201_rewrite
.L201_next_fn:
    inc ebx
    jmp .L201_function
.L201_done:
    ret

/* edI: immutable virtual ID. CF=1 on provably known integral scalar. */
g201_read:
    lea rsi,[rip+g201_known]
    cmp byte ptr [rsi+rdi],0
    je .L201_unknown
    lea rsi,[rip+g201_values]
    mov rax,[rsi+rdi*8]
    stc
    ret
.L201_unknown:
    clc
    ret

.section .bss
.p2align 4
g201_defs:     .skip 65536*2
g201_known:    .skip 65536
g201_values:   .skip 65536*8
g201_left:     .skip 8
g201_changed:  .skip 4
g201_round:    .skip 4
