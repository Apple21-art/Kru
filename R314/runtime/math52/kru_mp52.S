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
	je	.L11
	leaq	64(%rsp), %rax
	movq	%rdi, %rcx
	leaq	(%rbp,%rbp), %r13
	xorl	%r15d, %r15d
	movq	%rax, 16(%rsp)
	testq	%rsi, %rsi
	je	.L25
	movq	%r13, 32(%rsp)
	movq	160(%rsp), %r13
	movl	%r9d, 40(%rsp)
	movq	%r10, 48(%rsp)
	movq	%r11, 56(%rsp)
	jmp	.L13
	.p2align 4,,10
	.p2align 3
.L26:
	movl	(%rbx), %ecx
.L13:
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
	jb	.L26
.L11:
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
.L25:
	movq	%r13, 24(%rsp)
	movq	160(%rsp), %r13
	movl	%r9d, 32(%rsp)
	movq	%r10, 40(%rsp)
	movq	%r11, 48(%rsp)
	jmp	.L15
	.p2align 4,,10
	.p2align 3
.L27:
	movl	(%rbx), %ecx
.L15:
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
	jb	.L27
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
	ja	.L36
	leaq	-64(%rsi), %rax
	movq	%rsi, %rbx
	cmpq	$4194240, %rax
	ja	.L36
	leaq	-2048(%rdi,%rsi), %rax
	xorl	%r12d, %r12d
	cmpq	$4192256, %rax
	jbe	.L43
.L28:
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
.L36:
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
.L43:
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
.L32:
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
.L30:
	addq	%rsi, %rsi
	addl	$1, %edi
	cmpq	%rdx, %rsi
	jb	.L30
	cmpq	$16777216, %rsi
	ja	.L31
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
	jc	.L31
	leaq	-1(%r12), %rax
	cmpq	%rsi, %rax
	cmovnb	%rdi, %r13
	cmovnb	%ecx, %r11d
	cmovnb	%rsi, %r12
.L31:
	addq	$1, %rcx
	cmpq	$24, %rcx
	jne	.L32
	movq	-16(%rsp), %rdi
	testq	%r12, %r12
	je	.L28
	imulq	%r12, %r13
	imulq	%rbx, %rdi
	leaq	0(,%r13,4), %rax
	cmpq	%rax, %rdi
	jb	.L36
	movl	%r11d, (%r15)
	jmp	.L28
	.size	ntt146_length, .-ntt146_length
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
	je	.L78
	testq	%rsi, %rsi
	je	.L64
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
.L53:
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
	jb	.L53
	movq	-16(%rsp), %rcx
	movl	-20(%rsp), %r11d
	cmpq	%rcx, %rsi
	jnb	.L56
	.p2align 4,,10
	.p2align 3
.L55:
	movq	%r8, (%rdi,%rsi,8)
	xorl	%r8d, %r8d
	movq	%r14, (%rbx,%rsi,8)
	addq	$1, %rsi
	xorl	%r14d, %r14d
	cmpq	%rcx, %rsi
	jb	.L55
.L56:
	movq	%rcx, %rax
	jmp	.L57
	.p2align 4,,10
	.p2align 3
.L60:
	movq	(%rdi,%rax,8), %rdx
	movq	(%rbx,%rax,8), %rsi
	cmpq	%rsi, %rdx
	jne	.L79
.L57:
	subq	$1, %rax
	jnb	.L60
	xorl	%eax, %eax
	xorl	%esi, %esi
	movq	%rax, %rdx
	.p2align 4,,10
	.p2align 3
.L61:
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
	jne	.L61
.L62:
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
.L64:
	xorl	%r14d, %r14d
	xorl	%r8d, %r8d
	jmp	.L55
	.p2align 4,,10
	.p2align 3
.L78:
	testq	%rsi, %rsi
	je	.L63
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
.L47:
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
	jb	.L47
	cmpq	%rcx, %rsi
	jnb	.L62
	.p2align 4,,10
	.p2align 3
.L49:
	movq	%r8, 0(%r13,%rsi,8)
	addq	$1, %rsi
	xorl	%r8d, %r8d
	cmpq	%rcx, %rsi
	jb	.L49
	jmp	.L62
	.p2align 4,,10
	.p2align 3
.L79:
	xorl	%eax, %eax
	cmpq	%rdx, %rsi
	movl	$0, %esi
	movq	%rax, %rdx
	jb	.L61
	.p2align 4,,10
	.p2align 3
.L59:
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
	jne	.L59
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
.L63:
	xorl	%r8d, %r8d
	jmp	.L49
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
.L81:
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
	jne	.L81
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
.L84:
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
	jne	.L84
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
.L87:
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
	jne	.L87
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
	je	.L110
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
	jbe	.L111
.L93:
	movl	40(%rsp), %r15d
	testl	%r15d, %r15d
	jne	.L96
	leaq	48(%rsp), %r15
	leaq	0(%r13,%rax,4), %r11
	movq	%r15, 16(%rsp)
	movq	%r11, %r15
	.p2align 4,,10
	.p2align 3
.L97:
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
	ja	.L97
.L98:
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
.L94:
	movl	40(%rsp), %edi
	testl	%edi, %edi
	jne	.L100
	leaq	48(%rsp), %r15
	leaq	132(%r13), %r11
	movl	$8, %r14d
	movq	%r15, 8(%rsp)
	movq	%r11, %r15
	.p2align 4,,10
	.p2align 3
.L101:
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
	jb	.L101
.L95:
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
.L96:
	leaq	0(%r13,%rax,4), %r15
	.p2align 4,,10
	.p2align 3
.L99:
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
	ja	.L99
	jmp	.L98
	.p2align 4,,10
	.p2align 3
.L100:
	leaq	132(%r13), %r15
	movl	$8, %r14d
	.p2align 4,,10
	.p2align 3
.L103:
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
	jb	.L103
	jmp	.L95
	.p2align 4,,10
	.p2align 3
.L110:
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
	ja	.L93
.L111:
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
	jbe	.L95
	jmp	.L94
	.size	ntt146_prime, .-ntt146_prime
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
	jbe	.L188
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
	je	.L114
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
.L115:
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
	jb	.L115
	movq	%r10, %rdi
	movq	40(%rsp), %rbx
	movq	%r15, %r10
	movq	%r13, %rcx
	movq	56(%rsp), %r15
	cmpq	%r12, %rsi
	jnb	.L118
	.p2align 4,,10
	.p2align 3
.L117:
	addq	(%r14,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r12
	jne	.L117
.L118:
	movq	%rax, -8(%r9,%rcx)
	movq	%r8, %r14
	leaq	-8(%rcx), %r13
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %r8
.L120:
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
	jb	.L120
	movq	%r8, %rbx
	cmpq	%r12, %rsi
	jnb	.L123
	.p2align 4,,10
	.p2align 3
.L122:
	addq	(%r10,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%rdi,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %r12
	jne	.L122
.L123:
	addq	%rdi, %r13
	movq	%rax, %r12
.L119:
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
.L124:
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
	jne	.L124
	cmpq	%rcx, %rsi
	jnb	.L140
	testq	%rax, %rax
	je	.L140
	.p2align 4,,10
	.p2align 3
.L125:
	movq	(%rbx,%rsi,8), %rax
	leaq	-1(%rax), %rdx
	movq	%rdx, (%rbx,%rsi,8)
	addq	$1, %rsi
	testq	%rax, %rax
	jne	.L130
	cmpq	%rcx, %rsi
	jb	.L125
.L130:
	leaq	-2(%rcx), %rsi
.L127:
	xorl	%eax, %eax
	xorl	%edi, %edi
	.p2align 4,,10
	.p2align 3
.L133:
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
	jne	.L133
	cmpq	%rcx, %rsi
	jnb	.L128
	testq	%rax, %rax
	je	.L128
	.p2align 4,,10
	.p2align 3
.L134:
	movq	(%rbx,%rsi,8), %rax
	leaq	-1(%rax), %rdx
	movq	%rdx, (%rbx,%rsi,8)
	addq	$1, %rsi
	testq	%rax, %rax
	jne	.L128
	cmpq	%rcx, %rsi
	jb	.L134
.L128:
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
	je	.L112
	.p2align 4,,10
	.p2align 3
.L131:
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
	jne	.L131
	cmpq	%rsi, %rcx
	jnb	.L112
	movq	%rax, %rdi
	orq	%rdx, %rdi
	je	.L112
	.p2align 4,,10
	.p2align 3
.L137:
	addq	0(%rbp,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, 0(%rbp,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %r9
	xorl	%edx, %edx
	movq	%r9, %rdi
	andl	$1, %edi
	je	.L112
	cmpq	%rsi, %rcx
	jb	.L137
.L112:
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
.L188:
	addq	$72, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	kru_base140
.L140:
	movq	%rcx, %rsi
	subq	$2, %rsi
	je	.L128
	jmp	.L127
	.p2align 4,,10
	.p2align 3
.L114:
	movq	$0, (%r9)
	movq	%rdi, %r13
	jmp	.L119
	.size	karatsuba_sum, .-karatsuba_sum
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
	jne	.L371
	leaq	0(,%r9,4), %rdi
	movq	8(%rsp), %rsi
	xorl	%edx, %edx
	movq	%rdi, 48(%rsp)
.L272:
	leaq	(%rdi,%r9), %rcx
	movq	%rsi, %rdi
	pxor	%xmm0, %xmm0
	shrq	%rdi
	leaq	20(%rdx,%rcx,2), %rcx
	salq	$4, %rdi
	leaq	(%r14,%rcx,8), %rcx
	leaq	(%rdi,%rcx), %r8
	andl	$16, %edi
	je	.L200
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %r8
	je	.L349
	.p2align 4,,10
	.p2align 3
.L200:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rcx, %r8
	jne	.L200
.L349:
	movq	%rsi, %rcx
	andq	$-2, %rcx
	addq	%rcx, %rdx
	andl	$1, %esi
	je	.L203
	movq	$0, 0(%rbp,%rdx,8)
.L203:
	testq	%rax, %rax
	jne	.L199
	movq	8(%rsp), %rcx
.L271:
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
	je	.L212
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L358
	.p2align 4,,10
	.p2align 3
.L212:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L212
.L358:
	testb	$1, %cl
	je	.L214
	andq	$-2, %rcx
	addq	%rcx, %rax
.L211:
	movq	$0, (%r12,%rax,8)
.L214:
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
	jbe	.L372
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
.L218:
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
.L223:
	movq	40(%rsp), %rdi
	leaq	(%rax,%rdi), %rdx
	movq	(%rsp), %rdi
	cmpq	%rdi, %rdx
	jnb	.L220
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L223
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rax
	jnb	.L228
	.p2align 4,,10
	.p2align 3
.L231:
	movq	%r9, %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L224
	cmpq	%rcx, 8(%rsp)
	jb	.L224
	addq	$2, %rdx
	cmpq	%rcx, 8(%rsp)
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L219
	.p2align 4,,10
	.p2align 3
.L220:
	movq	$0, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L223
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rax
	jb	.L231
.L228:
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
.L235:
	leaq	(%rax,%rdi), %rdx
	cmpq	%r8, %rdx
	jnb	.L232
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L235
.L234:
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rax
	jnb	.L239
	movq	%r9, %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	jne	.L373
	.p2align 4,,10
	.p2align 3
.L236:
	movq	$0, (%r12,%rax,8)
.L239:
	movq	8(%rsp), %rcx
	movq	%r11, 32(%rsp)
	movq	%r10, %rdx
	movq	%r12, %rsi
	movq	%r9, 24(%rsp)
	movq	16(%rsp), %r8
	movq	%rbp, %rdi
	cmpq	$511, 8(%rsp)
	movq	%r10, 8(%rsp)
	jbe	.L374
	call	toom3
	movq	32(%rsp), %r11
	movq	24(%rsp), %r9
	movq	8(%rsp), %r10
.L243:
	movq	48(%rsp), %rax
	leaq	0(,%r15,8), %rdx
	addq	%r9, %rax
	salq	$4, %rax
	leaq	160(%r14,%rax), %rcx
	xorl	%eax, %eax
.L244:
	movdqu	0(%r13,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L244
	movl	88(%rsp), %edi
	xorl	%eax, %eax
	xorl	%edx, %edx
	cmpl	%edi, 80(%rsp)
	je	.L277
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L246:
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
	jb	.L246
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L247:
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
	jb	.L247
	movq	%rdi, %rbx
.L250:
	movq	56(%rsp), %rax
	leaq	-32(%rbp), %rsi
	leaq	0(%rbp,%rax), %rdx
	xorl	%eax, %eax
.L248:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L248
	movq	56(%rsp), %rax
	leaq	-32(%r13), %rsi
	leaq	0(%r13,%rax), %rdx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L251:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L251
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L252:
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
	jb	.L252
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L253:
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
	jb	.L253
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L254:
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
	jb	.L254
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L255:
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
	jb	.L255
	movq	56(%rsp), %rdx
	leaq	-32(%rbx), %rsi
	xorl	%eax, %eax
	addq	%rbx, %rdx
	.p2align 4,,10
	.p2align 3
.L256:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L256
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L257:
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
	jb	.L257
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L258:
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
	jb	.L258
	xorl	%esi, %esi
	xorl	%ecx, %ecx
	movl	$3, %edi
	movabsq	$-6148914691236517205, %r8
	.p2align 4,,10
	.p2align 3
.L259:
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
	jb	.L259
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L260:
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
	jb	.L260
	movq	(%rsp), %r12
	addq	%r12, %r12
	je	.L264
	movq	64(%rsp), %rdi
	pxor	%xmm0, %xmm0
	movq	%rdi, %rax
	leaq	(%rdi,%r12,8), %rdx
	testb	$2, %r12b
	je	.L263
	addq	$16, %rax
	movups	%xmm0, (%rdi)
	cmpq	%rax, %rdx
	je	.L264
	.p2align 4,,10
	.p2align 3
.L263:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L263
.L264:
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
	jmp	.L262
	.p2align 4,,10
	.p2align 3
.L268:
	addq	$8, %r11
	addq	%r12, %rbx
	subq	%r12, %r10
	addq	%r14, %rdi
	cmpq	%r13, %r11
	je	.L375
.L262:
	cmpq	%r15, %rbx
	jnb	.L268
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
.L267:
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
	jne	.L267
	movq	%r12, %r8
	movq	%r15, %r12
	movq	(%rsp), %r15
	cmpq	%r10, %rcx
	jnb	.L268
	movq	%rax, %rsi
	orq	%rdx, %rsi
	je	.L268
	movq	%rdi, %r9
	.p2align 4,,10
	.p2align 3
.L269:
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L363
	cmpq	%r10, %rcx
	jb	.L269
.L363:
	movq	%r9, %rdi
	jmp	.L268
	.p2align 4,,10
	.p2align 3
.L232:
	movq	$0, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jnb	.L234
	jmp	.L235
	.p2align 4,,10
	.p2align 3
.L375:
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
.L372:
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
	ja	.L218
	movq	56(%rsp), %rdi
	xorl	%eax, %eax
	movl	$2, %ecx
	subq	$32, %rdi
	movq	%rdi, 56(%rsp)
.L219:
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
	je	.L226
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L353
	.p2align 4,,10
	.p2align 3
.L226:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L226
.L353:
	movq	%rcx, %rdx
	andq	$-2, %rdx
	addq	%rdx, %rax
	andl	$1, %ecx
	je	.L230
	movq	$0, 0(%rbp,%rax,8)
.L230:
	cmpq	$2, 72(%rsp)
	ja	.L228
	xorl	%eax, %eax
	movl	$2, %ecx
.L229:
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
	je	.L237
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	je	.L357
	.p2align 4,,10
	.p2align 3
.L237:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdx, %rdi
	jne	.L237
.L357:
	testb	$1, %cl
	je	.L239
	andq	$-2, %rcx
	addq	%rcx, %rax
	jmp	.L236
	.p2align 4,,10
	.p2align 3
.L277:
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L245:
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
	jb	.L245
	movq	%rdi, %rbx
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L249:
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
	jb	.L249
	jmp	.L250
	.p2align 4,,10
	.p2align 3
.L374:
	call	karatsuba_sum
	movq	8(%rsp), %r10
	movq	24(%rsp), %r9
	movq	32(%rsp), %r11
	jmp	.L243
	.p2align 4,,10
	.p2align 3
.L371:
	movq	8(%rsp), %rdi
	cmpq	%rax, %rdi
	movq	%rdi, %rsi
	cmova	%rax, %rsi
	cmpq	$4, %rsi
	jbe	.L273
	leaq	0(,%rdx,4), %rdi
	leaq	(%rdi,%rdx), %rdx
	movq	%rdi, 48(%rsp)
	salq	$4, %rdx
	leaq	160(%r8,%rdx), %rcx
	movq	24(%rsp), %r8
	xorl	%edx, %edx
	leaq	8(%r8), %rdi
	cmpq	%rdi, %rcx
	jne	.L376
	movq	%r8, %rdi
.L195:
	movq	(%rdi,%rdx,8), %rcx
	movq	%rcx, 0(%rbp,%rdx,8)
	addq	$1, %rdx
	cmpq	%rsi, %rdx
	jb	.L195
.L196:
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rdx
	jnb	.L199
	movq	%r9, %rcx
	leaq	1(%rdx), %rsi
	subq	%rdx, %rcx
	cmpq	$-1, %rcx
	jne	.L377
.L278:
	movq	$0, 0(%rbp,%rdx,8)
.L199:
	movq	8(%rsp), %rdi
	cmpq	%rax, %rdi
	cmovbe	%rdi, %rax
	movq	%rax, %rcx
	cmpq	$4, %rax
	jbe	.L275
	movq	48(%rsp), %rax
	movq	32(%rsp), %rdi
	addq	%r9, %rax
	leaq	8(%rdi), %rsi
	leaq	(%r9,%rax,2), %rax
	leaq	176(%r14,%rax,8), %rdx
	xorl	%eax, %eax
	cmpq	%rsi, %rdx
	jne	.L378
	movq	%rdi, %rsi
.L209:
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L209
.L210:
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rax
	jnb	.L214
	movq	%r9, %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L211
	cmpq	%rcx, 8(%rsp)
	jb	.L211
	addq	$2, %rdx
	cmpq	%rcx, 8(%rsp)
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L271
	.p2align 4,,10
	.p2align 3
.L376:
	movq	%rsi, %rdi
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	shrq	%rdi
	salq	$4, %rdi
	.p2align 4,,10
	.p2align 3
.L192:
	movdqu	(%r8,%rdx), %xmm4
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm4, (%rcx,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	jne	.L192
	movq	%rsi, %rdx
	andq	$-2, %rdx
	andl	$1, %esi
	je	.L193
	movq	24(%rsp), %rdi
	movq	(%rdi,%rdx,8), %rcx
	movq	%rcx, 0(%rbp,%rdx,8)
	addq	$1, %rdx
	jmp	.L196
.L378:
	movq	%rcx, %rsi
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	shrq	%rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L206:
	movdqu	(%rdi,%rax), %xmm5
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm5, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rsi
	jne	.L206
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L207
	movq	32(%rsp), %rdi
	movq	(%rdi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	jmp	.L210
.L273:
	leaq	0(,%r9,4), %rdi
	xorl	%edx, %edx
	movq	%rdi, 48(%rsp)
	movq	24(%rsp), %rdi
	jmp	.L195
.L275:
	movq	32(%rsp), %rsi
	xorl	%eax, %eax
	jmp	.L209
.L377:
	cmpq	%rsi, 8(%rsp)
	jb	.L278
	addq	$2, %rcx
	cmpq	%rsi, 8(%rsp)
	movl	$1, %esi
	movq	48(%rsp), %rdi
	cmovnb	%rcx, %rsi
	jmp	.L272
	.p2align 4,,10
	.p2align 3
.L224:
	movq	$0, 0(%rbp,%rax,8)
	jmp	.L228
.L373:
	cmpq	%rcx, 8(%rsp)
	jb	.L236
	addq	$2, %rdx
	cmpq	%rcx, 8(%rsp)
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L229
	.p2align 4,,10
	.p2align 3
.L193:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm6
	movq	%xmm6, %rdx
	jmp	.L196
.L207:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm7
	movq	%xmm7, %rax
	jmp	.L210
	.size	toom3, .-toom3
	.p2align 4
	.globl	kru_mp52_scratch_limbs
	.type	kru_mp52_scratch_limbs, @function
kru_mp52_scratch_limbs:
	endbr64
	movabsq	$1152921504606846926, %rdx
	leaq	-33(%rdi), %rax
	xorl	%ecx, %ecx
	cmpq	%rax, %rdx
	jnb	.L390
	movq	%rcx, %rax
	ret
	.p2align 4,,10
	.p2align 3
.L390:
	movabsq	$-6148914691236517205, %rsi
.L382:
	cmpq	$511, %rdi
	jbe	.L386
	cmpq	$-1, %rdi
	jne	.L391
	leaq	66(%rcx), %rax
	addq	$50, %rcx
	cmpq	%rcx, %rax
	cmovnb	%rax, %rcx
.L383:
	movabsq	$2305843009213693951, %rax
	cmpq	%rcx, %rax
	movl	$0, %eax
	cmovb	%rax, %rcx
	movq	%rcx, %rax
	ret
	.p2align 4,,10
	.p2align 3
.L391:
	addq	$2, %rdi
	movq	%rdi, %rax
	mulq	%rsi
	shrq	%rdx
	leaq	2(%rdx), %rdi
	leaq	(%rdi,%rdi,2), %rax
	leaq	(%rcx,%rax,4), %rcx
	cmpq	$16, %rdi
	jbe	.L383
	movabsq	$-6148914691236517205, %r8
	cmpq	$511, %rdi
	jbe	.L386
.L392:
	addq	$2, %rdi
	movq	%rdi, %rax
	mulq	%r8
	shrq	%rdx
	leaq	2(%rdx), %rdi
	leaq	(%rdi,%rdi,2), %rax
	leaq	(%rcx,%rax,4), %rcx
	cmpq	$511, %rdi
	ja	.L392
	.p2align 4,,10
	.p2align 3
.L386:
	movq	%rdi, %rax
	leaq	1(%rdi), %rdx
	shrq	%rax
	subq	%rax, %rdx
	movq	%rdx, %rdi
	leaq	(%rcx,%rdx,4), %rcx
	cmpq	$16, %rdx
	ja	.L382
	jmp	.L383
	.size	kru_mp52_scratch_limbs, .-kru_mp52_scratch_limbs
	.p2align 4
	.globl	kru_mp52_mul
	.type	kru_mp52_mul, @function
kru_mp52_mul:
	endbr64
	testq	%rcx, %rcx
	jne	.L466
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L466:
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
	jne	.L424
	testq	%rax, %rax
	jne	.L429
	cmpq	$32, %rbx
	ja	.L424
.L429:
	leaq	0(,%rbx,8), %rdx
	testq	%r12, %r12
	je	.L424
	movq	%r12, %rsi
	addq	%rdx, %rsi
	jc	.L424
	testq	%r13, %r13
	je	.L424
	addq	%r13, %rdx
	jc	.L424
	movq	%rbx, %rcx
	salq	$4, %rcx
	testq	%rbp, %rbp
	je	.L424
	addq	%rbp, %rcx
	jc	.L424
	cmpq	%rsi, %rbp
	jnb	.L430
	cmpq	%rcx, %r12
	jb	.L428
.L430:
	cmpq	%rdx, %rbp
	jnb	.L431
	cmpq	%rcx, %r13
	jb	.L428
.L431:
	testq	%rax, %rax
	je	.L405
	cmpq	%rax, %r15
	jb	.L423
	salq	$3, %rax
	testq	%r14, %r14
	je	.L424
	addq	%r14, %rax
	jc	.L424
	cmpq	%rsi, %r14
	jnb	.L432
	cmpq	%rax, %r12
	jb	.L428
.L432:
	cmpq	%rdx, %r14
	jnb	.L433
	cmpq	%rax, %r13
	jb	.L428
.L433:
	cmpq	%rcx, %r14
	jnb	.L405
	cmpq	%rax, %rbp
	jb	.L428
.L405:
	cmpq	$32, %rbx
	ja	.L411
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	kru_base140
.L394:
	xorl	%eax, %eax
.L467:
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
.L424:
	movl	$-1, %eax
.L393:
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
.L428:
	movl	$-2, %eax
	jmp	.L393
	.p2align 4,,10
	.p2align 3
.L411:
	cmpq	$511, %rbx
	jbe	.L412
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	kru_radix144
	testl	%eax, %eax
	jne	.L394
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	toom3
	xorl	%eax, %eax
	jmp	.L467
	.p2align 4,,10
	.p2align 3
.L412:
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	karatsuba_sum
	xorl	%eax, %eax
	jmp	.L467
.L423:
	movl	$-4, %eax
	jmp	.L393
	.size	kru_mp52_mul, .-kru_mp52_mul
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
	jb	.L483
	pushq	%r13
	leaq	-1(%rsi), %rdx
	pushq	%r12
	pushq	%rbp
	movq	%rsi, %rbp
	pushq	%rbx
	subq	$24, %rsp
	cmpq	%rdx, %rax
	jb	.L473
	movabsq	$2305843009213693951, %r12
	movq	%rdi, %rbx
	movq	%r12, %rax
	subq	%rsi, %rax
	cmpq	%rdi, %rax
	jnb	.L486
.L473:
	xorl	%eax, %eax
.L469:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
	.p2align 4,,10
	.p2align 3
.L486:
	leaq	12(%rsp), %rdx
	call	ntt146_length
	testq	%rax, %rax
	jne	.L487
	cmpq	%rbp, %rbx
	je	.L488
	movq	%rbp, %r13
	cmovbe	%rbx, %r13
	cmovb	%rbp, %rbx
	cmpq	%r13, %rbx
	je	.L473
	cmpq	$63, %r13
	jbe	.L473
	movq	%r13, %rdi
	call	kru_mp52_scratch_limbs@PLT
	testq	%rax, %rax
	je	.L473
	movq	%r13, %rcx
	shrq	$60, %rcx
	jne	.L473
	addq	%r13, %r13
	subq	%r13, %r12
	cmpq	%rax, %r12
	jb	.L473
	addq	%r13, %rax
	jmp	.L469
	.p2align 4,,10
	.p2align 3
.L487:
	addq	%rax, %rax
	jmp	.L469
	.p2align 4,,10
	.p2align 3
.L483:
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L488:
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
	jb	.L503
	pushq	%r13
	leaq	-1(%rsi), %rdx
	pushq	%r12
	pushq	%rbp
	movq	%rsi, %rbp
	pushq	%rbx
	subq	$24, %rsp
	cmpq	%rdx, %rax
	jb	.L493
	movabsq	$2305843009213693951, %r12
	movq	%rdi, %rbx
	movq	%r12, %rax
	subq	%rsi, %rax
	cmpq	%rdi, %rax
	jnb	.L506
.L493:
	xorl	%eax, %eax
.L489:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
	.p2align 4,,10
	.p2align 3
.L506:
	leaq	12(%rsp), %rdx
	call	ntt146_length
	testq	%rax, %rax
	jne	.L507
	cmpq	%rbp, %rbx
	je	.L508
	movq	%rbp, %r13
	cmovbe	%rbx, %r13
	cmovb	%rbp, %rbx
	cmpq	%r13, %rbx
	je	.L493
	cmpq	$63, %r13
	jbe	.L493
	movq	%r13, %rdi
	call	kru_mp52_scratch_limbs@PLT
	testq	%rax, %rax
	je	.L493
	movq	%r13, %rcx
	shrq	$60, %rcx
	jne	.L493
	addq	%r13, %r13
	subq	%r13, %r12
	cmpq	%rax, %r12
	jb	.L493
	addq	%r13, %rax
	jmp	.L489
	.p2align 4,,10
	.p2align 3
.L507:
	leaq	(%rax,%rax,2), %rax
	shrq	%rax
	addq	$512, %rax
	jmp	.L489
	.p2align 4,,10
	.p2align 3
.L503:
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L508:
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
	je	.L510
	movq	%rcx, %rbx
	testq	%rcx, %rcx
	je	.L510
	movq	%rcx, %rdx
	movq	%rsi, %rbp
	movq	%r9, %r14
	movabsq	$2305843009213693951, %rax
	orq	%r9, %rdx
	orq	%rsi, %rdx
	cmpq	%rdx, %rax
	jb	.L513
	subq	%rcx, %rax
	cmpq	%rsi, %rax
	jb	.L513
	leaq	(%rsi,%rcx), %rax
	movq	%rax, 40(%rsp)
	cmpq	%rax, %r9
	jb	.L514
	movl	24(%rsp), %eax
	movq	%r8, %r13
	movq	%rcx, %rsi
	movq	%rbp, %rdi
	testl	%eax, %eax
	jne	.L615
	call	kru_mp52_speed_scratch_limbs@PLT
	movq	%rax, %r15
.L516:
	leaq	76(%rsp), %rdx
	movq	%rbx, %rsi
	movq	%rbp, %rdi
	call	ntt146_length
	movq	%rax, %r8
	testq	%r15, %r15
	jne	.L517
	cmpq	%rbx, %rbp
	jne	.L555
	cmpq	$32, %rbp
	ja	.L513
.L555:
	testq	%r8, %r8
	je	.L616
.L517:
	movq	16(%rsp), %rdi
	leaq	0(,%rbp,8), %r11
	testq	%rdi, %rdi
	je	.L513
	movq	%rdi, %rcx
	addq	%r11, %rcx
	jc	.L513
	movq	8(%rsp), %rdx
	leaq	0(,%rbx,8), %rax
	testq	%rdx, %rdx
	je	.L513
	addq	%rdx, %rax
	jc	.L513
	leaq	0(,%r14,8), %rdx
	testq	%r13, %r13
	je	.L513
	addq	%r13, %rdx
	jc	.L513
	cmpq	%rcx, %r13
	jnb	.L556
	cmpq	%rdx, %rdi
	jb	.L554
.L556:
	cmpq	%rax, %r13
	jnb	.L557
	cmpq	%rdx, 8(%rsp)
	jb	.L554
.L557:
	cmpq	%r15, 32(%rsp)
	jb	.L514
	testq	%r15, %r15
	je	.L529
	salq	$3, %r15
	testq	%r12, %r12
	je	.L513
	addq	%r12, %r15
	jc	.L513
	cmpq	%rcx, %r12
	jnb	.L558
	cmpq	%r15, 16(%rsp)
	jb	.L554
.L558:
	cmpq	%rax, %r12
	jnb	.L559
	cmpq	%r15, 8(%rsp)
	jb	.L554
.L559:
	cmpq	%rdx, %r12
	jnb	.L529
	cmpq	%r15, %r13
	jb	.L554
.L529:
	cmpq	%rbx, %rbp
	jne	.L535
	cmpq	$511, %rbp
	ja	.L617
.L535:
	testq	%r8, %r8
	jne	.L618
	cmpq	%rbx, %rbp
	je	.L540
	movq	%rbx, %rax
	movq	%rbx, %rdx
	cmovbe	%rbp, %rax
	cmovnb	%rbp, %rdx
	cmpq	%rax, %rdx
	je	.L539
	cmpq	$63, %rax
	jbe	.L539
	cmpq	%rbx, %rbp
	jb	.L541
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
.L546:
	subq	%rbp, %rax
	movq	%rbx, %r15
	movq	8(%rsp), %rdi
	cmpq	%rbx, %rax
	cmovbe	%rax, %r15
	addq	%r14, %rdi
	leaq	(%r15,%rbx), %r13
	cmpq	%rbx, %rax
	jnb	.L619
	movq	16(%rsp), %rdx
	movq	%r13, %r9
	movq	%r12, %r8
	movq	%rbx, %rcx
	movq	%r15, %rsi
	call	kru_mp52_mul_rect@PLT
.L543:
	movq	32(%rsp), %rax
	xorl	%edx, %edx
	leaq	(%rax,%r14), %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L544:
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
	jne	.L544
	.p2align 4,,10
	.p2align 3
.L545:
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
	jb	.L545
	movq	24(%rsp), %rax
	addq	%r15, %rbp
	cmpq	%rax, %rbp
	jnb	.L510
	leaq	0(,%rbp,8), %r14
	jmp	.L546
	.p2align 4,,10
	.p2align 3
.L616:
	cmpq	%rbx, %rbp
	movq	%rbx, %rax
	movq	%rbx, %rdx
	cmovbe	%rbp, %rax
	cmovnb	%rbp, %rdx
	cmpq	%rax, %rdx
	je	.L517
	cmpq	$63, %rax
	jbe	.L517
	.p2align 4,,10
	.p2align 3
.L513:
	movl	$-1, %eax
.L509:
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
.L615:
	call	kru_mp52_lowmem_scratch_limbs@PLT
	movq	%rax, %r15
	jmp	.L516
	.p2align 4,,10
	.p2align 3
.L618:
	movq	%r8, 48(%rsp)
	call	kru_ntt146_available
	movq	48(%rsp), %r8
	testl	%eax, %eax
	jne	.L548
	cmpq	%rbx, %rbp
	je	.L540
.L539:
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
.L617:
	movq	8(%rsp), %rsi
	movq	16(%rsp), %rdi
	movq	%rbp, %rcx
	movq	%r13, %rdx
	movq	%r8, 48(%rsp)
	call	kru_radix144
	movq	48(%rsp), %r8
	testl	%eax, %eax
	jne	.L510
	testq	%r8, %r8
	movq	%r8, 48(%rsp)
	je	.L540
	call	kru_ntt146_available
	movq	48(%rsp), %r8
	testl	%eax, %eax
	je	.L540
.L548:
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
.L510:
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
.L540:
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
.L541:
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
	jmp	.L546
.L554:
	movl	$-2, %eax
	jmp	.L509
	.p2align 4,,10
	.p2align 3
.L619:
	movq	48(%rsp), %r9
	movq	40(%rsp), %r8
	movq	%rbx, %rcx
	movq	%r12, %rdx
	movq	16(%rsp), %rsi
	call	kru_mp52_mul@PLT
	jmp	.L543
.L514:
	movl	$-4, %eax
	jmp	.L509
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
