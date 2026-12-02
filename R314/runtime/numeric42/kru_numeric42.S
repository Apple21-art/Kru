/* Kru R41 prototype: first-party numerical CPU kernel ABI.
 * Linux/ELF x86-64 SysV; SSE2 baseline supported by Intel and AMD.
 * Exported functions operate on caller-owned buffers, no C/Python runtime.
 * All lengths count ELEMENTS, strides of view2 count ELEMENTS.
 * Contiguous kernels allow out==a or out==b; partial overlap unsupported.
 * Development ledger: release includes literal relocatable ELF bytes.
 */
.intel_syntax noprefix
.text

/* void kru_i32_add(int32_t *out, const int32_t *a, const int32_t *b, size_t n) */
.global kru_i32_add_sse2
.type kru_i32_add_sse2,@function
kru_i32_add_sse2:
 xor r8d,r8d
 mov r9,rcx
 and r9,-4
.Lia_vec:
 cmp r8,r9
 jae .Lia_tail
 movdqu xmm0,xmmword ptr [rsi+r8*4]
 movdqu xmm1,xmmword ptr [rdx+r8*4]
 paddd xmm0,xmm1
 movdqu xmmword ptr [rdi+r8*4],xmm0
 add r8,4
 jmp .Lia_vec
.Lia_tail:
 cmp r8,rcx
 jae .Lia_end
 mov eax,dword ptr [rsi+r8*4]
 add eax,dword ptr [rdx+r8*4]
 mov dword ptr [rdi+r8*4],eax
 inc r8
 jmp .Lia_tail
.Lia_end:
 ret
.size kru_i32_add_sse2,.-kru_i32_add_sse2

/* int32_t kru_i32_sum_wrap(const int32_t *a, size_t n) */
.global kru_i32_sum_wrap_sse2
.type kru_i32_sum_wrap_sse2,@function
kru_i32_sum_wrap_sse2:
 pxor xmm0,xmm0
 xor ecx,ecx
 mov r8,rsi
 and r8,-4
.Lis_vec:
 cmp rcx,r8
 jae .Lis_reduce
 movdqu xmm1,xmmword ptr [rdi+rcx*4]
 paddd xmm0,xmm1
 add rcx,4
 jmp .Lis_vec
.Lis_reduce:
 movdqa xmm1,xmm0
 psrldq xmm1,8
 paddd xmm0,xmm1
 movdqa xmm1,xmm0
 psrldq xmm1,4
 paddd xmm0,xmm1
 movd eax,xmm0
.Lis_tail:
 cmp rcx,rsi
 jae .Lis_end
 add eax,dword ptr [rdi+rcx*4]
 inc rcx
 jmp .Lis_tail
.Lis_end:
 ret
.size kru_i32_sum_wrap_sse2,.-kru_i32_sum_wrap_sse2

/* void kru_f64_add(double *out,const double *a,const double *b,size_t n) */
.global kru_f64_add_sse2
.type kru_f64_add_sse2,@function
kru_f64_add_sse2:
 xor r8d,r8d
 mov r9,rcx
 and r9,-2
.Lfa_vec:
 cmp r8,r9
 jae .Lfa_tail
 movupd xmm0,xmmword ptr [rsi+r8*8]
 movupd xmm1,xmmword ptr [rdx+r8*8]
 addpd xmm0,xmm1
 movupd xmmword ptr [rdi+r8*8],xmm0
 add r8,2
 jmp .Lfa_vec
.Lfa_tail:
 cmp r8,rcx
 jae .Lfa_end
 movsd xmm0,qword ptr [rsi+r8*8]
 addsd xmm0,qword ptr [rdx+r8*8]
 movsd qword ptr [rdi+r8*8],xmm0
.Lfa_end:
 ret
.size kru_f64_add_sse2,.-kru_f64_add_sse2

/* void kru_f64_mul(double *out,const double *a,const double *b,size_t n) */
.global kru_f64_mul_sse2
.type kru_f64_mul_sse2,@function
kru_f64_mul_sse2:
 xor r8d,r8d
 mov r9,rcx
 and r9,-2
.Lfm_vec:
 cmp r8,r9
 jae .Lfm_tail
 movupd xmm0,xmmword ptr [rsi+r8*8]
 movupd xmm1,xmmword ptr [rdx+r8*8]
 mulpd xmm0,xmm1
 movupd xmmword ptr [rdi+r8*8],xmm0
 add r8,2
 jmp .Lfm_vec
.Lfm_tail:
 cmp r8,rcx
 jae .Lfm_end
 movsd xmm0,qword ptr [rsi+r8*8]
 mulsd xmm0,qword ptr [rdx+r8*8]
 movsd qword ptr [rdi+r8*8],xmm0
.Lfm_end:
 ret
.size kru_f64_mul_sse2,.-kru_f64_mul_sse2

/* void kru_f64_axpy(double*out,const double*a,const double*b,size_t n,double scale)
 * scale in xmm0; out[i] = scale*a[i]+b[i]; no FMA, deterministic SSE2.
 */
.global kru_f64_axpy_sse2
.type kru_f64_axpy_sse2,@function
kru_f64_axpy_sse2:
 unpcklpd xmm0,xmm0
 xor r8d,r8d
 mov r9,rcx
 and r9,-2
.Lax_vec:
 cmp r8,r9
 jae .Lax_tail
 movupd xmm1,xmmword ptr [rsi+r8*8]
 mulpd xmm1,xmm0
 movupd xmm2,xmmword ptr [rdx+r8*8]
 addpd xmm1,xmm2
 movupd xmmword ptr [rdi+r8*8],xmm1
 add r8,2
 jmp .Lax_vec
.Lax_tail:
 cmp r8,rcx
 jae .Lax_end
 movsd xmm1,qword ptr [rsi+r8*8]
 mulsd xmm1,xmm0
 addsd xmm1,qword ptr [rdx+r8*8]
 movsd qword ptr [rdi+r8*8],xmm1
.Lax_end:
 ret
.size kru_f64_axpy_sse2,.-kru_f64_axpy_sse2

/* double kru_f64_sum(const double *a,size_t n) */
.global kru_f64_sum_sse2
.type kru_f64_sum_sse2,@function
kru_f64_sum_sse2:
 pxor xmm0,xmm0
 pxor xmm1,xmm1
 pxor xmm2,xmm2
 pxor xmm3,xmm3
 xor rcx,rcx
 mov r8,rsi
 and r8,-8
.Lfs_loop:
 cmp rcx,r8
 jae .Lfs_reduce
 movupd xmm4,xmmword ptr [rdi+rcx*8]
 addpd xmm0,xmm4
 movupd xmm4,xmmword ptr [rdi+rcx*8+16]
 addpd xmm1,xmm4
 movupd xmm4,xmmword ptr [rdi+rcx*8+32]
 addpd xmm2,xmm4
 movupd xmm4,xmmword ptr [rdi+rcx*8+48]
 addpd xmm3,xmm4
 add rcx,8
 jmp .Lfs_loop
.Lfs_reduce:
 addpd xmm0,xmm1
 addpd xmm2,xmm3
 addpd xmm0,xmm2
 movhlps xmm4,xmm0
 addsd xmm0,xmm4
.Lfs_tail:
 cmp rcx,rsi
 jae .Lfs_end
 addsd xmm0,qword ptr [rdi+rcx*8]
 inc rcx
 jmp .Lfs_tail
.Lfs_end:
 ret
.size kru_f64_sum_sse2,.-kru_f64_sum_sse2

/* double kru_f64_dot(const double *a,const double *b,size_t n) */
.global kru_f64_dot_sse2
.type kru_f64_dot_sse2,@function
kru_f64_dot_sse2:
 pxor xmm0,xmm0
 pxor xmm1,xmm1
 pxor xmm2,xmm2
 pxor xmm3,xmm3
 xor rcx,rcx
 mov r8,rdx
 and r8,-8
.Lfd_loop:
 cmp rcx,r8
 jae .Lfd_reduce
 movupd xmm4,xmmword ptr [rdi+rcx*8]
 movupd xmm5,xmmword ptr [rsi+rcx*8]
 mulpd xmm4,xmm5
 addpd xmm0,xmm4
 movupd xmm4,xmmword ptr [rdi+rcx*8+16]
 movupd xmm5,xmmword ptr [rsi+rcx*8+16]
 mulpd xmm4,xmm5
 addpd xmm1,xmm4
 movupd xmm4,xmmword ptr [rdi+rcx*8+32]
 movupd xmm5,xmmword ptr [rsi+rcx*8+32]
 mulpd xmm4,xmm5
 addpd xmm2,xmm4
 movupd xmm4,xmmword ptr [rdi+rcx*8+48]
 movupd xmm5,xmmword ptr [rsi+rcx*8+48]
 mulpd xmm4,xmm5
 addpd xmm3,xmm4
 add rcx,8
 jmp .Lfd_loop
.Lfd_reduce:
 addpd xmm0,xmm1
 addpd xmm2,xmm3
 addpd xmm0,xmm2
 movhlps xmm4,xmm0
 addsd xmm0,xmm4
.Lfd_tail:
 cmp rcx,rdx
 jae .Lfd_end
 movsd xmm4,qword ptr [rdi+rcx*8]
 mulsd xmm4,qword ptr [rsi+rcx*8]
 addsd xmm0,xmm4
 inc rcx
 jmp .Lfd_tail
.Lfd_end:
 ret
.size kru_f64_dot_sse2,.-kru_f64_dot_sse2

/* View2 (48 bytes): data pointer; available element capacity; rows; cols;
 * row_stride (nonnegative elems); col_stride (nonnegative elems).
 * Result output must be row-major contiguous and valid, inputs may have
 * zero or positive strides; axis of size one broadcasts without a copy.
 * int kru_f64_add_broadcast2(View2 *dst,const View2 *a,const View2 *b)
 * Returns: 0 success, -1 invalid shape, -2 OOB/overflow/stride, -3 NULL.
 * Does not write any output until ALL descriptors validate.
 */
.global kru_f64_add_broadcast2
.type kru_f64_add_broadcast2,@function
kru_f64_add_broadcast2:
 test rdi,rdi
 jz .Lbr_null
 test rsi,rsi
 jz .Lbr_null
 test rdx,rdx
 jz .Lbr_null
 push rbx
 push r12
 push r13
 push r14
 push r15
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 mov rbx,qword ptr [r12+16]   /* output rows */
 mov r15,qword ptr [r12+24]   /* output cols */
 test rbx,rbx
 jz .Lbr_badshape
 test r15,r15
 jz .Lbr_badshape
 mov rax,rbx
 mul r15
 test rdx,rdx
 jnz .Lbr_badbounds
 mov r10,0x0fffffffffffffff /* PTRDIFF_MAX / 8 */
 cmp rax,r10
 ja .Lbr_badbounds
 cmp rax,qword ptr [r12+8]
 ja .Lbr_badbounds
 cmp qword ptr [r12+40],1
 jne .Lbr_badshape
 cmp qword ptr [r12+32],r15
 jne .Lbr_badshape
 cmp qword ptr [r12],0
 je .Lbr_badbounds
 mov rdi,r13
 mov rsi,rbx
 mov rdx,r15
 call .Lbr_validate_input
 test eax,eax
 jnz .Lbr_done
 mov rdi,r14
 mov rsi,rbx
 mov rdx,r15
 call .Lbr_validate_input
 test eax,eax
 jnz .Lbr_done
 /* A singleton broadcasting in-place would feed back into later elements. */
 mov rax,qword ptr [r12]
 cmp rax,qword ptr [r13]
 jne .Lbr_alias_b
 cmp qword ptr [r13+16],rbx
 jne .Lbr_badbounds
 cmp qword ptr [r13+24],r15
 jne .Lbr_badbounds
 cmp qword ptr [r13+32],r15
 jne .Lbr_badbounds
 cmp qword ptr [r13+40],1
 jne .Lbr_badbounds
.Lbr_alias_b:
 cmp rax,qword ptr [r14]
 jne .Lbr_start
 cmp qword ptr [r14+16],rbx
 jne .Lbr_badbounds
 cmp qword ptr [r14+24],r15
 jne .Lbr_badbounds
 cmp qword ptr [r14+32],r15
 jne .Lbr_badbounds
 cmp qword ptr [r14+40],1
 jne .Lbr_badbounds
/* Common NumPy case: dense same-shape arrays. Use packed SSE2 path. */
.Lbr_start:
 cmp qword ptr [r13+16],rbx
 jne .Lbr_strided
 cmp qword ptr [r14+16],rbx
 jne .Lbr_strided
 cmp qword ptr [r13+24],r15
 jne .Lbr_strided
 cmp qword ptr [r14+24],r15
 jne .Lbr_strided
 cmp qword ptr [r13+32],r15
 jne .Lbr_strided
 cmp qword ptr [r14+32],r15
 jne .Lbr_strided
 cmp qword ptr [r13+40],1
 jne .Lbr_strided
 cmp qword ptr [r14+40],1
 jne .Lbr_strided
 mov rdi,qword ptr [r12]
 mov rsi,qword ptr [r13]
 mov rdx,qword ptr [r14]
 mov rcx,rbx
 imul rcx,r15
 call kru_f64_add
 jmp .Lbr_ok
.Lbr_strided:
 mov r12,qword ptr [r12]
 xor r8d,r8d
.Lbr_row:
 cmp r8,rbx
 jae .Lbr_ok
 mov r10,qword ptr [r13]
 cmp qword ptr [r13+16],1
 je .Lbr_a_row_done
 mov rax,r8
 imul rax,qword ptr [r13+32]
 lea r10,[r10+rax*8]
.Lbr_a_row_done:
 mov r11,qword ptr [r14]
 cmp qword ptr [r14+16],1
 je .Lbr_b_row_done
 mov rax,r8
 imul rax,qword ptr [r14+32]
 lea r11,[r11+rax*8]
.Lbr_b_row_done:
 mov rcx,qword ptr [r13+40]
 cmp qword ptr [r13+24],1
 jne .Lbr_a_col_step
 xor ecx,ecx
.Lbr_a_col_step:
 shl rcx,3
 mov rdi,qword ptr [r14+40]
 cmp qword ptr [r14+24],1
 jne .Lbr_b_col_step
 xor edi,edi
.Lbr_b_col_step:
 shl rdi,3
 xor r9d,r9d
.Lbr_col:
 cmp r9,r15
 jae .Lbr_nextrow
 movsd xmm0,qword ptr [r10]
 addsd xmm0,qword ptr [r11]
 movsd qword ptr [r12],xmm0
 add r12,8
 add r10,rcx
 add r11,rdi
 inc r9
 jmp .Lbr_col
.Lbr_nextrow:
 inc r8
 jmp .Lbr_row
.Lbr_ok:
 xor eax,eax
 jmp .Lbr_done
.Lbr_badshape:
 mov eax,-1
 jmp .Lbr_done
.Lbr_badbounds:
 mov eax,-2
.Lbr_done:
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
.Lbr_null:
 mov eax,-3
 ret

/* caller-save only. rdi=view, rsi=expected rows, rdx=expected cols */
.Lbr_validate_input:
 test qword ptr [rdi],-1
 jz .Lbr_vi_null
 mov r8,qword ptr [rdi+16]
 mov r9,qword ptr [rdi+24]
 test r8,r8
 jz .Lbr_vi_shape
 test r9,r9
 jz .Lbr_vi_shape
 cmp r8,1
 je .Lbr_vi_row
 cmp r8,rsi
 jne .Lbr_vi_shape
.Lbr_vi_row:
 cmp r9,1
 je .Lbr_vi_col
 cmp r9,rdx
 jne .Lbr_vi_shape
.Lbr_vi_col:
 mov r10,qword ptr [rdi+32]
 mov r11,qword ptr [rdi+40]
 test r10,r10
 js .Lbr_vi_bounds
 test r11,r11
 js .Lbr_vi_bounds
 mov rax,r8
 dec rax
 mul r10
 test rdx,rdx
 jnz .Lbr_vi_bounds
 mov rcx,rax
 mov rax,r9
 dec rax
 mul r11
 test rdx,rdx
 jnz .Lbr_vi_bounds
 add rax,rcx
 jc .Lbr_vi_bounds
 cmp rax,qword ptr [rdi+8]
 jae .Lbr_vi_bounds
 xor eax,eax
 ret
.Lbr_vi_shape:
 mov eax,-1
 ret
.Lbr_vi_bounds:
 mov eax,-2
 ret
.Lbr_vi_null:
 mov eax,-3
 ret
.size kru_f64_add_broadcast2,.-kru_f64_add_broadcast2
/* Native large-buffer allocation, aligned to OS page granularity.
 * void *kru_buffer_alloc(size_t nbytes): mmap anonymous RW, null on error.
 * int kru_buffer_release(void* ptr,size_t nbytes): 0 on success, -1 on error.
 * Returned buffers are caller-owned, deallocation invalidates every view.
 */
.global kru_buffer_alloc
.type kru_buffer_alloc,@function
kru_buffer_alloc:
 test rdi,rdi
 jz .Lalloc_fail
 mov rsi,rdi
 xor edi,edi
 mov edx,3
 mov r10d,34
 mov r8,-1
 xor r9d,r9d
 mov eax,9
 syscall
 cmp rax,-4095
 jae .Lalloc_fail
 ret
.Lalloc_fail:
 xor eax,eax
 ret
.size kru_buffer_alloc,.-kru_buffer_alloc
.global kru_buffer_release
.type kru_buffer_release,@function
kru_buffer_release:
 test rdi,rdi
 jz .Lrelease_fail
 test rsi,rsi
 jz .Lrelease_fail
 mov eax,11
 syscall
 test rax,rax
 js .Lrelease_fail
 xor eax,eax
 ret
.Lrelease_fail:
 mov eax,-1
 ret
.size kru_buffer_release,.-kru_buffer_release


/* R42: CPU-selected AVX-512/AVX2 + universal x86-64 SSE2 baseline.
 * CPUID and XGETBV guard AVX2: never execute AVX state code without OS support.
 * No FMA: maintain the established multiply-then-add semantics.
 */
.section .data
.align 4
.Lnumeric42_mode: .long -1   /* -1 auto/unprobed, 0 SSE2, 1 AVX2, 2 AVX-512F/DQ */
.Lnumeric42_forced: .long 0 /* 0 auto per-kernel preference; 1 manual override */
.section .text
.global kru_numeric42_detect
.type kru_numeric42_detect,@function
kru_numeric42_detect:
 push rbx
 xor eax,eax
 cpuid
 cmp eax,7
 jb .L42noavx
 mov eax,1
 cpuid
 mov eax,ecx
 and eax,0x18000000 /* OSXSAVE and AVX */
 cmp eax,0x18000000
 jne .L42noavx
 xor ecx,ecx
 xgetbv
 mov r9d,eax /* preserve enabled xstate bitmap */
 and eax,6 /* XMM + YMM context */
 cmp eax,6
 jne .L42noavx
 mov eax,7
 xor ecx,ecx
 cpuid
 bt ebx,5 /* AVX2 */
 jnc .L42noavx
 mov eax,1
 mov ecx,r9d
 and ecx,0xe6 /* XMM, YMM, opmask, ZMM_hi256, hi16_ZMM */
 cmp ecx,0xe6
 jne .L42detdone
 mov ecx,ebx
 and ecx,0x30000 /* AVX512F + AVX512DQ */
 cmp ecx,0x30000
 jne .L42detdone
 mov eax,2
.L42detdone:
 pop rbx
 ret
.L42noavx:
 xor eax,eax
 pop rbx
 ret
.size kru_numeric42_detect,.-kru_numeric42_detect

.global kru_numeric42_isa
.type kru_numeric42_isa,@function
kru_numeric42_isa:
 mov eax,dword ptr [rip+.Lnumeric42_mode]
 cmp eax,-1
 jne .L42cached
 sub rsp,8
 call kru_numeric42_detect
 add rsp,8
 mov dword ptr [rip+.Lnumeric42_mode],eax
.L42cached:
 ret
.size kru_numeric42_isa,.-kru_numeric42_isa

/* Tests may force 0=SSE2, 1=AVX2, 2=AVX-512, -1=auto. Force before sharing
 * the library with other threads; process-wide mutable selection.
 * Returns -1 if AVX2 unsupported or mode invalid.
 */
.global kru_numeric42_force
.type kru_numeric42_force,@function
kru_numeric42_force:
 cmp edi,-1
 je .L42force_save
 cmp edi,0
 je .L42force_save
 cmp edi,2
 ja .L42force_err
 push rdi
 call kru_numeric42_detect
 pop rdi
 cmp eax,edi
 jb .L42force_err
.L42force_save:
 mov dword ptr [rip+.Lnumeric42_mode],edi
 cmp edi,-1
 setne al
 movzx eax,al
 mov dword ptr [rip+.Lnumeric42_forced],eax
 xor eax,eax
 ret
.L42force_err:
 mov eax,-1
 ret
.size kru_numeric42_force,.-kru_numeric42_force

/* Preserve SysV argument registers while probing CPU on the first call.
 * After the first selection dispatch costs one load and one branch.
 * xmm0 (AXPY scale) is untouched by CPUID/XGETBV.
 */
.macro KRU42_DISPATCH func, prefer256=0
.global \func
.type \func,@function
\func:
 cmp dword ptr [rip+.Lnumeric42_mode],-1
 jne .L42ready\@
 push rdi
 push rsi
 push rdx
 push rcx
 sub rsp,8
 call kru_numeric42_isa
 add rsp,8
 pop rcx
 pop rdx
 pop rsi
 pop rdi
.L42ready\@:
 cmp dword ptr [rip+.Lnumeric42_mode],2
 jne .L42not512\@
 .if \prefer256
 cmp dword ptr [rip+.Lnumeric42_forced],0
 je \func\()_avx2
 .endif
 jmp \func\()_avx512
.L42not512\@:
 cmp dword ptr [rip+.Lnumeric42_mode],1
 je \func\()_avx2
 jmp \func\()_sse2
.size \func,.-\func
.endm
KRU42_DISPATCH kru_i32_add,1
KRU42_DISPATCH kru_i32_sum_wrap
KRU42_DISPATCH kru_f64_add,1
KRU42_DISPATCH kru_f64_mul,1
KRU42_DISPATCH kru_f64_axpy,1
KRU42_DISPATCH kru_f64_sum
KRU42_DISPATCH kru_f64_dot

/* Full-width 4x unrolled binary64 elementwise lanes, unaligned-safe.
 * Caller explicitly promises no partially overlapping input/output spans.
 */
.macro KRU42_F64_BIN symbol, operation, scalar
.global \symbol\()_avx2
.type \symbol\()_avx2,@function
\symbol\()_avx2:
 xor r8d,r8d
 mov r9,rcx
 and r9,-16
.L42wide\@:
 cmp r8,r9
 jae .L42small\@
 vmovupd ymm0,ymmword ptr [rsi+r8*8]
 \operation ymm0,ymm0,ymmword ptr [rdx+r8*8]
 vmovupd ymmword ptr [rdi+r8*8],ymm0
 vmovupd ymm1,ymmword ptr [rsi+r8*8+32]
 \operation ymm1,ymm1,ymmword ptr [rdx+r8*8+32]
 vmovupd ymmword ptr [rdi+r8*8+32],ymm1
 vmovupd ymm2,ymmword ptr [rsi+r8*8+64]
 \operation ymm2,ymm2,ymmword ptr [rdx+r8*8+64]
 vmovupd ymmword ptr [rdi+r8*8+64],ymm2
 vmovupd ymm3,ymmword ptr [rsi+r8*8+96]
 \operation ymm3,ymm3,ymmword ptr [rdx+r8*8+96]
 vmovupd ymmword ptr [rdi+r8*8+96],ymm3
 add r8,16
 jmp .L42wide\@
.L42small\@:
 mov r9,rcx
 and r9,-4
.L42medium\@:
 cmp r8,r9
 jae .L42tail\@
 vmovupd ymm0,ymmword ptr [rsi+r8*8]
 \operation ymm0,ymm0,ymmword ptr [rdx+r8*8]
 vmovupd ymmword ptr [rdi+r8*8],ymm0
 add r8,4
 jmp .L42medium\@
.L42tail\@:
 cmp r8,rcx
 jae .L42end\@
 vmovsd xmm0,qword ptr [rsi+r8*8]
 \scalar xmm0,xmm0,qword ptr [rdx+r8*8]
 vmovsd qword ptr [rdi+r8*8],xmm0
 inc r8
 jmp .L42tail\@
.L42end\@:
 vzeroupper
 ret
.size \symbol\()_avx2,.-\symbol\()_avx2
.endm
KRU42_F64_BIN kru_f64_add,vaddpd,vaddsd
KRU42_F64_BIN kru_f64_mul,vmulpd,vmulsd

.global kru_f64_axpy_avx2
.type kru_f64_axpy_avx2,@function
kru_f64_axpy_avx2:
 vbroadcastsd ymm5,xmm0
 xor r8d,r8d
 mov r9,rcx
 and r9,-16
.L42axwide:
 cmp r8,r9
 jae .L42axsmall
 vmovupd ymm0,ymmword ptr [rsi+r8*8]
 vmulpd ymm0,ymm0,ymm5
 vaddpd ymm0,ymm0,ymmword ptr [rdx+r8*8]
 vmovupd ymmword ptr [rdi+r8*8],ymm0
 vmovupd ymm1,ymmword ptr [rsi+r8*8+32]
 vmulpd ymm1,ymm1,ymm5
 vaddpd ymm1,ymm1,ymmword ptr [rdx+r8*8+32]
 vmovupd ymmword ptr [rdi+r8*8+32],ymm1
 vmovupd ymm2,ymmword ptr [rsi+r8*8+64]
 vmulpd ymm2,ymm2,ymm5
 vaddpd ymm2,ymm2,ymmword ptr [rdx+r8*8+64]
 vmovupd ymmword ptr [rdi+r8*8+64],ymm2
 vmovupd ymm3,ymmword ptr [rsi+r8*8+96]
 vmulpd ymm3,ymm3,ymm5
 vaddpd ymm3,ymm3,ymmword ptr [rdx+r8*8+96]
 vmovupd ymmword ptr [rdi+r8*8+96],ymm3
 add r8,16
 jmp .L42axwide
.L42axsmall:
 mov r9,rcx
 and r9,-4
.L42axmedium:
 cmp r8,r9
 jae .L42axtail
 vmovupd ymm1,ymmword ptr [rsi+r8*8]
 vmulpd ymm1,ymm1,ymm5
 vaddpd ymm1,ymm1,ymmword ptr [rdx+r8*8]
 vmovupd ymmword ptr [rdi+r8*8],ymm1
 add r8,4
 jmp .L42axmedium
.L42axtail:
 cmp r8,rcx
 jae .L42axend
 vmovsd xmm1,qword ptr [rsi+r8*8]
 vmulsd xmm1,xmm1,xmm5
 vaddsd xmm1,xmm1,qword ptr [rdx+r8*8]
 vmovsd qword ptr [rdi+r8*8],xmm1
 inc r8
 jmp .L42axtail
.L42axend:
 vzeroupper
 ret
.size kru_f64_axpy_avx2,.-kru_f64_axpy_avx2

.global kru_i32_add_avx2
.type kru_i32_add_avx2,@function
kru_i32_add_avx2:
 xor r8d,r8d
 mov r9,rcx
 and r9,-8
.L42iawide:
 cmp r8,r9
 jae .L42iatail
 vmovdqu ymm0,ymmword ptr [rsi+r8*4]
 vpaddd ymm0,ymm0,ymmword ptr [rdx+r8*4]
 vmovdqu ymmword ptr [rdi+r8*4],ymm0
 add r8,8
 jmp .L42iawide
.L42iatail:
 cmp r8,rcx
 jae .L42iaend
 mov eax,dword ptr [rsi+r8*4]
 add eax,dword ptr [rdx+r8*4]
 mov dword ptr [rdi+r8*4],eax
 inc r8
 jmp .L42iatail
.L42iaend:
 vzeroupper
 ret
.size kru_i32_add_avx2,.-kru_i32_add_avx2

.global kru_i32_sum_wrap_avx2
.type kru_i32_sum_wrap_avx2,@function
kru_i32_sum_wrap_avx2:
 vpxor ymm0,ymm0,ymm0
 xor rcx,rcx
 mov r8,rsi
 and r8,-8
.L42iswide:
 cmp rcx,r8
 jae .L42isfold
 vpaddd ymm0,ymm0,ymmword ptr [rdi+rcx*4]
 add rcx,8
 jmp .L42iswide
.L42isfold:
 vextracti128 xmm1,ymm0,1
 paddd xmm0,xmm1
 movdqa xmm1,xmm0
 psrldq xmm1,8
 paddd xmm0,xmm1
 movdqa xmm1,xmm0
 psrldq xmm1,4
 paddd xmm0,xmm1
 movd eax,xmm0
.L42istail:
 cmp rcx,rsi
 jae .L42isend
 add eax,dword ptr [rdi+rcx*4]
 inc rcx
 jmp .L42istail
.L42isend:
 vzeroupper
 ret
.size kru_i32_sum_wrap_avx2,.-kru_i32_sum_wrap_avx2

.global kru_f64_sum_avx2
.type kru_f64_sum_avx2,@function
kru_f64_sum_avx2:
 vxorpd ymm0,ymm0,ymm0
 vxorpd ymm1,ymm1,ymm1
 vxorpd ymm2,ymm2,ymm2
 vxorpd ymm3,ymm3,ymm3
 xor rcx,rcx
 mov r8,rsi
 and r8,-16
.L42fswide:
 cmp rcx,r8
 jae .L42fsfold
 vaddpd ymm0,ymm0,ymmword ptr [rdi+rcx*8]
 vaddpd ymm1,ymm1,ymmword ptr [rdi+rcx*8+32]
 vaddpd ymm2,ymm2,ymmword ptr [rdi+rcx*8+64]
 vaddpd ymm3,ymm3,ymmword ptr [rdi+rcx*8+96]
 add rcx,16
 jmp .L42fswide
.L42fsfold:
 vaddpd ymm0,ymm0,ymm1
 vaddpd ymm2,ymm2,ymm3
 vaddpd ymm0,ymm0,ymm2
 vextractf128 xmm4,ymm0,1
 vaddpd xmm0,xmm0,xmm4
 vhaddpd xmm0,xmm0,xmm0
.L42fstail:
 cmp rcx,rsi
 jae .L42fsend
 vaddsd xmm0,xmm0,qword ptr [rdi+rcx*8]
 inc rcx
 jmp .L42fstail
.L42fsend:
 vzeroupper
 ret
.size kru_f64_sum_avx2,.-kru_f64_sum_avx2

.global kru_f64_dot_avx2
.type kru_f64_dot_avx2,@function
kru_f64_dot_avx2:
 vxorpd ymm0,ymm0,ymm0
 vxorpd ymm1,ymm1,ymm1
 vxorpd ymm2,ymm2,ymm2
 vxorpd ymm3,ymm3,ymm3
 xor rcx,rcx
 mov r8,rdx
 and r8,-16
.L42fdwide:
 cmp rcx,r8
 jae .L42fdfold
 vmovupd ymm4,ymmword ptr [rdi+rcx*8]
 vmulpd ymm4,ymm4,ymmword ptr [rsi+rcx*8]
 vaddpd ymm0,ymm0,ymm4
 vmovupd ymm4,ymmword ptr [rdi+rcx*8+32]
 vmulpd ymm4,ymm4,ymmword ptr [rsi+rcx*8+32]
 vaddpd ymm1,ymm1,ymm4
 vmovupd ymm4,ymmword ptr [rdi+rcx*8+64]
 vmulpd ymm4,ymm4,ymmword ptr [rsi+rcx*8+64]
 vaddpd ymm2,ymm2,ymm4
 vmovupd ymm4,ymmword ptr [rdi+rcx*8+96]
 vmulpd ymm4,ymm4,ymmword ptr [rsi+rcx*8+96]
 vaddpd ymm3,ymm3,ymm4
 add rcx,16
 jmp .L42fdwide
.L42fdfold:
 vaddpd ymm0,ymm0,ymm1
 vaddpd ymm2,ymm2,ymm3
 vaddpd ymm0,ymm0,ymm2
 vextractf128 xmm4,ymm0,1
 vaddpd xmm0,xmm0,xmm4
 vhaddpd xmm0,xmm0,xmm0
.L42fdtail:
 cmp rcx,rdx
 jae .L42fdend
 vmovsd xmm4,qword ptr [rdi+rcx*8]
 vmulsd xmm4,xmm4,qword ptr [rsi+rcx*8]
 vaddsd xmm0,xmm0,xmm4
 inc rcx
 jmp .L42fdtail
.L42fdend:
 vzeroupper
 ret
.size kru_f64_dot_avx2,.-kru_f64_dot_avx2

/* Managed allocation descriptor: {void *ptr, size_t mapping_length}.
 * Open requires a zero-initialized inactive descriptor. Close sets both
 * fields to zero ONLY after munmap succeeds; double close returns -1.
 * Calling with forged/unowned descriptors is a contract violation.
 */
.global kru_owned_buffer_open
.type kru_owned_buffer_open,@function
kru_owned_buffer_open:
 test rdi,rdi
 jz .L42openerr
 test rsi,rsi
 jz .L42openerr
 cmp qword ptr [rdi],0
 jne .L42openerr
 cmp qword ptr [rdi+8],0
 jne .L42openerr
 push rbx
 mov rbx,rdi
 xor edi,edi
 mov edx,3
 mov r10d,34
 mov r8,-1
 xor r9d,r9d
 mov eax,9
 syscall
 cmp rax,-4095
 jae .L42openfail
 mov qword ptr [rbx],rax
 mov qword ptr [rbx+8],rsi
 lock inc qword ptr [rip+kru_owned_live_count]
 lock add qword ptr [rip+kru_owned_live_byte_count],rsi
 xor eax,eax
 pop rbx
 ret
.L42openfail:
 pop rbx
.L42openerr:
 mov eax,-1
 ret
.size kru_owned_buffer_open,.-kru_owned_buffer_open

.global kru_owned_buffer_close
.type kru_owned_buffer_close,@function
kru_owned_buffer_close:
 test rdi,rdi
 jz .L42closeerr
 mov rsi,qword ptr [rdi+8]
 test rsi,rsi
 jz .L42closeerr
 mov rax,qword ptr [rdi]
 test rax,rax
 jz .L42closeerr
 mov rdx,rdi
 mov rdi,rax
 mov eax,11
 syscall
 test rax,rax
 js .L42closeerr
 mov qword ptr [rdx],0
 mov qword ptr [rdx+8],0
 lock dec qword ptr [rip+kru_owned_live_count]
 lock sub qword ptr [rip+kru_owned_live_byte_count],rsi
 xor eax,eax
 ret
.L42closeerr:
 mov eax,-1
 ret
.size kru_owned_buffer_close,.-kru_owned_buffer_close

/* Atomic counters diagnose leaked owned maps; borrowed and legacy raw
 * mmap allocations are intentionally not included in these counters. */
.global kru_owned_live_allocations
.type kru_owned_live_allocations,@function
kru_owned_live_allocations:
 mov rax,qword ptr [rip+kru_owned_live_count]
 ret
.size kru_owned_live_allocations,.-kru_owned_live_allocations
.global kru_owned_live_bytes
.type kru_owned_live_bytes,@function
kru_owned_live_bytes:
 mov rax,qword ptr [rip+kru_owned_live_byte_count]
 ret
.size kru_owned_live_bytes,.-kru_owned_live_bytes
.section .bss
.balign 8
kru_owned_live_count: .zero 8
kru_owned_live_byte_count: .zero 8

.section .text
/* AVX-512F/DQ paths selected only after XCR0+CPUID validation. */

.global kru_f64_add_avx512
.type kru_f64_add_avx512,@function
kru_f64_add_avx512:
 xor r8d,r8d
 mov r9,rcx
 and r9,-32
.Ladd512wide:
 cmp r8,r9
 jae .Ladd512small
 vmovupd zmm0,zmmword ptr [rsi+r8*8]
 vaddpd zmm0,zmm0,zmmword ptr [rdx+r8*8]
 vmovupd zmmword ptr [rdi+r8*8],zmm0
 vmovupd zmm1,zmmword ptr [rsi+r8*8+64]
 vaddpd zmm1,zmm1,zmmword ptr [rdx+r8*8+64]
 vmovupd zmmword ptr [rdi+r8*8+64],zmm1
 vmovupd zmm2,zmmword ptr [rsi+r8*8+128]
 vaddpd zmm2,zmm2,zmmword ptr [rdx+r8*8+128]
 vmovupd zmmword ptr [rdi+r8*8+128],zmm2
 vmovupd zmm3,zmmword ptr [rsi+r8*8+192]
 vaddpd zmm3,zmm3,zmmword ptr [rdx+r8*8+192]
 vmovupd zmmword ptr [rdi+r8*8+192],zmm3
 add r8,32
 jmp .Ladd512wide
.Ladd512small:
 mov r9,rcx
 and r9,-8
.Ladd512eight:
 cmp r8,r9
 jae .Ladd512tail
 vmovupd zmm0,zmmword ptr [rsi+r8*8]
 vaddpd zmm0,zmm0,zmmword ptr [rdx+r8*8]
 vmovupd zmmword ptr [rdi+r8*8],zmm0
 add r8,8
 jmp .Ladd512eight
.Ladd512tail:
 cmp r8,rcx
 jae .Ladd512done
 vmovsd xmm0,qword ptr [rsi+r8*8]
 vaddsd xmm0,xmm0,qword ptr [rdx+r8*8]
 vmovsd qword ptr [rdi+r8*8],xmm0
 inc r8
 jmp .Ladd512tail
.Ladd512done:
 vzeroupper
 ret
.size kru_f64_add_avx512,.-kru_f64_add_avx512

.global kru_f64_mul_avx512
.type kru_f64_mul_avx512,@function
kru_f64_mul_avx512:
 xor r8d,r8d
 mov r9,rcx
 and r9,-32
.Lmul512wide:
 cmp r8,r9
 jae .Lmul512small
 vmovupd zmm0,zmmword ptr [rsi+r8*8]
 vmulpd zmm0,zmm0,zmmword ptr [rdx+r8*8]
 vmovupd zmmword ptr [rdi+r8*8],zmm0
 vmovupd zmm1,zmmword ptr [rsi+r8*8+64]
 vmulpd zmm1,zmm1,zmmword ptr [rdx+r8*8+64]
 vmovupd zmmword ptr [rdi+r8*8+64],zmm1
 vmovupd zmm2,zmmword ptr [rsi+r8*8+128]
 vmulpd zmm2,zmm2,zmmword ptr [rdx+r8*8+128]
 vmovupd zmmword ptr [rdi+r8*8+128],zmm2
 vmovupd zmm3,zmmword ptr [rsi+r8*8+192]
 vmulpd zmm3,zmm3,zmmword ptr [rdx+r8*8+192]
 vmovupd zmmword ptr [rdi+r8*8+192],zmm3
 add r8,32
 jmp .Lmul512wide
.Lmul512small:
 mov r9,rcx
 and r9,-8
.Lmul512eight:
 cmp r8,r9
 jae .Lmul512tail
 vmovupd zmm0,zmmword ptr [rsi+r8*8]
 vmulpd zmm0,zmm0,zmmword ptr [rdx+r8*8]
 vmovupd zmmword ptr [rdi+r8*8],zmm0
 add r8,8
 jmp .Lmul512eight
.Lmul512tail:
 cmp r8,rcx
 jae .Lmul512done
 vmovsd xmm0,qword ptr [rsi+r8*8]
 vmulsd xmm0,xmm0,qword ptr [rdx+r8*8]
 vmovsd qword ptr [rdi+r8*8],xmm0
 inc r8
 jmp .Lmul512tail
.Lmul512done:
 vzeroupper
 ret
.size kru_f64_mul_avx512,.-kru_f64_mul_avx512

.global kru_f64_axpy_avx512
.type kru_f64_axpy_avx512,@function
kru_f64_axpy_avx512:
 vbroadcastsd zmm5,xmm0
 xor r8d,r8d
 mov r9,rcx
 and r9,-32
.Lax512wide:
 cmp r8,r9
 jae .Lax512small
 vmovupd zmm0,zmmword ptr [rsi+r8*8]
 vmulpd zmm0,zmm0,zmm5
 vaddpd zmm0,zmm0,zmmword ptr [rdx+r8*8]
 vmovupd zmmword ptr [rdi+r8*8],zmm0
 vmovupd zmm1,zmmword ptr [rsi+r8*8+64]
 vmulpd zmm1,zmm1,zmm5
 vaddpd zmm1,zmm1,zmmword ptr [rdx+r8*8+64]
 vmovupd zmmword ptr [rdi+r8*8+64],zmm1
 vmovupd zmm2,zmmword ptr [rsi+r8*8+128]
 vmulpd zmm2,zmm2,zmm5
 vaddpd zmm2,zmm2,zmmword ptr [rdx+r8*8+128]
 vmovupd zmmword ptr [rdi+r8*8+128],zmm2
 vmovupd zmm3,zmmword ptr [rsi+r8*8+192]
 vmulpd zmm3,zmm3,zmm5
 vaddpd zmm3,zmm3,zmmword ptr [rdx+r8*8+192]
 vmovupd zmmword ptr [rdi+r8*8+192],zmm3
 add r8,32
 jmp .Lax512wide
.Lax512small:
 mov r9,rcx
 and r9,-8
.Lax512eight:
 cmp r8,r9
 jae .Lax512tail
 vmovupd zmm1,zmmword ptr [rsi+r8*8]
 vmulpd zmm1,zmm1,zmm5
 vaddpd zmm1,zmm1,zmmword ptr [rdx+r8*8]
 vmovupd zmmword ptr [rdi+r8*8],zmm1
 add r8,8
 jmp .Lax512eight
.Lax512tail:
 cmp r8,rcx
 jae .Lax512done
 vmovsd xmm1,qword ptr [rsi+r8*8]
 vmulsd xmm1,xmm1,xmm5
 vaddsd xmm1,xmm1,qword ptr [rdx+r8*8]
 vmovsd qword ptr [rdi+r8*8],xmm1
 inc r8
 jmp .Lax512tail
.Lax512done:
 vzeroupper
 ret
.size kru_f64_axpy_avx512,.-kru_f64_axpy_avx512

.global kru_i32_add_avx512
.type kru_i32_add_avx512,@function
kru_i32_add_avx512:
 xor r8d,r8d
 mov r9,rcx
 and r9,-16
.Liadd512wide:
 cmp r8,r9
 jae .Liadd512tail
 vmovdqu32 zmm0,zmmword ptr [rsi+r8*4]
 vpaddd zmm0,zmm0,zmmword ptr [rdx+r8*4]
 vmovdqu32 zmmword ptr [rdi+r8*4],zmm0
 add r8,16
 jmp .Liadd512wide
.Liadd512tail:
 cmp r8,rcx
 jae .Liadd512done
 mov eax,dword ptr [rsi+r8*4]
 add eax,dword ptr [rdx+r8*4]
 mov dword ptr [rdi+r8*4],eax
 inc r8
 jmp .Liadd512tail
.Liadd512done:
 vzeroupper
 ret
.size kru_i32_add_avx512,.-kru_i32_add_avx512

.global kru_i32_sum_wrap_avx512
.type kru_i32_sum_wrap_avx512,@function
kru_i32_sum_wrap_avx512:
 vpxord zmm0,zmm0,zmm0
 xor rcx,rcx
 mov r8,rsi
 and r8,-16
.Lis512wide:
 cmp rcx,r8
 jae .Lis512fold
 vpaddd zmm0,zmm0,zmmword ptr [rdi+rcx*4]
 add rcx,16
 jmp .Lis512wide
.Lis512fold:
 vextracti64x4 ymm1,zmm0,1
 vpaddd ymm0,ymm0,ymm1
 vextracti128 xmm1,ymm0,1
 paddd xmm0,xmm1
 movdqa xmm1,xmm0
 psrldq xmm1,8
 paddd xmm0,xmm1
 movdqa xmm1,xmm0
 psrldq xmm1,4
 paddd xmm0,xmm1
 movd eax,xmm0
.Lis512tail:
 cmp rcx,rsi
 jae .Lis512end
 add eax,dword ptr [rdi+rcx*4]
 inc rcx
 jmp .Lis512tail
.Lis512end:
 vzeroupper
 ret
.size kru_i32_sum_wrap_avx512,.-kru_i32_sum_wrap_avx512

.global kru_f64_sum_avx512
.type kru_f64_sum_avx512,@function
kru_f64_sum_avx512:
 vxorpd zmm0,zmm0,zmm0
 vxorpd zmm1,zmm1,zmm1
 vxorpd zmm2,zmm2,zmm2
 vxorpd zmm3,zmm3,zmm3
 xor rcx,rcx
 mov r8,rsi
 and r8,-32
.Lsum512wide:
 cmp rcx,r8
 jae .Lsum512fold
 vaddpd zmm0,zmm0,zmmword ptr [rdi+rcx*8]
 vaddpd zmm1,zmm1,zmmword ptr [rdi+rcx*8+64]
 vaddpd zmm2,zmm2,zmmword ptr [rdi+rcx*8+128]
 vaddpd zmm3,zmm3,zmmword ptr [rdi+rcx*8+192]
 add rcx,32
 jmp .Lsum512wide
.Lsum512fold:
 vaddpd zmm0,zmm0,zmm1
 vaddpd zmm2,zmm2,zmm3
 vaddpd zmm0,zmm0,zmm2
 vextractf64x4 ymm4,zmm0,1
 vaddpd ymm0,ymm0,ymm4
 vextractf128 xmm4,ymm0,1
 vaddpd xmm0,xmm0,xmm4
 vhaddpd xmm0,xmm0,xmm0
.Lsum512tail:
 cmp rcx,rsi
 jae .Lsum512end
 vaddsd xmm0,xmm0,qword ptr [rdi+rcx*8]
 inc rcx
 jmp .Lsum512tail
.Lsum512end:
 vzeroupper
 ret
.size kru_f64_sum_avx512,.-kru_f64_sum_avx512

.global kru_f64_dot_avx512
.type kru_f64_dot_avx512,@function
kru_f64_dot_avx512:
 vxorpd zmm0,zmm0,zmm0
 vxorpd zmm1,zmm1,zmm1
 vxorpd zmm2,zmm2,zmm2
 vxorpd zmm3,zmm3,zmm3
 xor rcx,rcx
 mov r8,rdx
 and r8,-32
.Ldot512wide:
 cmp rcx,r8
 jae .Ldot512fold
 vmovupd zmm4,zmmword ptr [rdi+rcx*8]
 vmulpd zmm4,zmm4,zmmword ptr [rsi+rcx*8]
 vaddpd zmm0,zmm0,zmm4
 vmovupd zmm4,zmmword ptr [rdi+rcx*8+64]
 vmulpd zmm4,zmm4,zmmword ptr [rsi+rcx*8+64]
 vaddpd zmm1,zmm1,zmm4
 vmovupd zmm4,zmmword ptr [rdi+rcx*8+128]
 vmulpd zmm4,zmm4,zmmword ptr [rsi+rcx*8+128]
 vaddpd zmm2,zmm2,zmm4
 vmovupd zmm4,zmmword ptr [rdi+rcx*8+192]
 vmulpd zmm4,zmm4,zmmword ptr [rsi+rcx*8+192]
 vaddpd zmm3,zmm3,zmm4
 add rcx,32
 jmp .Ldot512wide
.Ldot512fold:
 vaddpd zmm0,zmm0,zmm1
 vaddpd zmm2,zmm2,zmm3
 vaddpd zmm0,zmm0,zmm2
 vextractf64x4 ymm4,zmm0,1
 vaddpd ymm0,ymm0,ymm4
 vextractf128 xmm4,ymm0,1
 vaddpd xmm0,xmm0,xmm4
 vhaddpd xmm0,xmm0,xmm0
.Ldot512tail:
 cmp rcx,rdx
 jae .Ldot512end
 vmovsd xmm4,qword ptr [rdi+rcx*8]
 vmulsd xmm4,xmm4,qword ptr [rsi+rcx*8]
 vaddsd xmm0,xmm0,xmm4
 inc rcx
 jmp .Ldot512tail
.Ldot512end:
 vzeroupper
 ret
.size kru_f64_dot_avx512,.-kru_f64_dot_avx512

.section .note.GNU-stack,"",@progbits
