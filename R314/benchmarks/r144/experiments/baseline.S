	.file	"kru_bigint53.c"
	.text
	.p2align 4
	.type	point_minus, @function
point_minus:
	pushq	%rbp
	movq	%rdi, %r9
	movq	%rdx, %rbp
	xorl	%eax, %eax
	pushq	%rbx
	xorl	%r10d, %r10d
	movq	%rsi, %rbx
	xorl	%r11d, %r11d
	.p2align 4,,10
	.p2align 3
.L2:
	movq	(%rcx,%rax,8), %rsi
	xorl	%edi, %edi
	addq	(%rbx,%rax,8), %rsi
	adcq	$0, %rdi
	addq	%rsi, %r10
	movq	%rax, %rsi
	adcq	%rdi, %r11
	movq	%r10, (%r9,%rax,8)
	addq	$1, %rax
	movq	%r11, %r10
	xorl	%r11d, %r11d
	cmpq	%rax, %r8
	jne	.L2
	movq	%rax, %rdx
	jmp	.L3
	.p2align 4,,10
	.p2align 3
.L6:
	movq	0(%rbp,%rdx,8), %rdi
	cmpq	%rdi, (%r9,%rdx,8)
	jne	.L31
.L3:
	subq	$1, %rdx
	jnb	.L6
.L29:
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L15:
	movq	(%r9,%rcx,8), %r8
	addq	0(%rbp,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rdi
	movq	%r8, %r10
	subq	%rax, %r10
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rdi, %r8
	setb	%dil
	movq	%r10, (%r9,%rcx,8)
	movzbl	%dil, %edi
	addq	%rdi, %rax
	movq	%rcx, %rdi
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%rdi, %rsi
	jne	.L15
	xorl	%eax, %eax
	popq	%rbx
	popq	%rbp
	ret
	.p2align 4,,10
	.p2align 3
.L31:
	jnb	.L29
	cmpq	$2, %rsi
	jbe	.L16
	leaq	8(%rbp), %rdi
	xorl	%edx, %edx
	cmpq	%rdi, %r9
	jne	.L32
	.p2align 4,,10
	.p2align 3
.L10:
	movq	0(%rbp,%rdx,8), %rax
	movq	%rax, (%r9,%rdx,8)
	movq	%rdx, %rax
	addq	$1, %rdx
	cmpq	%rax, %rsi
	jne	.L10
	.p2align 4,,10
	.p2align 3
.L11:
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%edi, %edi
	.p2align 4,,10
	.p2align 3
.L12:
	movq	(%r9,%rdi,8), %r10
	addq	(%rbx,%rdi,8), %rax
	adcq	$0, %rdx
	movq	%rax, %r8
	movq	%r10, %r11
	subq	%rax, %r11
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %r10
	setb	%r8b
	movq	%r11, (%r9,%rdi,8)
	movzbl	%r8b, %r8d
	addq	%r8, %rax
	movq	%rdi, %r8
	adcq	$0, %rdx
	addq	$1, %rdi
	cmpq	%r8, %rsi
	jne	.L12
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%edi, %edi
	.p2align 4,,10
	.p2align 3
.L13:
	movq	(%r9,%rdi,8), %r10
	addq	(%rcx,%rdi,8), %rax
	adcq	$0, %rdx
	movq	%rax, %r8
	movq	%r10, %r11
	subq	%rax, %r11
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %r10
	setb	%r8b
	movq	%r11, (%r9,%rdi,8)
	movzbl	%r8b, %r8d
	addq	%r8, %rax
	movq	%rdi, %r8
	adcq	$0, %rdx
	addq	$1, %rdi
	cmpq	%r8, %rsi
	jne	.L13
	movl	$1, %eax
	popq	%rbx
	popq	%rbp
	ret
	.p2align 4,,10
	.p2align 3
.L32:
	movq	%rax, %rdi
	shrq	%rdi
	salq	$4, %rdi
	.p2align 4,,10
	.p2align 3
.L8:
	movdqu	0(%rbp,%rdx), %xmm0
	movups	%xmm0, (%r9,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	jne	.L8
	movq	%rax, %rdx
	andq	$-2, %rdx
	testb	$1, %al
	je	.L11
	movq	0(%rbp,%rdx,8), %rax
	movq	%rax, (%r9,%rdx,8)
	jmp	.L11
.L16:
	xorl	%edx, %edx
	jmp	.L10
	.size	point_minus, .-point_minus
	.p2align 4
	.type	eval4pm, @function
eval4pm:
	movl	%ecx, %eax
	pushq	%r15
	imull	%ecx, %eax
	pushq	%r14
	movq	%rsi, %r14
	movq	%rdx, %rsi
	pushq	%r13
	movl	%ecx, %edx
	leaq	(%rsi,%rsi), %r11
	pushq	%r12
	imull	%eax, %ecx
	pushq	%rbp
	cmpq	%r14, %rsi
	pushq	%rbx
	movq	72(%rsp), %rbx
	movl	%ecx, -64(%rsp)
	movq	%r14, %rcx
	movq	%rdi, -112(%rsp)
	cmovbe	%rsi, %rcx
	movq	64(%rsp), %rdi
	movl	%r8d, -16(%rsp)
	movq	%r9, -80(%rsp)
	movq	%r11, -88(%rsp)
	testl	%r8d, %r8d
	je	.L89
	testq	%rcx, %rcx
	je	.L71
	cmpq	%rcx, 56(%rsp)
	cmovbe	56(%rsp), %rcx
	movl	%edx, -12(%rsp)
	movq	%r11, %rbp
	movq	-112(%rsp), %r15
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
	xorl	%r12d, %r12d
	movq	%rcx, -72(%rsp)
	leaq	0(,%rsi,8), %rcx
	xorl	%r13d, %r13d
	movq	%rcx, -48(%rsp)
	addq	%r15, %rcx
	movl	-64(%rsp), %r15d
	movq	%rcx, -56(%rsp)
	xorl	%ecx, %ecx
	movq	%r15, -40(%rsp)
	movl	%eax, %r15d
	movq	%r15, -32(%rsp)
	movl	%edx, %r15d
	movq	%r15, -24(%rsp)
	movl	%eax, %r15d
.L54:
	movq	-112(%rsp), %rax
	addq	(%rax,%rcx,8), %r12
	adcq	$0, %r13
	cmpq	%rsi, %rcx
	jnb	.L50
	movq	$0, -104(%rsp)
	leaq	(%rcx,%rsi), %r8
	movq	$0, -96(%rsp)
	cmpq	%r14, %r8
	jnb	.L51
	movq	-56(%rsp), %r9
	movq	-24(%rsp), %rax
	mulq	(%r9,%rcx,8)
	movq	%rax, -104(%rsp)
	movq	%rdx, -96(%rsp)
.L51:
	cmpq	%r14, %rbp
	jnb	.L52
	movq	-112(%rsp), %r9
	movq	-32(%rsp), %rax
	mulq	(%r9,%rbp,8)
	addq	%rax, %r12
	adcq	%rdx, %r13
.L52:
	movq	-88(%rsp), %rax
	addq	%rax, %r8
	cmpq	%r14, %r8
	jnb	.L87
	movq	-56(%rsp), %r9
	movq	-40(%rsp), %rax
	mulq	(%r9,%rbp,8)
	addq	%rax, %r10
	adcq	%rdx, %r11
.L87:
	addq	-104(%rsp), %r10
	adcq	-96(%rsp), %r11
.L50:
	movq	-72(%rsp), %rax
	movq	%r12, (%rdi,%rcx,8)
	addq	$1, %rbp
	movq	%r13, %r12
	movq	%r10, (%rbx,%rcx,8)
	addq	$1, %rcx
	movq	%r11, %r10
	xorl	%r13d, %r13d
	xorl	%r11d, %r11d
	cmpq	%rax, %rcx
	jb	.L54
	movl	-12(%rsp), %edx
	movl	%r15d, %eax
	cmpq	56(%rsp), %rcx
	jnb	.L61
.L49:
	movq	-112(%rsp), %r15
	movq	-48(%rsp), %r9
	movl	%eax, %ebp
	movl	%edx, %eax
	movq	-88(%rsp), %r8
	movq	%rax, -72(%rsp)
	addq	%r15, %r9
	movl	-64(%rsp), %r15d
	movq	%rbp, -64(%rsp)
	movq	%r9, -88(%rsp)
	addq	%rcx, %r8
	movq	%r14, %r9
	movq	%r15, -104(%rsp)
	.p2align 4,,10
	.p2align 3
.L60:
	cmpq	%rsi, %rcx
	jnb	.L56
	leaq	(%rsi,%rcx), %rax
	xorl	%r14d, %r14d
	xorl	%r15d, %r15d
	cmpq	%r9, %rax
	jnb	.L57
	movq	-88(%rsp), %r15
	movq	-72(%rsp), %rax
	mulq	(%r15,%rcx,8)
	movq	%rax, %r14
	movq	%rdx, %r15
.L57:
	cmpq	%r9, %r8
	jnb	.L58
	movq	-112(%rsp), %rbp
	movq	-64(%rsp), %rax
	mulq	0(%rbp,%r8,8)
	addq	%rax, %r12
	adcq	%rdx, %r13
.L58:
	leaq	(%rsi,%r8), %rax
	cmpq	%r9, %rax
	jnb	.L88
	movq	-88(%rsp), %rbp
	movq	-104(%rsp), %rax
	mulq	0(%rbp,%r8,8)
	addq	%rax, %r10
	adcq	%rdx, %r11
.L88:
	addq	%r14, %r10
	adcq	%r15, %r11
.L56:
	movq	%r12, (%rdi,%rcx,8)
	addq	$1, %r8
	movq	%r13, %r12
	xorl	%r13d, %r13d
	movq	%r10, (%rbx,%rcx,8)
	movq	%r11, %r10
	addq	$1, %rcx
	xorl	%r11d, %r11d
	cmpq	56(%rsp), %rcx
	jb	.L60
.L61:
	movq	56(%rsp), %rax
	jmp	.L62
	.p2align 4,,10
	.p2align 3
.L65:
	movq	(%rdi,%rax,8), %rdx
	movq	(%rbx,%rax,8), %rcx
	cmpq	%rcx, %rdx
	jne	.L90
.L62:
	subq	$1, %rax
	jnb	.L65
	xorl	%eax, %eax
	movq	-80(%rsp), %r10
	movq	56(%rsp), %r11
	xorl	%ecx, %ecx
	movq	%rax, %rdx
	.p2align 4,,10
	.p2align 3
.L66:
	movq	(%rdi,%rcx,8), %r8
	movq	(%rbx,%rcx,8), %rax
	movq	%r8, %rsi
	subq	%rax, %rsi
	movq	%rsi, %r9
	subq	%rdx, %r9
	cmpq	%rax, %r8
	setb	%al
	cmpq	%rdx, %rsi
	movq	%r9, (%r10,%rcx,8)
	setb	%dl
	addq	$1, %rcx
	orl	%edx, %eax
	movzbl	%al, %edx
	cmpq	%rcx, %r11
	jne	.L66
.L67:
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
.L71:
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
	xorl	%r12d, %r12d
	xorl	%r13d, %r13d
	leaq	0(,%rsi,8), %r15
	movq	%r15, -48(%rsp)
	jmp	.L49
	.p2align 4,,10
	.p2align 3
.L89:
	testq	%rcx, %rcx
	je	.L68
	movq	-112(%rsp), %rdi
	movl	%eax, %r15d
	cmpq	%rcx, 56(%rsp)
	movl	%edx, %r13d
	leaq	0(,%rsi,8), %rbx
	cmovbe	56(%rsp), %rcx
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	leaq	(%rdi,%rbx), %r12
	movl	-64(%rsp), %edi
	movl	%eax, -16(%rsp)
	movq	%r15, -56(%rsp)
	movq	%rcx, %rbp
	xorl	%ecx, %ecx
	movq	%rdi, -72(%rsp)
	movq	%rbx, -48(%rsp)
	movq	%r11, %rbx
	movq	%r13, -104(%rsp)
	movl	%edx, %r13d
.L40:
	movq	-112(%rsp), %rax
	addq	(%rax,%rcx,8), %r8
	adcq	$0, %r9
	cmpq	%rsi, %rcx
	jnb	.L36
	leaq	(%rsi,%rcx), %r15
	cmpq	%r14, %r15
	jb	.L37
	cmpq	%r14, %rbx
	jnb	.L39
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
.L38:
	movq	-112(%rsp), %rdi
	movq	-56(%rsp), %rax
	mulq	(%rdi,%rbx,8)
	addq	%rax, %r8
	adcq	%rdx, %r9
.L85:
	addq	%r10, %r8
	adcq	%r11, %r9
.L39:
	movq	-88(%rsp), %rax
	addq	%rax, %r15
	cmpq	%r14, %r15
	jnb	.L36
	movq	-72(%rsp), %rax
	mulq	(%r12,%rbx,8)
	addq	%rax, %r8
	adcq	%rdx, %r9
.L36:
	movq	-80(%rsp), %rax
	addq	$1, %rbx
	movq	%r8, (%rax,%rcx,8)
	addq	$1, %rcx
	movq	%r9, %r8
	xorl	%r9d, %r9d
	cmpq	%rbp, %rcx
	jb	.L40
	movl	-16(%rsp), %eax
	movl	%r13d, %edx
	cmpq	56(%rsp), %rcx
	jnb	.L67
.L35:
	movq	-112(%rsp), %rbx
	movq	-88(%rsp), %r10
	movl	%eax, %r15d
	movl	%edx, %r12d
	movq	-48(%rsp), %rbp
	movl	-64(%rsp), %r13d
	movq	%r15, -72(%rsp)
	movq	-80(%rsp), %r11
	movq	%r12, -104(%rsp)
	leaq	(%rcx,%r10), %rdi
	addq	%rbx, %rbp
	movq	%r13, -80(%rsp)
	movq	56(%rsp), %rbx
	jmp	.L46
	.p2align 4,,10
	.p2align 3
.L91:
	cmpq	%r14, %rdi
	jnb	.L45
	xorl	%r12d, %r12d
	xorl	%r13d, %r13d
.L44:
	movq	-112(%rsp), %r15
	movq	-72(%rsp), %rax
	mulq	(%r15,%rdi,8)
	addq	%rax, %r8
	adcq	%rdx, %r9
.L86:
	addq	%r12, %r8
	adcq	%r13, %r9
.L45:
	movq	-88(%rsp), %rax
	addq	%rax, %r10
	cmpq	%r14, %r10
	jnb	.L42
	movq	-80(%rsp), %rax
	mulq	0(%rbp,%rdi,8)
	addq	%rax, %r8
	adcq	%rdx, %r9
.L42:
	movq	%r8, (%r11,%rcx,8)
	addq	$1, %rcx
	movq	%r9, %r8
	addq	$1, %rdi
	xorl	%r9d, %r9d
	cmpq	%rbx, %rcx
	jnb	.L67
.L46:
	cmpq	%rsi, %rcx
	jnb	.L42
	leaq	(%rcx,%rsi), %r10
	cmpq	%r14, %r10
	jnb	.L91
	movq	-104(%rsp), %rax
	mulq	0(%rbp,%rcx,8)
	movq	%rax, %r12
	movq	%rdx, %r13
	cmpq	%r14, %rdi
	jb	.L44
	jmp	.L86
	.p2align 4,,10
	.p2align 3
.L90:
	xorl	%eax, %eax
	cmpq	%rdx, %rcx
	movq	-80(%rsp), %r10
	movq	56(%rsp), %r11
	movl	$0, %ecx
	movq	%rax, %rdx
	jb	.L66
	.p2align 4,,10
	.p2align 3
.L64:
	movq	(%rbx,%rcx,8), %r8
	movq	(%rdi,%rcx,8), %rax
	movq	%r8, %rsi
	subq	%rax, %rsi
	movq	%rsi, %r9
	subq	%rdx, %r9
	cmpq	%rax, %r8
	setb	%al
	cmpq	%rdx, %rsi
	movq	%r9, (%r10,%rcx,8)
	setb	%dl
	addq	$1, %rcx
	orl	%edx, %eax
	movzbl	%al, %edx
	cmpq	%rcx, %r11
	jne	.L64
	movl	-16(%rsp), %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L68:
	leaq	0(,%rsi,8), %rbx
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	movq	%rbx, -48(%rsp)
	jmp	.L35
	.p2align 4,,10
	.p2align 3
.L37:
	movq	-104(%rsp), %rax
	mulq	(%r12,%rcx,8)
	movq	%rax, %r10
	movq	%rdx, %r11
	cmpq	%r14, %rbx
	jb	.L38
	jmp	.L85
	.size	eval4pm, .-eval4pm
	.p2align 4
	.type	signed_divsmall, @function
signed_divsmall:
	xorl	%ecx, %ecx
	movq	%rdi, %rax
	rep bsfl	%edx, %ecx
	shrl	%cl, %edx
	testl	%ecx, %ecx
	jne	.L93
	leaq	0(,%rsi,8), %r9
.L96:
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
.L94:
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
	jne	.L94
	ret
	.p2align 4,,10
	.p2align 3
.L93:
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
.L95:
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
	jne	.L95
	cmpl	$1, %edx
	ja	.L96
	ret
	.size	signed_divsmall, .-signed_divsmall
	.p2align 4
	.type	signed_divsmall.constprop.0, @function
signed_divsmall.constprop.0:
	movabsq	$-6148914691236517205, %r8
	leaq	(%rdi,%rsi,8), %r9
	xorl	%ecx, %ecx
	movl	$3, %esi
	.p2align 4,,10
	.p2align 3
.L102:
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
	jne	.L102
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
.L105:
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
	jne	.L105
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
.L108:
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
	jne	.L108
	ret
	.size	signed_divsmall.constprop.2, .-signed_divsmall.constprop.2
	.p2align 4
	.type	karatsuba_sum.part.0, @function
karatsuba_sum.part.0:
	pushq	%r15
	movq	%rcx, %rax
	movq	%r8, %r15
	pushq	%r14
	shrq	%rax
	pushq	%r13
	pushq	%r12
	movq	%rdx, %r12
	pushq	%rbp
	movq	%rcx, %rbp
	pushq	%rbx
	subq	%rax, %rbp
	leaq	1(%rbp), %rbx
	subq	$72, %rsp
	movq	%rcx, 24(%rsp)
	movq	%rax, %rcx
	movq	%rax, 8(%rsp)
	movq	%rbx, 16(%rsp)
	cmpq	$16, %rax
	jbe	.L192
	movq	%rsi, 40(%rsp)
	movq	%rdi, 32(%rsp)
	call	karatsuba_sum.part.0
	movq	40(%rsp), %r11
	movq	32(%rsp), %r9
.L112:
	movq	8(%rsp), %rax
	movq	%r11, 56(%rsp)
	movq	%r9, 48(%rsp)
	movq	%rax, %r13
	salq	$3, %rax
	salq	$4, %r13
	movq	%rax, 32(%rsp)
	leaq	(%r11,%rax), %r10
	leaq	(%r9,%rax), %r14
	addq	%r12, %r13
	cmpq	$16, %rbp
	jbe	.L193
	movq	%rbp, %rcx
	movq	%r10, %rsi
	movq	%r14, %rdi
	movq	%r15, %r8
	movq	%r13, %rdx
	movq	%r10, 40(%rsp)
	call	karatsuba_sum.part.0
	movq	16(%rsp), %rax
	movq	56(%rsp), %r11
	movq	48(%rsp), %r9
	movq	40(%rsp), %r10
	leaq	0(,%rax,8), %rcx
	leaq	(%r15,%rcx), %rdi
	leaq	(%rdi,%rcx), %rbx
.L114:
	movq	8(%rsp), %rax
	movq	%rbp, 40(%rsp)
	movq	%rdi, 48(%rsp)
	movq	%r9, %rdi
	movq	%rbx, %r9
	cmpq	%rbp, %rax
	movq	%rax, %r8
	cmova	%rbp, %r8
	movq	%r10, %rbp
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rcx, %r10
	.p2align 4,,10
	.p2align 3
.L116:
	movq	(%rdi,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	(%r14,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r15,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %rsi
	jb	.L116
	movq	%r10, %rcx
	movq	%rbp, %r10
	movq	40(%rsp), %rbp
	movq	48(%rsp), %rdi
	movq	%r9, %rbx
	cmpq	%rbp, %rsi
	jnb	.L119
	.p2align 4,,10
	.p2align 3
.L118:
	addq	(%r14,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r15,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rbp
	jne	.L118
.L119:
	movq	%rax, -8(%r15,%rcx)
	movq	%r8, %r14
	leaq	-8(%rcx), %r9
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %r8
.L121:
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
	jb	.L121
	movq	%r8, %rbx
	cmpq	%rbp, %rsi
	jnb	.L124
	.p2align 4,,10
	.p2align 3
.L123:
	addq	(%r10,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%rdi,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rbp
	jne	.L123
.L124:
	cmpq	$16, 16(%rsp)
	movq	%rax, (%rdi,%r9)
	jbe	.L120
	movq	16(%rsp), %rcx
	movq	24(%rsp), %rax
	movq	%rdi, %rsi
	movq	%rbx, %rdx
	movq	%r15, %rdi
	movq	%rcx, %r8
	andq	$-2, %rax
	leaq	(%rcx,%rcx), %r14
	salq	$4, %r8
	movq	%rax, 40(%rsp)
	addq	%rbx, %r8
	call	karatsuba_sum.part.0
	movq	40(%rsp), %rax
.L126:
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L127:
	movq	(%rbx,%rcx,8), %r8
	movq	(%r12,%rcx,8), %rdi
	xorl	%r9d, %r9d
	movq	%r8, %rsi
	subq	%rdx, %rsi
	subq	%rdi, %rsi
	cmpq	%rdi, %r8
	sete	%r9b
	movq	%rsi, (%rbx,%rcx,8)
	andq	%r9, %rdx
	cmpq	%rdi, %r8
	setb	%dil
	addq	$1, %rcx
	movzbl	%dil, %edi
	orq	%rdi, %rdx
	cmpq	%rax, %rcx
	jne	.L127
	cmpq	%r14, %rax
	jnb	.L133
	testq	%rdx, %rdx
	je	.L133
	.p2align 4,,10
	.p2align 3
.L128:
	movq	(%rbx,%rax,8), %rdx
	leaq	-1(%rdx), %rcx
	movq	%rcx, (%rbx,%rax,8)
	addq	$1, %rax
	testq	%rdx, %rdx
	jne	.L133
	cmpq	%r14, %rax
	jb	.L128
.L133:
	xorl	%eax, %eax
	xorl	%ecx, %ecx
	addq	%rbp, %rbp
	je	.L131
	.p2align 4,,10
	.p2align 3
.L130:
	movq	(%rbx,%rcx,8), %rdi
	movq	0(%r13,%rcx,8), %rsi
	xorl	%r8d, %r8d
	movq	%rdi, %rdx
	subq	%rax, %rdx
	subq	%rsi, %rdx
	cmpq	%rsi, %rdi
	sete	%r8b
	movq	%rdx, (%rbx,%rcx,8)
	andq	%r8, %rax
	cmpq	%rsi, %rdi
	setb	%sil
	addq	$1, %rcx
	movzbl	%sil, %esi
	orq	%rsi, %rax
	cmpq	%rcx, %rbp
	jne	.L130
	cmpq	%r14, %rbp
	jnb	.L131
	testq	%rax, %rax
	je	.L131
	.p2align 4,,10
	.p2align 3
.L136:
	movq	(%rbx,%rbp,8), %rax
	leaq	-1(%rax), %rdx
	movq	%rdx, (%rbx,%rbp,8)
	addq	$1, %rbp
	testq	%rax, %rax
	jne	.L131
	cmpq	%r14, %rbp
	jb	.L136
.L131:
	movq	24(%rsp), %rsi
	movq	8(%rsp), %rax
	addq	%rsi, %rsi
	subq	%rax, %rsi
	movq	32(%rsp), %rax
	addq	%rax, %r12
	cmpq	%rsi, %r14
	cmova	%rsi, %r14
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	testq	%r14, %r14
	je	.L110
	.p2align 4,,10
	.p2align 3
.L134:
	movq	(%rbx,%rcx,8), %r8
	xorl	%r9d, %r9d
	addq	(%r12,%rcx,8), %r8
	adcq	$0, %r9
	addq	%r8, %rax
	adcq	%r9, %rdx
	movq	%rax, (%r12,%rcx,8)
	addq	$1, %rcx
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rcx, %r14
	jne	.L134
	cmpq	%rsi, %r14
	jnb	.L110
	movq	%rax, %rcx
	orq	%rdx, %rcx
	je	.L110
	.p2align 4,,10
	.p2align 3
.L138:
	addq	(%r12,%r14,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r12,%r14,8)
	addq	$1, %r14
	movl	$1, %eax
	movq	%rdx, %rbx
	xorl	%edx, %edx
	movq	%rbx, %rcx
	andl	$1, %ecx
	je	.L110
	cmpq	%rsi, %r14
	jb	.L138
.L110:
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
.L192:
	movq	%rsi, 40(%rsp)
	movq	%rdi, 32(%rsp)
	call	kru_base140
	movq	32(%rsp), %r9
	movq	40(%rsp), %r11
	jmp	.L112
	.p2align 4,,10
	.p2align 3
.L193:
	movq	%rbp, %rcx
	movq	%r10, %rsi
	movq	%r14, %rdi
	movq	%r13, %rdx
	movq	%r10, 40(%rsp)
	call	kru_base140
	movq	16(%rsp), %rax
	testq	%rbp, %rbp
	movq	40(%rsp), %r10
	movq	48(%rsp), %r9
	movq	56(%rsp), %r11
	leaq	0(,%rax,8), %rcx
	leaq	(%r15,%rcx), %rdi
	leaq	(%rdi,%rcx), %rbx
	jne	.L114
	movq	$0, (%r15)
	movq	$0, (%rdi)
.L120:
	movq	16(%rsp), %r14
	movq	%rdi, %rsi
	movq	%rbx, %rdx
	movq	%r15, %rdi
	movq	%r14, %rcx
	addq	%r14, %r14
	call	kru_base140
	movq	24(%rsp), %rax
	andq	$-2, %rax
	jmp	.L126
	.size	karatsuba_sum.part.0, .-karatsuba_sum.part.0
	.p2align 4
	.type	karatsuba_diff, @function
karatsuba_diff:
	pushq	%r15
	movq	%rdi, %r11
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$88, %rsp
	movq	%rsi, 8(%rsp)
	movq	%rdx, 16(%rsp)
	movq	%rcx, 24(%rsp)
	cmpq	$16, %rcx
	jbe	.L311
	movq	%rcx, %r13
	movq	%rcx, %rax
	movq	%r8, %r9
	shrq	%r13
	subq	%r13, %rax
	movq	%rax, %r12
	leaq	(%rax,%rax), %rax
	leaq	0(,%r12,8), %rbx
	leaq	1(%rax), %rbp
	movq	%rax, 40(%rsp)
	leaq	(%r8,%rbx), %r10
	leaq	0(,%r13,8), %rax
	movq	%rax, %rdi
	movq	%rax, 32(%rsp)
	addq	%r10, %rbx
	leaq	-1(%r12), %rax
	leaq	(%rbx,%rbp,8), %r8
	leaq	(%r11,%rdi), %r15
	movq	%rax, %rdx
	.p2align 4,,10
	.p2align 3
.L196:
	cmpq	$-1, %rdx
	je	.L312
	movq	(%r15,%rdx,8), %rcx
	cmpq	%r13, %rdx
	jnb	.L197
	movq	(%r11,%rdx,8), %rsi
	subq	$1, %rdx
	cmpq	%rsi, %rcx
	je	.L196
	cmpq	%rcx, %rsi
	sbbl	%esi, %esi
	andl	$2, %esi
	subl	$1, %esi
	jmp	.L200
	.p2align 4,,10
	.p2align 3
.L197:
	subq	$1, %rdx
	testq	%rcx, %rcx
	je	.L196
	movl	$1, %esi
	jmp	.L200
	.p2align 4,,10
	.p2align 3
.L312:
	xorl	%esi, %esi
.L200:
	movq	8(%rsp), %rdi
	movq	32(%rsp), %rdx
	leaq	(%rdi,%rdx), %r14
	.p2align 4,,10
	.p2align 3
.L202:
	cmpq	$-1, %rax
	je	.L313
	movq	(%r14,%rax,8), %rdx
	cmpq	%r13, %rax
	jnb	.L203
	movq	8(%rsp), %rdi
	movq	(%rdi,%rax,8), %rcx
	subq	$1, %rax
	cmpq	%rcx, %rdx
	je	.L202
	cmpq	%rdx, %rcx
	jb	.L249
	movl	%esi, %eax
	movl	$-1, %edi
	negl	%eax
	movl	%eax, 48(%rsp)
	jmp	.L206
	.p2align 4,,10
	.p2align 3
.L203:
	subq	$1, %rax
	testq	%rdx, %rdx
	je	.L202
.L249:
	movl	%esi, 48(%rsp)
	movl	$1, %edi
.L206:
	testq	%r12, %r12
	jne	.L209
	.p2align 4,,10
	.p2align 3
.L228:
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movq	%r11, %rdi
	movq	%r13, %rcx
	movq	%r9, 72(%rsp)
	movq	%r10, 64(%rsp)
	movq	%r8, 56(%rsp)
	call	karatsuba_diff
	movq	16(%rsp), %rdi
	movq	%r13, %rax
	movq	%r12, %rcx
	salq	$4, %rax
	movq	56(%rsp), %r8
	movq	%r14, %rsi
	addq	%rdi, %rax
	movq	%r15, %rdi
	movq	%rax, %rdx
	movq	%rax, 8(%rsp)
	call	karatsuba_diff
	movq	56(%rsp), %r8
	movq	%r12, %rcx
	movq	%rbx, %rdx
	movq	64(%rsp), %rsi
	movq	72(%rsp), %rdi
	salq	$4, %r12
	call	karatsuba_diff
	cmpl	$1, 48(%rsp)
	movq	8(%rsp), %rax
	movq	$0, (%rbx,%r12)
	je	.L314
.L244:
	movq	24(%rsp), %rdx
	movq	16(%rsp), %r10
	andq	$-2, %rdx
	cmpq	%rbp, %rdx
	cmova	%rbp, %rdx
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L230:
	movq	(%r10,%rcx,8), %r8
	xorl	%r9d, %r9d
	addq	(%rbx,%rcx,8), %r8
	adcq	$0, %r9
	addq	%r8, %rsi
	adcq	%r9, %rdi
	movq	%rsi, (%rbx,%rcx,8)
	addq	$1, %rcx
	movq	%rdi, %rsi
	xorl	%edi, %edi
	cmpq	%rdx, %rcx
	jne	.L230
	movq	%rsi, %rcx
	orq	%rdi, %rcx
	je	.L236
	movq	%rbx, %r8
	cmpq	%rbp, %rdx
	jnb	.L236
	.p2align 4,,10
	.p2align 3
.L231:
	addq	(%r8,%rdx,8), %rsi
	adcq	$0, %rdi
	movq	%rsi, (%r8,%rdx,8)
	addq	$1, %rdx
	movl	$1, %esi
	movq	%rdi, %rbx
	xorl	%edi, %edi
	movq	%rbx, %rcx
	andl	$1, %ecx
	je	.L306
	cmpq	%rbp, %rdx
	jb	.L231
.L306:
	movq	%r8, %rbx
.L236:
	movq	40(%rsp), %rdi
	cmpq	%rbp, %rdi
	movq	%rdi, %rdx
	cmova	%rbp, %rdx
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	testq	%rdx, %rdx
	je	.L234
	.p2align 4,,10
	.p2align 3
.L233:
	movq	(%rax,%rcx,8), %r8
	xorl	%r9d, %r9d
	addq	(%rbx,%rcx,8), %r8
	adcq	$0, %r9
	addq	%r8, %rsi
	adcq	%r9, %rdi
	movq	%rsi, (%rbx,%rcx,8)
	addq	$1, %rcx
	movq	%rdi, %rsi
	xorl	%edi, %edi
	cmpq	%rcx, %rdx
	jne	.L233
	movq	%rsi, %rax
	orq	%rdi, %rax
	je	.L234
	cmpq	%rbp, %rdx
	jnb	.L234
	movq	%rbx, %rax
	.p2align 4,,10
	.p2align 3
.L239:
	movq	%rsi, %rcx
	movq	%rdi, %rbx
	addq	(%rax,%rdx,8), %rcx
	movl	$1, %esi
	adcq	$0, %rbx
	movq	%rcx, (%rax,%rdx,8)
	xorl	%edi, %edi
	addq	$1, %rdx
	movq	%rbx, %rcx
	andl	$1, %ecx
	je	.L308
	cmpq	%rbp, %rdx
	jb	.L239
.L308:
	movq	%rax, %rbx
.L234:
	movq	24(%rsp), %rcx
	movq	32(%rsp), %rax
	movq	16(%rsp), %r9
	addq	%rcx, %rcx
	subq	%r13, %rcx
	addq	%rax, %r9
	cmpq	%rbp, %rcx
	cmovbe	%rcx, %rbp
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	testq	%rbp, %rbp
	je	.L194
	.p2align 4,,10
	.p2align 3
.L237:
	movq	(%rbx,%r8,8), %rsi
	xorl	%edi, %edi
	addq	(%r9,%r8,8), %rsi
	adcq	$0, %rdi
	addq	%rsi, %rax
	adcq	%rdi, %rdx
	movq	%rax, (%r9,%r8,8)
	addq	$1, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %rbp
	jne	.L237
	movq	%rax, %rsi
	orq	%rdx, %rsi
	jne	.L310
	jmp	.L194
	.p2align 4,,10
	.p2align 3
.L315:
	addq	(%r9,%rbp,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rbp,8)
	addq	$1, %rbp
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L194
.L310:
	cmpq	%rcx, %rbp
	jb	.L315
.L194:
	addq	$88, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L313:
	movl	$0, 48(%rsp)
	xorl	%edi, %edi
	testq	%r12, %r12
	je	.L316
.L209:
	cmpq	%r12, %r13
	movq	%r12, %rcx
	cmovbe	%r13, %rcx
	cmpl	$-1, %esi
	je	.L317
	movq	%r13, 56(%rsp)
	xorl	%edx, %edx
	xorl	%eax, %eax
	movq	%r12, 64(%rsp)
	movl	%edi, 72(%rsp)
	movq	%rcx, %rdi
	.p2align 4,,10
	.p2align 3
.L217:
	movq	(%r15,%rax,8), %rsi
	movq	(%r11,%rax,8), %rcx
	movq	%rsi, %r12
	subq	%rcx, %r12
	movq	%r12, %r13
	subq	%rdx, %r13
	cmpq	%rdx, %r12
	setb	%dl
	cmpq	%rcx, %rsi
	movq	%r13, (%r9,%rax,8)
	setb	%cl
	addq	$1, %rax
	orl	%ecx, %edx
	movzbl	%dl, %edx
	cmpq	%rdi, %rax
	jb	.L217
	movq	64(%rsp), %r12
	movq	56(%rsp), %r13
	movl	72(%rsp), %edi
	cmpq	%r12, %rax
	jnb	.L219
	.p2align 4,,10
	.p2align 3
.L218:
	movq	(%r15,%rax,8), %rcx
	movq	%rcx, %rsi
	subq	%rdx, %rsi
	cmpq	%rdx, %rcx
	setb	%dl
	movq	%rsi, (%r9,%rax,8)
	addq	$1, %rax
	movzbl	%dl, %edx
	cmpq	%rax, %r12
	jne	.L218
.L219:
	cmpl	$-1, %edi
	je	.L318
.L221:
	cmpq	%r12, %r13
	movq	%r12, %rdi
	movq	%r13, 56(%rsp)
	cmovbe	%r13, %rdi
	movq	%r8, 64(%rsp)
	xorl	%edx, %edx
	xorl	%eax, %eax
	movq	%rdi, %r8
	.p2align 4,,10
	.p2align 3
.L226:
	movq	8(%rsp), %rdi
	movq	(%r14,%rax,8), %rsi
	movq	(%rdi,%rax,8), %rcx
	movq	%rsi, %rdi
	subq	%rcx, %rdi
	movq	%rdi, %r13
	subq	%rdx, %r13
	cmpq	%rdx, %rdi
	setb	%dl
	cmpq	%rcx, %rsi
	movq	%r13, (%r10,%rax,8)
	setb	%cl
	addq	$1, %rax
	orl	%ecx, %edx
	movzbl	%dl, %edx
	cmpq	%r8, %rax
	jb	.L226
	movq	56(%rsp), %r13
	movq	64(%rsp), %r8
	cmpq	%r12, %rax
	jnb	.L228
	.p2align 4,,10
	.p2align 3
.L227:
	movq	(%r14,%rax,8), %rcx
	movq	%rcx, %rsi
	subq	%rdx, %rsi
	cmpq	%rdx, %rcx
	setb	%dl
	movq	%rsi, (%r10,%rax,8)
	addq	$1, %rax
	movzbl	%dl, %edx
	cmpq	%rax, %r12
	jne	.L227
	jmp	.L228
	.p2align 4,,10
	.p2align 3
.L314:
	xorl	%edx, %edx
	movl	$1, %esi
	.p2align 4,,10
	.p2align 3
.L210:
	leaq	-1(%rsi), %rcx
	subq	(%rbx,%rdx,8), %rcx
	movq	%rcx, (%rbx,%rdx,8)
	sete	%cl
	addq	$1, %rdx
	andq	%rcx, %rsi
	cmpq	%rbp, %rdx
	jb	.L210
	jmp	.L244
	.p2align 4,,10
	.p2align 3
.L311:
	addq	$88, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	kru_base140
	.p2align 4,,10
	.p2align 3
.L317:
	movq	%r13, 56(%rsp)
	xorl	%eax, %eax
	xorl	%edx, %edx
	movq	%r12, 64(%rsp)
	movl	%edi, 72(%rsp)
	movq	%rcx, %rdi
	.p2align 4,,10
	.p2align 3
.L213:
	movq	(%r11,%rdx,8), %rsi
	movq	(%r15,%rdx,8), %rcx
	movq	%rsi, %r12
	subq	%rcx, %r12
	movq	%r12, %r13
	subq	%rax, %r13
	cmpq	%rax, %r12
	setb	%al
	cmpq	%rcx, %rsi
	movq	%r13, (%r9,%rdx,8)
	setb	%cl
	addq	$1, %rdx
	orl	%ecx, %eax
	movzbl	%al, %eax
	cmpq	%rdi, %rdx
	jb	.L213
	movq	64(%rsp), %r12
	movq	56(%rsp), %r13
	movl	72(%rsp), %edi
	cmpq	%r12, %rdx
	jnb	.L219
	movq	%r13, 56(%rsp)
	.p2align 4,,10
	.p2align 3
.L215:
	movq	(%r15,%rdx,8), %rcx
	movq	%rcx, %rsi
	negq	%rsi
	movq	%rsi, %r13
	subq	%rax, %r13
	cmpq	%rax, %rsi
	setb	%al
	testq	%rcx, %rcx
	movq	%r13, (%r9,%rdx,8)
	setne	%cl
	addq	$1, %rdx
	orl	%ecx, %eax
	movzbl	%al, %eax
	cmpq	%rdx, %r12
	jne	.L215
	movq	56(%rsp), %r13
	cmpl	$-1, %edi
	jne	.L221
.L318:
	cmpq	%r12, %r13
	movq	%r12, %rdi
	movq	%r13, 56(%rsp)
	cmovbe	%r13, %rdi
	movq	%r8, 64(%rsp)
	xorl	%eax, %eax
	xorl	%edx, %edx
	movq	%rdi, %r8
	.p2align 4,,10
	.p2align 3
.L222:
	movq	8(%rsp), %rdi
	movq	(%r14,%rdx,8), %rcx
	movq	(%rdi,%rdx,8), %rsi
	movq	%rsi, %rdi
	subq	%rcx, %rdi
	movq	%rdi, %r13
	subq	%rax, %r13
	cmpq	%rax, %rdi
	setb	%al
	cmpq	%rcx, %rsi
	movq	%r13, (%r10,%rdx,8)
	setb	%cl
	addq	$1, %rdx
	orl	%ecx, %eax
	movzbl	%al, %eax
	cmpq	%r8, %rdx
	jb	.L222
	movq	56(%rsp), %r13
	movq	64(%rsp), %r8
	cmpq	%r12, %rdx
	jnb	.L228
	.p2align 4,,10
	.p2align 3
.L223:
	movq	(%r14,%rdx,8), %rcx
	movq	%rcx, %rsi
	negq	%rsi
	movq	%rsi, %rdi
	subq	%rax, %rdi
	cmpq	%rax, %rsi
	setb	%al
	testq	%rcx, %rcx
	movq	%rdi, (%r10,%rdx,8)
	setne	%cl
	addq	$1, %rdx
	orl	%ecx, %eax
	movzbl	%al, %eax
	cmpq	%rdx, %r12
	jne	.L223
	jmp	.L228
.L316:
	movq	16(%rsp), %r12
	movq	8(%rsp), %rsi
	movq	%r11, %rdi
	movq	%r13, %rcx
	movq	%r9, 64(%rsp)
	movq	%r12, %rdx
	movq	%r10, 56(%rsp)
	movq	%r8, 48(%rsp)
	call	karatsuba_diff
	movq	%r13, %rax
	movq	48(%rsp), %r8
	xorl	%ecx, %ecx
	salq	$4, %rax
	movq	%r14, %rsi
	movq	%r15, %rdi
	addq	%r12, %rax
	movq	%rax, %rdx
	movq	%rax, 8(%rsp)
	call	karatsuba_diff
	movq	48(%rsp), %r8
	xorl	%ecx, %ecx
	movq	%rbx, %rdx
	movq	56(%rsp), %rsi
	movq	64(%rsp), %rdi
	call	karatsuba_diff
	movq	$0, (%rbx)
	movq	8(%rsp), %rax
	jmp	.L244
	.size	karatsuba_diff, .-karatsuba_diff
	.p2align 4
	.type	toom3, @function
toom3:
	pushq	%r15
	leaq	2(%rcx), %rax
	movq	%r8, %r11
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$248, %rsp
	movq	%rdx, 144(%rsp)
	movabsq	$-6148914691236517205, %rdx
	movq	%rax, 72(%rsp)
	mulq	%rdx
	movq	%rcx, 8(%rsp)
	movq	%rdi, 152(%rsp)
	shrq	%rdx
	movq	%rsi, 160(%rsp)
	leaq	2(%rdx), %r12
	movq	%rdx, %rbx
	movq	%rdx, 32(%rsp)
	leaq	0(,%r12,8), %rax
	leaq	(%r12,%r12), %r14
	leaq	(%r8,%rax), %r9
	movq	%r12, %r8
	leaq	(%r9,%rax), %rdx
	salq	$4, %r8
	movq	%rdx, 16(%rsp)
	addq	%rax, %rdx
	leaq	(%rdx,%rax), %r10
	movq	%rdx, 40(%rsp)
	leaq	(%r10,%rax), %rdx
	movq	%rdx, 24(%rsp)
	addq	%rax, %rdx
	movq	%rdx, 112(%rsp)
	addq	%rax, %rdx
	movq	%rdx, 120(%rsp)
	addq	%rax, %rdx
	movq	%rdx, 96(%rsp)
	addq	%rax, %rdx
	movq	%rdx, 128(%rsp)
	addq	%rax, %rdx
	movq	%rdx, 136(%rsp)
	addq	%rax, %rdx
	movq	%rdx, 104(%rsp)
	addq	%rax, %rdx
	leaq	(%rdx,%r8), %r15
	movq	%rdx, 64(%rsp)
	leaq	(%r15,%r8), %rbp
	leaq	0(%rbp,%r8), %rdx
	movq	%rdx, 80(%rsp)
	addq	%r8, %rdx
	cmpq	%rbx, %rcx
	leaq	(%rdx,%r8), %r13
	movq	%rdx, 56(%rsp)
	leaq	0(%r13,%r8), %rdx
	movq	%rdx, 48(%rsp)
	movq	%rbx, %rdx
	cmovbe	%rcx, %rdx
	movq	%r12, 88(%rsp)
	xorl	%ecx, %ecx
	testq	%rdx, %rdx
	jne	.L561
.L431:
	movq	88(%rsp), %rdi
	leaq	(%r11,%rcx,8), %rsi
	pxor	%xmm0, %xmm0
	shrq	%rdi
	movq	%rdi, %rbx
	salq	$4, %rbx
	leaq	(%rbx,%rsi), %rdi
	andl	$16, %ebx
	je	.L328
	movups	%xmm0, (%rsi)
	addq	$16, %rsi
	cmpq	%rdi, %rsi
	je	.L544
	.p2align 4,,10
	.p2align 3
.L328:
	movups	%xmm0, (%rsi)
	addq	$32, %rsi
	movups	%xmm0, -16(%rsi)
	cmpq	%rdi, %rsi
	jne	.L328
.L544:
	movq	88(%rsp), %rbx
	testb	$1, %bl
	je	.L330
	movq	%rbx, %rdi
	andq	$-2, %rdi
	addq	%rdi, %rcx
.L327:
	movq	$0, (%r11,%rcx,8)
.L330:
	cmpq	$2, 72(%rsp)
	jbe	.L434
	movq	32(%rsp), %rbx
	cmpq	%r12, %rbx
	movq	%rbx, %rsi
	movq	152(%rsp), %rbx
	cmova	%r12, %rsi
	subq	$16, %rax
	xorl	%ecx, %ecx
	movq	%rax, 168(%rsp)
	leaq	(%rbx,%rax), %rdi
	movq	8(%rsp), %rbx
	.p2align 4,,10
	.p2align 3
.L337:
	movq	32(%rsp), %rax
	addq	%rcx, %rax
	cmpq	%rbx, %rax
	jnb	.L334
	movq	(%rdi,%rcx,8), %rax
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	cmpq	%rsi, %rcx
	jb	.L337
	cmpq	%r12, %rcx
	jnb	.L342
	.p2align 4,,10
	.p2align 3
.L345:
	movq	32(%rsp), %rax
	leaq	1(%rcx), %rsi
	subq	%rcx, %rax
	cmpq	$-1, %rax
	je	.L338
	cmpq	%rsi, %r12
	jb	.L338
	leaq	2(%rax), %rdi
	movl	$1, %eax
	cmovb	%rax, %rdi
	jmp	.L333
	.p2align 4,,10
	.p2align 3
.L434:
	subq	$16, %rax
	xorl	%ecx, %ecx
	movl	$2, %edi
	movq	%rax, 168(%rsp)
.L333:
	movq	%rdi, %rsi
	leaq	(%r12,%rcx), %rax
	pxor	%xmm0, %xmm0
	shrq	%rsi
	leaq	(%r11,%rax,8), %rax
	movq	%rsi, %rbx
	salq	$4, %rbx
	leaq	(%rbx,%rax), %rsi
	andl	$16, %ebx
	je	.L340
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rax, %rsi
	je	.L531
	.p2align 4,,10
	.p2align 3
.L340:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rsi
	jne	.L340
.L531:
	movq	%rdi, %rax
	andq	$-2, %rax
	addq	%rcx, %rax
	andl	$1, %edi
	je	.L344
	movq	$0, (%r9,%rax,8)
.L344:
	cmpq	$2, 72(%rsp)
	ja	.L342
	leaq	-32(%r8), %rdi
	xorl	%eax, %eax
	movl	$2, %esi
	xorl	%ebx, %ebx
	movq	%rdi, 88(%rsp)
.L343:
	movq	%rsi, %rdi
	leaq	(%r14,%rax), %rcx
	pxor	%xmm0, %xmm0
	shrq	%rdi
	leaq	(%r11,%rcx,8), %rcx
	salq	$4, %rdi
	leaq	(%rdi,%rcx), %r8
	andl	$16, %edi
	je	.L353
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %r8
	je	.L543
	.p2align 4,,10
	.p2align 3
.L353:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rcx, %r8
	jne	.L353
.L543:
	testb	$1, %sil
	je	.L355
	andq	$-2, %rsi
	addq	%rsi, %rax
.L352:
	movq	16(%rsp), %rdi
	movq	$0, (%rdi,%rax,8)
.L355:
	testq	%rdx, %rdx
	jne	.L358
	movq	%r12, %rcx
.L430:
	movq	32(%rsp), %rax
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	leaq	6(%rax,%rax,2), %rax
	salq	$4, %rsi
	addq	%rdx, %rax
	leaq	(%r11,%rax,8), %rax
	leaq	(%rsi,%rax), %rdi
	andl	$16, %esi
	je	.L367
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rax, %rdi
	je	.L542
	.p2align 4,,10
	.p2align 3
.L367:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdi
	jne	.L367
.L542:
	testb	$1, %cl
	je	.L369
	andq	$-2, %rcx
	addq	%rcx, %rdx
.L366:
	movq	40(%rsp), %rax
	movq	$0, (%rax,%rdx,8)
.L369:
	cmpq	$2, 72(%rsp)
	jbe	.L437
	movq	32(%rsp), %rax
	movq	168(%rsp), %rdi
	cmpq	%r12, %rax
	movq	%rax, %rcx
	movq	160(%rsp), %rax
	cmova	%r12, %rcx
	leaq	(%rax,%rdi), %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L376:
	movq	32(%rsp), %rdi
	leaq	(%rdi,%rax), %rdx
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rdx
	jnb	.L373
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%r10,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L376
	cmpq	%r12, %rax
	jnb	.L562
	.p2align 4,,10
	.p2align 3
.L383:
	movq	32(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L377
	cmpq	%rcx, %r12
	jb	.L377
	addq	$2, %rdx
	movl	$1, %esi
	cmpq	%rcx, %r12
	cmovnb	%rdx, %rsi
	jmp	.L372
	.p2align 4,,10
	.p2align 3
.L334:
	movq	$0, (%r9,%rcx,8)
	addq	$1, %rcx
	cmpq	%rsi, %rcx
	jb	.L337
	cmpq	%r12, %rcx
	jb	.L345
.L342:
	leaq	-4(%r14), %rbx
.L339:
	movq	32(%rsp), %rax
	movq	152(%rsp), %rdi
	cmpq	%r12, %rax
	movq	%rax, %rcx
	leaq	-32(%r8), %rax
	cmova	%r12, %rcx
	movq	%rax, 88(%rsp)
	addq	%rax, %rdi
	xorl	%eax, %eax
.L351:
	movq	8(%rsp), %r8
	leaq	(%rbx,%rax), %rsi
	cmpq	%r8, %rsi
	jnb	.L347
	movq	(%rdi,%rax,8), %rsi
	movq	16(%rsp), %r8
	movq	%rsi, (%r8,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L351
	cmpq	%r12, %rax
	jnb	.L358
.L357:
	movq	32(%rsp), %rcx
	leaq	1(%rax), %rsi
	subq	%rax, %rcx
	cmpq	$-1, %rcx
	je	.L352
	cmpq	%rsi, %r12
	jb	.L352
	addq	$2, %rcx
	cmpq	%rsi, %r12
	movl	$1, %esi
	cmovnb	%rcx, %rsi
	jmp	.L343
	.p2align 4,,10
	.p2align 3
.L373:
	movq	$0, (%r10,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L376
	cmpq	%r12, %rax
	jb	.L383
.L562:
	movq	32(%rsp), %rax
	leaq	0(,%rax,4), %rax
	movq	%rax, 184(%rsp)
.L378:
	movq	32(%rsp), %rax
	movq	160(%rsp), %rsi
	cmpq	%r12, %rax
	movq	%rax, %rcx
	movq	88(%rsp), %rax
	cmova	%r12, %rcx
	addq	%rax, %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L387:
	movq	8(%rsp), %rdi
	leaq	(%rbx,%rax), %rdx
	cmpq	%rdi, %rdx
	jnb	.L384
	movq	(%rsi,%rax,8), %rdx
	movq	24(%rsp), %rdi
	movq	%rdx, (%rdi,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L387
.L386:
	cmpq	%r12, %rax
	jnb	.L391
	movq	32(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L388
	cmpq	%rcx, %r12
	jb	.L388
	addq	$2, %rdx
	cmpq	%rcx, %r12
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L381
	.p2align 4,,10
	.p2align 3
.L347:
	movq	16(%rsp), %rsi
	movq	$0, (%rsi,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L351
	cmpq	%r12, %rax
	jb	.L357
	jmp	.L355
	.p2align 4,,10
	.p2align 3
.L437:
	xorl	%eax, %eax
	movl	$2, %esi
.L372:
	movq	32(%rsp), %rdi
	movq	%rsi, %rcx
	pxor	%xmm0, %xmm0
	shrq	%rcx
	salq	$2, %rdi
	salq	$4, %rcx
	leaq	8(%rax,%rdi), %rdx
	movq	%rdi, 184(%rsp)
	leaq	(%r11,%rdx,8), %rdx
	leaq	(%rcx,%rdx), %rdi
	andl	$16, %ecx
	je	.L379
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	je	.L537
	.p2align 4,,10
	.p2align 3
.L379:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdx, %rdi
	jne	.L379
.L537:
	movq	%rsi, %rdx
	andq	$-2, %rdx
	addq	%rax, %rdx
	andl	$1, %esi
	je	.L382
	movq	$0, (%r10,%rdx,8)
.L382:
	cmpq	$2, 72(%rsp)
	ja	.L378
	xorl	%eax, %eax
	movl	$2, %ecx
.L381:
	movq	184(%rsp), %rdi
	movq	32(%rsp), %rbx
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	leaq	10(%rbx,%rdi), %rdx
	salq	$4, %rsi
	addq	%rax, %rdx
	leaq	(%r11,%rdx,8), %rdx
	leaq	(%rsi,%rdx), %rdi
	andl	$16, %esi
	je	.L389
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L541
	.p2align 4,,10
	.p2align 3
.L389:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L389
.L541:
	testb	$1, %cl
	je	.L391
	andq	$-2, %rcx
	addq	%rcx, %rax
.L388:
	movq	24(%rsp), %rbx
	movq	$0, (%rbx,%rax,8)
.L391:
	movq	16(%rsp), %rdi
	movq	112(%rsp), %r8
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L394:
	movq	(%rdi,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	(%r11,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	(%r9,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r8,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r12
	jne	.L394
	movq	%r14, 72(%rsp)
	movq	40(%rsp), %rdi
	movq	%r9, %r14
	xorl	%eax, %eax
	movq	24(%rsp), %r8
	movq	128(%rsp), %r9
	xorl	%edx, %edx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L395:
	movq	(%r8,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	(%rdi,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	(%r10,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r9,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r12
	jne	.L395
	movq	%r10, 152(%rsp)
	movq	%r14, %r9
	movq	%rbp, %r14
	xorl	%eax, %eax
	movq	120(%rsp), %r10
	movq	16(%rsp), %rbp
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	.p2align 4,,10
	.p2align 3
.L396:
	movq	0(%rbp,%r8,8), %rcx
	movq	(%r9,%r8,8), %rsi
	xorl	%ebx, %ebx
	xorl	%edi, %edi
	shldq	$2, %rcx, %rbx
	shldq	$1, %rsi, %rdi
	addq	%rsi, %rsi
	salq	$2, %rcx
	addq	%rsi, %rcx
	adcq	%rdi, %rbx
	addq	(%r11,%r8,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r10,%r8,8)
	addq	$1, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %r12
	jne	.L396
	movq	%r15, 176(%rsp)
	movq	%r14, %r15
	movq	%r13, %r14
	xorl	%eax, %eax
	movq	152(%rsp), %r10
	movq	%r11, %r13
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	movq	%r9, 152(%rsp)
	movq	40(%rsp), %rbp
	movq	24(%rsp), %r9
	movq	136(%rsp), %r11
	.p2align 4,,10
	.p2align 3
.L397:
	movq	(%r9,%r8,8), %rcx
	movq	(%r10,%r8,8), %rsi
	xorl	%ebx, %ebx
	xorl	%edi, %edi
	shldq	$2, %rcx, %rbx
	shldq	$1, %rsi, %rdi
	addq	%rsi, %rsi
	salq	$2, %rcx
	addq	%rsi, %rcx
	adcq	%rdi, %rbx
	addq	0(%rbp,%r8,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r11,%r8,8)
	addq	$1, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %r12
	jne	.L397
	movq	%r13, %r11
	movq	16(%rsp), %rcx
	movq	96(%rsp), %rdi
	movq	%r12, %r8
	movq	152(%rsp), %r9
	movq	%r11, %rsi
	movq	%r15, %rbp
	movq	%r14, %r13
	movq	%r11, 152(%rsp)
	movq	176(%rsp), %r15
	movq	%r9, %rdx
	movq	%r10, 160(%rsp)
	movq	72(%rsp), %r14
	call	point_minus
	movq	24(%rsp), %rcx
	movq	40(%rsp), %rsi
	movq	%r12, %r8
	movq	160(%rsp), %rdx
	movq	104(%rsp), %rdi
	movl	%eax, 72(%rsp)
	call	point_minus
	cmpq	$511, %r12
	movq	152(%rsp), %r11
	movl	%eax, %ebx
	jbe	.L563
	movq	40(%rsp), %rsi
	movq	48(%rsp), %r8
	movq	%r12, %rcx
	movq	%r11, %rdi
	movq	%r11, 40(%rsp)
	movq	64(%rsp), %rdx
	cmpq	$4095, %r12
	ja	.L401
	call	toom3
	movq	48(%rsp), %r8
	movq	%r12, %rcx
	movq	%r15, %rdx
	movq	128(%rsp), %rsi
	movq	112(%rsp), %rdi
	call	toom3
	movq	48(%rsp), %r8
	movq	%r12, %rcx
	movq	%rbp, %rdx
	movq	136(%rsp), %rsi
	movq	120(%rsp), %rdi
	call	toom3
	movq	48(%rsp), %r8
	movq	80(%rsp), %rdx
	movq	%r12, %rcx
	movq	104(%rsp), %rsi
	movq	96(%rsp), %rdi
	call	toom3
	movq	48(%rsp), %r8
	movq	56(%rsp), %rdx
	movq	%r12, %rcx
	movq	24(%rsp), %rsi
	movq	16(%rsp), %rdi
	call	toom3
	movq	40(%rsp), %r11
.L429:
	movq	32(%rsp), %rdi
	leaq	0(,%r14,8), %rdx
	leaq	0(,%rdi,8), %rax
	subq	%rdi, %rax
	salq	$4, %rax
	leaq	224(%r11,%rax), %rsi
	movq	184(%rsp), %rax
	addq	%rdi, %rax
	leaq	(%rdi,%rax,2), %rax
	salq	$4, %rax
	leaq	352(%r11,%rax), %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L402:
	movdqu	(%rsi,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L402
	xorl	%eax, %eax
	xorl	%edx, %edx
	cmpl	%ebx, 72(%rsp)
	je	.L438
	movq	80(%rsp), %r9
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L404:
	movq	0(%r13,%rcx,8), %rdi
	addq	(%r9,%rcx,8), %rax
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
	cmpq	%r14, %rcx
	jb	.L404
	movq	80(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L405:
	movq	(%rdi,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	(%r15,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r15,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r14, %rsi
	jb	.L405
.L408:
	movq	88(%rsp), %rax
	leaq	-32(%r13), %rsi
	leaq	0(%r13,%rax), %rdx
	xorl	%eax, %eax
.L406:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L406
	movq	88(%rsp), %rax
	leaq	-32(%r15), %rsi
	leaq	(%r15,%rax), %rdx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L409:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L409
	movq	64(%rsp), %r9
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L410:
	movq	0(%r13,%rcx,8), %rdi
	addq	(%r9,%rcx,8), %rax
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
	cmpq	%r14, %rcx
	jb	.L410
	movq	56(%rsp), %r9
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L411:
	movq	0(%r13,%rcx,8), %rdi
	addq	(%r9,%rcx,8), %rax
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
	cmpq	%r14, %rcx
	jb	.L411
	movq	64(%rsp), %r9
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L412:
	movq	0(%rbp,%rcx,8), %rdi
	addq	(%r9,%rcx,8), %rax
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
	cmpq	%r14, %rcx
	jb	.L412
	movq	56(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L413:
	movq	(%rdi,%rsi,8), %rcx
	xorl	%ebx, %ebx
	movq	0(%rbp,%rsi,8), %r8
	shldq	$4, %rcx, %rbx
	salq	$4, %rcx
	movq	%r8, %r9
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, %rcx
	subq	%rax, %r9
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rcx, %r8
	movq	%r9, 0(%rbp,%rsi,8)
	setb	%cl
	movzbl	%cl, %ecx
	addq	%rcx, %rax
	adcq	$0, %rdx
	addq	$1, %rsi
	cmpq	%r14, %rsi
	jb	.L413
	movq	88(%rsp), %rdx
	leaq	-32(%rbp), %rsi
	xorl	%eax, %eax
	addq	%rbp, %rdx
	.p2align 4,,10
	.p2align 3
.L414:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L414
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L415:
	movq	0(%rbp,%rcx,8), %rdi
	addq	(%r15,%rcx,8), %rax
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
	cmpq	%r14, %rcx
	jb	.L415
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L416:
	movq	0(%r13,%rsi,8), %rcx
	xorl	%ebx, %ebx
	movq	0(%rbp,%rsi,8), %rdi
	shldq	$1, %rcx, %rbx
	addq	%rcx, %rcx
	movq	%rdi, %r8
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, %rcx
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rcx, %rdi
	movq	%r8, 0(%rbp,%rsi,8)
	setb	%cl
	movzbl	%cl, %ecx
	addq	%rcx, %rax
	adcq	$0, %rdx
	addq	$1, %rsi
	cmpq	%r14, %rsi
	jb	.L416
	xorl	%esi, %esi
	xorl	%ecx, %ecx
	movl	$3, %edi
	movabsq	$-6148914691236517205, %r8
	.p2align 4,,10
	.p2align 3
.L417:
	movq	0(%rbp,%rcx,8), %rax
	subq	%rsi, %rax
	imulq	%r8, %rax
	movq	%rax, 0(%rbp,%rcx,8)
	mulq	%rdi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	movq	%rdx, %rsi
	cmpq	%r14, %rcx
	jb	.L417
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L418:
	movq	(%r15,%rcx,8), %rdi
	addq	0(%rbp,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, (%r15,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r14, %rcx
	jb	.L418
	movq	8(%rsp), %r12
	addq	%r12, %r12
	je	.L422
	movq	144(%rsp), %rbx
	pxor	%xmm0, %xmm0
	movq	%rbx, %rax
	leaq	(%rbx,%r12,8), %rdx
	testb	$2, %r12b
	je	.L421
	addq	$16, %rax
	movups	%xmm0, (%rbx)
	cmpq	%rax, %rdx
	je	.L422
	.p2align 4,,10
	.p2align 3
.L421:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L421
.L422:
	movq	64(%rsp), %rax
	xorl	%r9d, %r9d
	movq	%r12, %r10
	movq	%r13, 208(%rsp)
	leaq	232(%rsp), %r13
	movq	%r15, 200(%rsp)
	movq	144(%rsp), %rdi
	movq	%r14, %r15
	movq	%rax, 192(%rsp)
	movq	56(%rsp), %rax
	movq	%r13, %r14
	leaq	192(%rsp), %r11
	movq	%r12, %r13
	movq	%rbp, 216(%rsp)
	movq	32(%rsp), %r12
	movq	%r9, %rbx
	movq	%rax, 224(%rsp)
	movq	168(%rsp), %r8
	jmp	.L420
	.p2align 4,,10
	.p2align 3
.L426:
	addq	$8, %r11
	addq	%r12, %rbx
	subq	%r12, %r10
	addq	%r8, %rdi
	cmpq	%r11, %r14
	je	.L564
.L420:
	cmpq	%r13, %rbx
	jnb	.L426
	movq	%r13, 8(%rsp)
	cmpq	%r10, %r15
	movq	%r10, %rcx
	movq	(%r11), %rbp
	cmovbe	%r15, %rcx
	movq	%r12, %r9
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L425:
	movq	0(%rbp,%rsi,8), %r12
	xorl	%r13d, %r13d
	addq	(%rdi,%rsi,8), %r12
	adcq	$0, %r13
	addq	%r12, %rax
	adcq	%r13, %rdx
	movq	%rax, (%rdi,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rcx, %rsi
	jne	.L425
	movq	%rax, %rsi
	movq	8(%rsp), %r13
	movq	%r9, %r12
	orq	%rdx, %rsi
	je	.L426
	cmpq	%r10, %rcx
	jnb	.L426
	movq	%rdi, %r9
	.p2align 4,,10
	.p2align 3
.L427:
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L550
	cmpq	%r10, %rcx
	jb	.L427
.L550:
	movq	%r9, %rdi
	jmp	.L426
	.p2align 4,,10
	.p2align 3
.L564:
	addq	$248, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L401:
	call	mul4
	movq	48(%rsp), %r8
	movq	%r12, %rcx
	movq	%r15, %rdx
	movq	128(%rsp), %rsi
	movq	112(%rsp), %rdi
	call	mul4
	movq	48(%rsp), %r8
	movq	%r12, %rcx
	movq	%rbp, %rdx
	movq	136(%rsp), %rsi
	movq	120(%rsp), %rdi
	call	mul4
	movq	48(%rsp), %r8
	movq	80(%rsp), %rdx
	movq	%r12, %rcx
	movq	104(%rsp), %rsi
	movq	96(%rsp), %rdi
	call	mul4
	movq	48(%rsp), %r8
	movq	56(%rsp), %rdx
	movq	%r12, %rcx
	movq	24(%rsp), %rsi
	movq	16(%rsp), %rdi
	call	mul4
	movq	40(%rsp), %r11
	jmp	.L429
	.p2align 4,,10
	.p2align 3
.L384:
	movq	24(%rsp), %rdi
	movq	$0, (%rdi,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jnb	.L386
	jmp	.L387
	.p2align 4,,10
	.p2align 3
.L438:
	movq	80(%rsp), %rdi
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L403:
	movq	(%rdi,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	0(%r13,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, 0(%r13,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r14, %rsi
	jb	.L403
	movq	80(%rsp), %r9
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L407:
	movq	(%r15,%rcx,8), %rdi
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, (%r15,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r14, %rcx
	jb	.L407
	jmp	.L408
	.p2align 4,,10
	.p2align 3
.L563:
	cmpq	$16, %r12
	jbe	.L565
	movq	40(%rsp), %rsi
	movq	48(%rsp), %r8
	movq	%r11, %rdi
	movq	%r12, %rcx
	movq	64(%rsp), %rdx
	movq	%r11, 40(%rsp)
	call	karatsuba_sum.part.0
	movq	48(%rsp), %r8
	movq	%r12, %rcx
	movq	%r15, %rdx
	movq	128(%rsp), %rsi
	movq	112(%rsp), %rdi
	call	karatsuba_sum.part.0
	movq	48(%rsp), %r8
	movq	%r12, %rcx
	movq	%rbp, %rdx
	movq	136(%rsp), %rsi
	movq	120(%rsp), %rdi
	call	karatsuba_sum.part.0
	movq	48(%rsp), %r8
	movq	80(%rsp), %rdx
	movq	%r12, %rcx
	movq	104(%rsp), %rsi
	movq	96(%rsp), %rdi
	call	karatsuba_sum.part.0
	movq	48(%rsp), %r8
	movq	56(%rsp), %rdx
	movq	%r12, %rcx
	movq	24(%rsp), %rsi
	movq	16(%rsp), %rdi
	call	karatsuba_sum.part.0
	movq	40(%rsp), %r11
	jmp	.L429
.L565:
	movq	40(%rsp), %rsi
	movq	64(%rsp), %rdx
	movq	%r11, %rdi
	movq	%r12, %rcx
	movq	%r11, 40(%rsp)
	call	kru_base140
	movq	112(%rsp), %rdi
	movq	%r12, %rcx
	movq	%r15, %rdx
	movq	128(%rsp), %rsi
	call	kru_base140
	movq	120(%rsp), %rdi
	movq	%r12, %rcx
	movq	%rbp, %rdx
	movq	136(%rsp), %rsi
	call	kru_base140
	movq	80(%rsp), %rdx
	movq	104(%rsp), %rsi
	movq	%r12, %rcx
	movq	96(%rsp), %rdi
	call	kru_base140
	movq	56(%rsp), %rdx
	movq	24(%rsp), %rsi
	movq	%r12, %rcx
	movq	16(%rsp), %rdi
	call	kru_base140
	movq	40(%rsp), %r11
	jmp	.L429
	.p2align 4,,10
	.p2align 3
.L561:
	cmpq	%rdx, %r12
	movq	%rdx, %rsi
	movq	152(%rsp), %rbx
	cmovbe	%r12, %rsi
	cmpq	$4, %rsi
	jbe	.L325
	leaq	8(%rbx), %rdi
	cmpq	%rdi, %r11
	jne	.L566
.L325:
	movq	(%rbx,%rcx,8), %rdi
	movq	%rdi, (%r11,%rcx,8)
	addq	$1, %rcx
	cmpq	%rsi, %rcx
	jb	.L325
.L326:
	cmpq	%r12, %rcx
	jnb	.L330
	movq	32(%rsp), %rsi
	leaq	1(%rcx), %rdi
	subq	%rcx, %rsi
	cmpq	$-1, %rsi
	je	.L327
	cmpq	%rdi, %r12
	jb	.L327
	addq	$2, %rsi
	cmpq	%rdi, %r12
	movl	$1, %edi
	cmovnb	%rsi, %rdi
	movq	%rdi, 88(%rsp)
	jmp	.L431
	.p2align 4,,10
	.p2align 3
.L358:
	cmpq	%rdx, %r12
	cmovbe	%r12, %rdx
	movq	%rdx, %rcx
	cmpq	$4, %rdx
	jbe	.L435
	movq	32(%rsp), %rax
	movq	160(%rsp), %rdi
	xorl	%edx, %edx
	leaq	(%rax,%rax,2), %rax
	leaq	48(%r11,%rax,8), %rsi
	leaq	8(%rdi), %rax
	cmpq	%rax, %rsi
	jne	.L567
	movq	40(%rsp), %rsi
.L364:
	movq	(%rdi,%rdx,8), %rax
	movq	%rax, (%rsi,%rdx,8)
	addq	$1, %rdx
	cmpq	%rcx, %rdx
	jb	.L364
.L365:
	cmpq	%r12, %rdx
	jnb	.L369
	movq	32(%rsp), %rax
	leaq	1(%rdx), %rcx
	subq	%rdx, %rax
	cmpq	$-1, %rax
	je	.L366
	cmpq	%rcx, %r12
	jb	.L366
	addq	$2, %rax
	cmpq	%rcx, %r12
	movl	$1, %ecx
	cmovnb	%rax, %rcx
	jmp	.L430
	.p2align 4,,10
	.p2align 3
.L566:
	movq	%rsi, %rdi
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	shrq	%rdi
	salq	$4, %rdi
	.p2align 4,,10
	.p2align 3
.L322:
	movdqu	(%rbx,%rcx), %xmm4
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm4, (%r11,%rcx)
	addq	$16, %rcx
	cmpq	%rdi, %rcx
	jne	.L322
	movq	%rsi, %rcx
	andq	$-2, %rcx
	andl	$1, %esi
	je	.L323
	movq	152(%rsp), %rbx
	movq	(%rbx,%rcx,8), %rsi
	movq	%rsi, (%r11,%rcx,8)
	addq	$1, %rcx
	jmp	.L326
.L567:
	movq	%rcx, %rdx
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	xorl	%eax, %eax
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L361:
	movdqu	(%rdi,%rax), %xmm5
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm5, (%rsi,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L361
	movq	%rcx, %rdx
	andq	$-2, %rdx
	andl	$1, %ecx
	je	.L362
	movq	160(%rsp), %rax
	movq	40(%rsp), %rdi
	movq	(%rax,%rdx,8), %rax
	movq	%rax, (%rdi,%rdx,8)
	addq	$1, %rdx
	jmp	.L365
.L435:
	movq	40(%rsp), %rsi
	movq	160(%rsp), %rdi
	xorl	%edx, %edx
	jmp	.L364
.L338:
	movq	$0, (%r9,%rcx,8)
	leaq	-4(%r14), %rbx
	jmp	.L339
.L377:
	movq	$0, (%r10,%rax,8)
	movq	32(%rsp), %rax
	leaq	0(,%rax,4), %rax
	movq	%rax, 184(%rsp)
	jmp	.L378
.L323:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm6
	movq	%xmm6, %rcx
	jmp	.L326
.L362:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm7
	movq	%xmm7, %rdx
	jmp	.L365
	.size	toom3, .-toom3
	.p2align 4
	.type	mul4, @function
mul4:
	pushq	%r15
	leaq	3(%rcx), %rax
	pushq	%r14
	shrq	$2, %rax
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$392, %rsp
	movq	%rdx, 112(%rsp)
	leaq	3(%rax), %rdx
	leaq	(%rdx,%rdx), %r15
	salq	$4, %rdx
	movq	%rcx, 8(%rsp)
	leaq	(%r8,%rdx), %rcx
	movq	%rdi, 72(%rsp)
	leaq	2(%rax), %rdi
	leaq	(%rcx,%rdx), %r12
	movq	%rsi, 80(%rsp)
	movq	%r8, %rsi
	leaq	(%r12,%rdx), %r10
	movq	%r8, 88(%rsp)
	leaq	(%r10,%rdx), %r9
	movq	%rdi, 40(%rsp)
	salq	$3, %rdi
	leaq	(%r9,%rdx), %rbx
	movq	%rdi, 144(%rsp)
	leaq	(%rbx,%rdx), %r8
	movq	%rax, 16(%rsp)
	leaq	(%r8,%rdx), %r11
	movq	%rcx, 128(%rsp)
	leaq	(%r11,%rdi), %r14
	movq	%r11, 48(%rsp)
	leaq	(%r14,%rdi), %rbp
	movq	%r14, 152(%rsp)
	movq	%rbp, 24(%rsp)
	addq	%rdi, %rbp
	leaq	0(%rbp,%rdi), %r13
	movq	%rbp, 32(%rsp)
	leaq	0(%r13,%rdx), %r11
	movq	%r10, 160(%rsp)
	leaq	(%r11,%rdx), %rbp
	movq	%rcx, 264(%rsp)
	leaq	0(%rbp,%rdx), %r14
	movq	%r8, 104(%rsp)
	leaq	(%r14,%rdx), %rdi
	subq	$16, %rdx
	movq	%rsi, 256(%rsp)
	movq	%rdi, 96(%rsp)
	movq	%r12, 272(%rsp)
	movdqa	.LC4(%rip), %xmm0
	movq	%rdx, 56(%rsp)
	movq	.LC5(%rip), %rcx
	leaq	(%rax,%rax), %rdx
	leaq	0(,%rax,8), %rax
	movq	%r10, 280(%rsp)
	xorl	%r10d, %r10d
	movq	%rax, 136(%rsp)
	leaq	256(%rsp), %rax
	movq	%rbx, 296(%rsp)
	movq	%rbx, 184(%rsp)
	movq	%r10, %rbx
	movq	%r13, 192(%rsp)
	movq	48(%rsp), %r13
	movq	%rbp, 208(%rsp)
	movq	40(%rsp), %rbp
	movq	%r14, 216(%rsp)
	movq	152(%rsp), %r14
	movq	%r9, 288(%rsp)
	movq	%r8, 304(%rsp)
	movq	%rcx, 240(%rsp)
	movl	$0, 248(%rsp)
	movq	%rdx, 120(%rsp)
	movq	%rax, 64(%rsp)
	movq	%r12, 168(%rsp)
	movq	%r9, 176(%rsp)
	movq	%r11, 200(%rsp)
	movaps	%xmm0, 224(%rsp)
	jmp	.L601
	.p2align 4,,10
	.p2align 3
.L599:
	addq	$1, %rbx
	cmpq	$7, %rbx
	je	.L703
.L601:
	cmpq	$6, %rbx
	je	.L704
	movl	224(%rsp,%rbx,4), %eax
	movq	%r13, %r9
	movl	%eax, %r8d
	movl	%eax, %ecx
	shrl	$31, %r8d
	negl	%ecx
	cmovs	%eax, %ecx
	subq	$8, %rsp
	pushq	40(%rsp)
	pushq	40(%rsp)
	pushq	%rbp
	movq	48(%rsp), %rdx
	movq	40(%rsp), %rsi
	movq	104(%rsp), %rdi
	movl	%r8d, 80(%rsp)
	movl	%ecx, 72(%rsp)
	call	eval4pm
	addq	$24, %rsp
	movq	%r14, %r9
	pushq	40(%rsp)
	movl	%eax, %r12d
	pushq	40(%rsp)
	pushq	%rbp
	movl	80(%rsp), %r8d
	movl	72(%rsp), %ecx
	movq	48(%rsp), %rdx
	movq	40(%rsp), %rsi
	movq	112(%rsp), %rdi
	call	eval4pm
	addq	$32, %rsp
.L587:
	movq	64(%rsp), %rdi
	movl	%eax, 48(%rsp)
	movq	(%rdi,%rbx,8), %r9
	cmpq	$511, %rbp
	jbe	.L705
	movq	%r9, 40(%rsp)
	movq	96(%rsp), %r8
	movq	%rbp, %rcx
	movq	%r9, %rdx
	movq	%r14, %rsi
	movq	%r13, %rdi
	cmpq	$4095, %rbp
	jbe	.L706
	call	mul4
	movl	48(%rsp), %eax
	movq	40(%rsp), %r9
	.p2align 4,,10
	.p2align 3
.L597:
	movq	56(%rsp), %rdi
	pxor	%xmm1, %xmm1
	movups	%xmm1, (%r9,%rdi)
	cmpl	%eax, %r12d
	je	.L599
	movl	$1, %ecx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L600:
	leaq	-1(%rcx), %rdx
	subq	(%r9,%rax,8), %rdx
	movq	%rdx, (%r9,%rax,8)
	sete	%dl
	addq	$1, %rax
	andq	%rdx, %rcx
	cmpq	%r15, %rax
	jb	.L600
	addq	$1, %rbx
	cmpq	$7, %rbx
	jne	.L601
.L703:
	movq	16(%rsp), %rdi
	movq	136(%rsp), %rax
	leaq	0(,%r15,8), %rdx
	movq	168(%rsp), %r12
	movq	176(%rsp), %r9
	addq	%rdi, %rax
	movq	88(%rsp), %rdi
	movq	184(%rsp), %rbx
	salq	$4, %rax
	movq	192(%rsp), %r13
	movq	200(%rsp), %r11
	movq	208(%rsp), %rbp
	movq	216(%rsp), %r14
	leaq	400(%rdi,%rax), %rcx
	xorl	%eax, %eax
	movq	128(%rsp), %rsi
.L602:
	movdqu	(%rsi,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L602
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L603:
	movq	(%r12,%rsi,8), %rcx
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
	jb	.L603
	movq	%rdi, %rbx
	movq	%r15, %rsi
	movq	%r13, %rdi
	call	signed_divsmall.constprop.2
	movq	88(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L604:
	movq	0(%r13,%rcx,8), %r8
	addq	(%rdi,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%r8, %r10
	subq	%rax, %r10
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r8
	setb	%sil
	movq	%r10, 0(%r13,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L604
	movq	104(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L605:
	movq	0(%r13,%rcx,8), %r8
	addq	(%rdi,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%r8, %r10
	subq	%rax, %r10
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r8
	setb	%sil
	movq	%r10, 0(%r13,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L605
	xorl	%eax, %eax
	movq	128(%rsp), %rdi
	xorl	%edx, %edx
	movq	%rax, %rcx
	.p2align 4,,10
	.p2align 3
.L606:
	movq	(%rdi,%rdx,8), %r8
	movq	(%r12,%rdx,8), %rax
	movq	%r8, %rsi
	subq	%rax, %rsi
	movq	%rsi, %r10
	subq	%rcx, %r10
	cmpq	%rax, %r8
	setb	%al
	cmpq	%rcx, %rsi
	movq	%r10, (%r11,%rdx,8)
	setb	%cl
	addq	$1, %rdx
	orl	%ecx, %eax
	movzbl	%al, %ecx
	cmpq	%r15, %rdx
	jb	.L606
	movq	%r15, %rsi
	movq	%r11, %rdi
	call	signed_divsmall.constprop.2
	movq	16(%rsp), %rdi
	movq	120(%rsp), %rax
	movq	88(%rsp), %rdx
	addq	%rdi, %rax
	salq	$4, %rax
	leaq	144(%rdx,%rax), %rsi
	leaq	(%rdi,%rdi,4), %rax
	leaq	(%rdi,%rax,2), %rax
	salq	$4, %rax
	leaq	496(%rdx,%rax), %rcx
	leaq	0(,%r15,8), %rdx
	xorl	%eax, %eax
.L607:
	movdqu	(%rsi,%rax), %xmm2
	movups	%xmm2, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L607
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L608:
	movq	(%r9,%rsi,8), %rcx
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
	jb	.L608
	movq	%rdi, %rbx
	movq	%r15, %rsi
	movq	%rbp, %rdi
	call	signed_divsmall.constprop.2
	movq	88(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L609:
	movq	0(%rbp,%rcx,8), %r8
	addq	(%rdi,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%r8, %r10
	subq	%rax, %r10
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r8
	setb	%sil
	movq	%r10, 0(%rbp,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L609
	movq	104(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %r8
	.p2align 4,,10
	.p2align 3
.L610:
	movq	(%rdi,%rsi,8), %rcx
	xorl	%ebx, %ebx
	movq	0(%rbp,%rsi,8), %r10
	shldq	$6, %rcx, %rbx
	salq	$6, %rcx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, %rcx
	movq	%r10, %rbx
	subq	%rax, %rbx
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rcx, %r10
	setb	%cl
	movq	%rbx, 0(%rbp,%rsi,8)
	movzbl	%cl, %ecx
	addq	%rcx, %rax
	adcq	$0, %rdx
	addq	$1, %rsi
	cmpq	%r15, %rsi
	jb	.L610
	movq	%r8, %rbx
	xorl	%eax, %eax
	movq	160(%rsp), %r8
	xorl	%edx, %edx
	movq	%rax, %rcx
	.p2align 4,,10
	.p2align 3
.L611:
	movq	(%r8,%rdx,8), %rdi
	movq	(%r9,%rdx,8), %rax
	movq	%rdi, %rsi
	subq	%rax, %rsi
	movq	%rsi, %r10
	subq	%rcx, %r10
	cmpq	%rax, %rdi
	setb	%al
	cmpq	%rcx, %rsi
	movq	%r10, (%r14,%rdx,8)
	setb	%cl
	addq	$1, %rdx
	orl	%ecx, %eax
	movzbl	%al, %ecx
	cmpq	%r15, %rdx
	jb	.L611
	movq	%r15, %rsi
	movq	%r14, %rdi
	call	signed_divsmall.constprop.1
	movq	%r15, %rsi
	movq	%rbp, %rdi
	call	signed_divsmall.constprop.1
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L612:
	movq	0(%rbp,%rcx,8), %rdi
	addq	0(%r13,%rcx,8), %rax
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
	jb	.L612
	movq	%r15, %rsi
	movq	%rbp, %rdi
	call	signed_divsmall.constprop.0
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L613:
	movq	0(%r13,%rcx,8), %rdi
	addq	0(%rbp,%rcx,8), %rax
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
	jb	.L613
	movq	88(%rsp), %r8
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L614:
	movq	(%rbx,%rcx,8), %rdi
	addq	(%r8,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r9
	subq	%rax, %r9
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r9, (%rbx,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L614
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	movl	$9, %r8d
	.p2align 4,,10
	.p2align 3
.L615:
	movq	%r8, %rax
	mulq	0(%r13,%rcx,8)
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	(%rbx,%rcx,8), %rdx
	movq	%rsi, %rax
	movq	%rdx, %r9
	subq	%rsi, %r9
	movq	%rdi, %rsi
	xorl	%edi, %edi
	cmpq	%rax, %rdx
	setb	%al
	movq	%r9, (%rbx,%rcx,8)
	movzbl	%al, %eax
	addq	%rax, %rsi
	adcq	$0, %rdi
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L615
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	movl	$81, %r8d
	.p2align 4,,10
	.p2align 3
.L616:
	movq	%r8, %rax
	mulq	0(%rbp,%rcx,8)
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	(%rbx,%rcx,8), %rdx
	movq	%rsi, %rax
	movq	%rdx, %r9
	subq	%rsi, %r9
	movq	%rdi, %rsi
	xorl	%edi, %edi
	cmpq	%rax, %rdx
	setb	%al
	movq	%r9, (%rbx,%rcx,8)
	movzbl	%al, %eax
	addq	%rax, %rsi
	adcq	$0, %rdi
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L616
	movq	104(%rsp), %r9
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	movl	$729, %r8d
	.p2align 4,,10
	.p2align 3
.L617:
	movq	%r8, %rax
	mulq	(%r9,%rcx,8)
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	(%rbx,%rcx,8), %rdx
	movq	%rsi, %rax
	movq	%rdx, %r10
	subq	%rsi, %r10
	movq	%rdi, %rsi
	xorl	%edi, %edi
	cmpq	%rax, %rdx
	setb	%al
	movq	%r10, (%rbx,%rcx,8)
	movzbl	%al, %eax
	addq	%rax, %rsi
	adcq	$0, %rdi
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L617
	movq	%r15, %rsi
	movq	%rbx, %rdi
	call	signed_divsmall.constprop.0
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L618:
	movq	(%r14,%rcx,8), %rdi
	addq	(%r11,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, (%r14,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L618
	movq	%r15, %rsi
	movq	%r14, %rdi
	call	signed_divsmall.constprop.0
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L619:
	movq	(%rbx,%rcx,8), %rdi
	addq	(%r11,%rcx,8), %rax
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
	jb	.L619
	movl	$8, %edx
	movq	%r15, %rsi
	movq	%rbx, %rdi
	call	signed_divsmall
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L620:
	movq	(%rbx,%rcx,8), %rdi
	addq	(%r14,%rcx,8), %rax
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
	jb	.L620
	movq	%r15, %rsi
	movq	%rbx, %rdi
	movl	$5, %edx
	call	signed_divsmall
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	movl	$5, %r8d
	.p2align 4,,10
	.p2align 3
.L621:
	movq	%r8, %rax
	mulq	(%rbx,%rcx,8)
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	(%r14,%rcx,8), %rdx
	movq	%rsi, %rax
	movq	%rdx, %r9
	subq	%rsi, %r9
	movq	%rdi, %rsi
	xorl	%edi, %edi
	cmpq	%rax, %rdx
	setb	%al
	movq	%r9, (%r14,%rcx,8)
	movzbl	%al, %eax
	addq	%rax, %rsi
	adcq	$0, %rdi
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L621
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L622:
	movq	(%r11,%rcx,8), %rdi
	addq	(%r14,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, (%r11,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L622
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L623:
	movq	(%r11,%rcx,8), %rdi
	addq	(%rbx,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rdi, %r8
	subq	%rax, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rdi
	setb	%sil
	movq	%r8, (%r11,%rcx,8)
	movzbl	%sil, %esi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L623
	movq	8(%rsp), %r12
	addq	%r12, %r12
	je	.L624
	movq	112(%rsp), %rdi
	pxor	%xmm0, %xmm0
	movq	%rdi, %rax
	leaq	(%rdi,%r12,8), %rdx
	testb	$2, %r12b
	je	.L625
	addq	$16, %rax
	movups	%xmm0, (%rdi)
	cmpq	%rax, %rdx
	je	.L624
	.p2align 4,,10
	.p2align 3
.L625:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L625
.L624:
	movq	88(%rsp), %rax
	movq	%r14, 344(%rsp)
	movq	%r12, %r10
	movq	%r15, %r8
	movq	%r11, 328(%rsp)
	movq	%r12, %r15
	movq	144(%rsp), %r14
	leaq	320(%rsp), %r11
	movq	%rax, 320(%rsp)
	movq	104(%rsp), %rax
	movq	112(%rsp), %rdi
	movq	16(%rsp), %r12
	subq	$16, %r14
	movq	%r13, 336(%rsp)
	movq	%rbx, 360(%rsp)
	leaq	376(%rsp), %r13
	xorl	%ebx, %ebx
	movq	%rbp, 352(%rsp)
	movq	%rax, 368(%rsp)
	jmp	.L630
	.p2align 4,,10
	.p2align 3
.L626:
	addq	$8, %r11
	addq	%r12, %rbx
	subq	%r12, %r10
	addq	%r14, %rdi
	cmpq	%r13, %r11
	je	.L707
.L630:
	cmpq	%r15, %rbx
	jnb	.L626
	cmpq	%r10, %r8
	movq	%r10, %rcx
	movq	(%r11), %rbp
	movq	%r15, 8(%rsp)
	cmovbe	%r8, %rcx
	movq	%r12, %r15
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%r8, %r12
	.p2align 4,,10
	.p2align 3
.L627:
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
	cmpq	%rcx, %rsi
	jne	.L627
	movq	%r12, %r8
	movq	%r15, %r12
	movq	8(%rsp), %r15
	cmpq	%r10, %rcx
	jnb	.L626
	movq	%rax, %rsi
	orq	%rdx, %rsi
	je	.L626
	movq	%rdi, %r9
	.p2align 4,,10
	.p2align 3
.L628:
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L697
	cmpq	%r10, %rcx
	jb	.L628
.L697:
	movq	%r9, %rdi
	jmp	.L626
	.p2align 4,,10
	.p2align 3
.L706:
	call	toom3
	movq	40(%rsp), %r9
	movl	48(%rsp), %eax
	jmp	.L597
	.p2align 4,,10
	.p2align 3
.L705:
	cmpq	$16, %rbp
	jbe	.L708
	movq	96(%rsp), %r8
	movq	%r9, %rdx
	movq	%rbp, %rcx
	movq	%r14, %rsi
	movq	%r13, %rdi
	movq	%r9, 40(%rsp)
	call	karatsuba_sum.part.0
	movq	40(%rsp), %r9
	movl	48(%rsp), %eax
	jmp	.L597
	.p2align 4,,10
	.p2align 3
.L708:
	movq	%r9, %rdx
	movq	%rbp, %rcx
	movq	%r14, %rsi
	movq	%r13, %rdi
	movq	%r9, 40(%rsp)
	call	kru_base140
	movq	40(%rsp), %r9
	movl	48(%rsp), %eax
	jmp	.L597
	.p2align 4,,10
	.p2align 3
.L704:
	movq	120(%rsp), %rdi
	movq	16(%rsp), %rax
	leaq	(%rdi,%rax), %rdx
	testq	%rax, %rax
	je	.L631
	cmpq	%rbp, %rax
	movq	%rax, %rsi
	movq	72(%rsp), %rax
	movq	8(%rsp), %r11
	cmova	%rbp, %rsi
	leaq	(%rax,%rdx,8), %rdi
	xorl	%eax, %eax
.L574:
	leaq	(%rdx,%rax), %rcx
	cmpq	%r11, %rcx
	jnb	.L571
	movq	(%rdi,%rax,8), %rcx
	movq	%rcx, 0(%r13,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L574
	cmpq	%rbp, %rax
	jnb	.L576
.L581:
	movq	16(%rsp), %rcx
	leaq	1(%rax), %rsi
	subq	%rax, %rcx
	cmpq	$-1, %rcx
	je	.L575
	cmpq	%rsi, %rbp
	jb	.L575
	addq	$2, %rcx
	cmpq	%rsi, %rbp
	movl	$1, %esi
	cmovnb	%rcx, %rsi
	jmp	.L570
	.p2align 4,,10
	.p2align 3
.L631:
	xorl	%eax, %eax
	movl	$2, %esi
.L570:
	movq	16(%rsp), %rdi
	movq	136(%rsp), %rcx
	pxor	%xmm0, %xmm0
	subq	%rdi, %rcx
	movq	88(%rsp), %rdi
	leaq	42(%rax,%rcx,2), %rcx
	leaq	(%rdi,%rcx,8), %rcx
	movq	%rsi, %rdi
	shrq	%rdi
	salq	$4, %rdi
	leaq	(%rdi,%rcx), %r8
	andl	$16, %edi
	je	.L577
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %r8
	je	.L693
	.p2align 4,,10
	.p2align 3
.L577:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rcx, %r8
	jne	.L577
.L693:
	movq	%rsi, %rcx
	andq	$-2, %rcx
	addq	%rcx, %rax
	andl	$1, %esi
	je	.L580
	movq	$0, 0(%r13,%rax,8)
.L580:
	cmpq	$0, 16(%rsp)
	jne	.L576
	xorl	%eax, %eax
	movl	$2, %ecx
.L579:
	movq	16(%rsp), %rdi
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	movq	%rdi, %rdx
	salq	$4, %rsi
	salq	$4, %rdx
	subq	%rdi, %rdx
	movq	88(%rsp), %rdi
	leaq	44(%rax,%rdx), %rdx
	leaq	(%rdi,%rdx,8), %rdx
	leaq	(%rsi,%rdx), %rdi
	andl	$16, %esi
	je	.L589
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L696
	.p2align 4,,10
	.p2align 3
.L589:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L589
.L696:
	testb	$1, %cl
	je	.L591
	andq	$-2, %rcx
	addq	%rcx, %rax
.L588:
	movq	$0, (%r14,%rax,8)
.L591:
	xorl	%eax, %eax
	xorl	%r12d, %r12d
	jmp	.L587
	.p2align 4,,10
	.p2align 3
.L571:
	movq	$0, 0(%r13,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L574
	cmpq	%rbp, %rax
	jb	.L581
.L576:
	movq	16(%rsp), %rax
	movq	120(%rsp), %rdi
	cmpq	%rbp, %rax
	movq	%rax, %rsi
	cmova	%rbp, %rsi
	addq	%rdi, %rax
	movq	80(%rsp), %rdi
	leaq	(%rdi,%rax,8), %rdi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L585:
	movq	8(%rsp), %r11
	leaq	(%rdx,%rax), %rcx
	cmpq	%r11, %rcx
	jnb	.L582
	movq	(%rdi,%rax,8), %rcx
	movq	%rcx, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L585
.L584:
	cmpq	%rbp, %rax
	jnb	.L591
	movq	16(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L588
	cmpq	%rcx, %rbp
	jb	.L588
	addq	$2, %rdx
	cmpq	%rcx, %rbp
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L579
	.p2align 4,,10
	.p2align 3
.L707:
	addq	$392, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L582:
	movq	$0, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jnb	.L584
	jmp	.L585
.L575:
	movq	$0, 0(%r13,%rax,8)
	jmp	.L576
	.size	mul4, .-mul4
	.p2align 4
	.globl	kru_mp52_scratch_limbs
	.type	kru_mp52_scratch_limbs, @function
kru_mp52_scratch_limbs:
	endbr64
	movabsq	$1152921504606846926, %rdx
	leaq	-33(%rdi), %rax
	xorl	%ecx, %ecx
	cmpq	%rax, %rdx
	jnb	.L718
.L709:
	movq	%rcx, %rax
	ret
	.p2align 4,,10
	.p2align 3
.L718:
	movabsq	$-6148914691236517205, %rsi
.L714:
	cmpq	$511, %rdi
	ja	.L711
.L719:
	movq	%rdi, %rax
	leaq	1(%rdi), %rdx
	shrq	%rax
	subq	%rax, %rdx
	movq	%rdx, %rdi
	leaq	(%rcx,%rdx,4), %rcx
	cmpq	$16, %rdx
	jbe	.L709
	cmpq	$511, %rdi
	jbe	.L719
.L711:
	cmpq	$4095, %rdi
	ja	.L713
	addq	$2, %rdi
	movq	%rdi, %rax
	mulq	%rsi
	shrq	%rdx
	leaq	2(%rdx), %rdi
	leaq	(%rdi,%rdi,2), %rax
	leaq	(%rcx,%rax,8), %rcx
	jmp	.L714
	.p2align 4,,10
	.p2align 3
.L713:
	leaq	3(%rdi), %rax
	shrq	$2, %rax
	leaq	2(%rax), %rdi
	movq	%rdi, %rdx
	salq	$4, %rdx
	leaq	26(%rax,%rdx), %rax
	leaq	(%rcx,%rax,2), %rcx
	cmpq	$16, %rdi
	ja	.L711
	jmp	.L709
	.size	kru_mp52_scratch_limbs, .-kru_mp52_scratch_limbs
	.p2align 4
	.type	bz_workspace_2n, @function
bz_workspace_2n:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movq	%rdi, %rbx
	subq	$8, %rsp
	cmpq	$32, %rdi
	ja	.L721
	addq	$8, %rsp
	leaq	1(%rdi,%rdi,4), %rax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L721:
	movq	%rdi, %rbp
	shrq	%rbp
	cmpq	$65, %rdi
	ja	.L723
	leaq	1(%rbp,%rbp,4), %r12
.L724:
	movq	%rbp, %rdi
	call	kru_mp52_scratch_limbs@PLT
	movq	%rax, %rdx
	leaq	2(%rbp,%rbx,8), %rax
	cmpq	%r12, %rdx
	cmovb	%r12, %rdx
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	addq	%rdx, %rax
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L723:
	movq	%rdi, %r12
	shrq	$2, %r12
	cmpq	$131, %rdi
	ja	.L725
	leaq	1(%r12,%r12,4), %r13
.L726:
	movq	%r12, %rdi
	leaq	2(%r12,%rbp,8), %r12
	call	kru_mp52_scratch_limbs@PLT
	cmpq	%r13, %rax
	cmovb	%r13, %rax
	addq	%rax, %r12
	jmp	.L724
	.p2align 4,,10
	.p2align 3
.L725:
	movq	%rdi, %r13
	shrq	$3, %r13
	cmpq	$263, %rdi
	ja	.L727
	leaq	1(%r13,%r13,4), %r14
.L728:
	movq	%r13, %rdi
	leaq	2(%r13,%r12,8), %r13
	call	kru_mp52_scratch_limbs@PLT
	cmpq	%r14, %rax
	cmovb	%r14, %rax
	addq	%rax, %r13
	jmp	.L726
	.p2align 4,,10
	.p2align 3
.L727:
	movq	%rdi, %r14
	shrq	$4, %r14
	movq	%r14, %rdi
	call	bz_workspace_2n
	movq	%r14, %rdi
	leaq	2(%r14,%r13,8), %r14
	movq	%rax, %r15
	call	kru_mp52_scratch_limbs@PLT
	cmpq	%rax, %r15
	cmovb	%rax, %r15
	addq	%r15, %r14
	jmp	.L728
	.size	bz_workspace_2n, .-bz_workspace_2n
	.p2align 4
	.globl	kru_mp52_mul
	.type	kru_mp52_mul, @function
kru_mp52_mul:
	endbr64
	testq	%rcx, %rcx
	jne	.L805
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L805:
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
	jne	.L763
	testq	%rax, %rax
	jne	.L768
	cmpq	$32, %rbx
	ja	.L763
.L768:
	leaq	0(,%rbx,8), %rdx
	testq	%r12, %r12
	je	.L763
	movq	%r12, %rsi
	addq	%rdx, %rsi
	jc	.L763
	testq	%r13, %r13
	je	.L763
	addq	%r13, %rdx
	jc	.L763
	movq	%rbx, %rcx
	salq	$4, %rcx
	testq	%rbp, %rbp
	je	.L763
	addq	%rbp, %rcx
	jc	.L763
	cmpq	%rsi, %rbp
	jnb	.L769
	cmpq	%rcx, %r12
	jb	.L767
.L769:
	cmpq	%rdx, %rbp
	jnb	.L770
	cmpq	%rcx, %r13
	jb	.L767
.L770:
	testq	%rax, %rax
	je	.L742
	cmpq	%rax, %r15
	jb	.L762
	salq	$3, %rax
	testq	%r14, %r14
	je	.L763
	addq	%r14, %rax
	jc	.L763
	cmpq	%rsi, %r14
	jnb	.L771
	cmpq	%rax, %r12
	jb	.L767
.L771:
	cmpq	%rdx, %r14
	jnb	.L772
	cmpq	%rax, %r13
	jb	.L767
.L772:
	cmpq	%rcx, %r14
	jnb	.L742
	cmpq	%rax, %rbp
	jb	.L767
.L742:
	cmpq	$32, %rbx
	ja	.L748
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	kru_base140
	xorl	%eax, %eax
	jmp	.L730
	.p2align 4,,10
	.p2align 3
.L763:
	movl	$-1, %eax
.L730:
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
.L748:
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	cmpq	$256, %rbx
	jbe	.L806
	cmpq	$511, %rbx
	jbe	.L807
	cmpq	$4095, %rbx
	ja	.L751
	call	toom3
	xorl	%eax, %eax
	jmp	.L730
	.p2align 4,,10
	.p2align 3
.L806:
	call	karatsuba_diff
	xorl	%eax, %eax
	jmp	.L730
	.p2align 4,,10
	.p2align 3
.L751:
	call	mul4
	xorl	%eax, %eax
	jmp	.L730
	.p2align 4,,10
	.p2align 3
.L767:
	movl	$-2, %eax
	jmp	.L730
	.p2align 4,,10
	.p2align 3
.L807:
	call	karatsuba_sum.part.0
	xorl	%eax, %eax
	jmp	.L730
.L762:
	movl	$-4, %eax
	jmp	.L730
	.size	kru_mp52_mul, .-kru_mp52_mul
	.p2align 4
	.globl	kru_big53_add
	.type	kru_big53_add, @function
kru_big53_add:
	endbr64
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	movl	%edx, %r12d
	movq	%rcx, %rdx
	pushq	%rbp
	movl	%r9d, %ebp
	pushq	%rbx
	movq	72(%rsp), %rbx
	movq	56(%rsp), %rcx
	movq	64(%rsp), %r9
	testq	%rbx, %rbx
	je	.L881
	movq	%rsi, %rax
	leal	1(%r12), %esi
	cmpl	$1, %esi
	jbe	.L890
	cmpl	$1, %r12d
	jne	.L881
.L890:
	leal	1(%rbp), %esi
	cmpl	$1, %esi
	jbe	.L891
	cmpl	$1, %ebp
	jne	.L881
.L891:
	cmpq	$-1, %rax
	je	.L871
	cmpq	$-1, %r8
	je	.L871
	cmpq	%r8, %rax
	movq	%r8, %r13
	cmovnb	%rax, %r13
	leaq	1(%r13), %r14
	cmpq	%r14, %r9
	jb	.L864
	movq	%rax, %rsi
	movl	$-1, %r15d
	shrq	$61, %rsi
	jne	.L808
	testq	%rdi, %rdi
	jne	.L892
	testq	%rax, %rax
	jne	.L808
.L892:
	leaq	0(,%rax,8), %rsi
	movl	$-1, %r15d
	addq	%rdi, %rsi
	movq	%rsi, -24(%rsp)
	jc	.L808
	movq	%r8, %rsi
	shrq	$61, %rsi
	jne	.L808
	testq	%r8, %r8
	je	.L893
	testq	%rdx, %rdx
	je	.L808
.L893:
	leaq	0(,%r8,8), %rsi
	addq	%rdx, %rsi
	movq	%rsi, -16(%rsp)
	jc	.L871
	movq	%r9, %rsi
	shrq	$61, %rsi
	jne	.L871
	testq	%rcx, %rcx
	je	.L871
	leaq	0(,%r9,8), %r11
	xorl	%esi, %esi
	movq	%rcx, %r10
	movl	$-1, %r15d
	addq	%rcx, %r11
	setc	%sil
	testq	%rsi, %rsi
	jne	.L808
	cmpq	$-5, %rbx
	ja	.L808
	leaq	4(%rbx), %r15
	movq	%r15, -32(%rsp)
	cmpq	%r11, %rdi
	jnb	.L894
	movq	-24(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L878
.L894:
	cmpq	%r11, %rdx
	jnb	.L895
	movq	-16(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L878
.L895:
	cmpq	%r11, %rbx
	jnb	.L896
	movq	-32(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L878
.L896:
	movq	-24(%rsp), %r11
	cmpq	%r11, %rbx
	jnb	.L897
	movq	-32(%rsp), %r15
	cmpq	%r15, %rdi
	jb	.L878
.L897:
	movq	-16(%rsp), %r11
	movq	-32(%rsp), %r15
	cmpq	%r11, %rbx
	setb	%r11b
	cmpq	%r15, %rdx
	setb	%r15b
	andb	%r15b, %r11b
	jne	.L878
	testq	%rax, %rax
	jne	.L824
	jmp	.L879
	.p2align 4,,10
	.p2align 3
.L826:
	subq	$1, %rax
	je	.L879
.L824:
	cmpq	$0, -8(%rdi,%rax,8)
	je	.L826
.L825:
	testq	%r8, %r8
	jne	.L827
	jmp	.L828
	.p2align 4,,10
	.p2align 3
.L829:
	subq	$1, %r8
	je	.L828
.L827:
	cmpq	$0, -8(%rdx,%r8,8)
	je	.L829
.L828:
	testl	%r12d, %r12d
	sete	%r15b
	cmpb	%r11b, %r15b
	jne	.L881
	testq	%r8, %r8
	sete	%r15b
	testl	%ebp, %ebp
	sete	%r11b
	cmpb	%r11b, %r15b
	jne	.L881
	cmpq	$1, %r9
	je	.L882
	movq	%r9, %r11
	pxor	%xmm0, %xmm0
	shrq	%r11
	salq	$4, %r11
	leaq	(%rcx,%r11), %r15
	andl	$16, %r11d
	je	.L831
	leaq	16(%rcx), %r10
	movups	%xmm0, (%rcx)
	cmpq	%r10, %r15
	je	.L946
	.p2align 4,,10
	.p2align 3
.L831:
	movups	%xmm0, (%r10)
	addq	$32, %r10
	movups	%xmm0, -16(%r10)
	cmpq	%r10, %r15
	jne	.L831
.L946:
	testb	$1, %r9b
	je	.L832
	andq	$-2, %r9
.L830:
	movq	$0, (%rcx,%r9,8)
.L832:
	movq	%r8, %r15
	orq	%rax, %r15
	je	.L883
	cmpl	%ebp, %r12d
	je	.L954
	xorl	%r13d, %r13d
	cmpq	%rax, %r8
	setb	%r13b
	cmpq	%r8, %rax
	sbbl	$0, %r13d
	testl	%r13d, %r13d
	jne	.L845
	leaq	-1(%rax), %r9
	testq	%rax, %rax
	je	.L883
	.p2align 4,,10
	.p2align 3
.L847:
	movq	(%rdi,%r9,8), %r11
	movq	(%rdx,%r9,8), %r10
	xorl	%r13d, %r13d
	cmpq	%r11, %r10
	setb	%r13b
	cmpq	%r10, %r11
	sbbl	$0, %r13d
	testl	%r13d, %r13d
	sete	%r11b
	testq	%r9, %r9
	setne	%r10b
	subq	$1, %r9
	testb	%r10b, %r11b
	jne	.L847
	cmpl	$-1, %r13d
	je	.L955
.L849:
	testq	%r8, %r8
	jne	.L859
.L888:
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L856:
	movq	(%rdi,%rsi,8), %rdx
	subq	%r8, %rdx
	movq	%rdx, (%rcx,%rsi,8)
	cmpq	%r8, (%rdi,%rsi,8)
	setb	%r8b
	addq	$1, %rsi
	movzbl	%r8b, %r8d
	cmpq	%rax, %rsi
	jb	.L856
.L857:
	testl	%r13d, %r13d
	je	.L883
	cmpl	$1, %r13d
	je	.L833
.L858:
	movl	%ebp, %r12d
	xorl	%r15d, %r15d
	movl	%r12d, (%rbx)
.L808:
	popq	%rbx
	movl	%r15d, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L871:
	movl	$-1, %r15d
	popq	%rbx
	popq	%rbp
	movl	%r15d, %eax
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L883:
	xorl	%r12d, %r12d
.L833:
	xorl	%r15d, %r15d
	movl	%r12d, (%rbx)
	popq	%rbx
	movl	%r15d, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L879:
	movl	$1, %r11d
	jmp	.L825
	.p2align 4,,10
	.p2align 3
.L845:
	cmpl	$-1, %r13d
	je	.L956
	movl	$1, %r13d
	testq	%r8, %r8
	je	.L888
.L859:
	cmpq	%r8, %rax
	movq	%r8, %r9
	cmovbe	%rax, %r9
	xorl	%r8d, %r8d
	.p2align 4,,10
	.p2align 3
.L854:
	movq	(%rdx,%rsi,8), %r10
	movq	(%rdi,%rsi,8), %r11
	xorl	%r15d, %r15d
	leaq	(%r10,%r8), %r14
	subq	%r14, %r11
	movq	%r11, (%rcx,%rsi,8)
	xorl	%r11d, %r11d
	addq	%r8, %r10
	adcq	$0, %r11
	xorl	%r8d, %r8d
	cmpq	%r10, (%rdi,%rsi,8)
	sbbq	%r11, %r15
	setc	%r8b
	addq	$1, %rsi
	cmpq	%r9, %rsi
	jb	.L854
	cmpq	%rax, %rsi
	jb	.L856
	jmp	.L857
.L956:
	movq	%rdi, %r9
	movq	%rdx, %rdi
	movq	%r9, %rdx
	movq	%r8, %r9
	movq	%rax, %r8
	movq	%r9, %rax
	jmp	.L849
.L881:
	movl	$-5, %r15d
	jmp	.L808
	.p2align 4,,10
	.p2align 3
.L954:
	testq	%r13, %r13
	je	.L884
	testq	%rax, %rax
	je	.L885
	cmpq	%rax, %r13
	cmovbe	%r13, %rax
	xorl	%esi, %esi
	movq	%rax, %r9
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L840:
	movq	(%rdi,%rsi,8), %rbp
	xorl	%r11d, %r11d
	movq	%rbp, %r10
	cmpq	%r8, %rsi
	jnb	.L837
	addq	(%rdx,%rsi,8), %r10
	adcq	$0, %r11
	addq	%rax, %r10
	adcq	$0, %r11
	movq	%r10, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%r11, %rax
	cmpq	%r9, %rsi
	jb	.L840
.L839:
	movq	%rdx, %r10
	cmpq	%r13, %rsi
	jnb	.L835
	.p2align 4,,10
	.p2align 3
.L844:
	cmpq	%r8, %rsi
	jnb	.L841
	movq	(%r10,%rsi,8), %rdi
	xorl	%edx, %edx
	leaq	(%rdi,%rax), %r9
	addq	%rdi, %rax
	adcq	$0, %rdx
	movq	%r9, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	cmpq	%r13, %rsi
	jb	.L844
.L835:
	movq	%rax, -8(%rcx,%r14,8)
	jmp	.L833
	.p2align 4,,10
	.p2align 3
.L837:
	addq	%rax, %rbp
	addq	%rax, %r10
	adcq	$0, %r11
	movq	%rbp, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%r11, %rax
	cmpq	%r9, %rsi
	jnb	.L839
	jmp	.L840
	.p2align 4,,10
	.p2align 3
.L841:
	movq	%rax, (%rcx,%rsi,8)
	addq	$1, %rsi
	xorl	%eax, %eax
	cmpq	%r13, %rsi
	jb	.L844
	jmp	.L835
	.p2align 4,,10
	.p2align 3
.L882:
	xorl	%r9d, %r9d
	jmp	.L830
.L955:
	testq	%r8, %r8
	je	.L858
	movq	%rdi, %r9
	movq	%rdx, %rdi
	movq	%r9, %rdx
	movq	%r8, %r9
	movq	%rax, %r8
	movq	%r9, %rax
	jmp	.L859
.L885:
	xorl	%esi, %esi
	movq	%rdx, %r10
	jmp	.L844
.L878:
	movl	$-2, %r15d
	jmp	.L808
.L884:
	xorl	%eax, %eax
	jmp	.L835
.L864:
	movl	$-4, %r15d
	jmp	.L808
	.size	kru_big53_add, .-kru_big53_add
	.p2align 4
	.globl	kru_big53_mul
	.type	kru_big53_mul, @function
kru_big53_mul:
	endbr64
	pushq	%r15
	movq	%r8, %rax
	pushq	%r14
	pushq	%r13
	movl	%r9d, %r13d
	pushq	%r12
	movl	%edx, %r12d
	pushq	%rbp
	pushq	%rbx
	subq	$40, %rsp
	movq	112(%rsp), %rbp
	movq	96(%rsp), %r14
	movq	104(%rsp), %rdx
	movq	120(%rsp), %r8
	movq	128(%rsp), %r9
	testq	%rbp, %rbp
	je	.L1007
	movq	%rsi, %r10
	movq	%rcx, %rsi
	leal	1(%r12), %ecx
	cmpl	$1, %ecx
	jbe	.L1013
	cmpl	$1, %r12d
	jne	.L1007
.L1013:
	leal	1(%r13), %ecx
	cmpl	$1, %ecx
	jbe	.L1014
	cmpl	$1, %r13d
	jne	.L1007
.L1014:
	cmpq	%rax, %r10
	jne	.L989
	testq	%r10, %r10
	js	.L989
	leaq	(%r10,%r10), %rbx
	cmpq	%rbx, %rdx
	jb	.L990
	movq	%rdx, %r15
	movl	$-1, %ecx
	shrq	$61, %r15
	jne	.L957
	testq	%r14, %r14
	jne	.L1015
	testq	%rdx, %rdx
	jne	.L957
.L1015:
	salq	$3, %rdx
	movl	$-1, %ecx
	addq	%r14, %rdx
	movq	%rdx, (%rsp)
	jc	.L957
	movq	%r10, %rdx
	shrq	$61, %rdx
	jne	.L957
	testq	%r10, %r10
	je	.L1016
	testq	%rdi, %rdi
	je	.L957
.L1016:
	leaq	0(,%r10,8), %rdx
	addq	%rdi, %rdx
	movq	%rdx, 8(%rsp)
	jc	.L989
	testq	%rax, %rax
	je	.L1017
	movl	$-1, %ecx
	testq	%rsi, %rsi
	je	.L957
.L1017:
	leaq	0(,%rax,8), %rdx
	movl	$-1, %ecx
	addq	%rsi, %rdx
	movq	%rdx, 16(%rsp)
	jc	.L957
	movq	%r9, %rdx
	shrq	$61, %rdx
	jne	.L957
	testq	%r9, %r9
	setne	%dl
	testq	%r8, %r8
	sete	%r11b
	andb	%r11b, %dl
	jne	.L957
	leaq	0(,%r9,8), %r11
	addq	%r8, %r11
	movq	%r11, 24(%rsp)
	jc	.L957
	cmpq	$-5, %rbp
	ja	.L957
	leaq	4(%rbp), %rcx
	movq	%r10, %r11
	testq	%r10, %r10
	jne	.L972
	jmp	.L1004
	.p2align 4,,10
	.p2align 3
.L974:
	subq	$1, %r11
	je	.L1004
.L972:
	cmpq	$0, -8(%rdi,%r11,8)
	je	.L974
	xorl	%r15d, %r15d
.L973:
	testl	%r12d, %r12d
	sete	%r11b
	cmpb	%r15b, %r11b
	jne	.L1007
	testq	%rax, %rax
	jne	.L975
	jmp	.L1006
	.p2align 4,,10
	.p2align 3
.L977:
	subq	$1, %rax
	je	.L1006
.L975:
	cmpq	$0, -8(%rsi,%rax,8)
	je	.L977
.L976:
	testl	%r13d, %r13d
	sete	%al
	cmpb	%dl, %al
	jne	.L1007
	movq	(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L1018
	cmpq	%rcx, %r14
	jb	.L1011
.L1018:
	movq	8(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L1019
	cmpq	%rcx, %rdi
	jb	.L1011
.L1019:
	movq	16(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L1020
	cmpq	%rcx, %rsi
	jb	.L1011
.L1020:
	movq	24(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L1021
	cmpq	%rcx, %r8
	jb	.L1011
.L1021:
	movq	%r10, %rcx
	movq	%r14, %rdx
	call	kru_mp52_mul@PLT
	movl	%eax, %ecx
	testl	%eax, %eax
	jne	.L957
	testq	%rbx, %rbx
	jne	.L982
	jmp	.L1012
	.p2align 4,,10
	.p2align 3
.L984:
	subq	$1, %rbx
	je	.L1012
.L982:
	cmpq	$0, -8(%r14,%rbx,8)
	je	.L984
	imull	%r13d, %r12d
.L983:
	movl	%r12d, 0(%rbp)
.L957:
	addq	$40, %rsp
	movl	%ecx, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1004:
	movl	$1, %r15d
	jmp	.L973
	.p2align 4,,10
	.p2align 3
.L1006:
	movl	$1, %edx
	jmp	.L976
	.p2align 4,,10
	.p2align 3
.L1012:
	xorl	%r12d, %r12d
	jmp	.L983
.L1007:
	movl	$-5, %ecx
	jmp	.L957
.L1011:
	movl	$-2, %ecx
	jmp	.L957
.L990:
	movl	$-4, %ecx
	jmp	.L957
.L989:
	movl	$-1, %ecx
	jmp	.L957
	.size	kru_big53_mul, .-kru_big53_mul
	.p2align 4
	.globl	kru_big53_parse
	.type	kru_big53_parse, @function
kru_big53_parse:
	endbr64
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movq	%rsi, %rbx
	movq	56(%rsp), %rsi
	testq	%rbx, %rbx
	je	.L1144
	testq	%r8, %r8
	je	.L1144
	movq	%rdi, %r11
	testq	%rdi, %rdi
	je	.L1129
	movq	%rdi, %r10
	addq	%rbx, %r10
	jc	.L1129
	movq	%rcx, %rax
	movq	%rcx, %r13
	shrq	$61, %rax
	jne	.L1129
	movq	%rdx, %rbp
	testq	%rcx, %rcx
	je	.L1149
	movl	$-1, %eax
	testq	%rdx, %rdx
	je	.L1060
.L1149:
	leaq	0(,%r13,8), %rdx
	addq	%rbp, %rdx
	jc	.L1129
	movq	%rsi, %rax
	shrq	$61, %rax
	jne	.L1129
	testq	%rsi, %rsi
	je	.L1150
	movl	$-1, %eax
	testq	%r9, %r9
	je	.L1060
.L1150:
	leaq	0(,%rsi,8), %rax
	xorl	%edi, %edi
	addq	%r9, %rax
	setc	%dil
	testq	%rdi, %rdi
	jne	.L1129
	cmpq	$-5, %r8
	ja	.L1129
	leaq	4(%r8), %rcx
	cmpq	%r13, %rsi
	jb	.L1070
	cmpq	%rdx, %r11
	jnb	.L1151
	cmpq	%r10, %rbp
	jb	.L1135
.L1151:
	cmpq	%rax, %r11
	jnb	.L1152
	cmpq	%r10, %r9
	jb	.L1135
.L1152:
	cmpq	%rax, %rbp
	jnb	.L1153
	cmpq	%rdx, %r9
	jb	.L1135
.L1153:
	cmpq	%rdx, %r8
	jnb	.L1154
	cmpq	%rcx, %rbp
	jb	.L1135
.L1154:
	cmpq	%rax, %r8
	jnb	.L1155
	cmpq	%rcx, %r9
	jb	.L1135
.L1155:
	cmpq	%r10, %r8
	jnb	.L1156
	cmpq	%rcx, %r11
	jb	.L1135
.L1156:
	movzbl	(%r11), %eax
	leal	-43(%rax), %edx
	andl	$253, %edx
	jne	.L1136
	xorl	%r14d, %r14d
	cmpb	$45, %al
	setne	%r14b
	leal	-1(%r14,%r14), %r14d
	cmpq	$1, %rbx
	je	.L1144
	movl	$1, %r12d
.L1077:
	leaq	1(%r12), %rax
	xorl	%r10d, %r10d
	xorl	%esi, %esi
	jmp	.L1080
	.p2align 4,,10
	.p2align 3
.L1242:
	cmpb	$95, %dl
	jne	.L1144
	testl	%r10d, %r10d
	je	.L1144
	cmpq	%rbx, %rax
	jnb	.L1144
	movzbl	(%r11,%rax), %ecx
	leal	-48(%rcx), %edx
	cmpb	$9, %dl
	ja	.L1144
	xorl	%r10d, %r10d
	leaq	1(%rax), %rdx
	cmpq	%rax, %rbx
	je	.L1241
.L1143:
	movq	%rdx, %rax
.L1080:
	movzbl	-1(%r11,%rax), %edx
	leal	-48(%rdx), %ecx
	cmpb	$9, %cl
	ja	.L1242
	movl	$1, %r10d
	movl	$1, %esi
	leaq	1(%rax), %rdx
	cmpq	%rax, %rbx
	jne	.L1143
.L1241:
	testl	%esi, %esi
	je	.L1144
	testq	%r13, %r13
	je	.L1086
	cmpq	$1, %r13
	je	.L1145
	movq	%r13, %rdx
	movq	%r9, %rax
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%r9,%rdx), %rcx
	andl	$16, %edx
	je	.L1084
	leaq	16(%r9), %rax
	movups	%xmm0, (%r9)
	cmpq	%rcx, %rax
	je	.L1231
	.p2align 4,,10
	.p2align 3
.L1084:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rcx, %rax
	jne	.L1084
.L1231:
	testb	$1, %r13b
	je	.L1086
	movq	%r13, %rax
	andq	$-2, %rax
.L1083:
	movq	$0, (%r9,%rax,8)
.L1086:
	movl	%r14d, -20(%rsp)
	xorl	%esi, %esi
	movq	%rbp, %r15
	movq	%r8, %r14
	movq	%rdi, -16(%rsp)
	cmpq	%rbx, %r12
	jnb	.L1243
	.p2align 4,,10
	.p2align 3
.L1148:
	xorl	%r8d, %r8d
	movq	%r12, %r10
	xorl	%edx, %edx
	movl	$1, %ecx
	.p2align 4,,10
	.p2align 3
.L1089:
	addq	$1, %r10
	movzbl	-1(%r11,%r10), %eax
	cmpb	$95, %al
	je	.L1088
	subl	$48, %eax
	leaq	(%r8,%r8,4), %rdi
	leaq	(%rcx,%rcx,4), %rcx
	addl	$1, %edx
	cltq
	addq	%rcx, %rcx
	leaq	(%rax,%rdi,2), %r8
.L1088:
	cmpq	%rbx, %r10
	jnb	.L1091
	cmpl	$18, %edx
	jbe	.L1089
.L1091:
	testq	%rsi, %rsi
	je	.L1244
.L1092:
	leaq	(%r9,%rsi,8), %rbp
	movq	%r9, %rdi
	.p2align 4,,10
	.p2align 3
.L1095:
	movq	%rcx, %rax
	mulq	(%rdi)
	addq	%r8, %rax
	adcq	$0, %rdx
	movq	%rax, (%rdi)
	addq	$8, %rdi
	movq	%rdx, %r8
	cmpq	%rdi, %rbp
	jne	.L1095
	testq	%rdx, %rdx
	je	.L1101
.L1097:
	cmpq	%r13, %rsi
	jnb	.L1070
	movq	%r8, (%r9,%rsi,8)
	addq	$1, %rsi
	jmp	.L1101
	.p2align 4,,10
	.p2align 3
.L1103:
	subq	$1, %rsi
	je	.L1102
.L1101:
	cmpq	$0, -8(%r9,%rsi,8)
	je	.L1103
	cmpq	%rbx, %r10
	jnb	.L1104
.L1247:
	cmpq	%rbx, %r12
	jnb	.L1245
	movq	%r10, %r12
	cmpq	%rbx, %r12
	jb	.L1148
.L1243:
	testq	%rsi, %rsi
	je	.L1246
	movq	%r12, %r10
	xorl	%r8d, %r8d
	movl	$1, %ecx
	jmp	.L1092
	.p2align 4,,10
	.p2align 3
.L1129:
	movl	$-1, %eax
.L1060:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1144:
	popq	%rbx
	movl	$-5, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1136:
	xorl	%r12d, %r12d
	movl	$1, %r14d
	jmp	.L1077
.L1244:
	testq	%r8, %r8
	jne	.L1097
	.p2align 4,,10
	.p2align 3
.L1102:
	xorl	%esi, %esi
	cmpq	%rbx, %r10
	jb	.L1247
.L1104:
	movq	%r14, %r8
	movq	-16(%rsp), %rdi
	movl	-20(%rsp), %r14d
	movq	%r15, %rbp
	testq	%r13, %r13
	je	.L1115
.L1110:
	leaq	-1(%r13), %rax
	cmpq	$2, %rax
	jbe	.L1117
	leaq	8(%r9), %rax
	cmpq	%rax, %rbp
	jne	.L1248
	.p2align 4,,10
	.p2align 3
.L1117:
	movq	(%r9,%rdi,8), %rax
	movq	%rax, 0(%rbp,%rdi,8)
	addq	$1, %rdi
	cmpq	%rdi, %r13
	jne	.L1117
	.p2align 4,,10
	.p2align 3
.L1115:
	testq	%rsi, %rsi
	jne	.L1111
.L1119:
	xorl	%r14d, %r14d
.L1111:
	movl	%r14d, (%r8)
	xorl	%eax, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1070:
	movl	$-4, %eax
	jmp	.L1060
.L1248:
	movq	%r13, %rax
	shrq	%rax
	salq	$4, %rax
	.p2align 4,,10
	.p2align 3
.L1113:
	movdqu	(%r9,%rdi), %xmm1
	movups	%xmm1, 0(%rbp,%rdi)
	addq	$16, %rdi
	cmpq	%rdi, %rax
	jne	.L1113
	movq	%r13, %rax
	andq	$-2, %rax
	andl	$1, %r13d
	je	.L1115
	movq	(%r9,%rax,8), %rdx
	movq	%rdx, 0(%rbp,%rax,8)
	jmp	.L1115
.L1135:
	movl	$-2, %eax
	jmp	.L1060
.L1246:
	movq	%r14, %r8
	movq	-16(%rsp), %rdi
	movl	-20(%rsp), %r14d
	movq	%r15, %rbp
	testq	%r13, %r13
	jne	.L1110
	jmp	.L1119
.L1145:
	xorl	%eax, %eax
	jmp	.L1083
.L1245:
	testq	%rsi, %rsi
	je	.L1105
.L1108:
	leaq	(%r9,%rsi,8), %rdx
	movq	%r9, %rax
	testb	$1, %sil
	je	.L1106
	leaq	8(%r9), %rax
	cmpq	%rax, %rdx
	je	.L1107
	.p2align 4,,10
	.p2align 3
.L1106:
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L1106
	.p2align 4,,10
	.p2align 3
.L1107:
	cmpq	$0, -8(%r9,%rsi,8)
	jne	.L1108
	subq	$1, %rsi
	jne	.L1107
.L1105:
.L1229:
	jmp	.L1229
	.size	kru_big53_parse, .-kru_big53_parse
	.p2align 4
	.globl	kru_big53_format
	.type	kru_big53_format, @function
kru_big53_format:
	endbr64
	pushq	%r15
	movq	%rdi, %r11
	movl	%edx, %r15d
	movq	%rsi, %rdi
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movq	56(%rsp), %rsi
	movl	%edx, -28(%rsp)
	movq	64(%rsp), %rdx
	testq	%r9, %r9
	je	.L1335
	movq	%rcx, %rbx
	leal	1(%r15), %ecx
	movq	%r8, %rax
	cmpl	$1, %ecx
	jbe	.L1336
	cmpl	$1, %r15d
	jne	.L1335
.L1336:
	cmpq	%rdi, %rdx
	jb	.L1252
	movq	%rdi, %rcx
	shrq	$61, %rcx
	jne	.L1254
	testq	%rdi, %rdi
	je	.L1337
	testq	%r11, %r11
	je	.L1254
.L1337:
	leaq	0(,%rdi,8), %rcx
	addq	%r11, %rcx
	jc	.L1254
	testq	%rax, %rax
	je	.L1338
	testq	%rbx, %rbx
	je	.L1254
.L1338:
	movq	%rbx, %r8
	addq	%rax, %r8
	jc	.L1254
	movq	%rdx, %r15
	shrq	$61, %r15
	jne	.L1254
	testq	%rdx, %rdx
	je	.L1339
	testq	%rsi, %rsi
	je	.L1254
.L1339:
	salq	$3, %rdx
	addq	%rsi, %rdx
	jc	.L1254
	cmpq	$-9, %r9
	ja	.L1254
	leaq	8(%r9), %r10
	cmpq	%r8, %r11
	jnb	.L1340
	cmpq	%rcx, %rbx
	jb	.L1322
.L1340:
	cmpq	%rdx, %r11
	jnb	.L1341
	cmpq	%rcx, %rsi
	jb	.L1322
.L1341:
	cmpq	%rdx, %rbx
	jnb	.L1342
	cmpq	%r8, %rsi
	jb	.L1322
.L1342:
	cmpq	%r8, %r9
	jnb	.L1343
	cmpq	%r10, %rbx
	jb	.L1322
.L1343:
	cmpq	%rdx, %r9
	jnb	.L1344
	cmpq	%r10, %rsi
	jb	.L1322
.L1344:
	cmpq	%rcx, %r9
	jnb	.L1345
	cmpq	%r10, %r11
	jb	.L1322
.L1345:
	testq	%rdi, %rdi
	jne	.L1270
	jmp	.L1272
	.p2align 4,,10
	.p2align 3
.L1273:
	subq	$1, %rdi
	je	.L1272
.L1270:
	cmpq	$0, -8(%r11,%rdi,8)
	je	.L1273
	movl	-28(%rsp), %ecx
	testl	%ecx, %ecx
	je	.L1335
	leaq	-1(%rdi), %rcx
	cmpq	$2, %rcx
	jbe	.L1325
	leaq	8(%r11), %r8
	xorl	%edx, %edx
	cmpq	%r8, %rsi
	jne	.L1411
	.p2align 4,,10
	.p2align 3
.L1280:
	movq	(%r11,%rdx,8), %r8
	movq	%r8, (%rsi,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, %rdi
	jne	.L1280
	.p2align 4,,10
	.p2align 3
.L1281:
	xorl	%ebp, %ebp
	movq	%rdi, %r13
	leaq	-1(%rdi), %r10
	movq	%rax, %r15
	movabsq	$-8446744073709551616, %r14
	.p2align 4,,10
	.p2align 3
.L1282:
	movq	%r10, %r8
	xorl	%r12d, %r12d
	.p2align 4,,10
	.p2align 3
.L1283:
	movq	(%rsi,%r8,8), %rax
	movq	%r12, %rdx
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R140/runtime/bigint53/kru_bigint53.c" 1
	divq %r14
# 0 "" 2
#NO_APP
	movq	%rax, (%rsi,%r8,8)
	movq	%rdx, %r12
	subq	$1, %r8
	jnb	.L1283
	leaq	1(%rbp), %r8
	jmp	.L1284
	.p2align 4,,10
	.p2align 3
.L1286:
	movq	%r10, %r13
	testq	%r10, %r10
	je	.L1285
	subq	$1, %r10
.L1284:
	cmpq	$0, -8(%rsi,%r13,8)
	je	.L1286
	movq	%r8, %rbp
	jmp	.L1282
	.p2align 4,,10
	.p2align 3
.L1254:
	movl	$-1, %eax
.L1249:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1285:
	movabsq	$970881267037344820, %r10
	movq	%r15, %rax
	cmpq	%r8, %r10
	jb	.L1254
	leaq	(%r8,%r8,8), %r10
	leaq	(%r8,%r10,2), %r14
	cmpq	$9, %rdx
	jbe	.L1327
	movq	%r12, %rdx
	movl	$1, %r13d
	movq	%rax, %r12
	movabsq	$-3689348814741910323, %r15
	.p2align 4,,10
	.p2align 3
.L1288:
	movq	%rdx, %rax
	movq	%rdx, %r10
	addl	$1, %r13d
	mulq	%r15
	shrq	$3, %rdx
	cmpq	$99, %r10
	ja	.L1288
	movq	%r12, %rax
.L1287:
	addq	%r13, %r14
	xorl	%r12d, %r12d
	cmpl	$-1, -28(%rsp)
	sete	%r12b
	leaq	-19(%r14,%r12), %r12
	cmpq	%r12, %rax
	jb	.L1252
	cmpq	$2, %rcx
	jbe	.L1328
	leaq	8(%r11), %r10
	xorl	%edx, %edx
	cmpq	%r10, %rsi
	jne	.L1412
	.p2align 4,,10
	.p2align 3
.L1295:
	movq	(%r11,%rdx,8), %r10
	movq	%r10, (%rsi,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, %rdi
	jne	.L1295
	.p2align 4,,10
	.p2align 3
.L1296:
	movabsq	$-8446744073709551616, %r11
	xorl	%r10d, %r10d
	movq	%r12, %r14
	movabsq	$-3689348814741910323, %r13
	testq	%r8, %r8
	je	.L1298
	xorl	%r8d, %r8d
	movq	%r12, -24(%rsp)
	movq	%rax, -16(%rsp)
	movq	%r8, %rdx
	testq	%rdi, %rdi
	je	.L1308
	.p2align 4,,10
	.p2align 3
.L1299:
	movq	(%rsi,%rcx,8), %rax
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R140/runtime/bigint53/kru_bigint53.c" 1
	divq %r11
# 0 "" 2
#NO_APP
	movq	%rax, (%rsi,%rcx,8)
	subq	$1, %rcx
	jnb	.L1299
	movq	%rdx, %r8
	cmpq	%rbp, %r10
	je	.L1413
.L1302:
	movq	%r10, %r15
	movl	$19, %r12d
.L1305:
	subq	$1, %r14
	xorl	%ecx, %ecx
	leaq	(%rbx,%r14), %r10
	.p2align 4,,10
	.p2align 3
.L1307:
	movq	%r8, %rax
	addl	$1, %ecx
	subq	$1, %r10
	mulq	%r13
	shrq	$3, %rdx
	leaq	(%rdx,%rdx,4), %rax
	addq	%rax, %rax
	subq	%rax, %r8
	addl	$48, %r8d
	movb	%r8b, 1(%r10)
	movq	%rdx, %r8
	cmpl	%r12d, %ecx
	jb	.L1307
	leal	-1(%r12), %eax
	subq	%rax, %r14
	testq	%rdi, %rdi
	jne	.L1309
	jmp	.L1414
	.p2align 4,,10
	.p2align 3
.L1311:
	subq	$1, %rdi
	je	.L1310
.L1309:
	cmpq	$0, -8(%rsi,%rdi,8)
	je	.L1311
.L1310:
	leaq	1(%r15), %r10
	cmpq	%rbp, %r15
	je	.L1406
	xorl	%r8d, %r8d
	leaq	-1(%rdi), %rcx
	movq	%r8, %rdx
	testq	%rdi, %rdi
	jne	.L1299
.L1308:
	cmpq	%r10, %rbp
	je	.L1331
	xorl	%edi, %edi
	xorl	%r8d, %r8d
	jmp	.L1302
	.p2align 4,,10
	.p2align 3
.L1413:
	cmpq	$9, %rdx
	jbe	.L1332
	movl	$1, %r12d
	.p2align 4,,10
	.p2align 3
.L1303:
	movq	%rdx, %rax
	movq	%rdx, %rcx
	addl	$1, %r12d
	mulq	%r13
	shrq	$3, %rdx
	cmpq	$99, %rcx
	ja	.L1303
	movq	%r10, %r15
	testl	%r12d, %r12d
	jne	.L1305
	jmp	.L1309
	.p2align 4,,10
	.p2align 3
.L1272:
	movl	-28(%rsp), %edx
	testl	%edx, %edx
	jne	.L1335
	testq	%rax, %rax
	je	.L1252
	movb	$48, (%rbx)
	cmpq	$1, %rax
	je	.L1276
	movb	$0, 1(%rbx)
.L1276:
	movl	$1, %r12d
.L1314:
	popq	%rbx
	xorl	%eax, %eax
	popq	%rbp
	movq	%r12, (%r9)
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1414:
	leaq	1(%r15), %r10
	cmpq	%r15, %rbp
	jne	.L1308
	.p2align 4,,10
	.p2align 3
.L1406:
	movq	-24(%rsp), %r12
	movq	-16(%rsp), %rax
.L1298:
	cmpl	$-1, -28(%rsp)
	jne	.L1312
	movb	$45, -1(%rbx,%r14)
.L1312:
	cmpq	%rax, %r12
	jnb	.L1314
	movb	$0, (%rbx,%r12)
	jmp	.L1314
.L1411:
	movq	%rdi, %r8
	shrq	%r8
	salq	$4, %r8
	.p2align 4,,10
	.p2align 3
.L1278:
	movdqu	(%r11,%rdx), %xmm0
	movups	%xmm0, (%rsi,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %r8
	jne	.L1278
	movq	%rdi, %rdx
	andq	$-2, %rdx
	testb	$1, %dil
	je	.L1281
	movq	(%r11,%rdx,8), %r8
	movq	%r8, (%rsi,%rdx,8)
	jmp	.L1281
.L1412:
	movq	%rdi, %r10
	shrq	%r10
	salq	$4, %r10
	.p2align 4,,10
	.p2align 3
.L1293:
	movdqu	(%r11,%rdx), %xmm1
	movups	%xmm1, (%rsi,%rdx)
	addq	$16, %rdx
	cmpq	%r10, %rdx
	jne	.L1293
	movq	%rdi, %rdx
	andq	$-2, %rdx
	testb	$1, %dil
	je	.L1296
	movq	(%r11,%rdx,8), %r10
	movq	%r10, (%rsi,%rdx,8)
	jmp	.L1296
.L1325:
	xorl	%edx, %edx
	jmp	.L1280
.L1328:
	xorl	%edx, %edx
	jmp	.L1295
.L1331:
	movq	%rbp, %r15
	xorl	%edi, %edi
	xorl	%r8d, %r8d
.L1301:
	movl	$1, %r12d
	jmp	.L1305
.L1322:
	movl	$-2, %eax
	jmp	.L1249
.L1335:
	movl	$-5, %eax
	jmp	.L1249
.L1252:
	movl	$-4, %eax
	jmp	.L1249
.L1332:
	movq	%rbp, %r15
	jmp	.L1301
.L1327:
	movl	$1, %r13d
	jmp	.L1287
	.size	kru_big53_format, .-kru_big53_format
	.p2align 4
	.globl	kru_big53_fast_div_scratch_limbs
	.type	kru_big53_fast_div_scratch_limbs, @function
kru_big53_fast_div_scratch_limbs:
	endbr64
	cmpq	$127, %rsi
	jbe	.L1432
	pushq	%r15
	movl	$1, %ecx
	pushq	%r14
	pushq	%r13
	pushq	%r12
	movq	%rdi, %r12
	pushq	%rbp
	xorl	%ebp, %ebp
	pushq	%rbx
	movq	%rsi, %rbx
	subq	$24, %rsp
	cmpq	%rsi, %rdi
	jnb	.L1416
.L1423:
	addq	$24, %rsp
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
.L1435:
	testq	%rcx, %rcx
	js	.L1422
	addq	%rcx, %rcx
.L1416:
	xorl	%edx, %edx
	movq	%rbx, %rax
	leaq	-1(%rbp), %rsi
	divq	%rcx
	cmpq	$1, %rdx
	sbbq	$-1, %rax
	cmpq	$32, %rax
	ja	.L1419
	mulq	%rcx
	jo	.L1422
	cmpq	%rax, %rsi
	jb	.L1419
	leaq	-1(%rax), %rsi
	movq	%rax, %rbp
.L1419:
	cmpq	%rbx, %rcx
	jb	.L1435
.L1422:
	movabsq	$576460752303423486, %rax
	cmpq	%rsi, %rax
	jb	.L1423
	leaq	0(%rbp,%rbp,4), %r13
	cmpq	$32, %rbp
	ja	.L1424
	addq	$1, %r13
	movq	%r13, %rax
.L1425:
	addq	%rax, %r13
	leaq	-1(%rbx), %rax
	subq	%rbp, %rax
	subq	%r13, %rax
	cmpq	%r12, %rax
	jb	.L1423
	movq	%r12, %rax
	addq	$24, %rsp
	subq	%rbx, %rax
	popq	%rbx
	addq	%rbp, %rax
	popq	%rbp
	popq	%r12
	addq	%r13, %rax
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1432:
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L1424:
	movq	%rbp, %r14
	shrq	%r14
	cmpq	$65, %rbp
	ja	.L1426
	leaq	1(%r14,%r14,4), %r15
.L1427:
	movq	%r14, %rdi
	call	kru_mp52_scratch_limbs@PLT
	movq	%rax, %rdx
	leaq	2(%r14,%rbp,8), %rax
	cmpq	%r15, %rdx
	cmovb	%r15, %rdx
	addq	%rdx, %rax
	movq	$-2, %rdx
	subq	%r13, %rdx
	cmpq	%rax, %rdx
	jb	.L1423
	addq	$1, %r13
	jmp	.L1425
.L1426:
	movq	%rbp, %r15
	shrq	$2, %r15
	movq	%r15, %rdi
	call	bz_workspace_2n
	movq	%r15, %rdi
	leaq	2(%r15,%r14,8), %r15
	movq	%rax, 8(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	movq	8(%rsp), %rdx
	cmpq	%rax, %rdx
	cmovb	%rax, %rdx
	addq	%rdx, %r15
	jmp	.L1427
	.size	kru_big53_fast_div_scratch_limbs, .-kru_big53_fast_div_scratch_limbs
	.p2align 4
	.type	kru_big53_udivrem_impl, @function
kru_big53_udivrem_impl:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$424, %rsp
	movq	%r8, 104(%rsp)
	movq	480(%rsp), %rbx
	movq	488(%rsp), %r15
	cmpq	$-1, %rsi
	je	.L1545
	movq	$-2, %rax
	movq	%rdi, %r13
	movq	%rsi, %rdi
	subq	%rsi, %rax
	cmpq	%rcx, %rax
	jb	.L1545
	movl	512(%rsp), %eax
	movq	%rdx, %rbp
	leaq	1(%rsi,%rcx), %rdx
	xorl	$1, %eax
	andl	$1, %eax
	movb	%al, 56(%rsp)
	cmpq	%rsi, %r9
	jnb	.L1440
	testb	%al, %al
	jne	.L1473
.L1440:
	testq	%r9, %r9
	sete	%al
	testb	%al, 512(%rsp)
	jne	.L1473
	cmpq	%rcx, %r15
	jb	.L1473
	movq	104(%rsp), %r10
	testq	%r9, %r9
	movq	%r9, (%rsp)
	pxor	%xmm0, %xmm0
	setne	%al
	testq	%r10, %r10
	movq	%r10, 176(%rsp)
	sete	%sil
	andl	%eax, %esi
	cmpq	$0, 504(%rsp)
	setne	%r8b
	movb	%sil, 112(%rsp)
	cmpq	$0, 496(%rsp)
	leaq	0(,%r9,8), %rsi
	leaq	(%r10,%rsi), %r11
	movq	%rsi, 120(%rsp)
	sete	%sil
	andl	%esi, %r8d
	movq	496(%rsp), %rsi
	movq	%r11, 24(%rsp)
	movb	%r8b, 96(%rsp)
	movq	%rsi, 160(%rsp)
	movq	504(%rsp), %rsi
	salq	$3, %rsi
	movq	%rsi, 128(%rsp)
	addq	496(%rsp), %rsi
	cmpq	%rsi, %r10
	movq	%rsi, 16(%rsp)
	setb	%r8b
	cmpq	%r11, 496(%rsp)
	setb	%sil
	andl	%esi, %r8d
	testb	%al, %al
	movl	$1, %eax
	cmovne	%r9, %rax
	movb	%r8b, 80(%rsp)
	movq	%r10, %r9
	movq	%rax, %r8
	shrq	%rax
	salq	$4, %rax
	movq	%r8, 144(%rsp)
	addq	%r10, %rax
	movq	%rax, 32(%rsp)
	movq	%r8, %rax
	andq	$-2, %rax
	movq	%rax, 88(%rsp)
	movq	%r8, %rax
	andl	$1, %eax
	movq	%rax, 72(%rsp)
.L1442:
	cmpq	%rdx, 504(%rsp)
	jnb	.L1726
	cmpb	$0, 56(%rsp)
	jne	.L1473
.L1726:
	movabsq	$2305843009213693951, %rax
	cmpq	%rdi, %rax
	jb	.L1545
	testq	%rdi, %rdi
	je	.L1727
	testq	%r13, %r13
	je	.L1545
.L1727:
	leaq	0(,%rdi,8), %rsi
	addq	%r13, %rsi
	jc	.L1545
	movabsq	$2305843009213693951, %rax
	cmpq	%rcx, %rax
	jb	.L1545
	testq	%rcx, %rcx
	je	.L1728
	testq	%rbp, %rbp
	je	.L1545
.L1728:
	leaq	0(,%rcx,8), %rax
	movq	%rax, %r8
	movq	%rax, 48(%rsp)
	addq	%rbp, %r8
	jc	.L1545
	cmpb	$0, 112(%rsp)
	jne	.L1545
	movq	120(%rsp), %rax
	addq	%r9, %rax
	jc	.L1545
	movabsq	$2305843009213693951, %r11
	movq	(%rsp), %rax
	orq	%r15, %rax
	cmpq	%rax, %r11
	jb	.L1545
	testq	%r15, %r15
	je	.L1729
	testq	%rbx, %rbx
	je	.L1545
.L1729:
	leaq	0(,%r15,8), %rax
	movq	%rbx, 152(%rsp)
	addq	%rbx, %rax
	jc	.L1545
	movabsq	$2305843009213693951, %r11
	cmpq	504(%rsp), %r11
	jb	.L1545
	cmpb	$0, 96(%rsp)
	jne	.L1545
	xorl	%r10d, %r10d
	movq	128(%rsp), %r11
	addq	496(%rsp), %r11
	setc	%r10b
	movq	%r10, %r11
	movq	%r11, 136(%rsp)
	testq	%r11, %r11
	jne	.L1545
	movq	24(%rsp), %r11
	cmpq	%r11, %r13
	jnb	.L1730
	cmpq	%rsi, %r9
	jb	.L1695
.L1730:
	movq	24(%rsp), %r11
	cmpq	%r11, %rbp
	jnb	.L1731
	cmpq	%r8, %r9
	jb	.L1695
.L1731:
	cmpq	%rax, %r13
	jnb	.L1732
	cmpq	%rsi, %rbx
	jb	.L1695
.L1732:
	cmpq	%rax, %rbp
	jnb	.L1733
	cmpq	%r8, %rbx
	jb	.L1695
.L1733:
	movq	16(%rsp), %r11
	cmpq	%r11, %r13
	jnb	.L1734
	cmpq	%rsi, 496(%rsp)
	jb	.L1695
.L1734:
	movq	16(%rsp), %rsi
	cmpq	%rsi, %rbp
	jnb	.L1735
	cmpq	%r8, 496(%rsp)
	jb	.L1695
.L1735:
	cmpq	%rax, %r9
	jnb	.L1736
	movq	24(%rsp), %rsi
	cmpq	%rsi, %rbx
	jb	.L1695
.L1736:
	cmpb	$0, 80(%rsp)
	jne	.L1695
	movq	16(%rsp), %rsi
	cmpq	%rsi, %rbx
	jnb	.L1737
	cmpq	%rax, 496(%rsp)
	jb	.L1695
.L1737:
	movq	%rdi, %r12
	testq	%rdi, %rdi
	jne	.L1466
	jmp	.L1467
	.p2align 4,,10
	.p2align 3
.L1468:
	subq	$1, %r12
	je	.L1467
.L1466:
	cmpq	$0, -8(%r13,%r12,8)
	je	.L1468
.L1467:
	testq	%rcx, %rcx
	je	.L1698
	movq	48(%rsp), %rax
	movq	%rcx, %r8
	leaq	-8(%rax), %r14
	jmp	.L1469
	.p2align 4,,10
	.p2align 3
.L1470:
	subq	$8, %r14
	subq	$1, %r8
	je	.L1698
.L1469:
	movq	0(%rbp,%r14), %rax
	testq	%rax, %rax
	je	.L1470
	leaq	0(,%r8,8), %rsi
	movq	%rsi, 64(%rsp)
	movl	512(%rsp), %esi
	testl	%esi, %esi
	je	.L1471
	cmpq	%r8, %r12
	jnb	.L1472
	cmpq	$0, (%rsp)
	je	.L1473
.L1474:
	cmpq	$1, (%rsp)
	je	.L1701
.L2065:
	movq	32(%rsp), %rsi
	movq	%r9, %rax
	movq	%rsi, %rdx
	subq	%r9, %rdx
	andl	$16, %edx
	movq	%rsi, %rdx
	je	.L1498
	leaq	16(%r9), %rax
	movups	%xmm0, (%r9)
	cmpq	%rsi, %rax
	je	.L2010
	.p2align 4,,10
	.p2align 3
.L1498:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L1498
.L2010:
	cmpq	$0, 72(%rsp)
	je	.L1500
	movq	88(%rsp), %rax
.L1497:
	movq	$0, (%r9,%rax,8)
.L1500:
	testq	%r15, %r15
	je	.L1476
.L1475:
	cmpq	$1, %r15
	je	.L1702
	movq	%r15, %rdx
	movq	%rbx, %rax
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rbx,%rdx), %rsi
	andl	$16, %edx
	je	.L1505
	leaq	16(%rbx), %rax
	movups	%xmm0, (%rbx)
	cmpq	%rax, %rsi
	je	.L2009
	.p2align 4,,10
	.p2align 3
.L1505:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rsi
	jne	.L1505
.L2009:
	testb	$1, %r15b
	je	.L1476
	movq	%r15, %rax
	andq	$-2, %rax
.L1504:
	movq	$0, (%rbx,%rax,8)
.L1476:
	cmpq	%r8, %r12
	jb	.L1502
.L1480:
	xorl	%esi, %esi
	xorl	%edx, %edx
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
.L1503:
	movq	0(%rbp,%rsi,8), %rax
	testq	%rax, %rax
	je	.L1703
	testl	%r11d, %r11d
	jne	.L1516
	leaq	-1(%rax), %rdx
	testq	%rax, %rdx
	jne	.L1516
	rep bsfq	%rax, %rax
	movslq	%eax, %rdx
	leaq	1(%rsi), %rax
	cmpq	%rax, %r8
	je	.L1517
	cmpq	$0, 0(%rbp,%rax,8)
	je	.L2057
.L1516:
	cmpq	$31, %r8
	jbe	.L1536
	movq	0(%rbp), %rdx
	testq	%rdx, %rdx
	jne	.L2024
	addq	$8, %rbp
	xorl	%eax, %eax
	jmp	.L1539
	.p2align 4,,10
	.p2align 3
.L2059:
	cmpq	$0, 0(%rbp)
	leaq	8(%rbp), %rsi
	jne	.L2058
	movq	%rsi, %rbp
.L1539:
	movq	%rax, %r10
	addq	$1, %rax
	cmpq	%r8, %rax
	jne	.L2059
	leaq	8(%r13), %rsi
	cmpq	%rsi, %rbx
	jne	.L2060
	.p2align 4,,10
	.p2align 3
.L1543:
	movq	0(%r13,%rdx,8), %rsi
	movq	%rsi, (%rbx,%rdx,8)
	movq	%rdx, %rsi
	addq	$1, %rdx
	cmpq	%rsi, %r10
	jne	.L1543
	.p2align 4,,10
	.p2align 3
.L1544:
	movq	%rdi, %rsi
	leaq	0(,%rax,8), %rdx
	subq	%rax, %r15
	subq	%rax, %rcx
	subq	%rax, %rsi
	addq	%rdx, %rbx
	addq	%rdx, %r13
	cmpq	$-1, %rsi
	je	.L1545
	movq	$-2, %rdx
	subq	%rdi, %rdx
	addq	%rax, %rdx
	cmpq	%rcx, %rdx
	jb	.L1545
	leaq	1(%rsi,%rcx), %rdx
	cmpq	%rsi, (%rsp)
	jnb	.L1725
	cmpb	$0, 56(%rsp)
	jne	.L1473
.L1725:
	cmpq	%rcx, %r15
	jb	.L1473
	movq	%rsi, %rdi
	jmp	.L1442
	.p2align 4,,10
	.p2align 3
.L1545:
	movl	$-1, %eax
.L1436:
	addq	$424, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L2057:
	movq	%rsi, %r10
	movl	$1, %r11d
.L1515:
	leaq	1(%rax), %rsi
	cmpq	%r8, %rsi
	jne	.L1503
	cmpl	$1, %r11d
	jne	.L1516
	movq	%r10, %rsi
.L1517:
	movq	%r12, %rcx
	subq	%rsi, %rcx
	je	.L1518
	testq	%rdx, %rdx
	jne	.L1519
	leaq	-1(%rcx), %rax
	cmpq	$2, %rax
	jbe	.L1520
	leaq	8(,%rsi,8), %rax
	movq	104(%rsp), %r9
	leaq	0(%r13,%rax), %rdi
	cmpq	%rdi, %r9
	jne	.L2061
.L1520:
	movq	104(%rsp), %r9
	leaq	0(%r13,%rsi,8), %r8
	xorl	%eax, %eax
.L1524:
	movq	(%r8,%rax,8), %rdi
	movq	%rdi, (%r9,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L1524
.L1525:
	testq	%rsi, %rsi
	je	.L1496
.L1518:
	leaq	-1(%rsi), %rax
	cmpq	$2, %rax
	jbe	.L2023
	leaq	8(%r13), %rax
	cmpq	%rax, %rbx
	jne	.L2062
.L2023:
	movq	136(%rsp), %rax
.L1534:
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jne	.L1534
.L1535:
	testq	%rdx, %rdx
	jne	.L1530
.L1496:
	xorl	%eax, %eax
	jmp	.L1436
	.p2align 4,,10
	.p2align 3
.L1703:
	movq	%rsi, %rax
	jmp	.L1515
	.p2align 4,,10
	.p2align 3
.L1472:
	leaq	1(%r12), %rsi
	movq	(%rsp), %r11
	subq	%r8, %rsi
	cmpq	%rsi, %r11
	jb	.L1473
	cmpq	%rdx, 504(%rsp)
	jb	.L2063
	.p2align 4,,10
	.p2align 3
.L1471:
	cmpq	%r8, %r12
	je	.L2064
	cmpq	$0, (%rsp)
	je	.L1500
	cmpq	$1, (%rsp)
	jne	.L2065
.L1701:
	xorl	%eax, %eax
	jmp	.L1497
	.p2align 4,,10
	.p2align 3
.L1698:
	movl	$-3, %eax
	jmp	.L1436
	.p2align 4,,10
	.p2align 3
.L2058:
	cmpq	$2, %r10
	jbe	.L1543
	leaq	8(%r13), %rsi
	cmpq	%rsi, %rbx
	je	.L1543
	.p2align 4,,10
	.p2align 3
.L2060:
	movq	%rax, %rsi
	shrq	%rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L1541:
	movdqu	0(%r13,%rdx), %xmm4
	movups	%xmm4, (%rbx,%rdx)
	addq	$16, %rdx
	cmpq	%rsi, %rdx
	jne	.L1541
	movq	%rax, %rdx
	andq	$-2, %rdx
	testb	$1, %al
	je	.L1544
	movq	0(%r13,%rdx,8), %rsi
	movq	%rsi, (%rbx,%rdx,8)
	jmp	.L1544
	.p2align 4,,10
	.p2align 3
.L2063:
	movq	%r8, %rdi
	movq	%r8, 16(%rsp)
	movq	%r11, %r9
	movq	144(%rsp), %r8
	cmpq	%rdi, %r12
	jne	.L1473
	testq	%rax, %rax
	jns	.L1473
.L1478:
	testq	%r9, %r9
	je	.L1487
	cmpq	$1, %r8
	je	.L1699
	movq	32(%rsp), %rax
	movq	104(%rsp), %rdi
	pxor	%xmm0, %xmm0
	subq	%rdi, %rax
	testb	$16, %al
	jne	.L1977
	movq	176(%rsp), %rax
.L1485:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 32(%rsp)
	jne	.L1485
.L2001:
	andl	$1, %r8d
	je	.L1487
.L1484:
	movq	104(%rsp), %rax
	movq	88(%rsp), %rdi
	movq	$0, (%rax,%rdi,8)
.L1487:
	cmpq	%r15, 16(%rsp)
	jnb	.L1483
	movq	16(%rsp), %rdi
	movq	%r15, %rax
	subq	%rdi, %rax
	cmpq	$1, %rax
	je	.L1700
	movq	64(%rsp), %rdi
	movq	%rax, %rcx
	pxor	%xmm0, %xmm0
	shrq	%rcx
	salq	$4, %rcx
	leaq	(%rbx,%rdi), %rdx
	leaq	(%rcx,%rdx), %rsi
	andl	$16, %ecx
	je	.L1491
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rsi, %rdx
	je	.L2000
.L1491:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rsi, %rdx
	jne	.L1491
.L2000:
	testb	$1, %al
	je	.L1483
	movq	16(%rsp), %rdi
	andq	$-2, %rax
	addq	%rdi, %rax
.L1490:
	movq	$0, (%rbx,%rax,8)
.L1483:
	movq	64(%rsp), %rax
	movq	16(%rsp), %rcx
	subq	$8, %rax
	jmp	.L1489
.L1494:
	subq	$8, %rax
	subq	$1, %rcx
	je	.L1493
.L1489:
	movq	0(%r13,%rax), %rdx
	cmpq	0(%rbp,%rax), %rdx
	je	.L1494
	cmpq	%rdx, 0(%rbp,%rax)
	jb	.L1493
	movq	%rbx, %rdi
	movq	%r13, %rsi
	movq	%r12, %rcx
#APP
# 75 "/workspace/scratch/cba11bfbf5bc/Kru-R140/runtime/bigint53/kru_bigint53.c" 1
	rep movsq
# 0 "" 2
#NO_APP
	xorl	%eax, %eax
	jmp	.L1436
	.p2align 4,,10
	.p2align 3
.L1473:
	movl	$-4, %eax
	jmp	.L1436
.L1702:
	xorl	%eax, %eax
	jmp	.L1504
.L1695:
	movl	$-2, %eax
	jmp	.L1436
.L2064:
	testq	%rax, %rax
	js	.L2013
	cmpq	$0, (%rsp)
	jne	.L1474
	testq	%r15, %r15
	jne	.L1475
	jmp	.L1480
	.p2align 4,,10
	.p2align 3
.L1502:
	testq	%r12, %r12
	je	.L1496
	leaq	-1(%r12), %rax
	cmpq	$2, %rax
	jbe	.L2016
	leaq	8(%r13), %rax
	cmpq	%rax, %rbx
	jne	.L2066
.L2016:
	movq	136(%rsp), %rax
.L1513:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r12
	jne	.L1513
	xorl	%eax, %eax
	jmp	.L1436
	.p2align 4,,10
	.p2align 3
.L1536:
	movq	%r8, %rax
	movq	%r8, 16(%rsp)
	movq	(%rsp), %r9
	movq	144(%rsp), %r8
	cmpq	$1, %rax
	jne	.L1537
	movq	0(%rbp), %rcx
	movq	136(%rsp), %rdx
	movq	104(%rsp), %rsi
.L1547:
	movq	-8(%r13,%r12,8), %rax
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R140/runtime/bigint53/kru_bigint53.c" 1
	divq %rcx
# 0 "" 2
#NO_APP
	movq	%rax, -8(%rsi,%r12,8)
	subq	$1, %r12
	jne	.L1547
	movq	%rdx, (%rbx)
	xorl	%eax, %eax
	jmp	.L1436
.L2024:
	movq	%r8, 16(%rsp)
	movq	(%rsp), %r9
	movq	144(%rsp), %r8
.L1537:
	movq	16(%rsp), %rsi
	leaq	0(%rbp,%r14), %rax
	movq	%r9, 24(%rsp)
	movq	%r8, (%rsp)
	movq	%rax, 224(%rsp)
	call	kru_big53_fast_div_scratch_limbs@PLT
	movq	(%rsp), %r8
	movq	24(%rsp), %r9
	subq	$1, %rax
	cmpq	504(%rsp), %rax
	jb	.L1548
.L1564:
	movq	224(%rsp), %rax
	movq	48(%rsp), %rdi
	addq	496(%rsp), %rdi
	bsrq	(%rax), %rax
	xorq	$63, %rax
	movq	%rax, %r10
	movl	%eax, %r9d
	testl	%eax, %eax
	jne	.L1549
	movq	16(%rsp), %rsi
	leaq	-1(%rsi), %rcx
	cmpq	$2, %rcx
	jbe	.L1718
	leaq	8(%rbp), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, 496(%rsp)
	jne	.L2067
	movq	496(%rsp), %r8
.L1654:
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%r8,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jne	.L1654
.L1655:
	cmpq	$3, %r12
	jbe	.L1720
	leaq	8(%r13), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, %rdi
	jne	.L2068
.L1659:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rdi,%rax,8)
	addq	$1, %rax
	cmpq	%r12, %rax
	jb	.L1659
.L1660:
	movq	16(%rsp), %rax
	movq	$0, (%rdi,%r12,8)
	subq	%rax, %r12
	movq	%r12, 56(%rsp)
	movq	%r12, %rdx
	jmp	.L1650
.L1549:
	movq	%rdi, (%rsp)
	movl	$64, %r8d
	movq	16(%rsp), %r11
	xorl	%edx, %edx
	movq	496(%rsp), %r15
	subl	%eax, %r8d
	xorl	%eax, %eax
.L1648:
	movq	0(%rbp,%rdx,8), %rsi
	movl	%r9d, %ecx
	movq	%rsi, %rdi
	salq	%cl, %rdi
	movl	%r8d, %ecx
	orq	%rdi, %rax
	movq	%rax, (%r15,%rdx,8)
	movq	%rsi, %rax
	addq	$1, %rdx
	shrq	%cl, %rax
	cmpq	%r11, %rdx
	jne	.L1648
	movq	(%rsp), %rdi
	xorl	%edx, %edx
	xorl	%r11d, %r11d
.L1649:
	movq	0(%r13,%rdx,8), %rsi
	movl	%r9d, %ecx
	movq	%rsi, %rax
	salq	%cl, %rax
	movl	%r8d, %ecx
	orq	%r11, %rax
	shrq	%cl, %rsi
	movq	%rax, (%rdi,%rdx,8)
	addq	$1, %rdx
	movq	%rsi, %r11
	cmpq	%r12, %rdx
	jb	.L1649
	movq	16(%rsp), %rax
	movq	%rsi, (%rdi,%r12,8)
	subq	%rax, %r12
	leaq	-1(%rax), %rcx
	movq	%r12, 56(%rsp)
	movq	%r12, %rdx
.L1650:
	addq	496(%rsp), %r14
	addq	%rdx, %rax
	movq	%rdi, 80(%rsp)
	movq	$-1, %r11
	leaq	(%rdi,%rax,8), %rax
	movq	%r14, 72(%rsp)
	movq	496(%rsp), %r13
	movl	%r9d, 88(%rsp)
	movq	%rbx, 480(%rsp)
	movq	%r10, 96(%rsp)
	movq	%rcx, 112(%rsp)
	movq	%rax, 24(%rsp)
	leaq	(%rdi,%rdx,8), %rax
	movq	%rax, %r12
	.p2align 4,,10
	.p2align 3
.L1670:
	movq	24(%rsp), %rax
	movq	72(%rsp), %rdi
	movq	(%rax), %rdx
	movq	(%rdi), %r8
	movq	-8(%rax), %rax
	cmpq	%rdx, %r8
	je	.L2069
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R140/runtime/bigint53/kru_bigint53.c" 1
	divq %r8
# 0 "" 2
#NO_APP
	xorl	%ebx, %ebx
	movq	%rax, %r10
	movq	%rdx, %rcx
	movq	%rax, %r14
	xorl	%r15d, %r15d
.L1662:
	movq	64(%rsp), %rax
	xorl	%esi, %esi
	xorl	%edx, %edx
	movq	%rcx, %rdi
	movq	%r15, %r9
	movq	%rdx, 40(%rsp)
	movq	-16(%r13,%rax), %rbp
	movq	24(%rsp), %rax
	movq	-16(%rax), %rax
	addq	%rax, %rsi
	movq	%rax, 32(%rsp)
	movq	%rbp, %rax
	adcq	%rdx, %rdi
	imulq	%rbp, %r9
	mulq	%r14
	addq	%r9, %rdx
	cmpq	%rax, %rsi
	sbbq	%rdx, %rdi
	jnc	.L1663
	xorl	%esi, %esi
	xorl	%r9d, %r9d
	movq	%r8, 8(%rsp)
	movq	%rsi, (%rsp)
	movq	%rcx, %rsi
	addq	%r8, %rsi
	movq	%r13, 496(%rsp)
	movq	%rsi, %rdi
	xorl	%esi, %esi
	addq	32(%rsp), %rsi
	movq	%r12, 32(%rsp)
	adcq	40(%rsp), %rdi
	jmp	.L1666
	.p2align 4,,10
	.p2align 3
.L1664:
	movq	(%rsp), %r12
	movq	8(%rsp), %r13
	movq	%rbp, %rax
	addq	%rsi, %r12
	adcq	%rdi, %r13
	mulq	%r10
	cmpq	%rax, %rsi
	sbbq	%rdx, %rdi
	jnc	.L2055
	movq	%r12, %rsi
	movq	%r13, %rdi
.L1666:
	subq	$1, %r10
	addq	%r8, %rcx
	adcq	%r9, %rbx
	xorl	%eax, %eax
	xorl	%r15d, %r15d
	cmpq	%rcx, %r11
	sbbq	%rbx, %rax
	movq	%r10, %r14
	jnc	.L1664
.L2055:
	movq	32(%rsp), %r12
	movq	496(%rsp), %r13
.L1663:
	movq	%r11, (%rsp)
	movq	16(%rsp), %rbp
	xorl	%ecx, %ecx
	xorl	%r8d, %r8d
	xorl	%ebx, %ebx
	movq	%r10, %r9
	.p2align 4,,10
	.p2align 3
.L1665:
	movq	0(%r13,%rcx,8), %rsi
	movq	%r14, %rax
	mulq	0(%r13,%rcx,8)
	imulq	%r15, %rsi
	addq	%rsi, %rdx
	addq	%rbx, %rax
	adcq	$0, %rdx
	xorl	%edi, %edi
	movq	%rdx, %rsi
	movq	%rdx, %rbx
	xorl	%edx, %edx
	addq	%r8, %rax
	movq	(%r12,%rcx,8), %r8
	adcq	$0, %rdx
	movq	%rax, %r10
	movq	%rdx, %r11
	xorl	%edx, %edx
	movq	%r8, %rax
	subq	%r10, %rax
	cmpq	%r10, %r8
	movq	%rax, (%r12,%rcx,8)
	movq	%rdx, %rax
	sbbq	%r11, %rax
	setc	%r8b
	addq	$1, %rcx
	movzbl	%r8b, %r8d
	cmpq	%rbp, %rcx
	jne	.L1665
	movq	24(%rsp), %rdx
	movq	(%rsp), %r11
	movq	%r9, %r10
	movq	(%rdx), %rcx
	movq	%rcx, %rax
	subq	%rsi, %rax
	subq	%r8, %rax
	movq	%rax, (%rdx)
	xorl	%edx, %edx
	addq	%r8, %rsi
	adcq	$0, %rdi
	movq	%rdx, %rax
	cmpq	%rsi, %rcx
	sbbq	%rdi, %rax
	jc	.L2070
.L1668:
	movq	56(%rsp), %rax
	movq	104(%rsp), %rdi
	subq	$8, %r12
	subq	$8, 24(%rsp)
	movq	%r10, (%rdi,%rax,8)
	subq	$1, %rax
	movq	%rax, 56(%rsp)
	cmpq	$-1, %rax
	jne	.L1670
	movq	96(%rsp), %r10
	movq	80(%rsp), %rdi
	movl	88(%rsp), %r9d
	movq	480(%rsp), %rbx
	movq	112(%rsp), %rcx
	testl	%r10d, %r10d
	je	.L1671
	movl	$64, %esi
	subl	%r10d, %esi
	cmpq	$1, %rcx
	jbe	.L2038
	movq	496(%rsp), %rax
	movq	48(%rsp), %rcx
	leaq	8(%rax,%rcx), %rdx
	movq	%rbx, %rax
	subq	%rdx, %rax
	cmpq	$8, %rax
	ja	.L2071
.L2038:
	movq	136(%rsp), %rax
	movq	16(%rsp), %r10
.L1676:
	movq	(%rdi,%rax,8), %r8
	addq	$1, %rax
	movl	%r9d, %ecx
	movq	(%rdi,%rax,8), %rdx
	shrq	%cl, %r8
	movl	%esi, %ecx
	salq	%cl, %rdx
	orq	%r8, %rdx
	movq	%rdx, -8(%rbx,%rax,8)
	cmpq	%rax, %r10
	jne	.L1676
	xorl	%eax, %eax
	jmp	.L1436
	.p2align 4,,10
	.p2align 3
.L1519:
	movq	104(%rsp), %rdi
	movq	%rsi, %rcx
	movl	%edx, %r8d
	leaq	1(%rsi), %rax
	negq	%rcx
	movl	$64, %r10d
	leaq	(%rdi,%rcx,8), %r9
	subl	%edx, %r10d
	jmp	.L1529
.L2072:
	movq	0(%r13,%rax,8), %r11
	movl	%r10d, %ecx
	salq	%cl, %r11
	movq	%r11, %rcx
	orq	%rdi, %rcx
	movq	%rcx, -8(%r9,%rax,8)
	leaq	1(%rax), %rcx
	cmpq	%rax, %r12
	je	.L1528
.L1527:
	movq	%rcx, %rax
.L1529:
	movq	-8(%r13,%rax,8), %rdi
	movl	%r8d, %ecx
	shrq	%cl, %rdi
	cmpq	%r12, %rax
	jb	.L2072
	movq	%rdi, -8(%r9,%rax,8)
	leaq	1(%rax), %rcx
	cmpq	%rax, %r12
	jne	.L1527
.L1528:
	testq	%rsi, %rsi
	jne	.L1518
.L1530:
	movq	$-1, %rax
	movl	%edx, %ecx
	salq	%cl, %rax
	notq	%rax
	andq	0(%r13,%rsi,8), %rax
	movq	%rax, (%rbx,%rsi,8)
	xorl	%eax, %eax
	jmp	.L1436
.L2066:
	movq	%r12, %rax
	movq	136(%rsp), %rdx
	shrq	%rax
	salq	$4, %rax
.L1509:
	movdqu	0(%r13,%rdx), %xmm5
	movups	%xmm5, (%rbx,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rax
	jne	.L1509
	movq	%r12, %rax
	andq	$-2, %rax
	andl	$1, %r12d
	je	.L1496
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	xorl	%eax, %eax
	jmp	.L1436
.L2062:
	movq	%rsi, %rax
	movq	136(%rsp), %rcx
	shrq	%rax
	salq	$4, %rax
.L1532:
	movdqu	0(%r13,%rcx), %xmm7
	movups	%xmm7, (%rbx,%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %rax
	jne	.L1532
	movq	%rsi, %rax
	andq	$-2, %rax
	testb	$1, %sil
	je	.L1535
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rbx,%rax,8)
	testq	%rdx, %rdx
	je	.L1496
	jmp	.L1530
.L2069:
	movq	%r8, %rcx
	xorl	%ebx, %ebx
	movq	$-1, %r14
	movl	$0, %r15d
	addq	%rax, %rcx
	movq	$-1, %r10
	adcq	$0, %rbx
	xorl	%eax, %eax
	cmpq	%rcx, %r11
	sbbq	%rbx, %rax
	jnc	.L1662
	jmp	.L1663
.L2070:
	movq	16(%rsp), %rdi
	subq	$1, %r10
	xorl	%ecx, %ecx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L1669:
	movq	0(%r13,%rcx,8), %rax
	xorl	%edx, %edx
	addq	(%r12,%rcx,8), %rax
	adcq	$0, %rdx
	addq	%rsi, %rax
	adcq	$0, %rdx
	movq	%rax, (%r12,%rcx,8)
	addq	$1, %rcx
	movq	%rdx, %rsi
	cmpq	%rdi, %rcx
	jne	.L1669
	movq	24(%rsp), %rax
	addq	%rdx, (%rax)
	jmp	.L1668
.L1671:
	cmpq	$2, %rcx
	jbe	.L2040
	movq	496(%rsp), %rax
	movq	48(%rsp), %rcx
	leaq	8(%rax,%rcx), %rax
	cmpq	%rax, %rbx
	jne	.L2073
.L2040:
	movq	136(%rsp), %rax
	movq	16(%rsp), %rcx
.L1682:
	movq	(%rdi,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L1682
	xorl	%eax, %eax
	jmp	.L1436
	.p2align 4,,10
	.p2align 3
.L1548:
	movq	16(%rsp), %rsi
	movq	%r12, %rdi
	movq	%r9, 24(%rsp)
	movq	%r8, (%rsp)
	call	kru_big53_fast_div_scratch_limbs@PLT
	movq	(%rsp), %r8
	movq	24(%rsp), %r9
	subq	$1, %rax
	cmpq	504(%rsp), %rax
	jnb	.L1561
	movq	16(%rsp), %rsi
	cmpq	$63, %rsi
	jbe	.L1705
	xorl	%edi, %edi
	movl	$1, %ecx
	jmp	.L1560
	.p2align 4,,10
	.p2align 3
.L1559:
	addq	%rcx, %rcx
.L1560:
	xorl	%edx, %edx
	movq	%rsi, %rax
	divq	%rcx
	cmpq	$1, %rdx
	sbbq	$-1, %rax
	cmpq	$32, %rax
	ja	.L1555
	mulq	%rcx
	jo	.L2054
	leaq	-1(%rdi), %rdx
	cmpq	%rax, %rdx
	cmovnb	%rax, %rdi
.L1555:
	cmpq	%rsi, %rcx
	jb	.L1559
.L2054:
	movq	%rdi, %rax
	movq	%rdi, (%rsp)
	leaq	0(,%rdi,8), %rdi
	salq	$4, %rax
	movq	%rdi, 96(%rsp)
	addq	496(%rsp), %rdi
	movq	%rax, 72(%rsp)
.L1554:
	movq	16(%rsp), %rax
	movq	(%rsp), %r11
	movq	72(%rsp), %rcx
	subq	%rax, %r11
	leaq	(%r12,%r11), %rax
	movq	%rax, 232(%rsp)
	leaq	8(,%rax,8), %rax
	movq	%rax, 80(%rsp)
	addq	%rdi, %rax
	movq	%rax, 144(%rsp)
	addq	%rcx, %rax
	movq	96(%rsp), %rcx
	movq	%rax, 24(%rsp)
	addq	%rcx, %rax
	movq	%rax, 192(%rsp)
	addq	%rcx, %rax
	movq	%rax, 344(%rsp)
	subq	496(%rsp), %rax
	sarq	$3, %rax
	movq	%rax, 376(%rsp)
	cmpq	%rax, 504(%rsp)
	jb	.L1561
	movq	224(%rsp), %rax
	bsrq	(%rax), %rax
	xorq	$63, %rax
	movq	%rax, 256(%rsp)
	movl	%eax, 56(%rsp)
	testq	%r11, %r11
	je	.L1574
	movq	%r11, %rax
	shrq	%rax
	salq	$4, %rax
	movq	%rax, %rcx
	addq	496(%rsp), %rax
	cmpq	$1, %r11
	je	.L1987
	movq	%rax, %rdx
	subq	496(%rsp), %rdx
	pxor	%xmm0, %xmm0
	andl	$16, %edx
	je	.L2028
	movq	496(%rsp), %rdx
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	movq	%rdx, 160(%rsp)
	cmpq	%rax, %rdx
	je	.L2008
.L1570:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rax, %rdx
	jne	.L1570
.L2008:
	movq	%r11, %rax
	andq	$-2, %rax
	testb	$1, %r11b
	je	.L1571
	movq	496(%rsp), %rdx
	movq	$0, (%rdx,%rax,8)
.L1571:
	leaq	(%rcx,%rdi), %rsi
	andl	$16, %ecx
	pxor	%xmm0, %xmm0
	movq	%rdi, %rdx
	je	.L1572
	leaq	16(%rdi), %rdx
	movups	%xmm0, (%rdi)
	cmpq	%rdx, %rsi
	je	.L2007
.L1572:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdx, %rsi
	jne	.L1572
.L2007:
	testb	$1, %r11b
	je	.L1574
.L1569:
	movq	$0, (%rdi,%rax,8)
.L1574:
	movl	256(%rsp), %eax
	leaq	0(,%r11,8), %rsi
	testl	%eax, %eax
	je	.L2074
	movl	256(%rsp), %ecx
	movl	$64, %eax
	movq	%rsi, 128(%rsp)
	xorl	%edx, %edx
	subl	%ecx, %eax
	movl	%eax, 112(%rsp)
	movq	496(%rsp), %rax
	addq	%rsi, %rax
	movq	%rax, 120(%rsp)
	xorl	%eax, %eax
.L1576:
	movq	0(%rbp,%rdx,8), %r10
	movzbl	56(%rsp), %ecx
	movq	%r10, %rsi
	salq	%cl, %rsi
	movq	120(%rsp), %rcx
	orq	%rsi, %rax
	movq	%rax, (%rcx,%rdx,8)
	movzbl	112(%rsp), %ecx
	movq	%r10, %rax
	addq	$1, %rdx
	shrq	%cl, %rax
	movq	16(%rsp), %rcx
	cmpq	%rcx, %rdx
	jne	.L1576
	movq	128(%rsp), %rsi
	xorl	%edx, %edx
	leaq	(%rdi,%rsi), %rax
	movq	%rax, 120(%rsp)
	xorl	%eax, %eax
.L1577:
	movq	0(%r13,%rdx,8), %r10
	movzbl	56(%rsp), %ecx
	movq	%r10, %rsi
	salq	%cl, %rsi
	movq	120(%rsp), %rcx
	orq	%rsi, %rax
	movq	%rax, (%rcx,%rdx,8)
	movzbl	112(%rsp), %ecx
	movq	%r10, %rax
	addq	$1, %rdx
	shrq	%cl, %rax
	cmpq	%r12, %rdx
	jb	.L1577
	movq	80(%rsp), %rcx
	movq	128(%rsp), %rsi
	movq	%rax, -8(%rdi,%rcx)
.L1578:
	movq	(%rsp), %rdx
	movl	$1, %eax
	testq	%rdx, %rdx
	cmovne	%rdx, %rax
	movq	%rax, 120(%rsp)
	movq	%rax, %rcx
	cmpq	$1, %rdx
	jbe	.L1707
	movq	72(%rsp), %rdx
	movq	80(%rsp), %rax
	shrq	%rcx
	pxor	%xmm0, %xmm0
	addq	%rdx, %rax
	movq	%rcx, %rdx
	addq	%rdi, %rax
	salq	$4, %rdx
	leaq	(%rdx,%rax), %rcx
	andl	$16, %edx
	je	.L1590
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rax, %rcx
	je	.L2006
.L1590:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L1590
.L2006:
	movq	120(%rsp), %rax
	testb	$1, %al
	je	.L1591
	andq	$-2, %rax
.L1589:
	movq	24(%rsp), %rcx
	movq	$0, (%rcx,%rax,8)
.L1591:
	movq	(%rsp), %rdx
	movq	232(%rsp), %rcx
	movq	%rdx, %rax
	movq	%rdx, %r10
	addq	%rcx, %rax
	setc	%cl
	xorl	%edx, %edx
	divq	%r10
	movzbl	%cl, %ecx
	movq	%rax, 336(%rsp)
	leaq	-1(%rax), %rdx
	testq	%rcx, %rcx
	jne	.L1629
	movq	(%rsp), %rcx
	movq	104(%rsp), %r10
	pxor	%xmm0, %xmm0
	movq	%rcx, %rax
	negq	%rax
	salq	$3, %rax
	movq	%rax, 384(%rsp)
	negq	%rax
	imulq	%rdx, %rax
	imulq	%rcx, %rdx
	addq	%rax, %r10
	addq	%rdi, %rax
	movq	%rdx, 296(%rsp)
	movq	%rcx, %rdx
	movq	144(%rsp), %rcx
	addq	%rdx, %rdx
	movq	%rax, 304(%rsp)
	movl	$1, %eax
	cmovne	%rdx, %rax
	movq	%rdx, 288(%rsp)
	movq	%r10, 160(%rsp)
	movq	80(%rsp), %r10
	movq	%rax, 320(%rsp)
	movq	%rax, %rdx
	shrq	%rax
	andq	$-2, %rdx
	salq	$4, %rax
	addq	%rcx, %rax
	movq	%rdx, 368(%rsp)
	movq	72(%rsp), %rdx
	movq	%rax, 240(%rsp)
	leaq	-8(%r10), %rax
	movq	96(%rsp), %r10
	leaq	(%rax,%rdx), %rcx
	movq	%rcx, 128(%rsp)
	movq	%r10, %rcx
	leaq	8(%rax,%r10), %rax
	subq	%rdx, %rcx
	addq	%rdi, %rax
	movq	%rcx, 280(%rsp)
	movq	128(%rsp), %rcx
	movq	%rax, 352(%rsp)
	leaq	8(%rdi,%rcx), %rcx
	movq	%rcx, 264(%rsp)
	movq	120(%rsp), %rcx
	movq	%rcx, %rax
	andq	$-2, %rcx
	shrq	%rax
	movq	%rcx, 328(%rsp)
	salq	$4, %rax
	movq	%rax, 248(%rsp)
	leaq	0(,%rcx,8), %rax
	movq	24(%rsp), %rcx
	movq	%rax, 360(%rsp)
	addq	%rax, %rcx
	addq	%r10, %rax
	movq	%rcx, 112(%rsp)
	movq	144(%rsp), %rcx
	addq	%rcx, %rax
	movq	%rax, 144(%rsp)
	leaq	(%r10,%rdx), %rax
	movq	80(%rsp), %r10
	addq	%r10, %rax
	leaq	(%rdi,%rax), %rdx
	movq	248(%rsp), %rax
	movq	%rdx, 272(%rsp)
	addq	%rdx, %rax
	movq	128(%rsp), %rdx
	movq	%rax, 216(%rsp)
	leaq	8(%r10), %rax
	subq	%rax, %rdx
	movq	%rdx, 312(%rsp)
	movq	232(%rsp), %r10
	movq	%r14, 184(%rsp)
	movq	192(%rsp), %r14
	movq	%rdi, 400(%rsp)
	movq	%r8, 192(%rsp)
	movq	%r9, 128(%rsp)
	movq	%r11, 392(%rsp)
	movq	160(%rsp), %r11
	movq	%rsi, 408(%rsp)
	movq	496(%rsp), %rsi
	movq	%r13, 200(%rsp)
	movq	24(%rsp), %r13
	movq	%rbp, 208(%rsp)
	movq	296(%rsp), %rbp
	movq	%rbx, 480(%rsp)
	movq	(%rsp), %rbx
	movq	%r15, 488(%rsp)
	movq	304(%rsp), %r15
	movq	%r12, 80(%rsp)
	movq	%rcx, %r12
.L1628:
	cmpq	$1, 288(%rsp)
	jbe	.L1708
	movq	240(%rsp), %rdi
	movq	%r12, %rax
	movq	%rdi, %rdx
	subq	%r12, %rdx
	andl	$16, %edx
	je	.L2047
	leaq	16(%r12), %rax
	movups	%xmm0, (%r12)
	cmpq	%rdi, %rax
	je	.L2005
.L2047:
	movq	%rdi, %rdx
.L1598:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L1598
.L2005:
	testb	$1, 320(%rsp)
	je	.L1599
	movq	368(%rsp), %rax
.L1597:
	movq	$0, (%r12,%rax,8)
.L1599:
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L1601:
	leaq	0(%rbp,%rax), %rdx
	cmpq	%rdx, %r10
	jb	.L1600
	movq	(%r15,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
.L1600:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L1601
	xorl	%eax, %eax
	cmpq	$3, %rbx
	jbe	.L1602
	cmpq	$8, 280(%rsp)
	jne	.L2075
.L1602:
	movq	96(%rsp), %rdi
	leaq	(%r12,%rdi), %rdx
.L1605:
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rdx,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L1605
.L1606:
	xorl	%eax, %eax
	jmp	.L1608
	.p2align 4,,10
	.p2align 3
.L2077:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jnb	.L2076
.L1608:
	movq	0(%r13,%rax,8), %rcx
	testq	%rcx, %rcx
	je	.L2077
	subq	$8, %rsp
	movq	%r14, %rcx
	movq	%rbx, %rdx
	movq	%r13, %r8
	movq	%r11, 304(%rsp)
	movq	%r10, 168(%rsp)
	movq	512(%rsp), %rax
	movq	384(%rsp), %rdi
	subq	%rdi, %rax
	movq	%r12, %rdi
	pushq	%rax
	movq	360(%rsp), %r9
	movq	%rsi, 512(%rsp)
	call	bz_2n
	popq	%rdx
	pxor	%xmm0, %xmm0
	popq	%rcx
	testl	%eax, %eax
	movq	496(%rsp), %rsi
	movq	160(%rsp), %r10
	movq	296(%rsp), %r11
	jne	.L2031
.L1621:
	movq	128(%rsp), %rax
	movq	80(%rsp), %rcx
	cmpq	%rcx, %rax
	cmovbe	%rax, %rcx
	xorl	%eax, %eax
	jmp	.L1627
	.p2align 4,,10
	.p2align 3
.L2079:
	movq	(%r14,%rax,8), %rdx
	movq	%rdx, (%r11,%rax,8)
.L1625:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jnb	.L2078
.L1627:
	leaq	0(%rbp,%rax), %rdx
	cmpq	%rcx, %rdx
	jb	.L2079
	cmpq	$0, (%r14,%rax,8)
	je	.L1625
.L2031:
	movq	184(%rsp), %r14
	movq	80(%rsp), %r12
	movq	192(%rsp), %r8
	movq	200(%rsp), %r13
	movq	208(%rsp), %rbp
	movq	128(%rsp), %r9
	movq	480(%rsp), %rbx
	movq	488(%rsp), %r15
.L1561:
	testq	%r9, %r9
	je	.L1553
	cmpq	$1, %r8
	je	.L1716
	movq	32(%rsp), %rax
	movq	104(%rsp), %rdi
	pxor	%xmm0, %xmm0
	subq	%rdi, %rax
	testb	$16, %al
	jne	.L1996
	movq	176(%rsp), %rax
.L1642:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 32(%rsp)
	jne	.L1642
.L2003:
	andl	$1, %r8d
	je	.L1553
.L1641:
	movq	104(%rsp), %rax
	movq	88(%rsp), %rdi
	movq	$0, (%rax,%rdi,8)
.L1553:
	testq	%r15, %r15
	je	.L1564
	cmpq	$1, %r15
	je	.L1717
	movq	%r15, %rax
	pxor	%xmm0, %xmm0
	shrq	%rax
	salq	$4, %rax
	leaq	(%rbx,%rax), %rdx
	testb	$16, %al
	jne	.L1997
	movq	152(%rsp), %rax
.L1645:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L1645
.L2002:
	testb	$1, %r15b
	je	.L1564
	movq	%r15, %rax
	andq	$-2, %rax
.L1644:
	movq	$0, (%rbx,%rax,8)
	jmp	.L1564
.L2078:
	movq	384(%rsp), %rax
	subq	%rbx, %rbp
	addq	%rax, %r11
	addq	%rax, %r15
	subq	$1, 336(%rsp)
	jne	.L1628
	movq	184(%rsp), %r14
	movq	80(%rsp), %r12
	movq	392(%rsp), %r11
	movq	400(%rsp), %rdi
	movq	408(%rsp), %rsi
	movq	192(%rsp), %r8
	movq	200(%rsp), %r13
	movq	208(%rsp), %rbp
	movq	128(%rsp), %r9
	movq	480(%rsp), %rbx
	movq	488(%rsp), %r15
.L1629:
	movl	256(%rsp), %r10d
	testl	%r10d, %r10d
	je	.L2080
	movl	56(%rsp), %ecx
	movl	$64, %edx
	movq	%rbx, %rdi
	leaq	1(%r11), %rax
	subq	%rsi, %rdi
	movq	24(%rsp), %rsi
	subl	%ecx, %edx
	movl	%edx, 72(%rsp)
	jmp	.L1633
.L2081:
	movq	(%rsi,%rax,8), %r10
	movzbl	72(%rsp), %ecx
	salq	%cl, %r10
	orq	%r10, %rdx
	movq	%rdx, -8(%rdi,%rax,8)
	leaq	1(%rax), %rdx
	cmpq	%rax, (%rsp)
	je	.L1632
.L1631:
	movq	%rdx, %rax
.L1633:
	movzbl	56(%rsp), %ecx
	movq	-8(%rsi,%rax,8), %rdx
	shrq	%cl, %rdx
	movq	(%rsp), %rcx
	cmpq	%rcx, %rax
	jb	.L2081
	movq	%rdx, -8(%rdi,%rax,8)
	leaq	1(%rax), %rdx
	cmpq	%rax, (%rsp)
	jne	.L1631
.L1632:
	xorl	%eax, %eax
	testq	%r11, %r11
	je	.L1496
.L1634:
	movq	24(%rsp), %rdi
	cmpq	$0, (%rdi,%rax,8)
	jne	.L1561
	addq	$1, %rax
	cmpq	%rax, %r11
	jne	.L1634
	xorl	%eax, %eax
	jmp	.L1436
	.p2align 4,,10
	.p2align 3
.L2076:
	cmpq	$1, %rbx
	jbe	.L1724
	movq	272(%rsp), %rdi
	movq	216(%rsp), %rdx
	subq	%rdi, %rdx
	movq	%rdi, %rax
	andl	$16, %edx
	je	.L1610
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	cmpq	%rax, 216(%rsp)
	je	.L2004
.L1610:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 216(%rsp)
	jne	.L1610
.L2004:
	testb	$1, 120(%rsp)
	je	.L1611
	movq	328(%rsp), %rax
.L1686:
	movq	$0, (%r14,%rax,8)
.L1611:
	movq	%rbx, %rax
	jmp	.L1612
.L1614:
	movq	(%r12,%rax,8), %rdx
	movq	(%rsi,%rax,8), %rdi
	cmpq	%rdi, %rdx
	jne	.L2082
.L1612:
	subq	$1, %rax
	jnb	.L1614
	xorl	%edx, %edx
.L1613:
	xorl	%eax, %eax
	cmpq	$3, %rbx
	jbe	.L1618
	cmpq	$-8, 312(%rsp)
	jne	.L2083
.L1618:
	movq	(%r12,%rax,8), %rdi
	movq	%rdi, 0(%r13,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L1618
.L1619:
	cmpl	$-1, %edx
	je	.L1621
	xorl	%edi, %edi
.L1620:
	movq	0(%r13,%rdi,8), %r9
	movq	%rcx, %rax
	xorl	%edx, %edx
	addq	(%rsi,%rdi,8), %rax
	movq	$0, 168(%rsp)
	adcq	$0, %rdx
	movq	%r9, %r8
	movq	%r9, 160(%rsp)
	subq	%rcx, %r8
	movq	%r8, %rcx
	subq	(%rsi,%rdi,8), %rcx
	cmpq	%rax, %r9
	movq	%rcx, 0(%r13,%rdi,8)
	movq	168(%rsp), %rcx
	sbbq	%rdx, %rcx
	setc	%cl
	addq	$1, %rdi
	movzbl	%cl, %ecx
	cmpq	%rbx, %rdi
	jb	.L1620
	movq	168(%rsp), %rdi
	cmpq	%rax, %r9
	sbbq	%rdx, %rdi
	jc	.L2031
	movq	$1, (%r14)
	jmp	.L1621
.L2075:
	movq	264(%rsp), %rdx
	movq	352(%rsp), %rcx
	movq	248(%rsp), %rdi
.L1603:
	movdqu	(%rdx,%rax), %xmm6
	movups	%xmm6, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rdi, %rax
	jne	.L1603
	testb	$1, 120(%rsp)
	je	.L1606
	movq	112(%rsp), %rax
	movq	144(%rsp), %rdi
	movq	(%rax), %rax
	movq	%rax, (%rdi)
	jmp	.L1606
.L2083:
	movq	264(%rsp), %rdi
	movq	248(%rsp), %r8
.L1616:
	movdqu	(%r12,%rax), %xmm7
	movups	%xmm7, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%r8, %rax
	jne	.L1616
	testb	$1, 120(%rsp)
	je	.L1619
	movq	360(%rsp), %rax
	movq	112(%rsp), %rdi
	movq	(%r12,%rax), %rax
	movq	%rax, (%rdi)
	jmp	.L1619
.L1493:
	movq	%rbx, %rdx
#APP
# 52 "/workspace/scratch/cba11bfbf5bc/Kru-R140/runtime/bigint53/kru_bigint53.c" 1
	clc
	1: movq (%r13), %rax
	sbbq (%rbp), %rax
	movq %rax,(%rdx)
	leaq 8(%r13), %r13
	leaq 8(%rbp), %rbp
	leaq 8(%rdx), %rdx
	decq %r12
	jnz 1b
	
# 0 "" 2
#NO_APP
	movq	104(%rsp), %rax
	movq	$1, (%rax)
	xorl	%eax, %eax
	jmp	.L1436
.L2082:
	cmpq	%rdx, %rdi
	sbbl	%edx, %edx
	andl	$2, %edx
	subl	$1, %edx
	jmp	.L1613
.L2071:
	movq	16(%rsp), %rax
	movd	%esi, %xmm3
	movd	%r9d, %xmm0
	movq	136(%rsp), %rcx
	shrq	%rax
	salq	$4, %rax
.L1673:
	movdqu	(%rdx,%rcx), %xmm1
	movdqu	(%rdi,%rcx), %xmm2
	psllq	%xmm3, %xmm1
	psrlq	%xmm0, %xmm2
	por	%xmm2, %xmm1
	movups	%xmm1, (%rbx,%rcx)
	addq	$16, %rcx
	cmpq	%rax, %rcx
	jne	.L1673
	movq	16(%rsp), %rax
	movq	%rax, %r8
	andq	$-2, %r8
	testb	$1, %al
	je	.L1496
	movq	8(%rdi,%r8,8), %rax
	movq	(%rdi,%r8,8), %rdx
	movl	%esi, %ecx
	salq	%cl, %rax
	movl	%r10d, %ecx
	shrq	%cl, %rdx
	orq	%rdx, %rax
	movq	%rax, (%rbx,%r8,8)
	xorl	%eax, %eax
	jmp	.L1436
.L2073:
	movq	16(%rsp), %rax
	movq	136(%rsp), %rdx
	shrq	%rax
	salq	$4, %rax
.L1679:
	movdqu	(%rdi,%rdx), %xmm3
	movups	%xmm3, (%rbx,%rdx)
	addq	$16, %rdx
	cmpq	%rax, %rdx
	jne	.L1679
	movq	16(%rsp), %rcx
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L1496
	movq	(%rdi,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	xorl	%eax, %eax
	jmp	.L1436
.L2067:
	movq	%rsi, %rdx
	movq	496(%rsp), %rsi
	shrq	%rdx
	salq	$4, %rdx
.L1652:
	movdqu	0(%rbp,%rax), %xmm5
	movups	%xmm5, (%rsi,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L1652
	movq	16(%rsp), %rdx
	movq	%rdx, %rax
	andq	$-2, %rax
	andl	$1, %edx
	je	.L1655
	movq	0(%rbp,%rax,8), %rdx
	movq	496(%rsp), %rsi
	movq	%rdx, (%rsi,%rax,8)
	jmp	.L1655
.L2068:
	movq	%r12, %rdx
	shrq	%rdx
	salq	$4, %rdx
.L1657:
	movdqu	0(%r13,%rax), %xmm6
	movups	%xmm6, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L1657
	movq	%r12, %rax
	andq	$-2, %rax
	testb	$1, %r12b
	je	.L1660
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rdi,%rax,8)
	jmp	.L1660
.L1718:
	movq	496(%rsp), %r8
	xorl	%eax, %eax
	jmp	.L1654
.L1720:
	xorl	%eax, %eax
	jmp	.L1659
.L2061:
	movq	%rcx, %rdi
	leaq	-8(%r13,%rax), %r8
	xorl	%eax, %eax
	shrq	%rdi
	salq	$4, %rdi
.L1521:
	movdqu	(%r8,%rax), %xmm3
	movups	%xmm3, (%r9,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdi
	jne	.L1521
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L1525
	leaq	(%rax,%rsi), %rcx
	movq	104(%rsp), %rdi
	movq	0(%r13,%rcx,8), %rcx
	movq	%rcx, (%rdi,%rax,8)
	jmp	.L1525
.L2074:
	movq	16(%rsp), %rax
	leaq	-1(%rax), %rcx
	cmpq	$2, %rcx
	jbe	.L2084
	movq	496(%rsp), %rax
	leaq	8(%rbp), %rdx
	addq	%rsi, %rax
	cmpq	%rdx, %rax
	jne	.L2085
.L1579:
	xorl	%edx, %edx
.L1582:
	movq	0(%rbp,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, 16(%rsp)
	jne	.L1582
	jmp	.L1583
.L2085:
	movq	16(%rsp), %rdx
	shrq	%rdx
	movq	%rdx, %rcx
	xorl	%edx, %edx
	salq	$4, %rcx
.L1580:
	movdqu	0(%rbp,%rdx), %xmm2
	movups	%xmm2, (%rax,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rcx
	jne	.L1580
	movq	16(%rsp), %rcx
	movq	%rcx, %rdx
	andq	$-2, %rdx
	andl	$1, %ecx
	je	.L1583
	movq	0(%rbp,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
.L1583:
	leaq	(%rdi,%rsi), %rax
	cmpq	$3, %r12
	jbe	.L1584
	leaq	8(%r13), %rdx
	cmpq	%rdx, %rax
	jne	.L2086
.L1584:
	xorl	%edx, %edx
.L1587:
	movq	0(%r13,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	addq	$1, %rdx
	cmpq	%r12, %rdx
	jb	.L1587
.L1588:
	movq	80(%rsp), %rax
	movq	$0, -8(%rdi,%rax)
	jmp	.L1578
.L2086:
	movq	%r12, %rdx
	shrq	%rdx
	movq	%rdx, %rcx
	xorl	%edx, %edx
	salq	$4, %rcx
.L1585:
	movdqu	0(%r13,%rdx), %xmm7
	movups	%xmm7, (%rax,%rdx)
	addq	$16, %rdx
	cmpq	%rcx, %rdx
	jne	.L1585
	movq	%r12, %rdx
	andq	$-2, %rdx
	testb	$1, %r12b
	je	.L1588
	movq	0(%r13,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	jmp	.L1588
.L2028:
	movq	160(%rsp), %rdx
	jmp	.L1570
.L1997:
	leaq	16(%rbx), %rax
	movups	%xmm0, (%rbx)
	movq	%rax, 152(%rsp)
	cmpq	%rdx, %rax
	jne	.L1645
	jmp	.L2002
.L1708:
	xorl	%eax, %eax
	jmp	.L1597
.L1977:
	movq	%rdi, %rax
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	movq	%rax, 176(%rsp)
	cmpq	%rax, 32(%rsp)
	jne	.L1485
	jmp	.L2001
.L1705:
	movq	$0, (%rsp)
	movq	496(%rsp), %rdi
	movq	$0, 72(%rsp)
	movq	$0, 96(%rsp)
	jmp	.L1554
.L1996:
	movq	%rdi, %rax
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	movq	%rax, 176(%rsp)
	cmpq	%rax, 32(%rsp)
	jne	.L1642
	jmp	.L2003
.L1699:
	movq	$0, 88(%rsp)
	jmp	.L1484
.L2084:
	movq	496(%rsp), %rax
	addq	%rsi, %rax
	jmp	.L1579
.L1987:
	movq	496(%rsp), %rax
	movq	$0, (%rax)
	xorl	%eax, %eax
	jmp	.L1569
.L1700:
	movq	%rdi, %rax
	jmp	.L1490
.L1724:
	xorl	%eax, %eax
	jmp	.L1686
.L1707:
	xorl	%eax, %eax
	jmp	.L1589
.L2080:
	movq	16(%rsp), %r10
	leaq	-1(%r10), %rcx
	cmpq	$2, %rcx
	jbe	.L1635
	movq	232(%rsp), %rax
	movq	72(%rsp), %rcx
	addq	%r11, %rax
	leaq	(%rcx,%rax,8), %rax
	leaq	16(%rdi,%rax), %rdx
	cmpq	%rdx, %rbx
	jne	.L2087
.L1635:
	movq	24(%rsp), %rax
	leaq	(%rax,%rsi), %rdx
	xorl	%eax, %eax
.L1639:
	movq	(%rdx,%rax,8), %rcx
	movq	16(%rsp), %rdi
	movq	%rcx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rdi, %rax
	jne	.L1639
	jmp	.L1632
.L2087:
	leaq	8(%rdi,%rax), %rdx
	movq	%r10, %rax
	shrq	%rax
	salq	$4, %rax
	movq	%rax, %rcx
	xorl	%eax, %eax
.L1636:
	movdqu	(%rdx,%rax), %xmm2
	movups	%xmm2, (%rbx,%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	jne	.L1636
	movq	16(%rsp), %rdi
	movq	%rdi, %rax
	andq	$-2, %rax
	andb	$1, %dil
	je	.L1632
	movq	24(%rsp), %rdi
	leaq	(%rdi,%rax,8), %rdx
	movq	(%rdx,%rsi), %rdx
	movq	%rdx, (%rbx,%rax,8)
	jmp	.L1632
.L1716:
	movq	$0, 88(%rsp)
	jmp	.L1641
.L2013:
	movq	%r8, 16(%rsp)
	movq	(%rsp), %r9
	movq	144(%rsp), %r8
	jmp	.L1478
	.p2align 4,,10
	.p2align 3
.L1717:
	xorl	%eax, %eax
	jmp	.L1644
	.size	kru_big53_udivrem_impl, .-kru_big53_udivrem_impl
	.p2align 4
	.globl	kru_big53_udivrem
	.type	kru_big53_udivrem, @function
kru_big53_udivrem:
	endbr64
	subq	$16, %rsp
	pushq	$0
	pushq	56(%rsp)
	pushq	56(%rsp)
	pushq	56(%rsp)
	pushq	56(%rsp)
	call	kru_big53_udivrem_impl
	addq	$56, %rsp
	ret
	.size	kru_big53_udivrem, .-kru_big53_udivrem
	.p2align 4
	.type	bz_2n, @function
bz_2n:
	pushq	%r15
	pushq	%r14
	movq	%rdi, %r14
	pushq	%r13
	pushq	%r12
	movq	%rcx, %r12
	pushq	%rbp
	movq	%r9, %rbp
	pushq	%rbx
	movq	%rdx, %rbx
	subq	$104, %rsp
	movq	%rsi, 16(%rsp)
	movq	160(%rsp), %rax
	movq	%r8, 24(%rsp)
	cmpq	$32, %rdx
	ja	.L2091
	leaq	1(%rdx,%rdx,4), %rdx
	cmpq	%rdx, %rax
	jb	.L2092
	leaq	(%rbx,%rbx), %r13
	movq	%rsi, %rdx
	movq	%rbx, %rcx
	leaq	1(%r13,%rbx), %rax
	movq	%r13, %rsi
	pushq	%rax
	movq	%rbx, %rax
	salq	$4, %rax
	addq	%r9, %rax
	movq	%r13, %r9
	pushq	%rax
	pushq	%rbx
	pushq	%r8
	movq	%rbp, %r8
	call	kru_big53_udivrem@PLT
	addq	$32, %rsp
	testl	%eax, %eax
	jne	.L2090
	cmpq	%r13, %rbx
	jnb	.L2094
	movq	%rbx, %rax
	jmp	.L2095
	.p2align 4,,10
	.p2align 3
.L2195:
	addq	$1, %rax
	cmpq	%rax, %r13
	je	.L2094
.L2095:
	cmpq	$0, 0(%rbp,%rax,8)
	je	.L2195
	movl	$-1, %eax
.L2090:
	addq	$104, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L2091:
	movq	%rdx, %r13
	andl	$1, %r13d
	jne	.L2092
	leaq	(%rdx,%rdx,2), %rdx
	cmpq	%rdx, %rax
	jb	.L2092
	movq	%rbx, %rdx
	leaq	0(,%rbx,8), %rsi
	subq	$8, %rsp
	shrq	%rdx
	movq	%rsi, 88(%rsp)
	leaq	0(,%rdx,8), %rdi
	leaq	(%r9,%rdi), %r8
	movq	%rdi, 16(%rsp)
	leaq	(%r8,%rsi), %r11
	leaq	(%r11,%rdi), %r10
	movq	%r11, 72(%rsp)
	addq	%r14, %rdi
	leaq	(%r10,%rsi), %r15
	movq	%r10, 64(%rsp)
	movq	%r15, %rcx
	subq	%r9, %rcx
	movq	%r15, %r9
	sarq	$3, %rcx
	subq	%rcx, %rax
	movq	%rbp, %rcx
	movq	%rax, 40(%rsp)
	pushq	%rax
	movq	32(%rsp), %rsi
	movq	%r8, 64(%rsp)
	movq	%rdx, 56(%rsp)
	call	bz_3n
	popq	%rsi
	popq	%rdi
	testl	%eax, %eax
	jne	.L2090
	movq	40(%rsp), %rdx
	leaq	(%rdx,%rdx), %rdi
	leaq	(%rdi,%rdx), %r9
	movq	%rdi, 40(%rsp)
	leaq	1(%r9), %rax
	cmpq	%rax, 32(%rsp)
	jb	.L2092
	leaq	(%rbx,%rdx), %rax
	movq	48(%rsp), %r8
	movq	56(%rsp), %r10
	leaq	0(,%rax,8), %rsi
	movq	%rax, 88(%rsp)
	salq	$4, %rax
	movq	64(%rsp), %r11
	movq	%rax, %rcx
	movq	%rsi, 72(%rsp)
	leaq	8(%r14), %rsi
	xorl	%eax, %eax
	addq	%rbp, %rcx
	cmpq	%rsi, %rcx
	jne	.L2196
	.p2align 4,,10
	.p2align 3
.L2103:
	movq	(%r14,%rax,8), %rcx
	movq	%rcx, (%r15,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L2103
.L2105:
	movq	80(%rsp), %rcx
	movq	%rdx, %rdi
	movq	72(%rsp), %rax
	salq	$4, %rdi
	addq	%rdi, %rcx
	addq	%rax, %rcx
	movq	8(%rsp), %rax
	leaq	8(%rax), %r14
	leaq	(%r15,%rax), %rsi
	xorl	%eax, %eax
	cmpq	%r14, %rcx
	jne	.L2197
	.p2align 4,,10
	.p2align 3
.L2109:
	movq	(%r8,%rax,8), %rcx
	movq	%rcx, (%rsi,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbx
	jne	.L2109
	.p2align 4,,10
	.p2align 3
.L2110:
	movq	40(%rsp), %rax
	subq	$8, %rsp
	movq	%r10, %r8
	movq	%r15, %rdi
	leaq	(%rax,%rdx), %rcx
	movq	40(%rsp), %rax
	subq	%r9, %rax
	leaq	(%r15,%rcx,8), %r9
	movq	%r11, %rcx
	pushq	%rax
	movq	32(%rsp), %rsi
	movq	%r10, 72(%rsp)
	movq	%r11, 64(%rsp)
	movq	%rdx, 48(%rsp)
	call	bz_3n
	popq	%rdx
	popq	%rcx
	testl	%eax, %eax
	jne	.L2090
	movq	88(%rsp), %rax
	movq	32(%rsp), %rdx
	movq	48(%rsp), %r11
	movq	56(%rsp), %r10
	leaq	8(,%rax,8), %rsi
	xorl	%eax, %eax
	leaq	0(%rbp,%rsi), %rcx
	cmpq	%rcx, %r12
	jne	.L2198
	.p2align 4,,10
	.p2align 3
.L2111:
	movq	(%r11,%rax,8), %rcx
	movq	%rcx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L2111
	.p2align 4,,10
	.p2align 3
.L2114:
	movq	8(%rsp), %rax
	leaq	8(%rbp), %rcx
	addq	%rax, %r12
	xorl	%eax, %eax
	cmpq	%rcx, %r12
	jne	.L2199
	.p2align 4,,10
	.p2align 3
.L2118:
	movq	0(%rbp,%rax,8), %rcx
	movq	%rcx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L2118
.L2117:
	movq	8(%rsp), %rax
	movq	72(%rsp), %rdi
	movq	24(%rsp), %rsi
	addq	%rdi, %rax
	leaq	8(%rbp,%rax), %rcx
	cmpq	%rcx, %rsi
	jne	.L2200
	movq	%rsi, %rdx
	.p2align 4,,10
	.p2align 3
.L2119:
	movq	(%r10,%r13,8), %rax
	movq	%rax, (%rdx,%r13,8)
	addq	$1, %r13
	cmpq	%r13, %rbx
	jne	.L2119
.L2099:
	xorl	%eax, %eax
.L2202:
	addq	$104, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L2196:
	movq	%rbx, %rdi
	shrq	$2, %rdi
	movq	%rdi, %rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L2104:
	movdqu	(%r14,%rax), %xmm0
	movups	%xmm0, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rsi, %rax
	jne	.L2104
	leaq	(%rdi,%rdi), %rax
	cmpq	%rax, %rdx
	je	.L2105
	salq	$4, %rdi
	movq	(%r14,%rdi), %rax
	movq	%rax, (%r15,%rdi)
	jmp	.L2105
	.p2align 4,,10
	.p2align 3
.L2197:
	addq	%rbp, %rcx
	.p2align 4,,10
	.p2align 3
.L2107:
	movdqu	(%r8,%rax), %xmm1
	movups	%xmm1, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rdi, %rax
	jne	.L2107
	movq	40(%rsp), %rax
	cmpq	%rax, %rbx
	je	.L2110
	movq	%rdx, %rax
	movq	8(%rsp), %rdi
	salq	$4, %rax
	movq	(%r8,%rax), %rsi
	leaq	(%r15,%rdi), %rcx
	movq	%rsi, (%rcx,%rax)
	jmp	.L2110
	.p2align 4,,10
	.p2align 3
.L2198:
	movq	%rbx, %rcx
	leaq	-8(%rbp,%rsi), %rdi
	shrq	$2, %rcx
	movq	%rcx, %rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L2112:
	movdqu	(%rdi,%rax), %xmm2
	movups	%xmm2, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rsi, %rax
	jne	.L2112
	leaq	(%rcx,%rcx), %rax
	cmpq	%rax, %rdx
	je	.L2114
	movq	%rcx, %rax
	salq	$4, %rax
	movq	(%r11,%rax), %rcx
	movq	%rcx, (%r12,%rax)
	jmp	.L2114
	.p2align 4,,10
	.p2align 3
.L2094:
	testq	%rbx, %rbx
	je	.L2099
	leaq	-1(%rbx), %rax
	cmpq	$2, %rax
	jbe	.L2125
	leaq	8(%rbp), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, %r12
	jne	.L2201
	.p2align 4,,10
	.p2align 3
.L2101:
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbx
	jne	.L2101
	xorl	%eax, %eax
	jmp	.L2202
	.p2align 4,,10
	.p2align 3
.L2200:
	addq	%rax, %rbp
	movq	%rdx, %rax
	movq	%rsi, %rcx
	salq	$4, %rax
	.p2align 4,,10
	.p2align 3
.L2120:
	movdqu	0(%rbp,%r13), %xmm4
	movups	%xmm4, (%rcx,%r13)
	addq	$16, %r13
	cmpq	%rax, %r13
	jne	.L2120
	movq	40(%rsp), %rax
	cmpq	%rax, %rbx
	je	.L2099
	salq	$4, %rdx
	movq	24(%rsp), %rbx
	movq	(%r10,%rdx), %rax
	movq	%rax, (%rbx,%rdx)
	xorl	%eax, %eax
	jmp	.L2202
	.p2align 4,,10
	.p2align 3
.L2199:
	movq	%rbx, %rsi
	shrq	$2, %rsi
	movq	%rsi, %rcx
	salq	$4, %rcx
	.p2align 4,,10
	.p2align 3
.L2116:
	movdqu	0(%rbp,%rax), %xmm3
	movups	%xmm3, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rax, %rcx
	jne	.L2116
	leaq	(%rsi,%rsi), %rax
	cmpq	%rax, %rdx
	je	.L2117
	salq	$4, %rsi
	movq	0(%rbp,%rsi), %rax
	movq	%rax, (%r12,%rsi)
	jmp	.L2117
	.p2align 4,,10
	.p2align 3
.L2201:
	movdqu	0(%rbp), %xmm5
	movq	%rbx, %rax
	shrq	%rax
	movups	%xmm5, (%r12)
	movdqu	16(%rbp), %xmm6
	movups	%xmm6, 16(%r12)
	cmpq	$2, %rax
	je	.L2098
	movdqu	32(%rbp), %xmm7
	movups	%xmm7, 32(%r12)
	cmpq	$3, %rax
	je	.L2098
	movdqu	48(%rbp), %xmm7
	movups	%xmm7, 48(%r12)
	cmpq	$4, %rax
	je	.L2098
	movdqu	64(%rbp), %xmm5
	movups	%xmm5, 64(%r12)
	cmpq	$5, %rax
	je	.L2098
	movdqu	80(%rbp), %xmm6
	movups	%xmm6, 80(%r12)
	cmpq	$6, %rax
	je	.L2098
	movdqu	96(%rbp), %xmm7
	movups	%xmm7, 96(%r12)
	cmpq	$7, %rax
	je	.L2098
	movdqu	112(%rbp), %xmm6
	movups	%xmm6, 112(%r12)
	cmpq	$8, %rax
	je	.L2098
	movdqu	128(%rbp), %xmm5
	movups	%xmm5, 128(%r12)
	cmpq	$9, %rax
	je	.L2098
	movdqu	144(%rbp), %xmm7
	movups	%xmm7, 144(%r12)
	cmpq	$10, %rax
	je	.L2098
	movdqu	160(%rbp), %xmm6
	movups	%xmm6, 160(%r12)
	cmpq	$11, %rax
	je	.L2098
	movdqu	176(%rbp), %xmm5
	movups	%xmm5, 176(%r12)
	cmpq	$12, %rax
	je	.L2098
	movdqu	192(%rbp), %xmm5
	movups	%xmm5, 192(%r12)
	cmpq	$13, %rax
	je	.L2098
	movdqu	208(%rbp), %xmm6
	movups	%xmm6, 208(%r12)
	cmpq	$14, %rax
	je	.L2098
	movdqu	224(%rbp), %xmm7
	movups	%xmm7, 224(%r12)
	cmpq	$16, %rax
	jne	.L2098
	movdqu	240(%rbp), %xmm7
	xorl	%eax, %eax
	movups	%xmm7, 240(%r12)
	jmp	.L2202
	.p2align 4,,10
	.p2align 3
.L2098:
	movq	%rbx, %rax
	andq	$-2, %rax
	andl	$1, %ebx
	je	.L2099
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	xorl	%eax, %eax
	jmp	.L2202
	.p2align 4,,10
	.p2align 3
.L2125:
	xorl	%eax, %eax
	jmp	.L2101
.L2092:
	movl	$-4, %eax
	jmp	.L2090
	.size	bz_2n, .-bz_2n
	.p2align 4
	.type	bz_3n, @function
bz_3n:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	movq	%rdx, %rbp
	pushq	%rbx
	movq	%rbp, %rax
	subq	$104, %rsp
	shrq	$61, %rax
	movq	%rcx, 80(%rsp)
	movq	160(%rsp), %rdx
	movq	%r8, 88(%rsp)
	jne	.L2206
	movq	%rdi, %r10
	leaq	0(,%rbp,8), %rdi
	leaq	2(%rdi), %rax
	movq	%rdi, 8(%rsp)
	cmpq	%rax, %rdx
	jb	.L2206
	movq	%rdi, %rax
	leaq	(%r9,%rdi), %r12
	leaq	1(%rbp), %rdi
	movq	%rsi, %r15
	addq	$8, %rax
	movq	%rdi, 16(%rsp)
	movq	%r9, %r13
	leaq	(%r12,%rax), %rdi
	movq	%rax, 48(%rsp)
	movq	%rbp, %rax
	salq	$4, %rax
	movq	%rdi, 56(%rsp)
	leaq	(%rdi,%rax), %r14
	movq	%rax, 24(%rsp)
	leaq	(%r14,%rax), %rbx
	leaq	8(%rbx,%rax), %rax
	movq	%rax, 40(%rsp)
	subq	%r9, %rax
	sarq	$3, %rax
	subq	%rax, %rdx
	xorl	%eax, %eax
	movq	%rdx, 32(%rsp)
	testq	%rbp, %rbp
	je	.L2208
	cmpq	$1, %rbp
	je	.L2398
	movq	%rbp, %rdx
	movq	%r9, %rax
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rdx,%r9), %rcx
	andl	$16, %edx
	je	.L2212
	leaq	16(%r9), %rax
	movups	%xmm0, (%r9)
	cmpq	%rcx, %rax
	je	.L2389
	.p2align 4,,10
	.p2align 3
.L2212:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rcx, %rax
	jne	.L2212
.L2389:
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L2211
	movq	$0, 0(%r13,%rax,8)
.L2211:
	movq	16(%rsp), %rdx
	movq	%r12, %rax
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rdx,%r12), %rcx
	andl	$16, %edx
	je	.L2209
	leaq	16(%r12), %rax
	movups	%xmm0, (%r12)
	cmpq	%rax, %rcx
	je	.L2377
	.p2align 4,,10
	.p2align 3
.L2209:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L2209
.L2377:
	movq	16(%rsp), %rax
	testb	$1, %al
	je	.L2213
	andq	$-2, %rax
.L2208:
	movq	$0, (%r12,%rax,8)
.L2213:
	movq	24(%rsp), %rax
	leaq	(%r10,%rax), %rdi
	movq	8(%rsp), %rax
	leaq	(%r15,%rax), %rsi
	movq	%rbp, %rax
	jmp	.L2215
	.p2align 4,,10
	.p2align 3
.L2218:
	movq	(%rdi,%rax,8), %rdx
	movq	(%rsi,%rax,8), %rcx
	cmpq	%rcx, %rdx
	jne	.L2399
.L2215:
	subq	$1, %rax
	jnb	.L2218
.L2216:
	testq	%rbp, %rbp
	je	.L2400
	cmpq	$1, %rbp
	je	.L2287
	movq	%rbp, %rdx
	movq	%r13, %rax
	pcmpeqd	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rdx,%r13), %rcx
	andl	$16, %edx
	je	.L2225
	leaq	16(%r13), %rax
	movups	%xmm0, 0(%r13)
	cmpq	%rax, %rcx
	je	.L2388
	.p2align 4,,10
	.p2align 3
.L2225:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L2225
.L2388:
	testb	$1, %bpl
	je	.L2226
	movq	%rbp, %rax
	andq	$-2, %rax
.L2224:
	movq	$-1, 0(%r13,%rax,8)
.L2226:
	movq	%rbp, %rdi
	movq	%r10, 72(%rsp)
	movq	%rsi, 64(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	cmpq	$32, %rbp
	movq	64(%rsp), %rsi
	movq	72(%rsp), %r10
	jbe	.L2227
	testq	%rax, %rax
	je	.L2221
.L2227:
	movq	32(%rsp), %rdi
	movq	%r10, 64(%rsp)
	cmpq	%rax, %rdi
	jb	.L2206
	movq	40(%rsp), %r8
	movq	%rdi, %r9
	movq	%rbp, %rcx
	movq	%r14, %rdx
	movq	%r13, %rdi
	call	kru_mp52_mul@PLT
	movl	%eax, %esi
	testl	%eax, %eax
	jne	.L2203
	movq	%rbp, %rcx
	movq	64(%rsp), %r10
	addq	%rcx, %rcx
	je	.L2237
	leaq	-1(%rcx), %rax
	cmpq	$2, %rax
	jbe	.L2231
	leaq	(%rcx,%rbp), %rax
	salq	$4, %rax
	leaq	8(%r13,%rax), %rdx
	movq	48(%rsp), %rax
	addq	%r10, %rax
	cmpq	%rax, %rdx
	jne	.L2401
.L2231:
	movq	8(%rsp), %rax
	leaq	(%r10,%rax), %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2234:
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L2234
.L2233:
	xorl	%r9d, %r9d
	movq	%r10, 64(%rsp)
	xorl	%r8d, %r8d
	movq	%rcx, %r10
	movq	%r12, 72(%rsp)
	movq	%r14, %rcx
	movq	%rbp, %r12
	movq	%r9, %rbp
	.p2align 4,,10
	.p2align 3
.L2236:
	movq	(%rcx,%r8,8), %r14
	movq	(%rbx,%r8,8), %r11
	movq	%rbp, %rax
	xorl	%edx, %edx
	movq	%r11, %r9
	addq	%r14, %rax
	adcq	$0, %rdx
	subq	%rbp, %r9
	xorl	%edi, %edi
	subq	%r14, %r9
	cmpq	%rax, %r11
	movq	%rdi, %r14
	sbbq	%rdx, %r14
	movq	%r9, (%rbx,%r8,8)
	setc	%bpl
	addq	$1, %r8
	movzbl	%bpl, %ebp
	cmpq	%r8, %r10
	jne	.L2236
	cmpq	%rax, %r11
	movq	%r12, %rbp
	movq	%r10, %rcx
	movq	72(%rsp), %r12
	sbbq	%rdx, %rdi
	movq	64(%rsp), %r10
	jc	.L2221
.L2237:
	cmpq	$2, %rbp
	jbe	.L2288
	movq	8(%rsp), %rdx
	leaq	(%rcx,%rbp), %rax
	salq	$4, %rax
	subq	%rax, %rdx
	cmpq	$16, %rdx
	jne	.L2230
.L2288:
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2239:
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	movq	%rax, %rdx
	addq	$1, %rax
	cmpq	%rdx, %rbp
	jne	.L2239
	.p2align 4,,10
	.p2align 3
.L2240:
	movq	16(%rsp), %rax
	cmpq	%rcx, %rax
	jb	.L2244
	jmp	.L2243
	.p2align 4,,10
	.p2align 3
.L2402:
	addq	$1, %rax
	cmpq	%rax, %rcx
	je	.L2243
.L2244:
	cmpq	$0, (%rbx,%rax,8)
	je	.L2402
.L2221:
	movl	$-1, %esi
.L2203:
	addq	$104, %rsp
	movl	%esi, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L2230:
	movq	16(%rsp), %rdx
	leaq	8(%r13,%rax), %rsi
	xorl	%eax, %eax
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L2241:
	movdqu	(%rsi,%rax), %xmm1
	movups	%xmm1, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L2241
	movq	16(%rsp), %rdi
	movq	%rdi, %rax
	andq	$-2, %rax
	andl	$1, %edi
	je	.L2240
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	jmp	.L2240
	.p2align 4,,10
	.p2align 3
.L2399:
	cmpq	%rdx, %rcx
	jb	.L2216
	movq	8(%rsp), %rax
	movq	%r10, 64(%rsp)
	movq	%rbp, %rdx
	movq	%r12, %r8
	subq	$8, %rsp
	movq	%r13, %rcx
	pushq	40(%rsp)
	movq	56(%rsp), %r9
	leaq	(%r10,%rax), %rdi
	call	bz_2n
	movl	%eax, %esi
	popq	%rax
	popq	%rdx
	testl	%esi, %esi
	movq	64(%rsp), %r10
	jne	.L2203
.L2243:
	movq	%rbp, %rdi
	movq	%r10, 64(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	cmpq	$32, %rbp
	movq	64(%rsp), %r10
	jbe	.L2223
	testq	%rax, %rax
	je	.L2221
.L2223:
	movq	32(%rsp), %rdi
	movq	%r10, 64(%rsp)
	cmpq	%rax, %rdi
	jb	.L2206
	movq	40(%rsp), %r8
	movq	56(%rsp), %rdx
	movq	%rdi, %r9
	movq	%r15, %rsi
	movq	%rbp, %rcx
	movq	%r13, %rdi
	call	kru_mp52_mul@PLT
	movl	%eax, %esi
	testl	%eax, %eax
	jne	.L2203
	leaq	(%rbp,%rbp), %rcx
	movq	64(%rsp), %r10
	leaq	-1(%rcx), %rdi
	leaq	1(%rcx), %rdx
	cmpq	$-3, %rdi
	ja	.L2289
	leaq	(%rcx,%rbp), %rax
	movq	%rdx, %r8
	pxor	%xmm0, %xmm0
	salq	$4, %rax
	shrq	%r8
	salq	$4, %r8
	leaq	8(%r13,%rax), %rax
	leaq	(%r8,%rax), %r9
	andl	$16, %r8d
	je	.L2246
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rax, %r9
	je	.L2387
	.p2align 4,,10
	.p2align 3
.L2246:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %r9
	jne	.L2246
.L2387:
	movq	%rdx, %rax
	andq	$-2, %rax
.L2245:
	movq	$0, (%rbx,%rax,8)
	testq	%rbp, %rbp
	je	.L2248
	leaq	-1(%rbp), %rax
	cmpq	$2, %rax
	jbe	.L2290
	leaq	(%rcx,%rbp), %rax
	leaq	8(%r10), %r8
	salq	$4, %rax
	leaq	8(%r13,%rax), %rdx
	xorl	%eax, %eax
	cmpq	%r8, %rdx
	jne	.L2403
	.p2align 4,,10
	.p2align 3
.L2255:
	movq	(%r10,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbp
	jne	.L2255
	cmpq	$2, %rbp
	ja	.L2253
	.p2align 4,,10
	.p2align 3
.L2248:
	movq	8(%rsp), %r8
	xorl	%eax, %eax
	addq	%rbx, %r8
	.p2align 4,,10
	.p2align 3
.L2258:
	movq	(%r12,%rax,8), %rdx
	movq	%rdx, (%r8,%rax,8)
	movq	%rax, %rdx
	addq	$1, %rax
	cmpq	%rdx, %rbp
	jne	.L2258
	testq	%rcx, %rcx
	je	.L2292
	.p2align 4,,10
	.p2align 3
.L2262:
	movq	%rdi, %r14
	movq	56(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%r8d, %r8d
	movl	%esi, %r9d
	.p2align 4,,10
	.p2align 3
.L2265:
	movq	(%rbx,%r8,8), %rsi
	movq	(%rdi,%r8,8), %r10
	movq	%rsi, %rdx
	subq	%rax, %rdx
	subq	%r10, %rdx
	movq	%rdx, (%rbx,%r8,8)
	xorl	%edx, %edx
	addq	%r10, %rax
	adcq	$0, %rdx
	xorl	%r11d, %r11d
	cmpq	%rax, %rsi
	movq	%r11, %rsi
	sbbq	%rdx, %rsi
	setc	%al
	addq	$1, %r8
	movzbl	%al, %eax
	cmpq	%r8, %rcx
	jne	.L2265
	movq	%r14, %rdi
	movl	%r9d, %esi
.L2263:
	movq	24(%rsp), %r9
	addq	%rbx, %r9
	movq	(%r9), %rdx
	subq	%rax, %rdx
	movq	%rdx, (%r9)
	je	.L2266
	testq	%rbp, %rbp
	je	.L2404
	movl	$4, %r8d
	movq	%rdi, %r11
	movl	%esi, %r10d
.L2267:
	movq	%r13, %rdx
	jmp	.L2270
	.p2align 4,,10
	.p2align 3
.L2406:
	addq	$8, %rdx
	cmpq	%r12, %rdx
	je	.L2405
.L2270:
	movq	(%rdx), %rax
	leaq	-1(%rax), %rsi
	movq	%rsi, (%rdx)
	testq	%rax, %rax
	je	.L2406
	xorl	%edx, %edx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2271:
	movq	(%r15,%rax,8), %rsi
	xorl	%edi, %edi
	addq	(%rbx,%rax,8), %rsi
	adcq	$0, %rdi
	addq	%rdx, %rsi
	adcq	$0, %rdi
	movq	%rsi, (%rbx,%rax,8)
	addq	$1, %rax
	movq	%rdi, %rdx
	cmpq	%rax, %rcx
	jne	.L2271
	addq	%rdi, (%r9)
	je	.L2407
	subl	$1, %r8d
	jne	.L2267
	movl	$-1, %esi
	jmp	.L2203
	.p2align 4,,10
	.p2align 3
.L2403:
	movq	%rbp, %r8
	shrq	%r8
	salq	$4, %r8
	.p2align 4,,10
	.p2align 3
.L2251:
	movdqu	(%r10,%rax), %xmm4
	movups	%xmm4, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%r8, %rax
	jne	.L2251
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L2253
	movq	(%r10,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
.L2253:
	movq	24(%rsp), %r11
	movq	8(%rsp), %rdx
	movq	%rbp, %rax
	salq	$5, %rax
	addq	%r11, %rdx
	movq	48(%rsp), %r11
	addq	%rdx, %rax
	movq	%rax, %rdx
	subq	%r11, %rdx
	cmpq	$-8, %rdx
	je	.L2248
	movq	16(%rsp), %rdx
	leaq	8(%r13,%rax), %r8
	xorl	%eax, %eax
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L2260:
	movdqu	(%r12,%rax), %xmm3
	movups	%xmm3, (%r8,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L2260
	movq	16(%rsp), %rdx
	movq	%rdx, %rax
	andq	$-2, %rax
	andl	$1, %edx
	je	.L2262
	movq	8(%rsp), %rdx
	movq	(%r12,%rax,8), %r8
	addq	%rbx, %rdx
	movq	%r8, (%rdx,%rax,8)
	jmp	.L2262
.L2290:
	xorl	%eax, %eax
	jmp	.L2255
	.p2align 4,,10
	.p2align 3
.L2405:
	xorl	%edx, %edx
	jmp	.L2271
	.p2align 4,,10
	.p2align 3
.L2401:
	movq	8(%rsp), %rax
	leaq	0(,%rcx,8), %rsi
	leaq	(%r10,%rax), %rdi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2232:
	movdqu	(%rdi,%rax), %xmm2
	movups	%xmm2, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rsi, %rax
	jne	.L2232
	jmp	.L2233
.L2398:
	movq	$0, (%r9)
	jmp	.L2211
.L2400:
	xorl	%edi, %edi
	movq	%r10, 64(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	movq	64(%rsp), %r10
	movq	%r15, %rsi
	jmp	.L2227
.L2287:
	xorl	%eax, %eax
	jmp	.L2224
.L2407:
	movq	%r11, %rdi
	movl	%r10d, %esi
.L2266:
	movq	%rdi, %rax
	jmp	.L2273
	.p2align 4,,10
	.p2align 3
.L2275:
	movq	(%rbx,%rax,8), %rdx
	subq	$1, %rax
	movq	8(%r15,%rax,8), %r8
	cmpq	%r8, %rdx
	jne	.L2408
.L2273:
	cmpq	$-1, %rax
	jne	.L2275
	jmp	.L2221
.L2206:
	movl	$-4, %esi
	jmp	.L2203
.L2408:
	cmpq	%rdx, %r8
	jb	.L2221
	testq	%rbp, %rbp
	je	.L2203
	leaq	-1(%rbp), %rax
	cmpq	$2, %rax
	jbe	.L2295
	movq	80(%rsp), %r11
	leaq	8(%r13), %rdx
	xorl	%eax, %eax
	movq	%r11, %r8
	cmpq	%rdx, %r11
	jne	.L2409
	.p2align 4,,10
	.p2align 3
.L2279:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%r8,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbp
	jne	.L2279
	cmpq	$2, %rdi
	ja	.L2281
.L2282:
	movq	88(%rsp), %rdi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2285:
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%rdi,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L2285
	jmp	.L2203
.L2409:
	movq	%rbp, %rdx
	movq	%r11, %rdi
	shrq	%rdx
	salq	$4, %rdx
.L2277:
	movdqu	0(%r13,%rax), %xmm6
	movups	%xmm6, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L2277
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L2281
	movq	0(%r13,%rax,8), %rdx
	movq	80(%rsp), %rdi
	movq	%rdx, (%rdi,%rax,8)
.L2281:
	addq	%rcx, %rbp
	movq	88(%rsp), %rdi
	salq	$4, %rbp
	leaq	16(%r13,%rbp), %rax
	cmpq	%rax, %rdi
	je	.L2282
	leaq	8(%r13,%rbp), %rdx
	salq	$3, %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2283:
	movdqu	(%rdx,%rax), %xmm5
	movups	%xmm5, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	jne	.L2283
	jmp	.L2203
.L2292:
	xorl	%eax, %eax
	jmp	.L2263
.L2289:
	xorl	%eax, %eax
	jmp	.L2245
.L2295:
	movq	80(%rsp), %r8
	xorl	%eax, %eax
	jmp	.L2279
.L2404:
	movl	$4, %eax
.L2268:
	movq	%rdx, (%r9)
	subl	$1, %eax
	jne	.L2268
	jmp	.L2221
	.size	bz_3n, .-bz_3n
	.p2align 4
	.globl	kru_big53_sdivrem
	.type	kru_big53_sdivrem, @function
kru_big53_sdivrem:
	endbr64
	pushq	%r15
	movl	%edx, %r15d
	movq	%rcx, %rdx
	movq	%r8, %rcx
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$24, %rsp
	movq	96(%rsp), %r14
	movq	120(%rsp), %r12
	movl	%r9d, 12(%rsp)
	movq	80(%rsp), %r8
	movq	88(%rsp), %rbx
	testq	%r14, %r14
	movq	104(%rsp), %r13
	movq	112(%rsp), %rbp
	sete	%r9b
	testq	%r12, %r12
	sete	%al
	orb	%r9b, %al
	jne	.L2493
	cmpq	%r12, %r14
	je	.L2493
	leal	1(%r15), %eax
	cmpl	$1, %eax
	jbe	.L2494
	cmpl	$1, %r15d
	jne	.L2493
.L2494:
	movl	12(%rsp), %r11d
	leal	1(%r11), %eax
	cmpl	$1, %eax
	jbe	.L2495
	cmpl	$1, %r11d
	jne	.L2493
.L2495:
	movl	$-2, %eax
	cmpq	$-5, %r14
	ja	.L2410
	leaq	4(%r14), %r10
	cmpq	$-5, %r12
	ja	.L2410
	leaq	4(%r12), %r9
	cmpq	%r9, %r14
	jnb	.L2496
	cmpq	%r10, %r12
	jb	.L2410
.L2496:
	movq	%rsi, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2410
	testq	%rsi, %rsi
	je	.L2497
	testq	%rdi, %rdi
	je	.L2410
.L2497:
	leaq	0(,%rsi,8), %rax
	addq	%rdi, %rax
	jc	.L2472
	cmpq	%rax, %r14
	jnb	.L2498
	cmpq	%r10, %rdi
	jb	.L2472
.L2498:
	cmpq	%rax, %r12
	setb	%r11b
	cmpq	%r9, %rdi
	setb	%al
	testb	%al, %r11b
	jne	.L2472
	movq	%rcx, %rax
	shrq	$61, %rax
	jne	.L2472
	testq	%rcx, %rcx
	je	.L2499
	movl	$-1, %eax
	testq	%rdx, %rdx
	je	.L2410
.L2499:
	leaq	0(,%rcx,8), %rax
	addq	%rdx, %rax
	jc	.L2472
	cmpq	%rax, %r14
	jnb	.L2500
	cmpq	%r10, %rdx
	jb	.L2472
.L2500:
	cmpq	%rax, %r12
	jnb	.L2501
	cmpq	%r9, %rdx
	jb	.L2472
.L2501:
	movq	%rsi, %rax
	testq	%rsi, %rsi
	jne	.L2424
	jmp	.L2425
	.p2align 4,,10
	.p2align 3
.L2426:
	subq	$1, %rax
	je	.L2425
.L2424:
	cmpq	$0, -8(%rdi,%rax,8)
	je	.L2426
	testl	%r15d, %r15d
	sete	%al
.L2428:
	testb	%al, %al
	jne	.L2493
	movq	%rcx, %rax
	testq	%rcx, %rcx
	jne	.L2429
	jmp	.L2430
	.p2align 4,,10
	.p2align 3
.L2431:
	subq	$1, %rax
	je	.L2430
.L2429:
	cmpq	$0, -8(%rdx,%rax,8)
	je	.L2431
	movl	12(%rsp), %eax
	testl	%eax, %eax
	sete	%al
.L2433:
	testb	%al, %al
	jne	.L2493
	movq	%rbx, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2410
	testq	%rbx, %rbx
	je	.L2502
	testq	%r8, %r8
	je	.L2410
.L2502:
	leaq	0(,%rbx,8), %rax
	addq	%r8, %rax
	jc	.L2472
	cmpq	%rax, %r14
	jnb	.L2503
	cmpq	%r10, %r8
	jb	.L2489
.L2503:
	cmpq	%rax, %r12
	jnb	.L2504
	cmpq	%r9, %r8
	jb	.L2489
.L2504:
	movq	%rbp, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2410
	testq	%rbp, %rbp
	je	.L2505
	testq	%r13, %r13
	je	.L2410
.L2505:
	leaq	0(,%rbp,8), %rax
	addq	%r13, %rax
	jc	.L2472
	cmpq	%rax, %r14
	jnb	.L2506
	cmpq	%r10, %r13
	jb	.L2489
.L2506:
	cmpq	%rax, %r12
	jnb	.L2507
	cmpq	%r9, %r13
	jb	.L2489
.L2507:
	movq	136(%rsp), %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2410
	cmpq	$0, 136(%rsp)
	je	.L2508
	cmpq	$0, 128(%rsp)
	je	.L2410
.L2508:
	movq	136(%rsp), %rax
	salq	$3, %rax
	addq	128(%rsp), %rax
	jc	.L2472
	cmpq	%rax, %r14
	jnb	.L2509
	cmpq	%r10, 128(%rsp)
	jb	.L2489
.L2509:
	cmpq	%rax, %r12
	jnb	.L2510
	cmpq	%r9, 128(%rsp)
	jb	.L2489
.L2510:
	pushq	136(%rsp)
	movq	%rbx, %r9
	pushq	136(%rsp)
	pushq	%rbp
	pushq	%r13
	movq	%r8, 112(%rsp)
	call	kru_big53_udivrem@PLT
	addq	$32, %rsp
	testl	%eax, %eax
	jne	.L2410
	testq	%rbx, %rbx
	movq	80(%rsp), %r8
	jne	.L2449
	jmp	.L2490
	.p2align 4,,10
	.p2align 3
.L2451:
	subq	$1, %rbx
	je	.L2490
.L2449:
	cmpq	$0, -8(%r8,%rbx,8)
	je	.L2451
	movl	12(%rsp), %edx
	imull	%r15d, %edx
.L2450:
	movl	%edx, (%r14)
	testq	%rbp, %rbp
	jne	.L2453
	jmp	.L2491
	.p2align 4,,10
	.p2align 3
.L2455:
	subq	$1, %rbp
	je	.L2491
.L2453:
	cmpq	$0, -8(%r13,%rbp,8)
	je	.L2455
	movl	%r15d, (%r12)
.L2589:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L2493:
	movl	$-5, %eax
.L2410:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L2472:
	addq	$24, %rsp
	movl	$-1, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L2425:
	testl	%r15d, %r15d
	setne	%al
	jmp	.L2428
	.p2align 4,,10
	.p2align 3
.L2430:
	movl	12(%rsp), %r11d
	testl	%r11d, %r11d
	setne	%al
	jmp	.L2433
	.p2align 4,,10
	.p2align 3
.L2491:
	xorl	%r15d, %r15d
	movl	%r15d, (%r12)
	jmp	.L2589
	.p2align 4,,10
	.p2align 3
.L2490:
	xorl	%edx, %edx
	jmp	.L2450
.L2489:
	movl	$-2, %eax
	jmp	.L2410
	.size	kru_big53_sdivrem, .-kru_big53_sdivrem
	.p2align 4
	.globl	kru_big53_udivrem_compact
	.type	kru_big53_udivrem_compact, @function
kru_big53_udivrem_compact:
	endbr64
	subq	$16, %rsp
	pushq	$1
	pushq	56(%rsp)
	pushq	56(%rsp)
	pushq	56(%rsp)
	pushq	56(%rsp)
	call	kru_big53_udivrem_impl
	addq	$56, %rsp
	ret
	.size	kru_big53_udivrem_compact, .-kru_big53_udivrem_compact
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
	.align 16
.LC4:
	.long	0
	.long	1
	.long	-1
	.long	2
	.section	.rodata.cst8,"aM",@progbits,8
	.align 8
.LC5:
	.long	-2
	.long	3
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
.section .note.GNU-stack,"",@progbits
