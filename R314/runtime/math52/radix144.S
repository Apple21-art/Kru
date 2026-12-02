/* R144 internal exact near-radix product. SysV a,b,out,n.
 * Return1 iff consumed a shape R-c, R=B^n and 1<=c<B, n>=2.
 * Return0 without output writes otherwise. Caller validates spans/aliases.
 * (R-c)*b = R*b - c*b. Low part is -c*b modR; high is b-ceil(c*b/R).
 * Baseline ISA, leaf, no scratch/stack/frame/allocation or imported calls.
 */
.intel_syntax noprefix
.text
.hidden kru_radix144
.globl kru_radix144
.type kru_radix144,@function
kru_radix144:
 cmp rcx,2
 jb .Lradix144_no
 mov r10,rdx
 mov r11,rcx
 mov r8,rdi
 mov r9,rsi
 mov rax,[r8]
 neg rax
 jz .Lradix144_try_b
 mov edx,1
.Lradix144_scan_a:
 cmp qword ptr [r8+rdx*8],-1
 jne .Lradix144_try_b
 inc rdx
 cmp rdx,r11
 jb .Lradix144_scan_a
 jmp .Lradix144_found
.Lradix144_try_b:
 mov r8,rsi
 mov r9,rdi
 mov rax,[r8]
 neg rax
 jz .Lradix144_no
 mov edx,1
.Lradix144_scan_b:
 cmp qword ptr [r8+rdx*8],-1
 jne .Lradix144_no
 inc rdx
 cmp rdx,r11
 jb .Lradix144_scan_b
.Lradix144_found:
 mov rdi,rax
 mov rsi,r9
 xor ecx,ecx
 cmp rdi,1
 je .Lradix144_one
 /* Store a negative mathematical carry moduloB. For d=B-c,
  * b_i*d - b_i*B - q = -c*b_i-q. Once a nonzero limb appears,
  * the carry is strictly negative, so its high extension is always -1,
  * even when the stored64-bit bit pattern has its sign bit clear. */
 neg rdi
.Lradix144_prefix_zero:
 mov rax,[rsi+rcx*8]
 test rax,rax
 jnz .Lradix144_first_negative
 mov qword ptr [r10+rcx*8],0
 inc rcx
 cmp rcx,r11
 jb .Lradix144_prefix_zero
 xor r9d,r9d
 jmp .Lradix144_high_start
.Lradix144_first_negative:
 mov r8,rax
 mul rdi
 sub rdx,r8
 mov r9,rdx
 mov [r10+rcx*8],rax
 inc rcx
 cmp rcx,r11
 jae .Lradix144_negative_done
.Lradix144_low:
 mov rax,[rsi+rcx*8]
 mov r8,rax
 mul rdi
 sub rdx,r8
 add rax,r9
 adc rdx,-1
 mov r9,rdx
 mov [r10+rcx*8],rax
 inc rcx
 cmp rcx,r11
 jb .Lradix144_low
.Lradix144_negative_done:
 neg r9
 jmp .Lradix144_high_start
 /* c=1 needs no multiplication: negate until the first nonzero limb,
  * then the remaining low limbs are plain bitwise complements. */
.Lradix144_one:
 mov rax,[rsi+rcx*8]
 neg rax
 mov [r10+rcx*8],rax
 inc rcx
 test rax,rax
 jnz .Lradix144_complements
 cmp rcx,r11
 jb .Lradix144_one
 xor r9d,r9d
 jmp .Lradix144_high_start
.Lradix144_complements:
 mov r9d,1
 mov r8,r11
 sub r8,rcx
.Lradix144_not_group:
 cmp r8,4
 jb .Lradix144_not_tail_check
 mov rax,[rsi+rcx*8]
 not rax
 mov [r10+rcx*8],rax
 mov rax,[rsi+rcx*8+8]
 not rax
 mov [r10+rcx*8+8],rax
 mov rax,[rsi+rcx*8+16]
 not rax
 mov [r10+rcx*8+16],rax
 mov rax,[rsi+rcx*8+24]
 not rax
 mov [r10+rcx*8+24],rax
 add rcx,4
 sub r8,4
 jmp .Lradix144_not_group
.Lradix144_not_tail_check:
 test r8,r8
 jz .Lradix144_high_start
.Lradix144_not_tail:
 mov rax,[rsi+rcx*8]
 not rax
 mov [r10+rcx*8],rax
 inc rcx
 dec r8
 jnz .Lradix144_not_tail
.Lradix144_high_start:
 lea rdi,[r10+r11*8]
 mov rcx,r11
 mov rax,[rsi]
 sub rax,r9
 mov [rdi],rax
 lea rsi,[rsi+8]
 lea rdi,[rdi+8]
 dec rcx
 jnc .Lradix144_copy
 jrcxz .Lradix144_done
.Lradix144_high:
 mov rax,[rsi]
 sbb rax,0
 mov [rdi],rax
 lea rsi,[rsi+8]
 lea rdi,[rdi+8]
 dec rcx
 jnc .Lradix144_copy
 jrcxz .Lradix144_done
 jmp .Lradix144_high
.Lradix144_copy:
 rep movsq
.Lradix144_done:
 mov eax,1
 ret
.Lradix144_no:
 xor eax,eax
 ret
.size kru_radix144,.-kru_radix144
.section .note.GNU-stack,"",@progbits
