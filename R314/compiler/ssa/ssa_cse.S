/* R91: conservative SSA value replacement on canonical, verified KRSSA059.
 * The candidate equality proof requires an identical opcode, typed result,
 * canonical SSA operands and strict CFG dominance. Only R89's classified
 * pure/nontrapping binary producers participate; constants, casts, calls,
 * effects, traps, PHIs and different expressions are NEVER merged.
 * Stage alias modifications in sc_plan and publish only once all checks
 * succeed. Then rerun dominance/type verification and demand lowering.
 * The canonical source SSA buffer is not mutated, and no output is emitted
 * until fully verified Machine IR is available. This is an opt-in bounded
 * same-SSA-snapshot transaction, NOT a growable stable-ID graph.
 */
.text
sc_rewrite:
 cmp dword ptr [rip+typed_mode],1
 jne fail
 lea rdi,[rip+sc_plan]
 xor eax,eax
 mov ecx,4096
 rep stosd
 mov dword ptr [rip+sc_merges],0
 xor r13d,r13d                /* later instruction, zero-based */
.Lsc_late:
 cmp r13d,dword ptr [rip+nn]
 jae .Lsc_commit
 imul eax,r13d,96
 lea r14,[rip+records]
 add r14,rax
 mov r15d,dword ptr [r14+4]
 cmp dword ptr [r14+8],0
 je .Lsc_next
 cmp r15d,2
 jb .Lsc_next
 cmp r15d,11                /* MOV may perform a checked cast */
 je .Lsc_next
 cmp r15d,24
 je .Lsc_next
 call sd_is_pure
 test eax,eax
 jz .Lsc_next
 xor r12d,r12d                /* earlier instruction */
.Lsc_prior:
 cmp r12d,r13d
 jae .Lsc_next
 imul eax,r12d,96
 lea r8,[rip+records]
 add r8,rax
 cmp dword ptr [r8+8],0
 je .Lsc_prior_next
 cmp dword ptr [r8+4],r15d
 jne .Lsc_prior_next
 mov eax,dword ptr [r8+12]
 cmp eax,dword ptr [r14+12]
 jne .Lsc_prior_next
 mov eax,dword ptr [r8+16]
 cmp eax,dword ptr [r14+16]
 jne .Lsc_prior_next
 lea rdx,[rip+owner]
 mov al,byte ptr [rdx+r12]
 cmp al,byte ptr [rdx+r13]
 jne .Lsc_prior_next
 /* CFG dominance already computed and independently verified. */
 mov eax,r13d
 shl eax,6
 lea rdx,[rip+dom]
 add rdx,rax
 bt dword ptr [rdx],r12d
 jnc .Lsc_prior_next
 /* Type witness comparison is mandatory, even with identical ops. */
 lea eax,[r13+1]
 call ssa_type_of_value
 mov r9d,eax
 lea eax,[r12+1]
 call ssa_type_of_value
 cmp eax,r9d
 jne .Lsc_prior_next
 /* The plan is not visible to resolve(), verification or lowering yet. */
 lea rdx,[rip+sc_plan]
 lea eax,[r12+1]
 mov dword ptr [rdx+r13*4+4],eax
 inc dword ptr [rip+sc_merges]
 jmp .Lsc_next
.Lsc_prior_next:
 inc r12d
 jmp .Lsc_prior
.Lsc_next:
 inc r13d
 jmp .Lsc_late
.Lsc_commit:
 xor ecx,ecx
.Lsc_apply:
 cmp ecx,dword ptr [rip+nn]
 jae .Lsc_verify
 lea rdx,[rip+sc_plan]
 mov eax,dword ptr [rdx+rcx*4+4]
 test eax,eax
 jz .Lsc_apply_next
 lea rdx,[rip+alias]
 mov dword ptr [rdx+rcx*4+4],eax
.Lsc_apply_next:
 inc ecx
 jmp .Lsc_apply
.Lsc_verify:
 call verify
 call verify_typed_phis
 /* Only canonical, non-effecting SSA uses can have been changed.
  * After this point downstream lowering resolves aliases, and demand
  * analysis elides the now-unused redundant pure producer. */
 ret
