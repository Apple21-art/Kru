/* Kru R50 multi-precision limb core. First-party x86-64 SysV ABI.
 * Exact integer arithmetic in little-endian uint64 limbs; no runtime
 * dependency, allocation, syscalls, or hardware-specific instruction beyond
 * baseline AMD64. Checked spans, strict non-overlap of each destination.
 */
.intel_syntax noprefix
.section .text

/* Macro: validate binary source arrays and a separate destination. 
 * rdi=a, rsi=b, rdx=out, rcx=n; \factor=1 for n words, 2 for 2n words.
 * Unchanged argument registers on success. Return -1 for invalid span,
 * -2 for alias. Zero count succeeds and returns 0 without dereference.
 */
.macro check3 factor
 test rcx,rcx
 jz .Lzero\@
 mov r8,rcx
 shr r8, 61
 .if \factor == 2
  mov r8,rcx
  shr r8,60
 .endif
 jnz .Linvalid\@
 test rdi,rdi
 jz .Linvalid\@
 test rsi,rsi
 jz .Linvalid\@
 test rdx,rdx
 jz .Linvalid\@
 mov r8,rcx
 shl r8,3
 mov r9,r8
 .if \factor == 2
  shl r9,1
 .endif
 mov r10,rdi
 add r10,r8
 jc .Linvalid\@
 mov r11,rsi
 add r11,r8
 jc .Linvalid\@
 mov rax,rdx
 add rax,r9
 jc .Linvalid\@
 /* Intersection of [dst,dst+r9) and [a,a+r8) */
 cmp rdx,r10
 jae .Lchecked_a\@
 cmp rdi,rax
 jb .Lalias\@
.Lchecked_a\@:
 cmp rdx,r11
 jae .Lpass\@
 cmp rsi,rax
 jb .Lalias\@
.Lpass\@:
 jmp .Lvalid\@
.Lalias\@:
 mov eax,-2
 ret
.Linvalid\@:
 mov eax,-1
 ret
.Lzero\@:
 xor eax,eax
 ret
.Lvalid\@:
.endm

/* add(a,b,out,n): carry 0/1, errors -1/-2. */
.globl kru_mp50_add
.type kru_mp50_add,@function
kru_mp50_add:
 check3 1
 clc
.Ladd_loop:
 mov rax,[rdi]
 adc rax,[rsi]
 mov [rdx],rax
 lea rdi,[rdi+8]
 lea rsi,[rsi+8]
 lea rdx,[rdx+8]
 dec rcx                 /* dec preserves carry flag */
 jnz .Ladd_loop
 setc al
 movzx eax,al
 ret
.size kru_mp50_add,.-kru_mp50_add

/* sub(a,b,out,n): borrow 0/1, errors -1/-2. */
.globl kru_mp50_sub
.type kru_mp50_sub,@function
kru_mp50_sub:
 check3 1
 clc
.Lsub_loop:
 mov rax,[rdi]
 sbb rax,[rsi]
 mov [rdx],rax
 lea rdi,[rdi+8]
 lea rsi,[rsi+8]
 lea rdx,[rdx+8]
 dec rcx
 jnz .Lsub_loop
 setc al
 movzx eax,al
 ret
.size kru_mp50_sub,.-kru_mp50_sub

/* mul(a,b,out,n): exact 2*n limb product, errors -1/-2.
 * Grade-school O(n^2) baseline; no scratch allocation. */
.globl kru_mp50_mul
.type kru_mp50_mul,@function
kru_mp50_mul:
 check3 2
 push rbx
 push r12
 push r13
 push r14
 push r15
 mov r14,rdi
 mov r15,rsi
 mov r13,rdx
 mov r12,rcx
 /* Zero output before adding partial products. */
 mov rdi,rdx
 lea rcx,[r12+r12]
 xor eax,eax
 rep stosq
 xor r8,r8                 /* i */
.Lmul_outer:
 mov r11,[r14+r8*8]
 xor r9d,r9d               /* carry */
 xor r10d,r10d             /* j */
.Lmul_inner:
 mov rax,r11
 mul qword ptr [r15+r10*8]
 lea rbx,[r8+r10]
 add rax,[r13+rbx*8]
 adc rdx,0
 add rax,r9
 adc rdx,0
 mov [r13+rbx*8],rax
 mov r9,rdx
 inc r10
 cmp r10,r12
 jb .Lmul_inner
 lea rbx,[r8+r12]
 mov [r13+rbx*8],r9
 inc r8
 cmp r8,r12
 jb .Lmul_outer
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 xor eax,eax
 ret
.size kru_mp50_mul,.-kru_mp50_mul

/* div_word(a,out,n,divisor,rem_out): quotient/remainder, return 0;
 * errors -1 invalid, -2 overlap, -3 divisor zero.
 * No mutations whatsoever when a preflight fails. */
.globl kru_mp50_div_word
.type kru_mp50_div_word,@function
kru_mp50_div_word:
 test rcx,rcx
 jz .Ldiv_zero
 test rdx,rdx
 jz .Ldiv_empty
 mov r9,rdx
 shr r9,61
 jnz .Ldiv_invalid
 test rdi,rdi
 jz .Ldiv_invalid
 test rsi,rsi
 jz .Ldiv_invalid
 test r8,r8
 jz .Ldiv_invalid
 mov r9,rdx
 shl r9,3
 mov r10,rdi
 add r10,r9
 jc .Ldiv_invalid
 mov r11,rsi
 add r11,r9
 jc .Ldiv_invalid
 mov rax,r8
 add rax,8
 jc .Ldiv_invalid
 /* out cannot overlap a */
 cmp rsi,r10
 jae .Ldiv_no_a_alias
 cmp rdi,r11
 jb .Ldiv_alias
.Ldiv_no_a_alias:
 /* rem cannot overlap a or out */
 cmp r8,r10
 jae .Ldiv_no_rem_a_alias
 lea rax,[r8+8]
 cmp rdi,rax
 jb .Ldiv_alias
.Ldiv_no_rem_a_alias:
 cmp r8,r11
 jae .Ldiv_start
 lea rax,[r8+8]
 cmp rsi,rax
 jb .Ldiv_alias
.Ldiv_start:
 mov r9,rdx
 xor edx,edx
.Ldiv_loop:
 dec r9
 mov rax,[rdi+r9*8]
 div rcx
 mov [rsi+r9*8],rax
 test r9,r9
 jnz .Ldiv_loop
 mov [r8],rdx
 xor eax,eax
 ret
.Ldiv_alias:
 mov eax,-2
 ret
.Ldiv_invalid:
 mov eax,-1
 ret
.Ldiv_zero:
 mov eax,-3
 ret
.Ldiv_empty:
 /* Zero-length operations never dereference any pointer. */
 xor eax,eax
 ret
.size kru_mp50_div_word,.-kru_mp50_div_word


/* Native 80-bit extended float, 10-byte binary80 wire values.
 * x87 baseline x86-64. Each operation temporarily sets PC=64 and RNE,
 * masks hardware exceptions, then restores caller's original control word.
 * The caller's x87 status flags may still reflect the arithmetic operation.
 * Destination must not overlap either 10-byte operand.
 */
.macro check_f80_binary
 test rdi,rdi
 jz .Lf80bad\@
 test rsi,rsi
 jz .Lf80bad\@
 test rdx,rdx
 jz .Lf80bad\@
 mov r8,rdi
 add r8,10
 jc .Lf80bad\@
 mov r9,rsi
 add r9,10
 jc .Lf80bad\@
 mov r10,rdx
 add r10,10
 jc .Lf80bad\@
 cmp rdx,r8
 jae .Lf80aok\@
 cmp rdi,r10
 jb .Lf80alias\@
.Lf80aok\@:
 cmp rdx,r9
 jae .Lf80good\@
 cmp rsi,r10
 jb .Lf80alias\@
.Lf80good\@:
 jmp .Lf80pass\@
.Lf80bad\@:
 mov eax,-1
 ret
.Lf80alias\@:
 mov eax,-2
 ret
.Lf80pass\@:
.endm
.macro f80setup
 sub rsp,16
 fnstcw word ptr [rsp]
 mov word ptr [rsp+2],0x037f
 fldcw word ptr [rsp+2]
.endm
.macro f80finish
 fstp tbyte ptr [rdx]
 fldcw word ptr [rsp]
 add rsp,16
 xor eax,eax
 ret
.endm
.globl kru_f8050_add
.type kru_f8050_add,@function
kru_f8050_add:
 check_f80_binary
 f80setup
 fld tbyte ptr [rdi]
 fld tbyte ptr [rsi]
 faddp st(1),st(0)
 f80finish
.size kru_f8050_add,.-kru_f8050_add
.globl kru_f8050_sub
.type kru_f8050_sub,@function
kru_f8050_sub:
 check_f80_binary
 f80setup
 fld tbyte ptr [rsi]
 fld tbyte ptr [rdi]
 fsubrp st(1),st(0)       /* a - b */
 f80finish
.size kru_f8050_sub,.-kru_f8050_sub
.globl kru_f8050_mul
.type kru_f8050_mul,@function
kru_f8050_mul:
 check_f80_binary
 f80setup
 fld tbyte ptr [rdi]
 fld tbyte ptr [rsi]
 fmulp st(1),st(0)
 f80finish
.size kru_f8050_mul,.-kru_f8050_mul
.globl kru_f8050_div
.type kru_f8050_div,@function
kru_f8050_div:
 check_f80_binary
 f80setup
 fld tbyte ptr [rsi]
 fld tbyte ptr [rdi]
 fdivrp st(1),st(0)       /* a / b */
 f80finish
.size kru_f8050_div,.-kru_f8050_div
.globl kru_f8050_sqrt
.type kru_f8050_sqrt,@function
kru_f8050_sqrt:
 test rdi,rdi
 jz .Lf80sqrt_bad
 test rsi,rsi
 jz .Lf80sqrt_bad
 mov r8,rdi
 add r8,10
 jc .Lf80sqrt_bad
 mov r9,rsi
 add r9,10
 jc .Lf80sqrt_bad
 cmp rsi,r8
 jae .Lf80sqrt_go
 cmp rdi,r9
 jb .Lf80sqrt_alias
.Lf80sqrt_go:
 sub rsp,16
 fnstcw word ptr [rsp]
 mov word ptr [rsp+2],0x037f
 fldcw word ptr [rsp+2]
 fld tbyte ptr [rdi]
 fsqrt
 fstp tbyte ptr [rsi]
 fldcw word ptr [rsp]
 add rsp,16
 xor eax,eax
 ret
.Lf80sqrt_bad:
 mov eax,-1
 ret
.Lf80sqrt_alias:
 mov eax,-2
 ret
.size kru_f8050_sqrt,.-kru_f8050_sqrt

.section .note.GNU-stack,"",@progbits
