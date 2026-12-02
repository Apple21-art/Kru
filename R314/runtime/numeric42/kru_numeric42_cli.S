/* R42 first-party streaming array CLI: native Linux syscall-only ELF.
 * Binary f64/i32 arrays, SSE2 kernels, bounded 3 MiB working set.
 * No libc, Python, GCC or external linker when executed by Kru.
 * Inputs are raw, little-endian, one-dimensional arrays. stdout raw output.
 */
.intel_syntax noprefix
.global _start
.equ CHUNK,1048576
.equ O_NOFOLLOW,131072
.section .text
_start:
 mov r13,qword ptr [rsp] /* argc */
 lea r12,[rsp+8] /* argv */
 cmp r13,3
 jb fail
 mov rdi,qword ptr [r12+8] /* argv[1] */
 mov esi,OFFSET FLAT:op_fadd
 call str_eq
 test eax,eax
 jz .Lop_fadd
 mov rdi,qword ptr [r12+8]
 mov esi,OFFSET FLAT:op_fmul
 call str_eq
 test eax,eax
 jz .Lop_fmul
 mov rdi,qword ptr [r12+8]
 mov esi,OFFSET FLAT:op_fdot
 call str_eq
 test eax,eax
 jz .Lop_fdot
 mov rdi,qword ptr [r12+8]
 mov esi,OFFSET FLAT:op_fsum
 call str_eq
 test eax,eax
 jz .Lop_fsum
 mov rdi,qword ptr [r12+8]
 mov esi,OFFSET FLAT:op_iadd
 call str_eq
 test eax,eax
 jz .Lop_iadd
 mov rdi,qword ptr [r12+8]
 mov esi,OFFSET FLAT:op_isum
 call str_eq
 test eax,eax
 jz .Lop_isum
 jmp fail
.Lop_fadd:
 mov ebx,1
 jmp open_files
.Lop_fmul:
 mov ebx,2
 jmp open_files
.Lop_fdot:
 mov ebx,3
 jmp open_files
.Lop_fsum:
 mov ebx,4
 jmp open_files
.Lop_iadd:
 mov ebx,5
 jmp open_files
.Lop_isum:
 mov ebx,6
open_files:
 cmp ebx,4
 je .Lunary
 cmp ebx,6
 je .Lunary
 cmp r13,4
 jne fail
 jmp .Lopen
.Lunary:
 cmp r13,3
 jne fail
.Lopen:
 mov eax,257 /* openat(AT_FDCWD,path,O_RDONLY|O_NOFOLLOW) */
 mov edi,-100
 mov rsi,qword ptr [r12+16]
 mov edx,O_NOFOLLOW
 xor r10d,r10d
 syscall
 test eax,eax
 js fail
 mov r14d,eax
 xor r15d,r15d
 cmp ebx,4
 je .Linputs_open
 cmp ebx,6
 je .Linputs_open
 mov eax,257
 mov edi,-100
 mov rsi,qword ptr [r12+24]
 mov edx,O_NOFOLLOW
 xor r10d,r10d
 syscall
 test eax,eax
 js fail
 mov r15d,eax
.Linputs_open:
 pxor xmm7,xmm7   /* f64 running reduction */
 mov dword ptr [rip+iacc],0
 xor ebp,ebp     /* bytes processed modulo 2^64 */
.Lloop:
 mov edi,r14d
 lea rsi,[rip+input_a]
 mov edx,CHUNK
 call read_chunk
 test eax,eax
 jz .Lfinish
 mov r12,rax  /* chunk bytes */
 mov ecx,3
 cmp ebx,5
 jae .Lalign_check
 mov ecx,7
.Lalign_check:
 test rax,rcx
 jnz fail
 cmp rbx,4
 je .Ldispatch
 cmp rbx,6
 je .Ldispatch
 mov edi,r15d
 lea rsi,[rip+input_b]
 mov rdx,r12
 call read_exact
.Ldispatch:
 lea rsi,[rip+input_a]
 lea rdx,[rip+input_b]
 mov rcx,r12
 cmp ebx,5
 jae .Lcount_i
 shr rcx,3
 jmp .Lselect
.Lcount_i:
 shr rcx,2
.Lselect:
 cmp ebx,1
 je .Ldo_fadd
 cmp ebx,2
 je .Ldo_fmul
 cmp ebx,3
 je .Ldo_fdot
 cmp ebx,4
 je .Ldo_fsum
 cmp ebx,5
 je .Ldo_iadd
 jmp .Ldo_isum
.Ldo_fadd:
 lea rdi,[rip+output]
 call kru_f64_add
 jmp .Lwrite_chunk
.Ldo_fmul:
 lea rdi,[rip+output]
 call kru_f64_mul
 jmp .Lwrite_chunk
.Ldo_fdot:
 mov rdi,rsi
 mov rsi,rdx
 mov rdx,rcx
 call kru_f64_dot
 addsd xmm7,xmm0
 jmp .Lend_chunk
.Ldo_fsum:
 mov rdi,rsi
 mov rsi,rcx
 call kru_f64_sum
 addsd xmm7,xmm0
 jmp .Lend_chunk
.Ldo_iadd:
 lea rdi,[rip+output]
 call kru_i32_add
 jmp .Lwrite_chunk
.Ldo_isum:
 mov rdi,rsi
 mov rsi,rcx
 call kru_i32_sum_wrap
 add dword ptr [rip+iacc],eax
 jmp .Lend_chunk
.Lwrite_chunk:
 lea rsi,[rip+output]
 mov rdx,r12
 call write_all
.Lend_chunk:
 add rbp,r12
 jc fail
 jmp .Lloop
.Lfinish:
 cmp ebx,4
 je .Lfinish_write
 cmp ebx,6
 je .Lfinish_write
 /* Detect a longer second input even if lengths differ by a byte. */
 xor eax,eax
 mov edi,r15d
 lea rsi,[rip+input_b]
 mov edx,1
 syscall
 test eax,eax
 jne fail
.Lfinish_write:
 cmp ebx,3
 je .Lfinish_float
 cmp ebx,4
 je .Lfinish_float
 cmp ebx,6
 je .Lfinish_i
 jmp done
.Lfinish_float:
 movsd qword ptr [rip+output],xmm7
 lea rsi,[rip+output]
 mov edx,8
 call write_all
 jmp done
.Lfinish_i:
 mov eax,dword ptr [rip+iacc]
 mov dword ptr [rip+output],eax
 lea rsi,[rip+output]
 mov edx,4
 call write_all
 jmp done

/* rdi=left pointer, rsi=literal address, eax=0 if equal, else 1 */
str_eq:
 xor ecx,ecx
.Lstr_loop:
 mov al,byte ptr [rdi+rcx]
 cmp al,byte ptr [rsi+rcx]
 jne .Lstr_ne
 test al,al
 jz .Lstr_equal
 inc ecx
 jmp .Lstr_loop
.Lstr_ne:
 mov eax,1
 ret
.Lstr_equal:
 xor eax,eax
 ret
/* read up to rdx bytes, filling until EOF. eax=read bytes, fail on error */
read_chunk:
 push rbx
 push r12
 push r13
 mov r13d,edi
 mov r12,rsi
 mov rbx,rdx
 xor r10d,r10d
.Lread_again:
 cmp r10,rbx
 jae .Lread_done
 xor eax,eax
 mov edi,r13d
 lea rsi,[r12+r10]
 mov rdx,rbx
 sub rdx,r10
 syscall
 cmp rax,-4
 je .Lread_again
 test rax,rax
 js fail
 jz .Lread_done
 add r10,rax
 jmp .Lread_again
.Lread_done:
 mov rax,r10
 pop r13
 pop r12
 pop rbx
 ret
/* read exactly rdx bytes, never early EOF; returns void */
read_exact:
 push rbx
 push r12
 push r13
 mov r13d,edi
 mov r12,rsi
 mov rbx,rdx
 xor r10d,r10d
.Lexact_again:
 cmp r10,rbx
 jae .Lexact_done
 xor eax,eax
 mov edi,r13d
 lea rsi,[r12+r10]
 mov rdx,rbx
 sub rdx,r10
 syscall
 cmp rax,-4
 je .Lexact_again
 test rax,rax
 jle fail
 add r10,rax
 jmp .Lexact_again
.Lexact_done:
 pop r13
 pop r12
 pop rbx
 ret
/* write every byte to fd=1, handle EINTR/partial writes. */
write_all:
 mov r9,rsi
 mov r8,rdx
.Lwrite_again:
 test r8,r8
 jz .Lwrite_done
 mov eax,1
 mov edi,1
 mov rsi,r9
 mov rdx,r8
 syscall
 cmp rax,-4
 je .Lwrite_again
 test rax,rax
 jle fail
 add r9,rax
 sub r8,rax
 jmp .Lwrite_again
.Lwrite_done:
 ret
done:
 mov eax,60
 xor edi,edi
 syscall
fail:
 mov eax,1
 mov edi,2
 lea rsi,[rip+error_msg]
 mov edx,OFFSET FLAT:error_len
 syscall
 mov eax,60
 mov edi,2
 syscall
.section .rodata
op_fadd: .asciz "f64-add"
op_fmul: .asciz "f64-mul"
op_fdot: .asciz "f64-dot"
op_fsum: .asciz "f64-sum"
op_iadd: .asciz "i32-add"
op_isum: .asciz "i32-sum"
error_msg: .ascii "kru-numeric: invalid input or I/O\n"
.set error_len,.-error_msg
.section .bss
.align 64
input_a: .skip CHUNK
.align 64
input_b: .skip CHUNK
.align 64
output: .skip CHUNK
.align 8
iacc: .long 0
.section .note.GNU-stack,"",@progbits
