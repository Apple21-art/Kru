/* Development-only real guard page below a caller-chosen SHA stack budget.
 * No user stack is used before mmap/mprotect; failures have explicit exits. */
.intel_syntax noprefix
.global _start
.text
_start:
 mov eax,9
 xor edi,edi
 mov esi,8192
 mov edx,3
 mov r10d,0x22
 mov r8,-1
 xor r9d,r9d
 syscall
 test rax,rax
 js bad
 mov r15,rax
 mov rdi,rax
 mov eax,10
 mov esi,4096
 xor edx,edx
 syscall
 test eax,eax
 jnz bad
 lea rsp,[r15+4096+STACK_BUDGET]
 lea rdi,[rip+ctx]
 call kru_sha256_init
 lea rdi,[rip+ctx]
 lea rsi,[rip+data]
 mov edx,64
 call kru_sha256_update
 cmp eax,1
 jne bad
 lea rdi,[rip+ctx]
 lea rsi,[rip+data+64]
 mov edx,1
 call kru_sha256_update
 cmp eax,1
 jne bad
 lea rdi,[rip+ctx]
 lea rsi,[rip+digest]
 call kru_sha256_final
 lea rsi,[rip+digest]
 lea rdi,[rip+answer]
 mov ecx,32
 repe cmpsb
 jne bad
 mov eax,60
 xor edi,edi
 syscall
bad:
 mov eax,60
 mov edi,2
 syscall
.section .rodata
data: .zero 65
answer: .incbin "tests/r151/zero65.sha256"
.section .bss
.balign 8
ctx: .skip 112
digest: .skip 32
.section .note.GNU-stack,"",@progbits
