/* R218: bounded direct Linux x86-64 syscall bridge.
 * Source: linux_syscall(number:i64, arg0:i64, ... arg5:i64)->i64.
 * ABI: Linux x86-64 syscall (rax number, rdi/rsi/rdx/r10/r8/r9 args,
 * result rax, raw negative -errno), not SysV C FFI. No libc or stubs.
 * Wire opcode 103: dst:i64, a:u16 first staged i64, b:u16 nargs (0..6),
 * imm=0. Staged MOVs of syscall number + all arguments are consecutive.
 * Source-level buffer handles are NOT kernel pointers, and are rejected.
 */
.section .text
ws218_linux_syscall:
    cmp dword ptr [rip+ws_expect],2
    jne fail_bad
    push rbp
    mov rbp,rsp
    sub rsp,128
    mov dword ptr [rbp-8],0           /* input count */
    mov dword ptr [rbp-16],0          /* first staged register */
    mov dil,'('
    call ws_char
.L218_sys_parse:
    cmp dword ptr [rbp-8],7
    jae fail_bad
    mov dword ptr [rip+ws_expect],2
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],2
    jne fail_bad
    mov ecx,[rbp-8]
    mov [rbp+rcx*8-88],eax
    inc dword ptr [rbp-8]
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],')'
    je .L218_sys_parsed
    cmp byte ptr [rax],','
    jne fail_bad
    inc rax
    mov [rip+ws_cur],rax
    jmp .L218_sys_parse
.L218_sys_parsed:
    mov dil,')'
    call ws_char
    mov dword ptr [rbp-24],0          /* staging index */
    cmp dword ptr [rip+r228_hir],0
    je .L218_sys_stage
    mov ecx,[rbp-8]
    lea rsi,[rbp-88]
    call ws228_hir_append
    mov [rbp-16],eax
    jmp .L218_sys_emit
.L218_sys_stage:
    mov ecx,[rbp-24]
    cmp ecx,[rbp-8]
    jae .L218_sys_emit
    mov edi,2
    call ws_newreg
    mov ecx,[rbp-24]
    test ecx,ecx
    jne .L218_sys_notfirst
    mov [rbp-16],eax
.L218_sys_notfirst:
    mov esi,eax
    mov edx,[rbp+rcx*8-88]
    mov edi,11                       /* MOV typed i64 */
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    inc dword ptr [rbp-24]
    jmp .L218_sys_stage
.L218_sys_emit:
    mov edi,2
    call ws_newreg
    mov esi,eax
    mov edi,103
    mov edx,[rbp-16]
    mov ecx,[rbp-8]
    dec ecx                          /* six kernel args maximum */
    xor r8d,r8d
    push rsi
    call ws_emit
    pop rax
    mov dword ptr [rip+ws_expect],2
    mov dword ptr [rip+ws_lasttype],2
    leave
    ret

/* Input: R14 current validated record. All staged IDs were reserved and
 * the function is syscall-bearing, so R10/R11 aren't promoted as values. */
gen218_linux_syscall:
    xor r11d,r11d
.L218_sys_loadargs:
    movzx ecx,word ptr [r14+5]
    cmp r11d,ecx
    jae .L218_sys_number
    movzx edi,word ptr [r14+3]
    inc edi
    add edi,r11d
    call emit_load_rax
    mov eax,r11d
    call r218_emit_sys_arg
    inc r11d
    jmp .L218_sys_loadargs
.L218_sys_number:
    movzx edi,word ptr [r14+3]
    call emit_load_rax
    BYTE 0x0f; BYTE 0x05              /* syscall */
    jmp gen_store

r218_emit_sys_arg:
    cmp eax,0
    je .L218_arg_rdi
    cmp eax,1
    je .L218_arg_rsi
    cmp eax,2
    je .L218_arg_rdx
    cmp eax,3
    je .L218_arg_r10
    cmp eax,4
    je .L218_arg_r8
    cmp eax,5
    je .L218_arg_r9
    jmp fail_bad
.L218_arg_rdi:
    BYTE 0x48; BYTE 0x89; BYTE 0xc7
    ret
.L218_arg_rsi:
    BYTE 0x48; BYTE 0x89; BYTE 0xc6
    ret
.L218_arg_rdx:
    BYTE 0x48; BYTE 0x89; BYTE 0xc2
    ret
.L218_arg_r10:
    BYTE 0x49; BYTE 0x89; BYTE 0xc2
    ret
.L218_arg_r8:
    BYTE 0x49; BYTE 0x89; BYTE 0xc0
    ret
.L218_arg_r9:
    BYTE 0x49; BYTE 0x89; BYTE 0xc1
    ret
