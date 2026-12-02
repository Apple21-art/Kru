	.file	"kru_cryptoaead169.c"
	.intel_syntax noprefix
	.text
	.p2align 4
	.type	validate, @function
validate:
	mov	rax, rdi
	mov	rdi, rdx
	movabs	rdx, 274877906880
	cmp	rdx, r8
	jb	.L27
	test	rax, rax
	jne	.L45
	mov	edx, -1
	test	rsi, rsi
	je	.L45
.L96:
	mov	eax, edx
	ret
	.p2align 4,,10
	.p2align 3
.L45:
	mov	r11, rax
	add	r11, rsi
	jc	.L27
	cmp	rdi, -17
	ja	.L27
	test	rdi, rdi
	je	.L27
	test	r8, r8
	je	.L46
	mov	edx, -1
	test	rcx, rcx
	je	.L96
.L46:
	push	rbp
	push	rbx
	mov	rbx, rcx
	add	rbx, r8
	jc	.L33
	cmp	QWORD PTR 24[rsp], 0
	je	.L47
	mov	edx, -1
	test	r9, r9
	jne	.L47
.L1:
	mov	eax, edx
	pop	rbx
	pop	rbp
	ret
	.p2align 4,,10
	.p2align 3
.L27:
	mov	edx, -1
	mov	eax, edx
	ret
	.p2align 4,,10
	.p2align 3
.L47:
	mov	r10, r9
	add	r10, QWORD PTR 24[rsp]
	jc	.L33
	cmp	QWORD PTR 32[rsp], -33
	ja	.L33
	cmp	QWORD PTR 32[rsp], 0
	je	.L33
	cmp	QWORD PTR 40[rsp], -13
	ja	.L33
	cmp	QWORD PTR 40[rsp], 0
	je	.L33
	mov	rdx, QWORD PTR 40[rsp]
	lea	rbp, 12[rdx]
	cmp	rsi, r8
	jb	.L34
	mov	rdx, QWORD PTR 32[rsp]
	lea	rsi, 16[rdi]
	lea	r8, 32[rdx]
	cmp	rax, rcx
	je	.L12
	cmp	rax, r11
	jnb	.L13
	cmp	rax, rcx
	mov	rdx, rcx
	cmovnb	rdx, rax
	cmp	rdx, rbx
	jnb	.L15
	mov	edx, -2
	cmp	rcx, r11
	jb	.L1
.L15:
	cmp	rdi, r11
	jnb	.L48
	mov	edx, -2
	cmp	rax, rsi
	jb	.L1
.L48:
	cmp	rax, r9
	mov	rdx, r9
	cmovnb	rdx, rax
	cmp	rdx, r10
	jnb	.L49
	mov	edx, -2
	cmp	r9, r11
	jb	.L1
.L49:
	cmp	QWORD PTR 32[rsp], r11
	jnb	.L50
	mov	edx, -2
	cmp	rax, r8
	jb	.L1
.L50:
	cmp	QWORD PTR 40[rsp], r11
	jnb	.L13
	mov	edx, -2
	cmp	rax, rbp
	jb	.L1
.L13:
	mov	eax, DWORD PTR 48[rsp]
	xor	edx, edx
	test	eax, eax
	je	.L1
	cmp	rdi, rcx
	mov	rax, rcx
	cmovnb	rax, rdi
	cmp	rax, rbx
	jnb	.L51
	mov	edx, -2
	cmp	rcx, rsi
	jb	.L1
.L51:
	cmp	rdi, r9
	mov	rax, r9
	cmovnb	rax, rdi
	cmp	rax, r10
	jnb	.L52
	cmp	r9, rsi
	jb	.L42
.L52:
	cmp	QWORD PTR 32[rsp], rsi
	jnb	.L53
	mov	edx, -2
	cmp	rdi, r8
	jb	.L1
.L53:
	cmp	QWORD PTR 40[rsp], rsi
	jnb	.L54
	mov	edx, -2
	cmp	rdi, rbp
	jb	.L1
.L54:
	xor	edx, edx
	jmp	.L1
	.p2align 4,,10
	.p2align 3
.L33:
	mov	edx, -1
	jmp	.L1
.L12:
	cmp	rax, r11
	jb	.L15
	jmp	.L13
.L42:
	mov	edx, -2
	jmp	.L1
.L34:
	mov	edx, -3
	jmp	.L1
	.size	validate, .-validate
	.p2align 4
	.type	load64, @function
load64:
	mov	rax, QWORD PTR [rdi]
	ret
	.size	load64, .-load64
	.p2align 4
	.type	poly_block, @function
poly_block:
	push	r15
	mov	rax, rdi
	mov	r10d, DWORD PTR [rax]
	mov	r9d, DWORD PTR 32[rax]
	push	r14
	mov	r11d, DWORD PTR 28[rax]
	mov	r15d, DWORD PTR 12[rax]
	push	r13
	push	r12
	mov	r12d, DWORD PTR 8[rax]
	push	rbp
	mov	ebp, DWORD PTR 24[rax]
	push	rbx
	mov	ecx, DWORD PTR 3[rsi]
	mov	edx, DWORD PTR 6[rsi]
	mov	r8d, DWORD PTR [rsi]
	shr	ecx, 2
	mov	ebx, DWORD PTR 4[rax]
	shr	edx, 4
	and	r8d, 67108863
	and	ecx, 67108863
	add	r8d, DWORD PTR 36[rdi]
	add	ecx, DWORD PTR 40[rdi]
	and	edx, 67108863
	add	edx, DWORD PTR 44[rdi]
	mov	r13, r8
	mov	edi, DWORD PTR 9[rsi]
	imul	r13, r10
	mov	esi, DWORD PTR 12[rsi]
	shr	edi, 6
	add	edi, DWORD PTR 48[rax]
	shr	esi, 8
	add	esi, DWORD PTR 52[rax]
	mov	r14, rdi
	add	esi, 16777216
	imul	r14, rbp
	imul	rbp, rsi
	add	r13, r14
	mov	r14, rcx
	imul	r14, r9
	add	r13, r14
	mov	r14, rdx
	imul	r14, r11
	add	r13, r14
	mov	r14d, DWORD PTR 20[rax]
	imul	r14, rsi
	add	r14, r13
	mov	r13, rdi
	mov	QWORD PTR -8[rsp], r14
	mov	r14, r8
	imul	r13, r11
	imul	r14, rbx
	add	r13, r14
	mov	r14, rcx
	imul	r14, r10
	add	r14, r13
	mov	r13, rdx
	imul	r13, r9
	add	r13, r14
	lea	r14, 0[r13+rbp]
	mov	r13, r8
	mov	rbp, rdi
	imul	r13, r12
	imul	rbp, r9
	add	rbp, r13
	imul	r11, rsi
	mov	r13, rcx
	imul	r13, rbx
	imul	r9, rsi
	imul	rsi, r10
	add	r13, rbp
	mov	rbp, rdx
	imul	rbp, r10
	add	rbp, r13
	mov	r13, r8
	add	r11, rbp
	imul	r13, r15
	mov	rbp, rdi
	imul	rbp, r10
	imul	rdi, rbx
	add	rbp, r13
	mov	r13, rcx
	imul	r13, r12
	imul	rcx, r15
	add	r13, rbp
	mov	rbp, rdx
	imul	rbp, rbx
	imul	rdx, r12
	add	rbp, r13
	add	rbp, r9
	mov	r9d, DWORD PTR 16[rax]
	mov	rbx, QWORD PTR -8[rsp]
	imul	r8, r9
	add	rdi, r8
	add	rcx, rdi
	add	rdx, rcx
	add	rsi, rdx
	mov	rdx, rbx
	shr	rdx, 26
	add	rdx, r14
	mov	r8, rdx
	shr	r8, 26
	add	r8, r11
	mov	rdi, r8
	shr	rdi, 26
	add	rdi, rbp
	mov	rcx, rdi
	shr	rcx, 26
	add	rcx, rsi
	and	ebx, 67108863
	and	edx, 67108863
	and	r8d, 67108863
	mov	rsi, rcx
	and	edi, 67108863
	and	ecx, 67108863
	mov	DWORD PTR 44[rax], r8d
	shr	rsi, 26
	mov	DWORD PTR 48[rax], edi
	lea	rsi, [rsi+rsi*4]
	mov	DWORD PTR 52[rax], ecx
	add	rsi, rbx
	pop	rbx
	pop	rbp
	mov	r9d, esi
	shr	rsi, 26
	pop	r12
	pop	r13
	and	r9d, 67108863
	add	edx, esi
	pop	r14
	pop	r15
	mov	DWORD PTR 36[rax], r9d
	mov	DWORD PTR 40[rax], edx
	ret
	.size	poly_block, .-poly_block
	.p2align 4
	.type	poly_segment, @function
poly_segment:
	push	r15
	push	r14
	push	r13
	mov	r13, rsi
	push	r12
	mov	r12, rdi
	push	rbp
	mov	rbp, rdx
	push	rbx
	sub	rsp, 24
	cmp	rdx, 15
	jbe	.L103
	lea	r15, -16[rdx]
	mov	rbx, rsi
	mov	rax, r15
	and	rax, -16
	lea	r14, 16[rsi+rax]
	.p2align 4
	.p2align 3
.L104:
	mov	rsi, rbx
	mov	rdi, r12
	add	rbx, 16
	call	poly_block
	cmp	rbx, r14
	jne	.L104
	and	r15, -16
	and	ebp, 15
	lea	r13, 16[r13+r15]
.L103:
	test	rbp, rbp
	je	.L102
	pxor	xmm0, xmm0
	xor	eax, eax
	mov	rbx, rsp
	movaps	XMMWORD PTR [rsp], xmm0
	.p2align 5
	.p2align 4
	.p2align 3
.L106:
	movzx	edx, BYTE PTR 0[r13+rax]
	mov	BYTE PTR [rbx+rax], dl
	add	rax, 1
	cmp	rax, rbp
	jne	.L106
	mov	rsi, rbx
	mov	rdi, r12
	call	poly_block
	mov	rax, rbx
	lea	rdx, 16[rsp]
.L107:
	mov	BYTE PTR [rax], 0
	add	rax, 2
	mov	BYTE PTR -1[rax], 0
	cmp	rax, rdx
	jne	.L107
.L102:
	add	rsp, 24
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	pop	r15
	ret
	.size	poly_segment, .-poly_segment
	.p2align 4
	.type	tag_difference, @function
tag_difference:
	call	load64
	mov	rdx, rdi
	mov	rdi, rsi
	mov	rcx, rax
	call	load64
	lea	rdi, 8[rdx]
	xor	rcx, rax
	call	load64
	lea	rdi, 8[rsi]
	mov	rdx, rax
	call	load64
	xor	rax, rdx
	or	rax, rcx
	test	rax, rax
	setne	al
	movzx	eax, al
	ret
	.size	tag_difference, .-tag_difference
	.p2align 4
	.type	chacha_block, @function
chacha_block:
	movabs	rax, 7719281312240119090
	push	r15
	push	r14
	push	r13
	push	r12
	push	rbp
	mov	rbp, rdi
	push	rbx
	sub	rsp, 64
	mov	DWORD PTR -68[rsp], 857760878
	lea	r8, -56[rsp]
	mov	QWORD PTR -64[rsp], rax
	xor	eax, eax
	.p2align 5
	.p2align 4
	.p2align 3
.L121:
	mov	edi, DWORD PTR [rsi+rax]
	mov	DWORD PTR [r8+rax], edi
	add	rax, 4
	cmp	rax, 32
	jne	.L121
	mov	eax, DWORD PTR [rdx]
	mov	DWORD PTR -24[rsp], ecx
	lea	r13, -8[rsp]
	lea	r12, -72[rsp]
	mov	DWORD PTR -20[rsp], eax
	mov	rax, QWORD PTR 4[rdx]
	mov	edx, 1634760805
	mov	QWORD PTR -16[rsp], rax
	xor	eax, eax
	jmp	.L123
	.p2align 5
	.p2align 4,,10
	.p2align 3
.L139:
	mov	edx, DWORD PTR [rax+r12]
.L123:
	mov	DWORD PTR [rax+r13], edx
	add	rax, 4
	cmp	rax, 64
	jne	.L139
	mov	r15d, DWORD PTR 32[rsp]
	mov	eax, DWORD PTR 44[rsp]
	mov	DWORD PTR -108[rsp], 10
	mov	edx, DWORD PTR 36[rsp]
	mov	r14d, DWORD PTR -8[rsp]
	mov	QWORD PTR -96[rsp], rbp
	mov	esi, DWORD PTR 8[rsp]
	mov	ecx, DWORD PTR 40[rsp]
	mov	DWORD PTR -116[rsp], r15d
	mov	r15d, DWORD PTR 20[rsp]
	mov	r8d, DWORD PTR 24[rsp]
	mov	DWORD PTR -104[rsp], eax
	mov	eax, DWORD PTR 16[rsp]
	mov	r10d, DWORD PTR -4[rsp]
	mov	DWORD PTR -120[rsp], edx
	mov	ebx, DWORD PTR 12[rsp]
	mov	edi, DWORD PTR 28[rsp]
	mov	DWORD PTR -112[rsp], r15d
	mov	r15d, DWORD PTR 52[rsp]
	mov	r9d, DWORD PTR [rsp]
	mov	DWORD PTR -100[rsp], eax
	mov	r11d, DWORD PTR 4[rsp]
	mov	eax, DWORD PTR 48[rsp]
	mov	QWORD PTR -88[rsp], r12
	mov	edx, DWORD PTR -104[rsp]
	mov	ebp, DWORD PTR -112[rsp]
	mov	QWORD PTR -80[rsp], r13
	mov	r13d, r15d
	mov	r12d, DWORD PTR -100[rsp]
	.p2align 4
	.p2align 3
.L124:
	add	r10d, ebx
	add	r14d, esi
	add	r9d, r12d
	xor	edx, r10d
	xor	ecx, r14d
	xor	eax, r9d
	rol	edx, 16
	rol	ecx, 16
	add	edi, edx
	add	r8d, ecx
	rol	eax, 16
	xor	ebx, edi
	xor	esi, r8d
	rol	ebx, 12
	rol	esi, 12
	add	r10d, ebx
	add	r14d, esi
	xor	edx, r10d
	xor	ecx, r14d
	rol	edx, 8
	rol	ecx, 8
	lea	r15d, [rdi+rdx]
	mov	edi, DWORD PTR -116[rsp]
	add	r8d, ecx
	xor	esi, r8d
	xor	ebx, r15d
	rol	esi, 7
	add	edi, eax
	rol	ebx, 7
	xor	r12d, edi
	mov	DWORD PTR -112[rsp], esi
	mov	esi, DWORD PTR -120[rsp]
	rol	r12d, 12
	add	r9d, r12d
	xor	eax, r9d
	rol	eax, 8
	add	edi, eax
	add	r11d, ebp
	add	r14d, ebx
	xor	r13d, r11d
	xor	r12d, edi
	rol	r13d, 16
	rol	r12d, 7
	add	esi, r13d
	add	r10d, r12d
	xor	ebp, esi
	xor	ecx, r10d
	rol	ebp, 12
	rol	ecx, 16
	add	r11d, ebp
	xor	r13d, r11d
	rol	r13d, 8
	add	esi, r13d
	xor	r13d, r14d
	rol	r13d, 16
	xor	ebp, esi
	add	esi, ecx
	add	edi, r13d
	xor	r12d, esi
	rol	ebp, 7
	xor	ebx, edi
	rol	ebx, 12
	add	r14d, ebx
	xor	r13d, r14d
	rol	r13d, 8
	add	edi, r13d
	xor	ebx, edi
	mov	DWORD PTR -116[rsp], edi
	rol	ebx, 7
	rol	r12d, 12
	add	r9d, ebp
	add	r10d, r12d
	xor	edx, r9d
	xor	ecx, r10d
	rol	edx, 16
	rol	ecx, 8
	add	r8d, edx
	lea	edi, [rsi+rcx]
	mov	esi, DWORD PTR -112[rsp]
	xor	ebp, r8d
	xor	r12d, edi
	mov	DWORD PTR -120[rsp], edi
	rol	ebp, 12
	add	r11d, esi
	add	r9d, ebp
	rol	r12d, 7
	xor	eax, r11d
	xor	edx, r9d
	rol	eax, 16
	rol	edx, 8
	lea	edi, [rax+r15]
	add	r8d, edx
	xor	esi, edi
	xor	ebp, r8d
	rol	esi, 12
	rol	ebp, 7
	add	r11d, esi
	xor	eax, r11d
	rol	eax, 8
	add	edi, eax
	xor	esi, edi
	rol	esi, 7
	sub	DWORD PTR -108[rsp], 1
	jne	.L124
	mov	DWORD PTR 12[rsp], ebx
	mov	ebx, DWORD PTR -120[rsp]
	mov	r15d, r13d
	mov	DWORD PTR -100[rsp], r12d
	mov	r13, QWORD PTR -80[rsp]
	mov	DWORD PTR 36[rsp], ebx
	mov	ebx, DWORD PTR -100[rsp]
	mov	DWORD PTR -104[rsp], edx
	mov	edx, DWORD PTR -116[rsp]
	mov	DWORD PTR 16[rsp], ebx
	mov	ebx, DWORD PTR -104[rsp]
	mov	DWORD PTR -112[rsp], ebp
	mov	r12, QWORD PTR -88[rsp]
	mov	DWORD PTR 44[rsp], ebx
	mov	ebx, DWORD PTR -112[rsp]
	mov	DWORD PTR 32[rsp], edx
	mov	rbp, QWORD PTR -96[rsp]
	xor	edx, edx
	mov	DWORD PTR 48[rsp], eax
	mov	eax, 1634760805
	mov	DWORD PTR 52[rsp], r15d
	mov	DWORD PTR -4[rsp], r10d
	mov	DWORD PTR 40[rsp], ecx
	mov	DWORD PTR [rsp], r9d
	mov	DWORD PTR 24[rsp], r8d
	mov	DWORD PTR 20[rsp], ebx
	mov	DWORD PTR 4[rsp], r11d
	mov	DWORD PTR 28[rsp], edi
	mov	DWORD PTR 8[rsp], esi
	jmp	.L126
	.p2align 6
	.p2align 4,,10
	.p2align 3
.L140:
	mov	r14d, DWORD PTR [rdx+r13]
	mov	eax, DWORD PTR [rdx+r12]
.L126:
	add	eax, r14d
	mov	ecx, eax
	mov	BYTE PTR 0[rbp+rdx], al
	mov	BYTE PTR 1[rbp+rdx], ah
	shr	ecx, 16
	shr	eax, 24
	mov	BYTE PTR 2[rbp+rdx], cl
	mov	BYTE PTR 3[rbp+rdx], al
	add	rdx, 4
	cmp	rdx, 64
	jne	.L140
	mov	rax, r13
	lea	rdx, 56[rsp]
.L127:
	mov	BYTE PTR [rax], 0
	add	rax, 2
	mov	BYTE PTR -1[rax], 0
	cmp	rax, rdx
	jne	.L127
	mov	rax, r12
	.p2align 4
	.p2align 4
	.p2align 3
.L128:
	mov	BYTE PTR [rax], 0
	add	rax, 2
	mov	BYTE PTR -1[rax], 0
	cmp	rax, r13
	jne	.L128
	add	rsp, 64
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	pop	r15
	ret
	.size	chacha_block, .-chacha_block
	.p2align 4
	.type	chacha_xor, @function
chacha_xor:
	push	r15
	push	r14
	push	r13
	push	r12
	push	rbp
	push	rbx
	sub	rsp, 88
	mov	QWORD PTR 8[rsp], rcx
	lea	r13, 16[rsp]
	test	rdx, rdx
	je	.L142
	mov	r14, rdi
	mov	r15, rsi
	mov	rbp, rdx
	mov	r12, r8
	mov	ebx, 1
	lea	r13, 16[rsp]
	.p2align 4
	.p2align 3
.L146:
	mov	rsi, QWORD PTR 8[rsp]
	mov	ecx, ebx
	mov	rdx, r12
	mov	rdi, r13
	call	chacha_block
	mov	ecx, 64
	cmp	rbp, rcx
	cmovbe	rcx, rbp
	xor	eax, eax
	.p2align 5
	.p2align 4
	.p2align 3
.L143:
	movzx	edx, BYTE PTR [r15+rax]
	xor	dl, BYTE PTR [rax+r13]
	mov	BYTE PTR [r14+rax], dl
	add	rax, 1
	cmp	rcx, rax
	jne	.L143
	sub	rbp, rcx
	jne	.L144
.L142:
	lea	rax, 80[rsp]
.L145:
	mov	BYTE PTR 0[r13], 0
	add	r13, 2
	mov	BYTE PTR -1[r13], 0
	cmp	rax, r13
	jne	.L145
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
.L144:
	add	r14, rcx
	add	r15, rcx
	add	ebx, 1
	jmp	.L146
	.size	chacha_xor, .-chacha_xor
	.p2align 4
	.type	authenticate, @function
authenticate:
	push	r15
	mov	r15, rdi
	push	r14
	mov	r14, rcx
	xor	ecx, ecx
	push	r13
	push	r12
	mov	r12, r8
	push	rbp
	mov	rbp, rdx
	push	rbx
	sub	rsp, 184
	lea	r13, 32[rsp]
	mov	QWORD PTR [rsp], rsi
	mov	rsi, r9
	mov	rdx, QWORD PTR 240[rsp]
	mov	rdi, r13
	lea	rbx, 96[rsp]
	call	chacha_block
	mov	eax, DWORD PTR 32[rsp]
	movzx	edx, BYTE PTR 37[rsp]
	lea	r9, 112[rsp]
	movzx	esi, BYTE PTR 38[rsp]
	movzx	ecx, BYTE PTR 35[rsp]
	and	eax, 67108863
	sal	edx, 16
	movzx	r8d, BYTE PTR 40[rsp]
	mov	DWORD PTR 96[rsp], eax
	movzx	eax, BYTE PTR 36[rsp]
	sal	r8d, 16
	sal	eax, 8
	or	eax, edx
	mov	edx, esi
	or	eax, ecx
	sal	edx, 24
	movzx	ecx, BYTE PTR 41[rsp]
	or	eax, edx
	movzx	edx, BYTE PTR 39[rsp]
	shr	eax, 2
	sal	edx, 8
	and	eax, 67108611
	or	edx, r8d
	movzx	r8d, BYTE PTR 43[rsp]
	mov	DWORD PTR 100[rsp], eax
	or	edx, esi
	mov	esi, ecx
	sal	esi, 24
	sal	r8d, 16
	or	edx, esi
	movzx	esi, BYTE PTR 44[rsp]
	shr	edx, 4
	and	edx, 67092735
	mov	DWORD PTR 104[rsp], edx
	movzx	edx, BYTE PTR 42[rsp]
	sal	edx, 8
	or	edx, r8d
	mov	r8, r13
	or	edx, ecx
	mov	ecx, esi
	mov	rsi, r13
	sal	ecx, 24
	or	edx, ecx
	movzx	ecx, BYTE PTR 46[rsp]
	shr	edx, 6
	and	edx, 66076671
	sal	ecx, 16
	mov	DWORD PTR 108[rsp], edx
	movzx	edx, BYTE PTR 45[rsp]
	sal	edx, 8
	or	edx, ecx
	movzx	ecx, BYTE PTR 47[rsp]
	sal	ecx, 24
	or	edx, ecx
	mov	rcx, rbx
	shr	edx, 8
	and	edx, 1048575
	mov	DWORD PTR 112[rsp], edx
	mov	rdx, rbx
.L156:
	lea	eax, [rax+rax*4]
	add	rdx, 4
	mov	DWORD PTR 16[rdx], eax
	mov	eax, DWORD PTR 16[r8]
	mov	DWORD PTR 52[rdx], eax
	cmp	rdx, r9
	je	.L155
	mov	eax, DWORD PTR 4[rdx]
	add	r8, 4
	jmp	.L156
	.p2align 4,,10
	.p2align 3
.L155:
	mov	DWORD PTR 132[rsp], 0
	lea	rax, 64[r13]
	mov	QWORD PTR 136[rsp], 0
	mov	QWORD PTR 144[rsp], 0
.L157:
	mov	BYTE PTR [rsi], 0
	add	rsi, 2
	mov	BYTE PTR -1[rsi], 0
	cmp	rsi, rax
	jne	.L157
	mov	rdx, r12
	mov	rsi, r14
	mov	rdi, rbx
	mov	QWORD PTR 8[rsp], rcx
	call	poly_segment
	mov	rsi, QWORD PTR [rsp]
	mov	rdx, rbp
	mov	rdi, rbx
	call	poly_segment
	lea	rsi, 16[rsp]
	mov	rdi, rbx
	mov	QWORD PTR 16[rsp], r12
	mov	QWORD PTR 24[rsp], rbp
	call	poly_block
	mov	eax, DWORD PTR 136[rsp]
	mov	rcx, QWORD PTR 8[rsp]
	mov	r12d, eax
	and	eax, 67108863
	shr	r12d, 26
	add	r12d, DWORD PTR 140[rsp]
	mov	edi, r12d
	and	r12d, 67108863
	shr	edi, 26
	add	edi, DWORD PTR 144[rsp]
	mov	r10d, edi
	and	edi, 67108863
	shr	r10d, 26
	add	r10d, DWORD PTR 148[rsp]
	mov	edx, r10d
	mov	r11d, r10d
	or	r10d, -67108864
	shr	edx, 26
	and	r11d, 67108863
	lea	ebp, [rdx+rdx*4]
	add	ebp, DWORD PTR 132[rsp]
	mov	r14d, ebp
	and	ebp, 67108863
	lea	r8d, 5[rbp]
	shr	r14d, 26
	mov	edx, r8d
	add	r14d, eax
	shr	edx, 26
	add	edx, r14d
	mov	eax, edx
	shr	eax, 26
	add	eax, r12d
	mov	r9d, eax
	shr	r9d, 26
	add	r9d, edi
	mov	esi, r9d
	shr	esi, 26
	add	esi, r10d
	mov	r10d, esi
	mov	r13d, esi
	shr	r10d, 31
	sar	r13d, 31
	sub	r10d, 1
	and	ebp, r13d
	and	r14d, r13d
	and	edx, r10d
	and	r9d, r10d
	and	edi, r13d
	and	eax, r10d
	and	r9d, 67108863
	and	r12d, r13d
	and	eax, 67108863
	and	r11d, r13d
	or	r9d, edi
	and	edx, 67108863
	mov	edi, r8d
	or	eax, r12d
	or	edx, r14d
	and	edi, r10d
	and	edi, 67108863
	mov	r8d, edx
	shr	edx, 6
	or	edi, ebp
	sal	r8d, 26
	or	edi, r8d
	mov	r8d, DWORD PTR 152[rsp]
	lea	ebp, [rdi+r8]
	add	rdi, r8
	mov	r8d, eax
	shr	eax, 12
	sal	r8d, 20
	shr	rdi, 32
	mov	DWORD PTR [r15], ebp
	or	edx, r8d
	mov	r8d, DWORD PTR 156[rsp]
	add	rdx, r8
	add	rdx, rdi
	mov	edi, r9d
	sal	edi, 14
	mov	DWORD PTR 4[r15], edx
	shr	rdx, 32
	or	eax, edi
	mov	edi, DWORD PTR 160[rsp]
	add	rax, rdi
	add	rax, rdx
	mov	DWORD PTR 8[r15], eax
	shr	rax, 32
	mov	rdx, rax
	mov	eax, esi
	mov	esi, DWORD PTR 164[rsp]
	and	eax, r10d
	or	eax, r11d
	shr	r9d, 18
	sal	eax, 8
	or	eax, r9d
	add	rax, rsi
	add	rax, rdx
	mov	DWORD PTR 12[r15], eax
	lea	rax, 72[rbx]
.L158:
	mov	BYTE PTR [rcx], 0
	add	rcx, 2
	mov	BYTE PTR -1[rcx], 0
	cmp	rcx, rax
	jne	.L158
	add	rsp, 184
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	pop	r15
	ret
	.size	authenticate, .-authenticate
	.p2align 4
	.globl	kru_aead169_seal
	.type	kru_aead169_seal, @function
kru_aead169_seal:
	push	r15
	push	r14
	push	r13
	push	r12
	mov	r12, rdx
	push	rbp
	mov	rbp, r8
	push	rbx
	mov	rbx, rdi
	sub	rsp, 24
	mov	r15, QWORD PTR 96[rsp]
	push	1
	push	r15
	push	QWORD PTR 104[rsp]
	push	QWORD PTR 104[rsp]
	call	validate
	add	rsp, 32
	test	eax, eax
	jne	.L170
	mov	r14, rcx
	mov	rcx, QWORD PTR 88[rsp]
	mov	r8, r15
	mov	rdx, rbp
	mov	rsi, r14
	mov	rdi, rbx
	mov	DWORD PTR 12[rsp], eax
	mov	r13, r9
	call	chacha_xor
	sub	rsp, 8
	mov	rdx, rbp
	mov	rcx, r13
	push	r15
	mov	r9, QWORD PTR 104[rsp]
	mov	rsi, rbx
	mov	rdi, r12
	mov	r8, QWORD PTR 96[rsp]
	call	authenticate
	pop	rax
	pop	rdx
	mov	eax, DWORD PTR 12[rsp]
.L170:
	add	rsp, 24
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	pop	r15
	ret
	.size	kru_aead169_seal, .-kru_aead169_seal
	.p2align 4
	.globl	kru_aead169_open
	.type	kru_aead169_open, @function
kru_aead169_open:
	push	r15
	mov	r15, rdi
	push	r14
	push	r13
	mov	r13, rdx
	push	r12
	mov	r12, r8
	push	rbp
	mov	rbp, rcx
	push	rbx
	sub	rsp, 40
	push	0
	push	QWORD PTR 120[rsp]
	push	QWORD PTR 120[rsp]
	push	QWORD PTR 120[rsp]
	call	validate
	add	rsp, 32
	mov	r10d, eax
	test	eax, eax
	je	.L183
.L173:
	add	rsp, 40
	mov	eax, r10d
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	pop	r15
	ret
	.p2align 4,,10
	.p2align 3
.L183:
	mov	DWORD PTR 12[rsp], eax
	lea	rbx, 16[rsp]
	sub	rsp, 8
	mov	r14, r9
	push	QWORD PTR 120[rsp]
	mov	r9, QWORD PTR 120[rsp]
	mov	rcx, r14
	mov	rdx, r12
	mov	r8, QWORD PTR 112[rsp]
	mov	rsi, rbp
	mov	rdi, rbx
	call	authenticate
	mov	rsi, r13
	mov	rdi, rbx
	call	tag_difference
	lea	rdx, 48[rsp]
	pop	rcx
	pop	rsi
	mov	r10d, DWORD PTR 12[rsp]
.L175:
	mov	BYTE PTR [rbx], 0
	add	rbx, 2
	mov	BYTE PTR -1[rbx], 0
	cmp	rbx, rdx
	jne	.L175
	mov	DWORD PTR 12[rsp], r10d
	test	eax, eax
	jne	.L176
	mov	r8, QWORD PTR 112[rsp]
	mov	rcx, QWORD PTR 104[rsp]
	mov	rdx, r12
	mov	rsi, rbp
	mov	rdi, r15
	call	chacha_xor
	mov	r10d, DWORD PTR 12[rsp]
	jmp	.L173
.L176:
	mov	r10d, -4
	jmp	.L173
	.size	kru_aead169_open, .-kru_aead169_open
	.section	.note.GNU-stack,"",@progbits
