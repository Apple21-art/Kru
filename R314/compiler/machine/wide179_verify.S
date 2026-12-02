/* Definite assignment over reachable basic blocks, with per-record CFG
 * retained for the SSA constructor and its independent dominance audit.
 * rbx = function, r8d/r9d = record range. Preserves rbx, r8, r9, r12, r15. */
.section .text
wide179_verify_current:
 mov eax,r9d
 sub eax,r8d
 cmp eax,32767
 ja fail_bad
 mov [rip+v179_len],eax
 /* Allocate exactly the bitset width required by the current function's
  * dense, validated virtual-value set; one 64-bit word minimum. */
 mov eax,[rip+slot_count]
 add eax,63
 shr eax,6
 test eax,eax
 jnz .L211_words_valid
 mov eax,1
.L211_words_valid:
 mov [rip+v179_row_words],eax
 shl eax,3
 mov [rip+v179_row_bytes],eax
 /* Reset CFG rows. */
 lea rdi,[rip+v179_reach]
 xor eax,eax
 mov ecx,[rip+v179_len]
 rep stosb
 /* Derive two outgoing edges for each record, local within function. */
 xor r10d,r10d
.v_build_succ:
 cmp r10d,[rip+v179_len]
 jae .v_reach_start
 mov eax,r8d
 add eax,r10d
 call rec_address
 mov r14,rax
 movzx edx,byte ptr [r14]
 mov word ptr [rip+v179_succ_single],65535
 mov word ptr [rip+v179_succ_second],65535
 /* R221: DVE-deleted records are semantic no-ops in the emitted CFG.
  * Preserve their ordinal as a fallthrough bridge for branch targets. */
 cmp dword ptr [rip+v221_post_mode],0
 je .L221_live_successor
 lea rsi,[rip+o182_dead]
 lea eax,[r8+r10]
 cmp byte ptr [rsi+rax],0
 je .L221_live_successor
 mov eax,r10d
 inc eax
 cmp eax,[rip+v179_len]
 jae .v_succ_save
 mov word ptr [rip+v179_succ_single],ax
 jmp .v_succ_save
.L221_live_successor:
 cmp edx,6
 je .v_succ_save
 cmp edx,7
 je .v_jump
 cmp edx,8
 je .v_branch
 mov eax,r10d
 inc eax
 cmp eax,[rip+v179_len]
 jae .v_succ_save
 mov word ptr [rip+v179_succ_single],ax
 jmp .v_succ_save
.v_jump:
 mov eax,[r14+7]
 sub eax,r8d
 mov word ptr [rip+v179_succ_single],ax
 jmp .v_succ_save
.v_branch:
 mov eax,[r14+7]
 sub eax,r8d
 mov word ptr [rip+v179_succ_single],ax
 mov eax,r10d
 inc eax
 cmp eax,[rip+v179_len]
 jae .v_succ_save
 mov word ptr [rip+v179_succ_second],ax
.v_succ_save:
 lea rsi,[rip+v179_succ_a]
 mov ax,word ptr [rip+v179_succ_single]
 mov [rsi+r10*2],ax
 lea rsi,[rip+v179_succ_b]
 mov ax,word ptr [rip+v179_succ_second]
 mov [rsi+r10*2],ax
 inc r10d
 jmp .v_build_succ
.v_reach_start:
 /* R211: forward CFG reachability via a bounded FIFO rather than repeated
  * full-function sweeps. Every reachable record is enqueued at most once. */
 lea rdi,[rip+v179_pending]
 xor eax,eax
 mov ecx,[rip+v179_len]
 rep stosb
 mov dword ptr [rip+v179_work_head],0
 mov dword ptr [rip+v179_work_tail],0
 mov dword ptr [rip+v179_work_count],0
 mov byte ptr [rip+v179_reach],1
 xor edi,edi
 call v179_queue_push
.v_reach_loop:
 cmp dword ptr [rip+v179_work_count],0
 je .v_build_preds
 mov eax,[rip+v179_work_head]
 lea rsi,[rip+v179_queue]
 movzx r10d,word ptr [rsi+rax*2]
 inc eax
 cmp eax,[rip+v179_len]
 jb .L211_reach_head_valid
 xor eax,eax
.L211_reach_head_valid:
 mov [rip+v179_work_head],eax
 dec dword ptr [rip+v179_work_count]
 lea rsi,[rip+v179_pending]
 mov byte ptr [rsi+r10],0
 lea rsi,[rip+v179_succ_a]
 movzx edi,word ptr [rsi+r10*2]
 call v179_mark_reached
 lea rsi,[rip+v179_succ_b]
 movzx edi,word ptr [rsi+r10*2]
 call v179_mark_reached
 jmp .v_reach_loop
.v_build_preds:
 /* Sparse predecessor adjacency: two outgoing edges per record,
  * arbitrarily high fan-in without a fixed 512-predecessor row. */
 lea rdi,[rip+v179_pred_head]
 mov ecx,[rip+v179_len]
 mov ax,65535
 rep stosw
 mov dword ptr [rip+v179_pred_used],0
 xor r10d,r10d
.v_pred_loop:
 cmp r10d,[rip+v179_len]
 jae .v_init
 lea rsi,[rip+v179_reach]
 cmp byte ptr [rsi+r10],0
 je .v_pred_next
 lea rsi,[rip+v179_succ_a]
 movzx edi,word ptr [rsi+r10*2]
 mov esi,r10d
 call v179_append_pred
 lea rsi,[rip+v179_succ_b]
 movzx edi,word ptr [rsi+r10*2]
 mov esi,r10d
 call v179_append_pred
.v_pred_next:
 inc r10d
 jmp .v_pred_loop
.v_init:
 call v229_make_blocks
 push r13
 push r15
 xor r13d,r13d
 cmp dword ptr [rip+v229_block_count],1
 je .v_check_block
 call v179_reserve_rows
 mov rdi,[rip+v179_out]
 mov ecx,[rip+v229_block_count]
 imul ecx,[rip+v179_row_bytes]
 mov al,255
 rep stosb
 /* The reachability queue has drained. Seed one slot per block. */
 mov dword ptr [rip+v179_work_head],0
 mov dword ptr [rip+v179_work_tail],0
 xor r10d,r10d
.v_seed_blocks:
 cmp r10d,[rip+v229_block_count]
 jae .v_block_work
 mov edi,r10d
 call v179_queue_push
 inc r10d
 jmp .v_seed_blocks
.v_block_work:
 cmp dword ptr [rip+v179_work_count],0
 je .v_check_block
 mov eax,[rip+v179_work_head]
 lea rsi,[rip+v179_queue]
 movzx r13d,word ptr [rsi+rax*2]
 inc eax
 cmp eax,[rip+v179_len]
 jb .v_block_queue_head
 xor eax,eax
.v_block_queue_head:
 mov [rip+v179_work_head],eax
 dec dword ptr [rip+v179_work_count]
 lea rsi,[rip+v179_pending]
 mov byte ptr [rsi+r13],0
 call v229_meet_block
 lea rsi,[rip+v229_block_start]
 movzx r10d,word ptr [rsi+r13*2]
 lea rsi,[rip+v229_block_end]
 movzx r15d,word ptr [rsi+r13*2]
.v_apply_defs:
 mov eax,r8d
 add eax,r10d
 call rec_address
 mov r14,rax
 call v229_transfer
 inc r10d
 cmp r10d,r15d
 jb .v_apply_defs
 mov eax,r13d
 imul eax,[rip+v179_row_bytes]
 mov rdi,[rip+v179_out]
 add rdi,rax
 lea rsi,[rip+v179_scratch]
 mov ecx,[rip+v179_row_words]
 push rdi
 repe cmpsq
 pop rdi
 je .v_block_work
 lea rsi,[rip+v179_scratch]
 mov ecx,[rip+v179_row_words]
 rep movsq
 dec r15d
 lea rsi,[rip+v179_succ_a]
 movzx edi,word ptr [rsi+r15*2]
 call v229_queue_block
 lea rsi,[rip+v179_succ_b]
 movzx edi,word ptr [rsi+r15*2]
 call v229_queue_block
 jmp .v_block_work
.v_check_block:
 cmp r13d,[rip+v229_block_count]
 jae .v_done
 call v229_meet_block
 lea rsi,[rip+v229_block_start]
 movzx r10d,word ptr [rsi+r13*2]
 lea rsi,[rip+v229_block_end]
 movzx r15d,word ptr [rsi+r13*2]
.v_check_loop:
 mov eax,r8d
 add eax,r10d
 call rec_address
 mov r14,rax
 movzx edx,byte ptr [r14]
 cmp dword ptr [rip+v221_post_mode],0
 je .L221_live_use
 lea rsi,[rip+o182_dead]
 lea eax,[r8+r10]
 cmp byte ptr [rsi+rax],0
 jne .v_skip_transfer
.L221_live_use:
 cmp edx,1
 je .v_check_next
 cmp edx,10
 je .v_check_next
 cmp edx,25
 je .v_check_next
 cmp edx,7
 je .v_check_next
 cmp edx,6
 je .v_use_dst
 cmp edx,8
 je .v_use_a
 cmp edx,5
 je .v_use_call
 cmp edx,103
 je .v_use_syscall218
 cmp edx,104
 je .v_use_three189
 cmp edx,105
 je .v_use_three189
 cmp edx,11
 je .v_use_a
 cmp edx,61
 je .v_use_a
 cmp edx,38
 je .v_use_a
 cmp edx,42
 je .v_check_next
 cmp edx,43
 je .v_check_next
 cmp edx,52
 je .v_use_a
 cmp edx,53
 je .v_use_pair189
 cmp edx,54
 je .v_use_three189
 cmp edx,60
 je .v_use_a
 cmp edx,62
 je .v_use_pair189
 cmp edx,63
 je .v_use_pair189
 cmp edx,64
 je .v_use_three189
 cmp edx,65
 je .v_use_three189
 cmp edx,66
 je .v_use_three189
 cmp edx,67
 je .v_use_a
 cmp edx,68
 je .v_use_a
 cmp edx,69
 je .v_use_pair189
 cmp edx,70
 je .v_use_three189
 cmp edx,71
 je .v_use_three189
 cmp edx,72
 je .v_use_three189
 cmp edx,73
 je .v_use_three189
 cmp edx,74
 je .v_use_pair189
 cmp edx,75
 je .v_use_pair189
 cmp edx,76
 je .v_use_a
 cmp edx,77
 je .v_use_a
 cmp edx,78
 je .v_use_a
 cmp edx,79
 je .v_use_a
 cmp edx,80
 je .v_use_a
 cmp edx,81
 je .v_use_a
 cmp edx,82
 je .v_use_a
 cmp edx,83
 je .v_use_a
 cmp edx,84
 jb .v_old207
 cmp edx,88
 jbe .v_use_a
 cmp edx,90
 je .v_use_a
 cmp edx,91
 je .v_use_a
 cmp edx,93
 je .v_use_a
 cmp edx,94
 je .v_use_a
 cmp edx,95
 je .v_use_a
 cmp edx,96
 je .v_use_a
 cmp edx,97
 je .v_use_a
 cmp edx,99
 je .v_use_a
 cmp edx,98
 je .v_check_next
 cmp edx,100
 je .v_check_next
 cmp edx,101
 je .v_check_next
 cmp edx,102
 je .v_use_a
.v_old207:
 cmp edx,55
 je .v_use_a
 cmp edx,56
 je .v_use_a
 /* Two operands for all other accepted operations. */
 jmp .v_use_pair189
.v_use_three189:
 movzx edi,word ptr [r14+7]
 call v179_check_defined
.v_use_pair189:
 movzx edi,word ptr [r14+5]
 call v179_check_defined
.v_use_a:
 movzx edi,word ptr [r14+3]
 call v179_check_defined
 jmp .v_check_next
.v_use_dst:
 movzx edi,word ptr [r14+1]
 call v179_check_defined
 jmp .v_check_next
.v_use_call:
 xor r11d,r11d
.v_call_loop:
 cmp r11d,[r14+7]
 jae .v_check_next
 movzx eax,word ptr [r14+5]
 mov edx,r11d
 push r10
 call r228_arg_value
 pop r10
 mov edi,eax
 call v179_check_defined
 inc r11d
 jmp .v_call_loop
.v_use_syscall218:
 xor r11d,r11d
.L218_syscheck:
 movzx edx,word ptr [r14+5]
 inc edx
 cmp r11d,edx
 jae .v_check_next
 movzx eax,word ptr [r14+3]
 mov edx,r11d
 push r10
 call r228_arg_value
 pop r10
 mov edi,eax
 call v179_check_defined
 inc r11d
 jmp .L218_syscheck
.v_check_next:
 call v229_transfer
.v_skip_transfer:
 inc r10d
 cmp r10d,r15d
 jb .v_check_loop
 inc r13d
 jmp .v_check_block
.v_done:
 pop r15
 pop r13
 ret

/* Coalesce consecutive records with a single connecting edge. Kept apart
 * from analysis so SSA can use the same block partition. Duplicate edges
 * from one predecessor do not introduce a new logical predecessor. */
v229_make_blocks:
 xor r10d,r10d
 xor r11d,r11d
 lea rdi,[rip+v229_block_of]
.v229_partition:
 cmp r10d,[rip+v179_len]
 jae .v229_partition_done
 lea rsi,[rip+v179_reach]
 cmp byte ptr [rsi+r10],0
 je .v229_no_block
 test r10d,r10d
 jz .v229_new_block
 lea rsi,[rip+v179_pred_head]
 movzx ecx,word ptr [rsi+r10*2]
 lea edx,[r10-1]
.v229_check_preds:
 cmp ecx,65535
 je .v229_check_succ
 lea rsi,[rip+v179_pred_from]
 cmp [rsi+rcx*2],dx
 jne .v229_new_block
 lea rsi,[rip+v179_pred_next]
 movzx ecx,word ptr [rsi+rcx*2]
 jmp .v229_check_preds
.v229_check_succ:
 cmp word ptr [rdi+rdx*2],65535
 je .v229_new_block
 lea rsi,[rip+v179_succ_a]
 cmp [rsi+rdx*2],r10w
 jne .v229_new_block
 lea rsi,[rip+v179_succ_b]
 movzx eax,word ptr [rsi+rdx*2]
 cmp eax,65535
 je .v229_extend
 cmp eax,r10d
 je .v229_extend
.v229_new_block:
 lea rsi,[rip+v229_block_start]
 mov [rsi+r11*2],r10w
 inc r11d
.v229_extend:
 lea eax,[r11-1]
 mov [rdi+r10*2],ax
 lea rsi,[rip+v229_block_end]
 lea edx,[r10+1]
 mov [rsi+rax*2],dx
 jmp .v229_partition_next
.v229_no_block:
 mov word ptr [rdi+r10*2],65535
.v229_partition_next:
 inc r10d
 jmp .v229_partition
.v229_partition_done:
 mov [rip+v229_block_count],r11d
 ret

/* Entry facts are the intersection of predecessor exit rows. Function
 * entry starts with ABI parameters, including on a backedge to record zero
 * because all transfer functions only add assignments. */
v229_meet_block:
 lea rdi,[rip+v179_scratch]
 mov ecx,[rip+v179_row_bytes]
 xor eax,eax
 test r13d,r13d
 jnz .v229_meet_preds
 rep stosb
 xor r11d,r11d
.v229_param:
 lea rsi,[rip+argcount]
 cmp r11d,[rsi+rbx*4]
 jae .v229_meet_done
 mov edi,r11d
 call v179_slot_of
 lea rdi,[rip+v179_scratch]
 bts qword ptr [rdi],rax
 inc r11d
 jmp .v229_param
.v229_meet_preds:
 mov al,255
 rep stosb
 lea rsi,[rip+v229_block_start]
 movzx eax,word ptr [rsi+r13*2]
 lea rsi,[rip+v179_pred_head]
 movzx r11d,word ptr [rsi+rax*2]
 lea rdi,[rip+v179_scratch]
.v229_pred:
 cmp r11d,65535
 je .v229_meet_done
 lea rsi,[rip+v179_pred_from]
 movzx edx,word ptr [rsi+r11*2]
 lea rsi,[rip+v229_block_of]
 movzx edx,word ptr [rsi+rdx*2]
 imul edx,[rip+v179_row_bytes]
 mov rsi,[rip+v179_out]
 add rsi,rdx
 xor ecx,ecx
.v229_merge_word:
 mov rax,[rsi+rcx*8]
 and [rdi+rcx*8],rax
 inc ecx
 cmp ecx,[rip+v179_row_words]
 jb .v229_merge_word
 lea rsi,[rip+v179_pred_next]
 movzx r11d,word ptr [rsi+r11*2]
 jmp .v229_pred
.v229_meet_done:
 ret

/* r14 record, r10 local index. Update the current row. */
v229_transfer:
 cmp dword ptr [rip+v221_post_mode],0
 je .v229_real_def
 lea rsi,[rip+o182_dead]
 lea eax,[r8+r10]
 cmp byte ptr [rsi+rax],0
 jne .v229_transfer_done
.v229_real_def:
 movzx eax,byte ptr [r14]
 sub eax,6
 cmp eax,2
 jbe .v229_transfer_done
 movzx edi,word ptr [r14+1]
 call v179_slot_of
 lea rsi,[rip+v179_scratch]
 bts qword ptr [rsi],rax
.v229_transfer_done:
 ret

v229_queue_block:
 cmp edi,65535
 je .v229_queue_done
 lea rsi,[rip+v229_block_of]
 movzx edi,word ptr [rsi+rdi*2]
 jmp v179_queue_push
.v229_queue_done:
 ret


/* Reachable-bit transfer; edi = successor local index or 65535. */
v179_mark_reached:
 cmp edi,65535
 je .v_mark_ret
 lea rsi,[rip+v179_reach]
 cmp byte ptr [rsi+rdi],0
 jne .v_mark_ret
 mov byte ptr [rsi+rdi],1
 call v179_queue_push
.v_mark_ret:
 ret
/* Append a predecessor to a per-record linked list. A u16 index is
 * sufficient because <= 2*32767 reachable edges exist per function. */
v179_append_pred:
 cmp edi,65535
 je .v_append_ret
 mov eax,[rip+v179_pred_used]
 cmp eax,32767*2
 jae fail_bad
 lea rdx,[rip+v179_pred_from]
 mov word ptr [rdx+rax*2],si
 lea rdx,[rip+v179_pred_head]
 movzx ecx,word ptr [rdx+rdi*2]
 lea rdx,[rip+v179_pred_next]
 mov word ptr [rdx+rax*2],cx
 lea rdx,[rip+v179_pred_head]
 mov word ptr [rdx+rdi*2],ax
 inc dword ptr [rip+v179_pred_used]
.v_append_ret:
 ret
/* Map wide ID edi to dense slot index in eax. */
v179_slot_of:
 lea rsi,[rip+slot_value]
 movzx eax,word ptr [rsi+rdi*2]
 ret
/* Reject use of any unassigned register along a reachable path. */
v179_check_defined:
 call v179_slot_of
 lea rsi,[rip+v179_scratch]
 bt qword ptr [rsi],rax
 jnc fail_bad
 ret


/* One exit row per block. Entry states are reconstructed on demand. */
v179_reserve_rows:
 mov esi,[rip+v229_block_count]
 imul esi,[rip+v179_row_bytes]
 cmp rsi,[rip+v179_alloc_bytes]
 jbe .L211_rows_ready
 push r8
 push r9
 mov [rip+v179_new_bytes],rsi
 xor edi,edi
 mov edx,3
 mov r10d,0x22
 mov r8,-1
 xor r9d,r9d
 mov eax,9
 syscall
 test rax,rax
 js fail_bad
 mov [rip+v179_new_ptr],rax
 mov rdi,[rip+v179_out]
 test rdi,rdi
 jz .L211_rows_first
 mov rsi,[rip+v179_alloc_bytes]
 mov eax,11
 syscall
 test eax,eax
 jne fail_bad
.L211_rows_first:
 mov rax,[rip+v179_new_ptr]
 mov [rip+v179_out],rax
 mov rax,[rip+v179_new_bytes]
 mov [rip+v179_alloc_bytes],rax
 pop r9
 pop r8
.L211_rows_ready:
 ret

/* EDI: reachable successor index, or 65535 sentinel. All other native
 * caller state needed by the analysis loop is preserved. */
v179_queue_push:
 cmp edi,65535
 je .L211_enqueue_done
 cmp edi,[rip+v179_len]
 jae fail_bad
 lea rsi,[rip+v179_pending]
 cmp byte ptr [rsi+rdi],0
 jne .L211_enqueue_done
 mov byte ptr [rsi+rdi],1
 mov eax,[rip+v179_work_count]
 cmp eax,[rip+v179_len]
 jae fail_bad
 inc eax
 mov [rip+v179_work_count],eax
 mov eax,[rip+v179_work_tail]
 lea rsi,[rip+v179_queue]
 mov word ptr [rsi+rax*2],di
 inc eax
 cmp eax,[rip+v179_len]
 jb .L211_tail_valid
 xor eax,eax
.L211_tail_valid:
 mov [rip+v179_work_tail],eax
.L211_enqueue_done:
 ret

.section .bss
.p2align 4
v221_post_mode: .skip 4
v179_len: .skip 4
v179_succ_single: .skip 2
v179_succ_second: .skip 2
v179_succ_a: .skip 32767*2
v179_succ_b: .skip 32767*2
v179_reach: .skip 32767+1
v179_pred_used: .skip 4
v179_pred_head: .skip (32767+1)*2
v179_pred_next: .skip 32767*4
v179_pred_from: .skip 32767*4
v179_out: .skip 8                /* mmap OUT arena base */
v179_row_words: .skip 4
v179_row_bytes: .skip 4
v179_queue: .skip 32768*2
v179_pending: .skip 32768
v179_work_head: .skip 4
v179_work_tail: .skip 4
v179_work_count: .skip 4
v179_alloc_bytes: .skip 8
v179_new_bytes: .skip 8
v179_new_ptr: .skip 8
v179_scratch: .skip 4096
v229_block_count: .skip 4
v229_block_of: .skip 32768*2
v229_block_start: .skip 32768*2
v229_block_end: .skip 32768*2
