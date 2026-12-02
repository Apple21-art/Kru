	.file	"kru_mp51.tmp.c"
	.intel_syntax noprefix
	.text
	.p2align 4
	.type	mul_recursive, @function
mul_recursive:
	push	r15
	lea	rax, [rcx+rcx]
	push	r14
	mov	r14, rsi
	push	r13
	push	r12
	push	rbp
	mov	rbp, rcx
	push	rbx
	mov	rbx, rdx
	sub	rsp, 88
	mov	QWORD PTR 24[rsp], rdi
	mov	QWORD PTR 32[rsp], rax
	cmp	rcx, 16
	jbe	.L137
	mov	rax, rcx
	mov	r10, rcx
	mov	QWORD PTR 56[rsp], r8
	shr	rax
	sub	r10, rax
	mov	r15, rax
	mov	rcx, rax
	lea	r12, 1[r10]
	mov	QWORD PTR 64[rsp], r10
	mov	QWORD PTR 48[rsp], r12
	call	mul_recursive
	mov	rsi, r15
	mov	rax, r15
	mov	rdi, QWORD PTR 24[rsp]
	sal	rax, 4
	mov	r8, QWORD PTR 56[rsp]
	mov	rcx, QWORD PTR 64[rsp]
	lea	rdx, 0[0+rsi*8]
	lea	r15, [rbx+rax]
	lea	r13, [r14+rdx]
	add	rdi, rdx
	mov	QWORD PTR 16[rsp], rsi
	mov	QWORD PTR 40[rsp], rdx
	mov	rsi, r13
	mov	rdx, r15
	mov	QWORD PTR 8[rsp], rdi
	call	mul_recursive
	mov	r11, QWORD PTR 56[rsp]
	mov	rdi, r12
	lea	r8, 0[0+r12*8]
	sal	rdi, 4
	mov	r10, QWORD PTR 64[rsp]
	lea	r9, [r11+r8]
	lea	r12, [r9+r8]
	lea	rdx, [r12+rdi]
	mov	QWORD PTR 56[rsp], rdx
	test	r10, r10
	je	.L10
	mov	rsi, QWORD PTR 16[rsp]
	mov	QWORD PTR 64[rsp], r15
	mov	r15, r13
	mov	r13, r8
	mov	QWORD PTR 72[rsp], r9
	mov	r8, QWORD PTR 24[rsp]
	mov	QWORD PTR 24[rsp], rbx
	cmp	rsi, r10
	cmova	rsi, r10
	xor	eax, eax
	xor	edx, edx
	xor	edi, edi
.L11:
	mov	r9, QWORD PTR 8[rsp]
	mov	rcx, QWORD PTR [r8+rdi*8]
	xor	ebx, ebx
	add	rcx, QWORD PTR [r9+rdi*8]
	adc	rbx, 0
	add	rax, rcx
	adc	rdx, rbx
	mov	QWORD PTR [r11+rdi*8], rax
	add	rdi, 1
	mov	rax, rdx
	xor	edx, edx
	cmp	rdi, rsi
	jb	.L11
	mov	r8, r13
	mov	r9, QWORD PTR 72[rsp]
	mov	r13, r15
	mov	rbx, QWORD PTR 24[rsp]
	mov	r15, QWORD PTR 64[rsp]
	cmp	QWORD PTR 16[rsp], r10
	jnb	.L14
	mov	rdi, QWORD PTR 8[rsp]
	mov	rcx, rsi
.L13:
	add	rax, QWORD PTR [rdi+rcx*8]
	adc	rdx, 0
	mov	QWORD PTR [r11+rcx*8], rax
	add	rcx, 1
	mov	rax, rdx
	xor	edx, edx
	cmp	r10, rcx
	jne	.L13
.L14:
	lea	rcx, -8[r8]
	mov	QWORD PTR -8[r11+r8], rax
	xor	edx, edx
	xor	eax, eax
	mov	QWORD PTR 8[rsp], r15
	xor	edi, edi
	mov	r15, r12
	mov	r8, rbx
	mov	r12, rcx
.L16:
	mov	rcx, QWORD PTR [r14+rdi*8]
	xor	ebx, ebx
	add	rcx, QWORD PTR 0[r13+rdi*8]
	adc	rbx, 0
	add	rax, rcx
	adc	rdx, rbx
	mov	QWORD PTR [r9+rdi*8], rax
	add	rdi, 1
	mov	rax, rdx
	xor	edx, edx
	cmp	rdi, rsi
	jb	.L16
	mov	rcx, r12
	mov	rbx, r8
	mov	r12, r15
	mov	r15, QWORD PTR 8[rsp]
	cmp	QWORD PTR 16[rsp], r10
	jnb	.L19
.L18:
	add	rax, QWORD PTR 0[r13+rsi*8]
	adc	rdx, 0
	mov	QWORD PTR [r9+rsi*8], rax
	add	rsi, 1
	mov	rax, rdx
	xor	edx, edx
	cmp	r10, rsi
	jne	.L18
.L19:
	add	rcx, r9
	mov	r10, rax
.L15:
	mov	r14, QWORD PTR 48[rsp]
	mov	QWORD PTR [rcx], r10
	mov	rsi, r9
	mov	rdx, r12
	mov	r8, QWORD PTR 56[rsp]
	mov	rdi, r11
	and	rbp, -2
	mov	rcx, r14
	call	mul_recursive
	mov	rcx, r14
	xor	eax, eax
	xor	esi, esi
	add	rcx, rcx
	.p2align 6
	.p2align 4
	.p2align 3
.L20:
	mov	r8, QWORD PTR [r12+rsi*8]
	mov	rdi, QWORD PTR [rbx+rsi*8]
	xor	r9d, r9d
	mov	rdx, r8
	sub	rdx, rax
	sub	rdx, rdi
	cmp	r8, rdi
	sete	r9b
	mov	QWORD PTR [r12+rsi*8], rdx
	and	rax, r9
	cmp	r8, rdi
	setb	dil
	add	rsi, 1
	movzx	edi, dil
	or	rax, rdi
	cmp	rbp, rsi
	jne	.L20
	cmp	rbp, rcx
	jnb	.L34
	test	rax, rax
	je	.L34
	.p2align 5
	.p2align 4
	.p2align 3
.L21:
	mov	rax, QWORD PTR [r12+rbp*8]
	lea	rdx, -1[rax]
	mov	QWORD PTR [r12+rbp*8], rdx
	add	rbp, 1
	test	rax, rax
	jne	.L26
	cmp	rbp, rcx
	jb	.L21
.L26:
	lea	rsi, -2[rcx]
.L23:
	xor	eax, eax
	xor	edi, edi
	.p2align 6
	.p2align 4
	.p2align 3
.L28:
	mov	r9, QWORD PTR [r12+rdi*8]
	mov	r8, QWORD PTR [r15+rdi*8]
	xor	r10d, r10d
	mov	rdx, r9
	sub	rdx, rax
	sub	rdx, r8
	cmp	r9, r8
	sete	r10b
	mov	QWORD PTR [r12+rdi*8], rdx
	and	rax, r10
	cmp	r9, r8
	setb	r8b
	add	rdi, 1
	movzx	r8d, r8b
	or	rax, r8
	cmp	rsi, rdi
	jne	.L28
	cmp	rsi, rcx
	jnb	.L24
	test	rax, rax
	je	.L24
	.p2align 5
	.p2align 4
	.p2align 3
.L29:
	mov	rax, QWORD PTR [r12+rsi*8]
	lea	rdx, -1[rax]
	mov	QWORD PTR [r12+rsi*8], rdx
	add	rsi, 1
	test	rax, rax
	jne	.L24
	cmp	rsi, rcx
	jb	.L29
.L24:
	mov	rax, QWORD PTR 16[rsp]
	mov	rsi, QWORD PTR 32[rsp]
	xor	edx, edx
	xor	r8d, r8d
	sub	rsi, rax
	mov	rax, QWORD PTR 40[rsp]
	add	rbx, rax
	xor	eax, eax
	.p2align 6
	.p2align 4
	.p2align 3
.L27:
	mov	r10, QWORD PTR [r12+r8*8]
	xor	r11d, r11d
	add	r10, QWORD PTR [rbx+r8*8]
	adc	r11, 0
	add	rax, r10
	adc	rdx, r11
	mov	QWORD PTR [rbx+r8*8], rax
	add	r8, 1
	mov	rax, rdx
	xor	edx, edx
	cmp	r8, rcx
	jb	.L27
	cmp	rcx, rsi
	jnb	.L1
	mov	rdi, rax
	or	rdi, rdx
	je	.L1
	.p2align 6
	.p2align 4
	.p2align 3
.L31:
	add	rax, QWORD PTR [rbx+rcx*8]
	adc	rdx, 0
	mov	QWORD PTR [rbx+rcx*8], rax
	add	rcx, 1
	mov	eax, 1
	mov	r9, rdx
	xor	edx, edx
	mov	rdi, r9
	and	edi, 1
	je	.L1
	cmp	rcx, rsi
	jb	.L31
.L1:
	add	rsp, 88
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	pop	r15
	ret
	.p2align 4,,10
	.p2align 3
.L137:
	mov	rax, rdx
	mov	rdx, rcx
	sal	rdx, 4
	add	rdx, rbx
	cmp	QWORD PTR 32[rsp], 0
	je	.L7
	mov	rcx, rdx
	sub	rcx, rbx
	and	ecx, 8
	je	.L6
	lea	rax, 8[rbx]
	mov	QWORD PTR [rbx], 0
	cmp	rax, rdx
	je	.L7
	.p2align 5
	.p2align 4
	.p2align 3
.L6:
	mov	QWORD PTR [rax], 0
	add	rax, 16
	mov	QWORD PTR -8[rax], 0
	cmp	rax, rdx
	jne	.L6
.L7:
	test	rbp, rbp
	je	.L1
	mov	r13, QWORD PTR 24[rsp]
	mov	rsi, rbx
	lea	rdi, [rbx+rbp*8]
	.p2align 4
	.p2align 3
.L5:
	mov	rcx, QWORD PTR [r14]
	mov	rax, rcx
	mul	QWORD PTR 0[r13]
	mov	rcx, rax
	mov	rbx, rdx
	add	rcx, QWORD PTR [rsi]
	adc	rbx, 0
	mov	QWORD PTR [rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 1
	je	.L8
	mov	rax, QWORD PTR 8[r14]
	mul	QWORD PTR 0[r13]
	add	rax, QWORD PTR 8[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 8[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 2
	je	.L8
	mov	rax, QWORD PTR 16[r14]
	mul	QWORD PTR 0[r13]
	add	rax, QWORD PTR 16[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 16[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 3
	je	.L8
	mov	rax, QWORD PTR 24[r14]
	mul	QWORD PTR 0[r13]
	add	rax, QWORD PTR 24[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 24[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 4
	je	.L8
	mov	rax, QWORD PTR 32[r14]
	mul	QWORD PTR 0[r13]
	add	rax, QWORD PTR 32[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 32[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 5
	je	.L8
	mov	rax, QWORD PTR 40[r14]
	mul	QWORD PTR 0[r13]
	add	rax, QWORD PTR 40[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 40[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 6
	je	.L8
	mov	rax, QWORD PTR 48[r14]
	mul	QWORD PTR 0[r13]
	add	rax, QWORD PTR 48[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 48[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 7
	je	.L8
	mov	rax, QWORD PTR 56[r14]
	mul	QWORD PTR 0[r13]
	add	rax, QWORD PTR 56[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 56[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 8
	je	.L8
	mov	rax, QWORD PTR 64[r14]
	mul	QWORD PTR 0[r13]
	add	rax, QWORD PTR 64[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 64[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 9
	je	.L8
	mov	rax, QWORD PTR 72[r14]
	mul	QWORD PTR 0[r13]
	add	rax, QWORD PTR 72[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 72[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 10
	je	.L8
	mov	rax, QWORD PTR 0[r13]
	mul	QWORD PTR 80[r14]
	add	rax, QWORD PTR 80[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 80[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 11
	je	.L8
	mov	rax, QWORD PTR 0[r13]
	mul	QWORD PTR 88[r14]
	add	rax, QWORD PTR 88[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 88[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 12
	je	.L8
	mov	rax, QWORD PTR 0[r13]
	mul	QWORD PTR 96[r14]
	add	rax, QWORD PTR 96[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 96[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 13
	je	.L8
	mov	rax, QWORD PTR 0[r13]
	mul	QWORD PTR 104[r14]
	add	rax, QWORD PTR 104[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 104[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 14
	je	.L8
	mov	rax, QWORD PTR 0[r13]
	mul	QWORD PTR 112[r14]
	add	rax, QWORD PTR 112[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 112[rsi], rcx
	mov	rcx, rbx
	xor	ebx, ebx
	cmp	rbp, 16
	jne	.L8
	mov	rax, QWORD PTR 0[r13]
	mul	QWORD PTR 120[r14]
	add	rax, QWORD PTR 120[rsi]
	adc	rdx, 0
	add	rcx, rax
	adc	rbx, rdx
	mov	QWORD PTR 120[rsi], rcx
	mov	rcx, rbx
	.p2align 4
	.p2align 3
.L8:
	mov	QWORD PTR [rsi+rbp*8], rcx
	add	rsi, 8
	add	r13, 8
	cmp	rsi, rdi
	jne	.L5
	add	rsp, 88
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	pop	r15
	ret
.L10:
	mov	QWORD PTR [r11], 0
	mov	rcx, r9
	jmp	.L15
.L34:
	mov	rsi, rcx
	sub	rsi, 2
	je	.L24
	jmp	.L23
	.size	mul_recursive, .-mul_recursive
	.p2align 4
	.globl	kru_mp51_mul
	.type	kru_mp51_mul, @function
kru_mp51_mul:
	cmp rcx, 32
	ja .Lmp51_large
	jmp kru_mp51_schoolbook
.Lmp51_large:
	test	rcx, rcx
	je	.L210
	mov	rax, rdi
	mov	rdi, rsi
	mov	rsi, rcx
	movabs	rcx, 288230376151711735
	cmp	rcx, rsi
	jb	.L160
	lea	rcx, 0[0+rsi*8]
	mov	r11, rax
	test	rax, rax
	je	.L160
	push	r12
	push	rbp
	mov	rbp, rax
	push	rbx
	add	rbp, rcx
	jc	.L169
	test	rdi, rdi
	je	.L169
	mov	r12, rdi
	add	r12, rcx
	jc	.L169
	mov	rbx, rsi
	mov	r10, rdx
	sal	rbx, 4
	test	rdx, rdx
	je	.L169
	add	rbx, rdx
	jc	.L169
	cmp	rdx, rbp
	jnb	.L174
	cmp	rax, rbx
	jb	.L173
.L174:
	cmp	rdx, r12
	jnb	.L175
	cmp	rdi, rbx
	jb	.L173
.L175:
	cmp	rsi, 32
	jbe	.L149
	add	rcx, 64
	lea	r10, 8[rsi]
	cmp	r9, rcx
	jb	.L168
	mov	rcx, r10
	sal	rcx, 6
	test	r8, r8
	je	.L169
	add	rcx, r8
	jc	.L169
	cmp	r8, rbp
	jnb	.L176
	cmp	rax, rcx
	jb	.L173
.L176:
	cmp	r8, r12
	jnb	.L177
	cmp	rdi, rcx
	jb	.L173
.L177:
	cmp	r8, rbx
	jnb	.L155
	cmp	rdx, rcx
	jb	.L173
.L155:
	mov	rcx, rsi
	mov	rsi, rdi
	mov	rdi, rax
	call	mul_recursive
	xor	eax, eax
.L215:
	pop	rbx
	pop	rbp
	pop	r12
	ret
	.p2align 4,,10
	.p2align 3
.L169:
	mov	eax, -1
.L138:
	pop	rbx
	pop	rbp
	pop	r12
	ret
	.p2align 4,,10
	.p2align 3
.L160:
	mov	eax, -1
	ret
	.p2align 4,,10
	.p2align 3
.L210:
	xor	eax, eax
	ret
	.p2align 4,,10
	.p2align 3
.L149:
	lea	rcx, [rsi+rsi]
	mov	eax, 1
	mov	QWORD PTR [rdx], 0
	cmp	rax, rcx
	jnb	.L208
	mov	r8d, 1
	test	r8, r8
	je	.L156
	mov	eax, 2
	mov	QWORD PTR 8[rdx], 0
	cmp	rax, rcx
	jnb	.L208
	.p2align 5
	.p2align 4
	.p2align 3
.L156:
	mov	QWORD PTR [rdx+rax*8], 0
	mov	QWORD PTR 8[rdx+rax*8], 0
	add	rax, 2
	cmp	rax, rcx
	jb	.L156
.L208:
	xor	ebx, ebx
	.p2align 4
	.p2align 3
.L157:
	xor	ecx, ecx
	xor	r8d, r8d
	xor	r9d, r9d
	.p2align 6
	.p2align 4
	.p2align 3
.L158:
	mov	rax, QWORD PTR [r11]
	mul	QWORD PTR [rdi+rcx*8]
	add	rax, QWORD PTR [r10+rcx*8]
	adc	rdx, 0
	add	r8, rax
	adc	r9, rdx
	mov	QWORD PTR [r10+rcx*8], r8
	add	rcx, 1
	mov	r8, r9
	xor	r9d, r9d
	cmp	rcx, rsi
	jb	.L158
	add	rbx, 1
	mov	QWORD PTR [r10+rsi*8], r8
	add	r11, 8
	add	r10, 8
	cmp	rbx, rsi
	jb	.L157
	xor	eax, eax
	jmp	.L215
.L173:
	mov	eax, -2
	jmp	.L138
.L168:
	mov	eax, -4
	jmp	.L138
	.size	kru_mp51_mul, .-kru_mp51_mul
	.p2align 4
	.globl	kru_mp51_scratch_limbs
	.type	kru_mp51_scratch_limbs, @function
kru_mp51_scratch_limbs:
	lea	rdx, -33[rdi]
	lea	rax, 64[0+rdi*8]
	movabs	rcx, 288230376151711702
	cmp	rcx, rdx
	mov	edx, 0
	cmovb	rax, rdx
	ret
	.size	kru_mp51_scratch_limbs, .-kru_mp51_scratch_limbs
	.ident	"GCC: (Debian 14.2.0-19) 14.2.0"
	.section	.note.GNU-stack,"",@progbits

.section .text
/* First-party R50 fast schoolbook path for small widths. */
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
.globl kru_mp51_schoolbook
.type kru_mp51_schoolbook,@function
kru_mp51_schoolbook:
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
.size kru_mp51_schoolbook,.-kru_mp51_schoolbook
