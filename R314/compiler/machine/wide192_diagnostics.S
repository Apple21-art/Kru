/* R192 freestanding source-location diagnostics.
 * Source parser errors show 1-based line and column near the parse cursor.
 * Machine packet validation retains its original error contract. The source
 * position is deliberately not a type-system-specific error classification.
 * No libc, runtime dependencies, or non-baseline x86-64 instructions. */
.section .text
ws_diag_source_error192:
    mov r8,[rip+ws_source_begin192]
    mov r9,[rip+ws_cur]
    cmp r9,r8
    jb .unknown
    cmp r9,[rip+ws_end]
    ja .unknown
    mov r12d,1                          /* source line */
    mov r13d,1                          /* source column */
.scan:
    cmp r8,r9
    jae .print
    cmp byte ptr [r8],10               /* LF */
    jne .column
    inc r12d
    mov r13d,1
    inc r8
    jmp .scan
.column:
    inc r13d
    inc r8
    jmp .scan
.print:
    lea rsi,[rip+ws_diag_msg192]
    mov edx,ws_diag_msg192_end-ws_diag_msg192
    call ws_diag_write192
    mov eax,r12d
    call ws_diag_decimal192
    lea rsi,[rip+ws_diag_column192]
    mov edx,ws_diag_column192_end-ws_diag_column192
    call ws_diag_write192
    mov eax,r13d
    call ws_diag_decimal192
    lea rsi,[rip+ws_diag_newline192]
    mov edx,1
    call ws_diag_write192
    jmp .exit
.unknown:
    lea rsi,[rip+msg_bad]
    mov edx,msg_bad_end-msg_bad
    call ws_diag_write192
.exit:
    mov edi,2
    mov eax,60
    syscall
    ud2

/* RAX: positive or zero unsigned decimal integer. */
ws_diag_decimal192:
    lea rsi,[rip+ws_diag_digits192+16]
    mov ecx,10
.digit:
    xor edx,edx
    div ecx
    dec rsi
    add dl,'0'
    mov byte ptr [rsi],dl
    test eax,eax
    jne .digit
    lea rdx,[rip+ws_diag_digits192+16]
    sub rdx,rsi
    jmp ws_diag_write192
ws_diag_write192:
    mov edi,2
    mov eax,1
    syscall
    ret

.section .rodata
ws_diag_msg192: .ascii "kru-wide180: invalid or unsupported source near line "
ws_diag_msg192_end:
ws_diag_column192: .ascii ", column "
ws_diag_column192_end:
ws_diag_newline192: .ascii "\n"
.section .bss
.p2align 3
ws_source_active192: .skip 4
ws_source_begin192: .skip 8
ws_diag_digits192: .skip 16
