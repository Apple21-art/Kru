/* Development-only native measurement launcher. Its child inherits only this
 * tiny process before exec, rather than Python's resident fixture storage. */
.intel_syntax noprefix
.global _start
.text
_start:
 cmp qword ptr [rsp],2
 jb fail
 mov eax,57 /* fork */
 syscall
 test rax,rax
 js fail
 jz child
 mov r12,rax
again:
 mov eax,61 /* wait4(pid,&status,0,&usage) */
 mov rdi,r12
 lea rsi,[rip+status]
 xor edx,edx
 lea r10,[rip+usage]
 syscall
 cmp rax,-4
 je again
 test rax,rax
 js fail
 mov rax,qword ptr [rip+usage+32] /* ru_maxrss, KiB on Linux */
 lea rsi,[rip+number+32]
 mov byte ptr [rsi],10
 mov ecx,1
 mov r8d,10
decimal:
 xor edx,edx
 div r8
 add dl,'0'
 dec rsi
 mov byte ptr [rsi],dl
 inc ecx
 test rax,rax
 jnz decimal
 mov r12,rsi
 mov r13d,ecx
write:
 mov eax,1
 mov edi,2
 mov rsi,r12
 mov edx,r13d
 syscall
 test rax,rax
 jle fail
 add r12,rax
 sub r13d,eax
 jnz write
 mov edi,dword ptr [rip+status]
 mov eax,edi
 and eax,127
 jnz signal
 shr edi,8
 and edi,255
 jmp finish
signal:
 lea edi,[rax+128]
 jmp finish
child:
 mov rax,qword ptr [rsp]
 lea rdx,[rsp+rax*8+16] /* inherited envp */
 mov rdi,qword ptr [rsp+16]
 lea rsi,[rsp+16] /* argv starts with target executable */
 mov eax,59
 syscall
fail:
 mov edi,127
finish:
 mov eax,60
 syscall
.bss
.balign 16
status: .skip 8
usage: .skip 144
number: .skip 40
.section .note.GNU-stack,"",@progbits
