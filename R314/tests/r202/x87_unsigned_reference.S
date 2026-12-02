/* Independent x87 rounding oracle for u64->binary64. DEVELOPMENT TEST ONLY.
 * Reads raw little-endian u64 words from stdin and emits raw binary64 bits.
 * x87 80-bit precision represents all u64 values exactly prior to rounding.
 * No C, LLVM, Python, or libm required. */
.intel_syntax noprefix
.global _start
.section .text
_start:
 sub rsp,16
.next:
 xor eax,eax
 xor edi,edi
 mov rsi,rsp
 mov edx,8
 syscall
 test eax,eax
 jz .ok
 cmp eax,8
 jne .error
 fild qword ptr [rsp]
 test byte ptr [rsp+7],0x80
 jz .store
 fld qword ptr [rip+two64]
 faddp st(1),st(0)
.store:
 fstp qword ptr [rsp]
 mov eax,1
 mov edi,1
 mov rsi,rsp
 mov edx,8
 syscall
 cmp eax,8
 jne .error
 jmp .next
.ok:
 xor edi,edi
 mov eax,60
 syscall
.error:
 mov edi,2
 mov eax,60
 syscall
.section .rodata
two64: .quad 0x43f0000000000000
