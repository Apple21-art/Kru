/* Kru R206: source-local lexical DWARF and native .debug_frame unwinding.
 * Development compiler is pure x86-64 assembly; generated program and
 * optimized/non-debug code are not burdened with debug tables or helpers.
 * No source-local value is advertised as resident in a register: debug
 * functions use a unique frame slot for every materialized virtual value.
 * Source locals are snapshotted before source text is converted to packets.
 */
.section .text
/* On successful ws_local in a source let/var declaration:
 * RBX=name bytes, ECX=length, EDX=virtual ID, EDI=type.
 * Keep the original name in a compact NUL-terminated arena instead of
 * allocating 128 bytes per declaration. Bounded to avoid compiler OOM. */
dbg206_capture_var:
    cmp dword ptr [rip+dbg202_enabled],0
    je .L206_capture_exit
    push rax
    push rcx
    push rdx
    push rdi
    push rsi
    push r8
    push r9
    push r10
    push r11
    mov r9d,[rip+dbg206_nvars]
    cmp r9d,8192
    jae fail_bad
    mov eax,[rip+dbg206_names_used]
    lea r10d,[rax+rcx+1]
    cmp r10d,262144
    ja fail_bad
    lea r8,[rip+dbg206_vars]
    shl r9d,5
    add r8,r9
    mov [r8],eax                   /* name offset */
    mov edi,[rip+ws185_current]
    mov [r8+4],edi                 /* source function */
    mov [r8+8],edx                 /* stable virtual register */
    mov edi,[rip+ws_lasttype]
    mov [r8+12],edi                /* type */
    mov edi,[rip+ws_nrec]
    mov [r8+16],edi                /* begin after initializer */
    mov dword ptr [r8+20],-1      /* closed at lexical block exit */
    mov dword ptr [r8+24],0       /* filled after frame allocation */
    mov dword ptr [r8+28],0       /* materialization bit */
    lea rdi,[rip+dbg206_names]
    add rdi,rax
    mov rsi,rbx
    rep movsb
    mov byte ptr [rdi],0
    mov [rip+dbg206_names_used],r10d
    mov eax,[rip+ws_nlocal]
    test eax,eax
    jz fail_bad
    dec eax
    lea rdi,[rip+dbg206_active]
    mov r9d,[rip+dbg206_nvars]
    inc r9d
    mov [rdi+rax*4],r9d           /* local index -> debugger record + 1 */
    inc dword ptr [rip+dbg206_nvars]
    pop r11
    pop r10
    pop r9
    pop r8
    pop rsi
    pop rdi
    pop rdx
    pop rcx
    pop rax
.L206_capture_exit:
    ret

/* ws_block: close only source vars from the ending lexical scope.
 * Parameters predate the first block and already have formal DIEs. */
dbg206_close_scope:
    cmp dword ptr [rip+dbg202_enabled],0
    je .L206_close_exit
    push rax
    push rcx
    push rdx
    push rsi
    mov ecx,[rip+ws_block_depth]
    dec ecx
    lea rsi,[rip+ws_scope_start]
    mov ecx,[rsi+rcx*4]
.L206_close_next:
    cmp ecx,[rip+ws_nlocal]
    jae .L206_close_done
    lea rsi,[rip+dbg206_active]
    mov eax,[rsi+rcx*4]
    mov dword ptr [rsi+rcx*4],0
    test eax,eax
    jz .L206_close_advance
    dec eax
    shl eax,5
    lea rsi,[rip+dbg206_vars]
    mov edx,[rip+ws_nrec]
    mov [rsi+rax+20],edx
.L206_close_advance:
    inc ecx
    jmp .L206_close_next
.L206_close_done:
    pop rsi
    pop rdx
    pop rcx
    pop rax
.L206_close_exit:
    ret

/* Once per generated function: capture the true frame allocation and the
 * final stable [rbp-displacement] of each local with an emitted home.
 * For eliminated declarations, do not lie to debuggers about locations. */
dbg206_capture_frame:
    cmp dword ptr [rip+dbg202_enabled],0
    je .L206_frame_exit
    mov eax,[rip+r195_frame_slots]
    lea rsi,[rip+dbg206_fslots]
    mov [rsi+rbx*4],eax
    mov eax,[rip+r195_count]
    lea rsi,[rip+dbg206_saved]
    mov [rsi+rbx*4],eax
    push r8
    push r9
    push r10
    xor r8d,r8d
.L206_frame_next:
    cmp r8d,[rip+dbg206_nvars]
    jae .L206_frame_done
    mov eax,r8d
    shl eax,5
    lea r9,[rip+dbg206_vars]
    add r9,rax
    cmp [r9+4],ebx
    jne .L206_frame_advance
    mov edx,[r9+8]
    lea rsi,[rip+slot_stamp]
    movzx eax,word ptr [rsi+rdx*2]
    cmp eax,[rip+map_version]
    jne .L206_frame_advance
    lea rsi,[rip+r196_value_reg]
    cmp byte ptr [rsi+rdx],0
    jne .L206_frame_advance
    lea rsi,[rip+slot_value]
    movzx eax,word ptr [rsi+rdx*2]
    lea rsi,[rip+r195_frame_map]
    mov eax,[rsi+rax*4]
    inc eax
    shl eax,3
    neg eax
    mov [r9+24],eax
    mov dword ptr [r9+28],1
.L206_frame_advance:
    inc r8d
    jmp .L206_frame_next
.L206_frame_done:
    pop r10
    pop r9
    pop r8
.L206_frame_exit:
    ret

/* R12: source function index; emit a separate lexical block per source
 * variable. Each block carries an exact start/end PC interval, avoiding
 * a false claim that a local is visible before declaration or after scope.
 * Multiple blocks with the same extent are valid and compact. */
dbg206_emit_function_locals:
    push rbx
    push r8
    push r9
    push r10
    push r11
    push r13
    push r14
    xor r14d,r14d
.L206_info_next:
    cmp r14d,[rip+dbg206_nvars]
    jae .L206_info_done
    mov eax,r14d
    shl eax,5
    lea r10,[rip+dbg206_vars]
    add r10,rax
    cmp [r10+4],r12d
    jne .L206_info_advance
    cmp dword ptr [r10+28],1
    jne .L206_info_advance
    mov ecx,[r10+16]
    mov edx,[r10+20]
    cmp edx,ecx
    jbe .L206_info_advance
    lea rsi,[rip+first_rec]
    mov eax,[rsi+r12*4]
    add ecx,eax
    add edx,eax
    lea rsi,[rip+end_rec]
    cmp ecx,[rsi+r12*4]
    jae .L206_info_advance
    lea rsi,[rip+rec_codeoff]
    mov r8d,[rsi+rcx*4]
    /* A scope reaching the function end must stop at the NEXT function's
     * entry, not at its first source record after that function's prologue. */
    lea rsi,[rip+end_rec]
    cmp edx,[rsi+r12*4]
    jae .L206_info_fn_end
    lea rsi,[rip+rec_codeoff]
    mov r9d,[rsi+rdx*4]
    jmp .L206_info_have_end
.L206_info_fn_end:
    mov eax,r12d
    inc eax
    cmp eax,[rip+nf]
    jae .L206_info_last_end
    lea rsi,[rip+fn_codeoff]
    mov r9d,[rsi+rax*4]
    jmp .L206_info_have_end
.L206_info_last_end:
    mov r9d,[rip+string_codeoff]
.L206_info_have_end:
    cmp r9d,r8d
    jbe .L206_info_advance
    mov [rip+dbg206_tmp_low],r8d
    mov [rip+dbg206_tmp_high],r9d
    call dbg202_room
    BYTE 5                           /* lexical block DIE */
    mov eax,[rip+dbg206_tmp_low]
    mov [r15],rax
    add r15,8
    mov eax,[rip+dbg206_tmp_high]
    mov [r15],rax
    add r15,8
    BYTE 6                           /* variable DIE */
    mov eax,r14d
    shl eax,5
    lea r10,[rip+dbg206_vars]
    add r10,rax
    lea rsi,[rip+dbg206_names]
    mov eax,[r10]
    add rsi,rax
    call dbg202_putz
    mov eax,r14d
    shl eax,5
    lea r10,[rip+dbg206_vars]
    add r10,rax
    mov edi,[r10+12]
    call dbg203_type_ref
    mov rax,r15
    BYTE 0                           /* length of location block */
    push rax
    BYTE 0x76                        /* DW_OP_breg6 (rbp) */
    mov eax,r14d
    shl eax,5
    lea r10,[rip+dbg206_vars]
    movsxd rax,dword ptr [r10+rax+24]
    call dbg202_sleb
    pop rdx
    mov rax,r15
    sub rax,rdx
    dec eax
    mov [rdx],al
    BYTE 0                           /* end lexical block children */
.L206_info_advance:
    inc r14d
    jmp .L206_info_next
.L206_info_done:
    pop r14
    pop r13
    pop r11
    pop r10
    pop r9
    pop r8
    pop rbx
    ret

/* Record the PC just AFTER a generated LEAVE instruction.  DWARF CFI
 * must restore the caller CFA before a debugger stops on RET; a function
 * may have many returns and each is represented independently. */
dbg206_capture_leave:
    cmp dword ptr [rip+dbg202_enabled],0
    je .L206_leave_done
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    lea rdx,[rip+dbg206_leave_pc]
    mov [rdx+r8*4],eax
.L206_leave_done:
    ret

/* DWARF2 .debug_frame CIE and one frame description per function.  This
 * section is deliberately non-ALLOC: no executable size or runtime memory.
 * The body CFA is rbp+16; saved rbp is CFA-16, return IP is CFA-8.
 * Instruction-relative prologue rows include the push and frame-pointer
 * setup. Saved callee GPRs are modeled at the exact MOV instruction ends.
 */
dbg206_frame:
    call dbg202_align8
    call dbg202_room
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+dbg206_frameoff],eax
    mov r13,r15                    /* CIE start */
    mov dword ptr [r15],0
    add r15,4
    mov dword ptr [r15],-1         /* DWARF .debug_frame CIE id */
    add r15,4
    BYTE 1                         /* version */
    BYTE 0                         /* augmentation */
    BYTE 1                         /* code alignment: 1 byte */
    BYTE 0x78                      /* data alignment: -8 */
    BYTE 16                        /* return-address register: rip */
    BYTE 0x0c; BYTE 7; BYTE 8      /* DW_CFA_def_cfa rsp,8 */
    BYTE 0x90; BYTE 1              /* DW_CFA_offset rip, CFA-8 */
    BYTE 0; BYTE 0                /* pad with DW_CFA_nop */
    mov rax,r15
    sub rax,r13
    sub eax,4
    mov [r13],eax
    xor r12d,r12d
.L206_fde_next:
    cmp r12d,[rip+nf]
    jae .L206_fde_done
    call dbg202_room
    mov r13,r15
    mov dword ptr [r15],0
    add r15,4
    mov dword ptr [r15],0        /* CIE pointer = section offset zero */
    add r15,4
    lea rsi,[rip+fn_codeoff]
    mov eax,[rsi+r12*4]
    mov [r15],rax
    add r15,8
    mov r8d,eax
    mov eax,r12d
    inc eax
    cmp eax,[rip+nf]
    jae .L206_fde_last_end
    mov r9d,[rsi+rax*4]
    jmp .L206_fde_have_end
.L206_fde_last_end:
    mov r9d,[rip+string_codeoff]
.L206_fde_have_end:
    sub r9d,r8d
    mov [r15],r9
    add r15,8
    BYTE 0x41                     /* after push rbp */
    BYTE 0x0e; BYTE 16            /* CFA = rsp+16 */
    BYTE 0x86; BYTE 2             /* saved rbp = CFA-16 */
    BYTE 0x43                     /* after mov rbp,rsp */
    BYTE 0x0d; BYTE 6             /* CFA base = rbp */
    mov r10d,r8d
    add r10d,4                    /* FDE current PC: after mov rbp,rsp */
    /* A saved register is written AFTER sub rsp + its own store. */
    lea rsi,[rip+dbg206_saved]
    mov ebx,[rsi+r12*4]
    test ebx,ebx
    jz .L206_fde_finalize
    lea rsi,[rip+dbg206_fslots]
    mov ecx,[rsi+r12*4]
    mov eax,ecx
    add eax,ebx
    inc eax                      /* reserved feature word */
    and eax,-2
    shl eax,3
    cmp eax,127
    ja .L206_fde_big_sub
    BYTE 0x4b                   /* 4-byte sub + 7-byte mov */
    jmp .L206_fde_rbx
.L206_fde_big_sub:
    BYTE 0x4e                   /* 7-byte sub + 7-byte mov */
.L206_fde_rbx:
    BYTE 0x83                   /* DW_CFA_offset rbx, factor */
    lea eax,[rcx+3]
    call dbg202_uleb
    cmp ebx,1
    jbe .L206_fde_finalize
    BYTE 0x47                   /* 7-byte save r14 */
    BYTE 0x8e                   /* DW_CFA_offset r14 */
    lea eax,[rcx+4]
    call dbg202_uleb
    cmp ebx,2
    jbe .L206_fde_scan_returns
    BYTE 0x47
    BYTE 0x8f                   /* DW_CFA_offset r15 */
    lea eax,[rcx+5]
    call dbg202_uleb
    jmp .L206_fde_scan_returns
.L206_fde_finalize:
    /* Nothing was saved: CFA is already defined relative to RBP. */
.L206_fde_scan_returns:
    /* Every emitted LEAVE/RET restores rsp and rbp.  Advance to just
     * after LEAVE, switch CFA to rsp+8, and at the next instruction
     * restore the pre-epilogue frame rule for other CFG predecessors. */
    lea rsi,[rip+first_rec]
    mov r14d,[rsi+r12*4]
.L206_return_next:
    lea rsi,[rip+end_rec]
    cmp r14d,[rsi+r12*4]
    jae .L206_fde_pad
    lea rsi,[rip+dbg206_leave_pc]
    mov eax,[rsi+r14*4]
    test eax,eax
    jz .L206_return_advance
    mov edx,eax
    sub edx,r10d
    js fail_bad
    BYTE 0x04                     /* DW_CFA_advance_loc4 */
    mov [r15],edx
    add r15,4
    mov r10d,eax
    BYTE 0x0a                     /* DW_CFA_remember_state */
    BYTE 0x0c; BYTE 7; BYTE 8     /* DW_CFA_def_cfa rsp,8 */
    BYTE 0xc6                     /* DW_CFA_restore rbp */
    BYTE 0x41                     /* RET is one byte, advance to after it */
    inc r10d
    BYTE 0x0b                     /* DW_CFA_restore_state */
.L206_return_advance:
    inc r14d
    jmp .L206_return_next
    /* Entry padding to 4 bytes consists of DW_CFA_nop instructions. */
.L206_fde_pad:
    mov rax,r15
    sub rax,r13
    test eax,3
    jz .L206_fde_patch
    BYTE 0
    jmp .L206_fde_pad
.L206_fde_patch:
    sub eax,4
    mov [r13],eax
    inc r12d
    jmp .L206_fde_next
.L206_fde_done:
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    sub eax,[rip+dbg206_frameoff]
    mov [rip+dbg206_framesz],eax
    ret

.section .bss
.p2align 4
dbg206_nvars:     .skip 4
dbg206_names_used:.skip 4
dbg206_vars:      .skip 262144  /* 8192 x 32 bytes */
dbg206_active:    .skip KRU_MAX_LOCALS*4   /* source-local symbol slots */
dbg206_names:     .skip 262144  /* compact source spelling pool */
dbg206_fslots:    .skip KRU_MAX_FUNCTIONS*4
dbg206_saved:     .skip KRU_MAX_FUNCTIONS*4
dbg206_tmp_low:   .skip 4
dbg206_tmp_high:  .skip 4
dbg206_frameoff:  .skip 4
dbg206_framesz:   .skip 4
dbg206_leave_pc:  .skip 262144  /* global record -> PC just after LEAVE */
