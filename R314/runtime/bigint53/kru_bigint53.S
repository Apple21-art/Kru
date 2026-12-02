	.file	"kru_bigint53.c"
	.text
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
	je	.L58
	testq	%rcx, %rcx
	je	.L39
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
.L22:
	movq	-112(%rsp), %rax
	addq	(%rax,%rcx,8), %r12
	adcq	$0, %r13
	cmpq	%rsi, %rcx
	jnb	.L18
	movq	$0, -104(%rsp)
	leaq	(%rcx,%rsi), %r8
	movq	$0, -96(%rsp)
	cmpq	%r14, %r8
	jnb	.L19
	movq	-56(%rsp), %r9
	movq	-24(%rsp), %rax
	mulq	(%r9,%rcx,8)
	movq	%rax, -104(%rsp)
	movq	%rdx, -96(%rsp)
.L19:
	cmpq	%r14, %rbp
	jnb	.L20
	movq	-112(%rsp), %r9
	movq	-32(%rsp), %rax
	mulq	(%r9,%rbp,8)
	addq	%rax, %r12
	adcq	%rdx, %r13
.L20:
	movq	-88(%rsp), %rax
	addq	%rax, %r8
	cmpq	%r14, %r8
	jnb	.L55
	movq	-56(%rsp), %r9
	movq	-40(%rsp), %rax
	mulq	(%r9,%rbp,8)
	addq	%rax, %r10
	adcq	%rdx, %r11
.L55:
	addq	-104(%rsp), %r10
	adcq	-96(%rsp), %r11
.L18:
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
	jb	.L22
	movl	-12(%rsp), %edx
	movl	%r15d, %eax
	cmpq	56(%rsp), %rcx
	jnb	.L29
.L17:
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
.L28:
	cmpq	%rsi, %rcx
	jnb	.L24
	leaq	(%rsi,%rcx), %rax
	xorl	%r14d, %r14d
	xorl	%r15d, %r15d
	cmpq	%r9, %rax
	jnb	.L25
	movq	-88(%rsp), %r15
	movq	-72(%rsp), %rax
	mulq	(%r15,%rcx,8)
	movq	%rax, %r14
	movq	%rdx, %r15
.L25:
	cmpq	%r9, %r8
	jnb	.L26
	movq	-112(%rsp), %rbp
	movq	-64(%rsp), %rax
	mulq	0(%rbp,%r8,8)
	addq	%rax, %r12
	adcq	%rdx, %r13
.L26:
	leaq	(%rsi,%r8), %rax
	cmpq	%r9, %rax
	jnb	.L56
	movq	-88(%rsp), %rbp
	movq	-104(%rsp), %rax
	mulq	0(%rbp,%r8,8)
	addq	%rax, %r10
	adcq	%rdx, %r11
.L56:
	addq	%r14, %r10
	adcq	%r15, %r11
.L24:
	movq	%r12, (%rdi,%rcx,8)
	addq	$1, %r8
	movq	%r13, %r12
	xorl	%r13d, %r13d
	movq	%r10, (%rbx,%rcx,8)
	movq	%r11, %r10
	addq	$1, %rcx
	xorl	%r11d, %r11d
	cmpq	56(%rsp), %rcx
	jb	.L28
.L29:
	movq	56(%rsp), %rax
	jmp	.L30
	.p2align 4,,10
	.p2align 3
.L33:
	movq	(%rdi,%rax,8), %rdx
	movq	(%rbx,%rax,8), %rcx
	cmpq	%rcx, %rdx
	jne	.L59
.L30:
	subq	$1, %rax
	jnb	.L33
	xorl	%eax, %eax
	movq	-80(%rsp), %r10
	movq	56(%rsp), %r11
	xorl	%ecx, %ecx
	movq	%rax, %rdx
	.p2align 4,,10
	.p2align 3
.L34:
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
	jne	.L34
.L35:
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
.L39:
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
	xorl	%r12d, %r12d
	xorl	%r13d, %r13d
	leaq	0(,%rsi,8), %r15
	movq	%r15, -48(%rsp)
	jmp	.L17
	.p2align 4,,10
	.p2align 3
.L58:
	testq	%rcx, %rcx
	je	.L36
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
.L8:
	movq	-112(%rsp), %rax
	addq	(%rax,%rcx,8), %r8
	adcq	$0, %r9
	cmpq	%rsi, %rcx
	jnb	.L4
	leaq	(%rsi,%rcx), %r15
	cmpq	%r14, %r15
	jb	.L5
	cmpq	%r14, %rbx
	jnb	.L7
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
.L6:
	movq	-112(%rsp), %rdi
	movq	-56(%rsp), %rax
	mulq	(%rdi,%rbx,8)
	addq	%rax, %r8
	adcq	%rdx, %r9
.L53:
	addq	%r10, %r8
	adcq	%r11, %r9
.L7:
	movq	-88(%rsp), %rax
	addq	%rax, %r15
	cmpq	%r14, %r15
	jnb	.L4
	movq	-72(%rsp), %rax
	mulq	(%r12,%rbx,8)
	addq	%rax, %r8
	adcq	%rdx, %r9
.L4:
	movq	-80(%rsp), %rax
	addq	$1, %rbx
	movq	%r8, (%rax,%rcx,8)
	addq	$1, %rcx
	movq	%r9, %r8
	xorl	%r9d, %r9d
	cmpq	%rbp, %rcx
	jb	.L8
	movl	-16(%rsp), %eax
	movl	%r13d, %edx
	cmpq	56(%rsp), %rcx
	jnb	.L35
.L3:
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
	jmp	.L14
	.p2align 4,,10
	.p2align 3
.L60:
	cmpq	%r14, %rdi
	jnb	.L13
	xorl	%r12d, %r12d
	xorl	%r13d, %r13d
.L12:
	movq	-112(%rsp), %r15
	movq	-72(%rsp), %rax
	mulq	(%r15,%rdi,8)
	addq	%rax, %r8
	adcq	%rdx, %r9
.L54:
	addq	%r12, %r8
	adcq	%r13, %r9
.L13:
	movq	-88(%rsp), %rax
	addq	%rax, %r10
	cmpq	%r14, %r10
	jnb	.L10
	movq	-80(%rsp), %rax
	mulq	0(%rbp,%rdi,8)
	addq	%rax, %r8
	adcq	%rdx, %r9
.L10:
	movq	%r8, (%r11,%rcx,8)
	addq	$1, %rcx
	movq	%r9, %r8
	addq	$1, %rdi
	xorl	%r9d, %r9d
	cmpq	%rbx, %rcx
	jnb	.L35
.L14:
	cmpq	%rsi, %rcx
	jnb	.L10
	leaq	(%rcx,%rsi), %r10
	cmpq	%r14, %r10
	jnb	.L60
	movq	-104(%rsp), %rax
	mulq	0(%rbp,%rcx,8)
	movq	%rax, %r12
	movq	%rdx, %r13
	cmpq	%r14, %rdi
	jb	.L12
	jmp	.L54
	.p2align 4,,10
	.p2align 3
.L59:
	xorl	%eax, %eax
	cmpq	%rdx, %rcx
	movq	-80(%rsp), %r10
	movq	56(%rsp), %r11
	movl	$0, %ecx
	movq	%rax, %rdx
	jb	.L34
	.p2align 4,,10
	.p2align 3
.L32:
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
	jne	.L32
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
.L36:
	leaq	0(,%rsi,8), %rbx
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	movq	%rbx, -48(%rsp)
	jmp	.L3
	.p2align 4,,10
	.p2align 3
.L5:
	movq	-104(%rsp), %rax
	mulq	(%r12,%rcx,8)
	movq	%rax, %r10
	movq	%rdx, %r11
	cmpq	%r14, %rbx
	jb	.L6
	jmp	.L53
	.size	eval4pm, .-eval4pm
	.p2align 4
	.type	signed_divsmall, @function
signed_divsmall:
	xorl	%ecx, %ecx
	movq	%rdi, %rax
	rep bsfl	%edx, %ecx
	shrl	%cl, %edx
	testl	%ecx, %ecx
	jne	.L62
	leaq	0(,%rsi,8), %r9
.L65:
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
.L63:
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
	jne	.L63
	ret
	.p2align 4,,10
	.p2align 3
.L62:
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
.L64:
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
	jne	.L64
	cmpl	$1, %edx
	ja	.L65
	ret
	.size	signed_divsmall, .-signed_divsmall
	.p2align 4
	.type	ntt147_stage, @function
ntt147_stage:
	pushq	%r15
	movl	%r8d, %r8d
	movq	%rdi, %r10
	movq	%rdx, %r11
	pushq	%r14
	movq	%r8, %rax
	xorl	%edx, %edx
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	movq	%rcx, %rbp
	pushq	%rbx
	movq	%r9, %rbx
	subq	$104, %rsp
	movl	(%r9), %edi
	movq	%rsi, 24(%rsp)
	movq	168(%rsp), %r12
	divq	%rdi
	movl	$1, 64(%rsp)
	movq	%rdx, %rax
	movl	%edx, 68(%rsp)
	xorl	%edx, %edx
	imulq	%r8, %rax
	divq	%rdi
	movq	%rdx, %rax
	movl	%edx, 72(%rsp)
	xorl	%edx, %edx
	imulq	%r8, %rax
	divq	%rdi
	movq	%rdx, %rax
	movl	%edx, 76(%rsp)
	xorl	%edx, %edx
	imulq	%r8, %rax
	divq	%rdi
	movq	%rdx, %rax
	movl	%edx, 80(%rsp)
	xorl	%edx, %edx
	imulq	%r8, %rax
	divq	%rdi
	movq	%rdx, %rax
	movl	%edx, 84(%rsp)
	xorl	%edx, %edx
	imulq	%r8, %rax
	divq	%rdi
	movq	%rdx, %rax
	movl	%edx, 88(%rsp)
	xorl	%edx, %edx
	imulq	%r8, %rax
	divq	%rdi
	movq	%rdx, %rax
	movl	%edx, 92(%rsp)
	xorl	%edx, %edx
	imulq	%r8, %rax
	movl	$512, %r8d
	movq	%r8, %r14
	divq	%rdi
	movq	%rdx, %rax
	movl	%edx, %r9d
	xorl	%edx, %edx
	salq	$32, %rax
	divq	%rdi
	cmpq	%r8, %rcx
	cmovbe	%rcx, %r14
	movq	%rax, 8(%rsp)
	testq	%rcx, %rcx
	je	.L70
	leaq	64(%rsp), %rax
	movq	%rdi, %rcx
	leaq	(%rbp,%rbp), %r13
	xorl	%r15d, %r15d
	movq	%rax, 16(%rsp)
	testq	%rsi, %rsi
	je	.L84
	movq	%r13, 32(%rsp)
	movq	160(%rsp), %r13
	movl	%r9d, 40(%rsp)
	movq	%r10, 48(%rsp)
	movq	%r11, 56(%rsp)
	jmp	.L72
	.p2align 4,,10
	.p2align 3
.L85:
	movl	(%rbx), %ecx
.L72:
	pushq	8(%rbx)
	movq	%r14, %rdx
	movq	%r12, %rsi
	movq	%r13, %rdi
	pushq	%rcx
	movl	24(%rsp), %r9d
	movl	56(%rsp), %r8d
	movq	32(%rsp), %rcx
	call	kru_ntt146_roots
	movq	72(%rsp), %rax
	xorl	%edx, %edx
	movq	%r13, %r9
	leaq	0(,%r15,4), %rsi
	movq	%r14, %r8
	addq	%r14, %r15
	divq	48(%rsp)
	movq	%rbp, %rdx
	movq	%rax, %rcx
	movq	40(%rsp), %rax
	leaq	(%rax,%rsi), %r11
	movq	64(%rsp), %rax
	leaq	(%rax,%rsi), %rdi
	movl	(%rbx), %eax
	movq	%r11, %rsi
	pushq	%rax
	pushq	%r12
	call	kru_ntt147_slice
	addq	$32, %rsp
	cmpq	%rbp, %r15
	jb	.L85
.L70:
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
.L84:
	movq	%r13, 24(%rsp)
	movq	160(%rsp), %r13
	movl	%r9d, 32(%rsp)
	movq	%r10, 40(%rsp)
	movq	%r11, 48(%rsp)
	jmp	.L74
	.p2align 4,,10
	.p2align 3
.L86:
	movl	(%rbx), %ecx
.L74:
	pushq	8(%rbx)
	movq	%r14, %rdx
	movq	%r12, %rsi
	movq	%r13, %rdi
	pushq	%rcx
	movl	24(%rsp), %r9d
	movl	48(%rsp), %r8d
	movq	32(%rsp), %rcx
	call	kru_ntt146_roots
	movq	64(%rsp), %rax
	xorl	%edx, %edx
	movq	%r13, %r9
	movq	%r14, %r8
	xorl	%esi, %esi
	divq	40(%rsp)
	movq	%rbp, %rdx
	movq	%rax, %rcx
	movq	56(%rsp), %rax
	leaq	(%rax,%r15,4), %rdi
	movl	(%rbx), %eax
	addq	%r14, %r15
	pushq	%rax
	pushq	%r12
	call	kru_ntt147_slice
	addq	$32, %rsp
	cmpq	%rbp, %r15
	jb	.L86
	addq	$104, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.size	ntt147_stage, .-ntt147_stage
	.p2align 4
	.type	normalized155, @function
normalized155:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$88, %rsp
	movq	%rsi, 40(%rsp)
	movq	%rdx, 32(%rsp)
	movq	%rcx, 48(%rsp)
	movq	%r8, 64(%rsp)
	cmpq	$31, %r8
	jbe	.L88
	movq	-8(%rsi,%rdx,8), %rcx
	movq	$-1, %rax
	movq	%rcx, %rdx
	notq	%rdx
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R159/runtime/bigint53/kru_bigint53.c" 1
	divq %rcx
# 0 "" 2
#NO_APP
	movq	%rax, 72(%rsp)
	leaq	-1(%r8), %rax
	movq	%rax, %rsi
.L89:
	movq	32(%rsp), %rbx
	movq	40(%rsp), %rcx
	movq	%rsi, %r15
	leaq	0(,%rbx,8), %rax
	leaq	-8(%rcx,%rax), %rdx
	leaq	-16(%rcx,%rax), %rax
	movq	%rax, 56(%rsp)
	movq	64(%rsp), %rax
	movq	%rdx, 16(%rsp)
	addq	%rbx, %rax
	leaq	(%rdi,%rax,8), %rax
	movq	%rax, (%rsp)
	leaq	(%rdi,%rsi,8), %rax
	movq	%rax, 8(%rsp)
	.p2align 4,,10
	.p2align 3
.L98:
	movq	(%rsp), %rax
	movq	16(%rsp), %rbx
	movq	-8(%rax), %rdi
	movq	(%rbx), %rsi
	movq	-16(%rax), %rax
	cmpq	%rdi, %rsi
	je	.L113
	cmpq	$31, 64(%rsp)
	ja	.L114
	movq	%rdi, %rdx
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R159/runtime/bigint53/kru_bigint53.c" 1
	divq %rsi
# 0 "" 2
#NO_APP
.L111:
	movq	%rdx, %rcx
	movq	%rax, %rbp
	xorl	%ebx, %ebx
	xorl	%edx, %edx
.L91:
	movq	56(%rsp), %rdi
	movq	%rdx, %rsi
	xorl	%r14d, %r14d
	movq	(%rdi), %r12
	movq	(%rsp), %rdi
	imulq	%r12, %rsi
	movq	-24(%rdi), %r13
	movq	%rcx, %rdi
	mulq	%r12
	addq	%rsi, %rdx
	xorl	%esi, %esi
	addq	%r13, %rsi
	adcq	%r14, %rdi
	cmpq	%rax, %rsi
	sbbq	%rdx, %rdi
	jnc	.L92
	movq	16(%rsp), %rax
	xorl	%r11d, %r11d
	xorl	%r8d, %r8d
	movq	%r15, 24(%rsp)
	movq	(%rax), %r10
	movq	%r10, %rsi
	movq	%r10, %r9
	addq	%rcx, %rsi
	movq	%rsi, %rdi
	xorl	%esi, %esi
	addq	%r13, %rsi
	adcq	%r14, %rdi
	xorl	%r13d, %r13d
	jmp	.L94
	.p2align 4,,10
	.p2align 3
.L115:
	movq	%r8, %r14
	movq	%r9, %r15
	movq	%rbp, %rax
	addq	%rsi, %r14
	adcq	%rdi, %r15
	mulq	%r12
	cmpq	%rax, %rsi
	sbbq	%rdx, %rdi
	jnc	.L109
	movq	%r14, %rsi
	movq	%r15, %rdi
.L94:
	movq	$-1, %rax
	subq	$1, %rbp
	addq	%r10, %rcx
	adcq	%r11, %rbx
	cmpq	%rcx, %rax
	movq	%r13, %rax
	sbbq	%rbx, %rax
	jnc	.L115
.L109:
	movq	24(%rsp), %r15
.L92:
	movq	32(%rsp), %rdx
	movq	40(%rsp), %rsi
	movq	%rbp, %rcx
	movq	8(%rsp), %rdi
	call	kru_submul148
	testl	%eax, %eax
	jne	.L116
.L95:
	movq	48(%rsp), %rax
	subq	$8, (%rsp)
	subq	$8, 8(%rsp)
	movq	%rbp, (%rax,%r15,8)
	subq	$1, %r15
	cmpq	$-1, %r15
	jne	.L98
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
.L113:
	movq	%rsi, %rcx
	xorl	%ebx, %ebx
	movl	$0, %edx
	movq	$-1, %rbp
	addq	%rax, %rcx
	adcq	$0, %rbx
	movq	%rbx, %rax
	subq	$0, %rax
	movq	$-1, %rax
	je	.L91
	jmp	.L92
	.p2align 4,,10
	.p2align 3
.L116:
	movq	32(%rsp), %r8
	subq	$1, %rbp
	testq	%r8, %r8
	je	.L103
	movq	8(%rsp), %rsi
	movq	40(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	.p2align 4,,10
	.p2align 3
.L97:
	movq	(%rdi,%rax,8), %rcx
	xorl	%ebx, %ebx
	addq	(%rsi,%rax,8), %rcx
	adcq	$0, %rbx
	addq	%rdx, %rcx
	adcq	$0, %rbx
	movq	%rcx, (%rsi,%rax,8)
	addq	$1, %rax
	movq	%rbx, %rdx
	cmpq	%rax, %r8
	jne	.L97
	movq	(%rsp), %rax
	addq	%rdx, -8(%rax)
	jmp	.L95
	.p2align 4,,10
	.p2align 3
.L114:
	movq	72(%rsp), %rcx
	movq	%rsi, %rdx
	movq	%rax, %rsi
	call	kru_divstep155
	jmp	.L111
.L88:
	movq	$0, 72(%rsp)
	leaq	-1(%r8), %rbx
	movq	%rbx, %rsi
	testq	%r8, %r8
	jne	.L89
	addq	$88, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L103:
	movq	(%rsp), %rax
	xorl	%edx, %edx
	addq	%rdx, -8(%rax)
	jmp	.L95
	.size	normalized155, .-normalized155
	.p2align 4
	.type	ntt146_length, @function
ntt146_length:
	leaq	-64(%rdi), %rax
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	cmpq	$4194240, %rax
	ja	.L125
	leaq	-64(%rsi), %rax
	movq	%rsi, %rbx
	cmpq	$4194240, %rax
	ja	.L125
	leaq	-2048(%rdi,%rsi), %rax
	xorl	%r12d, %r12d
	cmpq	$4192256, %rax
	jbe	.L132
.L117:
	popq	%rbx
	movq	%r12, %rax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L125:
	xorl	%r12d, %r12d
	popq	%rbx
	popq	%rbp
	movq	%r12, %rax
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L132:
	movq	%rdi, %r10
	movq	%rsi, %r9
	movq	%rdi, -16(%rsp)
	movq	%rdx, %r15
	salq	$6, %r10
	salq	$6, %r9
	movl	$16, %ecx
	xorl	%r13d, %r13d
	subq	$1, %r10
	subq	$1, %r9
	xorl	%r11d, %r11d
	xorl	%r14d, %r14d
	.p2align 4,,10
	.p2align 3
.L121:
	leaq	(%r10,%rcx), %rax
	xorl	%edx, %edx
	movl	$3, %edi
	movl	$8, %esi
	divq	%rcx
	xorl	%edx, %edx
	movq	%rax, %r8
	leaq	(%rcx,%r9), %rax
	divq	%rcx
	leaq	(%r8,%rax), %rdx
	.p2align 4,,10
	.p2align 3
.L119:
	addq	%rsi, %rsi
	addl	$1, %edi
	cmpq	%rdx, %rsi
	jb	.L119
	cmpq	$16777216, %rsi
	ja	.L120
	movl	$1, %ebp
	salq	%cl, %rbp
	subq	$1, %rbp
	cmpq	%rax, %r8
	cmovbe	%r8, %rax
	mulq	%rbp
	movq	%rdx, %r8
	mulq	%rbp
	imulq	%rbp, %r8
	addq	%r8, %rdx
	movabsq	$4504162581568552960, %r8
	cmpq	%rax, %r8
	movq	%r14, %r8
	sbbq	%rdx, %r8
	jc	.L120
	leaq	-1(%r12), %rax
	cmpq	%rsi, %rax
	cmovnb	%rdi, %r13
	cmovnb	%ecx, %r11d
	cmovnb	%rsi, %r12
.L120:
	addq	$1, %rcx
	cmpq	$24, %rcx
	jne	.L121
	movq	-16(%rsp), %rdi
	testq	%r12, %r12
	je	.L117
	imulq	%r12, %r13
	imulq	%rbx, %rdi
	leaq	0(,%r13,4), %rax
	cmpq	%rax, %rdi
	jb	.L125
	movl	%r11d, (%r15)
	jmp	.L117
	.size	ntt146_length, .-ntt146_length
	.p2align 4
	.type	signed_divsmall.constprop.0, @function
signed_divsmall.constprop.0:
	movabsq	$-6148914691236517205, %r8
	leaq	(%rdi,%rsi,8), %r9
	xorl	%ecx, %ecx
	movl	$3, %esi
	.p2align 4,,10
	.p2align 3
.L134:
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
	jne	.L134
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
.L137:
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
	jne	.L137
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
.L140:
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
	jne	.L140
	ret
	.size	signed_divsmall.constprop.2, .-signed_divsmall.constprop.2
	.p2align 4
	.type	ntt146_prime, @function
ntt146_prime:
	pushq	%r15
	movl	%r9d, %r15d
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movq	%r8, %rbx
	movq	%rbx, %r14
	shrq	%r14
	subq	$88, %rsp
	leaq	0(,%r14,4), %rbp
	movl	152(%rsp), %eax
	movq	%rcx, 24(%rsp)
	movq	160(%rsp), %rcx
	movq	%rdx, 16(%rsp)
	testl	%eax, %eax
	movl	%eax, 40(%rsp)
	movl	$2048, %eax
	movq	176(%rsp), %rdx
	movq	%rcx, (%rsp)
	cmovne	%rax, %rbp
	leaq	(%rcx,%rbx,4), %rcx
	movl	144(%rsp), %r8d
	leaq	(%rcx,%rbx,8), %r12
	movq	%rdx, 32(%rsp)
	movq	168(%rsp), %r13
	movq	%rcx, 8(%rsp)
	addq	%r12, %rbp
	cmpl	$16, %r8d
	je	.L163
	movq	(%rsp), %rdx
	movq	%rbx, %rcx
	movl	%r8d, 44(%rsp)
	call	kru_ntt146_fill_bits
	movl	44(%rsp), %r8d
	movq	8(%rsp), %rdx
	movq	%rbx, %rcx
	movq	24(%rsp), %rsi
	movq	16(%rsp), %rdi
	call	kru_ntt146_fill_bits
	movl	%r15d, %eax
	movq	%rax, 24(%rsp)
	cmpq	$7, %r14
	jbe	.L164
.L146:
	movl	40(%rsp), %r15d
	testl	%r15d, %r15d
	jne	.L149
	leaq	48(%rsp), %r15
	leaq	0(%r13,%rax,4), %r11
	movq	%r15, 16(%rsp)
	movq	%r11, %r15
	.p2align 4,,10
	.p2align 3
.L150:
	movl	16(%r15), %esi
	movl	0(%r13), %ecx
	xorl	%edx, %edx
	movq	%r12, %rdi
	movl	$1, 48(%rsp)
	subq	$4, %r15
	movq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 52(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 56(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 60(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 64(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 68(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 72(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 76(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	pushq	8(%r13)
	movq	%rbp, %rsi
	pushq	%rcx
	divq	%rcx
	movq	%rdx, %rax
	movq	%rdx, %r8
	xorl	%edx, %edx
	salq	$32, %rax
	divq	%rcx
	movq	32(%rsp), %rcx
	movq	%r14, %rdx
	movl	%eax, %r9d
	call	kru_ntt146_roots
	movq	16(%rsp), %rdi
	movq	%r14, %rdx
	movq	%rbp, %r8
	movl	$0, (%rsp)
	movl	0(%r13), %r9d
	movq	%r12, %rcx
	movq	%rbx, %rsi
	call	kru_ntt146_stage
	movq	24(%rsp), %rdi
	movq	%r14, %rdx
	movq	%rbp, %r8
	movl	$0, (%rsp)
	movq	%r12, %rcx
	movq	%rbx, %rsi
	shrq	%r14
	movl	0(%r13), %r9d
	call	kru_ntt146_stage
	popq	%r10
	popq	%r11
	cmpq	$7, %r14
	ja	.L150
.L151:
	movq	(%rsp), %r14
	movl	0(%r13), %edx
	xorl	%r8d, %r8d
	movq	%rbx, %rsi
	leaq	316(%r13), %r15
	movq	%r15, %rcx
	movq	%r14, %rdi
	call	kru_ntt146_codelet
	movl	0(%r13), %edx
	xorl	%r8d, %r8d
	movq	%r15, %rcx
	movq	8(%rsp), %rdi
	movq	%rbx, %rsi
	call	kru_ntt146_codelet
	movl	0(%r13), %ecx
	movq	8(%r13), %r8
	movq	%rbx, %rdx
	movq	8(%rsp), %rsi
	movq	%r14, %rdi
	call	kru_ntt146_point
	movl	0(%r13), %edx
	movq	%r15, %rcx
	movq	%rbx, %rsi
	movl	$1, %r8d
	movq	%r14, %rdi
	call	kru_ntt146_codelet
.L147:
	movl	40(%rsp), %edi
	testl	%edi, %edi
	jne	.L153
	leaq	48(%rsp), %r15
	leaq	132(%r13), %r11
	movl	$8, %r14d
	movq	%r15, 8(%rsp)
	movq	%r11, %r15
	.p2align 4,,10
	.p2align 3
.L154:
	movl	(%r15), %esi
	movl	0(%r13), %ecx
	xorl	%edx, %edx
	movq	%r12, %rdi
	movl	$1, 48(%rsp)
	addq	$4, %r15
	movq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 52(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 56(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 60(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 64(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 68(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rdx, %rax
	movl	%edx, 72(%rsp)
	xorl	%edx, %edx
	imulq	%rsi, %rax
	divq	%rcx
	movq	%rsi, %rax
	movq	%rbp, %rsi
	imulq	%rdx, %rax
	movl	%edx, 76(%rsp)
	xorl	%edx, %edx
	pushq	8(%r13)
	pushq	%rcx
	divq	%rcx
	movq	%rdx, %rax
	movq	%rdx, %r8
	xorl	%edx, %edx
	salq	$32, %rax
	divq	%rcx
	movq	24(%rsp), %rcx
	movq	%r14, %rdx
	movl	%eax, %r9d
	call	kru_ntt146_roots
	movq	16(%rsp), %rdi
	movq	%r12, %rcx
	movq	%r14, %rdx
	movl	$1, (%rsp)
	movq	%rbx, %rsi
	movq	%rbp, %r8
	addq	%r14, %r14
	movl	0(%r13), %r9d
	call	kru_ntt146_stage
	popq	%rcx
	popq	%rsi
	cmpq	%rbx, %r14
	jb	.L154
.L148:
	movq	24(%rsp), %rax
	movl	0(%r13), %edi
	xorl	%edx, %edx
	movq	%rbx, %rsi
	movq	32(%rsp), %r9
	movl	216(%r13,%rax,4), %ecx
	movq	%rcx, %rax
	salq	$32, %rax
	divq	%rdi
	movl	%edi, %edx
	movq	(%rsp), %rdi
	addq	$88, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	movl	%eax, %r8d
	jmp	kru_ntt146_scale
	.p2align 4,,10
	.p2align 3
.L149:
	leaq	0(%r13,%rax,4), %r15
	.p2align 4,,10
	.p2align 3
.L152:
	movl	16(%r15), %r8d
	pushq	%rbp
	movq	%r13, %r9
	movq	%r14, %rcx
	pushq	%r12
	movq	24(%rsp), %rsi
	movq	%rbx, %rdx
	shrq	%r14
	movq	16(%rsp), %rdi
	subq	$4, %r15
	call	ntt147_stage
	popq	%r8
	popq	%r9
	cmpq	$7, %r14
	ja	.L152
	jmp	.L151
	.p2align 4,,10
	.p2align 3
.L153:
	leaq	132(%r13), %r15
	movl	$8, %r14d
	.p2align 4,,10
	.p2align 3
.L156:
	pushq	%rbp
	movq	%r14, %rcx
	movq	%rbx, %rdx
	movq	%r13, %r9
	pushq	%r12
	movq	16(%rsp), %rdi
	xorl	%esi, %esi
	addq	%r14, %r14
	movl	(%r15), %r8d
	addq	$4, %r15
	call	ntt147_stage
	popq	%rax
	popq	%rdx
	cmpq	%rbx, %r14
	jb	.L156
	jmp	.L148
	.p2align 4,,10
	.p2align 3
.L163:
	movq	(%rsp), %rdx
	movq	%rbx, %rcx
	call	kru_ntt146_fill
	movq	8(%rsp), %rdx
	movq	24(%rsp), %rsi
	movq	%rbx, %rcx
	movq	16(%rsp), %rdi
	call	kru_ntt146_fill
	movl	%r15d, %eax
	movq	%rax, 24(%rsp)
	cmpq	$7, %r14
	ja	.L146
.L164:
	movq	(%rsp), %r14
	movl	0(%r13), %edx
	xorl	%r8d, %r8d
	movq	%rbx, %rsi
	leaq	316(%r13), %r15
	movq	%r15, %rcx
	movq	%r14, %rdi
	call	kru_ntt146_codelet
	movl	0(%r13), %edx
	xorl	%r8d, %r8d
	movq	%r15, %rcx
	movq	8(%rsp), %rdi
	movq	%rbx, %rsi
	call	kru_ntt146_codelet
	movl	0(%r13), %ecx
	movq	8(%r13), %r8
	movq	%rbx, %rdx
	movq	8(%rsp), %rsi
	movq	%r14, %rdi
	call	kru_ntt146_point
	movl	0(%r13), %edx
	movq	%r15, %rcx
	movq	%rbx, %rsi
	movl	$1, %r8d
	movq	%r14, %rdi
	call	kru_ntt146_codelet
	cmpq	$8, %rbx
	jbe	.L148
	jmp	.L147
	.size	ntt146_prime, .-ntt146_prime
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
	jbe	.L247
	movq	%rsi, 40(%rsp)
	movq	%rdi, 32(%rsp)
	call	karatsuba_sum.part.0
	movq	40(%rsp), %r11
	movq	32(%rsp), %r9
.L167:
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
	jbe	.L248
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
.L169:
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
.L171:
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
	jb	.L171
	movq	%r10, %rcx
	movq	%rbp, %r10
	movq	40(%rsp), %rbp
	movq	48(%rsp), %rdi
	movq	%r9, %rbx
	cmpq	%rbp, %rsi
	jnb	.L174
	.p2align 4,,10
	.p2align 3
.L173:
	addq	(%r14,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r15,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rbp
	jne	.L173
.L174:
	movq	%rax, -8(%r15,%rcx)
	movq	%r8, %r14
	leaq	-8(%rcx), %r9
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %r8
.L176:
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
	jb	.L176
	movq	%r8, %rbx
	cmpq	%rbp, %rsi
	jnb	.L179
	.p2align 4,,10
	.p2align 3
.L178:
	addq	(%r10,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%rdi,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rbp
	jne	.L178
.L179:
	cmpq	$16, 16(%rsp)
	movq	%rax, (%rdi,%r9)
	jbe	.L175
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
.L181:
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L182:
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
	jne	.L182
	cmpq	%r14, %rax
	jnb	.L188
	testq	%rdx, %rdx
	je	.L188
	.p2align 4,,10
	.p2align 3
.L183:
	movq	(%rbx,%rax,8), %rdx
	leaq	-1(%rdx), %rcx
	movq	%rcx, (%rbx,%rax,8)
	addq	$1, %rax
	testq	%rdx, %rdx
	jne	.L188
	cmpq	%r14, %rax
	jb	.L183
.L188:
	xorl	%eax, %eax
	xorl	%ecx, %ecx
	addq	%rbp, %rbp
	je	.L186
	.p2align 4,,10
	.p2align 3
.L185:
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
	jne	.L185
	cmpq	%r14, %rbp
	jnb	.L186
	testq	%rax, %rax
	je	.L186
	.p2align 4,,10
	.p2align 3
.L191:
	movq	(%rbx,%rbp,8), %rax
	leaq	-1(%rax), %rdx
	movq	%rdx, (%rbx,%rbp,8)
	addq	$1, %rbp
	testq	%rax, %rax
	jne	.L186
	cmpq	%r14, %rbp
	jb	.L191
.L186:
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
	je	.L165
	.p2align 4,,10
	.p2align 3
.L189:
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
	jne	.L189
	cmpq	%rsi, %r14
	jnb	.L165
	movq	%rax, %rcx
	orq	%rdx, %rcx
	je	.L165
	.p2align 4,,10
	.p2align 3
.L193:
	addq	(%r12,%r14,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r12,%r14,8)
	addq	$1, %r14
	movl	$1, %eax
	movq	%rdx, %rbx
	xorl	%edx, %edx
	movq	%rbx, %rcx
	andl	$1, %ecx
	je	.L165
	cmpq	%rsi, %r14
	jb	.L193
.L165:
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
.L247:
	movq	%rsi, 40(%rsp)
	movq	%rdi, 32(%rsp)
	call	kru_base140
	movq	32(%rsp), %r9
	movq	40(%rsp), %r11
	jmp	.L167
	.p2align 4,,10
	.p2align 3
.L248:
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
	jne	.L169
	movq	$0, (%r15)
	movq	$0, (%rdi)
.L175:
	movq	16(%rsp), %r14
	movq	%rdi, %rsi
	movq	%rbx, %rdx
	movq	%r15, %rdi
	movq	%r14, %rcx
	addq	%r14, %r14
	call	kru_base140
	movq	24(%rsp), %rax
	andq	$-2, %rax
	jmp	.L181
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
	jbe	.L366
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
.L251:
	cmpq	$-1, %rdx
	je	.L367
	movq	(%r15,%rdx,8), %rcx
	cmpq	%r13, %rdx
	jnb	.L252
	movq	(%r11,%rdx,8), %rsi
	subq	$1, %rdx
	cmpq	%rsi, %rcx
	je	.L251
	cmpq	%rcx, %rsi
	sbbl	%esi, %esi
	andl	$2, %esi
	subl	$1, %esi
	jmp	.L255
	.p2align 4,,10
	.p2align 3
.L252:
	subq	$1, %rdx
	testq	%rcx, %rcx
	je	.L251
	movl	$1, %esi
	jmp	.L255
	.p2align 4,,10
	.p2align 3
.L367:
	xorl	%esi, %esi
.L255:
	movq	8(%rsp), %rdi
	movq	32(%rsp), %rdx
	leaq	(%rdi,%rdx), %r14
	.p2align 4,,10
	.p2align 3
.L257:
	cmpq	$-1, %rax
	je	.L368
	movq	(%r14,%rax,8), %rdx
	cmpq	%r13, %rax
	jnb	.L258
	movq	8(%rsp), %rdi
	movq	(%rdi,%rax,8), %rcx
	subq	$1, %rax
	cmpq	%rcx, %rdx
	je	.L257
	cmpq	%rdx, %rcx
	jb	.L304
	movl	%esi, %eax
	movl	$-1, %edi
	negl	%eax
	movl	%eax, 48(%rsp)
	jmp	.L261
	.p2align 4,,10
	.p2align 3
.L258:
	subq	$1, %rax
	testq	%rdx, %rdx
	je	.L257
.L304:
	movl	%esi, 48(%rsp)
	movl	$1, %edi
.L261:
	testq	%r12, %r12
	jne	.L264
	.p2align 4,,10
	.p2align 3
.L283:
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
	je	.L369
.L299:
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
.L285:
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
	jne	.L285
	movq	%rsi, %rcx
	orq	%rdi, %rcx
	je	.L291
	movq	%rbx, %r8
	cmpq	%rbp, %rdx
	jnb	.L291
	.p2align 4,,10
	.p2align 3
.L286:
	addq	(%r8,%rdx,8), %rsi
	adcq	$0, %rdi
	movq	%rsi, (%r8,%rdx,8)
	addq	$1, %rdx
	movl	$1, %esi
	movq	%rdi, %rbx
	xorl	%edi, %edi
	movq	%rbx, %rcx
	andl	$1, %ecx
	je	.L361
	cmpq	%rbp, %rdx
	jb	.L286
.L361:
	movq	%r8, %rbx
.L291:
	movq	40(%rsp), %rdi
	cmpq	%rbp, %rdi
	movq	%rdi, %rdx
	cmova	%rbp, %rdx
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	testq	%rdx, %rdx
	je	.L289
	.p2align 4,,10
	.p2align 3
.L288:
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
	jne	.L288
	movq	%rsi, %rax
	orq	%rdi, %rax
	je	.L289
	cmpq	%rbp, %rdx
	jnb	.L289
	movq	%rbx, %rax
	.p2align 4,,10
	.p2align 3
.L294:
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
	je	.L363
	cmpq	%rbp, %rdx
	jb	.L294
.L363:
	movq	%rax, %rbx
.L289:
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
	je	.L249
	.p2align 4,,10
	.p2align 3
.L292:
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
	jne	.L292
	movq	%rax, %rsi
	orq	%rdx, %rsi
	jne	.L365
	jmp	.L249
	.p2align 4,,10
	.p2align 3
.L370:
	addq	(%r9,%rbp,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rbp,8)
	addq	$1, %rbp
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L249
.L365:
	cmpq	%rcx, %rbp
	jb	.L370
.L249:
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
.L368:
	movl	$0, 48(%rsp)
	xorl	%edi, %edi
	testq	%r12, %r12
	je	.L371
.L264:
	cmpq	%r12, %r13
	movq	%r12, %rcx
	cmovbe	%r13, %rcx
	cmpl	$-1, %esi
	je	.L372
	movq	%r13, 56(%rsp)
	xorl	%edx, %edx
	xorl	%eax, %eax
	movq	%r12, 64(%rsp)
	movl	%edi, 72(%rsp)
	movq	%rcx, %rdi
	.p2align 4,,10
	.p2align 3
.L272:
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
	jb	.L272
	movq	64(%rsp), %r12
	movq	56(%rsp), %r13
	movl	72(%rsp), %edi
	cmpq	%r12, %rax
	jnb	.L274
	.p2align 4,,10
	.p2align 3
.L273:
	movq	(%r15,%rax,8), %rcx
	movq	%rcx, %rsi
	subq	%rdx, %rsi
	cmpq	%rdx, %rcx
	setb	%dl
	movq	%rsi, (%r9,%rax,8)
	addq	$1, %rax
	movzbl	%dl, %edx
	cmpq	%rax, %r12
	jne	.L273
.L274:
	cmpl	$-1, %edi
	je	.L373
.L276:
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
.L281:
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
	jb	.L281
	movq	56(%rsp), %r13
	movq	64(%rsp), %r8
	cmpq	%r12, %rax
	jnb	.L283
	.p2align 4,,10
	.p2align 3
.L282:
	movq	(%r14,%rax,8), %rcx
	movq	%rcx, %rsi
	subq	%rdx, %rsi
	cmpq	%rdx, %rcx
	setb	%dl
	movq	%rsi, (%r10,%rax,8)
	addq	$1, %rax
	movzbl	%dl, %edx
	cmpq	%rax, %r12
	jne	.L282
	jmp	.L283
	.p2align 4,,10
	.p2align 3
.L369:
	xorl	%edx, %edx
	movl	$1, %esi
	.p2align 4,,10
	.p2align 3
.L265:
	leaq	-1(%rsi), %rcx
	subq	(%rbx,%rdx,8), %rcx
	movq	%rcx, (%rbx,%rdx,8)
	sete	%cl
	addq	$1, %rdx
	andq	%rcx, %rsi
	cmpq	%rbp, %rdx
	jb	.L265
	jmp	.L299
	.p2align 4,,10
	.p2align 3
.L366:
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
.L372:
	movq	%r13, 56(%rsp)
	xorl	%eax, %eax
	xorl	%edx, %edx
	movq	%r12, 64(%rsp)
	movl	%edi, 72(%rsp)
	movq	%rcx, %rdi
	.p2align 4,,10
	.p2align 3
.L268:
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
	jb	.L268
	movq	64(%rsp), %r12
	movq	56(%rsp), %r13
	movl	72(%rsp), %edi
	cmpq	%r12, %rdx
	jnb	.L274
	movq	%r13, 56(%rsp)
	.p2align 4,,10
	.p2align 3
.L270:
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
	jne	.L270
	movq	56(%rsp), %r13
	cmpl	$-1, %edi
	jne	.L276
.L373:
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
.L277:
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
	jb	.L277
	movq	56(%rsp), %r13
	movq	64(%rsp), %r8
	cmpq	%r12, %rdx
	jnb	.L283
	.p2align 4,,10
	.p2align 3
.L278:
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
	jne	.L278
	jmp	.L283
.L371:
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
	jmp	.L299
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
	subq	$200, %rsp
	movq	%rdx, 72(%rsp)
	movabsq	$-6148914691236517205, %rdx
	movq	%rax, 80(%rsp)
	mulq	%rdx
	movq	%rdi, 24(%rsp)
	movq	%rsi, 32(%rsp)
	shrq	%rdx
	movq	%rcx, 8(%rsp)
	leaq	2(%rdx), %r9
	movq	%rdx, 16(%rsp)
	movq	%rdx, %rdi
	movq	%r9, %rax
	leaq	(%r9,%r9), %r15
	salq	$4, %rax
	leaq	(%r8,%rax), %r13
	movq	%rax, 64(%rsp)
	leaq	0(%r13,%rax), %rbx
	leaq	(%rbx,%rax), %r11
	leaq	(%r11,%rax), %r10
	leaq	(%r10,%rax), %rbp
	leaq	0(,%r9,8), %rax
	leaq	0(%rbp,%rax), %r12
	movq	%rax, 104(%rsp)
	addq	%r12, %rax
	cmpq	%rdx, %rcx
	movq	%rax, 48(%rsp)
	movq	%rdx, %rax
	cmovbe	%rcx, %rax
	testq	%rax, %rax
	jne	.L560
	leaq	0(,%rdi,4), %rdi
	movq	%r9, %rsi
	xorl	%edx, %edx
	movq	%rdi, 56(%rsp)
.L461:
	movq	16(%rsp), %rcx
	pxor	%xmm0, %xmm0
	addq	%rdi, %rcx
	movq	%rsi, %rdi
	shrq	%rdi
	leaq	20(%rdx,%rcx,2), %rcx
	salq	$4, %rdi
	leaq	(%r14,%rcx,8), %rcx
	leaq	(%rdi,%rcx), %r8
	andl	$16, %edi
	je	.L385
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %r8
	je	.L538
	.p2align 4,,10
	.p2align 3
.L385:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rcx, %r8
	jne	.L385
.L538:
	movq	%rsi, %rcx
	andq	$-2, %rcx
	addq	%rcx, %rdx
	andl	$1, %esi
	je	.L388
	movq	$0, 0(%rbp,%rdx,8)
.L388:
	testq	%rax, %rax
	jne	.L384
	movq	%r9, %rcx
.L460:
	movq	16(%rsp), %rdi
	movq	56(%rsp), %rdx
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	addq	%rdi, %rdx
	salq	$4, %rsi
	leaq	22(%rdi,%rdx,2), %rdx
	addq	%rax, %rdx
	leaq	(%r14,%rdx,8), %rdx
	leaq	(%rsi,%rdx), %rdi
	andl	$16, %esi
	je	.L397
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L547
	.p2align 4,,10
	.p2align 3
.L397:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L397
.L547:
	testb	$1, %cl
	je	.L399
	andq	$-2, %rcx
	addq	%rcx, %rax
.L396:
	movq	$0, (%r12,%rax,8)
.L399:
	leaq	-4(%r15), %rax
	movq	%r10, 136(%rsp)
	movq	%rax, 40(%rsp)
	movq	%r11, 128(%rsp)
	cmpq	$511, %r9
	jbe	.L561
	movq	%r9, 88(%rsp)
	movq	48(%rsp), %r8
	movq	%r9, %rcx
	movq	%r14, %rdx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	cmpq	$4095, %r9
	jbe	.L562
	call	mul4
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	48(%rsp), %r8
	movq	%r13, %rdx
	movq	%r12, %rsi
	movq	88(%rsp), %rcx
	movq	%rbp, %rdi
	call	mul4
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$2, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$2, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	88(%rsp), %r9
	movq	%rbx, %rdx
	movq	%r12, %rsi
	movq	48(%rsp), %r8
	movq	%rbp, %rdi
	movq	%r9, %rcx
	movq	%r9, 112(%rsp)
	call	mul4
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$-1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$-1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	movl	%eax, 88(%rsp)
	call	kru_eval3_145
	movq	112(%rsp), %r9
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	128(%rsp), %r11
	movq	48(%rsp), %r8
	movl	%eax, 100(%rsp)
	movq	%r9, %rcx
	movq	%r9, 120(%rsp)
	movq	%r11, %rdx
	movq	%r11, 112(%rsp)
	call	mul4
	movq	120(%rsp), %r9
	movq	112(%rsp), %r11
	movq	136(%rsp), %r10
.L404:
	movq	16(%rsp), %rax
	movq	24(%rsp), %rsi
	cmpq	%r9, %rax
	movq	%rax, %rcx
	movq	64(%rsp), %rax
	cmova	%r9, %rcx
	subq	$32, %rax
	movq	%rax, 64(%rsp)
	addq	%rax, %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L411:
	movq	40(%rsp), %rdi
	leaq	(%rax,%rdi), %rdx
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rdx
	jnb	.L408
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L411
	cmpq	%r9, %rax
	jnb	.L415
	.p2align 4,,10
	.p2align 3
.L418:
	movq	16(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	jne	.L563
	.p2align 4,,10
	.p2align 3
.L412:
	movq	$0, 0(%rbp,%rax,8)
.L417:
	cmpq	$2, 80(%rsp)
	ja	.L415
	xorl	%eax, %eax
	movl	$2, %ecx
.L416:
	movq	16(%rsp), %rdi
	movq	56(%rsp), %rdx
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	addq	%rdi, %rdx
	salq	$4, %rsi
	leaq	22(%rdi,%rdx,2), %rdx
	addq	%rax, %rdx
	leaq	(%r14,%rdx,8), %rdx
	leaq	(%rsi,%rdx), %rdi
	andl	$16, %esi
	je	.L424
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	je	.L546
	.p2align 4,,10
	.p2align 3
.L424:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdx, %rdi
	jne	.L424
.L546:
	testb	$1, %cl
	je	.L426
	andq	$-2, %rcx
	addq	%rcx, %rax
.L423:
	movq	$0, (%r12,%rax,8)
.L426:
	movq	%r11, 32(%rsp)
	cmpq	$511, %r9
	jbe	.L564
	movq	%r10, 24(%rsp)
	movq	48(%rsp), %r8
	movq	%r9, %rcx
	movq	%r10, %rdx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	cmpq	$4095, %r9
	ja	.L432
	call	toom3
	movq	24(%rsp), %r10
	movq	32(%rsp), %r11
.L431:
	movq	56(%rsp), %rax
	movq	16(%rsp), %rdi
	leaq	0(,%r15,8), %rdx
	addq	%rdi, %rax
	salq	$4, %rax
	leaq	160(%r14,%rax), %rcx
	xorl	%eax, %eax
.L433:
	movdqu	0(%r13,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L433
	movl	100(%rsp), %edi
	xorl	%eax, %eax
	xorl	%edx, %edx
	cmpl	%edi, 88(%rsp)
	je	.L466
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L435:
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
	jb	.L435
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L436:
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
	jb	.L436
	movq	%rdi, %rbx
.L439:
	movq	64(%rsp), %rax
	leaq	-32(%rbp), %rsi
	leaq	0(%rbp,%rax), %rdx
	xorl	%eax, %eax
.L437:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L437
	movq	64(%rsp), %rax
	leaq	-32(%r13), %rsi
	leaq	0(%r13,%rax), %rdx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L440:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L440
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L441:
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
	jb	.L441
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L442:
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
	jb	.L442
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L443:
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
	jb	.L443
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L444:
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
	jb	.L444
	movq	64(%rsp), %rdx
	leaq	-32(%rbx), %rsi
	xorl	%eax, %eax
	addq	%rbx, %rdx
	.p2align 4,,10
	.p2align 3
.L445:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L445
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L446:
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
	jb	.L446
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L447:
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
	jb	.L447
	xorl	%esi, %esi
	xorl	%ecx, %ecx
	movl	$3, %edi
	movabsq	$-6148914691236517205, %r8
	.p2align 4,,10
	.p2align 3
.L448:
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
	jb	.L448
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L449:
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
	jb	.L449
	movq	8(%rsp), %r12
	addq	%r12, %r12
	je	.L453
	movq	72(%rsp), %rdi
	pxor	%xmm0, %xmm0
	movq	%rdi, %rax
	leaq	(%rdi,%r12,8), %rdx
	testb	$2, %r12b
	je	.L452
	addq	$16, %rax
	movups	%xmm0, (%rdi)
	cmpq	%rax, %rdx
	je	.L453
	.p2align 4,,10
	.p2align 3
.L452:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L452
.L453:
	movq	%r14, 144(%rsp)
	movq	104(%rsp), %r14
	movq	%r15, %r8
	leaq	144(%rsp), %r11
	movq	%r13, 152(%rsp)
	movq	%r12, %r15
	movq	72(%rsp), %rdi
	leaq	184(%rsp), %r13
	movq	%rbx, 168(%rsp)
	subq	$16, %r14
	xorl	%ebx, %ebx
	movq	%r10, 176(%rsp)
	movq	%r12, %r10
	movq	16(%rsp), %r12
	movq	%rbp, 160(%rsp)
	jmp	.L451
	.p2align 4,,10
	.p2align 3
.L457:
	addq	$8, %r11
	addq	%r12, %rbx
	subq	%r12, %r10
	addq	%r14, %rdi
	cmpq	%r13, %r11
	je	.L565
.L451:
	cmpq	%r15, %rbx
	jnb	.L457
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
.L456:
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
	jne	.L456
	movq	%rax, %rsi
	movq	%r12, %r8
	movq	%r15, %r12
	movq	8(%rsp), %r15
	orq	%rdx, %rsi
	je	.L457
	cmpq	%r10, %rcx
	jnb	.L457
	movq	%rdi, %r9
	.p2align 4,,10
	.p2align 3
.L458:
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L552
	cmpq	%r10, %rcx
	jb	.L458
.L552:
	movq	%r9, %rdi
	jmp	.L457
	.p2align 4,,10
	.p2align 3
.L562:
	call	toom3
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	48(%rsp), %r8
	movq	%r13, %rdx
	movq	%r12, %rsi
	movq	88(%rsp), %rcx
	movq	%rbp, %rdi
	call	toom3
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$2, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$2, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	88(%rsp), %r9
	movq	%rbx, %rdx
	movq	%r12, %rsi
	movq	48(%rsp), %r8
	movq	%rbp, %rdi
	movq	%r9, %rcx
	movq	%r9, 112(%rsp)
	call	toom3
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$-1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$-1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	movl	%eax, 88(%rsp)
	call	kru_eval3_145
	movq	112(%rsp), %r9
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	128(%rsp), %r11
	movq	48(%rsp), %r8
	movl	%eax, 100(%rsp)
	movq	%r9, %rcx
	movq	%r9, 120(%rsp)
	movq	%r11, %rdx
	movq	%r11, 112(%rsp)
	call	toom3
	movq	112(%rsp), %r11
	movq	120(%rsp), %r9
	movq	136(%rsp), %r10
	jmp	.L404
	.p2align 4,,10
	.p2align 3
.L408:
	movq	$0, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L411
	cmpq	%r9, %rax
	jb	.L418
.L415:
	movq	16(%rsp), %rax
	movq	32(%rsp), %rsi
	movq	40(%rsp), %rdi
	movq	8(%rsp), %r8
	cmpq	%r9, %rax
	movq	%rax, %rcx
	movq	64(%rsp), %rax
	cmova	%r9, %rcx
	addq	%rax, %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L422:
	leaq	(%rax,%rdi), %rdx
	cmpq	%r8, %rdx
	jnb	.L419
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L422
.L421:
	cmpq	%r9, %rax
	jnb	.L426
	movq	16(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L423
	cmpq	%rcx, %r9
	jb	.L423
	addq	$2, %rdx
	cmpq	%rcx, %r9
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L416
	.p2align 4,,10
	.p2align 3
.L565:
	addq	$200, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L419:
	movq	$0, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jnb	.L421
	jmp	.L422
	.p2align 4,,10
	.p2align 3
.L466:
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L434:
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
	jb	.L434
	movq	%rdi, %rbx
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L438:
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
	jb	.L438
	jmp	.L439
	.p2align 4,,10
	.p2align 3
.L432:
	call	mul4
	movq	32(%rsp), %r11
	movq	24(%rsp), %r10
	jmp	.L431
	.p2align 4,,10
	.p2align 3
.L564:
	cmpq	$16, %r9
	jbe	.L566
	movq	48(%rsp), %r8
	movq	%r10, %rdx
	movq	%r9, %rcx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	%r10, 24(%rsp)
	call	karatsuba_sum.part.0
	movq	24(%rsp), %r10
	movq	32(%rsp), %r11
	jmp	.L431
	.p2align 4,,10
	.p2align 3
.L561:
	cmpq	$16, %r9
	jbe	.L567
	movq	48(%rsp), %r8
	movq	%r9, %rcx
	movq	%r14, %rdx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	%r9, 88(%rsp)
	call	karatsuba_sum.part.0
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	48(%rsp), %r8
	movq	%r13, %rdx
	movq	%r12, %rsi
	movq	88(%rsp), %rcx
	movq	%rbp, %rdi
	call	karatsuba_sum.part.0
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$2, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$2, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	88(%rsp), %r9
	movq	%rbx, %rdx
	movq	%r12, %rsi
	movq	48(%rsp), %r8
	movq	%rbp, %rdi
	movq	%r9, %rcx
	movq	%r9, 112(%rsp)
	call	karatsuba_sum.part.0
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$-1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$-1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	movl	%eax, 88(%rsp)
	call	kru_eval3_145
	movq	112(%rsp), %r9
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	128(%rsp), %r11
	movq	48(%rsp), %r8
	movl	%eax, 100(%rsp)
	movq	%r9, %rcx
	movq	%r9, 120(%rsp)
	movq	%r11, %rdx
	movq	%r11, 112(%rsp)
	call	karatsuba_sum.part.0
	movq	112(%rsp), %r11
	movq	120(%rsp), %r9
	movq	136(%rsp), %r10
	jmp	.L404
.L567:
	movq	%r9, %rcx
	movq	%r14, %rdx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	%r9, 88(%rsp)
	call	kru_base140
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	88(%rsp), %rcx
	movq	%r13, %rdx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	call	kru_base140
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$2, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$2, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	call	kru_eval3_145
	movq	88(%rsp), %r9
	movq	%rbx, %rdx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	%r9, %rcx
	movq	%r9, 112(%rsp)
	call	kru_base140
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$-1, %r8d
	movq	24(%rsp), %rdi
	movq	%rbp, %rcx
	call	kru_eval3_145
	movq	16(%rsp), %rdx
	movq	8(%rsp), %rsi
	movl	$-1, %r8d
	movq	32(%rsp), %rdi
	movq	%r12, %rcx
	movl	%eax, 88(%rsp)
	call	kru_eval3_145
	movq	112(%rsp), %r9
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	128(%rsp), %r11
	movl	%eax, 100(%rsp)
	movq	%r9, %rcx
	movq	%r9, 120(%rsp)
	movq	%r11, %rdx
	movq	%r11, 112(%rsp)
	call	kru_base140
	cmpq	$2, 80(%rsp)
	movq	112(%rsp), %r11
	movq	120(%rsp), %r9
	movq	136(%rsp), %r10
	ja	.L404
	movq	64(%rsp), %rdi
	xorl	%eax, %eax
	movl	$2, %ecx
	subq	$32, %rdi
	movq	%rdi, 64(%rsp)
.L405:
	movq	56(%rsp), %rdi
	movq	16(%rsp), %rdx
	movq	%rcx, %rsi
	pxor	%xmm0, %xmm0
	shrq	%rsi
	addq	%rdi, %rdx
	salq	$4, %rsi
	leaq	20(%rax,%rdx,2), %rdx
	leaq	(%r14,%rdx,8), %rdx
	leaq	(%rsi,%rdx), %rdi
	andl	$16, %esi
	je	.L413
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L542
	.p2align 4,,10
	.p2align 3
.L413:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L413
.L542:
	testb	$1, %cl
	je	.L417
	andq	$-2, %rcx
	addq	%rcx, %rax
	jmp	.L412
	.p2align 4,,10
	.p2align 3
.L560:
	cmpq	%rax, %r9
	movq	%rax, %rsi
	cmovbe	%r9, %rsi
	cmpq	$4, %rsi
	jbe	.L462
	leaq	0(,%rdx,4), %rdi
	addq	%rdi, %rdx
	movq	%rdi, 56(%rsp)
	salq	$4, %rdx
	leaq	160(%r8,%rdx), %rcx
	movq	24(%rsp), %r8
	xorl	%edx, %edx
	leaq	8(%r8), %rdi
	cmpq	%rdi, %rcx
	jne	.L568
	movq	%r8, %rdi
.L380:
	movq	(%rdi,%rdx,8), %rcx
	movq	%rcx, 0(%rbp,%rdx,8)
	addq	$1, %rdx
	cmpq	%rsi, %rdx
	jb	.L380
.L381:
	cmpq	%r9, %rdx
	jnb	.L384
	movq	16(%rsp), %rcx
	leaq	1(%rdx), %rsi
	subq	%rdx, %rcx
	cmpq	$-1, %rcx
	jne	.L569
.L467:
	movq	$0, 0(%rbp,%rdx,8)
.L384:
	cmpq	%rax, %r9
	cmovbe	%r9, %rax
	movq	%rax, %rcx
	cmpq	$4, %rax
	jbe	.L464
	movq	16(%rsp), %rdi
	movq	56(%rsp), %rax
	addq	%rdi, %rax
	leaq	(%rdi,%rax,2), %rax
	movq	32(%rsp), %rdi
	leaq	176(%r14,%rax,8), %rdx
	xorl	%eax, %eax
	leaq	8(%rdi), %rsi
	cmpq	%rsi, %rdx
	jne	.L570
	movq	%rdi, %rsi
.L394:
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L394
.L395:
	cmpq	%r9, %rax
	jnb	.L399
	movq	16(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L396
	cmpq	%rcx, %r9
	jb	.L396
	addq	$2, %rdx
	cmpq	%rcx, %r9
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L460
	.p2align 4,,10
	.p2align 3
.L568:
	movq	%rsi, %rdi
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	shrq	%rdi
	salq	$4, %rdi
	.p2align 4,,10
	.p2align 3
.L377:
	movdqu	(%r8,%rdx), %xmm4
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm4, (%rcx,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	jne	.L377
	movq	%rsi, %rdx
	andq	$-2, %rdx
	andl	$1, %esi
	je	.L378
	movq	24(%rsp), %rdi
	movq	(%rdi,%rdx,8), %rcx
	movq	%rcx, 0(%rbp,%rdx,8)
	addq	$1, %rdx
	jmp	.L381
.L570:
	movq	%rcx, %rsi
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	shrq	%rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L391:
	movdqu	(%rdi,%rax), %xmm5
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm5, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rsi
	jne	.L391
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L392
	movq	32(%rsp), %rdi
	movq	(%rdi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	jmp	.L395
.L462:
	leaq	0(,%rdi,4), %rdi
	xorl	%edx, %edx
	movq	%rdi, 56(%rsp)
	movq	24(%rsp), %rdi
	jmp	.L380
.L464:
	movq	32(%rsp), %rsi
	xorl	%eax, %eax
	jmp	.L394
.L566:
	movq	%r10, %rdx
	movq	%r9, %rcx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	%r10, 24(%rsp)
	call	kru_base140
	movq	24(%rsp), %r10
	movq	32(%rsp), %r11
	jmp	.L431
.L569:
	cmpq	%rsi, %r9
	jb	.L467
	addq	$2, %rcx
	cmpq	%rsi, %r9
	movl	$1, %esi
	movq	56(%rsp), %rdi
	cmovnb	%rcx, %rsi
	jmp	.L461
	.p2align 4,,10
	.p2align 3
.L563:
	cmpq	%rcx, %r9
	jb	.L412
	addq	$2, %rdx
	cmpq	%rcx, %r9
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L405
	.p2align 4,,10
	.p2align 3
.L378:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm6
	movq	%xmm6, %rdx
	jmp	.L381
.L392:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm7
	movq	%xmm7, %rax
	jmp	.L395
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
	subq	$376, %rsp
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
	movq	%rax, 16(%rsp)
	leaq	(%rbx,%rdx), %r8
	movq	%rcx, 136(%rsp)
	leaq	(%r8,%rdx), %rbp
	movq	%r10, 152(%rsp)
	leaq	0(%rbp,%rdi), %r11
	leaq	0(%rbp,%rdx), %r14
	movq	%rcx, 248(%rsp)
	leaq	(%r11,%rdi), %r13
	movq	%r11, 48(%rsp)
	movq	%r13, 24(%rsp)
	addq	%rdi, %r13
	movq	%r13, 32(%rsp)
	addq	%rdi, %r13
	movq	%r13, 96(%rsp)
	leaq	(%r14,%rdx), %r13
	leaq	0(%r13,%rdx), %r11
	subq	$16, %rdx
	movq	%r12, 256(%rsp)
	movq	%r8, 104(%rsp)
	movq	%rdi, 144(%rsp)
	movq	%rsi, 240(%rsp)
	movq	%r10, 264(%rsp)
	movdqa	.LC4(%rip), %xmm0
	xorl	%r10d, %r10d
	movq	%rdx, 56(%rsp)
	movq	.LC5(%rip), %rcx
	leaq	(%rax,%rax), %rdx
	leaq	0(,%rax,8), %rax
	movq	%rax, 120(%rsp)
	leaq	240(%rsp), %rax
	movq	%rbx, 280(%rsp)
	movq	%r12, 160(%rsp)
	movq	40(%rsp), %r12
	movq	%rbx, 176(%rsp)
	movq	%r10, %rbx
	movq	%r14, 184(%rsp)
	movq	48(%rsp), %r14
	movq	%r9, 272(%rsp)
	movq	%r8, 288(%rsp)
	movq	%rcx, 224(%rsp)
	movl	$0, 232(%rsp)
	movq	%rdx, 128(%rsp)
	movq	%rax, 64(%rsp)
	movq	%r9, 168(%rsp)
	movq	%r13, 192(%rsp)
	movq	%r11, 200(%rsp)
	movaps	%xmm0, 208(%rsp)
	jmp	.L604
	.p2align 4,,10
	.p2align 3
.L602:
	addq	$1, %rbx
	cmpq	$7, %rbx
	je	.L706
.L604:
	cmpq	$6, %rbx
	je	.L707
	movl	208(%rsp,%rbx,4), %eax
	movq	%rbp, %r9
	movl	%eax, %r8d
	movl	%eax, %ecx
	shrl	$31, %r8d
	negl	%ecx
	cmovs	%eax, %ecx
	subq	$8, %rsp
	pushq	40(%rsp)
	pushq	40(%rsp)
	pushq	%r12
	movq	48(%rsp), %rdx
	movq	40(%rsp), %rsi
	movq	104(%rsp), %rdi
	movl	%r8d, 80(%rsp)
	movl	%ecx, 72(%rsp)
	call	eval4pm
	addq	$24, %rsp
	movq	%r14, %r9
	pushq	40(%rsp)
	movl	%eax, %r13d
	pushq	40(%rsp)
	pushq	%r12
	movl	80(%rsp), %r8d
	movl	72(%rsp), %ecx
	movq	48(%rsp), %rdx
	movq	40(%rsp), %rsi
	movq	112(%rsp), %rdi
	call	eval4pm
	addq	$32, %rsp
.L590:
	movq	64(%rsp), %rdi
	movl	%eax, 48(%rsp)
	movq	(%rdi,%rbx,8), %r9
	cmpq	$511, %r12
	jbe	.L708
	movq	%r9, 40(%rsp)
	movq	96(%rsp), %r8
	movq	%r12, %rcx
	movq	%r9, %rdx
	movq	%r14, %rsi
	movq	%rbp, %rdi
	cmpq	$4095, %r12
	jbe	.L709
	call	mul4
	movl	48(%rsp), %eax
	movq	40(%rsp), %r9
	.p2align 4,,10
	.p2align 3
.L600:
	movq	56(%rsp), %rdi
	pxor	%xmm1, %xmm1
	movups	%xmm1, (%r9,%rdi)
	cmpl	%eax, %r13d
	je	.L602
	movl	$1, %ecx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L603:
	leaq	-1(%rcx), %rdx
	subq	(%r9,%rax,8), %rdx
	movq	%rdx, (%r9,%rax,8)
	sete	%dl
	addq	$1, %rax
	andq	%rdx, %rcx
	cmpq	%r15, %rax
	jb	.L603
	addq	$1, %rbx
	cmpq	$7, %rbx
	jne	.L604
.L706:
	movq	16(%rsp), %rdi
	movq	120(%rsp), %rax
	leaq	0(,%r15,8), %rdx
	movq	160(%rsp), %r12
	movq	168(%rsp), %r9
	subq	%rdi, %rax
	movq	88(%rsp), %rdi
	movq	176(%rsp), %rbx
	salq	$4, %rax
	movq	184(%rsp), %r14
	movq	192(%rsp), %r13
	movq	200(%rsp), %r11
	movq	136(%rsp), %rsi
	leaq	336(%rdi,%rax), %rcx
	xorl	%eax, %eax
.L605:
	movdqu	(%rsi,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L605
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L606:
	movq	(%r12,%rsi,8), %rcx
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
	jb	.L606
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
.L607:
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
	jb	.L607
	movq	104(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L608:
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
	jb	.L608
	xorl	%eax, %eax
	movq	136(%rsp), %rdi
	xorl	%edx, %edx
	movq	%rax, %rcx
	.p2align 4,,10
	.p2align 3
.L609:
	movq	(%rdi,%rdx,8), %r8
	movq	(%r12,%rdx,8), %rax
	movq	%r8, %rsi
	subq	%rax, %rsi
	movq	%rsi, %r10
	subq	%rcx, %r10
	cmpq	%rax, %r8
	setb	%al
	cmpq	%rcx, %rsi
	movq	%r10, (%r14,%rdx,8)
	setb	%cl
	addq	$1, %rdx
	orl	%ecx, %eax
	movzbl	%al, %ecx
	cmpq	%r15, %rdx
	jb	.L609
	movq	%r15, %rsi
	movq	%r14, %rdi
	call	signed_divsmall.constprop.2
	movq	16(%rsp), %rdi
	movq	88(%rsp), %rdx
	movq	128(%rsp), %rax
	addq	%rdi, %rax
	salq	$4, %rax
	leaq	144(%rdx,%rax), %rsi
	movq	120(%rsp), %rax
	addq	%rdi, %rax
	salq	$4, %rax
	leaq	432(%rdx,%rax), %rcx
	leaq	0(,%r15,8), %rdx
	xorl	%eax, %eax
.L610:
	movdqu	(%rsi,%rax), %xmm2
	movups	%xmm2, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L610
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L611:
	movq	(%r9,%rsi,8), %rcx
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
	jb	.L611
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
.L612:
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
	jb	.L612
	movq	104(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %r8
	.p2align 4,,10
	.p2align 3
.L613:
	movq	(%rdi,%rsi,8), %rcx
	xorl	%ebx, %ebx
	movq	0(%r13,%rsi,8), %r10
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
	movq	%rbx, 0(%r13,%rsi,8)
	movzbl	%cl, %ecx
	addq	%rcx, %rax
	adcq	$0, %rdx
	addq	$1, %rsi
	cmpq	%r15, %rsi
	jb	.L613
	movq	%r8, %rbx
	xorl	%eax, %eax
	movq	152(%rsp), %r8
	xorl	%edx, %edx
	movq	%rax, %rcx
	.p2align 4,,10
	.p2align 3
.L614:
	movq	(%r8,%rdx,8), %rdi
	movq	(%r9,%rdx,8), %rax
	movq	%rdi, %rsi
	subq	%rax, %rsi
	movq	%rsi, %r10
	subq	%rcx, %r10
	cmpq	%rax, %rdi
	setb	%al
	cmpq	%rcx, %rsi
	movq	%r10, (%r11,%rdx,8)
	setb	%cl
	addq	$1, %rdx
	orl	%ecx, %eax
	movzbl	%al, %ecx
	cmpq	%r15, %rdx
	jb	.L614
	movq	%r15, %rsi
	movq	%r11, %rdi
	call	signed_divsmall.constprop.1
	movq	%r15, %rsi
	movq	%r13, %rdi
	call	signed_divsmall.constprop.1
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L615:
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
	jb	.L615
	movq	%r15, %rsi
	movq	%r13, %rdi
	call	signed_divsmall.constprop.0
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L616:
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
	jb	.L616
	movq	88(%rsp), %r8
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L617:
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
	jb	.L617
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	movl	$9, %r8d
	.p2align 4,,10
	.p2align 3
.L618:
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
	jb	.L618
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	movl	$81, %r8d
	.p2align 4,,10
	.p2align 3
.L619:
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
	jb	.L619
	movq	104(%rsp), %r9
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	movl	$729, %r8d
	.p2align 4,,10
	.p2align 3
.L620:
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
	jb	.L620
	movq	%r15, %rsi
	movq	%rbx, %rdi
	call	signed_divsmall.constprop.0
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L621:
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
	jb	.L621
	movq	%r15, %rsi
	movq	%r11, %rdi
	call	signed_divsmall.constprop.0
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L622:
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
	jb	.L622
	movl	$8, %edx
	movq	%r15, %rsi
	movq	%rbx, %rdi
	call	signed_divsmall
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L623:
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
	jb	.L623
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
.L624:
	movq	%r8, %rax
	mulq	(%rbx,%rcx,8)
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	(%r11,%rcx,8), %rdx
	movq	%rsi, %rax
	movq	%rdx, %r9
	subq	%rsi, %r9
	movq	%rdi, %rsi
	xorl	%edi, %edi
	cmpq	%rax, %rdx
	setb	%al
	movq	%r9, (%r11,%rcx,8)
	movzbl	%al, %eax
	addq	%rax, %rsi
	adcq	$0, %rdi
	addq	$1, %rcx
	cmpq	%r15, %rcx
	jb	.L624
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L625:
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
	jb	.L625
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L626:
	movq	(%r14,%rcx,8), %rdi
	addq	(%rbx,%rcx,8), %rax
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
	jb	.L626
	movq	8(%rsp), %r12
	addq	%r12, %r12
	je	.L627
	movq	112(%rsp), %rdi
	pxor	%xmm0, %xmm0
	movq	%rdi, %rax
	leaq	(%rdi,%r12,8), %rdx
	testb	$2, %r12b
	je	.L628
	addq	$16, %rax
	movups	%xmm0, (%rdi)
	cmpq	%rax, %rdx
	je	.L627
	.p2align 4,,10
	.p2align 3
.L628:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L628
.L627:
	movq	88(%rsp), %rax
	movq	%r14, 312(%rsp)
	movq	%r12, %r10
	movq	%r15, %r8
	movq	%r11, 328(%rsp)
	movq	%r12, %r15
	movq	144(%rsp), %r14
	leaq	304(%rsp), %r11
	movq	%rax, 304(%rsp)
	movq	104(%rsp), %rax
	movq	112(%rsp), %rdi
	movq	16(%rsp), %r12
	subq	$16, %r14
	movq	%r13, 336(%rsp)
	movq	%rbx, 344(%rsp)
	leaq	360(%rsp), %r13
	xorl	%ebx, %ebx
	movq	%rbp, 320(%rsp)
	movq	%rax, 352(%rsp)
	jmp	.L633
	.p2align 4,,10
	.p2align 3
.L629:
	addq	$8, %r11
	addq	%r12, %rbx
	subq	%r12, %r10
	addq	%r14, %rdi
	cmpq	%r13, %r11
	je	.L710
.L633:
	cmpq	%r15, %rbx
	jnb	.L629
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
.L630:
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
	jne	.L630
	movq	%r12, %r8
	movq	%r15, %r12
	movq	8(%rsp), %r15
	cmpq	%r10, %rcx
	jnb	.L629
	movq	%rax, %rsi
	orq	%rdx, %rsi
	je	.L629
	movq	%rdi, %r9
	.p2align 4,,10
	.p2align 3
.L631:
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L700
	cmpq	%r10, %rcx
	jb	.L631
.L700:
	movq	%r9, %rdi
	jmp	.L629
	.p2align 4,,10
	.p2align 3
.L709:
	call	toom3
	movq	40(%rsp), %r9
	movl	48(%rsp), %eax
	jmp	.L600
	.p2align 4,,10
	.p2align 3
.L708:
	cmpq	$16, %r12
	jbe	.L711
	movq	96(%rsp), %r8
	movq	%r9, %rdx
	movq	%r12, %rcx
	movq	%r14, %rsi
	movq	%rbp, %rdi
	movq	%r9, 40(%rsp)
	call	karatsuba_sum.part.0
	movq	40(%rsp), %r9
	movl	48(%rsp), %eax
	jmp	.L600
	.p2align 4,,10
	.p2align 3
.L711:
	movq	%r9, %rdx
	movq	%r12, %rcx
	movq	%r14, %rsi
	movq	%rbp, %rdi
	movq	%r9, 40(%rsp)
	call	kru_base140
	movq	40(%rsp), %r9
	movl	48(%rsp), %eax
	jmp	.L600
	.p2align 4,,10
	.p2align 3
.L707:
	movq	128(%rsp), %rdi
	movq	16(%rsp), %rax
	leaq	(%rdi,%rax), %rdx
	testq	%rax, %rax
	je	.L634
	cmpq	%r12, %rax
	movq	%rax, %rsi
	movq	72(%rsp), %rax
	movq	8(%rsp), %r11
	cmova	%r12, %rsi
	leaq	(%rax,%rdx,8), %rdi
	xorl	%eax, %eax
.L577:
	leaq	(%rdx,%rax), %rcx
	cmpq	%r11, %rcx
	jnb	.L574
	movq	(%rdi,%rax,8), %rcx
	movq	%rcx, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L577
	cmpq	%r12, %rax
	jnb	.L579
.L584:
	movq	16(%rsp), %rcx
	leaq	1(%rax), %rsi
	subq	%rax, %rcx
	cmpq	$-1, %rcx
	je	.L578
	cmpq	%rsi, %r12
	jb	.L578
	addq	$2, %rcx
	cmpq	%rsi, %r12
	movl	$1, %esi
	cmovnb	%rcx, %rsi
	jmp	.L573
	.p2align 4,,10
	.p2align 3
.L634:
	xorl	%eax, %eax
	movl	$2, %esi
.L573:
	movq	16(%rsp), %rdi
	movq	120(%rsp), %rcx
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
	je	.L580
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %r8
	je	.L696
	.p2align 4,,10
	.p2align 3
.L580:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rcx, %r8
	jne	.L580
.L696:
	movq	%rsi, %rcx
	andq	$-2, %rcx
	addq	%rcx, %rax
	andl	$1, %esi
	je	.L583
	movq	$0, 0(%rbp,%rax,8)
.L583:
	cmpq	$0, 16(%rsp)
	jne	.L579
	xorl	%eax, %eax
	movl	$2, %ecx
.L582:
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
	je	.L592
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L699
	.p2align 4,,10
	.p2align 3
.L592:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L592
.L699:
	testb	$1, %cl
	je	.L594
	andq	$-2, %rcx
	addq	%rcx, %rax
.L591:
	movq	$0, (%r14,%rax,8)
.L594:
	xorl	%eax, %eax
	xorl	%r13d, %r13d
	jmp	.L590
	.p2align 4,,10
	.p2align 3
.L574:
	movq	$0, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L577
	cmpq	%r12, %rax
	jb	.L584
.L579:
	movq	16(%rsp), %rax
	movq	128(%rsp), %rdi
	cmpq	%r12, %rax
	movq	%rax, %rsi
	cmova	%r12, %rsi
	addq	%rdi, %rax
	movq	80(%rsp), %rdi
	leaq	(%rdi,%rax,8), %rdi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L588:
	movq	8(%rsp), %r11
	leaq	(%rdx,%rax), %rcx
	cmpq	%r11, %rcx
	jnb	.L585
	movq	(%rdi,%rax,8), %rcx
	movq	%rcx, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L588
.L587:
	cmpq	%r12, %rax
	jnb	.L594
	movq	16(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L591
	cmpq	%rcx, %r12
	jb	.L591
	addq	$2, %rdx
	cmpq	%rcx, %r12
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L582
	.p2align 4,,10
	.p2align 3
.L710:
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
.L585:
	movq	$0, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jnb	.L587
	jmp	.L588
.L578:
	movq	$0, 0(%rbp,%rax,8)
	jmp	.L579
	.size	mul4, .-mul4
	.p2align 4
	.globl	kru_mp52_scratch_limbs
	.type	kru_mp52_scratch_limbs, @function
kru_mp52_scratch_limbs:
	endbr64
	leaq	-33(%rdi), %rcx
	movq	%rdi, %rdx
	xorl	%eax, %eax
	movabsq	$1152921504606846926, %rsi
	cmpq	%rcx, %rsi
	jnb	.L722
	ret
	.p2align 4,,10
	.p2align 3
.L722:
	movabsq	$-6148914691236517205, %r8
	xorl	%esi, %esi
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L718:
	cmpq	$511, %rdx
	ja	.L714
	movq	%rdx, %rax
	leaq	1(%rdx), %rdi
	shrq	%rax
	subq	%rax, %rdi
	movq	%rdi, %rdx
	leaq	(%rcx,%rdi,4), %rcx
	cmpq	$16, %rdi
	ja	.L718
.L716:
	movabsq	$2305843009213693951, %rdx
	cmpq	%rsi, %rcx
	movq	%rsi, %rax
	cmovnb	%rcx, %rax
	cmpq	%rax, %rdx
	movl	$0, %edx
	cmovb	%rdx, %rax
	ret
	.p2align 4,,10
	.p2align 3
.L717:
	leaq	3(%rdx), %rax
	shrq	$2, %rax
	leaq	2(%rax), %rdx
	addq	$3, %rax
	leaq	(%rax,%rax,4), %rdi
	leaq	(%rax,%rdi,2), %rdi
	leaq	(%rcx,%rdi,2), %rdi
	cmpq	%rdi, %rsi
	cmovb	%rdi, %rsi
	leaq	0(,%rax,8), %rdi
	subq	%rax, %rdi
	leaq	0(,%rdx,4), %rax
	leaq	(%rax,%rdi,2), %rax
	addq	%rax, %rcx
	cmpq	$16, %rdx
	jbe	.L716
.L714:
	cmpq	$4095, %rdx
	ja	.L717
	addq	$2, %rdx
	movq	%rdx, %rax
	mulq	%r8
	shrq	%rdx
	addq	$2, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	(%rcx,%rax,4), %rcx
	jmp	.L718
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
	ja	.L724
	addq	$8, %rsp
	leaq	1(%rdi,%rdi), %rax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L724:
	movq	%rdi, %rbp
	shrq	%rbp
	cmpq	$65, %rdi
	ja	.L726
	leaq	1(%rbp,%rbp), %r12
.L727:
	movq	%rbp, %rdi
	call	kru_mp52_scratch_limbs@PLT
	movq	%rax, %rdx
	leaq	2(%rbp,%rbx,4), %rax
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
.L726:
	movq	%rdi, %r12
	shrq	$2, %r12
	cmpq	$131, %rdi
	ja	.L728
	leaq	1(%r12,%r12), %r13
.L729:
	movq	%r12, %rdi
	leaq	2(%r12,%rbp,4), %r12
	call	kru_mp52_scratch_limbs@PLT
	cmpq	%r13, %rax
	cmovb	%r13, %rax
	addq	%rax, %r12
	jmp	.L727
	.p2align 4,,10
	.p2align 3
.L728:
	movq	%rdi, %r13
	shrq	$3, %r13
	cmpq	$263, %rdi
	ja	.L730
	leaq	1(%r13,%r13), %r14
.L731:
	movq	%r13, %rdi
	leaq	2(%r13,%r12,4), %r13
	call	kru_mp52_scratch_limbs@PLT
	cmpq	%r14, %rax
	cmovb	%r14, %rax
	addq	%rax, %r13
	jmp	.L729
	.p2align 4,,10
	.p2align 3
.L730:
	movq	%rdi, %r14
	shrq	$4, %r14
	movq	%r14, %rdi
	call	bz_workspace_2n
	movq	%r14, %rdi
	leaq	2(%r14,%r13,4), %r14
	movq	%rax, %r15
	call	kru_mp52_scratch_limbs@PLT
	cmpq	%rax, %r15
	cmovb	%rax, %r15
	addq	%r15, %r14
	jmp	.L731
	.size	bz_workspace_2n, .-bz_workspace_2n
	.p2align 4
	.globl	kru_mp52_mul
	.type	kru_mp52_mul, @function
kru_mp52_mul:
	endbr64
	testq	%rcx, %rcx
	jne	.L810
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L810:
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
	jne	.L767
	testq	%rax, %rax
	jne	.L772
	cmpq	$32, %rbx
	ja	.L767
.L772:
	leaq	0(,%rbx,8), %rdx
	testq	%r12, %r12
	je	.L767
	movq	%r12, %rsi
	addq	%rdx, %rsi
	jc	.L767
	testq	%r13, %r13
	je	.L767
	addq	%r13, %rdx
	jc	.L767
	movq	%rbx, %rcx
	salq	$4, %rcx
	testq	%rbp, %rbp
	je	.L767
	addq	%rbp, %rcx
	jc	.L767
	cmpq	%rsi, %rbp
	jnb	.L773
	cmpq	%rcx, %r12
	jb	.L771
.L773:
	cmpq	%rdx, %rbp
	jnb	.L774
	cmpq	%rcx, %r13
	jb	.L771
.L774:
	testq	%rax, %rax
	je	.L745
	cmpq	%rax, %r15
	jb	.L766
	salq	$3, %rax
	testq	%r14, %r14
	je	.L767
	addq	%r14, %rax
	jc	.L767
	cmpq	%rsi, %r14
	jnb	.L775
	cmpq	%rax, %r12
	jb	.L771
.L775:
	cmpq	%rdx, %r14
	jnb	.L776
	cmpq	%rax, %r13
	jb	.L771
.L776:
	cmpq	%rcx, %r14
	jnb	.L745
	cmpq	%rax, %rbp
	jb	.L771
.L745:
	cmpq	$32, %rbx
	ja	.L751
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	kru_base140
.L734:
	xorl	%eax, %eax
.L812:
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
.L767:
	movl	$-1, %eax
.L733:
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
.L771:
	movl	$-2, %eax
	jmp	.L733
	.p2align 4,,10
	.p2align 3
.L751:
	cmpq	$511, %rbx
	jbe	.L752
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	kru_radix144
	testl	%eax, %eax
	jne	.L734
	cmpq	$4095, %rbx
	ja	.L811
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	toom3
	xorl	%eax, %eax
	jmp	.L812
	.p2align 4,,10
	.p2align 3
.L752:
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	cmpq	$256, %rbx
	jbe	.L813
	call	karatsuba_sum.part.0
	xorl	%eax, %eax
	jmp	.L812
	.p2align 4,,10
	.p2align 3
.L813:
	call	karatsuba_diff
	xorl	%eax, %eax
	jmp	.L812
.L811:
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	mul4
	xorl	%eax, %eax
	jmp	.L812
.L766:
	movl	$-4, %eax
	jmp	.L733
	.size	kru_mp52_mul, .-kru_mp52_mul
	.p2align 4
	.type	bz_3n, @function
bz_3n:
	pushq	%r15
	movq	%rdx, %rax
	movq	%rsi, %r11
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$104, %rsp
	shrq	$61, %rax
	movq	%rcx, 56(%rsp)
	movq	160(%rsp), %rsi
	movq	%r8, 88(%rsp)
	jne	.L817
	leaq	(%rdx,%rdx), %r12
	movq	%rdx, %rbp
	leaq	(%r12,%rdx), %rax
	leaq	2(%rax,%rax), %rax
	cmpq	%rax, %rsi
	jb	.L817
	movq	%rdx, %rax
	movq	%rdi, %r15
	movq	%r9, %r13
	salq	$4, %rax
	movq	%rax, 48(%rsp)
	testq	%rdx, %rdx
	je	.L818
	leaq	(%rdi,%rax), %rdx
	movq	%rbp, %rax
	jmp	.L819
	.p2align 4,,10
	.p2align 3
.L820:
	subq	$1, %rax
	je	.L818
.L819:
	cmpq	$0, -8(%rdx,%rax,8)
	je	.L820
	leaq	0(,%rbp,8), %rax
	leaq	1(%rbp), %rdi
	leaq	0(%r13,%rax), %r14
	movq	%rax, 16(%rsp)
	addq	$8, %rax
	movq	%rdi, 8(%rsp)
	movq	48(%rsp), %rdi
	movq	%rax, 64(%rsp)
	addq	%r14, %rax
	leaq	(%rax,%rdi), %rbx
	movq	%rax, 24(%rsp)
	leaq	8(%rbx,%rdi), %rax
	movq	%rax, 40(%rsp)
	subq	%r13, %rax
	sarq	$3, %rax
	subq	%rax, %rsi
	movq	%rsi, 32(%rsp)
.L834:
	cmpq	$1, %rbp
	je	.L1051
	movq	%rbp, %rcx
	movq	%r13, %rax
	pxor	%xmm0, %xmm0
	shrq	%rcx
	salq	$4, %rcx
	leaq	(%rcx,%r13), %rsi
	andl	$16, %ecx
	je	.L839
	leaq	16(%r13), %rax
	movups	%xmm0, 0(%r13)
	cmpq	%rsi, %rax
	je	.L1038
	.p2align 4,,10
	.p2align 3
.L839:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rsi, %rax
	jne	.L839
.L1038:
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L838
	movq	$0, 0(%r13,%rax,8)
.L838:
	movq	8(%rsp), %rcx
	movq	%r14, %rax
	pxor	%xmm0, %xmm0
	shrq	%rcx
	salq	$4, %rcx
	leaq	(%rcx,%r14), %rsi
	andl	$16, %ecx
	je	.L836
	leaq	16(%r14), %rax
	movups	%xmm0, (%r14)
	cmpq	%rsi, %rax
	je	.L1026
	.p2align 4,,10
	.p2align 3
.L836:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rsi, %rax
	jne	.L836
.L1026:
	movq	8(%rsp), %rax
	testb	$1, %al
	je	.L840
	andq	$-2, %rax
.L835:
	movq	$0, (%r14,%rax,8)
.L840:
	movq	16(%rsp), %rax
	leaq	(%r11,%rax), %rsi
	movq	%rbp, %rax
	jmp	.L842
	.p2align 4,,10
	.p2align 3
.L845:
	movq	(%rdx,%rax,8), %rcx
	movq	(%rsi,%rax,8), %rdi
	cmpq	%rdi, %rcx
	jne	.L1052
.L842:
	subq	$1, %rax
	jnb	.L845
.L843:
	testq	%rbp, %rbp
	je	.L1053
	cmpq	$1, %rbp
	je	.L915
	movq	%rbp, %rdx
	movq	%r13, %rax
	pcmpeqd	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rdx,%r13), %rcx
	andl	$16, %edx
	je	.L852
	leaq	16(%r13), %rax
	movups	%xmm0, 0(%r13)
	cmpq	%rax, %rcx
	je	.L1037
	.p2align 4,,10
	.p2align 3
.L852:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L852
.L1037:
	testb	$1, %bpl
	je	.L853
	movq	%rbp, %rax
	andq	$-2, %rax
.L851:
	movq	$-1, 0(%r13,%rax,8)
.L853:
	movq	%rbp, %rdi
	movq	%r11, 80(%rsp)
	movq	%rsi, 72(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	cmpq	$32, %rbp
	movq	72(%rsp), %rsi
	movq	80(%rsp), %r11
	jbe	.L854
	testq	%rax, %rax
	je	.L848
.L854:
	movq	32(%rsp), %rdi
	movq	%r11, 72(%rsp)
	cmpq	%rax, %rdi
	jb	.L817
	movq	40(%rsp), %r8
	movq	24(%rsp), %rdx
	movq	%rdi, %r9
	movq	%rbp, %rcx
	movq	%r13, %rdi
	call	kru_mp52_mul@PLT
	testl	%eax, %eax
	jne	.L814
	testq	%r12, %r12
	movq	72(%rsp), %r11
	je	.L864
	leaq	-1(%r12), %rax
	cmpq	$2, %rax
	jbe	.L858
	movq	%rbp, %rax
	salq	$5, %rax
	leaq	8(%r13,%rax), %rdx
	movq	64(%rsp), %rax
	addq	%r15, %rax
	cmpq	%rax, %rdx
	jne	.L1054
.L858:
	movq	16(%rsp), %rax
	leaq	(%r15,%rax), %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L861:
	movq	(%rcx,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r12
	jne	.L861
.L860:
	movq	%r11, 72(%rsp)
	xorl	%edx, %edx
	movq	24(%rsp), %r11
	xorl	%eax, %eax
	movq	%r13, 80(%rsp)
	movq	%rbp, %r13
	movq	%rdx, %rbp
	.p2align 4,,10
	.p2align 3
.L863:
	movq	(%r11,%rax,8), %rcx
	movq	(%rbx,%rax,8), %r10
	movq	%rbp, %rsi
	xorl	%edi, %edi
	movq	%r10, %rdx
	addq	%rcx, %rsi
	adcq	$0, %rdi
	subq	%rbp, %rdx
	xorl	%r9d, %r9d
	subq	%rcx, %rdx
	cmpq	%rsi, %r10
	movq	%r9, %rcx
	sbbq	%rdi, %rcx
	movq	%rdx, (%rbx,%rax,8)
	setc	%bpl
	addq	$1, %rax
	movzbl	%bpl, %ebp
	cmpq	%rax, %r12
	jne	.L863
	cmpq	%rsi, %r10
	movq	%r9, %rax
	movq	%r13, %rbp
	movq	72(%rsp), %r11
	sbbq	%rdi, %rax
	movq	80(%rsp), %r13
	jc	.L848
.L864:
	cmpq	$2, %rbp
	jbe	.L916
	leaq	0(,%rbp,4), %rdx
	movq	%rbp, %rax
	subq	%rdx, %rax
	salq	$3, %rax
	cmpq	$16, %rax
	jne	.L857
.L916:
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L866:
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%r14,%rax,8)
	movq	%rax, %rdx
	addq	$1, %rax
	cmpq	%rdx, %rbp
	jne	.L866
	.p2align 4,,10
	.p2align 3
.L867:
	movq	8(%rsp), %rax
	cmpq	%r12, %rax
	jb	.L871
	jmp	.L870
	.p2align 4,,10
	.p2align 3
.L1055:
	addq	$1, %rax
	cmpq	%rax, %r12
	je	.L870
.L871:
	cmpq	$0, (%rbx,%rax,8)
	je	.L1055
.L848:
	movl	$-1, %eax
.L814:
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
.L818:
	leaq	-1(%r12), %rax
	jmp	.L822
	.p2align 4,,10
	.p2align 3
.L825:
	movq	(%r15,%rax,8), %rdx
	subq	$1, %rax
	movq	8(%r11,%rax,8), %rcx
	cmpq	%rcx, %rdx
	jne	.L1056
.L822:
	cmpq	$-1, %rax
	jne	.L825
.L823:
	leaq	0(,%rbp,8), %rax
	leaq	1(%rbp), %rdi
	leaq	0(%r13,%rax), %r14
	movq	%rax, 16(%rsp)
	addq	$8, %rax
	movq	%rdi, 8(%rsp)
	movq	48(%rsp), %rdi
	movq	%rax, 64(%rsp)
	addq	%r14, %rax
	leaq	(%rax,%rdi), %rbx
	movq	%rax, 24(%rsp)
	leaq	(%r15,%rdi), %rdx
	leaq	8(%rbx,%rdi), %rax
	movq	%rax, 40(%rsp)
	subq	%r13, %rax
	sarq	$3, %rax
	subq	%rax, %rsi
	movq	%rsi, 32(%rsp)
	testq	%rbp, %rbp
	jne	.L834
	movq	$0, 16(%rsp)
	xorl	%eax, %eax
	movq	$8, 64(%rsp)
	movq	$1, 8(%rsp)
	jmp	.L835
	.p2align 4,,10
	.p2align 3
.L1052:
	cmpq	%rcx, %rdi
	jb	.L843
	movq	16(%rsp), %rax
	movq	%r11, 72(%rsp)
	movq	%r13, %rcx
	movq	%rbp, %rdx
	subq	$8, %rsp
	movq	%r14, %r8
	pushq	40(%rsp)
	movq	56(%rsp), %r9
	leaq	(%r15,%rax), %rdi
	call	bz_2n
	popq	%rdx
	popq	%rcx
	testl	%eax, %eax
	movq	72(%rsp), %r11
	jne	.L814
.L870:
	movq	%rbp, %rdi
	movq	%r11, 72(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	cmpq	$32, %rbp
	movq	72(%rsp), %r11
	jbe	.L850
	testq	%rax, %rax
	je	.L848
.L850:
	movq	32(%rsp), %rdi
	cmpq	%rax, %rdi
	jb	.L817
	movq	40(%rsp), %r8
	movq	24(%rsp), %rdx
	movq	%rdi, %r9
	movq	%rbp, %rcx
	movq	%r11, %rsi
	movq	%r13, %rdi
	movq	%r11, 32(%rsp)
	call	kru_mp52_mul@PLT
	testl	%eax, %eax
	jne	.L814
	leaq	-1(%r12), %rsi
	movq	32(%rsp), %r11
	leaq	1(%r12), %rdx
	cmpq	$-3, %rsi
	ja	.L917
	movq	%rbp, %rax
	movq	%rdx, %rcx
	pxor	%xmm0, %xmm0
	salq	$5, %rax
	shrq	%rcx
	salq	$4, %rcx
	leaq	8(%r13,%rax), %rax
	leaq	(%rcx,%rax), %rdi
	andl	$16, %ecx
	je	.L873
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rax, %rdi
	je	.L1036
	.p2align 4,,10
	.p2align 3
.L873:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdi
	jne	.L873
.L1036:
	movq	%rdx, %rax
	andq	$-2, %rax
.L872:
	movq	$0, (%rbx,%rax,8)
	testq	%rbp, %rbp
	je	.L875
	leaq	-1(%rbp), %rax
	cmpq	$2, %rax
	jbe	.L918
	movq	%rbp, %rax
	leaq	8(%r15), %rcx
	salq	$5, %rax
	leaq	8(%r13,%rax), %rdx
	xorl	%eax, %eax
	cmpq	%rcx, %rdx
	jne	.L1057
	.p2align 4,,10
	.p2align 3
.L882:
	movq	(%r15,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbp
	jne	.L882
	cmpq	$2, %rbp
	ja	.L880
	.p2align 4,,10
	.p2align 3
.L875:
	movq	16(%rsp), %rax
	leaq	(%rbx,%rax), %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L885:
	movq	(%r14,%rax,8), %rdx
	movq	%rdx, (%rcx,%rax,8)
	movq	%rax, %rdx
	addq	$1, %rax
	cmpq	%rdx, %rbp
	jne	.L885
	testq	%r12, %r12
	je	.L920
	.p2align 4,,10
	.p2align 3
.L889:
	movq	24(%rsp), %r10
	xorl	%eax, %eax
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L892:
	movq	(%rbx,%rcx,8), %rdi
	movq	(%r10,%rcx,8), %r8
	movq	%rdi, %rdx
	subq	%rax, %rdx
	subq	%r8, %rdx
	movq	%rdx, (%rbx,%rcx,8)
	xorl	%edx, %edx
	addq	%r8, %rax
	adcq	$0, %rdx
	xorl	%r9d, %r9d
	cmpq	%rax, %rdi
	movq	%r9, %rdi
	sbbq	%rdx, %rdi
	setc	%al
	addq	$1, %rcx
	movzbl	%al, %eax
	cmpq	%rcx, %r12
	jne	.L892
.L890:
	movq	48(%rsp), %r9
	addq	%rbx, %r9
	movq	(%r9), %rdx
	subq	%rax, %rdx
	movq	%rdx, (%r9)
	je	.L893
	movq	16(%rsp), %rcx
	movl	$4, %r8d
	movl	$4, %eax
	addq	%r13, %rcx
	testq	%rbp, %rbp
	je	.L895
	movq	%rsi, %r10
.L894:
	movq	%r13, %rdx
	jmp	.L897
	.p2align 4,,10
	.p2align 3
.L1059:
	addq	$8, %rdx
	cmpq	%rcx, %rdx
	je	.L1058
.L897:
	movq	(%rdx), %rax
	leaq	-1(%rax), %rsi
	movq	%rsi, (%rdx)
	testq	%rax, %rax
	je	.L1059
	xorl	%edx, %edx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L898:
	movq	(%r11,%rax,8), %rsi
	xorl	%edi, %edi
	addq	(%rbx,%rax,8), %rsi
	adcq	$0, %rdi
	addq	%rdx, %rsi
	adcq	$0, %rdi
	movq	%rsi, (%rbx,%rax,8)
	addq	$1, %rax
	movq	%rdi, %rdx
	cmpq	%rax, %r12
	jne	.L898
	addq	%rdi, (%r9)
	je	.L1060
	subl	$1, %r8d
	jne	.L894
	jmp	.L848
	.p2align 4,,10
	.p2align 3
.L1056:
	cmpq	%rdx, %rcx
	jb	.L823
	testq	%rbp, %rbp
	je	.L902
	cmpq	$1, %rbp
	je	.L826
	movq	%rbp, %rdx
	movq	56(%rsp), %rdi
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	movq	%rdi, %rax
	leaq	(%rdx,%rdi), %rcx
	andl	$16, %edx
	je	.L827
	addq	$16, %rax
	movups	%xmm0, (%rdi)
	cmpq	%rax, %rcx
	je	.L1039
	.p2align 4,,10
	.p2align 3
.L827:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L827
.L1039:
	testb	$1, %bpl
	je	.L828
	movq	56(%rsp), %rax
	andq	$-2, %rbp
	movq	$0, (%rax,%rbp,8)
.L828:
	movq	88(%rsp), %rdx
	leaq	8(%r15), %rax
	cmpq	%rax, %rdx
	jne	.L1061
	.p2align 4,,10
	.p2align 3
.L829:
	movq	88(%rsp), %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L832:
	movq	(%r15,%rax,8), %rdx
	movq	%rdx, (%rcx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r12
	jne	.L832
.L902:
	xorl	%eax, %eax
	jmp	.L814
	.p2align 4,,10
	.p2align 3
.L857:
	movq	8(%rsp), %rdx
	movq	%rbp, %rax
	salq	$5, %rax
	shrq	%rdx
	leaq	8(%r13,%rax), %rcx
	xorl	%eax, %eax
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L868:
	movdqu	(%rcx,%rax), %xmm1
	movups	%xmm1, (%r14,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L868
	movq	8(%rsp), %rdi
	movq	%rdi, %rax
	andq	$-2, %rax
	andl	$1, %edi
	je	.L867
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%r14,%rax,8)
	jmp	.L867
	.p2align 4,,10
	.p2align 3
.L1057:
	movq	%rbp, %rcx
	shrq	%rcx
	salq	$4, %rcx
	.p2align 4,,10
	.p2align 3
.L878:
	movdqu	(%r15,%rax), %xmm4
	movups	%xmm4, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	jne	.L878
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L880
	movq	(%r15,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
.L880:
	movq	16(%rsp), %rdi
	movq	%rbp, %rax
	salq	$5, %rax
	addq	%rdi, %rax
	movq	64(%rsp), %rdi
	movq	%rax, %rdx
	subq	%rdi, %rdx
	cmpq	$-8, %rdx
	je	.L875
	movq	8(%rsp), %rdx
	leaq	8(%r13,%rax), %rcx
	xorl	%eax, %eax
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L887:
	movdqu	(%r14,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L887
	movq	8(%rsp), %rdi
	movq	%rdi, %rax
	andq	$-2, %rax
	andl	$1, %edi
	je	.L889
	movq	16(%rsp), %rdi
	movq	(%r14,%rax,8), %rcx
	leaq	(%rbx,%rdi), %rdx
	movq	%rcx, (%rdx,%rax,8)
	jmp	.L889
.L918:
	xorl	%eax, %eax
	jmp	.L882
.L826:
	movq	56(%rsp), %rax
	movq	$0, (%rax)
	jmp	.L829
	.p2align 4,,10
	.p2align 3
.L1058:
	xorl	%edx, %edx
	jmp	.L898
	.p2align 4,,10
	.p2align 3
.L1054:
	movq	16(%rsp), %rax
	leaq	0(,%r12,8), %rcx
	leaq	(%r15,%rax), %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L859:
	movdqu	(%rsi,%rax), %xmm2
	movups	%xmm2, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rcx
	jne	.L859
	jmp	.L860
.L1051:
	movq	$0, 0(%r13)
	jmp	.L838
.L1053:
	xorl	%edi, %edi
	movq	%r11, 72(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	movq	72(%rsp), %r11
	movq	%r11, %rsi
	jmp	.L854
.L915:
	xorl	%eax, %eax
	jmp	.L851
.L1060:
	movq	%r10, %rsi
.L893:
	movq	%rsi, %rax
	jmp	.L900
	.p2align 4,,10
	.p2align 3
.L903:
	movq	(%rbx,%rax,8), %rdx
	subq	$1, %rax
	movq	8(%r11,%rax,8), %rcx
	cmpq	%rcx, %rdx
	jne	.L1062
.L900:
	cmpq	$-1, %rax
	jne	.L903
	jmp	.L848
.L895:
	movq	%rdx, (%r9)
	subl	$1, %eax
	jne	.L895
	jmp	.L848
.L1061:
	salq	$3, %r12
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L830:
	movdqu	(%r15,%rax), %xmm5
	movups	%xmm5, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rax, %r12
	jne	.L830
	xorl	%eax, %eax
	jmp	.L814
.L817:
	movl	$-4, %eax
	jmp	.L814
.L1062:
	cmpq	%rdx, %rcx
	jb	.L848
	testq	%rbp, %rbp
	je	.L902
	leaq	-1(%rbp), %rax
	cmpq	$2, %rax
	jbe	.L923
	movq	56(%rsp), %rcx
	leaq	8(%r13), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, %rcx
	jne	.L1063
	.p2align 4,,10
	.p2align 3
.L907:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rcx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbp
	jne	.L907
	cmpq	$2, %rsi
	ja	.L909
.L910:
	movq	88(%rsp), %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L913:
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%rcx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r12
	jne	.L913
	xorl	%eax, %eax
	jmp	.L814
.L1063:
	movq	%rbp, %rdx
	shrq	%rdx
	salq	$4, %rdx
.L905:
	movdqu	0(%r13,%rax), %xmm7
	movups	%xmm7, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L905
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L909
	movq	0(%r13,%rax,8), %rdx
	movq	56(%rsp), %rdi
	movq	%rdx, (%rdi,%rax,8)
.L909:
	salq	$5, %rbp
	movq	88(%rsp), %rcx
	leaq	16(%r13,%rbp), %rax
	cmpq	%rax, %rcx
	je	.L910
	leaq	8(%r13,%rbp), %rdx
	salq	$3, %r12
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L911:
	movdqu	(%rdx,%rax), %xmm6
	movups	%xmm6, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%r12, %rax
	jne	.L911
	xorl	%eax, %eax
	jmp	.L814
.L920:
	xorl	%eax, %eax
	jmp	.L890
.L917:
	xorl	%eax, %eax
	jmp	.L872
.L923:
	movq	56(%rsp), %rcx
	xorl	%eax, %eax
	jmp	.L907
	.size	bz_3n, .-bz_3n
	.p2align 4
	.type	bz_2n, @function
bz_2n:
	pushq	%r15
	movq	%rcx, %r10
	pushq	%r14
	movq	%r8, %r14
	pushq	%r13
	movq	%rdi, %r13
	pushq	%r12
	movq	%r9, %r12
	pushq	%rbp
	pushq	%rbx
	movq	%rdx, %rbx
	subq	$40, %rsp
	movq	96(%rsp), %r11
	cmpq	$32, %rdx
	ja	.L1065
	leaq	(%rdx,%rdx), %r8
	leaq	1(%r8), %rax
	cmpq	%rax, %r11
	jb	.L1105
	testq	%rdx, %rdx
	je	.L1099
	cmpq	$0, -8(%rsi,%rdx,8)
	leaq	0(,%rdx,8), %rdi
	jns	.L1099
	addq	%r13, %rdi
	movq	%rdx, %rax
	jmp	.L1068
	.p2align 4,,10
	.p2align 3
.L1070:
	movq	(%rdi,%rax,8), %rdx
	movq	(%rsi,%rax,8), %rcx
	cmpq	%rcx, %rdx
	jne	.L1185
.L1068:
	subq	$1, %rax
	jnb	.L1070
.L1064:
	addq	$40, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1065:
	movq	%rdx, %rbp
	andl	$1, %ebp
	jne	.L1105
	leaq	(%rdx,%rdx,2), %rax
	cmpq	%rax, %r11
	jb	.L1105
	movq	%r10, 24(%rsp)
	subq	$8, %rsp
	shrq	%rdx
	pushq	%r11
	leaq	0(,%rdx,8), %r15
	leaq	(%rcx,%r15), %rcx
	leaq	(%rdi,%r15), %rdi
	movq	%r11, 32(%rsp)
	movq	%rdx, 24(%rsp)
	movq	%rsi, 16(%rsp)
	call	bz_3n
	popq	%rdx
	popq	%rcx
	testl	%eax, %eax
	jne	.L1064
	leaq	8(%r13), %rcx
	xorl	%eax, %eax
	movq	(%rsp), %rsi
	movq	8(%rsp), %rdx
	cmpq	%rcx, %r12
	movq	16(%rsp), %r11
	movq	24(%rsp), %r10
	jne	.L1186
	.p2align 4,,10
	.p2align 3
.L1089:
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L1089
.L1091:
	addq	%r12, %r15
	leaq	8(%r14), %rax
	cmpq	%rax, %r15
	jne	.L1187
	.p2align 4,,10
	.p2align 3
.L1092:
	movq	(%r14,%rbp,8), %rax
	movq	%rax, (%r15,%rbp,8)
	addq	$1, %rbp
	cmpq	%rbp, %rbx
	jne	.L1092
	leaq	(%rdx,%rdx), %rcx
.L1095:
	leaq	(%rcx,%rdx), %rax
	movq	%r14, %r8
	movq	%r12, %rdi
	movq	%r10, %rcx
	subq	%rax, %r11
	leaq	(%r12,%rax,8), %r9
	movq	%r11, 96(%rsp)
	addq	$40, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	bz_3n
	.p2align 4,,10
	.p2align 3
.L1185:
	movl	$-1, %eax
	cmpq	%rdx, %rcx
	jb	.L1064
	cmpq	$3, %r8
	jbe	.L1101
	leaq	8(%r13), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, %r12
	jne	.L1188
	.p2align 4,,10
	.p2align 3
.L1074:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%r8, %rax
	jb	.L1074
.L1073:
	movq	%rbx, %rax
	salq	$4, %rax
	movq	$0, (%r12,%rax)
	cmpq	$1, %rbx
	jne	.L1075
	jmp	.L1189
	.p2align 4,,10
	.p2align 3
.L1079:
	subq	$1, %r8
	je	.L1078
.L1075:
	cmpq	$0, -8(%r13,%r8,8)
	je	.L1079
	cmpq	%r8, %rbx
	jnb	.L1078
	subq	%rbx, %r8
	movq	%rbx, %rax
	leaq	-1(%rbx), %rbp
	addq	$1, %r8
	cmpq	%rbx, %r8
	cmova	%rbx, %r8
	subq	%r8, %rax
	je	.L1080
.L1096:
	cmpq	$1, %rax
	je	.L1103
	movq	%rax, %rcx
	leaq	(%r10,%r8,8), %rdx
	pxor	%xmm0, %xmm0
	shrq	%rcx
	salq	$4, %rcx
	leaq	(%rcx,%rdx), %rdi
	andl	$16, %ecx
	je	.L1082
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	je	.L1177
	.p2align 4,,10
	.p2align 3
.L1082:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdx, %rdi
	jne	.L1082
.L1177:
	testb	$1, %al
	je	.L1080
	andq	$-2, %rax
.L1081:
	addq	%r8, %rax
	movq	$0, (%r10,%rax,8)
.L1080:
	movq	%r10, %rcx
	movq	%rbx, %rdx
	movq	%r12, %rdi
	call	normalized155
	cmpq	$2, %rbp
	jbe	.L1076
	leaq	8(%r12), %rax
	cmpq	%rax, %r14
	jne	.L1190
.L1076:
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L1086:
	movq	(%r12,%rax,8), %rdx
	movq	%rdx, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbx
	jne	.L1086
.L1087:
	xorl	%eax, %eax
.L1191:
	addq	$40, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1186:
	movq	%rbx, %rdi
	shrq	$2, %rdi
	movq	%rdi, %rcx
	salq	$4, %rcx
	.p2align 4,,10
	.p2align 3
.L1090:
	movdqu	0(%r13,%rax), %xmm1
	movups	%xmm1, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	jne	.L1090
	leaq	(%rdi,%rdi), %rax
	cmpq	%rax, %rdx
	je	.L1091
	salq	$4, %rdi
	movq	0(%r13,%rdi), %rax
	movq	%rax, (%r12,%rdi)
	jmp	.L1091
	.p2align 4,,10
	.p2align 3
.L1187:
	movq	%rdx, %rax
	salq	$4, %rax
	.p2align 4,,10
	.p2align 3
.L1093:
	movdqu	(%r14,%rbp), %xmm2
	movups	%xmm2, (%r15,%rbp)
	addq	$16, %rbp
	cmpq	%rax, %rbp
	jne	.L1093
	leaq	(%rdx,%rdx), %rcx
	cmpq	%rcx, %rbx
	je	.L1095
	movq	%rdx, %rax
	salq	$4, %rax
	movq	(%r14,%rax), %rdi
	movq	%rdi, (%r15,%rax)
	jmp	.L1095
	.p2align 4,,10
	.p2align 3
.L1188:
	movq	%r8, %rdx
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L1072:
	movdqu	0(%r13,%rax), %xmm3
	movups	%xmm3, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L1072
	jmp	.L1073
	.p2align 4,,10
	.p2align 3
.L1190:
	movdqu	(%r12), %xmm4
	movq	%rbx, %rax
	shrq	%rax
	movups	%xmm4, (%r14)
	movdqu	16(%r12), %xmm5
	movups	%xmm5, 16(%r14)
	cmpq	$2, %rax
	je	.L1088
	movdqu	32(%r12), %xmm6
	movups	%xmm6, 32(%r14)
	cmpq	$3, %rax
	je	.L1088
	movdqu	48(%r12), %xmm7
	movups	%xmm7, 48(%r14)
	cmpq	$4, %rax
	je	.L1088
	movdqu	64(%r12), %xmm7
	movups	%xmm7, 64(%r14)
	cmpq	$5, %rax
	je	.L1088
	movdqu	80(%r12), %xmm6
	movups	%xmm6, 80(%r14)
	cmpq	$6, %rax
	je	.L1088
	movdqu	96(%r12), %xmm4
	movups	%xmm4, 96(%r14)
	cmpq	$7, %rax
	je	.L1088
	movdqu	112(%r12), %xmm5
	movups	%xmm5, 112(%r14)
	cmpq	$8, %rax
	je	.L1088
	movdqu	128(%r12), %xmm7
	movups	%xmm7, 128(%r14)
	cmpq	$9, %rax
	je	.L1088
	movdqu	144(%r12), %xmm6
	movups	%xmm6, 144(%r14)
	cmpq	$10, %rax
	je	.L1088
	movdqu	160(%r12), %xmm7
	movups	%xmm7, 160(%r14)
	cmpq	$11, %rax
	je	.L1088
	movdqu	176(%r12), %xmm4
	movups	%xmm4, 176(%r14)
	cmpq	$12, %rax
	je	.L1088
	movdqu	192(%r12), %xmm5
	movups	%xmm5, 192(%r14)
	cmpq	$13, %rax
	je	.L1088
	movdqu	208(%r12), %xmm6
	movups	%xmm6, 208(%r14)
	cmpq	$14, %rax
	je	.L1088
	movdqu	224(%r12), %xmm7
	movups	%xmm7, 224(%r14)
	cmpq	$16, %rax
	jne	.L1088
	movdqu	240(%r12), %xmm4
	xorl	%eax, %eax
	movups	%xmm4, 240(%r14)
	jmp	.L1191
.L1105:
	movl	$-4, %eax
	jmp	.L1064
.L1088:
	movq	%rbx, %rax
	andq	$-2, %rax
	andl	$1, %ebx
	je	.L1087
	movq	(%r12,%rax,8), %rdx
	movq	%rdx, (%r14,%rax,8)
	xorl	%eax, %eax
	jmp	.L1191
	.p2align 4,,10
	.p2align 3
.L1078:
	leaq	-1(%rbx), %rbp
	movl	$1, %r8d
	movq	%rbp, %rax
	jmp	.L1096
.L1101:
	xorl	%eax, %eax
	jmp	.L1074
.L1189:
	movq	(%rsi), %rsi
	movq	%r10, (%rsp)
	movq	$-1, %rax
	movq	%rsi, %rdx
	notq	%rdx
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R159/runtime/bigint53/kru_bigint53.c" 1
	divq %rsi
# 0 "" 2
#NO_APP
	movq	%rax, %rcx
	movq	0(%r13), %rax
	movq	8(%r13), %rdi
	movq	%rsi, %rdx
	movq	%rax, %rsi
	call	kru_divstep155
	movq	(%rsp), %r10
	movq	%rax, (%r10)
	movq	%rdx, (%r12)
	jmp	.L1076
.L1099:
	movl	$-1, %eax
	jmp	.L1064
.L1103:
	xorl	%eax, %eax
	jmp	.L1081
	.size	bz_2n, .-bz_2n
	.p2align 4
	.globl	kru_mp52_speed_isa
	.type	kru_mp52_speed_isa, @function
kru_mp52_speed_isa:
	endbr64
	jmp	kru_ntt146_available
	.size	kru_mp52_speed_isa, .-kru_mp52_speed_isa
	.p2align 4
	.globl	kru_mp52_speed_scratch_limbs
	.type	kru_mp52_speed_scratch_limbs, @function
kru_mp52_speed_scratch_limbs:
	endbr64
	movabsq	$2305843009213693950, %rax
	leaq	-1(%rdi), %rdx
	cmpq	%rdx, %rax
	jb	.L1207
	pushq	%r13
	leaq	-1(%rsi), %rdx
	pushq	%r12
	pushq	%rbp
	movq	%rsi, %rbp
	pushq	%rbx
	subq	$24, %rsp
	cmpq	%rdx, %rax
	jb	.L1197
	movabsq	$2305843009213693951, %r12
	movq	%rdi, %rbx
	movq	%r12, %rax
	subq	%rsi, %rax
	cmpq	%rdi, %rax
	jnb	.L1210
.L1197:
	xorl	%eax, %eax
.L1193:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
	.p2align 4,,10
	.p2align 3
.L1210:
	leaq	12(%rsp), %rdx
	call	ntt146_length
	testq	%rax, %rax
	jne	.L1211
	cmpq	%rbp, %rbx
	je	.L1212
	movq	%rbp, %r13
	cmovbe	%rbx, %r13
	cmovb	%rbp, %rbx
	cmpq	%r13, %rbx
	je	.L1197
	cmpq	$63, %r13
	jbe	.L1197
	movq	%r13, %rdi
	call	kru_mp52_scratch_limbs@PLT
	testq	%rax, %rax
	je	.L1197
	movq	%r13, %rcx
	shrq	$60, %rcx
	jne	.L1197
	addq	%r13, %r13
	subq	%r13, %r12
	cmpq	%rax, %r12
	jb	.L1197
	addq	%r13, %rax
	jmp	.L1193
	.p2align 4,,10
	.p2align 3
.L1211:
	addq	%rax, %rax
	jmp	.L1193
	.p2align 4,,10
	.p2align 3
.L1207:
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L1212:
	addq	$24, %rsp
	movq	%rbx, %rdi
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	jmp	kru_mp52_scratch_limbs@PLT
	.size	kru_mp52_speed_scratch_limbs, .-kru_mp52_speed_scratch_limbs
	.p2align 4
	.globl	kru_mp52_lowmem_scratch_limbs
	.type	kru_mp52_lowmem_scratch_limbs, @function
kru_mp52_lowmem_scratch_limbs:
	endbr64
	movabsq	$2305843009213693950, %rax
	leaq	-1(%rdi), %rdx
	cmpq	%rdx, %rax
	jb	.L1227
	pushq	%r13
	leaq	-1(%rsi), %rdx
	pushq	%r12
	pushq	%rbp
	movq	%rsi, %rbp
	pushq	%rbx
	subq	$24, %rsp
	cmpq	%rdx, %rax
	jb	.L1217
	movabsq	$2305843009213693951, %r12
	movq	%rdi, %rbx
	movq	%r12, %rax
	subq	%rsi, %rax
	cmpq	%rdi, %rax
	jnb	.L1230
.L1217:
	xorl	%eax, %eax
.L1213:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
	.p2align 4,,10
	.p2align 3
.L1230:
	leaq	12(%rsp), %rdx
	call	ntt146_length
	testq	%rax, %rax
	jne	.L1231
	cmpq	%rbp, %rbx
	je	.L1232
	movq	%rbp, %r13
	cmovbe	%rbx, %r13
	cmovb	%rbp, %rbx
	cmpq	%r13, %rbx
	je	.L1217
	cmpq	$63, %r13
	jbe	.L1217
	movq	%r13, %rdi
	call	kru_mp52_scratch_limbs@PLT
	testq	%rax, %rax
	je	.L1217
	movq	%r13, %rcx
	shrq	$60, %rcx
	jne	.L1217
	addq	%r13, %r13
	subq	%r13, %r12
	cmpq	%rax, %r12
	jb	.L1217
	addq	%r13, %rax
	jmp	.L1213
	.p2align 4,,10
	.p2align 3
.L1231:
	leaq	(%rax,%rax,2), %rax
	shrq	%rax
	addq	$512, %rax
	jmp	.L1213
	.p2align 4,,10
	.p2align 3
.L1227:
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L1232:
	addq	$24, %rsp
	movq	%rbx, %rdi
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	jmp	kru_mp52_scratch_limbs@PLT
	.size	kru_mp52_lowmem_scratch_limbs, .-kru_mp52_lowmem_scratch_limbs
	.p2align 4
	.type	ntt147_profile, @function
ntt147_profile:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$88, %rsp
	movq	152(%rsp), %rax
	movq	%rdi, 16(%rsp)
	movq	%rdx, 8(%rsp)
	movq	144(%rsp), %r12
	movq	%rax, 32(%rsp)
	movl	160(%rsp), %eax
	movl	%eax, 24(%rsp)
	testq	%rsi, %rsi
	je	.L1234
	movq	%rcx, %rbx
	testq	%rcx, %rcx
	je	.L1234
	movq	%rcx, %rdx
	movq	%rsi, %rbp
	movq	%r9, %r14
	movabsq	$2305843009213693951, %rax
	orq	%r9, %rdx
	orq	%rsi, %rdx
	cmpq	%rdx, %rax
	jb	.L1237
	subq	%rcx, %rax
	cmpq	%rsi, %rax
	jb	.L1237
	leaq	(%rsi,%rcx), %rax
	movq	%rax, 40(%rsp)
	cmpq	%rax, %r9
	jb	.L1238
	movl	24(%rsp), %eax
	movq	%r8, %r13
	movq	%rcx, %rsi
	movq	%rbp, %rdi
	testl	%eax, %eax
	jne	.L1339
	call	kru_mp52_speed_scratch_limbs@PLT
	movq	%rax, %r15
.L1240:
	leaq	76(%rsp), %rdx
	movq	%rbx, %rsi
	movq	%rbp, %rdi
	call	ntt146_length
	movq	%rax, %r8
	testq	%r15, %r15
	jne	.L1241
	cmpq	%rbx, %rbp
	jne	.L1279
	cmpq	$32, %rbp
	ja	.L1237
.L1279:
	testq	%r8, %r8
	je	.L1340
.L1241:
	movq	16(%rsp), %rdi
	leaq	0(,%rbp,8), %r11
	testq	%rdi, %rdi
	je	.L1237
	movq	%rdi, %rcx
	addq	%r11, %rcx
	jc	.L1237
	movq	8(%rsp), %rdx
	leaq	0(,%rbx,8), %rax
	testq	%rdx, %rdx
	je	.L1237
	addq	%rdx, %rax
	jc	.L1237
	leaq	0(,%r14,8), %rdx
	testq	%r13, %r13
	je	.L1237
	addq	%r13, %rdx
	jc	.L1237
	cmpq	%rcx, %r13
	jnb	.L1280
	cmpq	%rdx, %rdi
	jb	.L1278
.L1280:
	cmpq	%rax, %r13
	jnb	.L1281
	cmpq	%rdx, 8(%rsp)
	jb	.L1278
.L1281:
	cmpq	%r15, 32(%rsp)
	jb	.L1238
	testq	%r15, %r15
	je	.L1253
	salq	$3, %r15
	testq	%r12, %r12
	je	.L1237
	addq	%r12, %r15
	jc	.L1237
	cmpq	%rcx, %r12
	jnb	.L1282
	cmpq	%r15, 16(%rsp)
	jb	.L1278
.L1282:
	cmpq	%rax, %r12
	jnb	.L1283
	cmpq	%r15, 8(%rsp)
	jb	.L1278
.L1283:
	cmpq	%rdx, %r12
	jnb	.L1253
	cmpq	%r15, %r13
	jb	.L1278
.L1253:
	cmpq	%rbx, %rbp
	jne	.L1259
	cmpq	$511, %rbp
	ja	.L1341
.L1259:
	testq	%r8, %r8
	jne	.L1342
	cmpq	%rbx, %rbp
	je	.L1264
	movq	%rbx, %rax
	movq	%rbx, %rdx
	cmovbe	%rbp, %rax
	cmovnb	%rbp, %rdx
	cmpq	%rax, %rdx
	je	.L1263
	cmpq	$63, %rax
	jbe	.L1263
	cmpq	%rbx, %rbp
	jb	.L1265
	movq	%rbx, %rax
	movq	%rbx, %rdi
	salq	$4, %rax
	leaq	(%r12,%rax), %r14
	movq	%r14, 40(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	movq	8(%rsp), %r15
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	16(%rsp), %r14
	movq	%rax, %r9
	movq	%r13, %rdx
	movq	%rax, 48(%rsp)
	movq	%r15, %rsi
	movq	%r14, %rdi
	call	kru_mp52_mul@PLT
	movq	%rbp, %r10
	movq	%rbx, %rbp
	movq	%r15, 16(%rsp)
	movq	%r10, 24(%rsp)
	leaq	0(,%rbx,8), %r11
	movq	%r10, %rax
	movq	%r13, 32(%rsp)
	movq	%r14, 8(%rsp)
	movq	%r11, %r14
	.p2align 4,,10
	.p2align 3
.L1270:
	subq	%rbp, %rax
	movq	%rbx, %r15
	movq	8(%rsp), %rdi
	cmpq	%rbx, %rax
	cmovbe	%rax, %r15
	addq	%r14, %rdi
	leaq	(%r15,%rbx), %r13
	cmpq	%rbx, %rax
	jnb	.L1343
	movq	16(%rsp), %rdx
	movq	%r13, %r9
	movq	%r12, %r8
	movq	%rbx, %rcx
	movq	%r15, %rsi
	call	kru_mp52_mul_rect@PLT
.L1267:
	movq	32(%rsp), %rax
	xorl	%edx, %edx
	leaq	(%rax,%r14), %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L1268:
	movq	(%r12,%rax,8), %rsi
	xorl	%edi, %edi
	addq	(%rcx,%rax,8), %rsi
	adcq	$0, %rdi
	addq	%rdx, %rsi
	adcq	$0, %rdi
	movq	%rsi, (%rcx,%rax,8)
	addq	$1, %rax
	movq	%rdi, %rdx
	cmpq	%rbx, %rax
	jne	.L1268
	.p2align 4,,10
	.p2align 3
.L1269:
	movq	(%r12,%rax,8), %rsi
	movq	%rdx, %r8
	xorl	%r9d, %r9d
	leaq	(%rsi,%rdx), %rdi
	addq	%rsi, %r8
	adcq	$0, %r9
	movq	%rdi, (%rcx,%rax,8)
	addq	$1, %rax
	movq	%r9, %rdx
	cmpq	%r13, %rax
	jb	.L1269
	movq	24(%rsp), %rax
	addq	%r15, %rbp
	cmpq	%rax, %rbp
	jnb	.L1234
	leaq	0(,%rbp,8), %r14
	jmp	.L1270
	.p2align 4,,10
	.p2align 3
.L1340:
	cmpq	%rbx, %rbp
	movq	%rbx, %rax
	movq	%rbx, %rdx
	cmovbe	%rbp, %rax
	cmovnb	%rbp, %rdx
	cmpq	%rax, %rdx
	je	.L1241
	cmpq	$63, %rax
	jbe	.L1241
	.p2align 4,,10
	.p2align 3
.L1237:
	movl	$-1, %eax
.L1233:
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
.L1339:
	call	kru_mp52_lowmem_scratch_limbs@PLT
	movq	%rax, %r15
	jmp	.L1240
	.p2align 4,,10
	.p2align 3
.L1342:
	movq	%r8, 48(%rsp)
	call	kru_ntt146_available
	movq	48(%rsp), %r8
	testl	%eax, %eax
	jne	.L1272
	cmpq	%rbx, %rbp
	je	.L1264
.L1263:
	movq	8(%rsp), %rdx
	movq	16(%rsp), %rdi
	movq	%r14, %r9
	movq	%r13, %r8
	addq	$88, %rsp
	movq	%rbx, %rcx
	movq	%rbp, %rsi
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	kru_mp52_mul_rect@PLT
	.p2align 4,,10
	.p2align 3
.L1341:
	movq	8(%rsp), %rsi
	movq	16(%rsp), %rdi
	movq	%rbp, %rcx
	movq	%r13, %rdx
	movq	%r8, 48(%rsp)
	call	kru_radix144
	movq	48(%rsp), %r8
	testl	%eax, %eax
	jne	.L1234
	testq	%r8, %r8
	movq	%r8, 48(%rsp)
	je	.L1264
	call	kru_ntt146_available
	movq	48(%rsp), %r8
	testl	%eax, %eax
	je	.L1264
.L1272:
	movl	76(%rsp), %r14d
	leaq	(%r12,%r8,8), %r15
	subq	$8, %rsp
	xorl	%eax, %eax
	leaq	plan_2130706433(%rip), %rcx
	pushq	%r15
	rep bsfq	%r8, %rax
	movq	%rbp, %rsi
	pushq	%rcx
	movl	%eax, %r9d
	pushq	%r12
	movl	56(%rsp), %ecx
	pushq	%rcx
	movq	%rbx, %rcx
	pushq	%r14
	movq	56(%rsp), %rdx
	movq	64(%rsp), %rdi
	movq	%rax, 96(%rsp)
	movq	%r8, 80(%rsp)
	call	ntt146_prime
	addq	$40, %rsp
	leaq	plan_2113929217(%rip), %rax
	movq	%rbp, %rsi
	pushq	%r12
	pushq	%rax
	pushq	%r12
	movl	56(%rsp), %ecx
	pushq	%rcx
	movq	%rbx, %rcx
	pushq	%r14
	movq	96(%rsp), %rax
	movq	80(%rsp), %r8
	movq	56(%rsp), %rdx
	movq	64(%rsp), %rdi
	movl	%eax, %r9d
	call	ntt146_prime
	movq	88(%rsp), %rcx
	movl	%r14d, %r8d
	movq	%r13, %rdx
	addq	$48, %rsp
	movq	%r15, %rsi
	movq	%r12, %rdi
	call	kru_ntt146_crt
.L1234:
	addq	$88, %rsp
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
.L1264:
	movq	32(%rsp), %r9
	movq	8(%rsp), %rsi
	movq	%r12, %r8
	movq	%rbp, %rcx
	movq	16(%rsp), %rdi
	addq	$88, %rsp
	movq	%r13, %rdx
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	kru_mp52_mul@PLT
.L1265:
	movq	%rbp, %rax
	movq	%rbp, %rdi
	movq	%r11, 56(%rsp)
	salq	$4, %rax
	leaq	(%r12,%rax), %r14
	movq	%r14, 40(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	movq	16(%rsp), %rsi
	movq	%r14, %r8
	movq	%rbp, %rcx
	movq	8(%rsp), %rdi
	movq	%rax, %r9
	movq	%r13, %rdx
	movq	%rax, 48(%rsp)
	call	kru_mp52_mul@PLT
	movq	%rbx, %r10
	movq	%r13, 32(%rsp)
	movq	%rbp, %rbx
	movq	%r10, 24(%rsp)
	movq	56(%rsp), %r14
	movq	%r10, %rax
	jmp	.L1270
.L1278:
	movl	$-2, %eax
	jmp	.L1233
	.p2align 4,,10
	.p2align 3
.L1343:
	movq	48(%rsp), %r9
	movq	40(%rsp), %r8
	movq	%rbx, %rcx
	movq	%r12, %rdx
	movq	16(%rsp), %rsi
	call	kru_mp52_mul@PLT
	jmp	.L1267
.L1238:
	movl	$-4, %eax
	jmp	.L1233
	.size	ntt147_profile, .-ntt147_profile
	.p2align 4
	.globl	kru_mp52_mul_speed
	.type	kru_mp52_mul_speed, @function
kru_mp52_mul_speed:
	endbr64
	subq	$16, %rsp
	pushq	$0
	pushq	40(%rsp)
	pushq	40(%rsp)
	call	ntt147_profile
	addq	$40, %rsp
	ret
	.size	kru_mp52_mul_speed, .-kru_mp52_mul_speed
	.p2align 4
	.globl	kru_mp52_mul_lowmem
	.type	kru_mp52_mul_lowmem, @function
kru_mp52_mul_lowmem:
	endbr64
	subq	$16, %rsp
	pushq	$1
	pushq	40(%rsp)
	pushq	40(%rsp)
	call	ntt147_profile
	addq	$40, %rsp
	ret
	.size	kru_mp52_mul_lowmem, .-kru_mp52_mul_lowmem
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
	je	.L1421
	movq	%rsi, %rax
	leal	1(%r12), %esi
	cmpl	$1, %esi
	jbe	.L1430
	cmpl	$1, %r12d
	jne	.L1421
.L1430:
	leal	1(%rbp), %esi
	cmpl	$1, %esi
	jbe	.L1431
	cmpl	$1, %ebp
	jne	.L1421
.L1431:
	cmpq	$-1, %rax
	je	.L1411
	cmpq	$-1, %r8
	je	.L1411
	cmpq	%r8, %rax
	movq	%r8, %r13
	cmovnb	%rax, %r13
	leaq	1(%r13), %r14
	cmpq	%r14, %r9
	jb	.L1404
	movq	%rax, %rsi
	movl	$-1, %r15d
	shrq	$61, %rsi
	jne	.L1348
	testq	%rdi, %rdi
	jne	.L1432
	testq	%rax, %rax
	jne	.L1348
.L1432:
	leaq	0(,%rax,8), %rsi
	movl	$-1, %r15d
	addq	%rdi, %rsi
	movq	%rsi, -24(%rsp)
	jc	.L1348
	movq	%r8, %rsi
	shrq	$61, %rsi
	jne	.L1348
	testq	%r8, %r8
	je	.L1433
	testq	%rdx, %rdx
	je	.L1348
.L1433:
	leaq	0(,%r8,8), %rsi
	addq	%rdx, %rsi
	movq	%rsi, -16(%rsp)
	jc	.L1411
	movq	%r9, %rsi
	shrq	$61, %rsi
	jne	.L1411
	testq	%rcx, %rcx
	je	.L1411
	leaq	0(,%r9,8), %r11
	xorl	%esi, %esi
	movq	%rcx, %r10
	movl	$-1, %r15d
	addq	%rcx, %r11
	setc	%sil
	testq	%rsi, %rsi
	jne	.L1348
	cmpq	$-5, %rbx
	ja	.L1348
	leaq	4(%rbx), %r15
	movq	%r15, -32(%rsp)
	cmpq	%r11, %rdi
	jnb	.L1434
	movq	-24(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L1418
.L1434:
	cmpq	%r11, %rdx
	jnb	.L1435
	movq	-16(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L1418
.L1435:
	cmpq	%r11, %rbx
	jnb	.L1436
	movq	-32(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L1418
.L1436:
	movq	-24(%rsp), %r11
	cmpq	%r11, %rbx
	jnb	.L1437
	movq	-32(%rsp), %r15
	cmpq	%r15, %rdi
	jb	.L1418
.L1437:
	movq	-16(%rsp), %r11
	movq	-32(%rsp), %r15
	cmpq	%r11, %rbx
	setb	%r11b
	cmpq	%r15, %rdx
	setb	%r15b
	andb	%r15b, %r11b
	jne	.L1418
	testq	%rax, %rax
	jne	.L1364
	jmp	.L1419
	.p2align 4,,10
	.p2align 3
.L1366:
	subq	$1, %rax
	je	.L1419
.L1364:
	cmpq	$0, -8(%rdi,%rax,8)
	je	.L1366
.L1365:
	testq	%r8, %r8
	jne	.L1367
	jmp	.L1368
	.p2align 4,,10
	.p2align 3
.L1369:
	subq	$1, %r8
	je	.L1368
.L1367:
	cmpq	$0, -8(%rdx,%r8,8)
	je	.L1369
.L1368:
	testl	%r12d, %r12d
	sete	%r15b
	cmpb	%r11b, %r15b
	jne	.L1421
	testq	%r8, %r8
	sete	%r15b
	testl	%ebp, %ebp
	sete	%r11b
	cmpb	%r11b, %r15b
	jne	.L1421
	cmpq	$1, %r9
	je	.L1422
	movq	%r9, %r11
	pxor	%xmm0, %xmm0
	shrq	%r11
	salq	$4, %r11
	leaq	(%rcx,%r11), %r15
	andl	$16, %r11d
	je	.L1371
	leaq	16(%rcx), %r10
	movups	%xmm0, (%rcx)
	cmpq	%r10, %r15
	je	.L1486
	.p2align 4,,10
	.p2align 3
.L1371:
	movups	%xmm0, (%r10)
	addq	$32, %r10
	movups	%xmm0, -16(%r10)
	cmpq	%r10, %r15
	jne	.L1371
.L1486:
	testb	$1, %r9b
	je	.L1372
	andq	$-2, %r9
.L1370:
	movq	$0, (%rcx,%r9,8)
.L1372:
	movq	%r8, %r15
	orq	%rax, %r15
	je	.L1423
	cmpl	%ebp, %r12d
	je	.L1494
	xorl	%r13d, %r13d
	cmpq	%rax, %r8
	setb	%r13b
	cmpq	%r8, %rax
	sbbl	$0, %r13d
	testl	%r13d, %r13d
	jne	.L1385
	leaq	-1(%rax), %r9
	testq	%rax, %rax
	je	.L1423
	.p2align 4,,10
	.p2align 3
.L1387:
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
	jne	.L1387
	cmpl	$-1, %r13d
	je	.L1495
.L1389:
	testq	%r8, %r8
	jne	.L1399
.L1428:
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L1396:
	movq	(%rdi,%rsi,8), %rdx
	subq	%r8, %rdx
	movq	%rdx, (%rcx,%rsi,8)
	cmpq	%r8, (%rdi,%rsi,8)
	setb	%r8b
	addq	$1, %rsi
	movzbl	%r8b, %r8d
	cmpq	%rax, %rsi
	jb	.L1396
.L1397:
	testl	%r13d, %r13d
	je	.L1423
	cmpl	$1, %r13d
	je	.L1373
.L1398:
	movl	%ebp, %r12d
	xorl	%r15d, %r15d
	movl	%r12d, (%rbx)
.L1348:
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
.L1411:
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
.L1423:
	xorl	%r12d, %r12d
.L1373:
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
.L1419:
	movl	$1, %r11d
	jmp	.L1365
	.p2align 4,,10
	.p2align 3
.L1385:
	cmpl	$-1, %r13d
	je	.L1496
	movl	$1, %r13d
	testq	%r8, %r8
	je	.L1428
.L1399:
	cmpq	%r8, %rax
	movq	%r8, %r9
	cmovbe	%rax, %r9
	xorl	%r8d, %r8d
	.p2align 4,,10
	.p2align 3
.L1394:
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
	jb	.L1394
	cmpq	%rax, %rsi
	jb	.L1396
	jmp	.L1397
.L1496:
	movq	%rdi, %r9
	movq	%rdx, %rdi
	movq	%r9, %rdx
	movq	%r8, %r9
	movq	%rax, %r8
	movq	%r9, %rax
	jmp	.L1389
.L1421:
	movl	$-5, %r15d
	jmp	.L1348
	.p2align 4,,10
	.p2align 3
.L1494:
	testq	%r13, %r13
	je	.L1424
	testq	%rax, %rax
	je	.L1425
	cmpq	%rax, %r13
	cmovbe	%r13, %rax
	xorl	%esi, %esi
	movq	%rax, %r9
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L1380:
	movq	(%rdi,%rsi,8), %rbp
	xorl	%r11d, %r11d
	movq	%rbp, %r10
	cmpq	%r8, %rsi
	jnb	.L1377
	addq	(%rdx,%rsi,8), %r10
	adcq	$0, %r11
	addq	%rax, %r10
	adcq	$0, %r11
	movq	%r10, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%r11, %rax
	cmpq	%r9, %rsi
	jb	.L1380
.L1379:
	movq	%rdx, %r10
	cmpq	%r13, %rsi
	jnb	.L1375
	.p2align 4,,10
	.p2align 3
.L1384:
	cmpq	%r8, %rsi
	jnb	.L1381
	movq	(%r10,%rsi,8), %rdi
	xorl	%edx, %edx
	leaq	(%rdi,%rax), %r9
	addq	%rdi, %rax
	adcq	$0, %rdx
	movq	%r9, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	cmpq	%r13, %rsi
	jb	.L1384
.L1375:
	movq	%rax, -8(%rcx,%r14,8)
	jmp	.L1373
	.p2align 4,,10
	.p2align 3
.L1377:
	addq	%rax, %rbp
	addq	%rax, %r10
	adcq	$0, %r11
	movq	%rbp, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%r11, %rax
	cmpq	%r9, %rsi
	jnb	.L1379
	jmp	.L1380
	.p2align 4,,10
	.p2align 3
.L1381:
	movq	%rax, (%rcx,%rsi,8)
	addq	$1, %rsi
	xorl	%eax, %eax
	cmpq	%r13, %rsi
	jb	.L1384
	jmp	.L1375
	.p2align 4,,10
	.p2align 3
.L1422:
	xorl	%r9d, %r9d
	jmp	.L1370
.L1495:
	testq	%r8, %r8
	je	.L1398
	movq	%rdi, %r9
	movq	%rdx, %rdi
	movq	%r9, %rdx
	movq	%r8, %r9
	movq	%rax, %r8
	movq	%r9, %rax
	jmp	.L1399
.L1425:
	xorl	%esi, %esi
	movq	%rdx, %r10
	jmp	.L1384
.L1418:
	movl	$-2, %r15d
	jmp	.L1348
.L1424:
	xorl	%eax, %eax
	jmp	.L1375
.L1404:
	movl	$-4, %r15d
	jmp	.L1348
	.size	kru_big53_add, .-kru_big53_add
	.p2align 4
	.globl	kru_big53_mul
	.type	kru_big53_mul, @function
kru_big53_mul:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	movl	%r9d, %ebp
	pushq	%rbx
	movl	%edx, %ebx
	subq	$56, %rsp
	cmpq	$0, 128(%rsp)
	movq	112(%rsp), %rdx
	movq	120(%rsp), %r9
	je	.Lbig53_mul_review_1504
	movq	%rcx, %rax
	movq	%r8, %rcx
	leal	1(%rbx), %r8d
	cmpl	$1, %r8d
	jbe	.Lbig53_mul_review_1523
	cmpl	$1, %ebx
	jne	.Lbig53_mul_review_1504
.Lbig53_mul_review_1523:
	leal	1(%rbp), %r8d
	cmpl	$1, %r8d
	jbe	.Lbig53_mul_review_1524
	cmpl	$1, %ebp
	jne	.Lbig53_mul_review_1504
.Lbig53_mul_review_1524:
	movabsq	$2305843009213693951, %r11
	cmpq	%rsi, %r11
	jb	.Lbig53_mul_review_1486
	movq	%r11, %r8
	subq	%rsi, %r8
	cmpq	%rcx, %r8
	jb	.Lbig53_mul_review_1486
	leaq	(%rsi,%rcx), %r10
	cmpq	%r10, %r9
	jb	.Lbig53_mul_review_1487
	movl	$-1, %r8d
	cmpq	%r9, %r11
	jb	.Lbig53_mul_review_1414
	testq	%rdx, %rdx
	jne	.Lbig53_mul_review_1525
	testq	%r9, %r9
	jne	.Lbig53_mul_review_1414
.Lbig53_mul_review_1525:
	leaq	0(,%r9,8), %r11
	movq	%rdx, %r13
	addq	%rdx, %r11
	jc	.Lbig53_mul_review_1486
	testq	%rsi, %rsi
	je	.Lbig53_mul_review_1526
	movl	$-1, %r8d
	testq	%rdi, %rdi
	jne	.Lbig53_mul_review_1526
.Lbig53_mul_review_1414:
	addq	$56, %rsp
	movl	%r8d, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.Lbig53_mul_review_1526:
	leaq	0(,%rsi,8), %r12
	addq	%rdi, %r12
	jc	.Lbig53_mul_review_1486
	testq	%rcx, %rcx
	je	.Lbig53_mul_review_1527
	movl	$-1, %r8d
	testq	%rax, %rax
	je	.Lbig53_mul_review_1414
.Lbig53_mul_review_1527:
	leaq	0(,%rcx,8), %r8
	addq	%rax, %r8
	movq	%r8, 8(%rsp)
	movl	$-1, %r8d
	jc	.Lbig53_mul_review_1414
	movq	144(%rsp), %r15
	shrq	$61, %r15
	jne	.Lbig53_mul_review_1414
	cmpq	$0, 144(%rsp)
	setne	%r15b
	cmpq	$0, 136(%rsp)
	sete	%r14b
	andb	%r14b, %r15b
	jne	.Lbig53_mul_review_1414
	movq	144(%rsp), %r14
	salq	$3, %r14
	addq	136(%rsp), %r14
	movq	%r14, 16(%rsp)
	setc	%r14b
	movzbl	%r14b, %r14d
	movq	%r14, 24(%rsp)
	jc	.Lbig53_mul_review_1414
	cmpq	$-5, 128(%rsp)
	ja	.Lbig53_mul_review_1414
	movq	128(%rsp), %r14
	movq	%rsi, %r8
	addq	$4, %r14
	movq	%r14, 32(%rsp)
	movq	16(%rsp), %r14
	testq	%rsi, %rsi
	jne	.Lbig53_mul_review_1429
	jmp	.Lbig53_mul_review_1635
	.p2align 4
	.p2align 4,,10
	.p2align 3
.Lbig53_mul_review_1431:
	subq	$1, %r8
	je	.Lbig53_mul_review_1500
.Lbig53_mul_review_1429:
	cmpq	$0, -8(%rdi,%r8,8)
	je	.Lbig53_mul_review_1431
	movq	%r14, 16(%rsp)
	xorl	%r8d, %r8d
.Lbig53_mul_review_1430:
	testl	%ebx, %ebx
	sete	47(%rsp)
	movzbl	47(%rsp), %r14d
	cmpb	%r8b, %r14b
	jne	.Lbig53_mul_review_1504
	movq	16(%rsp), %r14
	movq	%rcx, %r8
	testq	%rcx, %rcx
	jne	.Lbig53_mul_review_1432
	jmp	.Lbig53_mul_review_1636
	.p2align 4
	.p2align 4,,10
	.p2align 3
.Lbig53_mul_review_1434:
	subq	$1, %r8
	je	.Lbig53_mul_review_1503
.Lbig53_mul_review_1432:
	cmpq	$0, -8(%rax,%r8,8)
	je	.Lbig53_mul_review_1434
	movq	%r14, 16(%rsp)
.Lbig53_mul_review_1433:
	testl	%ebp, %ebp
	sete	%r8b
	cmpb	%r15b, %r8b
	jne	.Lbig53_mul_review_1504
	testq	%r9, %r9
	je	.Lbig53_mul_review_1435
	cmpq	%r11, 128(%rsp)
	jnb	.Lbig53_mul_review_1435
	movq	32(%rsp), %r14
	cmpq	%r14, %rdx
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1435:
	testq	%rsi, %rsi
	jne	.Lbig53_mul_review_1437
	testq	%r10, %r10
	je	.Lbig53_mul_review_1438
	movq	32(%rsp), %r14
	cmpq	%r14, %rax
	jnb	.Lbig53_mul_review_1528
	movq	8(%rsp), %r15
	cmpq	%r15, 128(%rsp)
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1528:
	cmpq	$0, 144(%rsp)
	jne	.Lbig53_mul_review_1440
.Lbig53_mul_review_1627:
	cmpq	%r11, %rax
	jnb	.Lbig53_mul_review_1449
	movq	8(%rsp), %rax
	cmpq	%rax, %rdx
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1449:
	cmpq	$1, %r10
	je	.Lbig53_mul_review_1471
	movq	%r10, %rcx
	pxor	%xmm0, %xmm0
	shrq	%rcx
	salq	$4, %rcx
	leaq	(%rdx,%rcx), %rax
	andl	$16, %ecx
	je	.Lbig53_mul_review_1472
	leaq	16(%rdx), %r13
	movups	%xmm0, (%rdx)
	cmpq	%r13, %rax
	je	.Lbig53_mul_review_1630
	.p2align 5
	.p2align 4
	.p2align 3
.Lbig53_mul_review_1472:
	movups	%xmm0, 0(%r13)
	addq	$32, %r13
	movups	%xmm0, -16(%r13)
	cmpq	%r13, %rax
	jne	.Lbig53_mul_review_1472
.Lbig53_mul_review_1630:
	testb	$1, %r10b
	je	.Lbig53_mul_review_1474
	andq	$-2, %r10
	movq	%r10, 24(%rsp)
.Lbig53_mul_review_1471:
	movq	24(%rsp), %rax
	movq	$0, (%rdx,%rax,8)
.Lbig53_mul_review_1474:
	movq	128(%rsp), %rax
	xorl	%r8d, %r8d
	movl	$0, (%rax)
	jmp	.Lbig53_mul_review_1414
	.p2align 4,,10
	.p2align 3
.Lbig53_mul_review_1504:
	movl	$-5, %r8d
	jmp	.Lbig53_mul_review_1414
	.p2align 4,,10
	.p2align 3
.Lbig53_mul_review_1486:
	movl	$-1, %r8d
	jmp	.Lbig53_mul_review_1414
.Lbig53_mul_review_1487:
	movl	$-4, %r8d
	jmp	.Lbig53_mul_review_1414
.Lbig53_mul_review_1500:
	movq	%r14, 16(%rsp)
.Lbig53_mul_review_1635:
	movl	$1, %r8d
	jmp	.Lbig53_mul_review_1430
.Lbig53_mul_review_1503:
	movq	%r14, 16(%rsp)
.Lbig53_mul_review_1636:
	movl	$1, %r15d
	jmp	.Lbig53_mul_review_1433
.Lbig53_mul_review_1437:
	cmpq	%r12, 128(%rsp)
	jnb	.Lbig53_mul_review_1529
	movq	32(%rsp), %r15
	cmpq	%r15, %rdi
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1529:
	testq	%rcx, %rcx
	je	.Lbig53_mul_review_1445
	movq	8(%rsp), %r14
	cmpq	%r14, 128(%rsp)
	jnb	.Lbig53_mul_review_1530
	movq	32(%rsp), %r15
	cmpq	%r15, %rax
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1530:
	cmpq	$0, 144(%rsp)
	jne	.Lbig53_mul_review_1440
	cmpq	%rcx, %rsi
	je	.Lbig53_mul_review_1443
	testq	%rsi, %rsi
	je	.Lbig53_mul_review_1627
	cmpq	%r12, %rdx
	jnb	.Lbig53_mul_review_1532
	cmpq	%r11, %rdi
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1532:
	testq	%rcx, %rcx
	je	.Lbig53_mul_review_1461
.Lbig53_mul_review_1460:
	movq	8(%rsp), %r15
	cmpq	%r15, %rdx
	jnb	.Lbig53_mul_review_1534
	cmpq	%r11, %rax
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1534:
	cmpq	$0, 144(%rsp)
	je	.Lbig53_mul_review_1465
	testq	%rsi, %rsi
	je	.Lbig53_mul_review_1458
	cmpq	%r12, 136(%rsp)
	jnb	.Lbig53_mul_review_1458
	movq	16(%rsp), %r15
	cmpq	%r15, %rdi
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1458:
	movq	8(%rsp), %r14
	cmpq	%r14, 136(%rsp)
	jnb	.Lbig53_mul_review_1535
	movq	16(%rsp), %r15
	cmpq	%r15, %rax
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1535:
	cmpq	%r11, 136(%rsp)
	jnb	.Lbig53_mul_review_1465
	movq	16(%rsp), %r15
	cmpq	%r15, %rdx
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1465:
	testq	%rsi, %rsi
	je	.Lbig53_mul_review_1461
	testq	%rcx, %rcx
	je	.Lbig53_mul_review_1461
	movq	%rdx, %r8
	movq	%rax, %rdx
	call	kru_mp52_mul_rect@PLT
	movl	%eax, %r8d
.Lbig53_mul_review_1456:
	testl	%r8d, %r8d
	jne	.Lbig53_mul_review_1414
	imull	%ebp, %ebx
	movq	128(%rsp), %rax
	movl	%ebx, (%rax)
	jmp	.Lbig53_mul_review_1414
.Lbig53_mul_review_1440:
	movq	16(%rsp), %r15
	cmpq	%r15, 128(%rsp)
	jnb	.Lbig53_mul_review_1531
	movq	32(%rsp), %r15
	cmpq	%r15, 136(%rsp)
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1531:
	cmpq	%rcx, %rsi
	je	.Lbig53_mul_review_1443
	testq	%rsi, %rsi
	jne	.Lbig53_mul_review_1453
	cmpq	%r11, %rax
	jnb	.Lbig53_mul_review_1458
	movq	8(%rsp), %r14
	cmpq	%r14, %rdx
	jnb	.Lbig53_mul_review_1458
.Lbig53_mul_review_1522:
	movl	$-2, %r8d
	jmp	.Lbig53_mul_review_1414
.Lbig53_mul_review_1438:
	cmpq	$0, 144(%rsp)
	je	.Lbig53_mul_review_1443
	movq	16(%rsp), %rcx
	cmpq	%rcx, 128(%rsp)
	jnb	.Lbig53_mul_review_1443
	movq	32(%rsp), %rcx
	movl	$-2, %r8d
	cmpq	%rcx, 136(%rsp)
	jb	.Lbig53_mul_review_1414
.Lbig53_mul_review_1443:
	movq	136(%rsp), %r8
	movq	144(%rsp), %r9
	movq	%rsi, %rcx
	movq	%rax, %rsi
	call	kru_mp52_mul@PLT
	movl	%eax, %r8d
	jmp	.Lbig53_mul_review_1456
.Lbig53_mul_review_1445:
	cmpq	$0, 144(%rsp)
	jne	.Lbig53_mul_review_1450
	cmpq	%r11, %rdi
	jnb	.Lbig53_mul_review_1449
	cmpq	%r12, %rdx
	jnb	.Lbig53_mul_review_1449
	jmp	.Lbig53_mul_review_1522
	.p2align 4,,10
	.p2align 3
.Lbig53_mul_review_1450:
	movq	32(%rsp), %r14
	cmpq	%r14, 136(%rsp)
	jnb	.Lbig53_mul_review_1453
	movq	16(%rsp), %r15
	cmpq	%r15, 128(%rsp)
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1453:
	cmpq	%r12, %rdx
	jnb	.Lbig53_mul_review_1533
	cmpq	%r11, %rdi
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1533:
	testq	%rcx, %rcx
	jne	.Lbig53_mul_review_1460
	cmpq	%r12, 136(%rsp)
	jnb	.Lbig53_mul_review_1481
	movq	16(%rsp), %rax
	cmpq	%rax, %rdi
	jb	.Lbig53_mul_review_1522
.Lbig53_mul_review_1481:
	cmpq	%r11, 136(%rsp)
	jnb	.Lbig53_mul_review_1449
	movq	16(%rsp), %rax
	cmpq	%rax, %rdx
	jnb	.Lbig53_mul_review_1449
	jmp	.Lbig53_mul_review_1522
.Lbig53_mul_review_1461:
	testq	%r10, %r10
	jne	.Lbig53_mul_review_1449
	jmp	.Lbig53_mul_review_1474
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
	je	.L1684
	testq	%r8, %r8
	je	.L1684
	movq	%rdi, %r11
	testq	%rdi, %rdi
	je	.L1669
	movq	%rdi, %r10
	addq	%rbx, %r10
	jc	.L1669
	movq	%rcx, %rax
	movq	%rcx, %r13
	shrq	$61, %rax
	jne	.L1669
	movq	%rdx, %rbp
	testq	%rcx, %rcx
	je	.L1689
	movl	$-1, %eax
	testq	%rdx, %rdx
	je	.L1600
.L1689:
	leaq	0(,%r13,8), %rdx
	addq	%rbp, %rdx
	jc	.L1669
	movq	%rsi, %rax
	shrq	$61, %rax
	jne	.L1669
	testq	%rsi, %rsi
	je	.L1690
	movl	$-1, %eax
	testq	%r9, %r9
	je	.L1600
.L1690:
	leaq	0(,%rsi,8), %rax
	xorl	%edi, %edi
	addq	%r9, %rax
	setc	%dil
	testq	%rdi, %rdi
	jne	.L1669
	cmpq	$-5, %r8
	ja	.L1669
	leaq	4(%r8), %rcx
	cmpq	%r13, %rsi
	jb	.L1610
	cmpq	%rdx, %r11
	jnb	.L1691
	cmpq	%r10, %rbp
	jb	.L1675
.L1691:
	cmpq	%rax, %r11
	jnb	.L1692
	cmpq	%r10, %r9
	jb	.L1675
.L1692:
	cmpq	%rax, %rbp
	jnb	.L1693
	cmpq	%rdx, %r9
	jb	.L1675
.L1693:
	cmpq	%rdx, %r8
	jnb	.L1694
	cmpq	%rcx, %rbp
	jb	.L1675
.L1694:
	cmpq	%rax, %r8
	jnb	.L1695
	cmpq	%rcx, %r9
	jb	.L1675
.L1695:
	cmpq	%r10, %r8
	jnb	.L1696
	cmpq	%rcx, %r11
	jb	.L1675
.L1696:
	movzbl	(%r11), %eax
	leal	-43(%rax), %edx
	andl	$253, %edx
	jne	.L1676
	xorl	%r14d, %r14d
	cmpb	$45, %al
	setne	%r14b
	leal	-1(%r14,%r14), %r14d
	cmpq	$1, %rbx
	je	.L1684
	movl	$1, %r12d
.L1617:
	leaq	1(%r12), %rax
	xorl	%r10d, %r10d
	xorl	%esi, %esi
	jmp	.L1620
	.p2align 4,,10
	.p2align 3
.L1782:
	cmpb	$95, %dl
	jne	.L1684
	testl	%r10d, %r10d
	je	.L1684
	cmpq	%rbx, %rax
	jnb	.L1684
	movzbl	(%r11,%rax), %ecx
	leal	-48(%rcx), %edx
	cmpb	$9, %dl
	ja	.L1684
	xorl	%r10d, %r10d
	leaq	1(%rax), %rdx
	cmpq	%rax, %rbx
	je	.L1781
.L1683:
	movq	%rdx, %rax
.L1620:
	movzbl	-1(%r11,%rax), %edx
	leal	-48(%rdx), %ecx
	cmpb	$9, %cl
	ja	.L1782
	movl	$1, %r10d
	movl	$1, %esi
	leaq	1(%rax), %rdx
	cmpq	%rax, %rbx
	jne	.L1683
.L1781:
	testl	%esi, %esi
	je	.L1684
	testq	%r13, %r13
	je	.L1626
	cmpq	$1, %r13
	je	.L1685
	movq	%r13, %rdx
	movq	%r9, %rax
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%r9,%rdx), %rcx
	andl	$16, %edx
	je	.L1624
	leaq	16(%r9), %rax
	movups	%xmm0, (%r9)
	cmpq	%rcx, %rax
	je	.L1771
	.p2align 4,,10
	.p2align 3
.L1624:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rcx, %rax
	jne	.L1624
.L1771:
	testb	$1, %r13b
	je	.L1626
	movq	%r13, %rax
	andq	$-2, %rax
.L1623:
	movq	$0, (%r9,%rax,8)
.L1626:
	movl	%r14d, -20(%rsp)
	xorl	%esi, %esi
	movq	%rbp, %r15
	movq	%r8, %r14
	movq	%rdi, -16(%rsp)
	cmpq	%rbx, %r12
	jnb	.L1783
	.p2align 4,,10
	.p2align 3
.L1688:
	xorl	%r8d, %r8d
	movq	%r12, %r10
	xorl	%edx, %edx
	movl	$1, %ecx
	.p2align 4,,10
	.p2align 3
.L1629:
	addq	$1, %r10
	movzbl	-1(%r11,%r10), %eax
	cmpb	$95, %al
	je	.L1628
	subl	$48, %eax
	leaq	(%r8,%r8,4), %rdi
	leaq	(%rcx,%rcx,4), %rcx
	addl	$1, %edx
	cltq
	addq	%rcx, %rcx
	leaq	(%rax,%rdi,2), %r8
.L1628:
	cmpq	%rbx, %r10
	jnb	.L1631
	cmpl	$18, %edx
	jbe	.L1629
.L1631:
	testq	%rsi, %rsi
	je	.L1784
.L1632:
	leaq	(%r9,%rsi,8), %rbp
	movq	%r9, %rdi
	.p2align 4,,10
	.p2align 3
.L1635:
	movq	%rcx, %rax
	mulq	(%rdi)
	addq	%r8, %rax
	adcq	$0, %rdx
	movq	%rax, (%rdi)
	addq	$8, %rdi
	movq	%rdx, %r8
	cmpq	%rdi, %rbp
	jne	.L1635
	testq	%rdx, %rdx
	je	.L1641
.L1637:
	cmpq	%r13, %rsi
	jnb	.L1610
	movq	%r8, (%r9,%rsi,8)
	addq	$1, %rsi
	jmp	.L1641
	.p2align 4,,10
	.p2align 3
.L1643:
	subq	$1, %rsi
	je	.L1642
.L1641:
	cmpq	$0, -8(%r9,%rsi,8)
	je	.L1643
	cmpq	%rbx, %r10
	jnb	.L1644
.L1787:
	cmpq	%rbx, %r12
	jnb	.L1785
	movq	%r10, %r12
	cmpq	%rbx, %r12
	jb	.L1688
.L1783:
	testq	%rsi, %rsi
	je	.L1786
	movq	%r12, %r10
	xorl	%r8d, %r8d
	movl	$1, %ecx
	jmp	.L1632
	.p2align 4,,10
	.p2align 3
.L1669:
	movl	$-1, %eax
.L1600:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1684:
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
.L1676:
	xorl	%r12d, %r12d
	movl	$1, %r14d
	jmp	.L1617
.L1784:
	testq	%r8, %r8
	jne	.L1637
	.p2align 4,,10
	.p2align 3
.L1642:
	xorl	%esi, %esi
	cmpq	%rbx, %r10
	jb	.L1787
.L1644:
	movq	%r14, %r8
	movq	-16(%rsp), %rdi
	movl	-20(%rsp), %r14d
	movq	%r15, %rbp
	testq	%r13, %r13
	je	.L1655
.L1650:
	leaq	-1(%r13), %rax
	cmpq	$2, %rax
	jbe	.L1657
	leaq	8(%r9), %rax
	cmpq	%rax, %rbp
	jne	.L1788
	.p2align 4,,10
	.p2align 3
.L1657:
	movq	(%r9,%rdi,8), %rax
	movq	%rax, 0(%rbp,%rdi,8)
	addq	$1, %rdi
	cmpq	%rdi, %r13
	jne	.L1657
	.p2align 4,,10
	.p2align 3
.L1655:
	testq	%rsi, %rsi
	jne	.L1651
.L1659:
	xorl	%r14d, %r14d
.L1651:
	movl	%r14d, (%r8)
	xorl	%eax, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1610:
	movl	$-4, %eax
	jmp	.L1600
.L1788:
	movq	%r13, %rax
	shrq	%rax
	salq	$4, %rax
	.p2align 4,,10
	.p2align 3
.L1653:
	movdqu	(%r9,%rdi), %xmm1
	movups	%xmm1, 0(%rbp,%rdi)
	addq	$16, %rdi
	cmpq	%rdi, %rax
	jne	.L1653
	movq	%r13, %rax
	andq	$-2, %rax
	andl	$1, %r13d
	je	.L1655
	movq	(%r9,%rax,8), %rdx
	movq	%rdx, 0(%rbp,%rax,8)
	jmp	.L1655
.L1675:
	movl	$-2, %eax
	jmp	.L1600
.L1786:
	movq	%r14, %r8
	movq	-16(%rsp), %rdi
	movl	-20(%rsp), %r14d
	movq	%r15, %rbp
	testq	%r13, %r13
	jne	.L1650
	jmp	.L1659
.L1685:
	xorl	%eax, %eax
	jmp	.L1623
.L1785:
	testq	%rsi, %rsi
	je	.L1645
.L1648:
	leaq	(%r9,%rsi,8), %rdx
	movq	%r9, %rax
	testb	$1, %sil
	je	.L1646
	leaq	8(%r9), %rax
	cmpq	%rax, %rdx
	je	.L1647
	.p2align 4,,10
	.p2align 3
.L1646:
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L1646
	.p2align 4,,10
	.p2align 3
.L1647:
	cmpq	$0, -8(%r9,%rsi,8)
	jne	.L1648
	subq	$1, %rsi
	jne	.L1647
.L1645:
.L1769:
	jmp	.L1769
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
	je	.L1875
	movq	%rcx, %rbx
	leal	1(%r15), %ecx
	movq	%r8, %rax
	cmpl	$1, %ecx
	jbe	.L1876
	cmpl	$1, %r15d
	jne	.L1875
.L1876:
	cmpq	%rdi, %rdx
	jb	.L1792
	movq	%rdi, %rcx
	shrq	$61, %rcx
	jne	.L1794
	testq	%rdi, %rdi
	je	.L1877
	testq	%r11, %r11
	je	.L1794
.L1877:
	leaq	0(,%rdi,8), %rcx
	addq	%r11, %rcx
	jc	.L1794
	testq	%rax, %rax
	je	.L1878
	testq	%rbx, %rbx
	je	.L1794
.L1878:
	movq	%rbx, %r8
	addq	%rax, %r8
	jc	.L1794
	movq	%rdx, %r15
	shrq	$61, %r15
	jne	.L1794
	testq	%rdx, %rdx
	je	.L1879
	testq	%rsi, %rsi
	je	.L1794
.L1879:
	salq	$3, %rdx
	addq	%rsi, %rdx
	jc	.L1794
	cmpq	$-9, %r9
	ja	.L1794
	leaq	8(%r9), %r10
	cmpq	%r8, %r11
	jnb	.L1880
	cmpq	%rcx, %rbx
	jb	.L1862
.L1880:
	cmpq	%rdx, %r11
	jnb	.L1881
	cmpq	%rcx, %rsi
	jb	.L1862
.L1881:
	cmpq	%rdx, %rbx
	jnb	.L1882
	cmpq	%r8, %rsi
	jb	.L1862
.L1882:
	cmpq	%r8, %r9
	jnb	.L1883
	cmpq	%r10, %rbx
	jb	.L1862
.L1883:
	cmpq	%rdx, %r9
	jnb	.L1884
	cmpq	%r10, %rsi
	jb	.L1862
.L1884:
	cmpq	%rcx, %r9
	jnb	.L1885
	cmpq	%r10, %r11
	jb	.L1862
.L1885:
	testq	%rdi, %rdi
	jne	.L1810
	jmp	.L1812
	.p2align 4,,10
	.p2align 3
.L1813:
	subq	$1, %rdi
	je	.L1812
.L1810:
	cmpq	$0, -8(%r11,%rdi,8)
	je	.L1813
	movl	-28(%rsp), %ecx
	testl	%ecx, %ecx
	je	.L1875
	leaq	-1(%rdi), %rcx
	cmpq	$2, %rcx
	jbe	.L1865
	leaq	8(%r11), %r8
	xorl	%edx, %edx
	cmpq	%r8, %rsi
	jne	.L1951
	.p2align 4,,10
	.p2align 3
.L1820:
	movq	(%r11,%rdx,8), %r8
	movq	%r8, (%rsi,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, %rdi
	jne	.L1820
	.p2align 4,,10
	.p2align 3
.L1821:
	xorl	%ebp, %ebp
	movq	%rdi, %r13
	leaq	-1(%rdi), %r10
	movq	%rax, %r15
	movabsq	$-8446744073709551616, %r14
	.p2align 4,,10
	.p2align 3
.L1822:
	movq	%r10, %r8
	xorl	%r12d, %r12d
	.p2align 4,,10
	.p2align 3
.L1823:
	movq	(%rsi,%r8,8), %rax
	movq	%r12, %rdx
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R159/runtime/bigint53/kru_bigint53.c" 1
	divq %r14
# 0 "" 2
#NO_APP
	movq	%rax, (%rsi,%r8,8)
	movq	%rdx, %r12
	subq	$1, %r8
	jnb	.L1823
	leaq	1(%rbp), %r8
	jmp	.L1824
	.p2align 4,,10
	.p2align 3
.L1826:
	movq	%r10, %r13
	testq	%r10, %r10
	je	.L1825
	subq	$1, %r10
.L1824:
	cmpq	$0, -8(%rsi,%r13,8)
	je	.L1826
	movq	%r8, %rbp
	jmp	.L1822
	.p2align 4,,10
	.p2align 3
.L1794:
	movl	$-1, %eax
.L1789:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1825:
	movabsq	$970881267037344820, %r10
	movq	%r15, %rax
	cmpq	%r8, %r10
	jb	.L1794
	leaq	(%r8,%r8,8), %r10
	leaq	(%r8,%r10,2), %r14
	cmpq	$9, %rdx
	jbe	.L1867
	movq	%r12, %rdx
	movl	$1, %r13d
	movq	%rax, %r12
	movabsq	$-3689348814741910323, %r15
	.p2align 4,,10
	.p2align 3
.L1828:
	movq	%rdx, %rax
	movq	%rdx, %r10
	addl	$1, %r13d
	mulq	%r15
	shrq	$3, %rdx
	cmpq	$99, %r10
	ja	.L1828
	movq	%r12, %rax
.L1827:
	addq	%r13, %r14
	xorl	%r12d, %r12d
	cmpl	$-1, -28(%rsp)
	sete	%r12b
	leaq	-19(%r14,%r12), %r12
	cmpq	%r12, %rax
	jb	.L1792
	cmpq	$2, %rcx
	jbe	.L1868
	leaq	8(%r11), %r10
	xorl	%edx, %edx
	cmpq	%r10, %rsi
	jne	.L1952
	.p2align 4,,10
	.p2align 3
.L1835:
	movq	(%r11,%rdx,8), %r10
	movq	%r10, (%rsi,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, %rdi
	jne	.L1835
	.p2align 4,,10
	.p2align 3
.L1836:
	movabsq	$-8446744073709551616, %r11
	xorl	%r10d, %r10d
	movq	%r12, %r14
	movabsq	$-3689348814741910323, %r13
	testq	%r8, %r8
	je	.L1838
	xorl	%r8d, %r8d
	movq	%r12, -24(%rsp)
	movq	%rax, -16(%rsp)
	movq	%r8, %rdx
	testq	%rdi, %rdi
	je	.L1848
	.p2align 4,,10
	.p2align 3
.L1839:
	movq	(%rsi,%rcx,8), %rax
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R159/runtime/bigint53/kru_bigint53.c" 1
	divq %r11
# 0 "" 2
#NO_APP
	movq	%rax, (%rsi,%rcx,8)
	subq	$1, %rcx
	jnb	.L1839
	movq	%rdx, %r8
	cmpq	%rbp, %r10
	je	.L1953
.L1842:
	movq	%r10, %r15
	movl	$19, %r12d
.L1845:
	subq	$1, %r14
	xorl	%ecx, %ecx
	leaq	(%rbx,%r14), %r10
	.p2align 4,,10
	.p2align 3
.L1847:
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
	jb	.L1847
	leal	-1(%r12), %eax
	subq	%rax, %r14
	testq	%rdi, %rdi
	jne	.L1849
	jmp	.L1954
	.p2align 4,,10
	.p2align 3
.L1851:
	subq	$1, %rdi
	je	.L1850
.L1849:
	cmpq	$0, -8(%rsi,%rdi,8)
	je	.L1851
.L1850:
	leaq	1(%r15), %r10
	cmpq	%rbp, %r15
	je	.L1946
	xorl	%r8d, %r8d
	leaq	-1(%rdi), %rcx
	movq	%r8, %rdx
	testq	%rdi, %rdi
	jne	.L1839
.L1848:
	cmpq	%r10, %rbp
	je	.L1871
	xorl	%edi, %edi
	xorl	%r8d, %r8d
	jmp	.L1842
	.p2align 4,,10
	.p2align 3
.L1953:
	cmpq	$9, %rdx
	jbe	.L1872
	movl	$1, %r12d
	.p2align 4,,10
	.p2align 3
.L1843:
	movq	%rdx, %rax
	movq	%rdx, %rcx
	addl	$1, %r12d
	mulq	%r13
	shrq	$3, %rdx
	cmpq	$99, %rcx
	ja	.L1843
	movq	%r10, %r15
	testl	%r12d, %r12d
	jne	.L1845
	jmp	.L1849
	.p2align 4,,10
	.p2align 3
.L1812:
	movl	-28(%rsp), %edx
	testl	%edx, %edx
	jne	.L1875
	testq	%rax, %rax
	je	.L1792
	movb	$48, (%rbx)
	cmpq	$1, %rax
	je	.L1816
	movb	$0, 1(%rbx)
.L1816:
	movl	$1, %r12d
.L1854:
	popq	%rbx
	xorl	%eax, %eax
	popq	%rbp
	movq	%r12, (%r9)
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1954:
	leaq	1(%r15), %r10
	cmpq	%r15, %rbp
	jne	.L1848
	.p2align 4,,10
	.p2align 3
.L1946:
	movq	-24(%rsp), %r12
	movq	-16(%rsp), %rax
.L1838:
	cmpl	$-1, -28(%rsp)
	jne	.L1852
	movb	$45, -1(%rbx,%r14)
.L1852:
	cmpq	%rax, %r12
	jnb	.L1854
	movb	$0, (%rbx,%r12)
	jmp	.L1854
.L1951:
	movq	%rdi, %r8
	shrq	%r8
	salq	$4, %r8
	.p2align 4,,10
	.p2align 3
.L1818:
	movdqu	(%r11,%rdx), %xmm0
	movups	%xmm0, (%rsi,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %r8
	jne	.L1818
	movq	%rdi, %rdx
	andq	$-2, %rdx
	testb	$1, %dil
	je	.L1821
	movq	(%r11,%rdx,8), %r8
	movq	%r8, (%rsi,%rdx,8)
	jmp	.L1821
.L1952:
	movq	%rdi, %r10
	shrq	%r10
	salq	$4, %r10
	.p2align 4,,10
	.p2align 3
.L1833:
	movdqu	(%r11,%rdx), %xmm1
	movups	%xmm1, (%rsi,%rdx)
	addq	$16, %rdx
	cmpq	%r10, %rdx
	jne	.L1833
	movq	%rdi, %rdx
	andq	$-2, %rdx
	testb	$1, %dil
	je	.L1836
	movq	(%r11,%rdx,8), %r10
	movq	%r10, (%rsi,%rdx,8)
	jmp	.L1836
.L1865:
	xorl	%edx, %edx
	jmp	.L1820
.L1868:
	xorl	%edx, %edx
	jmp	.L1835
.L1871:
	movq	%rbp, %r15
	xorl	%edi, %edi
	xorl	%r8d, %r8d
.L1841:
	movl	$1, %r12d
	jmp	.L1845
.L1862:
	movl	$-2, %eax
	jmp	.L1789
.L1875:
	movl	$-5, %eax
	jmp	.L1789
.L1792:
	movl	$-4, %eax
	jmp	.L1789
.L1872:
	movq	%rbp, %r15
	jmp	.L1841
.L1867:
	movl	$1, %r13d
	jmp	.L1827
	.size	kru_big53_format, .-kru_big53_format
	.p2align 4
	.globl	kru_big53_fast_div_scratch_limbs
	.type	kru_big53_fast_div_scratch_limbs, @function
kru_big53_fast_div_scratch_limbs:
	endbr64
	movq	%rsi, %rax
	movl	$512, %edx
	shrq	%rax
	cmpq	$1026, %rsi
	cmovnb	%rdx, %rax
	cmpq	$127, %rsi
	jbe	.L1972
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	movq	%rdi, %r12
	pushq	%rbp
	pushq	%rbx
	movq	%rsi, %rbx
	subq	$40, %rsp
	cmpq	%rsi, %rdi
	jb	.L1960
	movq	%rsi, %rdx
	movq	%rdi, %r13
	shrq	$2, %rdx
	subq	%rsi, %r13
	cmpq	%rax, %rdx
	cmovb	%rax, %rdx
	cmpq	%rdx, %r13
	jnb	.L1975
.L1960:
	xorl	%eax, %eax
.L1955:
	addq	$40, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1975:
	xorl	%ebp, %ebp
	movl	$1, %ecx
	jmp	.L1965
	.p2align 4,,10
	.p2align 3
.L1976:
	testq	%rcx, %rcx
	js	.L1964
	addq	%rcx, %rcx
.L1965:
	xorl	%edx, %edx
	movq	%rbx, %rax
	leaq	-1(%rbp), %rsi
	divq	%rcx
	cmpq	$1, %rdx
	sbbq	$-1, %rax
	cmpq	$32, %rax
	ja	.L1961
	mulq	%rcx
	jo	.L1964
	cmpq	%rax, %rsi
	jb	.L1961
	leaq	-1(%rax), %rsi
	movq	%rax, %rbp
.L1961:
	cmpq	%rbx, %rcx
	jb	.L1976
.L1964:
	movabsq	$576460752303423486, %rax
	cmpq	%rsi, %rax
	jb	.L1960
	leaq	0(,%rbp,4), %r14
	leaq	(%r14,%rbp), %rcx
	cmpq	$32, %rbp
	ja	.L1966
	leaq	1(%rbp,%rbp), %rax
.L1967:
	subq	$1, %rbx
	leaq	1(%rax,%rcx), %rdx
	subq	%rbp, %rbx
	subq	%rdx, %rbx
	cmpq	%r12, %rbx
	jb	.L1960
	leaq	0(%r13,%rbp), %rax
	addq	%rdx, %rax
	jmp	.L1955
	.p2align 4,,10
	.p2align 3
.L1972:
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L1966:
	movq	%rbp, %rsi
	shrq	%rsi
	cmpq	$65, %rbp
	ja	.L1968
	leaq	1(%rsi,%rsi), %r15
.L1969:
	movq	%rsi, %rdi
	movq	%rcx, 16(%rsp)
	movq	%rsi, 8(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	movq	8(%rsp), %rsi
	movq	16(%rsp), %rcx
	movq	%rax, %rdx
	cmpq	%r15, %rdx
	leaq	2(%rsi,%r14), %rax
	cmovb	%r15, %rdx
	addq	%rdx, %rax
	movq	$-2, %rdx
	subq	%rcx, %rdx
	cmpq	%rax, %rdx
	jb	.L1960
	jmp	.L1967
.L1968:
	movq	%rbp, %r15
	movq	%rcx, 24(%rsp)
	shrq	$2, %r15
	movq	%rsi, 16(%rsp)
	movq	%r15, %rdi
	call	bz_workspace_2n
	movq	%r15, %rdi
	movq	%rax, 8(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	movq	8(%rsp), %rdx
	movq	16(%rsp), %rsi
	movq	24(%rsp), %rcx
	cmpq	%rax, %rdx
	leaq	2(%r15,%rsi,4), %r15
	cmovb	%rax, %rdx
	addq	%rdx, %r15
	jmp	.L1969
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
	subq	$392, %rsp
	movq	%r8, 88(%rsp)
	movq	448(%rsp), %r14
	movq	%r9, 8(%rsp)
	cmpq	$-1, %rsi
	je	.L2086
	movq	$-2, %rax
	movq	%rdi, %r13
	movq	%rsi, %rdi
	subq	%rsi, %rax
	cmpq	%rcx, %rax
	jb	.L2086
	movl	480(%rsp), %eax
	movq	%rdx, %rbp
	leaq	1(%rsi,%rcx), %rdx
	xorl	$1, %eax
	andl	$1, %eax
	movb	%al, 52(%rsp)
	cmpq	%rsi, 8(%rsp)
	jnb	.L1981
	testb	%al, %al
	jne	.L2014
.L1981:
	movq	8(%rsp), %r11
	testq	%r11, %r11
	sete	%al
	testb	%al, 480(%rsp)
	jne	.L2014
	cmpq	%rcx, 456(%rsp)
	jb	.L2014
	movq	88(%rsp), %rbx
	testq	%r11, %r11
	movq	464(%rsp), %r9
	pxor	%xmm0, %xmm0
	setne	%al
	testq	%rbx, %rbx
	movq	%rbx, 152(%rsp)
	sete	%sil
	andl	%eax, %esi
	cmpq	$0, 472(%rsp)
	setne	%r8b
	movb	%sil, 112(%rsp)
	cmpq	$0, 464(%rsp)
	leaq	0(,%r11,8), %rsi
	leaq	(%rbx,%rsi), %r10
	movq	%rsi, 96(%rsp)
	sete	%sil
	andl	%esi, %r8d
	movq	464(%rsp), %rsi
	movq	%r10, 24(%rsp)
	movb	%r8b, 80(%rsp)
	movq	%rsi, 160(%rsp)
	movq	472(%rsp), %rsi
	salq	$3, %rsi
	addq	%rsi, %r9
	movq	%rsi, 120(%rsp)
	cmpq	%r9, %rbx
	movq	%r9, 16(%rsp)
	movq	456(%rsp), %r9
	setb	%r8b
	cmpq	%r10, 464(%rsp)
	setb	%sil
	andl	%esi, %r8d
	testb	%al, %al
	movl	$1, %eax
	cmovne	%r11, %rax
	movb	%r8b, 64(%rsp)
	movq	%rax, %r8
	shrq	%rax
	salq	$4, %rax
	movq	%r8, 136(%rsp)
	addq	%rbx, %rax
	movq	%rax, 32(%rsp)
	movq	%r8, %rax
	andq	$-2, %rax
	movq	%rax, 72(%rsp)
	movq	%r8, %rax
	movq	%rbx, %r8
	andl	$1, %eax
	movq	%rax, 56(%rsp)
.L1983:
	cmpq	%rdx, 472(%rsp)
	jnb	.L2256
	cmpb	$0, 52(%rsp)
	jne	.L2014
.L2256:
	movabsq	$2305843009213693951, %rax
	cmpq	%rdi, %rax
	jb	.L2086
	testq	%rdi, %rdi
	je	.L2257
	testq	%r13, %r13
	je	.L2086
.L2257:
	leaq	0(,%rdi,8), %rsi
	addq	%r13, %rsi
	jc	.L2086
	movabsq	$2305843009213693951, %rax
	cmpq	%rcx, %rax
	jb	.L2086
	testq	%rcx, %rcx
	je	.L2258
	testq	%rbp, %rbp
	je	.L2086
.L2258:
	leaq	0(,%rcx,8), %rax
	movq	%rax, %r10
	movq	%rax, 40(%rsp)
	addq	%rbp, %r10
	jc	.L2086
	cmpb	$0, 112(%rsp)
	jne	.L2086
	movq	96(%rsp), %rax
	addq	%r8, %rax
	jc	.L2086
	movabsq	$2305843009213693951, %rbx
	movq	8(%rsp), %rax
	orq	%r9, %rax
	cmpq	%rax, %rbx
	jb	.L2086
	testq	%r9, %r9
	je	.L2259
	testq	%r14, %r14
	je	.L2086
.L2259:
	leaq	0(,%r9,8), %rax
	movq	%r14, 144(%rsp)
	addq	%r14, %rax
	jc	.L2086
	movabsq	$2305843009213693951, %rbx
	cmpq	472(%rsp), %rbx
	jb	.L2086
	cmpb	$0, 80(%rsp)
	jne	.L2086
	xorl	%r11d, %r11d
	movq	120(%rsp), %rbx
	addq	464(%rsp), %rbx
	setc	%r11b
	movq	%r11, %rbx
	movq	%rbx, 128(%rsp)
	testq	%rbx, %rbx
	jne	.L2086
	movq	24(%rsp), %rbx
	cmpq	%rbx, %r13
	jnb	.L2260
	cmpq	%rsi, %r8
	jb	.L2227
.L2260:
	movq	24(%rsp), %rbx
	cmpq	%rbx, %rbp
	jnb	.L2261
	cmpq	%r10, %r8
	jb	.L2227
.L2261:
	cmpq	%rax, %r13
	jnb	.L2262
	cmpq	%rsi, %r14
	jb	.L2227
.L2262:
	cmpq	%rax, %rbp
	jnb	.L2263
	cmpq	%r10, %r14
	jb	.L2227
.L2263:
	movq	16(%rsp), %rbx
	cmpq	%rbx, %r13
	jnb	.L2264
	cmpq	%rsi, 464(%rsp)
	jb	.L2227
.L2264:
	movq	16(%rsp), %rbx
	cmpq	%rbx, %rbp
	jnb	.L2265
	cmpq	%r10, 464(%rsp)
	jb	.L2227
.L2265:
	cmpq	%rax, %r8
	jnb	.L2266
	movq	24(%rsp), %rbx
	cmpq	%rbx, %r14
	jb	.L2227
.L2266:
	cmpb	$0, 64(%rsp)
	jne	.L2227
	movq	16(%rsp), %rbx
	cmpq	%rbx, %r14
	jnb	.L2267
	cmpq	%rax, 464(%rsp)
	jb	.L2227
.L2267:
	movq	%rdi, %r12
	testq	%rdi, %rdi
	jne	.L2007
	jmp	.L2008
	.p2align 4,,10
	.p2align 3
.L2009:
	subq	$1, %r12
	je	.L2008
.L2007:
	cmpq	$0, -8(%r13,%r12,8)
	je	.L2009
.L2008:
	testq	%rcx, %rcx
	je	.L2230
	movq	40(%rsp), %rax
	movq	%rcx, %rbx
	leaq	-8(%rbp,%rax), %r15
	jmp	.L2010
	.p2align 4,,10
	.p2align 3
.L2011:
	subq	$8, %r15
	subq	$1, %rbx
	je	.L2230
.L2010:
	movq	(%r15), %rax
	testq	%rax, %rax
	je	.L2011
	movl	480(%rsp), %esi
	testl	%esi, %esi
	je	.L2012
	cmpq	%rbx, %r12
	jnb	.L2013
	cmpq	$0, 8(%rsp)
	je	.L2014
.L2015:
	cmpq	$1, 8(%rsp)
	je	.L2233
.L2596:
	movq	32(%rsp), %rsi
	movq	%r8, %rax
	movq	%rsi, %rdx
	subq	%r8, %rdx
	andl	$16, %edx
	je	.L2583
	leaq	16(%r8), %rax
	movups	%xmm0, (%r8)
	cmpq	%rsi, %rax
	je	.L2540
.L2583:
	movq	%rsi, %rdx
.L2039:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L2039
.L2540:
	cmpq	$0, 56(%rsp)
	je	.L2041
	movq	72(%rsp), %rax
.L2038:
	movq	$0, (%r8,%rax,8)
.L2041:
	testq	%r9, %r9
	je	.L2017
.L2016:
	cmpq	$1, %r9
	je	.L2234
	movq	%r9, %rdx
	movq	%r14, %rax
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%r14,%rdx), %rsi
	andl	$16, %edx
	je	.L2046
	leaq	16(%r14), %rax
	movups	%xmm0, (%r14)
	cmpq	%rax, %rsi
	je	.L2539
	.p2align 4,,10
	.p2align 3
.L2046:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rsi
	jne	.L2046
.L2539:
	testb	$1, %r9b
	je	.L2017
	movq	%r9, %rax
	andq	$-2, %rax
.L2045:
	movq	$0, (%r14,%rax,8)
.L2017:
	cmpq	%rbx, %r12
	jb	.L2043
.L2021:
	xorl	%esi, %esi
	xorl	%edx, %edx
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
.L2044:
	movq	0(%rbp,%rsi,8), %rax
	testq	%rax, %rax
	je	.L2235
	testl	%r11d, %r11d
	jne	.L2057
	leaq	-1(%rax), %rdx
	testq	%rax, %rdx
	jne	.L2057
	rep bsfq	%rax, %rax
	movslq	%eax, %rdx
	leaq	1(%rsi), %rax
	cmpq	%rax, %rbx
	je	.L2058
	cmpq	$0, 0(%rbp,%rax,8)
	je	.L2588
.L2057:
	cmpq	$31, %rbx
	jbe	.L2077
	movq	0(%rbp), %rdx
	testq	%rdx, %rdx
	jne	.L2554
	addq	$8, %rbp
	xorl	%eax, %eax
	jmp	.L2080
	.p2align 4,,10
	.p2align 3
.L2590:
	cmpq	$0, 0(%rbp)
	leaq	8(%rbp), %rsi
	jne	.L2589
	movq	%rsi, %rbp
.L2080:
	movq	%rax, %r10
	addq	$1, %rax
	cmpq	%rbx, %rax
	jne	.L2590
	leaq	8(%r13), %rsi
	cmpq	%rsi, %r14
	jne	.L2591
	.p2align 4,,10
	.p2align 3
.L2084:
	movq	0(%r13,%rdx,8), %rsi
	movq	%rsi, (%r14,%rdx,8)
	movq	%rdx, %rsi
	addq	$1, %rdx
	cmpq	%rsi, %r10
	jne	.L2084
	.p2align 4,,10
	.p2align 3
.L2085:
	movq	%rdi, %rsi
	leaq	0(,%rax,8), %rdx
	subq	%rax, %r9
	subq	%rax, %rcx
	subq	%rax, %rsi
	addq	%rdx, %r14
	addq	%rdx, %r13
	cmpq	$-1, %rsi
	je	.L2086
	movq	$-2, %rdx
	subq	%rdi, %rdx
	addq	%rax, %rdx
	cmpq	%rcx, %rdx
	jb	.L2086
	leaq	1(%rsi,%rcx), %rdx
	cmpq	%rsi, 8(%rsp)
	jnb	.L2255
	cmpb	$0, 52(%rsp)
	jne	.L2014
.L2255:
	cmpq	%rcx, %r9
	jb	.L2014
	movq	%rsi, %rdi
	jmp	.L1983
	.p2align 4,,10
	.p2align 3
.L2086:
	movl	$-1, %eax
.L1977:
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
.L2588:
	movq	%rsi, %r10
	movl	$1, %r11d
.L2056:
	leaq	1(%rax), %rsi
	cmpq	%rbx, %rsi
	jne	.L2044
	cmpl	$1, %r11d
	jne	.L2057
	movq	%r10, %rsi
.L2058:
	movq	%r12, %rcx
	subq	%rsi, %rcx
	je	.L2059
	testq	%rdx, %rdx
	jne	.L2060
	leaq	-1(%rcx), %rax
	cmpq	$2, %rax
	jbe	.L2061
	leaq	8(,%rsi,8), %rax
	movq	88(%rsp), %r9
	leaq	0(%r13,%rax), %rdi
	cmpq	%rdi, %r9
	jne	.L2592
.L2061:
	movq	88(%rsp), %r9
	leaq	0(%r13,%rsi,8), %r8
	xorl	%eax, %eax
.L2065:
	movq	(%r8,%rax,8), %rdi
	movq	%rdi, (%r9,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L2065
.L2066:
	testq	%rsi, %rsi
	je	.L2037
.L2059:
	leaq	-1(%rsi), %rax
	cmpq	$2, %rax
	jbe	.L2553
	leaq	8(%r13), %rax
	cmpq	%rax, %r14
	jne	.L2593
.L2553:
	movq	128(%rsp), %rax
.L2075:
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jne	.L2075
.L2076:
	testq	%rdx, %rdx
	jne	.L2071
.L2037:
	xorl	%eax, %eax
	jmp	.L1977
	.p2align 4,,10
	.p2align 3
.L2235:
	movq	%rsi, %rax
	jmp	.L2056
	.p2align 4,,10
	.p2align 3
.L2013:
	leaq	1(%r12), %rsi
	subq	%rbx, %rsi
	cmpq	%rsi, 8(%rsp)
	jb	.L2014
	cmpq	%rdx, 472(%rsp)
	jb	.L2594
	.p2align 4,,10
	.p2align 3
.L2012:
	cmpq	%rbx, %r12
	je	.L2595
	cmpq	$0, 8(%rsp)
	je	.L2041
	cmpq	$1, 8(%rsp)
	jne	.L2596
.L2233:
	xorl	%eax, %eax
	jmp	.L2038
	.p2align 4,,10
	.p2align 3
.L2230:
	movl	$-3, %eax
	jmp	.L1977
	.p2align 4,,10
	.p2align 3
.L2589:
	cmpq	$2, %r10
	jbe	.L2084
	leaq	8(%r13), %rsi
	cmpq	%rsi, %r14
	je	.L2084
	.p2align 4,,10
	.p2align 3
.L2591:
	movq	%rax, %rsi
	shrq	%rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L2082:
	movdqu	0(%r13,%rdx), %xmm4
	movups	%xmm4, (%r14,%rdx)
	addq	$16, %rdx
	cmpq	%rsi, %rdx
	jne	.L2082
	movq	%rax, %rdx
	andq	$-2, %rdx
	testb	$1, %al
	je	.L2085
	movq	0(%r13,%rdx,8), %rsi
	movq	%rsi, (%r14,%rdx,8)
	jmp	.L2085
	.p2align 4,,10
	.p2align 3
.L2594:
	movq	%r9, 456(%rsp)
	movq	136(%rsp), %r8
	cmpq	%rbx, %r12
	jne	.L2014
	testq	%rax, %rax
	jns	.L2014
.L2019:
	cmpq	$0, 8(%rsp)
	je	.L2028
	cmpq	$1, %r8
	je	.L2231
	movq	32(%rsp), %rax
	movq	88(%rsp), %rdi
	pxor	%xmm0, %xmm0
	subq	%rdi, %rax
	testb	$16, %al
	jne	.L2505
	movq	152(%rsp), %rax
.L2026:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 32(%rsp)
	jne	.L2026
.L2531:
	andl	$1, %r8d
	je	.L2028
.L2025:
	movq	88(%rsp), %rax
	movq	72(%rsp), %rdi
	movq	$0, (%rax,%rdi,8)
.L2028:
	leaq	0(,%rbx,8), %rax
	cmpq	456(%rsp), %rbx
	jnb	.L2024
	movq	456(%rsp), %rdx
	subq	%rbx, %rdx
	cmpq	$1, %rdx
	je	.L2232
	movq	%rdx, %rsi
	leaq	0(,%rbx,8), %rax
	pxor	%xmm0, %xmm0
	shrq	%rsi
	leaq	(%r14,%rax), %rcx
	salq	$4, %rsi
	leaq	(%rsi,%rcx), %rdi
	andl	$16, %esi
	je	.L2032
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rdi, %rcx
	je	.L2530
.L2032:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rdi, %rcx
	jne	.L2032
.L2530:
	testb	$1, %dl
	je	.L2024
	andq	$-2, %rdx
	addq	%rbx, %rdx
.L2031:
	movq	$0, (%r14,%rdx,8)
.L2024:
	subq	$8, %rax
	jmp	.L2030
.L2035:
	subq	$8, %rax
	subq	$1, %rbx
	je	.L2034
.L2030:
	movq	0(%r13,%rax), %rdx
	cmpq	0(%rbp,%rax), %rdx
	je	.L2035
	cmpq	%rdx, 0(%rbp,%rax)
	jb	.L2034
	movq	%r14, %rdi
	movq	%r13, %rsi
	movq	%r12, %rcx
#APP
# 93 "/workspace/scratch/cba11bfbf5bc/Kru-R159/runtime/bigint53/kru_bigint53.c" 1
	rep movsq
# 0 "" 2
#NO_APP
	xorl	%eax, %eax
	jmp	.L1977
	.p2align 4,,10
	.p2align 3
.L2014:
	movl	$-4, %eax
	jmp	.L1977
.L2234:
	xorl	%eax, %eax
	jmp	.L2045
.L2227:
	movl	$-2, %eax
	jmp	.L1977
.L2595:
	testq	%rax, %rax
	js	.L2543
	cmpq	$0, 8(%rsp)
	jne	.L2015
	testq	%r9, %r9
	jne	.L2016
	jmp	.L2021
	.p2align 4,,10
	.p2align 3
.L2043:
	testq	%r12, %r12
	je	.L2037
	leaq	-1(%r12), %rax
	cmpq	$2, %rax
	jbe	.L2546
	leaq	8(%r13), %rax
	cmpq	%rax, %r14
	jne	.L2597
.L2546:
	movq	128(%rsp), %rax
.L2054:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r12
	jne	.L2054
	xorl	%eax, %eax
	jmp	.L1977
	.p2align 4,,10
	.p2align 3
.L2077:
	movq	%r9, 456(%rsp)
	movq	136(%rsp), %r8
	cmpq	$1, %rbx
	jne	.L2078
	movq	0(%rbp), %rsi
	cmpq	$31, %r12
	ja	.L2598
	movq	128(%rsp), %rdx
	movq	88(%rsp), %rcx
.L2088:
	movq	-8(%r13,%r12,8), %rax
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R159/runtime/bigint53/kru_bigint53.c" 1
	divq %rsi
# 0 "" 2
#NO_APP
	movq	%rax, -8(%rcx,%r12,8)
	subq	$1, %r12
	jne	.L2088
	movq	%rdx, 128(%rsp)
	movq	%rdx, %rax
.L2089:
	movq	%rax, (%r14)
	xorl	%eax, %eax
	jmp	.L1977
.L2554:
	movq	%r9, 456(%rsp)
	movq	136(%rsp), %r8
.L2078:
	movq	%rbx, %rsi
	movq	%r12, %rdi
	movq	%r8, 16(%rsp)
	call	kru_big53_fast_div_scratch_limbs@PLT
	movq	16(%rsp), %r8
	subq	$1, %rax
	cmpq	472(%rsp), %rax
	jb	.L2090
.L2106:
	movq	40(%rsp), %rax
	addq	464(%rsp), %rax
	bsrq	(%r15), %r10
	xorq	$63, %r10
	testl	%r10d, %r10d
	jne	.L2091
	leaq	-1(%rbx), %r15
	cmpq	$2, %r15
	jbe	.L2250
	leaq	8(%rbp), %rcx
	xorl	%edx, %edx
	cmpq	%rcx, 464(%rsp)
	jne	.L2599
	movq	464(%rsp), %rsi
.L2197:
	movq	0(%rbp,%rdx,8), %rcx
	movq	%rcx, (%rsi,%rdx,8)
	addq	$1, %rdx
	cmpq	%rbx, %rdx
	jne	.L2197
.L2198:
	cmpq	$3, %r12
	jbe	.L2252
	leaq	8(%r13), %rcx
	xorl	%edx, %edx
	cmpq	%rcx, %rax
	jne	.L2600
.L2202:
	movq	0(%r13,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	addq	$1, %rdx
	cmpq	%r12, %rdx
	jb	.L2202
.L2203:
	movq	88(%rsp), %rcx
	leaq	1(%r12), %r8
	movq	%rax, %rdi
	movq	%rbx, %rdx
	movq	464(%rsp), %rsi
	movq	$0, (%rax,%r12,8)
	subq	%rbx, %r8
	movq	%rax, 8(%rsp)
	call	normalized155
	cmpq	$2, %r15
	movq	8(%rsp), %rax
	jbe	.L2571
	movq	464(%rsp), %rdi
	movq	40(%rsp), %rcx
	leaq	8(%rdi,%rcx), %rdx
	cmpq	%rdx, %r14
	jne	.L2601
.L2571:
	movq	128(%rsp), %rdx
.L2212:
	movq	(%rax,%rdx,8), %rcx
	movq	%rcx, (%r14,%rdx,8)
	addq	$1, %rdx
	cmpq	%rbx, %rdx
	jne	.L2212
	xorl	%eax, %eax
	jmp	.L1977
	.p2align 4,,10
	.p2align 3
.L2091:
	movl	$64, %r15d
	movl	%r10d, %r9d
	xorl	%esi, %esi
	xorl	%r11d, %r11d
	movq	464(%rsp), %r8
	subl	%r10d, %r15d
.L2190:
	movq	0(%rbp,%rsi,8), %rdi
	movl	%r9d, %ecx
	movq	%rdi, %rdx
	salq	%cl, %rdx
	movl	%r15d, %ecx
	orq	%r11, %rdx
	shrq	%cl, %rdi
	movq	%rdx, (%r8,%rsi,8)
	addq	$1, %rsi
	movq	%rdi, %r11
	cmpq	%rbx, %rsi
	jne	.L2190
	xorl	%esi, %esi
	xorl	%r8d, %r8d
.L2191:
	movq	0(%r13,%rsi,8), %rdi
	movl	%r9d, %ecx
	movq	%rdi, %rdx
	salq	%cl, %rdx
	movl	%r15d, %ecx
	orq	%r8, %rdx
	shrq	%cl, %rdi
	movq	%rdx, (%rax,%rsi,8)
	addq	$1, %rsi
	movq	%rdi, %r8
	cmpq	%r12, %rsi
	jb	.L2191
	movq	%rdi, (%rax,%r12,8)
	movq	88(%rsp), %rcx
	movq	%rbx, %rdx
	movq	%rax, %rdi
	movq	464(%rsp), %rsi
	leaq	1(%r12), %r8
	movl	%r9d, 24(%rsp)
	subq	%rbx, %r8
	movq	%rax, 8(%rsp)
	movq	%r10, 16(%rsp)
	call	normalized155
	leaq	-1(%rbx), %rdx
	movq	8(%rsp), %rax
	movl	24(%rsp), %r9d
	cmpq	$1, %rdx
	jbe	.L2567
	movq	464(%rsp), %rdi
	movq	40(%rsp), %rcx
	movq	%r14, %rdx
	leaq	8(%rdi,%rcx), %rcx
	subq	%rcx, %rdx
	cmpq	$8, %rdx
	ja	.L2602
.L2567:
	movq	128(%rsp), %rdx
.L2207:
	movq	(%rax,%rdx,8), %rsi
	addq	$1, %rdx
	movl	%r9d, %ecx
	movq	(%rax,%rdx,8), %rdi
	shrq	%cl, %rsi
	movl	%r15d, %ecx
	salq	%cl, %rdi
	movq	%rdi, %rcx
	orq	%rsi, %rcx
	movq	%rcx, -8(%r14,%rdx,8)
	cmpq	%rbx, %rdx
	jne	.L2207
	xorl	%eax, %eax
	jmp	.L1977
	.p2align 4,,10
	.p2align 3
.L2060:
	movq	88(%rsp), %rdi
	movq	%rsi, %rcx
	movl	%edx, %r8d
	leaq	1(%rsi), %rax
	negq	%rcx
	movl	$64, %r10d
	leaq	(%rdi,%rcx,8), %r9
	subl	%edx, %r10d
	jmp	.L2070
.L2603:
	movq	0(%r13,%rax,8), %rbx
	movl	%r10d, %ecx
	salq	%cl, %rbx
	movq	%rbx, %rcx
	orq	%rdi, %rcx
	movq	%rcx, -8(%r9,%rax,8)
	leaq	1(%rax), %rcx
	cmpq	%rax, %r12
	je	.L2069
.L2068:
	movq	%rcx, %rax
.L2070:
	movq	-8(%r13,%rax,8), %rdi
	movl	%r8d, %ecx
	shrq	%cl, %rdi
	cmpq	%r12, %rax
	jb	.L2603
	movq	%rdi, -8(%r9,%rax,8)
	leaq	1(%rax), %rcx
	cmpq	%rax, %r12
	jne	.L2068
.L2069:
	testq	%rsi, %rsi
	jne	.L2059
.L2071:
	movq	$-1, %rax
	movl	%edx, %ecx
	salq	%cl, %rax
	notq	%rax
	andq	0(%r13,%rsi,8), %rax
	movq	%rax, (%r14,%rsi,8)
	xorl	%eax, %eax
	jmp	.L1977
.L2597:
	movq	%r12, %rax
	movq	128(%rsp), %rdx
	shrq	%rax
	salq	$4, %rax
.L2050:
	movdqu	0(%r13,%rdx), %xmm5
	movups	%xmm5, (%r14,%rdx)
	addq	$16, %rdx
	cmpq	%rax, %rdx
	jne	.L2050
	movq	%r12, %rax
	andq	$-2, %rax
	andl	$1, %r12d
	je	.L2037
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%r14,%rax,8)
	xorl	%eax, %eax
	jmp	.L1977
.L2593:
	movq	%rsi, %rax
	movq	128(%rsp), %rcx
	shrq	%rax
	salq	$4, %rax
.L2073:
	movdqu	0(%r13,%rcx), %xmm7
	movups	%xmm7, (%r14,%rcx)
	addq	$16, %rcx
	cmpq	%rax, %rcx
	jne	.L2073
	movq	%rsi, %rax
	andq	$-2, %rax
	testb	$1, %sil
	je	.L2076
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%r14,%rax,8)
	testq	%rdx, %rdx
	je	.L2037
	jmp	.L2071
.L2090:
	movq	%rbx, %rsi
	movq	%r12, %rdi
	movq	%r8, 16(%rsp)
	call	kru_big53_fast_div_scratch_limbs@PLT
	movq	16(%rsp), %r8
	subq	$1, %rax
	cmpq	472(%rsp), %rax
	jnb	.L2103
	cmpq	$63, %rbx
	jbe	.L2237
	xorl	%r10d, %r10d
	movl	$1, %ecx
	jmp	.L2102
	.p2align 4,,10
	.p2align 3
.L2101:
	addq	%rcx, %rcx
.L2102:
	xorl	%edx, %edx
	movq	%rbx, %rax
	divq	%rcx
	cmpq	$1, %rdx
	sbbq	$-1, %rax
	cmpq	$32, %rax
	ja	.L2097
	mulq	%rcx
	jo	.L2586
	leaq	-1(%r10), %rdx
	cmpq	%rax, %rdx
	cmovnb	%rax, %r10
.L2097:
	cmpq	%rbx, %rcx
	jb	.L2101
.L2586:
	leaq	0(,%r10,8), %rax
	movq	%rax, 64(%rsp)
	addq	464(%rsp), %rax
	movq	%rax, %r11
	movq	%r10, %rax
	salq	$4, %rax
	movq	%rax, 24(%rsp)
.L2096:
	movq	%r10, %rdi
	movq	24(%rsp), %rcx
	subq	%rbx, %rdi
	leaq	(%r12,%rdi), %rax
	movq	%rax, 200(%rsp)
	leaq	8(,%rax,8), %rax
	movq	%rax, 56(%rsp)
	addq	%r11, %rax
	movq	%rax, 96(%rsp)
	addq	%rcx, %rax
	movq	64(%rsp), %rcx
	movq	%rax, 16(%rsp)
	addq	%rcx, %rax
	movq	%rax, 248(%rsp)
	addq	%rcx, %rax
	movq	%rax, 256(%rsp)
	subq	464(%rsp), %rax
	sarq	$3, %rax
	movq	%rax, 344(%rsp)
	cmpq	%rax, 472(%rsp)
	jb	.L2103
	bsrq	(%r15), %rax
	xorq	$63, %rax
	movq	%rax, 224(%rsp)
	movl	%eax, 52(%rsp)
	testq	%rdi, %rdi
	je	.L2116
	movq	%rdi, %rax
	shrq	%rax
	salq	$4, %rax
	movq	%rax, %rsi
	addq	464(%rsp), %rax
	cmpq	$1, %rdi
	je	.L2515
	movq	%rax, %rdx
	subq	464(%rsp), %rdx
	pxor	%xmm0, %xmm0
	andl	$16, %edx
	je	.L2559
	movq	464(%rsp), %rcx
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	movq	%rcx, 160(%rsp)
	movq	%rcx, %rdx
	cmpq	%rax, %rcx
	je	.L2538
.L2112:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rax, %rdx
	jne	.L2112
.L2538:
	movq	%rdi, %rcx
	andq	$-2, %rcx
	testb	$1, %dil
	je	.L2113
	movq	464(%rsp), %rax
	movq	$0, (%rax,%rcx,8)
.L2113:
	leaq	(%rsi,%r11), %rdx
	andl	$16, %esi
	pxor	%xmm0, %xmm0
	movq	%r11, %rax
	je	.L2114
	leaq	16(%r11), %rax
	movups	%xmm0, (%r11)
	cmpq	%rdx, %rax
	je	.L2537
.L2114:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L2114
.L2537:
	testb	$1, %dil
	je	.L2116
.L2111:
	movq	$0, (%r11,%rcx,8)
.L2116:
	movl	224(%rsp), %eax
	leaq	0(,%rdi,8), %r9
	testl	%eax, %eax
	je	.L2604
	movl	224(%rsp), %ecx
	movl	$64, %eax
	movq	%rdi, 120(%rsp)
	xorl	%edx, %edx
	subl	%ecx, %eax
	movl	%eax, 80(%rsp)
	movq	464(%rsp), %rax
	addq	%r9, %rax
	movq	%rax, 112(%rsp)
	xorl	%eax, %eax
.L2118:
	movq	0(%rbp,%rdx,8), %rsi
	movzbl	52(%rsp), %ecx
	movq	%rsi, %rdi
	salq	%cl, %rdi
	movzbl	80(%rsp), %ecx
	orq	%rdi, %rax
	movq	112(%rsp), %rdi
	movq	%rax, (%rdi,%rdx,8)
	movq	%rsi, %rax
	addq	$1, %rdx
	shrq	%cl, %rax
	cmpq	%rbx, %rdx
	jne	.L2118
	leaq	(%r11,%r9), %rax
	xorl	%edx, %edx
	movq	%rax, 112(%rsp)
	xorl	%eax, %eax
.L2119:
	movq	0(%r13,%rdx,8), %rsi
	movzbl	52(%rsp), %ecx
	movq	%rsi, %rdi
	salq	%cl, %rdi
	movzbl	80(%rsp), %ecx
	orq	%rdi, %rax
	movq	112(%rsp), %rdi
	movq	%rax, (%rdi,%rdx,8)
	movq	%rsi, %rax
	addq	$1, %rdx
	shrq	%cl, %rax
	cmpq	%r12, %rdx
	jb	.L2119
	movq	56(%rsp), %rcx
	movq	120(%rsp), %rdi
	movq	%rax, -8(%r11,%rcx)
.L2120:
	testq	%r10, %r10
	movl	$1, %eax
	cmovne	%r10, %rax
	movq	%rax, 112(%rsp)
	movq	%rax, %rcx
	cmpq	$1, %r10
	jbe	.L2239
	movq	56(%rsp), %rax
	movq	24(%rsp), %rsi
	shrq	%rcx
	pxor	%xmm0, %xmm0
	movq	%rcx, %rdx
	addq	%rsi, %rax
	salq	$4, %rdx
	addq	%r11, %rax
	leaq	(%rdx,%rax), %rcx
	andl	$16, %edx
	je	.L2132
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	je	.L2536
.L2132:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rcx, %rax
	jne	.L2132
.L2536:
	movq	112(%rsp), %rax
	testb	$1, %al
	je	.L2133
	andq	$-2, %rax
.L2131:
	movq	16(%rsp), %rcx
	movq	$0, (%rcx,%rax,8)
.L2133:
	movq	200(%rsp), %rax
	xorl	%ecx, %ecx
	addq	%r10, %rax
	setc	%cl
	xorl	%edx, %edx
	divq	%r10
	movq	%rax, 264(%rsp)
	subq	$1, %rax
	testq	%rcx, %rcx
	jne	.L2171
	movq	%r10, %rdx
	pxor	%xmm0, %xmm0
	negq	%rdx
	leaq	0(,%rdx,8), %rcx
	movq	%rcx, 352(%rsp)
	negq	%rcx
	movq	%rcx, %rdx
	movq	88(%rsp), %rcx
	imulq	%rax, %rdx
	imulq	%r10, %rax
	addq	%rdx, %rcx
	leaq	(%r11,%rdx), %rsi
	movq	%rcx, 168(%rsp)
	movq	%r10, %rcx
	addq	%rcx, %rcx
	movq	%rax, 272(%rsp)
	movl	$1, %eax
	cmovne	%rcx, %rax
	movq	%rsi, 176(%rsp)
	movq	96(%rsp), %rsi
	movq	%rcx, 328(%rsp)
	movq	%rax, 320(%rsp)
	movq	%rax, %rcx
	shrq	%rax
	salq	$4, %rax
	andq	$-2, %rcx
	leaq	(%rax,%rsi), %rdx
	movq	%rcx, 336(%rsp)
	movq	56(%rsp), %rcx
	movq	%rdx, 216(%rsp)
	movq	24(%rsp), %rdx
	leaq	-8(%rcx), %rax
	movq	64(%rsp), %rcx
	leaq	(%rdx,%rax), %rsi
	movq	%rsi, 160(%rsp)
	movq	%rcx, %rsi
	leaq	8(%rcx,%rax), %rax
	subq	%rdx, %rsi
	addq	%r11, %rax
	movq	%rsi, 288(%rsp)
	movq	160(%rsp), %rsi
	movq	%rax, 312(%rsp)
	leaq	8(%r11,%rsi), %rsi
	movq	%rsi, 232(%rsp)
	movq	112(%rsp), %rsi
	movq	%rsi, %rax
	andq	$-2, %rsi
	shrq	%rax
	movq	%rsi, 304(%rsp)
	salq	$4, %rax
	movq	%rax, 120(%rsp)
	leaq	0(,%rsi,8), %rax
	movq	16(%rsp), %rsi
	movq	%rax, 296(%rsp)
	leaq	(%rsi,%rax), %rdx
	movq	96(%rsp), %rsi
	addq	%rcx, %rax
	movq	%rdx, 80(%rsp)
	movq	24(%rsp), %rdx
	addq	%rsi, %rax
	movq	%rax, 136(%rsp)
	leaq	(%rcx,%rdx), %rax
	movq	56(%rsp), %rcx
	addq	%rcx, %rax
	leaq	(%r11,%rax), %rdx
	movq	120(%rsp), %rax
	movq	%rdx, 240(%rsp)
	addq	%rax, %rdx
	leaq	8(%rcx), %rax
	movq	%rdx, 208(%rsp)
	movq	160(%rsp), %rdx
	subq	%rax, %rdx
	movq	%rdx, 280(%rsp)
	movq	%r11, 368(%rsp)
	movq	168(%rsp), %r11
	movq	%rdi, 360(%rsp)
	movq	%r15, 168(%rsp)
	movq	176(%rsp), %r15
	movq	%r9, 376(%rsp)
	movq	%r8, 176(%rsp)
	movq	%rbx, 160(%rsp)
	movq	%r10, %rbx
	movq	200(%rsp), %r10
	movq	%r12, 56(%rsp)
	movq	%rsi, %r12
	movq	464(%rsp), %rsi
	movq	%r13, 184(%rsp)
	movq	16(%rsp), %r13
	movq	%rbp, 192(%rsp)
	movq	272(%rsp), %rbp
	movq	%r14, 448(%rsp)
	movq	248(%rsp), %r14
.L2170:
	cmpq	$1, 328(%rsp)
	jbe	.L2240
	movq	216(%rsp), %rdi
	movq	%r12, %rax
	movq	%rdi, %rdx
	subq	%r12, %rdx
	andl	$16, %edx
	je	.L2578
	leaq	16(%r12), %rax
	movups	%xmm0, (%r12)
	cmpq	%rdi, %rax
	je	.L2535
.L2578:
	movq	%rdi, %rdx
.L2140:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L2140
.L2535:
	testb	$1, 320(%rsp)
	je	.L2141
	movq	336(%rsp), %rax
.L2139:
	movq	$0, (%r12,%rax,8)
.L2141:
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2143:
	leaq	(%rax,%rbp), %rdx
	cmpq	%rdx, %r10
	jb	.L2142
	movq	(%r15,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
.L2142:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L2143
	xorl	%eax, %eax
	cmpq	$3, %rbx
	jbe	.L2144
	cmpq	$8, 288(%rsp)
	jne	.L2605
.L2144:
	movq	64(%rsp), %rdi
	leaq	(%r12,%rdi), %rdx
.L2147:
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rdx,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L2147
.L2148:
	xorl	%eax, %eax
	jmp	.L2150
	.p2align 4,,10
	.p2align 3
.L2607:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jnb	.L2606
.L2150:
	movq	0(%r13,%rax,8), %rcx
	testq	%rcx, %rcx
	je	.L2607
	movq	%r11, 96(%rsp)
	subq	$8, %rsp
	movq	%r14, %rcx
	movq	%rbx, %rdx
	movq	%r10, 256(%rsp)
	movq	480(%rsp), %rax
	movq	%r13, %r8
	movq	352(%rsp), %rdi
	subq	%rdi, %rax
	movq	%r12, %rdi
	pushq	%rax
	movq	272(%rsp), %r9
	movq	%rsi, 480(%rsp)
	call	bz_2n
	popq	%rdx
	pxor	%xmm0, %xmm0
	popq	%rcx
	testl	%eax, %eax
	movq	464(%rsp), %rsi
	movq	96(%rsp), %r11
	movq	248(%rsp), %r10
	jne	.L2562
.L2163:
	movq	8(%rsp), %rax
	movq	56(%rsp), %rcx
	cmpq	%rcx, %rax
	cmovbe	%rax, %rcx
	xorl	%eax, %eax
	jmp	.L2169
	.p2align 4,,10
	.p2align 3
.L2609:
	movq	(%r14,%rax,8), %rdx
	movq	%rdx, (%r11,%rax,8)
.L2167:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jnb	.L2608
.L2169:
	leaq	(%rax,%rbp), %rdx
	cmpq	%rcx, %rdx
	jb	.L2609
	cmpq	$0, (%r14,%rax,8)
	je	.L2167
.L2562:
	movq	160(%rsp), %rbx
	movq	56(%rsp), %r12
	movq	168(%rsp), %r15
	movq	176(%rsp), %r8
	movq	184(%rsp), %r13
	movq	192(%rsp), %rbp
	movq	448(%rsp), %r14
.L2103:
	cmpq	$0, 8(%rsp)
	je	.L2095
	cmpq	$1, %r8
	je	.L2248
	movq	32(%rsp), %rax
	movq	88(%rsp), %rdi
	pxor	%xmm0, %xmm0
	subq	%rdi, %rax
	testb	$16, %al
	jne	.L2524
	movq	152(%rsp), %rax
.L2184:
	movq	32(%rsp), %rdi
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdi, %rax
	jne	.L2184
.L2533:
	andl	$1, %r8d
	je	.L2095
.L2183:
	movq	88(%rsp), %rax
	movq	72(%rsp), %rdi
	movq	$0, (%rax,%rdi,8)
.L2095:
	cmpq	$0, 456(%rsp)
	je	.L2106
	cmpq	$1, 456(%rsp)
	je	.L2249
	movq	456(%rsp), %rax
	pxor	%xmm0, %xmm0
	shrq	%rax
	salq	$4, %rax
	leaq	(%r14,%rax), %rdx
	testb	$16, %al
	jne	.L2525
	movq	144(%rsp), %rax
.L2187:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L2187
.L2532:
	testb	$1, 456(%rsp)
	je	.L2106
	movq	456(%rsp), %rax
	andq	$-2, %rax
.L2186:
	movq	$0, (%r14,%rax,8)
	jmp	.L2106
.L2608:
	movq	352(%rsp), %rax
	subq	%rbx, %rbp
	addq	%rax, %r11
	addq	%rax, %r15
	subq	$1, 264(%rsp)
	jne	.L2170
	movq	%rbx, %r10
	movq	56(%rsp), %r12
	movq	360(%rsp), %rdi
	movq	160(%rsp), %rbx
	movq	368(%rsp), %r11
	movq	168(%rsp), %r15
	movq	376(%rsp), %r9
	movq	176(%rsp), %r8
	movq	184(%rsp), %r13
	movq	192(%rsp), %rbp
	movq	448(%rsp), %r14
.L2171:
	movl	224(%rsp), %esi
	testl	%esi, %esi
	je	.L2610
	movl	52(%rsp), %ecx
	movl	$64, %edx
	movq	%r14, %rsi
	leaq	1(%rdi), %rax
	subq	%r9, %rsi
	movq	%rdi, 24(%rsp)
	movq	16(%rsp), %r11
	subl	%ecx, %edx
	movl	%edx, %r9d
	jmp	.L2175
.L2611:
	movq	(%r11,%rax,8), %rdi
	movl	%r9d, %ecx
	salq	%cl, %rdi
	orq	%rdi, %rdx
	movq	%rdx, -8(%rsi,%rax,8)
	leaq	1(%rax), %rdx
.L2173:
	movq	%rdx, %rax
.L2175:
	movq	-8(%r11,%rax,8), %rdx
	movzbl	52(%rsp), %ecx
	shrq	%cl, %rdx
	cmpq	%r10, %rax
	jb	.L2611
	movq	%rdx, -8(%rsi,%rax,8)
	leaq	1(%rax), %rdx
	jne	.L2173
	movq	24(%rsp), %rdi
.L2174:
	xorl	%eax, %eax
	testq	%rdi, %rdi
	je	.L2037
.L2176:
	movq	16(%rsp), %rcx
	cmpq	$0, (%rcx,%rax,8)
	jne	.L2103
	addq	$1, %rax
	cmpq	%rax, %rdi
	jne	.L2176
	xorl	%eax, %eax
	jmp	.L1977
	.p2align 4,,10
	.p2align 3
.L2606:
	cmpq	$1, %rbx
	jbe	.L2254
	movq	240(%rsp), %rdi
	movq	208(%rsp), %rdx
	subq	%rdi, %rdx
	movq	%rdi, %rax
	andl	$16, %edx
	je	.L2152
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	cmpq	%rax, 208(%rsp)
	je	.L2534
.L2152:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 208(%rsp)
	jne	.L2152
.L2534:
	testb	$1, 112(%rsp)
	je	.L2153
	movq	304(%rsp), %rax
.L2217:
	movq	$0, (%r14,%rax,8)
.L2153:
	movq	%rbx, %rax
	jmp	.L2154
.L2156:
	movq	(%r12,%rax,8), %rdx
	movq	(%rsi,%rax,8), %rdi
	cmpq	%rdi, %rdx
	jne	.L2612
.L2154:
	subq	$1, %rax
	jnb	.L2156
	xorl	%edx, %edx
.L2155:
	xorl	%eax, %eax
	cmpq	$3, %rbx
	jbe	.L2160
	cmpq	$-8, 280(%rsp)
	jne	.L2613
.L2160:
	movq	(%r12,%rax,8), %rdi
	movq	%rdi, 0(%r13,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L2160
.L2161:
	cmpl	$-1, %edx
	je	.L2163
	xorl	%edi, %edi
.L2162:
	movq	0(%r13,%rdi,8), %r9
	movq	%rcx, %rax
	xorl	%edx, %edx
	addq	(%rsi,%rdi,8), %rax
	movq	$0, 104(%rsp)
	adcq	$0, %rdx
	movq	%r9, %r8
	movq	%r9, 96(%rsp)
	subq	%rcx, %r8
	movq	%r8, %rcx
	subq	(%rsi,%rdi,8), %rcx
	cmpq	%rax, %r9
	movq	%rcx, 0(%r13,%rdi,8)
	movq	104(%rsp), %rcx
	sbbq	%rdx, %rcx
	setc	%cl
	addq	$1, %rdi
	movzbl	%cl, %ecx
	cmpq	%rbx, %rdi
	jb	.L2162
	movq	104(%rsp), %rdi
	cmpq	%rax, %r9
	sbbq	%rdx, %rdi
	jc	.L2562
	movq	$1, (%r14)
	jmp	.L2163
.L2605:
	movq	120(%rsp), %rdx
	movq	232(%rsp), %rcx
	movq	312(%rsp), %rdi
.L2145:
	movdqu	(%rcx,%rax), %xmm6
	movups	%xmm6, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L2145
	testb	$1, 112(%rsp)
	je	.L2148
	movq	80(%rsp), %rax
	movq	136(%rsp), %rdi
	movq	(%rax), %rax
	movq	%rax, (%rdi)
	jmp	.L2148
.L2601:
	movq	%rbx, %rdx
	movq	128(%rsp), %rcx
	shrq	%rdx
	salq	$4, %rdx
.L2214:
	movdqu	(%rax,%rcx), %xmm3
	movups	%xmm3, (%r14,%rcx)
	addq	$16, %rcx
	cmpq	%rdx, %rcx
	jne	.L2214
	movq	%rbx, %rdx
	andq	$-2, %rdx
	andl	$1, %ebx
	je	.L2037
	movq	(%rax,%rdx,8), %rax
	movq	%rax, (%r14,%rdx,8)
	xorl	%eax, %eax
	jmp	.L1977
.L2612:
	cmpq	%rdx, %rdi
	sbbl	%edx, %edx
	andl	$2, %edx
	subl	$1, %edx
	jmp	.L2155
.L2613:
	movq	232(%rsp), %rdi
.L2158:
	movdqu	(%r12,%rax), %xmm7
	movups	%xmm7, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rax, 120(%rsp)
	jne	.L2158
	testb	$1, 112(%rsp)
	je	.L2161
	movq	296(%rsp), %rax
	movq	80(%rsp), %rdi
	movq	(%r12,%rax), %rax
	movq	%rax, (%rdi)
	jmp	.L2161
.L2598:
	bsrq	%rsi, %rcx
	movq	$-1, %rax
	xorq	$63, %rcx
	salq	%cl, %rsi
	movq	%rsi, %rdx
	notq	%rdx
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R159/runtime/bigint53/kru_bigint53.c" 1
	divq %rsi
# 0 "" 2
#NO_APP
	movq	88(%rsp), %rdx
	movl	%ecx, %r9d
	movq	%rax, %r8
	movq	%rsi, %rcx
	movq	%r13, %rdi
	movq	%r12, %rsi
	call	kru_divword155
	movq	%rax, 128(%rsp)
	jmp	.L2089
.L2034:
#APP
# 70 "/workspace/scratch/cba11bfbf5bc/Kru-R159/runtime/bigint53/kru_bigint53.c" 1
	clc
	1: movq (%r13), %rax
	sbbq (%rbp), %rax
	movq %rax,(%r14)
	leaq 8(%r13), %r13
	leaq 8(%rbp), %rbp
	leaq 8(%r14), %r14
	decq %r12
	jnz 1b
	
# 0 "" 2
#NO_APP
	movq	88(%rsp), %rax
	movq	$1, (%rax)
	xorl	%eax, %eax
	jmp	.L1977
.L2599:
	movq	%rbx, %rcx
	movq	464(%rsp), %rsi
	shrq	%rcx
	salq	$4, %rcx
.L2195:
	movdqu	0(%rbp,%rdx), %xmm5
	movups	%xmm5, (%rsi,%rdx)
	addq	$16, %rdx
	cmpq	%rcx, %rdx
	jne	.L2195
	movq	%rbx, %rdx
	andq	$-2, %rdx
	testb	$1, %bl
	je	.L2198
	movq	0(%rbp,%rdx,8), %rcx
	movq	464(%rsp), %rdi
	movq	%rcx, (%rdi,%rdx,8)
	jmp	.L2198
.L2602:
	movq	%rbx, %rdx
	movq	16(%rsp), %r10
	movd	%r15d, %xmm3
	movq	128(%rsp), %rsi
	shrq	%rdx
	movd	%r9d, %xmm0
	salq	$4, %rdx
.L2209:
	movdqu	(%rcx,%rsi), %xmm1
	movdqu	(%rax,%rsi), %xmm2
	psllq	%xmm3, %xmm1
	psrlq	%xmm0, %xmm2
	por	%xmm2, %xmm1
	movups	%xmm1, (%r14,%rsi)
	addq	$16, %rsi
	cmpq	%rdx, %rsi
	jne	.L2209
	movq	%rbx, %rsi
	andq	$-2, %rsi
	andl	$1, %ebx
	je	.L2037
	movq	8(%rax,%rsi,8), %rdx
	movl	%r15d, %ecx
	movq	(%rax,%rsi,8), %rax
	salq	%cl, %rdx
	movl	%r10d, %ecx
	shrq	%cl, %rax
	orq	%rax, %rdx
	xorl	%eax, %eax
	movq	%rdx, (%r14,%rsi,8)
	jmp	.L1977
.L2600:
	movq	%r12, %rcx
	shrq	%rcx
	salq	$4, %rcx
.L2200:
	movdqu	0(%r13,%rdx), %xmm6
	movups	%xmm6, (%rax,%rdx)
	addq	$16, %rdx
	cmpq	%rcx, %rdx
	jne	.L2200
	movq	%r12, %rdx
	andq	$-2, %rdx
	testb	$1, %r12b
	je	.L2203
	movq	0(%r13,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	jmp	.L2203
.L2252:
	xorl	%edx, %edx
	jmp	.L2202
.L2592:
	movq	%rcx, %rdi
	leaq	-8(%r13,%rax), %r8
	xorl	%eax, %eax
	shrq	%rdi
	salq	$4, %rdi
.L2062:
	movdqu	(%r8,%rax), %xmm3
	movups	%xmm3, (%r9,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdi
	jne	.L2062
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L2066
	leaq	(%rax,%rsi), %rcx
	movq	88(%rsp), %rdi
	movq	0(%r13,%rcx,8), %rcx
	movq	%rcx, (%rdi,%rax,8)
	jmp	.L2066
.L2250:
	movq	464(%rsp), %rsi
	xorl	%edx, %edx
	jmp	.L2197
.L2604:
	leaq	-1(%rbx), %rax
	cmpq	$2, %rax
	jbe	.L2614
	movq	464(%rsp), %rdx
	leaq	8(%rbp), %rax
	addq	%r9, %rdx
	cmpq	%rax, %rdx
	jne	.L2615
.L2121:
	xorl	%eax, %eax
.L2124:
	movq	0(%rbp,%rax,8), %rcx
	movq	%rcx, (%rdx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbx
	jne	.L2124
	jmp	.L2125
.L2615:
	movq	%rbx, %rax
	shrq	%rax
	salq	$4, %rax
	movq	%rax, %rcx
	xorl	%eax, %eax
.L2122:
	movdqu	0(%rbp,%rax), %xmm2
	movups	%xmm2, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	jne	.L2122
	movq	%rbx, %rax
	andq	$-2, %rax
	testb	$1, %bl
	je	.L2125
	movq	0(%rbp,%rax,8), %rcx
	movq	%rcx, (%rdx,%rax,8)
.L2125:
	leaq	(%r11,%r9), %rdx
	cmpq	$3, %r12
	jbe	.L2126
	leaq	8(%r13), %rax
	cmpq	%rax, %rdx
	jne	.L2616
.L2126:
	xorl	%eax, %eax
.L2129:
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rdx,%rax,8)
	addq	$1, %rax
	cmpq	%r12, %rax
	jb	.L2129
.L2130:
	movq	56(%rsp), %rax
	movq	$0, -8(%r11,%rax)
	jmp	.L2120
.L2616:
	movq	%r12, %rax
	shrq	%rax
	salq	$4, %rax
	movq	%rax, %rcx
	xorl	%eax, %eax
.L2127:
	movdqu	0(%r13,%rax), %xmm7
	movups	%xmm7, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rcx
	jne	.L2127
	movq	%r12, %rax
	andq	$-2, %rax
	testb	$1, %r12b
	je	.L2130
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rdx,%rax,8)
	jmp	.L2130
.L2559:
	movq	160(%rsp), %rdx
	jmp	.L2112
.L2237:
	movq	$0, 24(%rsp)
	movq	464(%rsp), %r11
	xorl	%r10d, %r10d
	movq	$0, 64(%rsp)
	jmp	.L2096
.L2240:
	xorl	%eax, %eax
	jmp	.L2139
.L2505:
	movq	%rdi, %rax
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	movq	%rax, 152(%rsp)
	cmpq	%rax, 32(%rsp)
	jne	.L2026
	jmp	.L2531
.L2525:
	leaq	16(%r14), %rax
	movups	%xmm0, (%r14)
	movq	%rax, 144(%rsp)
	cmpq	%rax, %rdx
	jne	.L2187
	jmp	.L2532
.L2524:
	movq	%rdi, %rax
	movups	%xmm0, (%rdi)
	movq	32(%rsp), %rdi
	addq	$16, %rax
	movq	%rax, 152(%rsp)
	cmpq	%rdi, %rax
	jne	.L2184
	jmp	.L2533
.L2231:
	movq	$0, 72(%rsp)
	jmp	.L2025
.L2239:
	xorl	%eax, %eax
	jmp	.L2131
.L2254:
	xorl	%eax, %eax
	jmp	.L2217
.L2614:
	movq	464(%rsp), %rax
	leaq	(%rax,%r9), %rdx
	jmp	.L2121
.L2515:
	movq	464(%rsp), %rax
	xorl	%ecx, %ecx
	movq	$0, (%rax)
	jmp	.L2111
.L2232:
	movq	%rbx, %rdx
	leaq	0(,%rbx,8), %rax
	jmp	.L2031
.L2543:
	movq	%r9, 456(%rsp)
	movq	136(%rsp), %r8
	jmp	.L2019
	.p2align 4,,10
	.p2align 3
.L2610:
	leaq	-1(%rbx), %rax
	cmpq	$2, %rax
	jbe	.L2177
	movq	200(%rsp), %rax
	movq	24(%rsp), %rcx
	addq	%rdi, %rax
	leaq	(%rcx,%rax,8), %rax
	leaq	16(%r11,%rax), %rdx
	cmpq	%rdx, %r14
	jne	.L2617
.L2177:
	movq	16(%rsp), %rax
	leaq	(%rax,%r9), %rdx
	xorl	%eax, %eax
.L2181:
	movq	(%rdx,%rax,8), %rcx
	movq	%rcx, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jne	.L2181
	jmp	.L2174
.L2617:
	leaq	8(%r11,%rax), %rdx
	movq	%rbx, %rax
	shrq	%rax
	salq	$4, %rax
	movq	%rax, %rcx
	xorl	%eax, %eax
.L2178:
	movdqu	(%rdx,%rax), %xmm2
	movups	%xmm2, (%r14,%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	jne	.L2178
	movq	%rbx, %rax
	andq	$-2, %rax
	testb	$1, %bl
	je	.L2174
	movq	16(%rsp), %rcx
	leaq	(%rcx,%rax,8), %rdx
	movq	(%rdx,%r9), %rdx
	movq	%rdx, (%r14,%rax,8)
	jmp	.L2174
.L2248:
	movq	$0, 72(%rsp)
	jmp	.L2183
.L2249:
	xorl	%eax, %eax
	jmp	.L2186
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
	jne	.L2703
	cmpq	%r12, %r14
	je	.L2703
	leal	1(%r15), %eax
	cmpl	$1, %eax
	jbe	.L2704
	cmpl	$1, %r15d
	jne	.L2703
.L2704:
	movl	12(%rsp), %r11d
	leal	1(%r11), %eax
	cmpl	$1, %eax
	jbe	.L2705
	cmpl	$1, %r11d
	jne	.L2703
.L2705:
	movl	$-2, %eax
	cmpq	$-5, %r14
	ja	.L2620
	leaq	4(%r14), %r10
	cmpq	$-5, %r12
	ja	.L2620
	leaq	4(%r12), %r9
	cmpq	%r9, %r14
	jnb	.L2706
	cmpq	%r10, %r12
	jb	.L2620
.L2706:
	movq	%rsi, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2620
	testq	%rsi, %rsi
	je	.L2707
	testq	%rdi, %rdi
	je	.L2620
.L2707:
	leaq	0(,%rsi,8), %rax
	addq	%rdi, %rax
	jc	.L2682
	cmpq	%rax, %r14
	jnb	.L2708
	cmpq	%r10, %rdi
	jb	.L2682
.L2708:
	cmpq	%rax, %r12
	setb	%r11b
	cmpq	%r9, %rdi
	setb	%al
	testb	%al, %r11b
	jne	.L2682
	movq	%rcx, %rax
	shrq	$61, %rax
	jne	.L2682
	testq	%rcx, %rcx
	je	.L2709
	movl	$-1, %eax
	testq	%rdx, %rdx
	je	.L2620
.L2709:
	leaq	0(,%rcx,8), %rax
	addq	%rdx, %rax
	jc	.L2682
	cmpq	%rax, %r14
	jnb	.L2710
	cmpq	%r10, %rdx
	jb	.L2682
.L2710:
	cmpq	%rax, %r12
	jnb	.L2711
	cmpq	%r9, %rdx
	jb	.L2682
.L2711:
	movq	%rsi, %rax
	testq	%rsi, %rsi
	jne	.L2634
	jmp	.L2635
	.p2align 4,,10
	.p2align 3
.L2636:
	subq	$1, %rax
	je	.L2635
.L2634:
	cmpq	$0, -8(%rdi,%rax,8)
	je	.L2636
	testl	%r15d, %r15d
	sete	%al
.L2638:
	testb	%al, %al
	jne	.L2703
	movq	%rcx, %rax
	testq	%rcx, %rcx
	jne	.L2639
	jmp	.L2640
	.p2align 4,,10
	.p2align 3
.L2641:
	subq	$1, %rax
	je	.L2640
.L2639:
	cmpq	$0, -8(%rdx,%rax,8)
	je	.L2641
	movl	12(%rsp), %eax
	testl	%eax, %eax
	sete	%al
.L2643:
	testb	%al, %al
	jne	.L2703
	movq	%rbx, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2620
	testq	%rbx, %rbx
	je	.L2712
	testq	%r8, %r8
	je	.L2620
.L2712:
	leaq	0(,%rbx,8), %rax
	addq	%r8, %rax
	jc	.L2682
	cmpq	%rax, %r14
	jnb	.L2713
	cmpq	%r10, %r8
	jb	.L2699
.L2713:
	cmpq	%rax, %r12
	jnb	.L2714
	cmpq	%r9, %r8
	jb	.L2699
.L2714:
	movq	%rbp, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2620
	testq	%rbp, %rbp
	je	.L2715
	testq	%r13, %r13
	je	.L2620
.L2715:
	leaq	0(,%rbp,8), %rax
	addq	%r13, %rax
	jc	.L2682
	cmpq	%rax, %r14
	jnb	.L2716
	cmpq	%r10, %r13
	jb	.L2699
.L2716:
	cmpq	%rax, %r12
	jnb	.L2717
	cmpq	%r9, %r13
	jb	.L2699
.L2717:
	movq	136(%rsp), %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2620
	cmpq	$0, 136(%rsp)
	je	.L2718
	cmpq	$0, 128(%rsp)
	je	.L2620
.L2718:
	movq	136(%rsp), %rax
	salq	$3, %rax
	addq	128(%rsp), %rax
	jc	.L2682
	cmpq	%rax, %r14
	jnb	.L2719
	cmpq	%r10, 128(%rsp)
	jb	.L2699
.L2719:
	cmpq	%rax, %r12
	jnb	.L2720
	cmpq	%r9, 128(%rsp)
	jb	.L2699
.L2720:
	pushq	136(%rsp)
	movq	%rbx, %r9
	pushq	136(%rsp)
	pushq	%rbp
	pushq	%r13
	movq	%r8, 112(%rsp)
	call	kru_big53_udivrem@PLT
	addq	$32, %rsp
	testl	%eax, %eax
	jne	.L2620
	testq	%rbx, %rbx
	movq	80(%rsp), %r8
	jne	.L2659
	jmp	.L2700
	.p2align 4,,10
	.p2align 3
.L2661:
	subq	$1, %rbx
	je	.L2700
.L2659:
	cmpq	$0, -8(%r8,%rbx,8)
	je	.L2661
	movl	12(%rsp), %edx
	imull	%r15d, %edx
.L2660:
	movl	%edx, (%r14)
	testq	%rbp, %rbp
	jne	.L2663
	jmp	.L2701
	.p2align 4,,10
	.p2align 3
.L2665:
	subq	$1, %rbp
	je	.L2701
.L2663:
	cmpq	$0, -8(%r13,%rbp,8)
	je	.L2665
	movl	%r15d, (%r12)
.L2799:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L2703:
	movl	$-5, %eax
.L2620:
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
.L2682:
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
.L2635:
	testl	%r15d, %r15d
	setne	%al
	jmp	.L2638
	.p2align 4,,10
	.p2align 3
.L2640:
	movl	12(%rsp), %r11d
	testl	%r11d, %r11d
	setne	%al
	jmp	.L2643
	.p2align 4,,10
	.p2align 3
.L2701:
	xorl	%r15d, %r15d
	movl	%r15d, (%r12)
	jmp	.L2799
	.p2align 4,,10
	.p2align 3
.L2700:
	xorl	%edx, %edx
	jmp	.L2660
.L2699:
	movl	$-2, %eax
	jmp	.L2620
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
	.section	.rodata
	.align 32
	.type	plan_2113929217, @object
	.size	plan_2113929217, 576
plan_2113929217:
	.long	2113929217
	.zero	4
	.quad	8726282755
	.long	1
	.long	2113929216
	.long	911673634
	.long	1550788396
	.long	483614631
	.long	324124180
	.long	261042355
	.long	1713944545
	.long	1076760042
	.long	29975329
	.long	139774242
	.long	1297171969
	.long	1323337775
	.long	193581016
	.long	1496081822
	.long	97013451
	.long	1309604352
	.long	1502475247
	.long	1192074659
	.long	1122855364
	.long	1938891409
	.long	1009943279
	.long	419757341
	.long	192061449
	.long	1722264568
	.long	1
	.long	2113929216
	.long	1202255583
	.long	1824879522
	.long	341521208
	.long	1656523455
	.long	56132048
	.long	962549281
	.long	658059977
	.long	356902089
	.long	1786125763
	.long	2029549834
	.long	753992047
	.long	1657497439
	.long	784001002
	.long	160051369
	.long	450499261
	.long	1466181130
	.long	592601494
	.long	708063910
	.long	865805733
	.long	646461738
	.long	1659782475
	.long	1427655089
	.long	233012015
	.long	1
	.long	1056964609
	.long	1585446913
	.long	1849688065
	.long	1981808641
	.long	2047868929
	.long	2080899073
	.long	2097414145
	.long	2105671681
	.long	2109800449
	.long	2111864833
	.long	2112897025
	.long	2113413121
	.long	2113671169
	.long	2113800193
	.long	2113864705
	.long	2113896961
	.long	2113913089
	.long	2113921153
	.long	2113925185
	.long	2113927201
	.long	2113928209
	.long	2113928713
	.long	2113928965
	.long	2113929091
	.long	1
	.long	1550788396
	.long	911673634
	.long	289049695
	.long	1
	.long	1550788396
	.long	911673634
	.long	289049695
	.long	2
	.long	-1144159128
	.long	1852289287
	.long	587275570
	.long	2
	.long	-1144159128
	.long	1852289287
	.long	587275570
	.long	1
	.long	911673634
	.long	1
	.long	911673634
	.long	1
	.long	911673634
	.long	1
	.long	911673634
	.long	2
	.long	1852289287
	.long	2
	.long	1852289287
	.long	2
	.long	1852289287
	.long	2
	.long	1852289287
	.long	1
	.long	1824879522
	.long	1202255583
	.long	563140821
	.long	1
	.long	1824879522
	.long	1202255583
	.long	563140821
	.long	2
	.long	-587275571
	.long	-1852289288
	.long	1144159127
	.long	2
	.long	-587275571
	.long	-1852289288
	.long	1144159127
	.long	1
	.long	1202255583
	.long	1
	.long	1202255583
	.long	1
	.long	1202255583
	.long	1
	.long	1202255583
	.long	2
	.long	-1852289288
	.long	2
	.long	-1852289288
	.long	2
	.long	-1852289288
	.long	2
	.long	-1852289288
	.zero	4
	.align 32
	.type	plan_2130706433, @object
	.size	plan_2130706433, 576
plan_2130706433:
	.long	2130706433
	.zero	4
	.quad	8657571868
	.long	1
	.long	2130706432
	.long	2113994754
	.long	1748172362
	.long	148625052
	.long	170455089
	.long	1548376985
	.long	699882112
	.long	392596362
	.long	665670555
	.long	860702919
	.long	2000983452
	.long	1989134074
	.long	809067698
	.long	1047035213
	.long	1168510561
	.long	1848593786
	.long	373019801
	.long	1816824389
	.long	339671193
	.long	1364057261
	.long	1213133211
	.long	542991299
	.long	1760025929
	.long	1791270792
	.long	1
	.long	2130706432
	.long	16711679
	.long	1739704753
	.long	1461727711
	.long	1808419225
	.long	452244254
	.long	2112448339
	.long	1640664448
	.long	477556550
	.long	659430709
	.long	1153704882
	.long	1801589760
	.long	1614507365
	.long	2097696018
	.long	1635147220
	.long	1425973309
	.long	1510868961
	.long	2085064165
	.long	1558164422
	.long	1640213611
	.long	1891266472
	.long	1149154590
	.long	1761238261
	.long	1796240327
	.long	1
	.long	1065353217
	.long	1598029825
	.long	1864368129
	.long	1997537281
	.long	2064121857
	.long	2097414145
	.long	2114060289
	.long	2122383361
	.long	2126544897
	.long	2128625665
	.long	2129666049
	.long	2130186241
	.long	2130446337
	.long	2130576385
	.long	2130641409
	.long	2130673921
	.long	2130690177
	.long	2130698305
	.long	2130702369
	.long	2130704401
	.long	2130705417
	.long	2130705925
	.long	2130706179
	.long	2130706306
	.long	1
	.long	1748172362
	.long	2113994754
	.long	391001680
	.long	1
	.long	1748172362
	.long	2113994754
	.long	391001680
	.long	2
	.long	-771092301
	.long	-33686535
	.long	788160866
	.long	2
	.long	-771092301
	.long	-33686535
	.long	788160866
	.long	1
	.long	2113994754
	.long	1
	.long	2113994754
	.long	1
	.long	2113994754
	.long	1
	.long	2113994754
	.long	2
	.long	-33686535
	.long	2
	.long	-33686535
	.long	2
	.long	-33686535
	.long	2
	.long	-33686535
	.long	1
	.long	1739704753
	.long	16711679
	.long	382534071
	.long	1
	.long	1739704753
	.long	16711679
	.long	382534071
	.long	2
	.long	-788160867
	.long	33686534
	.long	771092300
	.long	2
	.long	-788160867
	.long	33686534
	.long	771092300
	.long	1
	.long	16711679
	.long	1
	.long	16711679
	.long	1
	.long	16711679
	.long	1
	.long	16711679
	.long	2
	.long	33686534
	.long	2
	.long	33686534
	.long	2
	.long	33686534
	.long	2
	.long	33686534
	.zero	4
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
	.hidden	kru_divword155
	.hidden	kru_ntt146_crt
	.hidden	kru_ntt146_available
	.hidden	kru_radix144
	.hidden	kru_eval3_145
	.hidden	kru_base140
	.hidden	kru_ntt146_fill
	.hidden	kru_ntt146_scale
	.hidden	kru_ntt146_point
	.hidden	kru_ntt146_codelet
	.hidden	kru_ntt146_stage
	.hidden	kru_ntt146_fill_bits
	.hidden	kru_divstep155
	.hidden	kru_submul148
	.hidden	kru_ntt147_slice
	.hidden	kru_ntt146_roots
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
.include "runtime/math52/ntt146.S"
.section .note.GNU-stack,"",@progbits

.include "runtime/bigint53/submul148.S"
.include "runtime/bigint53/submul157.S"
.include "runtime/bigint53/div155.S"
