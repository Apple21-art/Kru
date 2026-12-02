/* First-party baseline x86-64 equal-limb multiplication.
 * SysV: RDI=a, RSI=b, RDX=out, RCX=n. Inputs may alias each other;
 * output is disjoint, checked by public callers. n=0 touches no memory.
 * First row initializes out[0..n]; later rows extend it by one limb.
 * (B-1)^2+2(B-1)=B^2-1 proves the high limb fits64 bits.
 * Four-limb groups amortize control/address work; scalar tails cover all n.
 * No allocation, imported symbol, BMI2/ADX, or output clearing pass.
 */
.intel_syntax noprefix
.text
.macro BASE140_FIRST offset
 mov rax,qword ptr [r9+rcx*8+\offset]
 mul rdi
 add rax,rsi
 adc rdx,0
 mov qword ptr [r10+rcx*8+\offset],rax
 mov rsi,rdx
.endm
.macro BASE140_ADD offset
 mov rax,qword ptr [r9+rcx*8+\offset]
 mul rdi
 add rax,qword ptr [r10+rcx*8+\offset]
 adc rdx,0
 add rax,rsi
 adc rdx,0
 mov qword ptr [r10+rcx*8+\offset],rax
 mov rsi,rdx
.endm
.hidden kru_base140
.globl kru_base140
.type kru_base140,@function
kru_base140:
 /* The general path keeps one compare/branch, like R140. */
 cmp rcx,1
 jbe .Lbase142_tiny
 push rbx
 push rbp
 mov r8,rdi
 mov r9,rsi
 mov r10,rdx
 mov r11,rcx
 mov rbp,rcx
 and rbp,-4
 lea rbx,[rcx-1]
 mov rdi,qword ptr [r8]
 xor esi,esi
 xor ecx,ecx
 test rbp,rbp
 jz .Lbase140_first_tail_check
.Lbase140_first_group:
 BASE140_FIRST 0
 BASE140_FIRST 8
 BASE140_FIRST 16
 BASE140_FIRST 24
 add rcx,4
 cmp rcx,rbp
 jb .Lbase140_first_group
.Lbase140_first_tail_check:
 cmp rcx,r11
 jae .Lbase140_first_done
.Lbase140_first_tail:
 BASE140_FIRST 0
 inc rcx
 cmp rcx,r11
 jb .Lbase140_first_tail
.Lbase140_first_done:
 mov qword ptr [r10+r11*8],rsi
 test rbx,rbx
 jz .Lbase140_done
.Lbase140_row:
 add r8,8
 add r10,8
 mov rdi,qword ptr [r8]
 xor esi,esi
 xor ecx,ecx
 test rbp,rbp
 jz .Lbase140_add_tail_check
.Lbase140_add_group:
 BASE140_ADD 0
 BASE140_ADD 8
 BASE140_ADD 16
 BASE140_ADD 24
 add rcx,4
 cmp rcx,rbp
 jb .Lbase140_add_group
.Lbase140_add_tail_check:
 cmp rcx,r11
 jae .Lbase140_row_done
.Lbase140_add_tail:
 BASE140_ADD 0
 inc rcx
 cmp rcx,r11
 jb .Lbase140_add_tail
.Lbase140_row_done:
 mov qword ptr [r10+r11*8],rsi
 dec rbx
 jnz .Lbase140_row
.Lbase140_done:
 pop rbp
 pop rbx
.Lbase140_empty:
 ret
 /* Flags from CMP survive the branch: CF distinguishes n=0 from n=1.
  * The one-limb product is exactly the unsigned 128-bit RDX:RAX result. */
.Lbase142_tiny:
 jb .Lbase140_empty
 mov rcx,rdx
 mov rax,qword ptr [rdi]
 mul qword ptr [rsi]
 mov qword ptr [rcx],rax
 mov qword ptr [rcx+8],rdx
 ret
.size kru_base140,.-kru_base140
