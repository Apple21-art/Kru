/* First-party checked binary64 matrix product,SysV x86-64. No OS/heap calls.
 * Canonical view: ptr,rows,cols,row_bytes,col_bytes,low,end (56 bytes). */
.intel_syntax noprefix
.ifndef LA153_MAX_ISA
.equ LA153_MAX_ISA,2
.endif
.text
.global kru_la_f64_matmul_scratch
kru_la_f64_matmul_scratch:
 mov eax,16384
 ret
.global kru_la_f64_matmul
kru_la_f64_matmul:
 push rbx
 push rbp
 push r12
 push r13
 push r14
 push r15
 sub rsp,392
 mov [rsp+168],rdi
 mov [rsp+176],rsi
 mov [rsp+184],rdx
 mov [rsp+192],rcx
 mov [rsp+200],r8
 mov [rsp+208],r9d
 cmp r9d,3
 ja .err4
 stmxcsr [rsp+216]
 mov eax,[rsp+216]
 and eax,0xffc0
 cmp eax,0x1f80
 jne .err4
 mov rsi,rsp
 call .validate
 test eax,eax
 jnz .done
 mov rdi,[rsp+176]
 lea rsi,[rsp+56]
 call .validate
 test eax,eax
 jnz .done
 mov rdi,[rsp+184]
 lea rsi,[rsp+112]
 call .validate
 test eax,eax
 jnz .done
 mov rax,[rsp+8]
 cmp rax,[rsp+64]
 jne .err1
 mov rax,[rsp+16]
 cmp rax,[rsp+128]
 jne .err1
 mov rax,[rsp+72]
 cmp rax,[rsp+120]
 jne .err1
 mov rdi,rsp
 call .injective
 test eax,eax
 jnz .done
 mov rdi,[rsp+40]
 mov rsi,[rsp+48]
 mov rdx,[rsp+96]
 mov rcx,[rsp+104]
 call .overlap
 test eax,eax
 jnz .err2
 mov rdx,[rsp+152]
 mov rcx,[rsp+160]
 call .overlap
 test eax,eax
 jnz .err2
 /* Metadata must not be inside the writable output span. */
 lea r12,[rsp+168]
 mov r13d,3
.meta_c:
 mov rdx,[r12]
 lea rcx,[rdx+56]
 call .overlap
 test eax,eax
 jnz .err2
 add r12,8
 dec r13d
 jnz .meta_c
 mov rdi,[rsp+192]
 mov rax,[rsp+200]
 test rdi,rdi
 jnz .scratch
 test rax,rax
 jnz .err5
 jmp .compute
.scratch:
 cmp rax,16384
 jb .err5
 add rax,rdi
 jc .err5
 lea rsi,[rdi+16384]
 lea r12,[rsp]
 mov r13d,3
.scratch_views:
 mov rdx,[r12+40]
 mov rcx,[r12+48]
 call .overlap
 test eax,eax
 jnz .err5
 add r12,56
 dec r13d
 jnz .scratch_views
 lea r12,[rsp+168]
 mov r13d,3
.scratch_meta:
 mov rdx,[r12]
 lea rcx,[rdx+56]
 call .overlap
 test eax,eax
 jnz .err5
 add r12,8
 dec r13d
 jnz .scratch_meta
.compute:
 mov dword ptr [rsp+216],0
 mov qword ptr [rsp+288],2
 mov qword ptr [rsp+296],8
 cmp qword ptr [rsp+8],0
 je .scalar_matrix
 cmp qword ptr [rsp+16],2
 jb .scalar_matrix
 cmp qword ptr [rsp+72],0
 je .scalar_matrix
 cmp qword ptr [rsp+32],8
 jne .scalar_matrix
 cmp qword ptr [rsp+192],0
 jne .try_vector
 cmp qword ptr [rsp+144],8
 jne .scalar_matrix
.try_vector:
 test dword ptr [rsp+208],2
 jnz .choose_packing
 /* Narrow columns benefit only from the masked wide residual. Retain the
  * old shortcut when this build/CPU cannot use it. Initial cache=-1 probes. */
.if LA153_MAX_ISA < 2
 cmp qword ptr [rsp+16],8
 jb .choose_packing
.else
 cmp qword ptr [rsp+16],8
 jae .vector_detect
 test dword ptr [rip+.cpu512],2
 jz .choose_packing
.endif
.vector_detect:
 call .detect512
 mov [rsp+216],eax
 test eax,eax
 jz .choose_packing
 mov qword ptr [rsp+288],4
 mov qword ptr [rsp+296],8
 cmp eax,2
 jne .choose_packing
 mov qword ptr [rsp+288],8
 mov qword ptr [rsp+296],16
.choose_packing:
 cmp qword ptr [rsp+144],8
 jne .use_blocked
 mov rax,[rsp+72]
 mul qword ptr [rsp+128]
 test rdx,rdx
 jnz .use_blocked
 /* Narrow SIMD is sensitive to L1 set conflicts on large/power-of-two
  * B leading dimensions. Bound working panels when caller scratch exists. */
 cmp dword ptr [rsp+216],2
 jae .wide_packing
 cmp qword ptr [rsp+192],0
 je .wide_packing
 cmp qword ptr [rsp+8],16
 jb .wide_packing
 cmp qword ptr [rsp+72],128
 jb .wide_packing
 cmp qword ptr [rsp+136],0
 je .wide_packing
 test qword ptr [rsp+136],1023
 jnz .wide_packing
 cmp rax,8192
 jae .use_blocked
.wide_packing:
 cmp rax,1048576
 ja .use_blocked
 mov qword ptr [rsp+192],0
.use_blocked:
 jmp .blocked
.scalar_matrix:
 mov r15,[rsp+8]
 test r15,r15
 jz .ok
 cmp qword ptr [rsp+16],0
 je .ok
 mov r10,[rsp]
 mov r11,[rsp+56]
.row:
 mov r14,[rsp+16]
 mov r12,[rsp+112]
 mov rbx,r10
.col:
 mov r8,r11
 mov r9,r12
 mov rcx,[rsp+72]
 pxor xmm0,xmm0
 test rcx,rcx
 jz .store
.dot:
 movsd xmm1,[r8]
 mulsd xmm1,[r9]
 addsd xmm0,xmm1
 add r8,[rsp+88]
 add r9,[rsp+136]
 dec rcx
 jnz .dot
.store:
 movsd [rbx],xmm0
 add rbx,[rsp+32]
 add r12,[rsp+144]
 dec r14
 jnz .col
 add r10,[rsp+24]
 add r11,[rsp+80]
 dec r15
 jnz .row
.ok:
 xor eax,eax
 jmp .done
.err1: mov eax,-1
 jmp .done
.err2: mov eax,-2
 jmp .done
.err4: mov eax,-4
 jmp .done
.err5: mov eax,-5
.done:
 add rsp,392
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
 ret

/* Panel traversal: j32,k64,all rows. Workspace is optional; with none,
 * K is traversed once against original contiguous-column B. */
.blocked:
 mov qword ptr [rsp+240],0
.b_j:
 mov rax,[rsp+16]
 sub rax,[rsp+240]
 cmp rax,32
 jbe .b_n_set
 mov eax,32
.b_n_set:
 mov [rsp+248],rax
 /* A partial final contiguous panel needs no copy. A single column is
  * also direct for arbitrary B strides: only one active lane is accessed.
  * Since remaining N<32,this is the final J panel; scratch is not needed
  * again. Restart K at0 and traverse it once against the original view. */
 cmp rax,32
 je .tail_ready
 cmp qword ptr [rsp+144],8
 je .direct_tail
 cmp rax,1
 jne .tail_ready
.direct_tail:
 mov qword ptr [rsp+192],0
.tail_ready:
 mov qword ptr [rsp+224],0
.b_k:
 mov rax,[rsp+72]
 sub rax,[rsp+224]
 cmp qword ptr [rsp+192],0
 je .b_k_set
 cmp rax,64
 jbe .b_k_set
 mov eax,64
.b_k_set:
 mov [rsp+232],rax
 cmp qword ptr [rsp+192],0
 je .b_rows
 /* Pack only valid input elements; zero padding never reads past B. */
 mov r12,[rsp+192]
 mov rax,[rsp+224]
 imul rax,[rsp+136]
 mov rdx,[rsp+240]
 imul rdx,[rsp+144]
 add rax,rdx
 add rax,[rsp+112]
 mov r13,rax
 mov r14,[rsp+232]
 cmp qword ptr [rsp+144],8
 jne .pack_row
 cmp qword ptr [rsp+248],32
 jne .pack_row
.pack_fast_row:
 movupd xmm0,[r13+0]
 movupd xmm1,[r13+16]
 movupd xmm2,[r13+32]
 movupd xmm3,[r13+48]
 movupd xmm4,[r13+64]
 movupd xmm5,[r13+80]
 movupd xmm6,[r13+96]
 movupd xmm7,[r13+112]
 movupd [r12+0],xmm0
 movupd [r12+16],xmm1
 movupd [r12+32],xmm2
 movupd [r12+48],xmm3
 movupd [r12+64],xmm4
 movupd [r12+80],xmm5
 movupd [r12+96],xmm6
 movupd [r12+112],xmm7
 movupd xmm0,[r13+128]
 movupd xmm1,[r13+144]
 movupd xmm2,[r13+160]
 movupd xmm3,[r13+176]
 movupd xmm4,[r13+192]
 movupd xmm5,[r13+208]
 movupd xmm6,[r13+224]
 movupd xmm7,[r13+240]
 movupd [r12+128],xmm0
 movupd [r12+144],xmm1
 movupd [r12+160],xmm2
 movupd [r12+176],xmm3
 movupd [r12+192],xmm4
 movupd [r12+208],xmm5
 movupd [r12+224],xmm6
 movupd [r12+240],xmm7
 add r12,256
 add r13,[rsp+136]
 dec r14
 jnz .pack_fast_row
 jmp .b_rows
.pack_row:
 mov r8,r13
 xor ecx,ecx
.pack_col:
 pxor xmm0,xmm0
 cmp rcx,[rsp+248]
 jae .pack_zero
 movsd xmm0,[r8]
 add r8,[rsp+144]
.pack_zero:
 movsd [r12+rcx*8],xmm0
 inc ecx
 cmp ecx,32
 jb .pack_col
 add r12,256
 add r13,[rsp+136]
 dec r14
 jnz .pack_row
.b_rows:
 mov qword ptr [rsp+256],0
.b_i:
 mov rax,[rsp+8]
 sub rax,[rsp+256]
 cmp rax,[rsp+288]
 jbe .b_m_set
 mov rax,[rsp+288]
.b_m_set:
 mov [rsp+272],rax
 mov qword ptr [rsp+264],0
.b_col:
 mov rax,[rsp+272]
 cmp rax,[rsp+288]
 jne .b_tail
 mov rax,[rsp+264]
 add rax,[rsp+296]
 cmp rax,[rsp+248]
 ja .b_tail
 /* Build the selected register tile's private arguments on the fixed frame. */
 mov rax,[rsp+256]
 imul rax,[rsp+80]
 mov rdx,[rsp+224]
 imul rdx,[rsp+88]
 add rax,rdx
 add rax,[rsp+56]
 mov [rsp+320],rax
 mov rax,[rsp+240]
 add rax,[rsp+264]
 mov rdx,[rsp+256]
 imul rdx,[rsp+24]
 shl rax,3
 add rax,rdx
 add rax,[rsp]
 mov [rsp+336],rax
 mov rax,[rsp+80]
 mov [rsp+344],rax
 mov rax,[rsp+88]
 mov [rsp+352],rax
 mov rax,[rsp+24]
 mov [rsp+368],rax
 mov rax,[rsp+232]
 mov [rsp+376],rax
 xor eax,eax
 cmp qword ptr [rsp+224],0
 sete al
 mov [rsp+384],rax
 mov rax,[rsp+192]
 test rax,rax
 jz .b_original_b
 mov rdx,[rsp+264]
 lea rax,[rax+rdx*8]
 mov [rsp+328],rax
 mov qword ptr [rsp+360],256
 jmp .b_kernel
.b_original_b:
 mov rax,[rsp+240]
 add rax,[rsp+264]
 shl rax,3
 mov rdx,[rsp+224]
 imul rdx,[rsp+136]
 add rax,rdx
 add rax,[rsp+112]
 mov [rsp+328],rax
 mov rax,[rsp+136]
 mov [rsp+360],rax
.b_kernel:
 lea rdi,[rsp+320]
 cmp dword ptr [rsp+216],2
 je .b_512
 cmp dword ptr [rsp+216],1
 je .b_256
 call .kernel_sse2
 jmp .b_after_kernel
.b_256:
 test dword ptr [rsp+208],1
 jz .b_256_ordered
 test dword ptr [rip+.cpu512],4
 jnz .b_256_fma
.b_256_ordered:
 call .kernel_avx_ordered
 jmp .b_after_kernel
.b_256_fma:
 call .kernel_avx_fma
 jmp .b_after_kernel
.b_512:
 test dword ptr [rsp+208],1
 jz .b_512_ordered
 test dword ptr [rip+.cpu512],4
 jnz .b_fma
.b_512_ordered:
 call .kernel_ordered
 jmp .b_after_kernel
.b_fma:
 call .kernel_fma
.b_after_kernel:
 mov rax,[rsp+296]
 add [rsp+264],rax
 jmp .b_next_col
.b_tail:
 mov rax,[rsp+248]
 sub rax,[rsp+264]
 cmp dword ptr [rsp+216],2
 je .b_tail_512
 cmp rax,2
 jb .b_tail_width
 mov eax,2
 jmp .b_tail_width
.b_tail_512:
 cmp rax,16
 jbe .b_tail_width
 mov eax,16
.b_tail_width:
 mov [rsp+280],rax
 mov r12,[rsp+256]
 mov r13,r12
 add r13,[rsp+272]
.b_tail_row:
 mov rdi,rsp
 mov rsi,r12
 mov rdx,[rsp+240]
 add rdx,[rsp+264]
 mov rcx,[rsp+224]
 mov r8,[rsp+232]
 cmp dword ptr [rsp+216],2
 je .b_tail_call512
 cmp qword ptr [rsp+280],2
 je .b_tail_call2
 call .cell_scalar
 jmp .b_tail_after
.b_tail_call2:
 call .cell2
 jmp .b_tail_after
.b_tail_call512:
 mov rax,r13
 sub rax,r12
 mov r9d,4
 cmp qword ptr [rsp+280],8
 ja .b_tail_limit_set
 mov r9d,8
.b_tail_limit_set:
 cmp rax,r9
 cmova rax,r9
.b_tail_rows_set:
 mov [rsp+304],rax
 call .cell_vector
 add r12,[rsp+304]
 jmp .b_tail_rows_next
.b_tail_after:
 inc r12
.b_tail_rows_next:
 cmp r12,r13
 jb .b_tail_row
 mov rax,[rsp+280]
 add [rsp+264],rax
.b_next_col:
 mov rax,[rsp+264]
 cmp rax,[rsp+248]
 jb .b_col
 mov rax,[rsp+272]
 add [rsp+256],rax
 mov rax,[rsp+256]
 cmp rax,[rsp+8]
 jb .b_i
 mov rax,[rsp+232]
 add [rsp+224],rax
 mov rax,[rsp+224]
 cmp rax,[rsp+72]
 jb .b_k
 mov rax,[rsp+248]
 add [rsp+240],rax
 mov rax,[rsp+240]
 cmp rax,[rsp+16]
 jb .b_j
 jmp .ok

/* Eight accumulators:1..8rows x1..8cols,or1..4rows x9..16cols.
 * Frame304 is active rows. Narrow loops use embedded scalar A broadcasts.
 * B loads are shared; each active accumulator preserves ascending K.
 * Row-bound branches precede every additional A/C access. No extra stack.
 * rdi=frame,rsi=i,rdx=j,rcx=kstart,r8=klength. */
.cell_vector:
 mov rax,rsi
 imul rax,[rdi+24]
 mov r9,rdx
 imul r9,[rdi+32]
 add rax,r9
 add rax,[rdi]
 mov r10,rax
 mov rax,rsi
 imul rax,[rdi+80]
 mov r9,rcx
 imul r9,[rdi+88]
 add rax,r9
 add rax,[rdi+56]
 mov r11,rax
 mov rax,rcx
 imul rax,[rdi+136]
 imul rdx,[rdi+144]
 add rdx,rax
 add rdx,[rdi+112]
 /* Original B has stride8,or a single active column with arbitrary stride.
 * Packed B has column stride8. */
 cmp qword ptr [rdi+192],0
 je .cv_original
 mov rdx,[rdi+264]
 lea rdx,[rdx*8]
 add rdx,[rdi+192]
 mov r9d,256
 jmp .cv_b_ready
.cv_original:
 mov r9,[rdi+136]
.cv_b_ready:


 vpxord zmm0,zmm0,zmm0
 vpxord zmm1,zmm1,zmm1
 vpxord zmm2,zmm2,zmm2
 vpxord zmm3,zmm3,zmm3
 vpxord zmm4,zmm4,zmm4
 vpxord zmm5,zmm5,zmm5
 vpxord zmm6,zmm6,zmm6
 vpxord zmm7,zmm7,zmm7
 mov ecx,[rdi+280]
 mov esi,1
 shl esi,cl
 dec esi
 kmovw k1,esi
 shr esi,8
 kmovw k2,esi
 cmp qword ptr [rdi+224],0
 je .cv_start
 mov rax,r10
 cmp qword ptr [rdi+280],8
 jbe .cv_one_load
 vmovupd zmm0{k1}{z},[rax]
 vmovupd zmm1{k2}{z},[rax+64]
 cmp qword ptr [rdi+304],1
 je .cv_start
 add rax,[rdi+24]
 vmovupd zmm2{k1}{z},[rax]
 vmovupd zmm3{k2}{z},[rax+64]
 cmp qword ptr [rdi+304],2
 je .cv_start
 add rax,[rdi+24]
 vmovupd zmm4{k1}{z},[rax]
 vmovupd zmm5{k2}{z},[rax+64]
 cmp qword ptr [rdi+304],3
 je .cv_start
 add rax,[rdi+24]
 vmovupd zmm6{k1}{z},[rax]
 vmovupd zmm7{k2}{z},[rax+64]
 jmp .cv_start
.cv_one_load:
 vmovupd zmm0{k1}{z},[rax]
 cmp qword ptr [rdi+304],1
 je .cv_start
 add rax,[rdi+24]
 vmovupd zmm1{k1}{z},[rax]
 cmp qword ptr [rdi+304],2
 je .cv_start
 add rax,[rdi+24]
 vmovupd zmm2{k1}{z},[rax]
 cmp qword ptr [rdi+304],3
 je .cv_start
 add rax,[rdi+24]
 vmovupd zmm3{k1}{z},[rax]
 cmp qword ptr [rdi+304],4
 je .cv_start
 add rax,[rdi+24]
 vmovupd zmm4{k1}{z},[rax]
 cmp qword ptr [rdi+304],5
 je .cv_start
 add rax,[rdi+24]
 vmovupd zmm5{k1}{z},[rax]
 cmp qword ptr [rdi+304],6
 je .cv_start
 add rax,[rdi+24]
 vmovupd zmm6{k1}{z},[rax]
 cmp qword ptr [rdi+304],7
 je .cv_start
 add rax,[rdi+24]
 vmovupd zmm7{k1}{z},[rax]
.cv_start:
 mov rcx,[rdi+88]
 mov rsi,[rdi+80]
 cmp qword ptr [rdi+280],8
 jbe .cv_one_select
 test dword ptr [rdi+208],1
 jz .cv_ordered
 test dword ptr [rip+.cpu512],4
 jnz .cv_fma
 jmp .cv_ordered
.cv_one_select:
 test dword ptr [rdi+208],1
 jz .cv_one_ordered
 test dword ptr [rip+.cpu512],4
 jnz .cv_one_fma
 jmp .cv_one_ordered
.cv_ordered:
 vmovupd zmm8{k1}{z},[rdx]
 vmovupd zmm9{k2}{z},[rdx+64]
 mov rax,r11
 vbroadcastsd zmm10,[rax]
 vmulpd zmm11,zmm10,zmm8
 vaddpd zmm0,zmm0,zmm11
 vmulpd zmm11,zmm10,zmm9
 vaddpd zmm1,zmm1,zmm11
 cmp qword ptr [rdi+304],1
 je .cv_ordered_next
 add rax,rsi
 vbroadcastsd zmm10,[rax]
 vmulpd zmm11,zmm10,zmm8
 vaddpd zmm2,zmm2,zmm11
 vmulpd zmm11,zmm10,zmm9
 vaddpd zmm3,zmm3,zmm11
 cmp qword ptr [rdi+304],2
 je .cv_ordered_next
 add rax,rsi
 vbroadcastsd zmm10,[rax]
 vmulpd zmm11,zmm10,zmm8
 vaddpd zmm4,zmm4,zmm11
 vmulpd zmm11,zmm10,zmm9
 vaddpd zmm5,zmm5,zmm11
 cmp qword ptr [rdi+304],3
 je .cv_ordered_next
 add rax,rsi
 vbroadcastsd zmm10,[rax]
 vmulpd zmm11,zmm10,zmm8
 vaddpd zmm6,zmm6,zmm11
 vmulpd zmm11,zmm10,zmm9
 vaddpd zmm7,zmm7,zmm11
.cv_ordered_next:
 add r11,rcx
 add rdx,r9
 dec r8
 jnz .cv_ordered
 jmp .cv_store
.cv_fma:
 vmovupd zmm8{k1}{z},[rdx]
 vmovupd zmm9{k2}{z},[rdx+64]
 mov rax,r11
 vbroadcastsd zmm10,[rax]
 vfmadd231pd zmm0,zmm10,zmm8
 vfmadd231pd zmm1,zmm10,zmm9
 cmp qword ptr [rdi+304],1
 je .cv_fma_next
 add rax,rsi
 vbroadcastsd zmm10,[rax]
 vfmadd231pd zmm2,zmm10,zmm8
 vfmadd231pd zmm3,zmm10,zmm9
 cmp qword ptr [rdi+304],2
 je .cv_fma_next
 add rax,rsi
 vbroadcastsd zmm10,[rax]
 vfmadd231pd zmm4,zmm10,zmm8
 vfmadd231pd zmm5,zmm10,zmm9
 cmp qword ptr [rdi+304],3
 je .cv_fma_next
 add rax,rsi
 vbroadcastsd zmm10,[rax]
 vfmadd231pd zmm6,zmm10,zmm8
 vfmadd231pd zmm7,zmm10,zmm9
.cv_fma_next:
 add r11,rcx
 add rdx,r9
 dec r8
 jnz .cv_fma
 jmp .cv_store
.cv_one_ordered:
 vmovupd zmm8{k1}{z},[rdx]
 mov rax,r11
 vmulpd zmm11,zmm8,[rax]{1to8}
 vaddpd zmm0,zmm0,zmm11
 cmp qword ptr [rdi+304],1
 je .cv_one_ordered_next
 add rax,rsi
 vmulpd zmm11,zmm8,[rax]{1to8}
 vaddpd zmm1,zmm1,zmm11
 cmp qword ptr [rdi+304],2
 je .cv_one_ordered_next
 add rax,rsi
 vmulpd zmm11,zmm8,[rax]{1to8}
 vaddpd zmm2,zmm2,zmm11
 cmp qword ptr [rdi+304],3
 je .cv_one_ordered_next
 add rax,rsi
 vmulpd zmm11,zmm8,[rax]{1to8}
 vaddpd zmm3,zmm3,zmm11
 cmp qword ptr [rdi+304],4
 je .cv_one_ordered_next
 add rax,rsi
 vmulpd zmm11,zmm8,[rax]{1to8}
 vaddpd zmm4,zmm4,zmm11
 cmp qword ptr [rdi+304],5
 je .cv_one_ordered_next
 add rax,rsi
 vmulpd zmm11,zmm8,[rax]{1to8}
 vaddpd zmm5,zmm5,zmm11
 cmp qword ptr [rdi+304],6
 je .cv_one_ordered_next
 add rax,rsi
 vmulpd zmm11,zmm8,[rax]{1to8}
 vaddpd zmm6,zmm6,zmm11
 cmp qword ptr [rdi+304],7
 je .cv_one_ordered_next
 add rax,rsi
 vmulpd zmm11,zmm8,[rax]{1to8}
 vaddpd zmm7,zmm7,zmm11
.cv_one_ordered_next:
 add r11,rcx
 add rdx,r9
 dec r8
 jnz .cv_one_ordered
 jmp .cv_store
.cv_one_fma:
 vmovupd zmm8{k1}{z},[rdx]
 mov rax,r11
 vfmadd231pd zmm0,zmm8,[rax]{1to8}
 cmp qword ptr [rdi+304],1
 je .cv_one_fma_next
 add rax,rsi
 vfmadd231pd zmm1,zmm8,[rax]{1to8}
 cmp qword ptr [rdi+304],2
 je .cv_one_fma_next
 add rax,rsi
 vfmadd231pd zmm2,zmm8,[rax]{1to8}
 cmp qword ptr [rdi+304],3
 je .cv_one_fma_next
 add rax,rsi
 vfmadd231pd zmm3,zmm8,[rax]{1to8}
 cmp qword ptr [rdi+304],4
 je .cv_one_fma_next
 add rax,rsi
 vfmadd231pd zmm4,zmm8,[rax]{1to8}
 cmp qword ptr [rdi+304],5
 je .cv_one_fma_next
 add rax,rsi
 vfmadd231pd zmm5,zmm8,[rax]{1to8}
 cmp qword ptr [rdi+304],6
 je .cv_one_fma_next
 add rax,rsi
 vfmadd231pd zmm6,zmm8,[rax]{1to8}
 cmp qword ptr [rdi+304],7
 je .cv_one_fma_next
 add rax,rsi
 vfmadd231pd zmm7,zmm8,[rax]{1to8}
.cv_one_fma_next:
 add r11,rcx
 add rdx,r9
 dec r8
 jnz .cv_one_fma
 jmp .cv_store
.cv_store:
 cmp qword ptr [rdi+280],8
 jbe .cv_one_store
 vmovupd [r10]{k1},zmm0
 vmovupd [r10+64]{k2},zmm1
 cmp qword ptr [rdi+304],1
 je .cv_done
 add r10,[rdi+24]
 vmovupd [r10]{k1},zmm2
 vmovupd [r10+64]{k2},zmm3
 cmp qword ptr [rdi+304],2
 je .cv_done
 add r10,[rdi+24]
 vmovupd [r10]{k1},zmm4
 vmovupd [r10+64]{k2},zmm5
 cmp qword ptr [rdi+304],3
 je .cv_done
 add r10,[rdi+24]
 vmovupd [r10]{k1},zmm6
 vmovupd [r10+64]{k2},zmm7
 jmp .cv_done
.cv_one_store:
 vmovupd [r10]{k1},zmm0
 cmp qword ptr [rdi+304],1
 je .cv_done
 add r10,[rdi+24]
 vmovupd [r10]{k1},zmm1
 cmp qword ptr [rdi+304],2
 je .cv_done
 add r10,[rdi+24]
 vmovupd [r10]{k1},zmm2
 cmp qword ptr [rdi+304],3
 je .cv_done
 add r10,[rdi+24]
 vmovupd [r10]{k1},zmm3
 cmp qword ptr [rdi+304],4
 je .cv_done
 add r10,[rdi+24]
 vmovupd [r10]{k1},zmm4
 cmp qword ptr [rdi+304],5
 je .cv_done
 add r10,[rdi+24]
 vmovupd [r10]{k1},zmm5
 cmp qword ptr [rdi+304],6
 je .cv_done
 add r10,[rdi+24]
 vmovupd [r10]{k1},zmm6
 cmp qword ptr [rdi+304],7
 je .cv_done
 add r10,[rdi+24]
 vmovupd [r10]{k1},zmm7
.cv_done:
 vzeroupper
 ret

.cell_scalar:
 mov rax,rsi
 imul rax,[rdi+24]
 mov r9,rdx
 imul r9,[rdi+32]
 add rax,r9
 add rax,[rdi]
 mov r10,rax
 mov rax,rsi
 imul rax,[rdi+80]
 mov r9,rcx
 imul r9,[rdi+88]
 add rax,r9
 add rax,[rdi+56]
 mov r11,rax
 mov rax,rcx
 imul rax,[rdi+136]
 imul rdx,[rdi+144]
 add rdx,rax
 add rdx,[rdi+112]
 pxor xmm0,xmm0
 test rcx,rcx
 jz .cell_start
 movsd xmm0,[r10]
.cell_start:
 cmp dword ptr [rdi+216],0
 je .cell_ordered
 test dword ptr [rdi+208],1
 jz .cell_ordered
 test dword ptr [rip+.cpu512],4
 jnz .cell_fma
.cell_ordered:
 movsd xmm1,[r11]
 mulsd xmm1,[rdx]
 addsd xmm0,xmm1
 add r11,[rdi+88]
 add rdx,[rdi+136]
 dec r8
 jnz .cell_ordered
 movsd [r10],xmm0
 ret
.cell_fma:
 movsd xmm1,[r11]
 vfmadd231sd xmm0,xmm1,[rdx]
 add r11,[rdi+88]
 add rdx,[rdi+136]
 dec r8
 jnz .cell_fma
 movsd [r10],xmm0
 vzeroupper
 ret

.cell2:
 mov rax,rsi
 imul rax,[rdi+24]
 mov r9,rdx
 imul r9,[rdi+32]
 add rax,r9
 add rax,[rdi]
 mov r10,rax
 mov rax,rsi
 imul rax,[rdi+80]
 mov r9,rcx
 imul r9,[rdi+88]
 add rax,r9
 add rax,[rdi+56]
 mov r11,rax
 mov rax,rcx
 imul rax,[rdi+136]
 imul rdx,[rdi+144]
 add rdx,rax
 add rdx,[rdi+112]
 /* Use original B (column stride8) or packed B (column stride8). */
 cmp qword ptr [rdi+192],0
 je .c2_original
 mov rdx,[rdi+264]
 lea rdx,[rdx*8]
 add rdx,[rdi+192]
 mov r9d,256
 jmp .c2_b_ready
.c2_original:
 mov r9,[rdi+136]
.c2_b_ready:
 pxor xmm0,xmm0
 test rcx,rcx
 jz .c2_start
 movupd xmm0,[r10]
.c2_start:
 mov rcx,[rdi+88]
.c2_dot:
 movsd xmm1,[r11]
 unpcklpd xmm1,xmm1
 movupd xmm2,[rdx]
 mulpd xmm2,xmm1
 addpd xmm0,xmm2
 add r11,rcx
 add rdx,r9
 dec r8
 jnz .c2_dot
 movupd [r10],xmm0
 ret

/* Feature bits:1=AVX,2=AVX512F,4=FMA3. Per-caller XCR0 downgrade. */
.detect512:
 mov eax,[rip+.cpu512]
 cmp eax,-1
 jne .detect_xstate
 push rbx
 xor eax,eax
 cpuid
 cmp eax,1
 jb .detect_no
 mov r10d,eax
 mov eax,1
 cpuid
 mov r9d,ecx
 and ecx,0x18000000
 cmp ecx,0x18000000
 jne .detect_no
 mov eax,1
 test r9d,0x1000
 jz .detect_no_fma
 or eax,4
.detect_no_fma:
 cmp r10d,7
 jb .detect_save
 mov r9d,eax
 mov eax,7
 xor ecx,ecx
 cpuid
 mov eax,r9d
 test ebx,0x10000
 jz .detect_save
 or eax,2
 jmp .detect_save
.detect_no:
 xor eax,eax
.detect_save:
 mov [rip+.cpu512],eax
 pop rbx
.detect_xstate:
 test eax,eax
 jz .detect_cap
 mov r8d,eax
 xor ecx,ecx
 xgetbv
 and eax,0xe6
 cmp eax,0xe6
 jne .detect256
 test r8d,2
 jz .detect256
 mov eax,2
 jmp .detect_cap
.detect256:
 and eax,6
 cmp eax,6
 jne .detect_zero
 test r8d,1
 jz .detect_zero
 mov eax,1
 jmp .detect_cap
.detect_zero:
 xor eax,eax
.detect_cap:
.if LA153_MAX_ISA == 0
 xor eax,eax
.elseif LA153_MAX_ISA == 1
 cmp eax,1
 jbe .detect_return
 mov eax,1
.endif
.detect_return:
 ret

/* Readable descriptor is a caller obligation. Check address wrap first.
 * Preserve all callee-save registers. No data buffer is dereferenced. */
.validate:
 test rdi,rdi
 jz .v_null
 cmp rdi,-56
 jae .v_null
 push rbx
 push rbp
 push r12
 push r13
 push r14
 push r15
 mov rbp,rsi
 mov r8,[rdi]
 mov r9,[rdi+8]
 mov r10,[rdi+16]
 mov r11,[rdi+24]
 mov r12,[rdi+32]
 mov r13,[rdi+40]
 mov r14,[rdi+48]
 mov rax,0x0fffffffffffffff
 cmp r9,rax
 ja .v_bad
 test r11,r11
 js .v_bad
 test r12,r12
 js .v_bad
 cmp r10,r9
 ja .v_bad
 test r9,r9
 jz .v_base
 test r8,r8
 jz .v_bad
.v_base:
 lea rax,[r9*8]
 add rax,r8
 jc .v_bad
 mov [rbp+8],r11
 mov [rbp+16],r12
 mov rax,r10
 shl rax,3
 add rax,r8
 mov [rbp],rax
 /* Empty views have an empty accessed interval and no stride constraints. */
 test r11,r11
 jz .v_empty
 test r12,r12
 jz .v_empty
 cmp r10,r9
 jae .v_bad
 xor ebx,ebx
 xor r15d,r15d
 cmp r11,1
 jne .v_row
 xor r13d,r13d
 jmp .v_col_start
.v_row:
 lea rax,[r11-1]
 imul rax,r13
 jo .v_bad
 test rax,rax
 js .v_row_neg
 mov r15,rax
 jmp .v_col_start
.v_row_neg:
 mov rbx,rax
.v_col_start:
 cmp r12,1
 jne .v_col
 xor r14d,r14d
 jmp .v_extent
.v_col:
 lea rax,[r12-1]
 imul rax,r14
 jo .v_bad
 test rax,rax
 js .v_col_neg
 add r15,rax
 jo .v_bad
 jmp .v_extent
.v_col_neg:
 add rbx,rax
 jo .v_bad
.v_extent:
 add rbx,r10
 jo .v_bad
 js .v_bad
 add r15,r10
 jo .v_bad
 cmp r15,r9
 jae .v_bad
 imul r13,r13,8
 jo .v_bad
 imul r14,r14,8
 jo .v_bad
 mov [rbp+24],r13
 mov [rbp+32],r14
 lea rax,[r8+rbx*8]
 mov [rbp+40],rax
 inc r15
 lea rax,[r8+r15*8]
 mov [rbp+48],rax
 jmp .v_ok
.v_empty:
 mov [rbp+40],rax
 mov [rbp+48],rax
 mov qword ptr [rbp+24],0
 mov qword ptr [rbp+32],0
.v_ok:
 xor eax,eax
 jmp .v_done
.v_bad:
 mov eax,-2
.v_done:
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
 ret
.v_null:
 mov eax,-3
 ret

/* Exact2D injectivity. A collision requires nonzero integer deltas with
 * rs*di+cs*dj=0; the smallest is (|cs|/g,|rs|/g). */
.injective:
 xor eax,eax
 cmp qword ptr [rdi+8],0
 je .i_done
 cmp qword ptr [rdi+16],0
 je .i_done
 mov r8,[rdi+24]
 mov r9,[rdi+32]
 cmp qword ptr [rdi+8],1
 je .i_one_row
 cmp qword ptr [rdi+16],1
 je .i_one_col
 test r8,r8
 jz .i_bad
 test r9,r9
 jz .i_bad
 mov rax,r8
 sar rax,63
 xor r8,rax
 sub r8,rax
 mov rax,r9
 sar rax,63
 xor r9,rax
 sub r9,rax
 mov rax,r8
 mov rsi,r9
.i_gcd:
 xor edx,edx
 div rsi
 mov rax,rsi
 mov rsi,rdx
 test rsi,rsi
 jnz .i_gcd
 mov rsi,rax
 mov rax,r9
 xor edx,edx
 div rsi
 cmp rax,[rdi+8]
 jae .i_good
 mov rax,r8
 xor edx,edx
 div rsi
 cmp rax,[rdi+16]
 jb .i_bad
.i_good:
 xor eax,eax
 ret
.i_one_row:
 cmp qword ptr [rdi+16],1
 je .i_done
 test r9,r9
 jz .i_bad
 ret
.i_one_col:
 test r8,r8
 jz .i_bad
.i_done:
 ret
.i_bad:
 mov eax,-2
 ret
.overlap:
 xor eax,eax
 cmp rdi,rsi
 jae .o_done
 cmp rdx,rcx
 jae .o_done
 cmp rdi,rcx
 jae .o_done
 cmp rdx,rsi
 jae .o_done
 inc eax
.o_done:
 ret

.macro LA152_KERNEL name,fused
\name:
 push rbx
 push rbp
 mov r8,[rdi]
 mov r9,[rdi+8]
 mov r10,[rdi+16]
 mov r11,[rdi+24]
 mov rcx,[rdi+32]
 mov rdx,[rdi+40]
 mov rbp,[rdi+48]
 mov rax,[rdi+56]
 cmp qword ptr [rdi+64],0
 je .Lload\@
 vpxord zmm0,zmm0,zmm0
 vpxord zmm1,zmm1,zmm1
 vpxord zmm2,zmm2,zmm2
 vpxord zmm3,zmm3,zmm3
 vpxord zmm4,zmm4,zmm4
 vpxord zmm5,zmm5,zmm5
 vpxord zmm6,zmm6,zmm6
 vpxord zmm7,zmm7,zmm7
 vpxord zmm8,zmm8,zmm8
 vpxord zmm9,zmm9,zmm9
 vpxord zmm10,zmm10,zmm10
 vpxord zmm11,zmm11,zmm11
 vpxord zmm12,zmm12,zmm12
 vpxord zmm13,zmm13,zmm13
 vpxord zmm14,zmm14,zmm14
 vpxord zmm15,zmm15,zmm15
 jmp .Lstart\@
.Lload\@:
 vmovupd zmm0,[r10]
 vmovupd zmm1,[r10+64]
 add r10,rbp
 vmovupd zmm2,[r10]
 vmovupd zmm3,[r10+64]
 add r10,rbp
 vmovupd zmm4,[r10]
 vmovupd zmm5,[r10+64]
 add r10,rbp
 vmovupd zmm6,[r10]
 vmovupd zmm7,[r10+64]
 add r10,rbp
 vmovupd zmm8,[r10]
 vmovupd zmm9,[r10+64]
 add r10,rbp
 vmovupd zmm10,[r10]
 vmovupd zmm11,[r10+64]
 add r10,rbp
 vmovupd zmm12,[r10]
 vmovupd zmm13,[r10+64]
 add r10,rbp
 vmovupd zmm14,[r10]
 vmovupd zmm15,[r10+64]
 add r10,rbp
 .Lstart\@:
.Ldot\@:
 vmovupd zmm24,[r9]
 vmovupd zmm25,[r9+64]
 mov rbx,r8
 vbroadcastsd zmm26,[rbx]
.if \fused
 vfmadd231pd zmm0,zmm26,zmm24
 vfmadd231pd zmm1,zmm26,zmm25
.else
 vmulpd zmm27,zmm26,zmm24
 vaddpd zmm0,zmm0,zmm27
 vmulpd zmm27,zmm26,zmm25
 vaddpd zmm1,zmm1,zmm27
.endif
 add rbx,r11
 vbroadcastsd zmm26,[rbx]
.if \fused
 vfmadd231pd zmm2,zmm26,zmm24
 vfmadd231pd zmm3,zmm26,zmm25
.else
 vmulpd zmm27,zmm26,zmm24
 vaddpd zmm2,zmm2,zmm27
 vmulpd zmm27,zmm26,zmm25
 vaddpd zmm3,zmm3,zmm27
.endif
 add rbx,r11
 vbroadcastsd zmm26,[rbx]
.if \fused
 vfmadd231pd zmm4,zmm26,zmm24
 vfmadd231pd zmm5,zmm26,zmm25
.else
 vmulpd zmm27,zmm26,zmm24
 vaddpd zmm4,zmm4,zmm27
 vmulpd zmm27,zmm26,zmm25
 vaddpd zmm5,zmm5,zmm27
.endif
 add rbx,r11
 vbroadcastsd zmm26,[rbx]
.if \fused
 vfmadd231pd zmm6,zmm26,zmm24
 vfmadd231pd zmm7,zmm26,zmm25
.else
 vmulpd zmm27,zmm26,zmm24
 vaddpd zmm6,zmm6,zmm27
 vmulpd zmm27,zmm26,zmm25
 vaddpd zmm7,zmm7,zmm27
.endif
 add rbx,r11
 vbroadcastsd zmm26,[rbx]
.if \fused
 vfmadd231pd zmm8,zmm26,zmm24
 vfmadd231pd zmm9,zmm26,zmm25
.else
 vmulpd zmm27,zmm26,zmm24
 vaddpd zmm8,zmm8,zmm27
 vmulpd zmm27,zmm26,zmm25
 vaddpd zmm9,zmm9,zmm27
.endif
 add rbx,r11
 vbroadcastsd zmm26,[rbx]
.if \fused
 vfmadd231pd zmm10,zmm26,zmm24
 vfmadd231pd zmm11,zmm26,zmm25
.else
 vmulpd zmm27,zmm26,zmm24
 vaddpd zmm10,zmm10,zmm27
 vmulpd zmm27,zmm26,zmm25
 vaddpd zmm11,zmm11,zmm27
.endif
 add rbx,r11
 vbroadcastsd zmm26,[rbx]
.if \fused
 vfmadd231pd zmm12,zmm26,zmm24
 vfmadd231pd zmm13,zmm26,zmm25
.else
 vmulpd zmm27,zmm26,zmm24
 vaddpd zmm12,zmm12,zmm27
 vmulpd zmm27,zmm26,zmm25
 vaddpd zmm13,zmm13,zmm27
.endif
 add rbx,r11
 vbroadcastsd zmm26,[rbx]
.if \fused
 vfmadd231pd zmm14,zmm26,zmm24
 vfmadd231pd zmm15,zmm26,zmm25
.else
 vmulpd zmm27,zmm26,zmm24
 vaddpd zmm14,zmm14,zmm27
 vmulpd zmm27,zmm26,zmm25
 vaddpd zmm15,zmm15,zmm27
.endif
 add rbx,r11
 add r8,rcx
 add r9,rdx
 dec rax
 jnz .Ldot\@
 mov r10,[rdi+16]
 vmovupd [r10],zmm0
 vmovupd [r10+64],zmm1
 add r10,rbp
 vmovupd [r10],zmm2
 vmovupd [r10+64],zmm3
 add r10,rbp
 vmovupd [r10],zmm4
 vmovupd [r10+64],zmm5
 add r10,rbp
 vmovupd [r10],zmm6
 vmovupd [r10+64],zmm7
 add r10,rbp
 vmovupd [r10],zmm8
 vmovupd [r10+64],zmm9
 add r10,rbp
 vmovupd [r10],zmm10
 vmovupd [r10+64],zmm11
 add r10,rbp
 vmovupd [r10],zmm12
 vmovupd [r10+64],zmm13
 add r10,rbp
 vmovupd [r10],zmm14
 vmovupd [r10+64],zmm15
 add r10,rbp
 vzeroupper
 pop rbp
 pop rbx
 ret
.endm
LA152_KERNEL .kernel_ordered,0
LA152_KERNEL .kernel_fma,1
.purgem LA152_KERNEL

.section .note.GNU-stack,"",@progbits

/* Idempotent aligned CPU capability cache. Concurrent probes may duplicate
 * work,then store the same feature-bit word. XCR0 is still checked on each caller.
 * Like native BLAS dispatch,this requires a process-wide homogeneous ISA. */
.data
.balign 4
.cpu512: .long -1

/* Portable register tiles:2x8 SSE2,4x8 AVX ordered/FMA. */
.text
.kernel_sse2:
 push rbx
 push rbp
 mov r8,[rdi]
 mov r9,[rdi+8]
 mov r10,[rdi+16]
 mov r11,[rdi+24]
 mov rcx,[rdi+32]
 mov rdx,[rdi+40]
 mov rbp,[rdi+48]
 mov rax,[rdi+56]
 cmp qword ptr [rdi+64],0
 je .s153_load
 pxor xmm0,xmm0
 pxor xmm1,xmm1
 pxor xmm2,xmm2
 pxor xmm3,xmm3
 pxor xmm4,xmm4
 pxor xmm5,xmm5
 pxor xmm6,xmm6
 pxor xmm7,xmm7
 jmp .s153_dot
.s153_load:
 movupd xmm0,[r10+0]
 movupd xmm1,[r10+16]
 movupd xmm2,[r10+32]
 movupd xmm3,[r10+48]
 add r10,rbp
 movupd xmm4,[r10+0]
 movupd xmm5,[r10+16]
 movupd xmm6,[r10+32]
 movupd xmm7,[r10+48]
 add r10,rbp
.s153_dot:
 movupd xmm8,[r9+0]
 movupd xmm9,[r9+16]
 movupd xmm10,[r9+32]
 movupd xmm11,[r9+48]
 mov rbx,r8
 movsd xmm12,[rbx]
 unpcklpd xmm12,xmm12
 movapd xmm13,xmm8
 mulpd xmm13,xmm12
 addpd xmm0,xmm13
 movapd xmm13,xmm9
 mulpd xmm13,xmm12
 addpd xmm1,xmm13
 movapd xmm13,xmm10
 mulpd xmm13,xmm12
 addpd xmm2,xmm13
 movapd xmm13,xmm11
 mulpd xmm13,xmm12
 addpd xmm3,xmm13
 add rbx,r11
 movsd xmm12,[rbx]
 unpcklpd xmm12,xmm12
 movapd xmm13,xmm8
 mulpd xmm13,xmm12
 addpd xmm4,xmm13
 movapd xmm13,xmm9
 mulpd xmm13,xmm12
 addpd xmm5,xmm13
 movapd xmm13,xmm10
 mulpd xmm13,xmm12
 addpd xmm6,xmm13
 movapd xmm13,xmm11
 mulpd xmm13,xmm12
 addpd xmm7,xmm13
 add rbx,r11
 add r8,rcx
 add r9,rdx
 dec rax
 jnz .s153_dot
 mov r10,[rdi+16]
 movupd [r10+0],xmm0
 movupd [r10+16],xmm1
 movupd [r10+32],xmm2
 movupd [r10+48],xmm3
 add r10,rbp
 movupd [r10+0],xmm4
 movupd [r10+16],xmm5
 movupd [r10+32],xmm6
 movupd [r10+48],xmm7
 add r10,rbp
 pop rbp
 pop rbx
 ret

.text
.kernel_avx_ordered:
 push rbx
 push rbp
 mov r8,[rdi]
 mov r9,[rdi+8]
 mov r10,[rdi+16]
 mov r11,[rdi+24]
 mov rcx,[rdi+32]
 mov rdx,[rdi+40]
 mov rbp,[rdi+48]
 mov rax,[rdi+56]
 cmp qword ptr [rdi+64],0
 je .p153_avx2_ordered_load
 vxorpd ymm0,ymm0,ymm0
 vxorpd ymm1,ymm1,ymm1
 vxorpd ymm2,ymm2,ymm2
 vxorpd ymm3,ymm3,ymm3
 vxorpd ymm4,ymm4,ymm4
 vxorpd ymm5,ymm5,ymm5
 vxorpd ymm6,ymm6,ymm6
 vxorpd ymm7,ymm7,ymm7
 jmp .p153_avx2_ordered_dot
.p153_avx2_ordered_load:
 vmovupd ymm0,[r10+0]
 vmovupd ymm1,[r10+32]
 add r10,rbp
 vmovupd ymm2,[r10+0]
 vmovupd ymm3,[r10+32]
 add r10,rbp
 vmovupd ymm4,[r10+0]
 vmovupd ymm5,[r10+32]
 add r10,rbp
 vmovupd ymm6,[r10+0]
 vmovupd ymm7,[r10+32]
 add r10,rbp
.p153_avx2_ordered_dot:
 vmovupd ymm8,[r9]
 vmovupd ymm9,[r9+32]
 mov rbx,r8
 vbroadcastsd ymm10,[rbx]
 vmulpd ymm11,ymm10,ymm8
 vaddpd ymm0,ymm0,ymm11
 vmulpd ymm11,ymm10,ymm9
 vaddpd ymm1,ymm1,ymm11
 add rbx,r11
 vbroadcastsd ymm10,[rbx]
 vmulpd ymm11,ymm10,ymm8
 vaddpd ymm2,ymm2,ymm11
 vmulpd ymm11,ymm10,ymm9
 vaddpd ymm3,ymm3,ymm11
 add rbx,r11
 vbroadcastsd ymm10,[rbx]
 vmulpd ymm11,ymm10,ymm8
 vaddpd ymm4,ymm4,ymm11
 vmulpd ymm11,ymm10,ymm9
 vaddpd ymm5,ymm5,ymm11
 add rbx,r11
 vbroadcastsd ymm10,[rbx]
 vmulpd ymm11,ymm10,ymm8
 vaddpd ymm6,ymm6,ymm11
 vmulpd ymm11,ymm10,ymm9
 vaddpd ymm7,ymm7,ymm11
 add rbx,r11
 add r8,rcx
 add r9,rdx
 dec rax
 jnz .p153_avx2_ordered_dot
 mov r10,[rdi+16]
 vmovupd [r10+0],ymm0
 vmovupd [r10+32],ymm1
 add r10,rbp
 vmovupd [r10+0],ymm2
 vmovupd [r10+32],ymm3
 add r10,rbp
 vmovupd [r10+0],ymm4
 vmovupd [r10+32],ymm5
 add r10,rbp
 vmovupd [r10+0],ymm6
 vmovupd [r10+32],ymm7
 add r10,rbp
 vzeroupper
 pop rbp
 pop rbx
 ret

.text
.kernel_avx_fma:
 push rbx
 push rbp
 mov r8,[rdi]
 mov r9,[rdi+8]
 mov r10,[rdi+16]
 mov r11,[rdi+24]
 mov rcx,[rdi+32]
 mov rdx,[rdi+40]
 mov rbp,[rdi+48]
 mov rax,[rdi+56]
 cmp qword ptr [rdi+64],0
 je .p153_avx2_fma_load
 vxorpd ymm0,ymm0,ymm0
 vxorpd ymm1,ymm1,ymm1
 vxorpd ymm2,ymm2,ymm2
 vxorpd ymm3,ymm3,ymm3
 vxorpd ymm4,ymm4,ymm4
 vxorpd ymm5,ymm5,ymm5
 vxorpd ymm6,ymm6,ymm6
 vxorpd ymm7,ymm7,ymm7
 jmp .p153_avx2_fma_dot
.p153_avx2_fma_load:
 vmovupd ymm0,[r10+0]
 vmovupd ymm1,[r10+32]
 add r10,rbp
 vmovupd ymm2,[r10+0]
 vmovupd ymm3,[r10+32]
 add r10,rbp
 vmovupd ymm4,[r10+0]
 vmovupd ymm5,[r10+32]
 add r10,rbp
 vmovupd ymm6,[r10+0]
 vmovupd ymm7,[r10+32]
 add r10,rbp
.p153_avx2_fma_dot:
 vmovupd ymm8,[r9]
 vmovupd ymm9,[r9+32]
 mov rbx,r8
 vbroadcastsd ymm10,[rbx]
 vfmadd231pd ymm0,ymm10,ymm8
 vfmadd231pd ymm1,ymm10,ymm9
 add rbx,r11
 vbroadcastsd ymm10,[rbx]
 vfmadd231pd ymm2,ymm10,ymm8
 vfmadd231pd ymm3,ymm10,ymm9
 add rbx,r11
 vbroadcastsd ymm10,[rbx]
 vfmadd231pd ymm4,ymm10,ymm8
 vfmadd231pd ymm5,ymm10,ymm9
 add rbx,r11
 vbroadcastsd ymm10,[rbx]
 vfmadd231pd ymm6,ymm10,ymm8
 vfmadd231pd ymm7,ymm10,ymm9
 add rbx,r11
 add r8,rcx
 add r9,rdx
 dec rax
 jnz .p153_avx2_fma_dot
 mov r10,[rdi+16]
 vmovupd [r10+0],ymm0
 vmovupd [r10+32],ymm1
 add r10,rbp
 vmovupd [r10+0],ymm2
 vmovupd [r10+32],ymm3
 add r10,rbp
 vmovupd [r10+0],ymm4
 vmovupd [r10+32],ymm5
 add r10,rbp
 vmovupd [r10+0],ymm6
 vmovupd [r10+32],ymm7
 add r10,rbp
 vzeroupper
 pop rbp
 pop rbx
 ret
