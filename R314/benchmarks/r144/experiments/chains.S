	.file	"kru_bigint53.c"
	.text
	.p2align 4
	.type	eval4pm, @function
eval4pm:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	movl	%ecx, %r13d
	pushq	%r12
	movl	%r13d, %eax
	movq	%rsi, %r12
	movq	%rdx, %rsi
	pushq	%rbp
	imull	%r13d, %eax
	movl	%r8d, %edx
	movq	%r12, %rbp
	pushq	%rbx
	subq	$120, %rsp
	movl	%r8d, 64(%rsp)
	movl	%eax, %r8d
	movl	%r13d, %eax
	movq	192(%rsp), %rbx
	imull	%r8d, %eax
	cmpq	%r12, %rsi
	movq	%rdi, (%rsp)
	movq	184(%rsp), %rdi
	movq	%r9, 32(%rsp)
	cmovbe	%rsi, %rbp
	movl	%eax, 48(%rsp)
	leaq	(%rsi,%rsi), %rax
	movq	%rax, 8(%rsp)
	testl	%edx, %edx
	je	.L53
	testq	%rbp, %rbp
	je	.L37
	movq	%rax, %rcx
	movq	(%rsp), %rax
	movl	%r8d, 100(%rsp)
	leaq	0(,%rsi,8), %r9
	cmpq	%rbp, 176(%rsp)
	movq	%r9, 104(%rsp)
	cmovbe	176(%rsp), %rbp
	addq	%r9, %rax
	xorl	%r14d, %r14d
	xorl	%r15d, %r15d
	movq	%rax, 56(%rsp)
	movl	48(%rsp), %eax
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
	movq	%rbp, 40(%rsp)
	xorl	%ebp, %ebp
	movq	%rax, 72(%rsp)
	movl	%r8d, %eax
	movq	%rax, 80(%rsp)
	movl	%r13d, %eax
	movq	%rax, 88(%rsp)
.L21:
	movq	(%rsp), %rax
	addq	(%rax,%rbp,8), %r10
	adcq	$0, %r11
	cmpq	%rsi, %rbp
	jnb	.L17
	movq	$0, 16(%rsp)
	leaq	(%rsi,%rbp), %r8
	movq	$0, 24(%rsp)
	cmpq	%r12, %r8
	jnb	.L18
	movq	56(%rsp), %r9
	movq	88(%rsp), %rax
	mulq	(%r9,%rbp,8)
	movq	%rax, 16(%rsp)
	movq	%rdx, 24(%rsp)
.L18:
	cmpq	%r12, %rcx
	jnb	.L19
	movq	(%rsp), %r9
	movq	80(%rsp), %rax
	mulq	(%r9,%rcx,8)
	addq	%rax, %r10
	adcq	%rdx, %r11
.L19:
	movq	8(%rsp), %rax
	addq	%rax, %r8
	cmpq	%r12, %r8
	jnb	.L50
	movq	56(%rsp), %r9
	movq	72(%rsp), %rax
	mulq	(%r9,%rcx,8)
	addq	%rax, %r14
	adcq	%rdx, %r15
.L50:
	addq	16(%rsp), %r14
	adcq	24(%rsp), %r15
.L17:
	movq	40(%rsp), %rax
	movq	%r10, (%rdi,%rbp,8)
	addq	$1, %rcx
	movq	%r11, %r10
	movq	%r14, (%rbx,%rbp,8)
	addq	$1, %rbp
	movq	%r15, %r14
	xorl	%r11d, %r11d
	xorl	%r15d, %r15d
	cmpq	%rax, %rbp
	jb	.L21
	movl	100(%rsp), %r8d
	movq	104(%rsp), %r9
	cmpq	176(%rsp), %rbp
	jnb	.L28
.L16:
	movq	(%rsp), %rax
	movq	8(%rsp), %rcx
	addq	%r9, %rax
	addq	%rbp, %rcx
	movq	%rax, 8(%rsp)
	movl	48(%rsp), %eax
	movq	%r13, 48(%rsp)
	movq	%rax, 16(%rsp)
	movl	%r8d, %eax
	movq	%rax, 40(%rsp)
	.p2align 4,,10
	.p2align 3
.L27:
	cmpq	%rsi, %rbp
	jnb	.L23
	leaq	0(%rbp,%rsi), %rax
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	cmpq	%r12, %rax
	jnb	.L24
	movq	8(%rsp), %r9
	movq	48(%rsp), %rax
	mulq	(%r9,%rbp,8)
	movq	%rax, %r8
	movq	%rdx, %r9
.L24:
	cmpq	%r12, %rcx
	jnb	.L25
	movq	(%rsp), %r13
	movq	40(%rsp), %rax
	mulq	0(%r13,%rcx,8)
	addq	%rax, %r10
	adcq	%rdx, %r11
.L25:
	leaq	(%rsi,%rcx), %rax
	cmpq	%r12, %rax
	jnb	.L51
	movq	8(%rsp), %r13
	movq	16(%rsp), %rax
	mulq	0(%r13,%rcx,8)
	addq	%rax, %r14
	adcq	%rdx, %r15
.L51:
	addq	%r8, %r14
	adcq	%r9, %r15
.L23:
	movq	%r10, (%rdi,%rbp,8)
	addq	$1, %rcx
	movq	%r11, %r10
	xorl	%r11d, %r11d
	movq	%r14, (%rbx,%rbp,8)
	movq	%r15, %r14
	addq	$1, %rbp
	xorl	%r15d, %r15d
	cmpq	176(%rsp), %rbp
	jb	.L27
.L28:
	movq	176(%rsp), %rax
	jmp	.L29
	.p2align 4,,10
	.p2align 3
.L32:
	movq	(%rdi,%rax,8), %rdx
	movq	(%rbx,%rax,8), %rcx
	cmpq	%rcx, %rdx
	jne	.L54
.L29:
	subq	$1, %rax
	jnb	.L32
.L30:
	movq	%rdi, %rsi
	movq	176(%rsp), %rcx
	movq	32(%rsp), %rdi
	movq	%rbx, %rdx
	call	kru_sub144
.L9:
	addq	$120, %rsp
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
.L37:
	xorl	%r14d, %r14d
	xorl	%r15d, %r15d
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
	leaq	0(,%rsi,8), %r9
	jmp	.L16
	.p2align 4,,10
	.p2align 3
.L53:
	testq	%rbp, %rbp
	je	.L34
	movq	%rax, %rdi
	movq	(%rsp), %rax
	movl	%r13d, %r15d
	movq	%rbp, %r11
	leaq	0(,%rsi,8), %r9
	cmpq	%rbp, 176(%rsp)
	movl	%r8d, 72(%rsp)
	leaq	(%rax,%r9), %r14
	movl	48(%rsp), %eax
	movq	%r15, 40(%rsp)
	cmovbe	176(%rsp), %r11
	xorl	%ebp, %ebp
	xorl	%ecx, %ecx
	xorl	%ebx, %ebx
	movq	%rax, 56(%rsp)
	movl	%r8d, %eax
	movq	%rax, 64(%rsp)
	movq	%r14, 16(%rsp)
	movq	%r11, %r14
.L8:
	movq	(%rsp), %rax
	addq	(%rax,%rbp,8), %rcx
	adcq	$0, %rbx
	cmpq	%rsi, %rbp
	jnb	.L4
	leaq	(%rsi,%rbp), %r15
	cmpq	%r12, %r15
	jb	.L5
	cmpq	%r12, %rdi
	jnb	.L7
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
.L6:
	movq	(%rsp), %r8
	movq	64(%rsp), %rax
	mulq	(%r8,%rdi,8)
	addq	%rax, %rcx
	adcq	%rdx, %rbx
.L48:
	addq	%r10, %rcx
	adcq	%r11, %rbx
.L7:
	movq	8(%rsp), %rax
	addq	%rax, %r15
	cmpq	%r12, %r15
	jnb	.L4
	movq	16(%rsp), %r15
	movq	56(%rsp), %rax
	mulq	(%r15,%rdi,8)
	addq	%rax, %rcx
	adcq	%rdx, %rbx
.L4:
	movq	32(%rsp), %rax
	addq	$1, %rdi
	movq	%rcx, (%rax,%rbp,8)
	addq	$1, %rbp
	movq	%rbx, %rcx
	xorl	%ebx, %ebx
	cmpq	%r14, %rbp
	jb	.L8
	movl	72(%rsp), %r8d
	cmpq	176(%rsp), %rbp
	jnb	.L9
.L3:
	movq	(%rsp), %rdx
	movl	48(%rsp), %r14d
	movl	%r8d, %r15d
	movq	%r13, 16(%rsp)
	movq	8(%rsp), %rax
	movq	%r15, 40(%rsp)
	leaq	(%rdx,%r9), %r11
	movq	32(%rsp), %r9
	movq	%r14, 32(%rsp)
	leaq	0(%rbp,%rax), %rdi
	movq	176(%rsp), %r14
	movq	%r11, %r13
	jmp	.L14
	.p2align 4,,10
	.p2align 3
.L55:
	cmpq	%r12, %rdi
	jnb	.L13
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
.L12:
	movq	(%rsp), %r15
	movq	40(%rsp), %rax
	mulq	(%r15,%rdi,8)
	addq	%rax, %rcx
	adcq	%rdx, %rbx
.L49:
	addq	%r10, %rcx
	adcq	%r11, %rbx
.L13:
	movq	8(%rsp), %rax
	addq	%rax, %r8
	cmpq	%r12, %r8
	jnb	.L10
	movq	32(%rsp), %rax
	mulq	0(%r13,%rdi,8)
	addq	%rax, %rcx
	adcq	%rdx, %rbx
.L10:
	movq	%rcx, (%r9,%rbp,8)
	addq	$1, %rbp
	movq	%rbx, %rcx
	addq	$1, %rdi
	xorl	%ebx, %ebx
	cmpq	%r14, %rbp
	jnb	.L9
.L14:
	cmpq	%rsi, %rbp
	jnb	.L10
	leaq	0(%rbp,%rsi), %r8
	cmpq	%r12, %r8
	jnb	.L55
	movq	16(%rsp), %rax
	mulq	0(%r13,%rbp,8)
	movq	%rax, %r10
	movq	%rdx, %r11
	cmpq	%r12, %rdi
	jb	.L12
	jmp	.L49
	.p2align 4,,10
	.p2align 3
.L54:
	cmpq	%rdx, %rcx
	jb	.L30
	movq	176(%rsp), %rcx
	movq	%rdi, %rdx
	movq	32(%rsp), %rdi
	movq	%rbx, %rsi
	call	kru_sub144
	movl	64(%rsp), %eax
	addq	$120, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L34:
	xorl	%ecx, %ecx
	xorl	%ebx, %ebx
	leaq	0(,%rsi,8), %r9
	jmp	.L3
	.p2align 4,,10
	.p2align 3
.L5:
	movq	16(%rsp), %r11
	movq	40(%rsp), %rax
	mulq	(%r11,%rbp,8)
	movq	%rax, %r10
	movq	%rdx, %r11
	cmpq	%r12, %rdi
	jb	.L6
	jmp	.L48
	.size	eval4pm, .-eval4pm
	.p2align 4
	.type	signed_divsmall, @function
signed_divsmall:
	xorl	%ecx, %ecx
	movq	%rdi, %rax
	rep bsfl	%edx, %ecx
	shrl	%cl, %edx
	testl	%ecx, %ecx
	jne	.L57
	leaq	0(,%rsi,8), %r9
.L60:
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
.L58:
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
	jne	.L58
	ret
	.p2align 4,,10
	.p2align 3
.L57:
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
.L59:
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
	jne	.L59
	cmpl	$1, %edx
	ja	.L60
	ret
	.size	signed_divsmall, .-signed_divsmall
	.p2align 4
	.type	difference, @function
difference:
	movq	%rsi, %rax
	movq	%rdi, %r10
	movq	%rdx, %rsi
	movq	%r8, %rdi
	cmpq	%rcx, %rax
	je	.L66
	testq	%rcx, %rcx
	je	.L94
	pushq	%rbp
	pushq	%rbx
	cmpl	$-1, %r9d
	je	.L95
	xorl	%edx, %edx
	testq	%rax, %rax
	je	.L79
	cmpq	%rcx, %rax
	cmova	%rcx, %rax
	movq	%rax, %rbp
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L77:
	movq	(%rsi,%rax,8), %r9
	movq	(%r10,%rax,8), %r8
	movq	%r9, %r11
	subq	%r8, %r11
	movq	%r11, %rbx
	subq	%rdx, %rbx
	cmpq	%rdx, %r11
	setb	%dl
	cmpq	%r8, %r9
	movq	%rbx, (%rdi,%rax,8)
	setb	%r8b
	addq	$1, %rax
	orl	%r8d, %edx
	movzbl	%dl, %edx
	cmpq	%rbp, %rax
	jnb	.L91
	jmp	.L77
	.p2align 4,,10
	.p2align 3
.L79:
	movq	(%rsi,%rax,8), %r8
	movq	%r8, %r9
	subq	%rdx, %r9
	cmpq	%rdx, %r8
	setb	%dl
	movq	%r9, (%rdi,%rax,8)
	addq	$1, %rax
	movzbl	%dl, %edx
.L91:
	cmpq	%rcx, %rax
	jb	.L79
	popq	%rbx
	popq	%rbp
	ret
	.p2align 4,,10
	.p2align 3
.L95:
	testq	%rax, %rax
	je	.L81
	cmpq	%rcx, %rax
	cmova	%rcx, %rax
	xorl	%edx, %edx
	movq	%rax, %rbp
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L72:
	movq	(%r10,%rax,8), %r9
	movq	(%rsi,%rax,8), %r8
	movq	%r9, %r11
	subq	%r8, %r11
	movq	%r11, %rbx
	subq	%rdx, %rbx
	cmpq	%rdx, %r11
	setb	%dl
	cmpq	%r8, %r9
	movq	%rbx, (%rdi,%rax,8)
	setb	%r8b
	addq	$1, %rax
	orl	%r8d, %edx
	movzbl	%dl, %edx
	cmpq	%rbp, %rax
	jnb	.L93
	jmp	.L72
	.p2align 4,,10
	.p2align 3
.L74:
	movq	(%rsi,%rax,8), %r8
	movq	%r8, %r9
	negq	%r9
	movq	%r9, %r10
	subq	%rdx, %r10
	cmpq	%rdx, %r9
	setb	%dl
	testq	%r8, %r8
	movq	%r10, (%rdi,%rax,8)
	setne	%r8b
	addq	$1, %rax
	orl	%r8d, %edx
	movzbl	%dl, %edx
.L93:
	cmpq	%rcx, %rax
	jb	.L74
	popq	%rbx
	popq	%rbp
	ret
	.p2align 4,,10
	.p2align 3
.L66:
	movq	%rax, %rcx
	cmpl	$-1, %r9d
	je	.L69
	movq	%r10, %rdx
	jmp	kru_sub144
	.p2align 4,,10
	.p2align 3
.L81:
	xorl	%edx, %edx
	jmp	.L74
	.p2align 4,,10
	.p2align 3
.L69:
	movq	%r10, %rsi
	jmp	kru_sub144
	.p2align 4,,10
	.p2align 3
.L94:
	ret
	.size	difference, .-difference
	.p2align 4
	.type	signed_divsmall.constprop.0, @function
signed_divsmall.constprop.0:
	movabsq	$-6148914691236517205, %r8
	leaq	(%rdi,%rsi,8), %r9
	xorl	%ecx, %ecx
	movl	$3, %esi
	.p2align 4,,10
	.p2align 3
.L97:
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
	jne	.L97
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
.L100:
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
	jne	.L100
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
.L103:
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
	jne	.L103
	ret
	.size	signed_divsmall.constprop.2, .-signed_divsmall.constprop.2
	.p2align 4
	.type	point_minus, @function
point_minus:
	pushq	%r14
	movq	%rsi, %r14
	pushq	%r13
	movq	%rcx, %r13
	movq	%r8, %rcx
	pushq	%r12
	movq	%r8, %r12
	pushq	%rbp
	movq	%rdx, %rbp
	movq	%r13, %rdx
	pushq	%rbx
	movq	%rdi, %rbx
	call	kru_sum144
	movq	%r12, %rax
	jmp	.L106
	.p2align 4,,10
	.p2align 3
.L109:
	movq	0(%rbp,%rax,8), %rcx
	cmpq	%rcx, (%rbx,%rax,8)
	jne	.L125
.L106:
	subq	$1, %rax
	jnb	.L109
.L108:
	movq	%r12, %rcx
	movq	%rbp, %rdx
	movq	%rbx, %rsi
	movq	%rbx, %rdi
	call	kru_sub144
	popq	%rbx
	xorl	%eax, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
	.p2align 4,,10
	.p2align 3
.L125:
	jnb	.L108
	leaq	-1(%r12), %rax
	cmpq	$2, %rax
	jbe	.L116
	leaq	8(%rbp), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, %rbx
	jne	.L126
	.p2align 4,,10
	.p2align 3
.L113:
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r12
	jne	.L113
.L114:
	movq	%r12, %rcx
	movq	%r14, %rdx
	movq	%rbx, %rsi
	movq	%rbx, %rdi
	call	kru_sub144
	movq	%r12, %rcx
	movq	%r13, %rdx
	movq	%rbx, %rsi
	movq	%rbx, %rdi
	call	kru_sub144
	popq	%rbx
	movl	$1, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
	.p2align 4,,10
	.p2align 3
.L126:
	movq	%r12, %rdx
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L111:
	movdqu	0(%rbp,%rax), %xmm0
	movups	%xmm0, (%rbx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L111
	movq	%r12, %rax
	andq	$-2, %rax
	testb	$1, %r12b
	je	.L114
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	jmp	.L114
	.p2align 4,,10
	.p2align 3
.L116:
	xorl	%eax, %eax
	jmp	.L113
	.size	point_minus, .-point_minus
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
	movq	%rcx, %r12
	pushq	%rbp
	subq	%rax, %r12
	movq	%rdx, %rbp
	pushq	%rbx
	leaq	1(%r12), %rbx
	subq	$88, %rsp
	movq	%rcx, 32(%rsp)
	movq	%rax, %rcx
	movq	%rsi, 24(%rsp)
	movq	%rax, 8(%rsp)
	movq	%rbx, 16(%rsp)
	cmpq	$16, %rax
	jbe	.L212
	movq	%rdi, 40(%rsp)
	call	karatsuba_sum.part.0
	movq	40(%rsp), %r11
.L129:
	movq	8(%rsp), %rax
	movq	24(%rsp), %rbx
	movq	%r11, 56(%rsp)
	movq	%rax, %r13
	salq	$3, %rax
	salq	$4, %r13
	movq	%rax, 40(%rsp)
	leaq	(%rbx,%rax), %r10
	leaq	(%r11,%rax), %r14
	addq	%rbp, %r13
	cmpq	$16, %r12
	jbe	.L213
	movq	%r15, %r8
	movq	%r12, %rcx
	movq	%r10, %rsi
	movq	%r13, %rdx
	movq	%r14, %rdi
	movq	%r10, 48(%rsp)
	call	karatsuba_sum.part.0
	movq	16(%rsp), %rax
	movq	48(%rsp), %r10
	movq	56(%rsp), %r11
	salq	$3, %rax
	cmpq	%r12, 8(%rsp)
	leaq	(%r15,%rax), %r9
	leaq	-8(%rax), %rcx
	leaq	(%r9,%rax), %rbx
	leaq	(%r9,%rcx), %r8
	je	.L131
.L133:
	movq	8(%rsp), %rax
	movq	%r12, 48(%rsp)
	movq	%r8, 56(%rsp)
	movq	%r11, %r8
	movq	%rcx, %r11
	cmpq	%r12, %rax
	movq	%rax, %rdi
	cmova	%r12, %rdi
	movq	%r10, %r12
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %r10
	.p2align 4,,10
	.p2align 3
.L136:
	movq	(%r8,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	(%r14,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r15,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rdi, %rsi
	jb	.L136
	movq	%r10, %rbx
	movq	%r12, %r10
	movq	48(%rsp), %r12
	movq	56(%rsp), %r8
	movq	%r11, %rcx
	cmpq	%r12, %rsi
	jnb	.L139
	.p2align 4,,10
	.p2align 3
.L138:
	addq	(%r14,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r15,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r12
	jne	.L138
.L139:
	movq	24(%rsp), %r14
	movq	%rax, (%r15,%rcx)
	movq	%rdi, %r11
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
.L141:
	movq	(%r14,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	(%r10,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r9,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r11, %rsi
	jb	.L141
	movq	%rdi, %rbx
	cmpq	%r12, %rsi
	jnb	.L135
	.p2align 4,,10
	.p2align 3
.L143:
	addq	(%r10,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r12
	jne	.L143
.L135:
	movq	%rax, (%r8)
	movq	32(%rsp), %r14
	movq	16(%rsp), %rax
	andq	$-2, %r14
	leaq	(%rax,%rax), %r12
	cmpq	$16, %rax
	jbe	.L140
	movq	%rax, %r8
	movq	%rax, %rcx
	movq	%rbx, %rdx
	movq	%r9, %rsi
	salq	$4, %r8
	movq	%r15, %rdi
	addq	%rbx, %r8
	call	karatsuba_sum.part.0
.L146:
	xorl	%eax, %eax
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L147:
	movq	(%rbx,%rcx,8), %rdi
	movq	0(%rbp,%rcx,8), %rsi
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
	cmpq	%r14, %rcx
	jb	.L147
	cmpq	%r12, %r14
	jnb	.L162
	testq	%rax, %rax
	je	.L162
	.p2align 4,,10
	.p2align 3
.L148:
	movq	(%rbx,%r14,8), %rax
	leaq	-1(%rax), %rdx
	movq	%rdx, (%rbx,%r14,8)
	addq	$1, %r14
	testq	%rax, %rax
	jne	.L153
	cmpq	%r12, %r14
	jb	.L148
.L153:
	leaq	-2(%r12), %rcx
.L150:
	xorl	%eax, %eax
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L156:
	movq	(%rbx,%rsi,8), %r8
	movq	0(%r13,%rsi,8), %rdi
	xorl	%r9d, %r9d
	movq	%r8, %rdx
	subq	%rax, %rdx
	subq	%rdi, %rdx
	cmpq	%rdi, %r8
	sete	%r9b
	movq	%rdx, (%rbx,%rsi,8)
	andq	%r9, %rax
	cmpq	%rdi, %r8
	setb	%dil
	addq	$1, %rsi
	movzbl	%dil, %edi
	orq	%rdi, %rax
	cmpq	%rcx, %rsi
	jne	.L156
	cmpq	%r12, %rcx
	jnb	.L151
	testq	%rax, %rax
	je	.L151
	.p2align 4,,10
	.p2align 3
.L157:
	movq	(%rbx,%rcx,8), %rax
	leaq	-1(%rax), %rdx
	movq	%rdx, (%rbx,%rcx,8)
	addq	$1, %rcx
	testq	%rax, %rax
	jne	.L151
	cmpq	%r12, %rcx
	jb	.L157
.L151:
	movq	32(%rsp), %rcx
	movq	8(%rsp), %rax
	addq	%rcx, %rcx
	subq	%rax, %rcx
	movq	40(%rsp), %rax
	addq	%rax, %rbp
	cmpq	%r12, %rcx
	cmovbe	%rcx, %r12
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	testq	%r12, %r12
	je	.L127
	.p2align 4,,10
	.p2align 3
.L154:
	movq	(%rbx,%r8,8), %rsi
	xorl	%edi, %edi
	addq	0(%rbp,%r8,8), %rsi
	adcq	$0, %rdi
	addq	%rsi, %rax
	adcq	%rdi, %rdx
	movq	%rax, 0(%rbp,%r8,8)
	addq	$1, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r12, %r8
	jne	.L154
	cmpq	%rcx, %r12
	jnb	.L127
	movq	%rax, %rsi
	orq	%rdx, %rsi
	je	.L127
	.p2align 4,,10
	.p2align 3
.L159:
	addq	0(%rbp,%r12,8), %rax
	adcq	$0, %rdx
	movq	%rax, 0(%rbp,%r12,8)
	addq	$1, %r12
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L127
	cmpq	%rcx, %r12
	jb	.L159
.L127:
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
.L212:
	movq	%rdi, 40(%rsp)
	call	kru_base140
	movq	40(%rsp), %r11
	jmp	.L129
	.p2align 4,,10
	.p2align 3
.L213:
	movq	%r12, %rcx
	movq	%r10, %rsi
	movq	%r13, %rdx
	movq	%r14, %rdi
	movq	%r10, 48(%rsp)
	call	kru_base140
	movq	16(%rsp), %rax
	movq	48(%rsp), %r10
	movq	56(%rsp), %r11
	salq	$3, %rax
	cmpq	%r12, 8(%rsp)
	leaq	(%r15,%rax), %r9
	leaq	-8(%rax), %rcx
	leaq	(%r9,%rax), %rbx
	leaq	(%r9,%rcx), %r8
	je	.L131
	testq	%r12, %r12
	jne	.L133
	movq	$0, (%r15)
	movq	32(%rsp), %r14
	movl	$2, %r12d
	movq	$0, (%r8)
	andq	$-2, %r14
.L140:
	movq	16(%rsp), %rcx
	movq	%rbx, %rdx
	movq	%r9, %rsi
	movq	%r15, %rdi
	call	kru_base140
	jmp	.L146
	.p2align 4,,10
	.p2align 3
.L131:
	leaq	(%r15,%rcx), %rax
	movq	%r11, %rsi
	movq	%r12, %rcx
	movq	%r14, %rdx
	movq	%r15, %rdi
	movq	%r8, 64(%rsp)
	movq	%r9, 72(%rsp)
	movq	%r10, 56(%rsp)
	movq	%rax, 48(%rsp)
	call	kru_sum144
	movq	48(%rsp), %rdi
	movq	72(%rsp), %r9
	movq	%r12, %rcx
	movq	24(%rsp), %rsi
	movq	56(%rsp), %rdx
	movq	%rax, (%rdi)
	movq	%r9, %rdi
	movq	%r9, 24(%rsp)
	call	kru_sum144
	movq	24(%rsp), %r9
	movq	64(%rsp), %r8
	jmp	.L135
.L162:
	movq	%r12, %rcx
	subq	$2, %rcx
	je	.L151
	jmp	.L150
	.size	karatsuba_sum.part.0, .-karatsuba_sum.part.0
	.p2align 4
	.type	karatsuba_diff, @function
karatsuba_diff:
	pushq	%r15
	movq	%rsi, %r11
	movq	%rdi, %r15
	movq	%rcx, %r10
	pushq	%r14
	pushq	%r13
	pushq	%r12
	movq	%rdx, %r12
	pushq	%rbp
	pushq	%rbx
	subq	$104, %rsp
	movq	%r8, 16(%rsp)
	cmpq	$16, %rcx
	jbe	.L302
	movq	%rcx, %r13
	movq	%rcx, %rax
	shrq	%r13
	subq	%r13, %rax
	leaq	(%rax,%rax), %rdi
	leaq	-1(%rax), %rdx
	movq	%rax, 8(%rsp)
	leaq	1(%rdi), %rbp
	movq	%rdi, 48(%rsp)
	movq	16(%rsp), %rdi
	leaq	0(,%rax,8), %rbx
	movq	%rdx, %rax
	addq	%rbx, %rdi
	addq	%rdi, %rbx
	movq	%rdi, 40(%rsp)
	leaq	(%rbx,%rbp,8), %rdi
	movq	%rdi, 24(%rsp)
	leaq	0(,%r13,8), %rdi
	movq	%rdi, 32(%rsp)
	leaq	(%r15,%rdi), %r14
	.p2align 4,,10
	.p2align 3
.L216:
	cmpq	$-1, %rax
	je	.L303
	movq	(%r14,%rax,8), %rcx
	cmpq	%r13, %rax
	jnb	.L217
	movq	(%r15,%rax,8), %rsi
	subq	$1, %rax
	cmpq	%rsi, %rcx
	je	.L216
	cmpq	%rcx, %rsi
	sbbl	%r9d, %r9d
	andl	$2, %r9d
	subl	$1, %r9d
	jmp	.L220
	.p2align 4,,10
	.p2align 3
.L217:
	subq	$1, %rax
	testq	%rcx, %rcx
	je	.L216
	movl	$1, %r9d
	jmp	.L220
	.p2align 4,,10
	.p2align 3
.L303:
	xorl	%r9d, %r9d
.L220:
	movq	32(%rsp), %rax
	addq	%r11, %rax
	.p2align 4,,10
	.p2align 3
.L222:
	cmpq	$-1, %rdx
	je	.L304
	movq	(%rax,%rdx,8), %rcx
	cmpq	%r13, %rdx
	jnb	.L223
	movq	(%r11,%rdx,8), %rsi
	subq	$1, %rdx
	cmpq	%rsi, %rcx
	je	.L222
	cmpq	%rcx, %rsi
	jb	.L248
	movl	%r9d, %edi
	movl	$-1, 56(%rsp)
	negl	%edi
	movl	%edi, 64(%rsp)
	jmp	.L226
	.p2align 4,,10
	.p2align 3
.L223:
	subq	$1, %rdx
	testq	%rcx, %rcx
	je	.L222
.L248:
	movl	%r9d, 64(%rsp)
	movl	$1, 56(%rsp)
.L226:
	movq	16(%rsp), %r8
	movq	8(%rsp), %rcx
	movq	%r14, %rdx
	movq	%r15, %rdi
	movq	%r13, %rsi
	movq	%r10, 88(%rsp)
	movq	%rax, 72(%rsp)
	movq	%r11, 80(%rsp)
	call	difference
	movq	80(%rsp), %r11
	movl	56(%rsp), %r9d
	movq	%r13, %rsi
	movq	40(%rsp), %r8
	movq	8(%rsp), %rcx
	movq	72(%rsp), %rdx
	movq	%r11, %rdi
	movq	%r11, 56(%rsp)
	call	difference
	movq	%r15, %rdi
	movq	24(%rsp), %r8
	movq	%r13, %r15
	movq	56(%rsp), %rsi
	movq	%r13, %rcx
	movq	%r12, %rdx
	salq	$4, %r15
	addq	%r12, %r15
	call	karatsuba_diff
	movq	24(%rsp), %r8
	movq	%r14, %rdi
	movq	%r15, %rdx
	movq	8(%rsp), %rcx
	movq	72(%rsp), %rsi
	call	karatsuba_diff
	movq	8(%rsp), %r14
	movq	24(%rsp), %r8
	movq	%rbx, %rdx
	movq	40(%rsp), %rsi
	movq	16(%rsp), %rdi
	movq	%r14, %rcx
	call	karatsuba_diff
	movq	%r14, %rax
	movq	88(%rsp), %r10
	movl	$1, %ecx
	salq	$4, %rax
	movq	$0, (%rbx,%rax)
	xorl	%eax, %eax
	cmpl	$1, 64(%rsp)
	jne	.L244
	.p2align 4,,10
	.p2align 3
.L229:
	leaq	-1(%rcx), %rdx
	subq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	sete	%dl
	addq	$1, %rax
	andq	%rdx, %rcx
	cmpq	%rbp, %rax
	jb	.L229
	jmp	.L244
	.p2align 4,,10
	.p2align 3
.L304:
	movq	16(%rsp), %r8
	movq	8(%rsp), %rcx
	movq	%r14, %rdx
	movq	%r15, %rdi
	movq	%r13, %rsi
	movq	%r10, 80(%rsp)
	movq	%r11, 72(%rsp)
	movq	%rax, 56(%rsp)
	call	difference
	movq	56(%rsp), %rax
	xorl	%r9d, %r9d
	movq	%r13, %rsi
	movq	72(%rsp), %r11
	movq	40(%rsp), %r8
	movq	8(%rsp), %rcx
	movq	%rax, %rdx
	movq	%rax, 64(%rsp)
	movq	%r11, %rdi
	movq	%r11, 56(%rsp)
	call	difference
	movq	%r15, %rdi
	movq	24(%rsp), %r8
	movq	%r13, %r15
	movq	56(%rsp), %rsi
	movq	%r13, %rcx
	movq	%r12, %rdx
	salq	$4, %r15
	addq	%r12, %r15
	call	karatsuba_diff
	movq	24(%rsp), %r8
	movq	%r14, %rdi
	movq	%r15, %rdx
	movq	8(%rsp), %rcx
	movq	64(%rsp), %rsi
	call	karatsuba_diff
	movq	8(%rsp), %r14
	movq	24(%rsp), %r8
	movq	%rbx, %rdx
	movq	40(%rsp), %rsi
	movq	16(%rsp), %rdi
	movq	%r14, %rcx
	call	karatsuba_diff
	movq	%r14, %rax
	movq	80(%rsp), %r10
	salq	$4, %rax
	movq	$0, (%rbx,%rax)
.L244:
	movq	%r10, %rcx
	andq	$-2, %rcx
	cmpq	%rbp, %rcx
	cmova	%rbp, %rcx
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	testq	%rcx, %rcx
	je	.L231
	.p2align 4,,10
	.p2align 3
.L230:
	movq	(%r12,%r8,8), %rsi
	xorl	%edi, %edi
	addq	(%rbx,%r8,8), %rsi
	adcq	$0, %rdi
	addq	%rsi, %rax
	adcq	%rdi, %rdx
	movq	%rax, (%rbx,%r8,8)
	addq	$1, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rcx, %r8
	jne	.L230
	movq	%rax, %rsi
	orq	%rdx, %rsi
	jne	.L300
	jmp	.L231
	.p2align 4,,10
	.p2align 3
.L305:
	addq	(%rbx,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%rbx,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L231
.L300:
	cmpq	%rbp, %rcx
	jb	.L305
.L231:
	movq	48(%rsp), %rax
	cmpq	%rbp, %rax
	movq	%rax, %rcx
	cmova	%rbp, %rcx
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	testq	%rcx, %rcx
	je	.L234
	.p2align 4,,10
	.p2align 3
.L233:
	movq	(%r15,%r8,8), %rsi
	xorl	%edi, %edi
	addq	(%rbx,%r8,8), %rsi
	adcq	$0, %rdi
	addq	%rsi, %rax
	adcq	%rdi, %rdx
	movq	%rax, (%rbx,%r8,8)
	addq	$1, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rcx, %r8
	jne	.L233
	cmpq	%rbp, %rcx
	jnb	.L234
	movq	%rax, %rsi
	orq	%rdx, %rsi
	je	.L234
	.p2align 4,,10
	.p2align 3
.L239:
	addq	(%rbx,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%rbx,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L234
	cmpq	%rbp, %rcx
	jb	.L239
.L234:
	movq	32(%rsp), %rax
	leaq	(%r10,%r10), %rcx
	subq	%r13, %rcx
	addq	%rax, %r12
	cmpq	%rbp, %rcx
	cmovbe	%rcx, %rbp
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	testq	%rbp, %rbp
	je	.L214
	.p2align 4,,10
	.p2align 3
.L237:
	movq	(%rbx,%r8,8), %rsi
	xorl	%edi, %edi
	addq	(%r12,%r8,8), %rsi
	adcq	$0, %rdi
	addq	%rsi, %rax
	adcq	%rdi, %rdx
	movq	%rax, (%r12,%r8,8)
	addq	$1, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %rbp
	jne	.L237
	movq	%rax, %rsi
	orq	%rdx, %rsi
	jne	.L301
	jmp	.L214
	.p2align 4,,10
	.p2align 3
.L306:
	addq	(%r12,%rbp,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r12,%rbp,8)
	addq	$1, %rbp
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L214
.L301:
	cmpq	%rcx, %rbp
	jb	.L306
.L214:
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
.L302:
	addq	$104, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	kru_base140
	.size	karatsuba_diff, .-karatsuba_diff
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
	subq	$232, %rsp
	movq	%rdx, 136(%rsp)
	movabsq	$-6148914691236517205, %rdx
	movq	%rax, 64(%rsp)
	mulq	%rdx
	movq	%rdi, 144(%rsp)
	movq	%rcx, (%rsp)
	shrq	%rdx
	movq	%rsi, 152(%rsp)
	leaq	2(%rdx), %rbp
	movq	%rdx, %rdi
	movq	%rdx, 8(%rsp)
	leaq	0(,%rbp,8), %rax
	leaq	(%rbp,%rbp), %r15
	leaq	(%r8,%rax), %r9
	leaq	(%r9,%rax), %r10
	leaq	(%r10,%rax), %r11
	leaq	(%r11,%rax), %rbx
	leaq	(%rbx,%rax), %r12
	movq	%rbx, 16(%rsp)
	leaq	(%r12,%rax), %rbx
	movq	%rbx, 104(%rsp)
	addq	%rax, %rbx
	movq	%rbx, 112(%rsp)
	addq	%rax, %rbx
	movq	%rbx, 80(%rsp)
	addq	%rax, %rbx
	movq	%rbx, 120(%rsp)
	addq	%rax, %rbx
	movq	%rbx, 128(%rsp)
	addq	%rax, %rbx
	leaq	(%rbx,%rax), %rdx
	movq	%rbx, 88(%rsp)
	movq	%rbp, %rbx
	salq	$4, %rbx
	movq	%rdx, 48(%rsp)
	addq	%rbx, %rdx
	movq	%rbx, 72(%rsp)
	leaq	(%rdx,%rbx), %r13
	movq	%rdx, 32(%rsp)
	leaq	0(%r13,%rbx), %rdx
	movq	%rdx, 96(%rsp)
	addq	%rbx, %rdx
	movq	%rdx, 56(%rsp)
	addq	%rbx, %rdx
	addq	%rdx, %rbx
	movq	%rdx, 40(%rsp)
	cmpq	%rdi, %rcx
	movq	%rdi, %rdx
	cmovbe	%rcx, %rdx
	movq	%rbx, 24(%rsp)
	xorl	%ecx, %ecx
	movq	%rbp, %rdi
	testq	%rdx, %rdx
	jne	.L532
.L411:
	movq	%rdi, %r8
	leaq	(%r14,%rcx,8), %rsi
	pxor	%xmm0, %xmm0
	shrq	%r8
	movq	%r8, %rbx
	salq	$4, %rbx
	leaq	(%rbx,%rsi), %r8
	andl	$16, %ebx
	je	.L316
	movups	%xmm0, (%rsi)
	addq	$16, %rsi
	cmpq	%rsi, %r8
	je	.L514
	.p2align 4,,10
	.p2align 3
.L316:
	movups	%xmm0, (%rsi)
	addq	$32, %rsi
	movups	%xmm0, -16(%rsi)
	cmpq	%rsi, %r8
	jne	.L316
.L514:
	testb	$1, %dil
	je	.L318
	andq	$-2, %rdi
	addq	%rdi, %rcx
.L315:
	movq	$0, (%r14,%rcx,8)
.L318:
	cmpq	$2, 64(%rsp)
	jbe	.L414
	movq	8(%rsp), %rdi
	movq	(%rsp), %rbx
	cmpq	%rbp, %rdi
	movq	%rdi, %rsi
	movq	144(%rsp), %rdi
	cmova	%rbp, %rsi
	subq	$16, %rax
	xorl	%ecx, %ecx
	movq	%rax, 160(%rsp)
	addq	%rax, %rdi
	.p2align 4,,10
	.p2align 3
.L325:
	movq	8(%rsp), %rax
	addq	%rcx, %rax
	cmpq	%rbx, %rax
	jnb	.L322
	movq	(%rdi,%rcx,8), %rax
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	cmpq	%rsi, %rcx
	jb	.L325
	cmpq	%rbp, %rcx
	jnb	.L330
	.p2align 4,,10
	.p2align 3
.L333:
	movq	8(%rsp), %rax
	leaq	1(%rcx), %rsi
	subq	%rcx, %rax
	cmpq	%rsi, %rbp
	jb	.L326
	cmpq	$-1, %rax
	je	.L326
	leaq	2(%rax), %rdi
	cmpq	%rsi, %rbp
	movl	$1, %eax
	cmovb	%rax, %rdi
	jmp	.L321
	.p2align 4,,10
	.p2align 3
.L414:
	subq	$16, %rax
	movl	$2, %edi
	xorl	%ecx, %ecx
	movq	%rax, 160(%rsp)
.L321:
	movq	%rdi, %rsi
	leaq	0(%rbp,%rcx), %rax
	pxor	%xmm0, %xmm0
	shrq	%rsi
	leaq	(%r14,%rax,8), %rax
	salq	$4, %rsi
	leaq	(%rsi,%rax), %r8
	andl	$16, %esi
	je	.L328
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%r8, %rax
	je	.L501
	.p2align 4,,10
	.p2align 3
.L328:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%r8, %rax
	jne	.L328
.L501:
	movq	%rdi, %rax
	andq	$-2, %rax
	addq	%rcx, %rax
	andl	$1, %edi
	je	.L332
	movq	$0, (%r9,%rax,8)
.L332:
	cmpq	$2, 64(%rsp)
	ja	.L330
	movq	72(%rsp), %rdi
	movl	$2, %esi
	xorl	%eax, %eax
	xorl	%r8d, %r8d
	subq	$32, %rdi
	movq	%rdi, 72(%rsp)
.L331:
	movq	%rsi, %rdi
	leaq	(%r15,%rax), %rcx
	pxor	%xmm0, %xmm0
	shrq	%rdi
	leaq	(%r14,%rcx,8), %rcx
	salq	$4, %rdi
	movq	%rdi, %rbx
	leaq	(%rdi,%rcx), %rdi
	andl	$16, %ebx
	je	.L341
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %rdi
	je	.L513
	.p2align 4,,10
	.p2align 3
.L341:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rcx, %rdi
	jne	.L341
.L513:
	testb	$1, %sil
	je	.L343
	andq	$-2, %rsi
	addq	%rsi, %rax
.L340:
	movq	$0, (%r10,%rax,8)
.L343:
	testq	%rdx, %rdx
	jne	.L346
	movq	%rbp, %rcx
.L410:
	movq	8(%rsp), %rax
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	leaq	6(%rax,%rax,2), %rax
	salq	$4, %rsi
	addq	%rdx, %rax
	leaq	(%r14,%rax,8), %rax
	leaq	(%rsi,%rax), %rdi
	andl	$16, %esi
	je	.L355
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rax, %rdi
	je	.L512
	.p2align 4,,10
	.p2align 3
.L355:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdi
	jne	.L355
.L512:
	testb	$1, %cl
	je	.L357
	andq	$-2, %rcx
	addq	%rcx, %rdx
.L354:
	movq	$0, (%r11,%rdx,8)
.L357:
	cmpq	$2, 64(%rsp)
	jbe	.L417
	movq	8(%rsp), %rax
	movq	160(%rsp), %rdi
	cmpq	%rbp, %rax
	movq	%rax, %rcx
	movq	152(%rsp), %rax
	cmova	%rbp, %rcx
	leaq	(%rax,%rdi), %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L364:
	movq	8(%rsp), %rbx
	leaq	(%rbx,%rax), %rdx
	movq	(%rsp), %rbx
	cmpq	%rbx, %rdx
	jnb	.L361
	movq	(%rsi,%rax,8), %rdx
	movq	16(%rsp), %rbx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L364
	cmpq	%rbp, %rax
	jnb	.L533
	.p2align 4,,10
	.p2align 3
.L371:
	movq	8(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L365
	cmpq	%rcx, %rbp
	jb	.L365
	addq	$2, %rdx
	movl	$1, %esi
	cmpq	%rcx, %rbp
	cmovnb	%rdx, %rsi
	jmp	.L360
	.p2align 4,,10
	.p2align 3
.L322:
	movq	$0, (%r9,%rcx,8)
	addq	$1, %rcx
	cmpq	%rsi, %rcx
	jb	.L325
	cmpq	%rbp, %rcx
	jb	.L333
.L330:
	leaq	-4(%r15), %r8
.L327:
	movq	8(%rsp), %rax
	movq	144(%rsp), %rdi
	movq	(%rsp), %rbx
	cmpq	%rbp, %rax
	movq	%rax, %rcx
	movq	72(%rsp), %rax
	cmova	%rbp, %rcx
	subq	$32, %rax
	movq	%rax, 72(%rsp)
	addq	%rax, %rdi
	xorl	%eax, %eax
.L339:
	leaq	(%r8,%rax), %rsi
	cmpq	%rbx, %rsi
	jnb	.L335
	movq	(%rdi,%rax,8), %rsi
	movq	%rsi, (%r10,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L339
	cmpq	%rbp, %rax
	jnb	.L346
.L345:
	movq	8(%rsp), %rcx
	leaq	1(%rax), %rsi
	subq	%rax, %rcx
	cmpq	%rsi, %rbp
	jb	.L340
	cmpq	$-1, %rcx
	je	.L340
	addq	$2, %rcx
	cmpq	%rsi, %rbp
	movl	$1, %esi
	cmovnb	%rcx, %rsi
	jmp	.L331
	.p2align 4,,10
	.p2align 3
.L361:
	movq	16(%rsp), %rbx
	movq	$0, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L364
	cmpq	%rbp, %rax
	jb	.L371
.L533:
	movq	8(%rsp), %rax
	leaq	0(,%rax,4), %rax
	movq	%rax, 168(%rsp)
.L366:
	movq	8(%rsp), %rax
	movq	152(%rsp), %rsi
	movq	(%rsp), %rbx
	cmpq	%rbp, %rax
	movq	%rax, %rcx
	movq	72(%rsp), %rax
	cmova	%rbp, %rcx
	addq	%rax, %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L375:
	leaq	(%r8,%rax), %rdx
	cmpq	%rbx, %rdx
	jnb	.L372
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L375
.L374:
	cmpq	%rbp, %rax
	jnb	.L379
	movq	8(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L376
	cmpq	%rcx, %rbp
	jb	.L376
	addq	$2, %rdx
	cmpq	%rcx, %rbp
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L369
	.p2align 4,,10
	.p2align 3
.L335:
	movq	$0, (%r10,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L339
	cmpq	%rbp, %rax
	jb	.L345
	jmp	.L343
	.p2align 4,,10
	.p2align 3
.L417:
	xorl	%eax, %eax
	movl	$2, %esi
.L360:
	movq	8(%rsp), %rdi
	movq	%rsi, %rcx
	pxor	%xmm0, %xmm0
	shrq	%rcx
	salq	$2, %rdi
	salq	$4, %rcx
	leaq	8(%rax,%rdi), %rdx
	movq	%rdi, 168(%rsp)
	leaq	(%r14,%rdx,8), %rdx
	leaq	(%rcx,%rdx), %rdi
	andl	$16, %ecx
	je	.L367
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	je	.L507
	.p2align 4,,10
	.p2align 3
.L367:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdx, %rdi
	jne	.L367
.L507:
	movq	%rsi, %rdx
	andq	$-2, %rdx
	addq	%rax, %rdx
	andl	$1, %esi
	je	.L370
	movq	16(%rsp), %rax
	movq	$0, (%rax,%rdx,8)
.L370:
	cmpq	$2, 64(%rsp)
	ja	.L366
	xorl	%eax, %eax
	movl	$2, %ecx
.L369:
	movq	168(%rsp), %rdi
	movq	8(%rsp), %rbx
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	leaq	10(%rbx,%rdi), %rdx
	salq	$4, %rsi
	addq	%rax, %rdx
	leaq	(%r14,%rdx,8), %rdx
	leaq	(%rsi,%rdx), %rdi
	andl	$16, %esi
	je	.L377
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L511
	.p2align 4,,10
	.p2align 3
.L377:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L377
.L511:
	testb	$1, %cl
	je	.L379
	andq	$-2, %rcx
	addq	%rcx, %rax
.L376:
	movq	$0, (%r12,%rax,8)
.L379:
	movq	104(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L382:
	movq	(%r10,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	(%r14,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	(%r9,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%rdi,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rbp
	jne	.L382
	movq	16(%rsp), %rdi
	movq	120(%rsp), %r8
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L383:
	movq	(%r12,%rsi,8), %rcx
	xorl	%ebx, %ebx
	addq	(%r11,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	(%rdi,%rsi,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r8,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rbp
	jne	.L383
	movq	%r15, 64(%rsp)
	movq	%r11, %r15
	movq	112(%rsp), %r11
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	.p2align 4,,10
	.p2align 3
.L384:
	movq	(%r10,%r8,8), %rcx
	movq	(%r9,%r8,8), %rsi
	xorl	%ebx, %ebx
	xorl	%edi, %edi
	shldq	$2, %rcx, %rbx
	shldq	$1, %rsi, %rdi
	addq	%rsi, %rsi
	salq	$2, %rcx
	addq	%rsi, %rcx
	adcq	%rdi, %rbx
	addq	(%r14,%r8,8), %rcx
	adcq	$0, %rbx
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, (%r11,%r8,8)
	addq	$1, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %rbp
	jne	.L384
	movq	%r9, 144(%rsp)
	movq	%r15, %r11
	movq	%r10, %r15
	xorl	%eax, %eax
	movq	16(%rsp), %r10
	movq	128(%rsp), %r9
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	.p2align 4,,10
	.p2align 3
.L385:
	movq	(%r12,%r8,8), %rcx
	movq	(%r10,%r8,8), %rsi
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
	movq	%rax, (%r9,%r8,8)
	addq	$1, %r8
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%r8, %rbp
	jne	.L385
	movq	%r15, %r10
	movq	80(%rsp), %rdi
	movq	%rbp, %r8
	movq	%r14, %rsi
	movq	144(%rsp), %r9
	movq	%r10, %rcx
	movq	%r10, 144(%rsp)
	movq	%r11, 152(%rsp)
	movq	64(%rsp), %r15
	movq	%r9, %rdx
	call	point_minus
	movq	16(%rsp), %rdx
	movq	%rbp, %r8
	movq	%r12, %rcx
	movq	152(%rsp), %r11
	movq	88(%rsp), %rdi
	movl	%eax, 64(%rsp)
	movq	%r11, %rsi
	movq	%r11, 16(%rsp)
	call	point_minus
	movq	144(%rsp), %r10
	movq	16(%rsp), %r11
	cmpq	$511, %rbp
	movl	%eax, %ebx
	movq	%r10, 16(%rsp)
	jbe	.L534
	movq	24(%rsp), %r8
	movq	48(%rsp), %rdx
	movq	%rbp, %rcx
	movq	%r11, %rsi
	movq	%r14, %rdi
	cmpq	$4095, %rbp
	ja	.L389
	call	toom3
	movq	24(%rsp), %r8
	movq	32(%rsp), %rdx
	movq	%rbp, %rcx
	movq	120(%rsp), %rsi
	movq	104(%rsp), %rdi
	call	toom3
	movq	24(%rsp), %r8
	movq	%rbp, %rcx
	movq	%r13, %rdx
	movq	128(%rsp), %rsi
	movq	112(%rsp), %rdi
	call	toom3
	movq	24(%rsp), %r8
	movq	96(%rsp), %rdx
	movq	%rbp, %rcx
	movq	88(%rsp), %rsi
	movq	80(%rsp), %rdi
	call	toom3
	movq	24(%rsp), %r8
	movq	%rbp, %rcx
	movq	%r12, %rsi
	movq	56(%rsp), %rdx
	movq	16(%rsp), %rdi
	call	toom3
.L409:
	movq	8(%rsp), %rdi
	leaq	0(,%r15,8), %rdx
	leaq	0(,%rdi,8), %rax
	subq	%rdi, %rax
	salq	$4, %rax
	leaq	224(%r14,%rax), %rsi
	movq	168(%rsp), %rax
	addq	%rdi, %rax
	leaq	(%rdi,%rax,2), %rax
	salq	$4, %rax
	leaq	352(%r14,%rax), %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L390:
	movdqu	(%rsi,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L390
	cmpl	%ebx, 64(%rsp)
	je	.L391
	movq	96(%rsp), %rbx
	movq	40(%rsp), %rdi
	movq	%r15, %rcx
	movq	%rdi, %rsi
	movq	%rbx, %rdx
	call	kru_sub144
	movq	32(%rsp), %rdi
	movq	%r15, %rdx
	movq	%rbx, %rsi
	call	kru_add144
.L392:
	movq	40(%rsp), %rax
	movq	72(%rsp), %rdi
	leaq	-32(%rax), %rsi
	leaq	(%rax,%rdi), %rdx
	xorl	%eax, %eax
.L393:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rdx, %rsi
	jne	.L393
	movq	32(%rsp), %rax
	movq	72(%rsp), %rdi
	leaq	-32(%rax), %rsi
	leaq	(%rax,%rdi), %rdx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L394:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rdx, %rsi
	jne	.L394
	movq	40(%rsp), %rbx
	movq	48(%rsp), %rbp
	movq	%r15, %rcx
	movq	%rbp, %rdx
	movq	%rbx, %rsi
	movq	%rbx, %rdi
	call	kru_sub144
	movq	56(%rsp), %r14
	movq	%r15, %rcx
	movq	%rbx, %rsi
	movq	%rbx, %rdi
	movq	%r14, %rdx
	call	kru_sub144
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r15, %rcx
	movq	%r13, %rdi
	call	kru_sub144
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%r14, %r8
	.p2align 4,,10
	.p2align 3
.L395:
	movq	(%r8,%rsi,8), %rcx
	xorl	%ebx, %ebx
	movq	0(%r13,%rsi,8), %rdi
	shldq	$4, %rcx, %rbx
	salq	$4, %rcx
	movq	%rdi, %r9
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, %rcx
	subq	%rax, %r9
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rcx, %rdi
	movq	%r9, 0(%r13,%rsi,8)
	setb	%cl
	movzbl	%cl, %ecx
	addq	%rcx, %rax
	adcq	$0, %rdx
	addq	$1, %rsi
	cmpq	%r15, %rsi
	jb	.L395
	movq	72(%rsp), %rdx
	leaq	-32(%r13), %rsi
	xorl	%eax, %eax
	addq	%r13, %rdx
	.p2align 4,,10
	.p2align 3
.L396:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rdx, %rsi
	jne	.L396
	movq	32(%rsp), %rdx
	movq	%r13, %rsi
	movq	%r15, %rcx
	movq	%r13, %rdi
	call	kru_sub144
	movq	40(%rsp), %r8
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L397:
	movq	(%r8,%rsi,8), %rcx
	xorl	%ebx, %ebx
	movq	0(%r13,%rsi,8), %rdi
	shldq	$1, %rcx, %rbx
	addq	%rcx, %rcx
	movq	%rdi, %r9
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	movq	%rax, %rcx
	subq	%rax, %r9
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rcx, %rdi
	movq	%r9, 0(%r13,%rsi,8)
	setb	%cl
	movzbl	%cl, %ecx
	addq	%rcx, %rax
	adcq	$0, %rdx
	addq	$1, %rsi
	cmpq	%r15, %rsi
	jb	.L397
	xorl	%esi, %esi
	xorl	%ecx, %ecx
	movl	$3, %edi
	movabsq	$-6148914691236517205, %r8
	.p2align 4,,10
	.p2align 3
.L398:
	movq	0(%r13,%rcx,8), %rax
	subq	%rsi, %rax
	imulq	%r8, %rax
	movq	%rax, 0(%r13,%rcx,8)
	mulq	%rdi
	addq	%rsi, %rax
	adcq	$0, %rdx
	addq	$1, %rcx
	movq	%rdx, %rsi
	cmpq	%r15, %rcx
	jb	.L398
	movq	32(%rsp), %rdi
	movq	%r15, %rcx
	movq	%r13, %rdx
	movq	%rdi, %rsi
	call	kru_sub144
	movq	(%rsp), %r12
	addq	%r12, %r12
	je	.L402
	movq	136(%rsp), %rdi
	pxor	%xmm0, %xmm0
	movq	%rdi, %rax
	leaq	(%rdi,%r12,8), %rdx
	testb	$2, %r12b
	je	.L401
	addq	$16, %rax
	movups	%xmm0, (%rdi)
	cmpq	%rdx, %rax
	je	.L402
	.p2align 4,,10
	.p2align 3
.L401:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L401
.L402:
	movq	48(%rsp), %rax
	movq	%r12, %r10
	movq	%r13, 200(%rsp)
	leaq	216(%rsp), %r13
	movq	%r13, %r14
	xorl	%ebx, %ebx
	movq	%r12, %r13
	movq	136(%rsp), %rdi
	movq	%rax, 176(%rsp)
	movq	32(%rsp), %rax
	leaq	176(%rsp), %r11
	movq	8(%rsp), %r12
	movq	160(%rsp), %r8
	movq	%rax, 184(%rsp)
	movq	40(%rsp), %rax
	movq	%rax, 192(%rsp)
	movq	56(%rsp), %rax
	movq	%rax, 208(%rsp)
	jmp	.L400
	.p2align 4,,10
	.p2align 3
.L406:
	addq	$8, %r11
	addq	%r12, %rbx
	subq	%r12, %r10
	addq	%r8, %rdi
	cmpq	%r11, %r14
	je	.L535
.L400:
	cmpq	%r13, %rbx
	jnb	.L406
	movq	%r13, (%rsp)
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
.L405:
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
	jne	.L405
	movq	(%rsp), %r13
	movq	%r9, %r12
	cmpq	%r10, %rcx
	jnb	.L406
	movq	%rax, %rsi
	orq	%rdx, %rsi
	je	.L406
	movq	%rdi, %r9
	.p2align 4,,10
	.p2align 3
.L407:
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L520
	cmpq	%r10, %rcx
	jb	.L407
.L520:
	movq	%r9, %rdi
	jmp	.L406
	.p2align 4,,10
	.p2align 3
.L535:
	addq	$232, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L389:
	call	mul4
	movq	24(%rsp), %r8
	movq	32(%rsp), %rdx
	movq	%rbp, %rcx
	movq	120(%rsp), %rsi
	movq	104(%rsp), %rdi
	call	mul4
	movq	24(%rsp), %r8
	movq	%rbp, %rcx
	movq	%r13, %rdx
	movq	128(%rsp), %rsi
	movq	112(%rsp), %rdi
	call	mul4
	movq	24(%rsp), %r8
	movq	96(%rsp), %rdx
	movq	%rbp, %rcx
	movq	88(%rsp), %rsi
	movq	80(%rsp), %rdi
	call	mul4
	movq	24(%rsp), %r8
	movq	%rbp, %rcx
	movq	%r12, %rsi
	movq	56(%rsp), %rdx
	movq	16(%rsp), %rdi
	call	mul4
	jmp	.L409
	.p2align 4,,10
	.p2align 3
.L372:
	movq	$0, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jnb	.L374
	jmp	.L375
	.p2align 4,,10
	.p2align 3
.L391:
	movq	96(%rsp), %rbx
	movq	40(%rsp), %rdi
	movq	%r15, %rdx
	movq	%rbx, %rsi
	call	kru_add144
	movq	32(%rsp), %rdi
	movq	%r15, %rcx
	movq	%rbx, %rdx
	movq	%rdi, %rsi
	call	kru_sub144
	jmp	.L392
	.p2align 4,,10
	.p2align 3
.L534:
	cmpq	$16, %rbp
	jbe	.L536
	movq	24(%rsp), %r8
	movq	48(%rsp), %rdx
	movq	%r11, %rsi
	movq	%rbp, %rcx
	movq	%r14, %rdi
	call	karatsuba_sum.part.0
	movq	24(%rsp), %r8
	movq	32(%rsp), %rdx
	movq	%rbp, %rcx
	movq	120(%rsp), %rsi
	movq	104(%rsp), %rdi
	call	karatsuba_sum.part.0
	movq	24(%rsp), %r8
	movq	%rbp, %rcx
	movq	%r13, %rdx
	movq	128(%rsp), %rsi
	movq	112(%rsp), %rdi
	call	karatsuba_sum.part.0
	movq	24(%rsp), %r8
	movq	96(%rsp), %rdx
	movq	%rbp, %rcx
	movq	88(%rsp), %rsi
	movq	80(%rsp), %rdi
	call	karatsuba_sum.part.0
	movq	24(%rsp), %r8
	movq	%rbp, %rcx
	movq	%r12, %rsi
	movq	56(%rsp), %rdx
	movq	16(%rsp), %rdi
	call	karatsuba_sum.part.0
	jmp	.L409
.L536:
	movq	48(%rsp), %rdx
	movq	%r11, %rsi
	movq	%rbp, %rcx
	movq	%r14, %rdi
	call	kru_base140
	movq	32(%rsp), %rdx
	movq	120(%rsp), %rsi
	movq	%rbp, %rcx
	movq	104(%rsp), %rdi
	call	kru_base140
	movq	112(%rsp), %rdi
	movq	%rbp, %rcx
	movq	%r13, %rdx
	movq	128(%rsp), %rsi
	call	kru_base140
	movq	96(%rsp), %rdx
	movq	88(%rsp), %rsi
	movq	%rbp, %rcx
	movq	80(%rsp), %rdi
	call	kru_base140
	movq	56(%rsp), %rdx
	movq	%rbp, %rcx
	movq	%r12, %rsi
	movq	16(%rsp), %rdi
	call	kru_base140
	jmp	.L409
	.p2align 4,,10
	.p2align 3
.L532:
	cmpq	%rdx, %rbp
	movq	%rdx, %rsi
	movq	144(%rsp), %r8
	cmovbe	%rbp, %rsi
	cmpq	$4, %rsi
	jbe	.L313
	leaq	8(%r8), %rdi
	cmpq	%rdi, %r14
	jne	.L537
.L313:
	movq	(%r8,%rcx,8), %rdi
	movq	%rdi, (%r14,%rcx,8)
	addq	$1, %rcx
	cmpq	%rsi, %rcx
	jb	.L313
.L314:
	cmpq	%rbp, %rcx
	jnb	.L318
	movq	8(%rsp), %rsi
	leaq	1(%rcx), %rdi
	subq	%rcx, %rsi
	cmpq	%rdi, %rbp
	jb	.L315
	cmpq	$-1, %rsi
	je	.L315
	cmpq	%rdi, %rbp
	leaq	2(%rsi), %r8
	movl	$1, %edi
	cmovnb	%r8, %rdi
	jmp	.L411
	.p2align 4,,10
	.p2align 3
.L346:
	cmpq	%rdx, %rbp
	cmovbe	%rbp, %rdx
	movq	%rdx, %rcx
	cmpq	$4, %rdx
	jbe	.L415
	movq	8(%rsp), %rax
	movq	152(%rsp), %rdi
	xorl	%edx, %edx
	leaq	(%rax,%rax,2), %rax
	leaq	48(%r14,%rax,8), %rsi
	leaq	8(%rdi), %rax
	cmpq	%rax, %rsi
	jne	.L538
	movq	%rdi, %rsi
.L352:
	movq	(%rsi,%rdx,8), %rax
	movq	%rax, (%r11,%rdx,8)
	addq	$1, %rdx
	cmpq	%rcx, %rdx
	jb	.L352
.L353:
	cmpq	%rbp, %rdx
	jnb	.L357
	movq	8(%rsp), %rax
	leaq	1(%rdx), %rcx
	subq	%rdx, %rax
	cmpq	$-1, %rax
	je	.L354
	cmpq	%rcx, %rbp
	jb	.L354
	addq	$2, %rax
	cmpq	%rcx, %rbp
	movl	$1, %ecx
	cmovnb	%rax, %rcx
	jmp	.L410
	.p2align 4,,10
	.p2align 3
.L537:
	movq	%rsi, %rdi
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	shrq	%rdi
	salq	$4, %rdi
	.p2align 4,,10
	.p2align 3
.L310:
	movdqu	(%r8,%rcx), %xmm4
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm4, (%r14,%rcx)
	addq	$16, %rcx
	cmpq	%rdi, %rcx
	jne	.L310
	movq	%rsi, %rcx
	andq	$-2, %rcx
	andl	$1, %esi
	je	.L311
	movq	144(%rsp), %rdi
	movq	(%rdi,%rcx,8), %rsi
	movq	%rsi, (%r14,%rcx,8)
	addq	$1, %rcx
	jmp	.L314
.L538:
	movq	%rcx, %rdx
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	xorl	%eax, %eax
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L349:
	movdqu	(%rdi,%rax), %xmm5
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm5, (%rsi,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L349
	movq	%rcx, %rdx
	andq	$-2, %rdx
	andl	$1, %ecx
	je	.L350
	movq	152(%rsp), %rax
	movq	(%rax,%rdx,8), %rax
	movq	%rax, (%r11,%rdx,8)
	addq	$1, %rdx
	jmp	.L353
.L415:
	movq	152(%rsp), %rsi
	xorl	%edx, %edx
	jmp	.L352
.L326:
	movq	$0, (%r9,%rcx,8)
	leaq	-4(%r15), %r8
	jmp	.L327
.L365:
	movq	16(%rsp), %rbx
	movq	$0, (%rbx,%rax,8)
	movq	8(%rsp), %rax
	leaq	0(,%rax,4), %rax
	movq	%rax, 168(%rsp)
	jmp	.L366
.L311:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm6
	movq	%xmm6, %rcx
	jmp	.L314
.L350:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm7
	movq	%xmm7, %rdx
	jmp	.L353
	.size	toom3, .-toom3
	.p2align 4
	.type	mul4, @function
mul4:
	pushq	%r15
	leaq	3(%rcx), %rax
	pushq	%r14
	shrq	$2, %rax
	pushq	%r13
	leaq	2(%rax), %r14
	movq	%rax, %r9
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$376, %rsp
	movq	%rsi, 72(%rsp)
	leaq	3(%rax), %rsi
	leaq	0(,%r14,8), %rax
	leaq	(%rsi,%rsi), %r15
	salq	$4, %rsi
	movq	%rdi, 64(%rsp)
	movq	%r8, %rdi
	leaq	(%r8,%rsi), %rbx
	movq	%rdx, 128(%rsp)
	leaq	(%rbx,%rsi), %r13
	movq	%r8, 80(%rsp)
	leaq	0(%r13,%rsi), %rdx
	movq	%rcx, (%rsp)
	leaq	(%rdx,%rsi), %r12
	movq	%rax, 160(%rsp)
	leaq	(%r12,%rsi), %rbp
	movq	%r12, 136(%rsp)
	leaq	0(%rbp,%rsi), %r8
	movq	%rdi, 240(%rsp)
	leaq	(%r8,%rsi), %rcx
	movq	%rbx, 248(%rsp)
	leaq	(%rcx,%rax), %r10
	movq	%r13, 256(%rsp)
	leaq	(%r10,%rax), %r11
	movq	%r10, 8(%rsp)
	leaq	(%r11,%rax), %r10
	movq	%rdx, 168(%rsp)
	addq	%r10, %rax
	movq	%rdx, 264(%rsp)
	movq	%rax, 120(%rsp)
	addq	%rsi, %rax
	movq	%rax, 96(%rsp)
	addq	%rsi, %rax
	movq	%rax, 112(%rsp)
	addq	%rsi, %rax
	movq	%rax, 104(%rsp)
	addq	%rsi, %rax
	movq	%rax, 88(%rsp)
	leaq	-16(%rsi), %rax
	movq	%r12, 272(%rsp)
	movdqa	.LC4(%rip), %xmm0
	xorl	%r12d, %r12d
	movq	%rax, 48(%rsp)
	leaq	(%r9,%r9), %rax
	movq	.LC5(%rip), %rdi
	movq	%rax, 144(%rsp)
	leaq	0(,%r9,8), %rax
	movq	%rax, 152(%rsp)
	leaq	240(%rsp), %rax
	movq	%rbp, 280(%rsp)
	movq	%rbx, 176(%rsp)
	movq	%r15, %rbx
	movq	%r10, %r15
	movq	%r13, 184(%rsp)
	movq	%r9, %r13
	movq	%rbp, 192(%rsp)
	movq	%rcx, %rbp
	movq	%r8, 288(%rsp)
	movq	%rdi, 224(%rsp)
	movl	$0, 232(%rsp)
	movq	%rax, 56(%rsp)
	movq	%r8, 200(%rsp)
	movq	%r11, 24(%rsp)
	movaps	%xmm0, 208(%rsp)
	jmp	.L572
	.p2align 4,,10
	.p2align 3
.L570:
	addq	$1, %r12
	cmpq	$7, %r12
	je	.L644
.L572:
	cmpq	$6, %r12
	je	.L645
	movl	208(%rsp,%r12,4), %eax
	movq	%rbp, %r9
	movq	%r13, %rdx
	movl	%eax, %r8d
	movl	%eax, %ecx
	shrl	$31, %r8d
	negl	%ecx
	cmovs	%eax, %ecx
	subq	$8, %rsp
	pushq	%r15
	pushq	40(%rsp)
	pushq	%r14
	movq	32(%rsp), %rsi
	movq	96(%rsp), %rdi
	movl	%r8d, 76(%rsp)
	movl	%ecx, 64(%rsp)
	call	eval4pm
	movq	%r13, %rdx
	movl	%eax, 48(%rsp)
	addq	$24, %rsp
	pushq	%r15
	pushq	40(%rsp)
	pushq	%r14
	movq	40(%rsp), %r9
	movl	76(%rsp), %r8d
	movl	64(%rsp), %ecx
	movq	32(%rsp), %rsi
	movq	104(%rsp), %rdi
	call	eval4pm
	addq	$32, %rsp
.L558:
	movq	56(%rsp), %rdi
	movl	%eax, 44(%rsp)
	movq	(%rdi,%r12,8), %r9
	cmpq	$511, %r14
	jbe	.L646
	movq	%r9, 32(%rsp)
	movq	88(%rsp), %r8
	movq	%r14, %rcx
	movq	%r9, %rdx
	movq	8(%rsp), %rsi
	movq	%rbp, %rdi
	cmpq	$4095, %r14
	jbe	.L647
	call	mul4
	movl	44(%rsp), %eax
	movq	32(%rsp), %r9
	.p2align 4,,10
	.p2align 3
.L568:
	movq	48(%rsp), %rdi
	pxor	%xmm1, %xmm1
	movups	%xmm1, (%r9,%rdi)
	cmpl	%eax, 16(%rsp)
	je	.L570
	movl	$1, %ecx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L571:
	leaq	-1(%rcx), %rdx
	subq	(%r9,%rax,8), %rdx
	movq	%rdx, (%r9,%rax,8)
	sete	%dl
	addq	$1, %rax
	andq	%rdx, %rcx
	cmpq	%rbx, %rax
	jb	.L571
	addq	$1, %r12
	cmpq	$7, %r12
	jne	.L572
.L644:
	movq	152(%rsp), %rax
	movq	%r13, %r9
	movq	80(%rsp), %rdi
	movq	%rbx, %r15
	movq	184(%rsp), %r13
	movq	176(%rsp), %rbx
	leaq	0(,%r15,8), %rdx
	addq	%r9, %rax
	movq	192(%rsp), %rbp
	movq	200(%rsp), %r8
	salq	$4, %rax
	leaq	400(%rdi,%rax), %rcx
	xorl	%eax, %eax
.L573:
	movdqu	(%rbx,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L573
	movq	120(%rsp), %r14
	movq	%r15, %rdx
	movq	%r13, %rsi
	movq	%r9, 16(%rsp)
	movq	%r8, 8(%rsp)
	movq	%r14, %rdi
	call	kru_add144
	movq	%r14, %rdi
	movq	%r15, %rsi
	call	signed_divsmall.constprop.2
	movq	80(%rsp), %r12
	movq	%r15, %rcx
	movq	%r14, %rsi
	movq	%r12, %rdx
	call	kru_sub144
	movq	8(%rsp), %rdx
	movq	%r15, %rcx
	movq	%r14, %rsi
	movq	%r14, %rdi
	call	kru_sub144
	movq	%rbx, %rsi
	movq	96(%rsp), %rbx
	movq	%r15, %rcx
	movq	%r13, %rdx
	movq	%rbx, %rdi
	call	kru_sub144
	movq	%r15, %rsi
	movq	%rbx, %rdi
	call	signed_divsmall.constprop.2
	movq	16(%rsp), %r9
	movq	144(%rsp), %rax
	leaq	0(,%r15,8), %rcx
	movq	8(%rsp), %r8
	addq	%r9, %rax
	salq	$4, %rax
	leaq	144(%r12,%rax), %rdx
	leaq	(%r9,%r9,4), %rax
	leaq	(%r9,%rax,2), %rax
	salq	$4, %rax
	leaq	496(%r12,%rax), %rsi
	xorl	%eax, %eax
.L574:
	movdqu	(%rdx,%rax), %xmm2
	movups	%xmm2, (%rsi,%rax)
	addq	$16, %rax
	cmpq	%rax, %rcx
	jne	.L574
	movq	112(%rsp), %rbx
	movq	136(%rsp), %rsi
	movq	%r15, %rdx
	movq	%r9, 16(%rsp)
	movq	%r8, 8(%rsp)
	movq	%rbx, %rdi
	call	kru_add144
	movq	%r15, %rsi
	movq	%rbx, %rdi
	call	signed_divsmall.constprop.2
	movq	80(%rsp), %rdx
	movq	%r15, %rcx
	movq	%rbx, %rsi
	call	kru_sub144
	movq	16(%rsp), %r9
	xorl	%eax, %eax
	xorl	%edx, %edx
	movq	8(%rsp), %r8
	xorl	%esi, %esi
	movq	%rbx, %rcx
	.p2align 4,,10
	.p2align 3
.L575:
	movq	(%r8,%rsi,8), %r10
	xorl	%r11d, %r11d
	shldq	$6, %r10, %r11
	salq	$6, %r10
	addq	%r10, %rax
	movq	(%rcx,%rsi,8), %r10
	adcq	%r11, %rdx
	movq	%rax, %rdi
	movq	%r10, %r11
	subq	%rax, %r11
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rdi, %r10
	setb	%dil
	movq	%r11, (%rcx,%rsi,8)
	movzbl	%dil, %edi
	addq	%rdi, %rax
	adcq	$0, %rdx
	addq	$1, %rsi
	cmpq	%r15, %rsi
	jb	.L575
	movq	104(%rsp), %rbx
	movq	136(%rsp), %rdx
	movq	%r15, %rcx
	movq	%r9, 16(%rsp)
	movq	168(%rsp), %rsi
	movq	%r8, 8(%rsp)
	movq	%rbx, %rdi
	call	kru_sub144
	movq	%rbx, %rdi
	movq	%r15, %rsi
	call	signed_divsmall.constprop.1
	movq	112(%rsp), %rbx
	movq	%r15, %rsi
	movq	%rbx, %rdi
	call	signed_divsmall.constprop.1
	movq	120(%rsp), %r14
	movq	%r15, %rcx
	movq	%rbx, %rsi
	movq	%r14, %rdx
	call	kru_sub144
	movq	%rbx, %rdi
	movq	%r15, %rsi
	call	signed_divsmall.constprop.0
	movq	%rbx, %rdx
	movq	%r15, %rcx
	movq	%r14, %rsi
	movq	%r14, %rdi
	xorl	%ebx, %ebx
	call	kru_sub144
	movq	80(%rsp), %rdx
	movq	%r15, %rcx
	movq	%rbp, %rsi
	movq	%rbp, %rdi
	call	kru_sub144
	movq	16(%rsp), %r9
	xorl	%ecx, %ecx
	xorl	%esi, %esi
	movq	8(%rsp), %r8
	movl	$9, %edi
	movq	%r14, %r10
	.p2align 4,,10
	.p2align 3
.L576:
	movq	%rdi, %rax
	mulq	(%r10,%rsi,8)
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	0(%rbp,%rsi,8), %rdx
	movq	%rcx, %rax
	movq	%rdx, %r11
	subq	%rcx, %r11
	movq	%rbx, %rcx
	xorl	%ebx, %ebx
	cmpq	%rax, %rdx
	setb	%al
	movq	%r11, 0(%rbp,%rsi,8)
	movzbl	%al, %eax
	addq	%rax, %rcx
	adcq	$0, %rbx
	addq	$1, %rsi
	cmpq	%r15, %rsi
	jb	.L576
	movq	112(%rsp), %r10
	xorl	%ecx, %ecx
	xorl	%ebx, %ebx
	xorl	%esi, %esi
	movl	$81, %edi
	.p2align 4,,10
	.p2align 3
.L577:
	movq	%rdi, %rax
	mulq	(%r10,%rsi,8)
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	0(%rbp,%rsi,8), %rdx
	movq	%rcx, %rax
	movq	%rdx, %r11
	subq	%rcx, %r11
	movq	%rbx, %rcx
	xorl	%ebx, %ebx
	cmpq	%rax, %rdx
	setb	%al
	movq	%r11, 0(%rbp,%rsi,8)
	movzbl	%al, %eax
	addq	%rax, %rcx
	adcq	$0, %rbx
	addq	$1, %rsi
	cmpq	%r15, %rsi
	jb	.L577
	xorl	%ecx, %ecx
	xorl	%ebx, %ebx
	xorl	%esi, %esi
	movl	$729, %edi
	.p2align 4,,10
	.p2align 3
.L578:
	movq	%rdi, %rax
	mulq	(%r8,%rsi,8)
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	0(%rbp,%rsi,8), %rdx
	movq	%rcx, %rax
	movq	%rdx, %r10
	subq	%rcx, %r10
	movq	%rbx, %rcx
	xorl	%ebx, %ebx
	cmpq	%rax, %rdx
	setb	%al
	movq	%r10, 0(%rbp,%rsi,8)
	movzbl	%al, %eax
	addq	%rax, %rcx
	adcq	$0, %rbx
	addq	$1, %rsi
	cmpq	%r15, %rsi
	jb	.L578
	movq	%r15, %rsi
	movq	%rbp, %rdi
	movq	%r9, 16(%rsp)
	movq	%r8, 8(%rsp)
	call	signed_divsmall.constprop.0
	movq	104(%rsp), %r14
	movq	96(%rsp), %rbx
	movq	%r15, %rcx
	movq	%rbx, %rdx
	movq	%r14, %rsi
	movq	%r14, %rdi
	call	kru_sub144
	movq	%r15, %rsi
	movq	%r14, %rdi
	call	signed_divsmall.constprop.0
	movq	%r15, %rcx
	movq	%rbx, %rdx
	movq	%rbp, %rsi
	movq	%rbp, %rdi
	xorl	%ebx, %ebx
	call	kru_sub144
	movl	$8, %edx
	movq	%r15, %rsi
	movq	%rbp, %rdi
	call	signed_divsmall
	movq	%r15, %rcx
	movq	%r14, %rdx
	movq	%rbp, %rsi
	movq	%rbp, %rdi
	call	kru_sub144
	movq	%r15, %rsi
	movq	%rbp, %rdi
	movl	$5, %edx
	call	signed_divsmall
	movq	16(%rsp), %r9
	xorl	%ecx, %ecx
	xorl	%esi, %esi
	movq	8(%rsp), %r8
	movl	$5, %edi
	movq	%r14, %r10
	.p2align 4,,10
	.p2align 3
.L579:
	movq	%rdi, %rax
	mulq	0(%rbp,%rsi,8)
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	(%r10,%rsi,8), %rdx
	movq	%rcx, %rax
	movq	%rdx, %r11
	subq	%rcx, %r11
	movq	%rbx, %rcx
	xorl	%ebx, %ebx
	cmpq	%rax, %rdx
	setb	%al
	movq	%r11, (%r10,%rsi,8)
	movzbl	%al, %eax
	addq	%rax, %rcx
	adcq	$0, %rbx
	addq	$1, %rsi
	cmpq	%r15, %rsi
	jb	.L579
	movq	96(%rsp), %rbx
	movq	104(%rsp), %rdx
	movq	%r15, %rcx
	movq	%r9, 16(%rsp)
	movq	%r8, 8(%rsp)
	movq	%rbx, %rsi
	movq	%rbx, %rdi
	call	kru_sub144
	movq	%r15, %rcx
	movq	%rbp, %rdx
	movq	%rbx, %rsi
	movq	%rbx, %rdi
	call	kru_sub144
	movq	(%rsp), %r12
	movq	8(%rsp), %r8
	movq	16(%rsp), %r9
	addq	%r12, %r12
	je	.L580
	movq	128(%rsp), %rbx
	pxor	%xmm0, %xmm0
	movq	%rbx, %rax
	leaq	(%rbx,%r12,8), %rdx
	testb	$2, %r12b
	je	.L581
	addq	$16, %rax
	movups	%xmm0, (%rbx)
	cmpq	%rax, %rdx
	je	.L580
	.p2align 4,,10
	.p2align 3
.L581:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L581
.L580:
	movq	80(%rsp), %rax
	movq	%r12, %r10
	xorl	%ebx, %ebx
	movq	160(%rsp), %r13
	leaq	360(%rsp), %r14
	movq	%r8, 352(%rsp)
	movq	128(%rsp), %rdi
	movq	%r15, %r8
	movq	%rax, 304(%rsp)
	movq	96(%rsp), %rax
	movq	%r14, %r15
	subq	$16, %r13
	movq	%r12, %r14
	movq	%rbp, 344(%rsp)
	movq	%r9, %r12
	leaq	304(%rsp), %r11
	movq	%rax, 312(%rsp)
	movq	120(%rsp), %rax
	movq	%rax, 320(%rsp)
	movq	104(%rsp), %rax
	movq	%rax, 328(%rsp)
	movq	112(%rsp), %rax
	movq	%rax, 336(%rsp)
	jmp	.L586
	.p2align 4,,10
	.p2align 3
.L582:
	addq	$8, %r11
	addq	%r12, %rbx
	subq	%r12, %r10
	addq	%r13, %rdi
	cmpq	%r11, %r15
	je	.L648
.L586:
	cmpq	%r14, %rbx
	jnb	.L582
	cmpq	%r10, %r8
	movq	%r10, %rcx
	movq	(%r11), %rbp
	movq	%r15, (%rsp)
	cmovbe	%r8, %rcx
	movq	%r14, %r15
	xorl	%eax, %eax
	movq	%r12, %r14
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%r8, %r12
	.p2align 4,,10
	.p2align 3
.L583:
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
	jne	.L583
	movq	%r12, %r8
	movq	%r14, %r12
	movq	%r15, %r14
	movq	(%rsp), %r15
	cmpq	%r10, %rcx
	jnb	.L582
	movq	%rax, %rsi
	orq	%rdx, %rsi
	je	.L582
	movq	%rdi, %r9
	.p2align 4,,10
	.p2align 3
.L584:
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L638
	cmpq	%r10, %rcx
	jb	.L584
.L638:
	movq	%r9, %rdi
	jmp	.L582
	.p2align 4,,10
	.p2align 3
.L647:
	call	toom3
	movq	32(%rsp), %r9
	movl	44(%rsp), %eax
	jmp	.L568
	.p2align 4,,10
	.p2align 3
.L646:
	cmpq	$16, %r14
	jbe	.L649
	movq	88(%rsp), %r8
	movq	8(%rsp), %rsi
	movq	%r9, %rdx
	movq	%r14, %rcx
	movq	%rbp, %rdi
	movq	%r9, 32(%rsp)
	call	karatsuba_sum.part.0
	movq	32(%rsp), %r9
	movl	44(%rsp), %eax
	jmp	.L568
	.p2align 4,,10
	.p2align 3
.L648:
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
.L649:
	movq	8(%rsp), %rsi
	movq	%r9, %rdx
	movq	%r14, %rcx
	movq	%rbp, %rdi
	movq	%r9, 32(%rsp)
	call	kru_base140
	movq	32(%rsp), %r9
	movl	44(%rsp), %eax
	jmp	.L568
	.p2align 4,,10
	.p2align 3
.L645:
	movq	144(%rsp), %rax
	leaq	(%rax,%r13), %rdx
	testq	%r13, %r13
	je	.L587
	movq	64(%rsp), %rax
	cmpq	%r14, %r13
	movq	%r14, %rsi
	movq	(%rsp), %r9
	cmovbe	%r13, %rsi
	leaq	(%rax,%rdx,8), %rdi
	xorl	%eax, %eax
.L545:
	leaq	(%rdx,%rax), %rcx
	cmpq	%r9, %rcx
	jnb	.L542
	movq	(%rdi,%rax,8), %rcx
	movq	%rcx, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L545
	cmpq	%r14, %rax
	jnb	.L547
.L552:
	movq	%r13, %rcx
	leaq	1(%rax), %rsi
	subq	%rax, %rcx
	cmpq	%rsi, %r14
	jb	.L546
	cmpq	$-1, %rcx
	je	.L546
	addq	$2, %rcx
	cmpq	%rsi, %r14
	movl	$1, %esi
	cmovnb	%rcx, %rsi
	jmp	.L541
	.p2align 4,,10
	.p2align 3
.L587:
	xorl	%eax, %eax
	movl	$2, %esi
.L541:
	movq	152(%rsp), %rcx
	movq	80(%rsp), %rdi
	pxor	%xmm0, %xmm0
	subq	%r13, %rcx
	leaq	42(%rax,%rcx,2), %rcx
	leaq	(%rdi,%rcx,8), %rcx
	movq	%rsi, %rdi
	shrq	%rdi
	salq	$4, %rdi
	leaq	(%rdi,%rcx), %r8
	andl	$16, %edi
	je	.L548
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %r8
	je	.L634
	.p2align 4,,10
	.p2align 3
.L548:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rcx, %r8
	jne	.L548
.L634:
	movq	%rsi, %rcx
	andq	$-2, %rcx
	addq	%rcx, %rax
	andl	$1, %esi
	je	.L551
	movq	$0, 0(%rbp,%rax,8)
.L551:
	testq	%r13, %r13
	jne	.L547
	xorl	%eax, %eax
	movl	$2, %ecx
.L550:
	movq	%r13, %rdx
	movq	80(%rsp), %rdi
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	salq	$4, %rdx
	shrq	%rsi
	subq	%r13, %rdx
	salq	$4, %rsi
	leaq	44(%rax,%rdx), %rdx
	leaq	(%rdi,%rdx,8), %rdx
	leaq	(%rsi,%rdx), %rdi
	andl	$16, %esi
	je	.L560
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L637
	.p2align 4,,10
	.p2align 3
.L560:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L560
.L637:
	testb	$1, %cl
	je	.L562
	andq	$-2, %rcx
	addq	%rcx, %rax
.L559:
	movq	8(%rsp), %rdi
	movq	$0, (%rdi,%rax,8)
.L562:
	movl	$0, 16(%rsp)
	xorl	%eax, %eax
	jmp	.L558
	.p2align 4,,10
	.p2align 3
.L542:
	movq	$0, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L545
	cmpq	%r14, %rax
	jb	.L552
.L547:
	movq	144(%rsp), %rax
	cmpq	%r14, %r13
	movq	72(%rsp), %rdi
	movq	%r14, %rsi
	cmovbe	%r13, %rsi
	addq	%r13, %rax
	leaq	(%rdi,%rax,8), %rdi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L556:
	movq	(%rsp), %r9
	leaq	(%rdx,%rax), %rcx
	cmpq	%r9, %rcx
	jnb	.L553
	movq	(%rdi,%rax,8), %rcx
	movq	8(%rsp), %r9
	movq	%rcx, (%r9,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L556
.L555:
	cmpq	%r14, %rax
	jnb	.L562
	movq	%r13, %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L559
	cmpq	%rcx, %r14
	jb	.L559
	addq	$2, %rdx
	cmpq	%rcx, %r14
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L550
	.p2align 4,,10
	.p2align 3
.L553:
	movq	8(%rsp), %rcx
	movq	$0, (%rcx,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jnb	.L555
	jmp	.L556
.L546:
	movq	$0, 0(%rbp,%rax,8)
	jmp	.L547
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
	jnb	.L659
.L650:
	movq	%rcx, %rax
	ret
	.p2align 4,,10
	.p2align 3
.L659:
	movabsq	$-6148914691236517205, %rsi
.L655:
	cmpq	$511, %rdi
	ja	.L652
.L660:
	movq	%rdi, %rax
	leaq	1(%rdi), %rdx
	shrq	%rax
	subq	%rax, %rdx
	movq	%rdx, %rdi
	leaq	(%rcx,%rdx,4), %rcx
	cmpq	$16, %rdx
	jbe	.L650
	cmpq	$511, %rdi
	jbe	.L660
.L652:
	cmpq	$4095, %rdi
	ja	.L654
	addq	$2, %rdi
	movq	%rdi, %rax
	mulq	%rsi
	shrq	%rdx
	leaq	2(%rdx), %rdi
	leaq	(%rdi,%rdi,2), %rax
	leaq	(%rcx,%rax,8), %rcx
	jmp	.L655
	.p2align 4,,10
	.p2align 3
.L654:
	leaq	3(%rdi), %rax
	shrq	$2, %rax
	leaq	2(%rax), %rdi
	movq	%rdi, %rdx
	salq	$4, %rdx
	leaq	26(%rax,%rdx), %rax
	leaq	(%rcx,%rax,2), %rcx
	cmpq	$16, %rdi
	ja	.L652
	jmp	.L650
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
	ja	.L662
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
.L662:
	movq	%rdi, %rbp
	shrq	%rbp
	cmpq	$65, %rdi
	ja	.L664
	leaq	1(%rbp,%rbp,4), %r12
.L665:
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
.L664:
	movq	%rdi, %r12
	shrq	$2, %r12
	cmpq	$131, %rdi
	ja	.L666
	leaq	1(%r12,%r12,4), %r13
.L667:
	movq	%r12, %rdi
	leaq	2(%r12,%rbp,8), %r12
	call	kru_mp52_scratch_limbs@PLT
	cmpq	%r13, %rax
	cmovb	%r13, %rax
	addq	%rax, %r12
	jmp	.L665
	.p2align 4,,10
	.p2align 3
.L666:
	movq	%rdi, %r13
	shrq	$3, %r13
	cmpq	$263, %rdi
	ja	.L668
	leaq	1(%r13,%r13,4), %r14
.L669:
	movq	%r13, %rdi
	leaq	2(%r13,%r12,8), %r13
	call	kru_mp52_scratch_limbs@PLT
	cmpq	%r14, %rax
	cmovb	%r14, %rax
	addq	%rax, %r13
	jmp	.L667
	.p2align 4,,10
	.p2align 3
.L668:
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
	jmp	.L669
	.size	bz_workspace_2n, .-bz_workspace_2n
	.p2align 4
	.globl	kru_mp52_mul
	.type	kru_mp52_mul, @function
kru_mp52_mul:
	endbr64
	testq	%rcx, %rcx
	jne	.L746
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L746:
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
	jne	.L704
	testq	%rax, %rax
	jne	.L709
	cmpq	$32, %rbx
	ja	.L704
.L709:
	leaq	0(,%rbx,8), %rdx
	testq	%r12, %r12
	je	.L704
	movq	%r12, %rsi
	addq	%rdx, %rsi
	jc	.L704
	testq	%r13, %r13
	je	.L704
	addq	%r13, %rdx
	jc	.L704
	movq	%rbx, %rcx
	salq	$4, %rcx
	testq	%rbp, %rbp
	je	.L704
	addq	%rbp, %rcx
	jc	.L704
	cmpq	%rsi, %rbp
	jnb	.L710
	cmpq	%rcx, %r12
	jb	.L708
.L710:
	cmpq	%rdx, %rbp
	jnb	.L711
	cmpq	%rcx, %r13
	jb	.L708
.L711:
	testq	%rax, %rax
	je	.L683
	cmpq	%rax, %r15
	jb	.L703
	salq	$3, %rax
	testq	%r14, %r14
	je	.L704
	addq	%r14, %rax
	jc	.L704
	cmpq	%rsi, %r14
	jnb	.L712
	cmpq	%rax, %r12
	jb	.L708
.L712:
	cmpq	%rdx, %r14
	jnb	.L713
	cmpq	%rax, %r13
	jb	.L708
.L713:
	cmpq	%rcx, %r14
	jnb	.L683
	cmpq	%rax, %rbp
	jb	.L708
.L683:
	cmpq	$32, %rbx
	ja	.L689
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	kru_base140
	xorl	%eax, %eax
	jmp	.L671
	.p2align 4,,10
	.p2align 3
.L704:
	movl	$-1, %eax
.L671:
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
.L689:
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	cmpq	$256, %rbx
	jbe	.L747
	cmpq	$511, %rbx
	jbe	.L748
	cmpq	$4095, %rbx
	ja	.L692
	call	toom3
	xorl	%eax, %eax
	jmp	.L671
	.p2align 4,,10
	.p2align 3
.L747:
	call	karatsuba_diff
	xorl	%eax, %eax
	jmp	.L671
	.p2align 4,,10
	.p2align 3
.L692:
	call	mul4
	xorl	%eax, %eax
	jmp	.L671
	.p2align 4,,10
	.p2align 3
.L708:
	movl	$-2, %eax
	jmp	.L671
	.p2align 4,,10
	.p2align 3
.L748:
	call	karatsuba_sum.part.0
	xorl	%eax, %eax
	jmp	.L671
.L703:
	movl	$-4, %eax
	jmp	.L671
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
	je	.L822
	movq	%rsi, %rax
	leal	1(%r12), %esi
	cmpl	$1, %esi
	jbe	.L831
	cmpl	$1, %r12d
	jne	.L822
.L831:
	leal	1(%rbp), %esi
	cmpl	$1, %esi
	jbe	.L832
	cmpl	$1, %ebp
	jne	.L822
.L832:
	cmpq	$-1, %rax
	je	.L812
	cmpq	$-1, %r8
	je	.L812
	cmpq	%r8, %rax
	movq	%r8, %r13
	cmovnb	%rax, %r13
	leaq	1(%r13), %r14
	cmpq	%r14, %r9
	jb	.L805
	movq	%rax, %rsi
	movl	$-1, %r15d
	shrq	$61, %rsi
	jne	.L749
	testq	%rdi, %rdi
	jne	.L833
	testq	%rax, %rax
	jne	.L749
.L833:
	leaq	0(,%rax,8), %rsi
	movl	$-1, %r15d
	addq	%rdi, %rsi
	movq	%rsi, -24(%rsp)
	jc	.L749
	movq	%r8, %rsi
	shrq	$61, %rsi
	jne	.L749
	testq	%r8, %r8
	je	.L834
	testq	%rdx, %rdx
	je	.L749
.L834:
	leaq	0(,%r8,8), %rsi
	addq	%rdx, %rsi
	movq	%rsi, -16(%rsp)
	jc	.L812
	movq	%r9, %rsi
	shrq	$61, %rsi
	jne	.L812
	testq	%rcx, %rcx
	je	.L812
	leaq	0(,%r9,8), %r11
	xorl	%esi, %esi
	movq	%rcx, %r10
	movl	$-1, %r15d
	addq	%rcx, %r11
	setc	%sil
	testq	%rsi, %rsi
	jne	.L749
	cmpq	$-5, %rbx
	ja	.L749
	leaq	4(%rbx), %r15
	movq	%r15, -32(%rsp)
	cmpq	%r11, %rdi
	jnb	.L835
	movq	-24(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L819
.L835:
	cmpq	%r11, %rdx
	jnb	.L836
	movq	-16(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L819
.L836:
	cmpq	%r11, %rbx
	jnb	.L837
	movq	-32(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L819
.L837:
	movq	-24(%rsp), %r11
	cmpq	%r11, %rbx
	jnb	.L838
	movq	-32(%rsp), %r15
	cmpq	%r15, %rdi
	jb	.L819
.L838:
	movq	-16(%rsp), %r11
	movq	-32(%rsp), %r15
	cmpq	%r11, %rbx
	setb	%r11b
	cmpq	%r15, %rdx
	setb	%r15b
	andb	%r15b, %r11b
	jne	.L819
	testq	%rax, %rax
	jne	.L765
	jmp	.L820
	.p2align 4,,10
	.p2align 3
.L767:
	subq	$1, %rax
	je	.L820
.L765:
	cmpq	$0, -8(%rdi,%rax,8)
	je	.L767
.L766:
	testq	%r8, %r8
	jne	.L768
	jmp	.L769
	.p2align 4,,10
	.p2align 3
.L770:
	subq	$1, %r8
	je	.L769
.L768:
	cmpq	$0, -8(%rdx,%r8,8)
	je	.L770
.L769:
	testl	%r12d, %r12d
	sete	%r15b
	cmpb	%r11b, %r15b
	jne	.L822
	testq	%r8, %r8
	sete	%r15b
	testl	%ebp, %ebp
	sete	%r11b
	cmpb	%r11b, %r15b
	jne	.L822
	cmpq	$1, %r9
	je	.L823
	movq	%r9, %r11
	pxor	%xmm0, %xmm0
	shrq	%r11
	salq	$4, %r11
	leaq	(%rcx,%r11), %r15
	andl	$16, %r11d
	je	.L772
	leaq	16(%rcx), %r10
	movups	%xmm0, (%rcx)
	cmpq	%r10, %r15
	je	.L887
	.p2align 4,,10
	.p2align 3
.L772:
	movups	%xmm0, (%r10)
	addq	$32, %r10
	movups	%xmm0, -16(%r10)
	cmpq	%r10, %r15
	jne	.L772
.L887:
	testb	$1, %r9b
	je	.L773
	andq	$-2, %r9
.L771:
	movq	$0, (%rcx,%r9,8)
.L773:
	movq	%r8, %r15
	orq	%rax, %r15
	je	.L824
	cmpl	%ebp, %r12d
	je	.L895
	xorl	%r13d, %r13d
	cmpq	%rax, %r8
	setb	%r13b
	cmpq	%r8, %rax
	sbbl	$0, %r13d
	testl	%r13d, %r13d
	jne	.L786
	leaq	-1(%rax), %r9
	testq	%rax, %rax
	je	.L824
	.p2align 4,,10
	.p2align 3
.L788:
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
	jne	.L788
	cmpl	$-1, %r13d
	je	.L896
.L790:
	testq	%r8, %r8
	jne	.L800
.L829:
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L797:
	movq	(%rdi,%rsi,8), %rdx
	subq	%r8, %rdx
	movq	%rdx, (%rcx,%rsi,8)
	cmpq	%r8, (%rdi,%rsi,8)
	setb	%r8b
	addq	$1, %rsi
	movzbl	%r8b, %r8d
	cmpq	%rax, %rsi
	jb	.L797
.L798:
	testl	%r13d, %r13d
	je	.L824
	cmpl	$1, %r13d
	je	.L774
.L799:
	movl	%ebp, %r12d
	xorl	%r15d, %r15d
	movl	%r12d, (%rbx)
.L749:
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
.L812:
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
.L824:
	xorl	%r12d, %r12d
.L774:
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
.L820:
	movl	$1, %r11d
	jmp	.L766
	.p2align 4,,10
	.p2align 3
.L786:
	cmpl	$-1, %r13d
	je	.L897
	movl	$1, %r13d
	testq	%r8, %r8
	je	.L829
.L800:
	cmpq	%r8, %rax
	movq	%r8, %r9
	cmovbe	%rax, %r9
	xorl	%r8d, %r8d
	.p2align 4,,10
	.p2align 3
.L795:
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
	jb	.L795
	cmpq	%rax, %rsi
	jb	.L797
	jmp	.L798
.L897:
	movq	%rdi, %r9
	movq	%rdx, %rdi
	movq	%r9, %rdx
	movq	%r8, %r9
	movq	%rax, %r8
	movq	%r9, %rax
	jmp	.L790
.L822:
	movl	$-5, %r15d
	jmp	.L749
	.p2align 4,,10
	.p2align 3
.L895:
	testq	%r13, %r13
	je	.L825
	testq	%rax, %rax
	je	.L826
	cmpq	%rax, %r13
	cmovbe	%r13, %rax
	xorl	%esi, %esi
	movq	%rax, %r9
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L781:
	movq	(%rdi,%rsi,8), %rbp
	xorl	%r11d, %r11d
	movq	%rbp, %r10
	cmpq	%r8, %rsi
	jnb	.L778
	addq	(%rdx,%rsi,8), %r10
	adcq	$0, %r11
	addq	%rax, %r10
	adcq	$0, %r11
	movq	%r10, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%r11, %rax
	cmpq	%r9, %rsi
	jb	.L781
.L780:
	movq	%rdx, %r10
	cmpq	%r13, %rsi
	jnb	.L776
	.p2align 4,,10
	.p2align 3
.L785:
	cmpq	%r8, %rsi
	jnb	.L782
	movq	(%r10,%rsi,8), %rdi
	xorl	%edx, %edx
	leaq	(%rdi,%rax), %r9
	addq	%rdi, %rax
	adcq	$0, %rdx
	movq	%r9, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	cmpq	%r13, %rsi
	jb	.L785
.L776:
	movq	%rax, -8(%rcx,%r14,8)
	jmp	.L774
	.p2align 4,,10
	.p2align 3
.L778:
	addq	%rax, %rbp
	addq	%rax, %r10
	adcq	$0, %r11
	movq	%rbp, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%r11, %rax
	cmpq	%r9, %rsi
	jnb	.L780
	jmp	.L781
	.p2align 4,,10
	.p2align 3
.L782:
	movq	%rax, (%rcx,%rsi,8)
	addq	$1, %rsi
	xorl	%eax, %eax
	cmpq	%r13, %rsi
	jb	.L785
	jmp	.L776
	.p2align 4,,10
	.p2align 3
.L823:
	xorl	%r9d, %r9d
	jmp	.L771
.L896:
	testq	%r8, %r8
	je	.L799
	movq	%rdi, %r9
	movq	%rdx, %rdi
	movq	%r9, %rdx
	movq	%r8, %r9
	movq	%rax, %r8
	movq	%r9, %rax
	jmp	.L800
.L826:
	xorl	%esi, %esi
	movq	%rdx, %r10
	jmp	.L785
.L819:
	movl	$-2, %r15d
	jmp	.L749
.L825:
	xorl	%eax, %eax
	jmp	.L776
.L805:
	movl	$-4, %r15d
	jmp	.L749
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
	je	.L948
	movq	%rsi, %r10
	movq	%rcx, %rsi
	leal	1(%r12), %ecx
	cmpl	$1, %ecx
	jbe	.L954
	cmpl	$1, %r12d
	jne	.L948
.L954:
	leal	1(%r13), %ecx
	cmpl	$1, %ecx
	jbe	.L955
	cmpl	$1, %r13d
	jne	.L948
.L955:
	cmpq	%rax, %r10
	jne	.L930
	testq	%r10, %r10
	js	.L930
	leaq	(%r10,%r10), %rbx
	cmpq	%rbx, %rdx
	jb	.L931
	movq	%rdx, %r15
	movl	$-1, %ecx
	shrq	$61, %r15
	jne	.L898
	testq	%r14, %r14
	jne	.L956
	testq	%rdx, %rdx
	jne	.L898
.L956:
	salq	$3, %rdx
	movl	$-1, %ecx
	addq	%r14, %rdx
	movq	%rdx, (%rsp)
	jc	.L898
	movq	%r10, %rdx
	shrq	$61, %rdx
	jne	.L898
	testq	%r10, %r10
	je	.L957
	testq	%rdi, %rdi
	je	.L898
.L957:
	leaq	0(,%r10,8), %rdx
	addq	%rdi, %rdx
	movq	%rdx, 8(%rsp)
	jc	.L930
	testq	%rax, %rax
	je	.L958
	movl	$-1, %ecx
	testq	%rsi, %rsi
	je	.L898
.L958:
	leaq	0(,%rax,8), %rdx
	movl	$-1, %ecx
	addq	%rsi, %rdx
	movq	%rdx, 16(%rsp)
	jc	.L898
	movq	%r9, %rdx
	shrq	$61, %rdx
	jne	.L898
	testq	%r9, %r9
	setne	%dl
	testq	%r8, %r8
	sete	%r11b
	andb	%r11b, %dl
	jne	.L898
	leaq	0(,%r9,8), %r11
	addq	%r8, %r11
	movq	%r11, 24(%rsp)
	jc	.L898
	cmpq	$-5, %rbp
	ja	.L898
	leaq	4(%rbp), %rcx
	movq	%r10, %r11
	testq	%r10, %r10
	jne	.L913
	jmp	.L945
	.p2align 4,,10
	.p2align 3
.L915:
	subq	$1, %r11
	je	.L945
.L913:
	cmpq	$0, -8(%rdi,%r11,8)
	je	.L915
	xorl	%r15d, %r15d
.L914:
	testl	%r12d, %r12d
	sete	%r11b
	cmpb	%r15b, %r11b
	jne	.L948
	testq	%rax, %rax
	jne	.L916
	jmp	.L947
	.p2align 4,,10
	.p2align 3
.L918:
	subq	$1, %rax
	je	.L947
.L916:
	cmpq	$0, -8(%rsi,%rax,8)
	je	.L918
.L917:
	testl	%r13d, %r13d
	sete	%al
	cmpb	%dl, %al
	jne	.L948
	movq	(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L959
	cmpq	%rcx, %r14
	jb	.L952
.L959:
	movq	8(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L960
	cmpq	%rcx, %rdi
	jb	.L952
.L960:
	movq	16(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L961
	cmpq	%rcx, %rsi
	jb	.L952
.L961:
	movq	24(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L962
	cmpq	%rcx, %r8
	jb	.L952
.L962:
	movq	%r10, %rcx
	movq	%r14, %rdx
	call	kru_mp52_mul@PLT
	movl	%eax, %ecx
	testl	%eax, %eax
	jne	.L898
	testq	%rbx, %rbx
	jne	.L923
	jmp	.L953
	.p2align 4,,10
	.p2align 3
.L925:
	subq	$1, %rbx
	je	.L953
.L923:
	cmpq	$0, -8(%r14,%rbx,8)
	je	.L925
	imull	%r13d, %r12d
.L924:
	movl	%r12d, 0(%rbp)
.L898:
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
.L945:
	movl	$1, %r15d
	jmp	.L914
	.p2align 4,,10
	.p2align 3
.L947:
	movl	$1, %edx
	jmp	.L917
	.p2align 4,,10
	.p2align 3
.L953:
	xorl	%r12d, %r12d
	jmp	.L924
.L948:
	movl	$-5, %ecx
	jmp	.L898
.L952:
	movl	$-2, %ecx
	jmp	.L898
.L931:
	movl	$-4, %ecx
	jmp	.L898
.L930:
	movl	$-1, %ecx
	jmp	.L898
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
	je	.L1085
	testq	%r8, %r8
	je	.L1085
	movq	%rdi, %r11
	testq	%rdi, %rdi
	je	.L1070
	movq	%rdi, %r10
	addq	%rbx, %r10
	jc	.L1070
	movq	%rcx, %rax
	movq	%rcx, %r13
	shrq	$61, %rax
	jne	.L1070
	movq	%rdx, %rbp
	testq	%rcx, %rcx
	je	.L1090
	movl	$-1, %eax
	testq	%rdx, %rdx
	je	.L1001
.L1090:
	leaq	0(,%r13,8), %rdx
	addq	%rbp, %rdx
	jc	.L1070
	movq	%rsi, %rax
	shrq	$61, %rax
	jne	.L1070
	testq	%rsi, %rsi
	je	.L1091
	movl	$-1, %eax
	testq	%r9, %r9
	je	.L1001
.L1091:
	leaq	0(,%rsi,8), %rax
	xorl	%edi, %edi
	addq	%r9, %rax
	setc	%dil
	testq	%rdi, %rdi
	jne	.L1070
	cmpq	$-5, %r8
	ja	.L1070
	leaq	4(%r8), %rcx
	cmpq	%r13, %rsi
	jb	.L1011
	cmpq	%rdx, %r11
	jnb	.L1092
	cmpq	%r10, %rbp
	jb	.L1076
.L1092:
	cmpq	%rax, %r11
	jnb	.L1093
	cmpq	%r10, %r9
	jb	.L1076
.L1093:
	cmpq	%rax, %rbp
	jnb	.L1094
	cmpq	%rdx, %r9
	jb	.L1076
.L1094:
	cmpq	%rdx, %r8
	jnb	.L1095
	cmpq	%rcx, %rbp
	jb	.L1076
.L1095:
	cmpq	%rax, %r8
	jnb	.L1096
	cmpq	%rcx, %r9
	jb	.L1076
.L1096:
	cmpq	%r10, %r8
	jnb	.L1097
	cmpq	%rcx, %r11
	jb	.L1076
.L1097:
	movzbl	(%r11), %eax
	leal	-43(%rax), %edx
	andl	$253, %edx
	jne	.L1077
	xorl	%r14d, %r14d
	cmpb	$45, %al
	setne	%r14b
	leal	-1(%r14,%r14), %r14d
	cmpq	$1, %rbx
	je	.L1085
	movl	$1, %r12d
.L1018:
	leaq	1(%r12), %rax
	xorl	%r10d, %r10d
	xorl	%esi, %esi
	jmp	.L1021
	.p2align 4,,10
	.p2align 3
.L1183:
	cmpb	$95, %dl
	jne	.L1085
	testl	%r10d, %r10d
	je	.L1085
	cmpq	%rbx, %rax
	jnb	.L1085
	movzbl	(%r11,%rax), %ecx
	leal	-48(%rcx), %edx
	cmpb	$9, %dl
	ja	.L1085
	xorl	%r10d, %r10d
	leaq	1(%rax), %rdx
	cmpq	%rax, %rbx
	je	.L1182
.L1084:
	movq	%rdx, %rax
.L1021:
	movzbl	-1(%r11,%rax), %edx
	leal	-48(%rdx), %ecx
	cmpb	$9, %cl
	ja	.L1183
	movl	$1, %r10d
	movl	$1, %esi
	leaq	1(%rax), %rdx
	cmpq	%rax, %rbx
	jne	.L1084
.L1182:
	testl	%esi, %esi
	je	.L1085
	testq	%r13, %r13
	je	.L1027
	cmpq	$1, %r13
	je	.L1086
	movq	%r13, %rdx
	movq	%r9, %rax
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%r9,%rdx), %rcx
	andl	$16, %edx
	je	.L1025
	leaq	16(%r9), %rax
	movups	%xmm0, (%r9)
	cmpq	%rcx, %rax
	je	.L1172
	.p2align 4,,10
	.p2align 3
.L1025:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rcx, %rax
	jne	.L1025
.L1172:
	testb	$1, %r13b
	je	.L1027
	movq	%r13, %rax
	andq	$-2, %rax
.L1024:
	movq	$0, (%r9,%rax,8)
.L1027:
	movl	%r14d, -20(%rsp)
	xorl	%esi, %esi
	movq	%rbp, %r15
	movq	%r8, %r14
	movq	%rdi, -16(%rsp)
	cmpq	%rbx, %r12
	jnb	.L1184
	.p2align 4,,10
	.p2align 3
.L1089:
	xorl	%r8d, %r8d
	movq	%r12, %r10
	xorl	%edx, %edx
	movl	$1, %ecx
	.p2align 4,,10
	.p2align 3
.L1030:
	addq	$1, %r10
	movzbl	-1(%r11,%r10), %eax
	cmpb	$95, %al
	je	.L1029
	subl	$48, %eax
	leaq	(%r8,%r8,4), %rdi
	leaq	(%rcx,%rcx,4), %rcx
	addl	$1, %edx
	cltq
	addq	%rcx, %rcx
	leaq	(%rax,%rdi,2), %r8
.L1029:
	cmpq	%rbx, %r10
	jnb	.L1032
	cmpl	$18, %edx
	jbe	.L1030
.L1032:
	testq	%rsi, %rsi
	je	.L1185
.L1033:
	leaq	(%r9,%rsi,8), %rbp
	movq	%r9, %rdi
	.p2align 4,,10
	.p2align 3
.L1036:
	movq	%rcx, %rax
	mulq	(%rdi)
	addq	%r8, %rax
	adcq	$0, %rdx
	movq	%rax, (%rdi)
	addq	$8, %rdi
	movq	%rdx, %r8
	cmpq	%rdi, %rbp
	jne	.L1036
	testq	%rdx, %rdx
	je	.L1042
.L1038:
	cmpq	%r13, %rsi
	jnb	.L1011
	movq	%r8, (%r9,%rsi,8)
	addq	$1, %rsi
	jmp	.L1042
	.p2align 4,,10
	.p2align 3
.L1044:
	subq	$1, %rsi
	je	.L1043
.L1042:
	cmpq	$0, -8(%r9,%rsi,8)
	je	.L1044
	cmpq	%rbx, %r10
	jnb	.L1045
.L1188:
	cmpq	%rbx, %r12
	jnb	.L1186
	movq	%r10, %r12
	cmpq	%rbx, %r12
	jb	.L1089
.L1184:
	testq	%rsi, %rsi
	je	.L1187
	movq	%r12, %r10
	xorl	%r8d, %r8d
	movl	$1, %ecx
	jmp	.L1033
	.p2align 4,,10
	.p2align 3
.L1070:
	movl	$-1, %eax
.L1001:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1085:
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
.L1077:
	xorl	%r12d, %r12d
	movl	$1, %r14d
	jmp	.L1018
.L1185:
	testq	%r8, %r8
	jne	.L1038
	.p2align 4,,10
	.p2align 3
.L1043:
	xorl	%esi, %esi
	cmpq	%rbx, %r10
	jb	.L1188
.L1045:
	movq	%r14, %r8
	movq	-16(%rsp), %rdi
	movl	-20(%rsp), %r14d
	movq	%r15, %rbp
	testq	%r13, %r13
	je	.L1056
.L1051:
	leaq	-1(%r13), %rax
	cmpq	$2, %rax
	jbe	.L1058
	leaq	8(%r9), %rax
	cmpq	%rax, %rbp
	jne	.L1189
	.p2align 4,,10
	.p2align 3
.L1058:
	movq	(%r9,%rdi,8), %rax
	movq	%rax, 0(%rbp,%rdi,8)
	addq	$1, %rdi
	cmpq	%rdi, %r13
	jne	.L1058
	.p2align 4,,10
	.p2align 3
.L1056:
	testq	%rsi, %rsi
	jne	.L1052
.L1060:
	xorl	%r14d, %r14d
.L1052:
	movl	%r14d, (%r8)
	xorl	%eax, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1011:
	movl	$-4, %eax
	jmp	.L1001
.L1189:
	movq	%r13, %rax
	shrq	%rax
	salq	$4, %rax
	.p2align 4,,10
	.p2align 3
.L1054:
	movdqu	(%r9,%rdi), %xmm1
	movups	%xmm1, 0(%rbp,%rdi)
	addq	$16, %rdi
	cmpq	%rdi, %rax
	jne	.L1054
	movq	%r13, %rax
	andq	$-2, %rax
	andl	$1, %r13d
	je	.L1056
	movq	(%r9,%rax,8), %rdx
	movq	%rdx, 0(%rbp,%rax,8)
	jmp	.L1056
.L1076:
	movl	$-2, %eax
	jmp	.L1001
.L1187:
	movq	%r14, %r8
	movq	-16(%rsp), %rdi
	movl	-20(%rsp), %r14d
	movq	%r15, %rbp
	testq	%r13, %r13
	jne	.L1051
	jmp	.L1060
.L1086:
	xorl	%eax, %eax
	jmp	.L1024
.L1186:
	testq	%rsi, %rsi
	je	.L1046
.L1049:
	leaq	(%r9,%rsi,8), %rdx
	movq	%r9, %rax
	testb	$1, %sil
	je	.L1047
	leaq	8(%r9), %rax
	cmpq	%rax, %rdx
	je	.L1048
	.p2align 4,,10
	.p2align 3
.L1047:
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L1047
	.p2align 4,,10
	.p2align 3
.L1048:
	cmpq	$0, -8(%r9,%rsi,8)
	jne	.L1049
	subq	$1, %rsi
	jne	.L1048
.L1046:
.L1170:
	jmp	.L1170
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
	je	.L1276
	movq	%rcx, %rbx
	leal	1(%r15), %ecx
	movq	%r8, %rax
	cmpl	$1, %ecx
	jbe	.L1277
	cmpl	$1, %r15d
	jne	.L1276
.L1277:
	cmpq	%rdi, %rdx
	jb	.L1193
	movq	%rdi, %rcx
	shrq	$61, %rcx
	jne	.L1195
	testq	%rdi, %rdi
	je	.L1278
	testq	%r11, %r11
	je	.L1195
.L1278:
	leaq	0(,%rdi,8), %rcx
	addq	%r11, %rcx
	jc	.L1195
	testq	%rax, %rax
	je	.L1279
	testq	%rbx, %rbx
	je	.L1195
.L1279:
	movq	%rbx, %r8
	addq	%rax, %r8
	jc	.L1195
	movq	%rdx, %r15
	shrq	$61, %r15
	jne	.L1195
	testq	%rdx, %rdx
	je	.L1280
	testq	%rsi, %rsi
	je	.L1195
.L1280:
	salq	$3, %rdx
	addq	%rsi, %rdx
	jc	.L1195
	cmpq	$-9, %r9
	ja	.L1195
	leaq	8(%r9), %r10
	cmpq	%r8, %r11
	jnb	.L1281
	cmpq	%rcx, %rbx
	jb	.L1263
.L1281:
	cmpq	%rdx, %r11
	jnb	.L1282
	cmpq	%rcx, %rsi
	jb	.L1263
.L1282:
	cmpq	%rdx, %rbx
	jnb	.L1283
	cmpq	%r8, %rsi
	jb	.L1263
.L1283:
	cmpq	%r8, %r9
	jnb	.L1284
	cmpq	%r10, %rbx
	jb	.L1263
.L1284:
	cmpq	%rdx, %r9
	jnb	.L1285
	cmpq	%r10, %rsi
	jb	.L1263
.L1285:
	cmpq	%rcx, %r9
	jnb	.L1286
	cmpq	%r10, %r11
	jb	.L1263
.L1286:
	testq	%rdi, %rdi
	jne	.L1211
	jmp	.L1213
	.p2align 4,,10
	.p2align 3
.L1214:
	subq	$1, %rdi
	je	.L1213
.L1211:
	cmpq	$0, -8(%r11,%rdi,8)
	je	.L1214
	movl	-28(%rsp), %ecx
	testl	%ecx, %ecx
	je	.L1276
	leaq	-1(%rdi), %rcx
	cmpq	$2, %rcx
	jbe	.L1266
	leaq	8(%r11), %r8
	xorl	%edx, %edx
	cmpq	%r8, %rsi
	jne	.L1352
	.p2align 4,,10
	.p2align 3
.L1221:
	movq	(%r11,%rdx,8), %r8
	movq	%r8, (%rsi,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, %rdi
	jne	.L1221
	.p2align 4,,10
	.p2align 3
.L1222:
	xorl	%ebp, %ebp
	movq	%rdi, %r13
	leaq	-1(%rdi), %r10
	movq	%rax, %r15
	movabsq	$-8446744073709551616, %r14
	.p2align 4,,10
	.p2align 3
.L1223:
	movq	%r10, %r8
	xorl	%r12d, %r12d
	.p2align 4,,10
	.p2align 3
.L1224:
	movq	(%rsi,%r8,8), %rax
	movq	%r12, %rdx
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R144/runtime/bigint53/kru_bigint53.c" 1
	divq %r14
# 0 "" 2
#NO_APP
	movq	%rax, (%rsi,%r8,8)
	movq	%rdx, %r12
	subq	$1, %r8
	jnb	.L1224
	leaq	1(%rbp), %r8
	jmp	.L1225
	.p2align 4,,10
	.p2align 3
.L1227:
	movq	%r10, %r13
	testq	%r10, %r10
	je	.L1226
	subq	$1, %r10
.L1225:
	cmpq	$0, -8(%rsi,%r13,8)
	je	.L1227
	movq	%r8, %rbp
	jmp	.L1223
	.p2align 4,,10
	.p2align 3
.L1195:
	movl	$-1, %eax
.L1190:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1226:
	movabsq	$970881267037344820, %r10
	movq	%r15, %rax
	cmpq	%r8, %r10
	jb	.L1195
	leaq	(%r8,%r8,8), %r10
	leaq	(%r8,%r10,2), %r14
	cmpq	$9, %rdx
	jbe	.L1268
	movq	%r12, %rdx
	movl	$1, %r13d
	movq	%rax, %r12
	movabsq	$-3689348814741910323, %r15
	.p2align 4,,10
	.p2align 3
.L1229:
	movq	%rdx, %rax
	movq	%rdx, %r10
	addl	$1, %r13d
	mulq	%r15
	shrq	$3, %rdx
	cmpq	$99, %r10
	ja	.L1229
	movq	%r12, %rax
.L1228:
	addq	%r13, %r14
	xorl	%r12d, %r12d
	cmpl	$-1, -28(%rsp)
	sete	%r12b
	leaq	-19(%r14,%r12), %r12
	cmpq	%r12, %rax
	jb	.L1193
	cmpq	$2, %rcx
	jbe	.L1269
	leaq	8(%r11), %r10
	xorl	%edx, %edx
	cmpq	%r10, %rsi
	jne	.L1353
	.p2align 4,,10
	.p2align 3
.L1236:
	movq	(%r11,%rdx,8), %r10
	movq	%r10, (%rsi,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, %rdi
	jne	.L1236
	.p2align 4,,10
	.p2align 3
.L1237:
	movabsq	$-8446744073709551616, %r11
	xorl	%r10d, %r10d
	movq	%r12, %r14
	movabsq	$-3689348814741910323, %r13
	testq	%r8, %r8
	je	.L1239
	xorl	%r8d, %r8d
	movq	%r12, -24(%rsp)
	movq	%rax, -16(%rsp)
	movq	%r8, %rdx
	testq	%rdi, %rdi
	je	.L1249
	.p2align 4,,10
	.p2align 3
.L1240:
	movq	(%rsi,%rcx,8), %rax
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R144/runtime/bigint53/kru_bigint53.c" 1
	divq %r11
# 0 "" 2
#NO_APP
	movq	%rax, (%rsi,%rcx,8)
	subq	$1, %rcx
	jnb	.L1240
	movq	%rdx, %r8
	cmpq	%rbp, %r10
	je	.L1354
.L1243:
	movq	%r10, %r15
	movl	$19, %r12d
.L1246:
	subq	$1, %r14
	xorl	%ecx, %ecx
	leaq	(%rbx,%r14), %r10
	.p2align 4,,10
	.p2align 3
.L1248:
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
	jb	.L1248
	leal	-1(%r12), %eax
	subq	%rax, %r14
	testq	%rdi, %rdi
	jne	.L1250
	jmp	.L1355
	.p2align 4,,10
	.p2align 3
.L1252:
	subq	$1, %rdi
	je	.L1251
.L1250:
	cmpq	$0, -8(%rsi,%rdi,8)
	je	.L1252
.L1251:
	leaq	1(%r15), %r10
	cmpq	%rbp, %r15
	je	.L1347
	xorl	%r8d, %r8d
	leaq	-1(%rdi), %rcx
	movq	%r8, %rdx
	testq	%rdi, %rdi
	jne	.L1240
.L1249:
	cmpq	%r10, %rbp
	je	.L1272
	xorl	%edi, %edi
	xorl	%r8d, %r8d
	jmp	.L1243
	.p2align 4,,10
	.p2align 3
.L1354:
	cmpq	$9, %rdx
	jbe	.L1273
	movl	$1, %r12d
	.p2align 4,,10
	.p2align 3
.L1244:
	movq	%rdx, %rax
	movq	%rdx, %rcx
	addl	$1, %r12d
	mulq	%r13
	shrq	$3, %rdx
	cmpq	$99, %rcx
	ja	.L1244
	movq	%r10, %r15
	testl	%r12d, %r12d
	jne	.L1246
	jmp	.L1250
	.p2align 4,,10
	.p2align 3
.L1213:
	movl	-28(%rsp), %edx
	testl	%edx, %edx
	jne	.L1276
	testq	%rax, %rax
	je	.L1193
	movb	$48, (%rbx)
	cmpq	$1, %rax
	je	.L1217
	movb	$0, 1(%rbx)
.L1217:
	movl	$1, %r12d
.L1255:
	popq	%rbx
	xorl	%eax, %eax
	popq	%rbp
	movq	%r12, (%r9)
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1355:
	leaq	1(%r15), %r10
	cmpq	%r15, %rbp
	jne	.L1249
	.p2align 4,,10
	.p2align 3
.L1347:
	movq	-24(%rsp), %r12
	movq	-16(%rsp), %rax
.L1239:
	cmpl	$-1, -28(%rsp)
	jne	.L1253
	movb	$45, -1(%rbx,%r14)
.L1253:
	cmpq	%rax, %r12
	jnb	.L1255
	movb	$0, (%rbx,%r12)
	jmp	.L1255
.L1352:
	movq	%rdi, %r8
	shrq	%r8
	salq	$4, %r8
	.p2align 4,,10
	.p2align 3
.L1219:
	movdqu	(%r11,%rdx), %xmm0
	movups	%xmm0, (%rsi,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %r8
	jne	.L1219
	movq	%rdi, %rdx
	andq	$-2, %rdx
	testb	$1, %dil
	je	.L1222
	movq	(%r11,%rdx,8), %r8
	movq	%r8, (%rsi,%rdx,8)
	jmp	.L1222
.L1353:
	movq	%rdi, %r10
	shrq	%r10
	salq	$4, %r10
	.p2align 4,,10
	.p2align 3
.L1234:
	movdqu	(%r11,%rdx), %xmm1
	movups	%xmm1, (%rsi,%rdx)
	addq	$16, %rdx
	cmpq	%r10, %rdx
	jne	.L1234
	movq	%rdi, %rdx
	andq	$-2, %rdx
	testb	$1, %dil
	je	.L1237
	movq	(%r11,%rdx,8), %r10
	movq	%r10, (%rsi,%rdx,8)
	jmp	.L1237
.L1266:
	xorl	%edx, %edx
	jmp	.L1221
.L1269:
	xorl	%edx, %edx
	jmp	.L1236
.L1272:
	movq	%rbp, %r15
	xorl	%edi, %edi
	xorl	%r8d, %r8d
.L1242:
	movl	$1, %r12d
	jmp	.L1246
.L1263:
	movl	$-2, %eax
	jmp	.L1190
.L1276:
	movl	$-5, %eax
	jmp	.L1190
.L1193:
	movl	$-4, %eax
	jmp	.L1190
.L1273:
	movq	%rbp, %r15
	jmp	.L1242
.L1268:
	movl	$1, %r13d
	jmp	.L1228
	.size	kru_big53_format, .-kru_big53_format
	.p2align 4
	.globl	kru_big53_fast_div_scratch_limbs
	.type	kru_big53_fast_div_scratch_limbs, @function
kru_big53_fast_div_scratch_limbs:
	endbr64
	cmpq	$127, %rsi
	jbe	.L1373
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
	jnb	.L1357
.L1364:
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
.L1376:
	testq	%rcx, %rcx
	js	.L1363
	addq	%rcx, %rcx
.L1357:
	xorl	%edx, %edx
	movq	%rbx, %rax
	leaq	-1(%rbp), %rsi
	divq	%rcx
	cmpq	$1, %rdx
	sbbq	$-1, %rax
	cmpq	$32, %rax
	ja	.L1360
	mulq	%rcx
	jo	.L1363
	cmpq	%rax, %rsi
	jb	.L1360
	leaq	-1(%rax), %rsi
	movq	%rax, %rbp
.L1360:
	cmpq	%rbx, %rcx
	jb	.L1376
.L1363:
	movabsq	$576460752303423486, %rax
	cmpq	%rsi, %rax
	jb	.L1364
	leaq	0(%rbp,%rbp,4), %r13
	cmpq	$32, %rbp
	ja	.L1365
	addq	$1, %r13
	movq	%r13, %rax
.L1366:
	addq	%rax, %r13
	leaq	-1(%rbx), %rax
	subq	%rbp, %rax
	subq	%r13, %rax
	cmpq	%r12, %rax
	jb	.L1364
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
.L1373:
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L1365:
	movq	%rbp, %r14
	shrq	%r14
	cmpq	$65, %rbp
	ja	.L1367
	leaq	1(%r14,%r14,4), %r15
.L1368:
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
	jb	.L1364
	addq	$1, %r13
	jmp	.L1366
.L1367:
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
	jmp	.L1368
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
	je	.L1486
	movq	$-2, %rax
	movq	%rdi, %r13
	movq	%rsi, %rdi
	subq	%rsi, %rax
	cmpq	%rcx, %rax
	jb	.L1486
	movl	512(%rsp), %eax
	movq	%rdx, %rbp
	leaq	1(%rsi,%rcx), %rdx
	xorl	$1, %eax
	andl	$1, %eax
	movb	%al, 56(%rsp)
	cmpq	%rsi, %r9
	jnb	.L1381
	testb	%al, %al
	jne	.L1414
.L1381:
	testq	%r9, %r9
	sete	%al
	testb	%al, 512(%rsp)
	jne	.L1414
	cmpq	%rcx, %r15
	jb	.L1414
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
.L1383:
	cmpq	%rdx, 504(%rsp)
	jnb	.L1667
	cmpb	$0, 56(%rsp)
	jne	.L1414
.L1667:
	movabsq	$2305843009213693951, %rax
	cmpq	%rdi, %rax
	jb	.L1486
	testq	%rdi, %rdi
	je	.L1668
	testq	%r13, %r13
	je	.L1486
.L1668:
	leaq	0(,%rdi,8), %rsi
	addq	%r13, %rsi
	jc	.L1486
	movabsq	$2305843009213693951, %rax
	cmpq	%rcx, %rax
	jb	.L1486
	testq	%rcx, %rcx
	je	.L1669
	testq	%rbp, %rbp
	je	.L1486
.L1669:
	leaq	0(,%rcx,8), %rax
	movq	%rax, %r8
	movq	%rax, 48(%rsp)
	addq	%rbp, %r8
	jc	.L1486
	cmpb	$0, 112(%rsp)
	jne	.L1486
	movq	120(%rsp), %rax
	addq	%r9, %rax
	jc	.L1486
	movabsq	$2305843009213693951, %r11
	movq	(%rsp), %rax
	orq	%r15, %rax
	cmpq	%rax, %r11
	jb	.L1486
	testq	%r15, %r15
	je	.L1670
	testq	%rbx, %rbx
	je	.L1486
.L1670:
	leaq	0(,%r15,8), %rax
	movq	%rbx, 152(%rsp)
	addq	%rbx, %rax
	jc	.L1486
	movabsq	$2305843009213693951, %r11
	cmpq	504(%rsp), %r11
	jb	.L1486
	cmpb	$0, 96(%rsp)
	jne	.L1486
	xorl	%r10d, %r10d
	movq	128(%rsp), %r11
	addq	496(%rsp), %r11
	setc	%r10b
	movq	%r10, %r11
	movq	%r11, 136(%rsp)
	testq	%r11, %r11
	jne	.L1486
	movq	24(%rsp), %r11
	cmpq	%r11, %r13
	jnb	.L1671
	cmpq	%rsi, %r9
	jb	.L1636
.L1671:
	movq	24(%rsp), %r11
	cmpq	%r11, %rbp
	jnb	.L1672
	cmpq	%r8, %r9
	jb	.L1636
.L1672:
	cmpq	%rax, %r13
	jnb	.L1673
	cmpq	%rsi, %rbx
	jb	.L1636
.L1673:
	cmpq	%rax, %rbp
	jnb	.L1674
	cmpq	%r8, %rbx
	jb	.L1636
.L1674:
	movq	16(%rsp), %r11
	cmpq	%r11, %r13
	jnb	.L1675
	cmpq	%rsi, 496(%rsp)
	jb	.L1636
.L1675:
	movq	16(%rsp), %rsi
	cmpq	%rsi, %rbp
	jnb	.L1676
	cmpq	%r8, 496(%rsp)
	jb	.L1636
.L1676:
	cmpq	%rax, %r9
	jnb	.L1677
	movq	24(%rsp), %rsi
	cmpq	%rsi, %rbx
	jb	.L1636
.L1677:
	cmpb	$0, 80(%rsp)
	jne	.L1636
	movq	16(%rsp), %rsi
	cmpq	%rsi, %rbx
	jnb	.L1678
	cmpq	%rax, 496(%rsp)
	jb	.L1636
.L1678:
	movq	%rdi, %r12
	testq	%rdi, %rdi
	jne	.L1407
	jmp	.L1408
	.p2align 4,,10
	.p2align 3
.L1409:
	subq	$1, %r12
	je	.L1408
.L1407:
	cmpq	$0, -8(%r13,%r12,8)
	je	.L1409
.L1408:
	testq	%rcx, %rcx
	je	.L1639
	movq	48(%rsp), %rax
	movq	%rcx, %r8
	leaq	-8(%rax), %r14
	jmp	.L1410
	.p2align 4,,10
	.p2align 3
.L1411:
	subq	$8, %r14
	subq	$1, %r8
	je	.L1639
.L1410:
	movq	0(%rbp,%r14), %rax
	testq	%rax, %rax
	je	.L1411
	leaq	0(,%r8,8), %rsi
	movq	%rsi, 64(%rsp)
	movl	512(%rsp), %esi
	testl	%esi, %esi
	je	.L1412
	cmpq	%r8, %r12
	jnb	.L1413
	cmpq	$0, (%rsp)
	je	.L1414
.L1415:
	cmpq	$1, (%rsp)
	je	.L1642
.L2006:
	movq	32(%rsp), %rsi
	movq	%r9, %rax
	movq	%rsi, %rdx
	subq	%r9, %rdx
	andl	$16, %edx
	movq	%rsi, %rdx
	je	.L1439
	leaq	16(%r9), %rax
	movups	%xmm0, (%r9)
	cmpq	%rsi, %rax
	je	.L1951
	.p2align 4,,10
	.p2align 3
.L1439:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L1439
.L1951:
	cmpq	$0, 72(%rsp)
	je	.L1441
	movq	88(%rsp), %rax
.L1438:
	movq	$0, (%r9,%rax,8)
.L1441:
	testq	%r15, %r15
	je	.L1417
.L1416:
	cmpq	$1, %r15
	je	.L1643
	movq	%r15, %rdx
	movq	%rbx, %rax
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rbx,%rdx), %rsi
	andl	$16, %edx
	je	.L1446
	leaq	16(%rbx), %rax
	movups	%xmm0, (%rbx)
	cmpq	%rax, %rsi
	je	.L1950
	.p2align 4,,10
	.p2align 3
.L1446:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rsi
	jne	.L1446
.L1950:
	testb	$1, %r15b
	je	.L1417
	movq	%r15, %rax
	andq	$-2, %rax
.L1445:
	movq	$0, (%rbx,%rax,8)
.L1417:
	cmpq	%r8, %r12
	jb	.L1443
.L1421:
	xorl	%esi, %esi
	xorl	%edx, %edx
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
.L1444:
	movq	0(%rbp,%rsi,8), %rax
	testq	%rax, %rax
	je	.L1644
	testl	%r11d, %r11d
	jne	.L1457
	leaq	-1(%rax), %rdx
	testq	%rax, %rdx
	jne	.L1457
	rep bsfq	%rax, %rax
	movslq	%eax, %rdx
	leaq	1(%rsi), %rax
	cmpq	%rax, %r8
	je	.L1458
	cmpq	$0, 0(%rbp,%rax,8)
	je	.L1998
.L1457:
	cmpq	$31, %r8
	jbe	.L1477
	movq	0(%rbp), %rdx
	testq	%rdx, %rdx
	jne	.L1965
	addq	$8, %rbp
	xorl	%eax, %eax
	jmp	.L1480
	.p2align 4,,10
	.p2align 3
.L2000:
	cmpq	$0, 0(%rbp)
	leaq	8(%rbp), %rsi
	jne	.L1999
	movq	%rsi, %rbp
.L1480:
	movq	%rax, %r10
	addq	$1, %rax
	cmpq	%r8, %rax
	jne	.L2000
	leaq	8(%r13), %rsi
	cmpq	%rsi, %rbx
	jne	.L2001
	.p2align 4,,10
	.p2align 3
.L1484:
	movq	0(%r13,%rdx,8), %rsi
	movq	%rsi, (%rbx,%rdx,8)
	movq	%rdx, %rsi
	addq	$1, %rdx
	cmpq	%rsi, %r10
	jne	.L1484
	.p2align 4,,10
	.p2align 3
.L1485:
	movq	%rdi, %rsi
	leaq	0(,%rax,8), %rdx
	subq	%rax, %r15
	subq	%rax, %rcx
	subq	%rax, %rsi
	addq	%rdx, %rbx
	addq	%rdx, %r13
	cmpq	$-1, %rsi
	je	.L1486
	movq	$-2, %rdx
	subq	%rdi, %rdx
	addq	%rax, %rdx
	cmpq	%rcx, %rdx
	jb	.L1486
	leaq	1(%rsi,%rcx), %rdx
	cmpq	%rsi, (%rsp)
	jnb	.L1666
	cmpb	$0, 56(%rsp)
	jne	.L1414
.L1666:
	cmpq	%rcx, %r15
	jb	.L1414
	movq	%rsi, %rdi
	jmp	.L1383
	.p2align 4,,10
	.p2align 3
.L1486:
	movl	$-1, %eax
.L1377:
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
.L1998:
	movq	%rsi, %r10
	movl	$1, %r11d
.L1456:
	leaq	1(%rax), %rsi
	cmpq	%r8, %rsi
	jne	.L1444
	cmpl	$1, %r11d
	jne	.L1457
	movq	%r10, %rsi
.L1458:
	movq	%r12, %rcx
	subq	%rsi, %rcx
	je	.L1459
	testq	%rdx, %rdx
	jne	.L1460
	leaq	-1(%rcx), %rax
	cmpq	$2, %rax
	jbe	.L1461
	leaq	8(,%rsi,8), %rax
	movq	104(%rsp), %r9
	leaq	0(%r13,%rax), %rdi
	cmpq	%rdi, %r9
	jne	.L2002
.L1461:
	movq	104(%rsp), %r9
	leaq	0(%r13,%rsi,8), %r8
	xorl	%eax, %eax
.L1465:
	movq	(%r8,%rax,8), %rdi
	movq	%rdi, (%r9,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L1465
.L1466:
	testq	%rsi, %rsi
	je	.L1437
.L1459:
	leaq	-1(%rsi), %rax
	cmpq	$2, %rax
	jbe	.L1964
	leaq	8(%r13), %rax
	cmpq	%rax, %rbx
	jne	.L2003
.L1964:
	movq	136(%rsp), %rax
.L1475:
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jne	.L1475
.L1476:
	testq	%rdx, %rdx
	jne	.L1471
.L1437:
	xorl	%eax, %eax
	jmp	.L1377
	.p2align 4,,10
	.p2align 3
.L1644:
	movq	%rsi, %rax
	jmp	.L1456
	.p2align 4,,10
	.p2align 3
.L1413:
	leaq	1(%r12), %rsi
	movq	(%rsp), %r11
	subq	%r8, %rsi
	cmpq	%rsi, %r11
	jb	.L1414
	cmpq	%rdx, 504(%rsp)
	jb	.L2004
	.p2align 4,,10
	.p2align 3
.L1412:
	cmpq	%r8, %r12
	je	.L2005
	cmpq	$0, (%rsp)
	je	.L1441
	cmpq	$1, (%rsp)
	jne	.L2006
.L1642:
	xorl	%eax, %eax
	jmp	.L1438
	.p2align 4,,10
	.p2align 3
.L1639:
	movl	$-3, %eax
	jmp	.L1377
	.p2align 4,,10
	.p2align 3
.L1999:
	cmpq	$2, %r10
	jbe	.L1484
	leaq	8(%r13), %rsi
	cmpq	%rsi, %rbx
	je	.L1484
	.p2align 4,,10
	.p2align 3
.L2001:
	movq	%rax, %rsi
	shrq	%rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L1482:
	movdqu	0(%r13,%rdx), %xmm4
	movups	%xmm4, (%rbx,%rdx)
	addq	$16, %rdx
	cmpq	%rsi, %rdx
	jne	.L1482
	movq	%rax, %rdx
	andq	$-2, %rdx
	testb	$1, %al
	je	.L1485
	movq	0(%r13,%rdx,8), %rsi
	movq	%rsi, (%rbx,%rdx,8)
	jmp	.L1485
	.p2align 4,,10
	.p2align 3
.L2004:
	movq	%r8, %rdi
	movq	%r8, 16(%rsp)
	movq	%r11, %r9
	movq	144(%rsp), %r8
	cmpq	%rdi, %r12
	jne	.L1414
	testq	%rax, %rax
	jns	.L1414
.L1419:
	testq	%r9, %r9
	je	.L1428
	cmpq	$1, %r8
	je	.L1640
	movq	32(%rsp), %rax
	movq	104(%rsp), %rdi
	pxor	%xmm0, %xmm0
	subq	%rdi, %rax
	testb	$16, %al
	jne	.L1918
	movq	176(%rsp), %rax
.L1426:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 32(%rsp)
	jne	.L1426
.L1942:
	andl	$1, %r8d
	je	.L1428
.L1425:
	movq	104(%rsp), %rax
	movq	88(%rsp), %rdi
	movq	$0, (%rax,%rdi,8)
.L1428:
	cmpq	%r15, 16(%rsp)
	jnb	.L1424
	movq	16(%rsp), %rdi
	movq	%r15, %rax
	subq	%rdi, %rax
	cmpq	$1, %rax
	je	.L1641
	movq	64(%rsp), %rdi
	movq	%rax, %rcx
	pxor	%xmm0, %xmm0
	shrq	%rcx
	salq	$4, %rcx
	leaq	(%rbx,%rdi), %rdx
	leaq	(%rcx,%rdx), %rsi
	andl	$16, %ecx
	je	.L1432
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rsi, %rdx
	je	.L1941
.L1432:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rsi, %rdx
	jne	.L1432
.L1941:
	testb	$1, %al
	je	.L1424
	movq	16(%rsp), %rdi
	andq	$-2, %rax
	addq	%rdi, %rax
.L1431:
	movq	$0, (%rbx,%rax,8)
.L1424:
	movq	64(%rsp), %rax
	movq	16(%rsp), %rcx
	subq	$8, %rax
	jmp	.L1430
.L1435:
	subq	$8, %rax
	subq	$1, %rcx
	je	.L1434
.L1430:
	movq	0(%r13,%rax), %rdx
	cmpq	0(%rbp,%rax), %rdx
	je	.L1435
	cmpq	%rdx, 0(%rbp,%rax)
	jb	.L1434
	movq	%rbx, %rdi
	movq	%r13, %rsi
	movq	%r12, %rcx
#APP
# 75 "/workspace/scratch/cba11bfbf5bc/Kru-R144/runtime/bigint53/kru_bigint53.c" 1
	rep movsq
# 0 "" 2
#NO_APP
	xorl	%eax, %eax
	jmp	.L1377
	.p2align 4,,10
	.p2align 3
.L1414:
	movl	$-4, %eax
	jmp	.L1377
.L1643:
	xorl	%eax, %eax
	jmp	.L1445
.L1636:
	movl	$-2, %eax
	jmp	.L1377
.L2005:
	testq	%rax, %rax
	js	.L1954
	cmpq	$0, (%rsp)
	jne	.L1415
	testq	%r15, %r15
	jne	.L1416
	jmp	.L1421
	.p2align 4,,10
	.p2align 3
.L1443:
	testq	%r12, %r12
	je	.L1437
	leaq	-1(%r12), %rax
	cmpq	$2, %rax
	jbe	.L1957
	leaq	8(%r13), %rax
	cmpq	%rax, %rbx
	jne	.L2007
.L1957:
	movq	136(%rsp), %rax
.L1454:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r12
	jne	.L1454
	xorl	%eax, %eax
	jmp	.L1377
	.p2align 4,,10
	.p2align 3
.L1477:
	movq	%r8, %rax
	movq	%r8, 16(%rsp)
	movq	(%rsp), %r9
	movq	144(%rsp), %r8
	cmpq	$1, %rax
	jne	.L1478
	movq	0(%rbp), %rcx
	movq	136(%rsp), %rdx
	movq	104(%rsp), %rsi
.L1488:
	movq	-8(%r13,%r12,8), %rax
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R144/runtime/bigint53/kru_bigint53.c" 1
	divq %rcx
# 0 "" 2
#NO_APP
	movq	%rax, -8(%rsi,%r12,8)
	subq	$1, %r12
	jne	.L1488
	movq	%rdx, (%rbx)
	xorl	%eax, %eax
	jmp	.L1377
.L1965:
	movq	%r8, 16(%rsp)
	movq	(%rsp), %r9
	movq	144(%rsp), %r8
.L1478:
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
	jb	.L1489
.L1505:
	movq	224(%rsp), %rax
	movq	48(%rsp), %rdi
	addq	496(%rsp), %rdi
	bsrq	(%rax), %rax
	xorq	$63, %rax
	movq	%rax, %r10
	movl	%eax, %r9d
	testl	%eax, %eax
	jne	.L1490
	movq	16(%rsp), %rsi
	leaq	-1(%rsi), %rcx
	cmpq	$2, %rcx
	jbe	.L1659
	leaq	8(%rbp), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, 496(%rsp)
	jne	.L2008
	movq	496(%rsp), %r8
.L1595:
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%r8,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jne	.L1595
.L1596:
	cmpq	$3, %r12
	jbe	.L1661
	leaq	8(%r13), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, %rdi
	jne	.L2009
.L1600:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rdi,%rax,8)
	addq	$1, %rax
	cmpq	%r12, %rax
	jb	.L1600
.L1601:
	movq	16(%rsp), %rax
	movq	$0, (%rdi,%r12,8)
	subq	%rax, %r12
	movq	%r12, 56(%rsp)
	movq	%r12, %rdx
	jmp	.L1591
.L1490:
	movq	%rdi, (%rsp)
	movl	$64, %r8d
	movq	16(%rsp), %r11
	xorl	%edx, %edx
	movq	496(%rsp), %r15
	subl	%eax, %r8d
	xorl	%eax, %eax
.L1589:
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
	jne	.L1589
	movq	(%rsp), %rdi
	xorl	%edx, %edx
	xorl	%r11d, %r11d
.L1590:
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
	jb	.L1590
	movq	16(%rsp), %rax
	movq	%rsi, (%rdi,%r12,8)
	subq	%rax, %r12
	leaq	-1(%rax), %rcx
	movq	%r12, 56(%rsp)
	movq	%r12, %rdx
.L1591:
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
.L1611:
	movq	24(%rsp), %rax
	movq	72(%rsp), %rdi
	movq	(%rax), %rdx
	movq	(%rdi), %r8
	movq	-8(%rax), %rax
	cmpq	%rdx, %r8
	je	.L2010
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R144/runtime/bigint53/kru_bigint53.c" 1
	divq %r8
# 0 "" 2
#NO_APP
	xorl	%ebx, %ebx
	movq	%rax, %r10
	movq	%rdx, %rcx
	movq	%rax, %r14
	xorl	%r15d, %r15d
.L1603:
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
	jnc	.L1604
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
	jmp	.L1607
	.p2align 4,,10
	.p2align 3
.L1605:
	movq	(%rsp), %r12
	movq	8(%rsp), %r13
	movq	%rbp, %rax
	addq	%rsi, %r12
	adcq	%rdi, %r13
	mulq	%r10
	cmpq	%rax, %rsi
	sbbq	%rdx, %rdi
	jnc	.L1996
	movq	%r12, %rsi
	movq	%r13, %rdi
.L1607:
	subq	$1, %r10
	addq	%r8, %rcx
	adcq	%r9, %rbx
	xorl	%eax, %eax
	xorl	%r15d, %r15d
	cmpq	%rcx, %r11
	sbbq	%rbx, %rax
	movq	%r10, %r14
	jnc	.L1605
.L1996:
	movq	32(%rsp), %r12
	movq	496(%rsp), %r13
.L1604:
	movq	%r11, (%rsp)
	movq	16(%rsp), %rbp
	xorl	%ecx, %ecx
	xorl	%r8d, %r8d
	xorl	%ebx, %ebx
	movq	%r10, %r9
	.p2align 4,,10
	.p2align 3
.L1606:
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
	jne	.L1606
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
	jc	.L2011
.L1609:
	movq	56(%rsp), %rax
	movq	104(%rsp), %rdi
	subq	$8, %r12
	subq	$8, 24(%rsp)
	movq	%r10, (%rdi,%rax,8)
	subq	$1, %rax
	movq	%rax, 56(%rsp)
	cmpq	$-1, %rax
	jne	.L1611
	movq	96(%rsp), %r10
	movq	80(%rsp), %rdi
	movl	88(%rsp), %r9d
	movq	480(%rsp), %rbx
	movq	112(%rsp), %rcx
	testl	%r10d, %r10d
	je	.L1612
	movl	$64, %esi
	subl	%r10d, %esi
	cmpq	$1, %rcx
	jbe	.L1979
	movq	496(%rsp), %rax
	movq	48(%rsp), %rcx
	leaq	8(%rax,%rcx), %rdx
	movq	%rbx, %rax
	subq	%rdx, %rax
	cmpq	$8, %rax
	ja	.L2012
.L1979:
	movq	136(%rsp), %rax
	movq	16(%rsp), %r10
.L1617:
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
	jne	.L1617
	xorl	%eax, %eax
	jmp	.L1377
	.p2align 4,,10
	.p2align 3
.L1460:
	movq	104(%rsp), %rdi
	movq	%rsi, %rcx
	movl	%edx, %r8d
	leaq	1(%rsi), %rax
	negq	%rcx
	movl	$64, %r10d
	leaq	(%rdi,%rcx,8), %r9
	subl	%edx, %r10d
	jmp	.L1470
.L2013:
	movq	0(%r13,%rax,8), %r11
	movl	%r10d, %ecx
	salq	%cl, %r11
	movq	%r11, %rcx
	orq	%rdi, %rcx
	movq	%rcx, -8(%r9,%rax,8)
	leaq	1(%rax), %rcx
	cmpq	%rax, %r12
	je	.L1469
.L1468:
	movq	%rcx, %rax
.L1470:
	movq	-8(%r13,%rax,8), %rdi
	movl	%r8d, %ecx
	shrq	%cl, %rdi
	cmpq	%r12, %rax
	jb	.L2013
	movq	%rdi, -8(%r9,%rax,8)
	leaq	1(%rax), %rcx
	cmpq	%rax, %r12
	jne	.L1468
.L1469:
	testq	%rsi, %rsi
	jne	.L1459
.L1471:
	movq	$-1, %rax
	movl	%edx, %ecx
	salq	%cl, %rax
	notq	%rax
	andq	0(%r13,%rsi,8), %rax
	movq	%rax, (%rbx,%rsi,8)
	xorl	%eax, %eax
	jmp	.L1377
.L2007:
	movq	%r12, %rax
	movq	136(%rsp), %rdx
	shrq	%rax
	salq	$4, %rax
.L1450:
	movdqu	0(%r13,%rdx), %xmm5
	movups	%xmm5, (%rbx,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rax
	jne	.L1450
	movq	%r12, %rax
	andq	$-2, %rax
	andl	$1, %r12d
	je	.L1437
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	xorl	%eax, %eax
	jmp	.L1377
.L2003:
	movq	%rsi, %rax
	movq	136(%rsp), %rcx
	shrq	%rax
	salq	$4, %rax
.L1473:
	movdqu	0(%r13,%rcx), %xmm7
	movups	%xmm7, (%rbx,%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %rax
	jne	.L1473
	movq	%rsi, %rax
	andq	$-2, %rax
	testb	$1, %sil
	je	.L1476
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rbx,%rax,8)
	testq	%rdx, %rdx
	je	.L1437
	jmp	.L1471
.L2010:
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
	jnc	.L1603
	jmp	.L1604
.L2011:
	movq	16(%rsp), %rdi
	subq	$1, %r10
	xorl	%ecx, %ecx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L1610:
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
	jne	.L1610
	movq	24(%rsp), %rax
	addq	%rdx, (%rax)
	jmp	.L1609
.L1612:
	cmpq	$2, %rcx
	jbe	.L1981
	movq	496(%rsp), %rax
	movq	48(%rsp), %rcx
	leaq	8(%rax,%rcx), %rax
	cmpq	%rax, %rbx
	jne	.L2014
.L1981:
	movq	136(%rsp), %rax
	movq	16(%rsp), %rcx
.L1623:
	movq	(%rdi,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L1623
	xorl	%eax, %eax
	jmp	.L1377
	.p2align 4,,10
	.p2align 3
.L1489:
	movq	16(%rsp), %rsi
	movq	%r12, %rdi
	movq	%r9, 24(%rsp)
	movq	%r8, (%rsp)
	call	kru_big53_fast_div_scratch_limbs@PLT
	movq	(%rsp), %r8
	movq	24(%rsp), %r9
	subq	$1, %rax
	cmpq	504(%rsp), %rax
	jnb	.L1502
	movq	16(%rsp), %rsi
	cmpq	$63, %rsi
	jbe	.L1646
	xorl	%edi, %edi
	movl	$1, %ecx
	jmp	.L1501
	.p2align 4,,10
	.p2align 3
.L1500:
	addq	%rcx, %rcx
.L1501:
	xorl	%edx, %edx
	movq	%rsi, %rax
	divq	%rcx
	cmpq	$1, %rdx
	sbbq	$-1, %rax
	cmpq	$32, %rax
	ja	.L1496
	mulq	%rcx
	jo	.L1995
	leaq	-1(%rdi), %rdx
	cmpq	%rax, %rdx
	cmovnb	%rax, %rdi
.L1496:
	cmpq	%rsi, %rcx
	jb	.L1500
.L1995:
	movq	%rdi, %rax
	movq	%rdi, (%rsp)
	leaq	0(,%rdi,8), %rdi
	salq	$4, %rax
	movq	%rdi, 96(%rsp)
	addq	496(%rsp), %rdi
	movq	%rax, 72(%rsp)
.L1495:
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
	jb	.L1502
	movq	224(%rsp), %rax
	bsrq	(%rax), %rax
	xorq	$63, %rax
	movq	%rax, 256(%rsp)
	movl	%eax, 56(%rsp)
	testq	%r11, %r11
	je	.L1515
	movq	%r11, %rax
	shrq	%rax
	salq	$4, %rax
	movq	%rax, %rcx
	addq	496(%rsp), %rax
	cmpq	$1, %r11
	je	.L1928
	movq	%rax, %rdx
	subq	496(%rsp), %rdx
	pxor	%xmm0, %xmm0
	andl	$16, %edx
	je	.L1969
	movq	496(%rsp), %rdx
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	movq	%rdx, 160(%rsp)
	cmpq	%rax, %rdx
	je	.L1949
.L1511:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rax, %rdx
	jne	.L1511
.L1949:
	movq	%r11, %rax
	andq	$-2, %rax
	testb	$1, %r11b
	je	.L1512
	movq	496(%rsp), %rdx
	movq	$0, (%rdx,%rax,8)
.L1512:
	leaq	(%rcx,%rdi), %rsi
	andl	$16, %ecx
	pxor	%xmm0, %xmm0
	movq	%rdi, %rdx
	je	.L1513
	leaq	16(%rdi), %rdx
	movups	%xmm0, (%rdi)
	cmpq	%rdx, %rsi
	je	.L1948
.L1513:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdx, %rsi
	jne	.L1513
.L1948:
	testb	$1, %r11b
	je	.L1515
.L1510:
	movq	$0, (%rdi,%rax,8)
.L1515:
	movl	256(%rsp), %eax
	leaq	0(,%r11,8), %rsi
	testl	%eax, %eax
	je	.L2015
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
.L1517:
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
	jne	.L1517
	movq	128(%rsp), %rsi
	xorl	%edx, %edx
	leaq	(%rdi,%rsi), %rax
	movq	%rax, 120(%rsp)
	xorl	%eax, %eax
.L1518:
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
	jb	.L1518
	movq	80(%rsp), %rcx
	movq	128(%rsp), %rsi
	movq	%rax, -8(%rdi,%rcx)
.L1519:
	movq	(%rsp), %rdx
	movl	$1, %eax
	testq	%rdx, %rdx
	cmovne	%rdx, %rax
	movq	%rax, 120(%rsp)
	movq	%rax, %rcx
	cmpq	$1, %rdx
	jbe	.L1648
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
	je	.L1531
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rax, %rcx
	je	.L1947
.L1531:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L1531
.L1947:
	movq	120(%rsp), %rax
	testb	$1, %al
	je	.L1532
	andq	$-2, %rax
.L1530:
	movq	24(%rsp), %rcx
	movq	$0, (%rcx,%rax,8)
.L1532:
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
	jne	.L1570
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
.L1569:
	cmpq	$1, 288(%rsp)
	jbe	.L1649
	movq	240(%rsp), %rdi
	movq	%r12, %rax
	movq	%rdi, %rdx
	subq	%r12, %rdx
	andl	$16, %edx
	je	.L1988
	leaq	16(%r12), %rax
	movups	%xmm0, (%r12)
	cmpq	%rdi, %rax
	je	.L1946
.L1988:
	movq	%rdi, %rdx
.L1539:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L1539
.L1946:
	testb	$1, 320(%rsp)
	je	.L1540
	movq	368(%rsp), %rax
.L1538:
	movq	$0, (%r12,%rax,8)
.L1540:
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L1542:
	leaq	0(%rbp,%rax), %rdx
	cmpq	%rdx, %r10
	jb	.L1541
	movq	(%r15,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
.L1541:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L1542
	xorl	%eax, %eax
	cmpq	$3, %rbx
	jbe	.L1543
	cmpq	$8, 280(%rsp)
	jne	.L2016
.L1543:
	movq	96(%rsp), %rdi
	leaq	(%r12,%rdi), %rdx
.L1546:
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rdx,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L1546
.L1547:
	xorl	%eax, %eax
	jmp	.L1549
	.p2align 4,,10
	.p2align 3
.L2018:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jnb	.L2017
.L1549:
	movq	0(%r13,%rax,8), %rcx
	testq	%rcx, %rcx
	je	.L2018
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
	jne	.L1972
.L1562:
	movq	128(%rsp), %rax
	movq	80(%rsp), %rcx
	cmpq	%rcx, %rax
	cmovbe	%rax, %rcx
	xorl	%eax, %eax
	jmp	.L1568
	.p2align 4,,10
	.p2align 3
.L2020:
	movq	(%r14,%rax,8), %rdx
	movq	%rdx, (%r11,%rax,8)
.L1566:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jnb	.L2019
.L1568:
	leaq	0(%rbp,%rax), %rdx
	cmpq	%rcx, %rdx
	jb	.L2020
	cmpq	$0, (%r14,%rax,8)
	je	.L1566
.L1972:
	movq	184(%rsp), %r14
	movq	80(%rsp), %r12
	movq	192(%rsp), %r8
	movq	200(%rsp), %r13
	movq	208(%rsp), %rbp
	movq	128(%rsp), %r9
	movq	480(%rsp), %rbx
	movq	488(%rsp), %r15
.L1502:
	testq	%r9, %r9
	je	.L1494
	cmpq	$1, %r8
	je	.L1657
	movq	32(%rsp), %rax
	movq	104(%rsp), %rdi
	pxor	%xmm0, %xmm0
	subq	%rdi, %rax
	testb	$16, %al
	jne	.L1937
	movq	176(%rsp), %rax
.L1583:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 32(%rsp)
	jne	.L1583
.L1944:
	andl	$1, %r8d
	je	.L1494
.L1582:
	movq	104(%rsp), %rax
	movq	88(%rsp), %rdi
	movq	$0, (%rax,%rdi,8)
.L1494:
	testq	%r15, %r15
	je	.L1505
	cmpq	$1, %r15
	je	.L1658
	movq	%r15, %rax
	pxor	%xmm0, %xmm0
	shrq	%rax
	salq	$4, %rax
	leaq	(%rbx,%rax), %rdx
	testb	$16, %al
	jne	.L1938
	movq	152(%rsp), %rax
.L1586:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L1586
.L1943:
	testb	$1, %r15b
	je	.L1505
	movq	%r15, %rax
	andq	$-2, %rax
.L1585:
	movq	$0, (%rbx,%rax,8)
	jmp	.L1505
.L2019:
	movq	384(%rsp), %rax
	subq	%rbx, %rbp
	addq	%rax, %r11
	addq	%rax, %r15
	subq	$1, 336(%rsp)
	jne	.L1569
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
.L1570:
	movl	256(%rsp), %r10d
	testl	%r10d, %r10d
	je	.L2021
	movl	56(%rsp), %ecx
	movl	$64, %edx
	movq	%rbx, %rdi
	leaq	1(%r11), %rax
	subq	%rsi, %rdi
	movq	24(%rsp), %rsi
	subl	%ecx, %edx
	movl	%edx, 72(%rsp)
	jmp	.L1574
.L2022:
	movq	(%rsi,%rax,8), %r10
	movzbl	72(%rsp), %ecx
	salq	%cl, %r10
	orq	%r10, %rdx
	movq	%rdx, -8(%rdi,%rax,8)
	leaq	1(%rax), %rdx
	cmpq	%rax, (%rsp)
	je	.L1573
.L1572:
	movq	%rdx, %rax
.L1574:
	movzbl	56(%rsp), %ecx
	movq	-8(%rsi,%rax,8), %rdx
	shrq	%cl, %rdx
	movq	(%rsp), %rcx
	cmpq	%rcx, %rax
	jb	.L2022
	movq	%rdx, -8(%rdi,%rax,8)
	leaq	1(%rax), %rdx
	cmpq	%rax, (%rsp)
	jne	.L1572
.L1573:
	xorl	%eax, %eax
	testq	%r11, %r11
	je	.L1437
.L1575:
	movq	24(%rsp), %rdi
	cmpq	$0, (%rdi,%rax,8)
	jne	.L1502
	addq	$1, %rax
	cmpq	%rax, %r11
	jne	.L1575
	xorl	%eax, %eax
	jmp	.L1377
	.p2align 4,,10
	.p2align 3
.L2017:
	cmpq	$1, %rbx
	jbe	.L1665
	movq	272(%rsp), %rdi
	movq	216(%rsp), %rdx
	subq	%rdi, %rdx
	movq	%rdi, %rax
	andl	$16, %edx
	je	.L1551
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	cmpq	%rax, 216(%rsp)
	je	.L1945
.L1551:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 216(%rsp)
	jne	.L1551
.L1945:
	testb	$1, 120(%rsp)
	je	.L1552
	movq	328(%rsp), %rax
.L1627:
	movq	$0, (%r14,%rax,8)
.L1552:
	movq	%rbx, %rax
	jmp	.L1553
.L1555:
	movq	(%r12,%rax,8), %rdx
	movq	(%rsi,%rax,8), %rdi
	cmpq	%rdi, %rdx
	jne	.L2023
.L1553:
	subq	$1, %rax
	jnb	.L1555
	xorl	%edx, %edx
.L1554:
	xorl	%eax, %eax
	cmpq	$3, %rbx
	jbe	.L1559
	cmpq	$-8, 312(%rsp)
	jne	.L2024
.L1559:
	movq	(%r12,%rax,8), %rdi
	movq	%rdi, 0(%r13,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L1559
.L1560:
	cmpl	$-1, %edx
	je	.L1562
	xorl	%edi, %edi
.L1561:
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
	jb	.L1561
	movq	168(%rsp), %rdi
	cmpq	%rax, %r9
	sbbq	%rdx, %rdi
	jc	.L1972
	movq	$1, (%r14)
	jmp	.L1562
.L2016:
	movq	264(%rsp), %rdx
	movq	352(%rsp), %rcx
	movq	248(%rsp), %rdi
.L1544:
	movdqu	(%rdx,%rax), %xmm6
	movups	%xmm6, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rdi, %rax
	jne	.L1544
	testb	$1, 120(%rsp)
	je	.L1547
	movq	112(%rsp), %rax
	movq	144(%rsp), %rdi
	movq	(%rax), %rax
	movq	%rax, (%rdi)
	jmp	.L1547
.L2024:
	movq	264(%rsp), %rdi
	movq	248(%rsp), %r8
.L1557:
	movdqu	(%r12,%rax), %xmm7
	movups	%xmm7, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%r8, %rax
	jne	.L1557
	testb	$1, 120(%rsp)
	je	.L1560
	movq	360(%rsp), %rax
	movq	112(%rsp), %rdi
	movq	(%r12,%rax), %rax
	movq	%rax, (%rdi)
	jmp	.L1560
.L1434:
	movq	%rbx, %rdx
#APP
# 52 "/workspace/scratch/cba11bfbf5bc/Kru-R144/runtime/bigint53/kru_bigint53.c" 1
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
	jmp	.L1377
.L2023:
	cmpq	%rdx, %rdi
	sbbl	%edx, %edx
	andl	$2, %edx
	subl	$1, %edx
	jmp	.L1554
.L2012:
	movq	16(%rsp), %rax
	movd	%esi, %xmm3
	movd	%r9d, %xmm0
	movq	136(%rsp), %rcx
	shrq	%rax
	salq	$4, %rax
.L1614:
	movdqu	(%rdx,%rcx), %xmm1
	movdqu	(%rdi,%rcx), %xmm2
	psllq	%xmm3, %xmm1
	psrlq	%xmm0, %xmm2
	por	%xmm2, %xmm1
	movups	%xmm1, (%rbx,%rcx)
	addq	$16, %rcx
	cmpq	%rax, %rcx
	jne	.L1614
	movq	16(%rsp), %rax
	movq	%rax, %r8
	andq	$-2, %r8
	testb	$1, %al
	je	.L1437
	movq	8(%rdi,%r8,8), %rax
	movq	(%rdi,%r8,8), %rdx
	movl	%esi, %ecx
	salq	%cl, %rax
	movl	%r10d, %ecx
	shrq	%cl, %rdx
	orq	%rdx, %rax
	movq	%rax, (%rbx,%r8,8)
	xorl	%eax, %eax
	jmp	.L1377
.L2014:
	movq	16(%rsp), %rax
	movq	136(%rsp), %rdx
	shrq	%rax
	salq	$4, %rax
.L1620:
	movdqu	(%rdi,%rdx), %xmm3
	movups	%xmm3, (%rbx,%rdx)
	addq	$16, %rdx
	cmpq	%rax, %rdx
	jne	.L1620
	movq	16(%rsp), %rcx
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L1437
	movq	(%rdi,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	xorl	%eax, %eax
	jmp	.L1377
.L2008:
	movq	%rsi, %rdx
	movq	496(%rsp), %rsi
	shrq	%rdx
	salq	$4, %rdx
.L1593:
	movdqu	0(%rbp,%rax), %xmm5
	movups	%xmm5, (%rsi,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L1593
	movq	16(%rsp), %rdx
	movq	%rdx, %rax
	andq	$-2, %rax
	andl	$1, %edx
	je	.L1596
	movq	0(%rbp,%rax,8), %rdx
	movq	496(%rsp), %rsi
	movq	%rdx, (%rsi,%rax,8)
	jmp	.L1596
.L2009:
	movq	%r12, %rdx
	shrq	%rdx
	salq	$4, %rdx
.L1598:
	movdqu	0(%r13,%rax), %xmm6
	movups	%xmm6, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L1598
	movq	%r12, %rax
	andq	$-2, %rax
	testb	$1, %r12b
	je	.L1601
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rdi,%rax,8)
	jmp	.L1601
.L1659:
	movq	496(%rsp), %r8
	xorl	%eax, %eax
	jmp	.L1595
.L1661:
	xorl	%eax, %eax
	jmp	.L1600
.L2002:
	movq	%rcx, %rdi
	leaq	-8(%r13,%rax), %r8
	xorl	%eax, %eax
	shrq	%rdi
	salq	$4, %rdi
.L1462:
	movdqu	(%r8,%rax), %xmm3
	movups	%xmm3, (%r9,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdi
	jne	.L1462
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L1466
	leaq	(%rax,%rsi), %rcx
	movq	104(%rsp), %rdi
	movq	0(%r13,%rcx,8), %rcx
	movq	%rcx, (%rdi,%rax,8)
	jmp	.L1466
.L2015:
	movq	16(%rsp), %rax
	leaq	-1(%rax), %rcx
	cmpq	$2, %rcx
	jbe	.L2025
	movq	496(%rsp), %rax
	leaq	8(%rbp), %rdx
	addq	%rsi, %rax
	cmpq	%rdx, %rax
	jne	.L2026
.L1520:
	xorl	%edx, %edx
.L1523:
	movq	0(%rbp,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, 16(%rsp)
	jne	.L1523
	jmp	.L1524
.L2026:
	movq	16(%rsp), %rdx
	shrq	%rdx
	movq	%rdx, %rcx
	xorl	%edx, %edx
	salq	$4, %rcx
.L1521:
	movdqu	0(%rbp,%rdx), %xmm2
	movups	%xmm2, (%rax,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rcx
	jne	.L1521
	movq	16(%rsp), %rcx
	movq	%rcx, %rdx
	andq	$-2, %rdx
	andl	$1, %ecx
	je	.L1524
	movq	0(%rbp,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
.L1524:
	leaq	(%rdi,%rsi), %rax
	cmpq	$3, %r12
	jbe	.L1525
	leaq	8(%r13), %rdx
	cmpq	%rdx, %rax
	jne	.L2027
.L1525:
	xorl	%edx, %edx
.L1528:
	movq	0(%r13,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	addq	$1, %rdx
	cmpq	%r12, %rdx
	jb	.L1528
.L1529:
	movq	80(%rsp), %rax
	movq	$0, -8(%rdi,%rax)
	jmp	.L1519
.L2027:
	movq	%r12, %rdx
	shrq	%rdx
	movq	%rdx, %rcx
	xorl	%edx, %edx
	salq	$4, %rcx
.L1526:
	movdqu	0(%r13,%rdx), %xmm7
	movups	%xmm7, (%rax,%rdx)
	addq	$16, %rdx
	cmpq	%rcx, %rdx
	jne	.L1526
	movq	%r12, %rdx
	andq	$-2, %rdx
	testb	$1, %r12b
	je	.L1529
	movq	0(%r13,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	jmp	.L1529
.L1969:
	movq	160(%rsp), %rdx
	jmp	.L1511
.L1938:
	leaq	16(%rbx), %rax
	movups	%xmm0, (%rbx)
	movq	%rax, 152(%rsp)
	cmpq	%rdx, %rax
	jne	.L1586
	jmp	.L1943
.L1649:
	xorl	%eax, %eax
	jmp	.L1538
.L1918:
	movq	%rdi, %rax
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	movq	%rax, 176(%rsp)
	cmpq	%rax, 32(%rsp)
	jne	.L1426
	jmp	.L1942
.L1646:
	movq	$0, (%rsp)
	movq	496(%rsp), %rdi
	movq	$0, 72(%rsp)
	movq	$0, 96(%rsp)
	jmp	.L1495
.L1937:
	movq	%rdi, %rax
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	movq	%rax, 176(%rsp)
	cmpq	%rax, 32(%rsp)
	jne	.L1583
	jmp	.L1944
.L1640:
	movq	$0, 88(%rsp)
	jmp	.L1425
.L2025:
	movq	496(%rsp), %rax
	addq	%rsi, %rax
	jmp	.L1520
.L1928:
	movq	496(%rsp), %rax
	movq	$0, (%rax)
	xorl	%eax, %eax
	jmp	.L1510
.L1641:
	movq	%rdi, %rax
	jmp	.L1431
.L1665:
	xorl	%eax, %eax
	jmp	.L1627
.L1648:
	xorl	%eax, %eax
	jmp	.L1530
.L2021:
	movq	16(%rsp), %r10
	leaq	-1(%r10), %rcx
	cmpq	$2, %rcx
	jbe	.L1576
	movq	232(%rsp), %rax
	movq	72(%rsp), %rcx
	addq	%r11, %rax
	leaq	(%rcx,%rax,8), %rax
	leaq	16(%rdi,%rax), %rdx
	cmpq	%rdx, %rbx
	jne	.L2028
.L1576:
	movq	24(%rsp), %rax
	leaq	(%rax,%rsi), %rdx
	xorl	%eax, %eax
.L1580:
	movq	(%rdx,%rax,8), %rcx
	movq	16(%rsp), %rdi
	movq	%rcx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rdi, %rax
	jne	.L1580
	jmp	.L1573
.L2028:
	leaq	8(%rdi,%rax), %rdx
	movq	%r10, %rax
	shrq	%rax
	salq	$4, %rax
	movq	%rax, %rcx
	xorl	%eax, %eax
.L1577:
	movdqu	(%rdx,%rax), %xmm2
	movups	%xmm2, (%rbx,%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	jne	.L1577
	movq	16(%rsp), %rdi
	movq	%rdi, %rax
	andq	$-2, %rax
	andb	$1, %dil
	je	.L1573
	movq	24(%rsp), %rdi
	leaq	(%rdi,%rax,8), %rdx
	movq	(%rdx,%rsi), %rdx
	movq	%rdx, (%rbx,%rax,8)
	jmp	.L1573
.L1657:
	movq	$0, 88(%rsp)
	jmp	.L1582
.L1954:
	movq	%r8, 16(%rsp)
	movq	(%rsp), %r9
	movq	144(%rsp), %r8
	jmp	.L1419
	.p2align 4,,10
	.p2align 3
.L1658:
	xorl	%eax, %eax
	jmp	.L1585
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
	ja	.L2032
	leaq	1(%rdx,%rdx,4), %rdx
	cmpq	%rdx, %rax
	jb	.L2033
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
	jne	.L2031
	cmpq	%r13, %rbx
	jnb	.L2035
	movq	%rbx, %rax
	jmp	.L2036
	.p2align 4,,10
	.p2align 3
.L2136:
	addq	$1, %rax
	cmpq	%rax, %r13
	je	.L2035
.L2036:
	cmpq	$0, 0(%rbp,%rax,8)
	je	.L2136
	movl	$-1, %eax
.L2031:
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
.L2032:
	movq	%rdx, %r13
	andl	$1, %r13d
	jne	.L2033
	leaq	(%rdx,%rdx,2), %rdx
	cmpq	%rdx, %rax
	jb	.L2033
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
	jne	.L2031
	movq	40(%rsp), %rdx
	leaq	(%rdx,%rdx), %rdi
	leaq	(%rdi,%rdx), %r9
	movq	%rdi, 40(%rsp)
	leaq	1(%r9), %rax
	cmpq	%rax, 32(%rsp)
	jb	.L2033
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
	jne	.L2137
	.p2align 4,,10
	.p2align 3
.L2044:
	movq	(%r14,%rax,8), %rcx
	movq	%rcx, (%r15,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L2044
.L2046:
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
	jne	.L2138
	.p2align 4,,10
	.p2align 3
.L2050:
	movq	(%r8,%rax,8), %rcx
	movq	%rcx, (%rsi,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbx
	jne	.L2050
	.p2align 4,,10
	.p2align 3
.L2051:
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
	jne	.L2031
	movq	88(%rsp), %rax
	movq	32(%rsp), %rdx
	movq	48(%rsp), %r11
	movq	56(%rsp), %r10
	leaq	8(,%rax,8), %rsi
	xorl	%eax, %eax
	leaq	0(%rbp,%rsi), %rcx
	cmpq	%rcx, %r12
	jne	.L2139
	.p2align 4,,10
	.p2align 3
.L2052:
	movq	(%r11,%rax,8), %rcx
	movq	%rcx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L2052
	.p2align 4,,10
	.p2align 3
.L2055:
	movq	8(%rsp), %rax
	leaq	8(%rbp), %rcx
	addq	%rax, %r12
	xorl	%eax, %eax
	cmpq	%rcx, %r12
	jne	.L2140
	.p2align 4,,10
	.p2align 3
.L2059:
	movq	0(%rbp,%rax,8), %rcx
	movq	%rcx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L2059
.L2058:
	movq	8(%rsp), %rax
	movq	72(%rsp), %rdi
	movq	24(%rsp), %rsi
	addq	%rdi, %rax
	leaq	8(%rbp,%rax), %rcx
	cmpq	%rcx, %rsi
	jne	.L2141
	movq	%rsi, %rdx
	.p2align 4,,10
	.p2align 3
.L2060:
	movq	(%r10,%r13,8), %rax
	movq	%rax, (%rdx,%r13,8)
	addq	$1, %r13
	cmpq	%r13, %rbx
	jne	.L2060
.L2040:
	xorl	%eax, %eax
.L2143:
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
.L2137:
	movq	%rbx, %rdi
	shrq	$2, %rdi
	movq	%rdi, %rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L2045:
	movdqu	(%r14,%rax), %xmm0
	movups	%xmm0, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rsi, %rax
	jne	.L2045
	leaq	(%rdi,%rdi), %rax
	cmpq	%rax, %rdx
	je	.L2046
	salq	$4, %rdi
	movq	(%r14,%rdi), %rax
	movq	%rax, (%r15,%rdi)
	jmp	.L2046
	.p2align 4,,10
	.p2align 3
.L2138:
	addq	%rbp, %rcx
	.p2align 4,,10
	.p2align 3
.L2048:
	movdqu	(%r8,%rax), %xmm1
	movups	%xmm1, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rdi, %rax
	jne	.L2048
	movq	40(%rsp), %rax
	cmpq	%rax, %rbx
	je	.L2051
	movq	%rdx, %rax
	movq	8(%rsp), %rdi
	salq	$4, %rax
	movq	(%r8,%rax), %rsi
	leaq	(%r15,%rdi), %rcx
	movq	%rsi, (%rcx,%rax)
	jmp	.L2051
	.p2align 4,,10
	.p2align 3
.L2139:
	movq	%rbx, %rcx
	leaq	-8(%rbp,%rsi), %rdi
	shrq	$2, %rcx
	movq	%rcx, %rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L2053:
	movdqu	(%rdi,%rax), %xmm2
	movups	%xmm2, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rsi, %rax
	jne	.L2053
	leaq	(%rcx,%rcx), %rax
	cmpq	%rax, %rdx
	je	.L2055
	movq	%rcx, %rax
	salq	$4, %rax
	movq	(%r11,%rax), %rcx
	movq	%rcx, (%r12,%rax)
	jmp	.L2055
	.p2align 4,,10
	.p2align 3
.L2035:
	testq	%rbx, %rbx
	je	.L2040
	leaq	-1(%rbx), %rax
	cmpq	$2, %rax
	jbe	.L2066
	leaq	8(%rbp), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, %r12
	jne	.L2142
	.p2align 4,,10
	.p2align 3
.L2042:
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbx
	jne	.L2042
	xorl	%eax, %eax
	jmp	.L2143
	.p2align 4,,10
	.p2align 3
.L2141:
	addq	%rax, %rbp
	movq	%rdx, %rax
	movq	%rsi, %rcx
	salq	$4, %rax
	.p2align 4,,10
	.p2align 3
.L2061:
	movdqu	0(%rbp,%r13), %xmm4
	movups	%xmm4, (%rcx,%r13)
	addq	$16, %r13
	cmpq	%rax, %r13
	jne	.L2061
	movq	40(%rsp), %rax
	cmpq	%rax, %rbx
	je	.L2040
	salq	$4, %rdx
	movq	24(%rsp), %rbx
	movq	(%r10,%rdx), %rax
	movq	%rax, (%rbx,%rdx)
	xorl	%eax, %eax
	jmp	.L2143
	.p2align 4,,10
	.p2align 3
.L2140:
	movq	%rbx, %rsi
	shrq	$2, %rsi
	movq	%rsi, %rcx
	salq	$4, %rcx
	.p2align 4,,10
	.p2align 3
.L2057:
	movdqu	0(%rbp,%rax), %xmm3
	movups	%xmm3, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rax, %rcx
	jne	.L2057
	leaq	(%rsi,%rsi), %rax
	cmpq	%rax, %rdx
	je	.L2058
	salq	$4, %rsi
	movq	0(%rbp,%rsi), %rax
	movq	%rax, (%r12,%rsi)
	jmp	.L2058
	.p2align 4,,10
	.p2align 3
.L2142:
	movdqu	0(%rbp), %xmm5
	movq	%rbx, %rax
	shrq	%rax
	movups	%xmm5, (%r12)
	movdqu	16(%rbp), %xmm6
	movups	%xmm6, 16(%r12)
	cmpq	$2, %rax
	je	.L2039
	movdqu	32(%rbp), %xmm7
	movups	%xmm7, 32(%r12)
	cmpq	$3, %rax
	je	.L2039
	movdqu	48(%rbp), %xmm7
	movups	%xmm7, 48(%r12)
	cmpq	$4, %rax
	je	.L2039
	movdqu	64(%rbp), %xmm5
	movups	%xmm5, 64(%r12)
	cmpq	$5, %rax
	je	.L2039
	movdqu	80(%rbp), %xmm6
	movups	%xmm6, 80(%r12)
	cmpq	$6, %rax
	je	.L2039
	movdqu	96(%rbp), %xmm7
	movups	%xmm7, 96(%r12)
	cmpq	$7, %rax
	je	.L2039
	movdqu	112(%rbp), %xmm6
	movups	%xmm6, 112(%r12)
	cmpq	$8, %rax
	je	.L2039
	movdqu	128(%rbp), %xmm5
	movups	%xmm5, 128(%r12)
	cmpq	$9, %rax
	je	.L2039
	movdqu	144(%rbp), %xmm7
	movups	%xmm7, 144(%r12)
	cmpq	$10, %rax
	je	.L2039
	movdqu	160(%rbp), %xmm6
	movups	%xmm6, 160(%r12)
	cmpq	$11, %rax
	je	.L2039
	movdqu	176(%rbp), %xmm5
	movups	%xmm5, 176(%r12)
	cmpq	$12, %rax
	je	.L2039
	movdqu	192(%rbp), %xmm5
	movups	%xmm5, 192(%r12)
	cmpq	$13, %rax
	je	.L2039
	movdqu	208(%rbp), %xmm6
	movups	%xmm6, 208(%r12)
	cmpq	$14, %rax
	je	.L2039
	movdqu	224(%rbp), %xmm7
	movups	%xmm7, 224(%r12)
	cmpq	$16, %rax
	jne	.L2039
	movdqu	240(%rbp), %xmm7
	xorl	%eax, %eax
	movups	%xmm7, 240(%r12)
	jmp	.L2143
	.p2align 4,,10
	.p2align 3
.L2039:
	movq	%rbx, %rax
	andq	$-2, %rax
	andl	$1, %ebx
	je	.L2040
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	xorl	%eax, %eax
	jmp	.L2143
	.p2align 4,,10
	.p2align 3
.L2066:
	xorl	%eax, %eax
	jmp	.L2042
.L2033:
	movl	$-4, %eax
	jmp	.L2031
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
	jne	.L2147
	movq	%rdi, %r10
	leaq	0(,%rbp,8), %rdi
	leaq	2(%rdi), %rax
	movq	%rdi, 8(%rsp)
	cmpq	%rax, %rdx
	jb	.L2147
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
	je	.L2149
	cmpq	$1, %rbp
	je	.L2339
	movq	%rbp, %rdx
	movq	%r9, %rax
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rdx,%r9), %rcx
	andl	$16, %edx
	je	.L2153
	leaq	16(%r9), %rax
	movups	%xmm0, (%r9)
	cmpq	%rcx, %rax
	je	.L2330
	.p2align 4,,10
	.p2align 3
.L2153:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rcx, %rax
	jne	.L2153
.L2330:
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L2152
	movq	$0, 0(%r13,%rax,8)
.L2152:
	movq	16(%rsp), %rdx
	movq	%r12, %rax
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rdx,%r12), %rcx
	andl	$16, %edx
	je	.L2150
	leaq	16(%r12), %rax
	movups	%xmm0, (%r12)
	cmpq	%rax, %rcx
	je	.L2318
	.p2align 4,,10
	.p2align 3
.L2150:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L2150
.L2318:
	movq	16(%rsp), %rax
	testb	$1, %al
	je	.L2154
	andq	$-2, %rax
.L2149:
	movq	$0, (%r12,%rax,8)
.L2154:
	movq	24(%rsp), %rax
	leaq	(%r10,%rax), %rdi
	movq	8(%rsp), %rax
	leaq	(%r15,%rax), %rsi
	movq	%rbp, %rax
	jmp	.L2156
	.p2align 4,,10
	.p2align 3
.L2159:
	movq	(%rdi,%rax,8), %rdx
	movq	(%rsi,%rax,8), %rcx
	cmpq	%rcx, %rdx
	jne	.L2340
.L2156:
	subq	$1, %rax
	jnb	.L2159
.L2157:
	testq	%rbp, %rbp
	je	.L2341
	cmpq	$1, %rbp
	je	.L2228
	movq	%rbp, %rdx
	movq	%r13, %rax
	pcmpeqd	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rdx,%r13), %rcx
	andl	$16, %edx
	je	.L2166
	leaq	16(%r13), %rax
	movups	%xmm0, 0(%r13)
	cmpq	%rax, %rcx
	je	.L2329
	.p2align 4,,10
	.p2align 3
.L2166:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L2166
.L2329:
	testb	$1, %bpl
	je	.L2167
	movq	%rbp, %rax
	andq	$-2, %rax
.L2165:
	movq	$-1, 0(%r13,%rax,8)
.L2167:
	movq	%rbp, %rdi
	movq	%r10, 72(%rsp)
	movq	%rsi, 64(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	cmpq	$32, %rbp
	movq	64(%rsp), %rsi
	movq	72(%rsp), %r10
	jbe	.L2168
	testq	%rax, %rax
	je	.L2162
.L2168:
	movq	32(%rsp), %rdi
	movq	%r10, 64(%rsp)
	cmpq	%rax, %rdi
	jb	.L2147
	movq	40(%rsp), %r8
	movq	%rdi, %r9
	movq	%rbp, %rcx
	movq	%r14, %rdx
	movq	%r13, %rdi
	call	kru_mp52_mul@PLT
	movl	%eax, %esi
	testl	%eax, %eax
	jne	.L2144
	movq	%rbp, %rcx
	movq	64(%rsp), %r10
	addq	%rcx, %rcx
	je	.L2178
	leaq	-1(%rcx), %rax
	cmpq	$2, %rax
	jbe	.L2172
	leaq	(%rcx,%rbp), %rax
	salq	$4, %rax
	leaq	8(%r13,%rax), %rdx
	movq	48(%rsp), %rax
	addq	%r10, %rax
	cmpq	%rax, %rdx
	jne	.L2342
.L2172:
	movq	8(%rsp), %rax
	leaq	(%r10,%rax), %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2175:
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L2175
.L2174:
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
.L2177:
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
	jne	.L2177
	cmpq	%rax, %r11
	movq	%r12, %rbp
	movq	%r10, %rcx
	movq	72(%rsp), %r12
	sbbq	%rdx, %rdi
	movq	64(%rsp), %r10
	jc	.L2162
.L2178:
	cmpq	$2, %rbp
	jbe	.L2229
	movq	8(%rsp), %rdx
	leaq	(%rcx,%rbp), %rax
	salq	$4, %rax
	subq	%rax, %rdx
	cmpq	$16, %rdx
	jne	.L2171
.L2229:
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2180:
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	movq	%rax, %rdx
	addq	$1, %rax
	cmpq	%rdx, %rbp
	jne	.L2180
	.p2align 4,,10
	.p2align 3
.L2181:
	movq	16(%rsp), %rax
	cmpq	%rcx, %rax
	jb	.L2185
	jmp	.L2184
	.p2align 4,,10
	.p2align 3
.L2343:
	addq	$1, %rax
	cmpq	%rax, %rcx
	je	.L2184
.L2185:
	cmpq	$0, (%rbx,%rax,8)
	je	.L2343
.L2162:
	movl	$-1, %esi
.L2144:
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
.L2171:
	movq	16(%rsp), %rdx
	leaq	8(%r13,%rax), %rsi
	xorl	%eax, %eax
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L2182:
	movdqu	(%rsi,%rax), %xmm1
	movups	%xmm1, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L2182
	movq	16(%rsp), %rdi
	movq	%rdi, %rax
	andq	$-2, %rax
	andl	$1, %edi
	je	.L2181
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	jmp	.L2181
	.p2align 4,,10
	.p2align 3
.L2340:
	cmpq	%rdx, %rcx
	jb	.L2157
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
	jne	.L2144
.L2184:
	movq	%rbp, %rdi
	movq	%r10, 64(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	cmpq	$32, %rbp
	movq	64(%rsp), %r10
	jbe	.L2164
	testq	%rax, %rax
	je	.L2162
.L2164:
	movq	32(%rsp), %rdi
	movq	%r10, 64(%rsp)
	cmpq	%rax, %rdi
	jb	.L2147
	movq	40(%rsp), %r8
	movq	56(%rsp), %rdx
	movq	%rdi, %r9
	movq	%r15, %rsi
	movq	%rbp, %rcx
	movq	%r13, %rdi
	call	kru_mp52_mul@PLT
	movl	%eax, %esi
	testl	%eax, %eax
	jne	.L2144
	leaq	(%rbp,%rbp), %rcx
	movq	64(%rsp), %r10
	leaq	-1(%rcx), %rdi
	leaq	1(%rcx), %rdx
	cmpq	$-3, %rdi
	ja	.L2230
	leaq	(%rcx,%rbp), %rax
	movq	%rdx, %r8
	pxor	%xmm0, %xmm0
	salq	$4, %rax
	shrq	%r8
	salq	$4, %r8
	leaq	8(%r13,%rax), %rax
	leaq	(%r8,%rax), %r9
	andl	$16, %r8d
	je	.L2187
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rax, %r9
	je	.L2328
	.p2align 4,,10
	.p2align 3
.L2187:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %r9
	jne	.L2187
.L2328:
	movq	%rdx, %rax
	andq	$-2, %rax
.L2186:
	movq	$0, (%rbx,%rax,8)
	testq	%rbp, %rbp
	je	.L2189
	leaq	-1(%rbp), %rax
	cmpq	$2, %rax
	jbe	.L2231
	leaq	(%rcx,%rbp), %rax
	leaq	8(%r10), %r8
	salq	$4, %rax
	leaq	8(%r13,%rax), %rdx
	xorl	%eax, %eax
	cmpq	%r8, %rdx
	jne	.L2344
	.p2align 4,,10
	.p2align 3
.L2196:
	movq	(%r10,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbp
	jne	.L2196
	cmpq	$2, %rbp
	ja	.L2194
	.p2align 4,,10
	.p2align 3
.L2189:
	movq	8(%rsp), %r8
	xorl	%eax, %eax
	addq	%rbx, %r8
	.p2align 4,,10
	.p2align 3
.L2199:
	movq	(%r12,%rax,8), %rdx
	movq	%rdx, (%r8,%rax,8)
	movq	%rax, %rdx
	addq	$1, %rax
	cmpq	%rdx, %rbp
	jne	.L2199
	testq	%rcx, %rcx
	je	.L2233
	.p2align 4,,10
	.p2align 3
.L2203:
	movq	%rdi, %r14
	movq	56(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%r8d, %r8d
	movl	%esi, %r9d
	.p2align 4,,10
	.p2align 3
.L2206:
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
	jne	.L2206
	movq	%r14, %rdi
	movl	%r9d, %esi
.L2204:
	movq	24(%rsp), %r9
	addq	%rbx, %r9
	movq	(%r9), %rdx
	subq	%rax, %rdx
	movq	%rdx, (%r9)
	je	.L2207
	testq	%rbp, %rbp
	je	.L2345
	movl	$4, %r8d
	movq	%rdi, %r11
	movl	%esi, %r10d
.L2208:
	movq	%r13, %rdx
	jmp	.L2211
	.p2align 4,,10
	.p2align 3
.L2347:
	addq	$8, %rdx
	cmpq	%r12, %rdx
	je	.L2346
.L2211:
	movq	(%rdx), %rax
	leaq	-1(%rax), %rsi
	movq	%rsi, (%rdx)
	testq	%rax, %rax
	je	.L2347
	xorl	%edx, %edx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2212:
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
	jne	.L2212
	addq	%rdi, (%r9)
	je	.L2348
	subl	$1, %r8d
	jne	.L2208
	movl	$-1, %esi
	jmp	.L2144
	.p2align 4,,10
	.p2align 3
.L2344:
	movq	%rbp, %r8
	shrq	%r8
	salq	$4, %r8
	.p2align 4,,10
	.p2align 3
.L2192:
	movdqu	(%r10,%rax), %xmm4
	movups	%xmm4, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%r8, %rax
	jne	.L2192
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L2194
	movq	(%r10,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
.L2194:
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
	je	.L2189
	movq	16(%rsp), %rdx
	leaq	8(%r13,%rax), %r8
	xorl	%eax, %eax
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L2201:
	movdqu	(%r12,%rax), %xmm3
	movups	%xmm3, (%r8,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L2201
	movq	16(%rsp), %rdx
	movq	%rdx, %rax
	andq	$-2, %rax
	andl	$1, %edx
	je	.L2203
	movq	8(%rsp), %rdx
	movq	(%r12,%rax,8), %r8
	addq	%rbx, %rdx
	movq	%r8, (%rdx,%rax,8)
	jmp	.L2203
.L2231:
	xorl	%eax, %eax
	jmp	.L2196
	.p2align 4,,10
	.p2align 3
.L2346:
	xorl	%edx, %edx
	jmp	.L2212
	.p2align 4,,10
	.p2align 3
.L2342:
	movq	8(%rsp), %rax
	leaq	0(,%rcx,8), %rsi
	leaq	(%r10,%rax), %rdi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2173:
	movdqu	(%rdi,%rax), %xmm2
	movups	%xmm2, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rsi, %rax
	jne	.L2173
	jmp	.L2174
.L2339:
	movq	$0, (%r9)
	jmp	.L2152
.L2341:
	xorl	%edi, %edi
	movq	%r10, 64(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	movq	64(%rsp), %r10
	movq	%r15, %rsi
	jmp	.L2168
.L2228:
	xorl	%eax, %eax
	jmp	.L2165
.L2348:
	movq	%r11, %rdi
	movl	%r10d, %esi
.L2207:
	movq	%rdi, %rax
	jmp	.L2214
	.p2align 4,,10
	.p2align 3
.L2216:
	movq	(%rbx,%rax,8), %rdx
	subq	$1, %rax
	movq	8(%r15,%rax,8), %r8
	cmpq	%r8, %rdx
	jne	.L2349
.L2214:
	cmpq	$-1, %rax
	jne	.L2216
	jmp	.L2162
.L2147:
	movl	$-4, %esi
	jmp	.L2144
.L2349:
	cmpq	%rdx, %r8
	jb	.L2162
	testq	%rbp, %rbp
	je	.L2144
	leaq	-1(%rbp), %rax
	cmpq	$2, %rax
	jbe	.L2236
	movq	80(%rsp), %r11
	leaq	8(%r13), %rdx
	xorl	%eax, %eax
	movq	%r11, %r8
	cmpq	%rdx, %r11
	jne	.L2350
	.p2align 4,,10
	.p2align 3
.L2220:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%r8,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbp
	jne	.L2220
	cmpq	$2, %rdi
	ja	.L2222
.L2223:
	movq	88(%rsp), %rdi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2226:
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%rdi,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L2226
	jmp	.L2144
.L2350:
	movq	%rbp, %rdx
	movq	%r11, %rdi
	shrq	%rdx
	salq	$4, %rdx
.L2218:
	movdqu	0(%r13,%rax), %xmm6
	movups	%xmm6, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L2218
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L2222
	movq	0(%r13,%rax,8), %rdx
	movq	80(%rsp), %rdi
	movq	%rdx, (%rdi,%rax,8)
.L2222:
	addq	%rcx, %rbp
	movq	88(%rsp), %rdi
	salq	$4, %rbp
	leaq	16(%r13,%rbp), %rax
	cmpq	%rax, %rdi
	je	.L2223
	leaq	8(%r13,%rbp), %rdx
	salq	$3, %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2224:
	movdqu	(%rdx,%rax), %xmm5
	movups	%xmm5, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	jne	.L2224
	jmp	.L2144
.L2233:
	xorl	%eax, %eax
	jmp	.L2204
.L2230:
	xorl	%eax, %eax
	jmp	.L2186
.L2236:
	movq	80(%rsp), %r8
	xorl	%eax, %eax
	jmp	.L2220
.L2345:
	movl	$4, %eax
.L2209:
	movq	%rdx, (%r9)
	subl	$1, %eax
	jne	.L2209
	jmp	.L2162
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
	jne	.L2434
	cmpq	%r12, %r14
	je	.L2434
	leal	1(%r15), %eax
	cmpl	$1, %eax
	jbe	.L2435
	cmpl	$1, %r15d
	jne	.L2434
.L2435:
	movl	12(%rsp), %r11d
	leal	1(%r11), %eax
	cmpl	$1, %eax
	jbe	.L2436
	cmpl	$1, %r11d
	jne	.L2434
.L2436:
	movl	$-2, %eax
	cmpq	$-5, %r14
	ja	.L2351
	leaq	4(%r14), %r10
	cmpq	$-5, %r12
	ja	.L2351
	leaq	4(%r12), %r9
	cmpq	%r9, %r14
	jnb	.L2437
	cmpq	%r10, %r12
	jb	.L2351
.L2437:
	movq	%rsi, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2351
	testq	%rsi, %rsi
	je	.L2438
	testq	%rdi, %rdi
	je	.L2351
.L2438:
	leaq	0(,%rsi,8), %rax
	addq	%rdi, %rax
	jc	.L2413
	cmpq	%rax, %r14
	jnb	.L2439
	cmpq	%r10, %rdi
	jb	.L2413
.L2439:
	cmpq	%rax, %r12
	setb	%r11b
	cmpq	%r9, %rdi
	setb	%al
	testb	%al, %r11b
	jne	.L2413
	movq	%rcx, %rax
	shrq	$61, %rax
	jne	.L2413
	testq	%rcx, %rcx
	je	.L2440
	movl	$-1, %eax
	testq	%rdx, %rdx
	je	.L2351
.L2440:
	leaq	0(,%rcx,8), %rax
	addq	%rdx, %rax
	jc	.L2413
	cmpq	%rax, %r14
	jnb	.L2441
	cmpq	%r10, %rdx
	jb	.L2413
.L2441:
	cmpq	%rax, %r12
	jnb	.L2442
	cmpq	%r9, %rdx
	jb	.L2413
.L2442:
	movq	%rsi, %rax
	testq	%rsi, %rsi
	jne	.L2365
	jmp	.L2366
	.p2align 4,,10
	.p2align 3
.L2367:
	subq	$1, %rax
	je	.L2366
.L2365:
	cmpq	$0, -8(%rdi,%rax,8)
	je	.L2367
	testl	%r15d, %r15d
	sete	%al
.L2369:
	testb	%al, %al
	jne	.L2434
	movq	%rcx, %rax
	testq	%rcx, %rcx
	jne	.L2370
	jmp	.L2371
	.p2align 4,,10
	.p2align 3
.L2372:
	subq	$1, %rax
	je	.L2371
.L2370:
	cmpq	$0, -8(%rdx,%rax,8)
	je	.L2372
	movl	12(%rsp), %eax
	testl	%eax, %eax
	sete	%al
.L2374:
	testb	%al, %al
	jne	.L2434
	movq	%rbx, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2351
	testq	%rbx, %rbx
	je	.L2443
	testq	%r8, %r8
	je	.L2351
.L2443:
	leaq	0(,%rbx,8), %rax
	addq	%r8, %rax
	jc	.L2413
	cmpq	%rax, %r14
	jnb	.L2444
	cmpq	%r10, %r8
	jb	.L2430
.L2444:
	cmpq	%rax, %r12
	jnb	.L2445
	cmpq	%r9, %r8
	jb	.L2430
.L2445:
	movq	%rbp, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2351
	testq	%rbp, %rbp
	je	.L2446
	testq	%r13, %r13
	je	.L2351
.L2446:
	leaq	0(,%rbp,8), %rax
	addq	%r13, %rax
	jc	.L2413
	cmpq	%rax, %r14
	jnb	.L2447
	cmpq	%r10, %r13
	jb	.L2430
.L2447:
	cmpq	%rax, %r12
	jnb	.L2448
	cmpq	%r9, %r13
	jb	.L2430
.L2448:
	movq	136(%rsp), %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2351
	cmpq	$0, 136(%rsp)
	je	.L2449
	cmpq	$0, 128(%rsp)
	je	.L2351
.L2449:
	movq	136(%rsp), %rax
	salq	$3, %rax
	addq	128(%rsp), %rax
	jc	.L2413
	cmpq	%rax, %r14
	jnb	.L2450
	cmpq	%r10, 128(%rsp)
	jb	.L2430
.L2450:
	cmpq	%rax, %r12
	jnb	.L2451
	cmpq	%r9, 128(%rsp)
	jb	.L2430
.L2451:
	pushq	136(%rsp)
	movq	%rbx, %r9
	pushq	136(%rsp)
	pushq	%rbp
	pushq	%r13
	movq	%r8, 112(%rsp)
	call	kru_big53_udivrem@PLT
	addq	$32, %rsp
	testl	%eax, %eax
	jne	.L2351
	testq	%rbx, %rbx
	movq	80(%rsp), %r8
	jne	.L2390
	jmp	.L2431
	.p2align 4,,10
	.p2align 3
.L2392:
	subq	$1, %rbx
	je	.L2431
.L2390:
	cmpq	$0, -8(%r8,%rbx,8)
	je	.L2392
	movl	12(%rsp), %edx
	imull	%r15d, %edx
.L2391:
	movl	%edx, (%r14)
	testq	%rbp, %rbp
	jne	.L2394
	jmp	.L2432
	.p2align 4,,10
	.p2align 3
.L2396:
	subq	$1, %rbp
	je	.L2432
.L2394:
	cmpq	$0, -8(%r13,%rbp,8)
	je	.L2396
	movl	%r15d, (%r12)
.L2530:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L2434:
	movl	$-5, %eax
.L2351:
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
.L2413:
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
.L2366:
	testl	%r15d, %r15d
	setne	%al
	jmp	.L2369
	.p2align 4,,10
	.p2align 3
.L2371:
	movl	12(%rsp), %r11d
	testl	%r11d, %r11d
	setne	%al
	jmp	.L2374
	.p2align 4,,10
	.p2align 3
.L2432:
	xorl	%r15d, %r15d
	movl	%r15d, (%r12)
	jmp	.L2530
	.p2align 4,,10
	.p2align 3
.L2431:
	xorl	%edx, %edx
	jmp	.L2391
.L2430:
	movl	$-2, %eax
	jmp	.L2351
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
	.hidden	kru_add144
	.hidden	kru_base140
	.hidden	kru_sum144
	.hidden	kru_sub144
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
.include "benchmarks/r144/experiments/chains144.S"
