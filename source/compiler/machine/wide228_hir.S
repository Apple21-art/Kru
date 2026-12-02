/* Wide frontend's typed control-flow HIR. Virtual values and branch
 * ordinals share the Machine encoding. Calls and syscalls instead name
 * explicit operand lists: their ABI staging belongs to SSA lowering.
 * The parser still resolves lexical scope, owner transfer and defer
 * capture using the original source rules before producing this IR. */
.equ R228_HIR_ARGS, outbuf+4*1048576-131072
.section .text

/* Append ecx explicit source operands, eight bytes apart at rsi. Return
 * their u16 list offset in eax. Preserves all other registers. */
ws228_hir_append:
 push rcx
 push rdi
 push rsi
 push rdx
 mov eax,[rip+ws228_hir_count]
 test ecx,ecx
 jz .L228_empty_args
 lea edx,[rax+rcx]
 cmp edx,65535
 ja r228_capacity
 mov [rip+ws228_hir_count],edx
 lea rdi,[rip+R228_HIR_ARGS]
 lea rdi,[rdi+rax*2]
.L228_append_arg:
 mov dx,[rsi]
 mov [rdi],dx
 add rsi,8
 add rdi,2
 dec ecx
 jnz .L228_append_arg
 jmp .L228_append_done
.L228_empty_args:
 xor eax,eax
.L228_append_done:
 pop rdx
 pop rsi
 pop rdi
 pop rcx
 ret

/* Deferred calls have already snapshotted their lexical values. Append
 * a list of ecx consecutive snapshot IDs starting at edx. */
ws228_hir_captured:
 mov eax,[rip+ws228_hir_count]
 test ecx,ecx
 jz .L228_empty_captured
 lea r8d,[rax+rcx]
 cmp r8d,65535
 ja r228_capacity
 mov [rip+ws228_hir_count],r8d
 lea rdi,[rip+R228_HIR_ARGS]
 lea rdi,[rdi+rax*2]
.L228_capture_arg:
 mov [rdi],dx
 inc edx
 add rdi,2
 dec ecx
 jnz .L228_capture_arg
 ret
.L228_empty_captured:
 xor eax,eax
 ret

/* Write one owned-formal bitmask and one owned-return bit per function. */
ws228_hir_write_ownership:
 mov rax,0x38324e574f48524b /* KRHOWN28 */
 stosq
 mov eax,[rip+ws185_next]
 stosd
 xor edx,edx
.L228_write_contract:
 cmp edx,[rip+ws185_next]
 jae .L228_contract_written
 mov eax,edx
 shl eax,4
 lea rsi,[rip+ws217_argown]
 add rsi,rax
 xor eax,eax
 xor ecx,ecx
.L228_pack_owned:
 cmp byte ptr [rsi+rcx],0
 je .L228_pack_borrowed
 bts eax,ecx
.L228_pack_borrowed:
 inc ecx
 cmp ecx,16
 jb .L228_pack_owned
 stosw
 mov eax,edx
 shl eax,5
 mov rsi,qword ptr [rip+ws185_functions]
 mov al,[rsi+rax+20]
 stosb
 inc edx
 jmp .L228_write_contract
.L228_contract_written:
 ret

/* r13 is end of type tables; r12+r8 is input end. A bounded explicit
 * argument table is mandatory. The normal optional string trailer follows. */
r228_hir_read_args:
 lea rdx,[r12+r8]
 lea rax,[r13+12]
 cmp rax,rdx
 ja fail_bad
 mov rax,0x383247524148524b /* KRHARG28 */
 cmp qword ptr [r13],rax
 jne fail_bad
 mov ecx,[r13+8]
 cmp ecx,65535
 ja fail_bad
 mov [rip+r228_hir_count],ecx
 add r13,12
 mov [rip+r228_hir_args],r13
 lea r13,[r13+rcx*2]
 lea rax,[r13+12]
 cmp rax,rdx
 ja fail_bad
 mov rax,0x38324e574f48524b /* KRHOWN28 */
 cmp qword ptr [r13],rax
 jne fail_bad
 mov ecx,[r13+8]
 cmp ecx,[rip+nf]
 jne fail_bad
 lea rax,[rcx+rcx*2]
 lea rax,[r13+rax+12]
 cmp rax,rdx
 ja fail_bad
 add r13,12
 xor edi,edi
.L228_contract_read:
 cmp edi,[rip+nf]
 jae .L228_contract_valid
 movzx eax,byte ptr [r13+2]
 cmp eax,1
 ja fail_bad
 test eax,eax
 jz .L228_check_arg_contract
 test edi,edi
 jz fail_bad                 /* main cannot return an owner */
 lea r10,[rip+ret_tag]
 cmp byte ptr [r10+rdi],9
 jne fail_bad
.L228_check_arg_contract:
 movzx eax,word ptr [r13]
 lea r10,[rip+argcount]
 mov ecx,[r10+rdi*4]
 mov esi,eax
 shr esi,cl
 jnz fail_bad
 lea r10,[rip+tagptr]
 mov r10,[r10+rdi*8]
.L228_next_owned_bit:
 test eax,eax
 jz .L228_next_contract
 bsf ecx,eax
 btr eax,ecx
 cmp byte ptr [r10+rcx],9
 jne fail_bad
 jmp .L228_next_owned_bit
.L228_next_contract:
 inc edi
 add r13,3
 jmp .L228_contract_read
.L228_contract_valid:
 ret

/* HIR operand bounds and types are checked before CFG verification. For
 * Machine packets this same verifier independently checks ABI staging. */
r228_hir_call_types:
 mov eax,[r14+7]
 movzx edx,word ptr [r14+5]
 call r228_hir_bounds
 mov rdx,[rip+v179_callcallee_tags]
 xor r11d,r11d
.L228_call_arg_types:
 cmp r11d,[rip+v179_callargc]
 jae .L228_hir_types_ok
 movzx ecx,word ptr [rax+r11*2]
 cmp ecx,[r9]
 jae fail_bad
 mov cl,[rsi+rcx]
 cmp cl,[rdx+r11]
 jne fail_bad
 inc r11d
 jmp .L228_call_arg_types

r228_hir_sys_types:
 movzx eax,word ptr [r14+5]
 inc eax
 movzx edx,word ptr [r14+3]
 call r228_hir_bounds
 movzx r11d,word ptr [r14+5]
.L228_sys_arg_types:
 movzx ecx,word ptr [rax+r11*2]
 cmp ecx,[r9]
 jae fail_bad
 cmp byte ptr [rsi+rcx],2
 jne fail_bad
 dec r11d
 jns .L228_sys_arg_types
.L228_hir_types_ok:
 pop r9
 ret

/* eax count, edx base -> rax slice, r9 address of current nregs. */
r228_hir_bounds:
 test eax,eax
 jnz .L228_hir_nonempty
 test edx,edx
 jnz fail_bad
.L228_hir_nonempty:
 add eax,edx
 cmp eax,[rip+r228_hir_count]
 ja fail_bad
 mov rax,[rip+r228_hir_args]
 lea rax,[rax+rdx*2]
 /* r9 is saved by the caller; the raw validation loop still needs it. */
 lea r9,[rip+reg_count]
 lea r9,[r9+rbx*4]
 ret

/* eax base, edx ordinal -> eax semantic argument vreg. Only the two
 * staging formats use this adapter. Flags and r10 are scratch. */
r228_arg_value:
 add eax,edx
 cmp dword ptr [rip+r228_hir],0
 je .L228_arg_done
 mov r10,[rip+r228_hir_args]
 movzx eax,word ptr [r10+rax*2]
.L228_arg_done:
 ret

.section .bss
.p2align 3
r228_hir_args: .skip 8
r228_hir_count: .skip 4
r228_hir: .skip 4
ws228_hir_count: .skip 4
