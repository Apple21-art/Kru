/* Freestanding native caller: guarded512-byte stack, packed negative-stride B,
 *8x17 times17x16. Linux syscalls only in this caller,never in library. */
.intel_syntax noprefix
.ifndef STACK_BUDGET
.equ STACK_BUDGET,512
.endif
.ifndef MATRIX_FLAGS
.equ MATRIX_FLAGS,1
.endif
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
 lea rdi,[rip+cv]
 lea rsi,[rip+av]
 lea rdx,[rip+bv]
 lea rcx,[rip+workspace]
 mov r8d,16384
 mov r9d,MATRIX_FLAGS
 call kru_la_f64_matmul
 test eax,eax
 jnz bad
 lea rdi,[rip+out]
 mov ecx,128
 mov rax,0x4031000000000000
.check:
 cmp [rdi],rax
 jne bad
 add rdi,8
 loop .check
 mov eax,60
 xor edi,edi
 syscall
bad:
 mov eax,60
 mov edi,2
 syscall
.data
.balign 8
av: .quad a,136,0,8,17,17,1
bv: .quad b,544,512,17,16,-32,2
cv: .quad out,128,0,8,16,16,1
a: .rept 136
 .double 1
 .endr
b: .rept 544
 .double 1
 .endr
.bss
.balign 64
out: .skip 1024
workspace: .skip 16384
.section .note.GNU-stack,"",@progbits
