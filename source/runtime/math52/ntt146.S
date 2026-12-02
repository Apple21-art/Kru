/* R146 handwritten AVX2 exact-integer transform kernels. SysV x86-64.
 * No allocation, host math, libc, TLS or external calls. All vector inputs
 * canonical in [0,p), p<2^31; 2p<2^32 (unsigned residual correction). Caller authenticates CPU/OS support.
 */
.intel_syntax noprefix
.include "runtime/math52/ntt147_crt.inc"
.text
.macro PRIME r
 vmovd xmm15, \r
 vpbroadcastd ymm15, xmm15
 vpcmpeqd ymm14, ymm14, ymm14
 vpaddd ymm14, ymm14, ymm15
 vpxor ymm10, ymm10, ymm10
 vpcmpeqd ymm11,ymm11,ymm11
 vpslld ymm11,ymm11,31
 vpxor ymm14,ymm14,ymm11
.endm
/* d=high32(a*b) on all eight unsigned lanes; t0,t1 are distinct temps. */
.macro HIGH d,a,b,t0,t1
 vpmuludq \t0, \a, \b
 vpsrlq \t0, \t0, 32
 vpsrlq \t1, \a, 32
 vpsrlq \d, \b, 32
 vpmuludq \t1, \t1, \d
 vpblendd \d, \t0, \t1, 0xaa
.endm
/* Shoup multiply canonical; clobbers ymm6..9, d may alias a. */
.macro VMUL d,a,w,s
 HIGH ymm6,\a,\s,ymm7,ymm8
 vpmulld ymm6, ymm6, ymm15
 vpmulld ymm9, \a, \w
 vpsubd \d, ymm9, ymm6
 vpsubd ymm6, \d, ymm15
 vpminud \d, \d, ymm6
.endm
.macro VADD d,a,b
 vpaddd \d, \a, \b
 vpsubd ymm6, \d, ymm15
 vpminud \d, \d, ymm6
.endm
.macro VSUB d,a,b
 vpsubd \d, \a, \b
 vpcmpgtd ymm6, ymm10, \d
 vpand ymm6, ymm6, ymm15
 vpaddd \d, \d, ymm6
.endm
/* q=floor(a*2^32/p), clobbers6..9; reciprocal in ymm12/13. */
.macro SHOUP d,a
 HIGH \d,\a,ymm12,ymm7,ymm8
 vpmulld ymm9, \a, ymm13
 vpaddd \d, \d, ymm9
 vpmulld ymm9, \d, ymm15
 vpsubd ymm9, ymm10, ymm9
 vpxor ymm9,ymm9,ymm11
 vpcmpgtd ymm9, ymm9, ymm14
 vpsubd \d, \d, ymm9
.endm

.globl kru_ntt146_available
.hidden kru_ntt146_available
.type kru_ntt146_available,@function
kru_ntt146_available:
 mov eax, DWORD PTR [rip+.Lcap146]
 test eax,eax
 jns .Lcap_return
 push rbx
 xor eax,eax
 cpuid
 cmp eax,7
 jb .Lcap_no
 mov eax,1
 cpuid
 and ecx,0x1c000000
 cmp ecx,0x1c000000
 jne .Lcap_no
 xor ecx,ecx
 xgetbv
 and eax,6
 cmp eax,6
 jne .Lcap_no
 mov eax,7
 xor ecx,ecx
 cpuid
 shr ebx,5
 and ebx,1
 mov eax,ebx
 jmp .Lcap_save
.Lcap_no:
 xor eax,eax
.Lcap_save:
 pop rbx
 mov DWORD PTR [rip+.Lcap146],eax
.Lcap_return:
 ret
.size kru_ntt146_available,.-kru_ntt146_available

/* fill(input, limbs, target, N): zero padding; odd input uses only 8 bytes. */
.globl kru_ntt146_fill
.hidden kru_ntt146_fill
.type kru_ntt146_fill,@function
kru_ntt146_fill:
 xor eax,eax
 mov r8,rsi
 shr r8,1
 jz .Lfill_odd
.Lfill_pair:
 vpmovzxwd ymm0,XMMWORD PTR [rdi]
 vmovdqu YMMWORD PTR [rdx+rax*4],ymm0
 add rax,8
 add rdi,16
 dec r8
 jnz .Lfill_pair
.Lfill_odd:
 test sil,1
 jz .Lfill_zero
 vmovq xmm0,QWORD PTR [rdi]
 vpmovzxwd ymm0,xmm0
 vmovdqu YMMWORD PTR [rdx+rax*4],ymm0
 add rax,8
.Lfill_zero:
 vpxor ymm0,ymm0,ymm0
 cmp rax,rcx
 jae .Lfill_done
.Lfill_pad:
 vmovdqu YMMWORD PTR [rdx+rax*4],ymm0
 add rax,8
 cmp rax,rcx
 jb .Lfill_pad
.Lfill_done:
 vzeroupper
 ret
.size kru_ntt146_fill,.-kru_ntt146_fill

/* fill_bits(input,limbs,target,N,bits16..23). Exact bounded bit extraction.
 * Two-limb window never reads beyond the declared input; zero extension of
 * the final partial digit is explicit. No data-dependent allocation. */
.globl kru_ntt146_fill_bits
.hidden kru_ntt146_fill_bits
.type kru_ntt146_fill_bits,@function
kru_ntt146_fill_bits:
 push rbx
 push r12
 push r13
 push r14
 lea rbx,[rdx+rcx*4]
 lea r12,[rdi+rsi*8]
 mov r10,rdx
 mov rax,rsi
 shl rax,6
 lea rax,[rax+r8-1]
 xor edx,edx
 div r8
 mov r14,rax
 mov r13,1
 mov ecx,r8d
 shl r13,cl
 dec r13
 mov rsi,QWORD PTR [rdi]
 xor r9d,r9d
 lea rax,[rdi+8]
 cmp rax,r12
 jae .Lbits_start
 mov r9,QWORD PTR [rdi+8]
.Lbits_start:
 xor ecx,ecx
.Lbits_digit:
 mov rax,rsi
 shrd rax,r9,cl
 and rax,r13
 mov DWORD PTR [r10],eax
 add r10,4
 dec r14
 jz .Lbits_pad
 add ecx,r8d
 cmp ecx,64
 jb .Lbits_digit
 sub ecx,64
 add rdi,8
 mov rsi,r9
 xor r9d,r9d
 lea rax,[rdi+8]
 cmp rax,r12
 jae .Lbits_digit
 mov r9,QWORD PTR [rdi+8]
 jmp .Lbits_digit
.Lbits_pad:
 vpxor ymm0,ymm0,ymm0
.Lbits_pad_vec:
 lea rax,[r10+32]
 cmp rax,rbx
 ja .Lbits_pad_tail
 vmovdqu YMMWORD PTR [r10],ymm0
 mov r10,rax
 jmp .Lbits_pad_vec
.Lbits_pad_tail:
 cmp r10,rbx
 jae .Lbits_done
 mov DWORD PTR [r10],0
 add r10,4
 jmp .Lbits_pad_tail
.Lbits_done:
 vzeroupper
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
.size kru_ntt146_fill_bits,.-kru_ntt146_fill_bits

/* roots(W,S,H,seed8,step,stepShoup,p,recip). H>=8 multiple8. */
.globl kru_ntt146_roots
.hidden kru_ntt146_roots
.type kru_ntt146_roots,@function
kru_ntt146_roots:
 mov eax,DWORD PTR [rsp+8]
 PRIME eax
 mov rax,QWORD PTR [rsp+16]
 vmovd xmm12,eax
 vpbroadcastd ymm12,xmm12
 shr rax,32
 vmovd xmm13,eax
 vpbroadcastd ymm13,xmm13
 vmovd xmm4,r8d
 vpbroadcastd ymm4,xmm4
 vmovd xmm5,r9d
 vpbroadcastd ymm5,xmm5
 vmovdqu ymm0,YMMWORD PTR [rcx]
 xor eax,eax
.Lroot_loop:
 vmovdqu YMMWORD PTR [rdi+rax*4],ymm0
 SHOUP ymm1,ymm0
 vmovdqu YMMWORD PTR [rsi+rax*4],ymm1
 VMUL ymm0,ymm0,ymm4,ymm5
 add rax,8
 cmp rax,rdx
 jb .Lroot_loop
 vmovdqu YMMWORD PTR [rcx],ymm0
 vzeroupper
 ret
.size kru_ntt146_roots,.-kru_ntt146_roots

/* R147 slice(A,B-or-NULL,H,groups,count,W,S,p). Count<=H, multiple8.
 * B nonnull: paired DIF. B null: one inverse DIT. Roots already offset.
 * Contiguous chunks retain locality; every group consumes the same roots.
 */
.globl kru_ntt147_slice
.hidden kru_ntt147_slice
.type kru_ntt147_slice,@function
kru_ntt147_slice:
 push rbx
 push rbp
 push r12
 push r13
 push r14
 mov rbp,QWORD PTR [rsp+48]
 mov eax,DWORD PTR [rsp+56]
 PRIME eax
 mov r12,r9
 mov r13,r8
 mov r14,rdx
 mov rbx,rcx
 test rsi,rsi
 jz .L147_inv_group
.L147_fwd_group:
 xor eax,eax
 lea r10,[rdi+r14*4]
 lea r11,[rsi+r14*4]
.L147_fwd:
 vmovdqu ymm4,YMMWORD PTR [r12+rax*4]
 vmovdqu ymm5,YMMWORD PTR [rbp+rax*4]
 vmovdqu ymm0,YMMWORD PTR [rdi+rax*4]
 vmovdqu ymm1,YMMWORD PTR [r10+rax*4]
 VADD ymm2,ymm0,ymm1
 VSUB ymm3,ymm0,ymm1
 VMUL ymm3,ymm3,ymm4,ymm5
 vmovdqu YMMWORD PTR [rdi+rax*4],ymm2
 vmovdqu YMMWORD PTR [r10+rax*4],ymm3
 vmovdqu ymm0,YMMWORD PTR [rsi+rax*4]
 vmovdqu ymm1,YMMWORD PTR [r11+rax*4]
 VADD ymm2,ymm0,ymm1
 VSUB ymm3,ymm0,ymm1
 VMUL ymm3,ymm3,ymm4,ymm5
 vmovdqu YMMWORD PTR [rsi+rax*4],ymm2
 vmovdqu YMMWORD PTR [r11+rax*4],ymm3
 add rax,8
 cmp rax,r13
 jb .L147_fwd
 lea rdi,[r10+r14*4]
 lea rsi,[r11+r14*4]
 dec rbx
 jnz .L147_fwd_group
 jmp .L147_done
.L147_inv_group:
 xor eax,eax
 lea r10,[rdi+r14*4]
.L147_inv:
 vmovdqu ymm0,YMMWORD PTR [rdi+rax*4]
 vmovdqu ymm1,YMMWORD PTR [r10+rax*4]
 vmovdqu ymm4,YMMWORD PTR [r12+rax*4]
 vmovdqu ymm5,YMMWORD PTR [rbp+rax*4]
 VMUL ymm1,ymm1,ymm4,ymm5
 VADD ymm2,ymm0,ymm1
 VSUB ymm3,ymm0,ymm1
 vmovdqu YMMWORD PTR [rdi+rax*4],ymm2
 vmovdqu YMMWORD PTR [r10+rax*4],ymm3
 add rax,8
 cmp rax,r13
 jb .L147_inv
 lea rdi,[r10+r14*4]
 dec rbx
 jnz .L147_inv_group
.L147_done:
 vzeroupper
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
 ret
.size kru_ntt147_slice,.-kru_ntt147_slice

/* stage(a,N,H,W,S,p,inverse). All spans multiples8. */
.globl kru_ntt146_stage
.hidden kru_ntt146_stage
.type kru_ntt146_stage,@function
kru_ntt146_stage:
 PRIME r9d
 xor r9d,r9d
 cmp DWORD PTR [rsp+8],0
 jne .Lstage_inv_group
.Lstage_fwd_group:
 xor eax,eax
 lea r10,[rdi+rdx*4]
.Lstage_fwd:
 vmovdqu ymm0,YMMWORD PTR [rdi+rax*4]
 vmovdqu ymm1,YMMWORD PTR [r10+rax*4]
 vmovdqu ymm4,YMMWORD PTR [rcx+rax*4]
 vmovdqu ymm5,YMMWORD PTR [r8+rax*4]
 VADD ymm2,ymm0,ymm1
 VSUB ymm3,ymm0,ymm1
 VMUL ymm3,ymm3,ymm4,ymm5
 vmovdqu YMMWORD PTR [rdi+rax*4],ymm2
 vmovdqu YMMWORD PTR [r10+rax*4],ymm3
 add rax,8
 cmp rax,rdx
 jb .Lstage_fwd
 lea rdi,[r10+rdx*4]
 lea r9,[r9+rdx*2]
 cmp r9,rsi
 jb .Lstage_fwd_group
 vzeroupper
 ret
.Lstage_inv_group:
 xor eax,eax
 lea r10,[rdi+rdx*4]
.Lstage_inv:
 vmovdqu ymm0,YMMWORD PTR [rdi+rax*4]
 vmovdqu ymm1,YMMWORD PTR [r10+rax*4]
 vmovdqu ymm4,YMMWORD PTR [rcx+rax*4]
 vmovdqu ymm5,YMMWORD PTR [r8+rax*4]
 VMUL ymm1,ymm1,ymm4,ymm5
 VADD ymm2,ymm0,ymm1
 VSUB ymm3,ymm0,ymm1
 vmovdqu YMMWORD PTR [rdi+rax*4],ymm2
 vmovdqu YMMWORD PTR [r10+rax*4],ymm3
 add rax,8
 cmp rax,rdx
 jb .Lstage_inv
 lea rdi,[r10+rdx*4]
 lea r9,[r9+rdx*2]
 cmp r9,rsi
 jb .Lstage_inv_group
 vzeroupper
 ret
.size kru_ntt146_stage,.-kru_ntt146_stage

/* codelet(a,N,p,constants,inverse). Three stages fused per32-byte load. */
.macro FWD perm,mask,offset,multiply=1
 \perm
 VADD ymm2,ymm0,ymm1
 VSUB ymm3,ymm1,ymm0
 .if \multiply
 vmovdqu ymm4,YMMWORD PTR [rcx+\offset]
 vmovdqu ymm5,YMMWORD PTR [rcx+\offset+32]
 VMUL ymm3,ymm3,ymm4,ymm5
 .endif
 vpblendd ymm0,ymm2,ymm3,\mask
.endm
.macro INV perm,mask,offset,multiply=1
 .if \multiply
 vmovdqu ymm4,YMMWORD PTR [rcx+\offset]
 vmovdqu ymm5,YMMWORD PTR [rcx+\offset+32]
 VMUL ymm3,ymm0,ymm4,ymm5
 vpblendd ymm0,ymm0,ymm3,\mask
 .endif
 \perm
 VADD ymm2,ymm0,ymm1
 VSUB ymm3,ymm1,ymm0
 vpblendd ymm0,ymm2,ymm3,\mask
.endm
.globl kru_ntt146_codelet
.hidden kru_ntt146_codelet
.type kru_ntt146_codelet,@function
kru_ntt146_codelet:
 PRIME edx
 xor eax,eax
 test r8d,r8d
 jnz .Lcode_inv
.Lcode_fwd:
 vmovdqu ymm0,YMMWORD PTR [rdi+rax*4]
 FWD "vperm2i128 ymm1,ymm0,ymm0,1",0xf0,0
 FWD "vpshufd ymm1,ymm0,0x4e",0xcc,64
 FWD "vpshufd ymm1,ymm0,0xb1",0xaa,0,0
 vmovdqu YMMWORD PTR [rdi+rax*4],ymm0
 add rax,8
 cmp rax,rsi
 jb .Lcode_fwd
 vzeroupper
 ret
.Lcode_inv:
 add rcx,128
.Lcode_inv_loop:
 vmovdqu ymm0,YMMWORD PTR [rdi+rax*4]
 INV "vpshufd ymm1,ymm0,0xb1",0xaa,0,0
 INV "vpshufd ymm1,ymm0,0x4e",0xcc,64
 INV "vperm2i128 ymm1,ymm0,ymm0,1",0xf0,0
 vmovdqu YMMWORD PTR [rdi+rax*4],ymm0
 add rax,8
 cmp rax,rsi
 jb .Lcode_inv_loop
 vzeroupper
 ret
.size kru_ntt146_codelet,.-kru_ntt146_codelet

/* pointwise(A,B,N,p,recip): B's Shoup factors generated in registers. */
.globl kru_ntt146_point
.hidden kru_ntt146_point
.type kru_ntt146_point,@function
kru_ntt146_point:
 PRIME ecx
 vmovd xmm12,r8d
 vpbroadcastd ymm12,xmm12
 shr r8,32
 vmovd xmm13,r8d
 vpbroadcastd ymm13,xmm13
 xor eax,eax
.Lpoint_loop:
 vmovdqu ymm0,YMMWORD PTR [rdi+rax*4]
 vmovdqu ymm4,YMMWORD PTR [rsi+rax*4]
 SHOUP ymm5,ymm4
 VMUL ymm0,ymm0,ymm4,ymm5
 vmovdqu YMMWORD PTR [rdi+rax*4],ymm0
 add rax,8
 cmp rax,rdx
 jb .Lpoint_loop
 vzeroupper
 ret
.size kru_ntt146_point,.-kru_ntt146_point

/* scale(A,N,p,invN,invNShoup,dest). */
.globl kru_ntt146_scale
.hidden kru_ntt146_scale
.type kru_ntt146_scale,@function
kru_ntt146_scale:
 PRIME edx
 vmovd xmm4,ecx
 vpbroadcastd ymm4,xmm4
 vmovd xmm5,r8d
 vpbroadcastd ymm5,xmm5
 xor eax,eax
.Lscale_loop:
 vmovdqu ymm0,YMMWORD PTR [rdi+rax*4]
 VMUL ymm0,ymm0,ymm4,ymm5
 vmovdqu YMMWORD PTR [r9+rax*4],ymm0
 add rax,8
 cmp rax,rsi
 jb .Lscale_loop
 vzeroupper
 ret
.size kru_ntt146_scale,.-kru_ntt146_scale

/* crt(A residue p2,R residue p1,out,words). Four16bit digits/limb.
 * Vector reconstruct exact64-bit coefficients; scalar carry chain only once.
 */
.globl kru_ntt146_crt
.hidden kru_ntt146_crt
.type kru_ntt146_crt,@function
kru_ntt146_crt:
 push rbx
 push r12
 push r13
 push r14
 push r15
 sub rsp,72
 mov ebx,r8d
 mov r12,rcx
 mov r15,1
 mov ecx,ebx
 shl r15,cl
 dec r15
 xor r13d,r13d
 xor r14d,r14d
 mov eax,2113929217
 PRIME eax
 mov eax,NTT146_CRT_INVERSE
 vmovd xmm4,eax
 vpbroadcastd ymm4,xmm4
 mov eax,NTT146_CRT_SHOUP
 vmovd xmm5,eax
 vpbroadcastd ymm5,xmm5
 mov eax,2130706433
 vmovd xmm11,eax
 vpbroadcastd ymm11,xmm11
 xor r8d,r8d
.Lcrt_loop:
 vmovdqu ymm0,YMMWORD PTR [rsi]
 vmovdqu ymm1,YMMWORD PTR [rdi]
 vpsubd ymm2,ymm0,ymm15
 vpminud ymm2,ymm0,ymm2
 VSUB ymm1,ymm1,ymm2
 VMUL ymm1,ymm1,ymm4,ymm5
 vpmuludq ymm2,ymm1,ymm11
 vpsrlq ymm1,ymm1,32
 vpmuludq ymm3,ymm1,ymm11
 vpxor ymm9,ymm9,ymm9
 vpunpckldq ymm6,ymm0,ymm9
 vpunpckhdq ymm7,ymm0,ymm9
 vpunpcklqdq ymm8,ymm2,ymm3
 vpunpckhqdq ymm9,ymm2,ymm3
 vpaddq ymm8,ymm8,ymm6
 vpaddq ymm9,ymm9,ymm7
 vperm2i128 ymm2,ymm8,ymm9,0x20
 vperm2i128 ymm3,ymm8,ymm9,0x31
 vmovdqu YMMWORD PTR [rsp],ymm2
 vmovdqu YMMWORD PTR [rsp+32],ymm3
 xor r9d,r9d
.Lcrt_digit:
 mov rax,QWORD PTR [rsp+r9*8]
 add rax,r8
 mov r8,rax
 mov ecx,ebx
 shr r8,cl
 and rax,r15
 mov r10,rax
 mov ecx,r14d
 shl rax,cl
 or r13,rax
 mov ecx,64
 sub ecx,r14d
 shr r10,cl
 add r14d,ebx
 cmp r14d,64
 jb .Lcrt_next
 mov QWORD PTR [rdx],r13
 add rdx,8
 sub r14d,64
 mov r13,r10
 dec r12
 jz .Lcrt_done
.Lcrt_next:
 inc r9
 cmp r9d,8
 jb .Lcrt_digit
 add rdi,32
 add rsi,32
 jmp .Lcrt_loop
.Lcrt_done:
 vzeroupper
 add rsp,72
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
.size kru_ntt146_crt,.-kru_ntt146_crt
.data
.p2align 2
.Lcap146: .long -1
.ifdef KRU_NTT146_TEST_EXPORT
.globl kru_ntt146_test_cap
.set kru_ntt146_test_cap,.Lcap146
.endif
.section .note.GNU-stack,"",@progbits
