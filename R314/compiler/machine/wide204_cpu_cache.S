/* R204: process-wide CPUID feature caching with an isolated RX/RW ELF image.
 * This compiler remains freestanding x86-64 and generates baseline code
 * except at CPUID-gated POPCNT/TZCNT call sites. The generated ELF installs
 * two 32-bit feature words in a distinct, non-executable RW PT_LOAD page.
 * _start initializes them once BEFORE main, including recursion and calls.
 * No writable data, CPUID, page padding or additional segment is emitted for
 * a program with no live feature ops, or when --baseline is requested.
 */
.section .text
r204_scan_features:
    mov dword ptr [rip+r204_feature],0
    cmp dword ptr [rip+r203_force_baseline],0
    jne .L204_scan_done
    xor r8d,r8d
.L204_scan_next:
    cmp r8d,[rip+nr]
    jae .L204_scan_done
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+r8],0
    jne .L204_scan_advance
    mov eax,r8d
    call rec_address
    movzx ecx,byte ptr [rax]
    cmp ecx,80
    jb .L204_scan_advance
    cmp ecx,83
    ja .L204_scan_advance
    mov dword ptr [rip+r204_feature],1
    ret
.L204_scan_advance:
    inc r8d
    jmp .L204_scan_next
.L204_scan_done:
    ret

/* _start initializes the two words BEFORE main, even under recursion. */
r204_emit_start_cpu:
    cmp dword ptr [rip+r204_feature],0
    je .L204_start_done
    BYTE 0xb8; BYTE 1; BYTE 0; BYTE 0; BYTE 0 /* mov eax,1 */
    BYTE 0x31; BYTE 0xc9                    /* xor ecx,ecx */
    BYTE 0x0f; BYTE 0xa2                    /* cpuid */
    BYTE 0x41; BYTE 0x89; BYTE 0xc8        /* mov r8d,ecx (POPCNT) */
    BYTE 0x31; BYTE 0xc0                    /* xor eax,eax */
    BYTE 0x0f; BYTE 0xa2                    /* cpuid max leaf */
    BYTE 0x83; BYTE 0xf8; BYTE 7             /* cmp eax,7 */
    BYTE 0x0f; BYTE 0x82                    /* jb no_leaf7 */
    push r15
    mov dword ptr [r15],0
    add r15,4
    BYTE 0xb8; BYTE 7; BYTE 0; BYTE 0; BYTE 0
    BYTE 0x31; BYTE 0xc9
    BYTE 0x0f; BYTE 0xa2
    BYTE 0x41; BYTE 0x89; BYTE 0xd9        /* mov r9d,ebx (BMI1) */
    BYTE 0xe9                              /* jmp after_leaf7 */
    push r15
    mov dword ptr [r15],0
    add r15,4
    mov rcx,[rsp+8]
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    BYTE 0x45; BYTE 0x31; BYTE 0xc9        /* no_leaf7: xor r9d,r9d */
    pop rcx
    pop rdx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    BYTE 0x44; BYTE 0x89; BYTE 0x05       /* mov [rip+cpu1],r8d */
    mov eax,0x20000000
    call record_fixup
    BYTE 0x44; BYTE 0x89; BYTE 0x0d       /* mov [rip+cpu7],r9d */
    mov eax,0x20000004
    call record_fixup
.L204_start_done:
    ret

/* Keep RX text immutable: an aligned, separate RW PT_LOAD holds feature bits.
 * RW cache is a zero-file-size, anonymous PT_LOAD at the next aligned
 * virtual page; only its p_memsz is nonzero. Debug metadata stays in file
 * after RX code and is not loaded into writable or executable segments. */
r204_layout_cache:
    cmp dword ptr [rip+r204_feature],0
    je .L204_layout_done
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+r204_text_end],eax
    add eax,4095
    jc fail_bad
    and eax,-4096
    cmp eax,MAX_OUTPUT-4096
    jae fail_bad
    mov [rip+r204_cache_offset],eax
    /* An anonymous zero-file-size PT_LOAD is cheaper than padding output
     * to 4 KiB. Linux builds its RW zero-filled page from p_memsz. */
    mov word ptr [rip+outbuf+56],3
    lea rdi,[rip+outbuf+176]
    mov dword ptr [rdi],1            /* PT_LOAD */
    mov dword ptr [rdi+4],6          /* R|W, never executable */
    mov eax,[rip+r204_cache_offset]
    mov qword ptr [rdi+8],0        /* bss-only, no bytes in the file */
    mov [rdi+16],rax                 /* p_vaddr */
    mov qword ptr [rdi+24],0
    mov qword ptr [rdi+32],0         /* p_filesz */
    mov qword ptr [rdi+40],8         /* p_memsz */
    mov qword ptr [rdi+48],4096      /* p_align */
.L204_layout_done:
    ret

.section .bss
.p2align 4
r204_feature: .skip 4
r204_text_end: .skip 4
r204_cache_offset: .skip 4
