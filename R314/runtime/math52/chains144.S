/* R144 first-party flag-resident carry chains. Internal SysV helpers.
 * add(dst,src,n) updates dst modulo B^n; sub(dst,a,b,n)=a-b modulo B^n.
 * Full buffer or exact pointer aliases only, as guaranteed by callers.
 * n0 touches nothing. No stack, calls, allocation or optional ISA.
 * LEA/DEC/MOV/JRCXZ preserve CF between unrolled groups and scalar tails.
 */
.intel_syntax noprefix
.text
.hidden kru_add144
.globl kru_add144
.type kru_add144,@function
kru_add144:
 test rdx,rdx
 jz .Ladd144_done
 mov r8,rdx
 shr r8,2
 mov rcx,rdx
 and ecx,3
 test r8,r8
 jz .Ladd144_tail_check
.Ladd144_group:
 mov rax,[rsi]
 adc [rdi],rax
 mov rax,[rsi+8]
 adc [rdi+8],rax
 mov rax,[rsi+16]
 adc [rdi+16],rax
 mov rax,[rsi+24]
 adc [rdi+24],rax
 lea rsi,[rsi+32]
 lea rdi,[rdi+32]
 dec r8
 jnz .Ladd144_group
.Ladd144_tail_check:
 jrcxz .Ladd144_done
.Ladd144_tail:
 mov rax,[rsi]
 adc [rdi],rax
 lea rsi,[rsi+8]
 lea rdi,[rdi+8]
 dec rcx
 jnz .Ladd144_tail
.Ladd144_done:
 ret
.size kru_add144,.-kru_add144
.hidden kru_sub144
.globl kru_sub144
.type kru_sub144,@function
kru_sub144:
 test rcx,rcx
 jz .Lsub144_done
 mov r8,rcx
 shr r8,2
 and ecx,3
 test r8,r8
 jz .Lsub144_tail_check
.Lsub144_group:
 mov rax,[rsi]
 sbb rax,[rdx]
 mov [rdi],rax
 mov rax,[rsi+8]
 sbb rax,[rdx+8]
 mov [rdi+8],rax
 mov rax,[rsi+16]
 sbb rax,[rdx+16]
 mov [rdi+16],rax
 mov rax,[rsi+24]
 sbb rax,[rdx+24]
 mov [rdi+24],rax
 lea rsi,[rsi+32]
 lea rdx,[rdx+32]
 lea rdi,[rdi+32]
 dec r8
 jnz .Lsub144_group
.Lsub144_tail_check:
 jrcxz .Lsub144_done
.Lsub144_tail:
 mov rax,[rsi]
 sbb rax,[rdx]
 mov [rdi],rax
 lea rsi,[rsi+8]
 lea rdx,[rdx+8]
 lea rdi,[rdi+8]
 dec rcx
 jnz .Lsub144_tail
.Lsub144_done:
 ret
.size kru_sub144,.-kru_sub144
.section .note.GNU-stack,"",@progbits
.text
.hidden kru_sum144
.globl kru_sum144
.type kru_sum144,@function
kru_sum144:
 test rcx,rcx
 jz .Lsum144_zero
 mov r8,rcx
 shr r8,2
 and ecx,3
 test r8,r8
 jz .Lsum144_tail_check
.Lsum144_group:
 mov rax,[rsi]
 adc rax,[rdx]
 mov [rdi],rax
 mov rax,[rsi+8]
 adc rax,[rdx+8]
 mov [rdi+8],rax
 mov rax,[rsi+16]
 adc rax,[rdx+16]
 mov [rdi+16],rax
 mov rax,[rsi+24]
 adc rax,[rdx+24]
 mov [rdi+24],rax
 lea rsi,[rsi+32]
 lea rdx,[rdx+32]
 lea rdi,[rdi+32]
 dec r8
 jnz .Lsum144_group
.Lsum144_tail_check:
 jrcxz .Lsum144_result
.Lsum144_tail:
 mov rax,[rsi]
 adc rax,[rdx]
 mov [rdi],rax
 lea rsi,[rsi+8]
 lea rdx,[rdx+8]
 lea rdi,[rdi+8]
 dec rcx
 jnz .Lsum144_tail
.Lsum144_result:
 setc al
 movzx eax,al
 ret
.Lsum144_zero:
 xor eax,eax
 ret
.size kru_sum144,.-kru_sum144
