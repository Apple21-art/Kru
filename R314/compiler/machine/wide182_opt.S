/* R182. Native, bounded typed constant propagation for KRMAC178.
 * Runs after shape/type validation and before Machine verification/codegen.
 * Facts are local to straight-line regions: every branch destination, branch,
 * return and call invalidates the fact epoch. No speculative traps or FP folds.
 * Register IDs are native u16; this file never narrows or renumbers them.
 */
.section .text
wide182_optimize:
    /* Mark every incoming control-flow target, before modifying any branch. */
    lea rdi,[rip+o182_target]
    xor eax,eax
    mov ecx,65536/8
    rep stosq
    xor r8d,r8d
.o_mark:
    cmp r8d,[rip+nr]
    jae .o_mark_done
    mov eax,r8d
    call rec_address
    movzx edx,byte ptr [rax]
    cmp edx,7
    je .o_mark_edge
    cmp edx,8
    jne .o_mark_next
.o_mark_edge:
    mov edx,[rax+7]
    lea rsi,[rip+o182_target]
    mov byte ptr [rsi+rdx],1
.o_mark_next:
    inc r8d
    jmp .o_mark
.o_mark_done:
    mov dword ptr [rip+o182_epoch],1
    xor ebx,ebx
.o_function:
    cmp ebx,[rip+nf]
    jae .o_done
    inc dword ptr [rip+o182_epoch]
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.o_record:
    cmp r8d,r9d
    jae .o_next_function
    lea rsi,[rip+o182_target]
    cmp byte ptr [rsi+r8],0
    je .o_no_target
    inc dword ptr [rip+o182_epoch]
.o_no_target:
    mov eax,r8d
    call rec_address
    mov r14,rax
    movzx r10d,byte ptr [r14]
    /* R188: narrow values are normalized on each native write. Do not
     * propagate wider host-width constants across their tagged definitions
     * until an independently checked width-aware evaluator exists. */
    cmp r10d,98
    je .o_effect
    cmp r10d,99
    je .o_effect
    cmp r10d,100
    je .o_effect
    cmp r10d,101
    je .o_effect
    cmp r10d,102
    je .o_effect
    cmp r10d,5
    je .o_call
    cmp r10d,103
    je .o_effect
    cmp r10d,104
    je .o_effect
    cmp r10d,105
    je .o_effect
    cmp r10d,6
    je .o_barrier
    cmp r10d,7
    je .o_barrier
    cmp r10d,8
    je .o_branch
    lea rsi,[rip+tagptr]
    mov rsi,[rsi+rbx*8]
    movzx edi,word ptr [r14+1]
    movzx edi,byte ptr [rsi+rdi]
    cmp edi,5
    jb .o_narrow_ok
    cmp edi,8
    jbe .o_unknown
.o_narrow_ok:
    cmp r10d,7
    je .o_barrier
    cmp r10d,6
    je .o_barrier
    cmp r10d,5
    je .o_call
    cmp r10d,8
    je .o_branch
    cmp r10d,1
    je .o_const
    cmp r10d,25
    je .o_upper
    cmp r10d,11
    je .o_copy
    cmp r10d,55               /* exact f64<->u64 bit reinterpretation */
    je .o_copy
    cmp r10d,84
    jb .o_new_ieee_done207
    cmp r10d,88
    jbe .o_ieee_unary207
    cmp r10d,89
    je .o_ieee_binary207
    cmp r10d,90
    je .o_ieee_unary208
    cmp r10d,91
    je .o_ieee_unary208
    cmp r10d,93
    je .o_ieee_unary208
    cmp r10d,94
    je .o_ieee_unary208
    cmp r10d,95
    je .o_ieee_unary208
    cmp r10d,96
    je .o_ieee_unary208
    cmp r10d,97
    je .o_ieee_unary208
    cmp r10d,92
    je .o_ieee_binary208
.o_new_ieee_done207:
    cmp r10d,2
    jb .o_unknown
    cmp r10d,4
    jbe .o_binary
    cmp r10d,9
    je .o_binary
    cmp r10d,12
    je .o_binary
    cmp r10d,14
    je .o_binary
    cmp r10d,36
    jbe .o_check_extra
    cmp r10d,43
    jbe .o_check_new
    cmp r10d,60
    je .o_effect
    cmp r10d,62
    je .o_effect
    cmp r10d,63
    je .o_effect
    cmp r10d,64
    je .o_effect
    cmp r10d,65
    je .o_effect
    cmp r10d,66
    je .o_effect
    cmp r10d,67
    je .o_effect
    cmp r10d,68
    je .o_effect
    cmp r10d,69
    je .o_effect
    cmp r10d,70
    je .o_effect
    cmp r10d,71
    je .o_effect
    cmp r10d,72
    je .o_effect
    cmp r10d,73
    je .o_effect
    cmp r10d,74
    je .o_effect
    cmp r10d,75
    je .o_effect
    cmp r10d,52
    jb .o_unknown
    cmp r10d,54
    jbe .o_effect
    cmp r10d,48
    jb .o_unknown
    cmp r10d,51
    jbe .o_binary
    jmp .o_unknown
/* Opcode38 performs I/O and must never be evaluated, hoisted, or removed. */
.o_check_new:
    cmp r10d,38
    je .o_effect
    cmp r10d,42
    je .o_effect
    cmp r10d,43
    je .o_effect
    jmp .o_binary
.o_effect:
    inc dword ptr [rip+o182_epoch]
    jmp .o_unknown
.o_check_extra:
    cmp r10d,15
    jb .o_unknown
    cmp r10d,18
    jbe .o_binary
    cmp r10d,19
    jb .o_unknown
    cmp r10d,24
    jbe .o_binary
    cmp r10d,26
    jb .o_unknown
    cmp r10d,32
    jbe .o_binary
    cmp r10d,33
    je .o_binary
    cmp r10d,37
    jbe .o_binary
    jmp .o_unknown
.o_barrier:
    inc dword ptr [rip+o182_epoch]
    jmp .o_step
.o_call:
    /* A call is an observation barrier; values could escape in future ABIs. */
    inc dword ptr [rip+o182_epoch]
    jmp .o_unknown
.o_const:
    movsxd rax,dword ptr [r14+7]
    call o182_dsttag
    cmp ecx,1
    je .o_const32
    cmp ecx,4
    jne .o_write
.o_const32:
    mov eax,eax
    jmp .o_write
.o_upper:
    mov eax,[r14+7]
    shl rax,32
    jmp .o_write
.o_copy:
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_unknown
    call o182_dsttag
    test ecx,ecx
    jz .o_unknown
    cmp ecx,1
    je .o_copy32
    cmp ecx,4
    jne .o_write
.o_copy32:
    mov eax,eax
    jmp .o_write
.o_branch:
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_barrier
    test rax,rax
    jz .o_branch_taken
    /* Always-false BRZ: target its current fallthrough, not a new label. */
    lea eax,[r8+1]
    mov [r14+7],eax
.o_branch_taken:
    mov byte ptr [r14],7
    inc dword ptr [rip+o182_epoch]
    jmp .o_step
.o_ieee_unary207:
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_unknown
    call r207_fold_ieee_unary
    jmp .o_ieee_known207
.o_ieee_binary207:
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_unknown
    mov [rip+o182_left],rax
    movzx edi,word ptr [r14+5]
    call o182_read
    jnc .o_unknown
    mov rdx,rax
    mov rax,[rip+o182_left]
    call r207_fold_ieee_binary
.o_ieee_unary208:
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_unknown
    call r208_fold_unary
    jmp .o_ieee_known207
.o_ieee_binary208:
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_unknown
    mov [rip+o182_left],rax
    movzx edi,word ptr [r14+5]
    call o182_read
    jnc .o_unknown
    mov rdx,rax
    mov rax,[rip+o182_left]
    call r208_fold_totalorder
    jmp .o_ieee_known207
.o_ieee_known207:
    /* The wire forbids raw f64 CONST; a compiler-only fact may still
     * propagate through a value that must be emitted as its original
     * typed operation.  Only i32 boolean outputs can become CONST. */
    push rax
    call o182_dsttag
    pop rax
    cmp ecx,10
    je .o_write
    call o182_rewrite_const
    jmp .o_write
.o_binary:
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_identities
    mov [rip+o182_left],rax
    movzx edi,word ptr [r14+5]
    call o182_read
    jnc .o_identities
    mov rdx,rax
    mov rax,[rip+o182_left]
    call o182_evaluate
    jnc .o_identities
    /* Compute full semantics; replace only representable constants. */
    call o182_rewrite_const
    jmp .o_write
.o_identities:
    call r200_mark_pow2
    call o182_identity
    jc .o_record /* restart single current record, transformed only once */
.o_unknown:
    movzx edi,word ptr [r14+1]
    lea rsi,[rip+o182_stamps]
    mov dword ptr [rsi+rdi*4],0
    jmp .o_step
.o_write:
    movzx edi,word ptr [r14+1]
    lea rsi,[rip+o182_values]
    mov [rsi+rdi*8],rax
    lea rsi,[rip+o182_stamps]
    mov eax,[rip+o182_epoch]
    mov [rsi+rdi*4],eax
.o_step:
    inc r8d
    jmp .o_record
.o_next_function:
    inc ebx
    jmp .o_function
.o_done:
    ret

/* Fact read: edi=wide ID, CF=1 and rax=value if valid in this region. */
o182_read:
    lea rsi,[rip+o182_stamps]
    mov eax,[rsi+rdi*4]
    cmp eax,[rip+o182_epoch]
    jne .o_no
    lea rsi,[rip+o182_values]
    mov rax,[rsi+rdi*8]
    stc
    ret
.o_no:
    clc
    ret
/* Tag of the destination virtual ID. */
o182_dsttag:
    lea rsi,[rip+tagptr]
    mov rsi,[rsi+rbx*8]
    movzx ecx,word ptr [r14+1]
    movzx ecx,byte ptr [rsi+rcx]
    ret
/* rax=full value, converts a safe constant expression into CONST or
 * CONST_HIGH. A large i64/u64 value remains as the original operation.
 * Preserve rax and facts even when no compact representation exists. */
o182_rewrite_const:
    push rax
    call o182_dsttag
    pop rax
    cmp ecx,1
    je .o_rewrite_32
    cmp ecx,4
    je .o_rewrite_32
    movsxd rdx,eax
    cmp rax,rdx
    je .o_rewrite_64_small
    test eax,eax
    jnz .o_rewrite_end
    mov rdx,rax
    shr rdx,32
    mov dword ptr [r14+7],edx
    mov byte ptr [r14],25
    jmp .o_rewrite_end
.o_rewrite_32:
    mov eax,eax /* 32-bit outputs are zero-extended by emitter */
.o_rewrite_64_small:
    mov dword ptr [r14+7],eax
    mov byte ptr [r14],1
.o_rewrite_end:
    ret

/* Evaluate only operations with fully specified, trap-free semantics.
 * Inputs rax and rdx are known full 64-bit values. CF=1 if evaluable.
 * r10d opcode, operands have identical tags (validated already).
 */
o182_evaluate:
    cmp r10d,2
    je .o_add
    cmp r10d,3
    je .o_sub
    cmp r10d,4
    je .o_mul
    cmp r10d,15
    je .o_add32
    cmp r10d,16
    je .o_sub32
    cmp r10d,9
    je .o_eq64
    cmp r10d,14
    je .o_eq32
    cmp r10d,12
    je .o_lt32
    cmp r10d,24
    je .o_lt64
    cmp r10d,33
    je .o_ult64
    cmp r10d,37
    je .o_ult32
    cmp r10d,39
    je .o_udiv32
    cmp r10d,40
    je .o_urem32
    cmp r10d,41
    je .o_shr32
    cmp r10d,19
    je .o_and32
    cmp r10d,20
    je .o_xor32
    cmp r10d,21
    je .o_or32
    cmp r10d,26
    je .o_and64
    cmp r10d,27
    je .o_xor64
    cmp r10d,28
    je .o_or64
    cmp r10d,22
    je .o_shl32
    cmp r10d,23
    je .o_sar32
    cmp r10d,29
    je .o_shl64
    cmp r10d,30
    je .o_sar64
    cmp r10d,34
    je .o_shr64
    cmp r10d,17
    je .o_sdiv32
    cmp r10d,18
    je .o_srem32
    cmp r10d,31
    je .o_sdiv64
    cmp r10d,32
    je .o_srem64
    cmp r10d,35
    je .o_udiv64
    cmp r10d,36
    je .o_urem64
    cmp r10d,48
    je .o_rol32
    cmp r10d,49
    je .o_ror32
    cmp r10d,50
    je .o_rol64
    cmp r10d,51
    je .o_ror64
    clc
    ret
.o_add:
    add rax,rdx
    jmp .o_generic_width
.o_sub:
    sub rax,rdx
    jmp .o_generic_width
.o_mul:
    imul rax,rdx
.o_generic_width:
    /* Generic arithmetic 2/3/4 uses 32-bit operations for i32/u32. */
    push rax
    call o182_dsttag
    pop rax
    cmp ecx,1
    je .o_clip32
    cmp ecx,4
    je .o_clip32
    stc
    ret
.o_add32:
    add eax,edx
    stc
    ret
.o_sub32:
    sub eax,edx
    stc
    ret
.o_and32:
    and eax,edx
    stc
    ret
.o_xor32:
    xor eax,edx
    stc
    ret
.o_or32:
    or eax,edx
    stc
    ret
.o_and64:
    and rax,rdx
    stc
    ret
.o_xor64:
    xor rax,rdx
    stc
    ret
.o_or64:
    or rax,rdx
    stc
    ret
.o_clip32:
    mov eax,eax
    stc
    ret
.o_eq64:
    cmp rax,rdx
    sete al
    movzx eax,al
    stc
    ret
.o_eq32:
    cmp eax,edx
    sete al
    movzx eax,al
    stc
    ret
.o_lt32:
    cmp eax,edx
    setl al
    movzx eax,al
    stc
    ret
.o_lt64:
    cmp rax,rdx
    setl al
    movzx eax,al
    stc
    ret
.o_ult32:
    cmp eax,edx
    setb al
    movzx eax,al
    stc
    ret
.o_ult64:
    cmp rax,rdx
    setb al
    movzx eax,al
    stc
    ret
/* All u32 operations use zero-extended operands and yield a u32. */
.o_udiv32:
.o_urem32:
    test edx,edx
    jz .o_not_fold
    mov ecx,edx
    xor edx,edx
    div ecx
    cmp r10d,40
    jne .o_div_done
    mov eax,edx
    jmp .o_div_done
.o_shr32:
    cmp rdx,32
    jae .o_not_fold
    mov ecx,edx
    shr eax,cl
    stc
    ret
.o_shl32:
    cmp rdx,32
    jae .o_not_fold
    mov ecx,edx
    shl eax,cl
    stc
    ret
.o_sar32:
    cmp rdx,32
    jae .o_not_fold
    mov ecx,edx
    sar eax,cl
    stc
    ret
.o_shl64:
    cmp rdx,64
    jae .o_not_fold
    mov ecx,edx
    shl rax,cl
    stc
    ret
.o_sar64:
    cmp rdx,64
    jae .o_not_fold
    mov ecx,edx
    sar rax,cl
    stc
    ret
.o_shr64:
    cmp rdx,64
    jae .o_not_fold
    mov ecx,edx
    shr rax,cl
    stc
    ret
/* Checked integer division: preserve exceptional behavior exactly.
 * The compiler's own IDIV/DIV executes only for proven safe constants. */
.o_sdiv32:
.o_srem32:
    test edx,edx
    jz .o_not_fold
    cmp eax,0x80000000
    jne .o_s32_safe
    cmp edx,-1
    je .o_not_fold
.o_s32_safe:
    mov ecx,edx
    cdq
    idiv ecx
    cmp r10d,18
    jne .o_div_done
    mov eax,edx
    jmp .o_div_done
.o_sdiv64:
.o_srem64:
    test rdx,rdx
    jz .o_not_fold
    mov rcx,0x8000000000000000
    cmp rax,rcx
    jne .o_s64_safe
    cmp rdx,-1
    je .o_not_fold
.o_s64_safe:
    mov rcx,rdx
    cqo
    idiv rcx
    cmp r10d,32
    jne .o_div_done
    mov rax,rdx
    jmp .o_div_done
.o_udiv64:
.o_urem64:
    test rdx,rdx
    jz .o_not_fold
    mov rcx,rdx
    xor edx,edx
    div rcx
    cmp r10d,36
    jne .o_div_done
    mov rax,rdx
.o_div_done:
    stc
    ret
.o_rol32:
    mov ecx,edx
    rol eax,cl
    stc
    ret
.o_ror32:
    mov ecx,edx
    ror eax,cl
    stc
    ret
.o_rol64:
    mov ecx,edx
    rol rax,cl
    stc
    ret
.o_ror64:
    mov ecx,edx
    ror rax,cl
    stc
    ret
.o_not_fold:
    clc
    ret

/* Conservative algebraic identities across arbitrary dynamic source.
 * Does not erase checked division or shifts, or any FP opcode.
 * Return CF=1 only after a real change; returns same record for rescan.
 */
o182_identity:
    movzx eax,word ptr [r14+3]
    movzx edx,word ptr [r14+5]
    cmp eax,edx
    jne .o_try_zeros
    cmp r10d,9
    je .o_true
    cmp r10d,14
    je .o_true
    cmp r10d,12
    je .o_false
    cmp r10d,24
    je .o_false
    cmp r10d,33
    je .o_false
    cmp r10d,37
    je .o_false
    cmp r10d,19
    je .o_copy_left
    cmp r10d,21
    je .o_copy_left
    cmp r10d,26
    je .o_copy_left
    cmp r10d,28
    je .o_copy_left
    cmp r10d,3
    je .o_false
    cmp r10d,16
    je .o_false
    cmp r10d,20
    je .o_false
    cmp r10d,27
    je .o_false
.o_try_zeros:
    /* x + 0, x - 0 and x * 0/1/2 are always exact for integer widths. */
    cmp r10d,2
    je .o_simple_add
    cmp r10d,15
    je .o_simple_add
    cmp r10d,3
    je .o_simple_sub
    cmp r10d,16
    je .o_simple_sub
    cmp r10d,4
    je .o_simple_mul
    cmp r10d,19
    je .o_simple_and
    cmp r10d,26
    je .o_simple_and
    cmp r10d,20
    je .o_simple_xor_or
    cmp r10d,21
    je .o_simple_xor_or
    cmp r10d,27
    je .o_simple_xor_or
    cmp r10d,28
    je .o_simple_xor_or
    clc
    ret
.o_simple_and:
    /* x & 0 == 0. Total, effect-free 32/64-bit integer op only. */
    movzx edi,word ptr [r14+5]
    call o182_read
    jc .o_and_right_known
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_no_change
    test rax,rax
    je .o_false
    jmp .o_no_change
.o_and_right_known:
    test rax,rax
    je .o_false
    jmp .o_no_change
.o_simple_xor_or:
    /* x ^ 0 and x | 0 both preserve the dynamic operand. */
    movzx edi,word ptr [r14+5]
    call o182_read
    jc .o_xor_or_right_known
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_no_change
    test rax,rax
    jne .o_no_change
    mov ax,word ptr [r14+5]
    jmp .o_copy_id
.o_xor_or_right_known:
    test rax,rax
    jne .o_no_change
    mov ax,word ptr [r14+3]
    jmp .o_copy_id
.o_simple_add:
    movzx edi,word ptr [r14+5]
    call o182_read
    jc .o_add_right_known
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_no_change
    test rax,rax
    jnz .o_no_change
    mov ax,word ptr [r14+5]
    jmp .o_copy_id
.o_add_right_known:
    test rax,rax
    jnz .o_no_change
    mov ax,word ptr [r14+3]
    jmp .o_copy_id
.o_simple_sub:
    movzx edi,word ptr [r14+5]
    call o182_read
    jnc .o_no_change
    test rax,rax
    jnz .o_no_change
    mov ax,word ptr [r14+3]
    jmp .o_copy_id
.o_simple_mul:
    movzx edi,word ptr [r14+5]
    call o182_read
    jnc .o_mul_left_known
    test rax,rax
    je .o_false
    cmp rax,1
    je .o_copy_left
    cmp rax,2
    je .o_double_left
.o_mul_left_known:
    movzx edi,word ptr [r14+3]
    call o182_read
    jnc .o_no_change
    test rax,rax
    je .o_false
    cmp rax,1
    je .o_copy_right
    cmp rax,2
    je .o_double_right
.o_no_change:
    clc
    ret
.o_double_left:
    mov ax,word ptr [r14+3]
    jmp .o_double_id
.o_double_right:
    mov ax,word ptr [r14+5]
.o_double_id:
    mov [r14+3],ax
    mov [r14+5],ax
    mov byte ptr [r14],2
    stc
    ret
.o_copy_left:
    mov ax,word ptr [r14+3]
    jmp .o_copy_id
.o_copy_right:
    mov ax,word ptr [r14+5]
.o_copy_id:
    mov [r14+3],ax
    mov byte ptr [r14],11
    stc
    ret
.o_true:
    mov eax,1
    jmp .o_makeconst
.o_false:
    xor eax,eax
.o_makeconst:
    mov byte ptr [r14],1
    mov [r14+7],eax
    stc
    ret

.section .bss
.p2align 4
/* Scratch is phase-overlaid: opt runs before pruning, never in parallel.
 * Avoid allocating two independent 16-bit-ID maps or fact tables. */
o182_target:
o182_dead: .skip 65536
o182_epoch: .skip 4
o182_stamps:
p182_stamp: .skip 65536*4
o182_values:
p182_count: .skip 65536*4
p182_reach: .skip 65536
.skip (65536*4-65536)
o182_left: .skip 8
