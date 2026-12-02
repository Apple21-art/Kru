/* Freestanding SysV caller for the published two-RHS least-squares ABI. */
.intel_syntax noprefix
.text
.globl _start
_start:
 and rsp,-16
 sub rsp,32
 lea rdi,[rip+qr]
 lea rsi,[rip+tau]
 mov edx,1
 mov ecx,1
 lea r8,[rip+rhs]
 mov r9d,2
 lea rax,[rip+solution]
 mov [rsp],rax
 mov QWORD PTR [rsp+8],2
 lea rax,[rip+work]
 mov [rsp+16],rax
 mov QWORD PTR [rsp+24],2
 call kru_sci164_qr_solve_many
 test eax,eax
 jnz fail
 movabs rax,0x4008000000000000
 cmp [rip+solution],rax
 jne fail
 movabs rax,0x4010000000000000
 cmp [rip+solution+8],rax
 jne fail
 xor edi,edi
 jmp done
fail:
 mov edi,1
done:
 mov eax,60
 syscall
.section .rodata
qr: .quad 0x4000000000000000
tau: .quad 0
rhs: .quad 0x4018000000000000,0x4020000000000000
.bss
.balign 8
solution: .skip 16
work: .skip 16
.section .note.GNU-stack,"",@progbits
