/* Development observer only: status separately, register+MXCSR preservation. */
.intel_syntax noprefix
.text
.globl qr_abi_call
.type qr_abi_call,@function
qr_abi_call:
 push rbp
 push rbx
 push r12
 push r13
 push r14
 push r15
 sub rsp,136
 mov [rsp+48],rsi
 mov [rsp+56],rdi
 mov [rsp+64],r8
 stmxcsr [rsp+72]
 mov [rsp+76],ecx
 ldmxcsr [rsp+76]
 mov r10,rsi
 mov rax,[r10+48]
 mov [rsp],rax
 mov rax,[r10+56]
 mov [rsp+8],rax
 mov rax,[r10+64]
 mov [rsp+16],rax
 mov rax,[r10+72]
 mov [rsp+24],rax
 mov rdi,[r10]
 mov rsi,[r10+8]
 mov rdx,[r10+16]
 mov rcx,[r10+24]
 mov r8,[r10+32]
 mov r9,[r10+40]
 mov rbp,0x123456789abcdef0
 mov rbx,0x23456789abcdef01
 mov r12,0x3456789abcdef012
 mov r13,0x456789abcdef0123
 mov r14,0x56789abcdef01234
 mov r15,0x6789abcdef012345
 call QWORD PTR [rsp+56]
 mov r10,[rsp+64]
 mov [r10],eax
 stmxcsr [rsp+80]
 xor eax,eax
 mov r10,0x123456789abcdef0
 cmp rbp,r10
 je 1f
 or eax,1
1:mov r10,0x23456789abcdef01
 cmp rbx,r10
 je 2f
 or eax,2
2:mov r10,0x3456789abcdef012
 cmp r12,r10
 je 3f
 or eax,4
3:mov r10,0x456789abcdef0123
 cmp r13,r10
 je 4f
 or eax,8
4:mov r10,0x56789abcdef01234
 cmp r14,r10
 je 5f
 or eax,16
5:mov r10,0x6789abcdef012345
 cmp r15,r10
 je 6f
 or eax,32
6:mov r10d,[rsp+76]
 cmp r10d,[rsp+80]
 je 7f
 or eax,64
7:ldmxcsr [rsp+72]
 add rsp,136
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 pop rbp
 ret
/* Deliberately bad callee proves the observer catches all seven defects. */
.globl qr_abi_negative_control
.type qr_abi_negative_control,@function
qr_abi_negative_control:
 xor ebp,ebp
 xor ebx,ebx
 xor r12d,r12d
 xor r13d,r13d
 xor r14d,r14d
 xor r15d,r15d
 stmxcsr [rsp-8]
 xor DWORD PTR [rsp-8],1
 ldmxcsr [rsp-8]
 xor eax,eax
 ret
.section .note.GNU-stack,"",@progbits
