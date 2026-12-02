/* R90: snapshot-scoped SSA def-use index on validated canonical KRSSA059.
 * Independent optional output. No optimization or compiler wire ABI changes.
 * All memory is static, counted and capacity-checked. No host runtime.
 * KRUGR090 v1: 40-byte header, 12-byte value records, 12-byte use records.
 * Value: id(u32), snapshot_generation(u32=1), uses(u32).
 * Use: user_site(u32), referenced_value(u32), operand_slot(u32).
 * A site is an SSA instruction index+1 or PHI ID; PHI slots are CFG predecessor
 * indices plus 0x10000. A snapshot identity is FNV1a64 over canonical SSA.
 */
.text
/* edi = value ID. Returns no value, rejects duplicates and illegal values. */
sg_register:
 cmp edi,4096
 jae fail
 test edi,edi
 jz fail
 lea rax,[rip+sg_valid]
 cmp byte ptr [rax+rdi],0
 jne fail
 mov byte ptr [rax+rdi],1
 mov eax,dword ptr [rip+sg_nvalues]
 cmp eax,4096
 jae fail
 imul ecx,eax,12
 lea rax,[rip+sg_values]
 add rax,rcx
 mov dword ptr [rax],edi
 mov ecx,1
 cmp dword ptr [rip+st_enabled],1
 jne .Lsg_reg_generation
 cmp dword ptr [rip+sc_merges],0
 je .Lsg_reg_generation
 inc ecx
.Lsg_reg_generation:
 mov dword ptr [rax+4],ecx
 mov dword ptr [rax+8],0
 inc dword ptr [rip+sg_nvalues]
 ret

/* edi = producer value, esi = user site, edx = slot. Exact canonical SSA
 * input was verified by verify()/verify_typed_phis() before invocation. */
sg_use:
 push rbx
 push r8
 mov ebx,edx
 mov r8d,esi
 mov eax,edi
 cmp eax,4096
 jae fail
 test eax,eax
 jz fail
 call resolve
 cmp eax,4096
 jae fail
 lea rdx,[rip+sg_valid]
 cmp byte ptr [rdx+rax],1
 jne fail
 lea rdx,[rip+sg_counts]
 cmp dword ptr [rdx+rax*4],0xffffffff
 je fail
 inc dword ptr [rdx+rax*4]
 mov edx,dword ptr [rip+sg_nedges]
 /* Also ensures the result including header and value table is under 1 MiB. */
 cmp edx,81920
 jae fail
 imul ecx,edx,12
 lea rdx,[rip+ssa]
 add rdx,rcx
 mov dword ptr [rdx],r8d
 mov dword ptr [rdx+4],eax
 mov dword ptr [rdx+8],ebx
 inc dword ptr [rip+sg_nedges]
 pop r8
 pop rbx
 ret

sg_build:
 /* Once the canonical SSA has been compared against the supplied input,
  * we can reuse its 1 MiB buffer for use edges and the input buffer for
  * the completed graph. Hash the SSA *before* reusing either buffer.
  * This saves 2 MiB of reserved BSS versus separate graph buffers. */
 movabs rax,0xcbf29ce484222325
 lea rsi,[rip+ssa]
 mov ecx,dword ptr [rip+ssa_size]
 movabs r10,0x100000001b3
.Lsg_hash:
 test ecx,ecx
 jz .Lsg_hashed
 movzx edx,byte ptr [rsi]
 xor rax,rdx
 imul rax,r10
 inc rsi
 dec ecx
 jmp .Lsg_hash
.Lsg_hashed:
 mov qword ptr [rip+sg_hash],rax
 /* All scratch state starts zero in a fresh process (or fused stage reset). */
 mov dword ptr [rip+sg_nvalues],0
 mov dword ptr [rip+sg_nedges],0
 lea rdi,[rip+sg_valid]
 xor eax,eax
 mov ecx,4096
 rep stosb
 lea rdi,[rip+sg_counts]
 xor eax,eax
 mov ecx,4096
 rep stosd
 /* Register reachable SSA producer identities. */
 xor r13d,r13d
.Lsg_defs:
 cmp r13d,dword ptr [rip+nn]
 jae .Lsg_params_begin
 imul eax,r13d,96
 lea r14,[rip+records]
 add r14,rax
 cmp dword ptr [r14+4],0
 je .Lsg_defs_next
 cmp dword ptr [r14+8],0
 je .Lsg_defs_next
 cmp dword ptr [rip+st_enabled],1
 jne .Lsg_def_register
 lea rdx,[rip+sc_plan]
 cmp dword ptr [rdx+r13*4+4],0
 jne .Lsg_defs_next  /* a replaced definition is now a tombstone */
.Lsg_def_register:
 lea edi,[r13+1]
 call sg_register
.Lsg_defs_next:
 inc r13d
 jmp .Lsg_defs
.Lsg_params_begin:
 xor r13d,r13d
.Lsg_fn:
 cmp r13d,dword ptr [rip+nf]
 jae .Lsg_phi_defs
 xor r12d,r12d
.Lsg_param:
 lea rdx,[rip+argc]
 cmp r12d,dword ptr [rdx+r13*4]
 jae .Lsg_next_fn
 mov edi,r13d
 shl edi,4
 add edi,r12d
 add edi,1024
 call sg_register
 inc r12d
 jmp .Lsg_param
.Lsg_next_fn:
 inc r13d
 jmp .Lsg_fn
.Lsg_phi_defs:
 xor r13d,r13d
.Lsg_pd:
 cmp r13d,dword ptr [rip+np]
 jae .Lsg_insn_uses
 lea eax,[r13+2048]
 call resolve
 lea edx,[r13+2048]
 cmp eax,edx
 jne .Lsg_pd_next
 mov edi,eax
 call sg_register
.Lsg_pd_next:
 inc r13d
 jmp .Lsg_pd
 /* Collect every verified instruction operand as a reverse-use edge. */
.Lsg_insn_uses:
 xor r13d,r13d
.Lsg_insn_loop:
 cmp r13d,dword ptr [rip+nn]
 jae .Lsg_phi_uses
 imul eax,r13d,96
 lea r14,[rip+records]
 add r14,rax
 mov r15d,dword ptr [r14+4]
 cmp dword ptr [rip+st_enabled],1
 jne .Lsg_live_insn
 lea rdx,[rip+sc_plan]
 cmp dword ptr [rdx+r13*4+4],0
 jne .Lsg_insn_next
.Lsg_live_insn:
 test r15d,r15d
 jz .Lsg_insn_next
 cmp r15d,1
 je .Lsg_insn_next
 cmp r15d,24
 je .Lsg_insn_next
 cmp r15d,7
 je .Lsg_insn_next
 cmp r15d,5
 je .Lsg_call
 mov edi,dword ptr [r14+12]
 lea esi,[r13+1]
 xor edx,edx
 call sg_use
 cmp r15d,6
 je .Lsg_insn_next
 cmp r15d,8
 je .Lsg_insn_next
 cmp r15d,11
 je .Lsg_insn_next
 mov edi,dword ptr [r14+16]
 lea esi,[r13+1]
 mov edx,1
 call sg_use
 jmp .Lsg_insn_next
.Lsg_call:
 xor r12d,r12d
.Lsg_call_arg:
 cmp r12d,dword ptr [r14+24]
 jae .Lsg_insn_next
 mov edi,dword ptr [r14+r12*4+32]
 lea esi,[r13+1]
 mov edx,r12d
 call sg_use
 inc r12d
 jmp .Lsg_call_arg
.Lsg_insn_next:
 inc r13d
 jmp .Lsg_insn_loop
.Lsg_phi_uses:
 xor r13d,r13d
.Lsg_phi_loop:
 cmp r13d,dword ptr [rip+np]
 jae .Lsg_publish
 lea eax,[r13+2048]
 call resolve
 lea edx,[r13+2048]
 cmp eax,edx
 jne .Lsg_next_phi
 xor r12d,r12d
.Lsg_phi_pred:
 cmp r12d,512
 jae .Lsg_next_phi
 mov eax,r13d
 shl eax,9
 add eax,r12d
 lea rdx,[rip+pval]
 mov edi,dword ptr [rdx+rax*4]
 test edi,edi
 jz .Lsg_next_pred
 lea esi,[r13+2048]
 lea edx,[r12+65536]
 call sg_use
.Lsg_next_pred:
 inc r12d
 jmp .Lsg_phi_pred
.Lsg_next_phi:
 inc r13d
 jmp .Lsg_phi_loop
/* R92: on transaction mode write versioned graph + atomic replacement journal.
 * R90 wire bytes remain untouched unless --experimental-ssa-txn-graph.
 * Every written handle is (value_id, generation). A rewritten graph advances
 * the snapshot generation, so old handles may not silently be reused.
 * This is a bounded two-generation *snapshot*, not a persistent arena. */
.Lsg_publish:
 mov eax,dword ptr [rip+sg_nvalues]
 imul eax,eax,12
 mov edx,dword ptr [rip+sg_nedges]
 imul edx,edx,12
 lea ecx,[rax+rdx+40]
 cmp dword ptr [rip+st_enabled],1
 jne .Lsg_extent_done
 add ecx,24  /* expanded header 64 bytes instead of 40 */
 mov eax,dword ptr [rip+sc_merges]
 imul eax,eax,16
 add ecx,eax
.Lsg_extent_done:
 cmp ecx,1048576
 ja fail
 mov dword ptr [rip+sg_outsize],ecx
 lea rdi,[rip+input]
 movabs rax,0x303930524755524b /* KRUGR090 */
 cmp dword ptr [rip+st_enabled],1
 jne .Lsg_header_magic
 movabs rax,0x323930524755524b /* KRUGR092 */
.Lsg_header_magic:
 mov qword ptr [rdi],rax
 mov eax,1
 cmp dword ptr [rip+st_enabled],1
 jne .Lsg_header_version
 inc eax
.Lsg_header_version:
 mov dword ptr [rdi+8],eax
 mov eax,dword ptr [rip+sg_nvalues]
 mov dword ptr [rdi+12],eax
 mov eax,dword ptr [rip+sg_nedges]
 mov dword ptr [rdi+16],eax
 mov eax,dword ptr [rip+np]
 mov dword ptr [rdi+20],eax
 mov rax,qword ptr [rip+sg_hash]
 mov qword ptr [rdi+24],rax
 mov eax,dword ptr [rip+sg_outsize]
 mov dword ptr [rdi+32],eax
 mov dword ptr [rdi+36],0
 cmp dword ptr [rip+st_enabled],1
 jne .Lsg_header_done
 mov eax,dword ptr [rip+sc_merges]
 mov dword ptr [rdi+36],eax
 mov dword ptr [rdi+40],1      /* base generation */
 mov eax,1
 cmp dword ptr [rip+sc_merges],0
 je .Lsg_after_gen
 inc eax
.Lsg_after_gen:
 mov dword ptr [rdi+44],eax
 mov eax,dword ptr [rip+sg_nvalues]
 add eax,dword ptr [rip+sg_nedges]
 imul eax,eax,12
 add eax,64
 mov dword ptr [rdi+48],eax  /* journal byte offset */
 mov dword ptr [rdi+52],1    /* verified CSE transaction */
 mov qword ptr [rdi+56],0
 add rdi,24
.Lsg_header_done:
 add rdi,40
 xor r13d,r13d
.Lsg_emit_nodes:
 cmp r13d,dword ptr [rip+sg_nvalues]
 jae .Lsg_emit_edges
 imul eax,r13d,12
 lea rdx,[rip+sg_values]
 add rdx,rax
 mov eax,dword ptr [rdx]
 mov ecx,dword ptr [rdx+4]
 mov dword ptr [rdi],eax
 mov dword ptr [rdi+4],ecx
 lea rsi,[rip+sg_counts]
 mov eax,dword ptr [rsi+rax*4]
 mov dword ptr [rdi+8],eax
 add rdi,12
 inc r13d
 jmp .Lsg_emit_nodes
.Lsg_emit_edges:
 lea rsi,[rip+ssa]
 mov ecx,dword ptr [rip+sg_nedges]
 imul ecx,ecx,12
 rep movsb
 cmp dword ptr [rip+st_enabled],1
 jne .Lsg_end_publish
 xor r13d,r13d
.Lsg_emit_journal:
 cmp r13d,dword ptr [rip+nn]
 jae .Lsg_end_publish
 lea rdx,[rip+sc_plan]
 mov eax,dword ptr [rdx+r13*4+4]
 test eax,eax
 jz .Lsg_journal_next
 /* Resolve the final replacement target so transitive aliases are explicit. */
 push rdi
 mov edi,eax
 call resolve
 mov edx,eax
 pop rdi
 lea eax,[r13+1]
 mov dword ptr [rdi],eax  /* old ID */
 mov dword ptr [rdi+4],edx /* resolved new ID */
 mov dword ptr [rdi+8],1
 mov dword ptr [rdi+12],2
 add rdi,16
.Lsg_journal_next:
 inc r13d
 jmp .Lsg_emit_journal
.Lsg_end_publish:
 lea rax,[rip+input]
 sub rdi,rax
 cmp edi,dword ptr [rip+sg_outsize]
 jne fail
 ret
