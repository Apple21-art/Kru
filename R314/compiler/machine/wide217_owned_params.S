/* R217: source-level owned parameters, reusing the R214 defer/release
 * machinery and R216 move tombstones. The Machine ABI remains a scalar
 * buffer handle, preserving normal SysV integer-register passing. */
.section .text
/* At entry to the function's outermost lexical block, grant ownership of
 * each annotated formal parameter and schedule its deterministic release.
 * Formal names/virtual registers already occupy ws_locals[0..argc). */
ws217_register_formals:
    push rbx
    push r12
    xor ebx,ebx
    mov r12d,[rip+ws185_current]
.L217_param_loop:
    mov eax,r12d
    shl eax,5
    mov rdx,qword ptr [rip+ws185_functions]
    cmp ebx,[rdx+rax+16]
    jae .L217_param_done
    mov eax,r12d
    shl eax,4
    add eax,ebx
    lea rdx,[rip+ws217_argown]
    cmp byte ptr [rdx+rax],0
    je .L217_param_next
    mov eax,ebx
    imul eax,eax,24
    lea rdx,[rip+ws_locals]
    cmp dword ptr [rdx+rax+16],9
    jne fail_bad
    mov esi,[rdx+rax+12]
    mov ecx,[rip+ws_defer_count214]
    cmp ecx,4096
    jae fail_bad
    lea rdx,[rip+ws_defer_kind214]
    mov dword ptr [rdx+rcx*4],0
    lea rdx,[rip+ws_defer_regs214]
    mov [rdx+rcx*4],esi
    inc dword ptr [rip+ws_defer_count214]
    lea rdx,[rip+ws215_owner_index]
    lea eax,[rcx+1]
    mov [rdx+rbx*2],ax
.L217_param_next:
    inc ebx
    jmp .L217_param_loop
.L217_param_done:
    pop r12
    pop rbx
    ret
.section .bss
.p2align 4
ws217_scan_own: .skip 4
ws217_argown: .skip KRU_MAX_FUNCTIONS*16
