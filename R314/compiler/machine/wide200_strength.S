/* Kru R200: verified unsigned power-of-two division/remainder lowering.
 *
 * The R182 must-constant dataflow discovers denominator facts. This hook
 * records a power-of-two exponent only at a record whose denominator is
 * statically known in the SAME safe fact epoch. Branches, backedges,
 * effect boundaries and mutable redefinitions invalidate those facts in
 * R182; zero divisors are intentionally never marked.
 *
 * The backend emits baseline x86-64 logical shifts, avoiding DIV, with
 * identical u32/u64 bit patterns for every dividend. A missing marker
 * retains the existing checked native DIV path. Signed operations are not
 * changed. There is no C/Python/LLVM component in this compilation path.
 */
.section .text
/* Input r10d=opcode, r14=record, r8d=record ordinal; uses o182_read.
 * Preserve r8/r9/r10/r14/rbx. Called only on verified original records. */
r200_mark_pow2:
    cmp r10d,39                /* unsigned u32 division */
    je .L200_check
    cmp r10d,40                /* unsigned u32 remainder */
    je .L200_check
    cmp r10d,35                /* unsigned u64 division */
    je .L200_check
    cmp r10d,36                /* unsigned u64 remainder */
    jne .L200_done
.L200_check:
    movzx edi,word ptr [r14+5]
    call o182_read
    jnc .L200_done
    test rax,rax
    jnz .L200_powcheck
    lea rsi,[rip+r200_divshift]
    mov byte ptr [rsi+r8],255   /* statically zero, must trap 101 */
    ret
.L200_powcheck:
    lea rdx,[rax-1]
    test rax,rdx
    jnz .L200_done
    bsf rax,rax                /* exponent 0..63 */
    inc eax                    /* marker 1..64; zero == missing */
    lea rsi,[rip+r200_divshift]
    mov [rsi+r8],al
.L200_done:
    ret

/* Input edi=39/40/35/36; r8=current record.  CF=1 iff emitted.
 * Runtime RAX contains the verified dividend; RCX has been loaded but is
 * ignored for a proven nonzero power-of-two denominator. */
r200_emit_pow2:
    lea rsi,[rip+r200_divshift]
    movzx ecx,byte ptr [rsi+r8]
    test ecx,ecx
    jz .L200_no_emit
    cmp ecx,255
    je .L200_emit_trap
    dec ecx                    /* exponent 0..63 */
    cmp edi,39
    je .L200_quot32
    cmp edi,35
    je .L200_quot64
    /* Both remainder operations yield zero for divisor 1. */
    test ecx,ecx
    jz .L200_rem_zero
    cmp edi,40
    je .L200_rem32
    /* u64 remainder: for exponents <=32 the 32-bit EAX operation
     * also zeroes the upper 32 bits; larger masks use two 64-bit shifts. */
    cmp ecx,32
    je .L200_rem64_32
    jb .L200_rem32
    mov eax,64
    sub eax,ecx
    mov ecx,eax
    BYTE 0x48; BYTE 0xc1; BYTE 0xe0
    BYTE cl                    /* shl rax,(64-exponent) */
    BYTE 0x48; BYTE 0xc1; BYTE 0xe8
    BYTE cl                    /* shr rax,(64-exponent) */
    jmp .L200_emitted
.L200_rem64_32:
    BYTE 0x89; BYTE 0xc0          /* mov eax,eax clears high half */
    jmp .L200_emitted
.L200_rem32:
    cmp ecx,8
    jae .L200_rem_mask32
    mov eax,1
    shl eax,cl
    dec eax
    BYTE 0x83; BYTE 0xe0; BYTE al /* and eax,imm8 */
    jmp .L200_emitted
.L200_rem_mask32:
    mov eax,1
    shl eax,cl
    dec eax
    BYTE 0x25                     /* and eax,imm32 */
    DWORD_EAX
    jmp .L200_emitted
.L200_rem_zero:
    BYTE 0x31; BYTE 0xc0      /* xor eax,eax */
    jmp .L200_emitted
.L200_quot32:
    test ecx,ecx
    jz .L200_emitted
    BYTE 0xc1; BYTE 0xe8; BYTE cl
    jmp .L200_emitted
.L200_quot64:
    test ecx,ecx
    jz .L200_emitted
    BYTE 0x48; BYTE 0xc1; BYTE 0xe8; BYTE cl
.L200_emitted:
    stc
    ret
.L200_emit_trap:
    BYTE 0xe9                    /* jump to shared status-101 trap */
    mov eax,-1
    call record_fixup
    jmp .L200_emitted
.L200_no_emit:
    clc
    ret

.section .bss
.p2align 4
r200_divshift: .skip 65536
