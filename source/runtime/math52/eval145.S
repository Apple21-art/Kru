/* First-party baseline x86-64 polynomial evaluator. No host/runtime imports.
 * int kru_eval3_145(a,n,k,out,point), point in {-1,1,2}, 2k<=n<=3k.
 * a contains n limbs; out contains k+2 disjoint limbs; k>0.
 * Writes abs(a0 + point*a1 + point^2*a2), returns its sign.
 * Three callee-saved words (24 B), no heap, no optional ISA, no calls.
 */
.intel_syntax noprefix
.text
.hidden kru_eval3_145
.global kru_eval3_145
.type kru_eval3_145,@function
.macro KRU145_STEP mode, upper
 .if \mode == 2
  .if \upper
   mov rax,qword ptr [r10]
   mov rdx,rax
   shr rdx,62
   shl rax,2
  .else
   xor eax,eax
   xor edx,edx
  .endif
  mov rsi,qword ptr [r9]
  add rax,rsi
  adc rdx,0
  add rax,rsi
  adc rdx,0
  add rax,qword ptr [rdi]
  adc rdx,0
  add rax,r8
  adc rdx,0
 .elseif \mode == 1
  mov rax,qword ptr [rdi]
  xor edx,edx
  add rax,qword ptr [r9]
  adc rdx,0
  .if \upper
   add rax,qword ptr [r10]
   adc rdx,0
  .endif
  add rax,r8
  adc rdx,0
 .else
  mov rax,r8
  mov rdx,r8
  sar rdx,63
  add rax,qword ptr [rdi]
  adc rdx,0
  .if \upper
   add rax,qword ptr [r10]
   adc rdx,0
  .endif
  sub rax,qword ptr [r9]
  sbb rdx,0
 .endif
 mov qword ptr [rcx],rax
 mov r8,rdx
 add rdi,8
 add r9,8
 add r10,8
 add rcx,8
.endm
.macro KRU145_BODY mode
 xor r8d,r8d
 mov r11,r14
 test r11,r11
 jz .L145_tail\@
.L145_common\@:
 KRU145_STEP \mode,1
 dec r11
 jnz .L145_common\@
.L145_tail\@:
 mov r11,r13
 sub r11,r14
 jz .L145_padding\@
.L145_short\@:
 KRU145_STEP \mode,0
 dec r11
 jnz .L145_short\@
.L145_padding\@:
 mov qword ptr [rcx],r8
 xor edx,edx
 .if \mode == -1
  mov rdx,r8
  sar rdx,63
 .endif
 mov qword ptr [rcx+8],rdx
 .if \mode == -1
  test rdx,rdx
  jz .L145_positive
  mov rcx,r13
  add rcx,2
  stc
.L145_negate:
  mov rax,qword ptr [r12]
  not rax
  adc rax,0
  mov qword ptr [r12],rax
  lea r12,[r12+8]
  dec rcx
  jnz .L145_negate
  mov eax,1
  jmp .L145_done
 .else
  jmp .L145_positive
 .endif
.endm
kru_eval3_145:
 push r12
 push r13
 push r14
 mov r12,rcx
 mov r13,rdx
 lea r9,[rdi+rdx*8]
 lea r10,[r9+rdx*8]
 mov r14,rsi
 sub r14,rdx
 sub r14,rdx
 cmp r8d,-1
 je .L145_minus
 cmp r8d,1
 je .L145_one
 KRU145_BODY 2
.L145_one:
 KRU145_BODY 1
.L145_minus:
 KRU145_BODY -1
.L145_positive:
 xor eax,eax
.L145_done:
 pop r14
 pop r13
 pop r12
 ret
.size kru_eval3_145,.-kru_eval3_145
.purgem KRU145_BODY
.purgem KRU145_STEP
