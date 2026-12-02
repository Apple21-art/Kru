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
.global kru_i32_add
.type kru_i32_add,@function
kru_i32_add:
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
.size kru_i32_add,.-kru_i32_add

/* int32_t kru_i32_sum_wrap(const int32_t *a, size_t n) */
.global kru_i32_sum_wrap
.type kru_i32_sum_wrap,@function
kru_i32_sum_wrap:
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
.size kru_i32_sum_wrap,.-kru_i32_sum_wrap

/* void kru_f64_add(double *out,const double *a,const double *b,size_t n) */
.global kru_f64_add
.type kru_f64_add,@function
kru_f64_add:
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
.size kru_f64_add,.-kru_f64_add

/* void kru_f64_mul(double *out,const double *a,const double *b,size_t n) */
.global kru_f64_mul
.type kru_f64_mul,@function
kru_f64_mul:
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
.size kru_f64_mul,.-kru_f64_mul

/* void kru_f64_axpy(double*out,const double*a,const double*b,size_t n,double scale)
 * scale in xmm0; out[i] = scale*a[i]+b[i]; no FMA, deterministic SSE2.
 */
.global kru_f64_axpy
.type kru_f64_axpy,@function
kru_f64_axpy:
 unpcklpd xmm0,xmm0
 xor r8d,r8d
 mov r9,rcx
 and r9,-2
.Lax_vec:
 cmp r8,r9
 jae .Lax_tail
 movupd xmm1,xmmword ptr [rsi+r8*8]
 mulpd xmm1,xmm0
 addpd xmm1,xmmword ptr [rdx+r8*8]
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
.size kru_f64_axpy,.-kru_f64_axpy

/* double kru_f64_sum(const double *a,size_t n) */
.global kru_f64_sum
.type kru_f64_sum,@function
kru_f64_sum:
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
.size kru_f64_sum,.-kru_f64_sum

/* double kru_f64_dot(const double *a,const double *b,size_t n) */
.global kru_f64_dot
.type kru_f64_dot,@function
kru_f64_dot:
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
 mulpd xmm4,xmmword ptr [rsi+rcx*8]
 addpd xmm0,xmm4
 movupd xmm4,xmmword ptr [rdi+rcx*8+16]
 mulpd xmm4,xmmword ptr [rsi+rcx*8+16]
 addpd xmm1,xmm4
 movupd xmm4,xmmword ptr [rdi+rcx*8+32]
 mulpd xmm4,xmmword ptr [rsi+rcx*8+32]
 addpd xmm2,xmm4
 movupd xmm4,xmmword ptr [rdi+rcx*8+48]
 mulpd xmm4,xmmword ptr [rsi+rcx*8+48]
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
.size kru_f64_dot,.-kru_f64_dot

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

.section .note.GNU-stack,"",@progbits
