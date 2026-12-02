/* Optional BMI2+ADX u[n+1] -= q*v[n], returning outgoing borrow.
 * Complement addition keeps two independent carry bits live. For each limb,
 * ~result = ~u + product_lo + previous_product_hi + CF + OF (mod B).
 * The next carry is product_hi+CF+OF <= q, so the final merge cannot wrap.
 * MOV/NOT/MULX/LEA/JRCXZ/JMP preserve BOTH flags; no DEC in the live chain.
 * Caller must check CPUID BMI2 AND ADX. No stack, calls or callee saves.
 */
.intel_syntax noprefix
.text
.macro SUBMUL157 offset
 mov r11,QWORD PTR [rdi+\offset]
 not r11
 mulx r9,rax,QWORD PTR [rsi+\offset]
 adcx r11,rax
 adox r11,r10
 not r11
 mov QWORD PTR [rdi+\offset],r11
 mov r10,r9
.endm
.globl kru_submul157_adx
.hidden kru_submul157_adx
.type kru_submul157_adx,@function
kru_submul157_adx:
 test rdx,rdx
 jz .L157_empty
 mov rax,rcx
 mov r8,rdx
 mov rcx,rdx
 shr rcx,2
 and r8d,3
 mov rdx,rax
 xor r10d,r10d
 jrcxz .L157_no_bulk
 jmp .L157_bulk
.L157_no_bulk:
 jmp .L157_tail
.L157_bulk:
 SUBMUL157 0
 SUBMUL157 8
 SUBMUL157 16
 SUBMUL157 24
 lea rdi,[rdi+32]
 lea rsi,[rsi+32]
 lea rcx,[rcx-1]
 jrcxz .L157_tail
 jmp .L157_bulk
.L157_tail:
 mov rcx,r8
 jrcxz .L157_finish
.L157_one:
 SUBMUL157 0
 lea rdi,[rdi+8]
 lea rsi,[rsi+8]
 lea rcx,[rcx-1]
 jrcxz .L157_finish
 jmp .L157_one
.L157_finish:
 mov eax,0
 adcx r10,rax
 adox r10,rax
 sub QWORD PTR [rdi],r10
 setc al
 movzx eax,al
 ret
.L157_empty:
 xor eax,eax
 ret
.size kru_submul157_adx,.-kru_submul157_adx
.section .note.GNU-stack,"",@progbits
