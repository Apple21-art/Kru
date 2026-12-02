	.file	"toom52.c"
	.text
	.p2align 4
	.type	signed_divsmall, @function
signed_divsmall:
	xorl	%ecx, %ecx
	movq	%rdi, %rax
	rep bsfl	%edx, %ecx
	shrl	%cl, %edx
	testl	%ecx, %ecx
	jne	.L2
	leaq	0(,%rsi,8), %r9
.L5:
	movl	%edx, %esi
	movl	$2, %r8d
	addq	%rax, %r9
	movq	%rsi, %rcx
	movq	%r8, %rdx
	imulq	%rsi, %rcx
	subq	%rcx, %rdx
	movq	%r8, %rcx
	imulq	%rsi, %rdx
	movq	%rdx, %rdi
	imulq	%rsi, %rdi
	subq	%rdi, %rcx
	movq	%rsi, %rdi
	imulq	%rcx, %rdx
	movq	%r8, %rcx
	imulq	%rdx, %rdi
	subq	%rdi, %rcx
	movq	%rsi, %rdi
	imulq	%rcx, %rdx
	movq	%r8, %rcx
	imulq	%rdx, %rdi
	subq	%rdi, %rcx
	movq	%rsi, %rdi
	imulq	%rdx, %rcx
	movq	%r8, %rdx
	imulq	%rcx, %rdi
	subq	%rdi, %rdx
	xorl	%edi, %edi
	imulq	%rcx, %rdx
	movq	%rsi, %rcx
	imulq	%rdx, %rcx
	subq	%rcx, %r8
	movq	%rax, %rcx
	imulq	%rdx, %r8
	.p2align 4,,10
	.p2align 3
.L3:
	movq	(%rcx), %rax
	subq	%rdi, %rax
	imulq	%r8, %rax
	movq	%rax, (%rcx)
	mulq	%rsi
	addq	%rdi, %rax
	adcq	$0, %rdx
	addq	$8, %rcx
	movq	%rdx, %rdi
	cmpq	%rcx, %r9
	jne	.L3
	ret
	.p2align 4,,10
	.p2align 3
.L2:
	leaq	0(,%rsi,8), %r9
	movl	$64, %r10d
	shrq	%rsi
	movd	%ecx, %xmm2
	movq	-8(%rdi,%r9), %rdi
	salq	$4, %rsi
	subl	%ecx, %r10d
	movq	%r10, %xmm4
	sarq	$63, %rdi
	movq	%rdi, %xmm1
	leaq	-16(%rax,%r9), %rdi
	movq	%rdi, %r8
	punpcklqdq	%xmm1, %xmm1
	subq	%rsi, %r8
	.p2align 4,,10
	.p2align 3
.L4:
	movdqa	%xmm1, %xmm0
	movdqu	(%rdi), %xmm1
	subq	$16, %rdi
	shufpd	$1, %xmm1, %xmm1
	movdqa	%xmm1, %xmm3
	shufpd	$1, %xmm1, %xmm0
	psllq	%xmm4, %xmm0
	psrlq	%xmm2, %xmm3
	por	%xmm3, %xmm0
	shufpd	$1, %xmm0, %xmm0
	movups	%xmm0, 16(%rdi)
	cmpq	%r8, %rdi
	jne	.L4
	cmpl	$1, %edx
	ja	.L5
	ret
	.size	signed_divsmall, .-signed_divsmall
	.p2align 4
	.type	eval4pm.constprop.0, @function
eval4pm.constprop.0:
	movl	%edx, %eax
	movl	%ecx, %r11d
	pushq	%r15
	movq	%r9, %rcx
	movl	%eax, %edx
	movl	%eax, %r10d
	pushq	%r14
	imull	%eax, %edx
	pushq	%r13
	movq	%r8, %r13
	pushq	%r12
	movq	%rdi, %r12
	pushq	%rbp
	imull	%edx, %r10d
	pushq	%rbx
	movq	56(%rsp), %rdi
	movq	64(%rsp), %rbx
	testl	%r11d, %r11d
	je	.L45
	testq	%rsi, %rsi
	je	.L31
	cmpq	%r9, %rsi
	movq	%r9, %r15
	movq	%rax, -32(%rsp)
	movl	%r10d, %eax
	cmovbe	%rsi, %r15
	movq	%rdx, -72(%rsp)
	xorl	%r14d, %r14d
	xorl	%r8d, %r8d
	salq	$3, %rsi
	movq	%rax, -64(%rsp)
	xorl	%r9d, %r9d
	leaq	(%r12,%rsi), %rbp
	movq	%r15, -56(%rsp)
	leaq	0(%rbp,%rsi), %r15
	movl	%r11d, -20(%rsp)
	addq	%r15, %rsi
	movq	%rcx, -16(%rsp)
	movq	%rbp, %rcx
	movq	%rsi, -48(%rsp)
	movq	-48(%rsp), %rbp
	xorl	%esi, %esi
	movq	%r15, -40(%rsp)
	xorl	%r15d, %r15d
.L20:
	movq	-40(%rsp), %r11
	movq	-72(%rsp), %rax
	mulq	(%r11,%rsi,8)
	addq	(%r12,%rsi,8), %rax
	adcq	$0, %rdx
	addq	%rax, %r8
	movq	-32(%rsp), %rax
	adcq	%rdx, %r9
	mulq	(%rcx,%rsi,8)
	movq	%rax, %r10
	movq	%rdx, %r11
	movq	-64(%rsp), %rax
	mulq	0(%rbp,%rsi,8)
	movq	%r8, (%rdi,%rsi,8)
	movq	%r9, %r8
	addq	%rax, %r10
	movq	-56(%rsp), %rax
	adcq	%rdx, %r11
	addq	%r10, %r14
	adcq	%r11, %r15
	movq	%r14, (%rbx,%rsi,8)
	addq	$1, %rsi
	xorl	%r9d, %r9d
	movq	%r15, %r14
	xorl	%r15d, %r15d
	cmpq	%rax, %rsi
	jb	.L20
	movq	-16(%rsp), %rcx
	movl	-20(%rsp), %r11d
	cmpq	%rcx, %rsi
	jnb	.L23
	.p2align 4,,10
	.p2align 3
.L22:
	movq	%r8, (%rdi,%rsi,8)
	xorl	%r8d, %r8d
	movq	%r14, (%rbx,%rsi,8)
	addq	$1, %rsi
	xorl	%r14d, %r14d
	cmpq	%rcx, %rsi
	jb	.L22
.L23:
	movq	%rcx, %rax
	jmp	.L24
	.p2align 4,,10
	.p2align 3
.L27:
	movq	(%rdi,%rax,8), %rdx
	movq	(%rbx,%rax,8), %rsi
	cmpq	%rsi, %rdx
	jne	.L46
.L24:
	subq	$1, %rax
	jnb	.L27
	xorl	%eax, %eax
	xorl	%esi, %esi
	movq	%rax, %rdx
	.p2align 4,,10
	.p2align 3
.L28:
	movq	(%rdi,%rsi,8), %r9
	movq	(%rbx,%rsi,8), %rax
	movq	%r9, %r8
	subq	%rax, %r8
	movq	%r8, %r10
	subq	%rdx, %r10
	cmpq	%rax, %r9
	setb	%al
	cmpq	%rdx, %r8
	movq	%r10, 0(%r13,%rsi,8)
	setb	%dl
	addq	$1, %rsi
	orl	%edx, %eax
	movzbl	%al, %edx
	cmpq	%rsi, %rcx
	jne	.L28
.L29:
	popq	%rbx
	xorl	%eax, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L31:
	xorl	%r14d, %r14d
	xorl	%r8d, %r8d
	jmp	.L22
	.p2align 4,,10
	.p2align 3
.L45:
	testq	%rsi, %rsi
	je	.L30
	cmpq	%r9, %rsi
	movq	%r9, %rdi
	movl	%eax, %r15d
	movl	%r10d, %eax
	cmovbe	%rsi, %rdi
	salq	$3, %rsi
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	leaq	(%r12,%rsi), %rbp
	movq	%rdx, -72(%rsp)
	movq	%rax, -64(%rsp)
	leaq	0(%rbp,%rsi), %rbx
	leaq	(%rbx,%rsi), %r14
	xorl	%esi, %esi
.L14:
	movq	-72(%rsp), %rax
	mulq	(%rbx,%rsi,8)
	movq	%rax, %r10
	movq	%rdx, %r11
	movq	%r15, %rax
	mulq	0(%rbp,%rsi,8)
	addq	%rax, %r10
	movq	-64(%rsp), %rax
	adcq	%rdx, %r11
	addq	(%r12,%rsi,8), %r10
	adcq	$0, %r11
	mulq	(%r14,%rsi,8)
	addq	%rax, %r10
	adcq	%rdx, %r11
	addq	%r10, %r8
	adcq	%r11, %r9
	movq	%r8, 0(%r13,%rsi,8)
	addq	$1, %rsi
	movq	%r9, %r8
	xorl	%r9d, %r9d
	cmpq	%rdi, %rsi
	jb	.L14
	cmpq	%rcx, %rsi
	jnb	.L29
	.p2align 4,,10
	.p2align 3
.L16:
	movq	%r8, 0(%r13,%rsi,8)
	addq	$1, %rsi
	xorl	%r8d, %r8d
	cmpq	%rcx, %rsi
	jb	.L16
	jmp	.L29
	.p2align 4,,10
	.p2align 3
.L46:
	xorl	%eax, %eax
	cmpq	%rdx, %rsi
	movl	$0, %esi
	movq	%rax, %rdx
	jb	.L28
	.p2align 4,,10
	.p2align 3
.L26:
	movq	(%rbx,%rsi,8), %r9
	movq	(%rdi,%rsi,8), %rax
	movq	%r9, %r8
	subq	%rax, %r8
	movq	%r8, %r10
	subq	%rdx, %r10
	cmpq	%rax, %r9
	setb	%al
	cmpq	%rdx, %r8
	movq	%r10, 0(%r13,%rsi,8)
	setb	%dl
	addq	$1, %rsi
	orl	%edx, %eax
	movzbl	%al, %edx
	cmpq	%rsi, %rcx
	jne	.L26
	popq	%rbx
	movl	%r11d, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L30:
	xorl	%r8d, %r8d
	jmp	.L16
	.size	eval4pm.constprop.0, .-eval4pm.constprop.0
	.p2align 4
	.type	signed_divsmall.constprop.0, @function
signed_divsmall.constprop.0:
	movabsq	$-6148914691236517205, %r8
	leaq	(%rdi,%rsi,8), %r9
	xorl	%ecx, %ecx
	movl	$3, %esi
	.p2align 4,,10
	.p2align 3
.L48:
	movq	(%rdi), %rax
	subq	%rcx, %rax
	imulq	%r8, %rax
	movq	%rax, (%rdi)
	mulq	%rsi
	addq	%rcx, %rax
	adcq	$0, %rdx
	addq	$8, %rdi
	movq	%rdx, %rcx
	cmpq	%rdi, %r9
	jne	.L48
	ret
	.size	signed_divsmall.constprop.0, .-signed_divsmall.constprop.0
	.p2align 4
	.type	signed_divsmall.constprop.1, @function
signed_divsmall.constprop.1:
	leaq	0(,%rsi,8), %rax
	shrq	%rsi
	movq	-8(%rdi,%rax), %rcx
	leaq	-16(%rdi,%rax), %rax
	salq	$4, %rsi
	movq	%rax, %rdx
	sarq	$63, %rcx
	subq	%rsi, %rdx
	movq	%rcx, %xmm1
	punpcklqdq	%xmm1, %xmm1
.L51:
	movdqa	%xmm1, %xmm0
	movdqu	(%rax), %xmm1
	subq	$16, %rax
	shufpd	$1, %xmm1, %xmm1
	movdqa	%xmm1, %xmm2
	shufpd	$1, %xmm1, %xmm0
	psllq	$62, %xmm0
	psrlq	$2, %xmm2
	por	%xmm2, %xmm0
	shufpd	$1, %xmm0, %xmm0
	movups	%xmm0, 16(%rax)
	cmpq	%rax, %rdx
	jne	.L51
	ret
	.size	signed_divsmall.constprop.1, .-signed_divsmall.constprop.1
	.p2align 4
	.type	signed_divsmall.constprop.2, @function
signed_divsmall.constprop.2:
	leaq	0(,%rsi,8), %rax
	shrq	%rsi
	movq	-8(%rdi,%rax), %rcx
	leaq	-16(%rdi,%rax), %rax
	salq	$4, %rsi
	movq	%rax, %rdx
	sarq	$63, %rcx
	subq	%rsi, %rdx
	movq	%rcx, %xmm1
	punpcklqdq	%xmm1, %xmm1
.L54:
	movdqa	%xmm1, %xmm0
	movdqu	(%rax), %xmm1
	subq	$16, %rax
	shufpd	$1, %xmm1, %xmm1
	movdqa	%xmm1, %xmm2
	shufpd	$1, %xmm1, %xmm0
	psllq	$63, %xmm0
	psrlq	$1, %xmm2
	por	%xmm2, %xmm0
	shufpd	$1, %xmm0, %xmm0
	movups	%xmm0, 16(%rax)
	cmpq	%rax, %rdx
	jne	.L54
	ret
	.size	signed_divsmall.constprop.2, .-signed_divsmall.constprop.2
	.p2align 4
	.type	karatsuba_sum, @function
karatsuba_sum:
	pushq	%r15
	movq	%rsi, %r11
	pushq	%r14
	pushq	%r13
	movq	%rdi, %r13
	pushq	%r12
	pushq	%rbp
	movq	%rdx, %rbp
	pushq	%rbx
	subq	$72, %rsp
	movq	%rcx, (%rsp)
	cmpq	$16, %rcx
	jbe	.L132
	movq	%rcx, %rax
	movq	%rcx, %r12
	movq	%r8, 40(%rsp)
	shrq	%rax
	movq	%r11, 32(%rsp)
	subq	%rax, %r12
	movq	%rax, %rbx
	movq	%rax, %rcx
	leaq	1(%r12), %rsi
	movq	%rsi, 8(%rsp)
	movq	%r11, %rsi
	call	karatsuba_sum
	movq	32(%rsp), %r11
	movq	%rbx, %rax
	movq	40(%rsp), %r9
	leaq	0(,%rbx,8), %rcx
	salq	$4, %rax
	movq	%rbx, 16(%rsp)
	leaq	(%r11,%rcx), %r10
	leaq	0(%rbp,%rax), %r15
	movq	%rcx, 24(%rsp)
	movq	%r9, %r8
	leaq	0(%r13,%rcx), %r14
	movq	%r10, %rsi
	movq	%r12, %rcx
	movq	%r15, %rdx
	movq	%r14, %rdi
	movq	%r9, 32(%rsp)
	movq	%r11, 48(%rsp)
	movq	%r10, 40(%rsp)
	call	karatsuba_sum
	movq	8(%rsp), %rsi
	movq	32(%rsp), %r9
	leaq	0(,%rsi,8), %rcx
	salq	$4, %rsi
	leaq	(%r9,%rcx), %rdi
	leaq	(%rdi,%rcx), %rbx
	leaq	(%rbx,%rsi), %rsi
	movq	%rsi, 32(%rsp)
	testq	%r12, %r12
	je	.L58
	movq	16(%rsp), %rax
	movq	48(%rsp), %r11
	movq	%r15, 56(%rsp)
	movq	%rdi, %r10
	movq	40(%rsp), %r15
	movq	%rbx, 40(%rsp)
	movq	%r13, %rdi
	movq	%rcx, %r13
	cmpq	%r12, %rax
	movq	%rax, %r8
	cmova	%r12, %r8
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L59:
	movq	(%rdi,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	(%r14,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r9,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %rsi
	jb	.L59
	movq	%r10, %rdi
	movq	40(%rsp), %rbx
	movq	%r15, %r10
	movq	%r13, %rcx
	movq	56(%rsp), %r15
	cmpq	%r12, %rsi
	jnb	.L62
	.p2align 4,,10
	.p2align 3
.L61:
	addq	(%r14,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r12
	jne	.L61
.L62:
	movq	%rax, -8(%r9,%rcx)
	movq	%r8, %r14
	leaq	-8(%rcx), %r13
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %r8
.L64:
	movq	(%r11,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	(%r10,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%rdi,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r14, %rsi
	jb	.L64
	movq	%r8, %rbx
	cmpq	%r12, %rsi
	jnb	.L67
	.p2align 4,,10
	.p2align 3
.L66:
	addq	(%r10,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%rdi,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r12
	jne	.L66
.L67:
	addq	%rdi, %r13
	movq	%rax, %r12
.L63:
	movq	8(%rsp), %r14
	movq	%r12, 0(%r13)
	movq	%rdi, %rsi
	movq	%rbx, %rdx
	movq	32(%rsp), %r8
	movq	%r9, %rdi
	movq	%r14, %rcx
	call	karatsuba_sum
	movq	(%rsp), %rsi
	movq	%r14, %rcx
	xorl	%eax, %eax
	addq	%rcx, %rcx
	xorl	%edi, %edi
	andq	$-2, %rsi
	.p2align 4,,10
	.p2align 3
.L68:
	movq	(%rbx,%rdi,8), %r9
	movq	0(%rbp,%rdi,8), %r8
	xorl	%r10d, %r10d
	movq	%r9, %rdx
	subq	%rax, %rdx
	subq	%r8, %rdx
	cmpq	%r8, %r9
	sete	%r10b
	movq	%rdx, (%rbx,%rdi,8)
	andq	%r10, %rax
	cmpq	%r8, %r9
	setb	%r8b
	addq	$1, %rdi
	movzbl	%r8b, %r8d
	orq	%r8, %rax
	cmpq	%rdi, %rsi
	jne	.L68
	cmpq	%rcx, %rsi
	jnb	.L84
	testq	%rax, %rax
	je	.L84
	.p2align 4,,10
	.p2align 3
.L69:
	movq	(%rbx,%rsi,8), %rax
	leaq	-1(%rax), %rdx
	movq	%rdx, (%rbx,%rsi,8)
	addq	$1, %rsi
	testq	%rax, %rax
	jne	.L74
	cmpq	%rcx, %rsi
	jb	.L69
.L74:
	leaq	-2(%rcx), %rsi
.L71:
	xorl	%eax, %eax
	xorl	%edi, %edi
	.p2align 4,,10
	.p2align 3
.L77:
	movq	(%rbx,%rdi,8), %r9
	movq	(%r15,%rdi,8), %r8
	xorl	%r10d, %r10d
	movq	%r9, %rdx
	subq	%rax, %rdx
	subq	%r8, %rdx
	cmpq	%r8, %r9
	sete	%r10b
	movq	%rdx, (%rbx,%rdi,8)
	andq	%r10, %rax
	cmpq	%r8, %r9
	setb	%r8b
	addq	$1, %rdi
	movzbl	%r8b, %r8d
	orq	%r8, %rax
	cmpq	%rsi, %rdi
	jne	.L77
	cmpq	%rcx, %rsi
	jnb	.L72
	testq	%rax, %rax
	je	.L72
	.p2align 4,,10
	.p2align 3
.L78:
	movq	(%rbx,%rsi,8), %rax
	leaq	-1(%rax), %rdx
	movq	%rdx, (%rbx,%rsi,8)
	addq	$1, %rsi
	testq	%rax, %rax
	jne	.L72
	cmpq	%rcx, %rsi
	jb	.L78
.L72:
	movq	(%rsp), %rsi
	movq	16(%rsp), %rax
	addq	%rsi, %rsi
	subq	%rax, %rsi
	movq	24(%rsp), %rax
	addq	%rax, %rbp
	cmpq	%rsi, %rcx
	cmova	%rsi, %rcx
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	testq	%rcx, %rcx
	je	.L56
	.p2align 4,,10
	.p2align 3
.L75:
	movq	(%rbx,%r8,8), %r10
	xorl	%r11d, %r11d
	addq	0(%rbp,%r8,8), %r10
	adcq	$0, %r11
	addq	%r10, %rax
	adcq	%r11, %rdx
	movq	%rax, 0(%rbp,%r8,8)
	addq	$1, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %rcx
	jne	.L75
	cmpq	%rsi, %rcx
	jnb	.L56
	movq	%rax, %rdi
	orq	%rdx, %rdi
	je	.L56
	.p2align 4,,10
	.p2align 3
.L81:
	addq	0(%rbp,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, 0(%rbp,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %r9
	xorl	%edx, %edx
	movq	%r9, %rdi
	andl	$1, %edi
	je	.L56
	cmpq	%rsi, %rcx
	jb	.L81
.L56:
	addq	$72, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L132:
	addq	$72, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	kru_base140
.L84:
	movq	%rcx, %rsi
	subq	$2, %rsi
	je	.L72
	jmp	.L71
	.p2align 4,,10
	.p2align 3
.L58:
	movq	$0, (%r9)
	movq	%rdi, %r13
	jmp	.L63
	.size	karatsuba_sum, .-karatsuba_sum
	.p2align 4
	.type	needed_work, @function
needed_work:
	movq	%rdi, %rdx
	xorl	%ecx, %ecx
	movabsq	$-6148914691236517205, %rdi
	cmpq	$16, %rdx
	jbe	.L133
	.p2align 4,,10
	.p2align 3
.L135:
	cmpq	$511, %rdx
	jbe	.L136
	cmpq	$-1, %rdx
	je	.L142
	addq	$2, %rdx
	movq	%rdx, %rax
	mulq	%rdi
	shrq	%rdx
	addq	$2, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	(%rcx,%rax,4), %rcx
	cmpq	$16, %rdx
	ja	.L143
.L133:
	movq	%rcx, %rax
	ret
	.p2align 4,,10
	.p2align 3
.L143:
	cmpq	$511, %rdx
	jbe	.L136
.L144:
	addq	$2, %rdx
	movq	%rdx, %rax
	mulq	%rdi
	shrq	%rdx
	addq	$2, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	(%rcx,%rax,4), %rcx
	cmpq	$511, %rdx
	ja	.L144
.L136:
	movq	%rdx, %rax
	leaq	1(%rdx), %rsi
	shrq	%rax
	subq	%rax, %rsi
	movq	%rsi, %rdx
	leaq	(%rcx,%rsi,4), %rcx
	cmpq	$16, %rsi
	ja	.L135
	movq	%rcx, %rax
	ret
	.p2align 4,,10
	.p2align 3
.L142:
	addq	$66, %rcx
	movq	%rcx, %rax
	ret
	.size	needed_work, .-needed_work
	.p2align 4
	.type	toom3, @function
toom3:
	pushq	%r15
	leaq	2(%rcx), %rax
	pushq	%r14
	movq	%r8, %r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$184, %rsp
	movq	%rdx, 64(%rsp)
	movabsq	$-6148914691236517205, %rdx
	movq	%rax, 72(%rsp)
	mulq	%rdx
	movq	%rdi, 24(%rsp)
	movq	%rsi, 32(%rsp)
	shrq	%rdx
	movq	%rcx, (%rsp)
	leaq	2(%rdx), %rax
	movq	%rdx, %r9
	movq	%rax, %rdi
	movq	%rax, 8(%rsp)
	leaq	(%rax,%rax), %r15
	salq	$3, %rax
	salq	$4, %rdi
	movq	%rax, 96(%rsp)
	leaq	(%r8,%rdi), %r13
	movq	%rdi, 56(%rsp)
	leaq	0(%r13,%rdi), %rbx
	leaq	(%rbx,%rdi), %r11
	leaq	(%r11,%rdi), %r10
	leaq	(%r10,%rdi), %rbp
	leaq	0(%rbp,%rax), %r12
	addq	%r12, %rax
	cmpq	%rdx, %rcx
	movq	%rax, 16(%rsp)
	movq	%rcx, %rax
	cmova	%rdx, %rax
	testq	%rax, %rax
	jne	.L327
	leaq	0(,%r9,4), %rdi
	movq	8(%rsp), %rsi
	xorl	%edx, %edx
	movq	%rdi, 48(%rsp)
.L228:
	leaq	(%rdi,%r9), %rcx
	movq	%rsi, %rdi
	pxor	%xmm0, %xmm0
	shrq	%rdi
	leaq	20(%rdx,%rcx,2), %rcx
	salq	$4, %rdi
	leaq	(%r14,%rcx,8), %rcx
	leaq	(%rdi,%rcx), %r8
	andl	$16, %edi
	je	.L156
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %r8
	je	.L305
	.p2align 4,,10
	.p2align 3
.L156:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rcx, %r8
	jne	.L156
.L305:
	movq	%rsi, %rcx
	andq	$-2, %rcx
	addq	%rcx, %rdx
	andl	$1, %esi
	je	.L159
	movq	$0, 0(%rbp,%rdx,8)
.L159:
	testq	%rax, %rax
	jne	.L155
	movq	8(%rsp), %rcx
.L227:
	movq	48(%rsp), %rdi
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	leaq	(%rdi,%r9), %rdx
	salq	$4, %rsi
	leaq	22(%r9,%rdx,2), %rdx
	addq	%rax, %rdx
	leaq	(%r14,%rdx,8), %rdx
	leaq	(%rsi,%rdx), %rdi
	andl	$16, %esi
	je	.L168
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L314
	.p2align 4,,10
	.p2align 3
.L168:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L168
.L314:
	testb	$1, %cl
	je	.L170
	andq	$-2, %rcx
	addq	%rcx, %rax
.L167:
	movq	$0, (%r12,%rax,8)
.L170:
	leaq	-4(%r15), %rax
	movq	%r10, 120(%rsp)
	movq	%r14, %rdx
	movq	%r12, %rsi
	movq	%rax, 40(%rsp)
	movq	16(%rsp), %r8
	movq	%rbp, %rdi
	cmpq	$511, 8(%rsp)
	movq	8(%rsp), %rcx
	movq	%r11, 104(%rsp)
	movq	%r9, 80(%rsp)
	jbe	.L328
	call	toom3
	movq	80(%rsp), %rdx
	movq	(%rsp), %rsi
	movl	$1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	80(%rsp), %rdx
	movq	(%rsp), %rsi
	movl	$1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %r8
	movq	%r13, %rdx
	movq	%r12, %rsi
	movq	8(%rsp), %rcx
	movq	%rbp, %rdi
	call	toom3
	movq	80(%rsp), %rdx
	movq	(%rsp), %rsi
	movl	$2, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	80(%rsp), %rdx
	movq	(%rsp), %rsi
	movl	$2, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %r8
	movq	%rbx, %rdx
	movq	%r12, %rsi
	movq	8(%rsp), %rcx
	movq	%rbp, %rdi
	call	toom3
	movq	80(%rsp), %r9
	movq	(%rsp), %rsi
	movl	$-1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	movq	%r9, %rdx
	movq	%r9, 88(%rsp)
	call	kru_eval3_145
	movq	88(%rsp), %r9
	movq	(%rsp), %rsi
	movl	$-1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	movl	%eax, 80(%rsp)
	movq	%r9, %rdx
	movq	%r9, 112(%rsp)
	call	kru_eval3_145
	movq	16(%rsp), %r8
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	8(%rsp), %rcx
	movq	104(%rsp), %rdx
	movl	%eax, 88(%rsp)
	call	toom3
	movq	120(%rsp), %r10
	movq	112(%rsp), %r9
	movq	104(%rsp), %r11
.L174:
	movq	8(%rsp), %rax
	movq	24(%rsp), %rsi
	cmpq	%rax, %r9
	movq	%rax, %rcx
	movq	56(%rsp), %rax
	cmovbe	%r9, %rcx
	subq	$32, %rax
	movq	%rax, 56(%rsp)
	addq	%rax, %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L179:
	movq	40(%rsp), %rdi
	leaq	(%rax,%rdi), %rdx
	movq	(%rsp), %rdi
	cmpq	%rdi, %rdx
	jnb	.L176
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L179
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rax
	jnb	.L184
	.p2align 4,,10
	.p2align 3
.L187:
	movq	%r9, %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L180
	cmpq	%rcx, 8(%rsp)
	jb	.L180
	addq	$2, %rdx
	cmpq	%rcx, 8(%rsp)
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L175
	.p2align 4,,10
	.p2align 3
.L176:
	movq	$0, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L179
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rax
	jb	.L187
.L184:
	movq	8(%rsp), %rax
	movq	32(%rsp), %rsi
	movq	40(%rsp), %rdi
	movq	(%rsp), %r8
	cmpq	%rax, %r9
	movq	%rax, %rcx
	movq	56(%rsp), %rax
	cmovbe	%r9, %rcx
	addq	%rax, %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L191:
	leaq	(%rax,%rdi), %rdx
	cmpq	%r8, %rdx
	jnb	.L188
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L191
.L190:
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rax
	jnb	.L195
	movq	%r9, %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	jne	.L329
	.p2align 4,,10
	.p2align 3
.L192:
	movq	$0, (%r12,%rax,8)
.L195:
	movq	8(%rsp), %rcx
	movq	%r11, 32(%rsp)
	movq	%r10, %rdx
	movq	%r12, %rsi
	movq	%r9, 24(%rsp)
	movq	16(%rsp), %r8
	movq	%rbp, %rdi
	cmpq	$511, 8(%rsp)
	movq	%r10, 8(%rsp)
	jbe	.L330
	call	toom3
	movq	32(%rsp), %r11
	movq	24(%rsp), %r9
	movq	8(%rsp), %r10
.L199:
	movq	48(%rsp), %rax
	leaq	0(,%r15,8), %rdx
	addq	%r9, %rax
	salq	$4, %rax
	leaq	160(%r14,%rax), %rcx
	xorl	%eax, %eax
.L200:
	movdqu	0(%r13,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L200
	movl	88(%rsp), %edi
	xorl	%eax, %eax
	xorl	%edx, %edx
	cmpl	%edi, 80(%rsp)
	je	.L233
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L202:
	movq	0(%rbp,%rcx,8), %rdi
	addq	(%r11,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, 0(%rbp,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L202
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L203:
	movq	(%r11,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	0(%r13,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, 0(%r13,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r15, %rsi
	jb	.L203
	movq	%rdi, %rbx
.L206:
	movq	56(%rsp), %rax
	leaq	-32(%rbp), %rsi
	leaq	0(%rbp,%rax), %rdx
	xorl	%eax, %eax
.L204:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L204
	movq	56(%rsp), %rax
	leaq	-32(%r13), %rsi
	leaq	0(%r13,%rax), %rdx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L207:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L207
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L208:
	movq	0(%rbp,%rcx,8), %rdi
	addq	(%r14,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, 0(%rbp,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L208
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L209:
	movq	0(%rbp,%rcx,8), %rdi
	addq	(%r10,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, 0(%rbp,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L209
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L210:
	movq	(%rbx,%rax,8), %rcx
	addq	(%r14,%rax,8), %rsi
	adcq	$0, %rdi
	movq	%rsi, %rdx
	movq	%rcx, %r8
	subq	%rsi, %r8
	movq	%rdi, %rsi
	xorl	%edi, %edi
	cmpq	%rdx, %rcx
	setb	%dl
	movq	%r8, (%rbx,%rax,8)
	movzbl	%dl, %edx
	addq	%rdx, %rsi
	adcq	$0, %rdi
	addq	$1, %rax
	cmpq	%r15, %rax
	jb	.L210
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L211:
	movq	(%r10,%rcx,8), %rsi
	xorl	%edi, %edi
	shldq	$4, %rsi, %rdi
	salq	$4, %rsi
	addq	%rsi, %rax
	adcq	%rdi, %rdx
	movq	(%rbx,%rcx,8), %rdi
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, (%rbx,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L211
	movq	56(%rsp), %rdx
	leaq	-32(%rbx), %rsi
	xorl	%eax, %eax
	addq	%rbx, %rdx
	.p2align 4,,10
	.p2align 3
.L212:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L212
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L213:
	movq	(%rbx,%rcx,8), %rdi
	addq	0(%r13,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, (%rbx,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L213
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L214:
	movq	0(%rbp,%rcx,8), %rsi
	xorl	%edi, %edi
	shldq	$1, %rsi, %rdi
	addq	%rsi, %rsi
	addq	%rsi, %rax
	adcq	%rdi, %rdx
	movq	(%rbx,%rcx,8), %rdi
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, (%rbx,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L214
	xorl	%esi, %esi
	xorl	%ecx, %ecx
	movl	$3, %edi
	movabsq	$-6148914691236517205, %r8
	.p2align 4,,10
	.p2align 3
.L215:
	movq	(%rbx,%rcx,8), %rax
	subq	%rsi, %rax
	imulq	%r8, %rax
	movq	%rax, (%rbx,%rcx,8)
	mulq	%rdi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	movq	%rdx, %rsi
	cmpq	%r15, %rcx
	jb	.L215
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L216:
	movq	0(%r13,%rcx,8), %rdi
	addq	(%rbx,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, 0(%r13,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L216
	movq	(%rsp), %r12
	addq	%r12, %r12
	je	.L220
	movq	64(%rsp), %rdi
	pxor	%xmm0, %xmm0
	movq	%rdi, %rax
	leaq	(%rdi,%r12,8), %rdx
	testb	$2, %r12b
	je	.L219
	addq	$16, %rax
	movups	%xmm0, (%rdi)
	cmpq	%rax, %rdx
	je	.L220
	.p2align 4,,10
	.p2align 3
.L219:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L219
.L220:
	movq	%r14, 128(%rsp)
	movq	96(%rsp), %r14
	movq	%r15, %r8
	leaq	128(%rsp), %r11
	movq	%r13, 136(%rsp)
	movq	%r12, %r15
	movq	64(%rsp), %rdi
	leaq	168(%rsp), %r13
	movq	%rbx, 152(%rsp)
	subq	$16, %r14
	xorl	%ebx, %ebx
	movq	%r10, 160(%rsp)
	movq	%r12, %r10
	movq	%r9, %r12
	movq	%rbp, 144(%rsp)
	jmp	.L218
	.p2align 4,,10
	.p2align 3
.L224:
	addq	$8, %r11
	addq	%r12, %rbx
	subq	%r12, %r10
	addq	%r14, %rdi
	cmpq	%r13, %r11
	je	.L331
.L218:
	cmpq	%r15, %rbx
	jnb	.L224
	cmpq	%r10, %r8
	movq	%r10, %rcx
	movq	(%r11), %rbp
	movq	%r15, (%rsp)
	cmovbe	%r8, %rcx
	movq	%r12, %r15
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%r8, %r12
	.p2align 4,,10
	.p2align 3
.L223:
	movq	0(%rbp,%rsi,8), %r8
	xorl	%r9d, %r9d
	addq	(%rdi,%rsi,8), %r8
	adcq	$0, %r9
	addq	%r8, %rax
	adcq	%r9, %rdx
	movq	%rax, (%rdi,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rcx
	jne	.L223
	movq	%r12, %r8
	movq	%r15, %r12
	movq	(%rsp), %r15
	cmpq	%r10, %rcx
	jnb	.L224
	movq	%rax, %rsi
	orq	%rdx, %rsi
	je	.L224
	movq	%rdi, %r9
	.p2align 4,,10
	.p2align 3
.L225:
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L319
	cmpq	%r10, %rcx
	jb	.L225
.L319:
	movq	%r9, %rdi
	jmp	.L224
	.p2align 4,,10
	.p2align 3
.L188:
	movq	$0, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jnb	.L190
	jmp	.L191
	.p2align 4,,10
	.p2align 3
.L331:
	addq	$184, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L328:
	call	karatsuba_sum
	movq	80(%rsp), %rdx
	movq	(%rsp), %rsi
	movl	$1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	80(%rsp), %rdx
	movq	(%rsp), %rsi
	movl	$1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %r8
	movq	%r13, %rdx
	movq	%r12, %rsi
	movq	8(%rsp), %rcx
	movq	%rbp, %rdi
	call	karatsuba_sum
	movq	80(%rsp), %rdx
	movq	(%rsp), %rsi
	movl	$2, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	80(%rsp), %rdx
	movq	(%rsp), %rsi
	movl	$2, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %r8
	movq	%rbx, %rdx
	movq	%r12, %rsi
	movq	8(%rsp), %rcx
	movq	%rbp, %rdi
	call	karatsuba_sum
	movq	80(%rsp), %r9
	movq	(%rsp), %rsi
	movl	$-1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	movq	%r9, %rdx
	movq	%r9, 88(%rsp)
	call	kru_eval3_145
	movq	88(%rsp), %r9
	movq	(%rsp), %rsi
	movl	$-1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	movl	%eax, 80(%rsp)
	movq	%r9, %rdx
	movq	%r9, 112(%rsp)
	call	kru_eval3_145
	movq	16(%rsp), %r8
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	8(%rsp), %rcx
	movq	104(%rsp), %rdx
	movl	%eax, 88(%rsp)
	call	karatsuba_sum
	cmpq	$2, 72(%rsp)
	movq	104(%rsp), %r11
	movq	112(%rsp), %r9
	movq	120(%rsp), %r10
	ja	.L174
	movq	56(%rsp), %rdi
	xorl	%eax, %eax
	movl	$2, %ecx
	subq	$32, %rdi
	movq	%rdi, 56(%rsp)
.L175:
	movq	48(%rsp), %rdi
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	leaq	(%rdi,%r9), %rdx
	salq	$4, %rsi
	leaq	20(%rax,%rdx,2), %rdx
	leaq	(%r14,%rdx,8), %rdx
	leaq	(%rsi,%rdx), %rdi
	andl	$16, %esi
	je	.L182
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L309
	.p2align 4,,10
	.p2align 3
.L182:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L182
.L309:
	movq	%rcx, %rdx
	andq	$-2, %rdx
	addq	%rdx, %rax
	andl	$1, %ecx
	je	.L186
	movq	$0, 0(%rbp,%rax,8)
.L186:
	cmpq	$2, 72(%rsp)
	ja	.L184
	xorl	%eax, %eax
	movl	$2, %ecx
.L185:
	movq	48(%rsp), %rdi
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	leaq	(%rdi,%r9), %rdx
	salq	$4, %rsi
	leaq	22(%r9,%rdx,2), %rdx
	addq	%rax, %rdx
	leaq	(%r14,%rdx,8), %rdx
	leaq	(%rsi,%rdx), %rdi
	andl	$16, %esi
	je	.L193
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	je	.L313
	.p2align 4,,10
	.p2align 3
.L193:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdx, %rdi
	jne	.L193
.L313:
	testb	$1, %cl
	je	.L195
	andq	$-2, %rcx
	addq	%rcx, %rax
	jmp	.L192
	.p2align 4,,10
	.p2align 3
.L233:
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L201:
	movq	(%r11,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	0(%rbp,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, 0(%rbp,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r15, %rsi
	jb	.L201
	movq	%rdi, %rbx
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L205:
	movq	0(%r13,%rcx,8), %rdi
	addq	(%r11,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, 0(%r13,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L205
	jmp	.L206
	.p2align 4,,10
	.p2align 3
.L330:
	call	karatsuba_sum
	movq	8(%rsp), %r10
	movq	24(%rsp), %r9
	movq	32(%rsp), %r11
	jmp	.L199
	.p2align 4,,10
	.p2align 3
.L327:
	movq	8(%rsp), %rdi
	cmpq	%rax, %rdi
	movq	%rdi, %rsi
	cmova	%rax, %rsi
	cmpq	$4, %rsi
	jbe	.L229
	leaq	0(,%rdx,4), %rdi
	leaq	(%rdi,%rdx), %rdx
	movq	%rdi, 48(%rsp)
	salq	$4, %rdx
	leaq	160(%r8,%rdx), %rcx
	movq	24(%rsp), %r8
	xorl	%edx, %edx
	leaq	8(%r8), %rdi
	cmpq	%rdi, %rcx
	jne	.L332
	movq	%r8, %rdi
.L151:
	movq	(%rdi,%rdx,8), %rcx
	movq	%rcx, 0(%rbp,%rdx,8)
	addq	$1, %rdx
	cmpq	%rsi, %rdx
	jb	.L151
.L152:
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rdx
	jnb	.L155
	movq	%r9, %rcx
	leaq	1(%rdx), %rsi
	subq	%rdx, %rcx
	cmpq	$-1, %rcx
	jne	.L333
.L234:
	movq	$0, 0(%rbp,%rdx,8)
.L155:
	movq	8(%rsp), %rdi
	cmpq	%rax, %rdi
	cmovbe	%rdi, %rax
	movq	%rax, %rcx
	cmpq	$4, %rax
	jbe	.L231
	movq	48(%rsp), %rax
	movq	32(%rsp), %rdi
	addq	%r9, %rax
	leaq	8(%rdi), %rsi
	leaq	(%r9,%rax,2), %rax
	leaq	176(%r14,%rax,8), %rdx
	xorl	%eax, %eax
	cmpq	%rsi, %rdx
	jne	.L334
	movq	%rdi, %rsi
.L165:
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L165
.L166:
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rax
	jnb	.L170
	movq	%r9, %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L167
	cmpq	%rcx, 8(%rsp)
	jb	.L167
	addq	$2, %rdx
	cmpq	%rcx, 8(%rsp)
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L227
	.p2align 4,,10
	.p2align 3
.L332:
	movq	%rsi, %rdi
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	shrq	%rdi
	salq	$4, %rdi
	.p2align 4,,10
	.p2align 3
.L148:
	movdqu	(%r8,%rdx), %xmm4
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm4, (%rcx,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	jne	.L148
	movq	%rsi, %rdx
	andq	$-2, %rdx
	andl	$1, %esi
	je	.L149
	movq	24(%rsp), %rdi
	movq	(%rdi,%rdx,8), %rcx
	movq	%rcx, 0(%rbp,%rdx,8)
	addq	$1, %rdx
	jmp	.L152
.L334:
	movq	%rcx, %rsi
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	shrq	%rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L162:
	movdqu	(%rdi,%rax), %xmm5
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm5, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rsi
	jne	.L162
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L163
	movq	32(%rsp), %rdi
	movq	(%rdi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	jmp	.L166
.L229:
	leaq	0(,%r9,4), %rdi
	xorl	%edx, %edx
	movq	%rdi, 48(%rsp)
	movq	24(%rsp), %rdi
	jmp	.L151
.L231:
	movq	32(%rsp), %rsi
	xorl	%eax, %eax
	jmp	.L165
.L333:
	cmpq	%rsi, 8(%rsp)
	jb	.L234
	addq	$2, %rcx
	cmpq	%rsi, 8(%rsp)
	movl	$1, %esi
	movq	48(%rsp), %rdi
	cmovnb	%rcx, %rsi
	jmp	.L228
	.p2align 4,,10
	.p2align 3
.L180:
	movq	$0, 0(%rbp,%rax,8)
	jmp	.L184
.L329:
	cmpq	%rcx, 8(%rsp)
	jb	.L192
	addq	$2, %rdx
	cmpq	%rcx, 8(%rsp)
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L185
	.p2align 4,,10
	.p2align 3
.L149:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm6
	movq	%xmm6, %rdx
	jmp	.L152
.L163:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm7
	movq	%xmm7, %rax
	jmp	.L166
	.size	toom3, .-toom3
	.p2align 4
	.globl	kru_mp52_scratch_limbs
	.type	kru_mp52_scratch_limbs, @function
kru_mp52_scratch_limbs:
	endbr64
	movabsq	$1152921504606846926, %rdx
	leaq	-33(%rdi), %rax
	xorl	%ecx, %ecx
	movabsq	$-6148914691236517205, %rsi
	cmpq	%rax, %rdx
	jnb	.L337
.L335:
	movq	%rcx, %rax
	ret
	.p2align 4,,10
	.p2align 3
.L342:
	addq	$2, %rdi
	movq	%rdi, %rax
	mulq	%rsi
	shrq	%rdx
	leaq	2(%rdx), %rdi
	leaq	(%rdi,%rdi,2), %rax
	leaq	(%rcx,%rax,4), %rcx
	cmpq	$16, %rdi
	jbe	.L335
	cmpq	$511, %rdi
	jbe	.L338
.L345:
	addq	$2, %rdi
	movq	%rdi, %rax
	mulq	%rsi
	shrq	%rdx
	leaq	2(%rdx), %rdi
	leaq	(%rdi,%rdi,2), %rax
	leaq	(%rcx,%rax,4), %rcx
	cmpq	$511, %rdi
	ja	.L345
.L338:
	movq	%rdi, %rax
	leaq	1(%rdi), %rdx
	shrq	%rax
	subq	%rax, %rdx
	movq	%rdx, %rdi
	leaq	(%rcx,%rdx,4), %rcx
	cmpq	$16, %rdx
	jbe	.L335
.L337:
	cmpq	$511, %rdi
	jbe	.L338
	cmpq	$-1, %rdi
	jne	.L342
	addq	$66, %rcx
	jmp	.L335
	.size	kru_mp52_scratch_limbs, .-kru_mp52_scratch_limbs
	.p2align 4
	.globl	kru_mp52_mul
	.type	kru_mp52_mul, @function
kru_mp52_mul:
	endbr64
	testq	%rcx, %rcx
	jne	.L419
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L419:
	pushq	%r15
	movq	%r9, %r15
	pushq	%r14
	movq	%r8, %r14
	pushq	%r13
	movq	%rsi, %r13
	pushq	%r12
	movq	%rdi, %r12
	movq	%rcx, %rdi
	pushq	%rbp
	movq	%rdx, %rbp
	pushq	%rbx
	movq	%rcx, %rbx
	subq	$8, %rsp
	call	kru_mp52_scratch_limbs@PLT
	movq	%rbx, %rdi
	shrq	$60, %rdi
	jne	.L377
	testq	%rax, %rax
	jne	.L382
	cmpq	$32, %rbx
	ja	.L377
.L382:
	leaq	0(,%rbx,8), %rdx
	testq	%r12, %r12
	je	.L377
	movq	%r12, %rsi
	addq	%rdx, %rsi
	jc	.L377
	testq	%r13, %r13
	je	.L377
	addq	%r13, %rdx
	jc	.L377
	movq	%rbx, %rcx
	salq	$4, %rcx
	testq	%rbp, %rbp
	je	.L377
	addq	%rbp, %rcx
	jc	.L377
	cmpq	%rsi, %rbp
	jnb	.L383
	cmpq	%rcx, %r12
	jb	.L381
.L383:
	cmpq	%rdx, %rbp
	jnb	.L384
	cmpq	%rcx, %r13
	jb	.L381
.L384:
	testq	%rax, %rax
	je	.L358
	cmpq	%rax, %r15
	jb	.L376
	salq	$3, %rax
	testq	%r14, %r14
	je	.L377
	addq	%r14, %rax
	jc	.L377
	cmpq	%rsi, %r14
	jnb	.L385
	cmpq	%rax, %r12
	jb	.L381
.L385:
	cmpq	%rdx, %r14
	jnb	.L386
	cmpq	%rax, %r13
	jb	.L381
.L386:
	cmpq	%rcx, %r14
	jnb	.L358
	cmpq	%rax, %rbp
	jb	.L381
.L358:
	cmpq	$32, %rbx
	ja	.L364
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	kru_base140
.L347:
	xorl	%eax, %eax
.L420:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L377:
	movl	$-1, %eax
.L346:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L381:
	movl	$-2, %eax
	jmp	.L346
	.p2align 4,,10
	.p2align 3
.L364:
	cmpq	$511, %rbx
	jbe	.L365
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	kru_radix144
	testl	%eax, %eax
	jne	.L347
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	toom3
	xorl	%eax, %eax
	jmp	.L420
	.p2align 4,,10
	.p2align 3
.L365:
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	karatsuba_sum
	xorl	%eax, %eax
	jmp	.L420
.L376:
	movl	$-4, %eax
	jmp	.L346
	.size	kru_mp52_mul, .-kru_mp52_mul
	.section	.rodata.cst16,"aM",@progbits,16
	.align 16
.LC0:
	.quad	0
	.quad	1
	.align 16
.LC1:
	.quad	2
	.quad	2
	.align 16
.LC2:
	.quad	1
	.quad	1
	.hidden	kru_radix144
	.hidden	kru_eval3_145
	.hidden	kru_base140
	.section	.note.GNU-stack,"",@progbits
	.section	.note.gnu.property,"a"
	.align 8
	.long	1f - 0f
	.long	4f - 1f
	.long	5
0:
	.string	"GNU"
1:
	.align 8
	.long	0xc0000002
	.long	3f - 2f
2:
	.long	0x3
3:
	.align 8
4:

.include "runtime/math52/native_base140.S"
.include "runtime/math52/radix144.S"
.include "runtime/math52/eval145.S"
.section .note.GNU-stack,"",@progbits
