/* Kru R169 caller-buffer crypto, Linux x86-64 SysV ABI.
 * Checked wrapper assembly originated offline with GCC -O2 -fPIC,
 * freestanding, no builtins, general registers only. The .S is the build input.
 * SHA-256 context: 112-byte raw state followed by an eight-byte live marker.
 * Byte spans use unsigned end-exclusive bounds. Full mutable capacities are
 * checked for overlap before any write. SHA-256 lengths fit the FIPS 180-4
 * bit count, including HMAC padding and the HKDF block prefix/counter.
 */
	.intel_syntax noprefix
	.text
	.p2align 4
	.type	crypto169_wipe, @function
/* Explicitly clear wrapper-owned context and intermediate byte arrays. */
crypto169_wipe:
	test	rsi, rsi
	je	.L1
	lea	rax, [rdi+rsi]
	and	esi, 1
	je	.L3
	mov	BYTE PTR [rdi], 0
	add	rdi, 1
	cmp	rdi, rax
	je	.L14
	.p2align 4
	.p2align 4
	.p2align 3
.L3:
	mov	BYTE PTR [rdi], 0
	add	rdi, 2
	mov	BYTE PTR -1[rdi], 0
	cmp	rdi, rax
	jne	.L3
.L1:
	ret
.L14:
	ret
	.size	crypto169_wipe, .-crypto169_wipe
	.p2align 4
	.type	sha512_compress, @function
/* FIPS 180-4 SHA-512, 16-word rolling schedule and 80 rounds. */
sha512_compress:
	push	r15
	mov	r9, rdi
	lea	r8, 136[rsi]
	lea	rdi, 8[rsi]
	push	r14
	xor	esi, esi
	push	r13
	push	r12
	push	rbp
	push	rbx
	sub	rsp, 208
	lea	rbx, 80[rsp]
	.p2align 4
	.p2align 3
.L17:
	lea	rdx, -8[rdi]
	xor	eax, eax
	.p2align 5
	.p2align 4
	.p2align 3
.L16:
	movzx	ecx, BYTE PTR [rdx]
	sal	rax, 8
	add	rdx, 1
	or	rax, rcx
	cmp	rdi, rdx
	jne	.L16
	add	rdi, 8
	mov	QWORD PTR [rbx+rsi], rax
	add	rsi, 8
	cmp	r8, rdi
	jne	.L17
	mov	r13, QWORD PTR [r9]
	mov	r15, QWORD PTR 8[r9]
	mov	QWORD PTR 64[rsp], r9
	xor	edx, edx
	mov	rbp, QWORD PTR 16[r9]
	mov	r14, QWORD PTR 24[r9]
	mov	QWORD PTR 72[rsp], rbx
	mov	r8, QWORD PTR 32[r9]
	mov	r12, QWORD PTR 40[r9]
	mov	QWORD PTR 48[rsp], r13
	mov	r11, r15
	mov	r10, QWORD PTR 48[r9]
	mov	rax, QWORD PTR 56[r9]
	mov	QWORD PTR [rsp], rbp
	mov	rsi, r13
	mov	QWORD PTR 8[rsp], r14
	mov	QWORD PTR 16[rsp], r8
	mov	QWORD PTR 24[rsp], r12
	mov	QWORD PTR 32[rsp], r10
	mov	QWORD PTR 40[rsp], rax
	mov	QWORD PTR 56[rsp], r15
	jmp	.L19
	.p2align 4,,10
	.p2align 3
.L20:
	mov	r10, r12
	mov	rbp, r11
	mov	r12, r8
	mov	r11, rsi
	mov	r8, r9
	mov	rsi, rcx
.L19:
	mov	r13, rdx
	and	r13d, 15
	mov	rcx, QWORD PTR 80[rsp+r13*8]
	cmp	rdx, 15
	jbe	.L18
	lea	edi, -15[rdx]
	lea	r9d, -2[rdx]
	and	edi, 15
	and	r9d, 15
	mov	rdi, QWORD PTR 80[rsp+rdi*8]
	mov	r9, QWORD PTR 80[rsp+r9*8]
	mov	r15, rdi
	mov	rbx, rdi
	shr	rdi, 7
	ror	r15, 8
	ror	rbx
	xor	rbx, r15
	xor	rdi, rbx
	lea	ebx, -7[rdx]
	and	ebx, 15
	add	rcx, QWORD PTR 80[rsp+rbx*8]
	mov	rbx, r9
	add	rcx, rdi
	mov	rdi, r9
	rol	rbx, 3
	ror	rdi, 19
	shr	r9, 6
	xor	rdi, rbx
	xor	rdi, r9
	add	rcx, rdi
	mov	QWORD PTR 80[rsp+r13*8], rcx
.L18:
	mov	r9, r8
	mov	rdi, r8
	lea	rbx, sha512_round[rip]
	ror	r9, 18
	ror	rdi, 14
	xor	rdi, r9
	mov	r9, r8
	rol	r9, 23
	xor	rdi, r9
	mov	r9, r12
	xor	r9, r10
	and	r9, r8
	xor	r9, r10
	add	rdi, r9
	add	rdi, QWORD PTR [rbx+rdx*8]
	mov	r9, rsi
	add	rdx, 1
	add	rdi, rcx
	mov	rcx, rsi
	and	r9, r11
	add	rax, rdi
	mov	rdi, rsi
	rol	rcx, 30
	ror	rdi, 28
	xor	rcx, rdi
	mov	rdi, rsi
	rol	rdi, 25
	xor	rcx, rdi
	mov	rdi, rsi
	xor	rdi, r11
	and	rdi, rbp
	xor	rdi, r9
	lea	r9, [rax+r14]
	mov	r14, rbp
	add	rcx, rdi
	add	rcx, rax
	mov	rax, r10
	cmp	rdx, 80
	jne	.L20
	mov	rax, QWORD PTR [rsp]
	mov	rdi, r9
	mov	r9, QWORD PTR 64[rsp]
	mov	r13, QWORD PTR 48[rsp]
	mov	r15, QWORD PTR 56[rsp]
	add	rax, r11
	mov	rbx, QWORD PTR 72[rsp]
	mov	QWORD PTR 16[r9], rax
	mov	rax, QWORD PTR 8[rsp]
	add	r15, rsi
	add	r13, rcx
	mov	QWORD PTR [r9], r13
	mov	esi, 128
	add	rax, rbp
	mov	QWORD PTR 8[r9], r15
	mov	QWORD PTR 24[r9], rax
	mov	rax, QWORD PTR 16[rsp]
	add	rax, rdi
	mov	rdi, rbx
	mov	QWORD PTR 32[r9], rax
	mov	rax, QWORD PTR 24[rsp]
	add	rax, r8
	mov	QWORD PTR 40[r9], rax
	mov	rax, QWORD PTR 32[rsp]
	add	rax, r12
	mov	QWORD PTR 48[r9], rax
	mov	rax, QWORD PTR 40[rsp]
	add	rax, r10
	mov	QWORD PTR 56[r9], rax
	call	crypto169_wipe
	add	rsp, 208
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	pop	r15
	ret
	.size	sha512_compress, .-sha512_compress
	.p2align 4
	.type	sha512_raw_init, @function
sha512_raw_init:
	mov	esi, 216
	mov	rdx, rdi
	call	crypto169_wipe
	movabs	rax, 7640891576956012808
	mov	QWORD PTR [rdx], rax
	movabs	rax, -4942790177534073029
	mov	QWORD PTR 8[rdx], rax
	movabs	rax, 4354685564936845355
	mov	QWORD PTR 16[rdx], rax
	movabs	rax, -6534734903238641935
	mov	QWORD PTR 24[rdx], rax
	movabs	rax, 5840696475078001361
	mov	QWORD PTR 32[rdx], rax
	movabs	rax, -7276294671716946913
	mov	QWORD PTR 40[rdx], rax
	movabs	rax, 2270897969802886507
	mov	QWORD PTR 48[rdx], rax
	movabs	rax, 6620516959819538809
	mov	QWORD PTR 56[rdx], rax
	movabs	rax, 3472892367454360395
	mov	QWORD PTR 208[rdx], rax
	ret
	.size	sha512_raw_init, .-sha512_raw_init
	.p2align 4
	.type	sha512_raw_update, @function
/* Update the 128-bit byte counter, then handle pending and full blocks. */
sha512_raw_update:
	test	rdx, rdx
	je	.L48
	push	r15
	push	r14
	push	r13
	push	r12
	mov	r12, rdx
	push	rbp
	mov	rbp, rdi
	push	rbx
	mov	rax, QWORD PTR 64[rdi]
	mov	rcx, rax
	add	rcx, rdx
	mov	rdx, QWORD PTR 72[rdi]
	adc	rdx, 0
	mov	rdi, rdx
	shr	rdi, 61
	jne	.L37
	and	eax, 127
	mov	QWORD PTR 72[rbp], rdx
	mov	r13, rsi
	mov	QWORD PTR 64[rbp], rcx
	mov	rdx, rax
	jne	.L51
	cmp	r12, 127
	jbe	.L36
.L35:
	mov	r14, r12
	lea	r15, -128[r12]
	mov	rbx, r13
	and	r14, -128
	add	r14, r13
	.p2align 4
	.p2align 3
.L33:
	mov	rsi, rbx
	mov	rdi, rbp
	sub	rbx, -128
	call	sha512_compress
	cmp	rbx, r14
	jne	.L33
	and	r15, -128
	and	r12d, 127
	lea	r13, 128[r13+r15]
.L32:
	test	r12, r12
	je	.L26
.L36:
	xor	eax, eax
	.p2align 5
	.p2align 4
	.p2align 3
.L34:
	movzx	edx, BYTE PTR 0[r13+rax]
	mov	BYTE PTR 80[rbp+rax], dl
	add	rax, 1
	cmp	rax, r12
	jne	.L34
.L26:
	xor	eax, eax
.L25:
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	pop	r15
	ret
	.p2align 4,,10
	.p2align 3
.L51:
	mov	ebx, 128
	lea	rsi, 0[rbp+rdx]
	sub	rbx, rax
	cmp	rbx, r12
	cmova	rbx, r12
	xor	eax, eax
	.p2align 5
	.p2align 4
	.p2align 3
.L31:
	movzx	ecx, BYTE PTR 0[r13+rax]
	mov	BYTE PTR 80[rsi+rax], cl
	add	rax, 1
	cmp	rbx, rax
	jne	.L31
	lea	rax, [rbx+rdx]
	cmp	rax, 128
	jne	.L26
	lea	rsi, 80[rbp]
	mov	rdi, rbp
	sub	r12, rbx
	add	r13, rbx
	call	sha512_compress
	cmp	r12, 127
	ja	.L35
	jmp	.L32
	.p2align 4,,10
	.p2align 3
.L48:
	xor	eax, eax
	ret
.L37:
	mov	eax, -5
	jmp	.L25
	.size	sha512_raw_update, .-sha512_raw_update
	.p2align 4
	.type	sha512_raw_final, @function
/* Add final SHA-512 padding and the 128-bit big-endian bit count. */
sha512_raw_final:
	push	r12
	mov	r12, rsi
	push	rbp
	push	rbx
	mov	rdx, QWORD PTR 64[rdi]
	mov	rbx, rdi
	and	edx, 127
	lea	rax, 1[rdx]
	mov	BYTE PTR 80[rdi+rdx], -128
	cmp	rax, 112
	ja	.L53
	mov	esi, 112
	lea	rbp, 80[rdi]
	sub	rsi, rax
.L54:
	lea	rdi, 0[rbp+rax]
	mov	ecx, 56
	call	crypto169_wipe
	mov	rax, QWORD PTR 72[rbx]
	mov	rsi, QWORD PTR 64[rbx]
	shrd	rsi, rax, 61
	lea	rax, 192[rbx]
	.p2align 5
	.p2align 4
	.p2align 3
.L55:
	mov	rdx, rsi
	add	rax, 1
	shr	rdx, cl
	sub	ecx, 8
	mov	BYTE PTR -1[rax], dl
	cmp	ecx, -8
	jne	.L55
	mov	rax, QWORD PTR 64[rbx]
	mov	ecx, 56
	lea	rsi, 0[0+rax*8]
	lea	rax, 200[rbx]
	.p2align 5
	.p2align 4
	.p2align 3
.L56:
	mov	rdx, rsi
	add	rax, 1
	shr	rdx, cl
	sub	ecx, 8
	mov	BYTE PTR -1[rax], dl
	cmp	ecx, -8
	jne	.L56
	mov	rdi, rbx
	mov	rsi, rbp
	call	sha512_compress
	xor	edi, edi
	.p2align 4
	.p2align 3
.L58:
	mov	rsi, QWORD PTR [rbx+rdi]
	lea	rax, [r12+rdi]
	mov	ecx, 56
	.p2align 5
	.p2align 4
	.p2align 3
.L57:
	mov	rdx, rsi
	add	rax, 1
	shr	rdx, cl
	sub	ecx, 8
	mov	BYTE PTR -1[rax], dl
	cmp	ecx, -8
	jne	.L57
	add	rdi, 8
	cmp	rdi, 64
	jne	.L58
	mov	rdi, rbx
	mov	esi, 216
	pop	rbx
	pop	rbp
	pop	r12
	jmp	crypto169_wipe
.L53:
	lea	rbp, 80[rdi]
	mov	esi, 128
	sub	rsi, rax
	lea	rdi, 0[rbp+rax]
	call	crypto169_wipe
	mov	rsi, rbp
	mov	rdi, rbx
	call	sha512_compress
	mov	esi, 112
	xor	eax, eax
	jmp	.L54
	.size	sha512_raw_final, .-sha512_raw_final
	.p2align 4
	.type	sha256_bytes, @function
/* Unchecked SHA-256 over a validated byte span, then clear the local raw context. */
sha256_bytes:
	push	r13
	mov	r13, rsi
	push	r12
	mov	r12, rdi
	push	rbp
	mov	rbp, rdx
	push	rbx
	sub	rsp, 120
	mov	rdi, rsp
	call	kru_sha256_init
	mov	rdx, r13
	mov	rsi, r12
	mov	rdi, rsp
	call	kru_sha256_update
	mov	rsi, rbp
	mov	rdi, rsp
	call	kru_sha256_final
	mov	rdi, rsp
	mov	esi, 112
	call	crypto169_wipe
	add	rsp, 120
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	ret
	.size	sha256_bytes, .-sha256_bytes
	.p2align 4
	.type	hmac_prepare, @function
/* Build reusable inner and outer SHA-256 midstates from RFC 2104 pads. */
hmac_prepare:
	push	r13
	mov	r8, rsi
	mov	r13, rdi
	mov	esi, 64
	push	r12
	mov	rcx, rdx
	push	rbp
	push	rbx
	sub	rsp, 72
	mov	rdi, rsp
	mov	r12, rsp
	call	crypto169_wipe
	cmp	rdx, 64
	ja	.L67
	xor	eax, eax
	test	rdx, rdx
	je	.L70
	.p2align 5
	.p2align 4
	.p2align 3
.L68:
	movzx	edx, BYTE PTR [r8+rax]
	mov	BYTE PTR [r12+rax], dl
	add	rax, 1
	cmp	rcx, rax
	jne	.L68
.L70:
	mov	esi, 224
	mov	rdi, r13
	lea	rbp, 64[rsp]
	mov	rbx, r12
	call	crypto169_wipe
	mov	rax, r12
	movabs	rdx, 3906369333256140342
	.p2align 4
	.p2align 4
	.p2align 3
.L71:
	xor	QWORD PTR [rax], rdx
	add	rax, 8
	cmp	rax, rbp
	jne	.L71
	mov	rdi, r13
	call	kru_sha256_init
	mov	edx, 64
	mov	rsi, r12
	mov	rdi, r13
	call	kru_sha256_update
	movabs	rax, 7668058320836127338
	.p2align 4
	.p2align 4
	.p2align 3
.L72:
	xor	QWORD PTR [rbx], rax
	add	rbx, 8
	cmp	rbx, rbp
	jne	.L72
	add	r13, 112
	mov	rdi, r13
	call	kru_sha256_init
	mov	rsi, r12
	mov	rdi, r13
	mov	edx, 64
	call	kru_sha256_update
	mov	rdi, r12
	mov	esi, 64
	call	crypto169_wipe
	add	rsp, 72
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	ret
.L67:
	mov	rdx, rsp
	mov	rsi, rcx
	mov	rdi, r8
	call	sha256_bytes
	jmp	.L70
	.size	hmac_prepare, .-hmac_prepare
	.p2align 4
	.type	hmac_segments, @function
/* Hash up to three segments under prepared pads, then clear the local state and digest. */
hmac_segments:
	push	r14
	mov	r14, rcx
	push	r13
	mov	r13, r9
	push	r12
	mov	r12, r8
	push	rbp
	push	rbx
	mov	rbx, rdi
	sub	rsp, 144
	mov	rax, QWORD PTR [rdi]
	lea	rbp, 32[rsp]
	mov	QWORD PTR 32[rsp], rax
	mov	rax, QWORD PTR 8[rdi]
	mov	QWORD PTR 40[rsp], rax
	mov	rax, QWORD PTR 16[rdi]
	mov	QWORD PTR 48[rsp], rax
	mov	rax, QWORD PTR 24[rdi]
	mov	QWORD PTR 56[rsp], rax
	mov	rax, QWORD PTR 32[rdi]
	mov	QWORD PTR 64[rsp], rax
	mov	rax, QWORD PTR 40[rdi]
	mov	QWORD PTR 72[rsp], rax
	mov	rax, QWORD PTR 48[rdi]
	mov	QWORD PTR 80[rsp], rax
	mov	rax, QWORD PTR 56[rdi]
	mov	QWORD PTR 88[rsp], rax
	mov	rax, QWORD PTR 64[rdi]
	mov	QWORD PTR 96[rsp], rax
	mov	rax, QWORD PTR 72[rdi]
	mov	QWORD PTR 104[rsp], rax
	mov	rax, QWORD PTR 80[rdi]
	mov	QWORD PTR 112[rsp], rax
	mov	rax, QWORD PTR 88[rdi]
	mov	QWORD PTR 120[rsp], rax
	mov	rax, QWORD PTR 96[rdi]
	mov	QWORD PTR 128[rsp], rax
	mov	rax, QWORD PTR 104[rdi]
	mov	rdi, rbp
	mov	QWORD PTR 136[rsp], rax
	call	kru_sha256_update
	test	r12, r12
	jne	.L89
	cmp	QWORD PTR 192[rsp], 0
	jne	.L90
.L81:
	mov	rsi, rsp
	mov	rdi, rbp
	call	kru_sha256_final
	mov	rax, QWORD PTR 112[rbx]
	mov	rsi, rsp
	mov	rdi, rbp
	mov	edx, 32
	mov	QWORD PTR 32[rsp], rax
	mov	rax, QWORD PTR 120[rbx]
	mov	QWORD PTR 40[rsp], rax
	mov	rax, QWORD PTR 128[rbx]
	mov	QWORD PTR 48[rsp], rax
	mov	rax, QWORD PTR 136[rbx]
	mov	QWORD PTR 56[rsp], rax
	mov	rax, QWORD PTR 144[rbx]
	mov	QWORD PTR 64[rsp], rax
	mov	rax, QWORD PTR 152[rbx]
	mov	QWORD PTR 72[rsp], rax
	mov	rax, QWORD PTR 160[rbx]
	mov	QWORD PTR 80[rsp], rax
	mov	rax, QWORD PTR 168[rbx]
	mov	QWORD PTR 88[rsp], rax
	mov	rax, QWORD PTR 176[rbx]
	mov	QWORD PTR 96[rsp], rax
	mov	rax, QWORD PTR 184[rbx]
	mov	QWORD PTR 104[rsp], rax
	mov	rax, QWORD PTR 192[rbx]
	mov	QWORD PTR 112[rsp], rax
	mov	rax, QWORD PTR 200[rbx]
	mov	QWORD PTR 120[rsp], rax
	mov	rax, QWORD PTR 208[rbx]
	mov	QWORD PTR 128[rsp], rax
	mov	rax, QWORD PTR 216[rbx]
	mov	QWORD PTR 136[rsp], rax
	call	kru_sha256_update
	mov	rsi, QWORD PTR 200[rsp]
	mov	rdi, rbp
	call	kru_sha256_final
	mov	rdi, rsp
	mov	esi, 32
	call	crypto169_wipe
	mov	rdi, rbp
	mov	esi, 112
	call	crypto169_wipe
	add	rsp, 144
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	ret
	.p2align 4,,10
	.p2align 3
.L89:
	mov	rdx, r12
	mov	rsi, r14
	mov	rdi, rbp
	call	kru_sha256_update
	cmp	QWORD PTR 192[rsp], 0
	je	.L81
.L90:
	mov	edx, 1
	mov	rsi, r13
	mov	rdi, rbp
	call	kru_sha256_update
	jmp	.L81
	.size	hmac_segments, .-hmac_segments
	.p2align 4
	.type	hmac_bytes, @function
/* HMAC one message with local pads. */
hmac_bytes:
	push	r13
	mov	r13, r8
	push	r12
	mov	r12, rcx
	push	rbp
	mov	rbp, rdx
	mov	rdx, rsi
	mov	rsi, rdi
	push	rbx
	sub	rsp, 232
	mov	rdi, rsp
	mov	rbx, rsp
	call	hmac_prepare
	push	r13
	mov	rsi, rbp
	mov	rdi, rbx
	push	0
	mov	rdx, r12
	xor	r9d, r9d
	xor	r8d, r8d
	xor	ecx, ecx
	call	hmac_segments
	mov	rdi, rbx
	mov	esi, 224
	call	crypto169_wipe
	add	rsp, 248
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	ret
	.size	hmac_bytes, .-hmac_bytes
	.p2align 4
	.type	hkdf_expand_bytes, @function
/* RFC 5869 T(i) = HMAC(PRK, T(i-1) || info || i). No concatenation buffer. */
hkdf_expand_bytes:
	test	r9, r9
	jne	.L106
	ret
	.p2align 4,,10
	.p2align 3
.L106:
	push	r15
	push	r14
	mov	r14, r8
	push	r13
	mov	r13, r9
	push	r12
	push	rbp
	mov	rbp, rcx
	push	rbx
	mov	rbx, rdx
	mov	rdx, rsi
	mov	rsi, rdi
	sub	rsp, 296
	lea	r12, 64[rsp]
	mov	BYTE PTR 31[rsp], 1
	lea	r15, 32[rsp]
	mov	rdi, r12
	call	hmac_prepare
	lea	rax, 31[rsp]
	xor	edx, edx
	mov	QWORD PTR 8[rsp], rax
	.p2align 4
	.p2align 3
.L96:
	push	r15
	mov	rcx, rbx
	mov	r8, rbp
	mov	rsi, r15
	push	1
	mov	r9, QWORD PTR 24[rsp]
	mov	rdi, r12
	call	hmac_segments
	mov	ecx, 32
	pop	rax
	pop	rdx
	cmp	r13, rcx
	cmovbe	rcx, r13
	xor	eax, eax
	.p2align 5
	.p2align 4
	.p2align 3
.L95:
	movzx	edx, BYTE PTR [r15+rax]
	mov	BYTE PTR [r14+rax], dl
	add	rax, 1
	cmp	rcx, rax
	jne	.L95
	add	BYTE PTR 31[rsp], 1
	add	r14, rcx
	mov	edx, 32
	sub	r13, rcx
	jne	.L96
	mov	rdi, r15
	mov	esi, 32
	call	crypto169_wipe
	mov	rdi, r12
	mov	esi, 224
	call	crypto169_wipe
	add	rsp, 296
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	pop	r14
	pop	r15
	ret
	.size	hkdf_expand_bytes, .-hkdf_expand_bytes
	.p2align 4
	.globl	kru_crypto169_sha256_init
	.type	kru_crypto169_sha256_init, @function
kru_crypto169_sha256_init:
	test	rdi, rdi
	je	.L111
	push	rbx
	mov	rbx, rdi
	test	dil, 7
	jne	.L112
	mov	eax, -3
	test	rsi, rsi
	je	.L107
	mov	rdx, rdi
	add	rdx, rsi
	jc	.L112
	cmp	rsi, 119
	jbe	.L107
	mov	esi, 120
	call	crypto169_wipe
	mov	rdi, rbx
	call	kru_sha256_init
	movabs	rax, 3474022652522812235
	mov	QWORD PTR 112[rbx], rax
	xor	eax, eax
.L107:
	pop	rbx
	ret
	.p2align 4,,10
	.p2align 3
.L112:
	mov	eax, -1
	pop	rbx
	ret
.L111:
	mov	eax, -1
	ret
	.size	kru_crypto169_sha256_init, .-kru_crypto169_sha256_init
	.p2align 4
	.globl	kru_crypto169_sha256_clear
	.type	kru_crypto169_sha256_clear, @function
kru_crypto169_sha256_clear:
	test	rdi, rdi
	je	.L127
	test	dil, 7
	jne	.L127
	mov	eax, -3
	test	rsi, rsi
	je	.L122
	mov	rdx, rdi
	add	rdx, rsi
	jc	.L127
	cmp	rsi, 119
	jbe	.L133
	mov	esi, 120
	call	crypto169_wipe
	xor	eax, eax
	ret
	.p2align 4,,10
	.p2align 3
.L127:
	mov	eax, -1
.L122:
	ret
.L133:
	ret
	.size	kru_crypto169_sha256_clear, .-kru_crypto169_sha256_clear
	.p2align 4
	.globl	kru_crypto169_sha256_update
	.type	kru_crypto169_sha256_update, @function
kru_crypto169_sha256_update:
	test	rdi, rdi
	je	.L144
	test	dil, 7
	jne	.L144
	mov	rax, rsi
	mov	rsi, rdx
	mov	edx, -3
	test	rax, rax
	je	.L164
	mov	r8, rdi
	add	r8, rax
	jc	.L144
	cmp	rax, 119
	jbe	.L164
	test	rcx, rcx
	je	.L138
	mov	edx, -1
	test	rsi, rsi
	je	.L164
	mov	rax, rsi
	add	rax, rcx
	jc	.L164
	mov	rdx, rcx
	shr	rdx, 61
	jne	.L168
	cmp	rdi, rax
	jnb	.L138
	mov	edx, -2
	cmp	rsi, r8
	jnb	.L138
.L164:
	mov	eax, edx
	ret
	.p2align 4,,10
	.p2align 3
.L138:
	movabs	rax, 3474022652522812235
	mov	edx, -4
	cmp	QWORD PTR 112[rdi], rax
	jne	.L164
	mov	rax, QWORD PTR 32[rdi]
	mov	r9, rax
	shr	r9, 61
	jne	.L164
	and	eax, 63
	cmp	QWORD PTR 40[rdi], rax
	jne	.L164
	sub	rsp, 8
	mov	rdx, rcx
	call	kru_sha256_update
	test	eax, eax
	je	.L142
	xor	edx, edx
.L134:
	mov	eax, edx
	add	rsp, 8
	ret
	.p2align 4,,10
	.p2align 3
.L144:
	mov	edx, -1
	jmp	.L164
.L168:
	mov	edx, -5
	jmp	.L164
.L142:
	mov	edx, -5
	jmp	.L134
	.size	kru_crypto169_sha256_update, .-kru_crypto169_sha256_update
	.p2align 4
	.globl	kru_crypto169_sha256_final
	.type	kru_crypto169_sha256_final, @function
kru_crypto169_sha256_final:
	test	rdi, rdi
	je	.L176
	push	rbx
	mov	rbx, rdi
	test	dil, 7
	jne	.L177
	mov	rax, rsi
	mov	esi, -3
	test	rax, rax
	je	.L169
	add	rdi, rax
	jc	.L177
	cmp	rax, 119
	jbe	.L183
	test	rcx, rcx
	je	.L183
	mov	esi, -1
	test	rdx, rdx
	je	.L169
	mov	rax, rdx
	add	rax, rcx
	jc	.L169
	cmp	rcx, 31
	jbe	.L183
	cmp	rbx, rax
	jnb	.L175
	mov	esi, -2
	cmp	rdx, rdi
	jnb	.L175
.L169:
	mov	eax, esi
	pop	rbx
	ret
	.p2align 4,,10
	.p2align 3
.L183:
	mov	esi, -3
	pop	rbx
	mov	eax, esi
	ret
	.p2align 4,,10
	.p2align 3
.L175:
	movabs	rax, 3474022652522812235
	mov	esi, -4
	cmp	QWORD PTR 112[rbx], rax
	jne	.L169
	mov	rax, QWORD PTR 32[rbx]
	mov	rcx, rax
	shr	rcx, 61
	jne	.L169
	and	eax, 63
	cmp	QWORD PTR 40[rbx], rax
	jne	.L169
	mov	rsi, rdx
	mov	rdi, rbx
	call	kru_sha256_final
	mov	esi, 120
	mov	rdi, rbx
	call	crypto169_wipe
	xor	esi, esi
	jmp	.L169
	.p2align 4,,10
	.p2align 3
.L177:
	mov	esi, -1
	jmp	.L169
.L176:
	mov	eax, -1
	ret
	.size	kru_crypto169_sha256_final, .-kru_crypto169_sha256_final
	.p2align 4
	.globl	kru_crypto169_sha256
	.type	kru_crypto169_sha256, @function
kru_crypto169_sha256:
	test	rsi, rsi
	je	.L196
	mov	eax, -1
	test	rdi, rdi
	je	.L221
	mov	r9, rdi
	add	r9, rsi
	jc	.L221
	mov	rax, rsi
	shr	rax, 61
	jne	.L205
.L196:
	mov	eax, -3
	test	rcx, rcx
	je	.L221
	mov	eax, -1
	test	rdx, rdx
	je	.L221
	mov	r8, rdx
	add	r8, rcx
	jc	.L221
	cmp	rcx, 31
	jbe	.L209
	test	rsi, rsi
	je	.L202
	cmp	rdi, r8
	jnb	.L202
	lea	rcx, [rsi+rdi]
	mov	eax, -2
	cmp	rdx, rcx
	jnb	.L202
.L221:
	ret
	.p2align 4,,10
	.p2align 3
.L202:
	sub	rsp, 8
	call	sha256_bytes
	xor	eax, eax
	add	rsp, 8
	ret
	.p2align 4,,10
	.p2align 3
.L205:
	mov	eax, -5
	ret
.L209:
	mov	eax, -3
	ret
	.size	kru_crypto169_sha256, .-kru_crypto169_sha256
	.p2align 4
	.globl	kru_crypto169_hmac_sha256
	.type	kru_crypto169_hmac_sha256, @function
kru_crypto169_hmac_sha256:
	test	rsi, rsi
	jne	.L224
	test	rcx, rcx
	je	.L225
.L226:
	mov	eax, -1
	test	rdx, rdx
	je	.L265
	mov	r11, rdx
	add	r11, rcx
	jc	.L265
.L230:
	mov	rax, rsi
	shr	rax, 61
	jne	.L241
	movabs	rax, 2305843009213693887
	cmp	rax, rcx
	jb	.L241
.L225:
	mov	eax, -3
	test	r9, r9
	je	.L265
	mov	eax, -1
	test	r8, r8
	je	.L265
	mov	r10, r8
	add	r10, r9
	jc	.L265
	cmp	r9, 31
	jbe	.L245
	test	rsi, rsi
	jne	.L268
.L235:
	test	rcx, rcx
	je	.L236
	cmp	rdx, r10
	jnb	.L236
	lea	r9, [rcx+rdx]
	mov	eax, -2
	cmp	r8, r9
	jnb	.L236
.L265:
	ret
	.p2align 4,,10
	.p2align 3
.L224:
	mov	eax, -1
	test	rdi, rdi
	je	.L265
	mov	r11, rdi
	add	r11, rsi
	jc	.L265
	test	rcx, rcx
	je	.L230
	jmp	.L226
	.p2align 4,,10
	.p2align 3
.L268:
	cmp	rdi, r10
	jnb	.L235
	lea	r9, [rsi+rdi]
	mov	eax, -2
	cmp	r8, r9
	jnb	.L235
	ret
	.p2align 4,,10
	.p2align 3
.L236:
	sub	rsp, 8
	call	hmac_bytes
	xor	eax, eax
	add	rsp, 8
	ret
.L241:
	mov	eax, -5
	ret
.L245:
	mov	eax, -3
	ret
	.size	kru_crypto169_hmac_sha256, .-kru_crypto169_hmac_sha256
	.set	kru_crypto169_hmac_sha256.localalias,kru_crypto169_hmac_sha256
	.p2align 4
	.globl	kru_crypto169_hmac_sha256_verify
	.type	kru_crypto169_hmac_sha256_verify, @function
/* Compute and compare a full tag. XOR/OR scans every byte before deciding. */
kru_crypto169_hmac_sha256_verify:
	push	rbp
	push	rbx
	mov	rbx, r8
	sub	rsp, 40
	test	rsi, rsi
	jne	.L270
	test	rcx, rcx
	je	.L271
.L272:
	mov	eax, -1
	test	rdx, rdx
	je	.L269
	mov	r11, rdx
	add	r11, rcx
	jc	.L269
.L276:
	mov	rax, rsi
	shr	rax, 61
	jne	.L284
	movabs	rax, 2305843009213693887
	cmp	rax, rcx
	jb	.L284
.L271:
	mov	eax, -1
	test	rbx, rbx
	je	.L269
	cmp	r9, 32
	jne	.L269
	cmp	rbx, -33
	ja	.L269
	mov	r8, rsp
	mov	rbp, rsp
	call	hmac_bytes
	xor	edx, edx
	xor	ecx, ecx
	.p2align 5
	.p2align 4
	.p2align 3
.L279:
	movzx	eax, BYTE PTR 0[rbp+rdx]
	xor	al, BYTE PTR [rbx+rdx]
	add	rdx, 1
	movzx	eax, al
	or	ecx, eax
	cmp	rdx, 32
	jne	.L279
	mov	esi, 32
	mov	rdi, rbp
	call	crypto169_wipe
	test	ecx, ecx
	jne	.L304
	xor	eax, eax
.L269:
	add	rsp, 40
	pop	rbx
	pop	rbp
	ret
	.p2align 4,,10
	.p2align 3
.L270:
	mov	eax, -1
	test	rdi, rdi
	je	.L269
	mov	r10, rdi
	add	r10, rsi
	jc	.L269
	test	rcx, rcx
	je	.L276
	jmp	.L272
.L284:
	mov	eax, -5
	jmp	.L269
.L304:
	mov	eax, -7
	jmp	.L269
	.size	kru_crypto169_hmac_sha256_verify, .-kru_crypto169_hmac_sha256_verify
	.p2align 4
	.globl	kru_crypto169_hkdf_sha256_extract
	.type	kru_crypto169_hkdf_sha256_extract, @function
kru_crypto169_hkdf_sha256_extract:
	jmp	kru_crypto169_hmac_sha256.localalias
	.size	kru_crypto169_hkdf_sha256_extract, .-kru_crypto169_hkdf_sha256_extract
	.p2align 4
	.globl	kru_crypto169_hkdf_sha256_expand
	.type	kru_crypto169_hkdf_sha256_expand, @function
kru_crypto169_hkdf_sha256_expand:
	mov	eax, -5
	test	rsi, rsi
	jne	.L347
.L344:
	ret
	.p2align 4,,10
	.p2align 3
.L347:
	mov	eax, -1
	test	rdi, rdi
	je	.L344
	push	rbx
	mov	rbx, rdi
	add	rbx, rsi
	jc	.L306
	movabs	r11, 2305843009213693919
	lea	r10, -32[rsi]
	cmp	r11, r10
	jb	.L325
	test	rcx, rcx
	je	.L310
	test	rdx, rdx
	je	.L306
	mov	r11, rdx
	add	r11, rcx
	jc	.L306
.L310:
	movabs	rax, 2305843009213693854
	cmp	rax, rcx
	jb	.L325
	cmp	r9, 8160
	ja	.L325
	cmp	QWORD PTR 16[rsp], 0
	je	.L313
	mov	eax, -1
	test	r8, r8
	je	.L306
	mov	r10, r8
	add	r10, QWORD PTR 16[rsp]
	jc	.L306
	cmp	QWORD PTR 16[rsp], r9
	jb	.L329
	test	rcx, rcx
	je	.L318
	cmp	rdx, r10
	jnb	.L318
	lea	r11, [rcx+rdx]
	mov	eax, -2
	cmp	r8, r11
	jb	.L306
.L318:
	cmp	rdi, r10
	jnb	.L317
	mov	eax, -2
	cmp	r8, rbx
	jnb	.L317
.L306:
	pop	rbx
	ret
	.p2align 4,,10
	.p2align 3
.L313:
	test	r9, r9
	jne	.L329
.L317:
	call	hkdf_expand_bytes
	xor	eax, eax
	pop	rbx
	ret
.L325:
	mov	eax, -5
	pop	rbx
	ret
.L329:
	mov	eax, -3
	pop	rbx
	ret
	.size	kru_crypto169_hkdf_sha256_expand, .-kru_crypto169_hkdf_sha256_expand
	.p2align 4
	.globl	kru_crypto169_hkdf_sha256
	.type	kru_crypto169_hkdf_sha256, @function
kru_crypto169_hkdf_sha256:
	push	r13
	mov	r13, r8
	push	r12
	push	rbp
	push	rbx
	mov	rbx, r9
	sub	rsp, 40
	mov	rbp, QWORD PTR 88[rsp]
	test	rsi, rsi
	jne	.L349
	test	rcx, rcx
	je	.L350
.L351:
	mov	eax, -1
	test	rdx, rdx
	je	.L348
	mov	r11, rdx
	add	r11, rcx
	jc	.L348
.L355:
	mov	rax, rsi
	shr	rax, 61
	jne	.L375
	movabs	rax, 2305843009213693887
	cmp	rax, rcx
	jb	.L375
.L350:
	test	rbx, rbx
	jne	.L409
.L358:
	movabs	rax, 2305843009213693854
	cmp	rax, rbx
	jb	.L375
	cmp	rbp, 8160
	ja	.L375
	cmp	QWORD PTR 96[rsp], 0
	jne	.L361
	test	rbp, rbp
	jne	.L379
.L367:
	xor	eax, eax
.L348:
	add	rsp, 40
	pop	rbx
	pop	rbp
	pop	r12
	pop	r13
	ret
	.p2align 4,,10
	.p2align 3
.L349:
	mov	eax, -1
	test	rdi, rdi
	je	.L348
	mov	r10, rdi
	add	r10, rsi
	jc	.L348
	test	rcx, rcx
	je	.L355
	jmp	.L351
	.p2align 4,,10
	.p2align 3
.L409:
	mov	eax, -1
	test	r13, r13
	je	.L348
	mov	r11, r13
	add	r11, rbx
	jnc	.L358
	jmp	.L348
	.p2align 4,,10
	.p2align 3
.L361:
	cmp	QWORD PTR 80[rsp], 0
	mov	eax, -1
	je	.L348
	mov	r8, QWORD PTR 80[rsp]
	add	r8, QWORD PTR 96[rsp]
	jc	.L348
	cmp	QWORD PTR 96[rsp], rbp
	jb	.L379
	test	rbx, rbx
	je	.L364
	cmp	r13, r8
	jnb	.L364
	lea	r9, [rbx+r13]
	mov	eax, -2
	cmp	QWORD PTR 80[rsp], r9
	jb	.L348
.L364:
	test	rsi, rsi
	je	.L365
	cmp	rdi, r8
	jnb	.L365
	lea	r9, [rsi+rdi]
	mov	eax, -2
	cmp	QWORD PTR 80[rsp], r9
	jb	.L348
.L365:
	test	rcx, rcx
	je	.L366
	cmp	rdx, r8
	jnb	.L366
	lea	r8, [rcx+rdx]
	mov	eax, -2
	cmp	QWORD PTR 80[rsp], r8
	jb	.L348
.L366:
	test	rbp, rbp
	je	.L367
	mov	r8, rsp
	call	hmac_bytes
	mov	r8, QWORD PTR 80[rsp]
	mov	rdi, rsp
	mov	r9, rbp
	mov	esi, 32
	mov	rcx, rbx
	mov	rdx, r13
	call	hkdf_expand_bytes
	mov	esi, 32
	mov	rdi, rsp
	call	crypto169_wipe
	xor	eax, eax
	jmp	.L348
.L375:
	mov	eax, -5
	jmp	.L348
.L379:
	mov	eax, -3
	jmp	.L348
	.size	kru_crypto169_hkdf_sha256, .-kru_crypto169_hkdf_sha256
	.p2align 4
	.globl	kru_crypto169_getrandom
	.type	kru_crypto169_getrandom, @function
/* Linux getrandom(2), flags=0. Retry EINTR and short reads, wipe accepted prefix on error. */
kru_crypto169_getrandom:
	mov	r10, rdi
	mov	r9, rsi
	test	rdx, rdx
	je	.L411
	mov	eax, -1
	test	rdi, rdi
	je	.L435
	mov	rcx, rdi
	add	rcx, rdx
	jc	.L435
.L411:
	cmp	rdx, r9
	jb	.L422
	push	rbx
	xor	r8d, r8d
	mov	ebx, 318
	xor	edx, edx
	test	r9, r9
	je	.L419
	.p2align 4
	.p2align 3
.L415:
	mov	rsi, r9
	mov	eax, 256
	lea	rdi, [r10+r8]
	sub	rsi, r8
	cmp	rsi, rax
	cmova	rsi, rax
	mov	rax, rbx
	syscall
	cmp	rax, -4
	je	.L416
	test	rax, rax
	jle	.L424
	cmp	rsi, rax
	jb	.L424
	add	r8, rax
.L416:
	cmp	r8, r9
	jb	.L415
.L419:
	xor	eax, eax
	pop	rbx
	ret
	.p2align 4,,10
	.p2align 3
.L424:
	mov	rsi, r8
	mov	rdi, r10
	call	crypto169_wipe
	mov	eax, -6
	pop	rbx
	ret
	.p2align 4,,10
	.p2align 3
.L435:
	ret
.L422:
	mov	eax, -3
	ret
	.size	kru_crypto169_getrandom, .-kru_crypto169_getrandom
	.p2align 4
	.globl	kru_crypto169_sha512_init
	.type	kru_crypto169_sha512_init, @function
kru_crypto169_sha512_init:
	test	rdi, rdi
	je	.L443
	test	dil, 7
	jne	.L443
	mov	eax, -3
	test	rsi, rsi
	je	.L438
	mov	rdx, rdi
	add	rdx, rsi
	jc	.L443
	cmp	rsi, 215
	jbe	.L449
	call	sha512_raw_init
	xor	eax, eax
	ret
	.p2align 4,,10
	.p2align 3
.L443:
	mov	eax, -1
.L438:
	ret
.L449:
	ret
	.size	kru_crypto169_sha512_init, .-kru_crypto169_sha512_init
	.p2align 4
	.globl	kru_crypto169_sha512_clear
	.type	kru_crypto169_sha512_clear, @function
kru_crypto169_sha512_clear:
	test	rdi, rdi
	je	.L455
	test	dil, 7
	jne	.L455
	mov	eax, -3
	test	rsi, rsi
	je	.L450
	mov	rdx, rdi
	add	rdx, rsi
	jc	.L455
	cmp	rsi, 215
	jbe	.L461
	mov	esi, 216
	call	crypto169_wipe
	xor	eax, eax
	ret
	.p2align 4,,10
	.p2align 3
.L455:
	mov	eax, -1
.L450:
	ret
.L461:
	ret
	.size	kru_crypto169_sha512_clear, .-kru_crypto169_sha512_clear
	.p2align 4
	.globl	kru_crypto169_sha512_update
	.type	kru_crypto169_sha512_update, @function
kru_crypto169_sha512_update:
	mov	rax, rsi
	mov	rsi, rdx
	test	rdi, rdi
	je	.L474
	test	dil, 7
	jne	.L474
	test	rax, rax
	je	.L473
	mov	rdx, rdi
	add	rdx, rax
	jc	.L474
	cmp	rax, 215
	jbe	.L473
	test	rcx, rcx
	je	.L466
	test	rsi, rsi
	je	.L474
	mov	rax, rsi
	add	rax, rcx
	jc	.L474
	cmp	rdi, rax
	jnb	.L466
	cmp	rsi, rdx
	jnb	.L466
	mov	eax, -2
.L462:
	ret
	.p2align 4,,10
	.p2align 3
.L473:
	mov	eax, -3
	ret
	.p2align 4,,10
	.p2align 3
.L466:
	movabs	rdx, 3472892367454360395
	mov	eax, -4
	cmp	QWORD PTR 208[rdi], rdx
	jne	.L462
	cmp	BYTE PTR 79[rdi], 32
	jnb	.L462
	mov	rdx, rcx
	jmp	sha512_raw_update
	.p2align 4,,10
	.p2align 3
.L474:
	mov	eax, -1
	ret
	.size	kru_crypto169_sha512_update, .-kru_crypto169_sha512_update
	.p2align 4
	.globl	kru_crypto169_sha512_final
	.type	kru_crypto169_sha512_final, @function
kru_crypto169_sha512_final:
	mov	rax, rsi
	test	rdi, rdi
	je	.L492
	test	dil, 7
	jne	.L492
	mov	esi, -3
	test	rax, rax
	je	.L484
	mov	r8, rdi
	add	r8, rax
	jc	.L492
	cmp	rax, 215
	jbe	.L498
	test	rcx, rcx
	je	.L498
	mov	esi, -1
	test	rdx, rdx
	je	.L484
	mov	rax, rdx
	add	rax, rcx
	jc	.L484
	cmp	rcx, 63
	jbe	.L498
	cmp	rdi, rax
	jnb	.L490
	mov	esi, -2
	cmp	rdx, r8
	jnb	.L490
.L484:
	mov	eax, esi
	ret
	.p2align 4,,10
	.p2align 3
.L498:
	mov	esi, -3
	mov	eax, esi
	ret
	.p2align 4,,10
	.p2align 3
.L490:
	movabs	rax, 3472892367454360395
	mov	esi, -4
	cmp	QWORD PTR 208[rdi], rax
	jne	.L484
	cmp	BYTE PTR 79[rdi], 32
	jnb	.L484
	mov	rsi, rdx
	call	sha512_raw_final
	xor	esi, esi
	jmp	.L484
	.p2align 4,,10
	.p2align 3
.L492:
	mov	esi, -1
	jmp	.L484
	.size	kru_crypto169_sha512_final, .-kru_crypto169_sha512_final
	.p2align 4
	.globl	kru_crypto169_sha512
	.type	kru_crypto169_sha512, @function
kru_crypto169_sha512:
	push	rbp
	mov	r9, rdi
	push	rbx
	mov	rbx, rdx
	sub	rsp, 232
	test	rsi, rsi
	je	.L506
	mov	eax, -1
	test	rdi, rdi
	je	.L505
	add	rdi, rsi
	jc	.L505
.L506:
	mov	eax, -3
	test	rcx, rcx
	je	.L505
	mov	eax, -1
	test	rbx, rbx
	je	.L505
	mov	rdx, rbx
	add	rdx, rcx
	jc	.L505
	cmp	rcx, 63
	jbe	.L518
	test	rsi, rsi
	je	.L512
	cmp	r9, rdx
	jnb	.L512
	lea	rdx, [rsi+r9]
	mov	eax, -2
	cmp	rbx, rdx
	jnb	.L512
.L505:
	add	rsp, 232
	pop	rbx
	pop	rbp
	ret
	.p2align 4,,10
	.p2align 3
.L512:
	lea	rbp, 16[rsp]
	mov	QWORD PTR [rsp], rsi
	mov	rdi, rbp
	call	sha512_raw_init
	mov	rdx, QWORD PTR [rsp]
	mov	rsi, r9
	mov	rdi, rbp
	call	sha512_raw_update
	mov	rsi, rbx
	mov	rdi, rbp
	call	sha512_raw_final
	add	rsp, 232
	xor	eax, eax
	pop	rbx
	pop	rbp
	ret
.L518:
	mov	eax, -3
	jmp	.L505
	.size	kru_crypto169_sha512, .-kru_crypto169_sha512
	.section	.rodata
	.align 32
	.type	sha512_round, @object
	.size	sha512_round, 640
sha512_round:
	.quad	4794697086780616226
	.quad	8158064640168781261
	.quad	-5349999486874862801
	.quad	-1606136188198331460
	.quad	4131703408338449720
	.quad	6480981068601479193
	.quad	-7908458776815382629
	.quad	-6116909921290321640
	.quad	-2880145864133508542
	.quad	1334009975649890238
	.quad	2608012711638119052
	.quad	6128411473006802146
	.quad	8268148722764581231
	.quad	-9160688886553864527
	.quad	-7215885187991268811
	.quad	-4495734319001033068
	.quad	-1973867731355612462
	.quad	-1171420211273849373
	.quad	1135362057144423861
	.quad	2597628984639134821
	.quad	3308224258029322869
	.quad	5365058923640841347
	.quad	6679025012923562964
	.quad	8573033837759648693
	.quad	-7476448914759557205
	.quad	-6327057829258317296
	.quad	-5763719355590565569
	.quad	-4658551843659510044
	.quad	-4116276920077217854
	.quad	-3051310485924567259
	.quad	489312712824947311
	.quad	1452737877330783856
	.quad	2861767655752347644
	.quad	3322285676063803686
	.quad	5560940570517711597
	.quad	5996557281743188959
	.quad	7280758554555802590
	.quad	8532644243296465576
	.quad	-9096487096722542874
	.quad	-7894198246740708037
	.quad	-6719396339535248540
	.quad	-6333637450476146687
	.quad	-4446306890439682159
	.quad	-4076793802049405392
	.quad	-3345356375505022440
	.quad	-2983346525034927856
	.quad	-860691631967231958
	.quad	1182934255886127544
	.quad	1847814050463011016
	.quad	2177327727835720531
	.quad	2830643537854262169
	.quad	3796741975233480872
	.quad	4115178125766777443
	.quad	5681478168544905931
	.quad	6601373596472566643
	.quad	7507060721942968483
	.quad	8399075790359081724
	.quad	8693463985226723168
	.quad	-8878714635349349518
	.quad	-8302665154208450068
	.quad	-8016688836872298968
	.quad	-6606660893046293015
	.quad	-4685533653050689259
	.quad	-4147400797238176981
	.quad	-3880063495543823972
	.quad	-3348786107499101689
	.quad	-1523767162380948706
	.quad	-757361751448694408
	.quad	500013540394364858
	.quad	748580250866718886
	.quad	1242879168328830382
	.quad	1977374033974150939
	.quad	2944078676154940804
	.quad	3659926193048069267
	.quad	4368137639120453308
	.quad	4836135668995329356
	.quad	5532061633213252278
	.quad	6448918945643986474
	.quad	6902733635092675308
	.quad	7801388544844847127
	.hidden	kru_sha256_final
	.hidden	kru_sha256_update
	.hidden	kru_sha256_init
	.section	.note.GNU-stack,"",@progbits

/* Reuse Kru native-driver FIPS 180-4 SHA-256. Keep its raw ABI private. */
.include "compiler/native_driver/sha256.S"
.local kru_sha256_init, kru_sha256_update, kru_sha256_final
