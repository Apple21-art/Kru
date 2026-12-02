	.file	"kru_science160.c"
	.text
	.p2align 4
	.type	spans, @function
spans:
	movq	%rdi, %r9
	leaq	(%rsi,%rsi,2), %rax
	movq	%rsi, %r10
	movabsq	$1152921504606846975, %rsi
	leaq	(%rdi,%rax,8), %rdi
	movq	%r9, %rdx
	.p2align 4
	.p2align 3
.L6:
	movq	8(%rdx), %rax
	cmpq	%rax, %rsi
	jb	.L18
	testq	%rax, %rax
	je	.L3
	movq	(%rdx), %rcx
	testq	%rcx, %rcx
	je	.L18
	testb	$7, %cl
	jne	.L18
	salq	$3, %rax
	addq	%rax, %rcx
	jc	.L18
.L3:
	addq	$24, %rdx
	cmpq	%rdi, %rdx
	jne	.L6
	pushq	%r12
	xorl	%r12d, %r12d
	movq	%r9, %r8
	addq	$1, %r12
	pushq	%rbp
	leaq	24(%r8), %r11
	pushq	%rbx
	cmpq	%r12, %r10
	je	.L23
	.p2align 4
	.p2align 3
.L41:
	movq	24(%r8), %rbp
	movl	16(%r11), %ebx
	movq	%r9, %rax
	jmp	.L15
	.p2align 4,,10
	.p2align 3
.L8:
	movq	8(%r11), %rcx
	movq	%rax, %rdi
	testq	%rcx, %rcx
	je	.L14
.L13:
	movq	8(%rdx), %rdx
	testq	%rdx, %rdx
	je	.L14
	leaq	(%rsi,%rdx,8), %rdx
	cmpq	%rdx, %rbp
	jnb	.L14
	leaq	0(%rbp,%rcx,8), %rdx
	cmpq	%rdx, %rsi
	jb	.L40
	.p2align 4
	.p2align 3
.L14:
	addq	$24, %rax
	cmpq	%rdi, %r8
	je	.L11
.L15:
	movq	(%rax), %rsi
	movq	%rax, %rdx
	testl	%ebx, %ebx
	jne	.L8
.L9:
	movl	16(%rdx), %ecx
	testl	%ecx, %ecx
	je	.L38
	movq	8(%r11), %rcx
	testq	%rcx, %rcx
	je	.L38
	movq	%rax, %rdi
	jmp	.L13
	.p2align 4,,10
	.p2align 3
.L18:
	movl	$-1, %eax
	ret
	.p2align 4,,10
	.p2align 3
.L38:
	leaq	24(%rax), %rdx
	cmpq	%rax, %r8
	je	.L11
	movq	24(%rax), %rsi
	movq	%rdx, %rax
	jmp	.L9
	.p2align 4,,10
	.p2align 3
.L11:
	movq	%r11, %r8
	addq	$1, %r12
	leaq	24(%r8), %r11
	cmpq	%r12, %r10
	jne	.L41
.L23:
	popq	%rbx
	xorl	%eax, %eax
	popq	%rbp
	popq	%r12
	ret
.L40:
	popq	%rbx
	movl	$-2, %eax
	popq	%rbp
	popq	%r12
	ret
	.size	spans, .-spans
	.p2align 4
	.type	vecwork, @function
vecwork:
	pushq	%r13
	pushq	%r12
	movq	%rdx, %r12
	pushq	%rbp
	pushq	%rbx
	subq	$104, %rsp
	movq	160(%rsp), %rax
	cmpq	%rax, %r9
	movq	%rax, %rdx
	cmovbe	%r9, %rdx
	cmpq	144(%rsp), %rdx
	jb	.L47
	movq	%rdi, (%rsp)
	movq	%rdi, %r13
	movq	%rsi, %rbx
	movq	%rsp, %rdi
	movq	152(%rsp), %rdx
	movq	%rsi, 8(%rsp)
	movl	$4, %esi
	movq	%rcx, %rbp
	movl	$0, 16(%rsp)
	movq	%r12, 24(%rsp)
	movq	%rcx, 32(%rsp)
	movl	$0, 40(%rsp)
	movq	%r8, 48(%rsp)
	movq	%r9, 56(%rsp)
	movl	$1, 64(%rsp)
	movq	%rdx, 72(%rsp)
	movq	%rax, 80(%rsp)
	movl	$1, 88(%rsp)
	call	spans
	testl	%eax, %eax
	jne	.L42
	testq	%rbx, %rbx
	je	.L44
	movabsq	$9218868437227405312, %rcx
	xorl	%edx, %edx
	jmp	.L45
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L59:
	addq	$1, %rdx
	cmpq	%rdx, %rbx
	je	.L44
.L45:
	movq	0(%r13,%rdx,8), %rsi
	andq	%rcx, %rsi
	cmpq	%rcx, %rsi
	jne	.L59
.L49:
	movl	$-4, %eax
.L42:
	addq	$104, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
	.p2align 4,,10
	.p2align 3
.L44:
	testq	%rbp, %rbp
	je	.L42
	movabsq	$9218868437227405312, %rcx
	xorl	%edx, %edx
	jmp	.L46
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L60:
	addq	$1, %rdx
	cmpq	%rdx, %rbp
	je	.L42
.L46:
	movq	(%r12,%rdx,8), %rsi
	andq	%rcx, %rsi
	cmpq	%rcx, %rsi
	jne	.L60
	jmp	.L49
.L47:
	movl	$-3, %eax
	jmp	.L42
	.size	vecwork, .-vecwork
	.p2align 4
	.type	triangular, @function
triangular:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movl	%r8d, -36(%rsp)
	testq	%rsi, %rsi
	je	.L62
	movl	%edx, %ebp
	movq	%rsi, %rdx
	leaq	-1(%rsi), %rbx
	movq	%rdi, %r11
	notq	%rdx
	leaq	(%r9,%rbx,8), %r14
	movq	%rbx, -24(%rsp)
	movq	%rsi, %rax
	leaq	0(,%rsi,8), %r8
	leaq	0(,%rdx,8), %rdi
	movl	%ecx, %r12d
	movq	%r14, %r10
	imulq	%r8, %rbx
	leaq	1(%rsi), %rdx
	movq	%rdi, -32(%rsp)
	imulq	%rsi, %rdx
	leaq	(%rbx,%r11), %rbx
	movq	%rbx, -8(%rsp)
	leaq	-8(%r11,%rdx,8), %r13
	cmpl	%ecx, %ebp
	je	.L88
	movsd	(%r14), %xmm0
	movq	-24(%rsp), %rcx
.L64:
	leaq	8(%r8), %rdi
	xorl	%ebx, %ebx
	xorl	%esi, %esi
	movq	%rdi, -16(%rsp)
	.p2align 4
	.p2align 3
.L70:
	movl	-36(%rsp), %edx
	testl	%edx, %edx
	jne	.L74
	movq	-16(%rsp), %rdi
	imulq	%rdi, %rcx
	divsd	(%r11,%rcx), %xmm0
.L74:
	movabsq	$9218868437227405312, %rdi
	movq	%xmm0, %rdx
	notq	%rdx
	testq	%rdi, %rdx
	je	.L79
	movq	-32(%rsp), %rcx
	leaq	1(%rsi), %rdi
	subq	$8, %r10
	addq	%rax, %rbx
	movsd	%xmm0, (%r14)
	addq	%rcx, %r13
	cmpq	%rdi, %rax
	je	.L62
	cmpl	%r12d, %ebp
	je	.L89
	movq	-24(%rsp), %rcx
	movq	%rax, %rdx
	movsd	(%r10), %xmm0
	movq	%r10, %r14
	subq	%rdi, %rdx
	subq	%rdi, %rcx
	cmpq	%rax, %rdx
	jnb	.L66
	testl	%r12d, %r12d
	je	.L71
	movq	%r13, %rsi
	.p2align 5
	.p2align 4
	.p2align 3
.L72:
	movsd	(%rsi), %xmm1
	mulsd	(%r9,%rdx,8), %xmm1
	addq	$1, %rdx
	addq	%r8, %rsi
	subsd	%xmm1, %xmm0
	cmpq	%rdx, %rax
	jne	.L72
.L66:
	movq	%rdi, %rsi
	jmp	.L70
	.p2align 4,,10
	.p2align 3
.L89:
	leaq	0(,%rdi,8), %rcx
	movsd	(%r9,%rdi,8), %xmm0
	leaq	(%r9,%rcx), %r14
	testl	%ebp, %ebp
	jne	.L77
	leaq	(%r11,%rbx,8), %r15
	xorl	%edx, %edx
	.p2align 5
	.p2align 4
	.p2align 3
.L69:
	movsd	(%r15,%rdx,8), %xmm1
	mulsd	(%r9,%rdx,8), %xmm1
	movq	%rdx, %rcx
	addq	$1, %rdx
	subsd	%xmm1, %xmm0
	cmpq	%rcx, %rsi
	jne	.L69
	movq	%rdi, %rsi
	movq	%rdi, %rcx
	jmp	.L70
	.p2align 4,,10
	.p2align 3
.L71:
	movq	-8(%rsp), %r15
	movq	%rbx, %rsi
	negq	%rsi
	leaq	(%r15,%rsi,8), %rsi
	.p2align 5
	.p2align 4
	.p2align 3
.L73:
	movsd	(%rsi,%rdx,8), %xmm1
	mulsd	(%r9,%rdx,8), %xmm1
	addq	$1, %rdx
	subsd	%xmm1, %xmm0
	cmpq	%rdx, %rax
	jne	.L73
	movq	%rdi, %rsi
	jmp	.L70
	.p2align 4,,10
	.p2align 3
.L77:
	addq	%r11, %rcx
	xorl	%edx, %edx
	.p2align 5
	.p2align 4
	.p2align 3
.L67:
	movsd	(%rcx), %xmm1
	mulsd	(%r9,%rdx,8), %xmm1
	movq	%rdx, %r15
	addq	%r8, %rcx
	addq	$1, %rdx
	subsd	%xmm1, %xmm0
	cmpq	%r15, %rsi
	jne	.L67
	movq	%rdi, %rsi
	movq	%rdi, %rcx
	jmp	.L70
.L62:
	popq	%rbx
	xorl	%eax, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L79:
	popq	%rbx
	movl	$-6, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L88:
	movsd	(%r9), %xmm0
	movq	%r9, %r14
	xorl	%ecx, %ecx
	jmp	.L64
	.size	triangular, .-triangular
	.p2align 4
	.type	fft_real_spectrum, @function
fft_real_spectrum:
	movsd	(%rdi), %xmm0
	movsd	8(%rdi), %xmm2
	movq	%rcx, %r8
	movapd	%xmm0, %xmm1
	subsd	%xmm2, %xmm0
	addsd	%xmm2, %xmm1
	testq	%rcx, %rcx
	je	.L91
	mulsd	(%rcx), %xmm1
	movsd	.LC1(%rip), %xmm6
	mulsd	8(%rcx), %xmm0
	unpcklpd	%xmm6, %xmm6
	movapd	%xmm1, %xmm2
	addsd	%xmm0, %xmm2
	subsd	%xmm0, %xmm1
	movapd	%xmm2, %xmm0
	unpcklpd	%xmm1, %xmm0
	mulpd	%xmm6, %xmm0
	movups	%xmm0, (%rdi)
	cmpq	$2, %rsi
	je	.L111
	movupd	16(%rcx), %xmm0
	movapd	.LC2(%rip), %xmm4
	movupd	16(%rdi), %xmm3
	movq	.LC3(%rip), %xmm5
	xorpd	%xmm4, %xmm0
	movapd	%xmm0, %xmm1
	movapd	%xmm3, %xmm2
	unpcklpd	%xmm0, %xmm1
	shufpd	$1, %xmm3, %xmm2
	unpckhpd	%xmm0, %xmm0
	xorpd	%xmm5, %xmm2
	mulpd	%xmm3, %xmm1
	mulpd	%xmm2, %xmm0
	addpd	%xmm1, %xmm0
.L93:
	movq	%rsi, %r9
	movups	%xmm0, 16(%rdi)
	shrq	$2, %r9
	cmpq	$7, %rsi
	jbe	.L111
	pushq	%rbp
	movsd	.LC1(%rip), %xmm6
	movq	%r9, %rax
	leaq	16(%rdx), %rsi
	pushq	%rbx
	salq	$4, %rax
	movq	.LC3(%rip), %xmm5
	movabsq	$-9223372036854775808, %r11
	leaq	(%rdx,%rax), %r10
	unpcklpd	%xmm6, %xmm6
	xorl	%edx, %edx
	.p2align 4
	.p2align 3
.L94:
	movq	%r9, %rax
	testq	%rdx, %r9
	je	.L97
	.p2align 4
	.p2align 4
	.p2align 3
.L95:
	xorq	%rax, %rdx
	shrq	%rax
	testq	%rax, %rdx
	jne	.L95
.L97:
	xorq	%rax, %rdx
	movq	%r11, %rax
	bsrq	%rdx, %rcx
	movq	%rdx, %rbp
	xorq	$63, %rcx
	salq	$4, %rbp
	shrq	%cl, %rax
	leaq	(%rdi,%rbp), %rbx
	subq	$1, %rax
	movupd	(%rbx), %xmm0
	xorq	%rdx, %rax
	salq	$4, %rax
	movapd	%xmm0, %xmm2
	leaq	(%rdi,%rax), %rcx
	movupd	(%rcx), %xmm1
	xorpd	%xmm4, %xmm1
	subpd	%xmm1, %xmm0
	addpd	%xmm1, %xmm2
	movupd	(%rsi), %xmm1
	xorpd	%xmm4, %xmm1
	mulpd	%xmm6, %xmm0
	shufpd	$1, %xmm1, %xmm1
	xorpd	%xmm5, %xmm1
	mulpd	%xmm6, %xmm2
	movapd	%xmm1, %xmm3
	xorpd	%xmm4, %xmm3
	movapd	%xmm3, %xmm8
	unpcklpd	%xmm3, %xmm8
	unpckhpd	%xmm3, %xmm3
	movapd	%xmm0, %xmm7
	shufpd	$1, %xmm0, %xmm7
	mulpd	%xmm8, %xmm0
	xorpd	%xmm5, %xmm7
	mulpd	%xmm7, %xmm3
	movapd	%xmm2, %xmm7
	addpd	%xmm3, %xmm0
	subpd	%xmm0, %xmm2
	addpd	%xmm0, %xmm7
	xorpd	%xmm4, %xmm2
	movapd	%xmm2, %xmm0
	testq	%r8, %r8
	je	.L96
	movupd	(%r8,%rbp), %xmm3
	movapd	%xmm7, %xmm8
	shufpd	$1, %xmm7, %xmm8
	xorpd	%xmm5, %xmm8
	movapd	%xmm3, %xmm2
	unpcklpd	%xmm3, %xmm2
	unpckhpd	%xmm3, %xmm3
	mulpd	%xmm8, %xmm3
	movapd	%xmm0, %xmm8
	mulpd	%xmm7, %xmm2
	movupd	(%r8,%rax), %xmm7
	shufpd	$1, %xmm0, %xmm8
	xorpd	%xmm5, %xmm8
	addpd	%xmm3, %xmm2
	movapd	%xmm7, %xmm3
	unpcklpd	%xmm7, %xmm3
	unpckhpd	%xmm7, %xmm7
	mulpd	%xmm0, %xmm3
	mulpd	%xmm8, %xmm7
	movapd	%xmm2, %xmm0
	addpd	%xmm7, %xmm3
	movapd	%xmm1, %xmm7
	unpcklpd	%xmm1, %xmm7
	unpckhpd	%xmm1, %xmm1
	xorpd	%xmm4, %xmm3
	subpd	%xmm3, %xmm2
	addpd	%xmm3, %xmm0
	mulpd	%xmm6, %xmm2
	mulpd	%xmm6, %xmm0
	movapd	%xmm2, %xmm3
	shufpd	$1, %xmm2, %xmm3
	mulpd	%xmm7, %xmm2
	xorpd	%xmm5, %xmm3
	movapd	%xmm0, %xmm7
	mulpd	%xmm3, %xmm1
	addpd	%xmm1, %xmm2
	subpd	%xmm2, %xmm0
	addpd	%xmm2, %xmm7
	xorpd	%xmm4, %xmm0
.L96:
	addq	$16, %rsi
	movups	%xmm7, (%rbx)
	movups	%xmm0, (%rcx)
	cmpq	%r10, %rsi
	jne	.L94
	popq	%rbx
	popq	%rbp
	ret
.L91:
	movsd	%xmm1, (%rdi)
	movsd	%xmm0, 8(%rdi)
	cmpq	$2, %rsi
	je	.L111
	movupd	16(%rdi), %xmm0
	movapd	.LC2(%rip), %xmm4
	xorpd	%xmm4, %xmm0
	jmp	.L93
.L111:
	ret
	.size	fft_real_spectrum, .-fft_real_spectrum
	.p2align 4
	.type	fft_packed_forward, @function
fft_packed_forward:
	movq	%rsi, %r10
	shrq	%r10
	cmpq	$1, %r10
	je	.L126
	movq	.LC3(%rip), %xmm6
	pushq	%r13
	movq	%rdx, %r11
	pushq	%r12
	movq	%rsi, %r12
	pushq	%rbp
	movq	%rdi, %rbp
	pushq	%rbx
	movq	%r10, %rbx
	.p2align 4
	.p2align 3
.L119:
	movq	%rbx, %r8
	movq	%r12, %rax
	xorl	%edx, %edx
	shrq	%rbx
	divq	%r8
	movq	%rbx, %rsi
	movq	%r8, %r9
	xorl	%r13d, %r13d
	salq	$4, %rsi
	salq	$4, %r9
	leaq	0(%rbp,%rsi), %rdi
	salq	$4, %rax
	.p2align 4
	.p2align 3
.L116:
	movq	%rdi, %rdx
	movq	%r11, %rcx
	subq	%rsi, %rdx
	.p2align 4
	.p2align 3
.L117:
	movupd	(%rdx), %xmm2
	movupd	(%rdx,%rsi), %xmm4
	addq	$16, %rdx
	movupd	(%rcx), %xmm5
	movupd	(%rcx), %xmm0
	addq	%rax, %rcx
	movapd	%xmm2, %xmm1
	addpd	%xmm4, %xmm2
	subpd	%xmm4, %xmm1
	unpcklpd	%xmm5, %xmm5
	unpckhpd	%xmm0, %xmm0
	movups	%xmm2, -16(%rdx)
	movapd	%xmm1, %xmm3
	shufpd	$1, %xmm1, %xmm3
	mulpd	%xmm5, %xmm1
	xorpd	%xmm6, %xmm3
	mulpd	%xmm3, %xmm0
	addpd	%xmm0, %xmm1
	movups	%xmm1, -16(%rdx,%rsi)
	cmpq	%rdx, %rdi
	jne	.L117
	addq	%r8, %r13
	addq	%r9, %rdi
	cmpq	%r10, %r13
	jb	.L116
	cmpq	$1, %rbx
	jne	.L119
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
.L126:
	ret
	.size	fft_packed_forward, .-fft_packed_forward
	.p2align 4
	.type	reduction, @function
reduction:
	testq	%r8, %r8
	je	.L157
	pushq	%r14
	xorl	%eax, %eax
	movl	%r9d, %r14d
	pushq	%r13
	movq	%rcx, %r13
	pushq	%r12
	movq	%rdx, %r12
	pushq	%rbp
	movq	%rsi, %rbp
	pushq	%rbx
	movq	%rdi, %rbx
	subq	$80, %rsp
	cmpl	$1, %r9d
	cmove	%rdx, %rax
	movq	%rdi, (%rsp)
	movq	%rsp, %rdi
	movq	%rsi, 24(%rsp)
	movl	$3, %esi
	movq	%rdx, 8(%rsp)
	movl	$0, 16(%rsp)
	movq	%rax, 32(%rsp)
	movl	$0, 40(%rsp)
	movq	%rcx, 48(%rsp)
	movq	%r8, 56(%rsp)
	movl	$1, 64(%rsp)
	call	spans
	movl	%eax, %edx
	testl	%eax, %eax
	jne	.L129
	movabsq	$9218868437227405312, %rcx
	xorl	%eax, %eax
	testq	%r12, %r12
	jne	.L132
	jmp	.L189
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L191:
	addq	$1, %rax
	cmpq	%rax, %r12
	je	.L190
.L132:
	movq	(%rbx,%rax,8), %rsi
	andq	%rcx, %rsi
	cmpq	%rcx, %rsi
	jne	.L191
	movl	$-4, %edx
.L129:
	addq	$80, %rsp
	movl	%edx, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
	.p2align 4,,10
	.p2align 3
.L190:
	cmpl	$1, %r14d
	je	.L192
	cmpl	$2, %r14d
	je	.L138
.L187:
	movq	.LC3(%rip), %xmm8
	pxor	%xmm7, %xmm7
	xorl	%eax, %eax
	pxor	%xmm5, %xmm5
	movapd	%xmm7, %xmm1
	movapd	%xmm8, %xmm9
	jmp	.L139
	.p2align 4,,10
	.p2align 3
.L194:
	subsd	%xmm4, %xmm1
	addq	$1, %rax
	addsd	%xmm0, %xmm1
	addsd	%xmm1, %xmm7
	cmpq	%rax, %r12
	je	.L193
.L166:
	movapd	%xmm4, %xmm1
.L139:
	movsd	(%rbx,%rax,8), %xmm0
	testl	%r14d, %r14d
	je	.L149
	mulsd	0(%rbp,%rax,8), %xmm0
.L149:
	movapd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	movapd	%xmm0, %xmm6
	cmpltsd	%xmm5, %xmm2
	xorpd	%xmm8, %xmm3
	xorpd	%xmm9, %xmm6
	movapd	%xmm0, %xmm4
	addsd	%xmm1, %xmm4
	andpd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm2
	orpd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	cmpltsd	%xmm5, %xmm2
	andpd	%xmm2, %xmm6
	andnpd	%xmm0, %xmm2
	orpd	%xmm6, %xmm2
	comisd	%xmm2, %xmm3
	jnb	.L194
	subsd	%xmm4, %xmm0
	addq	$1, %rax
	addsd	%xmm1, %xmm0
	addsd	%xmm0, %xmm7
	cmpq	%rax, %r12
	jne	.L166
.L193:
	movabsq	$9218868437227405312, %rax
	addsd	%xmm7, %xmm4
	movq	%xmm4, %rdi
	andq	%rdi, %rax
.L148:
	movabsq	$9218868437227405312, %rcx
	cmpq	%rcx, %rax
	je	.L195
.L133:
	movsd	%xmm4, 0(%r13)
	addq	$80, %rsp
	movl	%edx, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
	.p2align 4,,10
	.p2align 3
.L192:
	movabsq	$9218868437227405312, %rcx
	xorl	%eax, %eax
	jmp	.L136
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L196:
	addq	$1, %rax
	cmpq	%rax, %r12
	je	.L187
.L136:
	movq	0(%rbp,%rax,8), %rsi
	andq	%rcx, %rsi
	cmpq	%rcx, %rsi
	jne	.L196
	movl	$-4, %edx
	jmp	.L129
	.p2align 4,,10
	.p2align 3
.L138:
	movsd	.LC5(%rip), %xmm4
	pxor	%xmm2, %xmm2
	movq	.LC3(%rip), %xmm5
	leaq	(%rbx,%r12,8), %rax
	movapd	%xmm2, %xmm3
	movapd	%xmm4, %xmm0
	jmp	.L147
	.p2align 4,,10
	.p2align 3
.L180:
	ucomisd	%xmm3, %xmm1
	jp	.L142
	je	.L143
.L142:
	comisd	%xmm2, %xmm1
	jbe	.L181
.L197:
	divsd	%xmm1, %xmm2
	mulsd	%xmm2, %xmm0
	mulsd	%xmm2, %xmm0
	movapd	%xmm1, %xmm2
	addsd	%xmm4, %xmm0
.L143:
	addq	$8, %rbx
	cmpq	%rbx, %rax
	je	.L134
.L147:
	movsd	(%rbx), %xmm1
	comisd	%xmm1, %xmm3
	jbe	.L180
	xorpd	%xmm5, %xmm1
	comisd	%xmm2, %xmm1
	ja	.L197
.L181:
	divsd	%xmm2, %xmm1
	addq	$8, %rbx
	mulsd	%xmm1, %xmm1
	addsd	%xmm1, %xmm0
	cmpq	%rbx, %rax
	jne	.L147
.L134:
#APP
# 42 "/workspace/scratch/b6c22ab17477/work/Kru-R167/runtime/science160/kru_science160.c" 1
	sqrtsd %xmm0,%xmm4
# 0 "" 2
#NO_APP
	mulsd	%xmm2, %xmm4
	movabsq	$9218868437227405312, %rax
	movq	%xmm4, %rdi
	andq	%rdi, %rax
	jmp	.L148
.L189:
	cmpl	$1, %r14d
	je	.L160
	cmpl	$2, %r14d
	jne	.L160
	movsd	.LC5(%rip), %xmm0
	pxor	%xmm2, %xmm2
	jmp	.L134
.L160:
	pxor	%xmm4, %xmm4
	jmp	.L133
.L157:
	movl	$-3, %eax
	ret
.L195:
	movl	$-6, %edx
	jmp	.L129
	.size	reduction, .-reduction
	.p2align 4
	.type	merge, @function
merge:
	leaq	-1(%rsi), %rax
	shrq	$53, %rax
	jne	.L227
	pushq	%r15
	pushq	%r14
	pushq	%r13
	movq	%rcx, %r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$136, %rsp
	testq	%rcx, %rcx
	je	.L199
	movabsq	$9007199254740992, %rax
	movq	%rsi, %r14
	subq	%rsi, %rax
	cmpq	%rcx, %rax
	jb	.L199
	movl	192(%rsp), %eax
	leal	4(%rax), %ebx
	movslq	%ebx, %rbx
	cmpq	%rbx, %r9
	jb	.L213
	movq	%rdi, 48(%rsp)
	movq	%rdi, %rbp
	movl	$3, %esi
	movq	%rdx, %r12
	leaq	48(%rsp), %rdi
	movq	%rbx, 56(%rsp)
	movq	%r8, %r15
	movl	$0, 64(%rsp)
	movq	%rdx, 72(%rsp)
	movq	%rbx, 80(%rsp)
	movl	$0, 88(%rsp)
	movq	%r8, 96(%rsp)
	movq	%r9, 104(%rsp)
	movl	$1, 112(%rsp)
	call	spans
	movl	%eax, %edi
	testl	%eax, %eax
	jne	.L198
	movabsq	$9218868437227405312, %rdx
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L201:
	movq	0(%rbp,%rax,8), %rsi
	andq	%rdx, %rsi
	cmpq	%rdx, %rsi
	je	.L215
	addq	$1, %rax
	cmpq	%rbx, %rax
	jne	.L201
	movabsq	$9218868437227405312, %rdx
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L202:
	movq	(%r12,%rax,8), %rsi
	andq	%rdx, %rsi
	cmpq	%rdx, %rsi
	je	.L215
	addq	$1, %rax
	cmpq	%rbx, %rax
	jne	.L202
	movl	192(%rsp), %eax
	testl	%eax, %eax
	je	.L230
	movsd	16(%rbp), %xmm3
	pxor	%xmm0, %xmm0
	comisd	%xmm3, %xmm0
	ja	.L199
	movsd	32(%rbp), %xmm5
	comisd	%xmm5, %xmm0
	ja	.L199
	movsd	16(%r12), %xmm7
	comisd	%xmm7, %xmm0
	ja	.L199
	movsd	32(%r12), %xmm6
	comisd	%xmm6, %xmm0
	ja	.L199
	pxor	%xmm1, %xmm1
	leaq	(%r14,%r13), %rcx
	pxor	%xmm0, %xmm0
	movupd	0(%rbp), %xmm8
	cvtsi2sdq	%rcx, %xmm0
	movupd	(%r12), %xmm2
	addsd	%xmm7, %xmm3
	movsd	(%r12), %xmm4
	cvtsi2sdq	%r13, %xmm1
	subsd	0(%rbp), %xmm4
	subpd	%xmm8, %xmm2
	addsd	%xmm6, %xmm5
	divsd	%xmm0, %xmm1
	pxor	%xmm0, %xmm0
	cvtsi2sdq	%r14, %xmm0
	mulsd	%xmm1, %xmm0
	unpcklpd	%xmm1, %xmm1
	mulpd	%xmm2, %xmm1
	unpcklpd	%xmm0, %xmm0
	addpd	%xmm8, %xmm1
	mulpd	%xmm2, %xmm0
	unpckhpd	%xmm2, %xmm2
	movaps	%xmm1, (%rsp)
	movsd	24(%rbp), %xmm1
	addsd	24(%r12), %xmm1
	unpcklpd	%xmm1, %xmm3
	movapd	%xmm4, %xmm1
	unpcklpd	%xmm1, %xmm1
	mulpd	%xmm0, %xmm1
	unpckhpd	%xmm0, %xmm0
	mulsd	%xmm0, %xmm2
	addpd	%xmm1, %xmm3
	addsd	%xmm2, %xmm5
	movaps	%xmm3, 16(%rsp)
	movsd	%xmm5, 32(%rsp)
.L208:
	movabsq	$9218868437227405312, %rdx
	xorl	%eax, %eax
	movq	%rsp, %rcx
	.p2align 5
	.p2align 4
	.p2align 3
.L206:
	movq	(%rcx,%rax,8), %rsi
	andq	%rdx, %rsi
	cmpq	%rdx, %rsi
	je	.L216
	addq	$1, %rax
	cmpq	%rbx, %rax
	jne	.L206
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L207:
	movsd	(%rcx,%rax,8), %xmm0
	movsd	%xmm0, (%r15,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L207
.L198:
	addq	$136, %rsp
	movl	%edi, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L215:
	movl	$-4, %edi
	jmp	.L198
	.p2align 4,,10
	.p2align 3
.L230:
	movsd	8(%rbp), %xmm3
	pxor	%xmm0, %xmm0
	comisd	%xmm3, %xmm0
	ja	.L199
	movsd	8(%r12), %xmm9
	comisd	%xmm9, %xmm0
	ja	.L199
	movsd	16(%rbp), %xmm5
	movsd	0(%rbp), %xmm2
	comisd	%xmm2, %xmm5
	ja	.L199
	movsd	24(%rbp), %xmm4
	comisd	%xmm4, %xmm2
	ja	.L199
	movsd	16(%r12), %xmm6
	movsd	(%r12), %xmm1
	comisd	%xmm1, %xmm6
	ja	.L199
	movsd	24(%r12), %xmm7
	comisd	%xmm7, %xmm1
	ja	.L199
	pxor	%xmm8, %xmm8
	leaq	(%r14,%r13), %rcx
	pxor	%xmm0, %xmm0
	cvtsi2sdq	%rcx, %xmm0
	subsd	%xmm2, %xmm1
	cvtsi2sdq	%r13, %xmm8
	addsd	%xmm9, %xmm3
	minsd	%xmm6, %xmm5
	maxsd	%xmm7, %xmm4
	divsd	%xmm0, %xmm8
	movapd	%xmm8, %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm0, %xmm2
	pxor	%xmm0, %xmm0
	cvtsi2sdq	%r14, %xmm0
	mulsd	%xmm8, %xmm0
	mulsd	%xmm1, %xmm0
	mulsd	%xmm1, %xmm0
	movapd	%xmm2, %xmm1
	addsd	%xmm3, %xmm0
	unpcklpd	%xmm0, %xmm1
	movapd	%xmm5, %xmm0
	unpcklpd	%xmm4, %xmm0
	movaps	%xmm1, (%rsp)
	movaps	%xmm0, 16(%rsp)
	jmp	.L208
	.p2align 4,,10
	.p2align 3
.L216:
	movl	$-6, %edi
	jmp	.L198
.L199:
	movl	$-1, %edi
	jmp	.L198
.L213:
	movl	$-3, %edi
	jmp	.L198
.L227:
	orl	$-1, %eax
	ret
	.size	merge, .-merge
	.p2align 4
	.type	moments, @function
moments:
	leaq	-1(%rdx), %rax
	shrq	$53, %rax
	jne	.L284
	pushq	%r15
	pushq	%r14
	movl	%r9d, %r14d
	pushq	%r13
	movq	%rcx, %r13
	pushq	%r12
	movq	%rdx, %r12
	pushq	%rbp
	movq	%rsi, %rbp
	pushq	%rbx
	movq	%rdi, %rbx
	subq	$200, %rsp
	testl	%r9d, %r9d
	jne	.L336
	cmpq	$3, %r8
	jbe	.L286
	movl	$4, %r15d
	xorl	%eax, %eax
.L234:
	leaq	112(%rsp), %rdi
	movl	$3, %esi
	movq	%rbx, 112(%rsp)
	movq	%r12, 120(%rsp)
	movl	$0, 128(%rsp)
	movq	%rbp, 136(%rsp)
	movq	%rax, 144(%rsp)
	movl	$0, 152(%rsp)
	movq	%r13, 160(%rsp)
	movq	%r8, 168(%rsp)
	movl	$1, 176(%rsp)
	call	spans
	movl	%eax, %ecx
	testl	%eax, %eax
	jne	.L231
	leaq	0(,%r12,8), %r8
	movq	%rbx, %rax
	movabsq	$9218868437227405312, %rdx
	leaq	(%rbx,%r8), %rdi
	.p2align 5
	.p2align 4
	.p2align 3
.L235:
	movq	(%rax), %rsi
	andq	%rdx, %rsi
	cmpq	%rdx, %rsi
	je	.L288
	addq	$8, %rax
	cmpq	%rdi, %rax
	jne	.L235
	testl	%r14d, %r14d
	je	.L337
	movq	%rbp, %rax
	leaq	0(%rbp,%r8), %rdi
	movabsq	$9218868437227405312, %rdx
	.p2align 5
	.p2align 4
	.p2align 3
.L237:
	movq	(%rax), %rsi
	andq	%rdx, %rsi
	cmpq	%rdx, %rsi
	je	.L288
	addq	$8, %rax
	cmpq	%rdi, %rax
	jne	.L237
	movsd	(%rbx), %xmm7
	movsd	%xmm7, 24(%rsp)
	movsd	0(%rbp), %xmm7
	movsd	%xmm7, 56(%rsp)
.L281:
	movsd	24(%rsp), %xmm13
	pxor	%xmm4, %xmm4
	xorl	%edx, %edx
	movq	$0x000000000, 40(%rsp)
	movq	$0x000000000, (%rsp)
	movapd	%xmm4, %xmm7
	movapd	%xmm4, %xmm1
	movapd	%xmm4, %xmm6
	movsd	%xmm13, 8(%rsp)
	movapd	%xmm4, %xmm12
	movapd	%xmm4, %xmm8
	movapd	%xmm4, %xmm10
	movq	$0x000000000, 48(%rsp)
	movapd	%xmm4, %xmm2
	movsd	%xmm4, 16(%rsp)
	movsd	%xmm4, 32(%rsp)
	jmp	.L276
	.p2align 4,,10
	.p2align 3
.L340:
	subsd	%xmm8, %xmm10
	addsd	%xmm5, %xmm10
	addsd	%xmm10, %xmm12
.L245:
	movapd	%xmm8, %xmm10
	movapd	%xmm15, %xmm0
	movapd	%xmm1, %xmm15
	addsd	%xmm12, %xmm10
	cmpltsd	%xmm2, %xmm15
	movapd	%xmm1, %xmm14
	xorpd	.LC3(%rip), %xmm14
	subsd	%xmm10, %xmm0
	andpd	%xmm15, %xmm14
	andnpd	%xmm1, %xmm15
	movapd	%xmm14, %xmm5
	orpd	%xmm15, %xmm5
	mulsd	%xmm3, %xmm0
	movq	%xmm5, %rax
	movq	%rax, %xmm15
	movapd	%xmm0, %xmm5
	xorpd	.LC3(%rip), %xmm5
	movapd	%xmm0, %xmm11
	addsd	%xmm1, %xmm11
	movq	%xmm5, %rsi
	movapd	%xmm0, %xmm5
	cmpltsd	%xmm2, %xmm5
	movq	%rsi, %xmm14
	andpd	%xmm5, %xmm14
	andnpd	%xmm0, %xmm5
	orpd	%xmm14, %xmm5
	comisd	%xmm5, %xmm15
	jb	.L327
	subsd	%xmm11, %xmm1
	addsd	%xmm0, %xmm1
	addsd	(%rsp), %xmm1
	movsd	%xmm1, (%rsp)
.L252:
	movapd	%xmm4, %xmm5
	maxsd	8(%rsp), %xmm4
	minsd	%xmm13, %xmm5
	movsd	%xmm4, 8(%rsp)
	movapd	%xmm5, %xmm13
	testl	%r14d, %r14d
	jne	.L338
.L255:
	cmpq	%r12, %rdx
	je	.L339
.L299:
	movapd	%xmm11, %xmm1
.L276:
	movsd	(%rbx,%rdx,8), %xmm4
	pxor	%xmm9, %xmm9
	addq	$1, %rdx
	cvtsi2sdq	%rdx, %xmm9
	movapd	%xmm4, %xmm15
	subsd	24(%rsp), %xmm15
	movapd	%xmm15, %xmm3
	subsd	%xmm10, %xmm3
	movapd	%xmm8, %xmm10
	movapd	%xmm10, %xmm11
	movapd	%xmm10, %xmm0
	xorpd	.LC3(%rip), %xmm0
	cmpltsd	%xmm2, %xmm11
	movapd	%xmm3, %xmm5
	divsd	%xmm9, %xmm5
	andpd	%xmm11, %xmm0
	andnpd	%xmm10, %xmm11
	orpd	%xmm11, %xmm0
	movapd	%xmm5, %xmm11
	movapd	%xmm5, %xmm14
	addsd	%xmm5, %xmm8
	xorpd	.LC3(%rip), %xmm14
	cmpltsd	%xmm2, %xmm11
	andpd	%xmm11, %xmm14
	andnpd	%xmm5, %xmm11
	orpd	%xmm14, %xmm11
	comisd	%xmm11, %xmm0
	jnb	.L340
	subsd	%xmm8, %xmm5
	addsd	%xmm10, %xmm5
	addsd	%xmm5, %xmm12
	jmp	.L245
	.p2align 4,,10
	.p2align 3
.L336:
	cmpq	$4, %r8
	jbe	.L286
	movq	%rdx, %rax
	movl	$5, %r15d
	jmp	.L234
	.p2align 4,,10
	.p2align 3
.L327:
	subsd	%xmm11, %xmm0
	addsd	%xmm1, %xmm0
	addsd	(%rsp), %xmm0
	movsd	%xmm0, (%rsp)
	jmp	.L252
	.p2align 4,,10
	.p2align 3
.L338:
	movsd	16(%rsp), %xmm1
	movsd	-8(%rbp,%rdx,8), %xmm0
	subsd	56(%rsp), %xmm0
	addsd	%xmm6, %xmm1
	movapd	%xmm0, %xmm15
	subsd	%xmm1, %xmm15
	movapd	%xmm15, %xmm4
	divsd	%xmm9, %xmm4
	movapd	%xmm6, %xmm9
	xorpd	.LC3(%rip), %xmm9
	movq	%xmm9, %rdi
	movapd	%xmm6, %xmm9
	cmpltsd	%xmm2, %xmm9
	movq	%xmm9, %rsi
	movq	%rdi, %xmm9
	movq	%rsi, %xmm14
	andpd	%xmm14, %xmm9
	movq	%xmm9, %rdi
	movq	%rsi, %xmm9
	andnpd	%xmm6, %xmm9
	movq	%xmm9, %rsi
	movq	%rdi, %xmm9
	movq	%rsi, %xmm14
	orpd	%xmm14, %xmm9
	movq	%xmm9, %rsi
	movapd	%xmm4, %xmm1
	addsd	%xmm6, %xmm4
	movapd	%xmm1, %xmm14
	movapd	%xmm1, %xmm9
	xorpd	.LC3(%rip), %xmm9
	cmpltsd	%xmm2, %xmm14
	andpd	%xmm14, %xmm9
	andnpd	%xmm1, %xmm14
	orpd	%xmm9, %xmm14
	movq	%rsi, %xmm9
	comisd	%xmm14, %xmm9
	jb	.L328
	subsd	%xmm4, %xmm6
	addsd	%xmm1, %xmm6
	addsd	16(%rsp), %xmm6
	movsd	%xmm6, 16(%rsp)
.L262:
	movsd	16(%rsp), %xmm1
	movapd	%xmm7, %xmm14
	cmpltsd	%xmm2, %xmm14
	addsd	%xmm4, %xmm1
	subsd	%xmm1, %xmm0
	movapd	%xmm7, %xmm1
	xorpd	.LC3(%rip), %xmm1
	andpd	%xmm14, %xmm1
	andnpd	%xmm7, %xmm14
	mulsd	%xmm0, %xmm3
	orpd	%xmm1, %xmm14
	movapd	%xmm3, %xmm6
	xorpd	.LC3(%rip), %xmm6
	movapd	%xmm3, %xmm9
	addsd	%xmm7, %xmm9
	movq	%xmm6, %rsi
	movapd	%xmm3, %xmm6
	cmpltsd	%xmm2, %xmm6
	movq	%rsi, %xmm1
	andpd	%xmm6, %xmm1
	andnpd	%xmm3, %xmm6
	orpd	%xmm1, %xmm6
	comisd	%xmm6, %xmm14
	jb	.L329
	subsd	%xmm9, %xmm7
	addsd	%xmm3, %xmm7
	addsd	48(%rsp), %xmm7
	movsd	%xmm7, 48(%rsp)
.L269:
	mulsd	%xmm0, %xmm15
	movsd	32(%rsp), %xmm0
	movapd	%xmm0, %xmm6
	movapd	%xmm0, %xmm7
	xorpd	.LC3(%rip), %xmm7
	cmpltsd	%xmm2, %xmm6
	movapd	%xmm0, %xmm3
	movapd	%xmm15, %xmm1
	addsd	%xmm15, %xmm3
	andpd	%xmm6, %xmm7
	cmpltsd	%xmm2, %xmm1
	andnpd	%xmm0, %xmm6
	orpd	%xmm7, %xmm6
	movapd	%xmm15, %xmm7
	xorpd	.LC3(%rip), %xmm7
	andpd	%xmm1, %xmm7
	andnpd	%xmm15, %xmm1
	orpd	%xmm7, %xmm1
	comisd	%xmm1, %xmm6
	jb	.L330
	subsd	%xmm3, %xmm0
	movsd	%xmm3, 32(%rsp)
	movapd	%xmm9, %xmm7
	movapd	%xmm4, %xmm6
	addsd	%xmm15, %xmm0
	addsd	40(%rsp), %xmm0
	movsd	%xmm0, 40(%rsp)
	cmpq	%r12, %rdx
	jne	.L299
	.p2align 4
	.p2align 3
.L339:
	addsd	24(%rsp), %xmm10
	addsd	(%rsp), %xmm11
	movsd	32(%rsp), %xmm4
	movsd	%xmm10, 64(%rsp)
	testl	%r14d, %r14d
	je	.L277
	movsd	48(%rsp), %xmm0
	addsd	16(%rsp), %xmm6
	addsd	40(%rsp), %xmm4
	addsd	56(%rsp), %xmm6
	addsd	%xmm7, %xmm0
	unpcklpd	%xmm11, %xmm6
	unpcklpd	%xmm4, %xmm0
	movups	%xmm6, 72(%rsp)
	movups	%xmm0, 88(%rsp)
.L278:
	movabsq	$9218868437227405312, %rdx
	leaq	64(%rsp), %rdi
	movq	%rdi, %rax
	leaq	(%rdi,%r15,8), %r8
	.p2align 5
	.p2align 4
	.p2align 3
.L279:
	movq	(%rax), %rsi
	andq	%rdx, %rsi
	cmpq	%rdx, %rsi
	je	.L300
	addq	$8, %rax
	cmpq	%rax, %r8
	jne	.L279
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L280:
	movsd	(%rdi,%rax,8), %xmm0
	movsd	%xmm0, 0(%r13,%rax,8)
	addq	$1, %rax
	cmpq	%r15, %rax
	jne	.L280
.L231:
	addq	$200, %rsp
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
.L330:
	subsd	%xmm3, %xmm15
	addsd	32(%rsp), %xmm15
	movapd	%xmm9, %xmm7
	movsd	%xmm3, 32(%rsp)
	addsd	40(%rsp), %xmm15
	movapd	%xmm4, %xmm6
	movsd	%xmm15, 40(%rsp)
	jmp	.L255
	.p2align 4,,10
	.p2align 3
.L329:
	subsd	%xmm9, %xmm3
	addsd	%xmm7, %xmm3
	addsd	48(%rsp), %xmm3
	movsd	%xmm3, 48(%rsp)
	jmp	.L269
	.p2align 4,,10
	.p2align 3
.L328:
	subsd	%xmm4, %xmm1
	addsd	%xmm6, %xmm1
	addsd	16(%rsp), %xmm1
	movsd	%xmm1, 16(%rsp)
	jmp	.L262
	.p2align 4,,10
	.p2align 3
.L288:
	movl	$-4, %ecx
	jmp	.L231
	.p2align 4,,10
	.p2align 3
.L337:
	movq	$0x000000000, 56(%rsp)
	movsd	(%rbx), %xmm7
	movsd	%xmm7, 24(%rsp)
	jmp	.L281
	.p2align 4,,10
	.p2align 3
.L277:
	movsd	8(%rsp), %xmm7
	unpcklpd	%xmm5, %xmm11
	movups	%xmm11, 72(%rsp)
	movsd	%xmm7, 88(%rsp)
	jmp	.L278
	.p2align 4,,10
	.p2align 3
.L300:
	movl	$-6, %ecx
	jmp	.L231
.L286:
	movl	$-3, %ecx
	jmp	.L231
.L284:
	movl	$-1, %eax
	ret
	.size	moments, .-moments
	.p2align 4
	.type	csr, @function
csr:
	pushq	%r15
	movq	%r8, %r15
	pushq	%r14
	movq	%rdx, %r14
	pushq	%r13
	movq	%rdi, %r13
	movabsq	$576460752303423486, %rdi
	pushq	%r12
	movq	%rsi, %r12
	leaq	-1(%r15), %rsi
	pushq	%rbp
	pushq	%rbx
	movq	%rcx, %rbx
	subq	$168, %rsp
	movq	224(%rsp), %r8
	movq	240(%rsp), %rax
	movq	248(%rsp), %rcx
	movq	256(%rsp), %rdx
	cmpq	%rsi, %rdi
	jb	.L347
	movabsq	$1152921504606846973, %rdi
	leaq	-1(%rbx), %rsi
	cmpq	%rsi, %rdi
	jb	.L347
	movl	264(%rsp), %edi
	movq	%r9, %rbp
	testl	%edi, %edi
	jne	.L429
	movq	%rbx, %r9
	movq	%rbx, %rsi
.L345:
	cmpq	%r9, %rax
	movq	%r9, (%rsp)
	jb	.L382
	cmpq	%rsi, %rdx
	jb	.L382
	leaq	1(%rbx), %rsi
	movq	232(%rsp), %rdi
	movq	%rbx, %r10
	movq	%r13, 16(%rsp)
	movq	%rsi, 24(%rsp)
	movl	264(%rsp), %esi
	movq	%rdi, 112(%rsp)
	leaq	16(%rsp), %rdi
	testl	%esi, %esi
	movl	$6, %esi
	movq	%r12, 40(%rsp)
	cmove	%r15, %r10
	movl	$0, 32(%rsp)
	movq	%rbp, 48(%rsp)
	movl	$0, 56(%rsp)
	movq	%r14, 64(%rsp)
	movq	%rbp, 72(%rsp)
	movl	$0, 80(%rsp)
	movq	%r8, 88(%rsp)
	movq	%r8, 224(%rsp)
	movq	%r10, 96(%rsp)
	movq	%r10, 8(%rsp)
	movl	$0, 104(%rsp)
	movq	%rax, 120(%rsp)
	movl	$1, 128(%rsp)
	movq	%rcx, 136(%rsp)
	movq	%rcx, 248(%rsp)
	movq	%rdx, 144(%rsp)
	movl	$1, 152(%rsp)
	call	spans
	movl	%eax, %r11d
	testl	%eax, %eax
	jne	.L341
	movq	0(%r13), %rdi
	testq	%rdi, %rdi
	jne	.L347
	cmpq	%rbp, 0(%r13,%rbx,8)
	jne	.L347
	movq	(%rsp), %r9
	movq	8(%rsp), %r10
	xorl	%eax, %eax
	xorl	%edx, %edx
	movq	224(%rsp), %r8
	movq	248(%rsp), %rcx
	.p2align 4
	.p2align 3
.L348:
	addq	$1, %rdx
	movq	%rax, %rsi
	movq	0(%r13,%rdx,8), %rax
	cmpq	%rsi, %rax
	jb	.L347
	cmpq	%rax, %rbp
	jb	.L347
	cmpq	%rbx, %rdx
	jb	.L348
	testq	%rbp, %rbp
	je	.L349
	xorl	%eax, %eax
	jmp	.L350
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L431:
	leaq	1(%rax), %rdx
	cmpq	%rdx, %rbp
	je	.L430
	movq	%rdx, %rax
.L350:
	cmpq	%r15, (%r12,%rax,8)
	jb	.L431
	.p2align 4
	.p2align 3
.L347:
	movl	$-1, %r11d
.L341:
	addq	$168, %rsp
	movl	%r11d, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L429:
	leaq	(%r15,%r15), %rsi
	movq	%r15, %r9
	jmp	.L345
	.p2align 4,,10
	.p2align 3
.L349:
	movq	%r8, %rax
	leaq	(%r8,%r10,8), %rbp
	movq	%r8, %rdx
	movabsq	$9218868437227405312, %rsi
	.p2align 5
	.p2align 4
	.p2align 3
.L352:
	movq	(%rdx), %r10
	andq	%rsi, %r10
	cmpq	%rsi, %r10
	je	.L387
	addq	$8, %rdx
	cmpq	%rdx, %rbp
	jne	.L352
	movl	264(%rsp), %edx
	testl	%edx, %edx
	jne	.L380
	movq	.LC3(%rip), %xmm7
	xorl	%esi, %esi
	pxor	%xmm5, %xmm5
	movapd	%xmm7, %xmm8
	.p2align 4
	.p2align 3
.L377:
	movq	0(%r13,%rsi,8), %rax
	addq	$1, %rsi
	movq	0(%r13,%rsi,8), %rdx
	cmpq	%rdx, %rax
	jnb	.L390
	pxor	%xmm9, %xmm9
	movapd	%xmm9, %xmm4
	jmp	.L376
	.p2align 4,,10
	.p2align 3
.L433:
	subsd	%xmm4, %xmm1
	addq	$1, %rax
	addsd	%xmm0, %xmm1
	addsd	%xmm1, %xmm9
	cmpq	%rax, %rdx
	je	.L432
.L376:
	movq	(%r12,%rax,8), %r10
	movapd	%xmm4, %xmm1
	movapd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	movsd	(%r8,%r10,8), %xmm0
	mulsd	(%r14,%rax,8), %xmm0
	cmpltsd	%xmm5, %xmm2
	xorpd	%xmm7, %xmm3
	andpd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm2
	orpd	%xmm2, %xmm3
	movapd	%xmm0, %xmm6
	movapd	%xmm0, %xmm2
	addsd	%xmm0, %xmm4
	cmpltsd	%xmm5, %xmm6
	xorpd	%xmm8, %xmm2
	andpd	%xmm6, %xmm2
	andnpd	%xmm0, %xmm6
	orpd	%xmm6, %xmm2
	comisd	%xmm2, %xmm3
	jnb	.L433
	subsd	%xmm4, %xmm0
	addq	$1, %rax
	addsd	%xmm1, %xmm0
	addsd	%xmm0, %xmm9
	cmpq	%rax, %rdx
	jne	.L376
.L432:
	addsd	%xmm9, %xmm4
.L368:
	movsd	%xmm4, -8(%rcx,%rsi,8)
	cmpq	%rbx, %rsi
	jb	.L377
.L378:
	movq	%rcx, %rax
	leaq	(%rcx,%r9,8), %r8
	movabsq	$9218868437227405312, %rdx
	.p2align 5
	.p2align 4
	.p2align 3
.L367:
	movq	(%rax), %rsi
	andq	%rdx, %rsi
	cmpq	%rdx, %rsi
	je	.L393
	addq	$8, %rax
	cmpq	%r8, %rax
	jne	.L367
	movq	232(%rsp), %rax
	.p2align 5
	.p2align 4
	.p2align 3
.L379:
	movsd	(%rcx,%rdi,8), %xmm0
	movsd	%xmm0, (%rax,%rdi,8)
	addq	$1, %rdi
	cmpq	%rdi, %r9
	jne	.L379
	jmp	.L341
	.p2align 4,,10
	.p2align 3
.L430:
	movabsq	$9218868437227405312, %rsi
	xorl	%edx, %edx
	jmp	.L351
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L434:
	leaq	1(%rdx), %rbp
	cmpq	%rdx, %rax
	je	.L349
	movq	%rbp, %rdx
.L351:
	movq	(%r14,%rdx,8), %rbp
	andq	%rsi, %rbp
	cmpq	%rsi, %rbp
	jne	.L434
.L387:
	movl	$-4, %r11d
	jmp	.L341
.L380:
	leaq	(%r15,%r15), %rsi
	movl	$1, %edx
	movq	$0x000000000, (%rcx)
	cmpq	%rsi, %rdx
	jnb	.L421
	movl	$1, %r8d
	testq	%r8, %r8
	je	.L354
	movl	$2, %edx
	movq	$0x000000000, 8(%rcx)
	cmpq	%rsi, %rdx
	jnb	.L421
	.p2align 5
	.p2align 4
	.p2align 3
.L354:
	movq	$0x000000000, (%rcx,%rdx,8)
	movq	$0x000000000, 8(%rcx,%rdx,8)
	addq	$2, %rdx
	cmpq	%rsi, %rdx
	jb	.L354
.L421:
	movq	.LC3(%rip), %xmm7
	xorl	%r8d, %r8d
	pxor	%xmm4, %xmm4
	movapd	%xmm7, %xmm8
	.p2align 4
	.p2align 3
.L356:
	movq	0(%r13,%r8,8), %rdx
	addq	$1, %r8
	movq	0(%r13,%r8,8), %rbp
	cmpq	%rbp, %rdx
	jb	.L355
	jmp	.L365
	.p2align 4,,10
	.p2align 3
.L435:
	subsd	%xmm6, %xmm1
	addsd	%xmm0, %xmm1
	addsd	%xmm1, %xmm5
.L364:
	addq	$1, %rdx
	movsd	%xmm5, (%r10)
	movsd	%xmm6, (%rsi)
	cmpq	%rbp, %rdx
	je	.L365
.L355:
	movq	(%r12,%rdx,8), %rsi
	movsd	(%r14,%rdx,8), %xmm0
	mulsd	(%rax), %xmm0
	leaq	(%rsi,%r15), %r10
	leaq	(%rcx,%rsi,8), %rsi
	movsd	(%rsi), %xmm1
	leaq	(%rcx,%r10,8), %r10
	movapd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	cmpltsd	%xmm4, %xmm2
	xorpd	%xmm7, %xmm3
	movapd	%xmm0, %xmm5
	cmpltsd	%xmm4, %xmm5
	movapd	%xmm0, %xmm6
	addsd	%xmm1, %xmm6
	andpd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm2
	orpd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	xorpd	%xmm8, %xmm2
	andpd	%xmm5, %xmm2
	andnpd	%xmm0, %xmm5
	orpd	%xmm5, %xmm2
	movsd	(%r10), %xmm5
	comisd	%xmm2, %xmm3
	jnb	.L435
	subsd	%xmm6, %xmm0
	addsd	%xmm1, %xmm0
	addsd	%xmm0, %xmm5
	jmp	.L364
	.p2align 4,,10
	.p2align 3
.L365:
	addq	$8, %rax
	cmpq	%rbx, %r8
	jb	.L356
	leaq	(%rcx,%r15,8), %rdx
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L366:
	movsd	(%rcx,%rax,8), %xmm0
	addsd	(%rdx,%rax,8), %xmm0
	movsd	%xmm0, (%rcx,%rax,8)
	addq	$1, %rax
	cmpq	%r15, %rax
	jb	.L366
	jmp	.L378
.L393:
	movl	$-6, %r11d
	jmp	.L341
.L390:
	pxor	%xmm4, %xmm4
	jmp	.L368
.L382:
	movl	$-3, %r11d
	jmp	.L341
	.size	csr, .-csr
	.p2align 4
	.globl	kru_sci160_lu
	.type	kru_sci160_lu, @function
kru_sci160_lu:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movq	%rsi, %rbx
	movl	$-1, %esi
	subq	$184, %rsp
	movq	%rdx, 16(%rsp)
	movq	240(%rsp), %rbp
	testq	%rbx, %rbx
	je	.L436
	movq	%rdi, %r13
	movq	%rcx, %rdi
	movq	%rdx, %r14
	xorl	%edx, %edx
	movabsq	$1152921504606846975, %rcx
	movq	%rcx, %rax
	divq	%rbx
	cmpq	%rbx, %rax
	jb	.L436
	movq	%rbx, %r12
	subq	%rbx, %rcx
	imulq	%rbx, %r12
	cmpq	%r12, %rcx
	jb	.L436
	cmpq	%r12, %rdi
	jb	.L475
	cmpq	%rbx, %r9
	jb	.L475
	leaq	(%r12,%rbx), %rax
	cmpq	%rax, 248(%rsp)
	jb	.L475
	movq	248(%rsp), %rax
	movq	%rdi, 112(%rsp)
	movl	$4, %esi
	leaq	80(%rsp), %rdi
	movq	%r13, 80(%rsp)
	movq	%r12, 88(%rsp)
	movl	$0, 96(%rsp)
	movq	%r14, 104(%rsp)
	movl	$1, 120(%rsp)
	movq	%r8, 128(%rsp)
	movq	%r8, 8(%rsp)
	movq	%r9, 136(%rsp)
	movl	$1, 144(%rsp)
	movq	%rbp, 152(%rsp)
	movq	%rax, 160(%rsp)
	movl	$1, 168(%rsp)
	call	spans
	movl	%eax, %esi
	testl	%eax, %eax
	jne	.L436
	leaq	0(,%r12,8), %rdi
	testq	%r12, %r12
	movq	8(%rsp), %r10
	movq	%r13, %rax
	movabsq	$9218868437227405312, %rdx
	leaq	0(%r13,%rdi), %r8
	jne	.L440
	jmp	.L500
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L502:
	addq	$8, %rax
	cmpq	%r8, %rax
	je	.L501
.L440:
	movq	(%rax), %rcx
	andq	%rdx, %rcx
	cmpq	%rdx, %rcx
	jne	.L502
	movl	$-4, %esi
.L436:
	addq	$184, %rsp
	movl	%esi, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L501:
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L441:
	movsd	0(%r13,%rax,8), %xmm0
	movsd	%xmm0, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r12
	jne	.L441
.L442:
	movq	%rbx, %rdx
	addq	%rbp, %rdi
	movq	%rbx, 8(%rsp)
	movq	%rbp, %r13
	salq	$4, %rdx
	movq	%rdi, 24(%rsp)
	xorl	%r8d, %r8d
	xorl	%r11d, %r11d
	leaq	8(,%rbx,8), %rax
	leaq	(%rdx,%rbp), %rdi
	movq	%rbp, 48(%rsp)
	movq	.LC3(%rip), %xmm4
	movl	%esi, 68(%rsp)
	leaq	0(,%rbx,8), %rcx
	pxor	%xmm3, %xmm3
	movabsq	$9218868437227405312, %r14
	movq	%rax, 32(%rsp)
	movapd	%xmm4, %xmm5
	movq	%rdi, 40(%rsp)
	movq	%r12, 56(%rsp)
	movq	%r10, 72(%rsp)
.L439:
	leaq	1(%r11), %r15
	cmpq	%rbx, %r15
	jnb	.L443
	movq	8(%rsp), %rsi
	leaq	0(%r13,%rcx), %rax
	movq	%r15, %rdx
	movq	%r11, %r10
	jmp	.L449
	.p2align 4,,10
	.p2align 3
.L503:
	addq	$1, %rdx
	movq	%r9, %r12
	addq	%rcx, %rax
	addq	%rbx, %rsi
	cmpq	%rdx, %rbx
	je	.L450
.L449:
	movsd	(%rax), %xmm1
	movq	%rbx, %rdi
	movq	%rax, %r12
	imulq	%r10, %rdi
	movapd	%xmm1, %xmm2
	movapd	%xmm1, %xmm0
	cmpltsd	%xmm3, %xmm1
	xorpd	%xmm4, %xmm0
	leaq	(%r11,%rdi), %r9
	leaq	0(%rbp,%r9,8), %r9
	andpd	%xmm1, %xmm0
	andnpd	%xmm2, %xmm1
	orpd	%xmm0, %xmm1
	movsd	(%r9), %xmm0
	movapd	%xmm0, %xmm6
	movapd	%xmm0, %xmm2
	cmpltsd	%xmm3, %xmm0
	xorpd	%xmm5, %xmm2
	andpd	%xmm0, %xmm2
	andnpd	%xmm6, %xmm0
	orpd	%xmm2, %xmm0
	comisd	%xmm0, %xmm1
	jbe	.L503
	movq	%rdx, %r10
	addq	$1, %rdx
	movq	%rsi, %rdi
	addq	%rcx, %rax
	addq	%rbx, %rsi
	cmpq	%rdx, %rbx
	jne	.L449
.L450:
	movsd	(%r12), %xmm0
	movq	%xmm0, %rax
	notq	%rax
	testq	%r14, %rax
	je	.L460
	ucomisd	%xmm3, %xmm0
	jp	.L481
	je	.L478
.L481:
	testq	%r10, %r10
	js	.L453
	pxor	%xmm0, %xmm0
	cvtsi2sdq	%r10, %xmm0
.L454:
	movq	24(%rsp), %rax
	movsd	%xmm0, -8(%rax,%r15,8)
	cmpq	%r10, %r11
	jne	.L455
.L459:
	cmpq	%r15, %rbx
	je	.L504
	movq	32(%rsp), %rax
	movq	%r8, %rdx
	movq	%r15, %r9
	leaq	(%rax,%r13), %r10
	movq	8(%rsp), %rax
	movq	%r10, %rdi
	subq	%rax, %rdx
	movq	40(%rsp), %rax
	leaq	(%rax,%r8,8), %rsi
	.p2align 4
	.p2align 3
.L462:
	movsd	-8(%rdi), %xmm2
	divsd	0(%r13), %xmm2
	movq	%xmm2, %rax
	notq	%rax
	testq	%r14, %rax
	je	.L460
	movsd	%xmm2, -8(%rdi)
	movq	%rdi, %rax
	.p2align 5
	.p2align 4
	.p2align 3
.L461:
	movsd	(%rax,%rdx,8), %xmm1
	movsd	(%rax), %xmm0
	addq	$8, %rax
	mulsd	%xmm2, %xmm1
	subsd	%xmm1, %xmm0
	movsd	%xmm0, -8(%rax)
	cmpq	%rsi, %rax
	jne	.L461
	addq	$1, %r9
	addq	%rcx, %rdi
	leaq	(%rax,%rcx), %rsi
	subq	%rbx, %rdx
	cmpq	%r9, %rbx
	jne	.L462
	addq	%rbx, 8(%rsp)
	addq	%rbx, %r8
	movq	%r10, %r13
	movq	%r15, %r11
	jmp	.L439
.L504:
	movq	56(%rsp), %r12
	movq	48(%rsp), %rax
	movabsq	$9218868437227405312, %rdx
	movl	68(%rsp), %esi
	movq	72(%rsp), %r10
	movq	24(%rsp), %rdi
	testq	%r12, %r12
	jne	.L466
	jmp	.L468
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L506:
	addq	$8, %rax
	cmpq	%rdi, %rax
	je	.L505
.L466:
	movq	(%rax), %rcx
	andq	%rdx, %rcx
	cmpq	%rdx, %rcx
	jne	.L506
.L460:
	movl	$-6, %esi
	jmp	.L436
.L455:
	leaq	0(%rbp,%r8,8), %rdx
	leaq	0(%rbp,%rdi,8), %rsi
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L458:
	movsd	(%rdx,%rax,8), %xmm0
	movsd	(%rsi,%rax,8), %xmm1
	movsd	%xmm1, (%rdx,%rax,8)
	movsd	%xmm0, (%rsi,%rax,8)
	addq	$1, %rax
	cmpq	%rbx, %rax
	jb	.L458
	jmp	.L459
.L453:
	movq	%r10, %rax
	movq	%r10, %rdx
	pxor	%xmm0, %xmm0
	shrq	%rax
	andl	$1, %edx
	orq	%rdx, %rax
	cvtsi2sdq	%rax, %xmm0
	addsd	%xmm0, %xmm0
	jmp	.L454
.L443:
	movq	%r13, %r12
	movq	%r8, %rdi
	movq	%r11, %r10
	jmp	.L450
.L478:
	movl	$-5, %esi
	jmp	.L436
.L505:
	movq	16(%rsp), %rdx
	xorl	%eax, %eax
.L467:
	movsd	0(%rbp,%rax,8), %xmm0
	movsd	%xmm0, (%rdx,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r12
	jne	.L467
.L468:
	movsd	.LC6(%rip), %xmm1
	movq	24(%rsp), %rcx
	xorl	%eax, %eax
	movabsq	$-9223372036854775808, %rdx
	jmp	.L465
.L507:
	cvttsd2siq	%xmm0, %rdi
	movq	%rdi, (%r10,%rax,8)
.L470:
	addq	$1, %rax
	cmpq	%r15, %rax
	jnb	.L436
.L465:
	movsd	(%rcx,%rax,8), %xmm0
	comisd	%xmm1, %xmm0
	jb	.L507
	subsd	%xmm1, %xmm0
	cvttsd2siq	%xmm0, %rdi
	movq	%rdi, (%r10,%rax,8)
	xorq	%rdx, (%r10,%rax,8)
	jmp	.L470
.L475:
	movl	$-3, %esi
	jmp	.L436
.L500:
	xorl	%edi, %edi
	jmp	.L442
	.size	kru_sci160_lu, .-kru_sci160_lu
	.p2align 4
	.globl	kru_sci160_lu_solve
	.type	kru_sci160_lu_solve, @function
kru_sci160_lu_solve:
	pushq	%r15
	movq	%rcx, %r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$152, %rsp
	movq	208(%rsp), %r13
	movq	216(%rsp), %rcx
	testq	%rdx, %rdx
	je	.L509
	movabsq	$1152921504606846975, %rax
	movq	%rdx, %rbx
	xorl	%edx, %edx
	divq	%rbx
	cmpq	%rbx, %rax
	jb	.L509
	movq	%r8, %r14
	movq	%rbx, %r8
	movq	%rcx, %rax
	imulq	%rbx, %r8
	cmpq	%rcx, %r9
	cmovbe	%r9, %rax
	cmpq	%rbx, %rax
	jb	.L523
	movq	%rdi, 16(%rsp)
	movq	%rdi, %r12
	movq	%rsi, %rbp
	leaq	16(%rsp), %rdi
	movq	%rsi, 40(%rsp)
	movl	$5, %esi
	movq	%r8, 24(%rsp)
	movq	%r8, 8(%rsp)
	movl	$0, 32(%rsp)
	movq	%rbx, 48(%rsp)
	movl	$0, 56(%rsp)
	movq	%r15, 64(%rsp)
	movq	%rbx, 72(%rsp)
	movl	$0, 80(%rsp)
	movq	%r14, 88(%rsp)
	movq	%r9, 96(%rsp)
	movl	$1, 104(%rsp)
	movq	%r13, 112(%rsp)
	movq	%rcx, 120(%rsp)
	movl	$1, 128(%rsp)
	call	spans
	testl	%eax, %eax
	jne	.L508
	movq	8(%rsp), %r8
	testq	%r8, %r8
	je	.L511
	movabsq	$9218868437227405312, %rdx
	xorl	%eax, %eax
	jmp	.L512
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L543:
	addq	$1, %rax
	cmpq	%r8, %rax
	je	.L511
.L512:
	movq	(%r12,%rax,8), %rcx
	andq	%rdx, %rcx
	cmpq	%rdx, %rcx
	jne	.L543
.L525:
	movl	$-4, %eax
	jmp	.L508
	.p2align 4,,10
	.p2align 3
.L509:
	movl	$-1, %eax
.L508:
	addq	$152, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L511:
	leaq	0(,%rbx,8), %rdi
	movq	%r15, %rax
	movabsq	$9218868437227405312, %rdx
	leaq	(%rdi,%r15), %rsi
	.p2align 5
	.p2align 4
	.p2align 3
.L513:
	movq	(%rax), %rcx
	andq	%rdx, %rcx
	cmpq	%rdx, %rcx
	je	.L525
	addq	$8, %rax
	cmpq	%rax, %rsi
	jne	.L513
	addq	$8, %rdi
	movq	%r12, %rcx
	pxor	%xmm0, %xmm0
	xorl	%eax, %eax
	jmp	.L516
	.p2align 4,,10
	.p2align 3
.L527:
	movq	%rsi, %rax
.L516:
	movq	0(%rbp,%rax,8), %rdx
	cmpq	%rbx, %rdx
	jnb	.L509
	cmpq	%rax, %rdx
	jb	.L509
	ucomisd	(%rcx), %xmm0
	jp	.L528
	je	.L526
.L528:
	leaq	1(%rax), %rsi
	addq	%rdi, %rcx
	cmpq	%rsi, %rbx
	jne	.L527
	xorl	%edx, %edx
	.p2align 5
	.p2align 4
	.p2align 3
.L517:
	movsd	(%r15,%rdx,8), %xmm0
	movq	%rdx, %rcx
	movsd	%xmm0, 0(%r13,%rdx,8)
	addq	$1, %rdx
	cmpq	%rcx, %rax
	jne	.L517
	xorl	%eax, %eax
	.p2align 6
	.p2align 4
	.p2align 3
.L518:
	movq	0(%rbp,%rax,8), %rdx
	movsd	0(%r13,%rax,8), %xmm0
	leaq	0(%r13,%rdx,8), %rdx
	movsd	(%rdx), %xmm1
	movsd	%xmm1, 0(%r13,%rax,8)
	addq	$1, %rax
	movsd	%xmm0, (%rdx)
	cmpq	%rsi, %rax
	jb	.L518
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	movq	%r13, %r9
	movl	$1, %r8d
	movq	%r12, %rdi
	movq	%rsi, 8(%rsp)
	call	triangular
	movq	8(%rsp), %rsi
	testl	%eax, %eax
	jne	.L520
	xorl	%r8d, %r8d
	xorl	%ecx, %ecx
	movl	$1, %edx
	movq	%r12, %rdi
	movq	%rsi, 8(%rsp)
	call	triangular
	testl	%eax, %eax
	jne	.L520
	movq	8(%rsp), %rsi
	xorl	%edx, %edx
	movabsq	$9218868437227405312, %rcx
	.p2align 5
	.p2align 4
	.p2align 3
.L521:
	movq	0(%r13,%rdx,8), %rdi
	andq	%rcx, %rdi
	cmpq	%rcx, %rdi
	je	.L520
	addq	$1, %rdx
	cmpq	%rsi, %rdx
	jb	.L521
	xorl	%edx, %edx
	.p2align 5
	.p2align 4
	.p2align 3
.L522:
	movsd	0(%r13,%rdx,8), %xmm0
	movsd	%xmm0, (%r14,%rdx,8)
	addq	$1, %rdx
	cmpq	%rsi, %rdx
	jb	.L522
	jmp	.L508
	.p2align 4,,10
	.p2align 3
.L526:
	movl	$-5, %eax
	jmp	.L508
.L523:
	movl	$-3, %eax
	jmp	.L508
	.p2align 4,,10
	.p2align 3
.L520:
	movl	$-6, %eax
	jmp	.L508
	.size	kru_sci160_lu_solve, .-kru_sci160_lu_solve
	.p2align 4
	.globl	kru_sci160_cholesky
	.type	kru_sci160_cholesky, @function
kru_sci160_cholesky:
	pushq	%r15
	pushq	%r14
	movq	%rsi, %r14
	movq	%rcx, %rsi
	movl	$-1, %ecx
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$72, %rsp
	testq	%r14, %r14
	je	.L544
	movabsq	$1152921504606846975, %rax
	movq	%rdx, %r12
	xorl	%edx, %edx
	divq	%r14
	cmpq	%r14, %rax
	jb	.L544
	movq	%r14, %r13
	subq	$8, %rsp
	xorl	%ecx, %ecx
	movq	%r8, %rbp
	imulq	%r14, %r13
	pushq	%r9
	xorl	%edx, %edx
	movq	%rsi, %r9
	pushq	%r8
	movq	%r12, %r8
	movq	%rdi, %rbx
	pushq	%r13
	movq	%r13, %rsi
	call	vecwork
	addq	$32, %rsp
	movl	%eax, %ecx
	testl	%eax, %eax
	jne	.L544
	movq	%rbx, %r10
	movq	%rbx, %rsi
	xorl	%r9d, %r9d
	xorl	%r8d, %r8d
	leaq	8(,%r14,8), %r15
	leaq	0(,%r14,8), %rdi
.L551:
	movq	%r8, %rax
	addq	$1, %r8
	addq	%r15, %rsi
	addq	$8, %r10
	addq	%r14, %r9
	cmpq	%r8, %r14
	je	.L549
	leaq	(%rbx,%r9,8), %rax
	movq	%r10, %rdx
	jmp	.L548
	.p2align 4,,10
	.p2align 3
.L588:
	addq	$8, %rax
	addq	%rdi, %rdx
	cmpq	%rsi, %rax
	je	.L551
.L548:
	movsd	(%rax), %xmm0
	ucomisd	(%rdx), %xmm0
	jp	.L567
	je	.L588
.L567:
	movl	$-1, %ecx
.L544:
	addq	$72, %rsp
	movl	%ecx, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L549:
	leaq	8(%rbp), %rdi
	movq	%rax, 32(%rsp)
	xorl	%r9d, %r9d
	pxor	%xmm2, %xmm2
	movq	$0, 8(%rsp)
	movl	$1, %esi
	movabsq	$9218868437227405312, %r14
	movq	$0, 16(%rsp)
	movl	%ecx, 52(%rsp)
	movq	%rbp, (%rsp)
	movq	%rdi, 24(%rsp)
	xorl	%edi, %edi
	movq	%r13, 40(%rsp)
	movq	%rsi, %r13
	movq	%r12, 56(%rsp)
	movq	%rdi, %r12
.L550:
	movq	(%rsp), %r10
	movsd	(%rbx,%r9), %xmm1
	xorl	%edi, %edi
	movq	8(%rsp), %rsi
	leaq	(%r10,%r9), %rbp
	movq	%rbp, %rcx
	.p2align 4
	.p2align 3
.L560:
	movq	%xmm1, %rax
	notq	%rax
	testq	%r14, %rax
	je	.L555
	cmpq	%rdi, %r12
	je	.L589
	divsd	(%r10), %xmm1
	movq	%xmm1, %rax
	notq	%rax
	testq	%r14, %rax
	je	.L555
	addq	$1, %rdi
	movsd	%xmm1, (%rcx)
	leaq	8(%rcx), %r11
	addq	%r15, %r10
	addq	$8, %r9
	addq	%r8, %rsi
	cmpq	%rdi, %r13
	je	.L564
	movsd	(%rbx,%r9), %xmm1
	movq	%rbp, %rax
	.p2align 5
	.p2align 4
	.p2align 3
.L552:
	movsd	(%rax), %xmm0
	mulsd	(%rax,%rsi,8), %xmm0
	movq	%rax, %rdx
	addq	$8, %rax
	subsd	%xmm0, %xmm1
	cmpq	%rcx, %rdx
	jne	.L552
	movq	%r11, %rcx
	jmp	.L560
	.p2align 4,,10
	.p2align 3
.L589:
	comisd	%xmm1, %xmm2
	jnb	.L568
#APP
# 42 "/workspace/scratch/b6c22ab17477/work/Kru-R167/runtime/science160/kru_science160.c" 1
	sqrtsd %xmm1,%xmm1
# 0 "" 2
#NO_APP
	movq	%xmm1, %rcx
	notq	%rcx
	testq	%r14, %rcx
	jne	.L590
.L555:
	movl	$-6, %ecx
	jmp	.L544
.L590:
	movq	(%rsp), %rax
	movsd	%xmm1, (%rax,%r9)
.L564:
	movq	32(%rsp), %rax
	leaq	1(%r12), %rdi
	cmpq	%rax, %r12
	je	.L558
	addq	%r8, 16(%rsp)
	movq	16(%rsp), %rax
	leaq	0(,%rax,8), %r9
	movq	(%rsp), %rax
	leaq	(%rax,%r9), %rsi
	movq	24(%rsp), %rax
	movq	%rsi, %r10
	subq	%rax, %r10
	movq	%rax, %rcx
	andl	$8, %r10d
	je	.L559
	movq	24(%rsp), %rax
	leaq	8(%rax), %rcx
	movq	$0x000000000, (%rax)
	cmpq	%rsi, %rcx
	je	.L585
	.p2align 5
	.p2align 4
	.p2align 3
.L559:
	movq	$0x000000000, (%rcx)
	addq	$16, %rcx
	movq	$0x000000000, -8(%rcx)
	cmpq	%rsi, %rcx
	jne	.L559
.L585:
	addq	%r15, 24(%rsp)
	addq	$1, %r13
	movq	%rdi, %r12
	subq	%r8, 8(%rsp)
	jmp	.L550
.L568:
	movl	$-5, %ecx
	jmp	.L544
.L558:
	movq	40(%rsp), %r13
	movl	52(%rsp), %ecx
	xorl	%eax, %eax
	movabsq	$9218868437227405312, %rdx
	movq	56(%rsp), %r12
	movq	(%rsp), %rbp
	testq	%r13, %r13
	je	.L544
.L561:
	movq	0(%rbp,%rax,8), %rsi
	andq	%rdx, %rsi
	cmpq	%rdx, %rsi
	je	.L555
	addq	$1, %rax
	cmpq	%rax, %r13
	jne	.L561
	xorl	%eax, %eax
.L562:
	movsd	0(%rbp,%rax,8), %xmm0
	movsd	%xmm0, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %r13
	jne	.L562
	jmp	.L544
	.size	kru_sci160_cholesky, .-kru_sci160_cholesky
	.p2align 4
	.globl	kru_sci160_cholesky_solve
	.type	kru_sci160_cholesky_solve, @function
kru_sci160_cholesky_solve:
	pushq	%r15
	pushq	%r14
	movq	%rcx, %r14
	movl	$-1, %ecx
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$24, %rsp
	testq	%rsi, %rsi
	je	.L591
	movabsq	$1152921504606846975, %rax
	movq	%rdx, %r13
	xorl	%edx, %edx
	movq	%rsi, %rbx
	divq	%rsi
	cmpq	%rsi, %rax
	jb	.L591
	subq	$8, %rsp
	imulq	%rsi, %rsi
	movq	%rbx, %rcx
	movq	%r9, %r12
	pushq	88(%rsp)
	movq	%r13, %rdx
	pushq	%r9
	movq	%r8, %r9
	movq	%r14, %r8
	pushq	%rbx
	movq	%rdi, 40(%rsp)
	call	vecwork
	addq	$32, %rsp
	movl	%eax, %ecx
	testl	%eax, %eax
	jne	.L591
	movq	8(%rsp), %rdi
	leaq	8(,%rbx,8), %r15
	xorl	%edx, %edx
	pxor	%xmm0, %xmm0
	movq	%rdi, %rax
	jmp	.L593
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L602:
	movq	%rbp, %rdx
.L593:
	comisd	(%rax), %xmm0
	jnb	.L601
	leaq	1(%rdx), %rbp
	addq	%r15, %rax
	cmpq	%rbp, %rbx
	jne	.L602
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L594:
	movsd	0(%r13,%rax,8), %xmm0
	movq	%rax, %rcx
	movsd	%xmm0, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%rdx, %rcx
	jne	.L594
	xorl	%r8d, %r8d
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	movq	%r12, %r9
	movq	%rbp, %rsi
	movq	%rdi, 8(%rsp)
	call	triangular
	movq	8(%rsp), %rdi
	testl	%eax, %eax
	jne	.L596
	movl	$1, %ecx
	xorl	%r8d, %r8d
	xorl	%edx, %edx
	movq	%rbp, %rsi
	call	triangular
	movl	%eax, %ecx
	testl	%eax, %eax
	jne	.L596
	movq	%r12, %rax
	leaq	-8(%r12,%r15), %rdi
	movabsq	$9218868437227405312, %rdx
	.p2align 5
	.p2align 4
	.p2align 3
.L597:
	movq	(%rax), %rsi
	andq	%rdx, %rsi
	cmpq	%rdx, %rsi
	je	.L596
	addq	$8, %rax
	cmpq	%rax, %rdi
	jne	.L597
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L598:
	movsd	(%r12,%rax,8), %xmm0
	movsd	%xmm0, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%rbp, %rax
	jb	.L598
.L591:
	addq	$24, %rsp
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
.L601:
	movl	$-5, %ecx
	jmp	.L591
	.p2align 4,,10
	.p2align 3
.L596:
	movl	$-6, %ecx
	jmp	.L591
	.size	kru_sci160_cholesky_solve, .-kru_sci160_cholesky_solve
	.p2align 4
	.globl	kru_sci160_triangular_solve
	.type	kru_sci160_triangular_solve, @function
kru_sci160_triangular_solve:
	pushq	%r15
	movl	%ecx, %r10d
	movl	$-1, %ecx
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$24, %rsp
	movq	80(%rsp), %r15
	movq	96(%rsp), %rbp
	testq	%rsi, %rsi
	je	.L608
	movabsq	$1152921504606846975, %rax
	movq	%rdx, %r12
	xorl	%edx, %edx
	movq	%rsi, %rbx
	divq	%rsi
	cmpq	%rsi, %rax
	jb	.L608
	movl	%r8d, %eax
	imulq	%rsi, %rsi
	movl	%r8d, 4(%rsp)
	movl	%r9d, %r14d
	orl	%r9d, %eax
	movl	%r10d, (%rsp)
	orl	%r10d, %eax
	cmpl	$1, %eax
	ja	.L608
	subq	$8, %rsp
	movq	%rbx, %rcx
	movq	%r15, %r8
	movq	%r12, %rdx
	pushq	112(%rsp)
	pushq	%rbp
	pushq	%rbx
	movq	120(%rsp), %r9
	movq	%rdi, 40(%rsp)
	call	vecwork
	addq	$32, %rsp
	movl	%eax, %ecx
	testl	%eax, %eax
	jne	.L608
	testl	%r14d, %r14d
	movq	8(%rsp), %rdi
	movl	(%rsp), %r10d
	movl	4(%rsp), %r11d
	jne	.L619
	leaq	8(,%rbx,8), %rcx
	movq	%rdi, %rax
	pxor	%xmm0, %xmm0
	xorl	%edx, %edx
	.p2align 4
	.p2align 3
.L612:
	ucomisd	(%rax), %xmm0
	jp	.L623
	je	.L620
.L623:
	addq	$1, %rdx
	addq	%rcx, %rax
	cmpq	%rdx, %rbx
	jne	.L612
.L619:
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L613:
	movsd	(%r12,%rax,8), %xmm0
	movq	%rax, %r13
	movsd	%xmm0, 0(%rbp,%rax,8)
	leaq	1(%rax), %rax
	cmpq	%rax, %rbx
	jne	.L613
	movl	%r11d, %ecx
	movq	%rbp, %r9
	movl	%r14d, %r8d
	movl	%r10d, %edx
	movq	%rbx, %rsi
	call	triangular
	movl	%eax, %ecx
	testl	%eax, %eax
	jne	.L622
	movq	%rbp, %rax
	leaq	0(%rbp,%rbx,8), %rdi
	movabsq	$9218868437227405312, %rdx
	.p2align 5
	.p2align 4
	.p2align 3
.L614:
	movq	(%rax), %rsi
	andq	%rdx, %rsi
	cmpq	%rdx, %rsi
	je	.L622
	addq	$8, %rax
	cmpq	%rax, %rdi
	jne	.L614
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L615:
	movsd	0(%rbp,%rax,8), %xmm0
	movq	%rax, %rdx
	movsd	%xmm0, (%r15,%rax,8)
	addq	$1, %rax
	cmpq	%rdx, %r13
	jne	.L615
.L608:
	addq	$24, %rsp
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
.L622:
	movl	$-6, %ecx
	jmp	.L608
	.p2align 4,,10
	.p2align 3
.L620:
	movl	$-5, %ecx
	jmp	.L608
	.size	kru_sci160_triangular_solve, .-kru_sci160_triangular_solve
	.p2align 4
	.globl	kru_sci160_tridiagonal_solve
	.type	kru_sci160_tridiagonal_solve, @function
kru_sci160_tridiagonal_solve:
	pushq	%r15
	movl	$-1, %eax
	pushq	%r14
	movq	%rdx, %r14
	movabsq	$576460752303423486, %rdx
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movq	%rcx, %rbx
	subq	$1, %rcx
	subq	$168, %rsp
	movq	232(%rsp), %r12
	cmpq	%rcx, %rdx
	jnb	.L682
.L630:
	addq	$168, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L682:
	leaq	(%rbx,%rbx), %rax
	cmpq	%rax, 240(%rsp)
	jb	.L657
	cmpq	%rbx, 224(%rsp)
	jb	.L657
	movq	%rdi, 16(%rsp)
	movq	%rdi, %rbp
	movq	%rsi, %r13
	leaq	16(%rsp), %rdi
	movq	224(%rsp), %rax
	movq	%rsi, 40(%rsp)
	movq	%r8, %r15
	movl	$6, %esi
	movq	%rcx, 24(%rsp)
	movq	%rax, 120(%rsp)
	movq	240(%rsp), %rax
	movl	$0, 32(%rsp)
	movq	%rbx, 48(%rsp)
	movl	$0, 56(%rsp)
	movq	%r14, 64(%rsp)
	movq	%rcx, 72(%rsp)
	movq	%rcx, 8(%rsp)
	movl	$0, 80(%rsp)
	movq	%r8, 88(%rsp)
	movq	%rbx, 96(%rsp)
	movl	$0, 104(%rsp)
	movq	%r9, 112(%rsp)
	movq	%r9, (%rsp)
	movl	$1, 128(%rsp)
	movq	%r12, 136(%rsp)
	movq	%rax, 144(%rsp)
	movl	$1, 152(%rsp)
	call	spans
	testl	%eax, %eax
	jne	.L630
	movq	8(%rsp), %rcx
	movq	(%rsp), %r9
	leaq	0(,%rbx,8), %rdi
	testq	%rcx, %rcx
	je	.L632
	leaq	0(,%rbx,8), %rdi
	movq	%rbp, %rdx
	movabsq	$9218868437227405312, %rsi
	leaq	-8(%rbp,%rdi), %r10
	jmp	.L633
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L683:
	addq	$8, %rdx
	cmpq	%rdx, %r10
	je	.L632
.L633:
	movq	(%rdx), %r8
	andq	%rsi, %r8
	cmpq	%rsi, %r8
	jne	.L683
.L661:
	movl	$-4, %eax
	jmp	.L630
	.p2align 4,,10
	.p2align 3
.L632:
	movq	%r13, %rdx
	leaq	0(%r13,%rdi), %r10
	movabsq	$9218868437227405312, %rsi
	.p2align 5
	.p2align 4
	.p2align 3
.L634:
	movq	(%rdx), %r8
	andq	%rsi, %r8
	cmpq	%rsi, %r8
	je	.L661
	addq	$8, %rdx
	cmpq	%rdx, %r10
	jne	.L634
	movq	%r14, %rdx
	leaq	-8(%r14,%rdi), %r10
	movabsq	$9218868437227405312, %rsi
	testq	%rcx, %rcx
	jne	.L636
	jmp	.L655
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L684:
	addq	$8, %rdx
	cmpq	%rdx, %r10
	je	.L655
.L636:
	movq	(%rdx), %r8
	andq	%rsi, %r8
	cmpq	%rsi, %r8
	jne	.L684
	jmp	.L661
	.p2align 4,,10
	.p2align 3
.L655:
	movq	%r15, %rdx
	leaq	(%r15,%rdi), %r10
	movabsq	$9218868437227405312, %rsi
	.p2align 5
	.p2align 4
	.p2align 3
.L637:
	movq	(%rdx), %r8
	andq	%rsi, %r8
	cmpq	%rsi, %r8
	je	.L661
	addq	$8, %rdx
	cmpq	%rdx, %r10
	jne	.L637
	movsd	0(%r13), %xmm1
	pxor	%xmm0, %xmm0
	ucomisd	%xmm0, %xmm1
	jp	.L653
	je	.L640
.L653:
	leaq	(%r12,%rdi), %rsi
	xorl	%r8d, %r8d
	pxor	%xmm3, %xmm3
	movabsq	$9218868437227405312, %rdx
	jmp	.L646
	.p2align 4,,10
	.p2align 3
.L685:
	mulsd	-8(%rbp,%r10,8), %xmm1
	movq	%r10, %r8
	movapd	%xmm1, %xmm0
	movsd	0(%r13,%r10,8), %xmm1
	subsd	%xmm0, %xmm1
.L646:
	movq	%xmm1, %r10
	notq	%r10
	testq	%rdx, %r10
	je	.L644
	ucomisd	%xmm3, %xmm1
	jp	.L663
	je	.L640
.L663:
	leaq	1(%r8), %r10
	pxor	%xmm0, %xmm0
	cmpq	%rbx, %r10
	jnb	.L642
	movsd	-8(%r14,%r10,8), %xmm0
	divsd	%xmm1, %xmm0
.L642:
	movsd	%xmm0, -8(%r12,%r10,8)
	movsd	-8(%r15,%r10,8), %xmm0
	testq	%r8, %r8
	je	.L643
	movsd	-16(%rbp,%r10,8), %xmm2
	mulsd	-16(%rsi,%r10,8), %xmm2
	subsd	%xmm2, %xmm0
.L643:
	divsd	%xmm1, %xmm0
	movsd	%xmm0, -8(%rsi,%r10,8)
	movsd	-8(%r12,%r10,8), %xmm1
	movq	%xmm1, %r8
	notq	%r8
	testq	%rdx, %r8
	je	.L644
	movq	%xmm0, %r8
	notq	%r8
	testq	%rdx, %r8
	je	.L644
	cmpq	%rbx, %r10
	jne	.L685
	testq	%rcx, %rcx
	je	.L650
	movq	%rbx, %rdx
	movsd	-8(%rsi,%rdi), %xmm0
	leaq	8(%r12,%rdi), %rcx
	negq	%rdi
	salq	$4, %rdx
	addq	%r12, %rdx
	.p2align 6
	.p2align 4
	.p2align 3
.L649:
	mulsd	-16(%rdx,%rdi), %xmm0
	subq	$8, %rdx
	movapd	%xmm0, %xmm1
	movsd	-8(%rdx), %xmm0
	subsd	%xmm1, %xmm0
	movsd	%xmm0, -8(%rdx)
	cmpq	%rdx, %rcx
	jne	.L649
.L650:
	movabsq	$9218868437227405312, %rcx
	xorl	%edx, %edx
	.p2align 5
	.p2align 4
	.p2align 3
.L648:
	movq	(%rsi,%rdx,8), %rdi
	andq	%rcx, %rdi
	cmpq	%rcx, %rdi
	je	.L644
	addq	$1, %rdx
	cmpq	%rbx, %rdx
	jb	.L648
	xorl	%edx, %edx
	.p2align 5
	.p2align 4
	.p2align 3
.L651:
	movsd	(%rsi,%rdx,8), %xmm0
	movsd	%xmm0, (%r9,%rdx,8)
	addq	$1, %rdx
	cmpq	%rbx, %rdx
	jb	.L651
	jmp	.L630
	.p2align 4,,10
	.p2align 3
.L644:
	movl	$-6, %eax
	jmp	.L630
	.p2align 4,,10
	.p2align 3
.L640:
	movl	$-5, %eax
	jmp	.L630
.L657:
	movl	$-3, %eax
	jmp	.L630
	.size	kru_sci160_tridiagonal_solve, .-kru_sci160_tridiagonal_solve
	.p2align 4
	.globl	kru_sci160_csr_matvec
	.type	kru_sci160_csr_matvec, @function
kru_sci160_csr_matvec:
	subq	$8, %rsp
	pushq	$0
	pushq	56(%rsp)
	pushq	56(%rsp)
	pushq	56(%rsp)
	pushq	56(%rsp)
	pushq	56(%rsp)
	call	csr
	addq	$56, %rsp
	ret
	.size	kru_sci160_csr_matvec, .-kru_sci160_csr_matvec
	.p2align 4
	.globl	kru_sci160_csr_tmatvec
	.type	kru_sci160_csr_tmatvec, @function
kru_sci160_csr_tmatvec:
	subq	$8, %rsp
	pushq	$1
	pushq	56(%rsp)
	pushq	56(%rsp)
	pushq	56(%rsp)
	pushq	56(%rsp)
	pushq	56(%rsp)
	call	csr
	addq	$56, %rsp
	ret
	.size	kru_sci160_csr_tmatvec, .-kru_sci160_csr_tmatvec
	.p2align 4
	.globl	kru_sci160_fft_twiddles
	.type	kru_sci160_fft_twiddles, @function
kru_sci160_fft_twiddles:
	pushq	%r12
	movl	$-1, %eax
	movabsq	$576460752303423486, %rcx
	pushq	%rbp
	leaq	-1(%rdi), %rbp
	pushq	%rbx
	subq	$32, %rsp
	cmpq	%rbp, %rcx
	jb	.L690
	movq	%rdi, %r12
	andq	%rdi, %rbp
	je	.L710
.L690:
	addq	$32, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	ret
	.p2align 4,,10
	.p2align 3
.L710:
	movq	%rsi, %rbx
	cmpq	$1, %rdi
	je	.L701
	cmpq	%rdi, %rdx
	jb	.L700
.L701:
	movq	%rsp, %rdi
	movl	$1, %esi
	movq	%rbx, (%rsp)
	movq	%rdx, 8(%rsp)
	movl	$1, 16(%rsp)
	call	spans
	testl	%eax, %eax
	jne	.L690
	movq	%r12, %rcx
	shrq	%rcx
	je	.L690
	pxor	%xmm15, %xmm15
	movq	%r12, %rdx
	movsd	.LC7(%rip), %xmm14
	movsd	.LC11(%rip), %xmm13
	cvtsi2sdq	%r12, %xmm15
	shrq	$2, %rdx
	movsd	.LC13(%rip), %xmm12
	movsd	.LC15(%rip), %xmm11
	movsd	.LC5(%rip), %xmm3
	movsd	.LC17(%rip), %xmm10
	movsd	.LC25(%rip), %xmm7
	movsd	.LC27(%rip), %xmm6
	movsd	.LC1(%rip), %xmm5
	movq	.LC3(%rip), %xmm4
	movsd	.LC21(%rip), %xmm9
	movsd	.LC23(%rip), %xmm8
	.p2align 4
	.p2align 3
.L697:
	pxor	%xmm2, %xmm2
	cvtsi2sdq	%rbp, %xmm2
	divsd	%xmm15, %xmm2
	mulsd	%xmm14, %xmm2
	cmpq	%rbp, %rdx
	jnb	.L695
	movsd	.LC8(%rip), %xmm1
	subsd	%xmm2, %xmm1
	movapd	%xmm1, %xmm2
.L695:
	movapd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm1
	movapd	%xmm1, %xmm0
	divsd	.LC9(%rip), %xmm0
	subsd	.LC10(%rip), %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm13, %xmm0
	mulsd	%xmm1, %xmm0
	subsd	.LC12(%rip), %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm12, %xmm0
	mulsd	%xmm1, %xmm0
	subsd	.LC14(%rip), %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm11, %xmm0
	mulsd	%xmm1, %xmm0
	subsd	.LC16(%rip), %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm10, %xmm0
	mulsd	%xmm1, %xmm0
	subsd	.LC18(%rip), %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm3, %xmm0
	mulsd	%xmm0, %xmm2
	movapd	%xmm1, %xmm0
	divsd	.LC19(%rip), %xmm0
	subsd	.LC20(%rip), %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm9, %xmm0
	mulsd	%xmm1, %xmm0
	subsd	.LC22(%rip), %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm8, %xmm0
	mulsd	%xmm1, %xmm0
	subsd	.LC24(%rip), %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm7, %xmm0
	mulsd	%xmm1, %xmm0
	subsd	.LC26(%rip), %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm6, %xmm0
	mulsd	%xmm1, %xmm0
	subsd	%xmm5, %xmm0
	mulsd	%xmm1, %xmm0
	addsd	%xmm3, %xmm0
	cmpq	%rbp, %rdx
	jnb	.L696
	xorpd	%xmm4, %xmm0
.L696:
	movq	%rbp, %rsi
	xorpd	%xmm4, %xmm2
	addq	$1, %rbp
	unpcklpd	%xmm2, %xmm0
	salq	$4, %rsi
	movups	%xmm0, (%rbx,%rsi)
	cmpq	%rbp, %rcx
	jne	.L697
	jmp	.L690
.L700:
	movl	$-3, %eax
	jmp	.L690
	.size	kru_sci160_fft_twiddles, .-kru_sci160_fft_twiddles
	.p2align 4
	.globl	kru_sci160_fft
	.type	kru_sci160_fft, @function
kru_sci160_fft:
	pushq	%r15
	movq	%rsi, %r15
	pushq	%r14
	leaq	-1(%rsi), %r14
	movl	$-1, %esi
	pushq	%r13
	pushq	%r12
	movq	%rdx, %r12
	movabsq	$576460752303423486, %rdx
	pushq	%rbp
	pushq	%rbx
	subq	$120, %rsp
	cmpq	%r14, %rdx
	jb	.L711
	andq	%r15, %r14
	je	.L768
.L711:
	addq	$120, %rsp
	movl	%esi, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L768:
	movl	%r8d, %ebx
	cmpl	$1, %r8d
	ja	.L711
	movq	%rcx, %rax
	movq	%rdi, %r11
	leaq	(%r15,%r15), %rcx
	movq	%r9, %r13
	cmpq	$1, %r15
	je	.L740
	cmpq	%r15, %rax
	movq	%r15, %rdx
	setb	%sil
.L713:
	movq	%rdx, 24(%rsp)
	cmpq	%rcx, 176(%rsp)
	jb	.L741
	testb	%sil, %sil
	jne	.L741
	movq	%rax, 64(%rsp)
	movl	$3, %esi
	leaq	32(%rsp), %rdi
	movq	176(%rsp), %rax
	movq	%r11, 32(%rsp)
	movq	%r11, 16(%rsp)
	movq	%rcx, 40(%rsp)
	movq	%rcx, 8(%rsp)
	movl	$1, 48(%rsp)
	movq	%r12, 56(%rsp)
	movl	$0, 72(%rsp)
	movq	%r13, 80(%rsp)
	movq	%rax, 88(%rsp)
	movl	$1, 96(%rsp)
	call	spans
	movl	%eax, %esi
	testl	%eax, %eax
	jne	.L711
	movq	8(%rsp), %rcx
	movq	24(%rsp), %rdx
	xorl	%eax, %eax
	movabsq	$9218868437227405312, %rdi
	movq	16(%rsp), %r11
	.p2align 5
	.p2align 4
	.p2align 3
.L714:
	movq	(%r11,%rax,8), %r8
	andq	%rdi, %r8
	cmpq	%rdi, %r8
	je	.L743
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L714
	movq	%r12, %rax
	leaq	(%r12,%rdx,8), %r8
	movabsq	$9218868437227405312, %rdi
	testq	%rdx, %rdx
	jne	.L716
	jmp	.L718
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L770:
	addq	$8, %rax
	cmpq	%rax, %r8
	je	.L769
.L716:
	movq	(%rax), %rdx
	andq	%rdi, %rdx
	cmpq	%rdi, %rdx
	jne	.L770
.L743:
	movl	$-4, %esi
	jmp	.L711
.L769:
	xorl	%edx, %edx
	.p2align 5
	.p2align 4
	.p2align 3
.L718:
	movsd	(%r11,%rdx,8), %xmm0
	movsd	%xmm0, 0(%r13,%rdx,8)
	addq	$1, %rdx
	cmpq	%rcx, %rdx
	jb	.L718
	cmpq	$1, %r15
	je	.L731
	movq	%r15, %r9
	leaq	16(%r13), %r8
	xorl	%edi, %edi
	movl	$1, %ebp
	shrq	%r9
	.p2align 4
	.p2align 3
.L725:
	movq	%r9, %rax
	testq	%rdi, %r9
	je	.L722
	.p2align 4
	.p2align 4
	.p2align 3
.L723:
	xorq	%rax, %rdi
	shrq	%rax
	testq	%rax, %rdi
	jne	.L723
.L722:
	xorq	%rax, %rdi
	cmpq	%rdi, %rbp
	jnb	.L724
	movq	%rdi, %rdx
	movupd	(%r8), %xmm0
	salq	$4, %rdx
	leaq	0(%r13,%rdx), %rax
	movsd	(%rax), %xmm1
	movsd	%xmm1, (%r8)
	movsd	8(%r13,%rdx), %xmm1
	movsd	%xmm1, 8(%r8)
	movups	%xmm0, (%rax)
.L724:
	addq	$1, %rbp
	addq	$16, %r8
	cmpq	%rbp, %r15
	jne	.L725
	movq	%rcx, 8(%rsp)
	movq	.LC3(%rip), %xmm5
	movl	$2, %r10d
	movq	%r14, 16(%rsp)
	movl	%esi, 24(%rsp)
	.p2align 4
	.p2align 3
.L732:
	movq	%rbp, %rax
	xorl	%edx, %edx
	leaq	0(,%r10,8), %r8
	movq	%r10, %r9
	divq	%r10
	salq	$4, %r9
	leaq	0(%r13,%r8), %rdi
	salq	$4, %rax
	testq	%r10, %r10
	je	.L763
	xorl	%r14d, %r14d
	.p2align 4
	.p2align 3
.L729:
	movq	%rdi, %rdx
	movq	%r12, %rsi
	movq	%rdi, %rcx
	subq	%r8, %rdx
	.p2align 4
	.p2align 3
.L728:
	movsd	(%rsi), %xmm4
	movsd	8(%rsi), %xmm2
	testl	%ebx, %ebx
	je	.L727
	xorpd	%xmm5, %xmm2
.L727:
	movsd	(%rcx), %xmm1
	movsd	8(%rcx), %xmm0
	addq	$16, %rdx
	addq	%rax, %rsi
	addq	$16, %rcx
	movapd	%xmm1, %xmm3
	movapd	%xmm0, %xmm6
	mulsd	%xmm4, %xmm3
	mulsd	%xmm2, %xmm6
	mulsd	%xmm2, %xmm1
	movsd	-16(%rdx), %xmm2
	mulsd	%xmm4, %xmm0
	movapd	%xmm2, %xmm4
	subsd	%xmm6, %xmm3
	addsd	%xmm1, %xmm0
	movsd	-8(%rdx), %xmm1
	addsd	%xmm3, %xmm4
	subsd	%xmm3, %xmm2
	movsd	%xmm4, -16(%rdx)
	movapd	%xmm1, %xmm4
	subsd	%xmm0, %xmm1
	addsd	%xmm0, %xmm4
	movsd	%xmm4, -8(%rdx)
	movsd	%xmm2, -16(%rcx)
	movsd	%xmm1, -8(%rcx)
	cmpq	%rdx, %rdi
	jne	.L728
	addq	%r10, %r14
	addq	%r9, %rdi
	cmpq	%rbp, %r14
	jb	.L729
	cmpq	%r10, %rbp
	je	.L765
	addq	%r10, %r10
	cmpq	%r10, %rbp
	jnb	.L732
.L765:
	movq	8(%rsp), %rcx
	movq	16(%rsp), %r14
	movl	24(%rsp), %esi
.L731:
	testl	%ebx, %ebx
	jne	.L720
.L721:
	movabsq	$9218868437227405312, %rdx
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L733:
	movq	0(%r13,%rax,8), %rdi
	andq	%rdx, %rdi
	cmpq	%rdx, %rdi
	je	.L746
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L733
	.p2align 5
	.p2align 4
	.p2align 3
.L735:
	movsd	0(%r13,%r14,8), %xmm0
	movsd	%xmm0, (%r11,%r14,8)
	addq	$1, %r14
	cmpq	%rcx, %r14
	jb	.L735
	jmp	.L711
.L763:
	jmp	.L763
	.p2align 4,,10
	.p2align 3
.L720:
	pxor	%xmm1, %xmm1
	xorl	%eax, %eax
	cvtsi2sdq	%r15, %xmm1
.L734:
	movsd	0(%r13,%rax,8), %xmm0
	divsd	%xmm1, %xmm0
	movsd	%xmm0, 0(%r13,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rax
	jb	.L734
	jmp	.L721
.L740:
	xorl	%edx, %edx
	xorl	%esi, %esi
	jmp	.L713
.L746:
	movl	$-6, %esi
	jmp	.L711
.L741:
	movl	$-3, %esi
	jmp	.L711
	.size	kru_sci160_fft, .-kru_sci160_fft
	.p2align 4
	.globl	kru_sci160_convolve
	.type	kru_sci160_convolve, @function
kru_sci160_convolve:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$24, %rsp
	movq	80(%rsp), %rbp
	testq	%rcx, %rcx
	je	.L789
	movabsq	$1152921504606846974, %rax
	leaq	-1(%rsi), %r10
	cmpq	%r10, %rax
	movq	%r10, (%rsp)
	jb	.L789
	addq	$2, %rax
	movq	%rsi, %r14
	movq	%rcx, %r13
	subq	%rsi, %rax
	cmpq	%rcx, %rax
	jb	.L789
	subq	$8, %rsp
	leaq	-1(%rsi,%rcx), %r12
	movq	%rdi, %rbx
	movq	%r8, %r15
	pushq	96(%rsp)
	pushq	%rbp
	pushq	%r12
	movq	%rdx, 40(%rsp)
	call	vecwork
	addq	$32, %rsp
	testl	%eax, %eax
	jne	.L771
	movl	$1, %r8d
	movq	(%rsp), %r10
	xorl	%edi, %edi
	pxor	%xmm5, %xmm5
	movq	.LC3(%rip), %xmm7
	movq	8(%rsp), %rdx
	subq	%r13, %r8
	movapd	%xmm7, %xmm8
	.p2align 4
	.p2align 3
.L785:
	cmpq	%r13, %rdi
	jnb	.L773
	cmpq	%r14, %rdi
	jnb	.L790
	movq	%rdi, %r9
	xorl	%ecx, %ecx
.L774:
	movq	%rdi, %rsi
	pxor	%xmm9, %xmm9
	subq	%rcx, %rsi
	movapd	%xmm9, %xmm4
	leaq	(%rdx,%rsi,8), %rsi
	jmp	.L784
	.p2align 4,,10
	.p2align 3
.L806:
	subsd	%xmm4, %xmm1
	addq	$1, %rcx
	subq	$8, %rsi
	addsd	%xmm0, %xmm1
	addsd	%xmm1, %xmm9
	cmpq	%rcx, %r9
	jb	.L805
.L784:
	movsd	(%rbx,%rcx,8), %xmm0
	mulsd	(%rsi), %xmm0
	movapd	%xmm4, %xmm1
	movapd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	cmpltsd	%xmm5, %xmm2
	xorpd	%xmm7, %xmm3
	movapd	%xmm0, %xmm6
	andpd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm2
	cmpltsd	%xmm5, %xmm6
	orpd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	xorpd	%xmm8, %xmm2
	addsd	%xmm0, %xmm4
	andpd	%xmm6, %xmm2
	andnpd	%xmm0, %xmm6
	orpd	%xmm6, %xmm2
	comisd	%xmm2, %xmm3
	jnb	.L806
	subsd	%xmm4, %xmm0
	addq	$1, %rcx
	subq	$8, %rsi
	addsd	%xmm1, %xmm0
	addsd	%xmm0, %xmm9
	cmpq	%rcx, %r9
	jnb	.L784
.L805:
	addsd	%xmm9, %xmm4
.L776:
	movsd	%xmm4, 0(%rbp,%rdi,8)
	addq	$1, %rdi
	addq	$1, %r8
	cmpq	%rdi, %r12
	jne	.L785
	movq	%rbp, %rdx
	leaq	0(%rbp,%r12,8), %rdi
	movabsq	$9218868437227405312, %rcx
	.p2align 5
	.p2align 4
	.p2align 3
.L786:
	movq	(%rdx), %rsi
	andq	%rcx, %rsi
	cmpq	%rcx, %rsi
	je	.L795
	addq	$8, %rdx
	cmpq	%rdx, %rdi
	jne	.L786
	xorl	%edx, %edx
	.p2align 5
	.p2align 4
	.p2align 3
.L787:
	movsd	0(%rbp,%rdx,8), %xmm0
	movsd	%xmm0, (%r15,%rdx,8)
	addq	$1, %rdx
	cmpq	%rdx, %r12
	jne	.L787
.L771:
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
.L773:
	cmpq	%r14, %rdi
	movq	%rdi, %r9
	pxor	%xmm4, %xmm4
	movq	%r8, %rcx
	cmovnb	%r10, %r9
	cmpq	%r8, %r9
	jnb	.L774
	jmp	.L776
	.p2align 4,,10
	.p2align 3
.L790:
	movq	%r10, %r9
	xorl	%ecx, %ecx
	jmp	.L774
.L795:
	addq	$24, %rsp
	movl	$-6, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L789:
	movl	$-1, %eax
	jmp	.L771
	.size	kru_sci160_convolve, .-kru_sci160_convolve
	.p2align 4
	.globl	kru_sci160_convolve_fft_sizes
	.type	kru_sci160_convolve_fft_sizes, @function
kru_sci160_convolve_fft_sizes:
	pushq	%r13
	leaq	-1(%rdi), %rax
	movq	%rdx, %r13
	movabsq	$576460752303423484, %rdx
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$88, %rsp
	cmpq	%rax, %rdx
	jb	.L813
	testq	%rsi, %rsi
	je	.L813
	addq	$2, %rdx
	movl	$-1, %eax
	subq	%rdi, %rdx
	cmpq	%rsi, %rdx
	jb	.L807
	leaq	-1(%rdi,%rsi), %rax
	movq	%rcx, %r12
	movq	%r8, %rbp
	movl	$1, %ebx
	cmpq	$1, %rax
	je	.L809
	.p2align 3
	.p2align 4
	.p2align 3
.L810:
	addq	%rbx, %rbx
	cmpq	%rax, %rbx
	jb	.L810
	movabsq	$576460752303423485, %rdx
	movl	$-1, %eax
	cmpq	%rbx, %rdx
	jb	.L807
.L809:
	movq	%rsp, %rdi
	movl	$3, %esi
	movq	%r13, (%rsp)
	movq	$1, 8(%rsp)
	movl	$1, 16(%rsp)
	movq	%r12, 24(%rsp)
	movq	$1, 32(%rsp)
	movl	$1, 40(%rsp)
	movq	%rbp, 48(%rsp)
	movq	$1, 56(%rsp)
	movl	$1, 64(%rsp)
	call	spans
	testl	%eax, %eax
	jne	.L807
	leaq	4(%rbx,%rbx), %rdx
	movq	%rdx, 0(%r13)
	subq	$4, %rdx
	movq	%rdx, (%r12)
	movq	%rbx, 0(%rbp)
	addq	$88, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
	.p2align 4,,10
	.p2align 3
.L813:
	movl	$-1, %eax
.L807:
	addq	$88, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
	.size	kru_sci160_convolve_fft_sizes, .-kru_sci160_convolve_fft_sizes
	.p2align 4
	.globl	kru_sci160_convolve_fft_plan
	.type	kru_sci160_convolve_fft_plan, @function
kru_sci160_convolve_fft_plan:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	movq	%rdx, %r13
	subq	$1, %rdx
	pushq	%r12
	movq	%rcx, %r12
	movabsq	$576460752303423484, %rcx
	pushq	%rbp
	pushq	%rbx
	subq	$120, %rsp
	movq	176(%rsp), %rax
	cmpq	%rdx, %rcx
	jb	.L835
	movq	%rsi, %rbp
	testq	%rsi, %rsi
	je	.L835
	movabsq	$576460752303423486, %rdx
	movl	$-1, %r15d
	subq	%r13, %rdx
	cmpq	%rsi, %rdx
	jb	.L819
	leaq	-1(%rsi,%r13), %rdx
	movq	%r9, %rbx
	movq	%rdi, %r10
	movl	$1, %r9d
	cmpq	$1, %rdx
	je	.L837
	.p2align 3
	.p2align 4
	.p2align 3
.L822:
	addq	%r9, %r9
	cmpq	%rdx, %r9
	jb	.L822
	movabsq	$576460752303423485, %rdx
	movl	$-1, %r15d
	cmpq	%r9, %rdx
	jb	.L819
	leaq	4(%r9,%r9), %rdx
.L821:
	cmpq	%rdx, %r8
	jb	.L840
	leaq	(%r9,%r9), %r14
	movq	%r9, (%rsp)
	cmpq	%r14, %rax
	jb	.L840
	leaq	32(%rsp), %rdi
	movl	$3, %esi
	movq	%r10, 32(%rsp)
	movq	%r10, 8(%rsp)
	movq	%rbp, 40(%rsp)
	movl	$0, 48(%rsp)
	movq	%r12, 56(%rsp)
	movq	%r8, 64(%rsp)
	movl	$1, 72(%rsp)
	movq	%rbx, 80(%rsp)
	movq	%rax, 88(%rsp)
	movl	$1, 96(%rsp)
	call	spans
	movl	%eax, %r15d
	testl	%eax, %eax
	jne	.L819
	movq	(%rsp), %r9
	movq	8(%rsp), %r10
	xorl	%eax, %eax
	movabsq	$9218868437227405312, %rdx
	.p2align 5
	.p2align 4
	.p2align 3
.L823:
	movq	(%r10,%rax,8), %rcx
	andq	%rdx, %rcx
	cmpq	%rdx, %rcx
	je	.L841
	addq	$1, %rax
	cmpq	%rbp, %rax
	jb	.L823
	leaq	0(,%r9,8), %rcx
	leaq	(%rbx,%rcx), %r8
	cmpq	$1, %r9
	jne	.L861
	movq	$0x000000000, (%rbx)
	movsd	(%r10), %xmm0
	movsd	%xmm0, (%r8)
.L825:
	movabsq	$5427494170786219569, %rdx
	xorl	%eax, %eax
	movabsq	$-5427494170786219570, %rcx
	movabsq	$1099511628211, %rsi
	xorq	%r13, %rdx
	xorq	%rbp, %rcx
	imulq	%rsi, %rdx
	imulq	%rsi, %rcx
	.p2align 5
	.p2align 4
	.p2align 3
.L831:
	xorq	(%rbx,%rax,8), %rdx
	xorq	8(%rbx,%rax,8), %rcx
	addq	$2, %rax
	imulq	%rsi, %rdx
	imulq	%rsi, %rcx
	cmpq	%r14, %rax
	jb	.L831
	xorq	%rcx, %rdx
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L832:
	movsd	(%rbx,%rax,8), %xmm0
	movsd	%xmm0, 32(%r12,%rax,8)
	addq	$1, %rax
	cmpq	%r14, %rax
	jb	.L832
	movabsq	$5427494170786219569, %rax
	movq	%r13, 8(%r12)
	xorq	%rbp, %rax
	movq	%rbp, 16(%r12)
	movq	%rax, (%r12)
	movq	%rdx, 24(%r12)
	jmp	.L819
	.p2align 4,,10
	.p2align 3
.L835:
	movl	$-1, %r15d
.L819:
	addq	$120, %rsp
	movl	%r15d, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.L841:
	movl	$-4, %r15d
	jmp	.L819
	.p2align 4,,10
	.p2align 3
.L861:
	movq	%r9, %rdx
	movq	%rbx, %rsi
	movq	%r9, %rdi
	movq	%r10, 24(%rsp)
	movq	%r8, 16(%rsp)
	movq	%rcx, 8(%rsp)
	movq	%r9, (%rsp)
	call	kru_sci160_fft_twiddles@PLT
	testl	%eax, %eax
	jne	.L842
	movq	24(%rsp), %r10
	movq	16(%rsp), %r8
	xorl	%eax, %eax
	movq	8(%rsp), %rcx
	movq	(%rsp), %r9
	.p2align 5
	.p2align 4
	.p2align 3
.L826:
	movsd	(%r10,%rax,8), %xmm0
	movsd	%xmm0, (%r8,%rax,8)
	addq	$1, %rax
	cmpq	%rbp, %rax
	jb	.L826
	leaq	(%r8,%rbp,8), %rax
	leaq	(%r8,%rcx), %r10
	cmpq	%r9, %rbp
	jnb	.L830
	movq	%r10, %rdx
	subq	%rax, %rdx
	andl	$8, %edx
	je	.L829
	movq	$0x000000000, (%rax)
	addq	$8, %rax
	cmpq	%rax, %r10
	je	.L830
	.p2align 5
	.p2align 4
	.p2align 3
.L829:
	movq	$0x000000000, (%rax)
	addq	$16, %rax
	movq	$0x000000000, -8(%rax)
	cmpq	%rax, %r10
	jne	.L829
.L830:
	movq	%r9, %rsi
	movq	%r8, %rdi
	movq	%rbx, %rdx
	movq	%r10, 16(%rsp)
	movq	%r9, 8(%rsp)
	movq	%r8, (%rsp)
	call	fft_packed_forward
	movq	8(%rsp), %rsi
	movq	(%rsp), %rdi
	xorl	%ecx, %ecx
	movq	%rbx, %rdx
	call	fft_real_spectrum
	movq	(%rsp), %rax
	movq	16(%rsp), %r10
	movabsq	$9218868437227405312, %rdx
	jmp	.L828
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L862:
	addq	$8, %rax
	cmpq	%rax, %r10
	je	.L825
.L828:
	movq	(%rax), %rcx
	andq	%rdx, %rcx
	cmpq	%rdx, %rcx
	jne	.L862
	movl	$-6, %r15d
	jmp	.L819
	.p2align 4,,10
	.p2align 3
.L842:
	movl	%eax, %r15d
	jmp	.L819
.L837:
	movl	$6, %edx
	jmp	.L821
.L840:
	movl	$-3, %r15d
	jmp	.L819
	.size	kru_sci160_convolve_fft_plan, .-kru_sci160_convolve_fft_plan
	.p2align 4
	.globl	kru_sci160_convolve_fft
	.type	kru_sci160_convolve_fft, @function
kru_sci160_convolve_fft:
	pushq	%r15
	movq	%rsi, %r10
	leaq	-1(%rsi), %rax
	movabsq	$1152921504606846974, %rsi
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$136, %rsp
	movq	192(%rsp), %rbx
	cmpq	%rax, %rsi
	jb	.L864
	cmpq	$3, %rcx
	jbe	.L869
	movq	%rdi, 32(%rsp)
	movq	%rdi, %r13
	movl	$4, %esi
	movq	%r8, %r12
	movq	200(%rsp), %rax
	leaq	32(%rsp), %rdi
	movq	%r8, 80(%rsp)
	movq	%r9, %rbp
	movq	%r10, 40(%rsp)
	movq	%r10, 16(%rsp)
	movl	$0, 48(%rsp)
	movq	%rdx, 56(%rsp)
	movq	%rdx, 8(%rsp)
	movq	%rcx, 64(%rsp)
	movq	%rcx, 24(%rsp)
	movl	$0, 72(%rsp)
	movq	%r9, 88(%rsp)
	movl	$1, 96(%rsp)
	movq	%rbx, 104(%rsp)
	movq	%rax, 112(%rsp)
	movl	$1, 120(%rsp)
	call	spans
	movl	%eax, %r8d
	testl	%eax, %eax
	jne	.L863
	movabsq	$5427494170786219569, %rsi
	movq	8(%rsp), %rdx
	movq	16(%rdx), %rax
	xorq	%rax, %rsi
	cmpq	(%rdx), %rsi
	jne	.L864
	movq	16(%rsp), %r10
	cmpq	8(%rdx), %r10
	jne	.L864
	testq	%rax, %rax
	je	.L864
	movabsq	$576460752303423485, %rsi
	cmpq	%r10, %rsi
	jb	.L864
	addq	$1, %rsi
	subq	%r10, %rsi
	cmpq	%rax, %rsi
	jb	.L864
	leaq	-1(%rax,%r10), %r14
	movq	24(%rsp), %rcx
	movl	$1, %r15d
	cmpq	$1, %r14
	je	.L888
.L868:
	addq	%r15, %r15
	cmpq	%r14, %r15
	jb	.L868
	movabsq	$576460752303423485, %rsi
	cmpq	%r15, %rsi
	jb	.L864
	leaq	4(%r15,%r15), %rsi
.L867:
	cmpq	%rsi, %rcx
	jb	.L869
	cmpq	%r14, %rbp
	jb	.L869
	cmpq	%r15, 200(%rsp)
	jb	.L869
	movabsq	$-5427494170786219570, %r11
	leaq	32(%rdx), %rbp
	movabsq	$1099511628211, %rsi
	movabsq	$5427494170786219569, %rcx
	xorq	%r11, %rax
	leaq	0(,%r15,8), %r9
	xorq	%r10, %rcx
	imulq	%rsi, %rax
	leaq	0(%rbp,%r9), %rdi
	movq	%rdi, 16(%rsp)
	imulq	%rsi, %rcx
	movq	24(%rdx), %rdi
	movq	%rax, %r11
	movq	%rdi, 8(%rsp)
	xorl	%eax, %eax
	leaq	(%r15,%r15), %rdi
	.p2align 5
	.p2align 4
	.p2align 3
.L870:
	xorq	32(%rdx,%rax,8), %rcx
	xorq	40(%rdx,%rax,8), %r11
	addq	$2, %rax
	imulq	%rsi, %rcx
	imulq	%rsi, %r11
	cmpq	%rdi, %rax
	jb	.L870
	xorq	%r11, %rcx
	cmpq	%rcx, 8(%rsp)
	jne	.L864
	movabsq	$9218868437227405312, %rdx
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L871:
	movq	0(%r13,%rax,8), %rcx
	andq	%rdx, %rcx
	cmpq	%rdx, %rcx
	je	.L889
	addq	$1, %rax
	cmpq	%r10, %rax
	jb	.L871
	xorl	%eax, %eax
	cmpq	$1, %r15
	jne	.L874
	movq	16(%rsp), %rax
	movsd	(%rax), %xmm0
	mulsd	0(%r13), %xmm0
	leaq	(%rbx,%r9), %r13
	movsd	%xmm0, (%rbx)
.L873:
	movabsq	$9218868437227405312, %rdx
	movq	%rbx, %rax
	.p2align 5
	.p2align 4
	.p2align 3
.L885:
	movq	(%rax), %rcx
	andq	%rdx, %rcx
	cmpq	%rdx, %rcx
	je	.L892
	addq	$8, %rax
	cmpq	%rax, %r13
	jne	.L885
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L886:
	movsd	(%rbx,%rax,8), %xmm0
	movsd	%xmm0, (%r12,%rax,8)
	addq	$1, %rax
	cmpq	%r14, %rax
	jne	.L886
	jmp	.L863
.L864:
	movl	$-1, %r8d
.L863:
	addq	$136, %rsp
	movl	%r8d, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L874:
	movsd	0(%r13,%rax,8), %xmm0
	movsd	%xmm0, (%rbx,%rax,8)
	addq	$1, %rax
	cmpq	%r10, %rax
	jb	.L874
	leaq	(%rbx,%r10,8), %rax
	leaq	(%rbx,%r9), %r13
	cmpq	%r15, %r10
	jnb	.L879
	movq	%r13, %rdx
	subq	%rax, %rdx
	andl	$8, %edx
	je	.L878
	movq	$0x000000000, (%rax)
	addq	$8, %rax
	cmpq	%rax, %r13
	je	.L879
.L878:
	movq	$0x000000000, (%rax)
	addq	$16, %rax
	movq	$0x000000000, -8(%rax)
	cmpq	%rax, %r13
	jne	.L878
.L879:
	movq	%rbp, %rdx
	movq	%r15, %rsi
	movq	%rbx, %rdi
	movl	%r8d, 8(%rsp)
	call	fft_packed_forward
	movq	16(%rsp), %rcx
	movq	%rbp, %rdx
	movq	%r15, %rsi
	movq	%rbx, %rdi
	call	fft_real_spectrum
	movq	%r15, %r10
	movl	8(%rsp), %r8d
	shrq	%r10
	cmpq	$1, %r10
	je	.L877
	movq	%r14, 8(%rsp)
	movapd	.LC2(%rip), %xmm6
	movl	$2, %r9d
	movq	.LC3(%rip), %xmm5
	.p2align 4
	.p2align 3
.L876:
	movq	%r15, %rax
	xorl	%edx, %edx
	leaq	0(,%r9,8), %rsi
	movq	%r9, %r11
	divq	%r9
	salq	$4, %r11
	leaq	(%rsi,%rbx), %rdi
	salq	$4, %rax
	testq	%r9, %r9
	je	.L912
	xorl	%r14d, %r14d
	.p2align 4
	.p2align 3
.L883:
	movq	%r14, %rdx
	movq	%rbp, %rcx
	salq	$4, %rdx
	addq	%rbx, %rdx
	.p2align 4
	.p2align 3
.L882:
	movupd	(%rcx), %xmm0
	movupd	(%rdx,%rsi), %xmm1
	addq	$16, %rdx
	addq	%rax, %rcx
	movupd	-16(%rdx), %xmm2
	xorpd	%xmm6, %xmm0
	movapd	%xmm1, %xmm3
	movapd	%xmm0, %xmm4
	shufpd	$1, %xmm1, %xmm3
	xorpd	%xmm5, %xmm3
	unpcklpd	%xmm0, %xmm4
	unpckhpd	%xmm0, %xmm0
	mulpd	%xmm3, %xmm0
	mulpd	%xmm4, %xmm1
	addpd	%xmm0, %xmm1
	movapd	%xmm2, %xmm0
	addpd	%xmm1, %xmm0
	subpd	%xmm1, %xmm2
	movups	%xmm0, -16(%rdx)
	movups	%xmm2, -16(%rdx,%rsi)
	cmpq	%rdx, %rdi
	jne	.L882
	addq	%r9, %r14
	addq	%r11, %rdi
	cmpq	%r10, %r14
	jb	.L883
	addq	%r9, %r9
	cmpq	%r9, %r10
	jnb	.L876
	movq	8(%rsp), %r14
.L877:
	pxor	%xmm0, %xmm0
	movsd	.LC28(%rip), %xmm1
	leaq	-8(,%r15,8), %rdx
	movq	%rbx, %rax
	cvtsi2sdq	%r15, %xmm0
	andq	$-16, %rdx
	leaq	16(%rbx,%rdx), %rdx
	divsd	%xmm0, %xmm1
	unpcklpd	%xmm1, %xmm1
	.p2align 5
	.p2align 4
	.p2align 3
.L880:
	movupd	(%rax), %xmm0
	addq	$16, %rax
	mulpd	%xmm1, %xmm0
	movups	%xmm0, -16(%rax)
	cmpq	%rax, %rdx
	jne	.L880
	jmp	.L873
.L912:
	jmp	.L912
	.p2align 4,,10
	.p2align 3
.L892:
	movl	$-6, %r8d
	jmp	.L863
.L889:
	movl	$-4, %r8d
	jmp	.L863
.L888:
	movl	$6, %esi
	jmp	.L867
.L869:
	movl	$-3, %r8d
	jmp	.L863
	.size	kru_sci160_convolve_fft, .-kru_sci160_convolve_fft
	.p2align 4
	.globl	kru_sci160_sum
	.type	kru_sci160_sum, @function
kru_sci160_sum:
	movq	%rcx, %r8
	xorl	%r9d, %r9d
	movq	%rdx, %rcx
	movq	%rsi, %rdx
	xorl	%esi, %esi
	jmp	reduction
	.size	kru_sci160_sum, .-kru_sci160_sum
	.p2align 4
	.globl	kru_sci160_dot
	.type	kru_sci160_dot, @function
kru_sci160_dot:
	movl	$1, %r9d
	jmp	reduction
	.size	kru_sci160_dot, .-kru_sci160_dot
	.p2align 4
	.globl	kru_sci160_norm2
	.type	kru_sci160_norm2, @function
kru_sci160_norm2:
	movq	%rcx, %r8
	movl	$2, %r9d
	movq	%rdx, %rcx
	movq	%rsi, %rdx
	xorl	%esi, %esi
	jmp	reduction
	.size	kru_sci160_norm2, .-kru_sci160_norm2
	.p2align 4
	.globl	kru_sci160_moments
	.type	kru_sci160_moments, @function
kru_sci160_moments:
	movq	%rcx, %r8
	xorl	%r9d, %r9d
	movq	%rdx, %rcx
	movq	%rsi, %rdx
	xorl	%esi, %esi
	jmp	moments
	.size	kru_sci160_moments, .-kru_sci160_moments
	.p2align 4
	.globl	kru_sci160_covariance
	.type	kru_sci160_covariance, @function
kru_sci160_covariance:
	movl	$1, %r9d
	jmp	moments
	.size	kru_sci160_covariance, .-kru_sci160_covariance
	.p2align 4
	.globl	kru_sci160_moments_merge
	.type	kru_sci160_moments_merge, @function
kru_sci160_moments_merge:
	subq	$16, %rsp
	pushq	$0
	call	merge
	addq	$24, %rsp
	ret
	.size	kru_sci160_moments_merge, .-kru_sci160_moments_merge
	.p2align 4
	.globl	kru_sci160_covariance_merge
	.type	kru_sci160_covariance_merge, @function
kru_sci160_covariance_merge:
	subq	$16, %rsp
	pushq	$1
	call	merge
	addq	$24, %rsp
	ret
	.size	kru_sci160_covariance_merge, .-kru_sci160_covariance_merge
	.p2align 4
	.globl	kru_sci160_axpy
	.type	kru_sci160_axpy, @function
kru_sci160_axpy:
	pushq	%r14
	movq	%rdi, %r14
	pushq	%r13
	movq	%rsi, %r13
	pushq	%r12
	movq	%rdx, %r12
	pushq	%rbp
	movq	%rcx, %rbp
	pushq	%rbx
	movq	%r9, %rbx
	subq	$8, %rsp
	pushq	56(%rsp)
	pushq	%r9
	movq	%r8, %r9
	movq	%rcx, %r8
	movq	%rdx, %rcx
	pushq	%rdx
	movq	%rsi, %rdx
	movq	%r12, %rsi
	call	vecwork
	addq	$32, %rsp
	movl	%eax, %edi
	testl	%eax, %eax
	jne	.L926
	movabsq	$9218868437227405312, %rdx
	movq	%xmm0, %rax
	notq	%rax
	testq	%rdx, %rax
	je	.L932
	testq	%r12, %r12
	je	.L926
	xorl	%eax, %eax
	.p2align 6
	.p2align 4
	.p2align 3
.L929:
	movsd	(%r14,%rax,8), %xmm1
	movq	%rax, %rdx
	mulsd	%xmm0, %xmm1
	addsd	0(%r13,%rax,8), %xmm1
	movsd	%xmm1, (%rbx,%rax,8)
	leaq	1(%rax), %rax
	cmpq	%rax, %r12
	jne	.L929
	movabsq	$9218868437227405312, %rcx
	xorl	%eax, %eax
	jmp	.L930
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L942:
	leaq	1(%rax), %rsi
	cmpq	%rdx, %rax
	je	.L941
	movq	%rsi, %rax
.L930:
	movq	(%rbx,%rax,8), %rsi
	andq	%rcx, %rsi
	cmpq	%rcx, %rsi
	jne	.L942
	movl	$-6, %edi
.L926:
	popq	%rbx
	movl	%edi, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
	.p2align 4,,10
	.p2align 3
.L941:
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L931:
	movsd	(%rbx,%rax,8), %xmm0
	movq	%rax, %rcx
	movsd	%xmm0, 0(%rbp,%rax,8)
	addq	$1, %rax
	cmpq	%rcx, %rdx
	jne	.L931
	popq	%rbx
	movl	%edi, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
.L932:
	movl	$-4, %edi
	jmp	.L926
	.size	kru_sci160_axpy, .-kru_sci160_axpy
	.p2align 4
	.globl	kru_sci160_gemv
	.type	kru_sci160_gemv, @function
kru_sci160_gemv:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$8, %rsp
	movq	64(%rsp), %r13
	testq	%rdx, %rdx
	je	.L956
	movq	%rsi, %r12
	testq	%rsi, %rsi
	je	.L956
	movq	%rdx, %rbx
	xorl	%edx, %edx
	movl	$-1, %esi
	movabsq	$1152921504606846975, %rax
	divq	%rbx
	cmpq	%r12, %rax
	jb	.L943
	subq	$8, %rsp
	movq	%r12, %rsi
	movq	%rcx, %rbp
	movq	%rbx, %rcx
	pushq	80(%rsp)
	imulq	%rbx, %rsi
	movq	%rbp, %rdx
	movq	%rdi, %r15
	pushq	%r13
	movq	%r8, %r14
	pushq	%r12
	call	vecwork
	addq	$32, %rsp
	movl	%eax, %esi
	testl	%eax, %eax
	jne	.L943
	movq	.LC3(%rip), %xmm7
	leaq	0(,%rbx,8), %rdi
	movq	%r15, %rdx
	xorl	%ecx, %ecx
	pxor	%xmm5, %xmm5
	movapd	%xmm7, %xmm8
	.p2align 4
	.p2align 3
.L953:
	pxor	%xmm9, %xmm9
	xorl	%eax, %eax
	movapd	%xmm9, %xmm4
	jmp	.L952
	.p2align 4,,10
	.p2align 3
.L971:
	subsd	%xmm4, %xmm1
	addq	$1, %rax
	addsd	%xmm0, %xmm1
	addsd	%xmm1, %xmm9
	cmpq	%rbx, %rax
	jnb	.L970
.L952:
	movapd	%xmm4, %xmm1
	movsd	(%rdx,%rax,8), %xmm0
	mulsd	0(%rbp,%rax,8), %xmm0
	movapd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	cmpltsd	%xmm5, %xmm2
	xorpd	%xmm7, %xmm3
	andpd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm2
	orpd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	movapd	%xmm0, %xmm6
	cmpltsd	%xmm5, %xmm2
	xorpd	%xmm8, %xmm6
	addsd	%xmm0, %xmm4
	andpd	%xmm2, %xmm6
	andnpd	%xmm0, %xmm2
	orpd	%xmm6, %xmm2
	comisd	%xmm2, %xmm3
	jnb	.L971
	subsd	%xmm4, %xmm0
	addq	$1, %rax
	addsd	%xmm1, %xmm0
	addsd	%xmm0, %xmm9
	cmpq	%rbx, %rax
	jb	.L952
.L970:
	addsd	%xmm9, %xmm4
	addq	%rdi, %rdx
	movsd	%xmm4, 0(%r13,%rcx,8)
	addq	$1, %rcx
	cmpq	%r12, %rcx
	jb	.L953
	movabsq	$9218868437227405312, %rdx
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L954:
	movq	0(%r13,%rax,8), %rcx
	andq	%rdx, %rcx
	cmpq	%rdx, %rcx
	je	.L960
	addq	$1, %rax
	cmpq	%r12, %rax
	jb	.L954
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L955:
	movsd	0(%r13,%rax,8), %xmm0
	movsd	%xmm0, (%r14,%rax,8)
	addq	$1, %rax
	cmpq	%r12, %rax
	jb	.L955
.L943:
	addq	$8, %rsp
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
.L956:
	movl	$-1, %esi
	jmp	.L943
.L960:
	movl	$-6, %esi
	jmp	.L943
	.size	kru_sci160_gemv, .-kru_sci160_gemv
	.p2align 4
	.globl	kru_sci160_gemm
	.type	kru_sci160_gemm, @function
kru_sci160_gemm:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$56, %rsp
	movq	120(%rsp), %r14
	testq	%rdx, %rdx
	je	.L984
	movq	%rcx, %rbx
	testq	%rcx, %rcx
	je	.L984
	movabsq	$1152921504606846975, %rcx
	movq	%rdx, %r13
	xorl	%edx, %edx
	movq	%rdi, %r11
	movq	%rcx, %rax
	movl	$-1, %edi
	divq	%rbx
	cmpq	%r13, %rax
	jb	.L972
	movq	%r8, %rbp
	testq	%r8, %r8
	je	.L972
	movq	%rcx, %rax
	xorl	%edx, %edx
	divq	%r8
	cmpq	%rbx, %rax
	jb	.L972
	cmpq	%r13, %rax
	jb	.L972
	subq	$8, %rsp
	movq	%r13, %rax
	movq	%rsi, %r12
	movq	%rbx, %rcx
	pushq	136(%rsp)
	movq	%r13, %rsi
	movq	%r9, %r15
	movq	%r11, %rdi
	pushq	%r14
	imulq	%r8, %rax
	movq	%r12, %rdx
	imulq	%r8, %rcx
	movq	%r15, %r8
	imulq	%rbx, %rsi
	movq	%rax, 48(%rsp)
	pushq	%rax
	movq	144(%rsp), %r9
	movq	%r11, 40(%rsp)
	call	vecwork
	addq	$32, %rsp
	movl	%eax, %edi
	testl	%eax, %eax
	jne	.L972
	movq	24(%rsp), %rcx
	movq	8(%rsp), %r11
	movq	%r14, %rax
	testq	%rcx, %rcx
	leaq	(%r14,%rcx,8), %rdx
	je	.L977
	movq	%rdx, %rcx
	subq	%r14, %rcx
	andl	$8, %ecx
	je	.L976
	leaq	8(%r14), %rax
	movq	$0x000000000, (%r14)
	cmpq	%rax, %rdx
	je	.L977
.L976:
	movq	$0x000000000, (%rax)
	addq	$16, %rax
	movq	$0x000000000, -8(%rax)
	cmpq	%rax, %rdx
	jne	.L976
.L977:
	movq	%r15, 40(%rsp)
	leaq	0(,%rbp,8), %rax
	xorl	%r10d, %r10d
	xorl	%edx, %edx
	movq	%rax, 16(%rsp)
	leaq	(%r14,%rax), %rcx
	xorl	%eax, %eax
	movl	%edi, 36(%rsp)
	movq	%r11, %rdi
	.p2align 4
	.p2align 3
.L975:
	movq	%rax, 8(%rsp)
	leaq	(%rdi,%r10,8), %r15
	leaq	(%r14,%rdx,8), %r11
	xorl	%r9d, %r9d
	xorl	%r8d, %r8d
	.p2align 4
	.p2align 3
.L979:
	movsd	(%r15,%r8,8), %xmm1
	leaq	(%r12,%r9,8), %rsi
	movq	%r11, %rax
	.p2align 5
	.p2align 4
	.p2align 3
.L978:
	movsd	(%rsi), %xmm0
	addq	$8, %rax
	addq	$8, %rsi
	mulsd	%xmm1, %xmm0
	addsd	-8(%rax), %xmm0
	movsd	%xmm0, -8(%rax)
	cmpq	%rax, %rcx
	jne	.L978
	addq	$1, %r8
	addq	%rbp, %r9
	cmpq	%rbx, %r8
	jb	.L979
	movq	8(%rsp), %rax
	movq	16(%rsp), %rsi
	addq	%rbp, %rdx
	addq	%rbx, %r10
	addq	$1, %rax
	addq	%rsi, %rcx
	cmpq	%r13, %rax
	jb	.L975
	movq	24(%rsp), %rbx
	movl	36(%rsp), %edi
	xorl	%eax, %eax
	movabsq	$9218868437227405312, %rdx
	movq	40(%rsp), %r15
	testq	%rbx, %rbx
	je	.L972
	movq	%rbx, %rsi
	jmp	.L981
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L1009:
	addq	$1, %rax
	cmpq	%rax, %rsi
	je	.L1008
.L981:
	movq	(%r14,%rax,8), %rcx
	andq	%rdx, %rcx
	cmpq	%rdx, %rcx
	jne	.L1009
	movl	$-6, %edi
.L972:
	addq	$56, %rsp
	movl	%edi, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L984:
	movl	$-1, %edi
	jmp	.L972
.L1008:
	movq	24(%rsp), %rdx
	xorl	%eax, %eax
	.p2align 5
	.p2align 4
	.p2align 3
.L982:
	movsd	(%r14,%rax,8), %xmm0
	movsd	%xmm0, (%r15,%rax,8)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L982
	jmp	.L972
	.size	kru_sci160_gemm, .-kru_sci160_gemm
	.section	.rodata
	.align 8
.LC1:
	.long	0
	.long	1071644672
	.align 16
.LC2:
	.long	0
	.long	0
	.long	0
	.long	-2147483648
	.align 16
.LC3:
	.long	0
	.long	-2147483648
	.long	0
	.long	0
	.align 8
.LC5:
	.long	0
	.long	1072693248
	.align 8
.LC6:
	.long	0
	.long	1138753536
	.align 8
.LC7:
	.long	1413754136
	.long	1075388923
	.align 8
.LC8:
	.long	1413754136
	.long	1074340347
	.align 8
.LC9:
	.long	-373963232
	.long	1141254203
	.align 8
.LC10:
	.long	1182875991
	.long	1013118107
	.align 8
.LC11:
	.long	1882238282
	.long	1021924039
	.align 8
.LC12:
	.long	-416040929
	.long	1030416371
	.align 8
.LC13:
	.long	329805065
	.long	1038488134
	.align 8
.LC14:
	.long	1744127204
	.long	1046144581
	.align 8
.LC15:
	.long	-1521039564
	.long	1053236707
	.align 8
.LC16:
	.long	436314138
	.long	1059717536
	.align 8
.LC17:
	.long	286331153
	.long	1065423121
	.align 8
.LC18:
	.long	1431655765
	.long	1069897045
	.align 8
.LC19:
	.long	-1103013376
	.long	1136714163
	.align 8
.LC20:
	.long	1673100695
	.long	1017545336
	.align 8
.LC21:
	.long	-416040929
	.long	1026222067
	.align 8
.LC22:
	.long	-1463780195
	.long	1034500468
	.align 8
.LC23:
	.long	-268904296
	.long	1042411224
	.align 8
.LC24:
	.long	-1216831652
	.long	1049787983
	.align 8
.LC25:
	.long	436314138
	.long	1056571808
	.align 8
.LC26:
	.long	381774871
	.long	1062650220
	.align 8
.LC27:
	.long	1431655765
	.long	1067799893
	.align 8
.LC28:
	.long	0
	.long	1073741824
	.section	.note.GNU-stack,"",@progbits
