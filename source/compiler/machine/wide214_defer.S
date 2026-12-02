/* R214: Deterministic lexical cleanup + complete third-operand liveness.
 * `defer releasebuf(expr);` captures a handle for an opcode-102 release.
 * `defer user_function(args...);` captures typed arguments, then restages
 * a normal ABI-compliant CALL on every lexical, return, break/continue exit.
 * `own name:buffer=buf(...)` inserts deterministic scope-owner cleanup.
 * Strict LIFO source lowering; no collector, libc or generated scheduler.
 * This is NOT complete escape inference, moving or borrowing analysis.
 */
 .section .text
/* `own name:buffer=buf(...)` declares a source-level auto-release owner.
 * The constructor gate in ws_decl rejects aliases and view constructors;
 * the immutable local handle is safe to keep without a second MOV. */
ws_decl_own214:
    mov dword ptr [rip+ws_own214],1
    xor r8d,r8d
    call ws_decl
    mov dword ptr [rip+ws_own214],0
    mov ecx,[rip+ws_nlocal]
    test ecx,ecx
    jz fail_bad
    dec ecx
    imul rax,rcx,24
    lea rdx,[rip+ws_locals]
    add rdx,rax
    cmp dword ptr [rdx+16],9
    jne fail_bad
    mov esi,[rdx+12]
    mov ecx,[rip+ws_defer_count214]
    cmp ecx,4096
    jae fail_bad
    lea rdx,[rip+ws_defer_kind214]
    mov dword ptr [rdx+rcx*4],0
    lea rdx,[rip+ws_defer_regs214]
    mov [rdx+rcx*4],esi
    inc dword ptr [rip+ws_defer_count214]
    mov eax,[rip+ws_nlocal]
    dec eax
    lea rdx,[rip+ws215_owner_index]
    mov ecx,[rip+ws_defer_count214]
    mov [rdx+rax*2],cx
    ret

ws_defer_stmt214:
    lea rdi,[rip+ws_kw_release214]
    call ws_word
    test eax,eax
    jnz .L214_defer_release
    /* Use the normal, fully typed source-call argument parser and staging
     * machinery. The mode is consumed before parsing any nested arguments. */
    call ws_ident
    call ws185_find
    jc fail_bad
    mov dword ptr [rip+ws_defer_mode214],1
    call ws185_call_expr
    mov dil,';'
    call ws_char
    ret
.L214_defer_release:
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    /* Snapshot the buffer handle, not the mutable local's register. */
    push rax
    mov dil,')'
    call ws_char
    mov dil,';'
    call ws_char
    mov edi,9
    call ws_newreg
    pop rdx
    push rax
    mov esi,eax
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rax
    mov ecx,[rip+ws_defer_count214]
    cmp ecx,4096
    jae fail_bad
    lea rdx,[rip+ws_defer_regs214]
    mov [rdx+rcx*4],eax
    lea rdx,[rip+ws_defer_kind214]
    mov dword ptr [rdx+rcx*4],0
    inc dword ptr [rip+ws_defer_count214]
    ret

/* ESI: captured buffer value. Emit a typed effectful release; the normal
 * Machine verifier enforces operand type and optimizer effect barriers. */
ws_defer_emit_release214:
    push rsi
    mov edi,1
    call ws_newreg
    pop rdx
    mov esi,eax
    mov edi,102
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    ret

/* EDI: number of registered defers to retain. Does NOT change the current
 * compiler-time count because early exits are not taken on all paths. */
ws_defer_emit_from214:
    push rbx
    push r12
    mov r12d,edi
    mov ebx,[rip+ws_defer_count214]
.L214_unwind:
    cmp ebx,r12d
    jbe .L214_unwind_done
    dec ebx
    cmp ebx,[rip+ws215_skip_defer]
    je .L214_unwind /* R215: transfer one owner, unwind other defers */
    lea rdx,[rip+ws_defer_kind214]
    cmp dword ptr [rdx+rbx*4],-1
    je .L214_unwind /* R216: locally moved owner, old cleanup disabled */
    cmp dword ptr [rdx+rbx*4],0
    jne .L214_unwind_call
    lea rdx,[rip+ws_defer_regs214]
    mov esi,[rdx+rbx*4]
    call ws_defer_emit_release214
    jmp .L214_unwind
.L214_unwind_call:
    mov edi,ebx
    call ws_defer_emit_call214
    jmp .L214_unwind
.L214_unwind_done:
    pop r12
    pop rbx
    ret

/* EDI: index of a deferred user call. Restage the captured, typed
 * contiguous value IDs immediately before emitting the call. The normal
 * wide Machine ABI validator requires argument MOVs next to the CALL and
 * will reject any malformed staging. 0..16 arguments, GPR/XMM and spills. */
ws_defer_emit_call214:
    push rbp
    mov rbp,rsp
    sub rsp,40
    mov [rbp-8],edi
    lea rdx,[rip+ws_defer_kind214]
    mov eax,[rdx+rdi*4]
    dec eax
    mov [rbp-16],eax             /* target function */
    lea rdx,[rip+ws_defer_argc214]
    mov eax,[rdx+rdi*4]
    mov [rbp-24],eax             /* argc */
    mov dword ptr [rbp-32],0    /* arg ordinal */
    mov dword ptr [rbp-40],0    /* first new stage ID */
    cmp dword ptr [rip+r228_hir],0
    je .L214_call_stage
    mov eax,[rbp-8]
    lea rdx,[rip+ws_defer_regs214]
    mov edx,[rdx+rax*4]
    mov ecx,[rbp-24]
    call ws228_hir_captured
    mov [rbp-40],eax
    jmp .L214_call_emit
.L214_call_stage:
    mov ecx,[rbp-32]
    cmp ecx,[rbp-24]
    jae .L214_call_emit
    mov eax,[rbp-8]
    lea rdx,[rip+ws_defer_regs214]
    mov edx,[rdx+rax*4]
    add edx,ecx
    push rdx
    lea r10,[rip+ws_tags]
    movzx edi,byte ptr [r10+rdx]
    call ws_newreg
    pop rdx
    cmp dword ptr [rbp-32],0
    jne .L214_stage_other
    mov [rbp-40],eax
.L214_stage_other:
    mov esi,eax
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    inc dword ptr [rbp-32]
    jmp .L214_call_stage
.L214_call_emit:
    mov eax,[rbp-16]
    imul eax,eax,32
    mov rdx,qword ptr [rip+ws185_functions]
    mov edi,[rdx+rax+12]
    call ws_newreg
    mov esi,eax
    mov edi,5
    mov edx,[rbp-16]
    mov ecx,[rbp-40]
    mov r8d,[rbp-24]
    call ws_emit
    leave
    ret

/* EDI: lexical block depth to retain, 0 => function exit. */
ws_defer_emit_to_depth214:
    test edi,edi
    jz ws_defer_emit_from214
    cmp edi,[rip+ws_block_depth]
    jae fail_bad
    lea rdx,[rip+ws_defer_scopes214]
    mov edi,[rdx+rdi*4]
    jmp ws_defer_emit_from214

.section .rodata
ws_kw_release214: .asciz "releasebuf"
.section .bss
.p2align 4
ws_defer_count214: .skip 4
ws_defer_mode214: .skip 4
ws_own214: .skip 4
ws_defer_kind214: .skip 4096*4
ws_defer_argc214: .skip 4096*4
ws_defer_regs214: .skip 4096*4
ws_defer_scopes214: .skip 64*4
ws_loop_scope214: .skip 64*4

/* R214 correctness fix: the wide IR stores the THIRD input value ID in the
 * 32-bit immediate field for these effectful buffer operations. R194's
 * interval analysis had only touched dst/a/b, allowing x and the index zero
 * to share a live frame slot in `set(a,0,x)`; debug builds masked the bug.
 * Input EAX=opcode; output EAX=1 iff immediate is a value ID. */
.section .text
r214_has_third_value:
    cmp eax,54
    je .L214_yes
    cmp eax,64
    jb .L214_no
    cmp eax,66
    jbe .L214_yes
    cmp eax,70
    jb .L214_no
    cmp eax,73
    jbe .L214_yes
    cmp eax,104
    je .L214_yes
    cmp eax,105
    je .L214_yes
.L214_no:
    xor eax,eax
    ret
.L214_yes:
    mov eax,1
    ret
