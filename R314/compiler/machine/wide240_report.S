/* R240 opt-in compiler resource accounting.
 * Runs before source names in the input buffer are overwritten by serialized
 * Machine IR. Reports top five functions by record count. This is IR
 * *storage demand*, not a guessed resident-memory figure.
 */
.section .text
r240_report_source:
 cmp dword ptr [rip+r240_report_flag],0
 je .L240_report_return
 cmp dword ptr [rip+r240_report_source_done],0
 jne .L240_report_return
 mov dword ptr [rip+r240_report_source_done],1
 push rbx
 push r12
 push r13
 push r14
 push r15
 lea r15,[rip+r240_top_table]
 xor r12d,r12d
.L240_clear_top:
 mov dword ptr [r15+r12*8],-1
 mov dword ptr [r15+r12*8+4],0
 inc r12d
 cmp r12d,5
 jb .L240_clear_top
 xor r12d,r12d
.L240_scan_function:
 cmp r12d,[rip+ws185_next]
 jae .L240_output_source_summary
 lea rax,[rip+ws185_count]
 mov r13d,[rax+r12*4]
 xor r14d,r14d
.L240_find_rank:
 cmp r14d,5
 jae .L240_next_function
 cmp r13d,[r15+r14*8+4]
 jbe .L240_try_next_rank
 mov ebx,4
.L240_shift_top:
 cmp ebx,r14d
 jbe .L240_insert_top
 mov eax,ebx
 dec eax
 mov rdx,[r15+rax*8]
 mov [r15+rbx*8],rdx
 dec ebx
 jmp .L240_shift_top
.L240_insert_top:
 mov [r15+r14*8],r12d
 mov [r15+r14*8+4],r13d
 jmp .L240_next_function
.L240_try_next_rank:
 inc r14d
 jmp .L240_find_rank
.L240_next_function:
 inc r12d
 jmp .L240_scan_function
.L240_output_source_summary:
 lea rsi,[rip+r240_summary_head]
 mov edx,r240_summary_head_end-r240_summary_head
 call ws_diag_write192
 mov eax,[rip+ws185_next]
 call ws_diag_decimal192
 lea rsi,[rip+r240_summary_rec]
 mov edx,r240_summary_rec_end-r240_summary_rec
 call ws_diag_write192
 mov eax,[rip+ws185_total]
 call ws_diag_decimal192
 lea rsi,[rip+r240_summary_input]
 mov edx,r240_summary_input_end-r240_summary_input
 call ws_diag_write192
 mov eax,[rip+input_size]
 call ws_diag_decimal192
 lea rsi,[rip+r240_summary_blocks]
 mov edx,r240_summary_blocks_end-r240_summary_blocks
 call ws_diag_write192
 mov eax,[rip+r240_snapshot_blocks]
 call ws_diag_decimal192
 lea rsi,[rip+r240_line_end]
 mov edx,r240_line_end_end-r240_line_end
 call ws_diag_write192
 xor r12d,r12d
.L240_print_top:
 cmp r12d,5
 jae .L240_source_report_done
 mov ebx,[r15+r12*8]
 cmp ebx,-1
 je .L240_source_report_done
 lea rsi,[rip+r240_rank_head]
 mov edx,r240_rank_head_end-r240_rank_head
 call ws_diag_write192
 mov eax,ebx
 call ws_diag_decimal192
 lea rsi,[rip+r240_rank_space]
 mov edx,r240_rank_space_end-r240_rank_space
 call ws_diag_write192
 mov eax,ebx
 shl eax,5
 mov r14,qword ptr [rip+ws185_functions]
 add r14,rax
 mov rsi,[r14]
 mov edx,[r14+8]
 /* Report at most 96 bytes of a valid source identifier. */
 cmp edx,96
 jbe .L240_name_short
 mov edx,96
.L240_name_short:
 call ws_diag_write192
 lea rsi,[rip+r240_rank_sep]
 mov edx,r240_rank_sep_end-r240_rank_sep
 call ws_diag_write192
 mov eax,[r15+r12*8+4]
 call ws_diag_decimal192
 lea rsi,[rip+r240_rank_units]
 mov edx,r240_rank_units_end-r240_rank_units
 call ws_diag_write192
 inc r12d
 jmp .L240_print_top
.L240_source_report_done:
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
.L240_report_return:
 ret

/* On source-local or string-pool exhaustion, identify the function being
 * parsed before the normal resource-specific fatal diagnostic. This routine
 * never relies on erased source names after the serializer starts. */
r240_report_offender:
 cmp dword ptr [rip+ws_source_active192],0
 je .L240_offender_done
 mov eax,[rip+ws185_current]
 cmp eax,[rip+ws185_next]
 jae .L240_offender_done
 shl eax,5
 mov r8,qword ptr [rip+ws185_functions]
 add r8,rax
 mov rsi,[r8]
 test rsi,rsi
 jz .L240_offender_done
 mov edx,[r8+8]
 test edx,edx
 jz .L240_offender_done
 cmp edx,96
 jbe .L240_offender_len
 mov edx,96
.L240_offender_len:
 push rsi
 push rdx
 lea rsi,[rip+r240_offender_head]
 mov edx,r240_offender_head_end-r240_offender_head
 call ws_diag_write192
 pop rdx
 pop rsi
 call ws_diag_write192
 lea rsi,[rip+r240_line_end]
 mov edx,r240_line_end_end-r240_line_end
 call ws_diag_write192
.L240_offender_done:
 ret

/* Raw Machine IR has no source function-name table. */
r240_report_raw:
 cmp dword ptr [rip+r240_report_flag],0
 je .L240_raw_done
 cmp dword ptr [rip+r240_report_source_done],0
 jne .L240_raw_done
 lea rsi,[rip+r240_raw_head]
 mov edx,r240_raw_head_end-r240_raw_head
 call ws_diag_write192
 mov eax,[rip+nf]
 call ws_diag_decimal192
 lea rsi,[rip+r240_summary_rec]
 mov edx,r240_summary_rec_end-r240_summary_rec
 call ws_diag_write192
 mov eax,[rip+nr]
 call ws_diag_decimal192
 lea rsi,[rip+r240_line_end]
 mov edx,r240_line_end_end-r240_line_end
 call ws_diag_write192
.L240_raw_done:
 ret

.section .rodata
r240_summary_head: .ascii "kru resources: functions="
r240_summary_head_end:
r240_summary_rec: .ascii " records="
r240_summary_rec_end:
r240_summary_input: .ascii " input-bytes="
r240_summary_input_end:
r240_summary_blocks: .ascii " source-blocks="
r240_summary_blocks_end:
r240_line_end: .ascii "\n"
r240_line_end_end:
r240_rank_head: .ascii "  function #"
r240_rank_head_end:
r240_rank_space: .ascii " "
r240_rank_space_end:
r240_rank_sep: .ascii ": "
r240_rank_sep_end:
r240_rank_units: .ascii " records\n"
r240_rank_units_end:
r240_raw_head: .ascii "kru resources (raw IR): functions="
r240_raw_head_end:

.section .rodata
r240_offender_head: .ascii "kru resource limit reached while compiling function "
r240_offender_head_end:
