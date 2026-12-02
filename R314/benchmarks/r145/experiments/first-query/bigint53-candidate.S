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
	.type	signed_divsmall.constprop.0, @function
signed_divsmall.constprop.0:
	movabsq	$-6148914691236517205, %r8
	leaq	(%rdi,%rsi,8), %r9
	xorl	%ecx, %ecx
	movl	$3, %esi
	.p2align 4,,10
	.p2align 3
.L71:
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
	jne	.L71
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
.L74:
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
	jne	.L74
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
.L77:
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
	jne	.L77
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
	jbe	.L161
	movq	%rsi, 40(%rsp)
	movq	%rdi, 32(%rsp)
	call	karatsuba_sum.part.0
	movq	40(%rsp), %r11
	movq	32(%rsp), %r9
.L81:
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
	jbe	.L162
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
.L83:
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
.L85:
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
	jb	.L85
	movq	%r10, %rcx
	movq	%rbp, %r10
	movq	40(%rsp), %rbp
	movq	48(%rsp), %rdi
	movq	%r9, %rbx
	cmpq	%rbp, %rsi
	jnb	.L88
	.p2align 4,,10
	.p2align 3
.L87:
	addq	(%r14,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r15,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rbp
	jne	.L87
.L88:
	movq	%rax, -8(%r15,%rcx)
	movq	%r8, %r14
	leaq	-8(%rcx), %r9
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %r8
.L90:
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
	jb	.L90
	movq	%r8, %rbx
	cmpq	%rbp, %rsi
	jnb	.L93
	.p2align 4,,10
	.p2align 3
.L92:
	addq	(%r10,%rsi,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%rdi,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	xorl	%edx, %edx
	cmpq	%rsi, %rbp
	jne	.L92
.L93:
	cmpq	$16, 16(%rsp)
	movq	%rax, (%rdi,%r9)
	jbe	.L89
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
.L95:
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L96:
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
	jne	.L96
	cmpq	%r14, %rax
	jnb	.L102
	testq	%rdx, %rdx
	je	.L102
	.p2align 4,,10
	.p2align 3
.L97:
	movq	(%rbx,%rax,8), %rdx
	leaq	-1(%rdx), %rcx
	movq	%rcx, (%rbx,%rax,8)
	addq	$1, %rax
	testq	%rdx, %rdx
	jne	.L102
	cmpq	%r14, %rax
	jb	.L97
.L102:
	xorl	%eax, %eax
	xorl	%ecx, %ecx
	addq	%rbp, %rbp
	je	.L100
	.p2align 4,,10
	.p2align 3
.L99:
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
	jne	.L99
	cmpq	%r14, %rbp
	jnb	.L100
	testq	%rax, %rax
	je	.L100
	.p2align 4,,10
	.p2align 3
.L105:
	movq	(%rbx,%rbp,8), %rax
	leaq	-1(%rax), %rdx
	movq	%rdx, (%rbx,%rbp,8)
	addq	$1, %rbp
	testq	%rax, %rax
	jne	.L100
	cmpq	%r14, %rbp
	jb	.L105
.L100:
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
	je	.L79
	.p2align 4,,10
	.p2align 3
.L103:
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
	jne	.L103
	cmpq	%rsi, %r14
	jnb	.L79
	movq	%rax, %rcx
	orq	%rdx, %rcx
	je	.L79
	.p2align 4,,10
	.p2align 3
.L107:
	addq	(%r12,%r14,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r12,%r14,8)
	addq	$1, %r14
	movl	$1, %eax
	movq	%rdx, %rbx
	xorl	%edx, %edx
	movq	%rbx, %rcx
	andl	$1, %ecx
	je	.L79
	cmpq	%rsi, %r14
	jb	.L107
.L79:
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
.L161:
	movq	%rsi, 40(%rsp)
	movq	%rdi, 32(%rsp)
	call	kru_base140
	movq	32(%rsp), %r9
	movq	40(%rsp), %r11
	jmp	.L81
	.p2align 4,,10
	.p2align 3
.L162:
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
	jne	.L83
	movq	$0, (%r15)
	movq	$0, (%rdi)
.L89:
	movq	16(%rsp), %r14
	movq	%rdi, %rsi
	movq	%rbx, %rdx
	movq	%r15, %rdi
	movq	%r14, %rcx
	addq	%r14, %r14
	call	kru_base140
	movq	24(%rsp), %rax
	andq	$-2, %rax
	jmp	.L95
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
	jbe	.L280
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
.L165:
	cmpq	$-1, %rdx
	je	.L281
	movq	(%r15,%rdx,8), %rcx
	cmpq	%r13, %rdx
	jnb	.L166
	movq	(%r11,%rdx,8), %rsi
	subq	$1, %rdx
	cmpq	%rsi, %rcx
	je	.L165
	cmpq	%rcx, %rsi
	sbbl	%esi, %esi
	andl	$2, %esi
	subl	$1, %esi
	jmp	.L169
	.p2align 4,,10
	.p2align 3
.L166:
	subq	$1, %rdx
	testq	%rcx, %rcx
	je	.L165
	movl	$1, %esi
	jmp	.L169
	.p2align 4,,10
	.p2align 3
.L281:
	xorl	%esi, %esi
.L169:
	movq	8(%rsp), %rdi
	movq	32(%rsp), %rdx
	leaq	(%rdi,%rdx), %r14
	.p2align 4,,10
	.p2align 3
.L171:
	cmpq	$-1, %rax
	je	.L282
	movq	(%r14,%rax,8), %rdx
	cmpq	%r13, %rax
	jnb	.L172
	movq	8(%rsp), %rdi
	movq	(%rdi,%rax,8), %rcx
	subq	$1, %rax
	cmpq	%rcx, %rdx
	je	.L171
	cmpq	%rdx, %rcx
	jb	.L218
	movl	%esi, %eax
	movl	$-1, %edi
	negl	%eax
	movl	%eax, 48(%rsp)
	jmp	.L175
	.p2align 4,,10
	.p2align 3
.L172:
	subq	$1, %rax
	testq	%rdx, %rdx
	je	.L171
.L218:
	movl	%esi, 48(%rsp)
	movl	$1, %edi
.L175:
	testq	%r12, %r12
	jne	.L178
	.p2align 4,,10
	.p2align 3
.L197:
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
	je	.L283
.L213:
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
.L199:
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
	jne	.L199
	movq	%rsi, %rcx
	orq	%rdi, %rcx
	je	.L205
	movq	%rbx, %r8
	cmpq	%rbp, %rdx
	jnb	.L205
	.p2align 4,,10
	.p2align 3
.L200:
	addq	(%r8,%rdx,8), %rsi
	adcq	$0, %rdi
	movq	%rsi, (%r8,%rdx,8)
	addq	$1, %rdx
	movl	$1, %esi
	movq	%rdi, %rbx
	xorl	%edi, %edi
	movq	%rbx, %rcx
	andl	$1, %ecx
	je	.L275
	cmpq	%rbp, %rdx
	jb	.L200
.L275:
	movq	%r8, %rbx
.L205:
	movq	40(%rsp), %rdi
	cmpq	%rbp, %rdi
	movq	%rdi, %rdx
	cmova	%rbp, %rdx
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	testq	%rdx, %rdx
	je	.L203
	.p2align 4,,10
	.p2align 3
.L202:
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
	jne	.L202
	movq	%rsi, %rax
	orq	%rdi, %rax
	je	.L203
	cmpq	%rbp, %rdx
	jnb	.L203
	movq	%rbx, %rax
	.p2align 4,,10
	.p2align 3
.L208:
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
	je	.L277
	cmpq	%rbp, %rdx
	jb	.L208
.L277:
	movq	%rax, %rbx
.L203:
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
	je	.L163
	.p2align 4,,10
	.p2align 3
.L206:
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
	jne	.L206
	movq	%rax, %rsi
	orq	%rdx, %rsi
	jne	.L279
	jmp	.L163
	.p2align 4,,10
	.p2align 3
.L284:
	addq	(%r9,%rbp,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rbp,8)
	addq	$1, %rbp
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L163
.L279:
	cmpq	%rcx, %rbp
	jb	.L284
.L163:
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
.L282:
	movl	$0, 48(%rsp)
	xorl	%edi, %edi
	testq	%r12, %r12
	je	.L285
.L178:
	cmpq	%r12, %r13
	movq	%r12, %rcx
	cmovbe	%r13, %rcx
	cmpl	$-1, %esi
	je	.L286
	movq	%r13, 56(%rsp)
	xorl	%edx, %edx
	xorl	%eax, %eax
	movq	%r12, 64(%rsp)
	movl	%edi, 72(%rsp)
	movq	%rcx, %rdi
	.p2align 4,,10
	.p2align 3
.L186:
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
	jb	.L186
	movq	64(%rsp), %r12
	movq	56(%rsp), %r13
	movl	72(%rsp), %edi
	cmpq	%r12, %rax
	jnb	.L188
	.p2align 4,,10
	.p2align 3
.L187:
	movq	(%r15,%rax,8), %rcx
	movq	%rcx, %rsi
	subq	%rdx, %rsi
	cmpq	%rdx, %rcx
	setb	%dl
	movq	%rsi, (%r9,%rax,8)
	addq	$1, %rax
	movzbl	%dl, %edx
	cmpq	%rax, %r12
	jne	.L187
.L188:
	cmpl	$-1, %edi
	je	.L287
.L190:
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
.L195:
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
	jb	.L195
	movq	56(%rsp), %r13
	movq	64(%rsp), %r8
	cmpq	%r12, %rax
	jnb	.L197
	.p2align 4,,10
	.p2align 3
.L196:
	movq	(%r14,%rax,8), %rcx
	movq	%rcx, %rsi
	subq	%rdx, %rsi
	cmpq	%rdx, %rcx
	setb	%dl
	movq	%rsi, (%r10,%rax,8)
	addq	$1, %rax
	movzbl	%dl, %edx
	cmpq	%rax, %r12
	jne	.L196
	jmp	.L197
	.p2align 4,,10
	.p2align 3
.L283:
	xorl	%edx, %edx
	movl	$1, %esi
	.p2align 4,,10
	.p2align 3
.L179:
	leaq	-1(%rsi), %rcx
	subq	(%rbx,%rdx,8), %rcx
	movq	%rcx, (%rbx,%rdx,8)
	sete	%cl
	addq	$1, %rdx
	andq	%rcx, %rsi
	cmpq	%rbp, %rdx
	jb	.L179
	jmp	.L213
	.p2align 4,,10
	.p2align 3
.L280:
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
.L286:
	movq	%r13, 56(%rsp)
	xorl	%eax, %eax
	xorl	%edx, %edx
	movq	%r12, 64(%rsp)
	movl	%edi, 72(%rsp)
	movq	%rcx, %rdi
	.p2align 4,,10
	.p2align 3
.L182:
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
	jb	.L182
	movq	64(%rsp), %r12
	movq	56(%rsp), %r13
	movl	72(%rsp), %edi
	cmpq	%r12, %rdx
	jnb	.L188
	movq	%r13, 56(%rsp)
	.p2align 4,,10
	.p2align 3
.L184:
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
	jne	.L184
	movq	56(%rsp), %r13
	cmpl	$-1, %edi
	jne	.L190
.L287:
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
.L191:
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
	jb	.L191
	movq	56(%rsp), %r13
	movq	64(%rsp), %r8
	cmpq	%r12, %rdx
	jnb	.L197
	.p2align 4,,10
	.p2align 3
.L192:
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
	jne	.L192
	jmp	.L197
.L285:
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
	jmp	.L213
	.size	karatsuba_diff, .-karatsuba_diff
	.p2align 4
	.type	needed_work, @function
needed_work:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$40, %rsp
	cmpq	$16, %rdi
	jbe	.L327
	movq	%rdi, %rdx
	xorl	%ebp, %ebp
	cmpq	$511, %rdi
	jbe	.L291
	cmpq	$4095, %rdi
	jbe	.L328
.L292:
	leaq	3(%rdx), %rbx
	shrq	$2, %rbx
	leaq	2(%rbx), %rdx
	addq	$3, %rbx
	leaq	0(,%rbx,8), %rax
	leaq	0(,%rdx,4), %rcx
	subq	%rbx, %rax
	leaq	(%rcx,%rax,2), %r14
	cmpq	$16, %rdx
	jbe	.L297
	xorl	%r13d, %r13d
	cmpq	$4095, %rdx
	jbe	.L313
.L300:
	addq	$3, %rdx
	shrq	$2, %rdx
	leaq	3(%rdx), %r12
	leaq	2(%rdx), %rax
	leaq	0(,%r12,8), %rdx
	leaq	0(,%rax,4), %rcx
	subq	%r12, %rdx
	leaq	(%rcx,%rdx,2), %rsi
	cmpq	$16, %rax
	jbe	.L304
	xorl	%ecx, %ecx
	cmpq	$4095, %rax
	jbe	.L314
.L307:
	leaq	3(%rax), %rdx
	movq	%rsi, 24(%rsp)
	shrq	$2, %rdx
	movq	%rcx, 16(%rsp)
	leaq	2(%rdx), %rdi
	addq	$3, %rdx
	leaq	0(,%rdx,8), %rax
	leaq	0(,%rdi,4), %r8
	movq	%rdx, 8(%rsp)
	subq	%rdx, %rax
	leaq	(%r8,%rax,2), %r15
	call	needed_work
	movq	8(%rsp), %rdx
	movq	24(%rsp), %rsi
	addq	%rax, %r15
	movq	16(%rsp), %rcx
	leaq	(%rdx,%rdx,4), %rax
	leaq	(%rdx,%rax,2), %rax
	addq	%rax, %rax
	cmpq	%rax, %r15
	cmovb	%rax, %r15
	addq	%rsi, %rcx
	leaq	(%r15,%rcx), %rsi
.L304:
	leaq	(%r12,%r12,4), %rax
	leaq	(%r12,%rax,2), %rax
	addq	%rax, %rax
	cmpq	%rsi, %rax
	cmovb	%rsi, %rax
	addq	%r14, %r13
	leaq	(%rax,%r13), %r14
.L297:
	leaq	(%rbx,%rbx,4), %rax
	leaq	(%rbx,%rax,2), %rax
	addq	%rax, %rax
	cmpq	%r14, %rax
	cmovb	%r14, %rax
	addq	%rax, %rbp
	jmp	.L288
	.p2align 4,,10
	.p2align 3
.L328:
	movabsq	$-6148914691236517205, %rcx
.L296:
	addq	$2, %rdx
	movq	%rdx, %rax
	mulq	%rcx
	shrq	%rdx
	addq	$2, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	0(%rbp,%rax,4), %rbp
	cmpq	$511, %rdx
	ja	.L296
.L291:
	movq	%rdx, %rax
	leaq	1(%rdx), %rcx
	shrq	%rax
	subq	%rax, %rcx
	movq	%rcx, %rdx
	leaq	0(%rbp,%rcx,4), %rbp
	cmpq	$16, %rcx
	ja	.L329
.L288:
	addq	$40, %rsp
	movq	%rbp, %rax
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
	movabsq	$-6148914691236517205, %rcx
.L301:
	addq	$2, %rdx
	movq	%rdx, %rax
	mulq	%rcx
	shrq	%rdx
	addq	$2, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	0(%r13,%rax,4), %r13
	cmpq	$511, %rdx
	ja	.L301
.L299:
	movq	%rdx, %rax
	leaq	1(%rdx), %rcx
	shrq	%rax
	subq	%rax, %rcx
	movq	%rcx, %rdx
	leaq	0(%r13,%rcx,4), %r13
	cmpq	$16, %rcx
	ja	.L330
	addq	%r13, %r14
	jmp	.L297
	.p2align 4,,10
	.p2align 3
.L314:
	movabsq	$-6148914691236517205, %rdi
.L308:
	addq	$2, %rax
	mulq	%rdi
	shrq	%rdx
	leaq	2(%rdx), %rax
	leaq	(%rax,%rax,2), %rdx
	leaq	(%rcx,%rdx,4), %rcx
	cmpq	$511, %rax
	ja	.L308
.L306:
	leaq	1(%rax), %rdi
	shrq	%rax
	movq	%rax, %rdx
	movq	%rdi, %rax
	subq	%rdx, %rax
	leaq	(%rcx,%rax,4), %rcx
	cmpq	$16, %rax
	ja	.L331
	addq	%rcx, %rsi
	jmp	.L304
.L327:
	xorl	%ebp, %ebp
	jmp	.L288
.L331:
	cmpq	$511, %rax
	jbe	.L306
	jmp	.L307
.L329:
	cmpq	$511, %rdx
	jbe	.L291
	jmp	.L292
.L330:
	cmpq	$511, %rdx
	jbe	.L299
	jmp	.L300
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
	jne	.L518
	leaq	0(,%rdi,4), %rdi
	movq	%r9, %rsi
	xorl	%edx, %edx
	movq	%rdi, 56(%rsp)
.L419:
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
	je	.L343
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %r8
	je	.L496
	.p2align 4,,10
	.p2align 3
.L343:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rcx, %r8
	jne	.L343
.L496:
	movq	%rsi, %rcx
	andq	$-2, %rcx
	addq	%rcx, %rdx
	andl	$1, %esi
	je	.L346
	movq	$0, 0(%rbp,%rdx,8)
.L346:
	testq	%rax, %rax
	jne	.L342
	movq	%r9, %rcx
.L418:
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
	je	.L355
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L505
	.p2align 4,,10
	.p2align 3
.L355:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L355
.L505:
	testb	$1, %cl
	je	.L357
	andq	$-2, %rcx
	addq	%rcx, %rax
.L354:
	movq	$0, (%r12,%rax,8)
.L357:
	leaq	-4(%r15), %rax
	movq	%r10, 136(%rsp)
	movq	%rax, 40(%rsp)
	movq	%r11, 128(%rsp)
	cmpq	$511, %r9
	jbe	.L519
	movq	%r9, 88(%rsp)
	movq	48(%rsp), %r8
	movq	%r9, %rcx
	movq	%r14, %rdx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	cmpq	$4095, %r9
	jbe	.L520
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
.L362:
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
.L369:
	movq	40(%rsp), %rdi
	leaq	(%rax,%rdi), %rdx
	movq	8(%rsp), %rdi
	cmpq	%rdi, %rdx
	jnb	.L366
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L369
	cmpq	%r9, %rax
	jnb	.L373
	.p2align 4,,10
	.p2align 3
.L376:
	movq	16(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	jne	.L521
	.p2align 4,,10
	.p2align 3
.L370:
	movq	$0, 0(%rbp,%rax,8)
.L375:
	cmpq	$2, 80(%rsp)
	ja	.L373
	xorl	%eax, %eax
	movl	$2, %ecx
.L374:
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
	je	.L382
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	je	.L504
	.p2align 4,,10
	.p2align 3
.L382:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdx, %rdi
	jne	.L382
.L504:
	testb	$1, %cl
	je	.L384
	andq	$-2, %rcx
	addq	%rcx, %rax
.L381:
	movq	$0, (%r12,%rax,8)
.L384:
	movq	%r11, 32(%rsp)
	cmpq	$511, %r9
	jbe	.L522
	movq	%r10, 24(%rsp)
	movq	48(%rsp), %r8
	movq	%r9, %rcx
	movq	%r10, %rdx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	cmpq	$4095, %r9
	ja	.L390
	call	toom3
	movq	24(%rsp), %r10
	movq	32(%rsp), %r11
.L389:
	movq	56(%rsp), %rax
	movq	16(%rsp), %rdi
	leaq	0(,%r15,8), %rdx
	addq	%rdi, %rax
	salq	$4, %rax
	leaq	160(%r14,%rax), %rcx
	xorl	%eax, %eax
.L391:
	movdqu	0(%r13,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L391
	movl	100(%rsp), %edi
	xorl	%eax, %eax
	xorl	%edx, %edx
	cmpl	%edi, 88(%rsp)
	je	.L424
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L393:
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
	jb	.L393
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L394:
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
	jb	.L394
	movq	%rdi, %rbx
.L397:
	movq	64(%rsp), %rax
	leaq	-32(%rbp), %rsi
	leaq	0(%rbp,%rax), %rdx
	xorl	%eax, %eax
.L395:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L395
	movq	64(%rsp), %rax
	leaq	-32(%r13), %rsi
	leaq	0(%r13,%rax), %rdx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L398:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L398
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L399:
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
	jb	.L399
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L400:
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
	jb	.L400
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L401:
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
	jb	.L401
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L402:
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
	jb	.L402
	movq	64(%rsp), %rdx
	leaq	-32(%rbx), %rsi
	xorl	%eax, %eax
	addq	%rbx, %rdx
	.p2align 4,,10
	.p2align 3
.L403:
	movq	24(%rdx), %rcx
	subq	$8, %rdx
	shldq	$63, %rcx, %rax
	movq	%rax, 32(%rdx)
	movq	%rcx, %rax
	andl	$1, %eax
	cmpq	%rsi, %rdx
	jne	.L403
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L404:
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
	jb	.L404
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L405:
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
	jb	.L405
	xorl	%esi, %esi
	xorl	%ecx, %ecx
	movl	$3, %edi
	movabsq	$-6148914691236517205, %r8
	.p2align 4,,10
	.p2align 3
.L406:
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
	jb	.L406
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L407:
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
	jb	.L407
	movq	8(%rsp), %r12
	addq	%r12, %r12
	je	.L411
	movq	72(%rsp), %rdi
	pxor	%xmm0, %xmm0
	movq	%rdi, %rax
	leaq	(%rdi,%r12,8), %rdx
	testb	$2, %r12b
	je	.L410
	addq	$16, %rax
	movups	%xmm0, (%rdi)
	cmpq	%rax, %rdx
	je	.L411
	.p2align 4,,10
	.p2align 3
.L410:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L410
.L411:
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
	jmp	.L409
	.p2align 4,,10
	.p2align 3
.L415:
	addq	$8, %r11
	addq	%r12, %rbx
	subq	%r12, %r10
	addq	%r14, %rdi
	cmpq	%r13, %r11
	je	.L523
.L409:
	cmpq	%r15, %rbx
	jnb	.L415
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
.L414:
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
	jne	.L414
	movq	%rax, %rsi
	movq	%r12, %r8
	movq	%r15, %r12
	movq	8(%rsp), %r15
	orq	%rdx, %rsi
	je	.L415
	cmpq	%r10, %rcx
	jnb	.L415
	movq	%rdi, %r9
	.p2align 4,,10
	.p2align 3
.L416:
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L510
	cmpq	%r10, %rcx
	jb	.L416
.L510:
	movq	%r9, %rdi
	jmp	.L415
	.p2align 4,,10
	.p2align 3
.L520:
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
	jmp	.L362
	.p2align 4,,10
	.p2align 3
.L366:
	movq	$0, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L369
	cmpq	%r9, %rax
	jb	.L376
.L373:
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
.L380:
	leaq	(%rax,%rdi), %rdx
	cmpq	%r8, %rdx
	jnb	.L377
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L380
.L379:
	cmpq	%r9, %rax
	jnb	.L384
	movq	16(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L381
	cmpq	%rcx, %r9
	jb	.L381
	addq	$2, %rdx
	cmpq	%rcx, %r9
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L374
	.p2align 4,,10
	.p2align 3
.L523:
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
.L377:
	movq	$0, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jnb	.L379
	jmp	.L380
	.p2align 4,,10
	.p2align 3
.L424:
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L392:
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
	jb	.L392
	movq	%rdi, %rbx
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L396:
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
	jb	.L396
	jmp	.L397
	.p2align 4,,10
	.p2align 3
.L390:
	call	mul4
	movq	32(%rsp), %r11
	movq	24(%rsp), %r10
	jmp	.L389
	.p2align 4,,10
	.p2align 3
.L522:
	cmpq	$16, %r9
	jbe	.L524
	movq	48(%rsp), %r8
	movq	%r10, %rdx
	movq	%r9, %rcx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	%r10, 24(%rsp)
	call	karatsuba_sum.part.0
	movq	24(%rsp), %r10
	movq	32(%rsp), %r11
	jmp	.L389
	.p2align 4,,10
	.p2align 3
.L519:
	cmpq	$16, %r9
	jbe	.L525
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
	jmp	.L362
.L525:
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
	ja	.L362
	movq	64(%rsp), %rdi
	xorl	%eax, %eax
	movl	$2, %ecx
	subq	$32, %rdi
	movq	%rdi, 64(%rsp)
.L363:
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
	je	.L371
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L500
	.p2align 4,,10
	.p2align 3
.L371:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L371
.L500:
	testb	$1, %cl
	je	.L375
	andq	$-2, %rcx
	addq	%rcx, %rax
	jmp	.L370
	.p2align 4,,10
	.p2align 3
.L518:
	cmpq	%rax, %r9
	movq	%rax, %rsi
	cmovbe	%r9, %rsi
	cmpq	$4, %rsi
	jbe	.L420
	leaq	0(,%rdx,4), %rdi
	addq	%rdi, %rdx
	movq	%rdi, 56(%rsp)
	salq	$4, %rdx
	leaq	160(%r8,%rdx), %rcx
	movq	24(%rsp), %r8
	xorl	%edx, %edx
	leaq	8(%r8), %rdi
	cmpq	%rdi, %rcx
	jne	.L526
	movq	%r8, %rdi
.L338:
	movq	(%rdi,%rdx,8), %rcx
	movq	%rcx, 0(%rbp,%rdx,8)
	addq	$1, %rdx
	cmpq	%rsi, %rdx
	jb	.L338
.L339:
	cmpq	%r9, %rdx
	jnb	.L342
	movq	16(%rsp), %rcx
	leaq	1(%rdx), %rsi
	subq	%rdx, %rcx
	cmpq	$-1, %rcx
	jne	.L527
.L425:
	movq	$0, 0(%rbp,%rdx,8)
.L342:
	cmpq	%rax, %r9
	cmovbe	%r9, %rax
	movq	%rax, %rcx
	cmpq	$4, %rax
	jbe	.L422
	movq	16(%rsp), %rdi
	movq	56(%rsp), %rax
	addq	%rdi, %rax
	leaq	(%rdi,%rax,2), %rax
	movq	32(%rsp), %rdi
	leaq	176(%r14,%rax,8), %rdx
	xorl	%eax, %eax
	leaq	8(%rdi), %rsi
	cmpq	%rsi, %rdx
	jne	.L528
	movq	%rdi, %rsi
.L352:
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L352
.L353:
	cmpq	%r9, %rax
	jnb	.L357
	movq	16(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L354
	cmpq	%rcx, %r9
	jb	.L354
	addq	$2, %rdx
	cmpq	%rcx, %r9
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L418
	.p2align 4,,10
	.p2align 3
.L526:
	movq	%rsi, %rdi
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	shrq	%rdi
	salq	$4, %rdi
	.p2align 4,,10
	.p2align 3
.L335:
	movdqu	(%r8,%rdx), %xmm4
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm4, (%rcx,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rdi
	jne	.L335
	movq	%rsi, %rdx
	andq	$-2, %rdx
	andl	$1, %esi
	je	.L336
	movq	24(%rsp), %rdi
	movq	(%rdi,%rdx,8), %rcx
	movq	%rcx, 0(%rbp,%rdx,8)
	addq	$1, %rdx
	jmp	.L339
.L528:
	movq	%rcx, %rsi
	movdqa	.LC0(%rip), %xmm0
	movdqa	.LC1(%rip), %xmm1
	shrq	%rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L349:
	movdqu	(%rdi,%rax), %xmm5
	movdqa	%xmm0, %xmm2
	paddq	%xmm1, %xmm0
	movups	%xmm5, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rsi
	jne	.L349
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L350
	movq	32(%rsp), %rdi
	movq	(%rdi,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	jmp	.L353
.L420:
	leaq	0(,%rdi,4), %rdi
	xorl	%edx, %edx
	movq	%rdi, 56(%rsp)
	movq	24(%rsp), %rdi
	jmp	.L338
.L422:
	movq	32(%rsp), %rsi
	xorl	%eax, %eax
	jmp	.L352
.L524:
	movq	%r10, %rdx
	movq	%r9, %rcx
	movq	%r12, %rsi
	movq	%rbp, %rdi
	movq	%r10, 24(%rsp)
	call	kru_base140
	movq	24(%rsp), %r10
	movq	32(%rsp), %r11
	jmp	.L389
.L527:
	cmpq	%rsi, %r9
	jb	.L425
	addq	$2, %rcx
	cmpq	%rsi, %r9
	movl	$1, %esi
	movq	56(%rsp), %rdi
	cmovnb	%rcx, %rsi
	jmp	.L419
	.p2align 4,,10
	.p2align 3
.L521:
	cmpq	%rcx, %r9
	jb	.L370
	addq	$2, %rdx
	cmpq	%rcx, %r9
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L363
	.p2align 4,,10
	.p2align 3
.L336:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm6
	movq	%xmm6, %rdx
	jmp	.L339
.L350:
	paddq	.LC2(%rip), %xmm2
	movhlps	%xmm2, %xmm7
	movq	%xmm7, %rax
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
	jmp	.L562
	.p2align 4,,10
	.p2align 3
.L560:
	addq	$1, %rbx
	cmpq	$7, %rbx
	je	.L664
.L562:
	cmpq	$6, %rbx
	je	.L665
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
.L548:
	movq	64(%rsp), %rdi
	movl	%eax, 48(%rsp)
	movq	(%rdi,%rbx,8), %r9
	cmpq	$511, %r12
	jbe	.L666
	movq	%r9, 40(%rsp)
	movq	96(%rsp), %r8
	movq	%r12, %rcx
	movq	%r9, %rdx
	movq	%r14, %rsi
	movq	%rbp, %rdi
	cmpq	$4095, %r12
	jbe	.L667
	call	mul4
	movl	48(%rsp), %eax
	movq	40(%rsp), %r9
	.p2align 4,,10
	.p2align 3
.L558:
	movq	56(%rsp), %rdi
	pxor	%xmm1, %xmm1
	movups	%xmm1, (%r9,%rdi)
	cmpl	%eax, %r13d
	je	.L560
	movl	$1, %ecx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L561:
	leaq	-1(%rcx), %rdx
	subq	(%r9,%rax,8), %rdx
	movq	%rdx, (%r9,%rax,8)
	sete	%dl
	addq	$1, %rax
	andq	%rdx, %rcx
	cmpq	%r15, %rax
	jb	.L561
	addq	$1, %rbx
	cmpq	$7, %rbx
	jne	.L562
.L664:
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
.L563:
	movdqu	(%rsi,%rax), %xmm3
	movups	%xmm3, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L563
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L564:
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
	jb	.L564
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
.L565:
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
	jb	.L565
	movq	104(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L566:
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
	jb	.L566
	xorl	%eax, %eax
	movq	136(%rsp), %rdi
	xorl	%edx, %edx
	movq	%rax, %rcx
	.p2align 4,,10
	.p2align 3
.L567:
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
	jb	.L567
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
.L568:
	movdqu	(%rsi,%rax), %xmm2
	movups	%xmm2, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L568
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %rdi
	.p2align 4,,10
	.p2align 3
.L569:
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
	jb	.L569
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
.L570:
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
	jb	.L570
	movq	104(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%esi, %esi
	movq	%rbx, %r8
	.p2align 4,,10
	.p2align 3
.L571:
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
	jb	.L571
	movq	%r8, %rbx
	xorl	%eax, %eax
	movq	152(%rsp), %r8
	xorl	%edx, %edx
	movq	%rax, %rcx
	.p2align 4,,10
	.p2align 3
.L572:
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
	jb	.L572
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
.L573:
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
	jb	.L573
	movq	%r15, %rsi
	movq	%r13, %rdi
	call	signed_divsmall.constprop.0
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L574:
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
	jb	.L574
	movq	88(%rsp), %r8
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L575:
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
	jb	.L575
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	movl	$9, %r8d
	.p2align 4,,10
	.p2align 3
.L576:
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
	jb	.L576
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	movl	$81, %r8d
	.p2align 4,,10
	.p2align 3
.L577:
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
	jb	.L577
	movq	104(%rsp), %r9
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	movl	$729, %r8d
	.p2align 4,,10
	.p2align 3
.L578:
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
	jb	.L578
	movq	%r15, %rsi
	movq	%rbx, %rdi
	call	signed_divsmall.constprop.0
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L579:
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
	jb	.L579
	movq	%r15, %rsi
	movq	%r11, %rdi
	call	signed_divsmall.constprop.0
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L580:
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
	jb	.L580
	movl	$8, %edx
	movq	%r15, %rsi
	movq	%rbx, %rdi
	call	signed_divsmall
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L581:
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
	jb	.L581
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
.L582:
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
	jb	.L582
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L583:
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
	jb	.L583
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L584:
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
	jb	.L584
	movq	8(%rsp), %r12
	addq	%r12, %r12
	je	.L585
	movq	112(%rsp), %rdi
	pxor	%xmm0, %xmm0
	movq	%rdi, %rax
	leaq	(%rdi,%r12,8), %rdx
	testb	$2, %r12b
	je	.L586
	addq	$16, %rax
	movups	%xmm0, (%rdi)
	cmpq	%rax, %rdx
	je	.L585
	.p2align 4,,10
	.p2align 3
.L586:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L586
.L585:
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
	jmp	.L591
	.p2align 4,,10
	.p2align 3
.L587:
	addq	$8, %r11
	addq	%r12, %rbx
	subq	%r12, %r10
	addq	%r14, %rdi
	cmpq	%r13, %r11
	je	.L668
.L591:
	cmpq	%r15, %rbx
	jnb	.L587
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
.L588:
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
	jne	.L588
	movq	%r12, %r8
	movq	%r15, %r12
	movq	8(%rsp), %r15
	cmpq	%r10, %rcx
	jnb	.L587
	movq	%rax, %rsi
	orq	%rdx, %rsi
	je	.L587
	movq	%rdi, %r9
	.p2align 4,,10
	.p2align 3
.L589:
	addq	(%r9,%rcx,8), %rax
	adcq	$0, %rdx
	movq	%rax, (%r9,%rcx,8)
	addq	$1, %rcx
	movl	$1, %eax
	movq	%rdx, %rdi
	xorl	%edx, %edx
	movq	%rdi, %rsi
	andl	$1, %esi
	je	.L658
	cmpq	%r10, %rcx
	jb	.L589
.L658:
	movq	%r9, %rdi
	jmp	.L587
	.p2align 4,,10
	.p2align 3
.L667:
	call	toom3
	movq	40(%rsp), %r9
	movl	48(%rsp), %eax
	jmp	.L558
	.p2align 4,,10
	.p2align 3
.L666:
	cmpq	$16, %r12
	jbe	.L669
	movq	96(%rsp), %r8
	movq	%r9, %rdx
	movq	%r12, %rcx
	movq	%r14, %rsi
	movq	%rbp, %rdi
	movq	%r9, 40(%rsp)
	call	karatsuba_sum.part.0
	movq	40(%rsp), %r9
	movl	48(%rsp), %eax
	jmp	.L558
	.p2align 4,,10
	.p2align 3
.L669:
	movq	%r9, %rdx
	movq	%r12, %rcx
	movq	%r14, %rsi
	movq	%rbp, %rdi
	movq	%r9, 40(%rsp)
	call	kru_base140
	movq	40(%rsp), %r9
	movl	48(%rsp), %eax
	jmp	.L558
	.p2align 4,,10
	.p2align 3
.L665:
	movq	128(%rsp), %rdi
	movq	16(%rsp), %rax
	leaq	(%rdi,%rax), %rdx
	testq	%rax, %rax
	je	.L592
	cmpq	%r12, %rax
	movq	%rax, %rsi
	movq	72(%rsp), %rax
	movq	8(%rsp), %r11
	cmova	%r12, %rsi
	leaq	(%rax,%rdx,8), %rdi
	xorl	%eax, %eax
.L535:
	leaq	(%rdx,%rax), %rcx
	cmpq	%r11, %rcx
	jnb	.L532
	movq	(%rdi,%rax,8), %rcx
	movq	%rcx, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L535
	cmpq	%r12, %rax
	jnb	.L537
.L542:
	movq	16(%rsp), %rcx
	leaq	1(%rax), %rsi
	subq	%rax, %rcx
	cmpq	$-1, %rcx
	je	.L536
	cmpq	%rsi, %r12
	jb	.L536
	addq	$2, %rcx
	cmpq	%rsi, %r12
	movl	$1, %esi
	cmovnb	%rcx, %rsi
	jmp	.L531
	.p2align 4,,10
	.p2align 3
.L592:
	xorl	%eax, %eax
	movl	$2, %esi
.L531:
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
	je	.L538
	movups	%xmm0, (%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %r8
	je	.L654
	.p2align 4,,10
	.p2align 3
.L538:
	movups	%xmm0, (%rcx)
	addq	$32, %rcx
	movups	%xmm0, -16(%rcx)
	cmpq	%rcx, %r8
	jne	.L538
.L654:
	movq	%rsi, %rcx
	andq	$-2, %rcx
	addq	%rcx, %rax
	andl	$1, %esi
	je	.L541
	movq	$0, 0(%rbp,%rax,8)
.L541:
	cmpq	$0, 16(%rsp)
	jne	.L537
	xorl	%eax, %eax
	movl	$2, %ecx
.L540:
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
	je	.L550
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rdi, %rdx
	je	.L657
	.p2align 4,,10
	.p2align 3
.L550:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdi, %rdx
	jne	.L550
.L657:
	testb	$1, %cl
	je	.L552
	andq	$-2, %rcx
	addq	%rcx, %rax
.L549:
	movq	$0, (%r14,%rax,8)
.L552:
	xorl	%eax, %eax
	xorl	%r13d, %r13d
	jmp	.L548
	.p2align 4,,10
	.p2align 3
.L532:
	movq	$0, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L535
	cmpq	%r12, %rax
	jb	.L542
.L537:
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
.L546:
	movq	8(%rsp), %r11
	leaq	(%rdx,%rax), %rcx
	cmpq	%r11, %rcx
	jnb	.L543
	movq	(%rdi,%rax,8), %rcx
	movq	%rcx, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jb	.L546
.L545:
	cmpq	%r12, %rax
	jnb	.L552
	movq	16(%rsp), %rdx
	leaq	1(%rax), %rcx
	subq	%rax, %rdx
	cmpq	$-1, %rdx
	je	.L549
	cmpq	%rcx, %r12
	jb	.L549
	addq	$2, %rdx
	cmpq	%rcx, %r12
	movl	$1, %ecx
	cmovnb	%rdx, %rcx
	jmp	.L540
	.p2align 4,,10
	.p2align 3
.L668:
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
.L543:
	movq	$0, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jnb	.L545
	jmp	.L546
.L536:
	movq	$0, 0(%rbp,%rax,8)
	jmp	.L537
	.size	mul4, .-mul4
	.p2align 4
	.globl	kru_mp52_scratch_limbs
	.type	kru_mp52_scratch_limbs, @function
kru_mp52_scratch_limbs:
	endbr64
	leaq	-33(%rdi), %rax
	xorl	%r10d, %r10d
	movabsq	$1152921504606846926, %rdx
	cmpq	%rax, %rdx
	jnb	.L700
.L698:
	movq	%r10, %rax
	ret
	.p2align 4,,10
	.p2align 3
.L700:
	cmpq	$511, %rdi
	jbe	.L673
	cmpq	$4095, %rdi
	jbe	.L701
.L674:
	addq	$3, %rdi
	pushq	%r12
	shrq	$2, %rdi
	pushq	%rbp
	leaq	3(%rdi), %r9
	leaq	2(%rdi), %rdx
	pushq	%rbx
	leaq	0(,%r9,8), %rax
	leaq	0(,%rdx,4), %rcx
	subq	%r9, %rax
	leaq	(%rcx,%rax,2), %rbp
	cmpq	$16, %rdx
	jbe	.L680
	xorl	%ebx, %ebx
	cmpq	$4095, %rdx
	jbe	.L689
.L683:
	addq	$3, %rdx
	shrq	$2, %rdx
	leaq	3(%rdx), %r11
	leaq	2(%rdx), %rdi
	leaq	0(,%r11,8), %rax
	leaq	0(,%rdi,4), %rdx
	subq	%r11, %rax
	leaq	(%rdx,%rax,2), %r12
	call	needed_work
	leaq	(%r11,%r11,4), %rdx
	leaq	(%r11,%rdx,2), %rdx
	addq	%r12, %rax
	addq	%rdx, %rdx
	cmpq	%rdx, %rax
	cmovb	%rdx, %rax
	addq	%rbp, %rbx
	leaq	(%rax,%rbx), %rbp
.L680:
	leaq	(%r9,%r9,4), %rax
	popq	%rbx
	leaq	(%r9,%rax,2), %rax
	addq	%rax, %rax
	cmpq	%rbp, %rax
	cmovb	%rbp, %rax
	popq	%rbp
	popq	%r12
	addq	%rax, %r10
	movq	%r10, %rax
	ret
	.p2align 4,,10
	.p2align 3
.L701:
	movabsq	$-6148914691236517205, %rcx
.L679:
	addq	$2, %rdi
	movq	%rdi, %rax
	mulq	%rcx
	shrq	%rdx
	leaq	2(%rdx), %rdi
	leaq	(%rdi,%rdi,2), %rax
	leaq	(%r10,%rax,4), %r10
	cmpq	$511, %rdi
	ja	.L679
.L673:
	movq	%rdi, %rax
	leaq	1(%rdi), %rdx
	shrq	%rax
	subq	%rax, %rdx
	movq	%rdx, %rdi
	leaq	(%r10,%rdx,4), %r10
	cmpq	$16, %rdx
	jbe	.L698
	cmpq	$511, %rdi
	jbe	.L673
	jmp	.L674
	.p2align 4,,10
	.p2align 3
.L689:
	movabsq	$-6148914691236517205, %rcx
.L684:
	addq	$2, %rdx
	movq	%rdx, %rax
	mulq	%rcx
	shrq	%rdx
	addq	$2, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	(%rbx,%rax,4), %rbx
	cmpq	$511, %rdx
	ja	.L684
.L682:
	movq	%rdx, %rax
	leaq	1(%rdx), %rcx
	shrq	%rax
	subq	%rax, %rcx
	movq	%rcx, %rdx
	leaq	(%rbx,%rcx,4), %rbx
	cmpq	$16, %rcx
	ja	.L702
	addq	%rbx, %rbp
	jmp	.L680
.L702:
	cmpq	$511, %rdx
	jbe	.L682
	jmp	.L683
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
	ja	.L704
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
.L704:
	movq	%rdi, %rbp
	shrq	%rbp
	cmpq	$65, %rdi
	ja	.L706
	leaq	1(%rbp,%rbp,4), %r12
.L707:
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
.L706:
	movq	%rdi, %r12
	shrq	$2, %r12
	cmpq	$131, %rdi
	ja	.L708
	leaq	1(%r12,%r12,4), %r13
.L709:
	movq	%r12, %rdi
	leaq	2(%r12,%rbp,8), %r12
	call	kru_mp52_scratch_limbs@PLT
	cmpq	%r13, %rax
	cmovb	%r13, %rax
	addq	%rax, %r12
	jmp	.L707
	.p2align 4,,10
	.p2align 3
.L708:
	movq	%rdi, %r13
	shrq	$3, %r13
	cmpq	$263, %rdi
	ja	.L710
	leaq	1(%r13,%r13,4), %r14
.L711:
	movq	%r13, %rdi
	leaq	2(%r13,%r12,8), %r13
	call	kru_mp52_scratch_limbs@PLT
	cmpq	%r14, %rax
	cmovb	%r14, %rax
	addq	%rax, %r13
	jmp	.L709
	.p2align 4,,10
	.p2align 3
.L710:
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
	jmp	.L711
	.size	bz_workspace_2n, .-bz_workspace_2n
	.p2align 4
	.globl	kru_mp52_mul
	.type	kru_mp52_mul, @function
kru_mp52_mul:
	endbr64
	testq	%rcx, %rcx
	jne	.L790
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L790:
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
	jne	.L747
	testq	%rax, %rax
	jne	.L752
	cmpq	$32, %rbx
	ja	.L747
.L752:
	leaq	0(,%rbx,8), %rdx
	testq	%r12, %r12
	je	.L747
	movq	%r12, %rsi
	addq	%rdx, %rsi
	jc	.L747
	testq	%r13, %r13
	je	.L747
	addq	%r13, %rdx
	jc	.L747
	movq	%rbx, %rcx
	salq	$4, %rcx
	testq	%rbp, %rbp
	je	.L747
	addq	%rbp, %rcx
	jc	.L747
	cmpq	%rsi, %rbp
	jnb	.L753
	cmpq	%rcx, %r12
	jb	.L751
.L753:
	cmpq	%rdx, %rbp
	jnb	.L754
	cmpq	%rcx, %r13
	jb	.L751
.L754:
	testq	%rax, %rax
	je	.L725
	cmpq	%rax, %r15
	jb	.L746
	salq	$3, %rax
	testq	%r14, %r14
	je	.L747
	addq	%r14, %rax
	jc	.L747
	cmpq	%rsi, %r14
	jnb	.L755
	cmpq	%rax, %r12
	jb	.L751
.L755:
	cmpq	%rdx, %r14
	jnb	.L756
	cmpq	%rax, %r13
	jb	.L751
.L756:
	cmpq	%rcx, %r14
	jnb	.L725
	cmpq	%rax, %rbp
	jb	.L751
.L725:
	cmpq	$32, %rbx
	ja	.L731
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	kru_base140
.L714:
	xorl	%eax, %eax
.L792:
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
.L747:
	movl	$-1, %eax
.L713:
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
.L751:
	movl	$-2, %eax
	jmp	.L713
	.p2align 4,,10
	.p2align 3
.L731:
	cmpq	$511, %rbx
	jbe	.L732
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	kru_radix144
	testl	%eax, %eax
	jne	.L714
	cmpq	$4095, %rbx
	ja	.L791
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	toom3
	xorl	%eax, %eax
	jmp	.L792
	.p2align 4,,10
	.p2align 3
.L732:
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	cmpq	$256, %rbx
	jbe	.L793
	call	karatsuba_sum.part.0
	xorl	%eax, %eax
	jmp	.L792
	.p2align 4,,10
	.p2align 3
.L793:
	call	karatsuba_diff
	xorl	%eax, %eax
	jmp	.L792
.L791:
	movq	%r14, %r8
	movq	%rbx, %rcx
	movq	%rbp, %rdx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	mul4
	xorl	%eax, %eax
	jmp	.L792
.L746:
	movl	$-4, %eax
	jmp	.L713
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
	je	.L867
	movq	%rsi, %rax
	leal	1(%r12), %esi
	cmpl	$1, %esi
	jbe	.L876
	cmpl	$1, %r12d
	jne	.L867
.L876:
	leal	1(%rbp), %esi
	cmpl	$1, %esi
	jbe	.L877
	cmpl	$1, %ebp
	jne	.L867
.L877:
	cmpq	$-1, %rax
	je	.L857
	cmpq	$-1, %r8
	je	.L857
	cmpq	%r8, %rax
	movq	%r8, %r13
	cmovnb	%rax, %r13
	leaq	1(%r13), %r14
	cmpq	%r14, %r9
	jb	.L850
	movq	%rax, %rsi
	movl	$-1, %r15d
	shrq	$61, %rsi
	jne	.L794
	testq	%rdi, %rdi
	jne	.L878
	testq	%rax, %rax
	jne	.L794
.L878:
	leaq	0(,%rax,8), %rsi
	movl	$-1, %r15d
	addq	%rdi, %rsi
	movq	%rsi, -24(%rsp)
	jc	.L794
	movq	%r8, %rsi
	shrq	$61, %rsi
	jne	.L794
	testq	%r8, %r8
	je	.L879
	testq	%rdx, %rdx
	je	.L794
.L879:
	leaq	0(,%r8,8), %rsi
	addq	%rdx, %rsi
	movq	%rsi, -16(%rsp)
	jc	.L857
	movq	%r9, %rsi
	shrq	$61, %rsi
	jne	.L857
	testq	%rcx, %rcx
	je	.L857
	leaq	0(,%r9,8), %r11
	xorl	%esi, %esi
	movq	%rcx, %r10
	movl	$-1, %r15d
	addq	%rcx, %r11
	setc	%sil
	testq	%rsi, %rsi
	jne	.L794
	cmpq	$-5, %rbx
	ja	.L794
	leaq	4(%rbx), %r15
	movq	%r15, -32(%rsp)
	cmpq	%r11, %rdi
	jnb	.L880
	movq	-24(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L864
.L880:
	cmpq	%r11, %rdx
	jnb	.L881
	movq	-16(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L864
.L881:
	cmpq	%r11, %rbx
	jnb	.L882
	movq	-32(%rsp), %r15
	cmpq	%r15, %rcx
	jb	.L864
.L882:
	movq	-24(%rsp), %r11
	cmpq	%r11, %rbx
	jnb	.L883
	movq	-32(%rsp), %r15
	cmpq	%r15, %rdi
	jb	.L864
.L883:
	movq	-16(%rsp), %r11
	movq	-32(%rsp), %r15
	cmpq	%r11, %rbx
	setb	%r11b
	cmpq	%r15, %rdx
	setb	%r15b
	andb	%r15b, %r11b
	jne	.L864
	testq	%rax, %rax
	jne	.L810
	jmp	.L865
	.p2align 4,,10
	.p2align 3
.L812:
	subq	$1, %rax
	je	.L865
.L810:
	cmpq	$0, -8(%rdi,%rax,8)
	je	.L812
.L811:
	testq	%r8, %r8
	jne	.L813
	jmp	.L814
	.p2align 4,,10
	.p2align 3
.L815:
	subq	$1, %r8
	je	.L814
.L813:
	cmpq	$0, -8(%rdx,%r8,8)
	je	.L815
.L814:
	testl	%r12d, %r12d
	sete	%r15b
	cmpb	%r11b, %r15b
	jne	.L867
	testq	%r8, %r8
	sete	%r15b
	testl	%ebp, %ebp
	sete	%r11b
	cmpb	%r11b, %r15b
	jne	.L867
	cmpq	$1, %r9
	je	.L868
	movq	%r9, %r11
	pxor	%xmm0, %xmm0
	shrq	%r11
	salq	$4, %r11
	leaq	(%rcx,%r11), %r15
	andl	$16, %r11d
	je	.L817
	leaq	16(%rcx), %r10
	movups	%xmm0, (%rcx)
	cmpq	%r10, %r15
	je	.L932
	.p2align 4,,10
	.p2align 3
.L817:
	movups	%xmm0, (%r10)
	addq	$32, %r10
	movups	%xmm0, -16(%r10)
	cmpq	%r10, %r15
	jne	.L817
.L932:
	testb	$1, %r9b
	je	.L818
	andq	$-2, %r9
.L816:
	movq	$0, (%rcx,%r9,8)
.L818:
	movq	%r8, %r15
	orq	%rax, %r15
	je	.L869
	cmpl	%ebp, %r12d
	je	.L940
	xorl	%r13d, %r13d
	cmpq	%rax, %r8
	setb	%r13b
	cmpq	%r8, %rax
	sbbl	$0, %r13d
	testl	%r13d, %r13d
	jne	.L831
	leaq	-1(%rax), %r9
	testq	%rax, %rax
	je	.L869
	.p2align 4,,10
	.p2align 3
.L833:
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
	jne	.L833
	cmpl	$-1, %r13d
	je	.L941
.L835:
	testq	%r8, %r8
	jne	.L845
.L874:
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L842:
	movq	(%rdi,%rsi,8), %rdx
	subq	%r8, %rdx
	movq	%rdx, (%rcx,%rsi,8)
	cmpq	%r8, (%rdi,%rsi,8)
	setb	%r8b
	addq	$1, %rsi
	movzbl	%r8b, %r8d
	cmpq	%rax, %rsi
	jb	.L842
.L843:
	testl	%r13d, %r13d
	je	.L869
	cmpl	$1, %r13d
	je	.L819
.L844:
	movl	%ebp, %r12d
	xorl	%r15d, %r15d
	movl	%r12d, (%rbx)
.L794:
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
.L857:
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
.L869:
	xorl	%r12d, %r12d
.L819:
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
.L865:
	movl	$1, %r11d
	jmp	.L811
	.p2align 4,,10
	.p2align 3
.L831:
	cmpl	$-1, %r13d
	je	.L942
	movl	$1, %r13d
	testq	%r8, %r8
	je	.L874
.L845:
	cmpq	%r8, %rax
	movq	%r8, %r9
	cmovbe	%rax, %r9
	xorl	%r8d, %r8d
	.p2align 4,,10
	.p2align 3
.L840:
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
	jb	.L840
	cmpq	%rax, %rsi
	jb	.L842
	jmp	.L843
.L942:
	movq	%rdi, %r9
	movq	%rdx, %rdi
	movq	%r9, %rdx
	movq	%r8, %r9
	movq	%rax, %r8
	movq	%r9, %rax
	jmp	.L835
.L867:
	movl	$-5, %r15d
	jmp	.L794
	.p2align 4,,10
	.p2align 3
.L940:
	testq	%r13, %r13
	je	.L870
	testq	%rax, %rax
	je	.L871
	cmpq	%rax, %r13
	cmovbe	%r13, %rax
	xorl	%esi, %esi
	movq	%rax, %r9
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L826:
	movq	(%rdi,%rsi,8), %rbp
	xorl	%r11d, %r11d
	movq	%rbp, %r10
	cmpq	%r8, %rsi
	jnb	.L823
	addq	(%rdx,%rsi,8), %r10
	adcq	$0, %r11
	addq	%rax, %r10
	adcq	$0, %r11
	movq	%r10, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%r11, %rax
	cmpq	%r9, %rsi
	jb	.L826
.L825:
	movq	%rdx, %r10
	cmpq	%r13, %rsi
	jnb	.L821
	.p2align 4,,10
	.p2align 3
.L830:
	cmpq	%r8, %rsi
	jnb	.L827
	movq	(%r10,%rsi,8), %rdi
	xorl	%edx, %edx
	leaq	(%rdi,%rax), %r9
	addq	%rdi, %rax
	adcq	$0, %rdx
	movq	%r9, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%rdx, %rax
	cmpq	%r13, %rsi
	jb	.L830
.L821:
	movq	%rax, -8(%rcx,%r14,8)
	jmp	.L819
	.p2align 4,,10
	.p2align 3
.L823:
	addq	%rax, %rbp
	addq	%rax, %r10
	adcq	$0, %r11
	movq	%rbp, (%rcx,%rsi,8)
	addq	$1, %rsi
	movq	%r11, %rax
	cmpq	%r9, %rsi
	jnb	.L825
	jmp	.L826
	.p2align 4,,10
	.p2align 3
.L827:
	movq	%rax, (%rcx,%rsi,8)
	addq	$1, %rsi
	xorl	%eax, %eax
	cmpq	%r13, %rsi
	jb	.L830
	jmp	.L821
	.p2align 4,,10
	.p2align 3
.L868:
	xorl	%r9d, %r9d
	jmp	.L816
.L941:
	testq	%r8, %r8
	je	.L844
	movq	%rdi, %r9
	movq	%rdx, %rdi
	movq	%r9, %rdx
	movq	%r8, %r9
	movq	%rax, %r8
	movq	%r9, %rax
	jmp	.L845
.L871:
	xorl	%esi, %esi
	movq	%rdx, %r10
	jmp	.L830
.L864:
	movl	$-2, %r15d
	jmp	.L794
.L870:
	xorl	%eax, %eax
	jmp	.L821
.L850:
	movl	$-4, %r15d
	jmp	.L794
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
	je	.L993
	movq	%rsi, %r10
	movq	%rcx, %rsi
	leal	1(%r12), %ecx
	cmpl	$1, %ecx
	jbe	.L999
	cmpl	$1, %r12d
	jne	.L993
.L999:
	leal	1(%r13), %ecx
	cmpl	$1, %ecx
	jbe	.L1000
	cmpl	$1, %r13d
	jne	.L993
.L1000:
	cmpq	%rax, %r10
	jne	.L975
	testq	%r10, %r10
	js	.L975
	leaq	(%r10,%r10), %rbx
	cmpq	%rbx, %rdx
	jb	.L976
	movq	%rdx, %r15
	movl	$-1, %ecx
	shrq	$61, %r15
	jne	.L943
	testq	%r14, %r14
	jne	.L1001
	testq	%rdx, %rdx
	jne	.L943
.L1001:
	salq	$3, %rdx
	movl	$-1, %ecx
	addq	%r14, %rdx
	movq	%rdx, (%rsp)
	jc	.L943
	movq	%r10, %rdx
	shrq	$61, %rdx
	jne	.L943
	testq	%r10, %r10
	je	.L1002
	testq	%rdi, %rdi
	je	.L943
.L1002:
	leaq	0(,%r10,8), %rdx
	addq	%rdi, %rdx
	movq	%rdx, 8(%rsp)
	jc	.L975
	testq	%rax, %rax
	je	.L1003
	movl	$-1, %ecx
	testq	%rsi, %rsi
	je	.L943
.L1003:
	leaq	0(,%rax,8), %rdx
	movl	$-1, %ecx
	addq	%rsi, %rdx
	movq	%rdx, 16(%rsp)
	jc	.L943
	movq	%r9, %rdx
	shrq	$61, %rdx
	jne	.L943
	testq	%r9, %r9
	setne	%dl
	testq	%r8, %r8
	sete	%r11b
	andb	%r11b, %dl
	jne	.L943
	leaq	0(,%r9,8), %r11
	addq	%r8, %r11
	movq	%r11, 24(%rsp)
	jc	.L943
	cmpq	$-5, %rbp
	ja	.L943
	leaq	4(%rbp), %rcx
	movq	%r10, %r11
	testq	%r10, %r10
	jne	.L958
	jmp	.L990
	.p2align 4,,10
	.p2align 3
.L960:
	subq	$1, %r11
	je	.L990
.L958:
	cmpq	$0, -8(%rdi,%r11,8)
	je	.L960
	xorl	%r15d, %r15d
.L959:
	testl	%r12d, %r12d
	sete	%r11b
	cmpb	%r15b, %r11b
	jne	.L993
	testq	%rax, %rax
	jne	.L961
	jmp	.L992
	.p2align 4,,10
	.p2align 3
.L963:
	subq	$1, %rax
	je	.L992
.L961:
	cmpq	$0, -8(%rsi,%rax,8)
	je	.L963
.L962:
	testl	%r13d, %r13d
	sete	%al
	cmpb	%dl, %al
	jne	.L993
	movq	(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L1004
	cmpq	%rcx, %r14
	jb	.L997
.L1004:
	movq	8(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L1005
	cmpq	%rcx, %rdi
	jb	.L997
.L1005:
	movq	16(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L1006
	cmpq	%rcx, %rsi
	jb	.L997
.L1006:
	movq	24(%rsp), %rax
	cmpq	%rax, %rbp
	jnb	.L1007
	cmpq	%rcx, %r8
	jb	.L997
.L1007:
	movq	%r10, %rcx
	movq	%r14, %rdx
	call	kru_mp52_mul@PLT
	movl	%eax, %ecx
	testl	%eax, %eax
	jne	.L943
	testq	%rbx, %rbx
	jne	.L968
	jmp	.L998
	.p2align 4,,10
	.p2align 3
.L970:
	subq	$1, %rbx
	je	.L998
.L968:
	cmpq	$0, -8(%r14,%rbx,8)
	je	.L970
	imull	%r13d, %r12d
.L969:
	movl	%r12d, 0(%rbp)
.L943:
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
.L990:
	movl	$1, %r15d
	jmp	.L959
	.p2align 4,,10
	.p2align 3
.L992:
	movl	$1, %edx
	jmp	.L962
	.p2align 4,,10
	.p2align 3
.L998:
	xorl	%r12d, %r12d
	jmp	.L969
.L993:
	movl	$-5, %ecx
	jmp	.L943
.L997:
	movl	$-2, %ecx
	jmp	.L943
.L976:
	movl	$-4, %ecx
	jmp	.L943
.L975:
	movl	$-1, %ecx
	jmp	.L943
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
	je	.L1130
	testq	%r8, %r8
	je	.L1130
	movq	%rdi, %r11
	testq	%rdi, %rdi
	je	.L1115
	movq	%rdi, %r10
	addq	%rbx, %r10
	jc	.L1115
	movq	%rcx, %rax
	movq	%rcx, %r13
	shrq	$61, %rax
	jne	.L1115
	movq	%rdx, %rbp
	testq	%rcx, %rcx
	je	.L1135
	movl	$-1, %eax
	testq	%rdx, %rdx
	je	.L1046
.L1135:
	leaq	0(,%r13,8), %rdx
	addq	%rbp, %rdx
	jc	.L1115
	movq	%rsi, %rax
	shrq	$61, %rax
	jne	.L1115
	testq	%rsi, %rsi
	je	.L1136
	movl	$-1, %eax
	testq	%r9, %r9
	je	.L1046
.L1136:
	leaq	0(,%rsi,8), %rax
	xorl	%edi, %edi
	addq	%r9, %rax
	setc	%dil
	testq	%rdi, %rdi
	jne	.L1115
	cmpq	$-5, %r8
	ja	.L1115
	leaq	4(%r8), %rcx
	cmpq	%r13, %rsi
	jb	.L1056
	cmpq	%rdx, %r11
	jnb	.L1137
	cmpq	%r10, %rbp
	jb	.L1121
.L1137:
	cmpq	%rax, %r11
	jnb	.L1138
	cmpq	%r10, %r9
	jb	.L1121
.L1138:
	cmpq	%rax, %rbp
	jnb	.L1139
	cmpq	%rdx, %r9
	jb	.L1121
.L1139:
	cmpq	%rdx, %r8
	jnb	.L1140
	cmpq	%rcx, %rbp
	jb	.L1121
.L1140:
	cmpq	%rax, %r8
	jnb	.L1141
	cmpq	%rcx, %r9
	jb	.L1121
.L1141:
	cmpq	%r10, %r8
	jnb	.L1142
	cmpq	%rcx, %r11
	jb	.L1121
.L1142:
	movzbl	(%r11), %eax
	leal	-43(%rax), %edx
	andl	$253, %edx
	jne	.L1122
	xorl	%r14d, %r14d
	cmpb	$45, %al
	setne	%r14b
	leal	-1(%r14,%r14), %r14d
	cmpq	$1, %rbx
	je	.L1130
	movl	$1, %r12d
.L1063:
	leaq	1(%r12), %rax
	xorl	%r10d, %r10d
	xorl	%esi, %esi
	jmp	.L1066
	.p2align 4,,10
	.p2align 3
.L1228:
	cmpb	$95, %dl
	jne	.L1130
	testl	%r10d, %r10d
	je	.L1130
	cmpq	%rbx, %rax
	jnb	.L1130
	movzbl	(%r11,%rax), %ecx
	leal	-48(%rcx), %edx
	cmpb	$9, %dl
	ja	.L1130
	xorl	%r10d, %r10d
	leaq	1(%rax), %rdx
	cmpq	%rax, %rbx
	je	.L1227
.L1129:
	movq	%rdx, %rax
.L1066:
	movzbl	-1(%r11,%rax), %edx
	leal	-48(%rdx), %ecx
	cmpb	$9, %cl
	ja	.L1228
	movl	$1, %r10d
	movl	$1, %esi
	leaq	1(%rax), %rdx
	cmpq	%rax, %rbx
	jne	.L1129
.L1227:
	testl	%esi, %esi
	je	.L1130
	testq	%r13, %r13
	je	.L1072
	cmpq	$1, %r13
	je	.L1131
	movq	%r13, %rdx
	movq	%r9, %rax
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%r9,%rdx), %rcx
	andl	$16, %edx
	je	.L1070
	leaq	16(%r9), %rax
	movups	%xmm0, (%r9)
	cmpq	%rcx, %rax
	je	.L1217
	.p2align 4,,10
	.p2align 3
.L1070:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rcx, %rax
	jne	.L1070
.L1217:
	testb	$1, %r13b
	je	.L1072
	movq	%r13, %rax
	andq	$-2, %rax
.L1069:
	movq	$0, (%r9,%rax,8)
.L1072:
	movl	%r14d, -20(%rsp)
	xorl	%esi, %esi
	movq	%rbp, %r15
	movq	%r8, %r14
	movq	%rdi, -16(%rsp)
	cmpq	%rbx, %r12
	jnb	.L1229
	.p2align 4,,10
	.p2align 3
.L1134:
	xorl	%r8d, %r8d
	movq	%r12, %r10
	xorl	%edx, %edx
	movl	$1, %ecx
	.p2align 4,,10
	.p2align 3
.L1075:
	addq	$1, %r10
	movzbl	-1(%r11,%r10), %eax
	cmpb	$95, %al
	je	.L1074
	subl	$48, %eax
	leaq	(%r8,%r8,4), %rdi
	leaq	(%rcx,%rcx,4), %rcx
	addl	$1, %edx
	cltq
	addq	%rcx, %rcx
	leaq	(%rax,%rdi,2), %r8
.L1074:
	cmpq	%rbx, %r10
	jnb	.L1077
	cmpl	$18, %edx
	jbe	.L1075
.L1077:
	testq	%rsi, %rsi
	je	.L1230
.L1078:
	leaq	(%r9,%rsi,8), %rbp
	movq	%r9, %rdi
	.p2align 4,,10
	.p2align 3
.L1081:
	movq	%rcx, %rax
	mulq	(%rdi)
	addq	%r8, %rax
	adcq	$0, %rdx
	movq	%rax, (%rdi)
	addq	$8, %rdi
	movq	%rdx, %r8
	cmpq	%rdi, %rbp
	jne	.L1081
	testq	%rdx, %rdx
	je	.L1087
.L1083:
	cmpq	%r13, %rsi
	jnb	.L1056
	movq	%r8, (%r9,%rsi,8)
	addq	$1, %rsi
	jmp	.L1087
	.p2align 4,,10
	.p2align 3
.L1089:
	subq	$1, %rsi
	je	.L1088
.L1087:
	cmpq	$0, -8(%r9,%rsi,8)
	je	.L1089
	cmpq	%rbx, %r10
	jnb	.L1090
.L1233:
	cmpq	%rbx, %r12
	jnb	.L1231
	movq	%r10, %r12
	cmpq	%rbx, %r12
	jb	.L1134
.L1229:
	testq	%rsi, %rsi
	je	.L1232
	movq	%r12, %r10
	xorl	%r8d, %r8d
	movl	$1, %ecx
	jmp	.L1078
	.p2align 4,,10
	.p2align 3
.L1115:
	movl	$-1, %eax
.L1046:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1130:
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
.L1122:
	xorl	%r12d, %r12d
	movl	$1, %r14d
	jmp	.L1063
.L1230:
	testq	%r8, %r8
	jne	.L1083
	.p2align 4,,10
	.p2align 3
.L1088:
	xorl	%esi, %esi
	cmpq	%rbx, %r10
	jb	.L1233
.L1090:
	movq	%r14, %r8
	movq	-16(%rsp), %rdi
	movl	-20(%rsp), %r14d
	movq	%r15, %rbp
	testq	%r13, %r13
	je	.L1101
.L1096:
	leaq	-1(%r13), %rax
	cmpq	$2, %rax
	jbe	.L1103
	leaq	8(%r9), %rax
	cmpq	%rax, %rbp
	jne	.L1234
	.p2align 4,,10
	.p2align 3
.L1103:
	movq	(%r9,%rdi,8), %rax
	movq	%rax, 0(%rbp,%rdi,8)
	addq	$1, %rdi
	cmpq	%rdi, %r13
	jne	.L1103
	.p2align 4,,10
	.p2align 3
.L1101:
	testq	%rsi, %rsi
	jne	.L1097
.L1105:
	xorl	%r14d, %r14d
.L1097:
	movl	%r14d, (%r8)
	xorl	%eax, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1056:
	movl	$-4, %eax
	jmp	.L1046
.L1234:
	movq	%r13, %rax
	shrq	%rax
	salq	$4, %rax
	.p2align 4,,10
	.p2align 3
.L1099:
	movdqu	(%r9,%rdi), %xmm1
	movups	%xmm1, 0(%rbp,%rdi)
	addq	$16, %rdi
	cmpq	%rdi, %rax
	jne	.L1099
	movq	%r13, %rax
	andq	$-2, %rax
	andl	$1, %r13d
	je	.L1101
	movq	(%r9,%rax,8), %rdx
	movq	%rdx, 0(%rbp,%rax,8)
	jmp	.L1101
.L1121:
	movl	$-2, %eax
	jmp	.L1046
.L1232:
	movq	%r14, %r8
	movq	-16(%rsp), %rdi
	movl	-20(%rsp), %r14d
	movq	%r15, %rbp
	testq	%r13, %r13
	jne	.L1096
	jmp	.L1105
.L1131:
	xorl	%eax, %eax
	jmp	.L1069
.L1231:
	testq	%rsi, %rsi
	je	.L1091
.L1094:
	leaq	(%r9,%rsi,8), %rdx
	movq	%r9, %rax
	testb	$1, %sil
	je	.L1092
	leaq	8(%r9), %rax
	cmpq	%rax, %rdx
	je	.L1093
	.p2align 4,,10
	.p2align 3
.L1092:
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L1092
	.p2align 4,,10
	.p2align 3
.L1093:
	cmpq	$0, -8(%r9,%rsi,8)
	jne	.L1094
	subq	$1, %rsi
	jne	.L1093
.L1091:
.L1215:
	jmp	.L1215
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
	je	.L1321
	movq	%rcx, %rbx
	leal	1(%r15), %ecx
	movq	%r8, %rax
	cmpl	$1, %ecx
	jbe	.L1322
	cmpl	$1, %r15d
	jne	.L1321
.L1322:
	cmpq	%rdi, %rdx
	jb	.L1238
	movq	%rdi, %rcx
	shrq	$61, %rcx
	jne	.L1240
	testq	%rdi, %rdi
	je	.L1323
	testq	%r11, %r11
	je	.L1240
.L1323:
	leaq	0(,%rdi,8), %rcx
	addq	%r11, %rcx
	jc	.L1240
	testq	%rax, %rax
	je	.L1324
	testq	%rbx, %rbx
	je	.L1240
.L1324:
	movq	%rbx, %r8
	addq	%rax, %r8
	jc	.L1240
	movq	%rdx, %r15
	shrq	$61, %r15
	jne	.L1240
	testq	%rdx, %rdx
	je	.L1325
	testq	%rsi, %rsi
	je	.L1240
.L1325:
	salq	$3, %rdx
	addq	%rsi, %rdx
	jc	.L1240
	cmpq	$-9, %r9
	ja	.L1240
	leaq	8(%r9), %r10
	cmpq	%r8, %r11
	jnb	.L1326
	cmpq	%rcx, %rbx
	jb	.L1308
.L1326:
	cmpq	%rdx, %r11
	jnb	.L1327
	cmpq	%rcx, %rsi
	jb	.L1308
.L1327:
	cmpq	%rdx, %rbx
	jnb	.L1328
	cmpq	%r8, %rsi
	jb	.L1308
.L1328:
	cmpq	%r8, %r9
	jnb	.L1329
	cmpq	%r10, %rbx
	jb	.L1308
.L1329:
	cmpq	%rdx, %r9
	jnb	.L1330
	cmpq	%r10, %rsi
	jb	.L1308
.L1330:
	cmpq	%rcx, %r9
	jnb	.L1331
	cmpq	%r10, %r11
	jb	.L1308
.L1331:
	testq	%rdi, %rdi
	jne	.L1256
	jmp	.L1258
	.p2align 4,,10
	.p2align 3
.L1259:
	subq	$1, %rdi
	je	.L1258
.L1256:
	cmpq	$0, -8(%r11,%rdi,8)
	je	.L1259
	movl	-28(%rsp), %ecx
	testl	%ecx, %ecx
	je	.L1321
	leaq	-1(%rdi), %rcx
	cmpq	$2, %rcx
	jbe	.L1311
	leaq	8(%r11), %r8
	xorl	%edx, %edx
	cmpq	%r8, %rsi
	jne	.L1397
	.p2align 4,,10
	.p2align 3
.L1266:
	movq	(%r11,%rdx,8), %r8
	movq	%r8, (%rsi,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, %rdi
	jne	.L1266
	.p2align 4,,10
	.p2align 3
.L1267:
	xorl	%ebp, %ebp
	movq	%rdi, %r13
	leaq	-1(%rdi), %r10
	movq	%rax, %r15
	movabsq	$-8446744073709551616, %r14
	.p2align 4,,10
	.p2align 3
.L1268:
	movq	%r10, %r8
	xorl	%r12d, %r12d
	.p2align 4,,10
	.p2align 3
.L1269:
	movq	(%rsi,%r8,8), %rax
	movq	%r12, %rdx
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R145/runtime/bigint53/kru_bigint53.c" 1
	divq %r14
# 0 "" 2
#NO_APP
	movq	%rax, (%rsi,%r8,8)
	movq	%rdx, %r12
	subq	$1, %r8
	jnb	.L1269
	leaq	1(%rbp), %r8
	jmp	.L1270
	.p2align 4,,10
	.p2align 3
.L1272:
	movq	%r10, %r13
	testq	%r10, %r10
	je	.L1271
	subq	$1, %r10
.L1270:
	cmpq	$0, -8(%rsi,%r13,8)
	je	.L1272
	movq	%r8, %rbp
	jmp	.L1268
	.p2align 4,,10
	.p2align 3
.L1240:
	movl	$-1, %eax
.L1235:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L1271:
	movabsq	$970881267037344820, %r10
	movq	%r15, %rax
	cmpq	%r8, %r10
	jb	.L1240
	leaq	(%r8,%r8,8), %r10
	leaq	(%r8,%r10,2), %r14
	cmpq	$9, %rdx
	jbe	.L1313
	movq	%r12, %rdx
	movl	$1, %r13d
	movq	%rax, %r12
	movabsq	$-3689348814741910323, %r15
	.p2align 4,,10
	.p2align 3
.L1274:
	movq	%rdx, %rax
	movq	%rdx, %r10
	addl	$1, %r13d
	mulq	%r15
	shrq	$3, %rdx
	cmpq	$99, %r10
	ja	.L1274
	movq	%r12, %rax
.L1273:
	addq	%r13, %r14
	xorl	%r12d, %r12d
	cmpl	$-1, -28(%rsp)
	sete	%r12b
	leaq	-19(%r14,%r12), %r12
	cmpq	%r12, %rax
	jb	.L1238
	cmpq	$2, %rcx
	jbe	.L1314
	leaq	8(%r11), %r10
	xorl	%edx, %edx
	cmpq	%r10, %rsi
	jne	.L1398
	.p2align 4,,10
	.p2align 3
.L1281:
	movq	(%r11,%rdx,8), %r10
	movq	%r10, (%rsi,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, %rdi
	jne	.L1281
	.p2align 4,,10
	.p2align 3
.L1282:
	movabsq	$-8446744073709551616, %r11
	xorl	%r10d, %r10d
	movq	%r12, %r14
	movabsq	$-3689348814741910323, %r13
	testq	%r8, %r8
	je	.L1284
	xorl	%r8d, %r8d
	movq	%r12, -24(%rsp)
	movq	%rax, -16(%rsp)
	movq	%r8, %rdx
	testq	%rdi, %rdi
	je	.L1294
	.p2align 4,,10
	.p2align 3
.L1285:
	movq	(%rsi,%rcx,8), %rax
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R145/runtime/bigint53/kru_bigint53.c" 1
	divq %r11
# 0 "" 2
#NO_APP
	movq	%rax, (%rsi,%rcx,8)
	subq	$1, %rcx
	jnb	.L1285
	movq	%rdx, %r8
	cmpq	%rbp, %r10
	je	.L1399
.L1288:
	movq	%r10, %r15
	movl	$19, %r12d
.L1291:
	subq	$1, %r14
	xorl	%ecx, %ecx
	leaq	(%rbx,%r14), %r10
	.p2align 4,,10
	.p2align 3
.L1293:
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
	jb	.L1293
	leal	-1(%r12), %eax
	subq	%rax, %r14
	testq	%rdi, %rdi
	jne	.L1295
	jmp	.L1400
	.p2align 4,,10
	.p2align 3
.L1297:
	subq	$1, %rdi
	je	.L1296
.L1295:
	cmpq	$0, -8(%rsi,%rdi,8)
	je	.L1297
.L1296:
	leaq	1(%r15), %r10
	cmpq	%rbp, %r15
	je	.L1392
	xorl	%r8d, %r8d
	leaq	-1(%rdi), %rcx
	movq	%r8, %rdx
	testq	%rdi, %rdi
	jne	.L1285
.L1294:
	cmpq	%r10, %rbp
	je	.L1317
	xorl	%edi, %edi
	xorl	%r8d, %r8d
	jmp	.L1288
	.p2align 4,,10
	.p2align 3
.L1399:
	cmpq	$9, %rdx
	jbe	.L1318
	movl	$1, %r12d
	.p2align 4,,10
	.p2align 3
.L1289:
	movq	%rdx, %rax
	movq	%rdx, %rcx
	addl	$1, %r12d
	mulq	%r13
	shrq	$3, %rdx
	cmpq	$99, %rcx
	ja	.L1289
	movq	%r10, %r15
	testl	%r12d, %r12d
	jne	.L1291
	jmp	.L1295
	.p2align 4,,10
	.p2align 3
.L1258:
	movl	-28(%rsp), %edx
	testl	%edx, %edx
	jne	.L1321
	testq	%rax, %rax
	je	.L1238
	movb	$48, (%rbx)
	cmpq	$1, %rax
	je	.L1262
	movb	$0, 1(%rbx)
.L1262:
	movl	$1, %r12d
.L1300:
	popq	%rbx
	xorl	%eax, %eax
	popq	%rbp
	movq	%r12, (%r9)
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1400:
	leaq	1(%r15), %r10
	cmpq	%r15, %rbp
	jne	.L1294
	.p2align 4,,10
	.p2align 3
.L1392:
	movq	-24(%rsp), %r12
	movq	-16(%rsp), %rax
.L1284:
	cmpl	$-1, -28(%rsp)
	jne	.L1298
	movb	$45, -1(%rbx,%r14)
.L1298:
	cmpq	%rax, %r12
	jnb	.L1300
	movb	$0, (%rbx,%r12)
	jmp	.L1300
.L1397:
	movq	%rdi, %r8
	shrq	%r8
	salq	$4, %r8
	.p2align 4,,10
	.p2align 3
.L1264:
	movdqu	(%r11,%rdx), %xmm0
	movups	%xmm0, (%rsi,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %r8
	jne	.L1264
	movq	%rdi, %rdx
	andq	$-2, %rdx
	testb	$1, %dil
	je	.L1267
	movq	(%r11,%rdx,8), %r8
	movq	%r8, (%rsi,%rdx,8)
	jmp	.L1267
.L1398:
	movq	%rdi, %r10
	shrq	%r10
	salq	$4, %r10
	.p2align 4,,10
	.p2align 3
.L1279:
	movdqu	(%r11,%rdx), %xmm1
	movups	%xmm1, (%rsi,%rdx)
	addq	$16, %rdx
	cmpq	%r10, %rdx
	jne	.L1279
	movq	%rdi, %rdx
	andq	$-2, %rdx
	testb	$1, %dil
	je	.L1282
	movq	(%r11,%rdx,8), %r10
	movq	%r10, (%rsi,%rdx,8)
	jmp	.L1282
.L1311:
	xorl	%edx, %edx
	jmp	.L1266
.L1314:
	xorl	%edx, %edx
	jmp	.L1281
.L1317:
	movq	%rbp, %r15
	xorl	%edi, %edi
	xorl	%r8d, %r8d
.L1287:
	movl	$1, %r12d
	jmp	.L1291
.L1308:
	movl	$-2, %eax
	jmp	.L1235
.L1321:
	movl	$-5, %eax
	jmp	.L1235
.L1238:
	movl	$-4, %eax
	jmp	.L1235
.L1318:
	movq	%rbp, %r15
	jmp	.L1287
.L1313:
	movl	$1, %r13d
	jmp	.L1273
	.size	kru_big53_format, .-kru_big53_format
	.p2align 4
	.globl	kru_big53_fast_div_scratch_limbs
	.type	kru_big53_fast_div_scratch_limbs, @function
kru_big53_fast_div_scratch_limbs:
	endbr64
	cmpq	$127, %rsi
	jbe	.L1418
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
	jnb	.L1402
.L1409:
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
.L1421:
	testq	%rcx, %rcx
	js	.L1408
	addq	%rcx, %rcx
.L1402:
	xorl	%edx, %edx
	movq	%rbx, %rax
	leaq	-1(%rbp), %rsi
	divq	%rcx
	cmpq	$1, %rdx
	sbbq	$-1, %rax
	cmpq	$32, %rax
	ja	.L1405
	mulq	%rcx
	jo	.L1408
	cmpq	%rax, %rsi
	jb	.L1405
	leaq	-1(%rax), %rsi
	movq	%rax, %rbp
.L1405:
	cmpq	%rbx, %rcx
	jb	.L1421
.L1408:
	movabsq	$576460752303423486, %rax
	cmpq	%rsi, %rax
	jb	.L1409
	leaq	0(%rbp,%rbp,4), %r13
	cmpq	$32, %rbp
	ja	.L1410
	addq	$1, %r13
	movq	%r13, %rax
.L1411:
	addq	%rax, %r13
	leaq	-1(%rbx), %rax
	subq	%rbp, %rax
	subq	%r13, %rax
	cmpq	%r12, %rax
	jb	.L1409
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
.L1418:
	xorl	%eax, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L1410:
	movq	%rbp, %r14
	shrq	%r14
	cmpq	$65, %rbp
	ja	.L1412
	leaq	1(%r14,%r14,4), %r15
.L1413:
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
	jb	.L1409
	addq	$1, %r13
	jmp	.L1411
.L1412:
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
	jmp	.L1413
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
	je	.L1531
	movq	$-2, %rax
	movq	%rdi, %r13
	movq	%rsi, %rdi
	subq	%rsi, %rax
	cmpq	%rcx, %rax
	jb	.L1531
	movl	512(%rsp), %eax
	movq	%rdx, %rbp
	leaq	1(%rsi,%rcx), %rdx
	xorl	$1, %eax
	andl	$1, %eax
	movb	%al, 56(%rsp)
	cmpq	%rsi, %r9
	jnb	.L1426
	testb	%al, %al
	jne	.L1459
.L1426:
	testq	%r9, %r9
	sete	%al
	testb	%al, 512(%rsp)
	jne	.L1459
	cmpq	%rcx, %r15
	jb	.L1459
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
.L1428:
	cmpq	%rdx, 504(%rsp)
	jnb	.L1712
	cmpb	$0, 56(%rsp)
	jne	.L1459
.L1712:
	movabsq	$2305843009213693951, %rax
	cmpq	%rdi, %rax
	jb	.L1531
	testq	%rdi, %rdi
	je	.L1713
	testq	%r13, %r13
	je	.L1531
.L1713:
	leaq	0(,%rdi,8), %rsi
	addq	%r13, %rsi
	jc	.L1531
	movabsq	$2305843009213693951, %rax
	cmpq	%rcx, %rax
	jb	.L1531
	testq	%rcx, %rcx
	je	.L1714
	testq	%rbp, %rbp
	je	.L1531
.L1714:
	leaq	0(,%rcx,8), %rax
	movq	%rax, %r8
	movq	%rax, 48(%rsp)
	addq	%rbp, %r8
	jc	.L1531
	cmpb	$0, 112(%rsp)
	jne	.L1531
	movq	120(%rsp), %rax
	addq	%r9, %rax
	jc	.L1531
	movabsq	$2305843009213693951, %r11
	movq	(%rsp), %rax
	orq	%r15, %rax
	cmpq	%rax, %r11
	jb	.L1531
	testq	%r15, %r15
	je	.L1715
	testq	%rbx, %rbx
	je	.L1531
.L1715:
	leaq	0(,%r15,8), %rax
	movq	%rbx, 152(%rsp)
	addq	%rbx, %rax
	jc	.L1531
	movabsq	$2305843009213693951, %r11
	cmpq	504(%rsp), %r11
	jb	.L1531
	cmpb	$0, 96(%rsp)
	jne	.L1531
	xorl	%r10d, %r10d
	movq	128(%rsp), %r11
	addq	496(%rsp), %r11
	setc	%r10b
	movq	%r10, %r11
	movq	%r11, 136(%rsp)
	testq	%r11, %r11
	jne	.L1531
	movq	24(%rsp), %r11
	cmpq	%r11, %r13
	jnb	.L1716
	cmpq	%rsi, %r9
	jb	.L1681
.L1716:
	movq	24(%rsp), %r11
	cmpq	%r11, %rbp
	jnb	.L1717
	cmpq	%r8, %r9
	jb	.L1681
.L1717:
	cmpq	%rax, %r13
	jnb	.L1718
	cmpq	%rsi, %rbx
	jb	.L1681
.L1718:
	cmpq	%rax, %rbp
	jnb	.L1719
	cmpq	%r8, %rbx
	jb	.L1681
.L1719:
	movq	16(%rsp), %r11
	cmpq	%r11, %r13
	jnb	.L1720
	cmpq	%rsi, 496(%rsp)
	jb	.L1681
.L1720:
	movq	16(%rsp), %rsi
	cmpq	%rsi, %rbp
	jnb	.L1721
	cmpq	%r8, 496(%rsp)
	jb	.L1681
.L1721:
	cmpq	%rax, %r9
	jnb	.L1722
	movq	24(%rsp), %rsi
	cmpq	%rsi, %rbx
	jb	.L1681
.L1722:
	cmpb	$0, 80(%rsp)
	jne	.L1681
	movq	16(%rsp), %rsi
	cmpq	%rsi, %rbx
	jnb	.L1723
	cmpq	%rax, 496(%rsp)
	jb	.L1681
.L1723:
	movq	%rdi, %r12
	testq	%rdi, %rdi
	jne	.L1452
	jmp	.L1453
	.p2align 4,,10
	.p2align 3
.L1454:
	subq	$1, %r12
	je	.L1453
.L1452:
	cmpq	$0, -8(%r13,%r12,8)
	je	.L1454
.L1453:
	testq	%rcx, %rcx
	je	.L1684
	movq	48(%rsp), %rax
	movq	%rcx, %r8
	leaq	-8(%rax), %r14
	jmp	.L1455
	.p2align 4,,10
	.p2align 3
.L1456:
	subq	$8, %r14
	subq	$1, %r8
	je	.L1684
.L1455:
	movq	0(%rbp,%r14), %rax
	testq	%rax, %rax
	je	.L1456
	leaq	0(,%r8,8), %rsi
	movq	%rsi, 64(%rsp)
	movl	512(%rsp), %esi
	testl	%esi, %esi
	je	.L1457
	cmpq	%r8, %r12
	jnb	.L1458
	cmpq	$0, (%rsp)
	je	.L1459
.L1460:
	cmpq	$1, (%rsp)
	je	.L1687
.L2051:
	movq	32(%rsp), %rsi
	movq	%r9, %rax
	movq	%rsi, %rdx
	subq	%r9, %rdx
	andl	$16, %edx
	movq	%rsi, %rdx
	je	.L1484
	leaq	16(%r9), %rax
	movups	%xmm0, (%r9)
	cmpq	%rsi, %rax
	je	.L1996
	.p2align 4,,10
	.p2align 3
.L1484:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L1484
.L1996:
	cmpq	$0, 72(%rsp)
	je	.L1486
	movq	88(%rsp), %rax
.L1483:
	movq	$0, (%r9,%rax,8)
.L1486:
	testq	%r15, %r15
	je	.L1462
.L1461:
	cmpq	$1, %r15
	je	.L1688
	movq	%r15, %rdx
	movq	%rbx, %rax
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rbx,%rdx), %rsi
	andl	$16, %edx
	je	.L1491
	leaq	16(%rbx), %rax
	movups	%xmm0, (%rbx)
	cmpq	%rax, %rsi
	je	.L1995
	.p2align 4,,10
	.p2align 3
.L1491:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rsi
	jne	.L1491
.L1995:
	testb	$1, %r15b
	je	.L1462
	movq	%r15, %rax
	andq	$-2, %rax
.L1490:
	movq	$0, (%rbx,%rax,8)
.L1462:
	cmpq	%r8, %r12
	jb	.L1488
.L1466:
	xorl	%esi, %esi
	xorl	%edx, %edx
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
.L1489:
	movq	0(%rbp,%rsi,8), %rax
	testq	%rax, %rax
	je	.L1689
	testl	%r11d, %r11d
	jne	.L1502
	leaq	-1(%rax), %rdx
	testq	%rax, %rdx
	jne	.L1502
	rep bsfq	%rax, %rax
	movslq	%eax, %rdx
	leaq	1(%rsi), %rax
	cmpq	%rax, %r8
	je	.L1503
	cmpq	$0, 0(%rbp,%rax,8)
	je	.L2043
.L1502:
	cmpq	$31, %r8
	jbe	.L1522
	movq	0(%rbp), %rdx
	testq	%rdx, %rdx
	jne	.L2010
	addq	$8, %rbp
	xorl	%eax, %eax
	jmp	.L1525
	.p2align 4,,10
	.p2align 3
.L2045:
	cmpq	$0, 0(%rbp)
	leaq	8(%rbp), %rsi
	jne	.L2044
	movq	%rsi, %rbp
.L1525:
	movq	%rax, %r10
	addq	$1, %rax
	cmpq	%r8, %rax
	jne	.L2045
	leaq	8(%r13), %rsi
	cmpq	%rsi, %rbx
	jne	.L2046
	.p2align 4,,10
	.p2align 3
.L1529:
	movq	0(%r13,%rdx,8), %rsi
	movq	%rsi, (%rbx,%rdx,8)
	movq	%rdx, %rsi
	addq	$1, %rdx
	cmpq	%rsi, %r10
	jne	.L1529
	.p2align 4,,10
	.p2align 3
.L1530:
	movq	%rdi, %rsi
	leaq	0(,%rax,8), %rdx
	subq	%rax, %r15
	subq	%rax, %rcx
	subq	%rax, %rsi
	addq	%rdx, %rbx
	addq	%rdx, %r13
	cmpq	$-1, %rsi
	je	.L1531
	movq	$-2, %rdx
	subq	%rdi, %rdx
	addq	%rax, %rdx
	cmpq	%rcx, %rdx
	jb	.L1531
	leaq	1(%rsi,%rcx), %rdx
	cmpq	%rsi, (%rsp)
	jnb	.L1711
	cmpb	$0, 56(%rsp)
	jne	.L1459
.L1711:
	cmpq	%rcx, %r15
	jb	.L1459
	movq	%rsi, %rdi
	jmp	.L1428
	.p2align 4,,10
	.p2align 3
.L1531:
	movl	$-1, %eax
.L1422:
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
.L2043:
	movq	%rsi, %r10
	movl	$1, %r11d
.L1501:
	leaq	1(%rax), %rsi
	cmpq	%r8, %rsi
	jne	.L1489
	cmpl	$1, %r11d
	jne	.L1502
	movq	%r10, %rsi
.L1503:
	movq	%r12, %rcx
	subq	%rsi, %rcx
	je	.L1504
	testq	%rdx, %rdx
	jne	.L1505
	leaq	-1(%rcx), %rax
	cmpq	$2, %rax
	jbe	.L1506
	leaq	8(,%rsi,8), %rax
	movq	104(%rsp), %r9
	leaq	0(%r13,%rax), %rdi
	cmpq	%rdi, %r9
	jne	.L2047
.L1506:
	movq	104(%rsp), %r9
	leaq	0(%r13,%rsi,8), %r8
	xorl	%eax, %eax
.L1510:
	movq	(%r8,%rax,8), %rdi
	movq	%rdi, (%r9,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L1510
.L1511:
	testq	%rsi, %rsi
	je	.L1482
.L1504:
	leaq	-1(%rsi), %rax
	cmpq	$2, %rax
	jbe	.L2009
	leaq	8(%r13), %rax
	cmpq	%rax, %rbx
	jne	.L2048
.L2009:
	movq	136(%rsp), %rax
.L1520:
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jne	.L1520
.L1521:
	testq	%rdx, %rdx
	jne	.L1516
.L1482:
	xorl	%eax, %eax
	jmp	.L1422
	.p2align 4,,10
	.p2align 3
.L1689:
	movq	%rsi, %rax
	jmp	.L1501
	.p2align 4,,10
	.p2align 3
.L1458:
	leaq	1(%r12), %rsi
	movq	(%rsp), %r11
	subq	%r8, %rsi
	cmpq	%rsi, %r11
	jb	.L1459
	cmpq	%rdx, 504(%rsp)
	jb	.L2049
	.p2align 4,,10
	.p2align 3
.L1457:
	cmpq	%r8, %r12
	je	.L2050
	cmpq	$0, (%rsp)
	je	.L1486
	cmpq	$1, (%rsp)
	jne	.L2051
.L1687:
	xorl	%eax, %eax
	jmp	.L1483
	.p2align 4,,10
	.p2align 3
.L1684:
	movl	$-3, %eax
	jmp	.L1422
	.p2align 4,,10
	.p2align 3
.L2044:
	cmpq	$2, %r10
	jbe	.L1529
	leaq	8(%r13), %rsi
	cmpq	%rsi, %rbx
	je	.L1529
	.p2align 4,,10
	.p2align 3
.L2046:
	movq	%rax, %rsi
	shrq	%rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L1527:
	movdqu	0(%r13,%rdx), %xmm4
	movups	%xmm4, (%rbx,%rdx)
	addq	$16, %rdx
	cmpq	%rsi, %rdx
	jne	.L1527
	movq	%rax, %rdx
	andq	$-2, %rdx
	testb	$1, %al
	je	.L1530
	movq	0(%r13,%rdx,8), %rsi
	movq	%rsi, (%rbx,%rdx,8)
	jmp	.L1530
	.p2align 4,,10
	.p2align 3
.L2049:
	movq	%r8, %rdi
	movq	%r8, 16(%rsp)
	movq	%r11, %r9
	movq	144(%rsp), %r8
	cmpq	%rdi, %r12
	jne	.L1459
	testq	%rax, %rax
	jns	.L1459
.L1464:
	testq	%r9, %r9
	je	.L1473
	cmpq	$1, %r8
	je	.L1685
	movq	32(%rsp), %rax
	movq	104(%rsp), %rdi
	pxor	%xmm0, %xmm0
	subq	%rdi, %rax
	testb	$16, %al
	jne	.L1963
	movq	176(%rsp), %rax
.L1471:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 32(%rsp)
	jne	.L1471
.L1987:
	andl	$1, %r8d
	je	.L1473
.L1470:
	movq	104(%rsp), %rax
	movq	88(%rsp), %rdi
	movq	$0, (%rax,%rdi,8)
.L1473:
	cmpq	%r15, 16(%rsp)
	jnb	.L1469
	movq	16(%rsp), %rdi
	movq	%r15, %rax
	subq	%rdi, %rax
	cmpq	$1, %rax
	je	.L1686
	movq	64(%rsp), %rdi
	movq	%rax, %rcx
	pxor	%xmm0, %xmm0
	shrq	%rcx
	salq	$4, %rcx
	leaq	(%rbx,%rdi), %rdx
	leaq	(%rcx,%rdx), %rsi
	andl	$16, %ecx
	je	.L1477
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	cmpq	%rsi, %rdx
	je	.L1986
.L1477:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rsi, %rdx
	jne	.L1477
.L1986:
	testb	$1, %al
	je	.L1469
	movq	16(%rsp), %rdi
	andq	$-2, %rax
	addq	%rdi, %rax
.L1476:
	movq	$0, (%rbx,%rax,8)
.L1469:
	movq	64(%rsp), %rax
	movq	16(%rsp), %rcx
	subq	$8, %rax
	jmp	.L1475
.L1480:
	subq	$8, %rax
	subq	$1, %rcx
	je	.L1479
.L1475:
	movq	0(%r13,%rax), %rdx
	cmpq	0(%rbp,%rax), %rdx
	je	.L1480
	cmpq	%rdx, 0(%rbp,%rax)
	jb	.L1479
	movq	%rbx, %rdi
	movq	%r13, %rsi
	movq	%r12, %rcx
#APP
# 75 "/workspace/scratch/cba11bfbf5bc/Kru-R145/runtime/bigint53/kru_bigint53.c" 1
	rep movsq
# 0 "" 2
#NO_APP
	xorl	%eax, %eax
	jmp	.L1422
	.p2align 4,,10
	.p2align 3
.L1459:
	movl	$-4, %eax
	jmp	.L1422
.L1688:
	xorl	%eax, %eax
	jmp	.L1490
.L1681:
	movl	$-2, %eax
	jmp	.L1422
.L2050:
	testq	%rax, %rax
	js	.L1999
	cmpq	$0, (%rsp)
	jne	.L1460
	testq	%r15, %r15
	jne	.L1461
	jmp	.L1466
	.p2align 4,,10
	.p2align 3
.L1488:
	testq	%r12, %r12
	je	.L1482
	leaq	-1(%r12), %rax
	cmpq	$2, %rax
	jbe	.L2002
	leaq	8(%r13), %rax
	cmpq	%rax, %rbx
	jne	.L2052
.L2002:
	movq	136(%rsp), %rax
.L1499:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r12
	jne	.L1499
	xorl	%eax, %eax
	jmp	.L1422
	.p2align 4,,10
	.p2align 3
.L1522:
	movq	%r8, %rax
	movq	%r8, 16(%rsp)
	movq	(%rsp), %r9
	movq	144(%rsp), %r8
	cmpq	$1, %rax
	jne	.L1523
	movq	0(%rbp), %rcx
	movq	136(%rsp), %rdx
	movq	104(%rsp), %rsi
.L1533:
	movq	-8(%r13,%r12,8), %rax
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R145/runtime/bigint53/kru_bigint53.c" 1
	divq %rcx
# 0 "" 2
#NO_APP
	movq	%rax, -8(%rsi,%r12,8)
	subq	$1, %r12
	jne	.L1533
	movq	%rdx, (%rbx)
	xorl	%eax, %eax
	jmp	.L1422
.L2010:
	movq	%r8, 16(%rsp)
	movq	(%rsp), %r9
	movq	144(%rsp), %r8
.L1523:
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
	jb	.L1534
.L1550:
	movq	224(%rsp), %rax
	movq	48(%rsp), %rdi
	addq	496(%rsp), %rdi
	bsrq	(%rax), %rax
	xorq	$63, %rax
	movq	%rax, %r10
	movl	%eax, %r9d
	testl	%eax, %eax
	jne	.L1535
	movq	16(%rsp), %rsi
	leaq	-1(%rsi), %rcx
	cmpq	$2, %rcx
	jbe	.L1704
	leaq	8(%rbp), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, 496(%rsp)
	jne	.L2053
	movq	496(%rsp), %r8
.L1640:
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%r8,%rax,8)
	addq	$1, %rax
	cmpq	%rsi, %rax
	jne	.L1640
.L1641:
	cmpq	$3, %r12
	jbe	.L1706
	leaq	8(%r13), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, %rdi
	jne	.L2054
.L1645:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rdi,%rax,8)
	addq	$1, %rax
	cmpq	%r12, %rax
	jb	.L1645
.L1646:
	movq	16(%rsp), %rax
	movq	$0, (%rdi,%r12,8)
	subq	%rax, %r12
	movq	%r12, 56(%rsp)
	movq	%r12, %rdx
	jmp	.L1636
.L1535:
	movq	%rdi, (%rsp)
	movl	$64, %r8d
	movq	16(%rsp), %r11
	xorl	%edx, %edx
	movq	496(%rsp), %r15
	subl	%eax, %r8d
	xorl	%eax, %eax
.L1634:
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
	jne	.L1634
	movq	(%rsp), %rdi
	xorl	%edx, %edx
	xorl	%r11d, %r11d
.L1635:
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
	jb	.L1635
	movq	16(%rsp), %rax
	movq	%rsi, (%rdi,%r12,8)
	subq	%rax, %r12
	leaq	-1(%rax), %rcx
	movq	%r12, 56(%rsp)
	movq	%r12, %rdx
.L1636:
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
.L1656:
	movq	24(%rsp), %rax
	movq	72(%rsp), %rdi
	movq	(%rax), %rdx
	movq	(%rdi), %r8
	movq	-8(%rax), %rax
	cmpq	%rdx, %r8
	je	.L2055
#APP
# 40 "/workspace/scratch/cba11bfbf5bc/Kru-R145/runtime/bigint53/kru_bigint53.c" 1
	divq %r8
# 0 "" 2
#NO_APP
	xorl	%ebx, %ebx
	movq	%rax, %r10
	movq	%rdx, %rcx
	movq	%rax, %r14
	xorl	%r15d, %r15d
.L1648:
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
	jnc	.L1649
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
	jmp	.L1652
	.p2align 4,,10
	.p2align 3
.L1650:
	movq	(%rsp), %r12
	movq	8(%rsp), %r13
	movq	%rbp, %rax
	addq	%rsi, %r12
	adcq	%rdi, %r13
	mulq	%r10
	cmpq	%rax, %rsi
	sbbq	%rdx, %rdi
	jnc	.L2041
	movq	%r12, %rsi
	movq	%r13, %rdi
.L1652:
	subq	$1, %r10
	addq	%r8, %rcx
	adcq	%r9, %rbx
	xorl	%eax, %eax
	xorl	%r15d, %r15d
	cmpq	%rcx, %r11
	sbbq	%rbx, %rax
	movq	%r10, %r14
	jnc	.L1650
.L2041:
	movq	32(%rsp), %r12
	movq	496(%rsp), %r13
.L1649:
	movq	%r11, (%rsp)
	movq	16(%rsp), %rbp
	xorl	%ecx, %ecx
	xorl	%r8d, %r8d
	xorl	%ebx, %ebx
	movq	%r10, %r9
	.p2align 4,,10
	.p2align 3
.L1651:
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
	jne	.L1651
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
	jc	.L2056
.L1654:
	movq	56(%rsp), %rax
	movq	104(%rsp), %rdi
	subq	$8, %r12
	subq	$8, 24(%rsp)
	movq	%r10, (%rdi,%rax,8)
	subq	$1, %rax
	movq	%rax, 56(%rsp)
	cmpq	$-1, %rax
	jne	.L1656
	movq	96(%rsp), %r10
	movq	80(%rsp), %rdi
	movl	88(%rsp), %r9d
	movq	480(%rsp), %rbx
	movq	112(%rsp), %rcx
	testl	%r10d, %r10d
	je	.L1657
	movl	$64, %esi
	subl	%r10d, %esi
	cmpq	$1, %rcx
	jbe	.L2024
	movq	496(%rsp), %rax
	movq	48(%rsp), %rcx
	leaq	8(%rax,%rcx), %rdx
	movq	%rbx, %rax
	subq	%rdx, %rax
	cmpq	$8, %rax
	ja	.L2057
.L2024:
	movq	136(%rsp), %rax
	movq	16(%rsp), %r10
.L1662:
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
	jne	.L1662
	xorl	%eax, %eax
	jmp	.L1422
	.p2align 4,,10
	.p2align 3
.L1505:
	movq	104(%rsp), %rdi
	movq	%rsi, %rcx
	movl	%edx, %r8d
	leaq	1(%rsi), %rax
	negq	%rcx
	movl	$64, %r10d
	leaq	(%rdi,%rcx,8), %r9
	subl	%edx, %r10d
	jmp	.L1515
.L2058:
	movq	0(%r13,%rax,8), %r11
	movl	%r10d, %ecx
	salq	%cl, %r11
	movq	%r11, %rcx
	orq	%rdi, %rcx
	movq	%rcx, -8(%r9,%rax,8)
	leaq	1(%rax), %rcx
	cmpq	%rax, %r12
	je	.L1514
.L1513:
	movq	%rcx, %rax
.L1515:
	movq	-8(%r13,%rax,8), %rdi
	movl	%r8d, %ecx
	shrq	%cl, %rdi
	cmpq	%r12, %rax
	jb	.L2058
	movq	%rdi, -8(%r9,%rax,8)
	leaq	1(%rax), %rcx
	cmpq	%rax, %r12
	jne	.L1513
.L1514:
	testq	%rsi, %rsi
	jne	.L1504
.L1516:
	movq	$-1, %rax
	movl	%edx, %ecx
	salq	%cl, %rax
	notq	%rax
	andq	0(%r13,%rsi,8), %rax
	movq	%rax, (%rbx,%rsi,8)
	xorl	%eax, %eax
	jmp	.L1422
.L2052:
	movq	%r12, %rax
	movq	136(%rsp), %rdx
	shrq	%rax
	salq	$4, %rax
.L1495:
	movdqu	0(%r13,%rdx), %xmm5
	movups	%xmm5, (%rbx,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rax
	jne	.L1495
	movq	%r12, %rax
	andq	$-2, %rax
	andl	$1, %r12d
	je	.L1482
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	xorl	%eax, %eax
	jmp	.L1422
.L2048:
	movq	%rsi, %rax
	movq	136(%rsp), %rcx
	shrq	%rax
	salq	$4, %rax
.L1518:
	movdqu	0(%r13,%rcx), %xmm7
	movups	%xmm7, (%rbx,%rcx)
	addq	$16, %rcx
	cmpq	%rcx, %rax
	jne	.L1518
	movq	%rsi, %rax
	andq	$-2, %rax
	testb	$1, %sil
	je	.L1521
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rbx,%rax,8)
	testq	%rdx, %rdx
	je	.L1482
	jmp	.L1516
.L2055:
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
	jnc	.L1648
	jmp	.L1649
.L2056:
	movq	16(%rsp), %rdi
	subq	$1, %r10
	xorl	%ecx, %ecx
	xorl	%esi, %esi
	.p2align 4,,10
	.p2align 3
.L1655:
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
	jne	.L1655
	movq	24(%rsp), %rax
	addq	%rdx, (%rax)
	jmp	.L1654
.L1657:
	cmpq	$2, %rcx
	jbe	.L2026
	movq	496(%rsp), %rax
	movq	48(%rsp), %rcx
	leaq	8(%rax,%rcx), %rax
	cmpq	%rax, %rbx
	jne	.L2059
.L2026:
	movq	136(%rsp), %rax
	movq	16(%rsp), %rcx
.L1668:
	movq	(%rdi,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L1668
	xorl	%eax, %eax
	jmp	.L1422
	.p2align 4,,10
	.p2align 3
.L1534:
	movq	16(%rsp), %rsi
	movq	%r12, %rdi
	movq	%r9, 24(%rsp)
	movq	%r8, (%rsp)
	call	kru_big53_fast_div_scratch_limbs@PLT
	movq	(%rsp), %r8
	movq	24(%rsp), %r9
	subq	$1, %rax
	cmpq	504(%rsp), %rax
	jnb	.L1547
	movq	16(%rsp), %rsi
	cmpq	$63, %rsi
	jbe	.L1691
	xorl	%edi, %edi
	movl	$1, %ecx
	jmp	.L1546
	.p2align 4,,10
	.p2align 3
.L1545:
	addq	%rcx, %rcx
.L1546:
	xorl	%edx, %edx
	movq	%rsi, %rax
	divq	%rcx
	cmpq	$1, %rdx
	sbbq	$-1, %rax
	cmpq	$32, %rax
	ja	.L1541
	mulq	%rcx
	jo	.L2040
	leaq	-1(%rdi), %rdx
	cmpq	%rax, %rdx
	cmovnb	%rax, %rdi
.L1541:
	cmpq	%rsi, %rcx
	jb	.L1545
.L2040:
	movq	%rdi, %rax
	movq	%rdi, (%rsp)
	leaq	0(,%rdi,8), %rdi
	salq	$4, %rax
	movq	%rdi, 96(%rsp)
	addq	496(%rsp), %rdi
	movq	%rax, 72(%rsp)
.L1540:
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
	jb	.L1547
	movq	224(%rsp), %rax
	bsrq	(%rax), %rax
	xorq	$63, %rax
	movq	%rax, 256(%rsp)
	movl	%eax, 56(%rsp)
	testq	%r11, %r11
	je	.L1560
	movq	%r11, %rax
	shrq	%rax
	salq	$4, %rax
	movq	%rax, %rcx
	addq	496(%rsp), %rax
	cmpq	$1, %r11
	je	.L1973
	movq	%rax, %rdx
	subq	496(%rsp), %rdx
	pxor	%xmm0, %xmm0
	andl	$16, %edx
	je	.L2014
	movq	496(%rsp), %rdx
	movups	%xmm0, (%rdx)
	addq	$16, %rdx
	movq	%rdx, 160(%rsp)
	cmpq	%rax, %rdx
	je	.L1994
.L1556:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rax, %rdx
	jne	.L1556
.L1994:
	movq	%r11, %rax
	andq	$-2, %rax
	testb	$1, %r11b
	je	.L1557
	movq	496(%rsp), %rdx
	movq	$0, (%rdx,%rax,8)
.L1557:
	leaq	(%rcx,%rdi), %rsi
	andl	$16, %ecx
	pxor	%xmm0, %xmm0
	movq	%rdi, %rdx
	je	.L1558
	leaq	16(%rdi), %rdx
	movups	%xmm0, (%rdi)
	cmpq	%rdx, %rsi
	je	.L1993
.L1558:
	movups	%xmm0, (%rdx)
	addq	$32, %rdx
	movups	%xmm0, -16(%rdx)
	cmpq	%rdx, %rsi
	jne	.L1558
.L1993:
	testb	$1, %r11b
	je	.L1560
.L1555:
	movq	$0, (%rdi,%rax,8)
.L1560:
	movl	256(%rsp), %eax
	leaq	0(,%r11,8), %rsi
	testl	%eax, %eax
	je	.L2060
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
.L1562:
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
	jne	.L1562
	movq	128(%rsp), %rsi
	xorl	%edx, %edx
	leaq	(%rdi,%rsi), %rax
	movq	%rax, 120(%rsp)
	xorl	%eax, %eax
.L1563:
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
	jb	.L1563
	movq	80(%rsp), %rcx
	movq	128(%rsp), %rsi
	movq	%rax, -8(%rdi,%rcx)
.L1564:
	movq	(%rsp), %rdx
	movl	$1, %eax
	testq	%rdx, %rdx
	cmovne	%rdx, %rax
	movq	%rax, 120(%rsp)
	movq	%rax, %rcx
	cmpq	$1, %rdx
	jbe	.L1693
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
	je	.L1576
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rax, %rcx
	je	.L1992
.L1576:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L1576
.L1992:
	movq	120(%rsp), %rax
	testb	$1, %al
	je	.L1577
	andq	$-2, %rax
.L1575:
	movq	24(%rsp), %rcx
	movq	$0, (%rcx,%rax,8)
.L1577:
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
	jne	.L1615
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
.L1614:
	cmpq	$1, 288(%rsp)
	jbe	.L1694
	movq	240(%rsp), %rdi
	movq	%r12, %rax
	movq	%rdi, %rdx
	subq	%r12, %rdx
	andl	$16, %edx
	je	.L2033
	leaq	16(%r12), %rax
	movups	%xmm0, (%r12)
	cmpq	%rdi, %rax
	je	.L1991
.L2033:
	movq	%rdi, %rdx
.L1584:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L1584
.L1991:
	testb	$1, 320(%rsp)
	je	.L1585
	movq	368(%rsp), %rax
.L1583:
	movq	$0, (%r12,%rax,8)
.L1585:
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L1587:
	leaq	0(%rbp,%rax), %rdx
	cmpq	%rdx, %r10
	jb	.L1586
	movq	(%r15,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
.L1586:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L1587
	xorl	%eax, %eax
	cmpq	$3, %rbx
	jbe	.L1588
	cmpq	$8, 280(%rsp)
	jne	.L2061
.L1588:
	movq	96(%rsp), %rdi
	leaq	(%r12,%rdi), %rdx
.L1591:
	movq	0(%r13,%rax,8), %rcx
	movq	%rcx, (%rdx,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L1591
.L1592:
	xorl	%eax, %eax
	jmp	.L1594
	.p2align 4,,10
	.p2align 3
.L2063:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jnb	.L2062
.L1594:
	movq	0(%r13,%rax,8), %rcx
	testq	%rcx, %rcx
	je	.L2063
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
	jne	.L2017
.L1607:
	movq	128(%rsp), %rax
	movq	80(%rsp), %rcx
	cmpq	%rcx, %rax
	cmovbe	%rax, %rcx
	xorl	%eax, %eax
	jmp	.L1613
	.p2align 4,,10
	.p2align 3
.L2065:
	movq	(%r14,%rax,8), %rdx
	movq	%rdx, (%r11,%rax,8)
.L1611:
	addq	$1, %rax
	cmpq	%rbx, %rax
	jnb	.L2064
.L1613:
	leaq	0(%rbp,%rax), %rdx
	cmpq	%rcx, %rdx
	jb	.L2065
	cmpq	$0, (%r14,%rax,8)
	je	.L1611
.L2017:
	movq	184(%rsp), %r14
	movq	80(%rsp), %r12
	movq	192(%rsp), %r8
	movq	200(%rsp), %r13
	movq	208(%rsp), %rbp
	movq	128(%rsp), %r9
	movq	480(%rsp), %rbx
	movq	488(%rsp), %r15
.L1547:
	testq	%r9, %r9
	je	.L1539
	cmpq	$1, %r8
	je	.L1702
	movq	32(%rsp), %rax
	movq	104(%rsp), %rdi
	pxor	%xmm0, %xmm0
	subq	%rdi, %rax
	testb	$16, %al
	jne	.L1982
	movq	176(%rsp), %rax
.L1628:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 32(%rsp)
	jne	.L1628
.L1989:
	andl	$1, %r8d
	je	.L1539
.L1627:
	movq	104(%rsp), %rax
	movq	88(%rsp), %rdi
	movq	$0, (%rax,%rdi,8)
.L1539:
	testq	%r15, %r15
	je	.L1550
	cmpq	$1, %r15
	je	.L1703
	movq	%r15, %rax
	pxor	%xmm0, %xmm0
	shrq	%rax
	salq	$4, %rax
	leaq	(%rbx,%rax), %rdx
	testb	$16, %al
	jne	.L1983
	movq	152(%rsp), %rax
.L1631:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rdx, %rax
	jne	.L1631
.L1988:
	testb	$1, %r15b
	je	.L1550
	movq	%r15, %rax
	andq	$-2, %rax
.L1630:
	movq	$0, (%rbx,%rax,8)
	jmp	.L1550
.L2064:
	movq	384(%rsp), %rax
	subq	%rbx, %rbp
	addq	%rax, %r11
	addq	%rax, %r15
	subq	$1, 336(%rsp)
	jne	.L1614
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
.L1615:
	movl	256(%rsp), %r10d
	testl	%r10d, %r10d
	je	.L2066
	movl	56(%rsp), %ecx
	movl	$64, %edx
	movq	%rbx, %rdi
	leaq	1(%r11), %rax
	subq	%rsi, %rdi
	movq	24(%rsp), %rsi
	subl	%ecx, %edx
	movl	%edx, 72(%rsp)
	jmp	.L1619
.L2067:
	movq	(%rsi,%rax,8), %r10
	movzbl	72(%rsp), %ecx
	salq	%cl, %r10
	orq	%r10, %rdx
	movq	%rdx, -8(%rdi,%rax,8)
	leaq	1(%rax), %rdx
	cmpq	%rax, (%rsp)
	je	.L1618
.L1617:
	movq	%rdx, %rax
.L1619:
	movzbl	56(%rsp), %ecx
	movq	-8(%rsi,%rax,8), %rdx
	shrq	%cl, %rdx
	movq	(%rsp), %rcx
	cmpq	%rcx, %rax
	jb	.L2067
	movq	%rdx, -8(%rdi,%rax,8)
	leaq	1(%rax), %rdx
	cmpq	%rax, (%rsp)
	jne	.L1617
.L1618:
	xorl	%eax, %eax
	testq	%r11, %r11
	je	.L1482
.L1620:
	movq	24(%rsp), %rdi
	cmpq	$0, (%rdi,%rax,8)
	jne	.L1547
	addq	$1, %rax
	cmpq	%rax, %r11
	jne	.L1620
	xorl	%eax, %eax
	jmp	.L1422
	.p2align 4,,10
	.p2align 3
.L2062:
	cmpq	$1, %rbx
	jbe	.L1710
	movq	272(%rsp), %rdi
	movq	216(%rsp), %rdx
	subq	%rdi, %rdx
	movq	%rdi, %rax
	andl	$16, %edx
	je	.L1596
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	cmpq	%rax, 216(%rsp)
	je	.L1990
.L1596:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, 216(%rsp)
	jne	.L1596
.L1990:
	testb	$1, 120(%rsp)
	je	.L1597
	movq	328(%rsp), %rax
.L1672:
	movq	$0, (%r14,%rax,8)
.L1597:
	movq	%rbx, %rax
	jmp	.L1598
.L1600:
	movq	(%r12,%rax,8), %rdx
	movq	(%rsi,%rax,8), %rdi
	cmpq	%rdi, %rdx
	jne	.L2068
.L1598:
	subq	$1, %rax
	jnb	.L1600
	xorl	%edx, %edx
.L1599:
	xorl	%eax, %eax
	cmpq	$3, %rbx
	jbe	.L1604
	cmpq	$-8, 312(%rsp)
	jne	.L2069
.L1604:
	movq	(%r12,%rax,8), %rdi
	movq	%rdi, 0(%r13,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L1604
.L1605:
	cmpl	$-1, %edx
	je	.L1607
	xorl	%edi, %edi
.L1606:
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
	jb	.L1606
	movq	168(%rsp), %rdi
	cmpq	%rax, %r9
	sbbq	%rdx, %rdi
	jc	.L2017
	movq	$1, (%r14)
	jmp	.L1607
.L2061:
	movq	264(%rsp), %rdx
	movq	352(%rsp), %rcx
	movq	248(%rsp), %rdi
.L1589:
	movdqu	(%rdx,%rax), %xmm6
	movups	%xmm6, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rdi, %rax
	jne	.L1589
	testb	$1, 120(%rsp)
	je	.L1592
	movq	112(%rsp), %rax
	movq	144(%rsp), %rdi
	movq	(%rax), %rax
	movq	%rax, (%rdi)
	jmp	.L1592
.L2069:
	movq	264(%rsp), %rdi
	movq	248(%rsp), %r8
.L1602:
	movdqu	(%r12,%rax), %xmm7
	movups	%xmm7, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%r8, %rax
	jne	.L1602
	testb	$1, 120(%rsp)
	je	.L1605
	movq	360(%rsp), %rax
	movq	112(%rsp), %rdi
	movq	(%r12,%rax), %rax
	movq	%rax, (%rdi)
	jmp	.L1605
.L1479:
	movq	%rbx, %rdx
#APP
# 52 "/workspace/scratch/cba11bfbf5bc/Kru-R145/runtime/bigint53/kru_bigint53.c" 1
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
	jmp	.L1422
.L2068:
	cmpq	%rdx, %rdi
	sbbl	%edx, %edx
	andl	$2, %edx
	subl	$1, %edx
	jmp	.L1599
.L2057:
	movq	16(%rsp), %rax
	movd	%esi, %xmm3
	movd	%r9d, %xmm0
	movq	136(%rsp), %rcx
	shrq	%rax
	salq	$4, %rax
.L1659:
	movdqu	(%rdx,%rcx), %xmm1
	movdqu	(%rdi,%rcx), %xmm2
	psllq	%xmm3, %xmm1
	psrlq	%xmm0, %xmm2
	por	%xmm2, %xmm1
	movups	%xmm1, (%rbx,%rcx)
	addq	$16, %rcx
	cmpq	%rax, %rcx
	jne	.L1659
	movq	16(%rsp), %rax
	movq	%rax, %r8
	andq	$-2, %r8
	testb	$1, %al
	je	.L1482
	movq	8(%rdi,%r8,8), %rax
	movq	(%rdi,%r8,8), %rdx
	movl	%esi, %ecx
	salq	%cl, %rax
	movl	%r10d, %ecx
	shrq	%cl, %rdx
	orq	%rdx, %rax
	movq	%rax, (%rbx,%r8,8)
	xorl	%eax, %eax
	jmp	.L1422
.L2059:
	movq	16(%rsp), %rax
	movq	136(%rsp), %rdx
	shrq	%rax
	salq	$4, %rax
.L1665:
	movdqu	(%rdi,%rdx), %xmm3
	movups	%xmm3, (%rbx,%rdx)
	addq	$16, %rdx
	cmpq	%rax, %rdx
	jne	.L1665
	movq	16(%rsp), %rcx
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L1482
	movq	(%rdi,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	xorl	%eax, %eax
	jmp	.L1422
.L2053:
	movq	%rsi, %rdx
	movq	496(%rsp), %rsi
	shrq	%rdx
	salq	$4, %rdx
.L1638:
	movdqu	0(%rbp,%rax), %xmm5
	movups	%xmm5, (%rsi,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L1638
	movq	16(%rsp), %rdx
	movq	%rdx, %rax
	andq	$-2, %rax
	andl	$1, %edx
	je	.L1641
	movq	0(%rbp,%rax,8), %rdx
	movq	496(%rsp), %rsi
	movq	%rdx, (%rsi,%rax,8)
	jmp	.L1641
.L2054:
	movq	%r12, %rdx
	shrq	%rdx
	salq	$4, %rdx
.L1643:
	movdqu	0(%r13,%rax), %xmm6
	movups	%xmm6, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L1643
	movq	%r12, %rax
	andq	$-2, %rax
	testb	$1, %r12b
	je	.L1646
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%rdi,%rax,8)
	jmp	.L1646
.L1704:
	movq	496(%rsp), %r8
	xorl	%eax, %eax
	jmp	.L1640
.L1706:
	xorl	%eax, %eax
	jmp	.L1645
.L2047:
	movq	%rcx, %rdi
	leaq	-8(%r13,%rax), %r8
	xorl	%eax, %eax
	shrq	%rdi
	salq	$4, %rdi
.L1507:
	movdqu	(%r8,%rax), %xmm3
	movups	%xmm3, (%r9,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdi
	jne	.L1507
	movq	%rcx, %rax
	andq	$-2, %rax
	andl	$1, %ecx
	je	.L1511
	leaq	(%rax,%rsi), %rcx
	movq	104(%rsp), %rdi
	movq	0(%r13,%rcx,8), %rcx
	movq	%rcx, (%rdi,%rax,8)
	jmp	.L1511
.L2060:
	movq	16(%rsp), %rax
	leaq	-1(%rax), %rcx
	cmpq	$2, %rcx
	jbe	.L2070
	movq	496(%rsp), %rax
	leaq	8(%rbp), %rdx
	addq	%rsi, %rax
	cmpq	%rdx, %rax
	jne	.L2071
.L1565:
	xorl	%edx, %edx
.L1568:
	movq	0(%rbp,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, 16(%rsp)
	jne	.L1568
	jmp	.L1569
.L2071:
	movq	16(%rsp), %rdx
	shrq	%rdx
	movq	%rdx, %rcx
	xorl	%edx, %edx
	salq	$4, %rcx
.L1566:
	movdqu	0(%rbp,%rdx), %xmm2
	movups	%xmm2, (%rax,%rdx)
	addq	$16, %rdx
	cmpq	%rdx, %rcx
	jne	.L1566
	movq	16(%rsp), %rcx
	movq	%rcx, %rdx
	andq	$-2, %rdx
	andl	$1, %ecx
	je	.L1569
	movq	0(%rbp,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
.L1569:
	leaq	(%rdi,%rsi), %rax
	cmpq	$3, %r12
	jbe	.L1570
	leaq	8(%r13), %rdx
	cmpq	%rdx, %rax
	jne	.L2072
.L1570:
	xorl	%edx, %edx
.L1573:
	movq	0(%r13,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	addq	$1, %rdx
	cmpq	%r12, %rdx
	jb	.L1573
.L1574:
	movq	80(%rsp), %rax
	movq	$0, -8(%rdi,%rax)
	jmp	.L1564
.L2072:
	movq	%r12, %rdx
	shrq	%rdx
	movq	%rdx, %rcx
	xorl	%edx, %edx
	salq	$4, %rcx
.L1571:
	movdqu	0(%r13,%rdx), %xmm7
	movups	%xmm7, (%rax,%rdx)
	addq	$16, %rdx
	cmpq	%rcx, %rdx
	jne	.L1571
	movq	%r12, %rdx
	andq	$-2, %rdx
	testb	$1, %r12b
	je	.L1574
	movq	0(%r13,%rdx,8), %rcx
	movq	%rcx, (%rax,%rdx,8)
	jmp	.L1574
.L2014:
	movq	160(%rsp), %rdx
	jmp	.L1556
.L1983:
	leaq	16(%rbx), %rax
	movups	%xmm0, (%rbx)
	movq	%rax, 152(%rsp)
	cmpq	%rdx, %rax
	jne	.L1631
	jmp	.L1988
.L1694:
	xorl	%eax, %eax
	jmp	.L1583
.L1963:
	movq	%rdi, %rax
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	movq	%rax, 176(%rsp)
	cmpq	%rax, 32(%rsp)
	jne	.L1471
	jmp	.L1987
.L1691:
	movq	$0, (%rsp)
	movq	496(%rsp), %rdi
	movq	$0, 72(%rsp)
	movq	$0, 96(%rsp)
	jmp	.L1540
.L1982:
	movq	%rdi, %rax
	movups	%xmm0, (%rdi)
	addq	$16, %rax
	movq	%rax, 176(%rsp)
	cmpq	%rax, 32(%rsp)
	jne	.L1628
	jmp	.L1989
.L1685:
	movq	$0, 88(%rsp)
	jmp	.L1470
.L2070:
	movq	496(%rsp), %rax
	addq	%rsi, %rax
	jmp	.L1565
.L1973:
	movq	496(%rsp), %rax
	movq	$0, (%rax)
	xorl	%eax, %eax
	jmp	.L1555
.L1686:
	movq	%rdi, %rax
	jmp	.L1476
.L1710:
	xorl	%eax, %eax
	jmp	.L1672
.L1693:
	xorl	%eax, %eax
	jmp	.L1575
.L2066:
	movq	16(%rsp), %r10
	leaq	-1(%r10), %rcx
	cmpq	$2, %rcx
	jbe	.L1621
	movq	232(%rsp), %rax
	movq	72(%rsp), %rcx
	addq	%r11, %rax
	leaq	(%rcx,%rax,8), %rax
	leaq	16(%rdi,%rax), %rdx
	cmpq	%rdx, %rbx
	jne	.L2073
.L1621:
	movq	24(%rsp), %rax
	leaq	(%rax,%rsi), %rdx
	xorl	%eax, %eax
.L1625:
	movq	(%rdx,%rax,8), %rcx
	movq	16(%rsp), %rdi
	movq	%rcx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rdi, %rax
	jne	.L1625
	jmp	.L1618
.L2073:
	leaq	8(%rdi,%rax), %rdx
	movq	%r10, %rax
	shrq	%rax
	salq	$4, %rax
	movq	%rax, %rcx
	xorl	%eax, %eax
.L1622:
	movdqu	(%rdx,%rax), %xmm2
	movups	%xmm2, (%rbx,%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	jne	.L1622
	movq	16(%rsp), %rdi
	movq	%rdi, %rax
	andq	$-2, %rax
	andb	$1, %dil
	je	.L1618
	movq	24(%rsp), %rdi
	leaq	(%rdi,%rax,8), %rdx
	movq	(%rdx,%rsi), %rdx
	movq	%rdx, (%rbx,%rax,8)
	jmp	.L1618
.L1702:
	movq	$0, 88(%rsp)
	jmp	.L1627
.L1999:
	movq	%r8, 16(%rsp)
	movq	(%rsp), %r9
	movq	144(%rsp), %r8
	jmp	.L1464
	.p2align 4,,10
	.p2align 3
.L1703:
	xorl	%eax, %eax
	jmp	.L1630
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
	ja	.L2077
	leaq	1(%rdx,%rdx,4), %rdx
	cmpq	%rdx, %rax
	jb	.L2078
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
	jne	.L2076
	cmpq	%r13, %rbx
	jnb	.L2080
	movq	%rbx, %rax
	jmp	.L2081
	.p2align 4,,10
	.p2align 3
.L2181:
	addq	$1, %rax
	cmpq	%rax, %r13
	je	.L2080
.L2081:
	cmpq	$0, 0(%rbp,%rax,8)
	je	.L2181
	movl	$-1, %eax
.L2076:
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
.L2077:
	movq	%rdx, %r13
	andl	$1, %r13d
	jne	.L2078
	leaq	(%rdx,%rdx,2), %rdx
	cmpq	%rdx, %rax
	jb	.L2078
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
	jne	.L2076
	movq	40(%rsp), %rdx
	leaq	(%rdx,%rdx), %rdi
	leaq	(%rdi,%rdx), %r9
	movq	%rdi, 40(%rsp)
	leaq	1(%r9), %rax
	cmpq	%rax, 32(%rsp)
	jb	.L2078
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
	jne	.L2182
	.p2align 4,,10
	.p2align 3
.L2089:
	movq	(%r14,%rax,8), %rcx
	movq	%rcx, (%r15,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L2089
.L2091:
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
	jne	.L2183
	.p2align 4,,10
	.p2align 3
.L2095:
	movq	(%r8,%rax,8), %rcx
	movq	%rcx, (%rsi,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbx
	jne	.L2095
	.p2align 4,,10
	.p2align 3
.L2096:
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
	jne	.L2076
	movq	88(%rsp), %rax
	movq	32(%rsp), %rdx
	movq	48(%rsp), %r11
	movq	56(%rsp), %r10
	leaq	8(,%rax,8), %rsi
	xorl	%eax, %eax
	leaq	0(%rbp,%rsi), %rcx
	cmpq	%rcx, %r12
	jne	.L2184
	.p2align 4,,10
	.p2align 3
.L2097:
	movq	(%r11,%rax,8), %rcx
	movq	%rcx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L2097
	.p2align 4,,10
	.p2align 3
.L2100:
	movq	8(%rsp), %rax
	leaq	8(%rbp), %rcx
	addq	%rax, %r12
	xorl	%eax, %eax
	cmpq	%rcx, %r12
	jne	.L2185
	.p2align 4,,10
	.p2align 3
.L2104:
	movq	0(%rbp,%rax,8), %rcx
	movq	%rcx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L2104
.L2103:
	movq	8(%rsp), %rax
	movq	72(%rsp), %rdi
	movq	24(%rsp), %rsi
	addq	%rdi, %rax
	leaq	8(%rbp,%rax), %rcx
	cmpq	%rcx, %rsi
	jne	.L2186
	movq	%rsi, %rdx
	.p2align 4,,10
	.p2align 3
.L2105:
	movq	(%r10,%r13,8), %rax
	movq	%rax, (%rdx,%r13,8)
	addq	$1, %r13
	cmpq	%r13, %rbx
	jne	.L2105
.L2085:
	xorl	%eax, %eax
.L2188:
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
.L2182:
	movq	%rbx, %rdi
	shrq	$2, %rdi
	movq	%rdi, %rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L2090:
	movdqu	(%r14,%rax), %xmm0
	movups	%xmm0, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rsi, %rax
	jne	.L2090
	leaq	(%rdi,%rdi), %rax
	cmpq	%rax, %rdx
	je	.L2091
	salq	$4, %rdi
	movq	(%r14,%rdi), %rax
	movq	%rax, (%r15,%rdi)
	jmp	.L2091
	.p2align 4,,10
	.p2align 3
.L2183:
	addq	%rbp, %rcx
	.p2align 4,,10
	.p2align 3
.L2093:
	movdqu	(%r8,%rax), %xmm1
	movups	%xmm1, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rdi, %rax
	jne	.L2093
	movq	40(%rsp), %rax
	cmpq	%rax, %rbx
	je	.L2096
	movq	%rdx, %rax
	movq	8(%rsp), %rdi
	salq	$4, %rax
	movq	(%r8,%rax), %rsi
	leaq	(%r15,%rdi), %rcx
	movq	%rsi, (%rcx,%rax)
	jmp	.L2096
	.p2align 4,,10
	.p2align 3
.L2184:
	movq	%rbx, %rcx
	leaq	-8(%rbp,%rsi), %rdi
	shrq	$2, %rcx
	movq	%rcx, %rsi
	salq	$4, %rsi
	.p2align 4,,10
	.p2align 3
.L2098:
	movdqu	(%rdi,%rax), %xmm2
	movups	%xmm2, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rsi, %rax
	jne	.L2098
	leaq	(%rcx,%rcx), %rax
	cmpq	%rax, %rdx
	je	.L2100
	movq	%rcx, %rax
	salq	$4, %rax
	movq	(%r11,%rax), %rcx
	movq	%rcx, (%r12,%rax)
	jmp	.L2100
	.p2align 4,,10
	.p2align 3
.L2080:
	testq	%rbx, %rbx
	je	.L2085
	leaq	-1(%rbx), %rax
	cmpq	$2, %rax
	jbe	.L2111
	leaq	8(%rbp), %rdx
	xorl	%eax, %eax
	cmpq	%rdx, %r12
	jne	.L2187
	.p2align 4,,10
	.p2align 3
.L2087:
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbx
	jne	.L2087
	xorl	%eax, %eax
	jmp	.L2188
	.p2align 4,,10
	.p2align 3
.L2186:
	addq	%rax, %rbp
	movq	%rdx, %rax
	movq	%rsi, %rcx
	salq	$4, %rax
	.p2align 4,,10
	.p2align 3
.L2106:
	movdqu	0(%rbp,%r13), %xmm4
	movups	%xmm4, (%rcx,%r13)
	addq	$16, %r13
	cmpq	%rax, %r13
	jne	.L2106
	movq	40(%rsp), %rax
	cmpq	%rax, %rbx
	je	.L2085
	salq	$4, %rdx
	movq	24(%rsp), %rbx
	movq	(%r10,%rdx), %rax
	movq	%rax, (%rbx,%rdx)
	xorl	%eax, %eax
	jmp	.L2188
	.p2align 4,,10
	.p2align 3
.L2185:
	movq	%rbx, %rsi
	shrq	$2, %rsi
	movq	%rsi, %rcx
	salq	$4, %rcx
	.p2align 4,,10
	.p2align 3
.L2102:
	movdqu	0(%rbp,%rax), %xmm3
	movups	%xmm3, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rax, %rcx
	jne	.L2102
	leaq	(%rsi,%rsi), %rax
	cmpq	%rax, %rdx
	je	.L2103
	salq	$4, %rsi
	movq	0(%rbp,%rsi), %rax
	movq	%rax, (%r12,%rsi)
	jmp	.L2103
	.p2align 4,,10
	.p2align 3
.L2187:
	movdqu	0(%rbp), %xmm5
	movq	%rbx, %rax
	shrq	%rax
	movups	%xmm5, (%r12)
	movdqu	16(%rbp), %xmm6
	movups	%xmm6, 16(%r12)
	cmpq	$2, %rax
	je	.L2084
	movdqu	32(%rbp), %xmm7
	movups	%xmm7, 32(%r12)
	cmpq	$3, %rax
	je	.L2084
	movdqu	48(%rbp), %xmm7
	movups	%xmm7, 48(%r12)
	cmpq	$4, %rax
	je	.L2084
	movdqu	64(%rbp), %xmm5
	movups	%xmm5, 64(%r12)
	cmpq	$5, %rax
	je	.L2084
	movdqu	80(%rbp), %xmm6
	movups	%xmm6, 80(%r12)
	cmpq	$6, %rax
	je	.L2084
	movdqu	96(%rbp), %xmm7
	movups	%xmm7, 96(%r12)
	cmpq	$7, %rax
	je	.L2084
	movdqu	112(%rbp), %xmm6
	movups	%xmm6, 112(%r12)
	cmpq	$8, %rax
	je	.L2084
	movdqu	128(%rbp), %xmm5
	movups	%xmm5, 128(%r12)
	cmpq	$9, %rax
	je	.L2084
	movdqu	144(%rbp), %xmm7
	movups	%xmm7, 144(%r12)
	cmpq	$10, %rax
	je	.L2084
	movdqu	160(%rbp), %xmm6
	movups	%xmm6, 160(%r12)
	cmpq	$11, %rax
	je	.L2084
	movdqu	176(%rbp), %xmm5
	movups	%xmm5, 176(%r12)
	cmpq	$12, %rax
	je	.L2084
	movdqu	192(%rbp), %xmm5
	movups	%xmm5, 192(%r12)
	cmpq	$13, %rax
	je	.L2084
	movdqu	208(%rbp), %xmm6
	movups	%xmm6, 208(%r12)
	cmpq	$14, %rax
	je	.L2084
	movdqu	224(%rbp), %xmm7
	movups	%xmm7, 224(%r12)
	cmpq	$16, %rax
	jne	.L2084
	movdqu	240(%rbp), %xmm7
	xorl	%eax, %eax
	movups	%xmm7, 240(%r12)
	jmp	.L2188
	.p2align 4,,10
	.p2align 3
.L2084:
	movq	%rbx, %rax
	andq	$-2, %rax
	andl	$1, %ebx
	je	.L2085
	movq	0(%rbp,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	xorl	%eax, %eax
	jmp	.L2188
	.p2align 4,,10
	.p2align 3
.L2111:
	xorl	%eax, %eax
	jmp	.L2087
.L2078:
	movl	$-4, %eax
	jmp	.L2076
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
	jne	.L2192
	movq	%rdi, %r10
	leaq	0(,%rbp,8), %rdi
	leaq	2(%rdi), %rax
	movq	%rdi, 8(%rsp)
	cmpq	%rax, %rdx
	jb	.L2192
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
	je	.L2194
	cmpq	$1, %rbp
	je	.L2384
	movq	%rbp, %rdx
	movq	%r9, %rax
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rdx,%r9), %rcx
	andl	$16, %edx
	je	.L2198
	leaq	16(%r9), %rax
	movups	%xmm0, (%r9)
	cmpq	%rcx, %rax
	je	.L2375
	.p2align 4,,10
	.p2align 3
.L2198:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rcx, %rax
	jne	.L2198
.L2375:
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L2197
	movq	$0, 0(%r13,%rax,8)
.L2197:
	movq	16(%rsp), %rdx
	movq	%r12, %rax
	pxor	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rdx,%r12), %rcx
	andl	$16, %edx
	je	.L2195
	leaq	16(%r12), %rax
	movups	%xmm0, (%r12)
	cmpq	%rax, %rcx
	je	.L2363
	.p2align 4,,10
	.p2align 3
.L2195:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L2195
.L2363:
	movq	16(%rsp), %rax
	testb	$1, %al
	je	.L2199
	andq	$-2, %rax
.L2194:
	movq	$0, (%r12,%rax,8)
.L2199:
	movq	24(%rsp), %rax
	leaq	(%r10,%rax), %rdi
	movq	8(%rsp), %rax
	leaq	(%r15,%rax), %rsi
	movq	%rbp, %rax
	jmp	.L2201
	.p2align 4,,10
	.p2align 3
.L2204:
	movq	(%rdi,%rax,8), %rdx
	movq	(%rsi,%rax,8), %rcx
	cmpq	%rcx, %rdx
	jne	.L2385
.L2201:
	subq	$1, %rax
	jnb	.L2204
.L2202:
	testq	%rbp, %rbp
	je	.L2386
	cmpq	$1, %rbp
	je	.L2273
	movq	%rbp, %rdx
	movq	%r13, %rax
	pcmpeqd	%xmm0, %xmm0
	shrq	%rdx
	salq	$4, %rdx
	leaq	(%rdx,%r13), %rcx
	andl	$16, %edx
	je	.L2211
	leaq	16(%r13), %rax
	movups	%xmm0, 0(%r13)
	cmpq	%rax, %rcx
	je	.L2374
	.p2align 4,,10
	.p2align 3
.L2211:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rcx
	jne	.L2211
.L2374:
	testb	$1, %bpl
	je	.L2212
	movq	%rbp, %rax
	andq	$-2, %rax
.L2210:
	movq	$-1, 0(%r13,%rax,8)
.L2212:
	movq	%rbp, %rdi
	movq	%r10, 72(%rsp)
	movq	%rsi, 64(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	cmpq	$32, %rbp
	movq	64(%rsp), %rsi
	movq	72(%rsp), %r10
	jbe	.L2213
	testq	%rax, %rax
	je	.L2207
.L2213:
	movq	32(%rsp), %rdi
	movq	%r10, 64(%rsp)
	cmpq	%rax, %rdi
	jb	.L2192
	movq	40(%rsp), %r8
	movq	%rdi, %r9
	movq	%rbp, %rcx
	movq	%r14, %rdx
	movq	%r13, %rdi
	call	kru_mp52_mul@PLT
	movl	%eax, %esi
	testl	%eax, %eax
	jne	.L2189
	movq	%rbp, %rcx
	movq	64(%rsp), %r10
	addq	%rcx, %rcx
	je	.L2223
	leaq	-1(%rcx), %rax
	cmpq	$2, %rax
	jbe	.L2217
	leaq	(%rcx,%rbp), %rax
	salq	$4, %rax
	leaq	8(%r13,%rax), %rdx
	movq	48(%rsp), %rax
	addq	%r10, %rax
	cmpq	%rax, %rdx
	jne	.L2387
.L2217:
	movq	8(%rsp), %rax
	leaq	(%r10,%rax), %rsi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2220:
	movq	(%rsi,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L2220
.L2219:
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
.L2222:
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
	jne	.L2222
	cmpq	%rax, %r11
	movq	%r12, %rbp
	movq	%r10, %rcx
	movq	72(%rsp), %r12
	sbbq	%rdx, %rdi
	movq	64(%rsp), %r10
	jc	.L2207
.L2223:
	cmpq	$2, %rbp
	jbe	.L2274
	movq	8(%rsp), %rdx
	leaq	(%rcx,%rbp), %rax
	salq	$4, %rax
	subq	%rax, %rdx
	cmpq	$16, %rdx
	jne	.L2216
.L2274:
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2225:
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	movq	%rax, %rdx
	addq	$1, %rax
	cmpq	%rdx, %rbp
	jne	.L2225
	.p2align 4,,10
	.p2align 3
.L2226:
	movq	16(%rsp), %rax
	cmpq	%rcx, %rax
	jb	.L2230
	jmp	.L2229
	.p2align 4,,10
	.p2align 3
.L2388:
	addq	$1, %rax
	cmpq	%rax, %rcx
	je	.L2229
.L2230:
	cmpq	$0, (%rbx,%rax,8)
	je	.L2388
.L2207:
	movl	$-1, %esi
.L2189:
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
.L2216:
	movq	16(%rsp), %rdx
	leaq	8(%r13,%rax), %rsi
	xorl	%eax, %eax
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L2227:
	movdqu	(%rsi,%rax), %xmm1
	movups	%xmm1, (%r12,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L2227
	movq	16(%rsp), %rdi
	movq	%rdi, %rax
	andq	$-2, %rax
	andl	$1, %edi
	je	.L2226
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%r12,%rax,8)
	jmp	.L2226
	.p2align 4,,10
	.p2align 3
.L2385:
	cmpq	%rdx, %rcx
	jb	.L2202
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
	jne	.L2189
.L2229:
	movq	%rbp, %rdi
	movq	%r10, 64(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	cmpq	$32, %rbp
	movq	64(%rsp), %r10
	jbe	.L2209
	testq	%rax, %rax
	je	.L2207
.L2209:
	movq	32(%rsp), %rdi
	movq	%r10, 64(%rsp)
	cmpq	%rax, %rdi
	jb	.L2192
	movq	40(%rsp), %r8
	movq	56(%rsp), %rdx
	movq	%rdi, %r9
	movq	%r15, %rsi
	movq	%rbp, %rcx
	movq	%r13, %rdi
	call	kru_mp52_mul@PLT
	movl	%eax, %esi
	testl	%eax, %eax
	jne	.L2189
	leaq	(%rbp,%rbp), %rcx
	movq	64(%rsp), %r10
	leaq	-1(%rcx), %rdi
	leaq	1(%rcx), %rdx
	cmpq	$-3, %rdi
	ja	.L2275
	leaq	(%rcx,%rbp), %rax
	movq	%rdx, %r8
	pxor	%xmm0, %xmm0
	salq	$4, %rax
	shrq	%r8
	salq	$4, %r8
	leaq	8(%r13,%rax), %rax
	leaq	(%r8,%rax), %r9
	andl	$16, %r8d
	je	.L2232
	movups	%xmm0, (%rax)
	addq	$16, %rax
	cmpq	%rax, %r9
	je	.L2373
	.p2align 4,,10
	.p2align 3
.L2232:
	movups	%xmm0, (%rax)
	addq	$32, %rax
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %r9
	jne	.L2232
.L2373:
	movq	%rdx, %rax
	andq	$-2, %rax
.L2231:
	movq	$0, (%rbx,%rax,8)
	testq	%rbp, %rbp
	je	.L2234
	leaq	-1(%rbp), %rax
	cmpq	$2, %rax
	jbe	.L2276
	leaq	(%rcx,%rbp), %rax
	leaq	8(%r10), %r8
	salq	$4, %rax
	leaq	8(%r13,%rax), %rdx
	xorl	%eax, %eax
	cmpq	%r8, %rdx
	jne	.L2389
	.p2align 4,,10
	.p2align 3
.L2241:
	movq	(%r10,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbp
	jne	.L2241
	cmpq	$2, %rbp
	ja	.L2239
	.p2align 4,,10
	.p2align 3
.L2234:
	movq	8(%rsp), %r8
	xorl	%eax, %eax
	addq	%rbx, %r8
	.p2align 4,,10
	.p2align 3
.L2244:
	movq	(%r12,%rax,8), %rdx
	movq	%rdx, (%r8,%rax,8)
	movq	%rax, %rdx
	addq	$1, %rax
	cmpq	%rdx, %rbp
	jne	.L2244
	testq	%rcx, %rcx
	je	.L2278
	.p2align 4,,10
	.p2align 3
.L2248:
	movq	%rdi, %r14
	movq	56(%rsp), %rdi
	xorl	%eax, %eax
	xorl	%r8d, %r8d
	movl	%esi, %r9d
	.p2align 4,,10
	.p2align 3
.L2251:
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
	jne	.L2251
	movq	%r14, %rdi
	movl	%r9d, %esi
.L2249:
	movq	24(%rsp), %r9
	addq	%rbx, %r9
	movq	(%r9), %rdx
	subq	%rax, %rdx
	movq	%rdx, (%r9)
	je	.L2252
	testq	%rbp, %rbp
	je	.L2390
	movl	$4, %r8d
	movq	%rdi, %r11
	movl	%esi, %r10d
.L2253:
	movq	%r13, %rdx
	jmp	.L2256
	.p2align 4,,10
	.p2align 3
.L2392:
	addq	$8, %rdx
	cmpq	%r12, %rdx
	je	.L2391
.L2256:
	movq	(%rdx), %rax
	leaq	-1(%rax), %rsi
	movq	%rsi, (%rdx)
	testq	%rax, %rax
	je	.L2392
	xorl	%edx, %edx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2257:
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
	jne	.L2257
	addq	%rdi, (%r9)
	je	.L2393
	subl	$1, %r8d
	jne	.L2253
	movl	$-1, %esi
	jmp	.L2189
	.p2align 4,,10
	.p2align 3
.L2389:
	movq	%rbp, %r8
	shrq	%r8
	salq	$4, %r8
	.p2align 4,,10
	.p2align 3
.L2237:
	movdqu	(%r10,%rax), %xmm4
	movups	%xmm4, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%r8, %rax
	jne	.L2237
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L2239
	movq	(%r10,%rax,8), %rdx
	movq	%rdx, (%rbx,%rax,8)
.L2239:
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
	je	.L2234
	movq	16(%rsp), %rdx
	leaq	8(%r13,%rax), %r8
	xorl	%eax, %eax
	shrq	%rdx
	salq	$4, %rdx
	.p2align 4,,10
	.p2align 3
.L2246:
	movdqu	(%r12,%rax), %xmm3
	movups	%xmm3, (%r8,%rax)
	addq	$16, %rax
	cmpq	%rdx, %rax
	jne	.L2246
	movq	16(%rsp), %rdx
	movq	%rdx, %rax
	andq	$-2, %rax
	andl	$1, %edx
	je	.L2248
	movq	8(%rsp), %rdx
	movq	(%r12,%rax,8), %r8
	addq	%rbx, %rdx
	movq	%r8, (%rdx,%rax,8)
	jmp	.L2248
.L2276:
	xorl	%eax, %eax
	jmp	.L2241
	.p2align 4,,10
	.p2align 3
.L2391:
	xorl	%edx, %edx
	jmp	.L2257
	.p2align 4,,10
	.p2align 3
.L2387:
	movq	8(%rsp), %rax
	leaq	0(,%rcx,8), %rsi
	leaq	(%r10,%rax), %rdi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2218:
	movdqu	(%rdi,%rax), %xmm2
	movups	%xmm2, (%rdx,%rax)
	addq	$16, %rax
	cmpq	%rsi, %rax
	jne	.L2218
	jmp	.L2219
.L2384:
	movq	$0, (%r9)
	jmp	.L2197
.L2386:
	xorl	%edi, %edi
	movq	%r10, 64(%rsp)
	call	kru_mp52_scratch_limbs@PLT
	movq	64(%rsp), %r10
	movq	%r15, %rsi
	jmp	.L2213
.L2273:
	xorl	%eax, %eax
	jmp	.L2210
.L2393:
	movq	%r11, %rdi
	movl	%r10d, %esi
.L2252:
	movq	%rdi, %rax
	jmp	.L2259
	.p2align 4,,10
	.p2align 3
.L2261:
	movq	(%rbx,%rax,8), %rdx
	subq	$1, %rax
	movq	8(%r15,%rax,8), %r8
	cmpq	%r8, %rdx
	jne	.L2394
.L2259:
	cmpq	$-1, %rax
	jne	.L2261
	jmp	.L2207
.L2192:
	movl	$-4, %esi
	jmp	.L2189
.L2394:
	cmpq	%rdx, %r8
	jb	.L2207
	testq	%rbp, %rbp
	je	.L2189
	leaq	-1(%rbp), %rax
	cmpq	$2, %rax
	jbe	.L2281
	movq	80(%rsp), %r11
	leaq	8(%r13), %rdx
	xorl	%eax, %eax
	movq	%r11, %r8
	cmpq	%rdx, %r11
	jne	.L2395
	.p2align 4,,10
	.p2align 3
.L2265:
	movq	0(%r13,%rax,8), %rdx
	movq	%rdx, (%r8,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rbp
	jne	.L2265
	cmpq	$2, %rdi
	ja	.L2267
.L2268:
	movq	88(%rsp), %rdi
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2271:
	movq	(%rbx,%rax,8), %rdx
	movq	%rdx, (%rdi,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L2271
	jmp	.L2189
.L2395:
	movq	%rbp, %rdx
	movq	%r11, %rdi
	shrq	%rdx
	salq	$4, %rdx
.L2263:
	movdqu	0(%r13,%rax), %xmm6
	movups	%xmm6, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdx
	jne	.L2263
	movq	%rbp, %rax
	andq	$-2, %rax
	testb	$1, %bpl
	je	.L2267
	movq	0(%r13,%rax,8), %rdx
	movq	80(%rsp), %rdi
	movq	%rdx, (%rdi,%rax,8)
.L2267:
	addq	%rcx, %rbp
	movq	88(%rsp), %rdi
	salq	$4, %rbp
	leaq	16(%r13,%rbp), %rax
	cmpq	%rax, %rdi
	je	.L2268
	leaq	8(%r13,%rbp), %rdx
	salq	$3, %rcx
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L2269:
	movdqu	(%rdx,%rax), %xmm5
	movups	%xmm5, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rcx, %rax
	jne	.L2269
	jmp	.L2189
.L2278:
	xorl	%eax, %eax
	jmp	.L2249
.L2275:
	xorl	%eax, %eax
	jmp	.L2231
.L2281:
	movq	80(%rsp), %r8
	xorl	%eax, %eax
	jmp	.L2265
.L2390:
	movl	$4, %eax
.L2254:
	movq	%rdx, (%r9)
	subl	$1, %eax
	jne	.L2254
	jmp	.L2207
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
	jne	.L2479
	cmpq	%r12, %r14
	je	.L2479
	leal	1(%r15), %eax
	cmpl	$1, %eax
	jbe	.L2480
	cmpl	$1, %r15d
	jne	.L2479
.L2480:
	movl	12(%rsp), %r11d
	leal	1(%r11), %eax
	cmpl	$1, %eax
	jbe	.L2481
	cmpl	$1, %r11d
	jne	.L2479
.L2481:
	movl	$-2, %eax
	cmpq	$-5, %r14
	ja	.L2396
	leaq	4(%r14), %r10
	cmpq	$-5, %r12
	ja	.L2396
	leaq	4(%r12), %r9
	cmpq	%r9, %r14
	jnb	.L2482
	cmpq	%r10, %r12
	jb	.L2396
.L2482:
	movq	%rsi, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2396
	testq	%rsi, %rsi
	je	.L2483
	testq	%rdi, %rdi
	je	.L2396
.L2483:
	leaq	0(,%rsi,8), %rax
	addq	%rdi, %rax
	jc	.L2458
	cmpq	%rax, %r14
	jnb	.L2484
	cmpq	%r10, %rdi
	jb	.L2458
.L2484:
	cmpq	%rax, %r12
	setb	%r11b
	cmpq	%r9, %rdi
	setb	%al
	testb	%al, %r11b
	jne	.L2458
	movq	%rcx, %rax
	shrq	$61, %rax
	jne	.L2458
	testq	%rcx, %rcx
	je	.L2485
	movl	$-1, %eax
	testq	%rdx, %rdx
	je	.L2396
.L2485:
	leaq	0(,%rcx,8), %rax
	addq	%rdx, %rax
	jc	.L2458
	cmpq	%rax, %r14
	jnb	.L2486
	cmpq	%r10, %rdx
	jb	.L2458
.L2486:
	cmpq	%rax, %r12
	jnb	.L2487
	cmpq	%r9, %rdx
	jb	.L2458
.L2487:
	movq	%rsi, %rax
	testq	%rsi, %rsi
	jne	.L2410
	jmp	.L2411
	.p2align 4,,10
	.p2align 3
.L2412:
	subq	$1, %rax
	je	.L2411
.L2410:
	cmpq	$0, -8(%rdi,%rax,8)
	je	.L2412
	testl	%r15d, %r15d
	sete	%al
.L2414:
	testb	%al, %al
	jne	.L2479
	movq	%rcx, %rax
	testq	%rcx, %rcx
	jne	.L2415
	jmp	.L2416
	.p2align 4,,10
	.p2align 3
.L2417:
	subq	$1, %rax
	je	.L2416
.L2415:
	cmpq	$0, -8(%rdx,%rax,8)
	je	.L2417
	movl	12(%rsp), %eax
	testl	%eax, %eax
	sete	%al
.L2419:
	testb	%al, %al
	jne	.L2479
	movq	%rbx, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2396
	testq	%rbx, %rbx
	je	.L2488
	testq	%r8, %r8
	je	.L2396
.L2488:
	leaq	0(,%rbx,8), %rax
	addq	%r8, %rax
	jc	.L2458
	cmpq	%rax, %r14
	jnb	.L2489
	cmpq	%r10, %r8
	jb	.L2475
.L2489:
	cmpq	%rax, %r12
	jnb	.L2490
	cmpq	%r9, %r8
	jb	.L2475
.L2490:
	movq	%rbp, %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2396
	testq	%rbp, %rbp
	je	.L2491
	testq	%r13, %r13
	je	.L2396
.L2491:
	leaq	0(,%rbp,8), %rax
	addq	%r13, %rax
	jc	.L2458
	cmpq	%rax, %r14
	jnb	.L2492
	cmpq	%r10, %r13
	jb	.L2475
.L2492:
	cmpq	%rax, %r12
	jnb	.L2493
	cmpq	%r9, %r13
	jb	.L2475
.L2493:
	movq	136(%rsp), %r11
	movl	$-1, %eax
	shrq	$61, %r11
	jne	.L2396
	cmpq	$0, 136(%rsp)
	je	.L2494
	cmpq	$0, 128(%rsp)
	je	.L2396
.L2494:
	movq	136(%rsp), %rax
	salq	$3, %rax
	addq	128(%rsp), %rax
	jc	.L2458
	cmpq	%rax, %r14
	jnb	.L2495
	cmpq	%r10, 128(%rsp)
	jb	.L2475
.L2495:
	cmpq	%rax, %r12
	jnb	.L2496
	cmpq	%r9, 128(%rsp)
	jb	.L2475
.L2496:
	pushq	136(%rsp)
	movq	%rbx, %r9
	pushq	136(%rsp)
	pushq	%rbp
	pushq	%r13
	movq	%r8, 112(%rsp)
	call	kru_big53_udivrem@PLT
	addq	$32, %rsp
	testl	%eax, %eax
	jne	.L2396
	testq	%rbx, %rbx
	movq	80(%rsp), %r8
	jne	.L2435
	jmp	.L2476
	.p2align 4,,10
	.p2align 3
.L2437:
	subq	$1, %rbx
	je	.L2476
.L2435:
	cmpq	$0, -8(%r8,%rbx,8)
	je	.L2437
	movl	12(%rsp), %edx
	imull	%r15d, %edx
.L2436:
	movl	%edx, (%r14)
	testq	%rbp, %rbp
	jne	.L2439
	jmp	.L2477
	.p2align 4,,10
	.p2align 3
.L2441:
	subq	$1, %rbp
	je	.L2477
.L2439:
	cmpq	$0, -8(%r13,%rbp,8)
	je	.L2441
	movl	%r15d, (%r12)
.L2575:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L2479:
	movl	$-5, %eax
.L2396:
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
.L2458:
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
.L2411:
	testl	%r15d, %r15d
	setne	%al
	jmp	.L2414
	.p2align 4,,10
	.p2align 3
.L2416:
	movl	12(%rsp), %r11d
	testl	%r11d, %r11d
	setne	%al
	jmp	.L2419
	.p2align 4,,10
	.p2align 3
.L2477:
	xorl	%r15d, %r15d
	movl	%r15d, (%r12)
	jmp	.L2575
	.p2align 4,,10
	.p2align 3
.L2476:
	xorl	%edx, %edx
	jmp	.L2436
.L2475:
	movl	$-2, %eax
	jmp	.L2396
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
