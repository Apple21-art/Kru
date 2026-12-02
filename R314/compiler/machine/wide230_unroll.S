/* R234 size-bounded scalar loop unrolling after the typed live-CFG verifier.
 *
 * Fold every other latch into a fallthrough to a copy of the original
 * header/body. Both iterations retain their original exit tests. Internal
 * edges are rebased to the copied records. External edges and checked traps
 * retain the same destination. Physical homes, memory/FP state, and the
 * relative execution order inside each iteration are unchanged.
 *
 * R232: schedule independent scalar candidates beside previously proven
 * SIMD loops.  Each scalar candidate is checked against every selected
 * vector interval before examining its body. Nested and overlapping
 * candidates keep the original scalar path. Both optimizers share the
 * allocator's bounded backedge list and leave effects untouched.
 */
.equ R230_UNROLL_RECORDS,36
.equ R230_UNROLL_BYTES,384
/* R234: keep duplicated bytecode useful in hot loops without allowing one
 * function to spend the entire instruction cache on 32 large clones. */
.equ R234_UNROLL_MAX_CLONE_BYTES,256
.equ R234_UNROLL_FUNCTION_BUDGET,3072
.equ R230_CLONE_FIXUP,0x10000000

.section .text
/* RBX function ordinal. Called after register allocation, once per function. */
r230_unroll_scan:
    mov dword ptr [rip+r230_unroll_end],-1
    cmp dword ptr [rip+r230_scalar],0
    jne .L230_unroll_ineligible
    cmp dword ptr [rip+r234_no_unroll],0
    jne .L230_unroll_ineligible
    cmp dword ptr [rip+r194_intervals_valid],0
    je .L230_unroll_ineligible
    /* R233: bounded *accepted* clones, not a whole-function edge gate.
     * The cross-latch check below still examines every existing edge. */
    cmp dword ptr [rip+r233_unroll_emitted],32
    jae .L230_unroll_ineligible
    push r14
    mov r14d,[rip+r231_unroll_cursor]
    cmp r14d,[rip+r194_loop_count]
    jae .L231_unroll_no_more
.L230_unroll_candidate:
    lea rsi,[rip+r194_loop_to]
    mov r11d,[rsi+r14*4]
    dec r11d
    lea rsi,[rip+r194_loop_from]
    mov r10d,[rsi+r14*4]
    dec r10d
    mov eax,r11d
    sub eax,r10d
    cmp eax,R230_UNROLL_RECORDS
    ja .L230_unroll_next_candidate
    /* Do not clone a SIMD loop, or anything enclosing/intersecting one.
     * Range comparison uses original Machine ordinals, not code offsets.
     * R10/R11 are preserved and the R233 compact 32-byte proof row format. */
    xor edi,edi
    mov ecx,[rip+r231_vec_count]
    lea rsi,[rip+r231_vec_table]
.L232_unroll_vec_overlap:
    cmp edi,ecx
    jae .L232_unroll_vec_clear
    mov eax,edi
    shl eax,5
    mov edx,[rsi+rax]
    cmp r11d,edx
    jb .L232_unroll_vec_next
    mov edx,[rsi+rax+4]
    cmp r10d,edx
    jbe .L230_unroll_next_candidate
.L232_unroll_vec_next:
    inc edi
    jmp .L232_unroll_vec_overlap
.L232_unroll_vec_clear:
    xor edi,edi
    lea rsi,[rip+r194_loop_to]
.L230_unroll_check_latches:
    cmp edi,[rip+r194_loop_count]
    je .L230_unroll_check_body
    mov eax,[rsi+rdi*4]
    dec eax
    cmp eax,r10d
    jb .L230_unroll_next_latch
    cmp eax,r11d
    jb .L230_unroll_next_candidate
.L230_unroll_next_latch:
    inc edi
    jmp .L230_unroll_check_latches
.L230_unroll_check_body:
    mov eax,r11d
    call rec_address
    cmp byte ptr [rax],7                  /* unconditional latch */
    jne .L230_unroll_next_candidate
    mov edi,r10d
    xor r8d,r8d                          /* live work count */
    xor r9d,r9d                          /* outgoing conditional edge */
    lea rdx,[rip+o182_dead]
.L230_unroll_scan_loop:
    cmp edi,r11d
    je .L230_unroll_scan_done
    cmp byte ptr [rdx+rdi],0
    jne .L230_unroll_scan_next
    mov eax,edi
    call rec_address
    movzx ecx,byte ptr [rax]
    cmp ecx,8
    je .L230_unroll_conditional
    /* Native 32/64-bit constant, transfer, integer ALU and jumps only. */
    cmp ecx,51
    ja .L230_unroll_next_candidate
    bt qword ptr [rip+r230_unroll_ops],rcx
    jnc .L230_unroll_next_candidate
    inc r8d
    jmp .L230_unroll_scan_next
.L230_unroll_conditional:
    cmp [rax+7],r11d
    jbe .L230_unroll_scan_next
    inc r9d
.L230_unroll_scan_next:
    inc edi
    jmp .L230_unroll_scan_loop
.L230_unroll_scan_done:
    test r9d,r9d
    jz .L230_unroll_next_candidate
    cmp r8d,8
    jb .L230_unroll_next_candidate
    mov [rip+r230_unroll_start],r10d
    mov [rip+r230_unroll_end],r11d
    /* Continue at the next latch after this candidate is emitted. */
    lea eax,[r14+1]
    mov [rip+r231_unroll_cursor],eax
    pop r14
    ret
.L230_unroll_next_candidate:
    inc r14d
    cmp r14d,[rip+r194_loop_count]
    jb .L230_unroll_candidate
.L231_unroll_no_more:
    pop r14
.L230_unroll_ineligible:
    ret

/* Called for JMP before emitting its regular rel32. Return CF=1 when the
 * latch was replaced with the duplicate and one final branch to the header.
 * r8d/r9d/r14/rbx and r12 input are preserved. */
r230_unroll_latch:
    cmp r8d,[rip+r230_unroll_end]
    jne .L230_unroll_plain
    mov r10d,[rip+r230_unroll_start]
    lea r11,[rip+outbuf]
    lea rsi,[rip+rec_codeoff]
    mov eax,[rsi+r10*4]
    add r11,rax                          /* original header address */
    mov rax,r15
    sub rax,r11                         /* copy byte length */
    cmp eax,R230_UNROLL_BYTES
    ja .L234_unroll_skip_clone
    /* The opt-in aggressive policy preserves the former R233 behavior. */
    cmp dword ptr [rip+r234_aggressive],0
    jne .L234_unroll_aggressive
    /* A fixed per-loop upper bound prevents large loops being cloned.
     * Select another candidate instead of stalling later unrolls. */
    cmp eax,R234_UNROLL_MAX_CLONE_BYTES
    ja .L234_unroll_skip_clone
 .L234_unroll_aggressive:
    lea rdx,[rip+outbuf+MAX_OUTPUT-256]
    lea rcx,[r15+rax+5]
    cmp rcx,rdx
    ja .L234_unroll_skip_clone
    mov edx,[rip+fix_count]
    /* The scalar whitelist has no opcode with more than 3 rel32 uses. */
    cmp edx,65535-3*R230_UNROLL_RECORDS-1
    ja .L234_unroll_skip_clone
    /* Bound aggregate cloned bytes for this function. Use the original
     * copied-byte length, excluding the one extra rel32 latch JMP. */
    cmp dword ptr [rip+r234_aggressive],0
    jne .L234_unroll_copy
    mov ecx,[rip+r234_unroll_bytes_used]
    add ecx,eax
    cmp ecx,[rip+r235_unroll_budget]
    ja .L234_unroll_skip_clone
    mov [rip+r234_unroll_bytes_used],ecx
.L234_unroll_copy:
    mov rdi,r15
    mov rsi,r11
    mov ecx,eax
    rep movsb
    mov r15,rdi
    /* ELF offsets are deferred until publication. Scan only contiguous
     * fixups emitted for the original body, backwards from its latch. */
    mov esi,eax                           /* address delta of the copy */
    mov rdi,r15                           /* cursor restored after fixups */
    mov r10d,edx                          /* old fixup index */
.L230_unroll_fix_next:
    test r10d,r10d
    jz .L230_unroll_emit_backedge
    dec r10d
    lea rcx,[rip+fix_ptr]
    mov r15,[rcx+r10*8]
    cmp r15,r11
    jb .L230_unroll_emit_backedge
    add r15,rsi
    lea rcx,[rip+fix_target]
    mov eax,[rcx+r10*4]
    cmp eax,[rip+r230_unroll_start]
    jb .L230_unroll_record_fix
    cmp eax,r8d
    ja .L230_unroll_record_fix           /* also excludes trap/other flags */
    lea rcx,[rip+rec_codeoff]
    mov eax,[rcx+rax*4]
    add eax,esi
    or eax,R230_CLONE_FIXUP
.L230_unroll_record_fix:
    call record_fixup
    jmp .L230_unroll_fix_next
.L230_unroll_emit_backedge:
    mov r15,rdi
    BYTE 0xe9
    mov eax,[r14+7]
    call record_fixup
    /* Clone is committed; search for another independent scalar loop.
     * The scan uses scratch registers that belong to the codegen loop. */
    push r8
    push r9
    push r10
    push r11
    push r14
    inc dword ptr [rip+r233_unroll_emitted]
    call r230_unroll_scan
    pop r14
    pop r11
    pop r10
    pop r9
    pop r8
    stc
    ret
/* The candidate was proved safe, but its code-growth cost was rejected.
 * Advance selection at its original latch, exactly as for a committed clone.
 * Preserve every live codegen register, then emit the ordinary JMP. */
.L234_unroll_skip_clone:
    push r8
    push r9
    push r10
    push r11
    push r14
    call r230_unroll_scan
    pop r14
    pop r11
    pop r10
    pop r9
    pop r8
.L230_unroll_plain:
    clc
    ret

r230_patch_clone:
    mov eax,ecx
    and eax,R230_CLONE_FIXUP-1
    jmp patch_target

/* Width-checked immediate lowering for a shift whose count is defined by its
 * previous live CONST. The current instruction must have no ingress edge.
 * Scope the proof to the final live Machine stream, including packet input. */
r230_emit_shift:
    call r230_prove_shift
    jnc .L230_shift_unknown
    test r11b,1
    jz .L230_shift_encode
    BYTE 0x48
.L230_shift_encode:
    and r11b,0xfe
    BYTE 0xc1; BYTE r11b; BYTE dl
    stc
    ret

/* A single final live use means the constant's physical write is redundant
 * when the next record uses its literal encoding. */
r230_skip_shift_const:
    cmp byte ptr [r14],1
    jne .L230_shift_unknown
    cmp dword ptr [rip+r230_scalar],0
    jne .L230_shift_unknown
    lea eax,[r8+1]
    cmp eax,r9d
    jae .L230_shift_unknown
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+rax],0
    jne .L230_shift_unknown
    movzx edi,word ptr [r14+1]
    lea rsi,[rip+p182_stamp]
    lea ecx,[rbx+0x40000000]
    cmp [rsi+rdi*4],ecx
    jne .L230_shift_unknown
    lea rsi,[rip+p182_count]
    cmp dword ptr [rsi+rdi*4],1
    jne .L230_shift_unknown
    call rec_address
    push r8
    push r10
    push r14
    inc r8d
    mov r14,rax
    movzx r10d,byte ptr [rax]
    call r230_prove_shift
    pop r14
    pop r10
    pop r8
    ret

/* CF=1 returns count EDX and ModRM R11B, low bit selecting operand width. */
r230_prove_shift:
    lea eax,[r10-22]
    cmp eax,19
    ja .L230_shift_unknown
    lea rsi,[rip+r230_shift_ops]
    movzx r11d,byte ptr [rsi+rax]
    test r11d,r11d
    jz .L230_shift_unknown
    cmp dword ptr [rip+r230_scalar],0
    jne .L230_shift_unknown
    lea rsi,[rip+first_rec]
    cmp r8d,[rsi+rbx*4]
    jbe .L230_shift_unknown
    lea rsi,[rip+r209_target_bits]
    bt qword ptr [rsi],r8
    jc .L230_shift_unknown
    lea eax,[r8-1]
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+rax],0
    jne .L230_shift_unknown
    call rec_address
    cmp byte ptr [rax],1
    jne .L230_shift_unknown
    movzx ecx,word ptr [r14+5]
    cmp cx,[rax+1]
    jne .L230_shift_unknown
    mov edx,[rax+7]
    cmp edx,64
    jae .L230_shift_unknown
    mov edi,64
    test r11b,1
    jnz .L230_shift_width
    call gen_shift_width188
.L230_shift_width:
    cmp edx,edi
    jae .L230_shift_unknown
    stc
    ret
.L230_shift_unknown:
    clc
    ret

.section .rodata
.p2align 3
r230_unroll_ops:
    /* CONST, arithmetic, JMP, comparisons, COPY, shifts and rotates.
     * Explicit gaps omit effects, calls, return and stack inspection. */
    .equ R230_OPS_BASIC, ((1<<5)-(1<<1)) | (1<<7) | (1<<9) | (1<<11) | (1<<12)
    .equ R230_OPS_INT, ((1<<38)-(1<<14)) | ((1<<42)-(1<<39)) | ((1<<52)-(1<<48))
    .quad R230_OPS_BASIC|R230_OPS_INT
r230_shift_ops:
    .byte 0xe0,0xf8,0,0,0,0,0,0xe1,0xf9,0
    .byte 0,0,0xe9,0,0,0,0,0,0,0xe8

.section .bss
.p2align 2
r230_unroll_start: .skip 4
r230_unroll_end: .skip 4

/* Persistent selection cursor is reset once per function by r230_vec_scan. */
.section .bss
.p2align 2
r231_unroll_cursor: .skip 4
r233_unroll_emitted: .skip 4
r234_unroll_bytes_used: .skip 4
r235_unroll_budget: .skip 4
