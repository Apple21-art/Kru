/* R218 native baseline SSE2 binary64 square root. The opcode 61 SSE2
 * instruction and Machine verifier are inherited; this source entry point
 * reuses typed-cast parsing without adding a libm dependency or a CPU gate.
 * The operation reads MXCSR rounding/exception state at run time, so unlike
 * bitwise classifications it must NOT be folded or CSE'd across fenv changes.
 */
.section .text
ws218_sqrt64:
    mov edi,61
    mov esi,10
    mov edx,10
    jmp ws_float_cast_core189

/* R218 conservative one-instruction XMM0 live range.
 * The emitter preserves XMM0 across gen_store. Reusing it is valid only for
 * a straight-line predecessor that produced f64 in XMM0, when this record
 * takes exactly that predecessor's result as its first operand. Any jump
 * target, dead predecessor, or intervening operation forces the ordinary
 * movq. No reliance on XMM callee-save conventions or host CPU features.
 * EAX=1 if the previous live instruction left the current a-value in XMM0.
 */
r218_reuse_xmm0:
    lea rsi,[rip+first_rec]
    cmp r8d,[rsi+rbx*4]
    jbe .L218_xmm_no
    /* After DVE, o182_target is overlaid with o182_dead. Only R209's
     * surviving-branch bitmap is valid at emission time. Debug mode does
     * not build that bitmap, so conservatively disable reuse there. */
    cmp dword ptr [rip+dbg202_enabled],0
    jne .L218_xmm_no
    lea rsi,[rip+r209_target_bits]
    bt qword ptr [rsi],r8
    jc .L218_xmm_no
    lea eax,[r8-1]
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+rax],0
    jne .L218_xmm_no
    call rec_address
    movzx ecx,byte ptr [rax]
    cmp ecx,61
    je .L218_xmm_prev_float
    cmp ecx,44
    jb .L218_xmm_no
    cmp ecx,47
    ja .L218_xmm_no
.L218_xmm_prev_float:
    movzx edx,word ptr [rax+1]
    movzx ecx,word ptr [r14+3]
    cmp edx,ecx
    jne .L218_xmm_no
    mov eax,1
    ret
.L218_xmm_no:
    xor eax,eax
    ret

r218_emit_xmm0_from_rax:
    call r218_reuse_xmm0
    test eax,eax
    jnz .L218_xmm_reused
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc0
.L218_xmm_reused:
    ret
