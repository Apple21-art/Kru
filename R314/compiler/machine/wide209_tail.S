/* Kru R209: native guarded SysV tail-call lowering.
 * No runtime dispatcher. Pattern: CALL followed immediately by RET of the
 * CALL destination, same scalar return type, non-debug mode. Nonrecursive
 * calls may reuse incoming stack-argument slots when the current function
 * had at least as many incoming overflow slots as the callee requires.
 * Does not speculate across branches or effects.
 *
 * Input: R14=CALL record, R8=its global record index, R9=end-of-function,
 * RBX=current function index; r205_plan_abi(callee) has already run.
 * Preserves active compiler state and existing ABI register plan.
 */
.section .text
r209_plan_tail:
    mov dword ptr [rip+r209_tail_enabled],0
    cmp dword ptr [rip+dbg202_enabled],0
    jne .L209_no
    cmp dword ptr [rip+r205_stack_count],0
    je .L209_check_next
    /* Caller-provided stack area can be reused when it has enough slots,
     * regardless of integer/floating classification of those slots. */
    call r209_count_incoming_stack
    cmp eax,[rip+r205_stack_count]
    jb .L209_no
.L209_check_next:
    lea eax,[r8+1]
    cmp eax,r9d
    jae .L209_no
    call rec_address
    cmp byte ptr [rax],6  /* RETURN */
    jne .L209_no
    movzx edx,word ptr [r14+1] /* CALL destination */
    cmp dx,word ptr [rax+1]    /* returned virtual register */
    jne .L209_no
    movzx edx,word ptr [r14+3] /* callee ordinal */
    lea rsi,[rip+ret_tag]
    mov cl,[rsi+rdx]
    cmp cl,[rsi+rbx]       /* caller/callee ABI return class */
    jne .L209_no
    mov dword ptr [rip+r209_tail_enabled],1
.L209_no:
    ret
.section .bss
r209_tail_enabled: .skip 4

/* Return EAX = ABI overflow slots originally passed to the current fn.
 * Do not disturb R205's outgoing callee argument plan. Pure compile-time
 * work, at most 16 iterations, and zero runtime code. */
.section .text
r209_count_incoming_stack:
    lea rsi,[rip+tagptr]
    mov rsi,[rsi+rbx*8]
    xor eax,eax               /* number of incoming stack slots */
    xor ecx,ecx               /* GPR count */
    xor edx,edx               /* XMM count */
    xor edi,edi               /* formal index */
.L209_count_next:
    lea r10,[rip+argcount]
    cmp edi,[r10+rbx*4]
    jae .L209_count_done
    cmp byte ptr [rsi+rdi],10
    je .L209_count_float
    cmp ecx,6
    jae .L209_count_spill_gpr
    inc ecx
    jmp .L209_count_advance
.L209_count_spill_gpr:
    inc eax
    jmp .L209_count_advance
.L209_count_float:
    cmp edx,8
    jae .L209_count_spill_float
    inc edx
    jmp .L209_count_advance
.L209_count_spill_float:
    inc eax
.L209_count_advance:
    inc edi
    jmp .L209_count_next
.L209_count_done:
    ret

/* Phase-separated 1-bit-per-record control-flow target map. The R182
 * optimizer's target bytes are deliberately re-used as dead flags by its
 * pruning phase, so they are not reliable during code emission. This
 * 8KiB bitmap is one-shot per compiler execution (BSS starts zero); every
 * surviving JMP/BRZ target is marked after all optimizations and pruning.
 * It is needed only to prove an adjacent RET has no alternate predecessor
 * before its unreachable instructions can be omitted. */
.section .text
r209_mark_branch_targets:
    /* R218: also populate in --debug builds. R187's RAX peephole needs
     * this independent live-edge map even when tailcalls are disabled. */
    xor r8d,r8d
.L209_mark_next:
    cmp r8d,[rip+nr]
    jae .L209_mark_done
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+r8],0
    jne .L209_mark_advance
    mov eax,r8d
    call rec_address
    movzx ecx,byte ptr [rax]
    cmp ecx,7
    je .L209_mark_target
    cmp ecx,8
    jne .L209_mark_advance
.L209_mark_target:
    mov ecx,[rax+7]
    lea rsi,[rip+r209_target_bits]
    bts qword ptr [rsi],rcx
.L209_mark_advance:
    inc r8d
    jmp .L209_mark_next
.L209_mark_done:
    ret
.section .bss
.p2align 3
r209_target_bits: .skip 8192
