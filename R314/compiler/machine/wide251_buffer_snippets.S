/* R251 wide IR32 buffer kernel. This code is NEVER called in the compiler:
 * it is copied as reloc-free x86-64-v1 bytes into generated executables.
 * r14: descriptor-slab next, rbx: end. Initialized at process entry only
 * for programs containing buffer opcodes. The root metadata slab stays mapped
 * after release so stale aliases read a tombstone, not freed memory.
 * No references to compiler symbols or external libraries are allowed here.
 */
.section .text
r251_buf_new_bytes:
    cmp eax,0x7fffffff
    jbe .L251_new_length_ok
    mov edi,101
    mov eax,60
    syscall
.L251_new_length_ok:
    push rax                      /* u32 capacity */
    lea rsi,[rax+8]
    xor edi,edi
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    jns .L251_new_data_ok
    mov edi,101
    mov eax,60
    syscall
.L251_new_data_ok:
    mov rcx,[rsp]
    mov [rax],rcx               /* legacy data-header length */
    lea rcx,[rax+8]
    push rcx                    /* preserve data across metadata mmap */
    cmp r14,rbx
    jne .L251_new_have_slab
    xor edi,edi
    mov esi,4096
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    jns .L251_new_slab_ok
    mov edi,101
    mov eax,60
    syscall
.L251_new_slab_ok:
    mov r14,rax
    lea rbx,[rax+4080]          /* 170 descriptors of 24 bytes */
.L251_new_have_slab:
    mov rax,r14
    add r14,24
    pop rcx                     /* data pointer */
    pop rdx                     /* byte length */
    mov [rax],rcx
    mov [rax+8],rdx
    mov [rax+16],rax             /* root marker */
    inc rax                     /* tagged owner handle */
r251_buf_new_end:

/* RAX: tagged root, ECX: unsigned index. returns selected byte in EAX. */
r251_buf_get_bytes:
    test rax,rax
    jz .L251_get_trap
    test al,1
    jz .L251_get_trap
    dec rax
    mov r9,[rax]
    test r9,r9
    jz .L251_get_trap
    mov r8,[rax+16]          /* root owner of direct or sliced handle */
    test r8,r8
    jz .L251_get_trap
    cmp qword ptr [r8],0      /* shared revocation tombstone */
    je .L251_get_trap
    cmp qword ptr [r8+16],r8  /* root descriptor must identify itself */
    jne .L251_get_trap
    cmp ecx,0x7fffffff
    ja .L251_get_trap
    cmp rcx,[rax+8]
    jae .L251_get_trap
    movzx eax,byte ptr [r9+rcx]
    jmp .L251_get_end
.L251_get_trap:
    mov edi,101
    mov eax,60
    syscall
.L251_get_end:
r251_buf_get_end:

/* RAX: tagged root, ECX: unsigned index, EDX: unsigned byte. */
r251_buf_set_bytes:
    test rax,rax
    jz .L251_set_trap
    test al,1
    jz .L251_set_trap
    dec rax
    mov r9,[rax]
    test r9,r9
    jz .L251_set_trap
    mov r8,[rax+16]          /* root owner of direct or sliced handle */
    test r8,r8
    jz .L251_set_trap
    cmp qword ptr [r8],0      /* shared revocation tombstone */
    je .L251_set_trap
    cmp qword ptr [r8+16],r8  /* root descriptor must identify itself */
    jne .L251_set_trap
    cmp ecx,0x7fffffff
    ja .L251_set_trap
    cmp rcx,[rax+8]
    jae .L251_set_trap
    cmp edx,255
    ja .L251_set_trap
    mov byte ptr [r9+rcx],dl
    xor eax,eax
    jmp .L251_set_end
.L251_set_trap:
    mov edi,101
    mov eax,60
    syscall
.L251_set_end:
r251_buf_set_end:

/* RAX: root owner; success unmaps data and leaves a revocation tombstone.
 * A second release, a null handle or nonroot tag exits status 101. */
r251_buf_release_bytes:
    test rax,rax
    jz .L251_release_trap
    test al,1
    jz .L251_release_trap
    dec rax
    cmp qword ptr [rax+16],rax
    jne .L251_release_trap
    cmp qword ptr [rax],0
    je .L251_release_trap
    mov rdx,rax
    mov rdi,[rdx]
    sub rdi,8
    mov rsi,[rdx+8]
    add rsi,8
    mov eax,11
    syscall
    test eax,eax
    jne .L251_release_trap
    mov qword ptr [rdx],0
    xor eax,eax
    jmp .L251_release_end
.L251_release_trap:
    mov edi,101
    mov eax,60
    syscall
.L251_release_end:
r251_buf_release_end:

/* R251 scalar buffer length, root handle only. Views are deliberately
 * unsupported until full zero-copy view lowering and revocation parity. */
r251_buf_len_bytes:
    test rax,rax
    jz .L251_len_trap
    test al,1
    jz .L251_len_trap
    dec rax
    cmp qword ptr [rax],0
    je .L251_len_trap
    mov r8,[rax+16]          /* root owner of direct or sliced handle */
    test r8,r8
    jz .L251_len_trap
    cmp qword ptr [r8],0      /* shared revocation tombstone */
    je .L251_len_trap
    cmp qword ptr [r8+16],r8  /* root descriptor must identify itself */
    jne .L251_len_trap
    mov eax,[rax+8]
    jmp .L251_len_done
.L251_len_trap:
    mov edi,101
    mov eax,60
    syscall
.L251_len_done:
r251_buf_len_end:

/* getc(): sys_read 1 byte from stdin, -1 EOF, raw negative errno otherwise.
 * EINTR retries, no libc. Error/EOF behavior mirrors the mature backend. */
r251_getc_bytes:
    sub rsp,16
.L251_getc_retry:
    xor eax,eax
    xor edi,edi
    mov rsi,rsp
    mov edx,1
    syscall
    cmp eax,-4
    je .L251_getc_retry
    cmp eax,1
    jne .L251_getc_fallback
    movzx eax,byte ptr [rsp]
    jmp .L251_getc_end
.L251_getc_fallback:
    test eax,eax
    jne .L251_getc_end
    mov eax,-1
.L251_getc_end:
    add rsp,16
r251_getc_end:

/* Signed divide/remainder: EAX:EDX implicit dividend, ECX divisor.
 * Trap on zero and MIN/-1 before IDIV, avoiding SIGFPE. */
r251_div32_bytes:
    test ecx,ecx
    je .L251_div32_trap
    cmp eax,0x80000000
    jne .L251_div32_do
    cmp ecx,-1
    je .L251_div32_trap
.L251_div32_do:
    cdq
    idiv ecx
    jmp .L251_div32_end
.L251_div32_trap:
    mov edi,101
    mov eax,60
    syscall
.L251_div32_end:
r251_div32_end:
r251_div64_bytes:
    test rcx,rcx
    je .L251_div64_trap
    mov rdx,0x8000000000000000
    cmp rax,rdx
    jne .L251_div64_do
    cmp rcx,-1
    je .L251_div64_trap
.L251_div64_do:
    cqo
    idiv rcx
    jmp .L251_div64_end
.L251_div64_trap:
    mov edi,101
    mov eax,60
    syscall
.L251_div64_end:
r251_div64_end:

/* Zero-copy checked buffer view. RAX=parent (tagged descriptor), ECX=offset,
 * EDX=length. [descriptor+16] carries the immutable root pointer, not a
 * reference to its immediate parent, so nested views observe revocation.
 */
r251_buf_slice_bytes:
    test rax,rax
    jz .L251_slice_trap
    test al,1
    jz .L251_slice_trap
    dec rax
    mov r9,[rax]                 /* parent data address */
    mov r8,[rax+16]             /* original root */
    test r8,r8
    jz .L251_slice_trap
    cmp qword ptr [r8],0
    je .L251_slice_trap
    cmp qword ptr [r8+16],r8
    jne .L251_slice_trap
    cmp ecx,0x7fffffff
    ja .L251_slice_trap
    cmp edx,0x7fffffff
    ja .L251_slice_trap
    cmp rcx,[rax+8]
    ja .L251_slice_trap
    mov r11,[rax+8]
    sub r11,rcx
    cmp rdx,r11
    ja .L251_slice_trap
    lea r9,[r9+rcx]             /* zero-copy data offset */
    push r8                     /* root descriptor */
    push rdx                    /* checked slice length */
    push r9                     /* checked slice data address */
    cmp r14,rbx
    jne .L251_slice_have_slab
    xor edi,edi
    mov esi,4096
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    jns .L251_slice_slab_ok
    mov edi,101
    mov eax,60
    syscall
.L251_slice_slab_ok:
    mov r14,rax
    lea rbx,[rax+4080]
.L251_slice_have_slab:
    mov rax,r14
    add r14,24
    pop rcx                     /* data */
    pop rdx                     /* length */
    pop r8                      /* original root */
    mov [rax],rcx
    mov [rax+8],rdx
    mov [rax+16],r8
    inc rax                     /* tagged view descriptor */
    jmp .L251_slice_done
.L251_slice_trap:
    mov edi,101
    mov eax,60
    syscall
.L251_slice_done:
r251_buf_slice_end:

/* R252 cold shared integer trap. Reloc-free, copied once per executable that
 * actually uses checked division or shifts. Mirror mature Kru diagnostics.
 * Use immediate message in the executable's RX text, no allocations. */
r252_integer_panic_bytes:
    mov edi,2
    lea rsi,[rip+.L252_panic_message]
    mov edx,.L252_panic_msg_end-.L252_panic_message
    mov eax,1
    syscall
    mov edi,101
    mov eax,60
    syscall
.L252_panic_message:
    .ascii "kru: invalid integer operation\n"
.L252_panic_msg_end:
r252_integer_panic_end:

/* R252 portable constant-time popcount and defined-on-zero ctz.
 * Only instructions required by baseline x86-64; no CPU feature checks,
 * no relocations, no branches in the popcount SWAR sequences. */
r252_popcnt32_bytes:
    mov ecx,eax
    shr ecx,1
    and ecx,0x55555555
    sub eax,ecx
    mov ecx,eax
    and eax,0x33333333
    shr ecx,2
    and ecx,0x33333333
    add eax,ecx
    mov ecx,eax
    shr ecx,4
    add eax,ecx
    and eax,0x0f0f0f0f
    imul eax,eax,0x01010101
    shr eax,24
r252_popcnt32_end:

r252_popcnt64_bytes:
    mov rcx,rax
    shr rcx,1
    movabs rdx,0x5555555555555555
    and rcx,rdx
    sub rax,rcx
    mov rcx,rax
    shr rcx,2
    movabs rdx,0x3333333333333333
    and rax,rdx
    and rcx,rdx
    add rax,rcx
    mov rcx,rax
    shr rcx,4
    add rax,rcx
    movabs rdx,0x0f0f0f0f0f0f0f0f
    and rax,rdx
    movabs rcx,0x0101010101010101
    imul rax,rcx
    shr rax,56
r252_popcnt64_end:

r252_ctz32_bytes:
    test eax,eax
    jz .L252_ctz32_zero
    bsf eax,eax
    jmp .L252_ctz32_done
.L252_ctz32_zero:
    mov eax,32
.L252_ctz32_done:
r252_ctz32_end:

r252_ctz64_bytes:
    test rax,rax
    jz .L252_ctz64_zero
    bsf rax,rax
    jmp .L252_ctz64_done
.L252_ctz64_zero:
    mov eax,64
.L252_ctz64_done:
r252_ctz64_end:

/* Count leading zeroes: BSR requires nonzero. Handle zero explicitly;
 * 31/63 minus the leading set-bit index for all other operands. */
r252_clz32_bytes:
    test eax,eax
    jz .L252_clz32_zero
    bsr ecx,eax
    mov eax,31
    sub eax,ecx
    jmp .L252_clz32_done
.L252_clz32_zero:
    mov eax,32
.L252_clz32_done:
r252_clz32_end:

r252_clz64_bytes:
    test rax,rax
    jz .L252_clz64_zero
    bsr rcx,rax
    mov eax,63
    sub eax,ecx
    jmp .L252_clz64_done
.L252_clz64_zero:
    mov eax,64
.L252_clz64_done:
r252_clz64_end:

/* R255 portable runtime dispatch.  CPUID uses only baseline x86-64 ISA.
 * The generated code reserves a private eight-byte prefix before slot zero,
 * stores tested features there once before calling main, and never changes
 * executable text or trusts build-host features.  Linux x86-64 only. */
/* Each fragment contains internal short/near branches only; no external
 * relocations. If one family is absent, its CPUID leaves are never queried. */
r255_cpuid_begin:
    push rbx
    xor r8d,r8d                  /* feature mask: 1 POPCNT,2 BMI1,4 LZCNT */
r255_cpuid_begin_end:

r255_cpuid_pop_probe:
    mov eax,1
    cpuid
    test ecx,0x800000           /* CPUID.1:ECX[23] POPCNT */
    jz .L255_no_popcnt
    or r8d,1
.L255_no_popcnt:
r255_cpuid_pop_end:

r255_cpuid_bmi_probe:
    xor eax,eax
    cpuid
    cmp eax,7
    jb .L255_no_leaf7
    mov eax,7
    xor ecx,ecx
    cpuid
    test ebx,8                  /* CPUID.7.0:EBX[3] BMI1 */
    jz .L255_no_leaf7
    or r8d,2
.L255_no_leaf7:
r255_cpuid_bmi_end:

r255_cpuid_lzcnt_probe:
    mov eax,0x80000000
    cpuid
    cmp eax,0x80000001
    jb .L255_no_extended
    mov eax,0x80000001
    cpuid
    test ecx,0x20              /* CPUID.80000001:ECX[5] LZCNT/ABM */
    jz .L255_no_extended
    or r8d,4
.L255_no_extended:
r255_cpuid_lzcnt_end:

r255_cpuid_finish:
    mov dword ptr [r13-8],r8d
    pop rbx
r255_cpuid_finish_end:

/* Fast variants are copied as position-independent bare instructions.
 * The software path remains present and is the only possible branch when
 * the runtime CPU does not advertise a given instruction. */
r255_popcnt32_fast:
    popcnt eax,eax
r255_popcnt32_fast_end:
r255_popcnt64_fast:
    popcnt rax,rax
r255_popcnt64_fast_end:
r255_ctz32_fast:
    tzcnt eax,eax
r255_ctz32_fast_end:
r255_ctz64_fast:
    tzcnt rax,rax
r255_ctz64_fast_end:
r255_clz32_fast:
    lzcnt eax,eax
r255_clz32_fast_end:
r255_clz64_fast:
    lzcnt rax,rax
r255_clz64_fast_end:

/* R257 independent ERMS and vector-feature selection.
 * ERMS is a CPUID.7 scalar REP-string capability.  It does NOT depend on
 * XSAVE/OSXSAVE, AVX, XCR0 or the kernel enabling YMM/ZMM state.  R256
 * accidentally disabled it whenever AVX state was unavailable.  Query
 * leaf 7 once, cache the leaf-7 feature mask in r9d, then gate only AVX2
 * and AVX-512F behind CPUID.1 and XGETBV.  No optional instructions can
 * execute on an unsupported host: XGETBV itself requires OSXSAVE.  This
 * fragment is position-independent and has no external relocations. */
r256_cpuid_avx_probe:
    xor eax,eax
    cpuid
    cmp eax,7
    jb .L257_bulk_probe_done
    mov eax,7
    xor ecx,ecx
    cpuid
    test ebx,0x200             /* ERMS: CPUID.7.0:EBX[9] */
    jz .L257_no_erms
    or r8d,32                  /* safe even with no AVX OS support */
.L257_no_erms:
    mov r9d,ebx                /* preserve feature mask across CPUID.1 */
    test r9d,0x10020           /* neither AVX2 nor AVX-512F: done */
    jz .L257_bulk_probe_done
    mov eax,1
    cpuid
    mov eax,ecx
    and eax,0x1c000000        /* XSAVE + OSXSAVE + AVX */
    cmp eax,0x1c000000
    jne .L257_bulk_probe_done
    xor ecx,ecx
    xgetbv                     /* ECX=0, valid only after OSXSAVE */
    mov edx,eax               /* low XCR0 bits, no CPUID afterwards */
    and eax,6                  /* XMM + YMM */
    cmp eax,6
    jne .L257_bulk_probe_done
    test r9d,0x20             /* AVX2: CPUID.7.0:EBX[5] */
    jz .L257_no_avx2
    or r8d,8
.L257_no_avx2:
    and edx,0xe6              /* XMM/YMM/opmask/ZMM_Hi256/Hi16_ZMM */
    cmp edx,0xe6
    jne .L257_bulk_probe_done
    test r9d,0x10000          /* AVX-512F: CPUID.7.0:EBX[16] */
    jz .L257_bulk_probe_done
    or r8d,16
.L257_bulk_probe_done:
r256_cpuid_avx_probe_end:

/* Compile-time macro expands two INDEPENDENT reloc-free copies. Baseline
 * contains absolutely no VEX/EVEX instruction bytes or CPUID dependency;
 * adaptive paths test the cached feature mask at each bulk call.
 * Memory safety: always verify live tagged descriptors, shared root tombstones
 * and full count bounds before touching data. Vector loops consume whole
 * 64/32-byte blocks; scalar REP tails never touch an extra byte. */
.macro R256_FILL adaptive
    test rax,rax
    jz .L256_fill_trap\@
    test al,1
    jz .L256_fill_trap\@
    dec rax
    mov r9,[rax]
    test r9,r9
    jz .L256_fill_trap\@
    mov r8,[rax+16]
    test r8,r8
    jz .L256_fill_trap\@
    cmp qword ptr [r8],0
    je .L256_fill_trap\@
    cmp qword ptr [r8+16],r8
    jne .L256_fill_trap\@
    cmp ecx,255
    ja .L256_fill_trap\@
    cmp edx,0x7fffffff
    ja .L256_fill_trap\@
    cmp rdx,[rax+8]
    ja .L256_fill_trap\@
    mov rdi,r9
    mov r10d,edx               /* original return count */
    mov r11d,ecx               /* fill byte, preserved across vector loop */
    mov ecx,edx                /* bounded byte count */
.if \adaptive
    test dword ptr [r13-8],32
    jnz .L256_fill_scalar\@
    cmp ecx,512
    jb .L256_fill_try_ymm\@
    test dword ptr [r13-8],16
    jz .L256_fill_try_ymm\@
    imul eax,r11d,0x01010101
    vmovd xmm0,eax
    vpbroadcastd zmm0,xmm0
.L256_fill_zmm_loop\@:
    cmp ecx,64
    jb .L256_fill_zmm_tail\@
    vmovdqu64 zmmword ptr [rdi],zmm0
    add rdi,64
    sub ecx,64
    jmp .L256_fill_zmm_loop\@
.L256_fill_zmm_tail\@:
    vzeroupper
    jmp .L256_fill_scalar\@
.L256_fill_try_ymm\@:
    cmp ecx,256
    jb .L256_fill_scalar\@
    test dword ptr [r13-8],8
    jz .L256_fill_scalar\@
    imul eax,r11d,0x01010101
    vmovd xmm0,eax
    vpbroadcastd ymm0,xmm0
.L256_fill_ymm_loop\@:
    cmp ecx,32
    jb .L256_fill_ymm_tail\@
    vmovdqu ymmword ptr [rdi],ymm0
    add rdi,32
    sub ecx,32
    jmp .L256_fill_ymm_loop\@
.L256_fill_ymm_tail\@:
    vzeroupper
.endif
.L256_fill_scalar\@:
    mov eax,r11d
    rep stosb
    mov eax,r10d
    jmp .L256_fill_done\@
.L256_fill_trap\@:
    mov edi,101
    mov eax,60
    syscall
.L256_fill_done\@:
.endm

r256_buf_fill_bytes:
    R256_FILL 1
r256_buf_fill_end:
r256_buf_fill_baseline:
    R256_FILL 0
r256_buf_fill_baseline_end:

.macro R256_COPY adaptive
    test rax,rax
    jz .L256_copy_trap\@
    test al,1
    jz .L256_copy_trap\@
    dec rax
    mov r9,[rax]               /* destination data */
    test r9,r9
    jz .L256_copy_trap\@
    mov r8,[rax+16]
    test r8,r8
    jz .L256_copy_trap\@
    cmp qword ptr [r8],0
    je .L256_copy_trap\@
    cmp qword ptr [r8+16],r8
    jne .L256_copy_trap\@
    cmp edx,0x7fffffff
    ja .L256_copy_trap\@
    cmp rdx,[rax+8]
    ja .L256_copy_trap\@
    test rcx,rcx
    jz .L256_copy_trap\@
    test cl,1
    jz .L256_copy_trap\@
    dec rcx
    mov r10,[rcx]              /* source data */
    test r10,r10
    jz .L256_copy_trap\@
    mov r8,[rcx+16]
    test r8,r8
    jz .L256_copy_trap\@
    cmp qword ptr [r8],0
    je .L256_copy_trap\@
    cmp qword ptr [r8+16],r8
    jne .L256_copy_trap\@
    cmp rdx,[rcx+8]
    ja .L256_copy_trap\@
    mov rdi,r9
    mov rsi,r10
    mov ecx,edx
    mov r11d,edx               /* original return count */
    test ecx,ecx
    jz .L256_copy_done\@
    cmp rdi,rsi
    jbe .L256_copy_forward\@
    lea r8,[rsi+rcx]          /* safe: bounded mapped extent */
    cmp rdi,r8
    jae .L256_copy_forward\@
    /* Backwards overlap: REP MOVSB plus restored direction flag. It
     * is always correct; avoid vectorizing into destructive overlap. */
    lea rdi,[rdi+rcx-1]
    lea rsi,[rsi+rcx-1]
    std
    rep movsb
    cld
    jmp .L256_copy_done\@
.L256_copy_forward\@:
.if \adaptive
    test dword ptr [r13-8],32
    jnz .L256_copy_scalar\@
    cmp ecx,512
    jb .L256_copy_try_ymm\@
    test dword ptr [r13-8],16
    jz .L256_copy_try_ymm\@
.L256_copy_zmm_loop\@:
    cmp ecx,64
    jb .L256_copy_zmm_tail\@
    vmovdqu64 zmm0,zmmword ptr [rsi]
    vmovdqu64 zmmword ptr [rdi],zmm0
    add rsi,64
    add rdi,64
    sub ecx,64
    jmp .L256_copy_zmm_loop\@
.L256_copy_zmm_tail\@:
    vzeroupper
    jmp .L256_copy_scalar\@
.L256_copy_try_ymm\@:
    cmp ecx,256
    jb .L256_copy_scalar\@
    test dword ptr [r13-8],8
    jz .L256_copy_scalar\@
.L256_copy_ymm_loop\@:
    cmp ecx,32
    jb .L256_copy_ymm_tail\@
    vmovdqu ymm0,ymmword ptr [rsi]
    vmovdqu ymmword ptr [rdi],ymm0
    add rsi,32
    add rdi,32
    sub ecx,32
    jmp .L256_copy_ymm_loop\@
.L256_copy_ymm_tail\@:
    vzeroupper
.endif
.L256_copy_scalar\@:
    rep movsb
.L256_copy_done\@:
    mov eax,r11d
    jmp .L256_copy_return\@
.L256_copy_trap\@:
    mov edi,101
    mov eax,60
    syscall
.L256_copy_return\@:
.endm
r256_buf_copy_bytes:
    R256_COPY 1
r256_buf_copy_end:
r256_buf_copy_baseline:
    R256_COPY 0
r256_buf_copy_baseline_end:
