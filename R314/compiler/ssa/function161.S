/* R161: whole-program composition with one reused, bounded SSA workspace.
 * Global declarations/callees are separate from local SSA value identities.
 * KRFN0161 is a replay receipt over exact HIR, not a serialized SSA graph.
 * All bytes remain private until every body has validated successfully.
 * This include contains no syscalls; fused builds use existing fail/write_all.
 */
.text
fn161_hir_input:
 mov dword ptr [rip+fn161_replay],0
 mov qword ptr [rip+fn161_hir],r12
 mov dword ptr [rip+fn161_hir_size],r13d
 jmp fn161_begin

.ifndef KRU_FUSED_ONEPASS
fn161_receipt_input:
 cmp r13d,32
 jb fail
 cmp dword ptr [r12+8],1
 jne fail
 cmp dword ptr [r12+28],0
 jne fail
 cmp dword ptr [r12+24],r13d
 jne fail
 mov eax,dword ptr [r12+12]
 dec eax
 cmp eax,255
 ja fail
 inc eax
 shl eax,5
 add eax,32
 mov ecx,dword ptr [r12+20]
 cmp ecx,32
 jb fail
 add ecx,eax
 jc fail
 cmp ecx,r13d
 jne fail
 lea rdx,[r12+rax]
 mov qword ptr [rip+fn161_hir],rdx
 mov ecx,dword ptr [r12+20]
 mov dword ptr [rip+fn161_hir_size],ecx
 lea rdx,[r12+32]
 mov qword ptr [rip+fn161_claims],rdx
 mov dword ptr [rip+fn161_replay],1
.endif

fn161_begin:
 mov dword ptr [rip+fn161_active],1
 call fn161_validate_global
.ifndef KRU_FUSED_ONEPASS
 cmp dword ptr [rip+fn161_replay],0
 je .Lfn161_header_done
 lea rdx,[rip+input]
 mov eax,dword ptr [rip+fn161_nf]
 cmp eax,dword ptr [rdx+12]
 jne fail
 mov eax,dword ptr [rip+fn161_nn]
 cmp eax,dword ptr [rdx+16]
 jne fail
.Lfn161_header_done:
.endif
 mov dword ptr [rip+fn161_function],0
 mov dword ptr [rip+fn161_nm],0
 lea rdi,[rip+fn161_output]
.ifndef KRU_FUSED_ONEPASS
 cmp dword ptr [rip+fn161_replay],0
 jne .Lfn161_init_machine
 movabs rax,0x313631304e46524b /* KRFN0161 */
 mov qword ptr [rdi],rax
 mov dword ptr [rdi+8],1
 mov eax,dword ptr [rip+fn161_nf]
 mov dword ptr [rdi+12],eax
 shl eax,5
 add eax,32
 mov dword ptr [rip+fn161_prefix],eax
 mov ecx,dword ptr [rip+fn161_hir_size]
 add ecx,eax
 mov dword ptr [rip+fn161_output_size],ecx
 mov dword ptr [rdi+24],ecx
 mov dword ptr [rdi+28],0
 mov ecx,dword ptr [rip+fn161_nn]
 mov dword ptr [rdi+16],ecx
 mov ecx,dword ptr [rip+fn161_hir_size]
 mov dword ptr [rdi+20],ecx
 add rdi,rax
 mov rsi,qword ptr [rip+fn161_hir]
 rep movsb
 jmp .Lfn161_body
.Lfn161_init_machine:
.endif
 movabs rax,0x31363143414d524b /* KRMAC161 */
 mov qword ptr [rdi],rax
 mov eax,dword ptr [rip+fn161_nf]
 mov dword ptr [rdi+8],eax
 lea eax,[rax*8+16]
 mov dword ptr [rip+fn161_machine_ioff],eax
.Lfn161_body:
 call fn161_extract
 /* R161 uses the existing pair-capable local carrier. As with legacy
  * KRHIR062, scalar-only inliners/rewrites and CSE are not applied here. */
 call validate
 call validate_typed
 call cfg
 call construct
 call simplify
 call dominators
 call verify
 call verify_typed_phis
.ifndef KRU_FUSED_ONEPASS
 call serialize
 call fn161_hash
 mov eax,dword ptr [rip+fn161_function]
 shl eax,5
 cmp dword ptr [rip+fn161_replay],0
 jne .Lfn161_check_hash
 lea rdi,[rip+fn161_output+32]
 add rdi,rax
 lea rsi,[rip+fn161_digest]
 mov ecx,32
 rep movsb
 jmp .Lfn161_next
.Lfn161_check_hash:
 mov rdi,qword ptr [rip+fn161_claims]
 add rdi,rax
 lea rsi,[rip+fn161_digest]
 mov ecx,32
 repe cmpsb
 jne fail_replay_digest
.endif
 call lower
 call fn161_append_machine
.Lfn161_next:
 inc dword ptr [rip+fn161_function]
 mov eax,dword ptr [rip+fn161_function]
 cmp eax,dword ptr [rip+fn161_nf]
 jb .Lfn161_body
.ifndef KRU_FUSED_ONEPASS
 cmp dword ptr [rip+fn161_replay],0
 je .Lfn161_publish
.endif
 call fn161_finish_machine
.Lfn161_publish:
 lea rsi,[rip+fn161_output]
 mov edx,dword ptr [rip+fn161_output_size]
 jmp write_all

/* Check the complete declaration envelope before consuming any body. */
fn161_validate_global:
 cmp dword ptr [rip+fn161_hir_size],32
 jb fail
 mov r12,qword ptr [rip+fn161_hir]
 movabs rax,0x313631524948524b
 cmp qword ptr [r12],rax
 jne fail
 mov eax,dword ptr [r12+8]
 dec eax
 cmp eax,255
 ja fail
 inc eax
 mov dword ptr [rip+fn161_nf],eax
 mov ecx,dword ptr [r12+12]
 dec ecx
 cmp ecx,65534
 ja fail
 inc ecx
 mov dword ptr [rip+fn161_nn],ecx
 imul edx,eax,266
 lea edx,[rdx+rcx*8+32]
 cmp edx,dword ptr [rip+fn161_hir_size]
 jne fail
 lea eax,[rax*8+16]
 mov dword ptr [rip+fn161_ioff],eax
 lea rbx,[r12+rax]
 lea rbx,[rbx+rcx*8]
 movabs rdx,0x323650595448524b /* KRHTYP62 */
 cmp qword ptr [rbx],rdx
 jne fail
 mov edx,dword ptr [rip+fn161_nf]
 cmp dword ptr [rbx+8],edx
 jne fail
 cmp dword ptr [rbx+12],ecx
 jne fail
 lea rax,[rbx+16]
 mov qword ptr [rip+fn161_returns],rax
 add rax,rdx
 mov qword ptr [rip+fn161_maps],rax
 shl edx,8
 add rax,rdx
 mov qword ptr [rip+fn161_highs],rax
 xor r13d,r13d
 xor r14d,r14d
.Lfn161_decl:
 lea rbx,[r12+r13*8+16]
 movzx eax,word ptr [rbx]
 cmp eax,r14d
 jne fail
 movzx ecx,word ptr [rbx+2]
 dec ecx
 cmp ecx,510
 ja fail
 inc ecx
 add r14d,ecx
 cmp r14d,dword ptr [rip+fn161_nn]
 ja fail
 mov r15d,dword ptr [rbx+4]
 cmp r15d,16
 ja fail
 test r13d,r13d
 jnz .Lfn161_decl_types
 cmp r15d,1
 ja fail
.Lfn161_decl_types:
 mov rdx,qword ptr [rip+fn161_returns]
 movzx eax,byte ptr [rdx+r13]
 dec eax
 cmp eax,3
 ja fail
 mov rdx,qword ptr [rip+fn161_highs]
 cmp byte ptr [rdx+r13],4
 ja fail
 mov eax,r13d
 shl eax,8
 mov rdx,qword ptr [rip+fn161_maps]
 add rdx,rax
 xor ecx,ecx
.Lfn161_decl_map:
 cmp byte ptr [rdx+rcx],4
 ja fail
 cmp ecx,r15d
 jae .Lfn161_decl_map_next
 cmp byte ptr [rdx+rcx],0
 je fail
.Lfn161_decl_map_next:
 inc ecx
 cmp ecx,256
 jb .Lfn161_decl_map
 cmp word ptr [rdx+254],0
 jne fail
 inc r13d
 cmp r13d,dword ptr [rip+fn161_nf]
 jb .Lfn161_decl
 cmp r14d,dword ptr [rip+fn161_nn]
 jne fail
 ret

/* R163: reset only state read before a consumer initializes it. The active
 * body has N nodes; reachability, predecessor rows, cache and canonical records
 * need only their N-sized prefixes. PHI rows are initialized when allocated,
 * before recursive reads can allocate another row. Alias, dominator, virtual
 * register and Machine type grids are initialized by their consumers. */
fn161_extract:
 lea rdi,[rip+fn161_core_begin]
 xor eax,eax
 mov ecx,OFFSET fstart-fn161_core_begin
 rep stosb
 lea rdi,[rip+ssa]
 mov ecx,32
 rep stosb
 mov dword ptr [rip+sd_enabled],eax
 mov r12,qword ptr [rip+fn161_hir]
 mov r13d,dword ptr [rip+fn161_function]
 lea rbx,[r12+r13*8+16]
 movzx r14d,word ptr [rbx]
 movzx r15d,word ptr [rbx+2]
 lea rdi,[rip+reachable]
 mov ecx,r15d
 rep stosb
 lea rdi,[rip+pred]
 mov ecx,r15d
 shl ecx,4
 rep stosd
 lea rdi,[rip+cache]
 mov ecx,r15d
 shl ecx,8
 rep stosd
 lea rdi,[rip+records]
 imul ecx,r15d,24
 rep stosd
 lea rdi,[rip+hir]
 movabs rax,0x323630524948524b /* KRHIR062 */
 mov qword ptr [rdi],rax
 mov dword ptr [rdi+8],1
 mov dword ptr [rdi+12],r15d
 mov word ptr [rdi+16],0
 mov word ptr [rdi+18],r15w
 mov eax,dword ptr [rbx+4]
 mov dword ptr [rdi+20],eax
 mov eax,dword ptr [rip+fn161_ioff]
 lea rsi,[r12+rax]
 lea rsi,[rsi+r14*8]
 add rdi,24
 lea ecx,[r15*8]
 rep movsb
 lea rbx,[rip+hir+24]
 xor ecx,ecx
.Lfn161_rebase:
 mov al,byte ptr [rbx+rcx*8]
 cmp al,7
 je .Lfn161_rebase_branch
 cmp al,8
 jne .Lfn161_rebase_next
.Lfn161_rebase_branch:
 mov eax,dword ptr [rbx+rcx*8+4]
 sub eax,r14d
 jc fail
 cmp eax,r15d
 jae fail
 mov dword ptr [rbx+rcx*8+4],eax
.Lfn161_rebase_next:
 inc ecx
 cmp ecx,r15d
 jb .Lfn161_rebase
 movabs rax,0x323650595448524b
 mov qword ptr [rdi],rax
 mov dword ptr [rdi+8],1
 mov dword ptr [rdi+12],r15d
 add rdi,16
 mov rsi,qword ptr [rip+fn161_returns]
 mov al,byte ptr [rsi+r13]
 stosb
 mov eax,r13d
 shl eax,8
 mov rsi,qword ptr [rip+fn161_maps]
 add rsi,rax
 mov ecx,256
 rep movsb
 mov rsi,qword ptr [rip+fn161_highs]
 mov al,byte ptr [rsi+r13]
 stosb
 lea rax,[rip+hir]
 sub rdi,rax
 mov dword ptr [rip+hir_size],edi
 ret

.ifndef KRU_FUSED_ONEPASS
fn161_hash:
 lea rdi,[rip+fn161_ctx]
 call kru_sha256_init
 lea rdi,[rip+fn161_ctx]
 lea rsi,[rip+ssa]
 mov edx,dword ptr [rip+ssa_size]
 call kru_sha256_update
 test eax,eax
 jz fail
 lea rdi,[rip+fn161_ctx]
 lea rsi,[rip+fn161_digest]
 call kru_sha256_final
 ret
.endif

fn161_append_machine:
 mov r13d,dword ptr [rip+fn161_function]
 mov r14d,dword ptr [rip+fn161_nm]
 mov r15d,dword ptr [rip+nm]
 lea eax,[r14+r15]
 cmp eax,65535
 ja fail_machine_module_capacity
 mov dword ptr [rip+fn161_nm],eax
 lea rdi,[rip+fn161_output]
 lea rbx,[rdi+r13*8+16]
 mov word ptr [rbx],r14w
 mov word ptr [rbx+2],r15w
 mov eax,dword ptr [rip+argc]
 mov dword ptr [rbx+4],eax
 mov eax,dword ptr [rip+fn161_machine_ioff]
 add rdi,rax
 lea rdi,[rdi+r14*8]
 lea rsi,[rip+mach+24]
 xor ecx,ecx
.Lfn161_machine_record:
 mov rax,qword ptr [rsi+rcx*8]
 mov qword ptr [rdi+rcx*8],rax
 cmp al,7
 je .Lfn161_machine_branch
 cmp al,8
 jne .Lfn161_machine_next
.Lfn161_machine_branch:
 shr rax,32
 cmp eax,r15d
 jae fail
 add eax,r14d
 mov dword ptr [rdi+rcx*8+4],eax
.Lfn161_machine_next:
 inc ecx
 cmp ecx,r15d
 jb .Lfn161_machine_record
 /* lower() produces one KRMTYP62 witness:273 bytes plus high tag. */
 lea rsi,[rsi+r15*8]
 movabs rax,0x32365059544d524b
 cmp qword ptr [rsi],rax
 jne fail
 cmp dword ptr [rsi+8],1
 jne fail
 cmp dword ptr [rsi+12],r15d
 jne fail
 add rsi,16
 imul eax,r13d,273
 lea rdi,[rip+fn161_types]
 add rdi,rax
 mov ecx,273
 rep movsb
 mov al,byte ptr [rsi]
 lea rdi,[rip+fn161_machine_highs]
 mov byte ptr [rdi+r13],al
 ret

fn161_finish_machine:
 lea rdi,[rip+fn161_output]
 mov eax,dword ptr [rip+fn161_nm]
 mov dword ptr [rdi+12],eax
 lea rdi,[rdi+rax*8]
 mov eax,dword ptr [rip+fn161_machine_ioff]
 add rdi,rax
 movabs rax,0x32365059544d524b
 mov qword ptr [rdi],rax
 mov ecx,dword ptr [rip+fn161_nf]
 mov dword ptr [rdi+8],ecx
 mov eax,dword ptr [rip+fn161_nm]
 mov dword ptr [rdi+12],eax
 add rdi,16
 imul ecx,ecx,273
 lea rsi,[rip+fn161_types]
 rep movsb
 mov ecx,dword ptr [rip+fn161_nf]
 lea rsi,[rip+fn161_machine_highs]
 rep movsb
 lea rax,[rip+fn161_output]
 sub rdi,rax
 cmp rdi,1048576
 ja fail
 mov dword ptr [rip+fn161_output_size],edi
 ret

.section .bss
.balign 8
fn161_active: .long 0
fn161_replay: .long 0
fn161_nf: .long 0
fn161_nn: .long 0
fn161_function: .long 0
fn161_nm: .long 0
fn161_hir_size: .long 0
fn161_ioff: .long 0
fn161_machine_ioff: .long 0
fn161_prefix: .long 0
fn161_output_size: .long 0
.balign 8
fn161_hir: .quad 0
fn161_returns: .quad 0
fn161_maps: .quad 0
fn161_highs: .quad 0
fn161_claims: .quad 0
fn161_types: .skip 69888 /*256 functions*273 typed Machine bytes*/
fn161_machine_highs: .skip 256
.ifndef KRU_FUSED_ONEPASS
fn161_ctx: .skip 112
fn161_digest: .skip 32
.endif
.balign 16
fn161_output: .skip 1048576
