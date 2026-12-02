/* R49 low-precision storage conversion. Baseline Linux x86-64 / SysV ABI.
 * f32 <-> f16 (IEEE binary16), bf16 (nearest-even), f8e4m3fn, f8e5m2
 * and validated signed/unsigned 4-bit packing.
 * No malloc, syscalls, libc or hidden threads; baseline SSE2 and guarded F16C/AVX.
 * All buffer calls reject overlap and wrapped pointer ranges before writes.
 */
.intel_syntax noprefix
.section .text
/* validate(rdi=input, rsi=output, rdx=input_bytes, r8=output_bytes).
 * Returns 0 success, -1 invalid lengths/pointers, -2 overlapping buffers.
 * Both lengths zero: success, null accepted.
 */
.Lvalidate:
 test rdx,rdx
 jnz .Lval_nonzero
 test r8,r8
 jz .Lval_ok
.Lval_nonzero:
 test rdi,rdi
 jz .Lval_bad
 test rsi,rsi
 jz .Lval_bad
 mov r10,rdi
 add r10,rdx
 jc .Lval_bad
 mov r11,rsi
 add r11,r8
 jc .Lval_bad
 cmp rdi,r11
 jae .Lval_ok
 cmp rsi,r10
 jae .Lval_ok
 mov eax,-2
 ret
.Lval_bad: mov eax,-1
 ret
.Lval_ok: xor eax,eax
 ret

/* scalar f32 raw bit patterns in eax => IEEE binary16 bit patterns eax */
.Lf32_to_f16:
 mov r9d,eax
 shr r9d,16
 and r9d,0x8000
 mov ecx,eax
 and ecx,0x7fffffff
 cmp ecx,0x7f800000
 jb .Lf16_finite
 je .Lf16_inf
 mov ecx,eax
 shr ecx,13
 and ecx,0x1ff
 or ecx,0x200                 /* quiet NaN; never turn a NaN into Inf */
 or ecx,0x7c00
 jmp .Lf16_signed
.Lf16_inf: mov ecx,0x7c00
 jmp .Lf16_signed
.Lf16_finite:
 mov edx,eax
 shr edx,23
 and edx,255
 sub edx,112                   /* exponent with binary16 bias */
 cmp edx,31
 jge .Lf16_inf
 cmp edx,0
 jg .Lf16_normal
 cmp edx,-10
 jl .Lf16_zero
 /* subnormal half, round to nearest even using guard+sticky bits */
 mov ecx,eax
 and ecx,0x7fffff
 or ecx,0x800000
 mov r8d,14
 sub r8d,edx
 mov edx,ecx
 mov cl,r8b
 shr edx,cl                   /* truncated subnormal mantissa */
 mov eax,1
 shl eax,cl
 dec eax
 /* reconstruct dropped bits using original source bits (still in r10d) */
 /* The scalar helper uses r10d as scratch; the bulk caller retains pointers in r12/r13. */
 mov r10d,r8d
 mov ecx,r10d
 mov r8d,1
 dec ecx
 shl r8d,cl                   /* halfway */
 /* original value preserved in r11d by wrapper below */
 mov ecx,r10d
 mov eax,1
 shl eax,cl
 dec eax
 mov ecx,r11d
 and ecx,0x7fffff
 or ecx,0x800000
 and eax,ecx
 cmp eax,r8d
 jb .Lf16_sub_done
 ja .Lf16_sub_round
 test edx,1
 jz .Lf16_sub_done
.Lf16_sub_round: inc edx
.Lf16_sub_done: mov ecx,edx
 jmp .Lf16_signed
.Lf16_normal:
 mov ecx,eax
 and ecx,0x7fffff
 mov r8d,ecx
 shr r8d,13
 and r8d,1
 add ecx,0xfff
 add ecx,r8d
 shr ecx,13
 shl edx,10
 add ecx,edx
 jmp .Lf16_signed
.Lf16_zero: xor ecx,ecx
.Lf16_signed: mov eax,ecx
 or eax,r9d
 ret

.Lf16_to_f32:
 mov r9d,eax
 and r9d,0x8000
 shl r9d,16
 mov edx,eax
 shr edx,10
 and edx,31
 mov ecx,eax
 and ecx,0x3ff
 test edx,edx
 jnz .Lf16_decode_normal
 test ecx,ecx
 jz .Lf16_decode_end
 mov edx,113
.Lf16_sub_normalize:
 test ecx,0x400
 jnz .Lf16_sub_ready
 shl ecx,1
 dec edx
 jmp .Lf16_sub_normalize
.Lf16_sub_ready: and ecx,0x3ff
 jmp .Lf16_decode_fields
.Lf16_decode_normal:
 cmp edx,31
 je .Lf16_decode_special
 add edx,112
 jmp .Lf16_decode_fields
.Lf16_decode_special:
 mov edx,255
 test ecx,ecx
 jz .Lf16_decode_fields
 or ecx,0x200             /* quiet any signaling NaN */
.Lf16_decode_fields:
 shl edx,23
 shl ecx,13
 or ecx,edx
.Lf16_decode_end:
 mov eax,ecx
 or eax,r9d
 ret

.Lf32_to_bf16:
 mov ecx,eax
 shr ecx,23
 and ecx,255
 cmp ecx,255
 jne .Lbf16_finite
 mov edx,eax
 shr edx,16
 test eax,0x7fffff
 jz .Lbf16_return
 or edx,0x40               /* quiet NaN */
 jmp .Lbf16_return
.Lbf16_finite:
 mov ecx,eax
 shr ecx,16
 and ecx,1
 add eax,0x7fff
 add eax,ecx
 shr eax,16
 ret
.Lbf16_return: mov eax,edx
 ret
.Lbf16_to_f32: shl eax,16
 ret

/* Direct scalar FP8 encoders. RNE computed using integer guard+sticky rounding.
 * Avoid the O(log 128) decode-table search on the conversion hot path.
 * Exactly specified in f32 bits, no dependence on MXCSR rounding modes.
 */
.macro fp8_fast name,offset,mbits,minexp,maxexp,maxcode,infcode,nancode
\name:
 mov edi,eax
 shr edi,24
 and edi,0x80
 mov r8d,eax
 and r8d,0x7fffffff
 cmp r8d,0x7f800000
 ja .Lnan\@
 je .Linf\@
 mov r9d,r8d
 shr r9d,23
 and r9d,255
 sub r9d,\offset
 cmp r9d,\maxexp
 jg .Linf\@
 cmp r9d,0
 jle .Lsub\@
 mov edx,r8d
 and edx,0x7fffff
 mov eax,edx
 shr eax,(23-\mbits)
 and eax,1
 add edx,((1<<((23-\mbits)-1))-1)
 add edx,eax
 shr edx,(23-\mbits)
 mov ecx,r9d
 shl ecx,\mbits
 add edx,ecx
 cmp edx,\maxcode
 ja .Linf\@
 jmp .Lresult\@
.Lsub\@:
 cmp r9d,\minexp
 jl .Lzero\@
 mov edx,r8d
 and edx,0x7fffff
 or edx,0x800000
 mov ecx,(24-\mbits)
 sub ecx,r9d
 mov eax,edx
 shr eax,cl
 and eax,1
 mov r8d,1
 dec ecx
 shl r8d,cl
 dec r8d
 add edx,r8d
 add edx,eax
 inc ecx
 shr edx,cl
 jmp .Lresult\@
.Lzero\@:
 xor edx,edx
 jmp .Lresult\@
.Linf\@:
 mov edx,\infcode
 jmp .Lresult\@
.Lnan\@:
 mov edx,\nancode
.Lresult\@:
 mov eax,edx
 or eax,edi
 ret
.endm
fp8_fast .Lfast_e4_encode,120,3,-3,15,126,126,127
fp8_fast .Lfast_e5_encode,112,2,-2,30,123,124,126

.Le4_decode:
 mov edx,eax
 and edx,0x7f
 cmp edx,127
 je .Lfp8_decode_nan
 lea rcx,[rip+fp8_e4_positive]
 jmp .Lfp8_decode_common
.Le5_decode:
 mov edx,eax
 and edx,0x7f
 cmp edx,124
 je .Lfp8_decode_inf
 ja .Lfp8_decode_nan
 lea rcx,[rip+fp8_e5_positive]
.Lfp8_decode_common:
 mov edx,dword ptr [rcx+rdx*4]
 jmp .Lfp8_decode_sign
.Lfp8_decode_nan: mov edx,0x7fc00000
 jmp .Lfp8_decode_sign
.Lfp8_decode_inf: mov edx,0x7f800000
.Lfp8_decode_sign:
 and eax,0x80
 shl eax,24
 or eax,edx
 ret

/* Bulk conversion wrappers: input/output pointers validated, no allocation.
 * r12 source, r13 output, r14 count; rdi available for FP8 sign scratch.
 * r11 preserves original f32 during f16 subnormal rounding.
 */
.macro bulk name, from_size, to_size, loads, stores, scalar
.global \name
.type \name,@function
\name:
 mov rax,rdx
 shr rax,61
 jnz .Lbad\@
 .if \from_size == 2
 /* shared 2^61 bound already handles two-byte widths */
 .endif
 .if \to_size == 2
 /* shared 2^61 bound already handles two-byte widths */
 .endif
 push r12
 push r13
 push r14
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 shl rdx,\from_size
 mov r8,r14
 shl r8,\to_size
 call .Lvalidate
 test eax,eax
 jne .Lbulk_end\@
 test r14,r14
 jz .Lbulk_end\@
.Lbulk_loop\@:
 \loads eax,[r12]
 mov r11d,eax
 call \scalar
 \stores [r13],eax
 add r12,(1<<\from_size)
 add r13,(1<<\to_size)
 dec r14
 jnz .Lbulk_loop\@
 xor eax,eax
.Lbulk_end\@:
 pop r14
 pop r13
 pop r12
 ret
.Lbad\@:
 mov eax,-1
 ret
.endm
/* GAS doesn't allow size-specialized mov to/from memory as macro args,
 * use separate load/store macros with compatible syntax. */
.macro load32 reg, ptr
 mov \reg,dword ptr \ptr
.endm
.macro load16 reg, ptr
 movzx \reg,word ptr \ptr
.endm
.macro load8 reg, ptr
 movzx \reg,byte ptr \ptr
.endm
.macro store32 ptr,reg
 mov dword ptr \ptr,\reg
.endm
.macro store16 ptr,reg
 mov word ptr \ptr,ax
.endm
.macro store8 ptr,reg
 mov byte ptr \ptr,al
.endm
bulk kru_lp49_f32_to_e4m3fn,2,0,load32,store8,.Lfast_e4_encode
bulk kru_lp49_e4m3fn_to_f32,0,2,load8,store32,.Le4_decode
bulk kru_lp49_f32_to_e5m2,2,0,load32,store8,.Lfast_e5_encode
bulk kru_lp49_e5m2_to_f32,0,2,load8,store32,.Le5_decode

/* Runtime guarded F16C/AVX 8-lane hardware conversion for long buffers,
 * deterministic SSE2/integer fallback on older Intel and AMD processors.
 * OSXSAVE + XCR0 gates prevent SIGILL on kernels without YMM state.
 */
.Lhas_f16c:
 push rbx
 mov eax,1
 cpuid
 mov eax,ecx
 and eax,0x38000000  /* F16C (bit29), AVX (28), OSXSAVE (27) */
 cmp eax,0x38000000
 jne .Lf16c_unavailable
 xor ecx,ecx
 xgetbv
 and eax,6
 cmp eax,6
 sete al
 movzx eax,al
 pop rbx
 ret
.Lf16c_unavailable:
 xor eax,eax
 pop rbx
 ret

.global kru_lp49_f32_to_f16
.type kru_lp49_f32_to_f16,@function
kru_lp49_f32_to_f16:
 mov rax,rdx
 shr rax,61
 jnz .Lf16enc_bad
 push r12
 push r13
 push r14
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 shl rdx,2
 mov r8,r14
 shl r8,1
 call .Lvalidate
 test eax,eax
 jne .Lf16enc_exit
 cmp r14,128
 jb .Lf16enc_scalar
 call .Lhas_f16c
 test eax,eax
 jz .Lf16enc_scalar
.Lf16enc_vector:
 cmp r14,8
 jb .Lf16enc_vector_end
 vmovups ymm1,ymmword ptr [r12]
 vcvtps2ph xmm0,ymm1,0
 vmovdqu xmmword ptr [r13],xmm0
 add r12,32
 add r13,16
 sub r14,8
 jmp .Lf16enc_vector
.Lf16enc_vector_end:
 vzeroupper
.Lf16enc_scalar:
 test r14,r14
 jz .Lf16enc_ok
 mov eax,dword ptr [r12]
 mov r11d,eax
 call .Lf32_to_f16
 mov word ptr [r13],ax
 add r12,4
 add r13,2
 dec r14
 jmp .Lf16enc_scalar
.Lf16enc_ok: xor eax,eax
.Lf16enc_exit:
 pop r14
 pop r13
 pop r12
 ret
.Lf16enc_bad: mov eax,-1
 ret

.global kru_lp49_f16_to_f32
.type kru_lp49_f16_to_f32,@function
kru_lp49_f16_to_f32:
 mov rax,rdx
 shr rax,61
 jnz .Lf16dec_bad
 push r12
 push r13
 push r14
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 shl rdx,1
 mov r8,r14
 shl r8,2
 call .Lvalidate
 test eax,eax
 jne .Lf16dec_exit
 cmp r14,128
 jb .Lf16dec_scalar
 call .Lhas_f16c
 test eax,eax
 jz .Lf16dec_scalar
.Lf16dec_vector:
 cmp r14,8
 jb .Lf16dec_vector_end
 vmovdqu xmm1,xmmword ptr [r12]
 vcvtph2ps ymm0,xmm1
 vmovups ymmword ptr [r13],ymm0
 add r12,16
 add r13,32
 sub r14,8
 jmp .Lf16dec_vector
.Lf16dec_vector_end:
 vzeroupper
.Lf16dec_scalar:
 test r14,r14
 jz .Lf16dec_ok
 movzx eax,word ptr [r12]
 call .Lf16_to_f32
 mov dword ptr [r13],eax
 add r12,2
 add r13,4
 dec r14
 jmp .Lf16dec_scalar
.Lf16dec_ok: xor eax,eax
.Lf16dec_exit:
 pop r14
 pop r13
 pop r12
 ret
.Lf16dec_bad: mov eax,-1
 ret

/* SSE2 fast path for bf16 packed conversion (4 lanes per vector).
 * No F16C / AVX requirement. Any NaN/Inf lane falls back to scalar handling
 * to preserve canonical quiet-NaN treatment. */
.global kru_lp49_f32_to_bf16
.type kru_lp49_f32_to_bf16,@function
kru_lp49_f32_to_bf16:
 mov rax,rdx
 shr rax,61
 jnz .Lbf_bad
 push r12
 push r13
 push r14
 push r15
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 shl rdx,2
 mov r8,r14
 shl r8,1
 call .Lvalidate
 test eax,eax
 jne .Lbf_exit
.Lbf4:
 cmp r14,4
 jb .Lbf_tail
 movdqu xmm0,xmmword ptr [r12]
 movdqa xmm1,xmm0
 pand xmm1,xmmword ptr [rip+fp32_expmask]
 pcmpeqd xmm1,xmmword ptr [rip+fp32_expmask]
 pmovmskb eax,xmm1
 test eax,eax
 jnz .Lbf_scalar4
 movdqa xmm2,xmm0
 psrld xmm2,16
 pand xmm2,xmmword ptr [rip+ones32]
 paddd xmm0,xmmword ptr [rip+roundbias32]
 paddd xmm0,xmm2
 psrld xmm0,16
 psubd xmm0,xmmword ptr [rip+flip32]
 packssdw xmm0,xmm0
 pxor xmm0,xmmword ptr [rip+flip16]
 movq qword ptr [r13],xmm0
 add r12,16
 add r13,8
 sub r14,4
 jmp .Lbf4
.Lbf_scalar4:
 mov r15d,4
.Lbf_scalar4_loop:
 mov eax,dword ptr [r12]
 call .Lf32_to_bf16
 mov word ptr [r13],ax
 add r12,4
 add r13,2
 dec r15d
 jnz .Lbf_scalar4_loop
 sub r14,4
 jmp .Lbf4
.Lbf_tail:
 test r14,r14
 jz .Lbf_ok
 mov eax,dword ptr [r12]
 call .Lf32_to_bf16
 mov word ptr [r13],ax
 add r12,4
 add r13,2
 dec r14
 jmp .Lbf_tail
.Lbf_ok: xor eax,eax
.Lbf_exit:
 pop r15
 pop r14
 pop r13
 pop r12
 ret
.Lbf_bad: mov eax,-1
 ret

.global kru_lp49_bf16_to_f32
.type kru_lp49_bf16_to_f32,@function
kru_lp49_bf16_to_f32:
 mov rax,rdx
 shr rax,61
 jnz .Lbfd_bad
 push r12
 push r13
 push r14
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 shl rdx,1
 mov r8,r14
 shl r8,2
 call .Lvalidate
 test eax,eax
 jne .Lbfd_exit
 pxor xmm1,xmm1
.Lbfd4:
 cmp r14,4
 jb .Lbfd_tail
 movq xmm0,qword ptr [r12]
 punpcklwd xmm0,xmm1
 pslld xmm0,16
 movdqu xmmword ptr [r13],xmm0
 add r12,8
 add r13,16
 sub r14,4
 jmp .Lbfd4
.Lbfd_tail:
 test r14,r14
 jz .Lbfd_ok
 movzx eax,word ptr [r12]
 shl eax,16
 mov dword ptr [r13],eax
 add r12,2
 add r13,4
 dec r14
 jmp .Lbfd_tail
.Lbfd_ok: xor eax,eax
.Lbfd_exit:
 pop r14
 pop r13
 pop r12
 ret
.Lbfd_bad: mov eax,-1
 ret

/* Pack 4-bit values, element 0 in low nibble, signed [-8,7] or
 * unsigned [0,15], odd trailing high nibble always zero.
 * All input ranges checked before writing to destination. */
.macro pack4 name,signed
.global \name
.type \name,@function
\name:
 mov rax,rdx
 shr rax,63
 jnz .Lpk_bad\@
 push r12
 push r13
 push r14
 push r15
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 mov r8,rdx
 shr r8,1
 mov r9,rdx
 and r9,1
 add r8,r9
 call .Lvalidate
 test eax,eax
 jne .Lpk_done\@
 xor r9,r9
.Lpk_scan\@:
 cmp r9,r14
 jae .Lpk_copy_begin\@
 .if \signed
 movsx eax,byte ptr [r12+r9]
 cmp eax,-8
 jl .Lpk_range\@
 cmp eax,7
 jg .Lpk_range\@
 .else
 movzx eax,byte ptr [r12+r9]
 cmp eax,15
 ja .Lpk_range\@
 .endif
 inc r9
 jmp .Lpk_scan\@
.Lpk_copy_begin\@:
 xor r9,r9
 xor r15,r15
.Lpk_copy\@:
 cmp r9,r14
 jae .Lpk_success\@
 movzx eax,byte ptr [r12+r9]
 and eax,15
 lea r10,[r9+1]
 cmp r10,r14
 jae .Lpk_write\@
 movzx ecx,byte ptr [r12+r10]
 shl ecx,4
 or eax,ecx
.Lpk_write\@:
 mov byte ptr [r13+r15],al
 inc r15
 add r9,2
 jmp .Lpk_copy\@
.Lpk_success\@: xor eax,eax
 jmp .Lpk_done\@
.Lpk_range\@: mov eax,-3
.Lpk_done\@:
 pop r15
 pop r14
 pop r13
 pop r12
 ret
.Lpk_bad\@: mov eax,-1
 ret
.endm
pack4 kru_lp49_pack_i4,1
pack4 kru_lp49_pack_u4,0

/* unpack 4-bit packed buffer to signed/unsigned byte elements */
.macro unpack4 name,signed
.global \name
.type \name,@function
\name:
 mov rax,rdx
 shr rax,63
 jnz .Lup_bad\@
 push r12
 push r13
 push r14
 push r15
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 mov rdx,r14
 shr rdx,1
 mov r9,r14
 and r9,1
 add rdx,r9
 mov r8,r14
 call .Lvalidate
 test eax,eax
 jne .Lup_done\@
 xor r9,r9
.Lup_loop\@:
 cmp r9,r14
 jae .Lup_ok\@
 mov r10,r9
 shr r10,1
 movzx eax,byte ptr [r12+r10]
 test r9,1
 jz .Lup_low\@
 shr eax,4
.Lup_low\@:
 and eax,15
 .if \signed
 shl eax,28
 sar eax,28
 .endif
 mov byte ptr [r13+r9],al
 inc r9
 jmp .Lup_loop\@
.Lup_ok\@: xor eax,eax
.Lup_done\@:
 pop r15
 pop r14
 pop r13
 pop r12
 ret
.Lup_bad\@: mov eax,-1
 ret
.endm
unpack4 kru_lp49_unpack_i4,1
unpack4 kru_lp49_unpack_u4,0

.section .rodata
.p2align 4
one_half: .float 0.5
.p2align 4
fp32_expmask: .long 0x7f800000,0x7f800000,0x7f800000,0x7f800000
ones32: .long 1,1,1,1
roundbias32: .long 32767,32767,32767,32767
flip32: .long 32768,32768,32768,32768
flip16: .short 0x8000,0x8000,0x8000,0x8000,0x8000,0x8000,0x8000,0x8000
.include "fp8_tables.inc"
.section .note.GNU-stack,"",@progbits
