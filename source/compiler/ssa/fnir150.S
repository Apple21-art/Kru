/* Native function-local SSA boundary. Compatibility HIR remains bounded.
 * All data is checked before conversion/output; independent SSA replay follows
 * decoding. Value classes are 1=instruction,2=parameter,3=PHI, index one-based. */
.text
fn150_write:
 mov eax,dword ptr [rip+ssa_size]
 mov dword ptr [rip+fn150_size],eax
 mov dword ptr [rip+fn150_dec],0
 call fn150_prepare
 call fn150_hash
 call fn150_transform
 lea rdi,[rip+input]
 xor eax,eax
 mov ecx,40
 rep stosb
 lea rbx,[rip+input]
 movabs rax,0x303531304e46524b
 mov qword ptr [rbx],rax
 mov dword ptr [rbx+8],1
 mov eax,dword ptr [rip+fn150_nf]
 mov dword ptr [rbx+12],eax
 mov eax,dword ptr [rip+fn150_nn]
 mov dword ptr [rbx+16],eax
 mov eax,dword ptr [rip+fn150_np]
 mov dword ptr [rbx+20],eax
 mov eax,dword ptr [rip+fn150_hir]
 mov dword ptr [rbx+24],eax
 mov eax,dword ptr [rip+fn150_size]
 mov dword ptr [rbx+32],eax
 add eax,dword ptr [rip+fn150_prefix]
 mov dword ptr [rbx+28],eax
 mov dword ptr [rip+fn150_total],eax
 lea rdi,[rbx+40]
 lea rsi,[rip+fn150_digest]
 mov ecx,32
 rep movsb
 mov eax,dword ptr [rip+fn150_prefix]
 lea rdi,[rbx+rax]
 lea rsi,[rip+ssa]
 mov ecx,dword ptr [rip+fn150_size]
 rep movsb
 lea rsi,[rip+input]
 mov edx,dword ptr [rip+fn150_total]
 jmp write_all

fn150_decode:
 cmp r13d,72
 jb fail
 lea rbx,[rip+input]
 cmp dword ptr [rbx+8],1
 jne fail
 cmp dword ptr [rbx+36],0
 jne fail
 cmp dword ptr [rbx+28],r13d
 jne fail
 mov eax,dword ptr [rbx+12]
 dec eax
 cmp eax,63
 ja fail
 inc eax
 shl eax,4
 mov edx,dword ptr [rbx+20]
 cmp edx,512
 ja fail
 lea eax,[rax+rdx*8+72]
 mov dword ptr [rip+fn150_prefix],eax
 mov edx,dword ptr [rbx+32]
 cmp edx,32
 jb fail
 cmp edx,1048576
 ja fail
 mov dword ptr [rip+fn150_size],edx
 add eax,edx
 cmp eax,r13d
 jne fail
 mov eax,dword ptr [rip+fn150_prefix]
 lea rsi,[rbx+rax]
 lea rdi,[rip+ssa]
 mov ecx,edx
 rep movsb
 mov dword ptr [rip+fn150_dec],1
 call fn150_prepare
 call fn150_transform
 call fn150_hash
 lea rsi,[rip+fn150_digest]
 lea rdi,[rip+input+40]
 mov ecx,32
 repe cmpsb
 jne fail_replay_digest
 lea rsi,[rip+ssa]
 lea rdi,[rip+input]
 mov ecx,dword ptr [rip+fn150_size]
 rep movsb
 ret

fn150_hash:
 lea rdi,[rip+fn150_ctx]
 call kru_sha256_init
 lea rdi,[rip+fn150_ctx]
 lea rsi,[rip+ssa]
 mov edx,dword ptr [rip+fn150_size]
 call kru_sha256_update
 test eax,eax
 jz fail
 lea rdi,[rip+fn150_ctx]
 lea rsi,[rip+fn150_digest]
 call kru_sha256_final
 ret

/* EAX global CFG node -> EDI function. */
fn150_owner:
 xor edi,edi
 lea r8,[rip+fn150_first]
 lea r9,[rip+fn150_count]
.Lfn_owner:
 cmp edi,dword ptr [rip+fn150_nf]
 jae fail
 mov ecx,dword ptr [r8+rdi*4]
 cmp eax,ecx
 jb fail
 add ecx,dword ptr [r9+rdi*4]
 cmp eax,ecx
 jb .Lfn_owner_done
 inc edi
 jmp .Lfn_owner
.Lfn_owner_done:
 ret

/* EAX CFG identity and EDI function; clobbers RCX,RDX,R8. */
fn150_ctrl:
 lea rdx,[rip+fn150_first]
 lea r8,[rip+fn150_count]
 cmp dword ptr [rip+fn150_dec],0
 jne .Lfn_ctrl_dec
 sub eax,dword ptr [rdx+rdi*4]
 jc fail
 cmp eax,dword ptr [r8+rdi*4]
 jae fail
 inc eax
 or eax,0x10000000
 ret
.Lfn_ctrl_dec:
 mov ecx,eax
 and ecx,0xf0000000
 cmp ecx,0x10000000
 jne fail
 and eax,0x0fffffff
 sub eax,1
 jc fail
 cmp eax,dword ptr [r8+rdi*4]
 jae fail
 add eax,dword ptr [rdx+rdi*4]
 ret

/* EAX value and EDI function; leaves RSI and all callee-save registers. */
fn150_value:
 test eax,eax
 jz .Lfn_value_done
 cmp dword ptr [rip+fn150_dec],0
 jne .Lfn_value_dec
 cmp eax,1024
 jae .Lfn_value_param
 dec eax
 jmp fn150_ctrl
.Lfn_value_param:
 cmp eax,2048
 jae .Lfn_value_phi
 sub eax,1024
 mov ecx,edi
 shl ecx,4
 sub eax,ecx
 jc fail
 lea rdx,[rip+fn150_argc]
 cmp eax,dword ptr [rdx+rdi*4]
 jae fail
 inc eax
 or eax,0x20000000
 ret
.Lfn_value_phi:
 sub eax,2048
 cmp eax,dword ptr [rip+fn150_alloc]
 jae fail
 lea rdx,[rip+fn150_powner]
 movzx ecx,byte ptr [rdx+rax]
 cmp ecx,edi
 jne fail
 lea rdx,[rip+fn150_forward]
 mov eax,dword ptr [rdx+rax*4]
 test eax,eax
 jz fail
 ret
.Lfn_value_dec:
 mov ecx,eax
 and ecx,0xf0000000
 cmp ecx,0x10000000
 jne .Lfn_value_dec_param
 call fn150_ctrl
 inc eax
 ret
.Lfn_value_dec_param:
 and eax,0x0fffffff
 sub eax,1
 jc fail
 cmp ecx,0x20000000
 jne .Lfn_value_dec_phi
 lea rdx,[rip+fn150_argc]
 cmp eax,dword ptr [rdx+rdi*4]
 jae fail
 mov ecx,edi
 shl ecx,4
 lea eax,[rax+rcx+1024]
 ret
.Lfn_value_dec_phi:
 cmp ecx,0x30000000
 jne fail
 lea rdx,[rip+fn150_pcount]
 cmp eax,dword ptr [rdx+rdi*4]
 jae fail
 lea rdx,[rip+fn150_base]
 add eax,dword ptr [rdx+rdi*4]
 lea rdx,[rip+fn150_back]
 mov eax,dword ptr [rdx+rax*4]
.Lfn_value_done:
 ret

/* Validate envelopes and build O(1) per-function value maps. */
fn150_prepare:
 lea rdi,[rip+fn150_first]
 xor eax,eax
 mov ecx,OFFSET fn150_zero_end-fn150_first
 rep stosb
 lea r12,[rip+ssa]
 mov eax,dword ptr [rip+fn150_size]
 cmp eax,32
 jb fail
 cmp eax,1048576
 ja fail
 cmp dword ptr [r12+24],eax
 jne fail
 cmp dword ptr [r12+28],0
 jne fail
 movabs rdx,0x393530415353524b
 cmp qword ptr [r12],rdx
 je .Lfn_prepare_059
 movabs rdx,0x323630415353524b
 cmp qword ptr [r12],rdx
 jne fail
 movabs rdx,0x323630524948524b
 jmp .Lfn_prepare_hir_magic
.Lfn_prepare_059:
 movabs rdx,0x393530524948524b
.Lfn_prepare_hir_magic:
 mov ecx,dword ptr [r12+8]
 cmp ecx,24
 jb fail
 cmp ecx,32768
 ja fail
 lea edi,[rcx+32]
 cmp edi,eax
 ja fail
 cmp qword ptr [r12+32],rdx
 jne fail
 mov dword ptr [rip+fn150_hir],ecx
 mov eax,dword ptr [r12+12]
 dec eax
 cmp eax,510
 ja fail
 inc eax
 mov dword ptr [rip+fn150_nn],eax
 cmp dword ptr [r12+44],eax
 jne fail
 mov edx,dword ptr [r12+40]
 dec edx
 cmp edx,63
 ja fail
 inc edx
 mov dword ptr [rip+fn150_nf],edx
 imul ecx,edx,265
 lea ecx,[rcx+rax*8+32]
 movabs rdi,0x323630415353524b
 cmp qword ptr [r12],rdi
 jne .Lfn_prepare_hir_extent
 add ecx,edx
.Lfn_prepare_hir_extent:
 cmp ecx,dword ptr [rip+fn150_hir]
 jne fail
 mov eax,dword ptr [r12+20]
 sub eax,2048
 jc fail
 cmp eax,512
 ja fail
 mov dword ptr [rip+fn150_alloc],eax
 mov ecx,dword ptr [r12+16]
 cmp ecx,eax
 ja fail
 mov dword ptr [rip+fn150_np],ecx
 mov eax,dword ptr [rip+fn150_nf]
 shl eax,4
 lea eax,[rax+rcx*8+72]
 mov dword ptr [rip+fn150_prefix],eax
 cmp dword ptr [rip+fn150_dec],0
 je .Lfn_prepare_counts_done
 lea rdx,[rip+input]
 mov eax,dword ptr [rip+fn150_nf]
 cmp dword ptr [rdx+12],eax
 jne fail
 mov eax,dword ptr [rip+fn150_nn]
 cmp dword ptr [rdx+16],eax
 jne fail
 cmp dword ptr [rdx+20],ecx
 jne fail
 mov eax,dword ptr [rip+fn150_hir]
 cmp dword ptr [rdx+24],eax
 jne fail
.Lfn_prepare_counts_done:
 mov eax,dword ptr [rip+fn150_nf]
 shl eax,4
 lea rdx,[rip+input+72]
 lea rdx,[rdx+rax]
 mov qword ptr [rip+fn150_meta],rdx
 mov eax,dword ptr [rip+fn150_nn]
 imul eax,eax,96
 add eax,dword ptr [rip+fn150_hir]
 add eax,32
 mov dword ptr [rip+fn150_node_end],eax
 mov edx,dword ptr [rip+fn150_nf]
 shl edx,4
 add edx,dword ptr [rip+fn150_nn]
 add edx,dword ptr [rip+fn150_alloc]
 add edx,24
 add edx,eax
 cmp edx,dword ptr [rip+fn150_size]
 ja fail
 sub edx,eax
 mov ecx,dword ptr [rip+fn150_size]
 sub ecx,edx
 lea rax,[r12+rcx]
 mov qword ptr [rip+fn150_phi_end],rax
 movabs rdx,0x393530505954524b
 cmp qword ptr [rax],rdx
 jne fail
 mov edx,dword ptr [rip+fn150_nn]
 cmp dword ptr [rax+8],edx
 jne fail
 mov edx,dword ptr [rip+fn150_nf]
 cmp dword ptr [rax+12],edx
 jne fail
 mov edx,dword ptr [rip+fn150_alloc]
 cmp dword ptr [rax+16],edx
 jne fail
 cmp dword ptr [rax+20],0
 jne fail
 xor r13d,r13d
 xor r14d,r14d
.Lfn_prepare_functions:
 cmp r13d,dword ptr [rip+fn150_nf]
 jae .Lfn_prepare_phis_start
 lea rbx,[r12+r13*8+48]
 movzx eax,word ptr [rbx]
 cmp eax,r14d
 jne fail
 movzx ecx,word ptr [rbx+2]
 test ecx,ecx
 jz fail
 add r14d,ecx
 cmp r14d,dword ptr [rip+fn150_nn]
 ja fail
 mov edx,dword ptr [rbx+4]
 cmp edx,16
 ja fail
 lea rbx,[rip+fn150_first]
 mov dword ptr [rbx+r13*4],eax
 lea rbx,[rip+fn150_count]
 mov dword ptr [rbx+r13*4],ecx
 lea rbx,[rip+fn150_argc]
 mov dword ptr [rbx+r13*4],edx
 mov edi,r13d
 shl edi,4
 lea rbx,[rip+input+72]
 add rbx,rdi
 cmp dword ptr [rip+fn150_dec],0
 je .Lfn_prepare_put_dir
 cmp dword ptr [rbx],eax
 jne fail
 cmp dword ptr [rbx+4],ecx
 jne fail
 cmp dword ptr [rbx+8],edx
 jne fail
 jmp .Lfn_prepare_dir_next
.Lfn_prepare_put_dir:
 mov dword ptr [rbx],eax
 mov dword ptr [rbx+4],ecx
 mov dword ptr [rbx+8],edx
.Lfn_prepare_dir_next:
 inc r13d
 jmp .Lfn_prepare_functions
.Lfn_prepare_phis_start:
 cmp r14d,dword ptr [rip+fn150_nn]
 jne fail
 mov eax,dword ptr [rip+fn150_node_end]
 lea r14,[r12+rax]
 xor r13d,r13d
.Lfn_prepare_phi:
 cmp r13d,dword ptr [rip+fn150_np]
 jae .Lfn_prepare_phi_done
 lea rax,[r14+16]
 cmp rax,qword ptr [rip+fn150_phi_end]
 ja fail
 mov eax,dword ptr [r14+12]
 cmp eax,512
 ja fail
 lea r15,[r14+rax*8+16]
 cmp r15,qword ptr [rip+fn150_phi_end]
 ja fail
 mov rbx,qword ptr [rip+fn150_meta]
 lea rbx,[rbx+r13*8]
 cmp dword ptr [rip+fn150_dec],0
 je .Lfn_prepare_phi_encode
 mov edi,dword ptr [rbx]
 cmp edi,dword ptr [rip+fn150_nf]
 jae fail
 mov ebp,dword ptr [rbx+4]
 mov eax,dword ptr [r14+4]
 call fn150_ctrl
 jmp .Lfn_prepare_phi_register
.Lfn_prepare_phi_encode:
 mov eax,dword ptr [r14+4]
 call fn150_owner
 mov ebp,dword ptr [r14]
 mov dword ptr [rbx],edi
 mov dword ptr [rbx+4],ebp
.Lfn_prepare_phi_register:
 mov edx,ebp
 sub edx,2048
 jc fail
 cmp edx,dword ptr [rip+fn150_alloc]
 jae fail
 lea rbx,[rip+fn150_forward]
 cmp dword ptr [rbx+rdx*4],0
 jne fail
 lea r8,[rip+fn150_pcount]
 mov eax,dword ptr [r8+rdi*4]
 inc eax
 mov dword ptr [r8+rdi*4],eax
 or eax,0x30000000
 mov dword ptr [rbx+rdx*4],eax
 lea r8,[rip+fn150_powner]
 mov byte ptr [r8+rdx],dil
 cmp dword ptr [rip+fn150_dec],0
 je .Lfn_prepare_phi_next
 cmp dword ptr [r14],eax
 jne fail
.Lfn_prepare_phi_next:
 mov r14,r15
 inc r13d
 jmp .Lfn_prepare_phi
.Lfn_prepare_phi_done:
 cmp r14,qword ptr [rip+fn150_phi_end]
 jne fail
 xor r13d,r13d
 xor r14d,r14d
.Lfn_prepare_prefixes:
 cmp r13d,dword ptr [rip+fn150_nf]
 jae .Lfn_prepare_back_start
 lea rdx,[rip+fn150_base]
 mov dword ptr [rdx+r13*4],r14d
 lea rdx,[rip+fn150_pcount]
 mov eax,dword ptr [rdx+r13*4]
 add r14d,eax
 mov edx,r13d
 shl edx,4
 lea rbx,[rip+input+72]
 add rbx,rdx
 cmp dword ptr [rip+fn150_dec],0
 je .Lfn_prepare_phi_count_write
 cmp dword ptr [rbx+12],eax
 jne fail
 jmp .Lfn_prepare_prefix_next
.Lfn_prepare_phi_count_write:
 mov dword ptr [rbx+12],eax
.Lfn_prepare_prefix_next:
 inc r13d
 jmp .Lfn_prepare_prefixes
.Lfn_prepare_back_start:
 cmp r14d,dword ptr [rip+fn150_np]
 jne fail
 xor r13d,r13d
.Lfn_prepare_back:
 cmp r13d,dword ptr [rip+fn150_np]
 jae .Lfn_prepare_done
 mov rbx,qword ptr [rip+fn150_meta]
 mov edi,dword ptr [rbx+r13*8]
 mov ecx,dword ptr [rbx+r13*8+4]
 mov eax,ecx
 sub eax,2048
 lea rdx,[rip+fn150_forward]
 mov eax,dword ptr [rdx+rax*4]
 and eax,0x0fffffff
 dec eax
 lea rdx,[rip+fn150_base]
 add eax,dword ptr [rdx+rdi*4]
 lea rdx,[rip+fn150_back]
 mov dword ptr [rdx+rax*4],ecx
 inc r13d
 jmp .Lfn_prepare_back
.Lfn_prepare_done:
 ret

fn150_transform:
 xor r12d,r12d
.Lfn_transform_fn:
 cmp r12d,dword ptr [rip+fn150_nf]
 jae .Lfn_transform_phi_start
 xor r13d,r13d
.Lfn_transform_node:
 lea rdx,[rip+fn150_count]
 cmp r13d,dword ptr [rdx+r12*4]
 jae .Lfn_transform_fn_next
 lea rdx,[rip+fn150_first]
 mov eax,dword ptr [rdx+r12*4]
 add eax,r13d
 mov r14d,eax
 imul eax,eax,96
 add eax,dword ptr [rip+fn150_hir]
 lea rbx,[rip+ssa+32]
 add rbx,rax
 cmp dword ptr [rbx+4],0
 je .Lfn_transform_node_next
 cmp dword ptr [rip+fn150_dec],0
 je .Lfn_transform_ordinal_enc
 cmp dword ptr [rbx],r13d
 jne fail
 mov dword ptr [rbx],r14d
 jmp .Lfn_transform_values
.Lfn_transform_ordinal_enc:
 cmp dword ptr [rbx],r14d
 jne fail
 mov dword ptr [rbx],r13d
.Lfn_transform_values:
 mov edi,r12d
 mov eax,dword ptr [rbx+8]
 call fn150_value
 mov dword ptr [rbx+8],eax
 mov eax,dword ptr [rbx+12]
 call fn150_value
 mov dword ptr [rbx+12],eax
 mov eax,dword ptr [rbx+4]
 cmp eax,5
 je .Lfn_transform_args
 cmp eax,41
 je .Lfn_transform_args
 mov eax,dword ptr [rbx+16]
 call fn150_value
 mov dword ptr [rbx+16],eax
 jmp .Lfn_transform_control
.Lfn_transform_args:
 cmp dword ptr [rbx+24],16
 ja fail
 xor esi,esi
.Lfn_transform_arg:
 mov eax,dword ptr [rbx+rsi*4+32]
 call fn150_value
 mov dword ptr [rbx+rsi*4+32],eax
 inc esi
 cmp esi,16
 jb .Lfn_transform_arg
.Lfn_transform_control:
 mov eax,dword ptr [rbx+4]
 cmp eax,7
 je .Lfn_transform_target
 cmp eax,8
 jne .Lfn_transform_node_next
.Lfn_transform_target:
 mov eax,dword ptr [rbx+20]
 call fn150_ctrl
 mov dword ptr [rbx+20],eax
.Lfn_transform_node_next:
 inc r13d
 jmp .Lfn_transform_node
.Lfn_transform_fn_next:
 inc r12d
 jmp .Lfn_transform_fn
.Lfn_transform_phi_start:
 mov eax,dword ptr [rip+fn150_node_end]
 lea r14,[rip+ssa]
 add r14,rax
 xor r13d,r13d
.Lfn_transform_phi:
 cmp r13d,dword ptr [rip+fn150_np]
 jae .Lfn_transform_done
 mov rbx,qword ptr [rip+fn150_meta]
 mov edi,dword ptr [rbx+r13*8]
 mov ebp,dword ptr [rbx+r13*8+4]
 mov eax,ebp
 cmp dword ptr [rip+fn150_dec],0
 jne .Lfn_transform_phi_identity
 sub eax,2048
 lea rdx,[rip+fn150_forward]
 mov eax,dword ptr [rdx+rax*4]
.Lfn_transform_phi_identity:
 mov dword ptr [r14],eax
 mov eax,dword ptr [r14+4]
 call fn150_ctrl
 mov dword ptr [r14+4],eax
 xor esi,esi
.Lfn_transform_edge:
 cmp esi,dword ptr [r14+12]
 jae .Lfn_transform_phi_next
 lea rbx,[r14+rsi*8+16]
 mov eax,dword ptr [rbx]
 cmp dword ptr [rip+fn150_dec],0
 jne .Lfn_transform_entry_dec
 cmp eax,511
 jne .Lfn_transform_pred
 mov eax,0xffffffff
 jmp .Lfn_transform_pred_store
.Lfn_transform_entry_dec:
 cmp eax,0xffffffff
 jne .Lfn_transform_pred
 mov eax,511
 jmp .Lfn_transform_pred_store
.Lfn_transform_pred:
 call fn150_ctrl
.Lfn_transform_pred_store:
 mov dword ptr [rbx],eax
 mov eax,dword ptr [rbx+4]
 call fn150_value
 mov dword ptr [rbx+4],eax
 inc esi
 jmp .Lfn_transform_edge
.Lfn_transform_phi_next:
 mov eax,dword ptr [r14+12]
 lea r14,[r14+rax*8+16]
 inc r13d
 jmp .Lfn_transform_phi
.Lfn_transform_done:
 ret

.section .rodata
fn150_flag: .asciz "--function-ir"
.section .bss
.balign 8
fn150_emit: .long 0
fn150_dec: .long 0
fn150_size: .long 0
fn150_total: .long 0
fn150_prefix: .long 0
fn150_nf: .long 0
fn150_nn: .long 0
fn150_np: .long 0
fn150_hir: .long 0
fn150_alloc: .long 0
fn150_node_end: .long 0
.balign 8
fn150_meta: .quad 0
fn150_phi_end: .quad 0
fn150_ctx: .skip 112
fn150_digest: .skip 32
fn150_first: .skip 256
fn150_count: .skip 256
fn150_argc: .skip 256
fn150_pcount: .skip 256
fn150_base: .skip 256
fn150_forward: .skip 2048
fn150_back: .skip 2048
fn150_powner: .skip 512
fn150_zero_end:
