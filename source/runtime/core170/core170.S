/* Kru R170 native baseline: allocation-free, freestanding memory and Linux I/O.
 * ABI: SysV AMD64. -22 invalid args, syscalls return negative Linux errno.
 * Does not make invalid/user pointers safe to dereference; use address-space
 * validity and permissions as caller responsibilities. No libc dependency.
 * Each function is independently linkable with --gc-sections.
 */
.intel_syntax noprefix
.macro KFUNC name
  .section .text.\name,"ax",@progbits
  .p2align 4
  .global \name
  .type \name,@function
\name:
.endm
.macro KEND name
  .size \name,.-\name
.endm

KFUNC kru_memmove170
/* int memmove(void *dst, const void *src, u64 size).
 * For nonzero sizes, NULL or pointer wrap is an error; overlap is safe. */
    test rdx,rdx
    jz .Lmemmove_ok
    test rdi,rdi
    jz .Lmemmove_bad
    test rsi,rsi
    jz .Lmemmove_bad
    mov rax,rdi
    add rax,rdx
    jc .Lmemmove_bad
    mov rax,rsi
    add rax,rdx
    jc .Lmemmove_bad
    cmp rdi,rsi
    je .Lmemmove_ok
    mov rcx,rdx
    cmp rdi,rsi
    jb .Lmemmove_forward
    lea rax,[rsi+rdx]
    cmp rdi,rax
    jae .Lmemmove_forward
    /* Backwards copy for overlapping ranges. Restore DF before returning. */
    lea rdi,[rdi+rdx-1]
    lea rsi,[rsi+rdx-1]
    std
    rep movsb
    cld
    jmp .Lmemmove_ok
.Lmemmove_forward:
    rep movsb
.Lmemmove_ok:
    xor eax,eax
    ret
.Lmemmove_bad:
    mov rax,-22
    ret
KEND kru_memmove170

KFUNC kru_memzero170
/* int zero(void *dst, u64 size). */
    test rsi,rsi
    jz .Lmemzero_ok
    test rdi,rdi
    jz .Lmemzero_bad
    mov rax,rdi
    add rax,rsi
    jc .Lmemzero_bad
    mov rcx,rsi
    xor eax,eax
    rep stosb
.Lmemzero_ok:
    xor eax,eax
    ret
.Lmemzero_bad:
    mov rax,-22
    ret
KEND kru_memzero170

KFUNC kru_memequal170
/* int equal(const void *a, const void *b, u64 n):
 * 0 equal, 1 not equal, -22 bad span. Variable-time; NOT crypto memeq. */
    test rdx,rdx
    jz .Lmemequal_yes
    test rdi,rdi
    jz .Lmemequal_bad
    test rsi,rsi
    jz .Lmemequal_bad
    mov rax,rdi
    add rax,rdx
    jc .Lmemequal_bad
    mov rax,rsi
    add rax,rdx
    jc .Lmemequal_bad
    mov rcx,rdx
    repe cmpsb
    jne .Lmemequal_no
.Lmemequal_yes:
    xor eax,eax
    ret
.Lmemequal_no:
    mov eax,1
    ret
.Lmemequal_bad:
    mov rax,-22
    ret
KEND kru_memequal170

KFUNC kru_linux_write_all170
/* i64 write_all(int fd, const void *src, u64 n).
 * Returns 0 or -errno; write can be partially committed before a failure.
 * Does not hide nonblocking EAGAIN; explicit retries belong to the caller. */
    test edi,edi
    js .Lwrite_badfd
    test rdx,rdx
    jz .Lwrite_ok
    test rsi,rsi
    jz .Lwrite_bad
    mov rax,rsi
    add rax,rdx
    jc .Lwrite_bad
    mov r8,rdi
    mov r9,rsi
    mov r10,rdx
.Lwrite_loop:
    mov eax,1                /* Linux SYS_write */
    mov rdi,r8
    mov rsi,r9
    mov rdx,r10
    cmp rdx,0x7ffff000       /* Linux MAX_RW_COUNT per syscall */
    jbe .Lwrite_do
    mov edx,0x7ffff000
.Lwrite_do:
    syscall
    cmp rax,-4               /* EINTR */
    je .Lwrite_loop
    test rax,rax
    js .Lwrite_ret
    jz .Lwrite_eio
    sub r10,rax
    add r9,rax
    test r10,r10
    jnz .Lwrite_loop
.Lwrite_ok:
    xor eax,eax
.Lwrite_ret:
    ret
.Lwrite_eio:
    mov rax,-5
    ret
.Lwrite_badfd:
    mov rax,-9
    ret
.Lwrite_bad:
    mov rax,-22
    ret
KEND kru_linux_write_all170

KFUNC kru_linux_read_some170
/* i64 read_some(int fd, void *buf, u64 capacity, u64 *nread).
 * On error, *nread is untouched. Zero capacity is valid with NULL buffer. */
    test edi,edi
    js .Lread_badfd
    test rcx,rcx
    jz .Lread_bad
    test rdx,rdx
    jz .Lread_empty
    test rsi,rsi
    jz .Lread_bad
    mov rax,rsi
    add rax,rdx
    jc .Lread_bad
    push r12
    mov r12,rcx             /* syscall clobbers RCX and R11 */
    mov r8,rdi
    mov r9,rsi
    mov r10,rdx
.Lread_loop:
    xor eax,eax              /* Linux SYS_read */
    mov rdi,r8
    mov rsi,r9
    mov rdx,r10
    cmp rdx,0x7ffff000
    jbe .Lread_do
    mov edx,0x7ffff000
.Lread_do:
    syscall
    cmp rax,-4
    je .Lread_loop
    test rax,rax
    js .Lread_ret
    mov [r12],rax
    xor eax,eax
.Lread_ret:
    pop r12
    ret
.Lread_empty:
    mov qword ptr [rcx],0
    xor eax,eax
    ret
.Lread_badfd:
    mov rax,-9
    ret
.Lread_bad:
    mov rax,-22
    ret
KEND kru_linux_read_some170
.section .note.GNU-stack,"",@progbits
