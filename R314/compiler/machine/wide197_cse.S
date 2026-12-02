/* Kru R197: conservative basic-block native common-subexpression elimination.
 *
 * This pass runs on *already verified*, type-checked and locally folded
 * Machine records, before R182's dead-value elimination. It is independent
 * of the emitter and works at 16-bit virtual-ID granularity, not colored
 * frame-slot granularity. The CSE key is opcode, ordered operands and their
 * last-defining record ordinals. A hit is legal only if the old result has
 * not been redefined. A target entry, call, branch, jump or return starts a
 * new epoch; no speculative movement across control flow is attempted.
 * Only total, integer scalar operations are eligible: never trap-producing
 * division/shift, FP, memory reads/writes or I/O. Four-way associative cache
 * collisions or stale entries simply miss, so they can never introduce incorrect reuse.
 *
 * The compiler is one-shot, single-threaded; record ordinals are unique
 * across all functions. c197_versions need not be cleared between functions,
 * because table epochs prevent reuse between functions, and source values
 * retain a stable version until their first in-function definition.
 */
.section .text
wide197_cse:
    mov dword ptr [rip+c197_epoch],1
    xor ebx,ebx
.L197_function:
    cmp ebx,[rip+nf]
    jae .L197_done
    inc dword ptr [rip+c197_epoch]
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L197_record:
    cmp r8d,r9d
    jae .L197_next_fn
    lea rsi,[rip+o182_target]
    cmp byte ptr [rsi+r8],0
    je .L197_not_target
    inc dword ptr [rip+c197_epoch]
.L197_not_target:
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx r10d,byte ptr [r14]
    cmp r10d,6
    je .L197_barrier
    cmp r10d,7
    je .L197_barrier
    cmp r10d,8
    je .L197_barrier
    cmp r10d,5
    je .L197_call
    /* All other instructions have an output virtual ID in +1. Pure
     * eligible operators are selected explicitly, not by an unsafe range. */
    cmp r10d,2
    je .L197_pure
    cmp r10d,3
    je .L197_pure
    cmp r10d,4
    je .L197_pure
    cmp r10d,9
    je .L197_pure
    cmp r10d,12
    je .L197_pure
    cmp r10d,14
    je .L197_pure
    cmp r10d,15
    je .L197_pure
    cmp r10d,16
    je .L197_pure
    cmp r10d,19
    je .L197_pure
    cmp r10d,20
    je .L197_pure
    cmp r10d,21
    je .L197_pure
    cmp r10d,24
    je .L197_pure
    cmp r10d,26
    je .L197_pure
    cmp r10d,27
    je .L197_pure
    cmp r10d,28
    je .L197_pure
    cmp r10d,33
    je .L197_pure
    cmp r10d,37
    je .L197_pure
    cmp r10d,48
    je .L197_pure
    cmp r10d,49
    je .L197_pure
    cmp r10d,50
    je .L197_pure
    cmp r10d,51
    je .L197_pure
    cmp r10d,89              /* pure order-sensitive copysign64 */
    je .L197_pure
    /* R208: only exact, total, fenv-independent bit operations; 98..101
     * read or change live MXCSR and must never be CSE'd. Unary opcodes have
     * verified b=0, so the ordered key includes an inert zero ID. */
    cmp r10d,90
    jb .L208_cse_done
    cmp r10d,97
    jbe .L197_pure
.L208_cse_done:
    jmp .L197_update_dest
.L197_pure:
    /* All records have been independently validated. Respect third-field
     * semantics by only reusing the binary operators with a zero immediate. */
    cmp dword ptr [r14+7],0
    jne .L197_update_dest
    movzx esi,word ptr [r14+3]
    movzx edi,word ptr [r14+5]
    /* Only the mathematically commutative integer instructions may use
     * operand-order-independent keys. Signedness does not change bitwise
     * equality, wrapping addition, multiplication, or boolean bit ops. */
    cmp r10d,2
    je .L197_commute
    cmp r10d,4
    je .L197_commute
    cmp r10d,9
    je .L197_commute
    cmp r10d,14
    je .L197_commute
    cmp r10d,15
    je .L197_commute
    cmp r10d,19
    jb .L197_ordered
    cmp r10d,21
    jbe .L197_commute
    cmp r10d,26
    jb .L197_ordered
    cmp r10d,28
    ja .L197_ordered
.L197_commute:
    cmp esi,edi
    jbe .L197_ordered
    xchg esi,edi
.L197_ordered:
    mov [rip+c197_current_a],si
    mov [rip+c197_current_b],di
    /* Set hash independent of definition versions; probe four ways. */
    mov eax,esi
    imul eax,eax,8191
    mov edx,edi
    imul edx,edx,65537
    xor eax,edx
    mov edx,r10d
    imul edx,edx,257
    xor eax,edx
    and eax,1023
    shl eax,2
    mov [rip+c198_setbase],eax
    mov r11d,eax
    lea rdx,[rip+c197_versions]
    mov eax,[rdx+rsi*4]
    mov [rip+c197_src_a_version],eax
    mov eax,[rdx+rdi*4]
    mov [rip+c197_src_b_version],eax
    /* Four-way set-associative cache, no stale expression reuse across blocks. */
.L198_probe:
    movzx esi,word ptr [rip+c197_current_a]
    movzx edi,word ptr [rip+c197_current_b]
    lea rdx,[rip+c197_entry_epoch]
    mov eax,[rdx+r11*4]
    cmp eax,[rip+c197_epoch]
    jne .L197_install
    lea rdx,[rip+c197_entry_op]
    cmp byte ptr [rdx+r11],r10b
    jne .L198_probe_next
    lea rdx,[rip+c197_entry_a]
    cmp word ptr [rdx+r11*2],si
    jne .L198_probe_next
    lea rdx,[rip+c197_entry_b]
    cmp word ptr [rdx+r11*2],di
    jne .L198_probe_next
    lea rdx,[rip+c197_entry_a_version]
    mov eax,[rdx+r11*4]
    cmp eax,[rip+c197_src_a_version]
    jne .L198_probe_next
    lea rdx,[rip+c197_entry_b_version]
    mov eax,[rdx+r11*4]
    cmp eax,[rip+c197_src_b_version]
    jne .L198_probe_next
    lea rdx,[rip+c197_entry_result]
    movzx esi,word ptr [rdx+r11*2]
    lea rdx,[rip+c197_versions]
    mov eax,[rdx+rsi*4]
    lea rdx,[rip+c197_entry_result_version]
    cmp eax,[rdx+r11*4]
    jne .L198_probe_next
    /* Hit: replace this redundant, nontrapping integer operation with a
     * typed COPY; existing destination is unchanged. Both input and result
     * type were validated in the earlier, same-op expression. */
    mov byte ptr [r14],11
    mov word ptr [r14+3],si
    mov word ptr [r14+5],0
    mov dword ptr [r14+7],0
    inc dword ptr [rip+c197_hits]
    jmp .L197_update_dest
.L198_probe_next:
    inc r11d
    mov eax,[rip+c198_setbase]
    add eax,4
    cmp r11d,eax
    jb .L198_probe
    /* Full set: bounded round-robin victim. Never use a stale record. */
    mov eax,[rip+c198_setbase]
    shr eax,2
    lea rdx,[rip+c198_victim]
    movzx r11d,byte ptr [rdx+rax]
    inc byte ptr [rdx+rax]
    and byte ptr [rdx+rax],3
    add r11d,[rip+c198_setbase]
    jmp .L197_install
.L197_install:
    lea rdx,[rip+c197_entry_epoch]
    mov eax,[rip+c197_epoch]
    mov [rdx+r11*4],eax
    lea rdx,[rip+c197_entry_op]
    mov [rdx+r11],r10b
    movzx esi,word ptr [rip+c197_current_a]
    movzx edi,word ptr [rip+c197_current_b]
    lea rdx,[rip+c197_entry_a]
    mov [rdx+r11*2],si
    lea rdx,[rip+c197_entry_b]
    mov [rdx+r11*2],di
    mov eax,[rip+c197_src_a_version]
    lea rdx,[rip+c197_entry_a_version]
    mov [rdx+r11*4],eax
    mov eax,[rip+c197_src_b_version]
    lea rdx,[rip+c197_entry_b_version]
    mov [rdx+r11*4],eax
    movzx esi,word ptr [r14+1]
    lea rdx,[rip+c197_entry_result]
    mov [rdx+r11*2],si
    mov eax,r8d
    inc eax
    lea rdx,[rip+c197_entry_result_version]
    mov [rdx+r11*4],eax
.L197_update_dest:
    movzx esi,word ptr [r14+1]
    lea rdx,[rip+c197_versions]
    mov eax,r8d
    inc eax
    mov [rdx+rsi*4],eax
    jmp .L197_next_record
.L197_call:
    /* A call defines its result, then conservatively cuts the block. */
    movzx esi,word ptr [r14+1]
    lea rdx,[rip+c197_versions]
    mov eax,r8d
    inc eax
    mov [rdx+rsi*4],eax
.L197_barrier:
    inc dword ptr [rip+c197_epoch]
.L197_next_record:
    inc r8d
    jmp .L197_record
.L197_next_fn:
    inc ebx
    jmp .L197_function
.L197_done:
    ret

.section .bss
.p2align 4
c197_epoch:                  .skip 4
c198_setbase:                .skip 4
c198_victim:                 .skip 1024
c197_hits:                   .skip 4
c197_src_a_version:          .skip 4
c197_src_b_version:          .skip 4
c197_current_a:              .skip 2
c197_current_b:              .skip 2
c197_versions:               .skip 262144
c197_entry_epoch:            .skip 32768
c197_entry_op:               .skip 4096
c197_entry_a:                .skip 8192
c197_entry_b:                .skip 8192
c197_entry_result:           .skip 8192
c197_entry_a_version:        .skip 32768
c197_entry_b_version:        .skip 32768
c197_entry_result_version:   .skip 32768
