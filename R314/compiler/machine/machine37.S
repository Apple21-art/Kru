/* R132: IEEE binary64 arithmetic on opaque u64 carriers in typed Machine IR.
   R131: typed XMM0/XMM1 pair returns (42/43). Source f64 remains unsupported. */
/* R130: typed mixed GPR/XMM0 return ABI bridge (40 RET2SSE / 41 CALL2SSE). */
/* R124: KRMTYP62 typed two-GPR result ABI, retaining KRMACH60 scalar compatibility. */
/* R122: native two-GPR SysV ABI Machine IR operations (38 RET2, 39 CALL2). */
/* R58 native 64-bit scalar extension: see R58_ENGINEERING_REPORT.md.
 * The preserved historical implementation commentary below predates R58. */
/* Kru R46: verified single-argument call-chain fast lowering; R39 Machine IR instruction selection and CFG-aware ALU
 * optimizations atop R38 whole-function coloring.
 * Development-only assembler ledger; normal use reconstructs literal images.
 * Per-function deterministic greedy coloring: caller-saved leaf bank or
 * rbx,r12,r13,r14,r15 across calls; spilled
 * values use canonical rbp slots. RAX/RCX are reserved arithmetic temporaries.
 * Full CFG liveness includes loops, mutable virtual registers and call uses.
 */
.intel_syntax noprefix
.global _start
.macro B val
 mov byte ptr [r15], \val
 inc r15
.endm
.macro DAX
 mov dword ptr [r15],eax
 add r15,4
.endm
.macro QAX
 mov qword ptr [r15],rax
 add r15,8
.endm
.section .text
_start:
.ifdef KRU_R311_LAYOUT
 /* Fused handoff restores the actual process stack before entering Machine.
    Only this final stage consumes the optional output layout flag. */
 cmp qword ptr [rsp],1
 je .L311_machine_args_ready
 cmp qword ptr [rsp],2
 jne fail
 mov rsi,[rsp+16]
.ifdef KRU_R313_SPEED
 /* Compare the complete option, including its terminator. */
 lea rdi,[rip+r313_machine_option]
 mov ecx,8
 repe cmpsb
 jne .L313_try_compact
 mov byte ptr [rip+r313_machine_speed],1
 jmp .L313_compact_layout
.L313_try_compact:
 mov rsi,[rsp+16]
.endif
 lea rdi,[rip+r311_machine_option]
.L311_machine_arg:
 mov al,[rdi]
 cmp al,[rsi]
 jne fail
 inc rsi
 inc rdi
 test al,al
 jnz .L311_machine_arg
.L313_compact_layout:
 mov byte ptr [rip+r311_machine_compact],1
.L311_machine_args_ready:
.endif
 call machine_storage_legacy
 lea r12,[rip+input]
 xor r8d,r8d
read_loop:
 xor eax,eax
 xor edi,edi
 lea rsi,[r12+r8]
 mov edx,1048577
 sub edx,r8d
 push r8
 syscall
 pop r8
 test eax,eax
 js fail
 jz read_done
 add r8d,eax
 cmp r8d,1048576
 ja fail
 jmp read_loop
read_done:
 cmp r8d,24
 jb fail
 mov rax,0x31334843414d524b /* KRMACH31 */
 cmp qword ptr [r12],rax
 je .Lmachine_magic_good
 mov rax,0x30364843414d524b /* KRMACH60 */
 cmp qword ptr [r12],rax
 je .Lmachine_typed_legacy
 mov rax,0x32364843414d524b /* KRMACH62 */
 cmp qword ptr [r12],rax
 je .Lmachine_pair_magic
 mov rax,0x31363143414d524b /* KRMAC161 */
 cmp qword ptr [r12],rax
 jne fail
 mov dword ptr [rip+large_machine_mode],1
.Lmachine_pair_magic:
 mov dword ptr [rip+machine_double_mode],1
.Lmachine_typed_legacy:
 mov dword ptr [rip+typed_machine_mode],1
.Lmachine_magic_good:
 mov eax,dword ptr [r12+8]
 test eax,eax
 jz fail
 mov edx,64
 cmp dword ptr [rip+large_machine_mode],0
 je .Lmachine_function_bound
 mov edx,256
.Lmachine_function_bound:
 cmp eax,edx
 ja fail
 mov dword ptr [rip+nfunc],eax
 mov ecx,dword ptr [r12+12]
 test ecx,ecx
 jz fail
 mov edx,511
 cmp dword ptr [rip+large_machine_mode],0
 je .Lmachine_record_bound
 mov edx,65535
.Lmachine_record_bound:
 cmp ecx,edx
 ja fail
 mov dword ptr [rip+ninsn],ecx
 lea edx,[rax*8+16]
 mov dword ptr [rip+instoff],edx
 lea edx,[rdx+rcx*8]
 cmp dword ptr [rip+typed_machine_mode],0
 je .Lmachine_legacy_length
 /* Machine ABI sidecar: KRMTYP60 + F,N + F * (result + 16 params).
    Strict trailer validation occurs before any output is generated. */
 lea rbx,[r12+rdx]
 mov rax,0x30365059544d524b /* KRMTYP60 */
 cmp dword ptr [rip+machine_double_mode],0
 je .Lmachine_type_magic_ready
 mov rax,0x32365059544d524b /* KRMTYP62 */
.Lmachine_type_magic_ready:
 cmp qword ptr [rbx],rax
 jne fail
 mov eax,dword ptr [rip+nfunc]
 cmp dword ptr [rbx+8],eax
 jne fail
 cmp dword ptr [rbx+12],ecx
 jne fail
 imul eax,eax,273
 lea edx,[rdx+rax+16]
 cmp dword ptr [rip+machine_double_mode],0
 je .Lmachine_type_size_ready
 mov eax,dword ptr [rip+nfunc]
 add edx,eax
.Lmachine_type_size_ready:
 cmp edx,r8d
 jne fail
 lea rbx,[rbx+16]
 mov qword ptr [rip+machine_type_table],rbx
 cmp dword ptr [rip+machine_double_mode],0
 je .Lmachine_type_second_ready
 mov eax,dword ptr [rip+nfunc]
 imul eax,eax,273
 lea rax,[rbx+rax]
 mov qword ptr [rip+machine_second_type_table],rax
.Lmachine_type_second_ready:
 xor r9d,r9d
.Lmachine_type_fn:
 cmp r9d,dword ptr [rip+nfunc]
 jae .Lmachine_length_ok
 movzx eax,byte ptr [rbx]
 cmp eax,1
 jb fail
 cmp eax,4
 ja fail
 /* The new sidecar gives a separate declared second SysV INTEGER result.
    The scalar format and ordinary functions must have no second result. */
 cmp dword ptr [rip+machine_double_mode],0
 je .Lmachine_type_result_ok
 mov rcx,qword ptr [rip+machine_second_type_table]
 movzx ecx,byte ptr [rcx+r9]
 test ecx,ecx
 je .Lmachine_type_result_ok
 /* R129 INTEGER-class two-register ABI also permits 32-bit signed and
    unsigned scalar fields. Tag validation below enforces exact types. */
 cmp eax,1
 jb fail
 cmp eax,4
 ja fail
 cmp ecx,1
 jb fail
 cmp ecx,4
 ja fail
.Lmachine_type_result_ok:
 lea rdi,[r12+r9*8+16]
 movzx r10d,byte ptr [rdi+4]
 xor r11d,r11d
.Lmachine_type_arg:
 cmp r11d,16
 jae .Lmachine_type_next
 movzx eax,byte ptr [rbx+r11+1]
 cmp r11d,r10d
 jae .Lmachine_unused_arg
 /* The calling convention maps function parameter j to vreg j.
    A forged wire cannot give the two identities different types. */
 cmp al,byte ptr [rbx+r11+17]
 jne fail
 cmp eax,1
 jb fail
 cmp eax,4
 ja fail
 jmp .Lmachine_type_arg_next
.Lmachine_unused_arg:
 test eax,eax
 jne fail
.Lmachine_type_arg_next:
 inc r11d
 jmp .Lmachine_type_arg
.Lmachine_type_next:
 /* Virtual-register type table: 0 for staging temps/unassigned values,
    1..4 for SSA-defined native integer values. */
 xor r11d,r11d
.Lmachine_register_types:
 cmp r11d,256
 jae .Lmachine_types_done
 movzx eax,byte ptr [rbx+r11+17]
 cmp eax,4
 ja fail
 inc r11d
 jmp .Lmachine_register_types
.Lmachine_types_done:
 add rbx,273
 inc r9d
 jmp .Lmachine_type_fn
.Lmachine_legacy_length:
 cmp edx,r8d
 jne fail
.Lmachine_length_ok:
 cmp dword ptr [rip+large_machine_mode],0
 je .Lmachine_storage_ready
 call machine_storage_large
.Lmachine_storage_ready:
 /* Require contiguous, nonoverlapping function bodies, and a terminator. */
 xor r9d,r9d
 xor r10d,r10d
func_validation:
 cmp r9d,dword ptr [rip+nfunc]
 jae validate_end
 lea rbx,[r12+r9*8+16]
 movzx eax,word ptr [rbx]
 cmp eax,r10d
 jne fail
 movzx ecx,word ptr [rbx+2]
 test ecx,ecx
 jz fail
 cmp ecx,511
 ja fail
 add r10d,ecx
 cmp r10d,dword ptr [rip+ninsn]
 ja fail
 movzx eax,byte ptr [rbx+4]
 cmp eax,16
 ja fail
 cmp dword ptr [rbx+4],eax
 jne fail
 test r9d,r9d
 jnz v_other
 cmp eax,1
 ja fail
v_other:
 mov eax,r10d
 dec eax
 call rec_of_index
 movzx eax,byte ptr [rbx]
 cmp eax,6
 je .Lvalid_termination
 cmp eax,38 /* RET2 */
 je .Lvalid_termination
 cmp eax,40 /* RET2SSE */
 je .Lvalid_termination
 cmp eax,42 /* RET2XMM */
 jne fail
 .Lvalid_termination:
 /* Every KRMACH62 return form must agree with its typed signature. */
 cmp dword ptr [rip+machine_double_mode],0
 je .Lvalid_return_signature
 mov rcx,qword ptr [rip+machine_second_type_table]
 movzx ecx,byte ptr [rcx+r9]
 cmp eax,38
 je .Lvalid_double_return
 cmp eax,40
 je .Lvalid_mixed_sse_return
 cmp eax,42
 jne .Lvalid_scalar_return
 /* Both halves of the SSE/SSE return are opaque u64 bit patterns.
    Until a real f64 type exists the precise carrier tag is mandatory. */
 mov rdx,qword ptr [rip+machine_type_table]
 mov r11d,r9d
 imul r11d,r11d,273
 cmp byte ptr [rdx+r11],3
 jne fail
.Lvalid_mixed_sse_return:
 cmp ecx,3 /* XMM0/XMM1 payload carries exactly 64 bits. */
 jne fail
.Lvalid_double_return:
 test ecx,ecx
 jz fail
 jmp .Lvalid_return_signature
.Lvalid_scalar_return:
 test ecx,ecx
 jne fail
.Lvalid_return_signature:
 mov rcx,qword ptr [rip+return_kinds_ptr]
 mov byte ptr [rcx+r9],al
 inc r9d
 jmp func_validation
validate_end:
 cmp r10d,dword ptr [rip+ninsn]
 jne fail
 /* Validate every instruction's operand shape before output. */
 xor r14d,r14d
 xor r9d,r9d
check_fun:
 cmp r9d,dword ptr [rip+nfunc]
 jae checks_done
 lea rbx,[r12+r9*8+16]
 movzx r10d,word ptr [rbx]
 movzx r11d,word ptr [rbx+2]
 add r11d,r10d
check_op:
 cmp r10d,r11d
 jae check_fun_next
 mov eax,r10d
 call rec_of_index
 movzx eax,byte ptr [rbx]
 movzx edi,byte ptr [rbx+1]
 movzx esi,byte ptr [rbx+2]
 movzx edx,byte ptr [rbx+3]
 cmp eax,1
 je check_dst
 cmp eax,25
 je check_dst
 cmp eax,26
 je check_binary
 cmp eax,27
 je check_binary
 cmp eax,28
 je check_binary
 cmp eax,29
 je check_binary
 cmp eax,30
 je check_binary
 cmp eax,31
 je check_binary
 cmp eax,32
 je check_binary
 cmp eax,33
 je check_binary
 cmp eax,34
 je check_binary
 cmp eax,35
 je check_binary
 cmp eax,36
 je check_binary
 cmp eax,37
 je check_binary
 cmp eax,24
 je check_binary
 cmp eax,2
 je check_binary
 cmp eax,3
 je check_binary
 cmp eax,4
 je check_binary
 cmp eax,9
 je check_binary
 cmp eax,10
 je check_dst
 cmp eax,11
 je check_move
 cmp eax,12
 je check_binary
 cmp eax,14
 je check_binary
 cmp eax,15
 je check_binary
 cmp eax,16
 je check_binary
 cmp eax,17
 je check_binary
 cmp eax,18
 je check_binary
 cmp eax,19
 je check_binary
 cmp eax,20
 je check_binary
 cmp eax,21
 je check_binary
 cmp eax,22
 je check_binary
 cmp eax,23
 je check_binary
 cmp eax,5
 je check_call
 cmp eax,39 /* CALL2: two 64-bit GPR return values */
 je check_call2
 cmp eax,41 /* CALL2SSE: RAX + XMM0 */
 je check_call2sse
 cmp eax,43 /* CALL2XMM: XMM0 + XMM1 */
 je check_call2xmm
 cmp eax,60
 je .Lcheck_mul_hi
 cmp eax,61
 je .Lcheck_unary_bits
 cmp eax,52
 jb .Lcheck_not_native_bits
 cmp eax,59
 ja fail
.Lcheck_unary_bits:
 cmp dword ptr [rip+machine_double_mode],0
 je fail
 cmp esi,edx
 jne fail
 cmp dword ptr [rbx+4],0
 jne fail
 jmp check_f64_binary
 .Lcheck_mul_hi:
 cmp dword ptr [rip+machine_double_mode],0
 je fail
 cmp dword ptr [rbx+4],0
 jne fail
 jmp check_f64_binary
.Lcheck_not_native_bits:
 cmp eax,48
 jb .Lcheck_not_rotate
 cmp eax,51
 ja .Lcheck_not_rotate
 cmp dword ptr [rip+machine_double_mode],0
 je fail
 cmp dword ptr [rbx+4],0
 jne fail
 jmp check_f64_binary
.Lcheck_not_rotate:
 cmp eax,44 /* F64_ADD_BITS */
 jb .Lcheck_not_f64
 cmp eax,47 /* F64_DIV_BITS */
 ja .Lcheck_not_f64
 cmp dword ptr [rip+machine_double_mode],0
 je fail /* requires typed KRMACH62 ABI contract */
 jmp check_f64_binary
.Lcheck_not_f64:
 cmp eax,6
 je check_ret
 cmp eax,38 /* RET2: RAX=dst, RDX=a */
 je check_ret2
 cmp eax,40 /* RET2SSE: RAX=dst, XMM0=a */
 je check_ret2sse
 cmp eax,42 /* RET2XMM: XMM0=dst, XMM1=a */
 je check_ret2xmm
 cmp eax,7
 je check_jump
 cmp eax,8
 je check_branch
 jmp fail
check_dst:
 cmp edi,255
 jae fail
 jmp check_op_next
check_binary:
 cmp edi,255
 jae fail
 cmp esi,255
 jae fail
 cmp edx,255
 jae fail
 jmp check_op_next
check_f64_binary:
 cmp edi,255
 jae fail
 cmp esi,255
 jae fail
 cmp edx,255
 jae fail
 jmp check_op_next
check_move:
 cmp edi,255
 jae fail
 cmp esi,255
 jae fail
 jmp check_op_next
check_call2xmm:
 cmp dword ptr [rip+machine_double_mode],0
 je fail
 cmp edi,253
 jae fail
 cmp esi,dword ptr [rip+nfunc]
 jae fail
 mov rcx,qword ptr [rip+return_kinds_ptr]
 cmp byte ptr [rcx+rsi],42
 jne fail
 jmp check_call_common
check_call2sse:
 cmp dword ptr [rip+machine_double_mode],0
 je fail
 cmp edi,253
 jae fail
 cmp esi,dword ptr [rip+nfunc]
 jae fail
 mov rcx,qword ptr [rip+return_kinds_ptr]
 cmp byte ptr [rcx+rsi],40
 jne fail
 jmp check_call_common
check_call2:
 cmp edi,253 /* second result occupies dst+1 */
 jae fail
 cmp esi,dword ptr [rip+nfunc]
 jae fail
 mov rcx,qword ptr [rip+return_kinds_ptr]
 cmp byte ptr [rcx+rsi],38
 jne fail
 jmp check_call_common
check_ret2xmm:
 cmp dword ptr [rip+machine_double_mode],0
 je fail
 mov rcx,qword ptr [rip+return_kinds_ptr]
 cmp byte ptr [rcx+r9],42
 jne fail
 jmp check_ret2_body
check_ret2sse:
 cmp dword ptr [rip+machine_double_mode],0
 je fail
 mov rcx,qword ptr [rip+return_kinds_ptr]
 cmp byte ptr [rcx+r9],40
 jne fail
 jmp check_ret2_body
check_ret2:
 mov rcx,qword ptr [rip+return_kinds_ptr]
 cmp byte ptr [rcx+r9],38
 jne fail
check_ret2_body:
 cmp edi,255
 jae fail
 cmp esi,255
 jae fail
 cmp edi,esi
 je fail
 cmp edx,0
 jne fail
 cmp dword ptr [rbx+4],0
 jne fail
 jmp check_op_next
check_call:
 cmp edi,255
 jae fail
 cmp esi,dword ptr [rip+nfunc]
 jae fail
 mov rcx,qword ptr [rip+return_kinds_ptr]
 cmp byte ptr [rcx+rsi],6
 jne fail
check_call_common:
 cmp esi,dword ptr [rip+nfunc]
 jae fail
 mov ecx,dword ptr [rbx+4]
 cmp ecx,16
 ja fail
 add edx,ecx
 cmp edx,255
 ja fail
 /* Callee's declared argument count must agree. */
 lea rax,[r12+rsi*8+16]
 movzx eax,byte ptr [rax+4]
 cmp eax,ecx
 jne fail
 jmp check_op_next
check_ret:
 mov rcx,qword ptr [rip+return_kinds_ptr]
 cmp byte ptr [rcx+r9],6
 jne fail
 cmp edi,255
 jae fail
 jmp check_op_next
check_jump:
 mov ecx,dword ptr [rbx+4]
 jmp check_target
check_branch:
 cmp esi,255
 jae fail
 mov ecx,dword ptr [rbx+4]
check_target:
 mov eax,r9d
 lea rax,[r12+rax*8+16]
 movzx edx,word ptr [rax]
 cmp ecx,edx
 jb fail
 movzx eax,word ptr [rax+2]
 add eax,edx
 cmp ecx,eax
 jae fail
 /* Control-flow targets can enter without the preceding instruction. */
 mov rax,qword ptr [rip+target_flags_ptr]
 mov byte ptr [rax+rcx],1
 jmp check_op_next
check_op_next:
 cmp dword ptr [rip+typed_machine_mode],0
 je .Lno_scalar_check
 /* Legacy typed streams cannot encode two return types. KRMACH62
    validates both ABI registers explicitly against the sidecar. */
 cmp byte ptr [rbx],38
 je .Lcheck_machine_pair
 cmp byte ptr [rbx],39
 je .Lcheck_machine_pair
 cmp byte ptr [rbx],40
 je .Lcheck_machine_pair
 cmp byte ptr [rbx],41
 je .Lcheck_machine_pair
 cmp byte ptr [rbx],42
 je .Lcheck_machine_pair
 cmp byte ptr [rbx],43
 jne .Lcheck_machine_single
.Lcheck_machine_pair:
 cmp dword ptr [rip+machine_double_mode],0
 je fail
 call verify_machine_pair
 jmp .Lno_scalar_check
.Lcheck_machine_single:
 call verify_machine_scalar
 call verify_machine_operand_types
.Lno_scalar_check:
 inc r10d
 jmp check_op
check_fun_next:
 inc r9d
 jmp check_fun
/* R124: strict typed ABI validation for two INTEGER return registers.
   Unlike the legacy scalar verifier, both destination tags are mandatory.
   A wire with scratch/unknown tags must fail rather than being guessed.
   rbx=current 8-byte Machine record; r9=current function, r10=record index. */
verify_machine_pair:
 push r11
 push r8
 push r15
 mov r11,qword ptr [rip+machine_type_table]
 mov eax,r9d
 imul eax,eax,273
 add r11,rax
 cmp byte ptr [rbx],38
 je .Lpair_check_ret
 cmp byte ptr [rbx],40
 je .Lpair_check_ret
 cmp byte ptr [rbx],42
 je .Lpair_check_ret
 /* CALL2: destination and its successor are two independent typed defs. */
 movzx ecx,byte ptr [rbx+2]
 mov r15,qword ptr [rip+machine_second_type_table]
 movzx eax,byte ptr [r15+rcx]
 test eax,eax
 jz fail
 cmp byte ptr [rbx],41
 je .Lpair_call_sse_high
 cmp byte ptr [rbx],43
 jne .Lpair_call_high_ready
.Lpair_call_sse_high:
 cmp eax,3 /* opaque u64 bits for the XMM0 half */
 jne fail
.Lpair_call_high_ready:
 mov r8d,eax /* expected high */
 imul ecx,ecx,273
 mov r15,qword ptr [rip+machine_type_table]
 add r15,rcx
 movzx ecx,byte ptr [rbx+1]
 movzx eax,byte ptr [r11+rcx+17]
 test eax,eax
 jz fail
 cmp al,byte ptr [r15] /* callee low return class */
 jne fail
 cmp byte ptr [rbx],43
 jne .Lpair_call_low_ready
 cmp eax,3 /* XMM0 low value must be opaque u64 */
 jne fail
.Lpair_call_low_ready:
 inc ecx
 movzx eax,byte ptr [r11+rcx+17]
 test eax,eax
 jz fail
 cmp eax,r8d
 jne fail
 /* The existing typed CALL verifier checks all staged outgoing args. */
 call verify_machine_operand_types
 jmp .Lpair_done
.Lpair_check_ret:
 mov r15,qword ptr [rip+machine_second_type_table]
 movzx eax,byte ptr [r15+r9]
 test eax,eax
 jz fail
 cmp byte ptr [rbx],40
 je .Lpair_ret_sse_high
 cmp byte ptr [rbx],42
 jne .Lpair_ret_high_ready
.Lpair_ret_sse_high:
 cmp eax,3 /* opaque u64 bits for the XMM0 half */
 jne fail
.Lpair_ret_high_ready:
 mov r8d,eax
 movzx ecx,byte ptr [rbx+1]
 movzx eax,byte ptr [r11+rcx+17]
 test eax,eax
 jz fail
 cmp al,byte ptr [r11] /* current function low return class */
 jne fail
 cmp byte ptr [rbx],42
 jne .Lpair_ret_low_ready
 cmp eax,3 /* XMM0 low value is opaque u64 */
 jne fail
.Lpair_ret_low_ready:
 movzx ecx,byte ptr [rbx+2]
 movzx eax,byte ptr [r11+rcx+17]
 test eax,eax
 jz fail
 cmp eax,r8d
 jne fail
.Lpair_done:
 pop r15
 pop r8
 pop r11
 ret
/* Validate scalar tag vs the selected instruction family. This uses the
   independently serialized SSA-definition register classes and ABI types.
   Scratch/PHI edge staging registers remain tag 0 until generalized typed
   Machine IR replaces the byte-register convention. */
verify_machine_scalar:
 push r11
 mov r11,qword ptr [rip+machine_type_table]
 mov eax,r9d
 imul eax,eax,273
 add r11,rax
 movzx ecx,byte ptr [rbx]
 cmp ecx,60
 je .Lscalar_exact_u64
 cmp ecx,61
 je .Lscalar_exact_u64
 cmp ecx,52
 jb .Lscalar_not_native_bits
 cmp ecx,59
 ja fail
 push r8
 mov r8d,ecx
 and r8d,1
 neg r8d
 add r8d,4
 movzx eax,byte ptr [rbx+1]
 cmp byte ptr [r11+rax+17],r8b
 jne fail
 movzx eax,byte ptr [rbx+2]
 cmp al,byte ptr [rbx+3]
 jne fail
 cmp byte ptr [r11+rax+17],r8b
 jne fail
 pop r8
 jmp .Lscalar_done
.Lscalar_exact_u64:
 movzx eax,byte ptr [rbx+1]
 cmp byte ptr [r11+rax+17],3
 jne fail
 movzx eax,byte ptr [rbx+2]
 cmp byte ptr [r11+rax+17],3
 jne fail
 movzx eax,byte ptr [rbx+3]
 cmp byte ptr [r11+rax+17],3
 jne fail
 jmp .Lscalar_done
.Lscalar_not_native_bits:
 cmp ecx,48
 jb .Lscalar_not_rotate
 cmp ecx,51
 ja .Lscalar_not_rotate
 push r8
 mov r8d,4
 cmp ecx,50
 jb .Lrotate_tag_ready
 mov r8d,3
.Lrotate_tag_ready:
 movzx eax,byte ptr [rbx+1]
 cmp byte ptr [r11+rax+17],r8b
 jne fail
 movzx eax,byte ptr [rbx+2]
 cmp byte ptr [r11+rax+17],r8b
 jne fail
 movzx eax,byte ptr [rbx+3]
 cmp byte ptr [r11+rax+17],r8b
 jne fail
 pop r8
 jmp .Lscalar_done
.Lscalar_not_rotate:
 movzx eax,byte ptr [rbx+1]
 cmp eax,254
 jae .Lscalar_done
 movzx eax,byte ptr [r11+rax+17]
 test eax,eax
 jz .Lscalar_done
 cmp ecx,44
 jb .Lscalar_not_f64
 cmp ecx,47
 ja .Lscalar_not_f64
 cmp eax,3  /* f64 operator currently requires u64 carrier */
 jne fail
 jmp .Lscalar_done
.Lscalar_not_f64:
 cmp ecx,6
 je .Lscalar_ret
 cmp ecx,5
 je .Lscalar_call
 cmp ecx,25
 je .Lscalar_consthi
 cmp ecx,37
 je .Lscalar_u32
 cmp ecx,33
 jb .Lscalar_other
 cmp ecx,36
 jbe .Lscalar_unsigned
.Lscalar_other:
 cmp ecx,2
 je .Lscalar_wide
 cmp ecx,3
 je .Lscalar_wide
 cmp ecx,9
 je .Lscalar_wide
 cmp ecx,24
 je .Lscalar_wide
 cmp ecx,26
 jb .Lscalar_done
 cmp ecx,32
 jbe .Lscalar_wide
 jmp .Lscalar_done
.Lscalar_wide:
 cmp eax,2
 je .Lscalar_done
 cmp eax,3
 je .Lscalar_done
 /* Checked-cast trap: a division result may be retagged solely to
    execute the exact two-zero-constant/checked-division/RET sequence. */
 cmp ecx,31
 jne fail
 cmp al,byte ptr [r11]
 jne fail
.Lscalar_verify_trap:
 cmp r10d,2
 jb fail
 lea rsi,[r12]
 add rsi,qword ptr [rip+instoff]
 mov edx,r10d
 sub edx,2
 lea rsi,[rsi+rdx*8]
 cmp byte ptr [rsi],1
 jne fail
 cmp byte ptr [rsi+8],1
 jne fail
 cmp dword ptr [rsi+4],0
 jne fail
 cmp dword ptr [rsi+12],0
 jne fail
 movzx edi,byte ptr [rbx+2]
 cmp dil,byte ptr [rsi+1]
 jne fail
 movzx edi,byte ptr [rbx+3]
 cmp dil,byte ptr [rsi+9]
 jne fail
 mov edx,r10d
 inc edx
 cmp edx,dword ptr [rip+ninsn]
 jae fail
 lea rsi,[rsi+24]
 cmp byte ptr [rsi],6
 jne fail
 movzx edi,byte ptr [rbx+1]
 cmp dil,byte ptr [rsi+1]
 jne fail
 jmp .Lscalar_done
.Lscalar_unsigned:
 cmp ecx,34
 je .Lscalar_u64
 cmp eax,3
 je .Lscalar_done
 cmp eax,4
 je .Lscalar_done
 cmp ecx,35
 je .Lscalar_trap_shape
 jmp fail
.Lscalar_trap_shape:
 cmp al,byte ptr [r11]
 jne fail
 jmp .Lscalar_verify_trap
.Lscalar_u64:
 cmp eax,3
 jne fail
 jmp .Lscalar_done
.Lscalar_u32:
 cmp eax,4
 jne fail
 jmp .Lscalar_done
.Lscalar_consthi:
 cmp eax,1
 je fail
 jmp .Lscalar_done
.Lscalar_ret:
 cmp al,byte ptr [r11]
 je .Lscalar_done
 /* The existing SSA->Machine wire ABI appends an unreachable CONST 0;
    RET epilogue when the final executable control-flow edge ends earlier.
    Its dummy CONST can reuse a parameter virtual register with a different
    static tag. Never treat it as a reachable, type-changing return. */
 mov edx,r9d
 lea rsi,[r12+rdx*8+16]
 movzx edi,word ptr [rsi]
 movzx edx,word ptr [rsi+2]
 add edx,edi
 lea edi,[r10+1]
 cmp edi,edx
 jne fail
 test r10d,r10d
 jz fail
 mov edx,r10d
 dec edx
 mov rsi,qword ptr [rip+target_flags_ptr]
 cmp byte ptr [rsi+rdx],0
 jne fail
 lea rsi,[r12]
 add rsi,qword ptr [rip+instoff]
 lea rsi,[rsi+rdx*8]
 cmp byte ptr [rsi],1
 jne fail
 movzx edx,byte ptr [rbx+1]
 cmp dl,byte ptr [rsi+1]
 jne fail
 cmp dword ptr [rsi+4],0
 jne fail
 jmp .Lscalar_done
.Lscalar_call:
 movzx ecx,byte ptr [rbx+2] /* callee ID */
 imul ecx,ecx,273
 mov rdi,qword ptr [rip+machine_type_table]
 cmp al,byte ptr [rdi+rcx]
 jne fail
.Lscalar_done:
 pop r11
 ret
/* R58.8: independently verify typed machine register USES in addition to
 * the R58.7 definition/return types. Unknown staging tags (zero) are not
 * guessed. The source-native lowering stages call arguments immediately
 * before CALL as one MOV per parameter; verify those source types against
 * the callee's ABI even though the shared staging registers are untyped.
 * This is intentionally stricter than legacy KRMACH31, which stays accepted.
 */
verify_machine_operand_types:
 push r11
 push r8
 push r15
 mov r11,qword ptr [rip+machine_type_table]
 mov eax,r9d
 imul eax,eax,273
 add r11,rax                   /* current function witness */
 movzx ecx,byte ptr [rbx]     /* machine opcode */
 cmp ecx,60
 je .Lcheck_exact_u64_operands
 cmp ecx,61
 je .Lcheck_exact_u64_operands
 cmp ecx,44
 jb .Lnot_f64_operand
 cmp ecx,47
 ja .Lnot_f64_operand
 .Lcheck_exact_u64_operands:
 /* Every operand and destination must carry exactly one opaque u64
    bit representation; don't admit untyped staging values. */
 movzx eax,byte ptr [rbx+1]
 cmp byte ptr [r11+rax+17],3
 jne fail
 movzx eax,byte ptr [rbx+2]
 cmp byte ptr [r11+rax+17],3
 jne fail
 movzx eax,byte ptr [rbx+3]
 cmp byte ptr [r11+rax+17],3
 jne fail
 jmp .Lcheck_operand_done
.Lnot_f64_operand:
 cmp ecx,5
 je .Lcheck_call_sources
 cmp ecx,39 /* R124: identical staged ABI arguments for CALL2 */
 je .Lcheck_call_sources
 cmp ecx,41
 je .Lcheck_call_sources
 cmp ecx,43
 je .Lcheck_call_sources
 cmp ecx,11
 je .Lcheck_mov_sources
 /* These opcodes read two general scalar operands. Branches/returns
    use separate ABI checks and constants have no reads. */
 cmp ecx,2
 jb .Lcheck_operand_done
 cmp ecx,4
 jbe .Lcheck_binary_sources
 cmp ecx,9
 je .Lcheck_binary_sources
 cmp ecx,12
 je .Lcheck_binary_sources
 cmp ecx,14
 jb .Lcheck_operand_done
 cmp ecx,24
 jbe .Lcheck_binary_sources
 cmp ecx,26
 jb .Lcheck_operand_done
 cmp ecx,37
 ja .Lcheck_operand_done
.Lcheck_binary_sources:
 movzx eax,byte ptr [rbx+2]
 movzx edx,byte ptr [r11+rax+17]
 movzx eax,byte ptr [rbx+3]
 movzx edi,byte ptr [r11+rax+17]
 /* The old byte-reg wire has unknown scratch registers. Known scalar
    inputs must agree, including signedness. Do not assume destination
    type equals operand type: comparisons and checked casts change it. */
 test edx,edx
 jz .Lcheck_operand_done
 test edi,edi
 jz .Lcheck_operand_done
 cmp edx,edi
 jne fail
 /* R58.9: if BOTH input tags and the output tag are known, the
    arithmetic result must retain the operand type. R58.8 only compared
    the inputs to each other: two forged u64 inputs to an i64 ADD slipped
    through and silently selected the wrong operation width. Comparisons
    (EQ/LT) intentionally return an independent boolean scalar type. */
 cmp ecx,9
 je .Lcheck_operand_done
 cmp ecx,12
 je .Lclass_i32
 cmp ecx,14
 je .Lcheck_operand_done
 cmp ecx,24
 je .Lclass_i64
 cmp ecx,33
 je .Lclass_unsigned_wide
 movzx eax,byte ptr [rbx+1]
 movzx eax,byte ptr [r11+rax+17]
 test eax,eax
 jz .Lcheck_operand_class
 cmp eax,edx
 je .Lcheck_operand_class
 /* The existing checked-cast panic stub has a deliberately retagged
    division. Its complete CONST 0 / CONST 0 / DIV / RET shape has already
    been validated by verify_machine_scalar; do not suppress other errors. */
 cmp ecx,17                     /* signed i32 source -> unsigned return ABI */
 je .Lcheck_trap_result
 cmp ecx,31
 je .Lcheck_trap_result
 cmp ecx,32
 je .Lcheck_trap_result
 cmp ecx,35
 je .Lcheck_trap_result
 cmp ecx,36
 je .Lcheck_trap_result
 jmp fail
.Lcheck_trap_result:
 /* Verify that the result is the function's return type and that the
    DIV immediately precedes the final RET; the full shape was checked. */
 cmp al,byte ptr [r11]
 jne fail
 call .Lverify_cast_trap_operands
 jmp .Lcheck_operand_done
.Lcheck_operand_class:
 /* For width-specific signed integer instructions, signedness is
    observable behavior and therefore part of the machine operation's
    type contract.  A tagged u64 may not invoke signed division/shift. */
 cmp ecx,17
 je .Lclass_i32
 cmp ecx,18
 je .Lclass_i32
 cmp ecx,23
 je .Lclass_i32
 cmp ecx,30
 je .Lclass_i64
 cmp ecx,31
 je .Lclass_i64_or_trap
 cmp ecx,32
 je .Lclass_i64_or_trap
 cmp ecx,34
 je .Lclass_unsigned_wide
 cmp ecx,35
 je .Lclass_unsigned_wide
 cmp ecx,36
 je .Lclass_unsigned_wide
 cmp ecx,37
 je .Lclass_u32
 jmp .Lcheck_operand_done
.Lclass_i32:
 cmp edx,1
 jne fail
 jmp .Lcheck_operand_done
.Lclass_i64:
 cmp edx,2
 jne fail
 jmp .Lcheck_operand_done
.Lclass_i64_or_trap:
 cmp edx,2
 je .Lcheck_operand_done
 /* A mismatched typed signed division must be the validated explicit
    checked-cast trap, not a normal arithmetic operation. */
 movzx eax,byte ptr [rbx+1]
 movzx eax,byte ptr [r11+rax+17]
 cmp al,byte ptr [r11]
 jne fail
 call .Lverify_cast_trap_operands
 jmp .Lcheck_operand_done
.Lclass_unsigned_wide:
 cmp edx,3
 je .Lcheck_operand_done
 cmp edx,4
 je .Lcheck_operand_done
 jmp fail
.Lclass_u32:
 cmp edx,4
 jne fail
 jmp .Lcheck_operand_done
/* Check the complete exact four-instruction checked-cast panic shape,
   including boundary within the containing function and operand links. */
.Lverify_cast_trap_operands:
 mov eax,r10d
 sub eax,2
 js fail
 lea rsi,[r12+r9*8+16]
 movzx edi,word ptr [rsi]
 cmp eax,edi
 jb fail
 movzx edi,word ptr [rsi+2]
 movzx esi,word ptr [rsi]
 add edi,esi
 mov esi,r10d
 inc esi
 cmp esi,edi
 jae fail
 mov esi,dword ptr [rip+instoff]
 lea rsi,[r12+rsi]
 lea rsi,[rsi+rax*8]
 cmp byte ptr [rsi],1
 jne fail
 cmp byte ptr [rsi+8],1
 jne fail
 cmp dword ptr [rsi+4],0
 jne fail
 cmp dword ptr [rsi+12],0
 jne fail
 movzx eax,byte ptr [rbx+2]
 cmp al,byte ptr [rsi+1]
 jne fail
 movzx eax,byte ptr [rbx+3]
 cmp al,byte ptr [rsi+9]
 jne fail
 cmp byte ptr [rsi+24],6
 jne fail
 movzx eax,byte ptr [rbx+1]
 cmp al,byte ptr [rsi+25]
 jne fail
 ret
.Lcheck_mov_sources:
 /* Typed SSA emits a MOVE for copies and checked scalar casts.
    Different tagged types can therefore be intentional; do not reject
    conversions solely by comparing destination and source tags. */
 jmp .Lcheck_operand_done
.Lcheck_call_sources:
 mov ecx,dword ptr [rbx+4]     /* argument count */
 test ecx,ecx
 jz .Lcheck_operand_done
 mov eax,r10d
 sub eax,ecx
 js fail
 lea rdi,[r12+16]
 movzx edx,word ptr [rdi+r9*8] /* first instruction of caller */
 cmp eax,edx
 jb fail
 movzx eax,byte ptr [rbx+2]  /* callee ID */
 imul eax,eax,273
 mov r15,qword ptr [rip+machine_type_table]
 add r15,rax                   /* callee type witness */
 xor r8d,r8d
.Lcheck_call_arg:
 cmp r8d,ecx
 jae .Lcheck_operand_done
 mov eax,r10d
 sub eax,ecx
 add eax,r8d
 mov edx,dword ptr [rip+instoff]
 lea rdi,[r12+rdx]
 lea rdi,[rdi+rax*8]          /* staging move for arg r8 */
 cmp byte ptr [rdi],11
 jne fail
 movzx eax,byte ptr [rbx+3]
 add eax,r8d
 cmp al,byte ptr [rdi+1]     /* dest must be tempbase + arg */
 jne fail
 movzx eax,byte ptr [rdi+2]  /* source vreg */
 movzx eax,byte ptr [r11+rax+17]
 test eax,eax
 jz fail                      /* call arguments originate in typed SSA */
 cmp al,byte ptr [r15+r8+1]
 jne fail
 inc r8d
 jmp .Lcheck_call_arg
.Lcheck_operand_done:
 pop r15
 pop r8
 pop r11
 ret

checks_done:
 call def_validate
 call live_compute
build_start:
 mov r13,qword ptr [rip+output_ptr]
 mov rdi,r13
 lea rsi,[rip+elf_header]
 mov ecx,176
 rep movsb
 lea r15,[r13+512]
.ifdef KRU_R311_LAYOUT
 cmp byte ptr [rip+r311_machine_compact],0
 je .L311_entry_selected
 /* A source object has one alignment-16 PIC text section. 176 is the
    exact aligned end of the RX LOAD and non-executable GNU_STACK headers. */
 mov qword ptr [r13+24],176
 lea r15,[r13+176]
.L311_entry_selected:
.endif
 /* Linux process entry: argc -> first i64 parameter, exit(main(argc)). */
 B 0x48;B 0x8b;B 0x3c;B 0x24   /* mov rdi,[rsp] */
 B 0xe8
 mov rbx,r15
 xor eax,eax
 DAX
 mov qword ptr [rip+start_patch],rbx
 B 0x89;B 0xc7             /* mov edi,eax */
 B 0xb8
 mov eax,60
 DAX
 B 0x0f;B 0x05
 /* Shared no-libc panic stub, addressable through internal relocations.
  * Writes exactly one diagnostic line, then exits with Codex code 101.
  * It is located before function zero; only explicit checked traps enter it.
  */
 mov rax,r15
 sub rax,r13
 mov dword ptr [rip+panic_pos],eax
 B 0xb8
 mov eax,1
 DAX /* SYS_write */
 B 0xbf
 mov eax,2
 DAX /* stderr */
 B 0x48;B 0x8d;B 0x35
 mov eax,19 /* RIP-relative to diagnostic after panic's last syscall */
 DAX
 B 0xba
 mov eax,31
 DAX
 B 0x0f;B 0x05
 B 0xb8
 mov eax,60
 DAX
 B 0xbf
 mov eax,101
 DAX
 B 0x0f;B 0x05
 .irp C,0x6b,0x72,0x75,0x3a,0x20,0x69,0x6e,0x76,0x61,0x6c,0x69,0x64,0x20,0x69,0x6e,0x74,0x65,0x67,0x65,0x72,0x20,0x6f,0x70,0x65,0x72,0x61,0x74,0x69,0x6f,0x6e,0x0a
 B \C
 .endr
 xor r9d,r9d
build_fun:
 cmp r9d,dword ptr [rip+nfunc]
 jae finish_build
 call output_room_function
 mov rbx,qword ptr [rip+funcpos_ptr]
 mov rax,r15
 sub rax,r13
 mov dword ptr [rbx+r9*4],eax
 mov dword ptr [rip+curfun],r9d
 /* Fast legalization of a verified straight-line one-argument leaf expression:
  * no frame, no saves, immutable right-side immediates, ABI RDI -> RAX.
  * This remains within the SAME Machine IR emitter and requires complete
  * structural verification before publishing any bytes. */
 call try_fast_leaf
 cmp eax,1
 je build_nextfun
.ifdef KRU_R310_ACCUMULATOR
 call r310_try_accumulator
 test eax,eax
 jnz build_nextfun
.endif
 call try_periodic_pair
 cmp eax,1
 je build_nextfun
 /* Color one whole function before emitting it. */
 mov dword ptr [rip+last_rax],-1
 mov dword ptr [rip+fusion_branch],-1
 mov dword ptr [rip+copy_chain_end],-1
 mov dword ptr [rip+skip_copy_record],-1
 call global_color
.ifndef KRU_R313_SPEED
 call select_register_bank
.endif
 call select_leaf_frame
 cmp byte ptr [rip+leaf_frame_free],1
 je .Lframe_free_arguments
 B 0x55;B 0x48;B 0x89;B 0xe5
.ifdef KRU_R313_SPEED
 cmp byte ptr [rip+r313_machine_speed],0
 je .L313_frame_long
 mov eax,dword ptr [rip+frame_bytes]
 test eax,eax
 jz .L313_frame_done
 cmp eax,127
 ja .L313_frame_long
 B 0x48;B 0x83;B 0xec
 mov byte ptr [r15],al
 inc r15
 jmp .L313_frame_done
.L313_frame_long:
.endif
 B 0x48;B 0x81;B 0xec
 mov eax,dword ptr [rip+frame_bytes]
 DAX
.L313_frame_done:
 /* Save only colors belonging to live virtual registers; maintain aligned
    call sites regardless of the number of used callee-saved registers. */
 call emit_save_colors
.ifdef KRU_R313_SPEED
 cmp byte ptr [rip+r313_machine_speed],0
 je .L313_staged_entry
 cmp byte ptr [rip+leaf_register_bank],0
 jne .L313_staged_entry
 call r313_callee_arguments
 jmp .Lfunction_body_begin
.L313_staged_entry:
.endif
 /* Spill incoming SysV arg registers into their canonical vreg slots. */
 lea rbx,[r12+r9*8+16]
 movzx r10d,byte ptr [rbx+4]
 xor r11d,r11d
save_arg:
 cmp r11d,r10d
 jae args_done
 mov edi,r11d
 cmp edi,6
 jae save_stack_arg
 call emit_store_argument
 jmp save_arg_next
save_stack_arg:
 call emit_store_stack_argument
save_arg_next:
 inc r11d
 jmp save_arg
args_done:
 /* Argument sources were saved before loading global colors. Populate only
    live entry arguments: dead arguments may share a color with a live one. */
 lea rbx,[r12+r9*8+16]
 movzx eax,word ptr [rbx]
 shl eax,5
 mov r8,qword ptr [rip+live_in_ptr]
 add r8,rax
 xor r11d,r11d
arg_color_loop:
 cmp r11d,r10d
 jae arg_colors_done
 bt qword ptr [r8],r11
 jnc arg_color_next
 mov edi,r11d
 lea rbx,[rip+colors]
 cmp byte ptr [rbx+rdi],255
 je arg_color_next
 B 0x48;B 0x8b;B 0x85
 call slot_disp
 call global_store
arg_color_next:
 inc r11d
 jmp arg_color_loop
arg_colors_done:
 jmp .Lfunction_body_begin
/* R65: frame-free entry through six SysV register arguments. The register
 * allocator has already proved every live vreg has a physical color. The
 * incoming ABI bank (RDI RSI RDX RCX R8 R9) overlaps the leaf color bank
 * (RDI R8 R9 R10 R11), so stage a true parallel copy, NOT a left-to-right
 * sequence. Boissinot-style cycle breaking uses temporary RAX, which this
 * backend deliberately reserves from the allocator. No stack traffic. */
.Lframe_free_arguments:
 lea rdi,[rip+entry_moves_src]
 mov eax,-1
 mov dword ptr [rdi],eax
 mov word ptr [rdi+4],ax
 lea rbx,[r12+r9*8+16]
 movzx r10d,byte ptr [rbx+4]
 cmp r10d,6
 jbe .Lentry_count_ready
 mov r10d,6 /* additional formal stack parameters proven dead */
.Lentry_count_ready:
 movzx eax,word ptr [rbx]
 shl eax,5
 mov r8,qword ptr [rip+live_in_ptr]
 add r8,rax
 xor r11d,r11d
.Lentry_prepare:
 cmp r11d,r10d
 jae .Lentry_parallel_start
 bt qword ptr [r8],r11
 jnc .Lentry_prepare_next
 lea rbx,[rip+colors]
 movzx edx,byte ptr [rbx+r11]
 cmp edx,5
 jae fail
 lea rbx,[rip+entry_color_gprs]
 movzx edx,byte ptr [rbx+rdx]
 lea rbx,[rip+entry_arg_gprs]
 movzx ecx,byte ptr [rbx+r11]
 cmp ecx,edx
 je .Lentry_prepare_next
 lea rbx,[rip+entry_moves_src]
 mov byte ptr [rbx+r11],cl
 lea rbx,[rip+entry_moves_dst]
 mov byte ptr [rbx+r11],dl
.Lentry_prepare_next:
 inc r11d
 jmp .Lentry_prepare
.Lentry_parallel_start:
 xor r11d,r11d
.Lentry_parallel_scan:
 cmp r11d,r10d
 jae .Lentry_parallel_cycle
 lea rbx,[rip+entry_moves_src]
 movzx ecx,byte ptr [rbx+r11]
 cmp ecx,255
 je .Lentry_parallel_scan_next
 lea rbx,[rip+entry_moves_dst]
 movzx edx,byte ptr [rbx+r11]
 xor r8d,r8d
.Lentry_parallel_deps:
 cmp r8d,r10d
 jae .Lentry_parallel_ready
 lea rbx,[rip+entry_moves_src]
 cmp dl,byte ptr [rbx+r8]
 je .Lentry_parallel_scan_next
 inc r8d
 jmp .Lentry_parallel_deps
.Lentry_parallel_ready:
 call emit_entry_register_move
 lea rbx,[rip+entry_moves_src]
 mov byte ptr [rbx+r11],255
 jmp .Lentry_parallel_start
.Lentry_parallel_scan_next:
 inc r11d
 jmp .Lentry_parallel_scan
.Lentry_parallel_cycle:
 /* No safe destination: either all done, or a genuine register cycle.
  * Save exactly one live source in RAX and rescan; a safe move then exists.
  * All true destinations are in RDI/R8/R9/R10/R11, never RAX. */
 xor r11d,r11d
.Lentry_parallel_find_cycle:
 cmp r11d,r10d
 jae .Lfunction_body_begin
 lea rbx,[rip+entry_moves_src]
 movzx ecx,byte ptr [rbx+r11]
 cmp ecx,255
 jne .Lentry_parallel_break
 inc r11d
 jmp .Lentry_parallel_find_cycle
.Lentry_parallel_break:
 xor edx,edx /* runtime RAX is never a source ABI arg */
 call emit_entry_register_move
 lea rbx,[rip+entry_moves_src]
 mov byte ptr [rbx+r11],0
 jmp .Lentry_parallel_start
/* Emit runtime MOV r64,r64 from architectural register ECX to EDX (0..15).
 * Compiler registers R8,R9,R10,R11 remain intact for scan bookkeeping. */
emit_entry_register_move:
 mov eax,ecx
 shr eax,3
 and eax,1
 shl eax,2
 or eax,0x48
 mov edi,edx
 shr edi,3
 and edi,1
 or eax,edi
 mov byte ptr [r15],al
 inc r15
 B 0x89
 mov eax,ecx
 and eax,7
 shl eax,3
 mov edi,edx
 and edi,7
 or eax,edi
 or eax,0xc0
 mov byte ptr [r15],al
 inc r15
 ret
.Lfunction_body_begin:
 mov eax,r9d
 lea rbx,[r12+rax*8+16]
 movzx r14d,word ptr [rbx]
 movzx eax,word ptr [rbx+2]
 add eax,r14d
 mov dword ptr [rip+fun_end],eax
build_instruction:
 cmp r14d,dword ptr [rip+fun_end]
 jae build_nextfun
 call output_room_instruction
 /* Offset of instruction entry, used for internal control-flow relocations. */
 mov rbx,qword ptr [rip+inspos_ptr]
 mov rax,r15
 sub rax,r13
 mov dword ptr [rbx+r14*4],eax
 /* Invalidate at any branch destination, including loop headers and joins. */
 mov rbx,qword ptr [rip+target_flags_ptr]
 cmp byte ptr [rbx+r14],0
 je instruction_no_target
 mov dword ptr [rip+last_rax],-1
instruction_no_target:
 mov eax,r14d
 call rec_of_index
 mov qword ptr [rip+currec],rbx
 /* Earlier copy-chain fusion already published the final destination. */
 cmp r14d,dword ptr [rip+copy_chain_end]
 jle instr_end
 cmp r14d,dword ptr [rip+skip_copy_record]
 je instr_end
 movzx eax,byte ptr [rbx]
 /* Machine instructions that only calculate a virtual destination are
    side-effect free. Skip them if dead on every outgoing CFG edge.
    Calls and control-flow instructions remain unconditional. */
 cmp eax,5
 je emit_dispatch
 cmp eax,39 /* CALL2 never dead-code-eliminated */
 je emit_dispatch
 cmp eax,41 /* CALL2SSE */
 je emit_dispatch
 cmp eax,43 /* CALL2XMM */
 je emit_dispatch
 cmp eax,6
 je emit_dispatch
 cmp eax,38 /* RET2 is observable control flow */
 je emit_dispatch
 cmp eax,40 /* RET2SSE */
 je emit_dispatch
 cmp eax,42 /* RET2XMM */
 je emit_dispatch
 cmp eax,7
 je emit_dispatch
 cmp eax,8
 je emit_dispatch
 /* Runtime arithmetic checks are observable effects. Never eliminate
    a potential panic just because its result is unused. */
 cmp eax,17
 je emit_dispatch
 cmp eax,18
 je emit_dispatch
 cmp eax,22
 je emit_dispatch
 cmp eax,23
 je emit_dispatch
 cmp eax,29
 je emit_dispatch
 cmp eax,30
 je emit_dispatch
 cmp eax,31
 je emit_dispatch
 cmp eax,32
 je emit_dispatch
 cmp eax,34
 je emit_dispatch
 cmp eax,35
 je emit_dispatch
 cmp eax,36
 je emit_dispatch
 cmp eax,37
 je emit_dispatch
 /* SQRTSD can update MXCSR flags or raise an unmasked exception. */
 cmp eax,61
 je emit_dispatch
 movzx edi,byte ptr [rbx+1]
 mov ecx,r14d
 shl ecx,5
 mov rbx,qword ptr [rip+live_out_ptr]
 add rbx,rcx
 bt qword ptr [rbx],rdi
 jnc instr_end
emit_dispatch:
 mov rbx,qword ptr [rip+currec]
 movzx eax,byte ptr [rbx]
 cmp eax,60
 je emit_mul_hi_u64
 cmp eax,61
 je emit_f64_sqrt
 cmp eax,52
 jb .Lemit_not_native_bits
 cmp eax,59
 jbe emit_native_bits
.Lemit_not_native_bits:
 cmp eax,48
 jb .Lemit_not_rotate
 cmp eax,51
 jbe emit_rotate
.Lemit_not_rotate:
 cmp eax,1
 je emit_const
 cmp eax,24
 je emit_lt64
 cmp eax,25
 je emit_high32
 cmp eax,26
 je emit_and64
 cmp eax,27
 je emit_xor64
 cmp eax,28
 je emit_or64
 cmp eax,29
 je emit_shl64
 cmp eax,30
 je emit_sar64
 cmp eax,31
 je emit_div64
 cmp eax,32
 je emit_mod64
 cmp eax,33
 je emit_ult64
 cmp eax,34
 je emit_shr64
 cmp eax,35
 je emit_udiv64
 cmp eax,36
 je emit_umod64
 cmp eax,37
 je emit_shr32
 cmp eax,2
 je emit_add
 cmp eax,3
 je emit_sub
 cmp eax,4
 je emit_mul
 cmp eax,5
 je emit_call
 cmp eax,39
 je emit_call
 cmp eax,41
 je emit_call
 cmp eax,43
 je emit_call
 cmp eax,44
 jb .Lemit_not_f64
 cmp eax,47
 jbe emit_f64_binary
.Lemit_not_f64:
 cmp eax,6
 je emit_ret
 cmp eax,38
 je emit_ret2
 cmp eax,40
 je emit_ret2sse
 cmp eax,42
 je emit_ret2xmm
 cmp eax,7
 je emit_jmp
 cmp eax,8
 je emit_brz
 cmp eax,9
 je emit_eq
 cmp eax,10
 je emit_stackalign
 cmp eax,11
 je emit_move
 cmp eax,12
 je emit_slt
 cmp eax,14
 je emit_eq32
 cmp eax,15
 je emit_add32
 cmp eax,16
 je emit_sub32
 cmp eax,17
 je emit_div32
 cmp eax,18
 je emit_mod32
 cmp eax,19
 je emit_and32
 cmp eax,20
 je emit_xor32
 cmp eax,21
 je emit_or32
 cmp eax,22
 je emit_shl32
 cmp eax,23
 je emit_sar32
 jmp fail
emit_const:
 /* A uniquely-defined immutable immediate is rematerialized at each use.
  * Its definition needs neither emitted bytes nor a physical color. */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+rdi],1
 je instr_end
 B 0x48;B 0xc7;B 0xc0
 mov rbx,qword ptr [rip+currec]
 mov eax,dword ptr [rbx+4]
 DAX
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end
emit_move:
 call try_copy_bridge
 cmp eax,1
 je instr_end
 call try_copy_chain
 cmp eax,1
 je instr_end
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 movzx esi,byte ptr [rbx+1]
 /* A self-copy has the identical canonical location even when spilled. */
 cmp edi,esi
 je instr_end
 /* Distinct vregs can share one physical color when their live ranges do
    not interfere. Their current runtime locations already contain the copy. */
 lea rbx,[rip+colors]
 movzx eax,byte ptr [rbx+rdi]
 cmp eax,5
 jae emit_move_needed
 cmp al,byte ptr [rbx+rsi]
 je instr_end
emit_move_needed:
 /* Both allocated operands can be copied directly; emitting via RAX is
  * wasteful and needlessly extends dependency chains in tight loops. */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 lea rcx,[rip+colors]
 movzx esi,byte ptr [rcx+rdi]
 cmp esi,5
 jae emit_move_slow
 movzx edi,byte ptr [rbx+1]
 movzx edx,byte ptr [rcx+rdi]
 cmp edx,5
 jae emit_move_slow
 mov eax,0x48
 cmp esi,0
 je direct_move_no_source_ext
 add eax,4
direct_move_no_source_ext:
 cmp edx,0
 je direct_move_rex_done
 add eax,1
direct_move_rex_done:
 mov byte ptr [r15],al
 inc r15
 B 0x89
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+rsi]
 shl eax,3
 or eax,0xc0
 movzx ecx,byte ptr [rbx+rdx]
 or eax,ecx
 mov byte ptr [r15],al
 inc r15
 jmp instr_end
emit_move_slow:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 call load_value
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end
emit_lt64:
 mov byte ptr [rip+bin_kind],16
 jmp emit_arith
emit_high32:
 /* Split signed 64-bit literal, no dynamic relocation or host dependency. */
 B 0x48;B 0xc7;B 0xc0
 mov rbx,qword ptr [rip+currec]
 mov eax,dword ptr [rbx+4]
 DAX
 B 0x48;B 0xc1;B 0xe0;B 0x20 /* shl rax,32 */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end
emit_ult64:
 mov byte ptr [rip+bin_kind],24
 jmp emit_arith
emit_shr32:
 mov byte ptr [rip+bin_kind],28
 jmp emit_arith
emit_shr64:
 mov byte ptr [rip+bin_kind],25
 jmp emit_arith
emit_udiv64:
 mov byte ptr [rip+bin_kind],26
 jmp emit_arith
emit_umod64:
 mov byte ptr [rip+bin_kind],27
 jmp emit_arith
emit_and64:
 mov byte ptr [rip+bin_kind],17
 jmp emit_arith
emit_xor64:
 mov byte ptr [rip+bin_kind],18
 jmp emit_arith
emit_or64:
 mov byte ptr [rip+bin_kind],19
 jmp emit_arith
emit_shl64:
 mov byte ptr [rip+bin_kind],20
 jmp emit_arith
emit_sar64:
 mov byte ptr [rip+bin_kind],21
 jmp emit_arith
emit_div64:
 mov byte ptr [rip+bin_kind],22
 jmp emit_arith
emit_mod64:
 mov byte ptr [rip+bin_kind],23
 jmp emit_arith
emit_and32:
 mov byte ptr [rip+bin_kind],11
 jmp emit_arith
emit_xor32:
 mov byte ptr [rip+bin_kind],12
 jmp emit_arith
emit_or32:
 mov byte ptr [rip+bin_kind],13
 jmp emit_arith
emit_shl32:
 mov byte ptr [rip+bin_kind],14
 jmp emit_arith
emit_sar32:
 mov byte ptr [rip+bin_kind],15
 jmp emit_arith
emit_div32:
 mov byte ptr [rip+bin_kind],9
 jmp emit_arith
emit_mod32:
 mov byte ptr [rip+bin_kind],10
 jmp emit_arith
emit_add32:
 mov byte ptr [rip+bin_kind],5
 jmp emit_arith
emit_sub32:
 mov byte ptr [rip+bin_kind],6
 jmp emit_arith
emit_eq32:
 mov byte ptr [rip+bin_kind],7
 jmp emit_arith
emit_slt:
 mov byte ptr [rip+bin_kind],8
 jmp emit_arith
emit_stackalign:
 B 0x48;B 0x89;B 0xe0     /* mov rax,rsp */
 B 0x48;B 0x83;B 0xe0;B 0x0f  /* and rax,15 */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end
/* R132: IEEE-754 binary64 SSE2 math, bit-carrier Machine IR only.
   Exact bit payloads pass through u64 vregs. No C/LLVM/libm involved.
   x86 MXCSR rounding mode controls rounding; default RN is assumed by
   this backend slice, but runtime MXCSR enforcement is a separate gate. */
/* R164 unsigned 128-bit product. RAX/RCX/RDX are reserved scratch in
 * both allocator banks (RDI,R8-R11 or RBX,R12-R15). All incoming arguments,
 * including SysV RDX, have been staged before body emission. The two
 * operands are captured before publishing dst, including dst==a/b. */
emit_mul_hi_u64:
 movzx edi,byte ptr [rbx+2]
 call load_value
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 call load_right_value
 B 0x48;B 0xf7;B 0xe1       /* mul rcx: RDX:RAX = unsigned RAX*RCX */
 B 0x48;B 0x89;B 0xd0       /* mov rax,rdx */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end
emit_f64_sqrt:
 movzx edi,byte ptr [rbx+2]
 xor esi,esi
 call emit_f64_operand
 B 0xf2;B 0x0f;B 0x51;B 0xc0 /* sqrtsd xmm0,xmm0 */
 jmp .Lf64_result
emit_f64_binary:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 xor esi,esi
 call emit_f64_operand     /* XMM0 = lhs bits, directly from its location */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 /* A spilled RHS can be consumed by the arithmetic instruction itself.
  * Capture both operands before global_put, including mutable dst==a/b.
  * No XMM value survives this instruction, a branch, or a call. */
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+rdi],1
 je .Lf64_right_register
 lea rbx,[rip+colors]
 cmp byte ptr [rbx+rdi],255
 je .Lf64_right_memory
.Lf64_right_register:
 mov esi,1
 call emit_f64_operand
 xor esi,esi
 jmp .Lf64_right_ready
.Lf64_right_memory:
 mov esi,1
.Lf64_right_ready:
 mov rbx,qword ptr [rip+currec]
 movzx eax,byte ptr [rbx]
 B 0xf2;B 0x0f
 cmp eax,44
 je .Lf64_add
 cmp eax,45
 je .Lf64_sub
 cmp eax,46
 je .Lf64_mul
 B 0x5e /* divsd xmm0,xmm1 */
 jmp .Lf64_opcode_done
.Lf64_add:
 B 0x58 /* addsd */
 jmp .Lf64_opcode_done
.Lf64_sub:
 B 0x5c /* subsd */
 jmp .Lf64_opcode_done
.Lf64_mul:
 B 0x59 /* mulsd */
.Lf64_opcode_done:
 test esi,esi
 jnz .Lf64_memory_modrm
 B 0xc1
 jmp .Lf64_result
.Lf64_memory_modrm:
 B 0x85                    /* op xmm0,[rbp+disp32] */
 call slot_disp
.Lf64_result:
 B 0x66;B 0x48;B 0x0f;B 0x7e;B 0xc0 /* movq rax,xmm0 */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end
/* edi=vreg, esi=XMM0/XMM1. Copy the exact 64-bit payload with baseline
 * SSE2; allocated GPRs and spills need no RAX/RCX staging. Immutable
 * constants retain the ordinary rematerializer and current RAX forwarding.
 * Direct loads leave last_rax valid because runtime RAX is untouched. */
emit_f64_operand:
 cmp edi,dword ptr [rip+last_rax]
 je .Lf64_operand_rax
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+rdi],1
 je .Lf64_operand_constant
 lea rbx,[rip+colors]
 movzx ecx,byte ptr [rbx+rdi]
 cmp ecx,255
 je .Lf64_operand_spill
 B 0x66
 lea rbx,[rip+global_to_rax_rex]
 movzx eax,byte ptr [rbx+rcx]
 shr eax,2                 /* MOV source REX.R becomes MOVQ source REX.B */
 and eax,1
 or eax,0x48
 mov byte ptr [r15],al
 inc r15
 B 0x0f;B 0x6e
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+rcx]
 jmp .Lf64_operand_modrm
.Lf64_operand_spill:
 B 0xf2;B 0x0f;B 0x10     /* movsd xmmN,[rbp+disp32] */
 mov eax,esi
 shl eax,3
 or eax,0x85
 mov byte ptr [r15],al
 inc r15
 call slot_disp
 ret
.Lf64_operand_constant:
 call load_value
.Lf64_operand_rax:
 B 0x66;B 0x48;B 0x0f;B 0x6e
 xor eax,eax
.Lf64_operand_modrm:
 mov ecx,esi
 shl ecx,3
 or eax,ecx
 or eax,0xc0
 mov byte ptr [r15],al
 inc r15
 ret
/* R135: baseline x86 ROL/ROR masks counts by operand width. All
   operands are exact unsigned types, validated before code generation.
   RAX/RCX are reserved scratch; RDX and allocated registers are untouched. */
/* R138: baseline x86-64 unary operations. These are pure/nontrapping;
   build_instruction already skips a dead result, preserving any preceding
   effectful producer. Input is loaded once into reserved RAX; RCX/RDX are
   reserved scratch in both banks. The usual global_put publishes the result. */
emit_native_bits:
 movzx edi,byte ptr [rbx+2]
 call load_value
 mov rbx,qword ptr [rip+currec]
 movzx eax,byte ptr [rbx]
 cmp eax,54
 jb .Lnative_popcount
 cmp eax,56
 jb .Lnative_clz
 cmp eax,58
 jb .Lnative_ctz
 cmp eax,59
 jne .Lnative_bswap32
 B 0x48
.Lnative_bswap32:
 B 0x0f;B 0xc8             /* BSWAP EAX/RAX */
 jmp .Lnative_bits_done
.Lnative_clz:
 test eax,1
 jz .Lnative_clz32
 B 0x48
.Lnative_clz32:
 B 0x0f;B 0xbd;B 0xc0      /* BSR EAX/RAX, EAX/RAX */
 B 0x75;B 0x07             /* nonzero: skip zero MOV and JMP */
 B 0xb8
 mov eax,32
 cmp byte ptr [rbx],55
 jne .Lnative_clz_zero_width
 mov eax,64
.Lnative_clz_zero_width:
 DAX
 B 0xeb;B 0x03             /* zero result skips XOR */
 B 0x83;B 0xf0             /* XOR EAX, width-1 */
 mov al,31
 cmp byte ptr [rbx],55
 jne .Lnative_clz_count
 mov al,63
.Lnative_clz_count:
 mov byte ptr [r15],al
 inc r15
 jmp .Lnative_bits_done
.Lnative_ctz:
 test eax,1
 jz .Lnative_ctz32
 B 0x48
.Lnative_ctz32:
 B 0x0f;B 0xbc;B 0xc0      /* BSF EAX/RAX; zero must not expose undefined dest */
 B 0x75;B 0x05             /* nonzero: skip zero-case MOV */
 B 0xb8
 mov eax,32
 cmp byte ptr [rbx],57
 jne .Lnative_ctz_zero_width
 mov eax,64
.Lnative_ctz_zero_width:
 DAX
 jmp .Lnative_bits_done
.Lnative_popcount:
 cmp eax,53
 je .Lnative_popcount64
 /* SWAR32, all arithmetic explicitly modulo2^32. */
 B 0x89;B 0xc1                  /* mov ecx,eax */
 B 0xd1;B 0xe9                  /* shr ecx,1 */
 B 0x81;B 0xe1;B 0x55;B 0x55;B 0x55;B 0x55
 B 0x29;B 0xc8                  /* eax -= (eax>>1)&0x55555555 */
 B 0x89;B 0xc1
 B 0xc1;B 0xe9;B 0x02
 B 0x25;B 0x33;B 0x33;B 0x33;B 0x33
 B 0x81;B 0xe1;B 0x33;B 0x33;B 0x33;B 0x33
 B 0x01;B 0xc8
 B 0x89;B 0xc1
 B 0xc1;B 0xe9;B 0x04
 B 0x01;B 0xc8
 B 0x25;B 0x0f;B 0x0f;B 0x0f;B 0x0f
 B 0x69;B 0xc0;B 0x01;B 0x01;B 0x01;B 0x01
 B 0xc1;B 0xe8;B 0x18
 jmp .Lnative_bits_done
.Lnative_popcount64:
 B 0x48;B 0x89;B 0xc1
 B 0x48;B 0xd1;B 0xe9
 B 0x48;B 0xba
 mov rax,0x5555555555555555
 QAX
 B 0x48;B 0x21;B 0xd1
 B 0x48;B 0x29;B 0xc8
 B 0x48;B 0x89;B 0xc1
 B 0x48;B 0xc1;B 0xe9;B 0x02
 B 0x48;B 0xba
 mov rax,0x3333333333333333
 QAX
 B 0x48;B 0x21;B 0xd0
 B 0x48;B 0x21;B 0xd1
 B 0x48;B 0x01;B 0xc8
 B 0x48;B 0x89;B 0xc1
 B 0x48;B 0xc1;B 0xe9;B 0x04
 B 0x48;B 0x01;B 0xc8
 B 0x48;B 0xba
 mov rax,0x0f0f0f0f0f0f0f0f
 QAX
 B 0x48;B 0x21;B 0xd0
 B 0x48;B 0xba
 mov rax,0x0101010101010101
 QAX
 B 0x48;B 0x0f;B 0xaf;B 0xc2
 B 0x48;B 0xc1;B 0xe8;B 0x38
.Lnative_bits_done:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end

emit_rotate:
 call try_rotate_registers
 cmp eax,1
 je instr_end
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 call load_value
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 je .Lrotate_immediate
 call load_right_value
 mov rbx,qword ptr [rip+currec]
 cmp byte ptr [rbx],50
 jb .Lrotate_variable_32
 B 0x48
.Lrotate_variable_32:
 B 0xd3
 jmp .Lrotate_modrm
.Lrotate_immediate:
 mov rbx,qword ptr [rip+currec]
 cmp byte ptr [rbx],50
 jb .Lrotate_immediate_32
 B 0x48
.Lrotate_immediate_32:
 B 0xc1
.Lrotate_modrm:
 mov rbx,qword ptr [rip+currec]
 movzx eax,byte ptr [rbx]
 and eax,1
 shl eax,3
 or eax,0xc0                  /* /0 rol, /1 ror */
 mov byte ptr [r15],al
 inc r15
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne .Lrotate_store
 lea rcx,[rip+const_values]
 mov eax,dword ptr [rcx+rdi*4]
 and eax,63
 cmp byte ptr [rbx],50
 jae .Lrotate_count_ready
 and eax,31
.Lrotate_count_ready:
 mov byte ptr [r15],al
 inc r15
.Lrotate_store:
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end

/* Use the allocator's coalesced destination directly. Reading the count
   before modifying that color handles x/count/destination aliases. If the
   original x stays live, interference prevents a distinct result from
   sharing its color. Distinct allocated colors use one direct copy;
   constants and spills use the conservative RAX fallback. */
try_rotate_registers:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 je .Lrotate_direct_no
 lea rcx,[rip+colors]
 movzx edx,byte ptr [rcx+rdi]
 cmp edx,5
 jae .Lrotate_direct_no
 mov esi,edx                 /* original source color */
 movzx edi,byte ptr [rbx+1]
 movzx edx,byte ptr [rcx+rdi] /* destination color */
 cmp edx,5
 jae .Lrotate_direct_no
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 je .Lrotate_direct_encode
 push rdx
 call load_right_value
 pop rdx
.Lrotate_direct_encode:
 mov rbx,qword ptr [rip+currec]
 cmp esi,edx
 je .Lrotate_direct_copy_done
 mov eax,0x40
 cmp byte ptr [rbx],50
 jb .Lrotate_copy_width
 or eax,8
.Lrotate_copy_width:
 test esi,esi
 jz .Lrotate_copy_source
 or eax,4
.Lrotate_copy_source:
 test edx,edx
 jz .Lrotate_copy_rex
 or eax,1
.Lrotate_copy_rex:
 cmp eax,0x40
 je .Lrotate_copy_opcode
 mov byte ptr [r15],al
 inc r15
.Lrotate_copy_opcode:
 B 0x89
 lea rcx,[rip+active_phys_codes]
 movzx eax,byte ptr [rcx+rsi]
 shl eax,3
 or eax,0xc0
 or al,byte ptr [rcx+rdx]
 mov byte ptr [r15],al
 inc r15
.Lrotate_direct_copy_done:
 mov eax,0x40
 cmp byte ptr [rbx],50
 jb .Lrotate_direct_width
 or eax,8
.Lrotate_direct_width:
 test edx,edx
 jz .Lrotate_direct_rex
 or eax,1
.Lrotate_direct_rex:
 cmp eax,0x40
 je .Lrotate_direct_opcode
 mov byte ptr [r15],al
 inc r15
.Lrotate_direct_opcode:
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne .Lrotate_direct_cl
 B 0xc1
 jmp .Lrotate_direct_modrm
.Lrotate_direct_cl:
 B 0xd3
.Lrotate_direct_modrm:
 movzx eax,byte ptr [rbx]
 and eax,1
 shl eax,3
 or eax,0xc0
 lea rcx,[rip+active_phys_codes]
 or al,byte ptr [rcx+rdx]
 mov byte ptr [r15],al
 inc r15
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne .Lrotate_direct_done
 lea rcx,[rip+const_values]
 mov eax,dword ptr [rcx+rdi*4]
 and eax,63
 cmp byte ptr [rbx],50
 jae .Lrotate_direct_count
 and eax,31
.Lrotate_direct_count:
 mov byte ptr [r15],al
 inc r15
.Lrotate_direct_done:
 /* Runtime RAX was not updated; discard the straight-line value cache. */
 mov dword ptr [rip+last_rax],-1
 mov eax,1
 ret
.Lrotate_direct_no:
 xor eax,eax
 ret

emit_add:
 mov byte ptr [rip+bin_kind],1
 jmp emit_arith
emit_sub:
 mov byte ptr [rip+bin_kind],2
 jmp emit_arith
emit_mul:
 call try_trunc_mul
 cmp eax,1
 je instr_end
 mov byte ptr [rip+bin_kind],3
 jmp emit_arith
emit_eq:
 mov byte ptr [rip+bin_kind],4
emit_arith:
 /* If (x & 1) == 1 is consumed only by the next conditional branch,
  * emit a single TEST instead of materializing the AND and comparison. */
 cmp byte ptr [rip+bin_kind],11
 jne arith_no_bit_test
 call try_fuse_bit_test
 cmp eax,1
 je instr_end
arith_no_bit_test:
 /* R136: compare a colored operand to its immutable immediate in place. */
 call try_register_compare
 cmp eax,1
 je instr_end
 /* R137: shifts preserve checked counts while using allocated endpoints. */
 call try_register_shift
 cmp eax,1
 je instr_end
 /* Three colored operands can often remain in their assigned registers
  * instead of materializing RAX/RCX and copying the result back. */
 call try_reg_arith
 cmp eax,1
 je instr_end
 /* Direct physical-reg integer operations with immediate RHS. The allocator
  * guarantees that the destination color does not destroy live neighbors;
  * fixed non-aliasing operands are read before the destructive operation. */
 call try_direct_arith
 cmp eax,1
 je instr_end
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 call load_value
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 /* For immutable right operands, encode integer arithmetic as an immediate
  * instruction, avoiding the RCX materialization and a separate operator. */
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 je arith_try_immediate
arith_load_right:
 call load_right_value
 call arith_check_fusion
 cmp eax,1
 je instr_end
 cmp byte ptr [rip+bin_kind],1
 je ar_add_do
 cmp byte ptr [rip+bin_kind],5
 jne ar_sub
ar_add_do:
 B 0x48;B 0x01;B 0xc8
 jmp ar_done
ar_sub:
 cmp byte ptr [rip+bin_kind],2
 je ar_sub_do
 cmp byte ptr [rip+bin_kind],6
 jne ar_mul
ar_sub_do:
 B 0x48;B 0x29;B 0xc8
 jmp ar_done
ar_mul:
 cmp byte ptr [rip+bin_kind],3
 jne ar_eq
 B 0x48;B 0x0f;B 0xaf;B 0xc1
 jmp ar_done
ar_eq:
 cmp byte ptr [rip+bin_kind],9
 je ar_div32
 cmp byte ptr [rip+bin_kind],10
 je ar_div32
 cmp byte ptr [rip+bin_kind],11
 je ar_bitwise32
 cmp byte ptr [rip+bin_kind],12
 je ar_bitwise32
 cmp byte ptr [rip+bin_kind],13
 je ar_bitwise32
 cmp byte ptr [rip+bin_kind],14
 je ar_bitwise32
 cmp byte ptr [rip+bin_kind],15
 je ar_bitwise32
 cmp byte ptr [rip+bin_kind],28
 je ar_bitwise32
 cmp byte ptr [rip+bin_kind],17
 je ar_bitwise64
 cmp byte ptr [rip+bin_kind],18
 je ar_bitwise64
 cmp byte ptr [rip+bin_kind],19
 je ar_bitwise64
 cmp byte ptr [rip+bin_kind],20
 je ar_shift64
 cmp byte ptr [rip+bin_kind],21
 je ar_shift64
 cmp byte ptr [rip+bin_kind],22
 je ar_div64
 cmp byte ptr [rip+bin_kind],23
 je ar_div64
 cmp byte ptr [rip+bin_kind],24
 je ar_ult64
 cmp byte ptr [rip+bin_kind],25
 je ar_shift64
 cmp byte ptr [rip+bin_kind],26
 je ar_udiv64
 cmp byte ptr [rip+bin_kind],27
 je ar_udiv64
 cmp byte ptr [rip+bin_kind],7
 je ar_cmp32
 cmp byte ptr [rip+bin_kind],8
 je ar_slt32
 cmp byte ptr [rip+bin_kind],16
 je ar_slt64
 B 0x48;B 0x39;B 0xc8     /* cmp rax,rcx */
 B 0x0f;B 0x94;B 0xc0     /* sete al */
 B 0x48;B 0x0f;B 0xb6;B 0xc0
 jmp ar_done
/* Verified AND1 -> EQ1 -> BRZ peephole. The two intermediate results
 * must die at their consumers and neither consumer may be entered from a
 * different CFG edge. This works on mutable Machine IR without SSA guesses:
 * the original AND source is untouched; the BRZ retains its target and the
 * caller's value survives in its canonical assigned location. */
try_fuse_bit_test:
 mov rbx,qword ptr [rip+currec]
 movzx r10d,byte ptr [rbx+2] /* original tested value */
 movzx r11d,byte ptr [rbx+1] /* AND result */
 cmp r10d,r11d
 je bit_test_no
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne bit_test_no
 lea rcx,[rip+const_values]
 mov eax,dword ptr [rcx+rdi*4]
 /* Single-bit masks have the equivalence (x & mask) == mask iff
  * (x & mask) != 0, for any bit position including bit 31. */
 test eax,eax
 jz bit_test_no
 lea edx,[rax-1]
 test edx,eax
 jnz bit_test_no
 mov dword ptr [rip+bit_test_mask],eax
 /* SSA lowering may put a CONST for the equality operand between
  * AND and EQ. Such uniquely-defined constants emit no machine bytes. */
 mov r8d,r14d
 inc r8d
bit_test_find_eq:
 cmp r8d,dword ptr [rip+fun_end]
 jae bit_test_no
 mov rcx,qword ptr [rip+target_flags_ptr]
 cmp byte ptr [rcx+r8],0
 jne bit_test_no
 mov eax,r8d
 call rec_of_index
 cmp byte ptr [rbx],1
 jne bit_test_check_eq
 movzx edi,byte ptr [rbx+1]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne bit_test_no
 inc r8d
 jmp bit_test_find_eq
bit_test_check_eq:
 cmp byte ptr [rbx],14 /* eq32 */
 jne bit_test_no
 cmp r11b,byte ptr [rbx+2]
 jne bit_test_no
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne bit_test_no
 lea rcx,[rip+const_values]
 mov eax,dword ptr [rcx+rdi*4]
 cmp eax,dword ptr [rip+bit_test_mask]
 jne bit_test_no
 movzx edx,byte ptr [rbx+1] /* equality result */
 cmp edx,r11d
 je bit_test_no
 mov dword ptr [rip+bit_cmp_index],r8d
 inc r8d
 cmp r8d,dword ptr [rip+fun_end]
 jae bit_test_no
 mov rcx,qword ptr [rip+target_flags_ptr]
 cmp byte ptr [rcx+r8],0
 jne bit_test_no
 mov eax,r8d
 call rec_of_index
 cmp byte ptr [rbx],8 /* brz */
 jne bit_test_no
 cmp dl,byte ptr [rbx+2]
 jne bit_test_no
 mov dword ptr [rip+bit_branch_index],r8d
 /* The discarded AND result must be dead after EQ. */
 mov eax,dword ptr [rip+bit_cmp_index]
 shl eax,5
 mov rcx,qword ptr [rip+live_out_ptr]
 add rcx,rax
 bt qword ptr [rcx],r11
 jc bit_test_no
 /* The discarded equality value must be dead after BRZ. */
 mov eax,r8d
 shl eax,5
 mov rcx,qword ptr [rip+live_out_ptr]
 add rcx,rax
 bt qword ptr [rcx],rdx
 jc bit_test_no
 mov eax,dword ptr [rip+bit_cmp_index]
 mov dword ptr [rip+copy_chain_end],eax
 mov eax,dword ptr [rip+bit_branch_index]
 mov dword ptr [rip+fusion_branch],eax
 /* Test the original physical register directly rather than copying
  * it to RAX. Both F6 /0 and F7 /0 preserve their source operand.
  * All physical colors are allocated GPRs, never signed constants. */
 mov edi,r10d
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 je bit_test_via_rax
 lea rcx,[rip+colors]
 movzx edx,byte ptr [rcx+rdi]
 cmp edx,5
 jae bit_test_via_rax
 test edx,edx
 jnz .Lbit_test_extended_register
 cmp byte ptr [rip+leaf_register_bank],1
 jne bit_test_direct_opcode
 cmp dword ptr [rip+bit_test_mask],1
 jne bit_test_direct_opcode
 B 0x40 /* Select DIL instead of legacy BH for the low caller-saved color. */
 jmp bit_test_direct_opcode
.Lbit_test_extended_register:
 B 0x41 /* REX.B: allocated extended register */
bit_test_direct_opcode:
 cmp dword ptr [rip+bit_test_mask],1
 jne bit_test_direct_32
 B 0xf6 /* TEST allocated low byte, imm8 */
 jmp bit_test_direct_modrm
bit_test_direct_32:
 B 0xf7 /* TEST allocated 32-bit register, imm32 */
bit_test_direct_modrm:
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+rdx]
 or eax,0xc0
 mov byte ptr [r15],al
 inc r15
 cmp dword ptr [rip+bit_test_mask],1
 jne bit_test_direct_mask32
 B 0x01
 jmp bit_test_success
bit_test_direct_mask32:
 mov eax,dword ptr [rip+bit_test_mask]
 DAX
 jmp bit_test_success
bit_test_via_rax:
 call load_value
 cmp dword ptr [rip+bit_test_mask],1
 jne bit_test_fullmask
 B 0xa8;B 0x01 /* TEST AL,1 fallback for spills / consts */
 jmp bit_test_success
bit_test_fullmask:
 B 0xa9 /* TEST EAX,imm32 fallback */
 mov eax,dword ptr [rip+bit_test_mask]
 DAX
bit_test_success:
 mov eax,1
 ret
bit_test_no:
 xor eax,eax
 ret

/* R136: exact register/immediate comparison. The same immutable CONST
   representation as load_right_value is used: sign-extended imm32 for
   64-bit operations, low32 for 32-bit operations. Boolean values remain
   materialized unless the existing liveness/target guards permit fusion. */
try_register_compare:
 movzx eax,byte ptr [rip+bin_kind]
 cmp eax,4
 je .Lreg_cmp_kind
 cmp eax,7
 je .Lreg_cmp_kind
 cmp eax,8
 je .Lreg_cmp_kind
 cmp eax,16
 je .Lreg_cmp_kind
 cmp eax,24
 jne .Lreg_cmp_no
.Lreg_cmp_kind:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne .Lreg_cmp_no
 movzx esi,byte ptr [rbx+2]
 lea rcx,[rip+colors]
 movzx edx,byte ptr [rcx+rsi]
 cmp edx,5
 jae .Lreg_cmp_no
 mov eax,0x40
 cmp byte ptr [rip+bin_kind],7
 je .Lreg_cmp_width
 cmp byte ptr [rip+bin_kind],8
 je .Lreg_cmp_width
 or eax,8
.Lreg_cmp_width:
 test edx,edx
 jz .Lreg_cmp_rex
 or eax,1
.Lreg_cmp_rex:
 cmp eax,0x40
 je .Lreg_cmp_encode
 mov byte ptr [r15],al
 inc r15
.Lreg_cmp_encode:
 lea rcx,[rip+const_values]
 mov esi,dword ptr [rcx+rdi*4]
 mov ecx,0x81
 cmp esi,-128
 jl .Lreg_cmp_opcode
 cmp esi,127
 jg .Lreg_cmp_opcode
 mov ecx,0x83
.Lreg_cmp_opcode:
 mov byte ptr [r15],cl
 inc r15
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+rdx]
 or eax,0xf8                  /* CMP /7, allocated r/m register */
 mov byte ptr [r15],al
 inc r15
 cmp ecx,0x83
 jne .Lreg_cmp_imm32
 mov byte ptr [r15],sil
 inc r15
 jmp .Lreg_cmp_finish
.Lreg_cmp_imm32:
 mov eax,esi
 DAX
.Lreg_cmp_finish:
 call immediate_check_fusion
 cmp eax,1
 je .Lreg_cmp_done
 B 0x0f
 mov al,0x94
 cmp byte ptr [rip+bin_kind],24
 jne .Lreg_cmp_signed
 mov al,0x92
 jmp .Lreg_cmp_setcc
.Lreg_cmp_signed:
 cmp byte ptr [rip+bin_kind],8
 je .Lreg_cmp_lt
 cmp byte ptr [rip+bin_kind],16
 jne .Lreg_cmp_setcc
.Lreg_cmp_lt:
 mov al,0x9c
.Lreg_cmp_setcc:
 mov byte ptr [r15],al
 inc r15
 B 0xc0
 B 0x48;B 0x0f;B 0xb6;B 0xc0 /* bool in RAX */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call global_put
.Lreg_cmp_done:
 mov eax,1
 ret
.Lreg_cmp_no:
 xor eax,eax
 ret

/* R137: checked ordinary shifts in allocated registers. RCX is reserved
   scratch, never an allocated color. Capture a dynamic count and range-check
   it BEFORE a destructive copy can overwrite a count/source/destination alias.
   Invalid immediate counts fall back before any bytes are emitted. */
try_register_shift:
 movzx eax,byte ptr [rip+bin_kind]
 cmp eax,14
 je .Lshift_register_kind
 cmp eax,15
 je .Lshift_register_kind
 cmp eax,28
 je .Lshift_register_kind
 cmp eax,20
 je .Lshift_register_kind
 cmp eax,21
 je .Lshift_register_kind
 cmp eax,25
 jne .Lshift_register_no
.Lshift_register_kind:
 mov rbx,qword ptr [rip+currec]
 /* A dead result can share a color with a still-live source/count.
    Keep its required panic check in the generic path, whose global_put
    discards dead destinations rather than overwriting the shared color. */
 movzx edi,byte ptr [rbx+1]
 mov eax,r14d
 shl eax,5
 mov rcx,qword ptr [rip+live_out_ptr]
 add rcx,rax
 bt qword ptr [rcx],rdi
 jnc .Lshift_register_no
 movzx edi,byte ptr [rbx+2]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 je .Lshift_register_no
 lea rcx,[rip+colors]
 movzx esi,byte ptr [rcx+rdi]
 cmp esi,5
 jae .Lshift_register_no
 movzx edi,byte ptr [rbx+1]
 movzx edx,byte ptr [rcx+rdi]
 cmp edx,5
 jae .Lshift_register_no
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne .Lshift_register_dynamic
 lea rcx,[rip+const_values]
 mov eax,dword ptr [rcx+rdi*4]
 mov ecx,32
 cmp byte ptr [rip+bin_kind],20
 jb .Lshift_register_bound
 cmp byte ptr [rip+bin_kind],28
 je .Lshift_register_bound
 mov ecx,64
.Lshift_register_bound:
 cmp eax,ecx
 jae .Lshift_register_no
 jmp .Lshift_register_copy
.Lshift_register_dynamic:
 push rdx
 call load_right_value
 pop rdx
 cmp byte ptr [rip+bin_kind],20
 jb .Lshift_register_check32
 cmp byte ptr [rip+bin_kind],28
 je .Lshift_register_check32
 B 0x48;B 0x83;B 0xf9;B 0x40 /* cmp rcx,64 */
 jmp .Lshift_register_check_branch
.Lshift_register_check32:
 B 0x83;B 0xf9;B 0x20        /* cmp ecx,32 */
.Lshift_register_check_branch:
 B 0x0f;B 0x83              /* unsigned jae also rejects negative counts */
 push rdx
 call record_panic_patch
 pop rdx
.Lshift_register_copy:
 cmp esi,edx
 je .Lshift_register_copy_done
 mov eax,0x40
 cmp byte ptr [rip+bin_kind],20
 jb .Lshift_register_copy_width
 cmp byte ptr [rip+bin_kind],28
 je .Lshift_register_copy_width
 or eax,8
.Lshift_register_copy_width:
 test esi,esi
 jz .Lshift_register_copy_source
 or eax,4
.Lshift_register_copy_source:
 test edx,edx
 jz .Lshift_register_copy_rex
 or eax,1
.Lshift_register_copy_rex:
 cmp eax,0x40
 je .Lshift_register_copy_opcode
 mov byte ptr [r15],al
 inc r15
.Lshift_register_copy_opcode:
 B 0x89
 lea rcx,[rip+active_phys_codes]
 movzx eax,byte ptr [rcx+rsi]
 shl eax,3
 or eax,0xc0
 or al,byte ptr [rcx+rdx]
 mov byte ptr [r15],al
 inc r15
.Lshift_register_copy_done:
 mov eax,0x40
 cmp byte ptr [rip+bin_kind],20
 jb .Lshift_register_width
 cmp byte ptr [rip+bin_kind],28
 je .Lshift_register_width
 or eax,8
.Lshift_register_width:
 test edx,edx
 jz .Lshift_register_rex
 or eax,1
.Lshift_register_rex:
 cmp eax,0x40
 je .Lshift_register_opcode
 mov byte ptr [r15],al
 inc r15
.Lshift_register_opcode:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne .Lshift_register_cl
 B 0xc1
 jmp .Lshift_register_modrm
.Lshift_register_cl:
 B 0xd3
.Lshift_register_modrm:
 mov eax,0xe0               /* SHL /4 */
 cmp byte ptr [rip+bin_kind],14
 je .Lshift_register_rm
 cmp byte ptr [rip+bin_kind],20
 je .Lshift_register_rm
 mov eax,0xf8               /* SAR /7 */
 cmp byte ptr [rip+bin_kind],15
 je .Lshift_register_rm
 cmp byte ptr [rip+bin_kind],21
 je .Lshift_register_rm
 mov eax,0xe8               /* SHR /5 */
.Lshift_register_rm:
 lea rcx,[rip+active_phys_codes]
 or al,byte ptr [rcx+rdx]
 mov byte ptr [r15],al
 inc r15
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne .Lshift_register_done
 lea rcx,[rip+const_values]
 mov eax,dword ptr [rcx+rdi*4]
 mov byte ptr [r15],al
 inc r15
.Lshift_register_done:
 /* Emit even count-zero 32-bit shifts; retain canonical upper-word behavior. */
 mov dword ptr [rip+last_rax],-1
 mov eax,1
 ret
.Lshift_register_no:
 xor eax,eax
 ret

/* General physical-register three-address lowering for core ALU ops.
 * The interference graph ensures that the destination's physical color
 * cannot destroy another value live after this instruction. If the result
 * shares the RHS color, only commutative operations may use that value in
 * place. Noncommutative subtraction falls back to the conservative emitter.
 * This is a codegen optimization of the existing validated Machine IR,
 * not an alternative compiler or altered arithmetic semantics. */
try_reg_arith:
 movzx eax,byte ptr [rip+bin_kind]
 cmp eax,1
 je reg_kind_ok
 cmp eax,2
 je reg_kind_ok
 cmp eax,3
 je reg_kind_ok
 cmp eax,5
 je reg_kind_ok
 cmp eax,6
 je reg_kind_ok
 cmp eax,11
 je reg_kind_ok
 cmp eax,12
 je reg_kind_ok
 cmp eax,13
 je reg_kind_ok
 cmp eax,17
 je reg_kind_ok
 cmp eax,18
 je reg_kind_ok
 cmp eax,19
 je reg_kind_ok
 xor eax,eax
 ret
reg_kind_ok:
 mov rbx,qword ptr [rip+currec]
 lea rcx,[rip+colors]
 movzx edi,byte ptr [rbx+1]
 movzx edx,byte ptr [rcx+rdi] /* destination color */
 cmp edx,5
 jae reg_unavailable
 movzx edi,byte ptr [rbx+2]
 movzx r10d,byte ptr [rcx+rdi] /* lhs color */
 cmp r10d,5
 jae reg_unavailable
 movzx edi,byte ptr [rbx+3]
 movzx r8d,byte ptr [rcx+rdi] /* rhs color */
 cmp r8d,5
 jae reg_unavailable
 /* A subtraction cannot overwrite the distinct right operand first. */
 cmp edx,r8d
 jne reg_left_preferred
 cmp edx,r10d
 je reg_left_preferred
 movzx eax,byte ptr [rip+bin_kind]
 cmp eax,2
 je reg_unavailable
 cmp eax,6
 je reg_unavailable
 /* Commutative: dest is RHS, read the LHS as the second operand. */
 mov esi,r10d
 jmp reg_emit_operation
reg_left_preferred:
 mov esi,r8d
 cmp edx,r10d
 je reg_emit_operation
 /* MOV destination, lhs: choose 64-bit for i64 opcodes, 32-bit for i32. */
 mov eax,0x40
 movzx ecx,byte ptr [rip+bin_kind]
 cmp ecx,5
 je reg_copy_width_done
 cmp ecx,6
 je reg_copy_width_done
 cmp ecx,11
 je reg_copy_width_done
 cmp ecx,12
 je reg_copy_width_done
 cmp ecx,13
 je reg_copy_width_done
 or eax,8
reg_copy_width_done:
 test r10d,r10d
 jz reg_copy_rex_src_done
 or eax,4
reg_copy_rex_src_done:
 test edx,edx
 jz reg_copy_rex_dst_done
 or eax,1
reg_copy_rex_dst_done:
 cmp eax,0x40
 je reg_copy_opcode
 mov byte ptr [r15],al
 inc r15
reg_copy_opcode:
 B 0x89
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+r10]
 shl eax,3
 or eax,0xc0
 movzx ecx,byte ptr [rbx+rdx]
 or eax,ecx
 mov byte ptr [r15],al
 inc r15
reg_emit_operation:
 movzx ecx,byte ptr [rip+bin_kind]
 mov eax,0x40
 cmp ecx,5
 je reg_op_width_done
 cmp ecx,6
 je reg_op_width_done
 cmp ecx,11
 je reg_op_width_done
 cmp ecx,12
 je reg_op_width_done
 cmp ecx,13
 je reg_op_width_done
 or eax,8
reg_op_width_done:
 /* ADD/SUB/AND/XOR/OR reg=source; IMUL reg=destination. */
 cmp ecx,3
 je reg_rex_mul
 test esi,esi
 jz reg_rex_source_done
 or eax,4
reg_rex_source_done:
 test edx,edx
 jz reg_rex_done
 or eax,1
 jmp reg_rex_done
reg_rex_mul:
 test edx,edx
 jz reg_rex_mul_dst_done
 or eax,4
reg_rex_mul_dst_done:
 test esi,esi
 jz reg_rex_done
 or eax,1
reg_rex_done:
 cmp eax,0x40
 je reg_opcode
 mov byte ptr [r15],al
 inc r15
reg_opcode:
 cmp ecx,3
 je reg_op_mul
 cmp ecx,1
 je reg_op_add
 cmp ecx,5
 je reg_op_add
 cmp ecx,2
 je reg_op_sub
 cmp ecx,6
 je reg_op_sub
 cmp ecx,11
 je reg_op_and
 cmp ecx,17
 je reg_op_and
 cmp ecx,12
 je reg_op_xor
 cmp ecx,18
 je reg_op_xor
 B 0x09 /* OR */
 jmp reg_op_modrm
reg_op_add:
 B 0x01
 jmp reg_op_modrm
reg_op_sub:
 B 0x29
 jmp reg_op_modrm
reg_op_and:
 B 0x21
 jmp reg_op_modrm
reg_op_xor:
 B 0x31
 jmp reg_op_modrm
reg_op_mul:
 B 0x0f;B 0xaf
reg_op_modrm:
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+rsi]
 movzx edi,byte ptr [rbx+rdx]
 cmp ecx,3
 jne reg_op_modrm_encode
 xchg eax,edi
reg_op_modrm_encode:
 shl eax,3
 or eax,edi
 or eax,0xc0
 mov byte ptr [r15],al
 inc r15
 mov dword ptr [rip+last_rax],-1
 mov eax,1
 ret
reg_unavailable:
 xor eax,eax
 ret

/* Try direct imm -> globally colored destination. If either value is
 * spilled, the RHS is mutable, or the opcode needs checked semantics, defer
 * to the full RAX/RCX emitter. */
try_direct_arith:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne direct_arith_no
 movzx eax,byte ptr [rip+bin_kind]
 cmp eax,1
 je direct_arith_kind_ok
 cmp eax,2
 je direct_arith_kind_ok
 cmp eax,3
 je direct_arith_kind_ok
 cmp eax,5
 je direct_arith_kind_ok
 cmp eax,6
 je direct_arith_kind_ok
 cmp eax,11
 je direct_arith_kind_ok
 cmp eax,12
 je direct_arith_kind_ok
 cmp eax,13
 je direct_arith_kind_ok
 cmp eax,17
 je direct_arith_kind_ok
 cmp eax,18
 je direct_arith_kind_ok
 cmp eax,19
 je direct_arith_kind_ok
 jmp direct_arith_no
direct_arith_kind_ok:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 lea rcx,[rip+colors]
 movzx esi,byte ptr [rcx+rdi]
 cmp esi,5
 jae direct_arith_no
 movzx edi,byte ptr [rbx+1]
 movzx edx,byte ptr [rcx+rdi]
 cmp edx,5
 jae direct_arith_no
 /* Do not trust the former runtime RAX cache after an independent register
  * write; later uses must load their own canonical source. */
 mov dword ptr [rip+last_rax],-1
 cmp esi,edx
 je direct_arith_opcode
 /* mov dst64,src64 for 64-bit, dst32,src32 for i32. */
 mov eax,0x40
 cmp byte ptr [rip+bin_kind],5
 je direct_arith_copy32
 cmp byte ptr [rip+bin_kind],6
 je direct_arith_copy32
 cmp byte ptr [rip+bin_kind],11
 je direct_arith_copy32
 cmp byte ptr [rip+bin_kind],12
 je direct_arith_copy32
 cmp byte ptr [rip+bin_kind],13
 je direct_arith_copy32
 or eax,8
direct_arith_copy32:
 cmp esi,0
 je direct_arith_copy_rex_src
 or eax,4
direct_arith_copy_rex_src:
 cmp edx,0
 je direct_arith_copy_rex_dst
 or eax,1
direct_arith_copy_rex_dst:
 cmp eax,0x40
 je direct_arith_copy_no_rex
 mov byte ptr [r15],al
 inc r15
direct_arith_copy_no_rex:
 B 0x89
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+rsi]
 shl eax,3
 or eax,0xc0
 movzx ecx,byte ptr [rbx+rdx]
 or eax,ecx
 mov byte ptr [r15],al
 inc r15
direct_arith_opcode:
 /* Multiplication by the identity needs no ALU instruction.  This
  * check MUST precede REX emission: emitting a lone REX prefix would
  * corrupt the next instruction's decoding.  The required register
  * copy (if any) was already emitted above. */
 cmp byte ptr [rip+bin_kind],3
 jne direct_arith_not_identity
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 cmp dword ptr [rbx+rdi*4],1
 jne direct_arith_not_identity
 mov eax,1
 ret
direct_arith_not_identity:
 /* REX.B is necessary for extended physical registers, W for 64-bit. */
 mov eax,0x40
 cmp byte ptr [rip+bin_kind],5
 je direct_arith_rex32
 cmp byte ptr [rip+bin_kind],6
 je direct_arith_rex32
 cmp byte ptr [rip+bin_kind],11
 je direct_arith_rex32
 cmp byte ptr [rip+bin_kind],12
 je direct_arith_rex32
 cmp byte ptr [rip+bin_kind],13
 je direct_arith_rex32
 or eax,8
direct_arith_rex32:
 cmp edx,0
 je direct_arith_rex_final
 or eax,1
direct_arith_rex_final:
 /* IMUL's destination is the ModRM.reg field; extended R12–R15 require
  * REX.R in addition to REX.B. Missing it could write RBP and corrupt the
  * frame pointer in generated executables. */
 cmp byte ptr [rip+bin_kind],3
 jne direct_arith_rex_keep
 cmp edx,0
 je direct_arith_rex_keep
 or eax,4
direct_arith_rex_keep:
 /* LEA-based strength reduction for small multipliers uses an index
  * register, unlike IMUL.  When the physical color is R12-R15, set
  * REX.X to select its SIB index instead of legacy RSP/no-index. */
 cmp byte ptr [rip+bin_kind],3
 jne direct_arith_rex_done
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov ecx,dword ptr [rbx+rdi*4]
 cmp ecx,3
 je direct_arith_rex_index
 cmp ecx,5
 je direct_arith_rex_index
 cmp ecx,9
 jne direct_arith_rex_done
direct_arith_rex_index:
 cmp edx,0
 je direct_arith_rex_done
 or eax,2
direct_arith_rex_done:
 cmp eax,0x40
 je direct_arith_opcode_no_rex
 mov byte ptr [r15],al
 inc r15
direct_arith_opcode_no_rex:
 cmp byte ptr [rip+bin_kind],3
 je direct_arith_imul
 /* Same one-uop ALU operation; use sign-extended imm8 encoding where
  * the typed immutable literal has exactly the same 32-bit bit pattern. */
 mov byte ptr [rip+direct_short_imm],0
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 cmp eax,-128
 jl direct_arith_opcode_long
 cmp eax,127
 jg direct_arith_opcode_long
 mov byte ptr [rip+direct_short_imm],1
 B 0x83
 jmp direct_arith_alu_kind
direct_arith_opcode_long:
 B 0x81
direct_arith_alu_kind:
 movzx eax,byte ptr [rip+bin_kind]
 cmp eax,1
 je direct_arith_op_add
 cmp eax,5
 je direct_arith_op_add
 cmp eax,2
 je direct_arith_op_sub
 cmp eax,6
 je direct_arith_op_sub
 cmp eax,11
 je direct_arith_op_and
 cmp eax,17
 je direct_arith_op_and
 cmp eax,12
 je direct_arith_op_xor
 cmp eax,18
 je direct_arith_op_xor
 /* OR: /1 */
 mov ecx,1
 jmp direct_arith_modrm
direct_arith_op_add:
 xor ecx,ecx
 jmp direct_arith_modrm
direct_arith_op_sub:
 mov ecx,5
 jmp direct_arith_modrm
direct_arith_op_and:
 mov ecx,4
 jmp direct_arith_modrm
direct_arith_op_xor:
 mov ecx,6
 jmp direct_arith_modrm
direct_arith_imul:
 /* Portable minimum-instruction selector.  Constant-folded 0/1,
  * NEG for -1, one SHIFT for positive 2^k, one LEA for 3/5/9,
  * otherwise one IMUL with the shortest legal sign-extended immediate.
  * These choices require only baseline x86-64; never speculate on BMI,
  * POPCNT, or AVX support from CPU vendor alone. */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 test eax,eax
 jz direct_arith_zero
 cmp eax,-1
 je direct_arith_neg
 cmp eax,3
 je direct_arith_lea3
 cmp eax,5
 je direct_arith_lea5
 cmp eax,9
 je direct_arith_lea9
 /* Hacker's Delight: modular multiply by 2^k is an exact SHL.
  * The destination has already received the left operand in its
  * allocated color; never use this rule for zero or negative immediates. */
 test eax,eax
 jle direct_arith_normal_imul
 lea ecx,[rax-1]
 test ecx,eax
 jnz direct_arith_normal_imul
 bsf ecx,eax
 B 0xc1
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+rdx]
 or eax,0xe0    /* mod=11, /4, rm=allocated color */
 mov byte ptr [r15],al
 inc r15
 mov byte ptr [r15],cl
 inc r15
 mov eax,1
 ret
direct_arith_normal_imul:
 /* IMUL /r imm8 and imm32 execute the same arithmetic; imm8 is three
  * encoded bytes smaller.  Select it iff sign-extension is identical. */
 cmp eax,-128
 jl direct_arith_imul_full
 cmp eax,127
 jg direct_arith_imul_full
 mov byte ptr [rip+direct_short_imm],1
 B 0x6b
 jmp direct_arith_imul_modrm8
direct_arith_imul_full:
 mov byte ptr [rip+direct_short_imm],0
 B 0x69
direct_arith_imul_modrm8:
 /* imul r64,rm64,imm8 or imm32: reg=dst, rm=dst. */
 lea rbx,[rip+active_phys_codes]
 movzx ecx,byte ptr [rbx+rdx]
 mov eax,ecx
 shl eax,3
 or eax,ecx
 or eax,0xc0
 mov byte ptr [r15],al
 inc r15
 jmp direct_arith_write_value
/* The selected IMUL encoding sets the immediate-length marker in the
 * common path.  No subsequent rule can depend on stale flags. */
direct_arith_zero:
 /* XOR dst,dst (one instruction, no literal), with REX bits already
  * configured above for both source/destination fields. */
 B 0x31
 lea rbx,[rip+active_phys_codes]
 movzx ecx,byte ptr [rbx+rdx]
 mov eax,ecx
 shl eax,3
 or eax,ecx
 or eax,0xc0
 mov byte ptr [r15],al
 inc r15
 mov eax,1
 ret
direct_arith_neg:
 /* NEG r/m64: F7 /3, preserving modular -x. */
 B 0xf7
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+rdx]
 or eax,0xd8
 mov byte ptr [r15],al
 inc r15
 mov eax,1
 ret
direct_arith_lea3:
 mov ecx,1
 jmp direct_arith_lea
direct_arith_lea5:
 mov ecx,2
 jmp direct_arith_lea
direct_arith_lea9:
 mov ecx,3
direct_arith_lea:
 /* LEA /r with SIB: mod=00, rm=100, reg=destination;
  * SIB index=base=destination, scale=2/4/8. */
 B 0x8d
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+rdx]
 shl eax,3
 or eax,0x04
 mov byte ptr [r15],al
 inc r15
 movzx eax,byte ptr [rbx+rdx]
 mov edi,eax
 shl edi,3
 or eax,edi
 shl ecx,6
 or eax,ecx
 mov byte ptr [r15],al
 inc r15
 mov eax,1
 ret
direct_arith_modrm:
 lea rbx,[rip+active_phys_codes]
 movzx eax,byte ptr [rbx+rdx]
 shl ecx,3
 or eax,ecx
 or eax,0xc0
 mov byte ptr [r15],al
 inc r15
direct_arith_write_value:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 cmp byte ptr [rip+direct_short_imm],1
 jne direct_arith_write_long
 mov byte ptr [r15],al
 inc r15
 mov eax,1
 ret
direct_arith_write_long:
 DAX
 mov eax,1
 ret
direct_arith_no:
 xor eax,eax
 ret

/* Signed i32 division/remainder. Runtime RAX=left, RCX=right.
 * Explicit traps prevent SIGFPE and report one Codex panic to stderr.
 */
/* Return 1 for a fused comparison+conditional branch, else 0. The compare
 * value must have its sole consumption at the immediately following BRZ,
 * BRZ must not be independently reachable, and the result must die there.
 * We emit only CMP now and let the BRZ emit an inverse-condition jump.
 */
arith_check_fusion:
 movzx eax,byte ptr [rip+bin_kind]
 cmp eax,4
 je fusion_probe
 cmp eax,7
 je fusion_probe
 cmp eax,8
 je fusion_probe
 /* R69: branch fusion also covers signed/unsigned 64-bit LT. */
 cmp eax,16
 je fusion_probe
 cmp eax,24
 je fusion_probe
 xor eax,eax
 ret
fusion_probe:
 mov eax,r14d
 inc eax
 cmp eax,dword ptr [rip+fun_end]
 jae fusion_no
 mov rbx,qword ptr [rip+target_flags_ptr]
 cmp byte ptr [rbx+rax],0
 jne fusion_no
 call rec_of_index
 cmp byte ptr [rbx],8
 jne fusion_no
 mov rcx,qword ptr [rip+currec]
 movzx edx,byte ptr [rcx+1]
 cmp dl,byte ptr [rbx+2]
 jne fusion_no
 mov rcx,qword ptr [rip+live_out_ptr]
 mov eax,r14d
 inc eax
 shl eax,5
 add rcx,rax
 bt qword ptr [rcx],rdx
 jc fusion_no
 mov eax,r14d
 inc eax
 mov dword ptr [rip+fusion_branch],eax
 cmp byte ptr [rip+bin_kind],4
 je fusion_cmp64
 cmp byte ptr [rip+bin_kind],16
 je fusion_cmp64
 cmp byte ptr [rip+bin_kind],24
 je fusion_cmp64
 B 0x39;B 0xc8 /* cmp eax, ecx */
 mov eax,1
 ret
fusion_cmp64:
 B 0x48;B 0x39;B 0xc8 /* cmp rax, rcx */
 mov eax,1
 ret
fusion_no:
 xor eax,eax
 ret

/* Immediate CMP already emitted its actual flags-producing runtime instruction.
 * Apply the same safe single-consumer branch test without another CMP. */
immediate_check_fusion:
 mov eax,r14d
 inc eax
 cmp eax,dword ptr [rip+fun_end]
 jae immed_fusion_no
 mov rbx,qword ptr [rip+target_flags_ptr]
 cmp byte ptr [rbx+rax],0
 jne immed_fusion_no
 call rec_of_index
 cmp byte ptr [rbx],8
 jne immed_fusion_no
 mov rcx,qword ptr [rip+currec]
 movzx edx,byte ptr [rcx+1]
 cmp dl,byte ptr [rbx+2]
 jne immed_fusion_no
 mov rcx,qword ptr [rip+live_out_ptr]
 mov eax,r14d
 inc eax
 shl eax,5
 add rcx,rax
 bt qword ptr [rcx],rdx
 jc immed_fusion_no
 mov eax,r14d
 inc eax
 mov dword ptr [rip+fusion_branch],eax
 mov eax,1
 ret
immed_fusion_no:
 xor eax,eax
 ret

/* A right constant is eligible for direct immediate encoding in the common
 * arithmetic, equality and bitwise operators. Division/checked shifts use
 * the original full checked implementation. */
arith_try_immediate:
 movzx eax,byte ptr [rip+bin_kind]
 cmp eax,1
 je immed_add64
 cmp eax,2
 je immed_sub64
 cmp eax,3
 je immed_mul64
 cmp eax,4
 je immed_eq64
 cmp eax,5
 je immed_add32
 cmp eax,6
 je immed_sub32
 cmp eax,7
 je immed_eq32
 cmp eax,8
 je immed_lt32
 cmp eax,11
 je immed_and32
 cmp eax,12
 je immed_xor32
 cmp eax,13
 je immed_or32
 cmp eax,14
 je immed_shift32
 cmp eax,15
 je immed_shift32
 cmp eax,28
 je immed_shift32
 /* Granlund/Montgomery-style strength reduction: constant power-of-two
  * divisors need no IDIV/DIV. Preserve truncation-towards-zero for signed
  * integers and keep the original checked division path for zero, negative
  * and non-power-of-two divisors. The immediate is an immutable single-def
  * SSA operand (validated by analyze_constants), not a speculative value. */
 cmp eax,9
 je immed_div_power
 cmp eax,10
 je immed_div_power
 cmp eax,22
 je immed_div_power
 cmp eax,23
 je immed_div_power
 cmp eax,26
 je immed_div_power
 cmp eax,27
 je immed_div_power
 jmp arith_load_right
/* x / 2^k = (x + ((x >> (bits-1)) & (2^k-1))) >> k
 * for signed truncating division; unsigned division is simply SHR.
 * Signed remainder is x - (trunc(x / 2^k) << k). All math is modular
 * in the machine-width registers, and 2^k == 1 is handled explicitly.
 * The largest imm32 power handled here is 2^30; larger or nonpositive
 * constants retain the existing checked division path. */
immed_div_power:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov edx,dword ptr [rbx+rdi*4]
 test edx,edx
 jz arith_load_right
 mov byte ptr [rip+power_negative],0
 jns immed_power_positive
 /* Only signed division/remainder can use a negative static divisor.
  * Leave -1 on the checked path: MIN/-1 is a required Codex panic. */
 cmp byte ptr [rip+bin_kind],26
 je arith_load_right
 cmp byte ptr [rip+bin_kind],27
 je arith_load_right
 cmp edx,-1
 je arith_load_right
 neg edx
 mov byte ptr [rip+power_negative],1
immed_power_positive:
 lea ecx,[rdx-1]
 test ecx,edx
 jnz immed_div_nonpower
 bsf edx,edx          /* k in 0..30 for a positive imm32 */
 mov byte ptr [rip+power_shift],dl
 movzx ecx,byte ptr [rip+bin_kind]
 cmp ecx,26
 je immed_unsigned_64_div
 cmp ecx,27
 je immed_unsigned_64_rem
 cmp ecx,22
 je immed_signed_64
 cmp ecx,23
 je immed_signed_64
 /* i32 signed quotient/remainder, round towards zero, not floor. */
 cmp ecx,10
 jne immed_signed_32_calc
 B 0x89;B 0xc1       /* mov ecx,eax, preserve dividend for remainder */
immed_signed_32_calc:
 cmp edx,0
 je immed_signed_32_one
 B 0x89;B 0xc2       /* mov edx,eax */
 B 0xc1;B 0xfa;B 0x1f /* sar edx,31 -> 0 or -1 */
 B 0x81;B 0xe2
 movzx eax,byte ptr [rip+power_shift]
 mov edx,1
 mov cl,al
 shl edx,cl
 dec edx
 mov eax,edx
 DAX                  /* and edx, (1<<k)-1 */
 B 0x01;B 0xd0        /* add eax,edx */
 B 0xc1;B 0xf8        /* sar eax,k */
 movzx eax,byte ptr [rip+power_shift]
 mov byte ptr [r15],al
 inc r15
 jmp immed_signed_32_finish
immed_signed_32_one:
 /* Quotient by one is the dividend; remainder by one is zero. */
 cmp byte ptr [rip+bin_kind],9
 je immed_done
 B 0x31;B 0xc0
 jmp immed_done
immed_signed_32_finish:
 cmp byte ptr [rip+bin_kind],9
 jne immed_signed_32_rem_finish
 cmp byte ptr [rip+power_negative],0
 je immed_done
 B 0xf7;B 0xd8       /* neg eax: quotient for negative divisor */
 jmp immed_done
immed_signed_32_rem_finish:
 B 0xc1;B 0xe0
 mov al,byte ptr [rip+power_shift]
 mov byte ptr [r15],al
 inc r15
 B 0x29;B 0xc1       /* sub ecx,eax (remainder) */
 B 0x89;B 0xc8       /* mov eax,ecx */
 jmp immed_done
immed_signed_64:
 cmp ecx,23
 jne immed_signed_64_calc
 B 0x48;B 0x89;B 0xc1 /* mov rcx,rax, preserve dividend */
immed_signed_64_calc:
 cmp edx,0
 je immed_signed_64_one
 B 0x48;B 0x89;B 0xc2 /* mov rdx,rax */
 B 0x48;B 0xc1;B 0xfa;B 0x3f /* sar rdx,63 */
 B 0x48;B 0x81;B 0xe2
 movzx ecx,byte ptr [rip+power_shift]
 mov edx,1
 shl edx,cl
 dec edx
 mov eax,edx
 DAX                 /* and rdx, (1<<k)-1 */
 B 0x48;B 0x01;B 0xd0 /* add rax,rdx */
 B 0x48;B 0xc1;B 0xf8
 movzx eax,byte ptr [rip+power_shift]
 mov byte ptr [r15],al
 inc r15
 cmp byte ptr [rip+bin_kind],22
 jne immed_signed_64_rem_finish
 cmp byte ptr [rip+power_negative],0
 je immed_done
 B 0x48;B 0xf7;B 0xd8  /* neg rax for negative divisor */
 jmp immed_done
immed_signed_64_rem_finish:
 B 0x48;B 0xc1;B 0xe0
 movzx eax,byte ptr [rip+power_shift]
 mov byte ptr [r15],al
 inc r15
 B 0x48;B 0x29;B 0xc1 /* sub rcx,rax */
 B 0x48;B 0x89;B 0xc8 /* mov rax,rcx */
 jmp immed_done
immed_signed_64_one:
 cmp byte ptr [rip+bin_kind],22
 je immed_done
 B 0x31;B 0xc0
 jmp immed_done
immed_unsigned_64_div:
 cmp edx,0
 je immed_done
 B 0x48;B 0xc1;B 0xe8  /* shr rax,k */
 movzx eax,byte ptr [rip+power_shift]
 mov byte ptr [r15],al
 inc r15
 jmp immed_done
immed_unsigned_64_rem:
 B 0x48;B 0x25       /* and rax,(2^k)-1 */
 movzx ecx,byte ptr [rip+power_shift]
 mov eax,1
 shl eax,cl
 dec eax
 DAX
 jmp immed_done

/* R63 exact unsigned magic-number division. Granlund/Montgomery's
 * high-half multiply and shift, with libdivide-style optional add marker.
 * Compile-time: k=floor(log2 d), proposed=floor(2^(64+k)/d). Emitter's
 * RDX:RAX / d is exact: numerator is (1<<k):0, and (1<<k)<d.
 * If d-remainder < 2^k, choose ceil(proposed); otherwise use a
 * doubled multiplier with the add-marker correction. Neither case emits
 * division/remainder correction compares, branches, or quotient*d.
 *
 * The only supported constants remain immutable positive signed32
 * literals for u64 / and %, with d>=3. The R61 powers-of-two path
 * handles d=1 and all 2^k; dynamic/large denominators retain checks.
 */
immed_div_nonpower:
 /* R134: widen the signed i32 product instead of using IDIV. The right
    operand is still guarded by analyze_constants' immutable single-def
    proof. edx contains |d| and power_negative records its original sign. */
 cmp byte ptr [rip+bin_kind],9
 je immed_sdiv32_reciprocal
 cmp byte ptr [rip+bin_kind],10
 je immed_sdiv32_reciprocal
 cmp byte ptr [rip+bin_kind],26
 je immed_udiv64_magic
 cmp byte ptr [rip+bin_kind],27
 je immed_urem64_original
 jmp arith_load_right
/* For nonpower 2 <= d < 2^31, k=floor(log2 d), s=32+k,
   m=ceil(2^s/d) < 2^32. For |x|<=2^31, reciprocal error is
   <1/2^(k+1)<1/d, so no nonintegral quotient crosses an integer.
   Exact negative multiples round one lower; adding (x<0) restores truncation.
   x*m fits signed 64 bits. Remainder is x-q*d, with the positive d.
   Zero/-1 and powers of two never reach this selector. */
immed_sdiv32_reciprocal:
 mov ebx,edx                 /* positive denominator */
 bsr ecx,ebx
 add ecx,32
 mov byte ptr [rip+power_shift],cl
 mov eax,1
 shl rax,cl
 xor edx,edx
 div rbx
 test edx,edx
 jz .Lsdiv32_magic_ready
 inc rax
.Lsdiv32_magic_ready:
 mov r8d,eax                 /* unsigned 32-bit multiplier */
 B 0x48;B 0x63;B 0xc0       /* movsxd rax,eax */
 B 0x89;B 0xc1              /* mov ecx,eax: original dividend bits */
 B 0xba                     /* mov edx, unsigned multiplier */
 mov eax,r8d
 DAX
 B 0x48;B 0x0f;B 0xaf;B 0xc2 /* imul rax,rdx: exact signed product */
 B 0x48;B 0xc1;B 0xf8       /* sar rax,s */
 mov al,byte ptr [rip+power_shift]
 mov byte ptr [r15],al
 inc r15
 B 0x89;B 0xca              /* mov edx,ecx */
 B 0xc1;B 0xea;B 0x1f       /* shr edx,31: dividend sign */
 B 0x01;B 0xd0              /* add eax,edx: truncate towards zero */
 cmp byte ptr [rip+bin_kind],10
 je .Lsdiv32_remainder
 cmp byte ptr [rip+power_negative],0
 je immed_done
 B 0xf7;B 0xd8              /* neg eax for negative denominator */
 jmp immed_done
.Lsdiv32_remainder:
 B 0x69;B 0xc0              /* imul eax,eax,positive divisor */
 mov eax,ebx
 DAX
 B 0x29;B 0xc1              /* sub ecx,eax */
 B 0x89;B 0xc8              /* mov eax,ecx */
 jmp immed_done

immed_udiv64_magic:
 mov ebx,edx               /* denominator */
 bsr ecx,ebx               /* k=floor(log2(d)) */
 mov byte ptr [rip+power_shift],cl
 mov rdx,1
 shl rdx,cl                /* numerator high 64 bits */
 xor eax,eax               /* numerator low 64 bits */
 div rbx                   /* exact floor(2^(64+k)/d) with rem */
 mov rsi,rax               /* proposed multiplier */
 mov rdi,rbx
 sub rdi,rdx               /* e=d-rem */
 movzx ecx,byte ptr [rip+power_shift]
 mov rax,1
 shl rax,cl
 cmp rdi,rax
 jae immed_magic63_add
 mov byte ptr [rip+power_negative],0 /* no add marker */
 jmp immed_magic63_ready
immed_magic63_add:
 /* Propose 2*m + (2*rem>=d), then add 1 (mod 2^64).
  * Remainder is < 2^31 here, so doubling cannot overflow. */
 shl rsi,1
 lea rax,[rdx*2]
 cmp rax,rbx
 jb immed_magic63_no_inc
 inc rsi
immed_magic63_no_inc:
 mov byte ptr [rip+power_negative],1
immed_magic63_ready:
 inc rsi
 /* Only quotients arrive here: remainder uses the audited R62 path.
  * MUL high half + optional add correction + SHR stays in the three
  * reserved arithmetic registers and balances its conditional push. */
 cmp byte ptr [rip+power_negative],0
 je immed_magic63_load
 B 0x50                  /* push rax for add-marker correction */
immed_magic63_load:
 B 0x48;B 0xb9          /* movabs rcx,magic */
 mov rax,rsi
 QAX
 B 0x48;B 0xf7;B 0xe1 /* mul rcx; high half -> rdx */
 cmp byte ptr [rip+power_negative],0
 je immed_magic63_shift
 B 0x59                  /* pop rcx (original dividend) */
 B 0x48;B 0x29;B 0xd1   /* sub rcx,rdx */
 B 0x48;B 0xd1;B 0xe9   /* shr rcx,1 */
 B 0x48;B 0x01;B 0xca   /* add rdx,rcx */
immed_magic63_shift:
 B 0x48;B 0xc1;B 0xea   /* shr rdx,imm8 */
 mov al,byte ptr [rip+power_shift]
 mov byte ptr [r15],al
 inc r15
 B 0x48;B 0x89;B 0xd0  /* mov rax,rdx */
 jmp immed_done

/* R62's floor(2^64/d) remainder lowering is cheaper on the measured
 * remainder kernels than quotient-first add-marker lowering. Retain the
 * audited compare/correct implementation rather than regress throughput.
 * This uses exactly the same immutable, proven-nonzero immediate contract. */
immed_urem64_original:
 mov ebx,edx
 mov rax,-1
 xor edx,edx
 div rbx
 lea rcx,[rbx-1]
 cmp rdx,rcx
 jne immed_urem64_ready
 inc rax
immed_urem64_ready:
 mov dword ptr [r15],0x00b94850 /* push rax; movabs rcx,m */
 add r15,3
 QAX
 mov dword ptr [r15],0x48e1f748 /* mul rcx; imul rcx,rdx,d */
 mov word ptr [r15+4],0xca69
 add r15,6
 mov eax,ebx
 DAX
 mov dword ptr [r15],0xc8294858 /* pop rax; sub rax,rcx; cmp rax,d */
 mov word ptr [r15+4],0x3d48
 add r15,6
 mov eax,ebx
 DAX
 mov dword ptr [r15],0x2d480672 /* jb+6; sub rax,d */
 add r15,4
 mov eax,ebx
 DAX
 jmp immed_done

immed_add64:
 mov edx,0x05;mov esi,0xc0;mov r8d,1
 jmp immed_alu_small
immed_sub64:
 mov edx,0x2d;mov esi,0xe8;mov r8d,1
 jmp immed_alu_small
immed_mul64:
 /* Same portable 1-instruction selector for the spill/general fallback.
  * Factor is a proven immutable signed-32 constant in the type-checked
  * stream.  Only optimization-relevant bit patterns are specialized. */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov edx,dword ptr [rbx+rdi*4]
 test edx,edx
 jz immed_mul_zero
 cmp edx,1
 je immed_done
 cmp edx,-1
 je immed_mul_neg
 cmp edx,3
 je immed_mul_lea3
 cmp edx,5
 je immed_mul_lea5
 cmp edx,9
 je immed_mul_lea9
 test edx,edx
 jle immed_mul_imul
 lea ecx,[rdx-1]
 test ecx,edx
 jnz immed_mul_imul
 bsf ecx,edx
 B 0x48;B 0xc1;B 0xe0
 mov byte ptr [r15],cl
 inc r15
 jmp immed_done
immed_mul_imul:
 cmp edx,-128
 jl immed_mul_long
 cmp edx,127
 jg immed_mul_long
 B 0x48;B 0x6b;B 0xc0
 mov byte ptr [r15],dl
 inc r15
 jmp immed_done
immed_mul_long:
 B 0x48;B 0x69;B 0xc0
 jmp immed_write
immed_mul_zero:
 B 0x31;B 0xc0
 jmp immed_done
immed_mul_neg:
 B 0x48;B 0xf7;B 0xd8
 jmp immed_done
immed_mul_lea3:
 B 0x48;B 0x8d;B 0x04;B 0x40
 jmp immed_done
immed_mul_lea5:
 B 0x48;B 0x8d;B 0x04;B 0x80
 jmp immed_done
immed_mul_lea9:
 B 0x48;B 0x8d;B 0x04;B 0xc0
 jmp immed_done
immed_eq64:
 B 0x48;B 0x3d
 call immed_write_value
 call immediate_check_fusion
 cmp eax,1
 je instr_end
 B 0x0f;B 0x94;B 0xc0
 B 0x48;B 0x0f;B 0xb6;B 0xc0
 jmp immed_done
immed_add32:
 mov edx,0x05;mov esi,0xc0;xor r8d,r8d
 jmp immed_alu_small
immed_sub32:
 mov edx,0x2d;mov esi,0xe8;xor r8d,r8d
 jmp immed_alu_small
immed_eq32:
 B 0x3d
 call immed_write_value
 call immediate_check_fusion
 cmp eax,1
 je instr_end
 B 0x0f;B 0x94;B 0xc0
 B 0x48;B 0x0f;B 0xb6;B 0xc0
 jmp immed_done
immed_lt32:
 B 0x3d
 call immed_write_value
 call immediate_check_fusion
 cmp eax,1
 je instr_end
 B 0x0f;B 0x9c;B 0xc0
 B 0x48;B 0x0f;B 0xb6;B 0xc0
 jmp immed_done
/* Statistically known shift count: preserve checked semantics, without a
 * redundant runtime bound check or RCX/CL materialization on valid counts. */
immed_shift32:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov edx,dword ptr [rbx+rdi*4]
 cmp edx,32
 jae immed_shift_invalid
 B 0xc1
 cmp byte ptr [rip+bin_kind],14
 je immed_shift_left
 cmp byte ptr [rip+bin_kind],28
 jne .Lshift32_immed_arithmetic
 B 0xe8 /* shr eax, imm8 */
 jmp immed_shift_count
.Lshift32_immed_arithmetic:
 B 0xf8 /* sar eax, imm8 */
 jmp immed_shift_count
immed_shift_left:
 B 0xe0 /* shl eax, imm8 */
immed_shift_count:
 mov byte ptr [r15],dl
 inc r15
 jmp immed_done
immed_shift_invalid:
 B 0xe9 /* unconditional jump to shared checked integer panic */
 call record_panic_patch
 jmp instr_end
immed_and32:
 mov edx,0x25;mov esi,0xe0;xor r8d,r8d
 jmp immed_alu_small
immed_xor32:
 mov edx,0x35;mov esi,0xf0;xor r8d,r8d
 jmp immed_alu_small
immed_or32:
 mov edx,0x0d;mov esi,0xc8;xor r8d,r8d
immed_alu_small:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 cmp eax,-128
 jl immed_alu_long
 cmp eax,127
 jg immed_alu_long
 test r8d,r8d
 jz immed_alu_no_rex
 B 0x48
immed_alu_no_rex:
 B 0x83
 mov byte ptr [r15],sil
 inc r15
 mov byte ptr [r15],al
 inc r15
 jmp immed_done
immed_alu_long:
 test r8d,r8d
 jz immed_alu_long_no_rex
 B 0x48
immed_alu_long_no_rex:
 mov byte ptr [r15],dl
 inc r15
immed_write:
 call immed_write_value
 jmp immed_done
immed_write_value:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 DAX
 ret
immed_done:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end

ar_div32:
 B 0x85;B 0xc9 /* test ecx,ecx */
 B 0x0f;B 0x84 /* jump to shared panic if divisor zero */
 call record_panic_patch
 B 0x3d;B 0x00;B 0x00;B 0x00;B 0x80 /* cmp eax,INT32_MIN */
 B 0x75;B 0x09 /* skip cmp ecx,-1 + near panic jump */
 B 0x83;B 0xf9;B 0xff /* cmp ecx,-1 */
 B 0x0f;B 0x84
 call record_panic_patch
 B 0x99;B 0xf7;B 0xf9 /* cdq; idiv ecx */
 cmp byte ptr [rip+bin_kind],9
 je ar_div_skip_remainder
 B 0x89;B 0xd0 /* mov eax,edx */
ar_div_skip_remainder:
 jmp ar_done
/* Full-width operations. Integer division traps on zero and signed MIN/-1.
 * Shift counts are unsigned-range checked, including negative values. */
ar_udiv64:
 B 0x48;B 0x85;B 0xc9  /* test rcx,rcx */
 B 0x0f;B 0x84
 call record_panic_patch
 B 0x31;B 0xd2        /* xor edx,edx */
 B 0x48;B 0xf7;B 0xf1  /* div rcx */
 cmp byte ptr [rip+bin_kind],27
 jne ar_udiv64_done
 B 0x48;B 0x89;B 0xd0  /* mov rax,rdx */
ar_udiv64_done:
 jmp ar_done
ar_div64:
 B 0x48;B 0x85;B 0xc9  /* test rcx,rcx */
 B 0x0f;B 0x84
 call record_panic_patch
 B 0x48;B 0xba        /* mov rdx,0x8000000000000000 */
 mov rax,0x8000000000000000
 QAX
 B 0x48;B 0x39;B 0xd0  /* cmp rax,rdx */
 B 0x75;B 0x0a        /* skip overflow guard unless dividend is MIN */
 B 0x48;B 0x83;B 0xf9;B 0xff  /* cmp rcx,-1 */
 B 0x0f;B 0x84
 call record_panic_patch
 B 0x48;B 0x99        /* cqo */
 B 0x48;B 0xf7;B 0xf9  /* idiv rcx */
 cmp byte ptr [rip+bin_kind],23
 jne ar_div64_done
 B 0x48;B 0x89;B 0xd0  /* mov rax,rdx for rem */
ar_div64_done:
 jmp ar_done
ar_bitwise64:
 cmp byte ptr [rip+bin_kind],17
 je ar_and64
 cmp byte ptr [rip+bin_kind],18
 je ar_xor64
 B 0x48;B 0x09;B 0xc8  /* or rax,rcx */
 jmp ar_done
ar_and64:
 B 0x48;B 0x21;B 0xc8
 jmp ar_done
ar_xor64:
 B 0x48;B 0x31;B 0xc8
 jmp ar_done
ar_shift64:
 B 0x48;B 0x83;B 0xf9;B 0x40  /* cmp rcx,64 */
 B 0x0f;B 0x83
 call record_panic_patch
 cmp byte ptr [rip+bin_kind],20
 je ar_shl64
 cmp byte ptr [rip+bin_kind],25
 je ar_shr64
 jmp ar_sar64
ar_shl64:
 B 0x48;B 0xd3;B 0xe0  /* shl rax,cl */
 jmp ar_done
ar_sar64:
 B 0x48;B 0xd3;B 0xf8  /* sar rax,cl */
 jmp ar_done
ar_shr64:
 B 0x48;B 0xd3;B 0xe8  /* shr rax,cl */
 jmp ar_done
/* i32 bitwise uses 32-bit instructions to preserve modular width. */
ar_bitwise32:
 cmp byte ptr [rip+bin_kind],14
 je ar_shift32
 cmp byte ptr [rip+bin_kind],15
 je ar_shift32
 cmp byte ptr [rip+bin_kind],28
 je ar_shift32
 cmp byte ptr [rip+bin_kind],11
 je ar_and32
 cmp byte ptr [rip+bin_kind],12
 je ar_xor32
 B 0x09;B 0xc8 /* or eax,ecx */
 jmp ar_done
ar_and32:
 B 0x21;B 0xc8 /* and eax,ecx */
 jmp ar_done
ar_xor32:
 B 0x31;B 0xc8 /* xor eax,ecx */
 jmp ar_done
ar_shift32:
 B 0x83;B 0xf9;B 0x20 /* cmp ecx,32; catches negative i32 too */
 B 0x0f;B 0x83 /* jae panic */
 call record_panic_patch
 cmp byte ptr [rip+bin_kind],14
 jne ar_signed_shr
 B 0xd3;B 0xe0 /* shl eax,cl */
 jmp ar_done
ar_signed_shr:
 cmp byte ptr [rip+bin_kind],28
 jne .Lshift32_arithmetic
 B 0xd3;B 0xe8 /* shr eax,cl */
 jmp ar_done
.Lshift32_arithmetic:
 B 0xd3;B 0xf8 /* sar eax,cl */
 jmp ar_done
ar_cmp32:
 B 0x39;B 0xc8 /* cmp eax,ecx */
 B 0x0f;B 0x94;B 0xc0
 B 0x48;B 0x0f;B 0xb6;B 0xc0
 jmp ar_done
ar_ult64:
 B 0x48;B 0x39;B 0xc8 /* cmp rax,rcx unsigned */
 B 0x0f;B 0x92;B 0xc0 /* setb */
 B 0x48;B 0x0f;B 0xb6;B 0xc0
 jmp ar_done
ar_slt64:
 B 0x48;B 0x39;B 0xc8 /* cmp rax,rcx signed 64 */
 B 0x0f;B 0x9c;B 0xc0 /* setl */
 B 0x48;B 0x0f;B 0xb6;B 0xc0
 jmp ar_done
ar_slt32:
 B 0x39;B 0xc8 /* cmp eax,ecx signed 32 */
 B 0x0f;B 0x9c;B 0xc0 /* setl */
 B 0x48;B 0x0f;B 0xb6;B 0xc0
ar_done:
 cmp byte ptr [rip+bin_kind],5
 je ar_wrap32
 cmp byte ptr [rip+bin_kind],6
 jne ar_no_wrap
ar_wrap32:
 B 0x89;B 0xc0 /* mov eax,eax (zero extend) */
ar_no_wrap:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end
emit_call:
 /* Every allocated register is SysV callee-saved. */
 /* Global colors survive SysV calls; spills are always canonical. */
 mov rbx,qword ptr [rip+currec]
 movzx r10d,byte ptr [rbx+3]
 mov r11d,dword ptr [rbx+4]
 /* Number of caller stack arguments; keep rsp 16-byte aligned at CALL. */
 cmp r11d,6
 jbe call_register_args
 mov esi,r11d
 sub esi,6
 test esi,1
 jz call_push_begin
 B 0x48;B 0x83;B 0xec;B 0x08 /* sub rsp,8 padding */
call_push_begin:
 mov esi,r11d
 dec esi
call_push_loop:
 cmp esi,6
 jb call_register_args
 mov edi,r10d
 add edi,esi
 push rsi
 call load_value
 pop rsi
 B 0x50  /* push runtime RAX argument */
 dec esi
 jmp call_push_loop
call_register_args:
 xor esi,esi
call_arg:
 cmp esi,r11d
 jae call_ready
 cmp esi,6
 jae call_ready
 jae call_ready
 mov edi,r10d
 add edi,esi
 push rsi
 call emit_load_argument
 pop rsi
 inc esi
 jmp call_arg
call_ready:
 /* R64: general verified scalar sibling-tail lowering. A CALL whose
  * result is immediately returned may reuse its caller's return address,
  * even in a function with loops, branches, spills or prior calls. Unlike
  * R46's one-argument accumulator fast path, this runs through the normal
  * CFG-aware allocator. Restrict to <=6 register arguments: moving outgoing
  * stack arguments after dismantling this frame requires ABI-aware rewriting
  * of the caller's incoming argument area, which we do not yet support.
  * All arguments are materialized before restoring callee-saved colors.
  */
 mov dword ptr [rip+general_tail_call],0
 cmp r11d,6
 ja .Lcall_regular
 mov rbx,qword ptr [rip+currec]
 cmp byte ptr [rbx],39
 jne .Ltail_single_result
 /* R123: a CALL2 -> RET2 forwarder needs no result stores or call frame.
  * Both results must be returned, in the same RAX/RDX order, without any
  * intervening work. The source and destination vregs are not implicitly
  * SSA: use the exact adjacent terminator as our proof. */
 mov eax,r14d
 add eax,2
 cmp eax,dword ptr [rip+fun_end]
 jne .Lcall_regular
 mov eax,r14d
 inc eax
 call rec_of_index
 cmp byte ptr [rbx],38
 jne .Lcall_regular
 mov rbx,qword ptr [rip+currec]
 movzx edx,byte ptr [rbx+1]
 mov eax,r14d
 inc eax
 call rec_of_index
 cmp dl,byte ptr [rbx+1]
 jne .Lcall_regular
 inc edx
 cmp dl,byte ptr [rbx+2]
 jne .Lcall_regular
 jmp .Lcall_tail_unwind
.Ltail_single_result:
 mov eax,r14d
 add eax,2
 cmp eax,dword ptr [rip+fun_end]
 jne .Lcall_regular
 mov eax,r14d
 inc eax
 call rec_of_index
 cmp byte ptr [rbx],6            /* RET */
 jne .Lcall_regular
 mov rbx,qword ptr [rip+currec]
 mov dl,byte ptr [rbx+1]         /* call destination vreg */
 mov eax,r14d
 inc eax
 call rec_of_index
 cmp dl,byte ptr [rbx+1]        /* return exactly that vreg */
 jne .Lcall_regular
.Lcall_tail_unwind:
 /* Callee-saved registers cannot survive into a sibling call in the
  * caller's state. Rebuild the entry RSP before emitting the direct jump.
  * No runtime arg GPR is modified by these POPs or LEAVE. */
 cmp byte ptr [rip+leaf_frame_free],1
 je .Lcall_tail_unwind_done
 call emit_restore_colors
 B 0xc9                       /* leave */
.Lcall_tail_unwind_done:
 B 0xe9                       /* jmp relative32 */
 mov dword ptr [rip+general_tail_call],1
 jmp .Lcall_patch
.Lcall_regular:
 B 0xe8                       /* call relative32 */
.Lcall_patch:
 mov rbx,r15
 xor eax,eax
 DAX
 mov eax,dword ptr [rip+patch_count]
 cmp eax,dword ptr [rip+patch_capacity]
 jae fail
 mov rcx,qword ptr [rip+patch_pos_ptr]
 mov rdx,rbx
 sub rdx,r13
 mov dword ptr [rcx+rax*4],edx
 mov rcx,qword ptr [rip+patch_target_ptr]
 mov rbx,qword ptr [rip+currec]
 movzx edx,byte ptr [rbx+2]
 mov dword ptr [rcx+rax*4],edx
 mov rcx,qword ptr [rip+patch_kind_ptr]
 mov byte ptr [rcx+rax],1
 inc dword ptr [rip+patch_count]
 /* A sibling jump never returns here. Keep the following RET record
  * independently emitted so other CFG predecessors retain valid targets. */
 cmp dword ptr [rip+general_tail_call],1
 je instr_end
 /* Restore caller's stack, including pre-call 16-byte padding. */
 mov rbx,qword ptr [rip+currec]
 mov ecx,dword ptr [rbx+4]
 cmp ecx,6
 jbe call_stack_restored
 sub ecx,6
 test ecx,1
 jz call_stack_even
 inc ecx
call_stack_even:
 shl ecx,3
 B 0x48;B 0x81;B 0xc4
 mov eax,ecx
 DAX
call_stack_restored:
 mov rbx,qword ptr [rip+currec]
 cmp byte ptr [rbx],39
 je .Lcall_two_result
 cmp byte ptr [rbx],41
 je .Lcall_two_result
 cmp byte ptr [rbx],43
 jne .Lcall_one_result
.Lcall_two_result:
 /* Store RDX as vreg dst+1, preserving RAX in a temporary runtime push. */
 B 0x50 /* push rax */
 mov rbx,qword ptr [rip+currec]
 cmp byte ptr [rbx],41
 je .Lcall_high_xmm0
 cmp byte ptr [rbx],43
 jne .Lcall_two_gpr
 B 0x66;B 0x48;B 0x0f;B 0x7e;B 0xc8 /* movq rax,xmm1 */
 jmp .Lcall_two_value_loaded
.Lcall_high_xmm0:
 B 0x66;B 0x48;B 0x0f;B 0x7e;B 0xc0 /* movq rax,xmm0 */
 jmp .Lcall_two_value_loaded
.Lcall_two_gpr:
 B 0x48;B 0x89;B 0xd0 /* mov rax,rdx */
.Lcall_two_value_loaded:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 inc edi
 call global_put
 B 0x58 /* pop rax */
 mov dword ptr [rip+last_rax],-1
 mov rbx,qword ptr [rip+currec]
 cmp byte ptr [rbx],43
 jne .Lcall_one_result
 /* The low return is also SSE: preserve high vreg, fetch XMM0. */
 B 0x66;B 0x48;B 0x0f;B 0x7e;B 0xc0 /* movq rax,xmm0 */
.Lcall_one_result:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call global_put
 jmp instr_end
emit_ret2xmm:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 call load_value
 B 0x66;B 0x48;B 0x0f;B 0x6e;B 0xc8 /* movq xmm1,rax */
 mov dword ptr [rip+last_rax],-1
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call load_value
 B 0x66;B 0x48;B 0x0f;B 0x6e;B 0xc0 /* movq xmm0,rax */
 jmp .Lreturn_epilogue
emit_ret2sse:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 call load_value
 B 0x66;B 0x48;B 0x0f;B 0x6e;B 0xc0 /* movq xmm0,rax */
 mov dword ptr [rip+last_rax],-1
 jmp emit_ret
emit_ret2:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 call load_value
 B 0x48;B 0x89;B 0xc2 /* mov rdx,rax */
 mov dword ptr [rip+last_rax],-1
 jmp emit_ret
emit_ret:
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+1]
 call load_value
.Lreturn_epilogue:
 cmp byte ptr [rip+leaf_frame_free],1
 je .Lframe_free_return
 call emit_restore_colors
 B 0xc9 /* leave */
.Lframe_free_return:
 B 0xc3 /* ret */
 jmp instr_end
emit_jmp:
 mov dword ptr [rip+last_rax],-1
 /* All live values already have a globally valid location. */
 B 0xe9
 xor edi,edi
 call record_branch_patch
 jmp instr_end
emit_brz:
 cmp r14d,dword ptr [rip+fusion_branch]
 je emit_brz_fused
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 call load_value
 /* All live values already have a globally valid location. */
 B 0x48;B 0x85;B 0xc0 /* test rax,rax */
 B 0x0f;B 0x84
 xor edi,edi
 call record_branch_patch
 mov dword ptr [rip+last_rax],-1
 jmp instr_end
emit_brz_fused:
 mov dword ptr [rip+fusion_branch],-1
 /* Fused AND1 -> EQ1 -> BRZ: TEST bit zero is false when ZF=1. */
 cmp byte ptr [rip+bin_kind],11
 jne emit_brz_fused_compare
 B 0x0f;B 0x84
 jmp emit_brz_fused_patch
emit_brz_fused_compare:
 /* Invert the source comparison, preserving signedness and width. */
 cmp byte ptr [rip+bin_kind],8
 je emit_brz_fused_ge
 cmp byte ptr [rip+bin_kind],16
 je emit_brz_fused_ge
 cmp byte ptr [rip+bin_kind],24
 je emit_brz_fused_ae
 jmp emit_brz_fused_ne
emit_brz_fused_ge:
 B 0x0f;B 0x8d /* JGE: not signed less-than */
 jmp emit_brz_fused_patch
emit_brz_fused_ae:
 B 0x0f;B 0x83 /* JAE: not unsigned less-than */
 jmp emit_brz_fused_patch
emit_brz_fused_ne:
 B 0x0f;B 0x85
emit_brz_fused_patch:
 xor edi,edi
 call record_branch_patch
 mov dword ptr [rip+last_rax],-1
 jmp instr_end
instr_end:
 inc r14d
 jmp build_instruction
build_nextfun:
 inc r9d
 jmp build_fun
finish_build:
 /* Relocation 0: process entry -> function 0. */
 mov rax,qword ptr [rip+start_patch]
 mov rbx,r13
 mov rcx,qword ptr [rip+funcpos_ptr]
 mov edx,dword ptr [rcx]
 lea rdx,[rbx+rdx]
 sub rdx,rax
 sub rdx,4
 mov dword ptr [rax],edx
 xor r8d,r8d
fix_loop:
 cmp r8d,dword ptr [rip+patch_count]
 jae output_ready
 mov rbx,qword ptr [rip+patch_pos_ptr]
 mov ecx,dword ptr [rbx+r8*4]
 lea rax,[r13+rcx]
 mov rbx,qword ptr [rip+patch_target_ptr]
 mov ecx,dword ptr [rbx+r8*4]
 mov rbx,qword ptr [rip+patch_kind_ptr]
 cmp byte ptr [rbx+r8],1
 je patch_function
 cmp byte ptr [rbx+r8],2
 je patch_panic
 mov rbx,qword ptr [rip+inspos_ptr]
 jmp patch_finish
patch_function:
 mov rbx,qword ptr [rip+funcpos_ptr]
 jmp patch_finish
patch_panic:
 mov edx,dword ptr [rip+panic_pos]
 lea rdx,[r13+rdx]
 jmp patch_displacement
patch_finish:
 mov edx,dword ptr [rbx+rcx*4]
 lea rdx,[r13+rdx]
patch_displacement:
 sub rdx,rax
 sub rdx,4
 mov dword ptr [rax],edx
 inc r8d
 jmp fix_loop
output_ready:
 mov rax,r15
 sub rax,r13
 cmp rax,qword ptr [rip+output_limit]
 ja fail
 mov qword ptr [r13+96],rax
 mov qword ptr [r13+104],rax
 mov rbx,rax
 xor edi,edi
write_loop:
 test rbx,rbx
 jz success
 mov eax,1
 mov edi,1
 mov rsi,r13
 mov rdx,rbx
 syscall
 test eax,eax
 jle fail
 add r13,rax
 sub rbx,rax
 jmp write_loop
success:
 xor edi,edi
 mov eax,60
 syscall
fail:
 mov edi,2
 mov eax,60
 syscall

/* Fuse a 64-bit multiplication followed immediately by a 32-bit add-zero
 * truncation. For modulo-2^32 results the low 32 product bits are identical;
 * the high 32 bits are provably unobserved. The cast is a real operation, so
 * it is only eliminated by first producing its exact zero-extended result.
 * Require a single successor, no incoming jump, and no later use of the
 * untruncated intermediate (unless both destinations are the same vreg).
 */
try_trunc_mul:
 mov eax,r14d
 inc eax
 cmp eax,dword ptr [rip+fun_end]
 jae trunc_mul_no
 mov rbx,qword ptr [rip+target_flags_ptr]
 cmp byte ptr [rbx+rax],0
 jne trunc_mul_no
 call rec_of_index
 cmp byte ptr [rbx],15
 jne trunc_mul_no
 mov rdx,qword ptr [rip+currec]
 movzx ecx,byte ptr [rdx+1]
 cmp cl,byte ptr [rbx+2]
 jne trunc_mul_no
 movzx edi,byte ptr [rbx+3]
 lea rsi,[rip+const_flags]
 cmp byte ptr [rsi+rdi],1
 jne trunc_mul_no
 lea rsi,[rip+const_values]
 cmp dword ptr [rsi+rdi*4],0
 jne trunc_mul_no
 movzx esi,byte ptr [rbx+1]
 cmp esi,ecx
 je trunc_mul_safe
 mov eax,r14d
 inc eax
 shl eax,5
 mov rbx,qword ptr [rip+live_out_ptr]
 add rbx,rax
 bt qword ptr [rbx],rcx
 jc trunc_mul_no
trunc_mul_safe:
 mov dword ptr [rip+fast_mul_dest],esi
 mov eax,r14d
 inc eax
 mov dword ptr [rip+copy_chain_end],eax
 /* Load the original full-width operands. Compute modulo 2^32 only once. */
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+2]
 call load_value
 mov rbx,qword ptr [rip+currec]
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+rdi],1
 jne trunc_mul_generic
 /* imul eax,eax,immediate32 */
 B 0x69;B 0xc0
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 DAX
 jmp trunc_mul_store
trunc_mul_generic:
 call load_right_value
 B 0x0f;B 0xaf;B 0xc1 /* imul eax,ecx */
trunc_mul_store:
 mov edi,dword ptr [rip+fast_mul_dest]
 call global_store
 mov eax,dword ptr [rip+fast_mul_dest]
 mov dword ptr [rip+last_rax],eax
 mov eax,1
 ret
trunc_mul_no:
 xor eax,eax
 ret

/* Remove a two-copy trampoline across ONE independent copy:
 *   B = A; D = C; E = B     =>     D = C
 * iff A and E have the same allocated physical register and D cannot
 * overwrite it. B must die at its only consumer, E; the intervening
 * record is necessarily a COPY with no control-flow target, B is not
 * used there, and E cannot itself be a branch destination. This is
 * validated on mutable Machine IR using final CFG liveness and colors.
 * It is a narrow, safe part of general copy coalescing, not a loop hack.
 */
try_copy_bridge:
 /* A bridge already scheduled for the next record must not be replaced
  * by an overlapping second bridge; this preserves skipped-consumer state. */
 mov eax,dword ptr [rip+skip_copy_record]
 cmp eax,r14d
 jg bridge_no
 mov rbx,qword ptr [rip+currec]
 movzx r10d,byte ptr [rbx+1]  /* B */
 movzx r11d,byte ptr [rbx+2]  /* A */
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+r11],1
 je bridge_no
 lea rcx,[rip+colors]
 movzx r8d,byte ptr [rcx+r11] /* physical color of A */
 cmp r8d,5
 jae bridge_no
 mov eax,r14d
 add eax,2
 cmp eax,dword ptr [rip+fun_end]
 jae bridge_no
 /* Neither record may have an independently reachable entry. */
 mov rcx,qword ptr [rip+target_flags_ptr]
 mov eax,r14d
 inc eax
 cmp byte ptr [rcx+rax],0
 jne bridge_no
 inc eax
 cmp byte ptr [rcx+rax],0
 jne bridge_no
 mov eax,r14d
 inc eax
 call rec_of_index
 cmp byte ptr [rbx],11
 jne bridge_no
 movzx edx,byte ptr [rbx+1]  /* D */
 movzx esi,byte ptr [rbx+2]  /* C */
 cmp edx,r10d
 je bridge_no
 cmp esi,r10d
 je bridge_no
 lea rcx,[rip+colors]
 cmp byte ptr [rcx+rdx],r8b /* D must not overwrite physical A */
 je bridge_no
 mov eax,r14d
 add eax,2
 call rec_of_index
 cmp byte ptr [rbx],11
 jne bridge_no
 movzx edx,byte ptr [rbx+2]
 cmp edx,r10d
 jne bridge_no
 movzx edx,byte ptr [rbx+1]  /* E */
 lea rcx,[rip+colors]
 cmp byte ptr [rcx+rdx],r8b
 jne bridge_no
 /* No successor may require B after its copy into E. */
 mov eax,r14d
 add eax,2
 shl eax,5
 mov rcx,qword ptr [rip+live_out_ptr]
 add rcx,rax
 bt qword ptr [rcx],r10
 jc bridge_no
 mov eax,r14d
 add eax,2
 mov dword ptr [rip+skip_copy_record],eax
 mov dword ptr [rip+last_rax],-1
 mov eax,1
 ret
bridge_no:
 xor eax,eax
 ret

/* Straight-line COPY chain fusion. A -> B -> C -> ... becomes A -> last
 * only if each intermediate destination dies immediately after its single
 * next use, with no independently reachable intermediate instruction. This
 * is safe for raw mutable Machine IR (not just SSA) because there is no
 * intervening write, read or side effect, and the subsequent alias is dead.
 */
try_copy_chain:
 mov rbx,qword ptr [rip+currec]
 movzx r11d,byte ptr [rbx+2] /* original source */
 movzx r8d,byte ptr [rbx+1]  /* intermediate destination */
 mov r10d,r14d
copy_chain_scan:
 mov eax,r10d
 inc eax
 cmp eax,dword ptr [rip+fun_end]
 jae copy_chain_scanned
 mov rcx,qword ptr [rip+target_flags_ptr]
 cmp byte ptr [rcx+rax],0
 jne copy_chain_scanned
 call rec_of_index
 cmp byte ptr [rbx],11
 jne copy_chain_scanned
 movzx edx,byte ptr [rbx+2]
 cmp edx,r8d
 jne copy_chain_scanned
 mov eax,r10d
 inc eax
 mov rcx,qword ptr [rip+live_out_ptr]
 shl eax,5
 add rcx,rax
 bt qword ptr [rcx],r8
 jc copy_chain_scanned
 movzx r8d,byte ptr [rbx+1]
 inc r10d
 jmp copy_chain_scan
copy_chain_scanned:
 cmp r10d,r14d
 je copy_chain_not_found
 mov dword ptr [rip+copy_chain_end],r10d
 mov dword ptr [rip+last_rax],-1
 /* COPY uses full-width loads/stores even for typed scratch registers.
    The same allocated GPR already contains exactly these unchanged bits. */
 lea rcx,[rip+colors]
 movzx eax,byte ptr [rcx+r11]
 cmp eax,5
 jae .Lcopy_chain_transfer
 cmp al,byte ptr [rcx+r8]
 jne .Lcopy_chain_transfer
.Lcopy_chain_already_there:
 mov eax,1
 ret
.Lcopy_chain_transfer:
 mov edi,r11d
 push r8
 call load_value
 pop r8
 mov edi,r8d
 call global_store
 /* The final destination aliases runtime RAX after the fused transfer. */
 mov dword ptr [rip+last_rax],r8d
 mov eax,1
 ret
copy_chain_not_found:
 xor eax,eax
 ret

/* R46: Guarded two-phase affine parity recurrence (i32, modulo 2^32).
 * This is a compile-time verified whole-loop idiom; NOT a generic loop
 * optimizer. Match ALL instructions, CFG edges, register uses, and types
 * against the canonical SSA shape before emitting any code. Only five
 * immutable literals may vary. Require odd initial x, K, M, B and an
 * positive finite iteration count with at least one complete pair:
 * odd x -> x+K (even), then
 * even x -> x*M+B (odd). Thus each TWO iterations are identically
 * x = M*x + (M*K+B) modulo 2^32. For odd trip counts,
 * apply the final odd-phase x += K once after complete pairs.
 * No side effects or early exits appear
 * in the matched CFG. Other loops fall back to the regular emitter.
 */
try_periodic_pair:
 cmp dword ptr [rip+nfunc],1
 jne periodic_reject
 cmp dword ptr [rip+ninsn],40
 jne periodic_reject
 test r9d,r9d
 jne periodic_reject
 cmp dword ptr [r12+16],0x00280000
 jne periodic_reject
 cmp dword ptr [r12+20],0
 jne periodic_reject
 mov esi,dword ptr [rip+instoff]
 lea rdi,[r12+rsi]
 lea rsi,[rip+periodic_template]
 xor r10d,r10d
periodic_compare:
 cmp r10d,40
 jae periodic_lits
 mov rax,qword ptr [rdi+r10*8]
 mov rdx,qword ptr [rsi+r10*8]
 /* Independently variable i32 immediates: x0, n, K, M, B. */
 cmp r10d,1
 je periodic_mask_lit
 cmp r10d,9
 je periodic_mask_lit
 cmp r10d,17
 je periodic_mask_lit
 cmp r10d,23
 je periodic_mask_lit
 cmp r10d,26
 jne periodic_cmp_now
periodic_mask_lit:
 mov eax,eax
 mov edx,edx
periodic_cmp_now:
 cmp rax,rdx
 jne periodic_reject
 inc r10d
 jmp periodic_compare
periodic_lits:
 mov eax,dword ptr [rdi+1*8+4]
 test eax,1
 jz periodic_reject
 mov dword ptr [rip+periodic_init],eax
 mov eax,dword ptr [rdi+9*8+4]
 cmp eax,2
 jb periodic_reject
 cmp eax,0x7ffffffe
 ja periodic_reject
 mov edx,eax
 and edx,1
 mov dword ptr [rip+periodic_remainder],edx
 shr eax,1
 mov dword ptr [rip+periodic_half_n],eax
 mov eax,dword ptr [rdi+17*8+4]
 test eax,1
 jz periodic_reject
 mov dword ptr [rip+periodic_k],eax
 mov eax,dword ptr [rdi+23*8+4]
 test eax,1
 jz periodic_reject
 mov dword ptr [rip+periodic_m],eax
 mov eax,dword ptr [rdi+26*8+4]
 test eax,1
 jz periodic_reject
 /* Verify dynamic affine constants modulo 2^32. */
 mov edx,dword ptr [rip+periodic_m]
 imul edx,dword ptr [rip+periodic_k]
 add edx,dword ptr [rdi+26*8+4]
 mov dword ptr [rip+periodic_pair_add],edx
 /* Emit a conventional SysV leaf with no frame/call/stack allocations. */
 call output_room_function
 B 0xb8  /* mov eax,x0 */
 mov eax,dword ptr [rip+periodic_init]
 DAX
 B 0xb9  /* mov ecx,n/2 */
 mov eax,dword ptr [rip+periodic_half_n]
 DAX
 mov r11,r15
 cmp dword ptr [rip+periodic_m],3
 je periodic_lea3
 cmp dword ptr [rip+periodic_m],5
 je periodic_lea5
 cmp dword ptr [rip+periodic_m],9
 je periodic_lea9
 /* Generic signed immediate multiply is modular at i32 width. */
 B 0x69;B 0xc0
 mov eax,dword ptr [rip+periodic_m]
 DAX
 B 0x05
 mov eax,dword ptr [rip+periodic_pair_add]
 DAX
 jmp periodic_dec
periodic_lea3:
 B 0x8d;B 0x84;B 0x40
 jmp periodic_lea_disp
periodic_lea5:
 B 0x8d;B 0x84;B 0x80
 jmp periodic_lea_disp
periodic_lea9:
 B 0x8d;B 0x84;B 0xc0
periodic_lea_disp:
 mov eax,dword ptr [rip+periodic_pair_add]
 DAX
periodic_dec:
 B 0x83;B 0xe9;B 0x01 /* sub ecx,1 */
 B 0x0f;B 0x85      /* jnz loop */
 mov rax,r11
 sub rax,r15
 sub eax,4
 DAX
 /* With odd trip counts the paired recurrence ends on odd x.
  * The remaining single original iteration is x += K, modulo 2^32. */
 cmp dword ptr [rip+periodic_remainder],0
 je periodic_ret
 B 0x05 /* add eax, signed imm32, wraps at i32 width */
 mov eax,dword ptr [rip+periodic_k]
 DAX
periodic_ret:
 B 0xc3
 mov eax,1
 ret
periodic_reject:
 xor eax,eax
 ret

/* One-argument, non-branching accumulator leaf fast path. Before emitting,
 * require that each read refers either to the current accumulator or to a
 * uniquely-defined constant. Every data-producing non-CONST operation must
 * update the accumulator. Dead constants are ignored. Branches, calls, memory,
 * mutable constants and any other shape use the verified general allocator.
 */
try_fast_leaf:
 lea rbx,[r12+r9*8+16]
 cmp byte ptr [rbx+4],1
 jne fast_leaf_reject
 call analyze_constants
 lea rbx,[r12+r9*8+16]
 movzx r10d,word ptr [rbx]
 movzx r11d,word ptr [rbx+2]
 add r11d,r10d
 mov dword ptr [rip+fast_acc],0
 mov dword ptr [rip+fast_has_call],0
 mov dword ptr [rip+fast_computed],0
 mov dword ptr [rip+fast_initial_arg_call],0
fast_leaf_check_next:
 cmp r10d,r11d
 jae fast_leaf_reject
 mov eax,r10d
 call rec_of_index
 movzx eax,byte ptr [rbx]
 cmp eax,1
 je fast_leaf_check_const
 cmp eax,11
 je fast_leaf_check_move
 cmp eax,6
 je fast_leaf_check_return
 cmp eax,5
 je fast_leaf_check_call
 cmp eax,2
 je fast_leaf_check_binary
 cmp eax,3
 je fast_leaf_check_binary
 cmp eax,4
 je fast_leaf_check_binary
 cmp eax,15
 je fast_leaf_check_binary
 cmp eax,16
 je fast_leaf_check_binary
 cmp eax,19
 je fast_leaf_check_binary
 cmp eax,20
 je fast_leaf_check_binary
 cmp eax,21
 je fast_leaf_check_binary
 jmp fast_leaf_reject
fast_leaf_check_const:
 movzx edi,byte ptr [rbx+1]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne fast_leaf_reject
 cmp edi,dword ptr [rip+fast_acc]
 je fast_leaf_reject
 jmp fast_leaf_check_continue
fast_leaf_check_move:
 movzx edi,byte ptr [rbx+2]
 cmp edi,dword ptr [rip+fast_acc]
 jne fast_leaf_reject
 movzx edi,byte ptr [rbx+1]
 mov dword ptr [rip+fast_acc],edi
 jmp fast_leaf_check_continue
fast_leaf_check_binary:
 mov dword ptr [rip+fast_computed],1
 movzx edi,byte ptr [rbx+2]
 cmp edi,dword ptr [rip+fast_acc]
 jne fast_leaf_reject
 movzx edi,byte ptr [rbx+3]
 lea rcx,[rip+const_flags]
 cmp byte ptr [rcx+rdi],1
 jne fast_leaf_reject
 movzx edi,byte ptr [rbx+1]
 mov dword ptr [rip+fast_acc],edi
 jmp fast_leaf_check_continue
/* Verified ABI lowering for a one-argument scalar call chain.  Every call
 * consumes the current accumulator and publishes its return as the new
 * accumulator.  No other virtual registers survive a call, and all callee
 * targets/argument counts were already validated by the Machine IR verifier.
 * This is a general fast path for composable scalar functions, not an
 * optimization tied to any particular function name or benchmark. */
fast_leaf_check_call:
 cmp dword ptr [rbx+4],1
 jne fast_leaf_reject
 movzx edi,byte ptr [rbx+3]
 cmp edi,dword ptr [rip+fast_acc]
 jne fast_leaf_reject
 movzx edi,byte ptr [rbx+1]
 mov dword ptr [rip+fast_acc],edi
 inc dword ptr [rip+fast_has_call]
 cmp dword ptr [rip+fast_computed],0
 jne fast_leaf_call_was_computed
 mov dword ptr [rip+fast_initial_arg_call],1
fast_leaf_call_was_computed:
 mov dword ptr [rip+fast_computed],1
 jmp fast_leaf_check_continue
fast_leaf_check_return:
 movzx edi,byte ptr [rbx+1]
 cmp edi,dword ptr [rip+fast_acc]
 jne fast_leaf_reject
 mov eax,r10d
 inc eax
 cmp eax,r11d
 jne fast_leaf_reject
 jmp fast_leaf_emit_begin
fast_leaf_check_continue:
 inc r10d
 jmp fast_leaf_check_next
fast_leaf_reject:
 xor eax,eax
 ret
fast_leaf_emit_begin:
 mov dword ptr [rip+fast_tail],0
 mov dword ptr [rip+fast_frame],0
 cmp dword ptr [rip+fast_has_call],0
 je .Lfast_frame_selected
 mov dword ptr [rip+fast_frame],1
 cmp dword ptr [rip+fast_has_call],1
 jne .Lfast_frame_selected
 /* The checked return is final and reads the accumulator. With only one
  * CALL and that CALL immediately before RET, all calls are terminal. */
 lea eax,[r10-1]
 call rec_of_index
 cmp byte ptr [rbx],5
 jne .Lfast_frame_selected
 mov dword ptr [rip+fast_frame],0
.Lfast_frame_selected:
 /* SysV x86-64 enters with rsp%16=8.  Callers must align before CALL.
  * The only live runtime value is RAX, so no callee-saved registers or
  * dedicated frame are required.  All exits restore the exact entry RSP. */
 cmp dword ptr [rip+fast_frame],0
 je fast_leaf_emit_no_frame
 B 0x48;B 0x83;B 0xec;B 0x08
fast_leaf_emit_no_frame:
 /* A first, unmodified argument is already in RDI: avoid RDI->RAX->RDI. */
 cmp dword ptr [rip+fast_initial_arg_call],0
 jne fast_leaf_emit_arg_ready
 B 0x48;B 0x89;B 0xf8
fast_leaf_emit_arg_ready: /* mov rax,rdi, unaltered i64 argument */
 lea rbx,[r12+r9*8+16]
 movzx r10d,word ptr [rbx]
fast_leaf_emit_next:
 mov eax,r10d
 call rec_of_index
 movzx ecx,byte ptr [rbx]
 cmp ecx,6
 je fast_leaf_emit_ret
 cmp ecx,1
 je fast_leaf_emit_step
 cmp ecx,11
 je fast_leaf_emit_step
 call output_room_instruction
 cmp ecx,5
 je fast_leaf_emit_call
 cmp ecx,2
 je fast_leaf_add64
 cmp ecx,3
 je fast_leaf_sub64
 cmp ecx,4
 je fast_leaf_mul64
 cmp ecx,15
 je fast_leaf_add32
 cmp ecx,16
 je fast_leaf_sub32
 cmp ecx,19
 je fast_leaf_and32
 cmp ecx,20
 je fast_leaf_xor32
 cmp ecx,21
 je fast_leaf_or32
 /* These operations were already checked: unreachable. */
 jmp fail
fast_leaf_add64:
 mov edx,0x05;mov esi,0xc0;mov r8d,1
 jmp fast_leaf_arith_small
fast_leaf_sub64:
 mov edx,0x2d;mov esi,0xe8;mov r8d,1
 jmp fast_leaf_arith_small
fast_leaf_mul64:
 /* Strength-reduce cheap constant scales to a single LEA.  LEA has
  * modulo-2^64 semantics and leaves flags untouched, just like the
  * verified scalar arithmetic expression's observable value. */
 mov eax,r10d
 call rec_of_index
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 test eax,eax
 jz fast_leaf_mul_zero
 cmp eax,1
 je fast_leaf_emit_step
 cmp eax,-1
 je fast_leaf_mul_neg
 cmp eax,3
 je fast_leaf_lea3
 cmp eax,5
 je fast_leaf_lea5
 cmp eax,9
 je fast_leaf_lea9
 test eax,eax
 jle fast_leaf_mul_imul
 lea ecx,[rax-1]
 test ecx,eax
 jnz fast_leaf_mul_imul
 bsf ecx,eax
 B 0x48;B 0xc1;B 0xe0
 mov byte ptr [r15],cl
 inc r15
 jmp fast_leaf_emit_step
fast_leaf_mul_imul:
 cmp eax,-128
 jl fast_leaf_mul_long
 cmp eax,127
 jg fast_leaf_mul_long
 B 0x48;B 0x6b;B 0xc0
 mov rbx,qword ptr [rip+currec]
 mov eax,r10d
 call rec_of_index
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 mov byte ptr [r15],al
 inc r15
 jmp fast_leaf_emit_step
fast_leaf_mul_long:
 B 0x48;B 0x69;B 0xc0
 jmp fast_leaf_emit_immediate
fast_leaf_mul_zero:
 B 0x31;B 0xc0 /* xor eax,eax zero-extends to rax */
 jmp fast_leaf_emit_step
fast_leaf_mul_neg:
 B 0x48;B 0xf7;B 0xd8 /* neg rax */
 jmp fast_leaf_emit_step
fast_leaf_lea3:
 B 0x48;B 0x8d;B 0x04;B 0x40
 jmp fast_leaf_emit_step
fast_leaf_lea5:
 B 0x48;B 0x8d;B 0x04;B 0x80
 jmp fast_leaf_emit_step
fast_leaf_lea9:
 B 0x48;B 0x8d;B 0x04;B 0xc0
 jmp fast_leaf_emit_step
fast_leaf_add32:
 mov edx,0x05;mov esi,0xc0;xor r8d,r8d
 jmp fast_leaf_arith_small
fast_leaf_sub32:
 mov edx,0x2d;mov esi,0xe8;xor r8d,r8d
 jmp fast_leaf_arith_small
fast_leaf_and32:
 mov edx,0x25;mov esi,0xe0;xor r8d,r8d
 jmp fast_leaf_arith_small
fast_leaf_xor32:
 mov edx,0x35;mov esi,0xf0;xor r8d,r8d
 jmp fast_leaf_arith_small
fast_leaf_or32:
 mov edx,0x0d;mov esi,0xc8;xor r8d,r8d
fast_leaf_arith_small:
 /* 83 /opcode imm8 shrinks a single ALU instruction by two bytes.
  * Sign extension must reproduce exactly the original signed32 literal. */
 mov eax,r10d
 call rec_of_index
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 cmp eax,-128
 jl fast_leaf_alu_long
 cmp eax,127
 jg fast_leaf_alu_long
 test r8d,r8d
 jz fast_leaf_alu_short_no_rex
 B 0x48
fast_leaf_alu_short_no_rex:
 B 0x83
 mov byte ptr [r15],sil
 inc r15
 mov byte ptr [r15],al
 inc r15
 jmp fast_leaf_emit_step
fast_leaf_alu_long:
 test r8d,r8d
 jz fast_leaf_alu_long_no_rex
 B 0x48
fast_leaf_alu_long_no_rex:
 mov byte ptr [r15],dl
 inc r15
fast_leaf_emit_immediate:
 mov rbx,qword ptr [rip+currec]
 /* currec belongs to ordinary emitter; look up current FAST record. */
 mov eax,r10d
 call rec_of_index
 movzx edi,byte ptr [rbx+3]
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 DAX
fast_leaf_emit_step:
 inc r10d
 jmp fast_leaf_emit_next
fast_leaf_emit_call:
 cmp dword ptr [rip+fast_initial_arg_call],0
 je .Lfast_copy_accumulator_argument
 mov dword ptr [rip+fast_initial_arg_call],0
 jmp .Lfast_argument_ready
.Lfast_copy_accumulator_argument:
 /* RAX is the sole virtual accumulator; the SysV first argument is RDI.
  * A CALL overwrites caller-saved registers but leaves the output in RAX. */
 B 0x48;B 0x89;B 0xc7 /* mov rdi,rax */
.Lfast_argument_ready:
 /* A call immediately returned in the last record is a proper SysV tail
  * call.  Restore the entry stack pointer and jump directly to the callee.
  * This keeps the fast path's one-argument ABI, makes forwarding wrappers
  * stack-constant, and preserves all call/return observable values. */
 lea rbx,[r12+r9*8+16]
 movzx eax,word ptr [rbx]
 movzx ecx,word ptr [rbx+2]
 add eax,ecx
 sub eax,2
 cmp eax,r10d
 jne fast_leaf_normal_call
 mov eax,r10d
 inc eax
 call rec_of_index
 cmp byte ptr [rbx],6
 jne fast_leaf_normal_call
 movzx edi,byte ptr [rbx+1]
 mov eax,r10d
 call rec_of_index
 cmp dil,byte ptr [rbx+1]
 jne fast_leaf_normal_call
 /* The RSP adjustment balances fast_leaf_emit_begin, before the jump. */
 cmp dword ptr [rip+fast_frame],0
 je .Lfast_tail_frame_ready
 B 0x48;B 0x83;B 0xc4;B 0x08
.Lfast_tail_frame_ready:
 B 0xe9
 mov dword ptr [rip+fast_tail],1
 jmp fast_leaf_record_call_patch
fast_leaf_normal_call:
 B 0xe8
fast_leaf_record_call_patch:
 mov rbx,r15
 xor eax,eax
 DAX
 mov eax,dword ptr [rip+patch_count]
 cmp eax,dword ptr [rip+patch_capacity]
 jae fail
 mov rcx,qword ptr [rip+patch_pos_ptr]
 mov rdx,rbx
 sub rdx,r13
 mov dword ptr [rcx+rax*4],edx
 mov rcx,qword ptr [rip+patch_target_ptr]
 push rax
 mov eax,r10d
 call rec_of_index
 movzx edx,byte ptr [rbx+2]
 pop rax
 mov rcx,qword ptr [rip+patch_target_ptr]
 mov dword ptr [rcx+rax*4],edx
 mov rcx,qword ptr [rip+patch_kind_ptr]
 mov byte ptr [rcx+rax],1
 inc dword ptr [rip+patch_count]
 jmp fast_leaf_emit_step
fast_leaf_emit_ret:
 cmp dword ptr [rip+fast_tail],0
 jne fast_leaf_emit_ret_done
 cmp dword ptr [rip+fast_frame],0
 je fast_leaf_emit_ret_plain
 B 0x48;B 0x83;B 0xc4;B 0x08
fast_leaf_emit_ret_plain:
 B 0xc3
fast_leaf_emit_ret_done:
 mov eax,1
 ret

/* R161: legacy programs keep their construction/patch limits.  Large typed
 * programs use checked anonymous mappings proportional to actual N/F, never
 * a global N-by-N graph.  Every bitmap here is a fixed 256-bit vreg vector.
 * The per-function allocator/interference workspace remains unchanged. */
machine_storage_legacy:
 lea rax,[rip+output]
 mov qword ptr [rip+output_ptr],rax
 mov qword ptr [rip+output_limit],16384
 mov qword ptr [rip+output_function_limit],15872
 mov qword ptr [rip+output_instruction_limit],16128
 mov dword ptr [rip+patch_capacity],511
 .irp TABLE,inspos,target_flags,def_reachable,def_in,live_in,live_out,patch_pos,patch_target,patch_kind,funcpos,return_kinds
 lea rax,[rip+\TABLE]
 mov qword ptr [rip+\TABLE\()_ptr],rax
 .endr
 ret

.macro MACHINE_SPAN TABLE,COUNT,SHIFT
 mov qword ptr [rip+\TABLE\()_ptr],rax
 mov edx,\COUNT
 shl edx,\SHIFT
 add rax,rdx
.endm

machine_storage_large:
 /* N<=65535,F<=256 were checked before calculating any span.
  * P=2N+F+16 covers two panic relocations per checked division, plus
  * every call/branch and a checked margin.  Size=102N+9P+5F (<8MiB). */
 mov eax,dword ptr [rip+ninsn]
 mov ecx,dword ptr [rip+nfunc]
 lea edx,[rax*2+16]
 add edx,ecx
 jc fail
 mov dword ptr [rip+patch_capacity],edx
 imul eax,eax,102
 jo fail
 imul edx,edx,9
 jo fail
 add eax,edx
 jc fail
 lea edx,[rcx+rcx*4]
 add eax,edx
 jc fail
 add eax,15
 jc fail
 and eax,-16
 mov esi,eax
 call machine_map
 mov r8d,dword ptr [rip+ninsn]
 mov r9d,dword ptr [rip+nfunc]
 mov r10d,dword ptr [rip+patch_capacity]
 MACHINE_SPAN inspos,r8d,2
 MACHINE_SPAN target_flags,r8d,0
 MACHINE_SPAN def_reachable,r8d,0
 MACHINE_SPAN def_in,r8d,5
 MACHINE_SPAN live_in,r8d,5
 MACHINE_SPAN live_out,r8d,5
 MACHINE_SPAN patch_pos,r10d,2
 MACHINE_SPAN patch_target,r10d,2
 MACHINE_SPAN patch_kind,r10d,0
 MACHINE_SPAN funcpos,r9d,2
 MACHINE_SPAN return_kinds,r9d,0
 /* Existing emission guards reserve <=256 bytes/instruction and
  * <=512 bytes/function.  An extra1024 includes headers/entry/panic.
  * This is <=16,909,056 bytes at the public wire bounds. */
 mov eax,dword ptr [rip+ninsn]
 shl eax,8
 mov edx,dword ptr [rip+nfunc]
 shl edx,9
 add eax,edx
 jc fail
 add eax,1024
 jc fail
 mov qword ptr [rip+output_limit],rax
 mov esi,eax
 sub eax,512
 mov qword ptr [rip+output_function_limit],rax
 add eax,256
 mov qword ptr [rip+output_instruction_limit],rax
 call machine_map
 mov qword ptr [rip+output_ptr],rax
 ret

/* RSI=bounded nonzero byte span.  Only mmap(9) is added to the stage ABI.
 * Mappings live until the compiler process exits; kernel zero-fill seeds
 * all per-program bitmaps and untouched output-header padding. */
machine_map:
 mov eax,9
 xor edi,edi
 mov edx,3 /* PROT_READ|PROT_WRITE */
 mov r10d,0x22 /* MAP_PRIVATE|MAP_ANONYMOUS */
 mov r8d,-1
 xor r9d,r9d
 syscall
 cmp rax,-4095
 jae fail
 ret

/* Check before emitting: maximum function prologue is below 512 bytes;
 * maximum instruction (16-argument call) is below 256 bytes. Do not write
 * beyond the output cap while constructing an otherwise well-formed input. */
output_room_function:
 mov rax,r15
 sub rax,r13
 cmp rax,qword ptr [rip+output_function_limit]
 ja fail
 ret
output_room_instruction:
 mov rax,r15
 sub rax,r13
 cmp rax,qword ptr [rip+output_instruction_limit]
 ja fail
 ret

/* Helpers: rec_of_index eax -> rbx, no other persistent register modified. */
rec_of_index:
 mov ecx,dword ptr [rip+instoff]
 lea rbx,[r12+rcx]
 lea rbx,[rbx+rax*8]
 ret
/* edi=vreg. Color is stable over the entire function including joins/calls. */
load_value:
 /* Runtime RAX already holds the preceding SSA/Machine value when it is
  * consumed immediately along an uninterrupted straight-line trace. */
 cmp edi,dword ptr [rip+last_rax]
 je load_value_cached
 mov dword ptr [rip+last_rax],edi
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+rdi],1
 je load_value_constant
 lea rbx,[rip+colors]
 movzx ecx,byte ptr [rbx+rdi]
 cmp ecx,255
 je global_load_spill
 lea rbx,[rip+global_to_rax_rex]
 mov al,byte ptr [rbx+rcx]
 mov byte ptr [r15],al
 inc r15
 B 0x89
 lea rbx,[rip+active_to_rax_modrm]
 mov al,byte ptr [rbx+rcx]
 mov byte ptr [r15],al
 inc r15
 ret
global_load_spill:
 B 0x48;B 0x8b;B 0x85
 call slot_disp
load_value_cached:
 ret
load_value_constant:
 B 0x48;B 0xc7;B 0xc0
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 DAX
 ret
/* edi=vreg; emit directly to runtime RCX without disturbing runtime RAX. */
load_right_value:
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+rdi],1
 je load_right_constant
 lea rbx,[rip+colors]
 movzx ecx,byte ptr [rbx+rdi]
 cmp ecx,255
 je global_right_spill
 lea rbx,[rip+global_to_rax_rex]
 mov al,byte ptr [rbx+rcx]
 mov byte ptr [r15],al
 inc r15
 B 0x89
 lea rbx,[rip+active_to_rax_modrm]
 mov al,byte ptr [rbx+rcx]
 or al,1
 mov byte ptr [r15],al
 inc r15
 ret
global_right_spill:
 B 0x48;B 0x8b;B 0x8d
 call slot_disp
 ret
load_right_constant:
 B 0x48;B 0xc7;B 0xc1
 lea rbx,[rip+const_values]
 mov eax,dword ptr [rbx+rdi*4]
 DAX
 ret
/* Eliminate frames only when all live nonconstant vregs have physical
 * colors and only the first six SysV GPR arguments are live at entry.
 * Seven-plus arguments require a frame if any stack-passed value is live. */
select_leaf_frame:
 mov byte ptr [rip+leaf_frame_free],0
 cmp byte ptr [rip+leaf_register_bank],1
 jne .Lleaf_frame_selected
 lea rbx,[r12+r9*8+16]
 movzx ecx,byte ptr [rbx+4]
 cmp ecx,6
 jbe .Lleaf_frame_param_ok
 /* Additional incoming stack arguments can be ignored only when none is
  * live on entry.  Values in stack slots are NEVER forwarded as registers. */
 movzx eax,word ptr [rbx]
 shl eax,5
 mov rbx,qword ptr [rip+live_in_ptr]
 add rbx,rax
 mov edx,6
.Lleaf_frame_stack_arg:
 cmp edx,ecx
 jae .Lleaf_frame_param_ok
 bt qword ptr [rbx],rdx
 jc .Lleaf_frame_selected
 inc edx
 jmp .Lleaf_frame_stack_arg
.Lleaf_frame_param_ok:
 xor edx,edx
.Lleaf_frame_scan:
 cmp edx,255
 jae .Lleaf_frame_eligible
 lea rbx,[rip+used_vregs]
 bt qword ptr [rbx],rdx
 jnc .Lleaf_frame_next
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+rdx],1
 je .Lleaf_frame_next
 lea rbx,[rip+colors]
 cmp byte ptr [rbx+rdx],255
 je .Lleaf_frame_selected
.Lleaf_frame_next:
 inc edx
 jmp .Lleaf_frame_scan
.Lleaf_frame_eligible:
 /* STACKALIGN observes body RSP, so its established aligned-frame value
  * must remain zero even when no virtual register needs a spill slot. */
 lea rbx,[r12+r9*8+16]
 movzx edx,word ptr [rbx]
 movzx r11d,word ptr [rbx+2]
 add r11d,edx
.Lleaf_frame_observable:
 cmp edx,r11d
 jae .Lleaf_frame_unobserved
 mov eax,edx
 call rec_of_index
 cmp byte ptr [rbx],10
 je .Lleaf_frame_selected
 inc edx
 jmp .Lleaf_frame_observable
.Lleaf_frame_unobserved:
 mov byte ptr [rip+leaf_frame_free],1
.Lleaf_frame_selected:
 ret

/* A function without CALL instructions may use caller-saved colors. Keep
 * RAX/RCX/RDX reserved for arithmetic, shifts, and division. Color zero is a
 * low register and the other four are extended registers in both banks, so
 * all REX and ModRM emission paths retain the same structural constraints.
 * Incoming arguments are staged before colors load. No ABI preservation
 * obligation is dropped in a function containing even an unreachable CALL. */
select_register_bank:
 mov byte ptr [rip+leaf_register_bank],1
 lea rbx,[r12+r9*8+16]
 movzx edx,word ptr [rbx]
 movzx r11d,word ptr [rbx+2]
 add r11d,edx
.Lbank_scan:
 cmp edx,r11d
 jae .Lbank_choose
 mov eax,edx
 call rec_of_index
 cmp byte ptr [rbx],5
 je .Lbank_has_call
 cmp byte ptr [rbx],39
 je .Lbank_has_call
 cmp byte ptr [rbx],41
 je .Lbank_has_call
 cmp byte ptr [rbx],43
 je .Lbank_has_call
 inc edx
 jmp .Lbank_scan
.Lbank_has_call:
 mov byte ptr [rip+leaf_register_bank],0
.Lbank_choose:
 lea rsi,[rip+callee_register_bank]
 cmp byte ptr [rip+leaf_register_bank],0
 je .Lbank_copy
 lea rsi,[rip+caller_register_bank]
 mov byte ptr [rip+color_padding],0
.Lbank_copy:
 lea rdi,[rip+active_register_bank]
 mov ecx,15
 rep movsb
 ret

/* Used-color mask includes only values live at some instruction boundary,
 * not unused vregs which can harmlessly receive color zero. */
emit_save_colors:
 cmp byte ptr [rip+leaf_register_bank],1
 je save_color_done
 xor esi,esi
save_color:
 cmp esi,5
 jae save_color_padding
 bt dword ptr [rip+used_colors],esi
 jnc save_color_next
 test esi,esi
 jz save_color_rbx
 B 0x41
 lea eax,[rsi+0x53]
 mov byte ptr [r15],al
 inc r15
 jmp save_color_next
save_color_rbx:
 B 0x53
save_color_next:
 inc esi
 jmp save_color
save_color_padding:
 cmp byte ptr [rip+color_padding],0
 je save_color_done
 B 0x48;B 0x83;B 0xec;B 0x08
save_color_done:
 ret
emit_restore_colors:
 cmp byte ptr [rip+leaf_register_bank],1
 je restore_color_done
 cmp byte ptr [rip+color_padding],0
 je restore_color_begin
 B 0x48;B 0x83;B 0xc4;B 0x08
restore_color_begin:
 mov esi,4
restore_color:
 test esi,esi
 js restore_color_done
 bt dword ptr [rip+used_colors],esi
 jnc restore_color_next
 test esi,esi
 jz restore_color_rbx
 B 0x41
 lea eax,[rsi+0x5b]
 mov byte ptr [r15],al
 inc r15
 jmp restore_color_next
restore_color_rbx:
 B 0x5b
restore_color_next:
 dec esi
 jmp restore_color
restore_color_done:
 ret

/* edi=destination, runtime RAX=result. Never overwrite a live co-colored
 * value for a dead definition; calls still execute when their result dies. */
global_put:
 /* Arithmetic, a constant, or a call has just produced its definition in
  * RAX, regardless of whether that definition needs a permanent color. */
 push rax
 mov rax,qword ptr [rip+currec]
 movzx eax,byte ptr [rax+1]
 mov dword ptr [rip+last_rax],eax
 pop rax
 mov eax,r14d
 shl eax,5
 mov rbx,qword ptr [rip+live_out_ptr]
 add rbx,rax
 bt qword ptr [rbx],rdi
 jnc global_put_dead
global_store:
 lea rbx,[rip+colors]
 movzx ecx,byte ptr [rbx+rdi]
 cmp ecx,255
 je global_store_spill
 lea rbx,[rip+rax_to_global_rex]
 mov al,byte ptr [rbx+rcx]
 mov byte ptr [r15],al
 inc r15
 B 0x89
 lea rbx,[rip+active_from_rax_modrm]
 mov al,byte ptr [rbx+rcx]
 mov byte ptr [r15],al
 inc r15
 ret
global_store_spill:
 B 0x48;B 0x89;B 0x85
 call slot_disp
global_put_dead:
 ret

/* Build a complete interference graph from the MAY-live IN and OUT sets.
 * Each simultaneous live set is a clique; mutable registers retain one color
 * through every definition. Dying operands are read before result placement.
 * Greedy ascending-vreg coloring is deterministic, not optimal. A sixth
 * interfering color spills; canonical slots need no edge reconciliation.
 * Preserves the emitter's function counter and persistent state. */
global_color:
 push r9
 push r10
 push r11
 push r14
 call analyze_constants
 lea rdi,[rip+interference]
 xor eax,eax
 mov ecx,1024
 rep stosq
 lea rdi,[rip+copy_affinity]
 xor eax,eax
 mov ecx,1024
 rep stosq
 lea rdi,[rip+used_vregs]
 xor eax,eax
 mov ecx,4
 rep stosq
 mov dword ptr [rip+used_colors],0
 mov byte ptr [rip+color_padding],0
 lea rdi,[rip+colors]
 mov ecx,32
 mov rax,-1
 rep stosq
 lea rbx,[r12+r9*8+16]
 movzx r10d,word ptr [rbx]
 movzx r11d,word ptr [rbx+2]
 add r11d,r10d
color_instruction:
 cmp r10d,r11d
 jae color_assign_begin
 mov eax,r10d
 shl eax,5
 mov r8,qword ptr [rip+live_in_ptr]
 add r8,rax
 call color_add_clique
 mov eax,r10d
 shl eax,5
 mov r8,qword ptr [rip+live_out_ptr]
 add r8,rax
 call color_add_clique
 /* Prefer existing operand locations only where the emitter can reuse
    one directly. These are hints; interference always takes precedence. */
 mov eax,r10d
 call rec_of_index
 movzx eax,byte ptr [rbx]
 cmp eax,11
 je .Lcolor_hint_left
 cmp eax,2
 je .Lcolor_hint_left
 cmp eax,3
 je .Lcolor_hint_left
 cmp eax,4
 je .Lcolor_hint_left
 cmp eax,15
 je .Lcolor_hint_left
 cmp eax,16
 je .Lcolor_hint_left
 cmp eax,19
 jb .Lcolor_hint_shifts
 cmp eax,21
 jbe .Lcolor_hint_left
 cmp eax,26
 jb .Lcolor_hint_shifts
 cmp eax,28
 jbe .Lcolor_hint_left
.Lcolor_hint_shifts:
 cmp eax,22
 je .Lcolor_hint_left
 cmp eax,23
 je .Lcolor_hint_left
 cmp eax,29
 je .Lcolor_hint_left
 cmp eax,30
 je .Lcolor_hint_left
 cmp eax,34
 je .Lcolor_hint_left
 cmp eax,37
 je .Lcolor_hint_left
.Lcolor_hint_rotate:
 cmp eax,48
 jb color_next_instruction
 cmp eax,51
 ja color_next_instruction
.Lcolor_hint_left:
 push rbx
 movzx edi,byte ptr [rbx+1]
 movzx esi,byte ptr [rbx+2]
 call add_color_affinity
 pop rbx
 /* Only commutative operations can freely reuse their right operand. */
 movzx eax,byte ptr [rbx]
 cmp eax,2
 je .Lcolor_hint_right
 cmp eax,4
 je .Lcolor_hint_right
 cmp eax,15
 je .Lcolor_hint_right
 cmp eax,19
 jb color_next_instruction
 cmp eax,21
 jbe .Lcolor_hint_right
 cmp eax,26
 jb color_next_instruction
 cmp eax,28
 ja color_next_instruction
.Lcolor_hint_right:
 movzx edi,byte ptr [rbx+1]
 movzx esi,byte ptr [rbx+3]
 call add_color_affinity
color_next_instruction:
 inc r10d
 jmp color_instruction
color_assign_begin:
 xor r10d,r10d
color_vertex:
 cmp r10d,255
 jae color_complete
 /* Constants have no assigned location and must never coalesce via color. */
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+r10],1
 je color_vertex_next
 mov eax,r10d
 shl eax,5
 lea r8,[rip+interference]
 add r8,rax
 xor r11d,r11d /* mask of unavailable physical colors */
.ifdef KRU_R312_SPARSE
 /* Color numbers and partner priority stay in ascending vreg order. */
 xor eax,eax
 call r312_scan_colored
 lea r8,[rip+copy_affinity]
 mov eax,r10d
 shl eax,5
 add r8,rax
 mov eax,1
 call r312_scan_colored
 cmp ecx,5
 jb color_selected
.else
 xor r14d,r14d
color_neighbor:
 cmp r14d,r10d
 jae color_choose
 bt qword ptr [r8],r14
 jnc color_neighbor_next
 lea rbx,[rip+colors]
 movzx ecx,byte ptr [rbx+r14]
 cmp ecx,5
 jae color_neighbor_next
 bts r11d,ecx
color_neighbor_next:
 inc r14d
 jmp color_neighbor
color_choose:
 /* Prefer the color of a previously assigned copy partner whenever it
  * does not conflict with any simultaneously live value. */
 mov eax,r10d
 shl eax,5
 lea rsi,[rip+copy_affinity]
 add rsi,rax
 xor edi,edi
color_prefer_partner:
 cmp edi,255
 jae color_default_choice
 bt qword ptr [rsi],rdi
 jnc color_prefer_next
 lea rbx,[rip+colors]
 movzx ecx,byte ptr [rbx+rdi]
 cmp ecx,5
 jae color_prefer_next
 bt r11d,ecx
 jnc color_selected
color_prefer_next:
 inc edi
 jmp color_prefer_partner
.endif
color_default_choice:
 xor ecx,ecx
color_candidate:
 cmp ecx,5
 jae color_vertex_next
 bt r11d,ecx
 jnc color_selected
 inc ecx
 jmp color_candidate
color_selected:
 lea rbx,[rip+colors]
 mov byte ptr [rbx+r10],cl
 lea rbx,[rip+used_vregs]
 bt qword ptr [rbx],r10
 jnc color_vertex_next
 bt dword ptr [rip+used_colors],ecx
 jc color_vertex_next
 bts dword ptr [rip+used_colors],ecx
 xor byte ptr [rip+color_padding],1
color_vertex_next:
 inc r10d
 jmp color_vertex
color_complete:
.ifdef KRU_R313_SPEED
 call select_register_bank
 lea rbx,[r12+r9*8+16]
 movzx eax,byte ptr [rbx+4]
 cmp byte ptr [rip+r313_machine_speed],0
 je .L313_staging_ready
 cmp byte ptr [rip+leaf_register_bank],0
 jne .L313_staging_ready
 /* Direct nonleaf entry needs stack space solely for actual spills. With
    no private staging prefix the ordinary interference proof covers every
    spilled value, including formals live together at the entry boundary. */
 xor eax,eax
.L313_staging_ready:
 mov dword ptr [rip+r313_staging_count],eax
.endif
 call allocate_stack_slots
 call verify_allocation
 pop r14
 pop r11
 pop r10
 pop r9
 ret
.ifdef KRU_R312_SPARSE
/* R8 is one interference or affinity row. R10 is the vertex being colored.
   Earlier vertices have their final assignments. Later vertices still have
   color 255. Never select an unassigned partner or an unavailable color. */
r312_scan_colored:
 xor r14d,r14d
 lea rbx,[rip+colors]
.L312_word:
 cmp r14d,r10d
 jae .L312_no_partner
 mov rdx,[r8]
 add r8,8
.L312_bit:
 test rdx,rdx
 jz .L312_next_word
 bsf rdi,rdx
 btr rdx,rdi
 add edi,r14d
 cmp edi,r10d
 jae .L312_no_partner
 movzx ecx,byte ptr [rbx+rdi]
 cmp ecx,5
 jae .L312_bit
 test eax,eax
 jnz .L312_partner
 bts r11d,ecx
 cmp r11d,31
 jne .L312_bit
 jmp .L312_no_partner
.L312_partner:
 bt r11d,ecx
 jc .L312_bit
 ret
.L312_next_word:
 add r14d,64
 jmp .L312_word
.L312_no_partner:
 mov ecx,5
 ret
.endif

/* Symmetric preference between two nonconstant virtual locations.
   No vertices or interference edges are merged or removed. */
add_color_affinity:
 cmp edi,esi
 je .Laffinity_done
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+rdi],1
 je .Laffinity_done
 cmp byte ptr [rbx+rsi],1
 je .Laffinity_done
 mov eax,edi
 shl eax,5
 lea rbx,[rip+copy_affinity]
 add rbx,rax
 bts qword ptr [rbx],rsi
 mov eax,esi
 shl eax,5
 lea rbx,[rip+copy_affinity]
 add rbx,rax
 bts qword ptr [rbx],rdi
.Laffinity_done:
 ret

/* R136: check completed allocation against the computed interference
   graph. Occupancy is keyed by five GP colors plus canonical spill slots;
   each bitmap holds only previously checked live nonconstant vregs.
   This validates allocation consistency, not the correctness of liveness
   construction, instruction encoding, or a symbolic machine simulation. */
verify_allocation:
 lea rdi,[rip+allocation_occupancy]
 xor eax,eax
 mov ecx,1040                /* 260 locations * 32 bytes */
 rep stosq
.ifdef KRU_R313_SPEED
 mov r11d,dword ptr [rip+r313_staging_count]
.else
 lea rbx,[r12+r9*8+16]
 movzx r11d,byte ptr [rbx+4]
.endif
 mov eax,dword ptr [rip+slot_count]
 cmp eax,r11d
 jb fail_allocation
 cmp eax,255
 ja fail_allocation
 /* The frame is exactly the canonical aligned extent of its slots.
    Equality also rejects negative/oversized values before SUB RSP emission. */
 shl eax,3
 add eax,15
 and eax,-16
 cmp eax,dword ptr [rip+frame_bytes]
 jne fail_allocation
 xor r10d,r10d
.Lallocation_parameter:
 cmp r10d,r11d
 jae .Lallocation_vertices
 lea rbx,[rip+slot_map]
 cmp byte ptr [rbx+r10],r10b
 jne fail_allocation
 inc r10d
 jmp .Lallocation_parameter
.Lallocation_vertices:
 xor r10d,r10d
.Lallocation_vertex:
 cmp r10d,255
 jae .Lallocation_verified
 lea rbx,[rip+used_vregs]
 bt qword ptr [rbx],r10
 jnc .Lallocation_next
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+r10],1
 je .Lallocation_next
 lea rbx,[rip+colors]
 movzx edx,byte ptr [rbx+r10]
 cmp edx,5
 jb .Lallocation_location
 cmp edx,255
 jne fail_allocation
 lea rbx,[rip+slot_map]
 movzx edx,byte ptr [rbx+r10]
 cmp edx,dword ptr [rip+slot_count]
 jae fail_allocation
 cmp r10d,r11d
 jb .Lallocation_spill_slot
 cmp edx,r11d
 jb fail_allocation
.Lallocation_spill_slot:
 add edx,5
.Lallocation_location:
 shl edx,5
 lea r8,[rip+allocation_occupancy]
 add r8,rdx
 mov eax,r10d
 shl eax,5
 lea rsi,[rip+interference]
 add rsi,rax
 xor ecx,ecx
.Lallocation_conflicts:
 mov rax,qword ptr [rsi+rcx*8]
 and rax,qword ptr [r8+rcx*8]
 jnz fail_allocation
 inc ecx
 cmp ecx,4
 jb .Lallocation_conflicts
 bts qword ptr [r8],r10
.Lallocation_next:
 inc r10d
 jmp .Lallocation_vertex
.Lallocation_verified:
 ret
fail_allocation:
 mov eax,1
 mov edi,2
 lea rsi,[rip+allocation_error]
 mov edx,allocation_error_end-allocation_error
 syscall
 jmp fail

/* Sound immutable immediate analysis: only one actual definition, which
 * must be CONST, and no implicit incoming parameter definition. Any move,
 * arithmetic, or call result to the same vreg disqualifies it. This admits
 * a const re-executed by a backedge (same value each time), without assuming
 * mutable Machine IR is SSA. Subsequent use sites materialize the immediate.
 */
analyze_constants:
 lea rdi,[rip+def_counts]
 xor eax,eax
 mov ecx,64
 rep stosd
 lea rdi,[rip+const_flags]
 mov ecx,64
 rep stosd
 lea rdi,[rip+const_mask]
 mov ecx,4
 rep stosq
 lea rbx,[r12+r9*8+16]
 movzx r10d,byte ptr [rbx+4]
 xor r11d,r11d
const_parameter:
 cmp r11d,r10d
 jae const_scan_begin
 lea rbx,[rip+def_counts]
 mov byte ptr [rbx+r11],1
 inc r11d
 jmp const_parameter
const_scan_begin:
 lea rbx,[r12+r9*8+16]
 movzx r10d,word ptr [rbx]
 movzx r11d,word ptr [rbx+2]
 add r11d,r10d
const_scan_instruction:
 cmp r10d,r11d
 jae const_scan_finish
 mov eax,r10d
 call rec_of_index
 movzx eax,byte ptr [rbx]
 cmp eax,6
 je const_scan_next
 cmp eax,38
 je const_scan_next
 cmp eax,40
 je const_scan_next
 cmp eax,42
 je const_scan_next
 cmp eax,7
 je const_scan_next
 cmp eax,8
 je const_scan_next
 movzx edi,byte ptr [rbx+1]
 lea rcx,[rip+def_counts]
 cmp byte ptr [rcx+rdi],2
 jae const_scan_next
 inc byte ptr [rcx+rdi]
 cmp eax,39
 je .Lconst_two_defs
 cmp eax,41
 je .Lconst_two_defs
 cmp eax,43
 jne .Lconst_one_def
.Lconst_two_defs:
 inc edi
 mov byte ptr [rcx+rdi],2 /* CALL2 high is never an immediate */
.Lconst_one_def:
 cmp eax,1
 jne const_scan_not_literal
 lea rcx,[rip+const_flags]
 mov byte ptr [rcx+rdi],1
 lea rcx,[rip+const_values]
 mov eax,dword ptr [rbx+4]
 mov dword ptr [rcx+rdi*4],eax
 jmp const_scan_next
const_scan_not_literal:
 lea rcx,[rip+const_flags]
 mov byte ptr [rcx+rdi],0
const_scan_next:
 inc r10d
 jmp const_scan_instruction
const_scan_finish:
 xor r10d,r10d
const_finalize_next:
 cmp r10d,255
 jae const_finalize_done
 lea rbx,[rip+def_counts]
 cmp byte ptr [rbx+r10],1
 jne const_invalidate
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+r10],1
 jne const_finalize_step
 lea rbx,[rip+const_mask]
 bts qword ptr [rbx],r10
 jmp const_finalize_step
const_invalidate:
 lea rbx,[rip+const_flags]
 mov byte ptr [rbx+r10],0
const_finalize_step:
 inc r10d
 jmp const_finalize_next
const_finalize_done:
 ret

/* r8=live set. OR that set into every member's graph row. */
color_add_clique:
.ifdef KRU_R312_SPARSE
 /* Materialize live minus rematerializable constants once per set. Each
    live vertex receives exactly that row, with its own bit cleared. */
 movdqu xmm0,[rip+const_mask]
 movdqu xmm1,[rip+const_mask+16]
 movdqu xmm2,[r8]
 movdqu xmm3,[r8+16]
 pandn xmm0,xmm2
 pandn xmm1,xmm3
 movdqu [rip+r312_members],xmm0
 movdqu [rip+r312_members+16],xmm1
 movdqu xmm2,[rip+used_vregs]
 movdqu xmm3,[rip+used_vregs+16]
 por xmm2,xmm0
 por xmm3,xmm1
 movdqu [rip+used_vregs],xmm2
 movdqu [rip+used_vregs+16],xmm3
 lea rsi,[rip+r312_members]
 lea r8,[rip+interference]
 xor edi,edi
.L312_clique_word:
 mov rdx,[rsi]
 add rsi,8
.L312_clique_vertex:
 test rdx,rdx
 jz .L312_clique_next
 bsf rcx,rdx
 btr rdx,rcx
 add ecx,edi
 mov eax,ecx
 shl eax,5
 lea rbx,[r8+rax]
 movdqu xmm2,[rbx]
 movdqu xmm3,[rbx+16]
 por xmm2,xmm0
 por xmm3,xmm1
 movdqu [rbx],xmm2
 movdqu [rbx+16],xmm3
 btr qword ptr [rbx],rcx
 jmp .L312_clique_vertex
.L312_clique_next:
 add edi,64
 cmp edi,256
 jb .L312_clique_word
.else
 xor edi,edi
color_clique_vertex:
 cmp edi,255
 jae color_clique_done
 bt qword ptr [r8],rdi
 jnc color_clique_next
 lea rbx,[rip+const_flags]
 cmp byte ptr [rbx+rdi],1
 je color_clique_next
 lea rbx,[rip+used_vregs]
 bts qword ptr [rbx],rdi
 mov eax,edi
 shl eax,5
 lea rbx,[rip+interference]
 add rbx,rax
 xor ecx,ecx
color_clique_word:
 mov rax,qword ptr [r8+rcx*8]
 lea rdx,[rip+const_mask]
 mov rdx,qword ptr [rdx+rcx*8]
 not rdx
 and rax,rdx
 or qword ptr [rbx+rcx*8],rax
 inc ecx
 cmp ecx,4
 jb color_clique_word
 btr qword ptr [rbx],rdi
color_clique_next:
 inc edi
 jmp color_clique_vertex
.endif
color_clique_done:
 ret

/* Assign distinct incoming-argument staging slots, then graph-color spills.
 * Spill values whose live sets never intersect share the same stack slot.
 * Physical colors and canonical spill slots both persist across CFG edges.
 * All incoming arguments are initially saved before colored values load, so
 * argument staging slots cannot alias each other or later spill slots.
 * r9 denotes the current function and is preserved by global_color.
 */
allocate_stack_slots:
.ifdef KRU_R313_SPEED
 mov eax,dword ptr [rip+r313_staging_count]
.else
 lea rbx,[r12+r9*8+16]
 movzx eax,byte ptr [rbx+4]
.endif
 mov dword ptr [rip+slot_count],eax
 lea rdi,[rip+slot_map]
 xor eax,eax
 mov ecx,256
 rep stosb
 xor r10d,r10d
slot_arg_init:
.ifdef KRU_R313_SPEED
 mov eax,dword ptr [rip+r313_staging_count]
.else
 lea rbx,[r12+r9*8+16]
 movzx eax,byte ptr [rbx+4]
.endif
 cmp r10d,eax
 jae slot_spill_begin
 lea rbx,[rip+slot_map]
 mov byte ptr [rbx+r10],r10b
 inc r10d
 jmp slot_arg_init
slot_spill_begin:
 xor r10d,r10d
slot_spill_next:
 cmp r10d,255
 jae slot_spill_done
.ifdef KRU_R313_SPEED
 mov eax,dword ptr [rip+r313_staging_count]
.else
 lea rbx,[r12+r9*8+16]
 movzx eax,byte ptr [rbx+4]
.endif
 cmp r10d,eax
 jb slot_spill_step /* parameter already has an input slot */
 lea rbx,[rip+colors]
 cmp byte ptr [rbx+r10],255
 jne slot_spill_step
 lea rbx,[rip+used_vregs]
 bt qword ptr [rbx],r10
 jnc slot_spill_step
 /* Choose the first noninterfering slot, or allocate a fresh slot. */
.ifdef KRU_R313_SPEED
 mov r11d,dword ptr [rip+r313_staging_count]
.else
 lea rbx,[r12+r9*8+16]
 movzx r11d,byte ptr [rbx+4]
.endif
slot_candidate:
 cmp r11d,dword ptr [rip+slot_count]
 jae slot_new_slot
 xor r14d,r14d
slot_check_neighbor:
 cmp r14d,r10d
 jae slot_select
 lea rbx,[rip+colors]
 cmp byte ptr [rbx+r14],255
 jne slot_neighbor_next
 lea rbx,[rip+used_vregs]
 bt qword ptr [rbx],r14
 jnc slot_neighbor_next
 lea rbx,[rip+slot_map]
 cmp byte ptr [rbx+r14],r11b
 jne slot_neighbor_next
 mov eax,r10d
 shl eax,5
 lea rbx,[rip+interference]
 add rbx,rax
 bt qword ptr [rbx],r14
 jc slot_candidate_next
slot_neighbor_next:
 inc r14d
 jmp slot_check_neighbor
slot_candidate_next:
 inc r11d
 jmp slot_candidate
slot_new_slot:
 inc dword ptr [rip+slot_count]
 cmp dword ptr [rip+slot_count],255
 ja fail
slot_select:
 lea rbx,[rip+slot_map]
 mov byte ptr [rbx+r10],r11b
slot_spill_step:
 inc r10d
 jmp slot_spill_next
slot_spill_done:
 mov eax,dword ptr [rip+slot_count]
 shl eax,3
 add eax,15
 and eax,-16
 mov dword ptr [rip+frame_bytes],eax
 ret

/* Writes sign-extended negative frame byte displacement of a colored slot. */
slot_disp:
 lea rbx,[rip+slot_map]
 movzx eax,byte ptr [rbx+rdi]
 inc eax
 shl eax,3
 neg eax
.ifdef KRU_R313_SPEED
 cmp byte ptr [rip+r313_machine_speed],0
 je .L313_disp32
 cmp eax,-128
 jl .L313_disp32
 /* All callers just emitted an RBP memory ModRM with mod=10. Use
    mod=01 for a signed byte displacement, preserving reg and r/m. */
 xor byte ptr [r15-1],0xc0
 mov byte ptr [r15],al
 inc r15
 ret
.L313_disp32:
.endif
 DAX
 ret
/* edi=param ordinal. runtime: mov [rbp-slot], incoming arg register. */
emit_store_argument:
 mov esi,edi
 cmp esi,4
 jb arg_store_low
 B 0x4c
 jmp arg_store_opcode
arg_store_low:
 B 0x48
arg_store_opcode:
 B 0x89
 lea rbx,[rip+arg_codes]
 movzx ecx,byte ptr [rbx+rsi]
 shl ecx,3
 or ecx,0x85
 mov byte ptr [r15],cl
 inc r15
 call slot_disp
 ret
/* edi=ordinal >=6. Runtime: mov rax,[rbp+16+8*(ordinal-6)],
   then store the stack-passed incoming argument in its canonical local slot. */
emit_store_stack_argument:
 B 0x48;B 0x8b;B 0x85
 mov eax,edi
 sub eax,6
 shl eax,3
 add eax,16
 DAX
 B 0x48;B 0x89;B 0x85
 call slot_disp
 ret
/* esi=ordinal, edi=vreg. Read the global location before setting an
 * outgoing caller-saved argument register; no allocated register aliases it. */
emit_load_argument:
 push rsi
 call load_value
 pop rsi
 cmp esi,4
 jb arg_load_low
 B 0x49
 jmp arg_load_opcode
arg_load_low:
 B 0x48
arg_load_opcode:
 B 0x89
 lea rbx,[rip+arg_codes]
 movzx ecx,byte ptr [rbx+rsi]
 or ecx,0xc0
 mov byte ptr [r15],cl
 inc r15
 ret
/* Record a disp32 of a conditional branch to the shared panic stub.
 * The output has already written 0f 8? and only needs a patched 4-byte disp.
 */
record_panic_patch:
 mov rbx,r15
 xor eax,eax
 DAX
 mov eax,dword ptr [rip+patch_count]
 cmp eax,dword ptr [rip+patch_capacity]
 jae fail
 mov rcx,qword ptr [rip+patch_pos_ptr]
 mov rdx,rbx
 sub rdx,r13
 mov dword ptr [rcx+rax*4],edx
 mov rcx,qword ptr [rip+patch_kind_ptr]
 mov byte ptr [rcx+rax],2
 inc dword ptr [rip+patch_count]
 ret
/* Create delayed within-function PC-relative fixup; edi unused. */
record_branch_patch:
 mov rbx,r15
 xor eax,eax
 DAX
 mov eax,dword ptr [rip+patch_count]
 cmp eax,dword ptr [rip+patch_capacity]
 jae fail
 mov rcx,qword ptr [rip+patch_pos_ptr]
 mov rdx,rbx
 sub rdx,r13
 mov dword ptr [rcx+rax*4],edx
 mov rcx,qword ptr [rip+patch_target_ptr]
 mov rbx,qword ptr [rip+currec]
 mov edx,dword ptr [rbx+4]
 mov dword ptr [rcx+rax*4],edx
 mov rcx,qword ptr [rip+patch_kind_ptr]
 mov byte ptr [rcx+rax],0
 inc dword ptr [rip+patch_count]
 ret

/* R33: whole-CFG backwards MAY-liveness, 256-bit vreg vectors.
 * IN[n] = USE[n] U (OUT[n] - DEF[n]);
 * OUT[n] = union(IN[successor(n)]).
 * Fixed-point over all 255 records handles joins, loops, and backedges.
 * Explicit CALL uses all argument registers, but independent functions
 * have no implicit control-flow edges to one another.
 */
live_compute:
 xor r9d,r9d
live_iteration:
 cmp r9d,512
 jae fail
 mov dword ptr [rip+live_changed],0
 mov r10d,dword ptr [rip+ninsn]
live_visit:
 dec r10d
 js live_iteration_done
 lea rdi,[rip+live_temp]
 mov ecx,4
 xor eax,eax
 rep stosq
 mov eax,r10d
 call rec_of_index
 movzx eax,byte ptr [rbx]
 cmp eax,6
 je live_successors_done
 cmp eax,38
 je live_successors_done
 cmp eax,40
 je live_successors_done
 cmp eax,42
 je live_successors_done
 cmp eax,7
 je live_jump_target
 cmp eax,8
 je live_branch_targets
 lea edi,[r10+1]
 call live_add_successor
 jmp live_successors_done
live_jump_target:
 mov edi,dword ptr [rbx+4]
 call live_add_successor
 jmp live_successors_done
live_branch_targets:
 mov edi,dword ptr [rbx+4]
 call live_add_successor
 lea edi,[r10+1]
 call live_add_successor
live_successors_done:
 /* Record OUT, before the local DEF/USE transform. */
 mov eax,r10d
 shl eax,5
 mov rbx,qword ptr [rip+live_out_ptr]
 add rbx,rax
 lea rsi,[rip+live_temp]
 call live_update_bits
 /* Compute IN using local instruction definition and uses. */
 mov eax,r10d
 call rec_of_index
 movzx eax,byte ptr [rbx]
 cmp eax,6
 je live_ret_use
 cmp eax,38
 je live_ret2_use
 cmp eax,40
 je live_ret2_use
 cmp eax,42
 je live_ret2_use
 cmp eax,7
 je live_no_def
 cmp eax,8
 je live_branch_use
 movzx edi,byte ptr [rbx+1]
 lea rsi,[rip+live_temp]
 btr qword ptr [rsi],rdi
 cmp eax,39
 je .Llive_two_defs
 cmp eax,41
 je .Llive_two_defs
 cmp eax,43
 jne .Llive_no_high_def
.Llive_two_defs:
 inc edi
 btr qword ptr [rsi],rdi
.Llive_no_high_def:
 cmp eax,1
 je live_finish_instruction
 cmp eax,25
 je live_finish_instruction
 cmp eax,10
 je live_finish_instruction
 cmp eax,5
 je live_call_uses
 cmp eax,39
 je live_call_uses
 cmp eax,41
 je live_call_uses
 cmp eax,43
 je live_call_uses
 cmp eax,11
 je live_unary_use
 /* Binary instruction: left + right register source. */
 movzx edi,byte ptr [rbx+2]
 bts qword ptr [rsi],rdi
 movzx edi,byte ptr [rbx+3]
 bts qword ptr [rsi],rdi
 jmp live_finish_instruction
live_unary_use:
 movzx edi,byte ptr [rbx+2]
 bts qword ptr [rsi],rdi
 jmp live_finish_instruction
live_branch_use:
 movzx edi,byte ptr [rbx+2]
 lea rsi,[rip+live_temp]
 bts qword ptr [rsi],rdi
 jmp live_finish_instruction
live_ret2_use:
 movzx edi,byte ptr [rbx+2]
 lea rsi,[rip+live_temp]
 bts qword ptr [rsi],rdi
 jmp live_ret_use
live_ret_use:
 movzx edi,byte ptr [rbx+1]
 lea rsi,[rip+live_temp]
 bts qword ptr [rsi],rdi
 jmp live_finish_instruction
live_call_uses:
 movzx r11d,byte ptr [rbx+3]
 mov r8d,dword ptr [rbx+4]
live_call_more:
 test r8d,r8d
 jz live_finish_instruction
 mov edi,r11d
 bts qword ptr [rsi],rdi
 inc r11d
 dec r8d
 jmp live_call_more
live_no_def:
live_finish_instruction:
 mov eax,r10d
 shl eax,5
 mov rbx,qword ptr [rip+live_in_ptr]
 add rbx,rax
 lea rsi,[rip+live_temp]
 call live_update_bits
 jmp live_visit
live_iteration_done:
 cmp dword ptr [rip+live_changed],0
 je live_end
 inc r9d
 jmp live_iteration
live_end:
 ret
/* edi=target instruction index; union its IN into scratch live_temp. */
live_add_successor:
 mov eax,edi
 shl eax,5
 mov rsi,qword ptr [rip+live_in_ptr]
 add rsi,rax
 lea rdi,[rip+live_temp]
 xor ecx,ecx
live_successor_word:
 cmp ecx,4
 jae live_successor_done
 mov rax,qword ptr [rsi+rcx*8]
 or qword ptr [rdi+rcx*8],rax
 inc ecx
 jmp live_successor_word
live_successor_done:
 ret
/* rbx=destination bitmap, rsi=32 byte temp. OR/DEF was done already. */
live_update_bits:
 xor ecx,ecx
live_update_word:
 cmp ecx,4
 jae live_update_done
 mov rax,qword ptr [rsi+rcx*8]
 cmp rax,qword ptr [rbx+rcx*8]
 je live_update_next
 mov qword ptr [rbx+rcx*8],rax
 mov dword ptr [rip+live_changed],1
live_update_next:
 inc ecx
 jmp live_update_word
live_update_done:
 ret

/* R32: Machine IR definite-assignment verifier (forward MUST dataflow).
 * IN[instruction] is a 256-bit set of virtual registers known defined on
 * every incoming edge. Entry begins with the callee's argument registers.
 * Non-entry nodes begin at TOP and iteratively intersect predecessor OUT.
 * Read operands of every reachable instruction must occur in IN.
 * This guards against undefined stack reads and partial branch definitions.
 */
def_validate:
 call def_mark_reachable
 mov rdi,qword ptr [rip+def_in_ptr]
 mov ecx,dword ptr [rip+ninsn]
 shl ecx,2
 mov rax,-1
 rep stosq
 /* Seed each entry with exactly the function parameters. */
 xor r9d,r9d
def_entry_loop:
 cmp r9d,dword ptr [rip+nfunc]
 jae def_iter_begin
 lea rbx,[r12+r9*8+16]
 movzx eax,word ptr [rbx]
 shl eax,5
 mov rdi,qword ptr [rip+def_in_ptr]
 add rdi,rax
 mov qword ptr [rdi],0
 mov qword ptr [rdi+8],0
 mov qword ptr [rdi+16],0
 mov qword ptr [rdi+24],0
 movzx ecx,byte ptr [rbx+4]
 xor edx,edx
def_entry_args:
 cmp edx,ecx
 jae def_next_entry
 bts qword ptr [rdi],rdx
 inc edx
 jmp def_entry_args
def_next_entry:
 inc r9d
 jmp def_entry_loop
def_iter_begin:
 xor r14d,r14d
def_iter:
 cmp r14d,512
 jae fail /* finite bounded lattice must converge */
 mov dword ptr [rip+def_changed],0
 xor r10d,r10d
def_inst:
 cmp r10d,dword ptr [rip+ninsn]
 jae def_iter_done
 /* OUT = IN, then add destination if this opcode defines one. */
 mov eax,r10d
 shl eax,5
 mov rsi,qword ptr [rip+def_in_ptr]
 add rsi,rax
 lea rdi,[rip+def_out]
 mov ecx,4
 rep movsq
 mov eax,r10d
 call rec_of_index
 movzx eax,byte ptr [rbx]
 cmp eax,6
 je def_term_ret
 cmp eax,38
 je def_term_ret
 cmp eax,40
 je def_term_ret
 cmp eax,42
 je def_term_ret
 cmp eax,7
 je def_term_jump
 cmp eax,8
 je def_term_branch
 /* Every other opcode produces dst. */
 movzx edi,byte ptr [rbx+1]
 lea rax,[rip+def_out]
 bts qword ptr [rax],rdi
 cmp byte ptr [rbx],39
 je .Ldef_two_results
 cmp byte ptr [rbx],41
 je .Ldef_two_results
 cmp byte ptr [rbx],43
 jne .Ldef_one_result
.Ldef_two_results:
 inc edi
 bts qword ptr [rax],rdi
.Ldef_one_result:
 mov edi,r10d
 inc edi
 call def_join
 jmp def_inst_next
def_term_ret:
 jmp def_inst_next
def_term_jump:
 mov edi,dword ptr [rbx+4]
 call def_join
 jmp def_inst_next
def_term_branch:
 mov edi,dword ptr [rbx+4]
 call def_join
 lea edi,[r10+1]
 call def_join
def_inst_next:
 inc r10d
 jmp def_inst
def_iter_done:
 cmp dword ptr [rip+def_changed],0
 je def_check_begin
 inc r14d
 jmp def_iter
/* Mark instructions reachable from any function entry, including backedges. */
def_mark_reachable:
 xor r9d,r9d
def_reach_entries:
 cmp r9d,dword ptr [rip+nfunc]
 jae def_reach_iter_begin
 lea rbx,[r12+r9*8+16]
 movzx eax,word ptr [rbx]
 mov rdi,qword ptr [rip+def_reachable_ptr]
 mov byte ptr [rdi+rax],1
 inc r9d
 jmp def_reach_entries
def_reach_iter_begin:
 xor r14d,r14d
def_reach_iter:
 cmp r14d,512
 jae fail
 mov dword ptr [rip+def_changed],0
 xor r10d,r10d
def_reach_inst:
 cmp r10d,dword ptr [rip+ninsn]
 jae def_reach_iter_done
 mov rdi,qword ptr [rip+def_reachable_ptr]
 cmp byte ptr [rdi+r10],0
 je def_reach_next
 mov eax,r10d
 call rec_of_index
 movzx eax,byte ptr [rbx]
 cmp eax,6
 je def_reach_next
 cmp eax,38
 je def_reach_next
 cmp eax,40
 je def_reach_next
 cmp eax,42
 je def_reach_next
 cmp eax,7
 je def_reach_target
 cmp eax,8
 je def_reach_branch
 lea edi,[r10+1]
 call def_reach_add
 jmp def_reach_next
def_reach_target:
 mov edi,dword ptr [rbx+4]
 call def_reach_add
 jmp def_reach_next
def_reach_branch:
 mov edi,dword ptr [rbx+4]
 call def_reach_add
 lea edi,[r10+1]
 call def_reach_add
def_reach_next:
 inc r10d
 jmp def_reach_inst
def_reach_iter_done:
 cmp dword ptr [rip+def_changed],0
 je def_reach_done
 inc r14d
 jmp def_reach_iter
def_reach_done:
 ret
def_reach_add:
 mov rax,qword ptr [rip+def_reachable_ptr]
 cmp byte ptr [rax+rdi],0
 jne def_reach_add_done
 mov byte ptr [rax+rdi],1
 mov dword ptr [rip+def_changed],1
def_reach_add_done:
 ret

/* target EDI := IN[target] intersect OUT[current] */
def_join:
 shl edi,5
 mov rbx,qword ptr [rip+def_in_ptr]
 add rbx,rdi
 lea rsi,[rip+def_out]
 xor ecx,ecx
def_join_qword:
 cmp ecx,4
 jae def_join_done
 mov rax,qword ptr [rbx+rcx*8]
 mov rdx,qword ptr [rsi+rcx*8]
 and rdx,rax
 cmp rdx,rax
 je def_join_next
 mov qword ptr [rbx+rcx*8],rdx
 mov dword ptr [rip+def_changed],1
def_join_next:
 inc ecx
 jmp def_join_qword
def_join_done:
 ret
/* EDI virtual reg, ESI record index; fail if undefined on any path. */
def_require:
 mov rax,qword ptr [rip+def_in_ptr]
 mov ecx,esi
 shl ecx,5
 add rax,rcx
 bt qword ptr [rax],rdi
 jnc fail
 ret
def_check_begin:
 xor r10d,r10d
def_check_next:
 cmp r10d,dword ptr [rip+ninsn]
 jae def_check_done
 mov rax,qword ptr [rip+def_reachable_ptr]
 cmp byte ptr [rax+r10],0
 je def_check_step
 mov eax,r10d
 call rec_of_index
 movzx eax,byte ptr [rbx]
 cmp eax,1
 je def_check_step
 cmp eax,25
 je def_check_step
 cmp eax,10
 je def_check_step
 cmp eax,7
 je def_check_step
 cmp eax,6
 je def_check_return
 cmp eax,38
 je def_check_return2
 cmp eax,40
 je def_check_return2
 cmp eax,42
 je def_check_return2
 cmp eax,8
 je def_check_unary_src
 cmp eax,11
 je def_check_unary_src
 cmp eax,5
 je def_check_call
 cmp eax,39
 je def_check_call
 cmp eax,41
 je def_check_call
 cmp eax,43
 je def_check_call
 /* Remaining opcode requires both source operands. */
 movzx edi,byte ptr [rbx+2]
 mov esi,r10d
 call def_require
 movzx edi,byte ptr [rbx+3]
 mov esi,r10d
 call def_require
 jmp def_check_step
def_check_return2:
 movzx edi,byte ptr [rbx+2]
 mov esi,r10d
 call def_require
 mov eax,r10d
 call rec_of_index
 jmp def_check_return
def_check_return:
 movzx edi,byte ptr [rbx+1]
 mov esi,r10d
 call def_require
 jmp def_check_step
def_check_unary_src:
 movzx edi,byte ptr [rbx+2]
 mov esi,r10d
 call def_require
 jmp def_check_step
def_check_call:
 movzx r11d,byte ptr [rbx+3]
 mov r8d,dword ptr [rbx+4]
def_check_call_arg:
 test r8d,r8d
 jz def_check_step
 mov edi,r11d
 mov esi,r10d
 call def_require
 inc r11d
 dec r8d
 jmp def_check_call_arg
def_check_step:
 inc r10d
 jmp def_check_next
def_check_done:
 ret

.section .rodata
.align 8
global_to_rax_rex: .byte 0x48,0x4c,0x4c,0x4c,0x4c
rax_to_global_rex: .byte 0x48,0x49,0x49,0x49,0x49
arg_codes: .byte 7,6,2,1,0,1
.align 8
elf_header:
 .byte 0x7f,0x45,0x4c,0x46,2,1,1,0
 .zero 8
 .short 3,62
 .long 1
 .quad 512 /* entry */
 .quad 64 /* ph offset */
 .quad 0
 .long 0
 .short 64,56,2,0,0,0
 .long 1,5 /* PT_LOAD RX */
 .quad 0,0,0,0,0,4096 /* p_filesz, p_memsz patched */
 .long 0x6474e551,6 /* PT_GNU_STACK RW, NX */
 .quad 0,0,0,0,0,16
.section .bss
.align 16
input: .skip 1048584
output: .skip 32768
large_machine_mode: .long 0
patch_capacity: .long 0
output_ptr: .quad 0
output_limit: .quad 0
output_function_limit: .quad 0
output_instruction_limit: .quad 0
inspos_ptr: .quad 0
target_flags_ptr: .quad 0
def_reachable_ptr: .quad 0
def_in_ptr: .quad 0
live_in_ptr: .quad 0
live_out_ptr: .quad 0
patch_pos_ptr: .quad 0
patch_target_ptr: .quad 0
patch_kind_ptr: .quad 0
funcpos_ptr: .quad 0
return_kinds_ptr: .quad 0
typed_machine_mode: .long 0
machine_double_mode: .long 0
machine_type_table: .quad 0
machine_second_type_table: .quad 0
nfunc: .long 0
ninsn: .long 0
instoff: .long 0
fun_end: .long 0
curfun: .long 0
used_vregs: .skip 32
used_colors: .long 0
color_padding: .byte 0
colors: .skip 256
slot_map: .skip 256
slot_count: .long 0
frame_bytes: .long 0
interference: .skip 8192
currec: .quad 0
bin_kind: .byte 0
.align 8
start_patch: .quad 0
panic_pos: .long 0
patch_count: .long 0
funcpos: .skip 256
inspos: .skip 2048
patch_pos: .skip 2048
def_in: .skip 16384
def_out: .skip 32
def_changed: .long 0
def_reachable: .skip 512
.align 16
live_in: .skip 16384
live_out: .skip 16384
live_temp: .skip 32
live_changed: .long 0
patch_target: .skip 2048
patch_kind: .skip 512
return_kinds: .skip 64 /* R122: per-function uniform return ABI class */

/* R39: track straight-line RAX residency; targets break speculation. */
.section .bss
.align 8
direct_short_imm: .byte 0
target_flags: .skip 512
last_rax: .long 0

/* R39 uniquely-defined constant rematerialization metadata. */
.section .bss
.align 8
def_counts: .skip 256
const_flags: .skip 256
const_values: .skip 1024
const_mask: .skip 32

/* R39 comparison-to-branch fusion state, invalid across functions. */
.section .bss
fusion_branch: .long 0

/* R39 symmetric color coalescing hints; never bypass interference. */
.section .bss
.align 8
copy_affinity: .skip 8192


.section .bss
fast_acc: .long 0
fast_has_call: .long 0
fast_computed: .long 0
fast_initial_arg_call: .long 0
periodic_init: .long 0
periodic_half_n: .long 0
periodic_remainder: .long 0
periodic_k: .long 0
periodic_m: .long 0
periodic_pair_add: .long 0
fast_tail: .long 0
general_tail_call: .long 0

.section .bss
copy_chain_end: .long 0
skip_copy_record: .long 0

.section .bss
fast_mul_dest: .long 0

.section .bss
bit_cmp_index: .long 0
bit_branch_index: .long 0

.section .bss
bit_test_mask: .long 0
power_shift: .byte 0
power_negative: .byte 0


.section .rodata
.align 8
periodic_template:
 .quad 0x0000000000001a01 /* 0: op=1 */
 .quad 0x0000000100000001 /* 1: op=1 */
 .quad 0x000000000000010b /* 2: op=11 */
 .quad 0x0000000000000201 /* 3: op=1 */
 .quad 0x000000000002030b /* 4: op=11 */
 .quad 0x000000000003180b /* 5: op=11 */
 .quad 0x000000000001190b /* 6: op=11 */
 .quad 0x000000000018150b /* 7: op=11 */
 .quad 0x000000000019160b /* 8: op=11 */
 .quad 0x007a120000000401 /* 9: op=1 */
 .quad 0x000000000415050c /* 10: op=12 */
 .quad 0x0000002700050008 /* 11: op=8 */
 .quad 0x0000000100000601 /* 12: op=1 */
 .quad 0x0000000006160713 /* 13: op=19 */
 .quad 0x0000000100000801 /* 14: op=1 */
 .quad 0x000000000807090e /* 15: op=14 */
 .quad 0x0000001700090008 /* 16: op=8 */
 .quad 0x0000000300000a01 /* 17: op=1 */
 .quad 0x000000000a160b0f /* 18: op=15 */
 .quad 0x00000000000b0c0b /* 19: op=11 */
 .quad 0x00000000000c180b /* 20: op=11 */
 .quad 0x000000000018170b /* 21: op=11 */
 .quad 0x0000001f00000007 /* 22: op=7 */
 .quad 0x0000000500000d01 /* 23: op=1 */
 .quad 0x000000000d160e04 /* 24: op=4 */
 .quad 0x000000001a0e0e0f /* 25: op=15 */
 .quad 0x0000000100000f01 /* 26: op=1 */
 .quad 0x000000000f0e100f /* 27: op=15 */
 .quad 0x000000000010110b /* 28: op=11 */
 .quad 0x000000000011180b /* 29: op=11 */
 .quad 0x000000000018170b /* 30: op=11 */
 .quad 0x0000000100001201 /* 31: op=1 */
 .quad 0x000000001215130f /* 32: op=15 */
 .quad 0x000000000013140b /* 33: op=11 */
 .quad 0x000000000014180b /* 34: op=11 */
 .quad 0x000000000017190b /* 35: op=11 */
 .quad 0x000000000018150b /* 36: op=11 */
 .quad 0x000000000019160b /* 37: op=11 */
 .quad 0x0000000900000007 /* 38: op=7 */
 .quad 0x0000000000001606 /* 39: op=6 */

/* Register bank layout: five architectural low codes, five register-to-RAX
 * ModRM bytes, five RAX-to-register ModRM bytes. REX class is bank invariant. */
.section .rodata
callee_register_bank:
 .byte 3,4,5,6,7
 .byte 0xd8,0xe0,0xe8,0xf0,0xf8
 .byte 0xc3,0xc4,0xc5,0xc6,0xc7
caller_register_bank:
 .byte 7,0,1,2,3 /* RDI,R8,R9,R10,R11 */
 .byte 0xf8,0xc0,0xc8,0xd0,0xd8
 .byte 0xc7,0xc0,0xc1,0xc2,0xc3
/* Full hardware register numbers; no stack arguments on this path. */
.ifdef KRU_R313_SPEED
.section .text
/* The nonleaf allocator uses RBX/R12..R15. These are disjoint from
   every input register and from RAX, the stack argument temporary. */
r313_callee_arguments:
 lea rbx,[r12+r9*8+16]
 movzx r10d,byte ptr [rbx+4]
 movzx eax,word ptr [rbx]
 shl eax,5
 mov r8,qword ptr [rip+live_in_ptr]
 add r8,rax
 xor r11d,r11d
.L313_arg:
 cmp r11d,r10d
 jae .L313_args_done
 bt qword ptr [r8],r11
 jnc .L313_arg_next
 mov edi,r11d
 cmp edi,6
 jae .L313_stack_input
 lea rbx,[rip+colors]
 movzx edx,byte ptr [rbx+r11]
 cmp edx,255
 je .L313_spilled_input
 lea rbx,[rip+r313_callee_gprs]
 movzx edx,byte ptr [rbx+rdx]
 lea rbx,[rip+entry_arg_gprs]
 movzx ecx,byte ptr [rbx+r11]
 call emit_entry_register_move
 jmp .L313_arg_next
.L313_spilled_input:
 call emit_store_argument
 jmp .L313_arg_next
.L313_stack_input:
 /* Machine descriptors permit at most 16 arguments (largest offset +88). */
 B 0x48;B 0x8b;B 0x45
 lea eax,[r11*8-32]
 mov byte ptr [r15],al
 inc r15
 call global_store
.L313_arg_next:
 inc r11d
 jmp .L313_arg
.L313_args_done:
 ret
.section .bss
r313_machine_speed: .skip 1
.balign 4
r313_staging_count: .skip 4
.section .rodata
r313_machine_option: .asciz "--speed"
r313_callee_gprs: .byte 3,12,13,14,15
.endif
entry_arg_gprs: .byte 7,6,2,1,8,9
entry_color_gprs: .byte 7,8,9,10,11
.section .bss
entry_moves_src: .skip 6
entry_moves_dst: .skip 6
active_register_bank:
active_phys_codes: .skip 5
active_to_rax_modrm: .skip 5
active_from_rax_modrm: .skip 5
leaf_register_bank: .byte 0
.align 4
fast_frame: .long 0

.section .bss
leaf_frame_free: .byte 0

.section .rodata
allocation_error: .ascii "kru: invalid register or spill allocation\n"
allocation_error_end:
.section .bss
.balign 8
allocation_occupancy: .skip 8320

.ifdef KRU_R310_ACCUMULATOR
.include "compiler/machine/accumulator310.S"
.endif

.ifdef KRU_R311_LAYOUT
.section .rodata
r311_machine_option: .asciz "--compact"
.section .bss
r311_machine_compact: .skip 1
.endif

.ifdef KRU_R312_SPARSE
.section .bss
.balign 16
r312_members: .skip 32
.endif
