	.file	"kfp169.c"
	.text
	.p2align 4
	.type	add_block, @function
add_block:
	movq	%rdx, %rax
	movl	%ecx, %edx
	movq	%rsi, %r10
	shrl	$6, %edx
	movq	%rax, %r8
	andl	$63, %ecx
	jne	.L2
	testq	%rsi, %rsi
	je	.L3
	movl	%edx, %r9d
	.p2align 6
	.p2align 4
	.p2align 3
.L6:
	movl	%r9d, %ecx
	xorl	%r10d, %r10d
	leaq	(%rdi,%rcx,8), %rcx
	addq	(%rcx), %rsi
	setc	%r10b
	movq	%rsi, (%rcx)
	addl	$1, %r9d
	movl	$1, %esi
	testq	%r10, %r10
	jne	.L6
.L3:
	addl	$1, %edx
	testq	%rax, %rax
	je	.L1
	.p2align 5
	.p2align 4
	.p2align 3
.L10:
	movl	%edx, %eax
	xorl	%ecx, %ecx
	leaq	(%rdi,%rax,8), %rax
	addq	(%rax), %r8
	setc	%cl
	movq	%r8, (%rax)
	addl	$1, %edx
	movl	$1, %r8d
	testq	%rcx, %rcx
	jne	.L10
	ret
	.p2align 4,,10
	.p2align 3
.L2:
	salq	%cl, %rsi
	testq	%rsi, %rsi
	je	.L11
	movl	%edx, %r9d
	.p2align 6
	.p2align 4
	.p2align 3
.L14:
	movl	%r9d, %r8d
	xorl	%r11d, %r11d
	leaq	(%rdi,%r8,8), %r8
	addq	(%r8), %rsi
	setc	%r11b
	movq	%rsi, (%r8)
	addl	$1, %r9d
	movl	$1, %esi
	testq	%r11, %r11
	jne	.L14
.L11:
	movl	$64, %r11d
	movq	%rax, %rsi
	leal	1(%rdx), %r9d
	subl	%ecx, %r11d
	salq	%cl, %rsi
	movl	%r11d, %ecx
	shrq	%cl, %r10
	orq	%r10, %rsi
	je	.L15
	.p2align 6
	.p2align 4
	.p2align 3
.L18:
	movl	%r9d, %r8d
	xorl	%r10d, %r10d
	leaq	(%rdi,%r8,8), %r8
	addq	(%r8), %rsi
	setc	%r10b
	movq	%rsi, (%r8)
	addl	$1, %r9d
	movl	$1, %esi
	testq	%r10, %r10
	jne	.L18
.L15:
	movl	%r11d, %ecx
	addl	$2, %edx
	shrq	%cl, %rax
	testq	%rax, %rax
	je	.L1
	.p2align 5
	.p2align 4
	.p2align 3
.L21:
	movl	%edx, %ecx
	xorl	%esi, %esi
	leaq	(%rdi,%rcx,8), %rcx
	addq	(%rcx), %rax
	setc	%sil
	movq	%rax, (%rcx)
	addl	$1, %edx
	movl	$1, %eax
	testq	%rsi, %rsi
	jne	.L21
.L1:
	ret
	.size	add_block, .-add_block
	.p2align 4
	.globl	kru_kfp_scale_bytes
	.type	kru_kfp_scale_bytes, @function
kru_kfp_scale_bytes:
	xorl	%eax, %eax
	testb	$31, %dil
	setne	%al
	shrq	$5, %rdi
	addq	%rdi, %rax
	ret
	.size	kru_kfp_scale_bytes, .-kru_kfp_scale_bytes
	.p2align 4
	.type	validate_view, @function
validate_view:
	cmpq	$-49, %rdi
	ja	.L66
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movq	%rdi, %rbx
	testq	%rdi, %rdi
	je	.L48
	leaq	48(%rdi), %rax
	cmpl	$1, 40(%rdi)
	movq	%rdi, (%rsi)
	movq	%rsi, %rbp
	movq	%rax, 8(%rsi)
	ja	.L48
	movq	8(%rdi), %rdx
	movq	(%rdi), %rax
	testq	%rdx, %rdx
	je	.L57
	testq	%rax, %rax
	je	.L48
.L57:
	movq	%rax, %rcx
	addq	%rdx, %rcx
	jc	.L48
	movq	%rax, %xmm0
	movq	%rcx, %xmm1
	movq	16(%rbx), %rax
	punpcklqdq	%xmm1, %xmm0
	movups	%xmm0, 16(%rbp)
	movq	24(%rbx), %r12
	testq	%r12, %r12
	je	.L58
	testq	%rax, %rax
	je	.L48
.L58:
	movq	%rax, %rcx
	addq	%r12, %rcx
	jc	.L48
	movq	%rax, %xmm0
	movq	%rcx, %xmm2
	punpcklqdq	%xmm2, %xmm0
	movups	%xmm0, 32(%rbp)
	movq	32(%rbx), %rdi
	cmpq	%rdi, %rdx
	jb	.L56
	call	kru_kfp_scale_bytes@PLT
	cmpq	%rax, %r12
	jb	.L56
	movl	40(%rbx), %eax
	leaq	formats(%rip), %rdx
	salq	$4, %rax
	addq	%rdx, %rax
	movq	%rax, 48(%rbp)
	xorl	%eax, %eax
.L44:
	popq	%rbx
	popq	%rbp
	popq	%r12
	ret
	.p2align 4,,10
	.p2align 3
.L48:
	movl	$-1, %eax
	jmp	.L44
	.p2align 4,,10
	.p2align 3
.L56:
	movl	$-3, %eax
	jmp	.L44
.L66:
	orl	$-1, %eax
	ret
	.size	validate_view, .-validate_view
	.p2align 4
	.globl	kru_kfp_quantize
	.type	kru_kfp_quantize, @function
kru_kfp_quantize:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$40, %rsp
	cmpl	$1, 96(%rsp)
	movq	%rdx, (%rsp)
	ja	.L111
	movq	%rdi, %r15
	movq	%rcx, %rax
	movq	%rsi, %rdi
	movq	%r8, %rbp
	movq	%r9, %r12
	movq	%r15, %rbx
	testq	%r15, %r15
	jne	.L122
	testq	%rsi, %rsi
	jne	.L111
.L122:
	movq	%r15, %rdx
	notq	%rdx
	shrq	$2, %rdx
	cmpq	%rdi, %rdx
	jb	.L111
	leaq	(%r15,%rdi,4), %r14
	testq	%rax, %rax
	je	.L123
	cmpq	$0, (%rsp)
	je	.L111
.L123:
	movq	(%rsp), %r13
	addq	%rax, %r13
	jc	.L111
	movq	%rbp, %rdx
	testq	%r12, %r12
	je	.L124
	testq	%rbp, %rbp
	je	.L111
.L124:
	movq	%rbp, %rsi
	addq	%r12, %rsi
	jc	.L111
	cmpq	%rdi, %rax
	jb	.L79
	movq	%rsi, 24(%rsp)
	movq	%rdx, 16(%rsp)
	movq	%rdi, 8(%rsp)
	call	kru_kfp_scale_bytes@PLT
	cmpq	%rax, %r12
	jb	.L79
	movq	(%rsp), %r10
	movq	8(%rsp), %rdi
	movq	16(%rsp), %rdx
	movq	24(%rsp), %rsi
	cmpq	%r13, %r10
	setb	%al
	cmpq	%r14, %r15
	jnb	.L80
	cmpq	%r13, %r15
	setb	%cl
	testb	%al, %cl
	je	.L125
	movl	$-2, %eax
	cmpq	%r14, %r10
	jb	.L69
.L125:
	cmpq	%rsi, %rbp
	jnb	.L82
	cmpq	%rsi, %r15
	jnb	.L83
	movl	$-2, %eax
	cmpq	%r14, %rbp
	jnb	.L83
.L69:
	addq	$40, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L80:
	cmpq	%rsi, %rbp
	jnb	.L82
	testb	%al, %al
	jne	.L84
.L82:
	testq	%rdi, %rdi
	je	.L105
	leaq	-1(%rdi), %rax
	cmpq	$2, %rax
	jbe	.L116
	movl	$2147483647, %esi
	movq	%rdi, %rax
	pxor	%xmm1, %xmm1
	movd	%esi, %xmm5
	movl	$1, %esi
	shrq	$2, %rax
	movd	%esi, %xmm4
	movl	$-2147483648, %esi
	salq	$4, %rax
	pshufd	$0, %xmm5, %xmm5
	movd	%esi, %xmm3
	movl	$2139095039, %esi
	addq	%r15, %rax
	pshufd	$0, %xmm4, %xmm4
	movd	%esi, %xmm2
	pshufd	$0, %xmm3, %xmm3
	pshufd	$0, %xmm2, %xmm2
	psubd	%xmm3, %xmm2
	.p2align 6
	.p2align 4
	.p2align 3
.L88:
	movdqu	(%rbx), %xmm0
	addq	$16, %rbx
	pand	%xmm5, %xmm0
	psubd	%xmm3, %xmm0
	pcmpgtd	%xmm2, %xmm0
	pand	%xmm4, %xmm0
	por	%xmm0, %xmm1
	cmpq	%rbx, %rax
	jne	.L88
	movdqa	%xmm1, %xmm0
	movq	%rdi, %rcx
	movq	%rdi, %r12
	psrldq	$8, %xmm0
	andq	$-4, %rcx
	por	%xmm0, %xmm1
	movdqa	%xmm1, %xmm0
	psrldq	$4, %xmm0
	por	%xmm0, %xmm1
	movd	%xmm1, %eax
	andl	$3, %r12d
	je	.L176
.L87:
	movl	(%r15,%rcx,4), %esi
	leaq	0(,%rcx,4), %r8
	andl	$2147483647, %esi
	cmpl	$2139095039, %esi
	seta	%sil
	movzbl	%sil, %esi
	orl	%esi, %eax
	leaq	1(%rcx), %rsi
	cmpq	%rdi, %rsi
	jnb	.L90
	movl	4(%r15,%r8), %esi
	andl	$2147483647, %esi
	cmpl	$2139095039, %esi
	seta	%sil
	addq	$2, %rcx
	movzbl	%sil, %esi
	orl	%esi, %eax
	cmpq	%rdi, %rcx
	jnb	.L90
	movl	8(%r15,%r8), %ecx
	andl	$2147483647, %ecx
	cmpl	$2139095039, %ecx
	seta	%cl
	movzbl	%cl, %ecx
	orl	%ecx, %eax
.L90:
	testl	%eax, %eax
	jne	.L118
	xorl	%r12d, %r12d
.L89:
	movl	96(%rsp), %eax
	leaq	formats(%rip), %r11
	movq	%rdx, %r14
	movq	%rdi, %r8
	movq	(%rsp), %rdx
	movq	%r15, %rdi
	salq	$4, %rax
	addq	%rax, %r11
	movl	$2147483647, %eax
	movd	%eax, %xmm3
	pshufd	$0, %xmm3, %xmm3
	.p2align 4
	.p2align 3
.L104:
	movq	%r8, %r9
	movl	$32, %eax
	subq	%r12, %r9
	cmpq	%rax, %r9
	cmova	%rax, %r9
	cmpq	%r12, %r8
	je	.L119
	leaq	-1(%r9), %rax
	cmpq	$2, %rax
	jbe	.L120
	leaq	0(,%r12,4), %r10
	movl	$-2147483648, %ebx
	movq	%r9, %rcx
	leaq	(%rdi,%r10), %rax
	movd	%ebx, %xmm0
	shrq	$2, %rcx
	movdqu	(%rax), %xmm4
	pshufd	$0, %xmm0, %xmm0
	pand	%xmm3, %xmm4
	movdqa	%xmm4, %xmm2
	psubd	%xmm0, %xmm2
	pcmpgtd	%xmm0, %xmm2
	pand	%xmm4, %xmm2
	movdqa	%xmm2, %xmm4
	cmpq	$1, %rcx
	je	.L93
	movdqu	16(%rax), %xmm4
	movdqa	%xmm2, %xmm5
	psubd	%xmm0, %xmm5
	pand	%xmm3, %xmm4
	movdqa	%xmm4, %xmm1
	psubd	%xmm0, %xmm1
	pcmpgtd	%xmm5, %xmm1
	pand	%xmm1, %xmm4
	pandn	%xmm2, %xmm1
	por	%xmm4, %xmm1
	movdqa	%xmm1, %xmm4
	cmpq	$2, %rcx
	je	.L93
	movdqu	32(%rax), %xmm4
	movdqa	%xmm1, %xmm5
	psubd	%xmm0, %xmm5
	pand	%xmm3, %xmm4
	movdqa	%xmm4, %xmm2
	psubd	%xmm0, %xmm2
	pcmpgtd	%xmm5, %xmm2
	pand	%xmm2, %xmm4
	pandn	%xmm1, %xmm2
	movdqa	%xmm2, %xmm1
	por	%xmm4, %xmm1
	movdqa	%xmm1, %xmm4
	cmpq	$3, %rcx
	je	.L93
	movdqu	48(%rax), %xmm4
	movdqa	%xmm1, %xmm5
	psubd	%xmm0, %xmm5
	pand	%xmm3, %xmm4
	movdqa	%xmm4, %xmm2
	psubd	%xmm0, %xmm2
	pcmpgtd	%xmm5, %xmm2
	pand	%xmm2, %xmm4
	pandn	%xmm1, %xmm2
	movdqa	%xmm2, %xmm1
	por	%xmm4, %xmm1
	movdqa	%xmm1, %xmm4
	cmpq	$4, %rcx
	je	.L93
	movdqu	64(%rax), %xmm4
	movdqa	%xmm1, %xmm5
	psubd	%xmm0, %xmm5
	pand	%xmm3, %xmm4
	movdqa	%xmm4, %xmm2
	psubd	%xmm0, %xmm2
	pcmpgtd	%xmm5, %xmm2
	pand	%xmm2, %xmm4
	pandn	%xmm1, %xmm2
	movdqa	%xmm2, %xmm1
	por	%xmm4, %xmm1
	movdqa	%xmm1, %xmm4
	cmpq	$5, %rcx
	je	.L93
	movdqu	80(%rax), %xmm4
	movdqa	%xmm1, %xmm5
	psubd	%xmm0, %xmm5
	pand	%xmm3, %xmm4
	movdqa	%xmm4, %xmm2
	psubd	%xmm0, %xmm2
	pcmpgtd	%xmm5, %xmm2
	pand	%xmm2, %xmm4
	pandn	%xmm1, %xmm2
	movdqa	%xmm2, %xmm1
	por	%xmm4, %xmm1
	movdqa	%xmm1, %xmm4
	cmpq	$6, %rcx
	je	.L93
	movdqu	96(%rax), %xmm4
	movdqa	%xmm1, %xmm5
	psubd	%xmm0, %xmm5
	pand	%xmm3, %xmm4
	movdqa	%xmm4, %xmm2
	psubd	%xmm0, %xmm2
	pcmpgtd	%xmm5, %xmm2
	pand	%xmm2, %xmm4
	pandn	%xmm1, %xmm2
	movdqa	%xmm2, %xmm1
	por	%xmm4, %xmm1
	movdqa	%xmm1, %xmm4
	cmpq	$8, %rcx
	jne	.L93
	movdqu	112(%rax), %xmm4
	movdqa	%xmm1, %xmm5
	psubd	%xmm0, %xmm5
	pand	%xmm3, %xmm4
	movdqa	%xmm4, %xmm2
	psubd	%xmm0, %xmm2
	pcmpgtd	%xmm5, %xmm2
	pand	%xmm2, %xmm4
	pandn	%xmm1, %xmm2
	por	%xmm4, %xmm2
	movdqa	%xmm2, %xmm4
	movdqa	%xmm2, %xmm5
	psrldq	$8, %xmm4
	psubd	%xmm0, %xmm5
	movdqa	%xmm4, %xmm1
	psubd	%xmm0, %xmm1
	pcmpgtd	%xmm5, %xmm1
	pand	%xmm1, %xmm4
	pandn	%xmm2, %xmm1
	por	%xmm4, %xmm1
	movdqa	%xmm1, %xmm4
	movdqa	%xmm1, %xmm5
	psrldq	$4, %xmm4
	psubd	%xmm0, %xmm5
	movdqa	%xmm4, %xmm2
	psubd	%xmm0, %xmm2
	movdqa	%xmm2, %xmm0
	pcmpgtd	%xmm5, %xmm0
	pand	%xmm0, %xmm4
	pandn	%xmm1, %xmm0
	por	%xmm4, %xmm0
	movd	%xmm0, %eax
.L94:
	testl	%eax, %eax
	je	.L121
.L180:
	movl	%eax, %ecx
	shrl	$23, %ecx
	jne	.L177
	bsrl	%eax, %ecx
	movl	$-126, %esi
	xorl	$31, %ecx
	subl	$8, %ecx
	subl	%ecx, %esi
	sall	%cl, %eax
.L96:
	subl	12(%r11), %esi
	cmpl	$14680064, %eax
	seta	%al
	movzbl	%al, %eax
	leal	(%rsi,%rax), %r15d
	movl	$-127, %eax
	cmpl	%eax, %r15d
	cmovl	%eax, %r15d
	leal	127(%r15), %eax
.L91:
	movb	%al, (%r14)
	addq	%rdi, %r10
	xorl	%esi, %esi
	leaq	(%rdx,%r12), %rbx
	movq	%r12, (%rsp)
	movl	$1, %ebp
	movl	$23, %r13d
	movq	%r14, 8(%rsp)
	movq	%rdi, 16(%rsp)
	movq	%r8, 24(%rsp)
	jmp	.L103
	.p2align 4,,10
	.p2align 3
.L100:
	movl	%r13d, %r12d
	subl	$1, %eax
	subl	%ecx, %r12d
	sall	%cl, %eax
.L101:
	cmpl	$24, %r12d
	ja	.L102
	leal	-1(%r12), %ecx
	movl	%ebp, %r14d
	sall	%cl, %r14d
	movl	%r12d, %ecx
	leal	-1(%rdi,%r14), %r14d
	shrl	%cl, %edi
	andl	$1, %edi
	addl	%r14d, %edi
	shrl	%cl, %edi
	addl	%edi, %eax
.L102:
	orl	%r8d, %eax
.L97:
	movb	%al, (%rbx,%rsi)
	addq	$1, %rsi
	cmpq	%r9, %rsi
	je	.L178
.L103:
	movl	(%r10,%rsi,4), %ecx
	movl	%ecx, %r8d
	movl	%ecx, %edi
	shrl	$24, %r8d
	andl	$128, %r8d
	movl	%r8d, %eax
	andl	$2147483647, %edi
	je	.L97
	movl	%edi, %eax
	shrl	$23, %eax
	jne	.L179
	bsrl	%edi, %ecx
	movl	$-126, %eax
	xorl	$31, %ecx
	subl	$8, %ecx
	subl	%ecx, %eax
	sall	%cl, %edi
.L99:
	subl	%r15d, %eax
	addl	4(%r11), %eax
	movl	(%r11), %ecx
	testl	%eax, %eax
	jg	.L100
	movl	$24, %r12d
	subl	%ecx, %r12d
	subl	%eax, %r12d
	xorl	%eax, %eax
	jmp	.L101
	.p2align 4,,10
	.p2align 3
.L179:
	andl	$8388607, %ecx
	subl	$127, %eax
	movl	%ecx, %edi
	orl	$8388608, %edi
	jmp	.L99
	.p2align 4,,10
	.p2align 3
.L178:
	movq	(%rsp), %r12
	movq	8(%rsp), %r14
	movq	24(%rsp), %r8
	movq	16(%rsp), %rdi
	addq	%rsi, %r12
	addq	$1, %r14
	cmpq	%r8, %r12
	jb	.L104
.L105:
	addq	$40, %rsp
	xorl	%eax, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L93:
	movdqa	%xmm4, %xmm1
	movl	$-2147483648, %eax
	movdqa	%xmm4, %xmm5
	movq	%r9, %rcx
	psrldq	$8, %xmm1
	movd	%eax, %xmm2
	andq	$-4, %rcx
	movdqa	%xmm1, %xmm0
	pshufd	$0, %xmm2, %xmm2
	psubd	%xmm2, %xmm5
	psubd	%xmm2, %xmm0
	pcmpgtd	%xmm5, %xmm0
	pand	%xmm0, %xmm1
	pandn	%xmm4, %xmm0
	por	%xmm1, %xmm0
	movdqa	%xmm0, %xmm4
	movdqa	%xmm0, %xmm5
	psrldq	$4, %xmm4
	psubd	%xmm2, %xmm5
	movdqa	%xmm4, %xmm1
	psubd	%xmm2, %xmm1
	pcmpgtd	%xmm5, %xmm1
	pand	%xmm1, %xmm4
	pandn	%xmm0, %xmm1
	por	%xmm4, %xmm1
	movd	%xmm1, %eax
	testb	$3, %r9b
	je	.L94
.L92:
	leaq	(%r12,%rcx), %rsi
	movl	(%rdi,%rsi,4), %esi
	andl	$2147483647, %esi
	cmpl	%esi, %eax
	cmovb	%esi, %eax
	leaq	1(%rcx), %rsi
	cmpq	%r9, %rsi
	jnb	.L94
	addq	%r12, %rsi
	movl	(%rdi,%rsi,4), %esi
	andl	$2147483647, %esi
	cmpl	%esi, %eax
	cmovb	%esi, %eax
	addq	$2, %rcx
	cmpq	%r9, %rcx
	jnb	.L94
	addq	%r12, %rcx
	movl	(%rdi,%rcx,4), %ecx
	andl	$2147483647, %ecx
	cmpl	%ecx, %eax
	cmovb	%ecx, %eax
	testl	%eax, %eax
	jne	.L180
.L121:
	movl	$127, %eax
	xorl	%r15d, %r15d
	jmp	.L91
	.p2align 4,,10
	.p2align 3
.L177:
	andl	$8388607, %eax
	leal	-127(%rcx), %esi
	orl	$8388608, %eax
	jmp	.L96
	.p2align 4,,10
	.p2align 3
.L119:
	movl	$127, %eax
	xorl	%r15d, %r15d
	leaq	0(,%r8,4), %r10
	jmp	.L91
.L120:
	xorl	%ecx, %ecx
	xorl	%eax, %eax
	leaq	0(,%r12,4), %r10
	jmp	.L92
.L83:
	cmpq	%r13, (%rsp)
	jnb	.L82
.L84:
	cmpq	%rsi, (%rsp)
	jnb	.L82
	movl	$-2, %eax
	cmpq	%r13, %rbp
	jnb	.L82
	jmp	.L69
.L111:
	movl	$-1, %eax
	jmp	.L69
.L176:
	testl	%eax, %eax
	je	.L89
.L118:
	movl	$-4, %eax
	jmp	.L69
.L116:
	xorl	%ecx, %ecx
	xorl	%eax, %eax
	jmp	.L87
.L79:
	movl	$-3, %eax
	jmp	.L69
	.size	kru_kfp_quantize, .-kru_kfp_quantize
	.p2align 4
	.globl	kru_kfp_dequantize
	.type	kru_kfp_dequantize, @function
kru_kfp_dequantize:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	movq	%rdi, %r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movq	%rdx, %rbx
	subq	$120, %rsp
	movq	%rsi, (%rsp)
	leaq	48(%rsp), %rsi
	movq	$0, 64(%rsp)
	movq	$0, 72(%rsp)
	movq	$0, 80(%rsp)
	movq	$0, 88(%rsp)
	call	validate_view
	movl	%eax, %ebp
	testl	%eax, %eax
	jne	.L181
	movq	(%rsp), %r9
	testq	%r9, %r9
	jne	.L213
	testq	%rbx, %rbx
	jne	.L206
.L213:
	movq	%r9, %rax
	notq	%rax
	shrq	$2, %rax
	cmpq	%rbx, %rax
	jb	.L206
	movq	32(%r13), %rdi
	leaq	(%r9,%rbx,4), %rax
	cmpq	%rdi, %rbx
	jb	.L207
	cmpq	%rax, %r9
	jb	.L231
.L184:
	movq	96(%rsp), %rbx
	xorl	%r12d, %r12d
	movq	%r9, %r14
	jmp	.L188
	.p2align 4,,10
	.p2align 3
.L189:
	movq	16(%r13), %rax
	cmpb	$-1, (%rax,%r12)
	je	.L212
	movq	32(%r13), %rdi
	addq	$1, %r12
.L188:
	call	kru_kfp_scale_bytes@PLT
	cmpq	%rax, %r12
	jb	.L189
	movq	32(%r13), %rax
	movq	%r14, %r9
	testq	%rax, %rax
	je	.L181
	movq	0(%r13), %r8
	movl	8(%rbx), %esi
	movq	%r8, %rcx
	leaq	(%rax,%r8), %rdi
	jmp	.L191
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L233:
	addq	$1, %rcx
	cmpq	%rcx, %rdi
	je	.L232
.L191:
	movzbl	(%rcx), %edx
	andl	$127, %edx
	cmpl	%edx, %esi
	jnb	.L233
.L212:
	movl	$-4, %ebp
.L181:
	addq	$120, %rsp
	movl	%ebp, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L231:
	movq	48(%rsp), %rcx
	movq	56(%rsp), %rdx
	cmpq	%rdx, %rcx
	jnb	.L185
	cmpq	%rdx, %r9
	jnb	.L185
	cmpq	%rax, %rcx
	jnb	.L185
.L210:
	movl	$-2, %ebp
	jmp	.L181
	.p2align 4,,10
	.p2align 3
.L185:
	movq	64(%rsp), %rcx
	movq	72(%rsp), %rdx
	cmpq	%rdx, %rcx
	jnb	.L186
	cmpq	%rdx, %r9
	jnb	.L186
	cmpq	%rax, %rcx
	jb	.L210
	.p2align 4
	.p2align 3
.L186:
	movq	80(%rsp), %rdx
	cmpq	%rdx, %r9
	movq	%rdx, %rcx
	cmovnb	%r9, %rcx
	cmpq	88(%rsp), %rcx
	jnb	.L184
	cmpq	%rax, %rdx
	jnb	.L184
	jmp	.L210
	.p2align 4,,10
	.p2align 3
.L232:
	movl	(%rbx), %edx
	movl	$-126, %ecx
	addl	4(%rbx), %edx
	movq	%r8, 24(%rsp)
	subl	%edx, %ecx
	movl	%ebp, 44(%rsp)
	movq	16(%r13), %rdx
	movq	%rax, %rdi
	movl	%ecx, 40(%rsp)
	xorl	%r15d, %r15d
	movl	$-1, %r13d
	movl	$31, %r14d
	movq	%r9, 32(%rsp)
	movq	%rdx, %rax
	.p2align 4
	.p2align 3
.L193:
	movq	%rdi, %r10
	movl	$32, %ecx
	movzbl	(%rax), %r12d
	movl	40(%rsp), %esi
	subq	%r15, %r10
	cmpq	%rcx, %r10
	cmova	%rcx, %r10
	addl	%esi, %r12d
	cmpq	%rdi, %r15
	je	.L204
	movq	32(%rsp), %rsi
	movq	24(%rsp), %rcx
	movq	%r15, (%rsp)
	movq	%rdi, 8(%rsp)
	leaq	(%rsi,%r15,4), %rbp
	movq	%rax, 16(%rsp)
	xorl	%esi, %esi
	leaq	(%rcx,%r15), %r11
	jmp	.L203
	.p2align 4,,10
	.p2align 3
.L236:
	testl	%eax, %eax
	je	.L196
	bsrl	%eax, %r8d
	movl	%r14d, %edi
	xorl	$31, %r8d
	subl	%r8d, %edi
	addl	%r12d, %edi
	cmpl	$127, %edi
	jg	.L197
.L198:
	leal	-8(%r8), %ecx
	sall	%cl, %eax
	movl	%eax, %r9d
	cmpl	$-126, %edi
	jge	.L234
.L202:
	movl	$-126, %ecx
	subl	%edi, %ecx
	shrl	%cl, %r9d
	orl	%r9d, %edx
.L196:
	movl	%edx, 0(%rbp,%rsi,4)
	addq	$1, %rsi
	cmpq	%r10, %rsi
	je	.L235
.L203:
	movzbl	(%r11,%rsi), %r8d
	movl	(%rbx), %ecx
	movl	%r13d, %eax
	movl	%r8d, %edi
	movl	%r8d, %edx
	sall	%cl, %eax
	andl	$127, %edi
	sall	$24, %edx
	notl	%eax
	sarl	%cl, %edi
	andl	$-2147483648, %edx
	andl	%r8d, %eax
	testl	%edi, %edi
	je	.L236
	btsl	%ecx, %eax
	leal	-1(%rdi), %ecx
	sall	%cl, %eax
	testl	%eax, %eax
	je	.L196
	bsrl	%eax, %r8d
	movl	%r14d, %r15d
	xorl	$31, %r8d
	subl	%r8d, %r15d
	leal	(%r12,%r15), %edi
	cmpl	$127, %edi
	jg	.L197
	movl	$8, %ecx
	movl	%eax, %r9d
	subl	%r8d, %ecx
	shrl	%cl, %r9d
	cmpl	$23, %r15d
	jle	.L198
	cmpl	$-126, %edi
	jl	.L202
.L234:
	addl	$127, %edi
	andl	$8388607, %r9d
	sall	$23, %edi
	orl	%edx, %r9d
	movl	%edi, %edx
	orl	%r9d, %edx
	movl	%edx, 0(%rbp,%rsi,4)
	addq	$1, %rsi
	cmpq	%r10, %rsi
	jne	.L203
	.p2align 4
	.p2align 3
.L235:
	movq	(%rsp), %r15
	movq	8(%rsp), %rdi
	movq	16(%rsp), %rax
.L204:
	addq	%r10, %r15
	addq	$1, %rax
	cmpq	%rdi, %r15
	jb	.L193
	movl	44(%rsp), %ebp
	jmp	.L181
	.p2align 4,,10
	.p2align 3
.L197:
	orl	$2139095040, %edx
	jmp	.L196
.L206:
	movl	$-1, %ebp
	jmp	.L181
.L207:
	movl	$-3, %ebp
	jmp	.L181
	.size	kru_kfp_dequantize, .-kru_kfp_dequantize
	.p2align 4
	.globl	kru_kfp_dot
	.type	kru_kfp_dot, @function
kru_kfp_dot:
	pushq	%r15
	movq	%rdx, %r15
	pushq	%r14
	movq	%rdi, %r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$376, %rsp
	movq	%rsi, (%rsp)
	leaq	80(%rsp), %rsi
	movq	%rdi, 16(%rsp)
	movq	$0, 96(%rsp)
	movq	$0, 104(%rsp)
	movq	$0, 112(%rsp)
	movq	$0, 120(%rsp)
	call	validate_view
	movl	%eax, 12(%rsp)
	testl	%eax, %eax
	je	.L391
.L237:
	movl	12(%rsp), %eax
	addq	$376, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L391:
	movq	(%rsp), %rdi
	leaq	144(%rsp), %rsi
	movq	$0, 160(%rsp)
	movq	96(%rsp), %r12
	movq	104(%rsp), %r13
	movq	$0, 168(%rsp)
	movq	112(%rsp), %rbx
	movq	120(%rsp), %rbp
	movq	$0, 176(%rsp)
	movq	$0, 184(%rsp)
	call	validate_view
	movl	%eax, 12(%rsp)
	testl	%eax, %eax
	jne	.L237
	movq	32(%r14), %rsi
	movq	(%rsp), %rax
	movq	%rsi, 24(%rsp)
	cmpq	32(%rax), %rsi
	jne	.L292
	testq	%r15, %r15
	je	.L292
	cmpq	$-9, %r15
	ja	.L292
	movq	80(%rsp), %rdx
	movq	88(%rsp), %rax
	leaq	8(%r15), %rcx
	cmpq	%rax, %rdx
	jb	.L392
.L239:
	cmpq	%r13, %r12
	jnb	.L240
	cmpq	%r13, %r15
	jb	.L393
.L240:
	cmpq	%rbx, %r15
	movq	%rbx, %rax
	cmovnb	%r15, %rax
	cmpq	%rbp, %rax
	jnb	.L320
	cmpq	%rbx, %rcx
	ja	.L298
.L320:
	movq	144(%rsp), %rdx
	movq	152(%rsp), %rax
	cmpq	%rax, %rdx
	jnb	.L242
	cmpq	%rax, %r15
	jb	.L394
	.p2align 4
	.p2align 3
.L242:
	movq	160(%rsp), %rdx
	movq	168(%rsp), %rax
	cmpq	%rax, %rdx
	jnb	.L243
	cmpq	%rax, %r15
	jb	.L395
.L243:
	movq	176(%rsp), %rax
	cmpq	%rax, %r15
	movq	%rax, %rdx
	cmovnb	%r15, %rdx
	cmpq	184(%rsp), %rdx
	jnb	.L321
	cmpq	%rax, %rcx
	ja	.L298
.L321:
	movl	$1, %eax
	movq	192(%rsp), %rbx
	pxor	%xmm0, %xmm0
	movq	128(%rsp), %rdi
	movl	%eax, %ecx
	leaq	dot_magnitude(%rip), %rsi
	movaps	%xmm0, 208(%rsp)
	movl	(%rbx), %edx
	addl	4(%rbx), %edx
	movq	%rdi, 32(%rsp)
	subl	%edx, %ecx
	subl	(%rdi), %eax
	subl	4(%rdi), %eax
	movaps	%xmm0, 224(%rsp)
	leal	32(%rcx,%rax), %eax
	movaps	%xmm0, 240(%rsp)
	movl	%eax, 56(%rsp)
	movq	16(%rsp), %rax
	movaps	%xmm0, 256(%rsp)
	movl	40(%rax), %eax
	movaps	%xmm0, 272(%rsp)
	movaps	%xmm0, 288(%rsp)
	movq	%rax, %rdx
	salq	$9, %rax
	movaps	%xmm0, 304(%rsp)
	leaq	(%rax,%rsi), %r14
	movq	(%rsp), %rax
	movaps	%xmm0, 320(%rsp)
	movaps	%xmm0, 336(%rsp)
	movl	40(%rax), %eax
	movaps	%xmm0, 352(%rsp)
	movq	%rax, %rcx
	salq	$9, %rax
	cmpl	$1, %edx
	leaq	(%rax,%rsi), %r13
	sete	%al
	cmpl	$1, %ecx
	sete	%dl
	andl	%edx, %eax
	cmpq	$0, 24(%rsp)
	je	.L266
	movq	16(%rsp), %rdi
	movq	16(%rdi), %rcx
	movq	(%rsp), %rdi
	movq	16(%rdi), %rdx
	movq	%rcx, 48(%rsp)
	movq	%rdx, 40(%rsp)
	testb	%al, %al
	jne	.L248
	movq	%r15, 64(%rsp)
	xorl	%esi, %esi
.L255:
	movq	48(%rsp), %rax
	movzbl	(%rax), %r15d
	movq	40(%rsp), %rax
	movzbl	(%rax), %r12d
	cmpl	$255, %r12d
	je	.L259
	cmpl	$255, %r15d
	je	.L259
	movq	24(%rsp), %rdi
	movl	$32, %eax
	movq	%rdi, %rbp
	subq	%rsi, %rbp
	cmpq	%rax, %rbp
	cmova	%rax, %rbp
	cmpq	%rsi, %rdi
	je	.L396
	movq	16(%rsp), %rax
	movl	%r12d, 60(%rsp)
	addq	%rsi, %rbp
	xorl	%r8d, %r8d
	movq	(%rax), %r11
	movq	(%rsp), %rax
	movq	(%rax), %r10
	movq	32(%rsp), %rax
	movl	8(%rax), %r9d
	jmp	.L253
	.p2align 4,,10
	.p2align 3
.L398:
	movl	%edx, %ecx
	movl	%edx, %r12d
	andl	$127, %ecx
	andl	$127, %r12d
	cmpl	%r12d, 8(%rbx)
	jb	.L259
	shrb	$7, %dl
	movzbl	%cl, %ecx
	shrb	$7, %al
	movzbl	%dil, %edi
	movzbl	%dl, %edx
	movl	0(%r13,%rcx,4), %ecx
	movzbl	%al, %eax
	addq	$1, %rsi
	movq	%rdx, %r12
	negq	%r12
	xorq	%r12, %rcx
	addq	%rdx, %rcx
	movl	(%r14,%rdi,4), %edx
	movq	%rax, %rdi
	negq	%rdi
	xorq	%rdi, %rdx
	addq	%rdx, %rax
	imulq	%rax, %rcx
	addq	%rcx, %r8
	cmpq	%rsi, %rbp
	je	.L397
.L253:
	movzbl	(%r11,%rsi), %eax
	movzbl	(%r10,%rsi), %edx
	movl	%eax, %ecx
	movl	%eax, %edi
	andl	$127, %ecx
	andl	$127, %edi
	cmpl	%ecx, %r9d
	jnb	.L398
.L259:
	movl	$-4, 12(%rsp)
	jmp	.L237
	.p2align 4,,10
	.p2align 3
.L392:
	cmpq	%rax, %r15
	jnb	.L239
	cmpq	%rcx, %rdx
	jnb	.L239
	.p2align 4
	.p2align 3
.L298:
	movl	$-2, 12(%rsp)
	jmp	.L237
	.p2align 4,,10
	.p2align 3
.L248:
	movq	%r15, 72(%rsp)
	movq	24(%rsp), %r12
	xorl	%ecx, %ecx
.L265:
	movq	48(%rsp), %rax
	movzbl	(%rax), %esi
	movq	40(%rsp), %rax
	movzbl	(%rax), %r15d
	cmpl	$255, %esi
	je	.L259
	cmpl	$255, %r15d
	je	.L259
	movq	%r12, %rbp
	movl	$32, %eax
	subq	%rcx, %rbp
	cmpq	%rax, %rbp
	cmova	%rax, %rbp
	cmpq	%rcx, %r12
	je	.L399
	movq	16(%rsp), %rax
	movq	%r12, 24(%rsp)
	addq	%rcx, %rbp
	xorl	%r8d, %r8d
	movl	%esi, 60(%rsp)
	xorl	%r9d, %r9d
	movq	(%rax), %r11
	movq	(%rsp), %rax
	movl	%r15d, 64(%rsp)
	movq	(%rax), %r10
	movq	32(%rsp), %rax
	movl	8(%rax), %edi
	jmp	.L263
	.p2align 4,,10
	.p2align 3
.L261:
	movl	%eax, %r12d
	movl	%eax, %esi
	andl	$127, %r12d
	andl	$127, %esi
	cmpl	%esi, 8(%rbx)
	jb	.L259
	shrb	$7, %al
	shrb	$7, %dl
	movzbl	%r12b, %r12d
	movzbl	%dl, %edx
	movzbl	%al, %esi
	movzbl	%r15b, %eax
	movl	(%r14,%rax,4), %eax
	movq	%rdx, %r15
	negq	%r15
	xorq	%r15, %rax
	addq	%rdx, %rax
	movl	0(%r13,%r12,4), %edx
	movq	%rsi, %r12
	negq	%r12
	xorq	%r12, %rdx
	addq	%rsi, %rdx
	imulq	%rdx
	addq	%rax, %r8
	adcq	%rdx, %r9
	addq	$1, %rcx
	cmpq	%rcx, %rbp
	je	.L400
.L263:
	movzbl	(%r11,%rcx), %edx
	movzbl	(%r10,%rcx), %eax
	movl	%edx, %esi
	movl	%edx, %r15d
	andl	$127, %esi
	andl	$127, %r15d
	cmpl	%esi, %edi
	jnb	.L261
	jmp	.L259
	.p2align 4,,10
	.p2align 3
.L397:
	movl	60(%rsp), %r12d
	movl	56(%rsp), %edi
	movq	%r8, %rax
	cqto
	addl	%r15d, %r12d
	leal	(%r12,%rdi), %ecx
	testq	%rdx, %rdx
	js	.L254
	movq	%r8, %rsi
	orq	%rdx, %rsi
	je	.L250
	leaq	208(%rsp), %rdi
	movq	%r8, %rsi
	call	add_block
.L250:
	movq	24(%rsp), %rax
	addq	$1, 48(%rsp)
	movq	%rbp, %rsi
	addq	$1, 40(%rsp)
	cmpq	%rax, %rbp
	jb	.L255
	movq	64(%rsp), %r15
	jmp	.L266
	.p2align 4,,10
	.p2align 3
.L400:
	movl	60(%rsp), %esi
	movl	64(%rsp), %r15d
	movl	56(%rsp), %eax
	movq	24(%rsp), %r12
	leal	(%rsi,%r15), %ecx
	addl	%eax, %ecx
	testq	%r9, %r9
	js	.L401
	movq	%r8, %rax
	orq	%r9, %rax
	je	.L260
	movq	%r8, %rsi
	movq	%r9, %rdx
	leaq	208(%rsp), %rdi
	call	add_block
.L260:
	addq	$1, 48(%rsp)
	movq	%rbp, %rcx
	addq	$1, 40(%rsp)
	cmpq	%r12, %rbp
	jb	.L265
	movq	72(%rsp), %r15
.L266:
	movq	280(%rsp), %rsi
	movq	360(%rsp), %rcx
	cmpq	%rcx, %rsi
	jne	.L299
	movq	272(%rsp), %rsi
	movq	352(%rsp), %rcx
	cmpq	%rcx, %rsi
	jne	.L300
	movq	264(%rsp), %rsi
	movq	344(%rsp), %rcx
	cmpq	%rcx, %rsi
	jne	.L301
	movq	256(%rsp), %rsi
	movq	336(%rsp), %rcx
	cmpq	%rcx, %rsi
	jne	.L302
	movq	248(%rsp), %rsi
	movq	328(%rsp), %rcx
	cmpq	%rcx, %rsi
	jne	.L303
	movq	240(%rsp), %rsi
	movq	320(%rsp), %rcx
	cmpq	%rcx, %rsi
	jne	.L304
	movq	232(%rsp), %rsi
	movq	312(%rsp), %rcx
	cmpq	%rcx, %rsi
	jne	.L305
	movq	224(%rsp), %rsi
	movq	304(%rsp), %rcx
	cmpq	%rcx, %rsi
	jne	.L306
	movq	216(%rsp), %rsi
	movq	296(%rsp), %rcx
	cmpq	%rcx, %rsi
	jne	.L307
	movq	208(%rsp), %rsi
	movq	288(%rsp), %rcx
	xorl	%eax, %eax
	cmpq	%rcx, %rsi
	jne	.L402
.L247:
	movq	%rax, (%r15)
	jmp	.L237
.L394:
	cmpq	%rcx, %rdx
	jb	.L298
	jmp	.L242
.L393:
	cmpq	%rcx, %r12
	jb	.L298
	jmp	.L240
.L395:
	cmpq	%rcx, %rdx
	jb	.L298
	jmp	.L243
.L401:
	negq	%r8
	leaq	288(%rsp), %rdi
	adcq	$0, %r9
	movq	%r8, %rsi
	negq	%r9
	movq	%r9, %rdx
	call	add_block
	jmp	.L260
.L254:
	negq	%rax
	leaq	288(%rsp), %rdi
	adcq	$0, %rdx
	movq	%rax, %rsi
	negq	%rdx
	call	add_block
	jmp	.L250
.L292:
	movl	$-1, 12(%rsp)
	jmp	.L237
.L399:
	addq	%r12, %rbp
	jmp	.L260
.L396:
	addq	%rdi, %rbp
	jmp	.L250
.L301:
	leaq	344(%rsp), %r8
	leaq	264(%rsp), %rdi
	movl	$7, %edx
	leaq	288(%rsp), %rax
	leaq	208(%rsp), %r9
.L246:
	cmpq	%rcx, %rsi
	jb	.L309
	movq	%rdi, %r8
	movq	%rax, %rsi
	xorl	%edi, %edi
	movq	%r9, %rax
.L267:
	movq	(%rax), %r10
	movq	(%rsi), %rcx
	movq	%r10, %r9
	subq	%rcx, %r9
	cmpq	%rcx, %r10
	setb	%bpl
	movq	%r9, (%rax)
	setb	%bl
	movzbl	%bpl, %ebp
	testl	%edx, %edx
	je	.L268
	movq	8(%rax), %r11
	movq	8(%rsi), %r10
	movq	%r11, %rcx
	subq	%r10, %rcx
	subq	%rbp, %rcx
	movq	%rcx, 8(%rax)
	xorl	%ecx, %ecx
	cmpq	%r10, %r11
	sete	%cl
	andl	%ebx, %ecx
	cmpq	%r10, %r11
	movl	$1, %r10d
	cmovb	%r10d, %ecx
	cmpl	$1, %edx
	je	.L270
	movq	16(%rax), %rbx
	movq	16(%rsi), %r11
	movl	%ecx, %ebp
	movq	%rbx, %r10
	subq	%r11, %r10
	subq	%rbp, %r10
	cmpq	%r11, %rbx
	movq	%r10, 16(%rax)
	sete	%r10b
	andl	%r10d, %ecx
	cmpq	%r11, %rbx
	movl	$1, %r10d
	cmovnb	%ecx, %r10d
	cmpl	$2, %edx
	je	.L270
	movq	24(%rax), %rbp
	movq	24(%rsi), %rbx
	movl	%r10d, %r11d
	movq	%rbp, %rcx
	subq	%rbx, %rcx
	subq	%r11, %rcx
	cmpq	%rbx, %rbp
	movl	$1, %r11d
	movq	%rcx, 24(%rax)
	sete	%cl
	andl	%r10d, %ecx
	cmpq	%rbx, %rbp
	cmovnb	%ecx, %r11d
	cmpl	$3, %edx
	je	.L270
	movq	32(%rax), %r10
	movq	32(%rsi), %rbx
	movl	%r11d, %ebp
	movq	%r10, %rcx
	subq	%rbx, %rcx
	subq	%rbp, %rcx
	movq	%rcx, 32(%rax)
	movl	$1, %ecx
	cmpq	%rbx, %r10
	jb	.L273
	cmpq	%r10, %rbx
	sete	%cl
	andl	%r11d, %ecx
.L273:
	cmpl	$4, %edx
	je	.L270
	movq	40(%rax), %r11
	movq	40(%rsi), %rbx
	movl	%ecx, %ebp
	movq	%r11, %r10
	subq	%rbx, %r10
	subq	%rbp, %r10
	movq	%r10, 40(%rax)
	movl	$1, %r10d
	cmpq	%rbx, %r11
	jb	.L274
	cmpq	%r11, %rbx
	sete	%r10b
	andl	%ecx, %r10d
.L274:
	cmpl	$5, %edx
	je	.L270
	movq	48(%rax), %r11
	movq	48(%rsi), %rbx
	movl	%r10d, %ebp
	movq	%r11, %rcx
	subq	%rbx, %rcx
	subq	%rbp, %rcx
	movq	%rcx, 48(%rax)
	movl	$1, %ecx
	cmpq	%rbx, %r11
	jb	.L275
	cmpq	%r11, %rbx
	sete	%cl
	andl	%r10d, %ecx
.L275:
	cmpl	$6, %edx
	je	.L270
	movq	56(%rax), %r11
	movq	56(%rsi), %rbx
	movl	%ecx, %ebp
	movq	%r11, %r10
	subq	%rbx, %r10
	subq	%rbp, %r10
	movq	%r10, 56(%rax)
	movl	$1, %r10d
	cmpq	%rbx, %r11
	jb	.L276
	cmpq	%r11, %rbx
	sete	%r10b
	andl	%ecx, %r10d
.L276:
	cmpl	$7, %edx
	je	.L270
	movq	64(%rax), %rbx
	movq	64(%rsi), %r11
	movl	%r10d, %ebp
	movq	%rbx, %rcx
	subq	%r11, %rcx
	subq	%rbp, %rcx
	cmpq	%r11, %rbx
	movq	%rcx, 64(%rax)
	sete	%cl
	andl	%ecx, %r10d
	cmpq	%r11, %rbx
	movl	$1, %ecx
	cmovnb	%r10, %rcx
	cmpl	$9, %edx
	jne	.L270
	movq	72(%rax), %r10
	subq	72(%rsi), %r10
	movq	%r10, %rsi
	subq	%rcx, %rsi
	movq	%rsi, 72(%rax)
.L270:
	movq	(%r8), %rcx
	testq	%rcx, %rcx
	jne	.L403
.L279:
	leal	-1(%rdx), %ecx
	movq	%rcx, %rdx
	movq	(%rax,%rcx,8), %rcx
	testq	%rcx, %rcx
	je	.L279
.L278:
	bsrq	%rcx, %rcx
	movl	%edx, %esi
	xorq	$63, %rcx
	sall	$6, %esi
	subl	%ecx, %esi
	leal	63(%rsi), %r8d
	cmpl	$52, %r8d
	ja	.L280
	movl	$52, %ecx
	subl	%r8d, %ecx
	salq	%cl, %r9
.L281:
	leal	799(%rsi), %eax
	salq	$52, %rax
	addq	%r9, %rax
	orq	%rdi, %rax
	jmp	.L247
.L309:
	movabsq	$-9223372036854775808, %rdi
	movq	%r9, %rsi
	jmp	.L267
.L403:
	bsrq	%rcx, %rcx
	movl	%edx, %esi
	xorq	$63, %rcx
	sall	$6, %esi
	subl	%ecx, %esi
.L280:
	leal	11(%rsi), %ecx
	movl	%ecx, %r8d
	shrl	$6, %r8d
	movl	%r8d, %r9d
	movq	(%rax,%r9,8), %r9
	shrq	%cl, %r9
	andl	$63, %ecx
	movl	%ecx, %r10d
	je	.L282
	cmpl	%edx, %r8d
	jnb	.L282
	leal	1(%r8), %edx
	movl	$64, %ecx
	movq	(%rax,%rdx,8), %rdx
	subl	%r10d, %ecx
	salq	%cl, %rdx
	orq	%rdx, %r9
.L282:
	leal	10(%rsi), %edx
	movl	%edx, %r10d
	movl	%edx, %ecx
	shrl	$6, %r10d
	andl	$63, %ecx
	movl	%r10d, %r8d
	movq	(%rax,%r8,8), %r11
	btq	%rdx, %r11
	jnc	.L281
	movq	$-1, %r8
	salq	%cl, %r8
	movq	%r8, %rcx
	notq	%rcx
	andq	%r11, %rcx
	testl	%r10d, %r10d
	je	.L283
	cmpl	$1, %r10d
	je	.L318
	shrl	$7, %edx
	movq	%rax, %r8
	pxor	%xmm0, %xmm0
	movl	%edx, %r11d
	salq	$4, %r11
	leaq	(%r11,%rax), %rbx
	andb	$16, %r11b
	je	.L285
	leaq	16(%rax), %r8
	movdqa	(%rax), %xmm0
	cmpq	%r8, %rbx
	je	.L387
.L285:
	por	(%r8), %xmm0
	addq	$32, %r8
	por	-16(%r8), %xmm0
	cmpq	%r8, %rbx
	jne	.L285
.L387:
	movdqa	%xmm0, %xmm1
	addl	%edx, %edx
	psrldq	$8, %xmm1
	por	%xmm1, %xmm0
	movq	%xmm0, %r8
	orq	%r8, %rcx
	cmpl	%edx, %r10d
	je	.L283
.L284:
	orq	(%rax,%rdx,8), %rcx
.L283:
	movq	%r9, %rdx
	movl	$1, %eax
	andl	$1, %edx
	testq	%rcx, %rcx
	cmove	%edx, %eax
	cltq
	addq	%rax, %r9
	jmp	.L281
.L300:
	leaq	352(%rsp), %r8
	leaq	272(%rsp), %rdi
	movl	$8, %edx
	leaq	288(%rsp), %rax
	leaq	208(%rsp), %r9
	jmp	.L246
.L299:
	leaq	360(%rsp), %r8
	leaq	280(%rsp), %rdi
	movl	$9, %edx
	leaq	288(%rsp), %rax
	leaq	208(%rsp), %r9
	jmp	.L246
.L402:
	leaq	288(%rsp), %rax
	leaq	208(%rsp), %r9
	xorl	%edx, %edx
	movq	%rax, %r8
	movq	%r9, %rdi
	jmp	.L246
.L307:
	leaq	296(%rsp), %r8
	leaq	216(%rsp), %rdi
	movl	$1, %edx
	leaq	288(%rsp), %rax
	leaq	208(%rsp), %r9
	jmp	.L246
.L302:
	leaq	336(%rsp), %r8
	leaq	256(%rsp), %rdi
	movl	$6, %edx
	leaq	288(%rsp), %rax
	leaq	208(%rsp), %r9
	jmp	.L246
.L268:
	movq	(%r8), %rcx
	testq	%rcx, %rcx
	je	.L279
	jmp	.L278
.L306:
	leaq	304(%rsp), %r8
	leaq	224(%rsp), %rdi
	movl	$2, %edx
	leaq	288(%rsp), %rax
	leaq	208(%rsp), %r9
	jmp	.L246
.L305:
	leaq	312(%rsp), %r8
	leaq	232(%rsp), %rdi
	movl	$3, %edx
	leaq	288(%rsp), %rax
	leaq	208(%rsp), %r9
	jmp	.L246
.L304:
	leaq	320(%rsp), %r8
	leaq	240(%rsp), %rdi
	movl	$4, %edx
	leaq	288(%rsp), %rax
	leaq	208(%rsp), %r9
	jmp	.L246
.L303:
	leaq	328(%rsp), %r8
	leaq	248(%rsp), %rdi
	movl	$5, %edx
	leaq	288(%rsp), %rax
	leaq	208(%rsp), %r9
	jmp	.L246
.L318:
	xorl	%edx, %edx
	jmp	.L284
	.size	kru_kfp_dot, .-kru_kfp_dot
	.section	.rodata
	.align 32
	.type	dot_magnitude, @object
	.size	dot_magnitude, 1024
dot_magnitude:
	.long	0
	.long	1
	.long	2
	.long	3
	.long	4
	.long	5
	.long	6
	.long	7
	.long	8
	.long	9
	.long	10
	.long	11
	.long	12
	.long	13
	.long	14
	.long	15
	.long	16
	.long	18
	.long	20
	.long	22
	.long	24
	.long	26
	.long	28
	.long	30
	.long	32
	.long	36
	.long	40
	.long	44
	.long	48
	.long	52
	.long	56
	.long	60
	.long	64
	.long	72
	.long	80
	.long	88
	.long	96
	.long	104
	.long	112
	.long	120
	.long	128
	.long	144
	.long	160
	.long	176
	.long	192
	.long	208
	.long	224
	.long	240
	.long	256
	.long	288
	.long	320
	.long	352
	.long	384
	.long	416
	.long	448
	.long	480
	.long	512
	.long	576
	.long	640
	.long	704
	.long	768
	.long	832
	.long	896
	.long	960
	.long	1024
	.long	1152
	.long	1280
	.long	1408
	.long	1536
	.long	1664
	.long	1792
	.long	1920
	.long	2048
	.long	2304
	.long	2560
	.long	2816
	.long	3072
	.long	3328
	.long	3584
	.long	3840
	.long	4096
	.long	4608
	.long	5120
	.long	5632
	.long	6144
	.long	6656
	.long	7168
	.long	7680
	.long	8192
	.long	9216
	.long	10240
	.long	11264
	.long	12288
	.long	13312
	.long	14336
	.long	15360
	.long	16384
	.long	18432
	.long	20480
	.long	22528
	.long	24576
	.long	26624
	.long	28672
	.long	30720
	.long	32768
	.long	36864
	.long	40960
	.long	45056
	.long	49152
	.long	53248
	.long	57344
	.long	61440
	.long	65536
	.long	73728
	.long	81920
	.long	90112
	.long	98304
	.long	106496
	.long	114688
	.long	122880
	.long	131072
	.long	147456
	.long	163840
	.long	180224
	.long	196608
	.long	212992
	.long	229376
	.long	0
	.long	0
	.long	1
	.long	2
	.long	3
	.long	4
	.long	5
	.long	6
	.long	7
	.long	8
	.long	10
	.long	12
	.long	14
	.long	16
	.long	20
	.long	24
	.long	28
	.long	32
	.long	40
	.long	48
	.long	56
	.long	64
	.long	80
	.long	96
	.long	112
	.long	128
	.long	160
	.long	192
	.long	224
	.long	256
	.long	320
	.long	384
	.long	448
	.long	512
	.long	640
	.long	768
	.long	896
	.long	1024
	.long	1280
	.long	1536
	.long	1792
	.long	2048
	.long	2560
	.long	3072
	.long	3584
	.long	4096
	.long	5120
	.long	6144
	.long	7168
	.long	8192
	.long	10240
	.long	12288
	.long	14336
	.long	16384
	.long	20480
	.long	24576
	.long	28672
	.long	32768
	.long	40960
	.long	49152
	.long	57344
	.long	65536
	.long	81920
	.long	98304
	.long	114688
	.long	131072
	.long	163840
	.long	196608
	.long	229376
	.long	262144
	.long	327680
	.long	393216
	.long	458752
	.long	524288
	.long	655360
	.long	786432
	.long	917504
	.long	1048576
	.long	1310720
	.long	1572864
	.long	1835008
	.long	2097152
	.long	2621440
	.long	3145728
	.long	3670016
	.long	4194304
	.long	5242880
	.long	6291456
	.long	7340032
	.long	8388608
	.long	10485760
	.long	12582912
	.long	14680064
	.long	16777216
	.long	20971520
	.long	25165824
	.long	29360128
	.long	33554432
	.long	41943040
	.long	50331648
	.long	58720256
	.long	67108864
	.long	83886080
	.long	100663296
	.long	117440512
	.long	134217728
	.long	167772160
	.long	201326592
	.long	234881024
	.long	268435456
	.long	335544320
	.long	402653184
	.long	469762048
	.long	536870912
	.long	671088640
	.long	805306368
	.long	939524096
	.long	1073741824
	.long	1342177280
	.long	1610612736
	.long	1879048192
	.long	-2147483648
	.long	-1610612736
	.long	-1073741824
	.long	-536870912
	.long	0
	.long	0
	.long	0
	.long	0
	.align 32
	.type	formats, @object
	.size	formats, 32
formats:
	.long	3
	.long	7
	.long	126
	.long	8
	.long	2
	.long	15
	.long	123
	.long	15
	.section	.note.GNU-stack,"",@progbits
