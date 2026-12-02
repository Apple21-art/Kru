/* R277 opt-in SSA-guided dead-definition emission mask.
 * This is an initial SSA -> Machine emission bridge, NOT a general Machine IR
 * or register allocator. The independently verified IR32 emitter stays in
 * charge of ELF generation, control-flow patching, and calling conventions.
 *
 * The verified R274/R275/R276 use-def graph has already been traced to
 * observable roots. This pass marks ONLY a conservative allowlist of pure
 * scalar instruction definitions for omission, then clears that mark for any
 * demanded SSA identity. Defining instructions with possible traps, floating
 * status changes, calls, captures, branches, returns and I/O are never cut.
 *
 * R277 masks are retained across verifier arena munmap and keyed by GLOBAL
 * IR32 record ordinal (u32). The proof mode without --ssa-dce is unchanged.
 */
.section .text
r277_prepare:
    cmp dword ptr [rip+r277_dce],0
    je .L277_prepare_done
    /* Reserve one byte per record for the final SSA DCE mask and one for
     * independent eligibility, plus a used-bit per verified source slot.
     * A 32 MiB ceiling prevents giant accidental virtual reservations. */
    mov esi,[rip+r246_records]
    test esi,esi
    jz r246_bad
    mov eax,[rip+r247_total_slots]
    test eax,eax
    jz r246_bad
    lea rsi,[rax+rsi*2]
    cmp rsi,33554432
    ja r246_bad
    mov [rip+r277_size],rsi
    xor edi,edi
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js r246_bad
    mov [rip+r277_mask],rax
    mov ecx,[rip+r246_records]
    lea rdx,[rax+rcx]
    mov [rip+r277_eligible],rdx
    add rdx,rcx
    mov [rip+r277_used],rdx
    /* A second, independent over-approximate global use pass prevents a
     * missing SSA/PHI use edge from justifying removal of an observable
     * source register. The optimization requires BOTH independent gates.
     * The pass conservatively treats immediate numbers as possible uses. */
    push rbx
    push r12
    push r14
    push r11
    xor r12d,r12d
.L277_scan_functions:
    cmp r12d,[rip+r247_functions]
    jae .L277_scan_eligible
    mov rbx,r12
    shl rbx,6
    add rbx,[rip+r247_table]
    mov r11d,[rbx]
    mov eax,[rbx+4]
    add eax,r11d
    jc r246_bad
    mov [rip+r277_fnend],eax
.L277_scan_record:
    cmp r11d,[rip+r277_fnend]
    jae .L277_next_function
    mov eax,r11d
    imul rax,20
    add rax,[rip+r247_record_start]
    mov r14,rax
    /* For every opcode conservatively include all possible operand slots.
     * False positives reduce optimization, never correctness. */
    mov edi,[r14+8]
    call r277_mark_slot
    mov edi,[r14+12]
    call r277_mark_slot
    mov edi,[r14+16]
    call r277_mark_slot
    movzx eax,byte ptr [r14]
    cmp eax,6       /* single result RET reads operand in [4] */
    je .L277_mark_output_use
    cmp eax,110     /* paired result RET reads operand in [4] */
    je .L277_mark_output_use
    cmp eax,25      /* HIGH writes part of previous value */
    je .L277_mark_output_use
    cmp eax,5       /* CALL reads a validated contiguous arg bank */
    jne .L277_mark_record_done
    xor esi,esi
.L277_scan_call_args:
    cmp esi,[r14+16]
    jae .L277_mark_record_done
    mov edi,[r14+12]
    add edi,esi
    jc r246_bad
    call r277_mark_slot
    inc esi
    jmp .L277_scan_call_args
.L277_mark_output_use:
    mov edi,[r14+4]
    call r277_mark_slot
.L277_mark_record_done:
    inc r11d
    jmp .L277_scan_record
.L277_next_function:
    inc r12d
    jmp .L277_scan_functions
.L277_scan_eligible:
    xor r12d,r12d
.L277_eligible_fn:
    cmp r12d,[rip+r247_functions]
    jae .L277_prepare_finish
    mov rbx,r12
    shl rbx,6
    add rbx,[rip+r247_table]
    mov r11d,[rbx]
    mov eax,[rbx+4]
    add eax,r11d
    jc r246_bad
    mov [rip+r277_fnend],eax
.L277_eligible_record:
    cmp r11d,[rip+r277_fnend]
    jae .L277_eligible_next_fn
    mov eax,r11d
    imul rax,20
    add rax,[rip+r247_record_start]
    mov r14,rax
    movzx eax,byte ptr [r14]
    cmp eax,2
    je .L277_check_eligible
    cmp eax,3
    je .L277_check_eligible
    cmp eax,4
    je .L277_check_eligible
    cmp eax,11
    jne .L277_eligible_next
.L277_check_eligible:
    mov ecx,[r14+4]
    cmp ecx,[rbx+24]
    jae r246_bad
    add ecx,[rbx+28]
    jc r246_bad
    mov rdx,[rip+r277_used]
    cmp byte ptr [rdx+rcx],0
    jne .L277_eligible_next
    mov rdx,[rip+r277_eligible]
    mov byte ptr [rdx+r11],1
.L277_eligible_next:
    inc r11d
    jmp .L277_eligible_record
.L277_eligible_next_fn:
    inc r12d
    jmp .L277_eligible_fn
.L277_prepare_finish:
    /* R278: for functions with exclusively forward control flow, the
     * independent guard can consider reads strictly AFTER each definition.
     * Reads in the same instruction consume the previous value. Acyclic
     * forward CFGs never transfer control to an earlier record. The
     * original whole-function eligibility remains in force for any
     * function with even one possible backedge. */
    call r278_forward_suffix_eligibility
    pop r11
    pop r14
    pop r12
    pop rbx
.L277_prepare_done:
    ret


/* Independent reverse source-register scan for forward-only CFGs.
 * R277's whole-function gate conservatively keeps a dead definition if
 * its register was EVER read, including before the definition. This pass
 * uses the same over-approximate operand classifier, but only reads with
 * greater GLOBAL record ordinals can keep a forward-only definition live.
 * Any jump/conditional branch whose target is <= its own ordinal disables
 * the refinement for the whole function (including unreachable backedges).
 * r277_eligible remains the union of the old safe gate and this new gate;
 * r277_collect independently clears eligibility for demanded SSA origins.
 * No extra mmap reservation: the global-used slots are recycled once the
 * R277 whole-function eligibility pass has finished.
 * Input: r277_prepare has saved callee registers RBX/R12/R14/R11.
 */
r278_forward_suffix_eligibility:
    xor r12d,r12d
.L278_function:
    cmp r12d,[rip+r247_functions]
    jae .L278_done
    mov rbx,r12
    shl rbx,6
    add rbx,[rip+r247_table]
    mov r11d,[rbx]
    mov ecx,[rbx+4]
    add ecx,r11d
    jc r246_bad
    mov [rip+r277_fnend],ecx
.L278_forward_check:
    cmp r11d,[rip+r277_fnend]
    jae .L278_forward_ready
    mov eax,r11d
    imul rax,20
    add rax,[rip+r247_record_start]
    mov r14,rax
    movzx eax,byte ptr [r14]
    cmp eax,7
    je .L278_check_target
    cmp eax,8
    jne .L278_check_next
.L278_check_target:
    mov eax,[r14+16]
    cmp eax,r11d
    jbe .L278_next_fn  /* cyclic or backward CFG: retain R277 */
.L278_check_next:
    inc r11d
    jmp .L278_forward_check
.L278_forward_ready:
    /* Clear only THIS function's independently verified global slot
     * span. The previous pass has already consumed the original bitmap. */
    mov ecx,[rbx+24]
    mov edi,[rbx+28]
    add rdi,[rip+r277_used]
    xor eax,eax
    rep stosb
    mov r11d,[rip+r277_fnend]
.L278_reverse:
    cmp r11d,[rbx]
    jbe .L278_next_fn
    dec r11d
    mov eax,r11d
    imul rax,20
    add rax,[rip+r247_record_start]
    mov r14,rax
    movzx eax,byte ptr [r14]
    cmp eax,2
    je .L278_candidate
    cmp eax,3
    je .L278_candidate
    cmp eax,4
    je .L278_candidate
    cmp eax,11
    jne .L278_record_uses
.L278_candidate:
    mov ecx,[r14+4]
    cmp ecx,[rbx+24]
    jae r246_bad
    add ecx,[rbx+28]
    jc r246_bad
    mov rdx,[rip+r277_used]
    cmp byte ptr [rdx+rcx],0
    jne .L278_record_uses
    mov rdx,[rip+r277_eligible]
    mov byte ptr [rdx+r11],1
.L278_record_uses:
    /* Deliberately over-approximate source reads. Extra marks only
     * inhibit DCE. Do not mark a def's destination until the explicit
     * exception cases below: these opcodes read field [4]. */
    mov edi,[r14+8]
    call r277_mark_slot
    mov edi,[r14+12]
    call r277_mark_slot
    mov edi,[r14+16]
    call r277_mark_slot
    movzx eax,byte ptr [r14]
    cmp eax,6
    je .L278_output_read
    cmp eax,110
    je .L278_output_read
    cmp eax,25
    je .L278_output_read
    cmp eax,5
    jne .L278_reverse
    xor esi,esi
.L278_call_arg:
    cmp esi,[r14+16]
    jae .L278_reverse
    mov edi,[r14+12]
    add edi,esi
    jc r246_bad
    call r277_mark_slot
    inc esi
    jmp .L278_call_arg
.L278_output_read:
    mov edi,[r14+4]
    call r277_mark_slot
    jmp .L278_reverse
.L278_next_fn:
    inc r12d
    jmp .L278_function
.L278_done:
    ret

/* EDI is a candidate local source vreg; valid values are mapped to global
 * slot ordinals. Preserve the scan loop's RBX/R11/R12/R14/ESI registers. */
r277_mark_slot:
    cmp edi,[rbx+24]
    jae .L277_mark_slot_done
    add edi,[rbx+28]
    jc r246_bad
    mov rdx,[rip+r277_used]
    mov byte ptr [rdx+rdi],1
.L277_mark_slot_done:
    ret

/* Calling convention:
 * RDI = origins (u32 records / id); RSI = SSA live bitset (u8/id)
 * ECX = last assigned 1-based SSA ID; R8D = first GLOBAL record ordinal
 * R9D = number of records; R10D = 1 if origins are LOCAL records,
 * 0 if origins are GLOBAL records. Preserves RBX/R12/R14/R15.
 *
 * We do not use source-register liveness to decide whether to elide a write:
 * every distinct SSA *definition* must be either live or proved dead.
 */
r277_collect:
    cmp dword ptr [rip+r277_dce],0
    je .L277_collect_done
    mov [rip+r277_origins],rdi
    mov [rip+r277_live],rsi
    mov [rip+r277_last_id],ecx
    mov [rip+r277_first],r8d
    mov [rip+r277_n],r9d
    mov [rip+r277_local],r10d
    xor r11d,r11d
.L277_mark:
    cmp r11d,[rip+r277_n]
    jae .L277_roots
    mov eax,[rip+r277_first]
    add eax,r11d
    jc r246_bad
    cmp eax,[rip+r246_records]
    jae r246_bad
    mov rdx,rax
    imul rdx,20
    add rdx,[rip+r247_record_start]
    /* The independent use scan must find NO source-register use of this
     * definition's destination anywhere in the containing function. */
    mov rdx,[rip+r277_eligible]
    cmp byte ptr [rdx+rax],1
    jne .L277_mark_next
    mov rdx,[rip+r277_mask]
    mov byte ptr [rdx+rax],1
.L277_mark_next:
    inc r11d
    jmp .L277_mark
.L277_roots:
    /* PHI identities (-2) and formal parameters (-1) are not machine
     * definitions. Every live instruction origin must be in this function. */
    mov r11d,1
.L277_live_next:
    cmp r11d,[rip+r277_last_id]
    ja .L277_collect_done
    mov rdx,[rip+r277_live]
    cmp byte ptr [rdx+r11],0
    je .L277_live_advance
    mov rdx,[rip+r277_origins]
    mov eax,[rdx+r11*4]
    cmp eax,-1
    je .L277_live_advance
    cmp eax,-2
    je .L277_live_advance
    cmp dword ptr [rip+r277_local],0
    je .L277_origin_global
    cmp eax,[rip+r277_n]
    jae r246_bad
    add eax,[rip+r277_first]
    jc r246_bad
    jmp .L277_keep
.L277_origin_global:
    cmp eax,[rip+r277_first]
    jb r246_bad
    mov ecx,eax
    sub ecx,[rip+r277_first]
    cmp ecx,[rip+r277_n]
    jae r246_bad
.L277_keep:
    cmp eax,[rip+r246_records]
    jae r246_bad
    mov rdx,[rip+r277_mask]
    mov byte ptr [rdx+rax],0
.L277_live_advance:
    inc r11d
    jmp .L277_live_next
.L277_collect_done:
    ret

.section .bss
.p2align 3
r277_mask: .skip 8
r277_eligible: .skip 8
r277_used: .skip 8
r277_size: .skip 8
r277_fnend: .skip 4
r277_origins: .skip 8
r277_live: .skip 8
r277_first: .skip 4
r277_n: .skip 4
r277_last_id: .skip 4
r277_local: .skip 4
