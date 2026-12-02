/* R213: explicit revocable native buffer owners, opaque zero-copy views.
 * Every new buffer and slice is a tagged pointer into an mmap-backed,
 * append-only 24-byte metadata slab. Roots:
 *   [0] data address; [8] byte extent; [16] self.
 * Views:
 *   [0] data address; [8] bounded extent; [16] root.
 * Root descriptors outlive munmap so stale aliases and views trap 101.
 * A released owner cannot be released again, and views are never owners.
 * No collector, libc, C, LLVM, dynamic linker or generated runtime calls.
 * All emitted code uses x86-64-v1; r12/r13 are reserved slab pointers.
 */
.section .text

/* Parser of releasebuf(buffer)->i32, one checked side-effect opcode (102). */
ws_bufrelease_expr213:
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],9
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],9
    jne fail_bad
    push rax
    mov dil,')'
    call ws_char
    mov edi,1
    call ws_newreg
    pop rdx
    push rax
    mov esi,eax
    mov edi,102
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rax
    mov dword ptr [rip+ws_lasttype],1
    ret

/* Compiler-time helper emits allocation of a 24-byte descriptor in the
 * per-process 4096-byte metadata slab. Runtime result RAX=descriptor.
 * Runtime clobbers caller-saved registers; callers preserve live operands.
 * The generated fast/slow branch is backpatched at emission time.
 */
gen_buf_desc213:
    BYTE 0x4d; BYTE 0x39; BYTE 0xec   /* cmp r12,r13 */
    BYTE 0x0f; BYTE 0x85              /* jne fast */
    push r15
    mov dword ptr [r15],0
    add r15,4
    BYTE 0x31; BYTE 0xff              /* xor edi,edi */
    BYTE 0xbe; BYTE 0; BYTE 16; BYTE 0; BYTE 0 /* mov esi,4096 */
    BYTE 0xba; BYTE 3; BYTE 0; BYTE 0; BYTE 0  /* RW */
    BYTE 0x41; BYTE 0xba; BYTE 0x22; BYTE 0; BYTE 0; BYTE 0 /* private anonymous */
    BYTE 0x45; BYTE 0x31; BYTE 0xc0    /* xor r8d,r8d */
    BYTE 0x45; BYTE 0x31; BYTE 0xc9    /* xor r9d,r9d */
    BYTE 0xb8; BYTE 9; BYTE 0; BYTE 0; BYTE 0  /* mmap syscall */
    BYTE 0x0f; BYTE 0x05
    BYTE 0x48; BYTE 0x85; BYTE 0xc0
    BYTE 0x0f; BYTE 0x88
    mov eax,-1
    call record_fixup             /* negative errno => trap101 */
    BYTE 0x49; BYTE 0x89; BYTE 0xc4 /* mov r12,rax */
    BYTE 0x4c; BYTE 0x8d; BYTE 0xa8; BYTE 240; BYTE 15; BYTE 0; BYTE 0  /* lea r13,[rax+4080]: 170 descriptors, no overrun */
    pop rcx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov dword ptr [rcx],eax       /* patch JNE to fast path */
    BYTE 0x4c; BYTE 0x89; BYTE 0xe0 /* mov rax,r12 */
    BYTE 0x49; BYTE 0x83; BYTE 0xc4; BYTE 24 /* add r12,24 */
    ret

/* Shared continuation after successful data mmap from buf and buf64.
 * Runtime RAX=map base, [RSP]=checked byte length, 16-byte stack frame.
 * Preserve extent/mapbase around metadata slab allocation's syscall.
 */
gen_buf_root213:
    BYTE 0x48; BYTE 0x8b; BYTE 0x0c; BYTE 0x24  /* mov rcx,[rsp] length */
    BYTE 0x48; BYTE 0x89; BYTE 0x08            /* [base]=length (legacy header) */
    BYTE 0x50                                  /* push rax mapbase */
    BYTE 0x51                                  /* push rcx length */
    call gen_buf_desc213
    BYTE 0x59                                  /* pop rcx */
    BYTE 0x5a                                  /* pop rdx mapbase */
    BYTE 0x4c; BYTE 0x8d; BYTE 0x42; BYTE 8   /* lea r8,[rdx+8] */
    BYTE 0x4c; BYTE 0x89; BYTE 0x00            /* mov [rax],r8 data */
    BYTE 0x48; BYTE 0x89; BYTE 0x48; BYTE 8   /* mov [rax+8],rcx length */
    BYTE 0x48; BYTE 0x89; BYTE 0x40; BYTE 16  /* mov [rax+16],rax owner self */
    BYTE 0x48; BYTE 0x83; BYTE 0xc0; BYTE 1   /* return descriptor+1 */
    BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 16  /* restore mmap scratch frame */
    jmp gen_store

/* releasebuf owner only: unmap underlying byte storage, retain small root
 * descriptor as a revocation tombstone. Aliases and nested views all check
 * this tombstone in gen_buf_resolve191/gen_buf_resolve_rcx191. A release
 * on a view, null, or already-revoked owner exits status 101.
 */
gen_bufrelease213:
    call emit_load_a_peep
    BYTE 0x48; BYTE 0x85; BYTE 0xc0 /* test rax,rax */
    BYTE 0x0f; BYTE 0x84
    mov eax,-1
    call record_fixup
    BYTE 0xa8; BYTE 1             /* test al,1 (tagged?) */
    BYTE 0x0f; BYTE 0x84
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0x83; BYTE 0xe8; BYTE 1 /* sub rax,1 */
    BYTE 0x48; BYTE 0x39; BYTE 0x40; BYTE 16 /* cmp [rax+16],rax */
    BYTE 0x0f; BYTE 0x85
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0x83; BYTE 0x38; BYTE 0 /* cmp qword [rax],0 */
    BYTE 0x0f; BYTE 0x84
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0x89; BYTE 0xc2 /* mov rdx,rax owner */
    BYTE 0x48; BYTE 0x8b; BYTE 0x3a            /* mov rdi,[rdx] data */
    BYTE 0x48; BYTE 0x83; BYTE 0xef; BYTE 8   /* sub rdi,8 -> mmap base */
    BYTE 0x48; BYTE 0x8b; BYTE 0x72; BYTE 8  /* mov rsi,[rdx+8] extent */
    BYTE 0x48; BYTE 0x83; BYTE 0xc6; BYTE 8  /* add rsi,8 */
    BYTE 0xb8; BYTE 11; BYTE 0; BYTE 0; BYTE 0 /* munmap */
    BYTE 0x0f; BYTE 0x05
    BYTE 0x85; BYTE 0xc0          /* test eax,eax */
    BYTE 0x0f; BYTE 0x85
    mov eax,-1
    call record_fixup
    BYTE 0x48; BYTE 0xc7; BYTE 0x02; BYTE 0; BYTE 0; BYTE 0; BYTE 0 /* tombstone owner */
    BYTE 0x31; BYTE 0xc0         /* return 0 */
    jmp gen_store
