/* R218 optional independent post-optimization typed Machine IR audit.
 * In --debug builds, walk every record again after threading, global facts,
 * CSE and reachability pruning. Rejection remains fail-closed before an ELF
 * is opened. Pre-optimizer must-def verification is unchanged.
 * Runtime debug builds may compile more slowly; production builds skip it.
 */
.section .text
r218_post_typecheck:
    mov dword ptr [rip+r218_postcheck_active],1
    xor ebx,ebx
.L218_typed_fn:
    cmp ebx,[rip+nf]
    jae .L218_typed_done
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L218_typed_rec:
    cmp r8d,r9d
    jae .L218_typed_next
    mov eax,r8d
    call rec_address
    mov r14,rax
    call wide179_check_types
    inc r8d
    jmp .L218_typed_rec
.L218_typed_next:
    inc ebx
    jmp .L218_typed_fn
.L218_typed_done:
    mov dword ptr [rip+r218_postcheck_active],0
    ret

.section .bss
.p2align 2
r218_postcheck_active: .skip 4
