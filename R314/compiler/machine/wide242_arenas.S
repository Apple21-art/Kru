/* R242: demand-mapped source symbol tables and 64KiB-committed record staging.
 * Freestanding x86-64 Linux syscalls; no libc or dynamic linker.
 * The legacy KRMAC178 16-bit IR remains an independent limit. The staging
 * buffers are now separate VMAs, not fixed-size compiler .bss arrays.
 */
.equ R242_RECORD_RESERVE, ((32767*12 + 65535)/65536)*65536
.section .text
r242_arena_init:
    push r8  /* ws185_compile carries source byte count in R8 */
    cmp qword ptr [rip+ws185_functions],0
    jne .L242_init_done
    mov esi,KRU_MAX_FUNCTIONS*32
    mov edx,3
    call r242_mmap
    mov [rip+ws185_functions],rax
    mov esi,KRU_MAX_FUNCTIONS*256
    mov edx,3
    call r242_mmap
    mov [rip+ws185_args],rax
    mov esi,R242_RECORD_RESERVE
    xor edx,edx  /* PROT_NONE: no source records writable yet */
    call r242_mmap
    mov [rip+ws_records],rax
.L242_init_done:
    pop r8
    ret

/* esi=length, edx=PROT flags; returns address. Syscall errors fail closed. */
r242_mmap:
    mov eax,9
    xor edi,edi
    mov r10d,0x22 /* MAP_PRIVATE|MAP_ANONYMOUS */
    mov r8,-1
    xor r9d,r9d
    syscall
    cmp rax,-4095
    jae fail_bad
    ret

/* edi=exclusive record staging byte demand; commits to next 64KiB boundary.
 * Invoked only in the slow path and only after operand registers are saved. */
r242_record_ensure:
    mov eax,edi
    add rax,65535
    jc fail_bad
    and eax,0xffff0000
    cmp eax,R242_RECORD_RESERVE
    ja fail_bad
    mov r8d,[rip+r242_record_committed]
    cmp eax,r8d
    jbe .L242_ensure_done
    mov esi,eax
    sub esi,r8d
    mov rdi,[rip+ws_records]
    add rdi,r8
    mov edx,3          /* PROT_READ|PROT_WRITE */
    mov eax,10         /* mprotect */
    syscall
    test rax,rax
    jnz fail_bad
    add [rip+r242_record_committed],esi
.L242_ensure_done:
    ret

/* Give a named and measurable source error instead of generic syntax error.
 * This is the remaining *legacy* Machine IR record ceiling, not a limit
 * of the new 32-bit interchange record representation. */
r242_record_capacity:
    lea rsi,[rip+r242_limit_message]
    mov edx,r242_limit_message_end-r242_limit_message
    call ws_diag_write192
    mov eax,[rip+ws_nrec]
    call ws_diag_decimal192
    lea rsi,[rip+r242_limit_suffix]
    mov edx,r242_limit_suffix_end-r242_limit_suffix
    call ws_diag_write192
    call r240_report_offender
    jmp fail_bad


r242_arena_report:
    cmp dword ptr [rip+r240_report_flag],0
    je .L242_report_done
    lea rsi,[rip+r242_report_head]
    mov edx,r242_report_head_end-r242_report_head
    call ws_diag_write192
    mov eax,[rip+r242_record_committed]
    call ws_diag_decimal192
    lea rsi,[rip+r242_report_fn]
    mov edx,r242_report_fn_end-r242_report_fn
    call ws_diag_write192
    mov eax,KRU_MAX_FUNCTIONS*32
    call ws_diag_decimal192
    lea rsi,[rip+r242_report_args]
    mov edx,r242_report_args_end-r242_report_args
    call ws_diag_write192
    mov eax,KRU_MAX_FUNCTIONS*256
    call ws_diag_decimal192
    lea rsi,[rip+r240_line_end]
    mov edx,r240_line_end_end-r240_line_end
    call ws_diag_write192
.L242_report_done:
    ret
.section .rodata
r242_limit_message: .ascii "kru Machine IR legacy record ceiling: records="
r242_limit_message_end:
r242_limit_suffix: .ascii " limit=32767; wide transport does not yet remove the lowering limit\n"
r242_limit_suffix_end:

r242_report_head: .ascii "kru source arenas: committed-record-bytes="
r242_report_head_end:
r242_report_fn: .ascii " reserved-function-bytes="
r242_report_fn_end:
r242_report_args: .ascii " reserved-argument-bytes="
r242_report_args_end:
.section .bss
.p2align 4
r242_record_committed: .skip 4
