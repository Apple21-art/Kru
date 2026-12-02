/* R219: checked raw file-descriptor I/O without exposing a pointer cast.
 * readfd64(buffer, fd:i64, count:i64)->i64     opcode 104
 * writefd64(buffer, fd:i64, count:i64)->i64    opcode 105
 * The buffer owner is validated and its bounds checked before syscall;
 * uses Linux read/write directly. Returns partial counts or raw -errno.
 * EINTR retries only when no bytes were transferred. The emitted path is
 * baseline x86-64 and has no libc/runtime dependencies.
 * The descriptor is borrowed; its close/dup lifecycle is the user's job.
 */
.section .text
gen219_readfd64:
    xor r11d,r11d
    jmp gen219_fd64_io
gen219_writefd64:
    mov r11d,1
gen219_fd64_io:
    push r11
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx             /* fd */
    movzx edi,word ptr [r14+7]
    call emit_load_rdx189          /* count */
    /* rax:handle, rcx:fd, rdx:count; resolver keeps rcx/rdx */
    call gen_buf_check64_193       /* revocation & unsigned bounds */
    BYTE 0x48; BYTE 0x89; BYTE 0xc6 /* mov rsi,rax buffer data */
    BYTE 0x48; BYTE 0x89; BYTE 0xcf /* mov rdi,rcx fd */
    /* Kernel MAX_RW_COUNT 0x7ffff000, not arbitrary SSIZE_MAX. */
    BYTE 0x48; BYTE 0x81; BYTE 0xfa; BYTE 0x00; BYTE 0xf0; BYTE 0xff; BYTE 0x7f
    BYTE 0x76; BYTE 0x07
    BYTE 0x48; BYTE 0xc7; BYTE 0xc2; BYTE 0x00; BYTE 0xf0; BYTE 0xff; BYTE 0x7f
    pop r11
    mov eax,r11d
    BYTE 0xb8; DWORD_EAX          /* mov eax, SYS_read|SYS_write */
    BYTE 0x0f; BYTE 0x05          /* syscall */
    BYTE 0x83; BYTE 0xf8; BYTE 0xfc /* cmp eax,-EINTR */
    BYTE 0x74; BYTE 0xf4          /* retry from mov eax; -12 */
    jmp gen_store
