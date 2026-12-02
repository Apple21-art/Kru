/* Verified value/effect SSA -> typed Machine IR, including CFG joins.
 * Values normally use distinct registers. Coalesced versions share a home
 * when they describe the same original mutable slot. Remaining copies belong to incoming
 * edges. Explicit branches get a stub only when their taken edge has copies.
 * Call/syscall operands are re-staged from SSA IDs in ABI order.
 *
 * r12 remains the verified input packet until all functions are lowered.
 * outbuf is available until ELF emission; its first MiB holds the new
 * directory and records, followed by the new type and string trailers.
 */
.equ R228_VALUES, 32768
.equ R228_ENTRY_EDGE, R228_VALUES*2
.equ R228_MAP, 0                         /* SSA node -> vreg+1, u32 */
.equ R228_TARGET, R228_MAP+(R223_MAX_NODES+1)*4 /* old local record -> new global */
.equ R228_BRANCH, R228_TARGET+R228_VALUES*4     /* taken branch needing stub */
.equ R228_HEAD, R228_BRANCH+R228_VALUES*4       /* edge -> copy list head, u32 */
.equ R228_COPIES, R228_HEAD+(R228_ENTRY_EDGE+1)*4
.equ R228_PENDING, R228_COPIES+(R223_MAX_EDGES+1)*8 /* dst -> copy ID */
.equ R228_READERS, R228_PENDING+R228_VALUES*4     /* outstanding reads by vreg */
.equ R228_QUEUE, R228_READERS+R228_VALUES*2       /* ready copy IDs */
.equ R228_WORK, R228_QUEUE+R228_VALUES*4           /* SSA liveness worklist */
.equ R229_HOME, R228_WORK+(R223_MAX_NODES+1)*4
.equ R229_HOME_SIZE, 65536*2
.equ R228_ARENA, (R229_HOME+R229_HOME_SIZE+4095)&-4096

.section .text
r228_lower_fn:
 /* R244: the memoized SSA keys reserve distinct 64-bit bit ranges for
  * record, register, entry/exit namespace, and function epoch. Multi-block
  * functions can use the widened 32767-record lowering path. Capacity and
  * verification failures remain fatal or use the source retry. */
 mov eax,[rip+r223_fn_len]
 cmp eax,32767
 ja r228_capacity
 push rbp
 push r13
 push r14
 push r15
 push r8
 push r9
 cmp qword ptr [rip+r228_arena],0
 jne .L228_start_function
 xor edi,edi
 mov esi,R228_ARENA
 mov edx,3
 mov r10d,0x22
 mov r8,-1
 xor r9d,r9d
 mov eax,9
 syscall
 test rax,rax
 js fail_bad
 mov [rip+r228_arena],rax
 lea rax,[rax+R228_WORK]
 mov [rip+r228_live_queue],rax
 lea rax,[rip+outbuf+1048576+16]
 mov [rip+r228_type_end],rax
.L228_start_function:
 call r228_optimize_fn
 mov eax,[rip+r228_records]
 mov [rip+r228_first],eax
 mov dword ptr [rip+r228_regs],0
 mov dword ptr [rip+r228_copies],0
 lea rdi,[rip+r228_temp]
 mov ecx,11
 xor eax,eax
 rep stosd
 mov rdi,[rip+r228_arena]
 lea rdi,[rdi+R228_HEAD]
 mov ecx,[rip+r223_fn_len]
 add ecx,ecx
 rep stosd
 mov r10,[rip+r228_arena]
 mov dword ptr [r10+R228_HEAD+R228_ENTRY_EDGE*4],0
 lea rdi,[r10+R228_BRANCH]
 mov ecx,[rip+r223_fn_len]
 mov eax,-1
 rep stosd

 /* Reserve ABI formals first by using the verified directory order. */
 mov rdi,[rip+r228_type_end]
 add rdi,19
 mov [rip+r228_tags],rdi
 mov eax,ebx
 shl eax,4
 lea r10,[rip+r223_dirs]
 mov r13d,[r10+rax+8]
 mov ebp,[r10+rax+12]
 add ebp,r13d
 call r229_mark_phi_homes
.L228_allocate_values:
 cmp r13d,ebp
 jae .L228_collect_phis
 imul rax,r13,24
 add rax,[rip+r223_nodes_ptr]
 mov r14,rax
 test byte ptr [r14+3],2
 jz .L228_next_value
 cmp word ptr [r14+4],65535
 je .L228_next_value
 mov r10,[rip+r228_arena]
 movzx edx,word ptr [r14+4]
 movzx eax,word ptr [r10+rdx*2+R229_HOME]
 cmp eax,65535
 je .L229_make_home
 test eax,eax
 jnz .L229_map_value
 movzx edi,byte ptr [r14+2]
 call r228_alloc
 jmp .L229_check_abi
.L229_make_home:
 movzx edi,byte ptr [r14+2]
 call r228_alloc
 mov r10,[rip+r228_arena]
 movzx edx,word ptr [r14+4]
 lea ecx,[rax+1]
 mov [r10+rdx*2+R229_HOME],cx
.L229_check_abi:
 cmp byte ptr [r14],1
 jne .L228_map_value
 cmp ax,word ptr [r14+4]
 jne fail_bad
.L228_map_value:
 inc eax
.L229_map_value:
 mov r10,[rip+r228_arena]
 mov [r10+r13*4+R228_MAP],eax
.L228_next_value:
 inc r13d
 jmp .L228_allocate_values

.L228_collect_phis:
 mov eax,ebx
 shl eax,4
 lea r10,[rip+r223_dirs]
 mov r13d,[r10+rax+8]
.L228_phi_loop:
 cmp r13d,ebp
 jae .L228_emit_main
 imul rax,r13,24
 add rax,[rip+r223_nodes_ptr]
 mov r14,rax
 cmp byte ptr [r14],3
 jne .L228_next_phi
 test byte ptr [r14+3],2
 jz .L228_next_phi
 cmp word ptr [r14+4],65535
 je .L228_next_phi      /* sequencing and memory PHIs have no runtime values */
 mov eax,r13d
 call r228_value
 mov r15d,eax
 mov ecx,[r14+12]
.L228_phi_input:
 test ecx,ecx
 jz .L228_next_phi
 imul rax,rcx,12
 add rax,[rip+r223_edges_ptr]
 mov ecx,[rax+8]
 mov edx,[rax+4]         /* predecessor record or synthetic entry */
 mov eax,[rax]
 imul r11,rax,24
 add r11,[rip+r223_nodes_ptr]
 mov si,[r14+4]
 cmp si,[r11+4]
 jne fail_bad
 call r228_value
 cmp eax,r15d
 je .L228_phi_input
 cmp edx,-1
 je .L228_entry_input
 sub edx,[rip+r223_fn_first]
 mov esi,[r14+8]
 sub esi,[rip+r223_fn_first]
 lea r11,[rip+v179_succ_a]
 cmp si,[r11+rdx*2]
 je .L228_edge_a
 lea r11,[rip+v179_succ_b]
 cmp si,[r11+rdx*2]
 jne fail_bad
 lea edx,[rdx*2+1]
 jmp .L228_add_copy
.L228_edge_a:
 add edx,edx
 jmp .L228_add_copy
.L228_entry_input:
 mov edx,R228_ENTRY_EDGE
.L228_add_copy:
 mov r10,[rip+r228_arena]
 mov esi,[rip+r228_copies]
 inc esi
 cmp esi,R223_MAX_EDGES
 ja fail_bad
 mov [rip+r228_copies],esi
 mov edi,r15d
 shl edi,16
 or eax,edi
 mov [r10+rsi*8+R228_COPIES],eax
 mov edi,[r10+rdx*4+R228_HEAD]
 mov [r10+rsi*8+R228_COPIES+4],edi
 mov [r10+rdx*4+R228_HEAD],esi
 jmp .L228_phi_input
.L228_next_phi:
 inc r13d
 jmp .L228_phi_loop

.L228_emit_main:
.ifdef R228_PARALLEL_COPY_TEST
 call r228_test_parallel
.endif
 mov edi,R228_ENTRY_EDGE
 call r228_parallel_copies
 xor r13d,r13d
.L228_record_loop:
 cmp r13d,[rip+r223_fn_len]
 jae .L228_taken_stubs
 lea r10,[rip+v179_reach]
 cmp byte ptr [r10+r13],0
 je .L228_next_record
 mov r10,[rip+r228_arena]
 mov eax,[rip+r228_records]
 mov [r10+r13*4+R228_TARGET],eax
 mov eax,[rip+r223_fn_first]
 add eax,r13d
 call rec_address
 mov r14,rax
 lea r10,[rip+r223_record_node]
 mov eax,[r10+r13*4]
 test eax,eax
 jz fail_bad
 imul rax,rax,24
 add rax,[rip+r223_nodes_ptr]
 mov r15,rax
 mov edx,[rip+r223_fn_first]
 add edx,r13d
 cmp [r15+8],edx
 jne fail_bad
 test byte ptr [r15+3],2
 jz .L228_dead_record
 test byte ptr [r15+3],1
 jnz .L228_folded_record
 mov eax,[r15+12]
 test eax,eax
 jz .L228_set_cursor
 imul r10,rax,12
 add r10,[rip+r223_edges_ptr]
 cmp dword ptr [r10+4],0xfffffffe
 jne .L228_set_cursor
 mov eax,[r10+8]
 test eax,eax
 jz .L228_set_cursor
 imul r10,rax,12
 add r10,[rip+r223_edges_ptr]
 cmp dword ptr [r10+4],R228_MEMORY_USE
 jne .L228_set_cursor
 mov eax,[r10+8]
.L228_set_cursor:
 mov [rip+r228_use_cursor],eax
 mov dword ptr [rip+r228_use_index],0
 movzx eax,byte ptr [r14]
 lea r10,[rip+r228_operands]
 movzx ebp,byte ptr [r10+rax]
 cmp ebp,6
 je .L228_staging
 cmp ebp,7
 je .L228_staging
 call r228_append
 mov [rip+r228_instruction],rax
 jmp .L228_opcode
.L228_staging:
 /* Existing Machine ABI requires consecutive staging registers and adjacent
  * typed copies. Preserve that contract even for branch-targeted raw calls. */
 movzx ecx,word ptr [r14+5]
 mov edx,[r14+7]
 cmp ebp,6
 je .L228_stage_begin
 mov edx,ecx
 inc edx
 movzx ecx,word ptr [r14+3]
.L228_stage_begin:
 mov [rip+r228_stage_source],ecx
 mov [rip+r228_stage_count],edx
 mov eax,[rip+r228_regs]
 /* Zero-argument call has no staging and must use canonical base 0. */
 test edx,edx
 jnz .L228_save_stage
 xor eax,eax
.L228_save_stage:
 mov [rip+r228_stage_base],eax
.L228_stage_loop:
 cmp dword ptr [rip+r228_stage_count],0
 je .L228_stage_finish
 mov eax,[rip+r228_stage_source]
 mov edx,[rip+r228_use_index]
 call r228_arg_value
 mov edi,eax
 call r228_use
 push rax
 mov r10,[rip+r228_tags]
 movzx edi,byte ptr [r10+rax]
 call r228_alloc
 mov edi,eax
 pop rsi
 call r228_copy
 dec dword ptr [rip+r228_stage_count]
 jmp .L228_stage_loop
.L228_stage_finish:
 call r228_append
 mov [rip+r228_instruction],rax
 mov edx,[rip+r228_stage_base]
 mov ecx,[r14+7]
 mov [rax+7],ecx
 cmp ebp,6
 jne .L228_stage_syscall
 mov cx,[r14+3]
 mov [rax+3],cx
 mov [rax+5],dx
 jmp .L228_opcode
.L228_stage_syscall:
 mov [rax+3],dx
 mov dx,[r14+5]
 mov [rax+5],dx
.L228_opcode:
 mov dl,[r14]
 mov [rax],dl
 cmp ebp,4
 je .L228_return
 cmp ebp,5
 je .L228_branch
 cmp ebp,8
 je .L228_jump
 /* All non-control opcodes have a result. */
 lea r10,[rip+r223_record_node]
 mov eax,[r10+r13*4]
 call r228_value
 mov r10,[rip+r228_instruction]
 mov [r10+1],ax
 cmp ebp,3
 ja .L228_complete_instruction
 cmp ebp,0
 je .L228_immediate
 movzx edi,word ptr [r14+3]
 call r228_use
 mov r10,[rip+r228_instruction]
 mov [r10+3],ax
 cmp byte ptr [r14],61
 jne .L228_second_operand
 /* SQRT has one semantic operand in two physical fields. */
 mov [r10+5],ax
.L228_second_operand:
 cmp ebp,2
 jb .L228_complete_instruction
 movzx edi,word ptr [r14+5]
 call r228_use
 mov r10,[rip+r228_instruction]
 mov [r10+5],ax
 cmp ebp,3
 jb .L228_complete_instruction
 movzx edi,word ptr [r14+7]
 call r228_use
 mov r10,[rip+r228_instruction]
 mov [r10+7],ax
 jmp .L228_complete_instruction
.L228_immediate:
 mov eax,[r14+7]
 mov [r10+7],eax
 cmp byte ptr [r14],42
 jne .L228_complete_instruction
 mov ax,[r14+3]            /* string length, not an SSA value */
 mov [r10+3],ax
 jmp .L228_complete_instruction
.L228_return:
 movzx edi,word ptr [r14+1]
 call r228_use
 mov r10,[rip+r228_instruction]
 mov [r10+1],ax
 jmp .L228_complete_instruction
.L228_branch:
 movzx edi,word ptr [r14+3]
 call r228_use
 mov r10,[rip+r228_instruction]
 mov [r10+3],ax
.L228_jump:
 mov r10,[rip+r228_instruction]
 mov eax,[r14+7]
 sub eax,[rip+r223_fn_first]
 or eax,0x80000000         /* unresolved local record */
 mov [r10+7],eax
 mov r10,[rip+r228_arena]
 lea eax,[r13*2]
 cmp dword ptr [r10+rax*4+R228_HEAD],0
 je .L228_complete_instruction
 mov eax,[rip+r228_records]
 dec eax
 mov [r10+r13*4+R228_BRANCH],eax
 jmp .L228_complete_instruction
.L228_folded_record:
 call r228_append
 mov rdi,rax
 mov byte ptr [rdi],1
 mov eax,[r15+20]
 mov [rdi+7],eax
 lea r10,[rip+r223_record_node]
 mov eax,[r10+r13*4]
 call r228_value
 mov [rdi+1],ax
.L228_dead_record:
 xor ebp,ebp             /* pure records have only their fallthrough edge */
 mov dword ptr [rip+r228_use_cursor],0
.L228_complete_instruction:
 cmp dword ptr [rip+r228_use_cursor],0
 jne fail_bad
 lea edi,[r13*2]
 cmp ebp,4
 je .L228_next_record
 cmp ebp,8
 je .L228_next_record
 cmp ebp,5
 jne .L228_fallthrough
 /* With coinciding successors the same PHI copy list serves both edges. */
 lea r10,[rip+v179_succ_a]
 mov ax,[r10+r13*2]
 lea r10,[rip+v179_succ_b]
 cmp ax,[r10+r13*2]
 je .L228_fallthrough
 inc edi
.L228_fallthrough:
 call r228_parallel_copies
.L228_next_record:
 inc r13d
 jmp .L228_record_loop

.L228_taken_stubs:
 xor r13d,r13d
.L228_stub_loop:
 cmp r13d,[rip+r223_fn_len]
 jae .L228_check_tail
 mov r10,[rip+r228_arena]
 mov eax,[r10+r13*4+R228_BRANCH]
 cmp eax,-1
 je .L228_next_stub
 call r228_record_address
 mov ebp,[rax+7]
 mov edx,[rip+r228_records]
 mov [rax+7],edx
 lea edi,[r13*2]
 call r228_parallel_copies
 call r228_append
 mov byte ptr [rax],7
 mov [rax+7],ebp
.L228_next_stub:
 inc r13d
 jmp .L228_stub_loop

.L228_check_tail:
 /* KRMAC requires a final RET even when unreachable (e.g. an infinite
  * loop, or when a taken-edge stub follows the last real RET). */
 mov eax,[rip+r228_records]
 dec eax
 call r228_record_address
 cmp byte ptr [rax],6
 je .L228_fix_targets
 lea r10,[rip+ret_tag]
 movzx edi,byte ptr [r10+rbx]
 call r228_alloc
 mov esi,eax
 call r228_append
 mov byte ptr [rax],6
 mov [rax+1],si
.L228_fix_targets:
 mov r13d,[rip+r228_first]
.L228_fix_loop:
 cmp r13d,[rip+r228_records]
 jae .L228_function_directory
 mov eax,r13d
 call r228_record_address
 cmp byte ptr [rax],7
 je .L228_fix
 cmp byte ptr [rax],8
 jne .L228_fix_next
.L228_fix:
 mov edx,[rax+7]
 test edx,edx
 jns .L228_fix_next
 and edx,0x7fffffff
 cmp edx,[rip+r223_fn_len]
 jae fail_bad
 lea r10,[rip+v179_reach]
 cmp byte ptr [r10+rdx],1
 jne fail_bad
 mov r10,[rip+r228_arena]
 mov edx,[r10+rdx*4+R228_TARGET]
 mov [rax+7],edx
.L228_fix_next:
 inc r13d
 jmp .L228_fix_loop

.L228_function_directory:
 lea r10,[rip+outbuf+16]
 mov eax,[rip+r228_first]
 mov [r10+rbx*8],ax
 mov edx,[rip+r228_records]
 sub edx,eax
 mov [r10+rbx*8+2],dx
 lea r11,[rip+argcount]
 mov edx,[r11+rbx*4]
 mov [r10+rbx*8+4],edx
 lea r10,[rip+ret_tag]
 mov al,[r10+rbx]
 mov rdi,[rip+r228_type_end]
 mov [rdi],al
 lea r10,[rip+tagptr]
 mov rsi,[r10+rbx*8]
 add rsi,-19
 inc rsi
 inc rdi
 mov ecx,16
 rep movsb
 mov eax,[rip+r228_regs]
 stosw
 mov byte ptr [rdi+rax],0
 lea rdi,[rdi+rax+1]
 mov [rip+r228_type_end],rdi
 pop r9
 pop r8
 pop r15
 pop r14
 pop r13
 pop rbp
 ret

/* A value PHI was built from reaching definitions of one original mutable
 * slot. All live versions of that slot can share a home: the original
 * operand at a read always names its current value along that path.
 * Keep unrelated slots distinct, including copies from other source slots.
 * Removed stores cannot overwrite a live version, and the complete lowered
 * Machine packet is validated again before codegen. r13..rbp = node range. */
r229_mark_phi_homes:
 lea r10,[rip+reg_count]
 mov ecx,[r10+rbx*4]
 mov rdi,[rip+r228_arena]
 add rdi,R229_HOME
 xor eax,eax
 rep stosw
 mov ecx,r13d
 mov r10,[rip+r223_nodes_ptr]
 mov r11,[rip+r228_arena]
.L229_phi_home_loop:
 cmp ecx,ebp
 jae .L229_phi_home_done
 imul rax,rcx,24
 add rax,r10
 cmp byte ptr [rax],3
 jne .L229_next_home
 test byte ptr [rax+3],2
 jz .L229_next_home
 movzx edx,word ptr [rax+4]
 cmp edx,65535
 je .L229_next_home
 mov word ptr [r11+rdx*2+R229_HOME],65535
.L229_next_home:
 inc ecx
 jmp .L229_phi_home_loop
.L229_phi_home_done:
 ret

/* Map a graph value or fail before producing a record. */
r228_value:
 mov r10,[rip+r228_arena]
 mov eax,[r10+rax*4+R228_MAP]
 test eax,eax
 jz fail_bad
 dec eax
 ret

/* Consume a checked use in ordinal order. The graph operand must have the
 * exact original virtual-register identity, including for staged ABI uses. */
r228_use:
 mov eax,[rip+r228_use_cursor]
 test eax,eax
 jz fail_bad
 imul r10,rax,12
 add r10,[rip+r223_edges_ptr]
 mov eax,[rip+r228_use_index]
 cmp eax,[r10+4]
 jne fail_bad
 inc dword ptr [rip+r228_use_index]
 mov eax,[r10+8]
 mov [rip+r228_use_cursor],eax
 mov eax,[r10]
 imul r11,rax,24
 add r11,[rip+r223_nodes_ptr]
 cmp di,[r11+4]
 jne fail_bad
 jmp r228_value

/* edi tag -> eax new vreg. The final packet is also bounded by MAX_INPUT. */
r228_alloc:
 mov eax,[rip+r228_regs]
 cmp eax,R228_VALUES
 jae r228_capacity
 mov r10,[rip+r228_tags]
 lea r11,[rip+outbuf+4*1048576-1]
 cmp r10,r11
 jae r228_capacity
 sub r11,r10
 cmp rax,r11
 jae r228_capacity
 mov [r10+rax],dil
 inc dword ptr [rip+r228_regs]
 ret

/* eax new global record index -> rax address. */
r228_record_address:
 lea rax,[rax*2+rax]
 mov r10d,[rip+instbase]
 lea r11,[rip+outbuf]
 lea rax,[r10+rax*4]
 add rax,r11
 ret

r228_append:
 mov eax,[rip+r228_records]
 cmp eax,65535
 jae r228_capacity
 mov r10d,eax
 sub r10d,[rip+r228_first]
 cmp r10d,32767
 jae r228_capacity
 inc dword ptr [rip+r228_records]
 call r228_record_address
 mov qword ptr [rax],0
 mov dword ptr [rax+8],0
 ret

/* edi = destination, esi = source. */
r228_copy:
 call r228_append
 mov byte ptr [rax],11
 mov [rax+1],di
 mov [rax+3],si
 ret

/* Emit one parallel assignment. For each pending destination track how
 * many copies still read its old value. Emit zero-reader destinations first.
 * Once the queue is exhausted, the remaining components are disjoint cycles.
 * A single fresh temporary of the cycle's type breaks each cycle. */
r228_parallel_copies:
 push rbp
 push r13
 push r14
 push r15
 mov r14,[rip+r228_arena]
 mov ebp,[r14+rdi*4+R228_HEAD]
 mov r13d,ebp
 test ebp,ebp
 jz .L228_parallel_done
 xor r15d,r15d
.L228_count_readers:
 test r13d,r13d
 jz .L228_seed_ready
 mov eax,[r14+r13*8+R228_COPIES]
 movzx esi,ax
 shr eax,16
 cmp dword ptr [r14+rax*4+R228_PENDING],0
 jne fail_bad
 mov [r14+rax*4+R228_PENDING],r13d
 inc word ptr [r14+rsi*2+R228_READERS]
 mov r13d,[r14+r13*8+R228_COPIES+4]
 jmp .L228_count_readers
.L228_seed_ready:
 mov r13d,ebp
.L228_queue_loop:
 test r13d,r13d
 jz .L228_ready_loop
 mov eax,[r14+r13*8+R228_COPIES]
 shr eax,16
 cmp word ptr [r14+rax*2+R228_READERS],0
 jne .L228_queue_next
 mov [r14+r15*4+R228_QUEUE],r13d
 inc r15d
.L228_queue_next:
 mov r13d,[r14+r13*8+R228_COPIES+4]
 jmp .L228_queue_loop
.L228_ready_loop:
 test r15d,r15d
 jz .L228_cycle_search
 dec r15d
 mov eax,[r14+r15*4+R228_QUEUE]
 mov eax,[r14+rax*8+R228_COPIES]
 movzx esi,ax
 shr eax,16
 mov edi,eax
 mov dword ptr [r14+rdi*4+R228_PENDING],0
 call r228_copy
 dec word ptr [r14+rsi*2+R228_READERS]
 jnz .L228_ready_loop
 mov eax,[r14+rsi*4+R228_PENDING]
 test eax,eax
 jz .L228_ready_loop
 mov [r14+r15*4+R228_QUEUE],eax
 inc r15d
 jmp .L228_ready_loop
.L228_cycle_search:
 test ebp,ebp
 jz .L228_parallel_done
 mov eax,[r14+rbp*8+R228_COPIES]
 mov ebp,[r14+rbp*8+R228_COPIES+4]
 shr eax,16
 cmp dword ptr [r14+rax*4+R228_PENDING],0
 je .L228_cycle_search
 mov r13d,eax            /* first destination whose old value is saved */
 mov r10,[rip+r228_tags]
 movzx edi,byte ptr [r10+rax]
 lea r10,[rip+r228_temp]
 mov r15d,[r10+rdi*4]
 test r15d,r15d
 jnz .L228_have_temp
 push rdi
 call r228_alloc
 pop rdi
 lea r10,[rip+r228_temp]
 lea r15d,[rax+1]
 mov [r10+rdi*4],r15d
.L228_have_temp:
 dec r15d
 mov edi,r15d
 mov esi,r13d
 call r228_copy
 mov edi,r13d
.L228_cycle:
 mov eax,[r14+rdi*4+R228_PENDING]
 test eax,eax
 jz fail_bad
 mov dword ptr [r14+rdi*4+R228_PENDING],0
 movzx esi,word ptr [r14+rax*8+R228_COPIES]
 dec word ptr [r14+rsi*2+R228_READERS]
 jnz fail_bad
 cmp esi,r13d
 je .L228_cycle_close
 call r228_copy
 mov edi,esi
 jmp .L228_cycle
.L228_cycle_close:
 mov esi,r15d
 call r228_copy
 jmp .L228_cycle_search
.L228_parallel_done:
 pop r15
 pop r14
 pop r13
 pop rbp
 ret

/* Publish no intermediate bytes. Re-enter the ordinary packet verifier from
 * the rewritten input so it checks bounds, types, staging and assignment. */
r228_finish_packet:
 mov rdi,[rip+r228_type_end]
 mov eax,[rip+string_size]
 test eax,eax
 jz .L228_pack
 lea rdx,[rdi+rax+12]
 lea rcx,[rip+outbuf+4*1048576]
 cmp rdx,rcx
 ja r228_capacity
 mov ecx,eax
 mov rax,0x37385254534d524b
 stosq
 mov eax,ecx
 stosd
 mov rsi,[rip+stringbase]
 rep movsb
.L228_pack:
 mov r13,rdi
 lea rdi,[rip+outbuf]
 mov rax,0x38373143414d524b
 stosq
 mov eax,[rip+nf]
 stosd
 mov eax,[rip+r228_records]
 stosd
 lea rdi,[rip+outbuf+1048576]
 mov rax,0x38375059544d524b
 stosq
 mov eax,[rip+nf]
 stosd
 mov eax,[rip+r228_records]
 stosd
 mov ecx,[rip+r228_records]
 lea ecx,[rcx+rcx*2]
 lea ecx,[rcx*4]
 add ecx,[rip+instbase]
 mov r8d,ecx
 mov rdx,r13
 lea rsi,[rip+outbuf+1048576]
 sub rdx,rsi
 add r8,rdx
 cmp r8,MAX_INPUT
 jae r228_capacity
 lea rsi,[rip+outbuf]
 lea rdi,[rip+inbuf]
 rep movsb
 lea rsi,[rip+outbuf+1048576]
 mov ecx,edx
 rep movsb
.ifdef R228_NEGATIVE_TARGET_TEST
 /* Deliberate corruption of the lowered packet before revalidation. */
 lea r10,[rip+inbuf]
 mov eax,[rip+instbase]
 mov byte ptr [r10+rax],7
 mov dword ptr [r10+rax+7],-1
.endif
 mov dword ptr [rip+r228_hir],0
 mov dword ptr [rip+r228_ready],1
 jmp wide180_input_ready

.ifdef R228_PARALLEL_COPY_TEST
r228_test_parallel:
 /* Isolate a synthetic bundle in an unused edge, then check all emitted
  * records. a<-b, b<-a, c<-a must preserve a for both consumers. */
 push r13
 push r14
 push r8
 push r9
 mov r14,[rip+r228_arena]
 mov r13d,[rip+r228_records]
 mov eax,[rip+r228_regs]
 push rax
 mov eax,[rip+r228_copies]
 push rax
 mov edi,1
 call r228_alloc
 mov ecx,eax
 mov edi,1
 call r228_alloc
 mov edx,eax
 mov edi,1
 call r228_alloc
 mov esi,eax
 mov eax,[rip+r228_copies]
 lea edi,[rax+1]
 shl ecx,16
 or ecx,edx
 mov [r14+rdi*8+R228_COPIES],ecx
 mov dword ptr [r14+rdi*8+R228_COPIES+4],0
 inc edi
 mov eax,edx
 shl eax,16
 shr ecx,16
 or eax,ecx
 mov [r14+rdi*8+R228_COPIES],eax
 lea eax,[rdi-1]
 mov [r14+rdi*8+R228_COPIES+4],eax
 inc edi
 mov eax,esi
 shl eax,16
 or eax,ecx
 mov [r14+rdi*8+R228_COPIES],eax
 lea eax,[rdi-1]
 mov [r14+rdi*8+R228_COPIES+4],eax
 mov [r14+R228_HEAD+(R228_ENTRY_EDGE-1)*4],edi
 mov edi,R228_ENTRY_EDGE-1
 call r228_parallel_copies
 mov eax,[rip+r228_records]
 sub eax,r13d
 cmp eax,4
 jne fail_bad
 /* Replay the emitted bundle symbolically using register identities. */
 mov eax,r13d
 call r228_record_address
 mov rdi,rax
 mov r8d,[rip+r228_regs]
 sub r8d,4
 mov ecx,4
.L228_test_copy:
 cmp byte ptr [rdi],11
 jne fail_bad
 movzx eax,word ptr [rdi+3]
 sub eax,r8d
 cmp eax,3
 ja fail_bad
 mov edx,eax
 lea r11,[rip+r228_test_values]
 mov dl,[r11+rdx]
 movzx eax,word ptr [rdi+1]
 sub eax,r8d
 cmp eax,3
 ja fail_bad
 mov [r11+rax],dl
 add rdi,12
 dec ecx
 jnz .L228_test_copy
 cmp word ptr [r11],0x0102
 jne fail_bad
 cmp byte ptr [r11+2],1
 jne fail_bad
 mov dword ptr [r11],0x04030201
 mov dword ptr [rip+r228_temp+4],0
 mov dword ptr [r14+R228_HEAD+(R228_ENTRY_EDGE-1)*4],0
 pop rax
 mov [rip+r228_copies],eax
 pop rax
 mov [rip+r228_regs],eax
 mov [rip+r228_records],r13d
 pop r9
 pop r8
 pop r14
 pop r13
 ret
.section .data
r228_test_values: .long 0x04030201
.section .text
.endif

r228_capacity:
 cmp qword ptr [rip+r228_retry_stack],0
 jne .L228_retry_legacy
 lea rsi,[rip+r228_capacity_msg]
 mov edx,r228_capacity_end-r228_capacity_msg
 jmp fail_with_text

.L228_retry_legacy:
 /* Only deterministic resource limits use this path. All validation
  * failures remain fatal. No file was opened for writing. */
 mov rsp,[rip+r228_retry_stack]
 mov qword ptr [rip+r228_retry_stack],0
 mov dword ptr [rip+r228_default],0
 mov dword ptr [rip+r222_mode],0
 mov dword ptr [rip+r225_effect_mode],0
 mov dword ptr [rip+r228_hir],0
 mov dword ptr [rip+r228_ready],0
 /* Avoid stale per-function dense-slot stamps after re-entering proof. */
 lea rdi,[rip+slot_stamp]
 xor eax,eax
 mov ecx,131072/8
 rep stosq
 mov r8d,[rip+input_size]
 lea rdi,[rip+inbuf]
 call r240_snapshot_restore
 lea r12,[rip+inbuf]
 jmp wide180_from_source

.section .rodata
/* 0 immediate/no uses, 1-3 normal uses, 4 ret, 5 branch, 6 call, 7 syscall,
 * 8 jump. Indexed only after the raw Machine shape verifier accepts the op. */
r228_operands:
 .byte 0,0,2,2,2,6,4,8,5,2,0,1,2,0,2,2
 .byte 2,2,2,2,2,2,2,2,2,0,2,2,2,2,2,2
 .byte 2,2,2,2,2,2,1,2,2,2,0,0,2,2,2,2
 .byte 2,2,2,2,1,2,3,1,1,2,2,2,1,1,2,2
 .byte 3,3,3,1,1,2,3,3,3,3,2,2,1,1,1,1
 .byte 1,1,1,1,1,1,1,1,1,2,1,1,2,1,1,1
 .byte 1,1,0,1,0,0,1,7,3,3
r228_capacity_msg: .ascii "kru: SSA-to-Machine lowering exceeds the wide IR capacity\n"
r228_capacity_end:

.section .bss
.p2align 3
r228_arena: .skip 8
r228_type_end: .skip 8
r228_tags: .skip 8
r228_instruction: .skip 8
r228_ready: .skip 4
r228_records: .skip 4
r228_first: .skip 4
r228_regs: .skip 4
r228_copies: .skip 4
r228_use_cursor: .skip 4
r228_use_index: .skip 4
r228_stage_base: .skip 4
r228_stage_source: .skip 4
r228_stage_count: .skip 4
r228_temp: .skip 11*4
