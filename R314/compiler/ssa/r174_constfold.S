/* R174/R175: production bounded local constant propagation and branch selection.
 * A single forward basic-block fact table drives two independent rewrites:
 *   (1) exact u32/i32 modular arithmetic, bitwise and compare -> CONST;
 *   (2) BRZ with a known scalar predicate -> unconditional JUMP.
 * Both leave the original input evaluations in place; no calls, traps,
 * shifts, div/rem, float bit carriers, memory or aggregate operations fold.
 * Rewrites are record-preserving (no new vregs, PHIs or type metadata).
 * Reset at every edge target/fallthrough, including calls and terminators.
 * All results are verified again by the existing SSA/type validators.
 */
.text
r174_fold_local:
 cmp dword ptr [rip+typed_mode],1
 jne .Lcf_done
 xor r12d,r12d                 /* current function */
.Lcf_function:
 cmp r12d,dword ptr [rip+nf]
 jae .Lcf_done
 lea rsi,[rip+fstart]
 mov r14d,dword ptr [rsi+r12*4]
 lea rsi,[rip+fend]
 mov r15d,dword ptr [rsi+r12*4]
 /* Rebuild per-function leaders: R79's scratch leader map is not global. */
 lea rdi,[rip+ab_barrier]
 xor eax,eax
 mov ecx,64
 rep stosq
 mov r13d,r14d
.Lcf_leader_scan:
 cmp r13d,r15d
 jae .Lcf_begin_scan
 mov eax,r13d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,7
 je .Lcf_target
 cmp ecx,8
 je .Lcf_target
 cmp ecx,5
 je .Lcf_fallthrough
 cmp ecx,6
 je .Lcf_fallthrough
 jmp .Lcf_next_leader
.Lcf_target:
 mov eax,dword ptr [rdx+4]
 lea rsi,[rip+ab_barrier]
 mov byte ptr [rsi+rax],1
.Lcf_fallthrough:
 lea eax,[r13+1]
 cmp eax,r15d
 jae .Lcf_next_leader
 lea rsi,[rip+ab_barrier]
 mov byte ptr [rsi+rax],1
.Lcf_next_leader:
 inc r13d
 jmp .Lcf_leader_scan
.Lcf_begin_scan:
 call r174_reset_local
 mov r13d,r14d
.Lcf_scan:
 cmp r13d,r15d
 jae .Lcf_next_function
 lea rsi,[rip+ab_barrier]
 cmp byte ptr [rsi+r13],0
 je .Lcf_read
 call r174_reset_local
.Lcf_read:
 mov eax,r13d
 call rec
 movzx ecx,byte ptr [rdx]
 cmp ecx,1
 je .Lcf_const
 /* R175: 64-bit arithmetic/compare, only with exact full-width facts. */
 cmp ecx,2
 je .Lcf_wide_binary
 cmp ecx,3
 je .Lcf_wide_binary
 cmp ecx,9
 je .Lcf_wide_binary
 cmp ecx,26
 je .Lcf_wide_binary
 cmp ecx,34
 je .Lcf_wide_binary
 cmp ecx,11
 je .Lcf_mov
 cmp ecx,12                  /* signed less-than i32 */
 je .Lcf_binary
 cmp ecx,14                  /* equality i32 */
 je .Lcf_binary
 cmp ecx,15                  /* modular add32 */
 je .Lcf_binary
 cmp ecx,16                  /* modular sub32 */
 je .Lcf_binary
 cmp ecx,4                   /* modular mul32 */
 je .Lcf_binary
 cmp ecx,19                  /* and32 */
 je .Lcf_binary
 cmp ecx,20                  /* xor32 */
 je .Lcf_binary
 cmp ecx,21                  /* or32 */
 je .Lcf_binary
 cmp ecx,8                   /* BRZ with known scalar condition */
 je .Lcf_branch
 cmp ecx,7
 je .Lcf_advance
 cmp ecx,6
 je .Lcf_advance
 cmp ecx,5
 jne .Lcf_unknown
 /* Never keep facts across a call (even though its GPR writes are typed). */
 call r174_reset_local
 jmp .Lcf_advance
.Lcf_unknown:
 /* Every other non-control HIR opcode defines its byte-1 destination. */
 movzx eax,byte ptr [rdx+1]
 lea rsi,[rip+ab_known]
 mov byte ptr [rsi+rax],0
 jmp .Lcf_advance
.Lcf_const:
 movzx eax,byte ptr [rdx+1]
 mov ecx,dword ptr [rdx+4]
 lea rsi,[rip+r174_values]
 mov dword ptr [rsi+rax*4],ecx
 lea rsi,[rip+ab_known]
 mov byte ptr [rsi+rax],1
 lea rsi,[rip+r175_known64]
 mov byte ptr [rsi+rax],1 /* CONST immediate32 sign-extends */
 jmp .Lcf_advance
.Lcf_mov:
 movzx eax,byte ptr [rdx+1] /* destination */
 movzx ecx,byte ptr [rdx+2] /* source */
 lea rsi,[rip+ab_known]
 cmp byte ptr [rsi+rcx],1
 jne .Lcf_kill_dst
 /* A MOV can be a checked cast: transfer facts only for identical tags. */
 mov rsi,qword ptr [rip+typed_maps]
 mov edi,r12d
 shl edi,8
 add rsi,rdi
 mov dil,byte ptr [rsi+rax]
 cmp dil,byte ptr [rsi+rcx]
 jne .Lcf_kill_dst
 lea rsi,[rip+r174_values]
 mov ecx,dword ptr [rsi+rcx*4]
 mov dword ptr [rsi+rax*4],ecx
 lea rsi,[rip+ab_known]
 mov byte ptr [rsi+rax],1
 /* A MOV is only propagated after exact type agreement. */
 lea rsi,[rip+r175_known64]
 movzx ecx,byte ptr [rdx+2]
 mov cl,byte ptr [rsi+rcx]
 mov byte ptr [rsi+rax],cl
 jmp .Lcf_advance
.Lcf_kill_dst:
 lea rsi,[rip+ab_known]
 mov byte ptr [rsi+rax],0
 lea rsi,[rip+r175_known64]
 mov byte ptr [rsi+rax],0
 jmp .Lcf_advance
.Lcf_binary:
 movzx esi,byte ptr [rdx+2]
 movzx edi,byte ptr [rdx+3]
 lea rbp,[rip+ab_known]
 cmp byte ptr [rbp+rsi],1
 jne .Lcf_kill_binary
 cmp byte ptr [rbp+rdi],1
 jne .Lcf_kill_binary
 lea rbp,[rip+r174_values]
 mov eax,dword ptr [rbp+rsi*4]
 mov ecx,dword ptr [rbp+rdi*4]
 cmp byte ptr [rdx],12
 je .Lcf_lt
 cmp byte ptr [rdx],14
 je .Lcf_eq
 cmp byte ptr [rdx],15
 je .Lcf_add
 cmp byte ptr [rdx],16
 je .Lcf_sub
 cmp byte ptr [rdx],4
 je .Lcf_mul
 cmp byte ptr [rdx],19
 je .Lcf_and
 cmp byte ptr [rdx],20
 je .Lcf_xor
 or eax,ecx
 jmp .Lcf_rewrite
.Lcf_lt:
 cmp eax,ecx
 setl al
 movzx eax,al
 jmp .Lcf_rewrite
.Lcf_eq:
 cmp eax,ecx
 sete al
 movzx eax,al
 jmp .Lcf_rewrite
.Lcf_add:
 add eax,ecx
 jmp .Lcf_rewrite
.Lcf_sub:
 sub eax,ecx
 jmp .Lcf_rewrite
.Lcf_mul:
 /* Opcode 4 is a full 64-bit product in the inherited machine format.
  * The frontend may truncate it with a later ADD32. Do not treat an
  * arbitrary wrapped low word as equivalent to that full-width result.
  * Fold only provably nonnegative operands with an exact small product. */
 cmp eax,0x7fffffff
 ja .Lcf_kill_binary
 cmp ecx,0x7fffffff
 ja .Lcf_kill_binary
 mov esi,eax
 imul rsi,rcx
 cmp rsi,0x7fffffff
 ja .Lcf_kill_binary
 mov eax,esi
 jmp .Lcf_rewrite
.Lcf_and:
 and eax,ecx
 jmp .Lcf_rewrite
.Lcf_xor:
 xor eax,ecx
.Lcf_rewrite:
 /* HIR CONST sign-extends its 32-bit payload to 64 bits, whereas 32-bit
  * arithmetic/logic producers zero-extend. For bit31-set results retain the
  * original operation so later cross-width casts observe identical raw bits.
  * The low-32 fact itself stays valid for 32-bit operations and branches. */
 test eax,0x80000000
 jnz .Lcf_record_unmodified
 /* Do not remove earlier operand computations, including any trapping ones. */
 mov byte ptr [rdx],1
 mov word ptr [rdx+2],0
 mov dword ptr [rdx+4],eax
.Lcf_record_unmodified:
 movzx ecx,byte ptr [rdx+1]
 mov dword ptr [rbp+rcx*4],eax
 lea rbp,[rip+ab_known]
 mov byte ptr [rbp+rcx],1
 lea rbp,[rip+r175_known64]
 mov byte ptr [rbp+rcx],0 /* only low 32 bits proved otherwise */
 test eax,0x80000000
 jnz .Lcf_advance
 /* After a successful CONST rewrite, all 64 bits equal this value. */
 mov byte ptr [rbp+rcx],1
 jmp .Lcf_advance
.Lcf_kill_binary:
 movzx eax,byte ptr [rdx+1]
 jmp .Lcf_kill_dst
/* R175: exact full-word facts are distinct from 32-bit residues.
 * A 32-bit overflowing producer can retain a valid low-32 fact while its
 * full 64-bit result is not represented by sign extension. Never consume
 * that residue here. All admitted wide source tags are i64/u64. */
.Lcf_wide_binary:
 movzx esi,byte ptr [rdx+2]
 movzx edi,byte ptr [rdx+3]
 lea rbp,[rip+r175_known64]
 cmp byte ptr [rbp+rsi],1
 jne .Lcf_kill_binary
 cmp byte ptr [rbp+rdi],1
 jne .Lcf_kill_binary
 mov rbp,qword ptr [rip+typed_maps]
 mov ecx,r12d
 shl ecx,8
 add rbp,rcx
 movzx ecx,byte ptr [rbp+rsi]
 cmp ecx,2
 je .Lcf_wide_tag_ok
 cmp ecx,3
 jne .Lcf_kill_binary
.Lcf_wide_tag_ok:
 cmp byte ptr [rbp+rdi],cl
 jne .Lcf_kill_binary
 cmp byte ptr [rdx],26
 jne .Lcf_wide_unsigned_shape
 cmp ecx,2 /* signed i64 less-than only */
 jne .Lcf_kill_binary
.Lcf_wide_unsigned_shape:
 cmp byte ptr [rdx],34
 jne .Lcf_wide_compute
 cmp ecx,3 /* only u64; u32 uses a different value model */
 jne .Lcf_kill_binary
.Lcf_wide_compute:
 lea rbp,[rip+r174_values]
 movsxd rax,dword ptr [rbp+rsi*4]
 movsxd rcx,dword ptr [rbp+rdi*4]
 cmp byte ptr [rdx],2
 je .Lcf_wide_add
 cmp byte ptr [rdx],3
 je .Lcf_wide_sub
 cmp byte ptr [rdx],9
 je .Lcf_wide_eq
 cmp byte ptr [rdx],26
 je .Lcf_wide_lt
 /* unsigned u64 less-than compares the full two's-complement bit pattern */
 cmp rax,rcx
 setb al
 movzx eax,al
 jmp .Lcf_rewrite
.Lcf_wide_lt:
 cmp rax,rcx
 setl al
 movzx eax,al
 jmp .Lcf_rewrite
.Lcf_wide_eq:
 cmp rax,rcx
 sete al
 movzx eax,al
 jmp .Lcf_rewrite
.Lcf_wide_add:
 add rax,rcx
 jmp .Lcf_wide_materialize
.Lcf_wide_sub:
 sub rax,rcx
.Lcf_wide_materialize:
 /* A HIR CONST can represent this exact nonnegative range without
  * changing sign extension or relying on a later truncation. */
 test rax,rax
 js .Lcf_kill_binary
 cmp rax,0x7fffffff
 ja .Lcf_kill_binary
 jmp .Lcf_rewrite
.Lcf_branch:
 movzx eax,byte ptr [rdx+2]
 lea rsi,[rip+ab_known]
 cmp byte ptr [rsi+rax],1
 jne .Lcf_advance
 lea rsi,[rip+r174_values]
 cmp dword ptr [rsi+rax*4],0
 je .Lcf_taken
 /* Nonzero: keep source evaluation, jump to original fallthrough. */
 lea eax,[r13+1]
 mov dword ptr [rdx+4],eax
.Lcf_taken:
 mov byte ptr [rdx],7
 mov byte ptr [rdx+1],0
 mov word ptr [rdx+2],0
.Lcf_advance:
 inc r13d
 jmp .Lcf_scan
.Lcf_next_function:
 inc r12d
 jmp .Lcf_function
.Lcf_done:
 ret

r174_reset_local:
 lea rdi,[rip+ab_known]
 xor eax,eax
 mov ecx,64 /* both 256-byte fact maps share a contiguous region */
 rep stosq
 ret
