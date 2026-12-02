/* Development entry point for the exact PHI move scheduler. Input is a count
 * and (destination, source) byte pairs. The public SSA path filters self-copies. */
.intel_syntax noprefix
.global r312_test_edges
.section .text
r312_test_edges:
    xor edi,edi
    lea rsi,[rip+edge_fixture]
    mov edx,512
    xor eax,eax
    syscall
    cmp eax,1
    jl fail
    movzx r15d,byte ptr [rsi]
    lea ecx,[r15*2+1]
    cmp eax,ecx
    jne fail
    lea r8,[rip+copydest]
    lea r9,[rip+r312_copysrc]
    xor ecx,ecx
.Lfixture_read:
    cmp ecx,r15d
    jae .Lfixture_schedule
    movzx eax,byte ptr [rsi+rcx*2+1]
    mov [r8+rcx*4],eax
    movzx eax,byte ptr [rsi+rcx*2+2]
    mov [r9+rcx*4],eax
    inc ecx
    jmp .Lfixture_read
.Lfixture_schedule:
    mov dword ptr [rip+tempbase],254
    mov dword ptr [rip+mach_capacity],511
    call .Lfixture_enter
    mov edx,[rip+nm]
    shl edx,3
    lea rsi,[rip+mach]
    mov edi,1
    mov eax,1
    syscall
    xor edi,edi
    mov eax,60
    syscall
.Lfixture_enter:
    push rbx
    push r12
    push r13
    push r14
    push r15
    jmp r312_commit_edge
.section .bss
edge_fixture: .skip 512
