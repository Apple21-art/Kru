/* R248 continuation of the R246 IR32 native emitter.
 * R247 adds full u32 function-directory decoding, typed i32/i64 calls,
 * acyclic per-function slot banks, and tail-return jumps.
 * The source-to-IR32 direct bridge resides in wide179.S/wide242_ir32.S.
 * This is still a bounded, integer-only wide backend, not full SysV ABI.
 */
/* Conditional outlined bit-count helpers: repeated snippets share one copy
 * and a rel32 call; sparse uses remain inline to avoid call overhead. */
.macro R252_SHARED_BITCOUNT index, begin, finish, fastbegin, fastfinish, featurebit
    test dword ptr [rip+r252_shared_flags],(1 << \index)
    jz .L252_shared_end\@
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    lea rdx,[rip+r252_bitcount_offsets]
    mov dword ptr [rdx+\index*4],eax
    /* R255: one runtime-selected helper per used operation.  The fast
     * opcode is gated by CPUID bits cached in the private runtime arena.
     * The portable fragment is still present and contains no optional ISA. */
    cmp dword ptr [rip+r255_feature],0
    je .L255_portable\@
    BYTE 0x41; BYTE 0xf6; BYTE 0x45; BYTE 0xf8   /* test byte [r13-8],imm8 */
    BYTE \featurebit
    BYTE 0x74; BYTE (\fastfinish-\fastbegin+1) /* jz portable */
    lea rsi,[rip+\fastbegin]
    mov ecx,\fastfinish-\fastbegin
    call r251_copy_bytes
    BYTE 0xc3
.L255_portable\@:
    lea rsi,[rip+\begin]
    mov ecx,\finish-\begin
    call r251_copy_bytes
    BYTE 0xc3                    /* ret to inline call site */
.L252_shared_end\@:
.endm
.section .text
r246_compile_ir32:
.ifdef KRU_R314_ARRAYS
    mov qword ptr [rip+r314_bounds_trap],0
.endif
    /* Wide scalar lowering cannot truthfully provide debug/SSA/export modes.
     * Reject incompatible combinations rather than silently ignoring them. */
    cmp dword ptr [rip+dbg202_enabled],0
    jne r246_bad
    cmp dword ptr [rip+r222_mode],0
    jne r246_bad
    /* Exact magic was recognized before dispatch, but recheck for safety. */
    /* R247: validate wide F-function directories, trailers and index math. */
    cmp r8d,70
    jb r246_bad
    mov rax,0x32343252494d524b
    cmp qword ptr [r12],rax
    jne r246_bad
    mov eax,[r12+8]
    test eax,eax
    jz r246_bad
    cmp eax,KRU_MAX_FUNCTIONS
    ja r246_bad
    mov [rip+r247_functions],eax
    mov dword ptr [rip+r248_recursive_calls],0
    mov dword ptr [rip+r251_has_buffer],0
    mov dword ptr [rip+r252_has_checked_int],0
    mov dword ptr [rip+r252_shared_flags],0
    mov dword ptr [rip+r255_feature],0
    mov dword ptr [rip+r255_probe_mask],0
    mov dword ptr [rip+r256_bulk_vectors],0
    mov dword ptr [rip+r256_fill_count],0
    mov dword ptr [rip+r256_copy_count],0
    mov dword ptr [rip+r257_get_count],0
    mov dword ptr [rip+r257_set_count],0
    mov dword ptr [rip+r257_buf_shared],0
    mov dword ptr [rip+r257_may_repeat],0
    mov dword ptr [rip+r256_bulk_shared],0
    /* R264: relocation storage is strictly demand-driven.  A packet with
     * no BR/BRZ needs no per-record code-offset map; a packet without
     * BR/BRZ/CALL/PUTS needs neither map nor fixup scan. */
    mov dword ptr [rip+r264_need_offsets],0
    mov dword ptr [rip+r264_need_fixups],0
    mov dword ptr [rip+r270_has_pair],0
    /* Source/compiler may compile multiple packets per process in future;
     * never trust .bss initial state as a per-compilation reset. */
    lea rdi,[rip+r252_bitcount_counts]
    xor eax,eax
    mov ecx,6
    rep stosd
    mov eax,[r12+12]
    test eax,eax
    jz r246_bad
    mov [rip+r246_records],eax
    /* F*16 directory, N*20 records and typed-header must fit input. */
    mov eax,[rip+r247_functions]
    shl rax,4
    mov rdx,rax
    mov eax,[rip+r246_records]
    imul rax,rax,20
    lea rcx,[rdx+rax+16+16+22]
    cmp rcx,r8
    ja r246_bad
    lea r14,[r12+rdx+16]   /* first 20-byte record */
    lea r13,[r14+rax]      /* typed header */
    mov [rip+r247_record_start],r14
    mov rax,0x32345059544d524b
    cmp qword ptr [r13],rax
    jne r246_bad
    mov eax,[rip+r247_functions]
    cmp dword ptr [r13+8],eax
    jne r246_bad
    mov eax,[rip+r246_records]
    cmp dword ptr [r13+12],eax
    jne r246_bad
    mov rax,r8
    lea rax,[r12+rax]
    mov [rip+r247_input_end],rax
    /* Table: 64 B/function, first/count/argc/ret, tag pointer,
     * value-count, global slot base, emitted function offset. */
    xor edi,edi
    mov esi,[rip+r247_functions]
    shl rsi,6
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js r246_bad
    mov [rip+r247_table],rax
    mov rbx,rax
    lea rsi,[r12+16]
    xor r11d,r11d
    xor r9d,r9d
.L247_directory:
    cmp r9d,[rip+r247_functions]
    jae .L247_directory_done
    cmp dword ptr [rsi],r11d
    jne r246_bad
    mov eax,[rsi+4]
    test eax,eax
    jz r246_bad
    add r11,rax
    mov eax,[rip+r246_records]
    cmp r11,rax
    ja r246_bad
    cmp dword ptr [rsi+12],0
    jne r246_bad
    mov eax,[rsi+8]
    cmp eax,16
    ja r246_bad
    test r9d,r9d
    jne .L247_directory_arg_ok
    test eax,eax                /* main takes no args */
    jne r246_bad
.L247_directory_arg_ok:
    mov rdx,r9
    shl rdx,6
    add rdx,rbx
    mov eax,[rsi]
    mov [rdx],eax
    mov eax,[rsi+4]
    mov [rdx+4],eax
    mov eax,[rsi+8]
    mov [rdx+8],eax
    add rsi,16
    inc r9d
    jmp .L247_directory
.L247_directory_done:

    cmp r11d,[rip+r246_records]
    jne r246_bad
    lea rsi,[r13+16]
    xor r11d,r11d
    mov dword ptr [rip+r247_total_slots],0
.L247_type_entry:

    cmp r11d,[rip+r247_functions]
    jae .L247_types_done
    lea rdx,[rsi+22]
    cmp rdx,[rip+r247_input_end]
    ja r246_bad
    mov r9,r11
    shl r9,6
    add r9,rbx
    movzx eax,byte ptr [rsi]
    cmp eax,1
    jb r246_bad
    cmp eax,4
    jbe .L248_ret_tag_ok
    cmp eax,9
    je .L248_ret_tag_ok
    cmp eax,10
    jne r246_bad
.L248_ret_tag_ok:
    mov [r9+12],eax
    mov eax,[rsi+17]
    test eax,eax
    jz r246_bad
    mov edx,[r9+8]             /* argc <= number of virtuals */
    cmp eax,edx
    jb r246_bad
    mov [r9+24],eax
    mov eax,[rip+r247_total_slots]
    mov [r9+28],eax
    mov edx,[r9+24]
    add rax,rdx
    cmp rax,0x0fffffff         /* disp32 byte offsets */
    ja r246_bad
    mov [rip+r247_total_slots],eax
    lea rdx,[rsi+21]          /* vreg tags */
    mov [r9+16],rdx
    mov ecx,[r9+24]
    lea rdi,[rdx+rcx]
    cmp rdi,[rip+r247_input_end]
    jae r246_bad
    cmp byte ptr [rdi],0
    jne r246_bad
    /* Param tags equal their formal vreg tags, all values 1 or 2. */
    xor ecx,ecx
.L247_tag_check:
    cmp ecx,[r9+24]
    jae .L247_tag_done
    movzx eax,byte ptr [rdx+rcx]
    cmp eax,4
    jbe .L248_local_tag_ok
    cmp eax,9
    je .L248_local_tag_ok
    cmp eax,10
    jne r246_bad
.L248_local_tag_ok:
    cmp ecx,[r9+8]
    jae .L247_tag_next
    test eax,eax
    jz r246_bad
    cmp al,[rsi+rcx+1]
    jne r246_bad
.L247_tag_next:
    inc ecx
    jmp .L247_tag_check
.L247_tag_done:
    mov ecx,[r9+8]
.L247_tail_params:
    cmp ecx,16
    jae .L247_params_done
    cmp byte ptr [rsi+rcx+1],0
    jne r246_bad
    inc ecx
    jmp .L247_tail_params
.L247_params_done:
    lea rsi,[rdi+1]
    inc r11d
    jmp .L247_type_entry
.L247_types_done:
    cmp dword ptr [rip+c303_active],0
    jne c303_directory_ready
    /* R251: optional authenticated KRMSTR87 literal trailer. Unlike
     * operands, literal indices are bytes and must never be dereferenced
     * until the exact length/magic/end checks have succeeded. */
    mov dword ptr [rip+r251_string_size],0
    mov qword ptr [rip+r251_string_data],0
    cmp rsi,[rip+r247_input_end]
    je .L251_trailer_done
    lea rdx,[rsi+12]
    cmp rdx,[rip+r247_input_end]
    ja r246_bad
    mov rax,0x37385254534d524b /* KRMSTR87 */
    cmp [rsi],rax
    jne r246_bad
    mov ecx,[rsi+8]
    test ecx,ecx
    jz r246_bad
    cmp ecx,KRU_MAX_STRING_BYTES
    ja r246_bad
    add rdx,rcx
    jc r246_bad
    cmp rdx,[rip+r247_input_end]
    jne r246_bad
    mov [rip+r251_string_size],ecx
    lea rdx,[rsi+12]
    mov [rip+r251_string_data],rdx
.L251_trailer_done:
    /* One target flag per record; determine unconditional prefix and blocks. */
    xor edi,edi
    mov esi,[rip+r246_records]
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js r246_bad
    mov [rip+r248_targets],rax
    mov rbx,[rip+r247_table]
    mov r14,[rip+r247_record_start]
    xor r9d,r9d
.L248_scan_fn:
    cmp r9d,[rip+r247_functions]
    jae .L248_scan_done
    mov rdx,r9
    shl rdx,6
    add rdx,rbx
    mov r11d,[rdx]
    mov eax,[rdx+4]
    add eax,r11d
    mov [rdx+36],eax
.L248_scan_rec:
    mov eax,[rdx]
    add eax,[rdx+4]
    cmp r11d,eax
    jae .L248_scan_next_fn
    movzx ecx,byte ptr [r14]
    cmp ecx,7
    je .L248_scan_target
    cmp ecx,8
    je .L248_scan_target
    cmp ecx,5
    je .L257_scan_call
    cmp ecx,6
    je .L248_scan_flow
    cmp ecx,110
    jne .L248_scan_advance
    mov dword ptr [rip+r270_has_pair],1
    jmp .L248_scan_flow
.L257_scan_call:
    /* A get/set in a function invoked from a hot loop can be hot even
     * without a local CFG backedge; favor inline checked operations. */
    mov dword ptr [rip+r257_may_repeat],1
    jmp .L248_scan_advance
.L248_scan_target:
    mov eax,[r14+16]
    cmp eax,r11d
    ja .L257_not_backedge
    /* Forward-only byte helper outlining can lose to an inline check
     * when static call sites execute millions of times inside a loop. */
    mov dword ptr [rip+r257_may_repeat],1
.L257_not_backedge:
    cmp eax,[rdx]
    jb r246_bad
    mov ecx,[rdx]
    add ecx,[rdx+4]
    cmp eax,ecx
    jae r246_bad
    mov rcx,[rip+r248_targets]
    mov byte ptr [rcx+rax],1
    cmp eax,[rdx+36]
    jae .L248_scan_flow
    mov [rdx+36],eax
.L248_scan_flow:
    cmp r11d,[rdx+36]
    jae .L248_scan_advance
    mov [rdx+36],r11d
.L248_scan_advance:
    inc r11d
    add r14,20
    jmp .L248_scan_rec
.L248_scan_next_fn:
    inc r9d
    jmp .L248_scan_fn
.L248_scan_done:
    /* R270: ordinary IR32 pays no extra signature-scan cost. Only packets
     * actually containing RET_PAIR require the second preflight pass. */
    cmp dword ptr [rip+r270_has_pair],0
    je .L270_no_pair_preflight
    call r270_pair_preflight
.L270_no_pair_preflight:
    /* Per-register epoch: O(1) at joins rather than copying Nreg bitsets. */
    xor edi,edi
    mov esi,[rip+r247_total_slots]
    shl rsi,2
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js r246_bad
    mov [rip+r248_epoch_root],rax
    /* One source-definition byte per FUNCTION-LOCAL vreg. */
    xor edi,edi
    mov esi,[rip+r247_total_slots]
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js r246_bad
    mov [rip+r247_defined_root],rax
    xor r11d,r11d
    mov dword ptr [rip+r247_fn_index],0
    call r247_select_function
    mov r14,[rip+r247_record_start]
    mov rbx,[rip+r246_tags]
    mov dword ptr [rip+r246_flow_seen],0
    xor r11d,r11d
.L246_check_next:
    cmp r11d,[rip+r246_records]
    jae .L246_check_complete
    mov rdx,[rip+r248_targets]
    cmp byte ptr [rdx+r11],0
    jne .L248_new_block
    cmp dword ptr [rip+r248_need_reset],0
    je .L248_block_ready
.L248_new_block:
    inc dword ptr [rip+r248_epoch]
    jz r246_bad
.L248_block_ready:
    mov dword ptr [rip+r248_need_reset],0
    movzx eax,byte ptr [r14+1]
    test eax,eax                 /* lexical depth zero only */
    jne r246_bad
    cmp word ptr [r14+2],0
    jne r246_bad
    movzx r10d,byte ptr [r14]
    cmp r10d,5
    je .L247_check_call
    cmp r10d,6
    je .L246_check_return
    cmp r10d,110
    je .L270_check_pair_ret
    cmp r10d,111
    je .L270_check_capture
    cmp r10d,7
    je .L246_check_jump
    cmp r10d,8
    je .L246_check_branch
    cmp r10d,1
    je .L246_check_const
    cmp r10d,25
    je .L246_check_const
    cmp r10d,11
    je .L246_check_copy
.ifdef KRU_R314_ARRAYS
    cmp r10d,112
    jne .L314_check_other
    mov eax,[r14+16]
    dec eax
    cmp eax,OFFSET FLAT:WS265_MAX_FIELDS-1
    ja r246_bad
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    jmp .L246_commit_definition
.L314_check_other:
.endif
    cmp r10d,38
    je .L251_check_putc
    cmp r10d,42
    je .L251_check_puts
    cmp r10d,55
    je .L254_check_f64bitcast
    cmp r10d,61
    je .L251_check_sqrt
    cmp r10d,52
    je .L251_check_bufnew
    cmp r10d,53
    je .L251_check_bufget
    cmp r10d,54
    je .L251_check_bufset
    cmp r10d,64
    je .L256_check_fill
    cmp r10d,65
    je .L256_check_copy
    cmp r10d,102
    je .L251_check_bufrelease
    cmp r10d,60
    je .L251_check_buflen
    cmp r10d,66
    je .L251_check_bufslice
    cmp r10d,43
    je .L251_check_getc
    /* Native SSE2 MXCSR environment: retained effects, strict operands. */
    cmp r10d,76
    je .L254_check_i64f64
    cmp r10d,77
    je .L254_check_trunci64
    cmp r10d,78
    je .L254_check_u64f64
    cmp r10d,79
    je .L254_check_truncu64
    cmp r10d,90
    je .L254_check_ieee_unary
    cmp r10d,91
    je .L254_check_ieee_unary
    cmp r10d,92
    je .L254_check_totalorder
    cmp r10d,93
    je .L254_check_ieee_unary
    cmp r10d,94
    je .L254_check_ieee_unary
    cmp r10d,95
    je .L254_check_ieee_unary
    cmp r10d,98
    je .L254_check_fenv_noargs
    cmp r10d,99
    je .L254_check_fpsetround
    cmp r10d,100
    je .L254_check_fenv_noargs
    cmp r10d,101
    je .L254_check_fenv_noargs
    cmp r10d,80
    je .L252_check_bitcount
    cmp r10d,81
    je .L252_check_bitcount
    cmp r10d,82
    je .L252_check_bitcount
    cmp r10d,83
    je .L252_check_bitcount
    cmp r10d,96
    je .L252_check_bitcount
    cmp r10d,97
    je .L252_check_bitcount
    /* R252: checked source-language shifts, including logical unsigned SHR. */
    cmp r10d,22
    je .L252_check_shift32
    cmp r10d,23
    je .L252_check_shift32
    cmp r10d,41
    je .L252_check_shift32
    cmp r10d,29
    je .L252_check_shift64
    cmp r10d,30
    je .L252_check_shift64
    cmp r10d,34
    je .L252_check_shift64
    /* Unsigned division/remainder, unsigned comparisons and rotations. */
    cmp r10d,39
    je .L252_check_shift32
    cmp r10d,40
    je .L252_check_shift32
    cmp r10d,35
    je .L252_check_shift64
    cmp r10d,36
    je .L252_check_shift64
    cmp r10d,48
    je .L252_check_shift32
    cmp r10d,49
    je .L252_check_shift32
    cmp r10d,50
    je .L252_check_shift64
    cmp r10d,51
    je .L252_check_shift64
    cmp r10d,37
    je .L252_check_ult32
    cmp r10d,33
    je .L252_check_ult64
    cmp r10d,17
    je .L251_check_div32
    cmp r10d,18
    je .L251_check_div32
    cmp r10d,31
    je .L251_check_div64
    cmp r10d,32
    je .L251_check_div64
    cmp r10d,9
    je .L248_check_eq
    cmp r10d,14
    je .L248_check_eq
    cmp r10d,12
    je .L250_check_slt
    cmp r10d,24
    je .L250_check_slt
    cmp r10d,44
    jb .L248_check_int_ops
    cmp r10d,47
    jbe .L248_check_fp_binary
    cmp r10d,56
    je .L248_check_fp_i32
    cmp r10d,57
    jb r246_bad
    cmp r10d,59
    jbe .L248_check_fp_compare
    jmp r246_bad
.L248_check_int_ops:
    cmp r10d,2
    jb r246_bad
    cmp r10d,4
    jbe .L246_binary_validate
    cmp r10d,19
    jb r246_bad
    cmp r10d,21
    jbe .L246_binary32
    cmp r10d,26
    jb r246_bad
    cmp r10d,28
    ja r246_bad
.L246_binary64:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,2
    je .L246_binary_validate
    cmp eax,3
    jne r246_bad
    jmp .L246_binary_validate
.L246_binary32:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    je .L246_binary_validate
    cmp eax,4
    jne r246_bad
.L246_binary_validate:
    /* i32/u32 and i64/u64 use the same wraparound x86 ALU operations. */
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,4
    ja r246_bad
    mov r9d,eax                 /* destination type */
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L248_check_eq:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,4
    ja r246_bad
    mov r9d,eax
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L250_check_slt:
    /* Source operands are same-width signed integers; result is i32 bool. */
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp r10d,12
    jne .L250_check_slt64
    cmp eax,1
    jne r246_bad
    jmp .L250_check_slt_rhs
.L250_check_slt64:
    cmp eax,2
    jne r246_bad
.L250_check_slt_rhs:
    mov r9d,eax
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L251_check_bufnew:
    mov dword ptr [rip+r251_has_buffer],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,9
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L251_check_bufget:
    inc dword ptr [rip+r257_get_count]
    mov dword ptr [rip+r251_has_buffer],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,9
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L251_check_bufset:
    inc dword ptr [rip+r257_set_count]
    mov dword ptr [rip+r251_has_buffer],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,9
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    mov edi,[r14+16]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    jmp .L246_commit_definition
/* R256: secure source-type verification for bulk buffer operations. */
.L256_check_fill:
    inc dword ptr [rip+r256_fill_count]
    mov dword ptr [rip+r251_has_buffer],1
    mov dword ptr [rip+r256_bulk_vectors],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,9
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    mov edi,[r14+16]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    jmp .L246_commit_definition
.L256_check_copy:
    inc dword ptr [rip+r256_copy_count]
    mov dword ptr [rip+r251_has_buffer],1
    mov dword ptr [rip+r256_bulk_vectors],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,9
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,9
    jne r246_bad
    mov edi,[r14+16]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    jmp .L246_commit_definition
.L251_check_bufrelease:
    mov dword ptr [rip+r251_has_buffer],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,9
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L251_check_bufslice:
    mov dword ptr [rip+r251_has_buffer],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,9
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,9
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    mov edi,[r14+16]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    jmp .L246_commit_definition
.L251_check_buflen:
    mov dword ptr [rip+r251_has_buffer],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,9
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
/* POPCNT and CTZ results are always i32; source is u32 or u64.
 * Enforce a single exact operand and reject poisonous unused arguments. */
.L252_check_bitcount:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp r10d,80
    je .L252_bitcount32
    cmp r10d,82
    je .L252_bitcount32
    cmp r10d,96
    je .L252_bitcount32
    cmp eax,3
    jne r246_bad
    jmp .L252_bitcount_args
.L252_bitcount32:
    cmp eax,4
    jne r246_bad
.L252_bitcount_args:
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    /* Map 80..83 to 0..3 and 96..97 to 4..5. We outline repeated
     * SWAR popcounts at 3 uses, short scalar CTZ/CLZ at 6 uses. */
    mov ecx,r10d
    cmp ecx,96
    jb .L252_bitcount_index_low
    sub ecx,92
    jmp .L252_bitcount_index_ready
.L252_bitcount_index_low:
    sub ecx,80
.L252_bitcount_index_ready:
    lea rdx,[rip+r252_bitcount_counts]
    inc dword ptr [rdx+rcx*4]
    mov eax,[rdx+rcx*4]
    cmp ecx,2
    ja .L252_bitcount_small_helper
    cmp eax,3
    jne .L246_commit_definition
    jmp .L252_mark_shared_bitcount
.L252_bitcount_small_helper:
    cmp eax,6
    jne .L246_commit_definition
.L252_mark_shared_bitcount:
    bts dword ptr [rip+r252_shared_flags],ecx
    jmp .L246_commit_definition

.L251_check_getc:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    cmp dword ptr [r14+8],0
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
/* All shift forms require two same-width integer operands and a canonical
 * zero immediate; the runtime count check is unsigned and traps at width. */
/* Unlike same-width arithmetic, unsigned less-than returns i32 bool. */
.L252_check_ult32:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov r9d,4
    jmp .L252_check_ult_operands
.L252_check_ult64:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov r9d,3
.L252_check_ult_operands:
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L252_check_shift32:
    mov edi,[r14+4]
    call r246_check_destination
    cmp r10d,41
    je .L252_shift32_unsigned
    cmp r10d,39
    je .L252_shift32_unsigned
    cmp r10d,40
    je .L252_shift32_unsigned
    cmp r10d,23
    je .L252_shift32_signed
    /* SHL and rotates support either 32-bit signedness. */
    cmp eax,1
    je .L252_shift32_tag_ready
    cmp eax,4
    jne r246_bad
    jmp .L252_shift32_tag_ready
.L252_shift32_unsigned:
    cmp eax,4
    jne r246_bad
    jmp .L252_shift32_tag_ready
.L252_shift32_signed:
    cmp eax,1
    jne r246_bad
.L252_shift32_tag_ready:
    mov r9d,eax
    jmp .L252_check_shift_operands
.L252_check_shift64:
    mov edi,[r14+4]
    call r246_check_destination
    cmp r10d,34
    je .L252_shift64_unsigned
    cmp r10d,35
    je .L252_shift64_unsigned
    cmp r10d,36
    je .L252_shift64_unsigned
    cmp r10d,30
    je .L252_shift64_signed
    cmp eax,2
    je .L252_shift64_tag_ready
    cmp eax,3
    jne r246_bad
    jmp .L252_shift64_tag_ready
.L252_shift64_unsigned:
    cmp eax,3
    jne r246_bad
    jmp .L252_shift64_tag_ready
.L252_shift64_signed:
    cmp eax,2
    jne r246_bad
.L252_shift64_tag_ready:
    mov r9d,eax
.L252_check_shift_operands:
    /* Only shifts/division can trap. ROL/ROR wrap their counts. */
    cmp r10d,48
    je .L252_tag_operands
    cmp r10d,49
    je .L252_tag_operands
    cmp r10d,50
    je .L252_tag_operands
    cmp r10d,51
    je .L252_tag_operands
    mov dword ptr [rip+r252_has_checked_int],1
.L252_tag_operands:
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L251_check_div32:
    mov dword ptr [rip+r252_has_checked_int],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov r9d,eax
    jmp .L251_check_div_operands
.L251_check_div64:
    mov dword ptr [rip+r252_has_checked_int],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,2
    jne r246_bad
    mov r9d,eax
.L251_check_div_operands:
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L251_check_putc:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L251_check_puts:
    mov dword ptr [rip+r264_need_fixups],1
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edx,[r14+8]           /* nonempty literal byte count */
    test edx,edx
    jz r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    mov eax,[r14+16]          /* validated pool byte offset */
    cmp eax,[rip+r251_string_size]
    jae r246_bad
    add rax,rdx
    jc r246_bad
    cmp rax,[rip+r251_string_size]
    ja r246_bad
    jmp .L246_commit_definition
/* R254 R208 bitwise IEEE operators use the original typed wire semantics.
 * NaNs are preserved exactly, not rounded or coerced through XMM. */
/* Conversion opcode family: native SSE2 and exact typed signedness. */
.L254_check_i64f64:
    mov r9d,10                     /* destination f64 */
    mov r8d,2                      /* input i64 */
    jmp .L254_check_fp_conversion
.L254_check_trunci64:
    mov r9d,2                      /* destination i64 */
    mov r8d,10                     /* input f64 */
    mov dword ptr [rip+r252_has_checked_int],1
    jmp .L254_check_fp_conversion
.L254_check_u64f64:
    mov r9d,10
    mov r8d,3                      /* input u64 */
    jmp .L254_check_fp_conversion
.L254_check_truncu64:
    mov r9d,3
    mov r8d,10
    mov dword ptr [rip+r252_has_checked_int],1
.L254_check_fp_conversion:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,r9d
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,r8d
    jne r246_bad
    mov eax,[r14+12]
    or eax,[r14+16]
    jne r246_bad
    jmp .L246_commit_definition
.L254_check_ieee_unary:
    mov edi,[r14+4]
    call r246_check_destination
    cmp r10d,92
    je r246_bad
    cmp r10d,93
    jae .L254_ieee_bool
    cmp eax,10
    jne r246_bad
    jmp .L254_ieee_unary_arg
.L254_ieee_bool:
    cmp eax,1
    jne r246_bad
.L254_ieee_unary_arg:
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,10
    jne r246_bad
    mov eax,[r14+12]
    or eax,[r14+16]
    jne r246_bad
    jmp .L246_commit_definition
.L254_check_totalorder:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,10
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,10
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L254_check_f64bitcast:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,10
    je .L254_f64_to_bits
    cmp eax,3
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,10
    jne r246_bad
    jmp .L254_bitcast_reserved
.L254_f64_to_bits:
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,3
    jne r246_bad
.L254_bitcast_reserved:
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L254_check_fenv_noargs:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov eax,[r14+8]
    or eax,[r14+12]
    or eax,[r14+16]
    jne r246_bad
    jmp .L246_commit_definition
.L254_check_fpsetround:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    mov eax,[r14+12]
    or eax,[r14+16]
    jne r246_bad
    /* Bad selectors branch to the shared cold exit(101) thunk. */
    mov dword ptr [rip+r252_has_checked_int],1
    jmp .L246_commit_definition
.L251_check_sqrt:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,10
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,10
    jne r246_bad
    cmp edi,[r14+12]          /* legacy canonical unary encoding */
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L248_check_fp_binary:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,10
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,10
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,10
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L248_check_fp_compare:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,1
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,10
    jne r246_bad
    mov edi,[r14+12]
    call r246_check_source
    cmp eax,10
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L248_check_fp_i32:
    mov edi,[r14+4]
    call r246_check_destination
    cmp eax,10
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,1
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    jmp .L246_commit_definition
.L246_check_jump:
    mov dword ptr [rip+r248_need_reset],1
    cmp dword ptr [r14+4],0
    jne r246_bad
    cmp dword ptr [r14+8],0
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    jmp .L246_check_target
.L246_check_branch:
    cmp dword ptr [r14+4],0
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,10
    je r246_bad
.L246_check_target:
    mov dword ptr [rip+r264_need_offsets],1
    mov dword ptr [rip+r264_need_fixups],1
    mov eax,[r14+16]
    cmp eax,[rip+r246_func_first]
    jb r246_bad
    cmp eax,[rip+r246_current_end]
    jae r246_bad
    mov dword ptr [rip+r246_flow_seen],1
    jmp .L246_check_advance
.L246_check_const:
    cmp dword ptr [r14+8],0
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    mov edi,[r14+4]
    call r246_check_destination
    cmp r10d,25
    je .L251_const_high
    cmp eax,9                  /* never forge a buffer handle via CONST */
    je r246_bad
    jmp .L246_commit_definition
.L251_const_high:
    cmp eax,2
    je .L248_high_tag_ok
    cmp eax,3
    je .L248_high_tag_ok
    cmp eax,10
    jne r246_bad
.L248_high_tag_ok:
    jmp .L246_commit_definition
.L246_check_copy:
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    mov edi,[r14+4]
    call r246_check_destination
    mov r9d,eax
    mov edi,[r14+8]
    call r246_check_source
    cmp eax,r9d
    jne r246_bad
    jmp .L246_commit_definition
.L247_check_call:
    mov dword ptr [rip+r264_need_fixups],1

    /* Acyclic call direction (caller index < callee index) proves no
     * recursion/reentrant overwrite of another function's slot region. */
    mov edi,[r14+4]
    call r246_check_destination
    mov r9d,eax

    mov eax,[r14+8]

    cmp eax,[rip+r247_functions]
    jae r246_bad

    cmp eax,[rip+r247_fn_index]
    ja .L248_call_direction_ok
    mov dword ptr [rip+r248_recursive_calls],1
.L248_call_direction_ok:
    shl rax,6
    add rax,[rip+r247_table]
    mov [rip+r247_callee],rax

    cmp r9d,[rax+12]          /* exact return type */
    jne r246_bad
    /* A paired callee MUST have an immediately adjacent second-result
     * capture. It is forbidden for ordinary scalar calls. */
    mov ecx,[rax+32]
    lea edx,[r11+1]
    cmp edx,[rip+r246_current_end]
    jae .L270_no_next_capture
    cmp byte ptr [r14+20],111
    je .L270_has_next_capture
.L270_no_next_capture:
    test ecx,ecx
    jne r246_bad
    jmp .L270_call_capture_done
.L270_has_next_capture:
    test ecx,ecx
    jz r246_bad
    /* A BR/BRZ into CAPTURE2 would bypass the actual call. */
    mov rdx,[rip+r248_targets]
    cmp byte ptr [rdx+r11+1],0
    jne r246_bad
.L270_call_capture_done:
    mov rax,[rip+r247_callee]
    mov edx,[r14+16]

    cmp edx,[rax+8]          /* exact argument count */
    jne r246_bad
    mov edi,[r14+12]
    mov eax,edi
    add rax,rdx
    cmp rax,[rip+r246_vregs]
    ja r246_bad
    xor esi,esi

.L247_call_arg_check:

    mov rax,[rip+r247_callee]
    cmp esi,[rax+8]
    jae .L246_commit_definition
    mov edi,[r14+12]
    add edi,esi
    call r246_check_source
    mov rdx,[rip+r247_callee]
    mov rdx,[rdx+16]
    movzx ecx,byte ptr [rdx+rsi]
    cmp eax,ecx
    jne r246_bad
    inc esi
    jmp .L247_call_arg_check
.L246_commit_definition:
    mov eax,[r14+4]
    mov rdx,[rip+r248_epoch_defined]
    mov ecx,[rip+r248_epoch]
    mov [rdx+rax*4],ecx
    cmp r11d,[rip+r248_prefix_end]
    jae .L246_check_advance
    mov rdx,[rip+r246_defined]
    mov byte ptr [rdx+rax],1
    jmp .L246_check_advance
.L246_check_return:

    mov dword ptr [rip+r248_need_reset],1
    cmp dword ptr [r14+8],0
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    mov edi,[r14+4]
    call r246_check_source
    cmp eax,[rip+r246_return_tag]
    jne r246_bad
    jmp .L246_check_advance
/* R270 pair return: first result in RAX, second in RDX. Both must
 * be proven initialized along every reaching CFG edge. No hidden ABI
 * reference or unverified extra operands are accepted. */
.L270_check_pair_ret:
    mov dword ptr [rip+r248_need_reset],1
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    mov edi,[r14+4]
    call r246_check_source
    cmp eax,[rip+r246_return_tag]
    jne r246_bad
    mov edi,[r14+8]
    call r246_check_source
    mov rdx,[rip+r247_current_fn]
    cmp eax,[rdx+32]
    jne r246_bad
    jmp .L246_check_advance
/* The second result must be captured directly after the matching CALL;
 * no independent source operand, arbitrary branching, or stale RDX. */
.L270_check_capture:
    cmp r11d,[rip+r246_func_first]
    jbe r246_bad
    cmp byte ptr [r14-20],5
    jne r246_bad
    cmp dword ptr [r14+8],0
    jne r246_bad
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    mov rdx,[rip+r248_targets]
    cmp byte ptr [rdx+r11],0
    jne r246_bad
    mov edi,[r14+4]
    cmp edi,[r14-16]           /* cannot overwrite first result */
    je r246_bad
    call r246_check_destination
    mov edx,[r14-12]           /* previous CALL callee ordinal */
    cmp edx,[rip+r247_functions]
    jae r246_bad
    shl rdx,6
    add rdx,[rip+r247_table]
    cmp eax,[rdx+32]
    jne r246_bad
    jmp .L246_commit_definition
.L246_check_advance:
    add r14,20
    inc r11d
    cmp r11d,[rip+r246_current_end]
    jne .L246_check_next
    cmp byte ptr [r14-20],6   /* each function ends in a checked return */
    je .L270_terminal_ok
    cmp byte ptr [r14-20],110
    jne r246_bad
.L270_terminal_ok:
    inc dword ptr [rip+r247_fn_index]
    cmp r11d,[rip+r246_records]
    jae .L246_check_next
    call r247_select_function
    jmp .L246_check_next
.L246_check_complete:
    /* R274 opt-in source-origin multi-value SSA proof. Independent direct
     * verifier has already checked signatures, CFG, operand types, and ABI.
     * No executable bytes have been emitted or published yet. */
    cmp dword ptr [rip+r274_pair_ssa],0
    je .L274_no_ssa_pair
    call r277_prepare
    call r274_verify_pair_ssa
.L274_no_ssa_pair:
    /* R255 uses feature dispatch only when bit-count instructions are live.
     * --baseline keeps the original portable code and memory layout. */
    cmp dword ptr [rip+r203_force_baseline],0
    jne .L255_feature_scan_done
    lea rdx,[rip+r252_bitcount_counts]
    xor ecx,ecx
.L255_feature_scan:
    cmp dword ptr [rdx+rcx*4],0
    je .L255_feature_scan_next
    /* One POPCNT site is cheaper inlined (no CALL/RET). Share the
     * portable SWAR body when multiple static uses would duplicate it. */
    cmp ecx,2
    jae .L255_no_forced_outline
    cmp dword ptr [rdx+rcx*4],2
    jb .L255_no_forced_outline
    bts dword ptr [rip+r252_shared_flags],ecx
.L255_no_forced_outline:
    mov eax,ecx
    shr eax,1                      /* 0 POPCNT, 1 BMI1, 2 LZCNT */
    bts dword ptr [rip+r255_probe_mask],eax
    mov dword ptr [rip+r255_feature],1
.L255_feature_scan_next:
    inc ecx
    cmp ecx,6
    jb .L255_feature_scan
 .L255_feature_scan_done:
    /* Bulk byte operations use optional AVX2/AVX-512F only when both
     * CPUID and XGETBV say that the OS enables the relevant vector state. */
    cmp dword ptr [rip+r256_bulk_vectors],0
    je .L256_no_bulk_feature
    cmp dword ptr [rip+r203_force_baseline],0
    jne .L256_no_bulk_feature
    or dword ptr [rip+r255_probe_mask],8
    mov dword ptr [rip+r255_feature],1
.L256_no_bulk_feature:
    /* One verified kernel per executable when an operation repeats. */
    cmp dword ptr [rip+r256_fill_count],2
    jb .L256_no_shared_fill
    or dword ptr [rip+r256_bulk_shared],1
.L256_no_shared_fill:
    cmp dword ptr [rip+r256_copy_count],2
    jb .L256_no_shared_copy
    or dword ptr [rip+r256_bulk_shared],2
.L256_no_shared_copy:
    /* R257 selective sharing for checked get/set.  On local backedges or
     * source-level calls, inline even repeated operations: predictable hot
     * path throughput takes priority over a few hundred code bytes. */
    cmp dword ptr [rip+r257_may_repeat],0
    jne .L257_no_shared_set
    cmp dword ptr [rip+r257_get_count],2
    jb .L257_no_shared_get
    or dword ptr [rip+r257_buf_shared],1
.L257_no_shared_get:
    cmp dword ptr [rip+r257_set_count],2
    jb .L257_no_shared_set
    or dword ptr [rip+r257_buf_shared],2
.L257_no_shared_set:

    /* R264: reserve only the relocation maps actually used.  Offsets are
     * needed exclusively by direct CFG targets (BR/BRZ), while all four
     * relocatable opcodes need a fixup table.  The verifier marked these
     * requirements after checking the opcode shapes.  Overflow-free:
     * record count is bounded by MAX_INPUT and we widen to 64-bit before
     * multiplication.  A zero pointer is never dereferenced. */
    mov qword ptr [rip+r246_offsets],0
    mov qword ptr [rip+r246_fixups],0
    cmp dword ptr [rip+r264_need_fixups],0
    je .L264_no_relocation_arena
    xor edi,edi
    mov esi,[rip+r246_records]
    shl rsi,2                      /* 4 bytes per fixup slot */
    cmp dword ptr [rip+r264_need_offsets],0
    je .L264_relocation_size_ready
    shl rsi,1                      /* also 4 bytes per branch offset */
.L264_relocation_size_ready:
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js r246_bad
    mov [rip+r246_fixups],rax
    cmp dword ptr [rip+r264_need_offsets],0
    je .L264_no_relocation_arena
    mov [rip+r246_offsets],rax
    mov ecx,[rip+r246_records]
    lea rdx,[rax+rcx*4]
    mov [rip+r246_fixups],rdx
.L264_no_relocation_arena:
    /* Emit one freestanding entry: mmap total slots, then call main.
     * Function slot banks are disjoint, so acyclic calls preserve locals. */
    mov r14,[rip+r247_record_start]
    lea rdi,[rip+outbuf]
    lea rsi,[rip+elf_header]
    mov ecx,256
    rep movsb
    lea r15,[rip+outbuf+256]
    /* R252: emit one shared cold error routine only when checked integer
     * operations exist. Each trap site emits a five-byte rel32 jump, not
     * duplicated write/error/exit code. The leading branch skips the thunk. */
    cmp dword ptr [rip+r252_has_checked_int],0
    je .L252_no_panic_thunk
    BYTE 0xe9
    mov eax,r252_integer_panic_end-r252_integer_panic_bytes
    DWORD_EAX
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+r252_integer_panic_off],eax
    lea rsi,[rip+r252_integer_panic_bytes]
    mov ecx,r252_integer_panic_end-r252_integer_panic_bytes
    call r251_copy_bytes
.L252_no_panic_thunk:
    /* A single branch skips every helper body. Only emit the variants
     * whose use count exceeds the profitable outline threshold. */
    cmp dword ptr [rip+r252_shared_flags],0
    je .L252_no_shared_bitcount
    BYTE 0xe9
    mov [rip+r252_helper_skip_patch],r15
    xor eax,eax
    DWORD_EAX
    R252_SHARED_BITCOUNT 0,r252_popcnt32_bytes,r252_popcnt32_end,r255_popcnt32_fast,r255_popcnt32_fast_end,1
    R252_SHARED_BITCOUNT 1,r252_popcnt64_bytes,r252_popcnt64_end,r255_popcnt64_fast,r255_popcnt64_fast_end,1
    R252_SHARED_BITCOUNT 2,r252_ctz32_bytes,r252_ctz32_end,r255_ctz32_fast,r255_ctz32_fast_end,2
    R252_SHARED_BITCOUNT 3,r252_ctz64_bytes,r252_ctz64_end,r255_ctz64_fast,r255_ctz64_fast_end,2
    R252_SHARED_BITCOUNT 4,r252_clz32_bytes,r252_clz32_end,r255_clz32_fast,r255_clz32_fast_end,4
    R252_SHARED_BITCOUNT 5,r252_clz64_bytes,r252_clz64_end,r255_clz64_fast,r255_clz64_fast_end,4
    mov rdx,[rip+r252_helper_skip_patch]
    mov rax,r15
    sub rax,rdx
    sub eax,4
    mov [rdx],eax
.L252_no_shared_bitcount:
    /* R256: share checked bulk kernels when duplicated at two or more sites.
     * Skip helpers at process entry; calls use exact relative displacements. */
    cmp dword ptr [rip+r256_bulk_shared],0
    je .L256_no_bulk_helpers
    BYTE 0xe9
    mov [rip+r256_helper_skip_patch],r15
    xor eax,eax
    DWORD_EAX
    test dword ptr [rip+r256_bulk_shared],1
    jz .L256_no_fill_helper
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+r256_fill_helper_off],eax
    cmp dword ptr [rip+r203_force_baseline],0
    jne .L256_fill_helper_baseline
    lea rsi,[rip+r256_buf_fill_bytes]
    mov ecx,r256_buf_fill_end-r256_buf_fill_bytes
    jmp .L256_copy_fill_helper
.L256_fill_helper_baseline:
    lea rsi,[rip+r256_buf_fill_baseline]
    mov ecx,r256_buf_fill_baseline_end-r256_buf_fill_baseline
.L256_copy_fill_helper:
    call r251_copy_bytes
    BYTE 0xc3
.L256_no_fill_helper:
    test dword ptr [rip+r256_bulk_shared],2
    jz .L256_no_copy_helper
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+r256_copy_helper_off],eax
    cmp dword ptr [rip+r203_force_baseline],0
    jne .L256_copy_helper_baseline
    lea rsi,[rip+r256_buf_copy_bytes]
    mov ecx,r256_buf_copy_end-r256_buf_copy_bytes
    jmp .L256_copy_copy_helper
.L256_copy_helper_baseline:
    lea rsi,[rip+r256_buf_copy_baseline]
    mov ecx,r256_buf_copy_baseline_end-r256_buf_copy_baseline
.L256_copy_copy_helper:
    call r251_copy_bytes
    BYTE 0xc3
.L256_no_copy_helper:
    mov rdx,[rip+r256_helper_skip_patch]
    mov rax,r15
    sub rax,rdx
    sub eax,4
    mov [rdx],eax
.L256_no_bulk_helpers:
    /* R257: checked byte get/set use identical verified reloc-free snippets
     * for all call sites.  Keep the code in RX only, never duplicate the
     * bounds and tombstone checks in repeated operations. */
    cmp dword ptr [rip+r257_buf_shared],0
    je .L257_no_byte_helpers
    BYTE 0xe9
    mov [rip+r257_helper_skip_patch],r15
    xor eax,eax
    DWORD_EAX
    test dword ptr [rip+r257_buf_shared],1
    jz .L257_no_get_helper
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+r257_get_helper_off],eax
    lea rsi,[rip+r251_buf_get_bytes]
    mov ecx,r251_buf_get_end-r251_buf_get_bytes
    call r251_copy_bytes
    BYTE 0xc3
.L257_no_get_helper:
    test dword ptr [rip+r257_buf_shared],2
    jz .L257_no_set_helper
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+r257_set_helper_off],eax
    lea rsi,[rip+r251_buf_set_bytes]
    mov ecx,r251_buf_set_end-r251_buf_set_bytes
    call r251_copy_bytes
    BYTE 0xc3
.L257_no_set_helper:
    mov rdx,[rip+r257_helper_skip_patch]
    mov rax,r15
    sub rax,rdx
    sub eax,4
    mov [rdx],eax
.L257_no_byte_helpers:
    BYTE 0xb8; mov eax,9; DWORD_EAX
    BYTE 0x31; BYTE 0xff
    BYTE 0xbe
    mov eax,[rip+r247_total_slots]
    shl eax,3
    cmp dword ptr [rip+r255_feature],0
    je .L255_no_extra_arena
    add eax,8            /* prefix feature mask, before logical slot zero */
    jc r246_bad
.L255_no_extra_arena:
    DWORD_EAX
    BYTE 0xba; mov eax,3; DWORD_EAX
    BYTE 0x41; BYTE 0xba; mov eax,0x22; DWORD_EAX
    BYTE 0x49; BYTE 0xc7; BYTE 0xc0
    mov eax,-1; DWORD_EAX
    BYTE 0x45; BYTE 0x31; BYTE 0xc9
    BYTE 0x0f; BYTE 0x05
    BYTE 0x48; BYTE 0x85; BYTE 0xc0
    BYTE 0x79; BYTE 12
    BYTE 0xbf; mov eax,101; DWORD_EAX
    BYTE 0xb8; mov eax,60; DWORD_EAX
    BYTE 0x0f; BYTE 0x05
    BYTE 0x49; BYTE 0x89; BYTE 0xc5     /* r13 = shared runtime base */
    cmp dword ptr [rip+r255_feature],0
    je .L255_no_dispatch_setup
    BYTE 0x49; BYTE 0x83; BYTE 0xc5; BYTE 8 /* add r13,8 */
    lea rsi,[rip+r255_cpuid_begin]
    mov ecx,r255_cpuid_begin_end-r255_cpuid_begin
    call r251_copy_bytes
    test dword ptr [rip+r255_probe_mask],1
    jz .L255_no_popcnt_probe
    lea rsi,[rip+r255_cpuid_pop_probe]
    mov ecx,r255_cpuid_pop_end-r255_cpuid_pop_probe
    call r251_copy_bytes
.L255_no_popcnt_probe:
    test dword ptr [rip+r255_probe_mask],2
    jz .L255_no_bmi_probe
    lea rsi,[rip+r255_cpuid_bmi_probe]
    mov ecx,r255_cpuid_bmi_end-r255_cpuid_bmi_probe
    call r251_copy_bytes
.L255_no_bmi_probe:
    test dword ptr [rip+r255_probe_mask],4
    jz .L255_no_lzcnt_probe
    lea rsi,[rip+r255_cpuid_lzcnt_probe]
    mov ecx,r255_cpuid_lzcnt_end-r255_cpuid_lzcnt_probe
    call r251_copy_bytes
.L255_no_lzcnt_probe:
    test dword ptr [rip+r255_probe_mask],8
    jz .L256_no_vector_probe
    lea rsi,[rip+r256_cpuid_avx_probe]
    mov ecx,r256_cpuid_avx_probe_end-r256_cpuid_avx_probe
    call r251_copy_bytes
.L256_no_vector_probe:
    lea rsi,[rip+r255_cpuid_finish]
    mov ecx,r255_cpuid_finish_end-r255_cpuid_finish
    call r251_copy_bytes
.L255_no_dispatch_setup:
    cmp dword ptr [rip+r251_has_buffer],0
    je .L251_no_buffer_globals
    BYTE 0x31; BYTE 0xdb          /* xor ebx,ebx: slab end */
    BYTE 0x45; BYTE 0x31; BYTE 0xf6 /* xor r14d,r14d: slab next */
.L251_no_buffer_globals:
    cmp dword ptr [rip+r248_recursive_calls],0
    je .L248_entry_no_stack_guard
    BYTE 0x49; BYTE 0x89; BYTE 0xe7     /* r15 = root stack top */
.L248_entry_no_stack_guard:
    BYTE 0xe8; mov eax,9; DWORD_EAX    /* call main (next after exit) */
    BYTE 0x89; BYTE 0xc7             /* process exit = main result */
    BYTE 0xb8; mov eax,60; DWORD_EAX
    BYTE 0x0f; BYTE 0x05
    xor r11d,r11d
    mov dword ptr [rip+r247_fn_index],0
    call r247_select_function
.L246_emit_next:

    cmp r11d,[rip+r246_records]
    jae r246_bad
    /* Enter the next function with its own virtual-register bank. */
    cmp r11d,[rip+r246_func_first]
    jne .L247_regular_record
    lea rax,[rip+outbuf+MAX_OUTPUT-512]
    cmp r15,rax
    ja r239_output_capacity
    mov rdx,[rip+r247_current_fn]
    mov rax,r15
    lea rcx,[rip+outbuf]
    sub rax,rcx
    mov [rdx+32],eax           /* ELF offset of function entry */
    cmp dword ptr [rip+r248_recursive_calls],0
    jne .L248_dynamic_entry
    BYTE 0x4d; BYTE 0x8d; BYTE 0xa5 /* disjoint acyclic bank */
    mov eax,[rdx+28]
    shl eax,3
    DWORD_EAX
    jmp .L247_regular_record
.L248_dynamic_entry:
    call r248_emit_prologue
.L247_regular_record:
    mov rdx,[rip+r246_offsets]
    test rdx,rdx
    je .L264_no_offset_store
    mov rax,r15
    lea rcx,[rip+outbuf]
    sub rax,rcx
    mov [rdx+r11*4],eax
.L264_no_offset_store:
    /* R277: SSA demand-root proof may omit only explicitly allowlisted
     * pure Machine definitions, after recording the branch target offset. */
    cmp dword ptr [rip+r277_dce],0
    je .L277_emit_live
    mov rdx,[rip+r277_mask]
    test rdx,rdx
    jz r246_bad
    cmp byte ptr [rdx+r11],0
    jne .L246_emit_advance
.L277_emit_live:
    /* Worst case 16 argument transfers, CALL and frame rebase. */
    lea rax,[rip+outbuf+MAX_OUTPUT-512]
    cmp r15,rax
    ja r239_output_capacity
    movzx r10d,byte ptr [r14]
    cmp r10d,5
    je .L247_emit_call
    cmp r10d,7
    je .L246_emit_jump
    cmp r10d,8
    je .L246_emit_branch
    mov edi,[r14+4]
    mov rdx,[rip+r246_tags]
    movzx ecx,byte ptr [rdx+rdi]
    mov [rip+r246_type],ecx
    cmp r10d,6
    je .L246_emit_return
    cmp r10d,110
    je .L270_emit_pair_ret
    cmp r10d,111
    je .L270_emit_capture
    cmp r10d,1
    je .L246_emit_const
    cmp r10d,25
    je .L246_emit_high
    cmp r10d,42
    je .L251_emit_puts
.ifdef KRU_R314_ARRAYS
    cmp r10d,112
    jne .L314_wide_other
    mov edi,[r14+8]
    call r246_load_rax
    lea r9,[rip+r314_bounds_trap]
    call ws314_emit_bounds
    jmp .L246_emit_store
.L314_wide_other:
.endif
    cmp r10d,38
    je .L251_emit_putc
    cmp r10d,55
    je .L254_emit_f64bitcast
    cmp r10d,61
    je .L251_emit_sqrt
    cmp r10d,52
    je .L251_emit_bufnew
    cmp r10d,53
    je .L251_emit_bufget
    cmp r10d,54
    je .L251_emit_bufset
    cmp r10d,64
    je .L256_emit_fill
    cmp r10d,65
    je .L256_emit_copy
    cmp r10d,102
    je .L251_emit_bufrelease
    cmp r10d,60
    je .L251_emit_buflen
    cmp r10d,66
    je .L251_emit_bufslice
    cmp r10d,43
    je .L251_emit_getc
    cmp r10d,76
    je .L254_emit_i64f64
    cmp r10d,77
    je .L254_emit_trunci64
    cmp r10d,78
    je .L254_emit_u64f64
    cmp r10d,79
    je .L254_emit_truncu64
    cmp r10d,90
    je .L254_emit_nextfloat
    cmp r10d,91
    je .L254_emit_nextfloat
    cmp r10d,92
    je .L254_emit_totalorder
    cmp r10d,93
    je .L254_emit_ieee_classify
    cmp r10d,94
    je .L254_emit_ieee_classify
    cmp r10d,95
    je .L254_emit_ieee_classify
    cmp r10d,98
    je .L254_emit_fpgetround
    cmp r10d,99
    je .L254_emit_fpsetround
    cmp r10d,100
    je .L254_emit_fpflags
    cmp r10d,101
    je .L254_emit_fpclearflags
    cmp r10d,80
    je .L252_emit_bitcount
    cmp r10d,81
    je .L252_emit_bitcount
    cmp r10d,82
    je .L252_emit_bitcount
    cmp r10d,83
    je .L252_emit_bitcount
    cmp r10d,96
    je .L252_emit_bitcount
    cmp r10d,97
    je .L252_emit_bitcount
    cmp r10d,22
    je .L252_emit_shift32
    cmp r10d,23
    je .L252_emit_shift32
    cmp r10d,41
    je .L252_emit_shift32
    cmp r10d,29
    je .L252_emit_shift64
    cmp r10d,30
    je .L252_emit_shift64
    cmp r10d,34
    je .L252_emit_shift64
    cmp r10d,39
    je .L252_emit_udiv32
    cmp r10d,40
    je .L252_emit_udiv32
    cmp r10d,35
    je .L252_emit_udiv64
    cmp r10d,36
    je .L252_emit_udiv64
    cmp r10d,48
    je .L252_emit_rot32
    cmp r10d,49
    je .L252_emit_rot32
    cmp r10d,50
    je .L252_emit_rot64
    cmp r10d,51
    je .L252_emit_rot64
    cmp r10d,37
    je .L252_emit_ult32
    cmp r10d,33
    je .L252_emit_ult64
    cmp r10d,17
    je .L251_emit_div32
    cmp r10d,18
    je .L251_emit_div32
    cmp r10d,31
    je .L251_emit_div64
    cmp r10d,32
    je .L251_emit_div64
    cmp r10d,57
    jb .L248_fp_load_regular
    cmp r10d,59
    ja .L248_fp_load_regular
    mov dword ptr [rip+r246_type],10
.L248_fp_load_regular:
    cmp r10d,9
    je .L248_load_eq
    cmp r10d,14
    je .L248_load_eq
    cmp r10d,12
    je .L248_load_eq
    cmp r10d,24
    je .L248_load_eq
    jmp .L248_load_regular
.L248_load_eq:
    mov edi,[r14+8]
    mov rdx,[rip+r246_tags]
    movzx ecx,byte ptr [rdx+rdi]
    mov [rip+r246_type],ecx
.L248_load_regular:
    mov edi,[r14+8]
    call r246_load_rax
    cmp r10d,9
    je .L248_emit_eq
    cmp r10d,14
    je .L248_emit_eq
    cmp r10d,12
    je .L250_emit_slt
    cmp r10d,24
    je .L250_emit_slt
    cmp r10d,11
    je .L246_emit_store
    cmp r10d,44
    jb .L248_fp_emit_not
    cmp r10d,47
    jbe .L248_emit_fp_binary
    cmp r10d,56
    je .L248_emit_fp_i32
    cmp r10d,57
    jb .L248_fp_emit_not
    cmp r10d,59
    jbe .L248_emit_fp_compare
.L248_fp_emit_not:
    mov edi,[r14+12]
    call r246_alu_mem
    jmp .L246_emit_store
.L248_emit_eq:
    cmp dword ptr [rip+r246_type],1
    je .L248_eq32
    cmp dword ptr [rip+r246_type],4
    je .L248_eq32
    BYTE 0x49
    jmp .L248_eq_mem
.L248_eq32:
    BYTE 0x41
.L248_eq_mem:
    BYTE 0x3b; BYTE 0x84; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x0f; BYTE 0x94; BYTE 0xc0
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L250_emit_slt:
    /* Signed less-than in the operand width, independent of destination tag. */
    cmp dword ptr [rip+r246_type],1
    je .L250_slt32
    BYTE 0x49
    jmp .L250_slt_mem
.L250_slt32:
    BYTE 0x41
.L250_slt_mem:
    BYTE 0x3b; BYTE 0x84; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x0f; BYTE 0x9c; BYTE 0xc0  /* setl al */
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0  /* movzx eax,al */
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
/* R252: width-checked variable shifts (not the x86 masking semantics).
 * A signed negative count is also unsigned >= width and traps with 101.
 * Typed 32/64-bit values are already canonicalized before loading. */
.L252_emit_shift32:
    mov edi,[r14+4]
    mov rdx,[rip+r246_tags]
    movzx ecx,byte ptr [rdx+rdi]
    mov [rip+r246_type],ecx
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x41; BYTE 0x8b; BYTE 0x8c; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x83; BYTE 0xf9; BYTE 32   /* cmp ecx,32 */
    BYTE 0x72; BYTE 5              /* jb past trap jump */
    call r252_emit_integer_panic_jump
    cmp r10d,22
    je .L252_emit_shl32
    cmp r10d,23
    je .L252_emit_sar32
    BYTE 0xd3; BYTE 0xe8  /* shr eax,cl, u32 */
    jmp .L246_emit_store
.L252_emit_shl32:
    BYTE 0xd3; BYTE 0xe0  /* shl eax,cl */
    jmp .L246_emit_store
.L252_emit_sar32:
    BYTE 0xd3; BYTE 0xf8  /* sar eax,cl */
    jmp .L246_emit_store
.L252_emit_shift64:
    mov edi,[r14+4]
    mov rdx,[rip+r246_tags]
    movzx ecx,byte ptr [rdx+rdi]
    mov [rip+r246_type],ecx
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x49; BYTE 0x8b; BYTE 0x8c; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x48; BYTE 0x83; BYTE 0xf9; BYTE 64
    BYTE 0x72; BYTE 5
    call r252_emit_integer_panic_jump
    cmp r10d,29
    je .L252_emit_shl64
    cmp r10d,30
    je .L252_emit_sar64
    BYTE 0x48; BYTE 0xd3; BYTE 0xe8  /* shr rax,cl, u64 */
    jmp .L246_emit_store
.L252_emit_shl64:
    BYTE 0x48; BYTE 0xd3; BYTE 0xe0
    jmp .L246_emit_store
.L252_emit_sar64:
    BYTE 0x48; BYTE 0xd3; BYTE 0xf8
    jmp .L246_emit_store
/* Use baseline scalar x86-64. The result of unsigned compare is i32.
 * Rotate counts intentionally wrap, whereas shifts deliberately trap. */
.L252_emit_ult32:
    mov dword ptr [rip+r246_type],4
    jmp .L252_emit_ult
.L252_emit_ult64:
    mov dword ptr [rip+r246_type],3
.L252_emit_ult:
    mov edi,[r14+8]
    call r246_load_rax
    cmp dword ptr [rip+r246_type],4
    je .L252_ult32_mem
    BYTE 0x49
    jmp .L252_ult_mem
.L252_ult32_mem:
    BYTE 0x41
.L252_ult_mem:
    BYTE 0x3b; BYTE 0x84; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x0f; BYTE 0x92; BYTE 0xc0 /* setb al */
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0 /* movzx eax,al */
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L252_emit_rot32:
    mov edi,[r14+4]
    mov rdx,[rip+r246_tags]
    movzx ecx,byte ptr [rdx+rdi]
    mov [rip+r246_type],ecx
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x41; BYTE 0x8b; BYTE 0x8c; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    cmp r10d,48
    jne .L252_ror32
    BYTE 0xd3; BYTE 0xc0 /* rol eax,cl */
    jmp .L246_emit_store
.L252_ror32:
    BYTE 0xd3; BYTE 0xc8 /* ror eax,cl */
    jmp .L246_emit_store
.L252_emit_rot64:
    mov edi,[r14+4]
    mov rdx,[rip+r246_tags]
    movzx ecx,byte ptr [rdx+rdi]
    mov [rip+r246_type],ecx
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x49; BYTE 0x8b; BYTE 0x8c; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    cmp r10d,50
    jne .L252_ror64
    BYTE 0x48; BYTE 0xd3; BYTE 0xc0
    jmp .L246_emit_store
.L252_ror64:
    BYTE 0x48; BYTE 0xd3; BYTE 0xc8
    jmp .L246_emit_store
.L252_emit_udiv32:
    mov dword ptr [rip+r246_type],4
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x41; BYTE 0x8b; BYTE 0x8c; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x85; BYTE 0xc9           /* test ecx,ecx */
    BYTE 0x75; BYTE 5             /* jne past trap jump */
    call r252_emit_integer_panic_jump
    BYTE 0x31; BYTE 0xd2         /* xor edx,edx */
    BYTE 0xf7; BYTE 0xf1         /* div ecx */
    cmp r10d,40
    jne .L252_udiv32_quot
    BYTE 0x89; BYTE 0xd0
.L252_udiv32_quot:
    jmp .L246_emit_store
.L252_emit_udiv64:
    mov dword ptr [rip+r246_type],3
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x49; BYTE 0x8b; BYTE 0x8c; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x48; BYTE 0x85; BYTE 0xc9 /* test rcx,rcx */
    BYTE 0x75; BYTE 5
    call r252_emit_integer_panic_jump
    BYTE 0x31; BYTE 0xd2         /* xor edx,edx */
    BYTE 0x48; BYTE 0xf7; BYTE 0xf1 /* div rcx */
    cmp r10d,36
    jne .L252_udiv64_quot
    BYTE 0x48; BYTE 0x89; BYTE 0xd0
.L252_udiv64_quot:
    jmp .L246_emit_store
/* Baseline-CPU bit counting: no POPCNT/BMI CPU dependency.
 * The copied snippets are relocation-free and their output fits i32. */
.L252_emit_bitcount:
    cmp r10d,80
    je .L252_bitcount_load32
    cmp r10d,82
    je .L252_bitcount_load32
    cmp r10d,96
    je .L252_bitcount_load32
    mov dword ptr [rip+r246_type],3
    jmp .L252_bitcount_load
.L252_bitcount_load32:
    mov dword ptr [rip+r246_type],4
.L252_bitcount_load:
    mov edi,[r14+8]
    call r246_load_rax
    /* Choose outlined CALL only if this exact helper is shared. */
    mov ecx,r10d
    cmp ecx,96
    jb .L252_emit_bitcount_index_low
    sub ecx,92
    jmp .L252_emit_bitcount_index_ready
.L252_emit_bitcount_index_low:
    sub ecx,80
.L252_emit_bitcount_index_ready:
    bt dword ptr [rip+r252_shared_flags],ecx
    jnc .L252_emit_bitcount_inline
    BYTE 0xe8
    lea rdx,[rip+r252_bitcount_offsets]
    mov eax,[rdx+rcx*4]
    mov rdx,r15
    lea rcx,[rip+outbuf]
    sub rdx,rcx
    sub eax,edx
    sub eax,4
    DWORD_EAX
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L252_emit_bitcount_inline:
    cmp dword ptr [rip+r255_feature],0
    je .L255_no_inline_dispatch
    cmp r10d,80
    je .L255_inline_pop32
    cmp r10d,81
    je .L255_inline_pop64
    cmp r10d,82
    je .L255_inline_ctz32
    cmp r10d,83
    je .L255_inline_ctz64
    cmp r10d,96
    je .L255_inline_clz32
    cmp r10d,97
    je .L255_inline_clz64
.L255_no_inline_dispatch:
    cmp r10d,80
    je .L252_emit_popcnt32
    cmp r10d,81
    je .L252_emit_popcnt64
    cmp r10d,82
    je .L252_emit_ctz32
    cmp r10d,96
    je .L252_emit_clz32
    cmp r10d,97
    je .L252_emit_clz64
    lea rsi,[rip+r252_ctz64_bytes]
    mov ecx,r252_ctz64_end-r252_ctz64_bytes
    jmp .L252_copy_bitcount
.L252_emit_clz32:
    lea rsi,[rip+r252_clz32_bytes]
    mov ecx,r252_clz32_end-r252_clz32_bytes
    jmp .L252_copy_bitcount
.L252_emit_clz64:
    lea rsi,[rip+r252_clz64_bytes]
    mov ecx,r252_clz64_end-r252_clz64_bytes
    jmp .L252_copy_bitcount
.L252_emit_ctz32:
    lea rsi,[rip+r252_ctz32_bytes]
    mov ecx,r252_ctz32_end-r252_ctz32_bytes
    jmp .L252_copy_bitcount
.L252_emit_popcnt32:
    lea rsi,[rip+r252_popcnt32_bytes]
    mov ecx,r252_popcnt32_end-r252_popcnt32_bytes
    jmp .L252_copy_bitcount
.L252_emit_popcnt64:
    lea rsi,[rip+r252_popcnt64_bytes]
    mov ecx,r252_popcnt64_end-r252_popcnt64_bytes
.L252_copy_bitcount:
    call r251_copy_bytes
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L255_inline_pop32:
    lea rsi,[rip+r252_popcnt32_bytes]
    mov ecx,r252_popcnt32_end-r252_popcnt32_bytes
    lea r8,[rip+r255_popcnt32_fast]
    mov r9d,r255_popcnt32_fast_end-r255_popcnt32_fast
    mov edx,1
    call r255_emit_inline_count
    jmp .L255_inline_count_done
.L255_inline_pop64:
    lea rsi,[rip+r252_popcnt64_bytes]
    mov ecx,r252_popcnt64_end-r252_popcnt64_bytes
    lea r8,[rip+r255_popcnt64_fast]
    mov r9d,r255_popcnt64_fast_end-r255_popcnt64_fast
    mov edx,1
    call r255_emit_inline_count
    jmp .L255_inline_count_done
.L255_inline_ctz32:
    lea rsi,[rip+r252_ctz32_bytes]
    mov ecx,r252_ctz32_end-r252_ctz32_bytes
    lea r8,[rip+r255_ctz32_fast]
    mov r9d,r255_ctz32_fast_end-r255_ctz32_fast
    mov edx,2
    call r255_emit_inline_count
    jmp .L255_inline_count_done
.L255_inline_ctz64:
    lea rsi,[rip+r252_ctz64_bytes]
    mov ecx,r252_ctz64_end-r252_ctz64_bytes
    lea r8,[rip+r255_ctz64_fast]
    mov r9d,r255_ctz64_fast_end-r255_ctz64_fast
    mov edx,2
    call r255_emit_inline_count
    jmp .L255_inline_count_done
.L255_inline_clz32:
    lea rsi,[rip+r252_clz32_bytes]
    mov ecx,r252_clz32_end-r252_clz32_bytes
    lea r8,[rip+r255_clz32_fast]
    mov r9d,r255_clz32_fast_end-r255_clz32_fast
    mov edx,4
    call r255_emit_inline_count
    jmp .L255_inline_count_done
.L255_inline_clz64:
    lea rsi,[rip+r252_clz64_bytes]
    mov ecx,r252_clz64_end-r252_clz64_bytes
    lea r8,[rip+r255_clz64_fast]
    mov r9d,r255_clz64_fast_end-r255_clz64_fast
    mov edx,4
    call r255_emit_inline_count
    jmp .L255_inline_count_done
.L255_inline_count_done:
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store

.L251_emit_bufnew:
    mov dword ptr [rip+r246_type],1
    mov edi,[r14+8]
    call r246_load_rax
    lea rsi,[rip+r251_buf_new_bytes]
    mov ecx,r251_buf_new_end-r251_buf_new_bytes
    call r251_copy_bytes
    mov dword ptr [rip+r246_type],9
    jmp .L246_emit_store
.L251_emit_bufget:
    mov dword ptr [rip+r246_type],9
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x41; BYTE 0x8b; BYTE 0x8c; BYTE 0x24 /* mov ecx,[r12+8*index] */
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    test dword ptr [rip+r257_buf_shared],1
    jz .L257_get_inline
    mov eax,[rip+r257_get_helper_off]
    call r257_emit_shared_byte_call
    jmp .L257_get_done
.L257_get_inline:
    lea rsi,[rip+r251_buf_get_bytes]
    mov ecx,r251_buf_get_end-r251_buf_get_bytes
    call r251_copy_bytes
.L257_get_done:
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L251_emit_bufset:
    mov dword ptr [rip+r246_type],9
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x41; BYTE 0x8b; BYTE 0x8c; BYTE 0x24 /* mov ecx,[r12+index*8] */
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x41; BYTE 0x8b; BYTE 0x94; BYTE 0x24 /* mov edx,[r12+byte*8] */
    mov eax,[r14+16]
    shl eax,3
    DWORD_EAX
    test dword ptr [rip+r257_buf_shared],2
    jz .L257_set_inline
    mov eax,[rip+r257_set_helper_off]
    call r257_emit_shared_byte_call
    jmp .L257_set_done
.L257_set_inline:
    lea rsi,[rip+r251_buf_set_bytes]
    mov ecx,r251_buf_set_end-r251_buf_set_bytes
    call r251_copy_bytes
.L257_set_done:
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
/* R256: source-checked bulk operations, with reloc-free AVX paths. */
.L256_emit_fill:
    mov dword ptr [rip+r246_type],9
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x41; BYTE 0x8b; BYTE 0x8c; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x41; BYTE 0x8b; BYTE 0x94; BYTE 0x24
    mov eax,[r14+16]
    shl eax,3
    DWORD_EAX
    cmp dword ptr [rip+r203_force_baseline],0
    jne .L256_emit_fill_portable
    lea rsi,[rip+r256_buf_fill_bytes]
    mov ecx,r256_buf_fill_end-r256_buf_fill_bytes
    jmp .L256_emit_fill_copy
.L256_emit_fill_portable:
    lea rsi,[rip+r256_buf_fill_baseline]
    mov ecx,r256_buf_fill_baseline_end-r256_buf_fill_baseline
.L256_emit_fill_copy:
    test dword ptr [rip+r256_bulk_shared],1
    jnz .L256_emit_fill_shared
    call r251_copy_bytes
    jmp .L256_emit_fill_done
.L256_emit_fill_shared:
    BYTE 0xe8
    mov eax,[rip+r256_fill_helper_off]
    mov rdx,r15
    lea rcx,[rip+outbuf]
    sub rdx,rcx
    sub eax,edx
    sub eax,4
    DWORD_EAX
.L256_emit_fill_done:
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L256_emit_copy:
    mov dword ptr [rip+r246_type],9
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x49; BYTE 0x8b; BYTE 0x8c; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x41; BYTE 0x8b; BYTE 0x94; BYTE 0x24
    mov eax,[r14+16]
    shl eax,3
    DWORD_EAX
    cmp dword ptr [rip+r203_force_baseline],0
    jne .L256_emit_copy_portable
    lea rsi,[rip+r256_buf_copy_bytes]
    mov ecx,r256_buf_copy_end-r256_buf_copy_bytes
    jmp .L256_emit_copy_copy
.L256_emit_copy_portable:
    lea rsi,[rip+r256_buf_copy_baseline]
    mov ecx,r256_buf_copy_baseline_end-r256_buf_copy_baseline
.L256_emit_copy_copy:
    test dword ptr [rip+r256_bulk_shared],2
    jnz .L256_emit_copy_shared
    call r251_copy_bytes
    jmp .L256_emit_copy_done
.L256_emit_copy_shared:
    BYTE 0xe8
    mov eax,[rip+r256_copy_helper_off]
    mov rdx,r15
    lea rcx,[rip+outbuf]
    sub rdx,rcx
    sub eax,edx
    sub eax,4
    DWORD_EAX
.L256_emit_copy_done:
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L251_emit_bufrelease:
    mov dword ptr [rip+r246_type],9
    mov edi,[r14+8]
    call r246_load_rax
    lea rsi,[rip+r251_buf_release_bytes]
    mov ecx,r251_buf_release_end-r251_buf_release_bytes
    call r251_copy_bytes
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
/* Unlike ad-hoc byte emission, copy the reloc-free, GNU-as-verified fragment
 * without embedding absolute compiler addresses in the generated ELF. */
/* Cold checked-int error path is shared by the entire ELF. Encode a
 * link-time-known rel32 from the instruction stream to its verified thunk. */
/* EAX = already-published helper code offset; append rel32 CALL.
 * This routine emits only position-independent bytes and does not clobber
 * runtime input registers in the generated executable. */
r257_emit_shared_byte_call:
    mov rdx,r15
    lea rcx,[rip+outbuf]
    sub rdx,rcx
    sub eax,edx
    sub eax,5
    BYTE 0xe8
    DWORD_EAX
    ret
r252_emit_integer_panic_jump:
    BYTE 0xe9
    mov eax,[rip+r252_integer_panic_off]
    mov rdx,r15
    lea rcx,[rip+outbuf]
    sub rdx,rcx
    sub eax,edx
    sub eax,4
    DWORD_EAX
    ret
/* Emit portable/fast bodies with hardware as the taken branch (and no
 * unconditional jump on the common fast path). All sizes are bounded well
 * below rel8 range; R251's copy helper enforces MAX_OUTPUT capacity.
 * RSI/ECX: portable fragment; R8/R9D: accelerated; EDX: mask 1/2/4.
 * This single emitter avoids six duplicated code-generation routines. */
r255_emit_inline_count:
    cmp ecx,125
    ja r246_bad
    cmp r9d,127
    ja r246_bad
    BYTE 0x41; BYTE 0xf6; BYTE 0x45; BYTE 0xf8
    BYTE dl
    BYTE 0x75
    mov eax,ecx
    add eax,2
    BYTE al
    call r251_copy_bytes
    BYTE 0xeb
    BYTE r9b
    mov rsi,r8
    mov ecx,r9d
    call r251_copy_bytes
    ret
r251_copy_bytes:
    lea rdi,[rip+outbuf+MAX_OUTPUT]
    mov rax,r15
    add rax,rcx
    cmp rax,rdi
    ja r239_output_capacity
    mov rdi,r15
    rep movsb
    mov r15,rdi
    ret
.L251_emit_bufslice:
    mov dword ptr [rip+r246_type],9
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x41; BYTE 0x8b; BYTE 0x8c; BYTE 0x24
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x41; BYTE 0x8b; BYTE 0x94; BYTE 0x24
    mov eax,[r14+16]
    shl eax,3
    DWORD_EAX
    lea rsi,[rip+r251_buf_slice_bytes]
    mov ecx,r251_buf_slice_end-r251_buf_slice_bytes
    call r251_copy_bytes
    mov dword ptr [rip+r246_type],9
    jmp .L246_emit_store
.L251_emit_buflen:
    mov dword ptr [rip+r246_type],9
    mov edi,[r14+8]
    call r246_load_rax
    lea rsi,[rip+r251_buf_len_bytes]
    mov ecx,r251_buf_len_end-r251_buf_len_bytes
    call r251_copy_bytes
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L251_emit_getc:
    lea rsi,[rip+r251_getc_bytes]
    mov ecx,r251_getc_end-r251_getc_bytes
    call r251_copy_bytes
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L251_emit_div32:
    mov dword ptr [rip+r246_type],1
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x41; BYTE 0x8b; BYTE 0x8c; BYTE 0x24 /* mov ecx,[r12+rhs*8] */
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x85; BYTE 0xc9         /* test ecx,ecx */
    BYTE 0x75; BYTE 5
    call r252_emit_integer_panic_jump
    BYTE 0x3d                    /* cmp eax,INT32_MIN */
    mov eax,0x80000000
    DWORD_EAX
    BYTE 0x75; BYTE 10           /* jne past cmp/ecx/jmp */
    BYTE 0x83; BYTE 0xf9; BYTE 0xff /* cmp ecx,-1 */
    BYTE 0x75; BYTE 5
    call r252_emit_integer_panic_jump
    BYTE 0x99                    /* cdq */
    BYTE 0xf7; BYTE 0xf9         /* idiv ecx */
    cmp r10d,18
    jne .L251_div32_quot
    BYTE 0x89; BYTE 0xd0          /* remainder */
.L251_div32_quot:
    jmp .L246_emit_store
.L251_emit_div64:
    mov dword ptr [rip+r246_type],2
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x49; BYTE 0x8b; BYTE 0x8c; BYTE 0x24 /* mov rcx,[r12+rhs*8] */
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x48; BYTE 0x85; BYTE 0xc9 /* test rcx,rcx */
    BYTE 0x75; BYTE 5
    call r252_emit_integer_panic_jump
    BYTE 0x48; BYTE 0xba        /* movabs rdx,INT64_MIN */
    xor eax,eax
    DWORD_EAX
    mov eax,0x80000000
    DWORD_EAX
    BYTE 0x48; BYTE 0x39; BYTE 0xd0  /* cmp rax,rdx */
    BYTE 0x75; BYTE 11          /* jne past cmp rcx,-1 + trap jump */
    BYTE 0x48; BYTE 0x83; BYTE 0xf9; BYTE 0xff
    BYTE 0x75; BYTE 5
    call r252_emit_integer_panic_jump
    BYTE 0x48; BYTE 0x99        /* cqo */
    BYTE 0x48; BYTE 0xf7; BYTE 0xf9 /* idiv rcx */
    cmp r10d,32
    jne .L251_div64_quot
    BYTE 0x48; BYTE 0x89; BYTE 0xd0
.L251_div64_quot:
    jmp .L246_emit_store
/* R254: signed-off MXCSR fenv lowering in baseline SSE2. All four are
 * effects, not constant-folded; scratch and other MXCSR fields are preserved. */
/* Emit rel32 targeting the shared cold checked-integer exit thunk.
 * Caller already emitted the conditional two-byte Jcc encoding. */
r254_emit_panic_rel32:
    mov eax,[rip+r252_integer_panic_off]
    mov rdx,r15
    lea rcx,[rip+outbuf]
    sub rdx,rcx
    sub eax,edx
    sub eax,4
    DWORD_EAX
    ret

/* i64/u64 <-> f64 conversions; signed 64-bit CVT is baseline SSE2.
 * Conversion traps always target cold thunk 101. */
.L254_emit_i64f64:
    mov dword ptr [rip+r246_type],2
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2a; BYTE 0xc0 /* cvtsi2sd xmm0,rax */
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0 /* movq rax,xmm0 */
    mov dword ptr [rip+r246_type],10
    jmp .L246_emit_store
.L254_emit_trunci64:
    mov dword ptr [rip+r246_type],10
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc0
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2c; BYTE 0xc0 /* cvttsd2si rax,xmm0 */
    BYTE 0x48; BYTE 0xb9  /* movabs rcx, INT64_MIN */
    mov rax,0x8000000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x39; BYTE 0xc8
    BYTE 0x0f; BYTE 0x85
    push r15
    xor eax,eax
    DWORD_EAX
    BYTE 0x48; BYTE 0xb9  /* movabs rcx, (-2^63) f64 bits */
    mov rax,0xc3e0000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc9
    BYTE 0x66; BYTE 0x0f; BYTE 0x2e; BYTE 0xc1
    BYTE 0x0f; BYTE 0x8a     /* jp trap on NaN */
    call r254_emit_panic_rel32
    BYTE 0x0f; BYTE 0x85     /* jne trap on incorrect sentinel */
    call r254_emit_panic_rel32
    pop rcx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    mov dword ptr [rip+r246_type],2
    jmp .L246_emit_store
.L254_emit_u64f64:
    mov dword ptr [rip+r246_type],3
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x48; BYTE 0x85; BYTE 0xc0 /* test rax,rax */
    BYTE 0x0f; BYTE 0x89   /* jns low-u64 */
    push r15
    xor eax,eax
    DWORD_EAX
    BYTE 0x48; BYTE 0x89; BYTE 0xc1 /* high-bit: sticky half */
    BYTE 0x48; BYTE 0x83; BYTE 0xe1; BYTE 1
    BYTE 0x48; BYTE 0xd1; BYTE 0xe8
    BYTE 0x48; BYTE 0x09; BYTE 0xc8
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2a; BYTE 0xc0
    BYTE 0xf2; BYTE 0x0f; BYTE 0x58; BYTE 0xc0 /* addsd xmm0,xmm0 */
    BYTE 0xe9
    push r15
    xor eax,eax
    DWORD_EAX
    mov rcx,[rsp+8]
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2a; BYTE 0xc0
    pop rcx
    pop rdx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0
    mov dword ptr [rip+r246_type],10
    jmp .L246_emit_store
.L254_emit_truncu64:
    mov dword ptr [rip+r246_type],10
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc0
    BYTE 0x66; BYTE 0x0f; BYTE 0xef; BYTE 0xc9 /* pxor xmm1,xmm1 */
    BYTE 0x66; BYTE 0x0f; BYTE 0x2e; BYTE 0xc1 /* ucomisd xmm0,xmm1 */
    BYTE 0x0f; BYTE 0x8a
    call r254_emit_panic_rel32  /* reject NaN */
    BYTE 0x0f; BYTE 0x82
    call r254_emit_panic_rel32  /* reject x < zero; -0 accepted */
    BYTE 0x48; BYTE 0xb9
    mov rax,0x43f0000000000000  /* f64(2^64) */
    mov [r15],rax
    add r15,8
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc9
    BYTE 0x66; BYTE 0x0f; BYTE 0x2e; BYTE 0xc1
    BYTE 0x0f; BYTE 0x83
    call r254_emit_panic_rel32  /* reject x >= 2^64 */
    BYTE 0x48; BYTE 0xb9
    mov rax,0x43e0000000000000 /* f64(2^63) */
    mov [r15],rax
    add r15,8
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc9
    BYTE 0x66; BYTE 0x0f; BYTE 0x2e; BYTE 0xc1
    BYTE 0x0f; BYTE 0x82  /* jb small */
    push r15
    xor eax,eax
    DWORD_EAX
    BYTE 0xf2; BYTE 0x0f; BYTE 0x5c; BYTE 0xc1 /* subsd xmm0,xmm1 */
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2c; BYTE 0xc0
    BYTE 0x48; BYTE 0x0f; BYTE 0xba; BYTE 0xe8; BYTE 63 /* bts rax,63 */
    BYTE 0xe9
    push r15
    xor eax,eax
    DWORD_EAX
    mov rcx,[rsp+8]
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    BYTE 0xf2; BYTE 0x48; BYTE 0x0f; BYTE 0x2c; BYTE 0xc0
    pop rcx
    pop rdx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    mov dword ptr [rip+r246_type],3
    jmp .L246_emit_store

/* R254 IEEE bit-pattern predicates and successor/predecessor.
 * No CPU extensions beyond x86-64-v1 and no FP exception side effects. */
.L254_emit_ieee_classify:
    mov dword ptr [rip+r246_type],10
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x48; BYTE 0xd1; BYTE 0xe0   /* shl rax,1: abs(bits)<<1 */
    cmp r10d,95
    je .L254_emit_iszero
    BYTE 0x48; BYTE 0xb9             /* movabs rcx,minNormal<<1 */
    mov rax,0x0020000000000000
    mov [r15],rax
    add r15,8
    cmp r10d,93
    jne .L254_emit_issubnormal
    BYTE 0x48; BYTE 0x39; BYTE 0xc8 /* cmp rax,rcx */
    BYTE 0x0f; BYTE 0x93; BYTE 0xc2 /* setae dl */
    BYTE 0x48; BYTE 0xb9             /* movabs rcx,inf<<1 */
    mov rax,0xffe0000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x39; BYTE 0xc8
    BYTE 0x0f; BYTE 0x92; BYTE 0xc0 /* setb al */
    jmp .L254_emit_classify_join
.L254_emit_issubnormal:
    BYTE 0x48; BYTE 0x85; BYTE 0xc0
    BYTE 0x0f; BYTE 0x95; BYTE 0xc2 /* setnz dl */
    BYTE 0x48; BYTE 0x39; BYTE 0xc8
    BYTE 0x0f; BYTE 0x92; BYTE 0xc0
.L254_emit_classify_join:
    BYTE 0x20; BYTE 0xd0             /* and al,dl */
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L254_emit_iszero:
    BYTE 0x48; BYTE 0x85; BYTE 0xc0
    BYTE 0x0f; BYTE 0x94; BYTE 0xc0
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L254_emit_totalorder:
    mov dword ptr [rip+r246_type],10
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x49; BYTE 0x8b; BYTE 0x8c; BYTE 0x24 /* mov rcx,[r12+b*8] */
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x49; BYTE 0xb8             /* movabs r8,signbit */
    mov rax,0x8000000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x89; BYTE 0xc2 /* mov rdx,rax */
    BYTE 0x48; BYTE 0xc1; BYTE 0xfa; BYTE 63
    BYTE 0x4c; BYTE 0x09; BYTE 0xc2
    BYTE 0x48; BYTE 0x31; BYTE 0xd0
    BYTE 0x48; BYTE 0x89; BYTE 0xca
    BYTE 0x48; BYTE 0xc1; BYTE 0xfa; BYTE 63
    BYTE 0x4c; BYTE 0x09; BYTE 0xc2
    BYTE 0x48; BYTE 0x31; BYTE 0xd1
    BYTE 0x48; BYTE 0x39; BYTE 0xc8
    BYTE 0x0f; BYTE 0x96; BYTE 0xc0
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L254_emit_nextfloat:
    mov dword ptr [rip+r246_type],10
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x48; BYTE 0x89; BYTE 0xc1 /* mov rcx,rax */
    BYTE 0x48; BYTE 0xd1; BYTE 0xe1 /* shl rcx,1 */
    BYTE 0x48; BYTE 0xba           /* movabs rdx,inf<<1 */
    mov rax,0xffe0000000000000
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x39; BYTE 0xd1 /* cmp rcx,rdx */
    BYTE 0x0f; BYTE 0x87             /* ja skip all on NaN */
    push r15
    xor eax,eax
    DWORD_EAX
    BYTE 0x48; BYTE 0x8d; BYTE 0x50; BYTE 0xff /* lea rdx,[rax-1] */
    BYTE 0x4c; BYTE 0x8d; BYTE 0x40; BYTE 0x01 /* lea r8,[rax+1] */
    BYTE 0x48; BYTE 0x85; BYTE 0xc0
    cmp r10d,90
    jne .L254_emit_nextdown
    BYTE 0x49; BYTE 0x0f; BYTE 0x49; BYTE 0xd0 /* cmovns rdx,r8 */
    BYTE 0x48; BYTE 0x85; BYTE 0xc9
    BYTE 0x41; BYTE 0xb8; BYTE 1; BYTE 0; BYTE 0; BYTE 0
    BYTE 0x49; BYTE 0x0f; BYTE 0x44; BYTE 0xd0
    BYTE 0x49; BYTE 0xb8
    mov rax,0x7ff0000000000000
    mov [r15],rax
    add r15,8
    jmp .L254_next_select
.L254_emit_nextdown:
    BYTE 0x49; BYTE 0x0f; BYTE 0x48; BYTE 0xd0
    BYTE 0x48; BYTE 0x85; BYTE 0xc0
    BYTE 0x49; BYTE 0xb8
    mov rax,0x8000000000000001
    mov [r15],rax
    add r15,8
    BYTE 0x49; BYTE 0x0f; BYTE 0x44; BYTE 0xd0
    BYTE 0x49; BYTE 0xb8
    mov rax,0xfff0000000000000
    mov [r15],rax
    add r15,8
.L254_next_select:
    BYTE 0x4c; BYTE 0x39; BYTE 0xc0
    BYTE 0x48; BYTE 0x0f; BYTE 0x44; BYTE 0xd0
    BYTE 0x48; BYTE 0x89; BYTE 0xd0
    pop rcx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    jmp .L246_emit_store
.L254_emit_f64bitcast:
    /* Both f64/u64 are raw 64-bit slots: preserve all payload/sign bits. */
    mov dword ptr [rip+r246_type],3
    mov edi,[r14+8]
    call r246_load_rax
    jmp .L246_emit_store
.L254_emit_fpgetround:
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 16
    BYTE 0x0f; BYTE 0xae; BYTE 0x1c; BYTE 0x24  /* stmxcsr [rsp] */
    BYTE 0x8b; BYTE 0x04; BYTE 0x24
    BYTE 0xc1; BYTE 0xe8; BYTE 13
    BYTE 0x83; BYTE 0xe0; BYTE 3
    BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 16
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L254_emit_fpsetround:
    mov dword ptr [rip+r246_type],1
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x83; BYTE 0xf8; BYTE 3  /* unsigned >3 includes negative values */
    BYTE 0x76; BYTE 5
    call r252_emit_integer_panic_jump
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 16
    BYTE 0x0f; BYTE 0xae; BYTE 0x1c; BYTE 0x24
    BYTE 0x8b; BYTE 0x0c; BYTE 0x24  /* mov ecx,[rsp] */
    BYTE 0x89; BYTE 0xca            /* mov edx,ecx */
    BYTE 0xc1; BYTE 0xea; BYTE 13
    BYTE 0x83; BYTE 0xe2; BYTE 3
    BYTE 0x81; BYTE 0xe1; mov eax,0xffff9fff; DWORD_EAX
    BYTE 0xc1; BYTE 0xe0; BYTE 13
    BYTE 0x09; BYTE 0xc1
    BYTE 0x89; BYTE 0x0c; BYTE 0x24
    BYTE 0x0f; BYTE 0xae; BYTE 0x14; BYTE 0x24 /* ldmxcsr [rsp] */
    BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 16
    BYTE 0x89; BYTE 0xd0
    jmp .L246_emit_store
.L254_emit_fpflags:
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 16
    BYTE 0x0f; BYTE 0xae; BYTE 0x1c; BYTE 0x24
    BYTE 0x8b; BYTE 0x04; BYTE 0x24
    BYTE 0x83; BYTE 0xe0; BYTE 63
    BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 16
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L254_emit_fpclearflags:
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 16
    BYTE 0x0f; BYTE 0xae; BYTE 0x1c; BYTE 0x24
    BYTE 0x8b; BYTE 0x04; BYTE 0x24
    BYTE 0x89; BYTE 0xc2
    BYTE 0x83; BYTE 0xe2; BYTE 63
    BYTE 0x83; BYTE 0xe0; BYTE 0xc0
    BYTE 0x89; BYTE 0x04; BYTE 0x24
    BYTE 0x0f; BYTE 0xae; BYTE 0x14; BYTE 0x24
    BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 16
    BYTE 0x89; BYTE 0xd0
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L251_emit_sqrt:
    /* Baseline SSE2, preserving MXCSR and IEEE binary64 bits. */
    mov dword ptr [rip+r246_type],10
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc0 /* movq xmm0,rax */
    BYTE 0xf2; BYTE 0x0f; BYTE 0x51; BYTE 0xc0 /* sqrtsd xmm0,xmm0 */
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0 /* movq rax,xmm0 */
    jmp .L246_emit_store
.L251_emit_puts:
    /* One kernel write per literal. Patch PC-relative address after code
     * and immutable text have their final offsets. */
    mov dword ptr [rip+r246_type],1
    BYTE 0x48; BYTE 0x8d; BYTE 0x35  /* lea rsi,[rip+rel32] */
    mov rdx,[rip+r246_fixups]
    mov rax,r15
    lea rcx,[rip+outbuf]
    sub rax,rcx
    mov [rdx+r11*4],eax
    xor eax,eax
    DWORD_EAX
    BYTE 0xbf; mov eax,1; DWORD_EAX  /* stdout */
    BYTE 0xba; mov eax,[r14+8]; DWORD_EAX
    BYTE 0xb8; mov eax,1; DWORD_EAX  /* write */
    BYTE 0x0f; BYTE 0x05
    BYTE 0x83; BYTE 0xf8; BYTE 0xfc /* cmp eax,-EINTR */
    BYTE 0x74; BYTE 0xf4             /* restart write after EINTR */
    jmp .L246_emit_store
.L251_emit_putc:
    mov dword ptr [rip+r246_type],1
    mov edi,[r14+8]
    call r246_load_rax
    BYTE 0x3d; mov eax,255; DWORD_EAX /* strict 0..255 check */
    BYTE 0x76; BYTE 12               /* jbe over exit(101) */
    BYTE 0xbf; mov eax,101; DWORD_EAX
    BYTE 0xb8; mov eax,60; DWORD_EAX
    BYTE 0x0f; BYTE 0x05
    BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 16
    BYTE 0x88; BYTE 0x04; BYTE 0x24 /* mov [rsp],al */
    BYTE 0xbf; mov eax,1; DWORD_EAX
    BYTE 0x48; BYTE 0x89; BYTE 0xe6 /* mov rsi,rsp */
    BYTE 0xba; mov eax,1; DWORD_EAX
    BYTE 0xb8; mov eax,1; DWORD_EAX
    BYTE 0x0f; BYTE 0x05
    BYTE 0x83; BYTE 0xf8; BYTE 0xfc
    BYTE 0x74; BYTE 0xf4
    BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 16
    jmp .L246_emit_store
.L248_emit_fp_i32:
    BYTE 0xf2; BYTE 0x0f; BYTE 0x2a; BYTE 0xc0   /* cvtsi2sd xmm0,eax */
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0
    jmp .L246_emit_store
.L248_emit_fp_binary:
    call r248_emit_xmm_operands
    BYTE 0xf2; BYTE 0x0f
    cmp r10d,44
    jne .L248_fp_not_add
    BYTE 0x58
    jmp .L248_fp_op_done
.L248_fp_not_add:
    cmp r10d,45
    jne .L248_fp_not_sub
    BYTE 0x5c
    jmp .L248_fp_op_done
.L248_fp_not_sub:
    cmp r10d,46
    jne .L248_fp_not_mul
    BYTE 0x59
    jmp .L248_fp_op_done
.L248_fp_not_mul:
    BYTE 0x5e
.L248_fp_op_done:
    BYTE 0xc1
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0
    jmp .L246_emit_store
.L248_emit_fp_compare:
    call r248_emit_xmm_operands
    BYTE 0x66; BYTE 0x0f; BYTE 0x2e; BYTE 0xc1
    BYTE 0x0f; BYTE 0x9b; BYTE 0xc2 /* setnp dl */
    cmp r10d,57
    jne .L248_fp_cmp_lt
    BYTE 0x0f; BYTE 0x94; BYTE 0xc0
    jmp .L248_fp_cmp_done
.L248_fp_cmp_lt:
    cmp r10d,58
    jne .L248_fp_cmp_le
    BYTE 0x0f; BYTE 0x92; BYTE 0xc0
    jmp .L248_fp_cmp_done
.L248_fp_cmp_le:
    BYTE 0x0f; BYTE 0x96; BYTE 0xc0
.L248_fp_cmp_done:
    BYTE 0x20; BYTE 0xd0
    BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
    mov dword ptr [rip+r246_type],1
    jmp .L246_emit_store
.L247_emit_call:

    /* Transfer staged integer arguments into the disjoint callee bank. */
    mov eax,[r14+8]
    shl rax,6
    add rax,[rip+r247_table]
    mov [rip+r247_callee],rax
    xor esi,esi
.L247_emit_arg:
    mov rdx,[rip+r247_callee]
    cmp esi,[rdx+8]
    jae .L247_emit_call_instruction
    /* mov rax,[r12+8*(b+idx)] */
    BYTE 0x49; BYTE 0x8b; BYTE 0x84; BYTE 0x24
    mov eax,[r14+12]
    add eax,esi
    shl eax,3
    DWORD_EAX
    /* mov [r13+8*(callee_base+idx)],rax */
    BYTE 0x49; BYTE 0x89; BYTE 0x85
    mov rdx,[rip+r247_callee]
    mov eax,[rdx+28]
    add eax,esi
    shl eax,3
    DWORD_EAX
    inc esi
    jmp .L247_emit_arg
.L247_emit_call_instruction:
    /* Direct tail-jump for CALL followed by the matching final RET.
     * The callee returns to our caller and no caller-local slot is used. */
    mov dword ptr [rip+r247_tail_call],0
    mov eax,r11d
    add eax,2
    cmp eax,[rip+r246_current_end]
    jne .L247_not_tail
    cmp byte ptr [r14+20],6
    jne .L247_not_tail
    mov eax,[r14+4]
    cmp eax,[r14+24]
    jne .L247_not_tail
    mov dword ptr [rip+r247_tail_call],1
    call r248_emit_epilogue
    BYTE 0xe9                        /* jmp rel32; reuse CALL relocation */
    jmp .L247_call_reloc
.L247_not_tail:
    BYTE 0xe8                        /* call rel32 */
.L247_call_reloc:
    mov rdx,[rip+r246_fixups]
    mov rax,r15
    lea rcx,[rip+outbuf]
    sub rax,rcx
    mov [rdx+r11*4],eax
    xor eax,eax
    DWORD_EAX
    cmp dword ptr [rip+r247_tail_call],0
    jne .L246_emit_advance
    cmp dword ptr [rip+r248_recursive_calls],0
    jne .L248_call_frame_ready
    BYTE 0x4d; BYTE 0x8d; BYTE 0xa5
    mov rdx,[rip+r247_current_fn]
    mov eax,[rdx+28]
    shl eax,3
    DWORD_EAX
.L248_call_frame_ready:
    /* R281: calls define the destination's declared width, not the stale
     * width of the last opcode emitted before the call. In particular,
     * preserving full 64-bit f64/i64/u64 primary results is mandatory even
     * when the preceding argument/branch operation was i32. CAPTURE_PAIR
     * already stores the secondary RDX result at full width. */
    mov edi,[r14+4]
    mov rdx,[rip+r246_tags]
    movzx ecx,byte ptr [rdx+rdi]
    mov [rip+r246_type],ecx
    call r246_store_rax
    jmp .L246_emit_advance
.L246_emit_jump:
    BYTE 0xe9                            /* jmp rel32 */
    jmp .L246_emit_fixup
.L246_emit_branch:
    mov edi,[r14+8]
    mov rdx,[rip+r246_tags]
    movzx ecx,byte ptr [rdx+rdi]
    mov [rip+r246_type],ecx
    call r246_load_rax
    cmp dword ptr [rip+r246_type],1
    jne .L246_test64
    BYTE 0x85; BYTE 0xc0                /* test eax,eax */
    jmp .L246_test_done
.L246_test64:
    BYTE 0x48; BYTE 0x85; BYTE 0xc0   /* test rax,rax */
.L246_test_done:
    BYTE 0x0f; BYTE 0x84               /* jz rel32 */
.L246_emit_fixup:
    mov rdx,[rip+r246_fixups]
    mov rax,r15
    lea rcx,[rip+outbuf]
    sub rax,rcx
    mov [rdx+r11*4],eax
    xor eax,eax
    DWORD_EAX
    jmp .L246_emit_advance
.L246_emit_const:
    /* R263: a checked CONST has no source operands and its immediate is
     * the low 32 bits of its scalar value. Encode a direct memory-immediate
     * store instead of materializing the immediate in RAX and storing it.
     * C7 /0 sign-extends imm32 when REX.W=1, exactly as the old
     * `mov rax,signextended-imm32` code did. Low-width scalar values retain
     * 32-bit writes. Only the value-zero case uses an inexpensive xor idiom.
     * No CPU extension, speculative reads or implicit type conversion. */
    cmp dword ptr [r14+16],0
    jne .L263_const_nonzero
    BYTE 0x31; BYTE 0xc0             /* xor eax,eax */
    jmp .L246_emit_store
.L263_const_nonzero:
    /* Assemble the 4-byte fixed prefix/opcode/address header in one store
     * to keep compiler throughput high on large instruction streams. */
    mov eax,0x2444c741              /* 41 C7 44 24 = dword [r12+disp8] */
    cmp dword ptr [rip+r246_type],1
    je .L263_const_width_set
    cmp dword ptr [rip+r246_type],4
    je .L263_const_width_set
    add eax,8                       /* 49: REX.W+B for 64-bit signext */
.L263_const_width_set:
    mov edi,[r14+4]                 /* checked destination register */
    cmp edi,15
    jbe .L263_const_short
    add eax,0x00400000              /* modrm 44 -> 84 (disp32) */
    mov [r15],eax
    add r15,4
    mov eax,edi
    shl eax,3
    DWORD_EAX
    jmp .L263_const_imm
.L263_const_short:
    mov [r15],eax
    add r15,4
    mov eax,edi
    shl eax,3
    BYTE al
.L263_const_imm:
    mov eax,[r14+16]
    DWORD_EAX
    jmp .L246_emit_advance
.L246_emit_high:
    BYTE 0x48; BYTE 0xb8
    xor eax,eax
    DWORD_EAX
    mov eax,[r14+16]
    DWORD_EAX
.L246_emit_store:
    mov edi,[r14+4]
    call r246_store_rax
    jmp .L246_emit_advance
/* R270: capture RDX before any other generated instruction has a
 * chance to clobber it. Same virtual stack slots as ordinary CALL. */
.L270_emit_capture:
    BYTE 0x49; BYTE 0x89; BYTE 0x94; BYTE 0x24 /* mov [r12+disp32],rdx */
    mov eax,[r14+4]
    shl eax,3
    DWORD_EAX
    jmp .L246_emit_advance
.L270_emit_pair_ret:
    BYTE 0x49; BYTE 0x8b; BYTE 0x94; BYTE 0x24 /* mov rdx,[r12+disp32] */
    mov eax,[r14+8]
    shl eax,3
    DWORD_EAX
    mov edi,[r14+4]
    call r246_load_rax
    call r248_emit_epilogue
    BYTE 0xc3
    jmp .L246_emit_advance
.L246_emit_return:
    call r246_load_rax
    call r248_emit_epilogue
    BYTE 0xc3                         /* ret to caller or process entry */
    jmp .L246_emit_advance
.L246_emit_advance:
    add r14,20
    inc r11d
    cmp r11d,[rip+r246_current_end]
    jne .L246_emit_next
    inc dword ptr [rip+r247_fn_index]
    cmp r11d,[rip+r246_records]
    jae .L246_emit_all_done
    call r247_select_function
    jmp .L246_emit_next
.L246_emit_all_done:
    /* R251: string bytes are appended immediately after code. Record the
     * section file offset BEFORE resolving PC-relative literal addresses. */
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+r251_string_codeoff],eax
    /* Resolve each verified 32-bit record target to the final code offset. */
    /* No relocation opcodes means no record walk and no memory mapping. */
    cmp dword ptr [rip+r264_need_fixups],0
    je .L246_patch_done
    mov r14,[rip+r247_record_start]
    xor r11d,r11d
.L246_patch_next:

    cmp r11d,[rip+r246_records]
    jae .L246_patch_done
    movzx eax,byte ptr [r14]
    cmp eax,5
    je .L247_patch_call
    cmp eax,7
    je .L246_patch_one
    cmp eax,8
    je .L246_patch_one
    cmp eax,42
    jne .L246_patch_advance
    /* The static literal address is file-relative; the RIP-relative
     * displacement reuses the checked rel32 patch mechanism. */
    mov ecx,[rip+r251_string_codeoff]
    add ecx,[r14+16]
    jmp .L247_patch_disp
.L246_patch_one:
    mov eax,[r14+16]
    mov rdx,[rip+r246_offsets]
    mov ecx,[rdx+rax*4]
    jmp .L247_patch_disp
.L247_patch_call:
    mov eax,[r14+8]
    shl rax,6
    add rax,[rip+r247_table]
    mov ecx,[rax+32]
.L247_patch_disp:
    mov rdx,[rip+r246_fixups]
    mov eax,[rdx+r11*4]
    sub ecx,eax
    sub ecx,4
    lea rdx,[rip+outbuf]
    mov [rdx+rax],ecx
.L246_patch_advance:
    add r14,20
    inc r11d
    jmp .L246_patch_next
.L246_patch_done:
    /* Copy immutable text into the RX image; no RW data is allocated by
     * the generated program for source literals. All offsets were checked. */
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+r251_string_codeoff],eax
    mov ecx,[rip+r251_string_size]
    test ecx,ecx
    jz .L251_no_strings
    lea rdx,[r15+rcx]
    lea rax,[rip+outbuf+MAX_OUTPUT]
    cmp rdx,rax
    ja r239_output_capacity
    mov rdi,r15
    mov rsi,[rip+r251_string_data]
    rep movsb
    mov r15,rdi
.L251_no_strings:
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    cmp rax,MAX_OUTPUT
    ja r239_output_capacity
    mov [rip+output_size],eax
    mov [rip+outbuf+64+32],rax         /* p_filesz/p_memsz */
    mov [rip+outbuf+64+40],rax
    jmp r222_publish


/* Hybrid activation-local register frames. All cyclic/backward-call packets
 * get private frames; acyclic forward-only packets keep byte-exact R247
 * codegen. Recursive frames below 4KiB run on a guarded stack; deeper or
 * larger frames spill to mmap/munmap without a fixed large stack. */
r248_emit_xmm_operands:
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc0 /* movq xmm0,rax */
    BYTE 0x49; BYTE 0x8b; BYTE 0x8c; BYTE 0x24 /* mov rcx,[r12+disp32] */
    mov eax,[r14+12]
    shl eax,3
    DWORD_EAX
    BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc9 /* movq xmm1,rcx */
    ret
r248_emit_prologue:
    BYTE 0x41; BYTE 0x54              /* push r12 */
    mov rdx,[rip+r247_current_fn]
    mov eax,[rdx+24]
    shl eax,3
    add eax,15
    and eax,0xfffffff0
    mov [rip+r248_frame_bytes],eax
    cmp eax,4096
    ja .L248_prologue_mmap
    BYTE 0x4c; BYTE 0x89; BYTE 0xf8  /* mov rax,r15 */
    BYTE 0x48; BYTE 0x29; BYTE 0xe0  /* sub rax,rsp */
    BYTE 0x48; BYTE 0x05              /* add rax,aligned-frame */
    mov eax,[rip+r248_frame_bytes]
    DWORD_EAX
    BYTE 0x48; BYTE 0x3d             /* cmp rax,512KiB */
    mov eax,0x80000
    DWORD_EAX
    BYTE 0x77; BYTE 12              /* ja over stack allocation */
    BYTE 0x48; BYTE 0x81; BYTE 0xec  /* sub rsp,imm32 */
    mov eax,[rip+r248_frame_bytes]
    DWORD_EAX
    BYTE 0x49; BYTE 0x89; BYTE 0xe4  /* mov r12,rsp */
    BYTE 0xeb                       /* jmp over mmap allocation */
    mov [rip+r248_skip_patch],r15
    BYTE 0
.L248_prologue_mmap:
    BYTE 0x31; BYTE 0xff
    BYTE 0xbe
    mov eax,[rip+r248_frame_bytes]
    DWORD_EAX
    BYTE 0xba
    mov eax,3
    DWORD_EAX
    BYTE 0x41; BYTE 0xba
    mov eax,0x22
    DWORD_EAX
    BYTE 0x49; BYTE 0xc7; BYTE 0xc0
    mov eax,-1
    DWORD_EAX
    BYTE 0x45; BYTE 0x31; BYTE 0xc9
    BYTE 0xb8
    mov eax,9
    DWORD_EAX
    BYTE 0x0f; BYTE 0x05
    BYTE 0x48; BYTE 0x85; BYTE 0xc0
    BYTE 0x79; BYTE 12
    BYTE 0xbf
    mov eax,101
    DWORD_EAX
    BYTE 0xb8
    mov eax,60
    DWORD_EAX
    BYTE 0x0f; BYTE 0x05
    BYTE 0x49; BYTE 0x89; BYTE 0xc4 /* mov r12,rax */
    mov rdx,[rip+r248_skip_patch]
    test rdx,rdx
    jz .L248_prologue_copy
    mov rax,r15
    sub rax,rdx
    dec eax
    cmp eax,127
    ja r246_bad
    mov byte ptr [rdx],al
    mov qword ptr [rip+r248_skip_patch],0
.L248_prologue_copy:
    xor esi,esi
.L248_copy_next:
    mov rdx,[rip+r247_current_fn]
    cmp esi,[rdx+8]
    jae .L248_prologue_done
    BYTE 0x49; BYTE 0x8b; BYTE 0x85  /* mov rax,[r13+staging-base+8*i] */
    mov eax,[rdx+28]
    add eax,esi
    shl eax,3
    DWORD_EAX
    BYTE 0x49; BYTE 0x89; BYTE 0x84; BYTE 0x24 /* mov [r12+8*i],rax */
    mov eax,esi
    shl eax,3
    DWORD_EAX
    inc esi
    jmp .L248_copy_next
.L248_prologue_done:
    ret

r248_emit_epilogue:
    cmp dword ptr [rip+r248_recursive_calls],0
    je .L248_epilogue_done
    mov rdx,[rip+r247_current_fn]
    mov eax,[rdx+24]
    shl eax,3
    add eax,15
    and eax,0xfffffff0
    mov [rip+r248_frame_bytes],eax
    cmp eax,4096
    ja .L248_epilogue_mmap
    BYTE 0x4c; BYTE 0x39; BYTE 0xe4 /* cmp rsp,r12 */
    BYTE 0x75; BYTE 9                 /* jne mmap cleanup */
    BYTE 0x48; BYTE 0x81; BYTE 0xc4  /* add rsp,aligned size */
    mov eax,[rip+r248_frame_bytes]
    DWORD_EAX
    BYTE 0xeb
    mov [rip+r248_skip_patch],r15
    BYTE 0
.L248_epilogue_mmap:
    BYTE 0x50                       /* push rax */
    BYTE 0x4c; BYTE 0x89; BYTE 0xe7 /* mov rdi,r12 */
    BYTE 0xbe
    mov eax,[rip+r248_frame_bytes]
    DWORD_EAX
    BYTE 0xb8
    mov eax,11
    DWORD_EAX
    BYTE 0x0f; BYTE 0x05
    BYTE 0x58
    mov rdx,[rip+r248_skip_patch]
    test rdx,rdx
    jz .L248_epilogue_restore
    mov rax,r15
    sub rax,rdx
    dec eax
    cmp eax,127
    ja r246_bad
    mov byte ptr [rdx],al
    mov qword ptr [rip+r248_skip_patch],0
.L248_epilogue_restore:
    BYTE 0x41; BYTE 0x5c
.L248_epilogue_done:
    ret

/* Select verified function metadata, used in preflight and code emission.
 * R11 is the absolute record ordinal; metadata pointers retain full width. */
r247_select_function:
    mov eax,[rip+r247_fn_index]
    shl rax,6
    add rax,[rip+r247_table]
    mov [rip+r247_current_fn],rax
    mov ecx,[rax]
    mov [rip+r246_func_first],ecx
    add ecx,[rax+4]
    mov [rip+r246_current_end],ecx
    mov ecx,[rax+24]
    mov [rip+r246_vregs],ecx
    mov rcx,[rax+16]
    mov [rip+r246_tags],rcx
    mov ecx,[rax+12]
    mov [rip+r246_return_tag],ecx
    mov ecx,[rax+28]
    mov rdx,[rip+r247_defined_root]
    add rdx,rcx
    mov [rip+r246_defined],rdx
    mov ecx,[rax+28]
    shl rcx,2
    add rcx,[rip+r248_epoch_root]
    mov [rip+r248_epoch_defined],rcx
    mov ecx,[rax+36]
    mov [rip+r248_prefix_end],ecx
    mov dword ptr [rip+r248_epoch],1
    mov dword ptr [rip+r248_need_reset],0
    mov dword ptr [rip+r246_flow_seen],0
    /* Formal arguments are valid throughout the activation. */
    mov ecx,[rax+8]
    test ecx,ecx
    jz .L247_select_done
    mov rdi,rdx
    mov al,1
    rep stosb
.L247_select_done:
    ret

/* Internal helper: EDI = virtual value ID. Check the typed tag and defined
 * bitmap for sources; return scalar tag in EAX. Preserve r9/r10/r11/r14. */
r246_check_source:
    cmp edi,[rip+r246_vregs]
    jae r246_bad
    mov rdx,[rip+r246_defined]
    cmp byte ptr [rdx+rdi],1
    je r246_check_destination
    mov rdx,[rip+r248_epoch_defined]
    mov ecx,[rip+r248_epoch]
    cmp dword ptr [rdx+rdi*4],ecx
    je r246_check_destination
    /* Slow path: prove that EVERY predecessor path defines this vreg.
     * This is also applied to untrusted IR32 input, not just source builds. */
    call r250_prove_source
    test eax,eax
    jz r246_bad
    jmp r246_check_destination
r246_check_destination:
    cmp edi,[rip+r246_vregs]
    jae r246_bad
    mov rdx,[rip+r246_tags]
    movzx eax,byte ptr [rdx+rdi]
    cmp eax,1
    jb r246_bad
    cmp eax,4
    jbe .L248_dest_tag_ok
    cmp eax,9
    je .L248_dest_tag_ok
    cmp eax,10
    jne r246_bad
.L248_dest_tag_ok:
    ret

/* EDI = full 32-bit ID; uses r12 as generated runtime base. Does not
 * clobber r10 (opcode), r11 (position), r14 (record pointer). */
/* R263: assemble checked base+disp8 (reg IDs 0..15) or disp32
 * memory operations as single 4-byte prefix/opcode/ModRM/SIB writes.
 * This preserves full 32-bit virtual IDs, saves generated ELF bytes, and
 * avoids repeated compiler-side BYTE macro expansions on hot IR chains. */
r246_load_rax:
    mov eax,0x24448b41              /* 41 8B 44 24 */
    cmp dword ptr [rip+r246_type],1
    je .L263_load_bits_done
    cmp dword ptr [rip+r246_type],4
    je .L263_load_bits_done
    add eax,8                       /* 49: mov rax,[r12+d] */
.L263_load_bits_done:
    cmp edi,15
    ja .L263_load_disp32
    mov [r15],eax
    add r15,4
    mov eax,edi
    shl eax,3
    BYTE al
    ret
.L263_load_disp32:
    add eax,0x00400000
    mov [r15],eax
    add r15,4
    mov eax,edi
    shl eax,3
    DWORD_EAX
    ret
r246_store_rax:
    mov eax,0x24448941              /* 41 89 44 24 */
    cmp dword ptr [rip+r246_type],1
    je .L263_store_bits_done
    cmp dword ptr [rip+r246_type],4
    je .L263_store_bits_done
    add eax,8                       /* 49: mov [r12+d],rax */
.L263_store_bits_done:
    cmp edi,15
    ja .L263_store_disp32
    mov [r15],eax
    add r15,4
    mov eax,edi
    shl eax,3
    BYTE al
    ret
.L263_store_disp32:
    add eax,0x00400000
    mov [r15],eax
    add r15,4
    mov eax,edi
    shl eax,3
    DWORD_EAX
    ret
r246_alu_mem:
    cmp dword ptr [rip+r246_type],1
    je .L252_width32_L246_alu64
    cmp dword ptr [rip+r246_type],4
    jne .L246_alu64
.L252_width32_L246_alu64:
    BYTE 0x41
    jmp .L246_alu_opcode
.L246_alu64:
    BYTE 0x49
.L246_alu_opcode:
    cmp r10d,2
    je .L246_add
    cmp r10d,3
    je .L246_sub
    cmp r10d,4
    je .L246_mul
    cmp r10d,19
    je .L246_and
    cmp r10d,26
    je .L246_and
    cmp r10d,20
    je .L246_xor
    cmp r10d,27
    je .L246_xor
    cmp r10d,21
    je .L246_or
    cmp r10d,28
    je .L246_or
    jmp r246_bad
.L246_mul:
    BYTE 0x0f; BYTE 0xaf
    jmp .L246_alu_operand
.L246_and:
    BYTE 0x23
    jmp .L246_alu_operand
.L246_xor:
    BYTE 0x33
    jmp .L246_alu_operand
.L246_or:
    BYTE 0x0b
    jmp .L246_alu_operand
.L246_add:
    BYTE 0x03
    jmp .L246_alu_operand
.L246_sub:
    BYTE 0x2b
.L246_alu_operand:
    cmp edi,15
    ja .L263_alu_disp32
    mov word ptr [r15],0x2444        /* ModRM/SIB for r12+disp8 */
    add r15,2
    mov eax,edi
    shl eax,3
    BYTE al
    ret
.L263_alu_disp32:
    mov word ptr [r15],0x2484        /* ModRM/SIB for r12+disp32 */
    add r15,2
    mov eax,edi
    shl eax,3
    DWORD_EAX
    ret
/* R250 full-CFG definite-assignment proof, deliberately slower only at
 * control-flow joins where the old epoch test cannot prove initialization.
 * Each reverse-reachable path must encounter a definition before the function
 * entry. The reverse graph is built once, on-demand from validated branches.
 * This admits legitimate PHI-lowered joins and rejects read-before-write.
 * No fixed record-count table: 16 bytes per record mapped only when needed.
 * R252 uses u32 visit epochs instead of clearing N bytes on every proof;
 * repeated small joins now only touch the reverse-reachable records. */
r250_prove_source:
    push rbx
    push rdi
    push rsi
    push r8
    push r9
    push r10
    push r11
    push r14
    mov ebx,edi
    cmp dword ptr [rip+r250_ready],1
    je .L250_have_reverse
    /* mmap 16*N bytes; N is u32 and multiplication is 64-bit. */
    xor edi,edi
    mov esi,[rip+r246_records]
    shl rsi,4
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js .L250_proof_bad
    mov [rip+r250_heads],rax
    mov edx,[rip+r246_records]
    lea rsi,[rax+rdx*4]
    mov [rip+r250_next],rsi
    lea rsi,[rsi+rdx*4]
    mov [rip+r250_seen],rsi
    lea rsi,[rsi+rdx*4]
    mov [rip+r250_work],rsi
    /* Reverse branch-edge links. Every branch has one target edge. */
    xor r8d,r8d
    mov rsi,[rip+r247_record_start]
.L250_build_edges:
    cmp r8d,[rip+r246_records]
    jae .L250_build_done
    movzx eax,byte ptr [rsi]
    cmp eax,7
    je .L250_build_one
    cmp eax,8
    jne .L250_build_skip
.L250_build_one:
    mov eax,[rsi+16]
    mov rdx,[rip+r250_heads]
    mov ecx,[rdx+rax*4]
    mov rdx,[rip+r250_next]
    mov [rdx+r8*4],ecx
    mov rdx,[rip+r250_heads]
    lea ecx,[r8+1]
    mov [rdx+rax*4],ecx
.L250_build_skip:
    add rsi,20
    inc r8d
    jmp .L250_build_edges
.L250_build_done:
    mov dword ptr [rip+r250_ready],1
    /* Linux syscall clobbers r11, restore the current checked ordinal. */
    mov r11,[rsp+8]
.L250_have_reverse:
    /* Every proof has its own visit epoch: no O(total records) clearing.
     * On the extremely rare 2^32 wrap, zero and restart at epoch one. */
    inc dword ptr [rip+r250_visit_epoch]
    jnz .L252_visit_epoch_ready
    mov rdi,[rip+r250_seen]
    mov ecx,[rip+r246_records]
    xor eax,eax
    rep stosd
    mov dword ptr [rip+r250_visit_epoch],1
.L252_visit_epoch_ready:
    mov rsi,[rip+r250_work]
    mov [rsi],r11d
    mov rax,[rip+r250_seen]
    mov edx,[rip+r250_visit_epoch]
    mov [rax+r11*4],edx
    mov dword ptr [rip+r250_count],1
.L250_pop:
    mov eax,[rip+r250_count]
    test eax,eax
    jz .L250_proof_ok
    dec eax
    mov [rip+r250_count],eax
    mov rsi,[rip+r250_work]
    mov r9d,[rsi+rax*4]             /* current record */
    /* Sequential edge from previous record unless it terminates control flow. */
    cmp r9d,[rip+r246_func_first]
    je .L250_after_sequential
    lea eax,[r9-1]
    mov rsi,[rip+r247_record_start]
    imul rdx,rax,20
    add rsi,rdx
    movzx ecx,byte ptr [rsi]
    cmp ecx,6
    je .L250_after_sequential
    cmp ecx,110
    je .L250_after_sequential
    cmp ecx,7
    je .L250_after_sequential
    call r250_consider_predecessor
.L250_after_sequential:
    mov rsi,[rip+r250_heads]
    mov r10d,[rsi+r9*4]
.L250_reverse_edges:
    test r10d,r10d
    jz .L250_all_predecessors
    lea eax,[r10-1]
    call r250_consider_predecessor
    mov rsi,[rip+r250_next]
    mov eax,r10d
    dec eax
    mov r10d,[rsi+rax*4]
    jmp .L250_reverse_edges
.L250_all_predecessors:
    /* No incoming edges at function entry -> uninitialized source. */
    cmp r9d,[rip+r246_func_first]
    je .L250_proof_bad
    jmp .L250_pop
.L250_proof_ok:
    mov eax,1
    jmp .L250_proof_exit
.L250_proof_bad:
    xor eax,eax
.L250_proof_exit:
    pop r14
    pop r11
    pop r10
    pop r9
    pop r8
    pop rsi
    pop rdi
    pop rbx
    ret

/* EAX = predecessor record ordinal. r9=visited node, r10=branch link.
 * rbx=target register. Does not mutate loop control r9/r10. */
r250_consider_predecessor:
    mov rdx,[rip+r247_record_start]
    mov esi,eax
    imul rsi,rsi,20
    add rdx,rsi
    movzx ecx,byte ptr [rdx]
    /* All emitting opcodes have destination at +4 except branches/RET. */
    cmp ecx,1
    je .L250_check_def
    cmp ecx,5
    jbe .L250_check_def
    cmp ecx,9
    je .L250_check_def
    cmp ecx,11
    je .L250_check_def
.ifdef KRU_R314_ARRAYS
    cmp ecx,112
    je .L250_check_def
.endif
    cmp ecx,111
    je .L250_check_def
    cmp ecx,38
    je .L250_check_def
    cmp ecx,42
    je .L250_check_def
    cmp ecx,55
    je .L250_check_def
    cmp ecx,61
    je .L250_check_def
    cmp ecx,52
    je .L250_check_def
    cmp ecx,53
    je .L250_check_def
    cmp ecx,54
    je .L250_check_def
    cmp ecx,102
    je .L250_check_def
    cmp ecx,60
    je .L250_check_def
    cmp ecx,66
    je .L250_check_def
    cmp ecx,43
    je .L250_check_def
    cmp ecx,76
    jb .L254_not_fp_convert_def
    cmp ecx,79
    jbe .L250_check_def
.L254_not_fp_convert_def:
    cmp ecx,90
    jb .L254_not_ieee_definition
    cmp ecx,95
    jbe .L250_check_def
.L254_not_ieee_definition:
    cmp ecx,98
    je .L250_check_def
    cmp ecx,99
    je .L250_check_def
    cmp ecx,100
    je .L250_check_def
    cmp ecx,101
    je .L250_check_def
    /* Unary bit-count and leading/trailing-zero definitions must survive
     * predecessor proofs at joins; otherwise valid SSA PHI-lowered merges
     * are incorrectly rejected even when every incoming path defines dst. */
    cmp ecx,80
    je .L250_check_def
    cmp ecx,81
    je .L250_check_def
    cmp ecx,82
    je .L250_check_def
    cmp ecx,83
    je .L250_check_def
    cmp ecx,96
    je .L250_check_def
    cmp ecx,97
    je .L250_check_def
    cmp ecx,17
    je .L250_check_def
    cmp ecx,18
    je .L250_check_def
    cmp ecx,31
    je .L250_check_def
    cmp ecx,32
    je .L250_check_def
    cmp ecx,12
    je .L250_check_def
    cmp ecx,22
    je .L250_check_def
    cmp ecx,23
    je .L250_check_def
    cmp ecx,29
    je .L250_check_def
    cmp ecx,30
    je .L250_check_def
    cmp ecx,34
    je .L250_check_def
    cmp ecx,41
    je .L250_check_def
    cmp ecx,33
    je .L250_check_def
    cmp ecx,35
    je .L250_check_def
    cmp ecx,36
    je .L250_check_def
    cmp ecx,37
    je .L250_check_def
    cmp ecx,39
    je .L250_check_def
    cmp ecx,40
    je .L250_check_def
    cmp ecx,48
    je .L250_check_def
    cmp ecx,49
    je .L250_check_def
    cmp ecx,50
    je .L250_check_def
    cmp ecx,51
    je .L250_check_def
    cmp ecx,24
    je .L250_check_def
    cmp ecx,14
    je .L250_check_def
    cmp ecx,19
    jb .L250_enqueue
    cmp ecx,21
    jbe .L250_check_def
    cmp ecx,25
    jb .L250_enqueue
    cmp ecx,28
    jbe .L250_check_def
    cmp ecx,44
    jb .L250_enqueue
    cmp ecx,47
    jbe .L250_check_def
    cmp ecx,56
    jb .L250_enqueue
    cmp ecx,59
    ja .L250_enqueue
.L250_check_def:
    cmp dword ptr [rdx+4],ebx
    je .L250_consider_done
.L250_enqueue:
    mov rdx,[rip+r250_seen]
    mov esi,[rip+r250_visit_epoch]
    cmp [rdx+rax*4],esi
    je .L250_consider_done
    mov [rdx+rax*4],esi
    mov edx,[rip+r250_count]
    cmp edx,[rip+r246_records]
    jae .L250_consider_done
    mov rsi,[rip+r250_work]
    mov [rsi+rdx*4],eax
    inc edx
    mov [rip+r250_count],edx
.L250_consider_done:
    ret

r246_bad:
    lea rsi,[rip+r246_unsupported]
    mov edx,r246_unsupported_end-r246_unsupported
    jmp fail_with_text
.section .rodata
r246_unsupported: .ascii "kru IR32: unsupported wide operation, malformed packet, or unsafe call/CFG; no executable published\n"
r246_unsupported_end:
.section .bss
.p2align 3
r250_heads: .skip 8
r250_next: .skip 8
r250_seen: .skip 8
r250_work: .skip 8
r250_ready: .skip 4
r250_count: .skip 4
r250_visit_epoch: .skip 4
r252_integer_panic_off: .skip 4
r252_has_checked_int: .skip 4
r252_shared_flags: .skip 4
r255_feature: .skip 4
r255_probe_mask: .skip 4
r256_bulk_vectors: .skip 4
r256_fill_count: .skip 4
r256_copy_count: .skip 4
r256_bulk_shared: .skip 4
r256_fill_helper_off: .skip 4
r256_copy_helper_off: .skip 4
r256_helper_skip_patch: .skip 8
r257_get_count: .skip 4
r257_set_count: .skip 4
r257_buf_shared: .skip 4
r257_may_repeat: .skip 4
r257_get_helper_off: .skip 4
r257_set_helper_off: .skip 4
.p2align 3
r257_helper_skip_patch: .skip 8
r252_bitcount_counts: .skip 24
r252_bitcount_offsets: .skip 24
r252_helper_skip_patch: .skip 8
.p2align 3
r246_force: .skip 4
.p2align 3
r246_defined: .skip 8
r246_tags: .skip 8
r246_records: .skip 4
r246_vregs: .skip 4
r246_type: .skip 4
r246_return_tag: .skip 4
r270_has_pair: .skip 4
r246_flow_seen: .skip 4
.p2align 3
r246_offsets: .skip 8
r246_fixups: .skip 8
r264_need_offsets: .skip 4
r264_need_fixups: .skip 4
.ifdef KRU_R314_ARRAYS
.p2align 3
r314_bounds_trap: .skip 8
.endif
r246_func_first: .skip 4
r246_current_end: .skip 4
.p2align 3
r247_table: .skip 8
r247_current_fn: .skip 8
r247_callee: .skip 8
r247_record_start: .skip 8
r247_input_end: .skip 8
r247_defined_root: .skip 8
r247_functions: .skip 4
r247_fn_index: .skip 4
r247_total_slots: .skip 4
r247_source_wide: .skip 4
r251_string_data: .skip 8
r251_string_size: .skip 4
r251_string_codeoff: .skip 4
r251_has_buffer: .skip 4
r247_tail_call: .skip 4
r248_recursive_calls: .skip 4
r248_frame_bytes: .skip 4
.p2align 3
r248_skip_patch: .skip 8
r248_targets: .skip 8
r248_epoch_root: .skip 8
r248_epoch_defined: .skip 8
r248_epoch: .skip 4
r248_need_reset: .skip 4
r248_prefix_end: .skip 4
