	.file	"kru_cryptox169.c"
	.text
	.p2align 4
	.type	multiply.constprop.0, @function
multiply.constprop.0:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	movl	$121665, %r12d
	pushq	%rbp
	movq	%rdi, %rbp
	pushq	%rbx
	movq	56(%rsp), %r8
	movq	%r8, %rax
	mulq	%r12
	movq	%rax, %r8
	movq	64(%rsp), %rax
	movq	%rdx, %r9
	movq	%r8, %rcx
	movq	%r9, %rbx
	mulq	%r12
	shrdq	$51, %r9, %rcx
	shrq	$51, %rbx
	addq	%rax, %rcx
	movq	72(%rsp), %rax
	adcq	%rdx, %rbx
	movq	%rcx, %r10
	mulq	%r12
	movq	%rbx, %r11
	shrdq	$51, %rbx, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	movq	80(%rsp), %rax
	adcq	%rdx, %r11
	movq	%r10, %rsi
	mulq	%r12
	shrdq	$51, %r11, %rsi
	movq	%r11, %rdi
	shrq	$51, %rdi
	addq	%rsi, %rax
	movq	%rax, %rsi
	movq	88(%rsp), %rax
	adcq	%rdi, %rdx
	movq	%rdx, %rdi
	movq	%rsi, -24(%rsp)
	mulq	%r12
	shrdq	$51, %rdi, %rsi
	movq	%rdi, -16(%rsp)
	shrq	$51, %rdi
	addq	%rsi, %rax
	movabsq	$2251799813685247, %rsi
	adcq	%rdi, %rdx
	movq	%rax, %r14
	movq	%rax, -40(%rsp)
	movl	$19, %edi
	shrdq	$51, %rdx, %r14
	movq	%rdx, -32(%rsp)
	andq	%rsi, %r8
	movq	%r14, %rax
	mulq	%rdi
	xorl	%edi, %edi
	andq	%rdi, %r9
	movq	%rax, %r14
	movq	%rdx, %r15
	movq	-24(%rsp), %rax
	movq	-16(%rsp), %rdx
	addq	%r8, %r14
	adcq	%r9, %r15
	movq	%r14, %r8
	andq	%rsi, %rcx
	andq	%rdi, %rbx
	shrdq	$51, %r15, %r8
	movq	%r15, %r9
	shrq	$51, %r9
	addq	%r8, %rcx
	adcq	%r9, %rbx
	movq	%rcx, %r12
	andq	%rsi, %r10
	andq	%rdi, %r11
	movq	%rbx, %r13
	shrdq	$51, %rbx, %r12
	movq	%rbx, -48(%rsp)
	movl	$19, %ebx
	shrq	$51, %r13
	addq	%r10, %r12
	movq	%rcx, -56(%rsp)
	adcq	%r11, %r13
	movq	%r12, %r10
	andq	%rsi, %rax
	andq	%rdi, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	movq	-40(%rsp), %rax
	adcq	%rdx, %r11
	movq	%r10, %r8
	movq	-32(%rsp), %rdx
	andq	%rsi, %rax
	movq	%r11, %r9
	shrdq	$51, %r11, %r8
	andq	%rdi, %rdx
	shrq	$51, %r9
	addq	%rax, %r8
	adcq	%rdx, %r9
	movq	%r8, %rax
	andq	%rsi, %r14
	shrdq	$51, %r9, %rax
	mulq	%rbx
	addq	%r14, %rax
	andq	%rsi, %r12
	andq	%rsi, %r10
	andq	%rsi, %r8
	movq	%rax, 0(%rbp)
	movq	-56(%rsp), %rax
	movq	%r12, 16(%rbp)
	andq	%rsi, %rax
	movq	%r10, 24(%rbp)
	movq	%rax, 8(%rbp)
	movq	%rbp, %rax
	movq	%r8, 32(%rbp)
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.size	multiply.constprop.0, .-multiply.constprop.0
	.p2align 4
	.type	multiply, @function
multiply:
	pushq	%r15
	xorl	%edx, %edx
	pxor	%xmm0, %xmm0
	xorl	%r15d, %r15d
	pushq	%r14
	xorl	%esi, %esi
	pushq	%r13
	pushq	%r12
	xorl	%r12d, %r12d
	pushq	%rbp
	movq	%rdi, %rbp
	xorl	%edi, %edi
	pushq	%rbx
	subq	$48, %rsp
	movq	144(%rsp), %rax
	movq	%rdx, -112(%rsp)
	xorl	%edx, %edx
	movq	%rdx, -96(%rsp)
	movq	152(%rsp), %r14
	xorl	%edx, %edx
	movq	%rax, -120(%rsp)
	movq	160(%rsp), %rax
	movq	%rdx, -80(%rsp)
	xorl	%edx, %edx
	movq	%rax, -104(%rsp)
	movq	168(%rsp), %rax
	movq	%rdx, -64(%rsp)
	xorl	%edx, %edx
	movq	%rax, -88(%rsp)
	movq	176(%rsp), %rax
	movaps	%xmm0, -40(%rsp)
	movq	%rax, -72(%rsp)
	movaps	%xmm0, -24(%rsp)
	movaps	%xmm0, -8(%rsp)
	movaps	%xmm0, 8(%rsp)
	movaps	%xmm0, 24(%rsp)
	movq	%r14, -56(%rsp)
	movq	%r15, -48(%rsp)
.L5:
	movq	104(%rsp,%rdx,8), %r14
	movq	%rdx, %r8
	movq	-120(%rsp), %rax
	leal	1(%r12), %ebx
	mulq	104(%rsp,%rdx,8)
	salq	$4, %r8
	addq	%rax, %rsi
	movq	-56(%rsp), %rax
	adcq	%rdx, %rdi
	movq	%rsi, -40(%rsp,%r8)
	mulq	%r14
	movq	%rdi, -32(%rsp,%r8)
	movq	%rax, %r10
	movq	-104(%rsp), %rax
	movq	%rdx, %r11
	mulq	%r14
	movq	%rax, %rsi
	movq	-88(%rsp), %rax
	movq	%rdx, %rdi
	mulq	%r14
	movq	%rax, %r8
	movq	-72(%rsp), %rax
	movq	%rdx, %r9
	mulq	%r14
	movq	%rax, %r13
	movq	%rdx, %r14
	cmpl	$4, %r12d
	je	.L6
	movl	%ebx, %eax
	salq	$4, %rax
	addq	%r10, -40(%rsp,%rax)
	adcq	%r11, -32(%rsp,%rax)
	leal	2(%r12), %eax
	cmpl	$3, %r12d
	je	.L7
	salq	$4, %rax
	addq	%rsi, -40(%rsp,%rax)
	adcq	%rdi, -32(%rsp,%rax)
	leal	3(%r12), %eax
	cmpl	$2, %r12d
	je	.L9
	salq	$4, %rax
	addq	%r8, -40(%rsp,%rax)
	adcq	%r9, -32(%rsp,%rax)
	cmpl	$1, %r12d
	je	.L28
	addq	%r13, 24(%rsp)
	movl	$1, %r12d
	adcq	%rdx, 32(%rsp)
.L13:
	movl	%r12d, %edx
	movq	%rdx, %rax
	salq	$4, %rax
	movq	-40(%rsp,%rax), %rsi
	movq	-32(%rsp,%rax), %rdi
	jmp	.L5
	.p2align 4,,10
	.p2align 3
.L6:
	movq	%r10, %rax
	movq	%r11, %rdx
	salq	$2, %rax
	shldq	$2, %r10, %rdx
	addq	%r10, %rax
	adcq	%r11, %rdx
	shldq	$2, %rax, %rdx
	salq	$2, %rax
	subq	%r10, %rax
	sbbq	%r11, %rdx
	addq	%rax, -40(%rsp)
	adcq	%rdx, -32(%rsp)
.L7:
	movq	%rsi, %rax
	leal	-3(%r12), %ecx
	movq	%rdi, %rdx
	salq	$2, %rax
	salq	$4, %rcx
	shldq	$2, %rsi, %rdx
	addq	%rsi, %rax
	adcq	%rdi, %rdx
	shldq	$2, %rax, %rdx
	salq	$2, %rax
	subq	%rsi, %rax
	sbbq	%rdi, %rdx
	addq	%rax, -40(%rsp,%rcx)
	adcq	%rdx, -32(%rsp,%rcx)
.L9:
	movq	%r8, %rax
	leal	-2(%r12), %ecx
	movq	%r9, %rdx
	salq	$2, %rax
	salq	$4, %rcx
	shldq	$2, %r8, %rdx
	addq	%r8, %rax
	adcq	%r9, %rdx
	shldq	$2, %rax, %rdx
	salq	$2, %rax
	subq	%r8, %rax
	sbbq	%r9, %rdx
	addq	%rax, -40(%rsp,%rcx)
	movq	%r13, %rax
	adcq	%rdx, -32(%rsp,%rcx)
	leal	-1(%r12), %ecx
	movq	%r14, %rdx
	salq	$2, %rax
	salq	$4, %rcx
	shldq	$2, %r13, %rdx
	addq	%r13, %rax
	adcq	%r14, %rdx
	shldq	$2, %rax, %rdx
	salq	$2, %rax
	subq	%r13, %rax
	sbbq	%r14, %rdx
	addq	%rax, -40(%rsp,%rcx)
	adcq	%rdx, -32(%rsp,%rcx)
	cmpl	$5, %ebx
	je	.L29
	movl	%ebx, %r12d
	jmp	.L13
	.p2align 4,,10
	.p2align 3
.L29:
	movq	-32(%rsp), %r15
	movq	-40(%rsp), %r14
	movq	%r15, %r11
	movq	%r14, %r10
	shrdq	$51, %r15, %r10
	shrq	$51, %r11
	addq	-24(%rsp), %r10
	adcq	-16(%rsp), %r11
	movq	%r10, %r8
	movq	%r11, %r9
	shrdq	$51, %r11, %r8
	shrq	$51, %r9
	addq	-8(%rsp), %r8
	adcq	(%rsp), %r9
	movq	%r8, %rsi
	movq	%r9, %rdi
	shrdq	$51, %r9, %rsi
	shrq	$51, %rdi
	addq	8(%rsp), %rsi
	adcq	16(%rsp), %rdi
	movq	%rsi, %r12
	movq	%rdi, %r13
	shrdq	$51, %rdi, %r12
	shrq	$51, %r13
	addq	24(%rsp), %r12
	adcq	32(%rsp), %r13
	movq	%r12, %rcx
	movq	%r13, %rbx
	shrdq	$51, %r13, %rcx
	shrq	$51, %rbx
	movq	%rcx, %rax
	movq	%rbx, %rdx
	shldq	$2, %rax, %rdx
	salq	$2, %rax
	addq	%rcx, %rax
	adcq	%rbx, %rdx
	shldq	$2, %rax, %rdx
	salq	$2, %rax
	subq	%rcx, %rax
	movabsq	$2251799813685247, %rcx
	sbbq	%rbx, %rdx
	xorl	%ebx, %ebx
	andq	%rcx, %r14
	andq	%rbx, %r15
	addq	%rax, %r14
	adcq	%rdx, %r15
	movq	%r14, %rax
	andq	%rcx, %r10
	andq	%rbx, %r11
	shrdq	$51, %r15, %rax
	movq	%r15, %rdx
	shrq	$51, %rdx
	addq	%rax, %r10
	adcq	%rdx, %r11
	movq	%r10, %rax
	andq	%rcx, %r8
	andq	%rbx, %r9
	shrdq	$51, %r11, %rax
	movq	%r11, %rdx
	shrq	$51, %rdx
	addq	%rax, %r8
	adcq	%rdx, %r9
	movq	%r8, %rax
	andq	%rcx, %rsi
	andq	%rbx, %rdi
	shrdq	$51, %r9, %rax
	movq	%r9, %rdx
	shrq	$51, %rdx
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	%rsi, %rax
	andq	%rcx, %r12
	andq	%rbx, %r13
	shrdq	$51, %rdi, %rax
	movq	%rdi, %rdx
	shrq	$51, %rdx
	addq	%rax, %r12
	adcq	%rdx, %r13
	movq	%r12, %rax
	andq	%rcx, %r14
	shrdq	$51, %r13, %rax
	movq	%r13, %rdx
	movq	%rax, -120(%rsp)
	shrq	$51, %rdx
	movq	-120(%rsp), %rax
	movq	%rdx, -112(%rsp)
	movl	$19, %edx
	mulq	%rdx
	addq	%r14, %rax
	andq	%rcx, %r12
	andq	%rcx, %r10
	andq	%rcx, %r8
	andq	%rcx, %rsi
	movq	%rax, 0(%rbp)
	movq	%rbp, %rax
	movq	%r10, 8(%rbp)
	movq	%r8, 16(%rbp)
	movq	%rsi, 24(%rbp)
	movq	%r12, 32(%rbp)
	addq	$48, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L28:
	movl	$19, %eax
	imulq	$19, %rdx, %rcx
	movl	$2, %r12d
	mulq	%r13
	addq	%rdx, %rcx
	addq	%rax, -40(%rsp)
	adcq	%rcx, -32(%rsp)
	jmp	.L13
	.size	multiply, .-multiply
	.p2align 4
	.type	ladder, @function
ladder:
	pushq	%r15
	movq	%rdx, %rax
	pushq	%r14
	movabsq	$2251799813685247, %r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movabsq	$2251799813685247, %rbx
	subq	$1944, %rsp
	movzbl	2(%rax), %ecx
	movzbl	1(%rdx), %edx
	movq	%rsi, 320(%rsp)
	movzbl	6(%rax), %esi
	leaq	1344(%rsp), %r15
	salq	$16, %rcx
	salq	$8, %rdx
	movq	%rdi, 328(%rsp)
	orq	%rcx, %rdx
	movzbl	(%rax), %ecx
	orq	%rcx, %rdx
	movzbl	3(%rax), %ecx
	salq	$24, %rcx
	orq	%rcx, %rdx
	movzbl	4(%rax), %ecx
	salq	$32, %rcx
	orq	%rdx, %rcx
	movzbl	5(%rax), %edx
	salq	$40, %rdx
	orq	%rcx, %rdx
	movq	%rsi, %rcx
	salq	$48, %rcx
	orq	%rcx, %rdx
	movzbl	7(%rax), %ecx
	movq	%rcx, %rbp
	salq	$8, %rcx
	salq	$56, %rbp
	orq	%rdx, %rbp
	movzbl	8(%rax), %edx
	andq	%rbx, %rbp
	salq	$16, %rdx
	orq	%rcx, %rdx
	movzbl	9(%rax), %ecx
	orq	%rsi, %rdx
	movzbl	12(%rax), %esi
	salq	$24, %rcx
	orq	%rcx, %rdx
	movzbl	10(%rax), %ecx
	salq	$32, %rcx
	orq	%rdx, %rcx
	movzbl	11(%rax), %edx
	salq	$40, %rdx
	orq	%rcx, %rdx
	movq	%rsi, %rcx
	salq	$48, %rcx
	orq	%rcx, %rdx
	movzbl	13(%rax), %ecx
	movq	%rcx, %r11
	salq	$56, %r11
	orq	%rdx, %r11
	movzbl	14(%rax), %edx
	shrq	$3, %r11
	andq	%rbx, %r11
	salq	$16, %rdx
	salq	$8, %rcx
	orq	%rcx, %rdx
	movzbl	15(%rax), %ecx
	orq	%rsi, %rdx
	salq	$24, %rcx
	orq	%rdx, %rcx
	movzbl	16(%rax), %edx
	movzbl	20(%rax), %esi
	movq	%rbp, 1856(%rsp)
	movq	%r11, 1864(%rsp)
	movdqa	1856(%rsp), %xmm0
	salq	$32, %rdx
	salq	$8, %rsi
	movq	$0, 120(%rsp)
	orq	%rcx, %rdx
	movzbl	17(%rax), %ecx
	movaps	%xmm0, 336(%rsp)
	movq	$0, 112(%rsp)
	movq	$0, 104(%rsp)
	salq	$40, %rcx
	movq	$0, 168(%rsp)
	orq	%rdx, %rcx
	movzbl	18(%rax), %edx
	movq	$0, 160(%rsp)
	movq	$0, 144(%rsp)
	salq	$48, %rdx
	orq	%rcx, %rdx
	movzbl	19(%rax), %ecx
	movq	%rcx, %r9
	salq	$56, %r9
	orq	%rdx, %r9
	movzbl	21(%rax), %edx
	shrq	$6, %r9
	salq	$16, %rdx
	andq	%rbx, %r9
	orq	%rsi, %rdx
	movq	%r9, 1872(%rsp)
	orq	%rcx, %rdx
	movzbl	22(%rax), %ecx
	salq	$24, %rcx
	orq	%rdx, %rcx
	movzbl	23(%rax), %edx
	salq	$32, %rdx
	orq	%rcx, %rdx
	movzbl	24(%rax), %ecx
	movq	%rcx, %rsi
	salq	$40, %rsi
	orq	%rdx, %rsi
	movzbl	25(%rax), %edx
	movq	%rdx, %r8
	salq	$48, %r8
	orq	%rsi, %r8
	movzbl	26(%rax), %esi
	movq	%rsi, %rdi
	salq	$56, %rdi
	orq	%r8, %rdi
	shrq	%rdi
	andq	%rbx, %rdi
	salq	$8, %rdx
	xorl	%r8d, %r8d
	xorl	%r13d, %r13d
	salq	$16, %rsi
	movq	%rdi, 1880(%rsp)
	xorl	%r10d, %r10d
	movdqa	1872(%rsp), %xmm0
	orq	%rsi, %rdx
	xorl	%esi, %esi
	orq	%rcx, %rdx
	movzbl	27(%rax), %ecx
	movaps	%xmm0, 352(%rsp)
	salq	$24, %rcx
	orq	%rdx, %rcx
	movzbl	28(%rax), %edx
	salq	$32, %rdx
	orq	%rcx, %rdx
	movzbl	29(%rax), %ecx
	salq	$40, %rcx
	orq	%rdx, %rcx
	movzbl	30(%rax), %edx
	movzbl	31(%rax), %eax
	salq	$48, %rdx
	salq	$56, %rax
	orq	%rcx, %rdx
	xorl	%ecx, %ecx
	orq	%rdx, %rax
	movl	$1, %edx
	shrq	$12, %rax
	andq	%rbx, %rax
	xorl	%ebx, %ebx
	movq	%rax, 1888(%rsp)
	movq	%rax, 368(%rsp)
	movq	$0, 24(%rsp)
	movq	%r15, 312(%rsp)
	leaq	1392(%rsp), %r15
	movq	%r15, 256(%rsp)
	leaq	1584(%rsp), %r15
	movq	%r15, 240(%rsp)
	leaq	1632(%rsp), %r15
	movq	%r15, 288(%rsp)
	leaq	1728(%rsp), %r15
	movq	%r15, 296(%rsp)
	leaq	480(%rsp), %r15
	movq	%r15, 272(%rsp)
	leaq	1896(%rsp), %r15
	movq	%r15, 264(%rsp)
	leaq	1776(%rsp), %r15
	movq	%r15, 248(%rsp)
	leaq	528(%rsp), %r15
	movq	%r15, 280(%rsp)
	leaq	1816(%rsp), %r15
	movl	$1, 20(%rsp)
	movl	20(%rsp), %r12d
	movq	%r15, 304(%rsp)
	xorl	%r15d, %r15d
	movq	$0, (%rsp)
	movl	$254, 16(%rsp)
	movq	$1, 32(%rsp)
	movq	%rax, 88(%rsp)
	jmp	.L32
	.p2align 4,,10
	.p2align 3
.L60:
	movq	1896(%rsp), %rax
	movl	%r12d, %ecx
	movl	%r12d, 16(%rsp)
	sarl	$3, %ecx
	movq	1816(%rsp), %r13
	movq	1784(%rsp), %rbx
	movq	%rax, 32(%rsp)
	movq	1824(%rsp), %rax
	movslq	%ecx, %rcx
	movq	1864(%rsp), %r11
	movq	1792(%rsp), %r10
	movq	%rax, (%rsp)
	movq	1904(%rsp), %rax
	movq	1872(%rsp), %r9
	movq	1800(%rsp), %r8
	movq	%rax, 24(%rsp)
	movq	1832(%rsp), %rax
	movq	1880(%rsp), %rdi
	movq	1808(%rsp), %rsi
	movq	%rax, 144(%rsp)
	movq	1912(%rsp), %rax
	movq	%rax, 160(%rsp)
	movq	1840(%rsp), %rax
	movq	%rax, 168(%rsp)
	movq	1920(%rsp), %rax
	movq	%rax, 104(%rsp)
	movq	1848(%rsp), %rax
	movq	%rax, 112(%rsp)
	movq	1928(%rsp), %rax
	movq	%rax, 120(%rsp)
	movq	1888(%rsp), %rax
	movq	%rax, 88(%rsp)
	movq	320(%rsp), %rax
	movzbl	(%rax,%rcx), %r12d
	movl	16(%rsp), %eax
	movl	%eax, %ecx
	andl	$7, %ecx
	sarl	%cl, %r12d
	cmpl	$2, %eax
	setg	%cl
	movzbl	%cl, %ecx
	movl	%ecx, %eax
	movl	20(%rsp), %ecx
	andl	%r12d, %eax
	movl	%eax, 20(%rsp)
	movl	%eax, %r12d
.L32:
	xorl	%r12d, %ecx
	movq	%rdx, %r12
	movq	88(%rsp), %rax
	andl	$1, %ecx
	movq	%rbx, %rcx
	cmovne	%rbp, %r12
	cmovne	%rdx, %rbp
	movq	%r8, %rdx
	cmovne	%r11, %rcx
	cmovne	%rdi, %rdx
	cmovne	%r8, %rdi
	movq	%rsi, %r8
	cmovne	%rbx, %r11
	movq	%rbp, 48(%rsp)
	cmovne	%rax, %r8
	cmovne	%rsi, %rax
	movq	24(%rsp), %rsi
	movq	%rdx, 72(%rsp)
	movq	%rdi, 80(%rsp)
	movq	32(%rsp), %rdi
	movq	%r10, %rbx
	movq	%rax, 96(%rsp)
	cmovne	%r9, %rbx
	cmovne	%r10, %r9
	movq	160(%rsp), %rdx
	movq	%rdi, %rax
	movq	%r11, 56(%rsp)
	movq	104(%rsp), %r11
	cmove	%r13, %rax
	cmove	%rdi, %r13
	movq	(%rsp), %rdi
	movq	%rbx, 40(%rsp)
	movq	%r9, 64(%rsp)
	movq	120(%rsp), %r10
	movq	%rdi, %rbx
	movq	%r8, 88(%rsp)
	cmovne	%rsi, %rbx
	cmovne	%rdi, %rsi
	movq	144(%rsp), %rdi
	movq	%rax, 104(%rsp)
	movq	%r12, 24(%rsp)
	movq	%rdi, %r9
	movq	%rsi, 152(%rsp)
	movq	%rax, %rsi
	movq	%rbx, %rax
	cmovne	%rdx, %r9
	cmovne	%rdi, %rdx
	movq	%rcx, 32(%rsp)
	movq	168(%rsp), %rdi
	movq	%r13, 128(%rsp)
	movq	%rdi, %r8
	movq	%rdx, 160(%rsp)
	cmovne	%r11, %r8
	cmovne	%rdi, %r11
	movq	112(%rsp), %rdi
	movq	%r9, 144(%rsp)
	movq	%rbx, 112(%rsp)
	movq	%rdi, %rbp
	movq	%r11, 176(%rsp)
	cmovne	%r10, %rbp
	cmovne	%rdi, %r10
	xorl	%edi, %edi
	addq	%r12, %rsi
	adcq	$0, %rdi
	movq	%rsi, %r12
	movq	%r8, 168(%rsp)
	xorl	%edx, %edx
	addq	%rcx, %rax
	movq	%rdi, %r13
	movq	%r10, 192(%rsp)
	adcq	$0, %rdx
	shrdq	$51, %rdi, %r12
	shrq	$51, %r13
	addq	%rax, %r12
	movq	%r9, %rax
	adcq	%rdx, %r13
	movq	%r12, %r10
	xorl	%edx, %edx
	addq	40(%rsp), %rax
	adcq	$0, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	movq	%r8, %rax
	adcq	%rdx, %r11
	movq	%r10, %rcx
	xorl	%edx, %edx
	addq	72(%rsp), %rax
	adcq	$0, %rdx
	movq	%r11, %rbx
	shrdq	$51, %r11, %rcx
	movq	%rbp, 184(%rsp)
	shrq	$51, %rbx
	addq	%rcx, %rax
	movq	%rbp, %rcx
	movl	$19, %ebp
	adcq	%rbx, %rdx
	xorl	%ebx, %ebx
	addq	88(%rsp), %rcx
	movq	%rax, (%rsp)
	adcq	$0, %rbx
	shrdq	$51, %rdx, %rax
	movq	%rdx, 8(%rsp)
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %r8
	andq	%r14, %rsi
	andq	%r15, %rdi
	shrdq	$51, %rbx, %r8
	movq	%r8, %rax
	mulq	%rbp
	movq	%rax, %r8
	movq	%rdx, %r9
	addq	%rsi, %r8
	adcq	%rdi, %r9
	andq	%r14, %r12
	andq	%r15, %r13
	movq	%r12, %rax
	movq	%r8, %r12
	movq	%r13, %rdx
	movq	%r9, %r13
	shrdq	$51, %r9, %r12
	shrq	$51, %r13
	addq	%rax, %r12
	adcq	%rdx, %r13
	andq	%r14, %r10
	andq	%r15, %r11
	movq	%r10, %rax
	movq	%r12, %r10
	movq	%r11, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	movq	(%rsp), %rax
	adcq	%rdx, %r11
	movq	8(%rsp), %rdx
	andq	%r14, %rax
	andq	%r15, %rdx
	movq	%rax, %rsi
	movq	%r10, %rax
	shrdq	$51, %r11, %rax
	movq	%rdx, %rdi
	movq	%r11, %rdx
	shrq	$51, %rdx
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	%rsi, %rax
	andq	%r14, %rcx
	andq	%r15, %rbx
	shrdq	$51, %rdi, %rax
	movq	%rdi, %rdx
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %rax
	andq	%r14, %r8
	shrdq	$51, %rbx, %rax
	movabsq	$4503599627370494, %rbx
	mulq	%rbp
	addq	%rax, %r8
	andq	%r14, %rcx
	andq	%r14, %r10
	andq	%r14, %rsi
	andq	%r14, %r12
	movq	%r8, 200(%rsp)
	movq	%r12, 208(%rsp)
	movq	%r10, 216(%rsp)
	movq	%rsi, 224(%rsp)
	movq	%rcx, 232(%rsp)
	movq	%r8, 1728(%rsp)
	movq	%r12, 1736(%rsp)
	movq	%r10, 1744(%rsp)
	movq	%rsi, 1752(%rsp)
	movq	%rcx, 1760(%rsp)
	subq	$80, %rsp
	movdqa	1808(%rsp), %xmm1
	movq	392(%rsp), %rdi
	movq	%rcx, 72(%rsp)
	movdqa	1824(%rsp), %xmm0
	movq	%rcx, 32(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	movq	1424(%rsp), %rdi
	movq	104(%rsp), %r12
	xorl	%edx, %edx
	movq	184(%rsp), %rax
	movq	224(%rsp), %r9
	movq	%rdi, 200(%rsp)
	movq	264(%rsp), %r13
	movabsq	$4503599627370458, %rdi
	leaq	(%r12,%rdi), %r8
	movq	112(%rsp), %r12
	subq	%rax, %r8
	movq	192(%rsp), %rax
	leaq	(%r12,%rbx), %rcx
	movq	120(%rsp), %r12
	subq	%rax, %rcx
	movq	%r8, %rax
	shrdq	$51, %rdx, %rax
	shrq	$51, %rdx
	addq	%rcx, %rax
	leaq	(%r12,%rbx), %rcx
	movq	152(%rsp), %r12
	adcq	$0, %rdx
	movq	%rax, %r10
	subq	%r9, %rcx
	movq	%rax, %rsi
	movq	%rdx, %r11
	shrdq	$51, %rdx, %r10
	movq	248(%rsp), %r9
	movq	%rdx, %rdi
	shrq	$51, %r11
	addq	%rcx, %r10
	leaq	(%r12,%rbx), %rcx
	movq	168(%rsp), %r12
	adcq	$0, %r11
	movq	%r10, %rax
	subq	%r9, %rcx
	movq	%r11, %rdx
	shrdq	$51, %r11, %rax
	leaq	(%r12,%rbx), %r9
	movabsq	$2251799813685247, %r12
	shrq	$51, %rdx
	addq	%rcx, %rax
	adcq	$0, %rdx
	movq	%rax, %rcx
	subq	%r13, %r9
	movq	%rax, 80(%rsp)
	movq	%rdx, %rbx
	shrdq	$51, %rdx, %rcx
	movq	%rdx, 88(%rsp)
	shrq	$51, %rbx
	addq	%r9, %rcx
	adcq	$0, %rbx
	movq	%rcx, %rax
	andq	%r8, %r12
	shrdq	$51, %rbx, %rax
	mulq	%rbp
	movq	%rax, %r8
	movq	%rdx, %r9
	addq	%r12, %r8
	adcq	$0, %r9
	movq	%r8, %r12
	andq	%r14, %rsi
	andq	%r15, %rdi
	movq	%r9, %r13
	shrdq	$51, %r9, %r12
	shrq	$51, %r13
	addq	%rsi, %r12
	movq	80(%rsp), %rsi
	adcq	%rdi, %r13
	andq	%r14, %r10
	andq	%r15, %r11
	movq	88(%rsp), %rdi
	movq	%r10, %rax
	movq	%r12, %r10
	movq	%r11, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	adcq	%rdx, %r11
	movq	%r10, %rax
	andq	%r14, %rsi
	andq	%r15, %rdi
	shrdq	$51, %r11, %rax
	movq	%r11, %rdx
	shrq	$51, %rdx
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	%rsi, %rax
	andq	%r14, %rcx
	andq	%r15, %rbx
	shrdq	$51, %rdi, %rax
	movq	%rdi, %rdx
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %rax
	andq	%r14, %r8
	shrdq	$51, %rbx, %rax
	movabsq	$4503599627370494, %rbx
	mulq	%rbp
	addq	%rax, %r8
	andq	%r14, %r10
	andq	%r14, %rsi
	andq	%r14, %r12
	movq	%r8, 1808(%rsp)
	andq	%r14, %rcx
	movq	%r10, 1824(%rsp)
	movq	%rsi, 1832(%rsp)
	movdqa	1824(%rsp), %xmm0
	movq	%r12, 1816(%rsp)
	movdqa	1808(%rsp), %xmm1
	movq	%rcx, 1840(%rsp)
	movq	%r8, 104(%rsp)
	movq	%r10, 168(%rsp)
	movq	%rsi, 184(%rsp)
	movq	%rcx, 248(%rsp)
	movq	%rcx, 72(%rsp)
	movups	%xmm0, 56(%rsp)
	movq	%r12, 152(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	movq	336(%rsp), %rdi
	movq	%rcx, 32(%rsp)
	call	multiply
	movq	200(%rsp), %r12
	xorl	%edx, %edx
	movabsq	$4503599627370458, %rdi
	movq	1432(%rsp), %rcx
	movq	1440(%rsp), %r11
	leaq	(%r12,%rdi), %r8
	subq	1472(%rsp), %r8
	movq	1448(%rsp), %r13
	movabsq	$2251799813685247, %r12
	movq	%r8, %rax
	movq	%rcx, 120(%rsp)
	addq	%rbx, %rcx
	subq	1480(%rsp), %rcx
	shrdq	$51, %rdx, %rax
	shrq	$51, %rdx
	movq	%r11, 224(%rsp)
	movq	1456(%rsp), %r9
	addq	%rcx, %rax
	leaq	(%r11,%rbx), %rcx
	movq	%r13, 192(%rsp)
	adcq	$0, %rdx
	movq	%rax, %r10
	movq	%rax, %rsi
	movq	%r9, 112(%rsp)
	movq	%rdx, %r11
	shrdq	$51, %rdx, %r10
	movq	%rdx, %rdi
	leaq	(%r9,%rbx), %r9
	subq	1488(%rsp), %rcx
	shrq	$51, %r11
	addq	%rcx, %r10
	leaq	0(%r13,%rbx), %rcx
	adcq	$0, %r11
	movq	%r10, %rax
	subq	1496(%rsp), %rcx
	movq	%r11, %rdx
	shrdq	$51, %r11, %rax
	shrq	$51, %rdx
	addq	%rcx, %rax
	adcq	$0, %rdx
	movq	%rax, %rcx
	movq	%rax, 80(%rsp)
	subq	1504(%rsp), %r9
	movq	%rdx, %rbx
	shrdq	$51, %rdx, %rcx
	movq	%rdx, 88(%rsp)
	shrq	$51, %rbx
	addq	%r9, %rcx
	adcq	$0, %rbx
	movq	%rcx, %rax
	andq	%r8, %r12
	shrdq	$51, %rbx, %rax
	mulq	%rbp
	movq	%rax, %r8
	movq	%rdx, %r9
	addq	%r12, %r8
	adcq	$0, %r9
	movq	%r8, %r12
	andq	%r14, %rsi
	andq	%r15, %rdi
	movq	%r9, %r13
	shrdq	$51, %r9, %r12
	shrq	$51, %r13
	addq	%rsi, %r12
	movq	80(%rsp), %rsi
	adcq	%rdi, %r13
	andq	%r14, %r10
	andq	%r15, %r11
	movq	88(%rsp), %rdi
	movq	%r10, %rax
	movq	%r12, %r10
	movq	%r11, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	adcq	%rdx, %r11
	movq	%r10, %rax
	andq	%r14, %rsi
	andq	%r15, %rdi
	shrdq	$51, %r11, %rax
	movq	%r11, %rdx
	shrq	$51, %rdx
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	%rsi, %rax
	andq	%r14, %rcx
	andq	%r15, %rbx
	shrdq	$51, %rdi, %rax
	movq	%rdi, %rdx
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %rax
	andq	%r14, %r8
	shrdq	$51, %rbx, %rax
	mulq	%rbp
	addq	%r8, %rax
	andq	%r14, %rsi
	andq	%r14, %r12
	andq	%r14, %r10
	movq	%rsi, 1544(%rsp)
	andq	%r14, %rcx
	movq	208(%rsp), %rsi
	xorl	%edi, %edi
	addq	128(%rsp), %rsi
	movq	%rax, 1520(%rsp)
	movq	%r12, 1528(%rsp)
	adcq	$0, %rdi
	movq	%rsi, %r12
	xorl	%edx, %edx
	movq	232(%rsp), %rax
	addq	136(%rsp), %rax
	movq	%rdi, %r13
	movq	%r10, 1536(%rsp)
	adcq	$0, %rdx
	shrq	$51, %r13
	movq	%rcx, 1552(%rsp)
	shrdq	$51, %rdi, %r12
	addq	%rax, %r12
	movq	240(%rsp), %rax
	adcq	%rdx, %r13
	movq	%r12, %r10
	xorl	%edx, %edx
	addq	144(%rsp), %rax
	adcq	$0, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	movq	256(%rsp), %rax
	adcq	%rdx, %r11
	movq	%r10, %rcx
	xorl	%edx, %edx
	addq	160(%rsp), %rax
	adcq	$0, %rdx
	movq	%r11, %rbx
	shrdq	$51, %r11, %rcx
	shrq	$51, %rbx
	addq	%rcx, %rax
	movq	272(%rsp), %rcx
	adcq	%rbx, %rdx
	xorl	%ebx, %ebx
	addq	176(%rsp), %rcx
	movq	%rax, 80(%rsp)
	adcq	$0, %rbx
	shrdq	$51, %rdx, %rax
	movq	%rdx, 88(%rsp)
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %r8
	andq	%r14, %rsi
	andq	%r15, %rdi
	shrdq	$51, %rbx, %r8
	movq	%r8, %rax
	mulq	%rbp
	movq	%rax, %r8
	movq	%rdx, %r9
	addq	%rsi, %r8
	adcq	%rdi, %r9
	andq	%r14, %r12
	andq	%r15, %r13
	movq	%r12, %rax
	movq	%r8, %r12
	movq	%r13, %rdx
	movq	%r9, %r13
	shrdq	$51, %r9, %r12
	shrq	$51, %r13
	movq	256(%rsp), %r9
	addq	%rax, %r12
	adcq	%rdx, %r13
	andq	%r14, %r10
	andq	%r15, %r11
	movq	%r10, %rax
	movq	%r12, %r10
	movq	%r11, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	movq	208(%rsp), %r13
	addq	%rax, %r10
	movq	80(%rsp), %rax
	adcq	%rdx, %r11
	movq	88(%rsp), %rdx
	andq	%r14, %rax
	andq	%r15, %rdx
	movq	%rax, %rsi
	movq	%r10, %rax
	shrdq	$51, %r11, %rax
	movq	%rdx, %rdi
	movq	%r11, %rdx
	shrq	$51, %rdx
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	%rsi, %rax
	andq	%r14, %rcx
	andq	%r15, %rbx
	shrdq	$51, %rdi, %rax
	movq	%rdi, %rdx
	movabsq	$4503599627370458, %rdi
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %rax
	andq	%r14, %r8
	shrdq	$51, %rbx, %rax
	movabsq	$4503599627370494, %rbx
	mulq	%rbp
	addq	%r8, %rax
	andq	%r14, %r10
	andq	%r14, %rcx
	xorl	%edx, %edx
	movq	%r10, 1584(%rsp)
	movq	128(%rsp), %r10
	andq	%r14, %r12
	andq	%r14, %rsi
	movq	%rax, 1568(%rsp)
	movq	232(%rsp), %rax
	leaq	(%r10,%rdi), %r8
	movq	136(%rsp), %r10
	movq	%rcx, 1600(%rsp)
	subq	%r13, %r8
	movq	%rsi, 1592(%rsp)
	movq	272(%rsp), %r13
	leaq	(%r10,%rbx), %rcx
	movq	%r12, 1576(%rsp)
	subq	%rax, %rcx
	movq	%r8, %rax
	shrdq	$51, %rdx, %rax
	shrq	$51, %rdx
	addq	%rcx, %rax
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	144(%rsp), %rax
	movq	%rdx, %rdi
	movq	240(%rsp), %rdx
	movq	%rsi, %r10
	leaq	(%rax,%rbx), %rcx
	movq	%rdi, %r11
	movq	160(%rsp), %rax
	shrdq	$51, %rdi, %r10
	subq	%rdx, %rcx
	shrq	$51, %r11
	addq	%rcx, %r10
	leaq	(%rax,%rbx), %rcx
	adcq	$0, %r11
	movq	%r10, %rax
	subq	%r9, %rcx
	movq	176(%rsp), %r9
	movq	%r11, %rdx
	shrdq	$51, %r11, %rax
	shrq	$51, %rdx
	addq	%rcx, %rax
	adcq	$0, %rdx
	movq	%rax, %rcx
	addq	%rbx, %r9
	movq	%rax, 80(%rsp)
	subq	%r13, %r9
	movq	%rdx, %rbx
	shrdq	$51, %rdx, %rcx
	movq	%rdx, 88(%rsp)
	shrq	$51, %rbx
	addq	%r9, %rcx
	movabsq	$2251799813685247, %r9
	adcq	$0, %rbx
	movq	%rcx, %rax
	andq	%r8, %r9
	shrdq	$51, %rbx, %rax
	movq	%r9, %r12
	mulq	%rbp
	movq	%rax, %r8
	movq	%rdx, %r9
	addq	%r12, %r8
	adcq	$0, %r9
	movq	%r8, %r12
	andq	%r14, %rsi
	andq	%r15, %rdi
	movq	%r9, %r13
	shrdq	$51, %r9, %r12
	shrq	$51, %r13
	addq	%rsi, %r12
	movq	80(%rsp), %rsi
	adcq	%rdi, %r13
	andq	%r14, %r10
	andq	%r15, %r11
	movq	88(%rsp), %rdi
	movq	%r10, %rax
	movq	%r12, %r10
	movq	%r11, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	adcq	%rdx, %r11
	movq	%r10, %rax
	andq	%r14, %rsi
	andq	%r15, %rdi
	shrdq	$51, %r11, %rax
	movq	%r11, %rdx
	shrq	$51, %rdx
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	%rsi, %rax
	andq	%r14, %rcx
	andq	%r15, %rbx
	shrdq	$51, %rdi, %rax
	movq	%rdi, %rdx
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %rax
	andq	%r14, %r8
	shrdq	$51, %rbx, %rax
	mulq	%rbp
	addq	%r8, %rax
	andq	%r14, %r10
	andq	%r14, %rsi
	andq	%r14, %r12
	movq	%r10, 1632(%rsp)
	andq	%r14, %rcx
	movq	%rax, 1616(%rsp)
	movq	%r12, 1624(%rsp)
	movq	%rsi, 1640(%rsp)
	movq	280(%rsp), %rax
	movq	320(%rsp), %rdi
	movq	%rcx, 1648(%rsp)
	movq	%rax, 464(%rsp)
	movq	288(%rsp), %rax
	movq	%rcx, 32(%rsp)
	movq	%rax, 472(%rsp)
	movq	296(%rsp), %rax
	movdqa	464(%rsp), %xmm0
	movq	%rax, 480(%rsp)
	movq	304(%rsp), %rax
	movups	%xmm0, 40(%rsp)
	movq	%rax, 488(%rsp)
	movq	312(%rsp), %rax
	movdqa	480(%rsp), %xmm0
	movq	%rax, 496(%rsp)
	movq	496(%rsp), %rax
	movups	%xmm0, 56(%rsp)
	movdqa	1616(%rsp), %xmm0
	movq	%rax, 72(%rsp)
	movups	%xmm0, (%rsp)
	movdqa	1632(%rsp), %xmm0
	movups	%xmm0, 16(%rsp)
	call	multiply
	movq	104(%rsp), %rax
	movq	368(%rsp), %rdi
	movq	1664(%rsp), %r13
	movq	%rax, 512(%rsp)
	movq	152(%rsp), %rax
	movq	%rax, 520(%rsp)
	movq	168(%rsp), %rax
	movdqa	512(%rsp), %xmm0
	movq	%rax, 528(%rsp)
	movq	184(%rsp), %rax
	movups	%xmm0, 40(%rsp)
	movq	%rax, 536(%rsp)
	movq	248(%rsp), %rax
	movdqa	528(%rsp), %xmm0
	movq	%rax, 544(%rsp)
	movq	544(%rsp), %rax
	movups	%xmm0, 56(%rsp)
	movdqa	1568(%rsp), %xmm0
	movq	%rax, 72(%rsp)
	movq	1600(%rsp), %rax
	movups	%xmm0, (%rsp)
	movdqa	1584(%rsp), %xmm0
	movq	%rax, 32(%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	movq	1696(%rsp), %rsi
	xorl	%edi, %edi
	movq	1712(%rsp), %rax
	movq	1720(%rsp), %rdx
	movq	1672(%rsp), %r8
	movq	%r13, 104(%rsp)
	movq	%rsi, 168(%rsp)
	movq	1744(%rsp), %rsi
	movq	%rax, 80(%rsp)
	movq	1728(%rsp), %r11
	movq	%rsi, 136(%rsp)
	movq	%rax, %rsi
	movq	%rdx, %rax
	movq	1680(%rsp), %r10
	addq	%r13, %rsi
	movq	%rdx, 144(%rsp)
	movq	1736(%rsp), %rbx
	adcq	$0, %rdi
	movq	%rsi, %r12
	xorl	%edx, %edx
	addq	%r8, %rax
	adcq	$0, %rdx
	movq	%rdi, %r13
	shrdq	$51, %rdi, %r12
	movq	%r10, 184(%rsp)
	shrq	$51, %r13
	addq	%rax, %r12
	movq	%r11, %rax
	movq	1688(%rsp), %r9
	adcq	%rdx, %r13
	xorl	%edx, %edx
	addq	%r10, %rax
	movq	%r12, %r10
	movq	%r11, 152(%rsp)
	adcq	$0, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	movq	%rbx, %rax
	movq	%rbx, 128(%rsp)
	adcq	%rdx, %r11
	movq	%r10, %rcx
	xorl	%edx, %edx
	addq	%r9, %rax
	adcq	$0, %rdx
	movq	%r11, %rbx
	shrdq	$51, %r11, %rcx
	movq	%r8, 176(%rsp)
	shrq	$51, %rbx
	addq	%rcx, %rax
	movq	136(%rsp), %rcx
	movq	%r9, 160(%rsp)
	adcq	%rbx, %rdx
	xorl	%ebx, %ebx
	addq	168(%rsp), %rcx
	movq	%rax, 208(%rsp)
	adcq	$0, %rbx
	shrdq	$51, %rdx, %rax
	movq	%rdx, 216(%rsp)
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %r8
	andq	%r14, %rsi
	andq	%r15, %rdi
	shrdq	$51, %rbx, %r8
	movq	%r8, %rax
	mulq	%rbp
	movq	%rax, %r8
	movq	%rdx, %r9
	addq	%rsi, %r8
	adcq	%rdi, %r9
	andq	%r14, %r12
	andq	%r15, %r13
	movq	%r12, %rax
	movq	%r8, %r12
	movq	%r13, %rdx
	movq	%r9, %r13
	shrdq	$51, %r9, %r12
	shrq	$51, %r13
	addq	%rax, %r12
	adcq	%rdx, %r13
	andq	%r14, %r10
	andq	%r15, %r11
	movq	%r10, %rax
	movq	%r12, %r10
	movq	%r11, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	movq	208(%rsp), %rax
	adcq	%rdx, %r11
	movq	216(%rsp), %rdx
	andq	%r14, %rax
	andq	%r15, %rdx
	movq	%rax, %rsi
	movq	%r10, %rax
	shrdq	$51, %r11, %rax
	movq	%rdx, %rdi
	movq	%r11, %rdx
	shrq	$51, %rdx
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	%rsi, %rax
	andq	%r14, %rcx
	andq	%r15, %rbx
	shrdq	$51, %rdi, %rax
	movq	%rdi, %rdx
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %rax
	andq	%r14, %r8
	shrdq	$51, %rbx, %rax
	movabsq	$4503599627370494, %rbx
	mulq	%rbp
	addq	%r8, %rax
	andq	%r14, %r12
	andq	%r14, %rcx
	andq	%r14, %r10
	movq	%rax, 1760(%rsp)
	andq	%r14, %rsi
	movq	%r12, 1768(%rsp)
	movdqa	1760(%rsp), %xmm1
	movq	%rcx, 1792(%rsp)
	movq	%r10, 1776(%rsp)
	movq	%rsi, 1784(%rsp)
	movups	%xmm1, 40(%rsp)
	movq	376(%rsp), %rdi
	movdqa	1776(%rsp), %xmm0
	movq	%rcx, 72(%rsp)
	movq	%rcx, 32(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	movq	1840(%rsp), %rax
	movabsq	$4503599627370458, %rdi
	movq	144(%rsp), %rdx
	movq	184(%rsp), %r10
	movq	168(%rsp), %r9
	movq	%rax, 1968(%rsp)
	movq	104(%rsp), %rax
	movdqa	1808(%rsp), %xmm0
	leaq	(%rax,%rdi), %r8
	movq	80(%rsp), %rax
	movaps	%xmm0, 1936(%rsp)
	movdqa	1824(%rsp), %xmm0
	subq	%rax, %r8
	movq	176(%rsp), %rax
	movaps	%xmm0, 1952(%rsp)
	leaq	(%rax,%rbx), %rcx
	movq	%r8, %rax
	subq	%rdx, %rcx
	xorl	%edx, %edx
	shrdq	$51, %rdx, %rax
	shrq	$51, %rdx
	addq	%rcx, %rax
	leaq	(%r10,%rbx), %rcx
	adcq	$0, %rdx
	movq	%rax, %rsi
	movq	%rax, %r10
	movq	160(%rsp), %rax
	movq	%rdx, %rdi
	movq	152(%rsp), %rdx
	movq	%rdi, %r11
	shrdq	$51, %rdi, %r10
	subq	%rdx, %rcx
	shrq	$51, %r11
	addq	%rcx, %r10
	leaq	(%rax,%rbx), %rcx
	movq	128(%rsp), %rax
	adcq	$0, %r11
	subq	%rax, %rcx
	movq	%r10, %rax
	movq	%r11, %rdx
	shrdq	$51, %r11, %rax
	shrq	$51, %rdx
	addq	%rcx, %rax
	adcq	$0, %rdx
	addq	%rbx, %r9
	movq	%rax, %rcx
	movq	%rax, 80(%rsp)
	movq	136(%rsp), %rbx
	shrdq	$51, %rdx, %rcx
	movq	%rdx, 88(%rsp)
	subq	%rbx, %r9
	movq	%rdx, %rbx
	shrq	$51, %rbx
	addq	%r9, %rcx
	movabsq	$2251799813685247, %r9
	adcq	$0, %rbx
	movq	%rcx, %rax
	andq	%r8, %r9
	shrdq	$51, %rbx, %rax
	movq	%r9, %r12
	mulq	%rbp
	movq	%rax, %r8
	movq	%rdx, %r9
	addq	%r12, %r8
	adcq	$0, %r9
	movq	%r8, %r12
	andq	%r14, %rsi
	andq	%r15, %rdi
	movq	%r9, %r13
	shrdq	$51, %r9, %r12
	shrq	$51, %r13
	addq	%rsi, %r12
	movq	80(%rsp), %rsi
	adcq	%rdi, %r13
	andq	%r14, %r10
	andq	%r15, %r11
	movq	88(%rsp), %rdi
	movq	%r10, %rax
	movq	%r12, %r10
	movq	%r11, %rdx
	movq	%r13, %r11
	shrdq	$51, %r13, %r10
	shrq	$51, %r11
	addq	%rax, %r10
	adcq	%rdx, %r11
	movq	%r10, %rax
	andq	%r14, %rsi
	andq	%r15, %rdi
	shrdq	$51, %r11, %rax
	movq	%r11, %rdx
	shrq	$51, %rdx
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	%rsi, %rax
	andq	%r14, %rcx
	andq	%r15, %rbx
	shrdq	$51, %rdi, %rax
	movq	%rdi, %rdx
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %rax
	andq	%r14, %r8
	shrdq	$51, %rbx, %rax
	mulq	%rbp
	addq	%r8, %rax
	andq	%r14, %r10
	andq	%r14, %rsi
	andq	%r14, %r12
	movq	%r10, 1824(%rsp)
	andq	%r14, %rcx
	movq	%rsi, 1832(%rsp)
	movdqa	1824(%rsp), %xmm0
	movq	%rax, 1808(%rsp)
	movq	%r12, 1816(%rsp)
	movdqa	1808(%rsp), %xmm1
	movq	%rcx, 1840(%rsp)
	movq	%rcx, 72(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm0, 16(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm1, (%rsp)
	movq	%rcx, 32(%rsp)
	movq	352(%rsp), %rdi
	call	multiply
	movq	592(%rsp), %rax
	movdqa	560(%rsp), %xmm0
	movq	344(%rsp), %rdi
	movups	%xmm0, 40(%rsp)
	movdqa	576(%rsp), %xmm0
	movq	%rax, 72(%rsp)
	movq	448(%rsp), %rax
	movups	%xmm0, 56(%rsp)
	movdqa	416(%rsp), %xmm0
	movq	%rax, 32(%rsp)
	movups	%xmm0, (%rsp)
	movdqa	432(%rsp), %xmm0
	movups	%xmm0, 16(%rsp)
	call	multiply
	movq	1504(%rsp), %rax
	movdqa	1472(%rsp), %xmm0
	movq	328(%rsp), %rdi
	movups	%xmm0, 40(%rsp)
	movdqa	1488(%rsp), %xmm0
	movq	%rax, 72(%rsp)
	movq	1456(%rsp), %rax
	movups	%xmm0, 56(%rsp)
	movdqa	1424(%rsp), %xmm0
	movq	%rax, 32(%rsp)
	movups	%xmm0, (%rsp)
	movdqa	1440(%rsp), %xmm0
	movups	%xmm0, 16(%rsp)
	call	multiply
	addq	$32, %rsp
	movq	328(%rsp), %rdi
	movdqa	1488(%rsp), %xmm0
	movq	1520(%rsp), %rax
	movups	%xmm0, (%rsp)
	movdqa	1504(%rsp), %xmm0
	movq	%rax, 32(%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply.constprop.0
	movq	168(%rsp), %r8
	xorl	%r9d, %r9d
	addq	576(%rsp), %r8
	movq	88(%rsp), %rax
	adcq	$0, %r9
	movq	%r8, %rcx
	xorl	%edx, %edx
	addq	584(%rsp), %rax
	movq	%r9, %rbx
	adcq	$0, %rdx
	shrdq	$51, %r9, %rcx
	shrq	$51, %rbx
	addq	%rcx, %rax
	movq	80(%rsp), %rcx
	adcq	%rbx, %rdx
	movq	%rax, %rbx
	movq	192(%rsp), %rax
	movq	%rdx, %rsi
	movq	%rbx, %r10
	xorl	%edx, %edx
	addq	592(%rsp), %rax
	adcq	$0, %rdx
	movq	%rsi, %r11
	shrdq	$51, %rsi, %r10
	movq	%rsi, 56(%rsp)
	shrq	$51, %r11
	addq	%rax, %r10
	movq	%rbx, 48(%rsp)
	movq	160(%rsp), %rsi
	adcq	%rdx, %r11
	movq	%r10, %rax
	xorl	%edi, %edi
	addq	600(%rsp), %rsi
	adcq	$0, %rdi
	movq	%r11, %rdx
	shrdq	$51, %r11, %rax
	shrq	$51, %rdx
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	%rsi, %rax
	xorl	%ebx, %ebx
	addq	608(%rsp), %rcx
	adcq	$0, %rbx
	movq	%rdi, %rdx
	shrdq	$51, %rdi, %rax
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %rax
	andq	%r14, %r8
	andq	%r15, %r9
	shrdq	$51, %rbx, %rax
	mulq	%rbp
	addq	%r8, %rax
	adcq	%r9, %rdx
	movq	%rax, %r12
	movq	48(%rsp), %rax
	movq	%rdx, %r13
	movq	%r12, %r8
	movq	56(%rsp), %rdx
	shrdq	$51, %r13, %r8
	andq	%r14, %rax
	movq	%r13, %r9
	shrq	$51, %r9
	andq	%r15, %rdx
	addq	%r8, %rax
	adcq	%r9, %rdx
	movq	%rax, %r8
	movq	%r10, %rax
	movq	%rdx, %r9
	movq	%r8, %r10
	movq	%r11, %rdx
	andq	%r14, %rax
	movq	%r9, %r11
	shrdq	$51, %r9, %r10
	andq	%r15, %rdx
	shrq	$51, %r11
	addq	%rax, %r10
	adcq	%rdx, %r11
	movq	%r10, %rax
	andq	%r14, %rsi
	andq	%r15, %rdi
	shrdq	$51, %r11, %rax
	movq	%r11, %rdx
	shrq	$51, %rdx
	addq	%rax, %rsi
	adcq	%rdx, %rdi
	movq	%rsi, %rax
	andq	%r14, %rcx
	andq	%r15, %rbx
	shrdq	$51, %rdi, %rax
	movq	%rdi, %rdx
	shrq	$51, %rdx
	addq	%rax, %rcx
	adcq	%rdx, %rbx
	movq	%rcx, %rax
	andq	%r14, %r12
	shrdq	$51, %rbx, %rax
	mulq	%rbp
	addq	%r12, %rax
	andq	%r14, %rcx
	andq	%r14, %r10
	andq	%r14, %rsi
	movq	%rax, 624(%rsp)
	movq	%r8, %rax
	andq	%r14, %rax
	movq	%rcx, 656(%rsp)
	movq	%rax, 632(%rsp)
	movq	%r10, 640(%rsp)
	movq	%rsi, 648(%rsp)
	subq	$32, %rsp
	movdqa	656(%rsp), %xmm0
	movq	%rcx, 72(%rsp)
	movups	%xmm0, 40(%rsp)
	movdqa	672(%rsp), %xmm0
	movups	%xmm0, 56(%rsp)
	movdqa	1520(%rsp), %xmm0
	movups	%xmm0, (%rsp)
	movdqa	1536(%rsp), %xmm0
	movq	1552(%rsp), %rax
	movq	384(%rsp), %rdi
	movq	%rax, 32(%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	subl	$1, 96(%rsp)
	movl	96(%rsp), %r12d
	movq	1856(%rsp), %rdx
	movq	1936(%rsp), %rbp
	addq	$80, %rsp
	cmpl	$-1, %r12d
	jne	.L60
	movl	20(%rsp), %edi
	movl	$2, %ebp
	movdqa	1856(%rsp), %xmm2
	movdqu	1816(%rsp), %xmm4
	movdqu	1832(%rsp), %xmm5
	movl	%edi, %eax
	andl	$1, %eax
	negq	%rax
	testb	%dil, %dil
	leaq	720(%rsp), %rdi
	movq	%rax, %xmm0
	movq	1888(%rsp), %rax
	cmove	1808(%rsp), %rax
	punpcklqdq	%xmm0, %xmm0
	movdqa	%xmm0, %xmm1
	pand	%xmm0, %xmm2
	movq	%rax, 1808(%rsp)
	pandn	1776(%rsp), %xmm1
	movq	1928(%rsp), %rax
	cmove	1848(%rsp), %rax
	subq	$80, %rsp
	por	%xmm2, %xmm1
	movdqa	1952(%rsp), %xmm2
	movaps	%xmm1, 1856(%rsp)
	movdqa	%xmm0, %xmm1
	pandn	1872(%rsp), %xmm1
	pand	%xmm0, %xmm2
	movq	%rax, 1928(%rsp)
	por	%xmm2, %xmm1
	movq	%rax, 784(%rsp)
	movdqu	1976(%rsp), %xmm2
	movaps	%xmm1, 1872(%rsp)
	movdqa	%xmm0, %xmm1
	pand	%xmm0, %xmm2
	pandn	%xmm4, %xmm1
	movq	%rax, 1840(%rsp)
	por	%xmm2, %xmm1
	movups	%xmm1, 1896(%rsp)
	movdqa	%xmm1, %xmm2
	movdqu	1992(%rsp), %xmm1
	movaps	%xmm2, 752(%rsp)
	pand	%xmm0, %xmm1
	pandn	%xmm5, %xmm0
	movaps	%xmm2, 1808(%rsp)
	por	%xmm1, %xmm0
	movups	%xmm0, 1912(%rsp)
	movaps	%xmm0, 768(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm0, 16(%rsp)
	movups	%xmm2, 40(%rsp)
	movups	%xmm2, (%rsp)
	call	multiply
	movq	832(%rsp), %rax
	movdqa	800(%rsp), %xmm0
	movaps	%xmm0, 1760(%rsp)
	movdqa	816(%rsp), %xmm0
	movq	%rax, 1792(%rsp)
	movaps	%xmm0, 1776(%rsp)
	addq	$80, %rsp
	leaq	1680(%rsp), %rbx
	jmp	.L33
.L44:
	movl	$1, %ebp
.L33:
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	movq	%rbx, %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movaps	%xmm1, 1808(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 1840(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	addq	$80, %rsp
	cmpl	$1, %ebp
	jne	.L44
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	leaq	768(%rsp), %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movl	$5, %ebp
	movaps	%xmm1, 1712(%rsp)
	movaps	%xmm0, 1728(%rsp)
	movq	%rax, 1744(%rsp)
	movq	784(%rsp), %rdx
	movdqa	752(%rsp), %xmm2
	movq	%rax, 32(%rsp)
	movq	%rdx, 72(%rsp)
	movups	%xmm2, 40(%rsp)
	movdqa	768(%rsp), %xmm2
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	movups	%xmm2, 56(%rsp)
	call	multiply
	movq	832(%rsp), %rax
	movdqa	800(%rsp), %xmm0
	leaq	896(%rsp), %rdi
	movups	%xmm0, 40(%rsp)
	movdqa	816(%rsp), %xmm0
	movq	%rax, 72(%rsp)
	movq	880(%rsp), %rax
	movups	%xmm0, 56(%rsp)
	movdqa	848(%rsp), %xmm0
	movq	%rax, 32(%rsp)
	movups	%xmm0, (%rsp)
	movdqa	864(%rsp), %xmm0
	movups	%xmm0, 16(%rsp)
	call	multiply
	movq	928(%rsp), %rax
	movdqa	912(%rsp), %xmm0
	movdqa	896(%rsp), %xmm1
	movq	320(%rsp), %rdi
	movq	%rax, 1840(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm0, 16(%rsp)
	movaps	%xmm1, 1808(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm1, (%rsp)
	call	multiply
	movq	880(%rsp), %rax
	movdqa	848(%rsp), %xmm0
	leaq	944(%rsp), %rdi
	movups	%xmm0, 40(%rsp)
	movdqa	864(%rsp), %xmm0
	movq	%rax, 72(%rsp)
	movq	1696(%rsp), %rax
	movups	%xmm0, 56(%rsp)
	movdqa	1664(%rsp), %xmm0
	movq	%rax, 32(%rsp)
	movups	%xmm0, (%rsp)
	movdqa	1680(%rsp), %xmm0
	movups	%xmm0, 16(%rsp)
	call	multiply
	movq	976(%rsp), %rax
	movdqa	944(%rsp), %xmm0
	movaps	%xmm0, 1760(%rsp)
	movdqa	960(%rsp), %xmm0
	movq	%rax, 1792(%rsp)
	movaps	%xmm0, 1776(%rsp)
	addq	$80, %rsp
.L34:
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	movq	%rbx, %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movaps	%xmm1, 1808(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 1840(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	addq	$80, %rsp
	subl	$1, %ebp
	jne	.L34
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	leaq	912(%rsp), %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movl	$10, %ebp
	movaps	%xmm1, 1616(%rsp)
	movaps	%xmm0, 1632(%rsp)
	movq	%rax, 1648(%rsp)
	movq	976(%rsp), %rdx
	movdqa	944(%rsp), %xmm2
	movq	%rax, 32(%rsp)
	movups	%xmm0, 16(%rsp)
	movups	%xmm2, 40(%rsp)
	movdqa	960(%rsp), %xmm2
	movq	%rdx, 72(%rsp)
	movups	%xmm2, 56(%rsp)
	movups	%xmm1, (%rsp)
	call	multiply
	movq	1024(%rsp), %rax
	movdqa	992(%rsp), %xmm0
	movaps	%xmm0, 1760(%rsp)
	movdqa	1008(%rsp), %xmm0
	movq	%rax, 1792(%rsp)
	movaps	%xmm0, 1776(%rsp)
	addq	$80, %rsp
.L35:
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	movq	%rbx, %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movaps	%xmm1, 1808(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 1840(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	addq	$80, %rsp
	subl	$1, %ebp
	jne	.L35
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	leaq	960(%rsp), %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movl	$20, %ebp
	movaps	%xmm1, 1568(%rsp)
	movaps	%xmm0, 1584(%rsp)
	movq	%rax, 1600(%rsp)
	movq	1024(%rsp), %rdx
	movdqa	992(%rsp), %xmm2
	movq	%rax, 32(%rsp)
	movups	%xmm0, 16(%rsp)
	movups	%xmm2, 40(%rsp)
	movdqa	1008(%rsp), %xmm2
	movq	%rdx, 72(%rsp)
	movups	%xmm2, 56(%rsp)
	movups	%xmm1, (%rsp)
	call	multiply
	movq	1072(%rsp), %rax
	movdqa	1040(%rsp), %xmm0
	movaps	%xmm0, 1760(%rsp)
	movdqa	1056(%rsp), %xmm0
	movq	%rax, 1792(%rsp)
	movaps	%xmm0, 1776(%rsp)
	addq	$80, %rsp
.L36:
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	movq	%rbx, %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movaps	%xmm1, 1808(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 1840(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	addq	$80, %rsp
	subl	$1, %ebp
	jne	.L36
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	leaq	1008(%rsp), %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movl	$10, %ebp
	movaps	%xmm1, 1520(%rsp)
	movaps	%xmm0, 1536(%rsp)
	movq	%rax, 1552(%rsp)
	movq	1072(%rsp), %rdx
	movdqa	1040(%rsp), %xmm2
	movq	%rax, 32(%rsp)
	movups	%xmm0, 16(%rsp)
	movups	%xmm2, 40(%rsp)
	movdqa	1056(%rsp), %xmm2
	movq	%rdx, 72(%rsp)
	movups	%xmm2, 56(%rsp)
	movups	%xmm1, (%rsp)
	call	multiply
	movq	1120(%rsp), %rax
	movdqa	1088(%rsp), %xmm0
	movaps	%xmm0, 1760(%rsp)
	movdqa	1104(%rsp), %xmm0
	movq	%rax, 1792(%rsp)
	movaps	%xmm0, 1776(%rsp)
	addq	$80, %rsp
.L37:
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	movq	%rbx, %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movaps	%xmm1, 1808(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 1840(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	addq	$80, %rsp
	subl	$1, %ebp
	jne	.L37
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	leaq	1056(%rsp), %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movl	$50, %ebp
	movaps	%xmm1, 1472(%rsp)
	movaps	%xmm0, 1488(%rsp)
	movq	%rax, 1504(%rsp)
	movq	1024(%rsp), %rdx
	movdqa	992(%rsp), %xmm2
	movq	%rax, 32(%rsp)
	movups	%xmm0, 16(%rsp)
	movups	%xmm2, 40(%rsp)
	movdqa	1008(%rsp), %xmm2
	movq	%rdx, 72(%rsp)
	movups	%xmm2, 56(%rsp)
	movups	%xmm1, (%rsp)
	call	multiply
	movq	1168(%rsp), %rax
	movdqa	1136(%rsp), %xmm0
	movaps	%xmm0, 1760(%rsp)
	movdqa	1152(%rsp), %xmm0
	movq	%rax, 1792(%rsp)
	movaps	%xmm0, 1776(%rsp)
	addq	$80, %rsp
.L38:
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	movq	%rbx, %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movaps	%xmm1, 1808(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 1840(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	addq	$80, %rsp
	subl	$1, %ebp
	jne	.L38
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	leaq	1104(%rsp), %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movl	$100, %ebp
	movaps	%xmm1, 1424(%rsp)
	movaps	%xmm0, 1440(%rsp)
	movq	%rax, 1456(%rsp)
	movq	1168(%rsp), %rdx
	movdqa	1136(%rsp), %xmm2
	movq	%rax, 32(%rsp)
	movups	%xmm0, 16(%rsp)
	movups	%xmm2, 40(%rsp)
	movdqa	1152(%rsp), %xmm2
	movq	%rdx, 72(%rsp)
	movups	%xmm2, 56(%rsp)
	movups	%xmm1, (%rsp)
	call	multiply
	movq	1216(%rsp), %rax
	movdqa	1184(%rsp), %xmm0
	movaps	%xmm0, 1760(%rsp)
	movdqa	1200(%rsp), %xmm0
	movq	%rax, 1792(%rsp)
	movaps	%xmm0, 1776(%rsp)
	addq	$80, %rsp
.L39:
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	movq	%rbx, %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movaps	%xmm1, 1808(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 1840(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	addq	$80, %rsp
	subl	$1, %ebp
	jne	.L39
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	leaq	1152(%rsp), %rbp
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movq	%rbp, %rdi
	movl	$50, %r12d
	movaps	%xmm1, 1376(%rsp)
	movaps	%xmm0, 1392(%rsp)
	movq	%rax, 1408(%rsp)
	movq	1216(%rsp), %rdx
	movdqa	1184(%rsp), %xmm2
	movq	%rax, 32(%rsp)
	movups	%xmm0, 16(%rsp)
	movups	%xmm2, 40(%rsp)
	movdqa	1200(%rsp), %xmm2
	movq	%rdx, 72(%rsp)
	movups	%xmm2, 56(%rsp)
	movups	%xmm1, (%rsp)
	call	multiply
	movq	1264(%rsp), %rax
	movdqa	1232(%rsp), %xmm0
	movaps	%xmm0, 1760(%rsp)
	movdqa	1248(%rsp), %xmm0
	movq	%rax, 1792(%rsp)
	movaps	%xmm0, 1776(%rsp)
	addq	$80, %rsp
.L40:
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	movq	%rbx, %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movaps	%xmm1, 1808(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 1840(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	addq	$80, %rsp
	subl	$1, %r12d
	jne	.L40
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	leaq	1200(%rsp), %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movl	$5, %r12d
	movaps	%xmm1, 1328(%rsp)
	movaps	%xmm0, 1344(%rsp)
	movq	%rax, 1360(%rsp)
	movq	1168(%rsp), %rdx
	movdqa	1136(%rsp), %xmm2
	movq	%rax, 32(%rsp)
	movups	%xmm0, 16(%rsp)
	movups	%xmm2, 40(%rsp)
	movdqa	1152(%rsp), %xmm2
	movq	%rdx, 72(%rsp)
	movups	%xmm2, 56(%rsp)
	movups	%xmm1, (%rsp)
	call	multiply
	movq	1312(%rsp), %rax
	movdqa	1280(%rsp), %xmm0
	movaps	%xmm0, 1760(%rsp)
	movdqa	1296(%rsp), %xmm0
	movq	%rax, 1792(%rsp)
	movaps	%xmm0, 1776(%rsp)
	addq	$80, %rsp
.L41:
	movdqa	1680(%rsp), %xmm1
	movq	1712(%rsp), %rax
	movq	%rbx, %rdi
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movaps	%xmm1, 1808(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 1840(%rsp)
	movq	%rax, 72(%rsp)
	movq	%rax, 32(%rsp)
	movups	%xmm1, 40(%rsp)
	movups	%xmm0, 56(%rsp)
	movups	%xmm1, (%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	addq	$80, %rsp
	subl	$1, %r12d
	jne	.L41
	movq	1712(%rsp), %rax
	leaq	624(%rsp), %rdi
	movdqa	1680(%rsp), %xmm1
	subq	$80, %rsp
	movdqa	1776(%rsp), %xmm0
	movaps	%xmm1, 1808(%rsp)
	movaps	%xmm0, 1824(%rsp)
	movq	%rax, 1840(%rsp)
	movq	928(%rsp), %rdx
	movdqa	896(%rsp), %xmm2
	movq	%rax, 32(%rsp)
	movq	%rdx, 72(%rsp)
	movups	%xmm2, 40(%rsp)
	movdqa	912(%rsp), %xmm2
	movups	%xmm1, (%rsp)
	movups	%xmm2, 56(%rsp)
	movups	%xmm0, 16(%rsp)
	call	multiply
	movq	736(%rsp), %rax
	movq	%rbp, %rdi
	movdqa	704(%rsp), %xmm0
	movups	%xmm0, 40(%rsp)
	movdqa	720(%rsp), %xmm0
	movq	%rax, 72(%rsp)
	movq	1888(%rsp), %rax
	movups	%xmm0, 56(%rsp)
	movdqa	1856(%rsp), %xmm0
	movq	%rax, 32(%rsp)
	movups	%xmm0, (%rsp)
	movdqa	1872(%rsp), %xmm0
	movups	%xmm0, 16(%rsp)
	call	multiply
	movq	1264(%rsp), %rcx
	movdqa	1232(%rsp), %xmm0
	movabsq	$2251799813685247, %rdx
	movq	%xmm0, %r9
	movaps	%xmm0, 1280(%rsp)
	movdqa	1248(%rsp), %xmm0
	movq	%r9, %rax
	movq	%rcx, 1312(%rsp)
	andq	%rdx, %r9
	shrq	$51, %rax
	addq	1288(%rsp), %rax
	movq	%xmm0, %rsi
	movaps	%xmm0, 1296(%rsp)
	movq	%rax, %r8
	shrq	$51, %rax
	addq	%rsi, %rax
	andq	%rdx, %r8
	movq	%rax, %rdi
	shrq	$51, %rax
	addq	1304(%rsp), %rax
	movq	%r8, 1288(%rsp)
	movq	%rax, %rsi
	shrq	$51, %rax
	andq	%rdx, %rdi
	addq	%rcx, %rax
	andq	%rdx, %rsi
	movq	%rdi, 1296(%rsp)
	movq	%rax, %rcx
	shrq	$51, %rax
	movq	%rsi, 1304(%rsp)
	leaq	(%rax,%rax,8), %r10
	andq	%rdx, %rcx
	leaq	(%rax,%r10,2), %rax
	addq	%r9, %rax
	movq	%rax, 1280(%rsp)
	addq	$19, %rax
	movdqa	1280(%rsp), %xmm1
	movq	%rax, %r9
	shrq	$51, %rax
	addq	%r8, %rax
	andq	%rdx, %r9
	movq	%rax, %r8
	shrq	$51, %rax
	movq	%r9, 1760(%rsp)
	addq	%rdi, %rax
	andq	%rdx, %r8
	movq	%rax, %rdi
	shrq	$51, %rax
	movq	%r8, 1768(%rsp)
	movdqa	1760(%rsp), %xmm3
	addq	%rsi, %rax
	andq	%rdx, %rdi
	movq	%rax, %rsi
	shrq	$51, %rax
	movq	%rdi, 1776(%rsp)
	addq	%rcx, %rax
	andq	%rdx, %rsi
	movq	%rax, %r9
	movq	%rsi, 1784(%rsp)
	shrq	$51, %r9
	movq	%r9, %r10
	negq	%r10
	subq	$1, %r9
	movq	%r9, %xmm2
	movq	%r10, %xmm0
	andq	%r10, %rax
	andq	%r9, %rcx
	punpcklqdq	%xmm2, %xmm2
	punpcklqdq	%xmm0, %xmm0
	andq	%rdx, %rax
	pand	%xmm2, %xmm1
	pand	%xmm0, %xmm3
	orq	%rcx, %rax
	por	%xmm3, %xmm1
	salq	$12, %rax
	pand	1776(%rsp), %xmm0
	pand	1296(%rsp), %xmm2
	movhlps	%xmm1, %xmm6
	movq	%xmm1, %rdi
	movq	%xmm6, %rsi
	por	%xmm2, %xmm0
	movq	%rsi, %r8
	shrq	$13, %rsi
	movhlps	%xmm0, %xmm7
	salq	$51, %r8
	orq	%rdi, %r8
	movq	%xmm0, %rdi
	movq	%rdi, %r11
	shrq	$26, %rdi
	movq	%r8, 1184(%rsp)
	salq	$38, %r11
	orq	%r11, %rsi
	movq	%rsi, 1192(%rsp)
	movq	%xmm7, %rsi
	movq	%rsi, %r11
	shrq	$39, %rsi
	orq	%rsi, %rax
	movq	408(%rsp), %rsi
	salq	$25, %r11
	orq	%r11, %rdi
	movq	%rax, 1208(%rsp)
	movl	$1, %eax
	movb	%r8b, (%rsi)
	movq	%rdi, 1200(%rsp)
	addq	$80, %rsp
	.p2align 6
	.p2align 4
	.p2align 3
.L42:
	movl	%eax, %edx
	movl	%eax, %ecx
	shrl	$3, %edx
	andl	$7, %ecx
	movq	1104(%rsp,%rdx,8), %rdx
	sall	$3, %ecx
	shrq	%cl, %rdx
	movb	%dl, (%rsi,%rax)
	addq	$1, %rax
	cmpq	$32, %rax
	jne	.L42
	movq	248(%rsp), %rax
	leaq	1936(%rsp), %rdx
.L43:
	movb	$0, (%rax)
	addq	$2, %rax
	movb	$0, -1(%rax)
	cmpq	%rdx, %rax
	jne	.L43
	addq	$1944, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.size	ladder, .-ladder
	.p2align 4
	.type	exchange, @function
exchange:
	pushq	%rbp
	movq	%rsi, %rax
	movq	%rdx, %rsi
	movq	%rcx, %rdx
	pushq	%rbx
	movq	%rdi, %rbp
	subq	$40, %rsp
	testq	%rdi, %rdi
	sete	%cl
	testq	%rsi, %rsi
	sete	%dil
	orb	%dil, %cl
	jne	.L71
	testq	%rdx, %rdx
	je	.L71
	movq	%rbp, %rcx
	addq	%rax, %rcx
	jc	.L71
	cmpq	$-33, %rsi
	ja	.L71
	cmpq	$-33, %rdx
	ja	.L71
	cmpq	$31, %rax
	jbe	.L72
	leaq	32(%rsi), %rax
	cmpq	%rax, %rbp
	jb	.L83
.L65:
	leaq	32(%rdx), %rax
	cmpq	%rax, %rbp
	jnb	.L66
	cmpq	%rcx, %rdx
	jb	.L74
.L66:
	movq	%rsp, %rdi
	movq	%rsp, %rbx
	call	ladder
	movdqa	(%rsp), %xmm4
	movdqa	16(%rsp), %xmm3
	pxor	%xmm2, %xmm2
	movdqa	%xmm4, %xmm0
	movdqa	%xmm4, %xmm1
	movdqa	%xmm3, %xmm6
	punpcklbw	%xmm2, %xmm0
	movdqa	%xmm3, %xmm5
	punpckhbw	%xmm2, %xmm1
	punpcklbw	%xmm2, %xmm6
	punpckhbw	%xmm2, %xmm5
	movdqa	%xmm0, %xmm7
	pxor	%xmm2, %xmm2
	punpckhwd	%xmm2, %xmm7
	punpcklwd	%xmm2, %xmm0
	por	%xmm7, %xmm0
	movdqa	%xmm6, %xmm7
	punpckhwd	%xmm2, %xmm6
	punpcklwd	%xmm2, %xmm7
	por	%xmm7, %xmm0
	movdqa	%xmm5, %xmm7
	punpckhwd	%xmm2, %xmm5
	punpcklwd	%xmm2, %xmm7
	por	%xmm7, %xmm0
	movdqa	%xmm1, %xmm7
	punpckhwd	%xmm2, %xmm1
	punpcklwd	%xmm2, %xmm7
	por	%xmm7, %xmm1
	por	%xmm6, %xmm1
	por	%xmm5, %xmm1
	por	%xmm1, %xmm0
	movdqa	%xmm0, %xmm1
	psrldq	$8, %xmm1
	por	%xmm1, %xmm0
	movdqa	%xmm0, %xmm1
	psrldq	$4, %xmm1
	por	%xmm1, %xmm0
	movd	%xmm0, %edx
	testl	%edx, %edx
	jne	.L84
.L67:
	movq	%rbx, %rax
	leaq	32(%rsp), %rcx
	.p2align 4
	.p2align 4
	.p2align 3
.L68:
	movb	$0, (%rax)
	addq	$2, %rax
	movb	$0, -1(%rax)
	cmpq	%rax, %rcx
	jne	.L68
	testl	%edx, %edx
	je	.L75
	xorl	%eax, %eax
.L61:
	addq	$40, %rsp
	popq	%rbx
	popq	%rbp
	ret
	.p2align 4,,10
	.p2align 3
.L83:
	cmpq	%rcx, %rsi
	jnb	.L65
.L74:
	movl	$-2, %eax
	jmp	.L61
	.p2align 4,,10
	.p2align 3
.L84:
	movups	%xmm4, 0(%rbp)
	movups	%xmm3, 16(%rbp)
	jmp	.L67
.L71:
	movl	$-1, %eax
	jmp	.L61
.L75:
	movl	$-7, %eax
	jmp	.L61
.L72:
	movl	$-3, %eax
	jmp	.L61
	.size	exchange, .-exchange
	.p2align 4
	.globl	kru_cryptox169_x25519
	.type	kru_cryptox169_x25519, @function
kru_cryptox169_x25519:
	jmp	exchange
	.size	kru_cryptox169_x25519, .-kru_cryptox169_x25519
	.p2align 4
	.globl	kru_cryptox169_x25519_public
	.type	kru_cryptox169_x25519_public, @function
kru_cryptox169_x25519_public:
	leaq	base.0(%rip), %rcx
	jmp	exchange
	.size	kru_cryptox169_x25519_public, .-kru_cryptox169_x25519_public
	.section	.rodata
	.align 32
	.type	base.0, @object
	.size	base.0, 32
base.0:
	.string	"\t"
	.zero	30
	.section	.note.GNU-stack,"",@progbits
