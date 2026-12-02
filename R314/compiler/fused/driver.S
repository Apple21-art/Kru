/* Kru R74 fused native source -> HIR -> SSA -> Machine -> ELF.
 * Original first-party compiler stage bodies; bounded memory handoff.
 * Linux x86-64 syscalls only. No runtime C, assembler, linker or Python.
 */
.intel_syntax noprefix
.global _start
.extern kru_front_start
.extern kru_ssa_start
.extern kru_machine_start
.extern kru_ssa_reset_begin
.extern kru_ssa_reset_end
.section .text
_start:
    mov qword ptr [rip+host_rsp], rsp
    xor eax, eax
    mov dword ptr [rip+stage_id], eax
    lea rax, [rip+buffer_a]
    mov qword ptr [rip+output_ptr], rax
    mov qword ptr [rip+output_len], 0
    lea rax, [rip+.Lfront_done]
    mov qword ptr [rip+resume_ptr], rax
    /* source37 --typed checks argc=2 and second argv pointer. */
    sub rsp, 32
    mov qword ptr [rsp], 2
    lea rax, [rip+arg_prog]
    mov qword ptr [rsp+8], rax
    lea rax, [rip+arg_typed]
    mov qword ptr [rsp+16], rax
    jmp kru_front_start
.Lfront_done:
    test eax,eax
    jne .Lexit
    mov eax, 1
    mov dword ptr [rip+stage_id], eax
    lea rax, [rip+buffer_a]
    mov qword ptr [rip+input_ptr], rax
    mov rax, qword ptr [rip+output_len]
    mov qword ptr [rip+input_len], rax
    lea rax, [rip+buffer_b]
    mov qword ptr [rip+output_ptr], rax
    mov qword ptr [rip+input_pos], 0
    mov qword ptr [rip+output_len], 0
    lea rax, [rip+.Lssa_first_done]
    mov qword ptr [rip+resume_ptr], rax
    jmp kru_ssa_start
.Lssa_first_done:
    test eax,eax
    jne .Lexit
    /* R119: the SSA stage already emitted verified Machine IR. */
    mov dword ptr [rip+stage_id], 3
    lea rax, [rip+buffer_b]
    mov qword ptr [rip+input_ptr], rax
    mov rax, qword ptr [rip+output_len]
    mov qword ptr [rip+input_len], rax
    mov qword ptr [rip+input_pos], 0
    lea rax, [rip+.Lmachine_done]
    mov qword ptr [rip+resume_ptr], rax
    jmp kru_machine_start
.Lmachine_done:
    jmp .Lexit
.Lerror:
    mov eax, 1
.Lexit:
    mov edi,eax
    mov eax,60
    syscall

/* Transparent replacement of the original stages' read/write/exit syscalls.
 * Preserve syscall argument registers; only RAX is an output.
 * Global buffer pointers are managed by the native driver.
 */
.global kru_stage_syscall
kru_stage_syscall:
    cmp eax,60
    je .Lfake_exit
    cmp eax,0
    je .Lfake_read
    cmp eax,1
    je .Lfake_write
    /* Large-program backend workspaces use anonymous mappings. */
    cmp eax,9
    je .Lforward
    mov rax,-38             /* ENOSYS */
    ret
.Lfake_exit:
    mov eax,edi
    mov rsp,qword ptr [rip+host_rsp]
    jmp qword ptr [rip+resume_ptr]
.Lfake_read:
    cmp edi,0
    jne .Lbad_fd
    cmp dword ptr [rip+stage_id],0
    je .Lforward
    push rdi
    push rsi
    push rdx
    push rcx
    push r8
    push r9
    push r10
    push r11
    mov rcx, qword ptr [rip+input_pos]
    mov r10, qword ptr [rip+input_len]
    cmp rcx, r10
    ja .Lcorrupt
    sub r10, rcx
    cmp rdx, r10
    cmova rdx, r10
    mov r8, rdx
    mov rdi,rsi
    mov rax,qword ptr [rip+input_ptr]
    lea rsi,[rax+rcx]
    add rcx,rdx
    mov qword ptr [rip+input_pos],rcx
    mov rcx, rdx
    rep movsb
    mov rax,r8
    jmp .Lpop
.Lfake_write:
    cmp edi,2
    je .Lforward
    cmp edi,1
    jne .Lbad_fd
    cmp dword ptr [rip+stage_id],3
    je .Lforward
    push rdi
    push rsi
    push rdx
    push rcx
    push r8
    push r9
    push r10
    push r11
    mov rcx, qword ptr [rip+output_len]
    mov r10, 1048576
    sub r10,rcx
    cmp rdx, r10
    ja .Lcorrupt
    mov r8, rdx
    mov rdi,qword ptr [rip+output_ptr]
    add rdi,rcx
    add rcx,rdx
    mov qword ptr [rip+output_len],rcx
    mov rcx,rdx
    rep movsb
    mov rax,r8
    jmp .Lpop
.Lcorrupt:
    mov rax,-12 /* ENOMEM or length guard */
.Lpop:
    pop r11
    pop r10
    pop r9
    pop r8
    pop rcx
    pop rdx
    pop rsi
    pop rdi
    ret
.Lbad_fd:
    mov rax,-9
    ret
.Lforward:
    syscall
    ret
.section .rodata
arg_prog: .asciz "kru-fused74"
arg_typed: .asciz "--typed"
.section .bss
.balign 16
host_rsp: .skip 8
resume_ptr: .skip 8
stage_id: .skip 4
.balign 8
input_ptr: .skip 8
input_pos: .skip 8
input_len: .skip 8
output_ptr: .skip 8
output_len: .skip 8
.balign 4096
buffer_a: .skip 1048576
buffer_b: .skip 1048576

