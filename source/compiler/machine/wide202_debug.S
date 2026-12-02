/* Kru R202: opt-in, freestanding native ELF64 debug metadata.
 * No helper executable, libc, linker, DWARF library, or runtime change.
 * Compiles source positions to a DWARF v2 .debug_line program and creates
 * ELF .symtab function labels (source names or ordinal raw-Machine names).
 * --debug is deliberately opt-in: the ordinary executable stays byte-for-byte
 * identical to the non-debug codegen path except for compiler changes.
 */
.section .text
/* EDI ordinal, RBX source identifier, ECX length. Preserve ALL incoming regs. */
dbg202_capture_name:
    cmp dword ptr [rip+dbg202_enabled],0
    je .Ldbg202_capture_name_done
    push rax
    push rdi
    push rsi
    push rcx
    mov eax,edi
    shl eax,7
    lea rdi,[rip+dbg202_fn_names]
    add rdi,rax
    mov rsi,rbx
    rep movsb
    mov byte ptr [rdi],0
    pop rcx
    pop rsi
    pop rdi
    pop rax
.Ldbg202_capture_name_done:
    ret

/* ws_emit calls after writing a record; ECX is local record index. */
dbg202_capture_line:
    cmp dword ptr [rip+dbg202_enabled],0
    je .Ldbg202_capture_line_done
    cmp dword ptr [rip+dbg202_source],0
    je .Ldbg202_capture_line_done
    push rdx
    mov r10,[rip+ws_cur]
    mov r11,[rip+dbg202_scanned]
    test r11,r11
    jz .Ldbg202_capture_line_reset
    cmp r10,r11
    jae .Ldbg202_capture_line_scan
.Ldbg202_capture_line_reset:
    mov r11,[rip+ws_source_begin192]
    mov dword ptr [rip+dbg202_scanline],1
.Ldbg202_capture_line_scan:
    cmp r11,r10
    jae .Ldbg202_capture_line_save
    cmp byte ptr [r11],10
    jne .Ldbg202_capture_line_next
    inc dword ptr [rip+dbg202_scanline]
.Ldbg202_capture_line_next:
    inc r11
    jmp .Ldbg202_capture_line_scan
.Ldbg202_capture_line_save:
    mov [rip+dbg202_scanned],r11
    mov edx,[rip+dbg202_scanline]
    lea r11,[rip+dbg202_local_lines]
    mov [r11+rcx*4],edx
    pop rdx
.Ldbg202_capture_line_done:
    ret

/* Save per-function local record lines into concatenated module record order.
 * Preserve RAX/EDX, still used by ws185_compile_one for record copying. */
dbg202_commit_lines:
    cmp dword ptr [rip+dbg202_enabled],0
    je .Ldbg202_commit_lines_done
    push rax
    push rdx
    push rcx
    push rdi
    push rsi
    mov eax,[rip+ws185_current]
    lea rsi,[rip+ws185_first]
    mov eax,[rsi+rax*4]
    lea rdi,[rip+dbg202_lines]
    lea rdi,[rdi+rax*4]
    lea rsi,[rip+dbg202_local_lines]
    mov ecx,[rip+ws_nrec]
    rep movsd
    pop rsi
    pop rdi
    pop rcx
    pop rdx
    pop rax
.Ldbg202_commit_lines_done:
    ret

/* R15 is output cursor; metadata MUST NOT overflow the 8 MiB output arena. */
dbg202_room:
    lea rax,[rip+outbuf+MAX_OUTPUT-1024]
    cmp r15,rax
    jae fail_bad
    ret
/* Copy a NUL-terminated compiler-memory string, including its NUL. */
dbg202_putz:
.Ldbg202_putz_z:
    lea rax,[rip+outbuf+MAX_OUTPUT-1024]
    cmp r15,rax
    jae fail_bad
    mov al,[rsi]
    mov [r15],al
    inc r15
    inc rsi
    test al,al
    jne .Ldbg202_putz_z
    ret
/* unsigned LEB128 of RAX */
dbg202_uleb:
.Ldbg202_uleb_u:
    mov rdx,rax
    and dl,0x7f
    shr rax,7
    test rax,rax
    je .Ldbg202_uleb_last
    or dl,0x80
    mov [r15],dl
    inc r15
    jmp .Ldbg202_uleb_u
.Ldbg202_uleb_last:
    mov [r15],dl
    inc r15
    ret
/* signed LEB128 of RAX */
dbg202_sleb:
.Ldbg202_sleb_s:
    mov rdx,rax
    and edx,127
    sar rax,7
    test dl,64
    jnz .Ldbg202_sleb_negative
    test rax,rax
    jz .Ldbg202_sleb_last
    jmp .Ldbg202_sleb_more
.Ldbg202_sleb_negative:
    cmp rax,-1
    je .Ldbg202_sleb_last
.Ldbg202_sleb_more:
    or dl,128
    mov [r15],dl
    inc r15
    jmp .Ldbg202_sleb_s
.Ldbg202_sleb_last:
    mov [r15],dl
    inc r15
    ret

/* Append current function's fallback identifier 'fn_#' for raw packets. */
dbg202_fallback_name:
    call dbg202_room
    BYTE 'f'; BYTE 'n'; BYTE '_'
    /* R12D is ordinal (0..255); convert with up to three decimal digits. */
    mov eax,r12d
    lea rdi,[rip+dbg202_digits+16]
    mov ecx,10
.Ldbg202_fallback_name_digit:
    xor edx,edx
    div ecx
    dec rdi
    add dl,'0'
    mov [rdi],dl
    test eax,eax
    jne .Ldbg202_fallback_name_digit
.Ldbg202_fallback_name_copy:
    lea rsi,[rip+dbg202_digits+16]
    cmp rdi,rsi
    jae .Ldbg202_fallback_name_end
    mov al,[rdi]
    mov [r15],al
    inc r15
    inc rdi
    jmp .Ldbg202_fallback_name_copy
.Ldbg202_fallback_name_end:
    BYTE 0
    ret

/* Basic ELF64 symbol entry: (RDX name offset, RCX VMA, R8 size).
 * All generated symbols are global functions in section index 1. */
dbg202_symbol:
    call dbg202_room
    mov dword ptr [r15],edx
    mov byte ptr [r15+4],0x12
    mov byte ptr [r15+5],0
    mov word ptr [r15+6],1
    mov qword ptr [r15+8],rcx
    mov qword ptr [r15+16],r8
    add r15,24
    ret

/* Emits DWARF v2 line table with source line observations from ws_emit.
 * No .debug_info yet: standard tools can inspect rows with readelf
 * --debug-dump=decodedline; gdb may require compile-unit DIEs for full UI. */
dbg202_line:
    call dbg202_room
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+dbg202_lineoff],eax
    mov dword ptr [r15],0     /* DWARF unit_length, patched */
    add r15,4
    mov word ptr [r15],2      /* DWARF line program version 2 */
    add r15,2
    mov [rip+dbg202_hdrlen_ptr],r15
    mov dword ptr [r15],0
    add r15,4
    BYTE 1                   /* minimum_instruction_length */
    BYTE 1                   /* default_is_stmt */
    BYTE 0xfb                /* line_base = -5 */
    BYTE 14                  /* line_range */
    BYTE 13                  /* opcode_base */
    /* Standard opcode argument counts, opcodes 1..12. */
    BYTE 0; BYTE 1; BYTE 1; BYTE 1; BYTE 1; BYTE 0
    BYTE 0; BYTE 0; BYTE 1; BYTE 0; BYTE 0; BYTE 1
    BYTE 0                    /* include_directories terminator */
    mov rsi,[rip+inpath]      /* file_names[0] */
    call dbg202_putz
    BYTE 0; BYTE 0; BYTE 0    /* directory index, mtime, size ULEBs */
    BYTE 0                    /* file_names terminator */
    mov rax,r15
    mov rdx,[rip+dbg202_hdrlen_ptr]
    sub rax,rdx
    sub eax,4
    mov [rdx],eax
    /* Set initial address to first generated instruction in the ELF. */
    BYTE 0; BYTE 9; BYTE 2
    mov qword ptr [r15],0x100
    add r15,8
    mov r13d,0x100            /* current address */
    mov r14d,1                /* current line */
    xor r12d,r12d            /* record index */
    xor r8d,r8d             /* source function ordinal */
.Ldbg202_line_rows:

    cmp dword ptr [rip+dbg202_source],0
    je .Ldbg202_line_end_sequence
    cmp r12d,[rip+nr]
    jae .Ldbg202_line_end_sequence
    /* A function's prologue must resolve to the function's own first line,
     * not a preceding function's last expression. */
    cmp r8d,[rip+nf]
    jae .Ldbg202_line_record_row
    lea rsi,[rip+first_rec]
    cmp r12d,[rsi+r8*4]
    jne .Ldbg202_line_record_row
    lea rsi,[rip+dbg202_lines]
    mov edx,[rsi+r12*4]
    test edx,edx
    jz .Ldbg202_line_next_function
    lea rsi,[rip+fn_codeoff]
    mov ecx,[rsi+r8*4]
    call dbg202_room
    mov eax,ecx
    sub eax,r13d
    mov r13d,ecx
    test eax,eax
    jz .Ldbg202_line_prologue_line
    push rdx
    BYTE 2
    call dbg202_uleb
    pop rdx
.Ldbg202_line_prologue_line:
    mov eax,edx
    sub eax,r14d
    mov r14d,edx
    test eax,eax
    jz .Ldbg202_line_prologue_copy
    push rax
    BYTE 3
    pop rax
    movsxd rax,eax
    call dbg202_sleb
.Ldbg202_line_prologue_copy:
    BYTE 1
.Ldbg202_line_next_function:
    inc r8d
.Ldbg202_line_record_row:
    lea rsi,[rip+dbg202_lines]
    mov edx,[rsi+r12*4]
    test edx,edx
    jz .Ldbg202_line_next
    lea rsi,[rip+rec_codeoff]
    mov ecx,[rsi+r12*4]
    cmp ecx,r13d
    jb .Ldbg202_line_next
    call dbg202_room
    /* DW_LNS_advance_pc unsigned-address-delta */
    mov eax,ecx
    sub eax,r13d
    mov r13d,ecx
    test eax,eax
    jz .Ldbg202_line_line
    push rdx
    BYTE 2
    call dbg202_uleb
    pop rdx
.Ldbg202_line_line:
    /* DW_LNS_advance_line accepts signed movement across functions. */
    mov eax,edx
    sub eax,r14d
    mov r14d,edx
    test eax,eax
    jz .Ldbg202_line_copy
    push rax
    BYTE 3
    pop rax
    movsxd rax,eax
    call dbg202_sleb
.Ldbg202_line_copy:
    BYTE 1                   /* DW_LNS_copy */
.Ldbg202_line_next:
    inc r12d
    jmp .Ldbg202_line_rows
.Ldbg202_line_end_sequence:
    BYTE 0; BYTE 1; BYTE 1    /* DW_LNE_end_sequence */
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    sub eax,[rip+dbg202_lineoff]
    mov [rip+dbg202_linesz],eax
    mov ecx,[rip+dbg202_lineoff]
    lea rdx,[rip+outbuf]
    add rdx,rcx
    sub eax,4
    mov [rdx],eax
    ret

/* A CU and function DIEs make the DWARF line program debugger-addressable. */
dbg202_info:
    call dbg202_room
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+dbg202_infooff],eax
    mov dword ptr [r15],0  /* unit_length */
    add r15,4
    mov word ptr [r15],2  /* DWARF v2 */
    add r15,2
    mov dword ptr [r15],0 /* abbreviation table offset */
    add r15,4
    BYTE 8                /* pointer size */
    BYTE 1                /* compile-unit DIE abbrev 1 */
    mov dword ptr [r15],0 /* DW_AT_stmt_list offset 0 */
    add r15,4
    mov rsi,[rip+inpath]
    call dbg202_putz
    mov qword ptr [r15],0x100
    add r15,8
    mov eax,[rip+dbg202_rx_end]
    mov qword ptr [r15],rax
    add r15,8
    mov word ptr [r15],0x8000  /* DW_LANG_lo_user, Kru */
    add r15,2
    /* R203: create canonical DWARF base types once per compilation unit.
     * No external symbols, runtime loads, or newly executable sections. */
    call dbg203_base_types
    xor r12d,r12d
.Ldbg202_info_functions:
    cmp r12d,[rip+nf]
    jae .Ldbg202_info_done_children
    call dbg202_room
    BYTE 2                     /* subprogram DIE abbrev 2 */
    lea rsi,[rip+dbg202_fn_names]
    mov eax,r12d
    shl eax,7
    add rsi,rax
    cmp byte ptr [rsi],0
    je .Ldbg202_info_fallback
    call dbg202_putz
    jmp .Ldbg202_info_name_written
.Ldbg202_info_fallback:
    call dbg202_fallback_name
.Ldbg202_info_name_written:
    lea rsi,[rip+fn_codeoff]
    mov eax,[rsi+r12*4]
    mov qword ptr [r15],rax
    add r15,8
    mov eax,r12d
    inc eax
    cmp eax,[rip+nf]
    jae .Ldbg202_info_final_end
    mov eax,[rsi+rax*4]
    jmp .Ldbg202_info_write_end
.Ldbg202_info_final_end:
    mov eax,[rip+string_codeoff]
.Ldbg202_info_write_end:
    mov qword ptr [r15],rax
    add r15,8
    BYTE 1               /* DW_AT_external = true */
    lea rsi,[rip+ret_tag]
    movzx edi,byte ptr [rsi+r12]
    call dbg203_type_ref
    /* R204 retains source-level parameter spelling before source packets
     * overwrite input. Raw Machine input falls back to synthetic arg_N.
     * R205 adds exact post-prologue RBP-relative locations for the pinned
     * formal value slots in --debug builds. */
    xor r13d,r13d
.Ldbg203_params:
    lea rsi,[rip+argcount]
    cmp r13d,[rsi+r12*4]
    jae .Ldbg203_params_done
    BYTE 4                     /* DW_TAG_formal_parameter */
    call dbg204_param_name
    lea rsi,[rip+tagptr]
    mov rsi,[rsi+r12*8]
    movzx edi,byte ptr [rsi+r13]
    call dbg203_type_ref
    call r205_emit_debug_formal_location
    inc r13d
    jmp .Ldbg203_params
.Ldbg203_params_done:
    call dbg206_emit_function_locals
    BYTE 0                     /* end of subprogram children */
    inc r12d
    jmp .Ldbg202_info_functions
.Ldbg202_info_done_children:
    BYTE 0               /* end of CU children */
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    sub eax,[rip+dbg202_infooff]
    mov [rip+dbg202_infosz],eax
    mov ecx,[rip+dbg202_infooff]
    lea rdx,[rip+outbuf]
    add rdx,rcx
    sub eax,4
    mov [rdx],eax
    ret

/* The two DWARF abbrev records are immutable and reused by each emission. */
dbg202_abbrev:
    call dbg202_room
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+dbg202_abbrevoff],eax
    lea rsi,[rip+dbg202_abbrev_data]
    mov ecx,dbg202_abbrev_end-dbg202_abbrev_data
    mov rdi,r15
    rep movsb
    mov r15,rdi
    mov dword ptr [rip+dbg202_abbrevsz],dbg202_abbrev_end-dbg202_abbrev_data
    ret

/* Call once after all patch records have been resolved. */
dbg202_emit:
    call dbg202_room
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    cmp dword ptr [rip+r204_feature],0
    je .L204_dbg_text_valid
    mov eax,[rip+r204_text_end]
.L204_dbg_text_valid:
    mov [rip+dbg202_rx_end],eax

    /* String table: all source names are retained in separate BSS until now. */
    mov [rip+dbg202_stroff],eax
    BYTE 0
    mov eax,1
    mov [rip+dbg202_start_nameoff],eax
    lea rsi,[rip+dbg202_start_name]
    call dbg202_putz
    xor r12d,r12d
.Ldbg202_emit_names:
    cmp r12d,[rip+nf]
    jae .Ldbg202_emit_names_done
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    sub eax,[rip+dbg202_stroff]
    lea rsi,[rip+dbg202_nameoffs]
    mov [rsi+r12*4],eax
    lea rsi,[rip+dbg202_fn_names]
    mov eax,r12d
    shl eax,7
    add rsi,rax
    cmp byte ptr [rsi],0
    je .Ldbg202_emit_fallback
    call dbg202_putz
    jmp .Ldbg202_emit_next_name
.Ldbg202_emit_fallback:
    call dbg202_fallback_name
.Ldbg202_emit_next_name:
    inc r12d
    jmp .Ldbg202_emit_names
.Ldbg202_emit_names_done:
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    sub eax,[rip+dbg202_stroff]
    mov [rip+dbg202_strsz],eax

    /* 8-byte aligned ELF64 symbol table (null, _start, function symbols). */
    call dbg202_align8
    call dbg202_room
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+dbg202_symoff],eax
    xor eax,eax
    mov qword ptr [r15],rax
    mov qword ptr [r15+8],rax
    mov qword ptr [r15+16],rax
    add r15,24
    mov edx,[rip+dbg202_start_nameoff]
    mov ecx,0x100
    lea rsi,[rip+fn_codeoff]
    mov r8d,[rsi]
    sub r8d,0x100
    call dbg202_symbol
    xor r12d,r12d
.Ldbg202_emit_symbols:
    cmp r12d,[rip+nf]
    jae .Ldbg202_emit_symbols_done
    lea rsi,[rip+dbg202_nameoffs]
    mov edx,[rsi+r12*4]
    lea rsi,[rip+fn_codeoff]
    mov ecx,[rsi+r12*4]
    mov eax,r12d
    inc eax
    cmp eax,[rip+nf]
    jae .Ldbg202_emit_last_symbol
    mov r8d,[rsi+rax*4]
    jmp .Ldbg202_emit_have_end
.Ldbg202_emit_last_symbol:
    mov r8d,[rip+string_codeoff]
.Ldbg202_emit_have_end:
    sub r8d,ecx
    call dbg202_symbol
    inc r12d
    jmp .Ldbg202_emit_symbols
.Ldbg202_emit_symbols_done:
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    sub eax,[rip+dbg202_symoff]
    mov [rip+dbg202_symsz],eax

    /* Debug sections are not part of the loadable image. */
    call dbg202_line
    call dbg202_info
    call dbg202_abbrev
    call dbg206_frame
    call dbg202_room

    /* Section-name string table follows the line data. */
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov [rip+dbg202_shstroff],eax
    lea rsi,[rip+dbg202_shstr]
    mov ecx,dbg202_shstr_end-dbg202_shstr
    mov rdi,r15
    rep movsb
    mov r15,rdi
    mov dword ptr [rip+dbg202_shstrsz],dbg202_shstr_end-dbg202_shstr
    call dbg202_align8
    call dbg202_room

    /* Seven ELF64 section headers, including section 0. */
    mov rbx,r15
    mov rax,rbx
    lea rdx,[rip+outbuf]
    sub rax,rdx
    mov qword ptr [rip+outbuf+40],rax  /* e_shoff */
    mov word ptr [rip+outbuf+58],64    /* e_shentsize */
    mov word ptr [rip+outbuf+60],10    /* e_shnum */
    mov word ptr [rip+outbuf+62],5     /* e_shstrndx */
    mov ecx,80
    xor eax,eax
    mov rdi,r15
    rep stosq
    mov r15,rdi
    /* .text = emitted instructions, exclusive of inline immutable strings. */
    mov dword ptr [rbx+64+0],1
    mov dword ptr [rbx+64+4],1
    mov qword ptr [rbx+64+8],6
    mov qword ptr [rbx+64+16],0x100
    mov qword ptr [rbx+64+24],0x100
    mov eax,[rip+string_codeoff]
    sub eax,0x100
    mov qword ptr [rbx+64+32],rax
    mov qword ptr [rbx+64+48],16
    /* .rodata inline string pool (may have length zero). */
    mov dword ptr [rbx+128+0],7
    mov dword ptr [rbx+128+4],1
    mov qword ptr [rbx+128+8],2
    mov eax,[rip+string_codeoff]
    mov qword ptr [rbx+128+16],rax
    mov qword ptr [rbx+128+24],rax
    mov eax,[rip+string_size]
    mov qword ptr [rbx+128+32],rax
    mov qword ptr [rbx+128+48],1
    /* .symtab (local null entry, all other entries global). */
    mov dword ptr [rbx+192+0],15
    mov dword ptr [rbx+192+4],2
    mov eax,[rip+dbg202_symoff]
    mov qword ptr [rbx+192+24],rax
    mov eax,[rip+dbg202_symsz]
    mov qword ptr [rbx+192+32],rax
    mov dword ptr [rbx+192+40],4
    mov dword ptr [rbx+192+44],1
    mov qword ptr [rbx+192+48],8
    mov qword ptr [rbx+192+56],24
    /* .strtab */
    mov dword ptr [rbx+256+0],23
    mov dword ptr [rbx+256+4],3
    mov eax,[rip+dbg202_stroff]
    mov qword ptr [rbx+256+24],rax
    mov eax,[rip+dbg202_strsz]
    mov qword ptr [rbx+256+32],rax
    mov qword ptr [rbx+256+48],1
    /* .shstrtab */
    mov dword ptr [rbx+320+0],31
    mov dword ptr [rbx+320+4],3
    mov eax,[rip+dbg202_shstroff]
    mov qword ptr [rbx+320+24],rax
    mov eax,[rip+dbg202_shstrsz]
    mov qword ptr [rbx+320+32],rax
    mov qword ptr [rbx+320+48],1
    /* .debug_line: unallocated, so stripped metadata doesn't load at runtime. */
    mov dword ptr [rbx+384+0],41
    mov dword ptr [rbx+384+4],1
    mov eax,[rip+dbg202_lineoff]
    mov qword ptr [rbx+384+24],rax
    mov eax,[rip+dbg202_linesz]
    mov qword ptr [rbx+384+32],rax
    mov qword ptr [rbx+384+48],1
    /* .debug_info */
    mov dword ptr [rbx+448+0],dbg202_shinfo_name-dbg202_shstr
    mov dword ptr [rbx+448+4],1
    mov eax,[rip+dbg202_infooff]
    mov qword ptr [rbx+448+24],rax
    mov eax,[rip+dbg202_infosz]
    mov qword ptr [rbx+448+32],rax
    mov qword ptr [rbx+448+48],1
    /* .debug_abbrev */
    mov dword ptr [rbx+512+0],dbg202_shabbrev_name-dbg202_shstr
    mov dword ptr [rbx+512+4],1
    mov eax,[rip+dbg202_abbrevoff]
    mov qword ptr [rbx+512+24],rax
    mov eax,[rip+dbg202_abbrevsz]
    mov qword ptr [rbx+512+32],rax
    mov qword ptr [rbx+512+48],1
    /* .debug_frame: unallocated DWARF CIE+FDE data for stack unwinding. */
    mov dword ptr [rbx+576+0],dbg206_shframe_name-dbg202_shstr
    mov dword ptr [rbx+576+4],1
    mov eax,[rip+dbg206_frameoff]
    mov qword ptr [rbx+576+24],rax
    mov eax,[rip+dbg206_framesz]
    mov qword ptr [rbx+576+32],rax
    mov qword ptr [rbx+576+48],8
    ret

dbg202_align8:
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    and eax,7
    jz .Ldbg202_align8_done
    mov edx,8
    sub edx,eax
.Ldbg202_align8_fill:
    BYTE 0
    dec edx
    jne .Ldbg202_align8_fill
.Ldbg202_align8_done:
    ret

/* DWARF v2 base type DIEs and type references, indexed by Machine tag.
 * DW_AT_type ref4 is measured from the first byte of the CU, inclusive of
 * its length field. The type DIEs precede all function DIEs in the CU. */
dbg203_base_types:
    mov r12d,1
.L203_type_next:
    cmp r12d,11
    jae .L203_type_done
    call dbg202_room
    mov rax,r15
    lea rdx,[rip+outbuf]
    sub rax,rdx
    sub eax,[rip+dbg202_infooff]
    lea rsi,[rip+dbg203_type_offsets]
    mov [rsi+r12*4],eax
    BYTE 3                      /* DW_TAG_base_type */
    lea rsi,[rip+dbg203_names]
    mov eax,r12d
    dec eax
    shl eax,4
    add rsi,rax
    call dbg202_putz
    lea rsi,[rip+dbg203_size]
    mov al,[rsi+r12]
    mov [r15],al
    inc r15
    lea rsi,[rip+dbg203_encoding]
    mov al,[rsi+r12]
    mov [r15],al
    inc r15
    inc r12d
    jmp .L203_type_next
.L203_type_done:
    ret

/* EDI is verified type tag 1..10. */
dbg203_type_ref:
    cmp edi,1
    jb fail_bad
    cmp edi,10
    ja fail_bad
    lea rsi,[rip+dbg203_type_offsets]
    mov eax,[rsi+rdi*4]
    mov [r15],eax
    add r15,4
    ret
/* Print synthetic arg_0 .. arg_15 based on formal ordinal R13D. */
dbg203_param_name:
    BYTE 'a'; BYTE 'r'; BYTE 'g'; BYTE '_'
    mov eax,r13d
    cmp eax,10
    jb .L203_one_digit
    BYTE '1'
    sub eax,10
.L203_one_digit:
    add eax,'0'
    mov [r15],al
    inc r15
    BYTE 0
    ret

.section .rodata
dbg203_names:
  .asciz "i32"; .zero 12
  .asciz "i64"; .zero 12
  .asciz "u64"; .zero 12
  .asciz "u32"; .zero 12
  .asciz "u8"; .zero 13
  .asciz "u16"; .zero 12
  .asciz "i8"; .zero 13
  .asciz "i16"; .zero 12
  .asciz "buffer_handle"; .zero 2
  .asciz "f64"; .zero 12
dbg203_size: .byte 0,4,8,8,4,1,2,1,2,8,8
dbg203_encoding: .byte 0,5,5,7,7,7,7,5,5,1,4
dbg202_start_name: .asciz "_start"
dbg202_shstr: .ascii "\0.text\0.rodata\0.symtab\0.strtab\0.shstrtab\0.debug_line\0"
dbg202_shinfo_name: .asciz ".debug_info"
dbg202_shabbrev_name: .asciz ".debug_abbrev"
dbg206_shframe_name: .asciz ".debug_frame"
dbg202_shstr_end:
/* DWARF abbreviation records (CU, subprogram, end of list). */
dbg202_abbrev_data:
 .byte 1,0x11,1              /* DW_TAG_compile_unit, children */
 .byte 0x10,0x06             /* stmt_list, data4 */
 .byte 0x03,0x08             /* name, string */
 .byte 0x11,0x01             /* low_pc, address */
 .byte 0x12,0x01             /* high_pc, address */
 .byte 0x13,0x05             /* language, data2 */
 .byte 0,0
 .byte 2,0x2e,1              /* DW_TAG_subprogram with formal children */
 .byte 0x03,0x08             /* name, string */
 .byte 0x11,0x01             /* low_pc, address */
 .byte 0x12,0x01             /* high_pc, address */
 .byte 0x3f,0x0c             /* external, flag */
 .byte 0x49,0x13             /* type, ref4 */
 .byte 0,0
 .byte 3,0x24,0              /* DW_TAG_base_type, no children */
 .byte 0x03,0x08             /* name, string */
 .byte 0x0b,0x0b             /* byte_size, data1 */
 .byte 0x3e,0x0b             /* encoding, data1 */
 .byte 0,0
 .byte 4,0x05,0              /* DW_TAG_formal_parameter */
 .byte 0x03,0x08             /* synthetic arg_N name */
 .byte 0x49,0x13             /* type, ref4 */
 .byte 0x02,0x0a             /* location, block1 (RBP+SLEB) */
 .byte 0,0
 .byte 5,0x0b,1              /* DW_TAG_lexical_block, children */
 .byte 0x11,0x01             /* low_pc, address */
 .byte 0x12,0x01             /* high_pc, address */
 .byte 0,0
 .byte 6,0x34,0             /* DW_TAG_variable, no children */
 .byte 0x03,0x08             /* name, string */
 .byte 0x49,0x13             /* type, ref4 */
 .byte 0x02,0x0a             /* location, block1 */
 .byte 0,0
 .byte 0                    /* abbrev terminator */
dbg202_abbrev_end:
.section .bss
.p2align 4
dbg202_enabled: .skip 4
dbg202_source: .skip 4
dbg202_scanline: .skip 4
dbg202_scanned: .skip 8
dbg202_local_lines: .skip 32767*4
dbg202_lines: .skip 262144
dbg203_type_offsets: .skip 44
dbg202_fn_names: .skip KRU_MAX_FUNCTIONS*128
dbg202_nameoffs: .skip KRU_MAX_FUNCTIONS*4
dbg202_digits: .skip 16
dbg202_rx_end: .skip 4
dbg202_stroff: .skip 4
dbg202_strsz: .skip 4
dbg202_symoff: .skip 4
dbg202_symsz: .skip 4
dbg202_start_nameoff: .skip 4
dbg202_hdrlen_ptr: .skip 8
dbg202_lineoff: .skip 4
dbg202_linesz: .skip 4
dbg202_shstroff: .skip 4
dbg202_shstrsz: .skip 4
dbg202_infooff: .skip 4
dbg202_infosz: .skip 4
dbg202_abbrevoff: .skip 4
dbg202_abbrevsz: .skip 4
