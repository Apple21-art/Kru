/* Kru R205: native System V AMD64 scalar call ABI classification.
 * FLOAT (tag 10) consumes independent XMM0..XMM7 registers; integer,
 * pointers, buffer descriptors, and narrow scalars consume RDI..R9.
 * Excess values are assigned 8-byte stack slots in source order.
 * Internal value locations remain 64-bit carrier bits; only the call
 * boundary performs MOVQ to/from SIMD registers.
 * This is NOT a general aggregate or foreign-linker implementation.
 */
.section .text
/* Input edx = known callee/function index (already verified). Output:
 * per-formal kind 0=GPR, 1=XMM, 2=stack; pos is respective bank index.
 * Preserves all live record/emitter registers except volatile RAX, RCX.
 */
r205_plan_abi:
 push r8
 push r9
 push r10
 lea r8,[rip+tagptr]
 mov r8,[r8+rdx*8]
 xor ecx,ecx
 xor r9d,r9d
 xor r10d,r10d
 mov dword ptr [rip+r205_stack_count],0
.r205_plan_loop:
 lea rax,[rip+argcount]
 cmp ecx,[rax+rdx*4]
 jae .r205_plan_done
 cmp byte ptr [r8+rcx],10
 je .r205_float
 cmp r9d,6
 jae .r205_to_stack
 lea rax,[rip+r205_arg_kind]
 mov byte ptr [rax+rcx],0
 lea rax,[rip+r205_arg_pos]
 mov [rax+rcx],r9b
 inc r9d
 jmp .r205_next
.r205_float:
 cmp r10d,8
 jae .r205_to_stack
 lea rax,[rip+r205_arg_kind]
 mov byte ptr [rax+rcx],1
 lea rax,[rip+r205_arg_pos]
 mov [rax+rcx],r10b
 inc r10d
 jmp .r205_next
.r205_to_stack:
 lea rax,[rip+r205_arg_kind]
 mov byte ptr [rax+rcx],2
 mov eax,[rip+r205_stack_count]
 lea rsi,[rip+r205_arg_pos]
 mov [rsi+rcx],al
 inc eax
 mov [rip+r205_stack_count],eax
.r205_next:
 inc ecx
 jmp .r205_plan_loop
.r205_plan_done:
 pop r10
 pop r9
 pop r8
 ret

/* Emitter: compiler-time AL is XMM bank index, from 0..7.
 * Emit MOVQ rax,xmmN (66 48 0f 7e /r). */
r205_emit_xmm_to_rax:
 mov dl,al
 shl dl,3
 or dl,0xc0
 BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e
 BYTE dl
 ret

/* Emitter: compiler-time AL is XMM bank index, from 0..7.
 * Emit MOVQ xmmN,rax (66 48 0f 6e /r). */
r205_emit_rax_to_xmm:
 mov dl,al
 shl dl,3
 or dl,0xc0
 BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e
 BYTE dl
 ret

/* Formal argument ingress. Caller chose r205_plan_abi(current fn).
 * On entry, r11d is the source parameter index, rax/clobbered.
 * Emits RAX as the value to normalize and store. */
r205_load_formal:
 lea rax,[rip+r205_arg_pos]
 movzx ecx,byte ptr [rax+r11]
 lea rax,[rip+r205_arg_kind]
 movzx eax,byte ptr [rax+r11]
 cmp eax,1
 je .r205_formal_fp
 cmp eax,2
 je .r205_formal_stack
 cmp ecx,0
 jne .r205_formal1
 BYTE 0x48; BYTE 0x89; BYTE 0xf8 /* mov rax,rdi */
 ret
.r205_formal1:
 cmp ecx,1
 jne .r205_formal2
 BYTE 0x48; BYTE 0x89; BYTE 0xf0 /* mov rax,rsi */
 ret
.r205_formal2:
 cmp ecx,2
 jne .r205_formal3
 BYTE 0x48; BYTE 0x89; BYTE 0xd0 /* mov rax,rdx */
 ret
.r205_formal3:
 cmp ecx,3
 jne .r205_formal4
 BYTE 0x48; BYTE 0x89; BYTE 0xc8 /* mov rax,rcx */
 ret
.r205_formal4:
 cmp ecx,4
 jne .r205_formal5
 BYTE 0x4c; BYTE 0x89; BYTE 0xc0 /* mov rax,r8 */
 ret
.r205_formal5:
 BYTE 0x4c; BYTE 0x89; BYTE 0xc8 /* mov rax,r9 */
 ret
.r205_formal_fp:
 mov eax,ecx
 call r205_emit_xmm_to_rax
 ret
.r205_formal_stack:
 BYTE 0x48; BYTE 0x8b; BYTE 0x85
 lea eax,[rcx*8+16]
 DWORD_EAX
 ret

/* Emit compile-time assigned GPR integer argument bank from RAX.
 * ECX=0..5. */
r205_emit_int_arg:
 cmp ecx,0
 jne .r205_int1
 BYTE 0x48; BYTE 0x89; BYTE 0xc7 /* mov rdi,rax */
 ret
.r205_int1:
 cmp ecx,1
 jne .r205_int2
 BYTE 0x48; BYTE 0x89; BYTE 0xc6 /* mov rsi,rax */
 ret
.r205_int2:
 cmp ecx,2
 jne .r205_int3
 BYTE 0x48; BYTE 0x89; BYTE 0xc2 /* mov rdx,rax */
 ret
.r205_int3:
 cmp ecx,3
 jne .r205_int4
 BYTE 0x48; BYTE 0x89; BYTE 0xc1 /* mov rcx,rax */
 ret
.r205_int4:
 cmp ecx,4
 jne .r205_int5
 BYTE 0x49; BYTE 0x89; BYTE 0xc0 /* mov r8,rax */
 ret
.r205_int5:
 BYTE 0x49; BYTE 0x89; BYTE 0xc1 /* mov r9,rax */
 ret

.section .bss
r205_arg_kind: .skip 16
r205_arg_pos: .skip 16
r205_stack_count: .skip 4

/* Debug-only stable formal storage and DWARF2 location expressions.
 * Unique-stack-slot mode is selected for the whole function in debug
 * builds. Formal GPR promotion is suppressed by the R195 scoring gate.
 * ABI XMM and GPR inputs are copied into these slots on entry.
 * Address is [RBP+signed-displacement] after the function prologue.
 * In optimized (non-debug) builds these accommodations are disabled.
 */
.section .text
/* Every source local can now have a DWARF fixed-frame home.  Suppress
 * ALL debug GPR promotions; R194 unique-frame mode already disabled
 * interval coloring and R196 speculative promotion for debug builds. */
r205_block_debug_slot_scores:
 cmp dword ptr [rip+dbg202_enabled],0
 je .L205_block_slots_done
 lea rdi,[rip+r195_scores]
 mov ecx,[rip+slot_count]
 xor eax,eax
 rep stosd
.L205_block_slots_done:
 ret

/* Capture actual RBP-negative frame offsets for DWARF2's DW_OP_breg6.
 * Input EBX is function index, R195/R196 frame compaction is finished. */
r205_capture_debug_formals:
 cmp dword ptr [rip+dbg202_enabled],0
 je .L205_capture_done
 mov edx,ebx
 shl edx,4
 xor ecx,ecx
.L205_capture_loop:
 lea rsi,[rip+argcount]
 cmp ecx,[rsi+rbx*4]
 jae .L205_capture_done
 lea rsi,[rip+slot_value]
 movzx eax,word ptr [rsi+rcx*2]
 lea rsi,[rip+r195_frame_map]
 mov eax,[rsi+rax*4]
 inc eax
 shl eax,3
 neg eax
 lea rsi,[rip+r205_param_disp]
 lea edi,[rdx+rcx]
 mov [rsi+rdi*4],eax
 inc ecx
 jmp .L205_capture_loop
.L205_capture_done:
 ret

/* Emit DW_FORM_block1(DW_OP_breg6 RBP, SLEB offset). R12=fn, R13=arg.
 * Used only with the pinned, non-promoted debug-mode parameter frames. */
r205_emit_debug_formal_location:
 call dbg202_room
 mov r10,r15
 BYTE 0                       /* block1 length, patched */
 BYTE 0x76                    /* DW_OP_breg6 (RBP) */
 mov eax,r12d
 shl eax,4
 add eax,r13d
 lea rsi,[rip+r205_param_disp]
 movsxd rax,dword ptr [rsi+rax*4]
 call dbg202_sleb
 mov rax,r15
 sub rax,r10
 dec eax
 mov [r10],al
 ret

.section .bss
r205_param_disp: .skip KRU_MAX_FUNCTIONS*16*4
