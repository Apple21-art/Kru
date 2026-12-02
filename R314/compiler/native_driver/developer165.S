/* Explicit developer tools only. No production command reaches this path.
 * Daily installations omit workflow165.py. Historical test observers and
 * benchmark oracles are developer dependencies, not compiler execution paths. */
.section .text
native165_developer_dispatch:
    push rbx
    push r15
    cmp r12,2
    jb .dev165_return
    lea r15,[rip+dev165_commands]
.dev165_find:
    mov rsi,[r15]
    test rsi,rsi
    jz .dev165_family_test
    mov rdi,[r13+8]
    call streq
    test eax,eax
    jnz .dev165_found
    add r15,8
    jmp .dev165_find
.dev165_family_test:
    mov rdi,[r13+8]
    call strlen
    cmp eax,9
    jb .dev165_return
    mov rdi,[r13+8]
    lea rdi,[rdi+rax-5]
    lea rsi,[rip+dev165_test_suffix]
    call streq
    test eax,eax
    jnz .dev165_found
.dev165_return:
    pop r15
    pop rbx
    xor eax,eax
    ret
.dev165_found:
    cmp r12,1020
    ja native165_usage_error
    lea rdi,[rip+dev165_helper]
    lea rsi,[rip+dev165_suffix]
    call root_join
    mov eax,257
    mov edi,-100
    lea rsi,[rip+dev165_helper]
    mov edx,0x20800
    xor r10d,r10d
    syscall
    test eax,eax
    js .dev165_missing
    mov edi,eax
    mov eax,3
    syscall
    lea rax,[rip+dev165_python_name]
    mov [rip+dev165_argv],rax
    lea rax,[rip+dev165_helper]
    mov [rip+dev165_argv+8],rax
    mov ecx,1
.dev165_args:
    cmp rcx,r12
    jae .dev165_args_end
    mov rax,[r13+rcx*8]
    lea rdx,[rip+dev165_argv+8]
    mov [rdx+rcx*8],rax
    inc rcx
    jmp .dev165_args
.dev165_args_end:
    lea rdx,[rip+dev165_argv+8]
    mov qword ptr [rdx+rcx*8],0
    mov r15,r14
.dev165_env:
    mov rdi,[r15]
    test rdi,rdi
    jz .dev165_no_python
    cmp dword ptr [rdi],0x48544150 /* PATH */
    jne .dev165_nextenv
    cmp byte ptr [rdi+4],'='
    je .dev165_path
.dev165_nextenv:
    add r15,8
    jmp .dev165_env
.dev165_path:
    lea rbx,[rdi+5]
.dev165_candidate:
    lea rdi,[rip+dev165_python_path]
    xor ecx,ecx
.dev165_copy:
    mov al,[rbx]
    test al,al
    jz .dev165_endpart
    cmp al,':'
    je .dev165_endpart
    cmp ecx,4000
    jae .dev165_no_python
    mov [rdi+rcx],al
    inc rcx
    inc rbx
    jmp .dev165_copy
.dev165_endpart:
    test ecx,ecx
    jnz .dev165_append
    mov byte ptr [rdi],'.'
    inc ecx
.dev165_append:
    lea rsi,[rip+dev165_python_suffix]
.dev165_append_byte:
    mov al,[rsi]
    mov [rdi+rcx],al
    inc rsi
    inc rcx
    test al,al
    jnz .dev165_append_byte
    mov eax,59
    lea rdi,[rip+dev165_python_path]
    lea rsi,[rip+dev165_argv]
    mov rdx,r14
    syscall
    cmp byte ptr [rbx],0
    je .dev165_no_python
    inc rbx
    jmp .dev165_candidate
.dev165_missing:
    lea rsi,[rip+dev165_missing_text]
    mov edx,dev165_missing_end-dev165_missing_text
    jmp .dev165_error
.dev165_no_python:
    lea rsi,[rip+dev165_python_text]
    mov edx,dev165_python_end-dev165_python_text
.dev165_error:
    mov eax,1
    mov edi,2
    syscall
    mov edi,127
    jmp exit_now
.section .rodata
dev165_suffix: .asciz "/tools/development/workflow165.py"
dev165_python_name: .asciz "python3"
dev165_python_suffix: .asciz "/python3"
dev165_cmd_test: .asciz "test"
dev165_cmd_examples: .asciz "examples"
dev165_cmd_bench: .asciz "bench"
dev165_cmd_conformance: .asciz "conformance"
dev165_cmd_audit: .asciz "audit"
dev165_cmd_unified: .asciz "unified-test"
dev165_cmd_capacity: .asciz "capacity-test"
dev165_cmd_verify: .asciz "verify"
dev165_test_suffix: .asciz "-test"
.balign 8
dev165_commands: .quad dev165_cmd_test,dev165_cmd_examples,dev165_cmd_bench,dev165_cmd_conformance,dev165_cmd_audit,dev165_cmd_unified,dev165_cmd_capacity,dev165_cmd_verify,0
dev165_missing_text: .ascii "Kru: this optional developer command requires the Working Kit\n"
dev165_missing_end:
dev165_python_text: .ascii "Kru: optional developer command requires Python 3 on PATH\n"
dev165_python_end:
.section .bss
.balign 8
dev165_argv: .skip 8192
dev165_helper: .skip 4096
dev165_python_path: .skip 4096
