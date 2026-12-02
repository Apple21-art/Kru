/* R204: retain the user's original formal parameter names in DWARF.
 * Source parsing permits identifiers of at most 127 bytes, so each of the
 * 256 x 16 formal positions has a 128-byte, always NUL-terminated slot.
 * Names are snapshotted during signature discovery, before the frontend may
 * reuse/overwrite its source input buffer for the Machine packet.
 * Raw Machine input retains the established synthesized arg_N fallback.
 */
.section .text
dbg204_capture_arg_name:
    cmp dword ptr [rip+dbg202_enabled],0
    je .L204_capture_done
    push rax
    push rcx
    push rdi
    push rsi
    mov eax,[rip+ws185_scanning]
    shl eax,11                 /* 16 formals x 128 bytes */
    mov edi,[rip+ws185_scanning]
    shl edi,5                  /* ws185_functions stride */
    mov rsi,qword ptr [rip+ws185_functions]
    mov edi,[rsi+rdi+16]      /* current formal ordinal before ++ */
    shl edi,7
    add edi,eax
    lea rsi,[rip+dbg204_arg_names]
    add rdi,rsi
    mov rsi,rbx
    rep movsb                  /* ECX is bounded by ws_ident <=127 */
    mov byte ptr [rdi],0
    pop rsi
    pop rdi
    pop rcx
    pop rax
.L204_capture_done:
    ret

/* R12D = function ordinal, R13D = param ordinal, R15 output cursor. */
dbg204_param_name:
    cmp dword ptr [rip+dbg202_source],0
    je dbg203_param_name
    mov eax,r12d
    shl eax,11
    mov ecx,r13d
    shl ecx,7
    add eax,ecx
    lea rsi,[rip+dbg204_arg_names]
    add rsi,rax
    cmp byte ptr [rsi],0
    je dbg203_param_name
    jmp dbg202_putz

.section .bss
.p2align 4
dbg204_arg_names: .skip KRU_MAX_FUNCTIONS*2048
