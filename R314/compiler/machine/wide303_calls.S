/* R303: direct integer module lowering. The native IR32 directory reader
 * supplies checked signatures and ranges. Each function gets an independent
 * SSA graph, allocation and frame. No mature emitter is invoked.
 *
 * Working state from R294..302 was originally process-local, zero-on-entry.
 * Keep it page isolated so MADV_DONTNEED restores the invariant cheaply
 * between functions without committing every page in the sparse SSA arenas.
 */
.section .bss
.balign 4096
c303_workspace_end:
c303_active: .skip 4
c303_mode: .skip 4
c303_stack_only: .skip 4
c303_function: .skip 4
c303_fn: .skip 8
c303_size: .skip 4
c303_fix_count: .skip 4
c303_fix_table: .skip 8
c303_getc_offset: .skip 4
c303_putc_offset: .skip 4
c303_allowed_regs: .skip 4
/* For every read/write phase, next clobber of R8, R9 and R10. */
c303_next_clobber: .skip (2*C294_N+3)*12
c303_saved_mask: .skip 4
c303_saved_bytes: .skip 4
c303_normal: .skip C294_N*20
c303_pc_map: .skip C294_N*4
.section .rodata
c303_module_magic: .ascii "KSMD303!"
/* Register number in System V integer argument order. */
c303_arg_regs: .byte 7,6,2,1,8,9
c303_entry_stub:
    .byte 0xe8
    .long c303_entry_stub_end - . - 4
    mov edi,eax
    mov eax,60
    syscall
c303_entry_stub_end:
.section .text
c303_module:
    mov dword ptr [rip+c308_remaining],OFFSET FLAT:C308_MODULE_STEPS
    mov dword ptr [rip+c303_active],1
    mov eax,[rip+c294_mode]
    mov [rip+c303_mode],eax
    mov eax,[rip+c295_stack_only]
    mov [rip+c303_stack_only],eax
    jmp r246_compile_ir32  /* only use the bounds-checked directory decoder */

c303_directory_ready:
    cmp rsi,[rip+r247_input_end]     /* scalar profile has no string pool */
    jne c294_bad
    lea rdi,[rip+outbuf]
    cmp dword ptr [rip+c303_mode],1
    jne .Laudit_header
    /* One reloc per source op plus at most C304_GROWTH extra ops per
     * inlined caller. The private mapping commits referenced pages on demand. */
    xor edi,edi
    mov esi,[rip+r247_functions]
    shl esi,6
    add esi,[rip+r246_records]
    mov [rip+c304_fix_capacity],esi
    shl rsi,3
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js c294_bad
    mov [rip+c303_fix_table],rax
    lea rdi,[rip+outbuf]
    lea rsi,[rip+c294_elf]
    /* Two program headers end at file offset 176. Module code is
     * position-relative and can begin directly after them. */
    mov ecx,64+2*56
    rep movsb
    mov dword ptr [rip+outbuf+24],0x400000+64+2*56
    lea rsi,[rip+c303_entry_stub]
    mov ecx,c303_entry_stub_end-c303_entry_stub
    rep movsb
    /* Count raw sites once. Three or more uses share the identical
     * syscall fragment; plain scalar programs keep their old layout.
     * Each helper preserves the allocator's persistent GPR bank. */
    mov rsi,[rip+r247_record_start]
    mov ecx,[rip+r246_records]
    xor r8d,r8d
    xor r9d,r9d
.Lcount_byte_io:
    movzx eax,byte ptr [rsi]
    cmp eax,38
    sete dl
    movzx edx,dl
    add r8d,edx
    cmp eax,43
    sete dl
    movzx edx,dl
    add r9d,edx
    add rsi,20
    dec ecx
    jnz .Lcount_byte_io
    lea r10,[rip+outbuf]
    cmp r8d,3
    jb .Ltry_getc_helper
    mov rax,rdi
    sub rax,r10
    mov [rip+c303_putc_offset],eax
    lea rsi,[rip+c294_putc]
    mov ecx,c294_putc_end-c294_putc
    rep movsb
    mov al,0xc3
    stosb
.Ltry_getc_helper:
    cmp r9d,3
    jb .Lmodule_entry
    mov rax,rdi
    sub rax,r10
    mov [rip+c303_getc_offset],eax
    lea rsi,[rip+c294_getc]
    mov ecx,c294_getc_end-c294_getc
    rep movsb
    mov al,0xc3
    stosb
.Lmodule_entry:
    mov rax,rdi
    sub rax,r10
    sub eax,64+2*56+5
    mov [r10+64+2*56+1],eax
    jmp .Lmodule_start
.Laudit_header:
    mov rax,[rip+c303_module_magic]
    stosq
    mov eax,1
    stosd
    mov eax,[rip+c303_mode]
    stosd
    mov eax,[rip+r247_functions]
    stosd
    /* Each directory row holds argc, return tag, offset, length (u32). */
    shl rax,4
    add rdi,rax
.Lmodule_start:
    lea rdx,[rip+outbuf]
    sub rdi,rdx
    mov [rip+c303_size],edi
c303_next_function:
    mov eax,[rip+c303_function]
    cmp eax,[rip+r247_functions]
    jae c303_link
    shl rax,6
    add rax,[rip+r247_table]
    mov [rip+c303_fn],rax
    mov ecx,[rip+c303_size]
    mov [rax+32],ecx
    call c303_clear_workspace
    mov dword ptr [rip+c304_has_call],0
    mov r13,[rip+c303_fn]
    mov eax,[r13+12]
    cmp eax,4
    ja c294_bad
    mov [rip+c294_ret],eax
    cmp dword ptr [r13+4],C305_RAW_RECORDS
    ja c294_bad
    mov ecx,[r13+24]
    cmp ecx,C294_V
    ja c294_bad
    mov [rip+c294_v],ecx
    mov rsi,[r13+16]
    mov [rip+c294_tags],rsi
1:  lodsb
    dec al
    cmp al,3
    ja c294_bad
    loop 1b
    /* Prefix formal definitions dominate the source entry. A backedge to
     * the first source record skips this prefix, as it must. */
    lea rdi,[rip+c303_normal]
    mov [rip+c294_records],rdi
    mov dword ptr [rdi],C303_ENTRY
    mov qword ptr [rdi+4],0
    mov qword ptr [rdi+12],0
    add rdi,20
    xor ecx,ecx
.Lformal:
    cmp ecx,[r13+8]
    jae .Lstart_input
    mov dword ptr [rdi],C303_PARAM
    mov [rdi+4],ecx
    mov qword ptr [rdi+8],0
    mov [rdi+16],ecx
    add rdi,20
    inc ecx
    jmp .Lformal
.Lstart_input:
    mov eax,[r13]
    imul rax,rax,20
    add rax,[rip+r247_record_start]
    mov rsi,rax
    lea r8d,[ecx+1]     /* normalized record count */
    xor ebx,ebx
.Linput:
    cmp ebx,[r13+4]
    jae .Lmap_targets
    cmp r8d,C294_N
    jae c294_bad
    lea rdx,[rip+c303_pc_map]
    mov [rdx+rbx*4],r8d
    mov eax,[rsi]
    cmp eax,C303_PARAM  /* includes reserved header bytes; private ops forbidden */
    jae c294_bad
    cmp eax,5
    je .Lexpand_call
    mov ecx,5
    rep movsd
    inc r8d
    inc ebx
    jmp .Linput
.Lexpand_call:
    mov dword ptr [rip+c304_has_call],1
    mov eax,[rsi+8]
    cmp eax,[rip+r247_functions]
    jae c294_bad
    shl rax,6
    add rax,[rip+r247_table]
    mov ecx,[rsi+16]
    cmp ecx,[rax+8]
    jne c294_bad
    lea edx,[r8+rcx+1]
    cmp edx,C294_N
    ja c294_bad
    mov r8d,edx
    mov edx,[rsi+12]
    add rdx,rcx
    mov eax,[r13+24]
    cmp rdx,rax
    ja c294_bad
    mov eax,[rsi+8]
    shl rax,6
    add rax,[rip+r247_table]
    mov edx,[rsi+4]
    cmp edx,[r13+24]
    jae c294_bad
    mov r9,[r13+16]
    movzx edx,byte ptr [r9+rdx]
    cmp edx,[rax+12]
    jne c294_bad
    mov r10,[rax+16]
    /* Reverse staging snapshots all inputs before the destination is
     * written. Each ARG is an ordinary SSA use for liveness and PHIs. */
.Largs:
    test ecx,ecx
    jz .Lcall
    dec ecx
    mov eax,[rsi+12]
    add eax,ecx
    mov dl,[r9+rax]
    cmp dl,[r10+rcx]
    jne c294_bad
    mov dword ptr [rdi],C303_ARG
    mov dword ptr [rdi+4],0
    mov [rdi+8],eax
    mov dword ptr [rdi+12],0
    mov edx,[rsi+16]
    shl edx,8
    or edx,ecx
    mov [rdi+16],edx
    add rdi,20
    jmp .Largs
.Lcall:
    mov dword ptr [rdi],C303_CALL
    mov eax,[rsi+4]
    mov [rdi+4],eax
    mov qword ptr [rdi+8],0
    mov eax,[rsi+8]
    mov [rdi+16],eax
    add rdi,20
    add rsi,20
    inc ebx
    jmp .Linput
.Lmap_targets:
    mov [rip+c294_n],r8d
    mov [rip+c294_slots],r8d
    lea rsi,[rip+c303_normal]
    lea r10,[rip+c303_pc_map]
    mov ecx,r8d
1:  mov eax,[rsi]
    cmp eax,7
    je 2f
    cmp eax,8
    jne 3f
2:  mov eax,[rsi+16]
    sub eax,[r13]
    cmp eax,[r13+4]
    jae c294_bad
    mov eax,[r10+rax*4]
    mov [rsi+16],eax
3:  add rsi,20
    loop 1b
    mov byte ptr [rip+c294_leader],1
    xor ebx,ebx
    jmp c294_validate

/* These instructions can only be constructed by the checked module decoder. */
c303_validate_private:
    cmp dword ptr [rip+c303_active],0
    je c294_bad
    cmp r10d,C303_ENTRY
    je c294_vnext
    cmp r10d,C303_ARG
    jne .Lprivate_def
    mov eax,[r14+8]
    inc eax
    lea rdx,[rip+c294_ua]
    mov [rdx+rbx*4],eax
    jmp c294_vnext
.Lprivate_def:
    mov eax,[r14+4]
    call c294_tag
    lea ecx,[ebx+1]
    lea rdx,[rip+c294_stag]
    mov [rdx+rcx],al
    mov [r15+4],ecx
    mov eax,[r14+4]
    inc eax
    lea rdx,[rip+c294_dv]
    mov [rdx+rbx*4],eax
    jmp c294_vnext

/* Map each clobber to the allocator's read (2*PC+1) or write (2*PC+2)
 * phase. CALL destroys volatile state just before it defines its result.
 * ARG 4/5 overwrite R8/R9 after reading the source. Nonvolatile registers
 * remain eligible throughout. This is linear in records, and each interval
 * then requires three constant-time lookups independent of call count. */
c303_index_clobbers:
    mov eax,[rip+c294_n]
    lea ecx,[rax*2+1]
    mov r8d,-1
    mov r9d,-1
    mov r10d,-1
.Lclobber_phase:
    mov eax,ecx
    dec eax
    js .Lrecord_clobber
    shr eax,1
    cmp eax,[rip+c294_n]
    jae .Lrecord_clobber
    imul eax,eax,20
    lea rdi,[rip+c294_ssa]
    add rdi,rax
    test ecx,1
    jz .Largument_write
    cmp dword ptr [rdi],C303_CALL
    jne .Lrecord_clobber
    mov r8d,ecx
    mov r9d,ecx
    mov r10d,ecx
    jmp .Lrecord_clobber
.Largument_write:
    cmp dword ptr [rdi],C303_ARG
    jne .Lrecord_clobber
    movzx eax,byte ptr [rdi+16]
    cmp eax,4
    cmove r8d,ecx
    cmp eax,5
    cmove r9d,ecx
.Lrecord_clobber:
    imul eax,ecx,12
    lea rdi,[rip+c303_next_clobber]
    mov [rdi+rax],r8d
    mov [rdi+rax+4],r9d
    mov [rdi+rax+8],r10d
    dec ecx
    jns .Lclobber_phase
    ret
/* ESI = dense interval ID. Incoming R8/R9 arguments are implicitly live
 * until read by their formal definition, even if a prior virtual dies early. */
c303_register_mask:
    lea rdx,[rip+c295_start]
    mov ecx,[rdx+rsi*4]
    lea rdx,[rip+c295_end]
    mov edi,[rdx+rsi*4]
    imul eax,ecx,12
    lea rdx,[rip+c303_next_clobber]
    add rdx,rax
    mov eax,255
    cmp edi,[rdx]
    jb 1f
    and eax,~4
1:  cmp edi,[rdx+4]
    jb 2f
    and eax,~8
2:  cmp edi,[rdx+8]
    jb 3f
    and eax,~16
3:  mov rdx,[rip+c303_fn]
    cmp dword ptr [rdx+8],5
    jb 5f
    cmp ecx,12          /* formal 4 is PC 5, written at phase 12 */
    jae 4f
    and eax,~4
4:  cmp dword ptr [rdx+8],6
    jb 5f
    cmp ecx,14
    jae 5f
    and eax,~8
5:  mov [rip+c303_allowed_regs],eax
    ret
/* Preserve physically assigned nonvolatile registers plus the R12 base. */
c303_plan_frame:
    mov esi,1<<12
    lea rdi,[rip+c295_phys]
    lea r10,[rip+c295_regs]
    mov ecx,[rip+c294_slots]
1:  movzx edx,byte ptr [rdi+rcx]
    test edx,edx
    jz 2f
    movzx edx,byte ptr [r10+rdx]
    bts esi,edx
2:  loop 1b
    and esi,0xf028       /* RBX, RBP, R12..R15 */
    /* Frame-free leaf: no spill, PHI edge, byte I/O, stack parameter or
     * nested call can address the local frame. Nonvolatile saves still apply. */
    cmp dword ptr [rip+c294_homes],0
    jne .Lframe_needed
    cmp dword ptr [rip+c294_b],1
    jne .Lframe_needed
    mov rdx,[rip+c303_fn]
    cmp dword ptr [rdx+8],6
    ja .Lframe_needed
    lea rdi,[rip+c294_ssa]
    mov ecx,[rip+c294_n]
.Lleaf_record:
    mov eax,[rdi]
    cmp eax,C303_CALL
    je .Lframe_needed
    cmp eax,43
    je .Lframe_needed
    cmp eax,38
    je .Lframe_needed
    add rdi,20
    loop .Lleaf_record
    and esi,~(1<<12)
    mov dword ptr [rip+c295_frame],0
.Lframe_needed:
    mov [rip+c303_saved_mask],esi
    xor ecx,ecx
    xor edi,edi
3:  bt esi,ecx
    jnc 4f
    add edi,8
4:  inc ecx
    cmp ecx,16
    jb 3b
    mov [rip+c303_saved_bytes],edi
    cmp dword ptr [rip+c295_frame],0
    je 5f
    test edi,8
    jnz 5f
    add dword ptr [rip+c295_frame],8
5:  ret
c303_prologue:
    call c308_prefix
    test eax,eax
    jnz c303_finish_code
    mov esi,[rip+c303_saved_mask]
    xor ecx,ecx
1:  bt esi,ecx
    jnc 2f
    mov eax,ecx
    call c303_push_reg
2:  inc ecx
    cmp ecx,16
    jb 1b
    cmp dword ptr [rip+c295_frame],0
    je c303_body
    C294_BYTE 0x48
    C294_BYTE 0x81
    C294_BYTE 0xec
    mov eax,[rip+c295_frame]
    C294_DWORD eax
    C294_BYTE 0x49
    C294_BYTE 0x89
    C294_BYTE 0xe4
    jmp c303_body
c303_epilogue:
    call c303_restore_frame
    C294_BYTE 0xc3
    jmp c294_emit_next_block
c303_restore_frame:
    cmp dword ptr [rip+c295_frame],0
    je .Lpop_saved
    C294_BYTE 0x48
    C294_BYTE 0x81
    C294_BYTE 0xc4
    mov eax,[rip+c295_frame]
    C294_DWORD eax
.Lpop_saved:
    mov esi,[rip+c303_saved_mask]
    mov ecx,15
1:  bt esi,ecx
    jnc 2f
    mov eax,ecx
    call c303_pop_reg
2:  dec ecx
    jns 1b
    ret
c303_push_reg:
    mov edx,0x50
    jmp c303_stack_reg
c303_pop_reg:
    mov edx,0x58
c303_stack_reg:
    cmp eax,8
    jb 1f
    C294_BYTE 0x41
1:  and eax,7
    or eax,edx
    C294_BYTE al
    ret
c303_emit_private:
    cmp r10d,C303_ENTRY
    je c294_emit_skip_copy
    cmp r10d,C303_ARG
    je .Lemit_arg
    cmp r10d,C303_CALL
    je .Lemit_call
    /* Materialize the incoming register/stack operand directly into its
     * allocated home. A word32 move normalizes unspecified ABI upper bits. */
    mov eax,[r14+4]
    lea rdx,[rip+c294_stag]
    movzx ecx,byte ptr [rdx+rax]
    xor r9d,r9d
    cmp ecx,2
    je 1f
    cmp ecx,3
    jne 2f
1:  mov r9d,8           /* REX.W */
2:  lea rdx,[rip+c295_phys]
    movzx ecx,byte ptr [rdx+rax]
    lea rdx,[rip+c295_regs]
    movzx r8d,byte ptr [rdx+rcx] /* physical destination; zero means spill via RAX */
    mov eax,[r14+16]
    cmp eax,6
    jae .Lstack_param
    lea rdx,[rip+c303_arg_regs]
    movzx ecx,byte ptr [rdx+rax]
    cmp ecx,r8d
    jne 3f
    test r9d,r9d
    jnz c294_emit_skip_copy
3:  mov eax,ecx
    shr eax,3
    shl eax,2
    mov edx,r8d
    shr edx,3
    or eax,edx
    or eax,r9d
    jz 4f
    or eax,0x40
    C294_BYTE al
4:  C294_BYTE 0x89
    and ecx,7
    shl ecx,3
    mov eax,r8d
    and eax,7
    or eax,ecx
    or eax,0xc0
    C294_BYTE al
    jmp .Lparam_ready
.Lstack_param:
    mov edx,r8d
    shr edx,3
    shl edx,2
    or edx,r9d
    or edx,0x41
    C294_BYTE dl
    C294_BYTE 0x8b
    mov edx,r8d
    and edx,7
    shl edx,3
    or edx,0x84
    C294_BYTE dl
    C294_BYTE 0x24
    lea eax,[rax*8-40]
    add eax,[rip+c295_frame]
    add eax,[rip+c303_saved_bytes]
    C294_DWORD eax
.Lparam_ready:
    test r8d,r8d
    jnz c294_emit_skip_copy
    jmp c294_emit_store
.Lemit_arg:
    mov eax,[r14+16]
    mov ecx,eax
    shr ecx,8
    and eax,255
    inc eax
    cmp eax,ecx
    jne 1f
    cmp ecx,6
    jbe 1f
    test ecx,1
    jz 1f
    C294_BYTE 0x48
    C294_BYTE 0x83
    C294_BYTE 0xec
    C294_BYTE 8
1:  movzx eax,byte ptr [r14+16]
    cmp eax,6
    jae .Lpush_argument
    lea rdx,[rip+c303_arg_regs]
    movzx eax,byte ptr [rdx+rax]
    mov [rip+c296_target],eax
    mov eax,[r14+8]
    call c294_root
    call c296_load_target
    jmp c294_emit_skip_copy
.Lpush_argument:
    mov eax,[r14+8]
    call c294_load_rax
    C294_BYTE 0x50
    jmp c294_emit_skip_copy
.Lemit_call:
    mov r11d,[r14+16]
    mov rax,r11
    shl rax,6
    add rax,[rip+r247_table]
    mov r9d,[rax+8]
    /* Tail transfer needs a same-block return of exactly this definition.
     * The incoming area must be large enough to hold any stack arguments.
     * Argument snapshots below the frame cannot overlap the incoming area. */
    xor r8d,r8d
    cmp r9d,6
    jbe .Ltail_arity_ok
    mov rax,[rip+c303_fn]
    cmp r9d,[rax+8]
    ja .Lnormal_call
.Ltail_arity_ok:
    mov eax,[rip+c294_block]
    imul eax,eax,20
    lea rdx,[rip+c294_blocks]
    mov ecx,[rip+c294_index]
    inc ecx
    cmp ecx,[rdx+rax+4]
    jae .Lnormal_call
    cmp dword ptr [r14+20],6
    jne .Lnormal_call
    mov eax,[r14+4]
    cmp eax,[r14+28]
    jne .Lnormal_call
    cmp r9d,6
    jbe .Ltail_ready
    mov ecx,r9d
    sub ecx,6
    xor esi,esi
.Lreplace_stack_arg:
    C294_BYTE 0x48       /* mov rax,[rsp+disp8] */
    C294_BYTE 0x8b
    C294_BYTE 0x44
    C294_BYTE 0x24
    lea eax,[rsi*8]
    C294_BYTE al
    C294_BYTE 0x49       /* mov [r12+incoming_offset],rax */
    C294_BYTE 0x89
    C294_BYTE 0x84
    C294_BYTE 0x24
    lea eax,[rsi*8+8]
    add eax,[rip+c295_frame]
    add eax,[rip+c303_saved_bytes]
    C294_DWORD eax
    inc esi
    cmp esi,ecx
    jb .Lreplace_stack_arg
    call c303_drop_stack_args
.Ltail_ready:
    cmp r11d,[rip+c303_function]
    jne .Lsibling_transfer
    /* Local tail recursion can keep the frame and saves. Re-enter at
     * the first formal definition with freshly staged arguments. */
    C294_BYTE 0xe9
    lea rdx,[rip+c294_output]
    sub rdx,r15
    mov eax,[rip+c294_offsets]
    lea eax,[rax+rdx-4]
    C294_DWORD eax
    jmp c294_emit_next_block
.Lsibling_transfer:
    call c303_restore_frame
    mov r8d,1
    C294_BYTE 0xe9
    jmp .Lcall_relocation
.Lnormal_call:
    C294_BYTE 0xe8
.Lcall_relocation:
    mov eax,r11d
    shl rax,6
    add rax,[rip+r247_table]
    or dword ptr [rax+40],2      /* a residual emitted call requires a body */
    mov edx,r11d
    call c304_fixup
    xor eax,eax
    C294_DWORD eax
    test r8d,r8d
    jnz c294_emit_next_block
    cmp r9d,6
    jbe c294_emit_store
    call c303_drop_stack_args
    jmp c294_emit_store
c303_drop_stack_args:
    lea eax,[r9-5]
    and eax,-2
    shl eax,3
    C294_BYTE 0x48
    C294_BYTE 0x83
    C294_BYTE 0xc4
    C294_BYTE al
    ret

c303_shared_getc:
    mov edx,-1
    jmp c303_call_io
c303_shared_putc:
    mov edx,-2
c303_call_io:
    C294_BYTE 0xe8
    call c304_fixup
    xor eax,eax
    C294_DWORD eax
    jmp c294_emit_store

c303_finish_code:
    mov rax,r15
    lea rdx,[rip+c294_output]
    sub rax,rdx
    mov rsi,[rip+c303_fn]
    mov [rsi+36],eax
    mov rdi,r15
c303_finish_unit:
    lea rsi,[rip+c294_output]
    sub rdi,rsi
    cmp rdi,C294_OUT
    ja c294_bad
    mov ecx,edi
    mov eax,[rip+c303_size]
    lea rdx,[rax+rdi]
    cmp rdx,C294_OUT
    ja c304_retry_size
    mov [rip+c303_size],edx
    lea rdi,[rip+outbuf]
    cmp dword ptr [rip+c303_mode],1
    je 1f
    mov edx,[rip+c303_function]
    shl edx,4
    lea rdx,[rdi+rdx+20]
    mov r13,[rip+c303_fn]
    mov r8d,[r13+8]
    mov [rdx],r8d
    mov r8d,[r13+12]
    mov [rdx+4],r8d
    mov [rdx+8],eax
    mov [rdx+12],ecx
1:  add rdi,rax
    rep movsb
    inc dword ptr [rip+c303_function]
    jmp c303_next_function
c303_link:
    lea rdi,[rip+outbuf]
    cmp dword ptr [rip+c303_mode],1
    jne .Lpublish_module
    cmp dword ptr [rip+c304_changed_module],0
    je .L304_layout_ready
    call c304_compact
.L304_layout_ready:
.ifdef C303_TEST_FUNCTION_MAP
    /* Final offsets, including zero-length inlined-away functions. The
     * instrumentation writes no bytes into the generated executable. */
    mov rbx,[rip+r247_table]
    mov r13d,[rip+r247_functions]
.L304_map_row:
    lea rsi,[rbx+32]
    mov eax,1
    mov edi,1
    mov edx,8
    syscall
    add rbx,64
    dec r13d
    jnz .L304_map_row
.endif
    lea rdi,[rip+outbuf]
    mov eax,[rip+c303_size]
    mov [rdi+96],rax
    mov [rdi+104],rax
    mov ecx,[rip+c303_fix_count]
    mov rsi,[rip+c303_fix_table]
1:  test ecx,ecx
    jz .Lpublish_module
    mov edx,[rsi]
    mov eax,[rsi+4]
    cmp eax,-2
    je .L304_putc_target
    cmp eax,-1
    je .L304_getc_target
    shl rax,6
    add rax,[rip+r247_table]
    mov eax,[rax+32]
    jmp .L304_patch_target
.L304_putc_target:
    mov eax,[rip+c303_putc_offset]
    jmp .L304_patch_target
.L304_getc_target:
    mov eax,[rip+c303_getc_offset]
.L304_patch_target:
    sub eax,edx
    sub eax,4
    mov [rdi+rdx],eax
    add rsi,8
    dec ecx
    jmp 1b
.Lpublish_module:
    mov rsi,rdi
    lea rdi,[rip+c294_output]
    mov ecx,[rip+c303_size]
    rep movsb
    mov dword ptr [rip+c303_active],0
    jmp c294_publish

c303_clear_workspace:
    /* This range contains only private per-function zero-initialized BSS. */
    lea rdi,[rip+c303_workspace_begin]
    lea rsi,[rip+c303_workspace_end]
    sub rsi,rdi
    mov edx,4           /* MADV_DONTNEED */
    mov eax,28
    syscall
    test eax,eax
    jnz c294_bad
    mov eax,[rip+c303_mode]
    mov [rip+c294_mode],eax
    mov eax,[rip+c303_stack_only]
    mov [rip+c295_stack_only],eax
    ret

.include "compiler/machine/wide304_inline.S"

.include "compiler/machine/wide306_return.S"

.include "compiler/machine/wide307_recursion.S"

.include "compiler/machine/wide308_lookup.S"
