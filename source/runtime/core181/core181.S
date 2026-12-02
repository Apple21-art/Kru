/* Kru R181 optional CPU-adaptive byte primitives.
 * Assembly-only SysV AMD64, freestanding. No libc, C, LLVM, runtime loader,
 * persistent heap, mutable dispatch pointer, or unchecked ISA entry.
 * Compiled as a position-independent relocatable ELF object.
 * Feature bits: 1=SSE2, 2=AVX2 (OS YMM enabled), 4=AVX-512F (OS ZMM enabled).
 * Policy mask can only DISABLE features; it cannot force unsupported ISA.
 */
.intel_syntax noprefix
.macro KFUNC name
  .section .text.\name,"ax",@progbits
  .p2align 4
  .global \name
  .type \name,@function
\name:
.endm
.macro KEND name
  .size \name,.-\name
.endm

/* 0 = not cached; bit31 = ready. Atomic publication under concurrency.
 * The mask is read once per process, so the fast path is a single load.
 * Assumes the OS advertises ISA support usable on every eligible core.
 */
.section .bss
.p2align 2
.Lcache181:
  .long 0

KFUNC kru_cpu_features181
  mov eax, dword ptr [rip+.Lcache181]
  test eax,eax
  js .Lfeatures_ready
  push rbx
  mov r10d, 0
  xor eax,eax
  xor ecx,ecx
  cpuid
  mov r8d,eax             /* maximum supported basic leaf */
  cmp r8d,1
  jb .Lpublish
  mov eax,1
  xor ecx,ecx
  cpuid
  bt edx,26              /* SSE2, baseline feature on x86-64 */
  jnc .Lno_sse
  or r10d,1
.Lno_sse:
  mov r9d,ecx
  and r9d,0x18000000    /* OSXSAVE bit27 and AVX bit28 */
  cmp r9d,0x18000000
  jne .Lpublish
  xor ecx,ecx
  xgetbv                 /* legal ONLY if OSXSAVE reported */
  mov r9d,eax            /* XCR0 feature state */
  and r9d,6              /* OS saves XMM + YMM */
  cmp r9d,6
  jne .Lpublish
  cmp r8d,7
  jb .Lpublish
  mov eax,7
  xor ecx,ecx
  cpuid
  test ebx,0x20          /* AVX2 */
  jz .Lcheck_512
  or r10d,2
.Lcheck_512:
  test ebx,0x10000       /* AVX-512F */
  jz .Lpublish
  /* AVX512 requires opmask+upper ZMM state AND XMM/YMM. */
  xor ecx,ecx
  xgetbv
  and eax,0xe6
  cmp eax,0xe6
  jne .Lpublish
  or r10d,4
.Lpublish:
  or r10d,0x80000000
  xor eax,eax
  lock cmpxchg dword ptr [rip+.Lcache181],r10d
  jne .Lpublished_other
  mov eax,r10d
  jmp .Lfeatures_return
.Lpublished_other:
  mov eax,dword ptr [rip+.Lcache181]
.Lfeatures_return:
  pop rbx
.Lfeatures_ready:
  and eax,7
  ret
KEND kru_cpu_features181

KFUNC kru_xor_path181
/* int path(u64 bytes, u32 allowed_features). 0=scalar, 1=SSE2,
 * 2=AVX2, 3=AVX512F. All paths are checked against actual CPU+OS support.
 * Sizes are heuristic; apps may lower the allowed mask after benchmarking.
 */
  cmp rdi,32
  jb .Lpath_scalar
  push rbx
  push r12
  mov r12,rdi
  mov ebx,esi
  and ebx,7
  sub rsp,8               /* SysV 16-byte alignment at the call */
  call kru_cpu_features181
  add rsp,8
  and eax,ebx
  cmp r12,16384
  jb .Lpath_no_512
  test eax,4
  jnz .Lpath_512
.Lpath_no_512:
  cmp r12,256
  jb .Lpath_no_avx2
  test eax,2
  jnz .Lpath_avx2
.Lpath_no_avx2:
  test eax,1
  jnz .Lpath_sse2
  xor eax,eax
  jmp .Lpath_ret
.Lpath_512:
  mov eax,3
  jmp .Lpath_ret
.Lpath_avx2:
  mov eax,2
  jmp .Lpath_ret
.Lpath_sse2:
  mov eax,1
.Lpath_ret:
  pop r12
  pop rbx
  ret
.Lpath_scalar:
  xor eax,eax
  ret
KEND kru_xor_path181

KFUNC kru_xor_bytes181
/* i64 xor_bytes(u8 *dst, const u8 *src, u64 n, u32 allowed_features)
 * In-place dst[i] ^= src[i]. src==dst is valid (zeros the range).
 * Different partially overlapping ranges are rejected with -EINVAL.
 * n==0 accepts NULL pointers. Invalid spans do not modify output.
 */
  test rdx,rdx
  je .Lxor_ok
  test rdi,rdi
  jz .Lxor_bad
  test rsi,rsi
  jz .Lxor_bad
  mov rax,rdi
  add rax,rdx
  jc .Lxor_bad
  mov r8,rsi
  add r8,rdx
  jc .Lxor_bad
  cmp rdi,rsi
  je .Lxor_valid
  cmp rdi,r8
  jae .Lxor_valid
  cmp rsi,rax
  jae .Lxor_valid
  jmp .Lxor_bad
.Lxor_valid:
  /* Small inputs bypass both the dispatcher and the callee-save frame. */
  cmp rdx,32
  jb .Lxor_scalar_fast
  test ecx,7
  jz .Lxor_scalar_fast
  push rbx
  push r12
  push r13
  push r14
  push r15
  mov r12,rdi
  mov r13,rsi
  mov r14,rdx
  mov r15d,ecx
  xor r8d,r8d
  /* On x86-64, SSE2 is architectural; a baseline-only request does
   * not need CPUID or the dispatch helper on every call. */
  mov eax,ecx
  and eax,7
  cmp eax,1
  je .Lxor_xmm
  mov rdi,rdx
  mov esi,ecx
  call kru_xor_path181
  xor r8d,r8d
  cmp eax,3
  je .Lxor_zmm
  cmp eax,2
  je .Lxor_ymm
  cmp eax,1
  je .Lxor_xmm
  jmp .Lxor_tail

/* Separate instruction-family entry blocks; no speculative AVX execution.
 * All paths work with unaligned memory and contiguous disjoint arrays.
 */
.Lxor_zmm:
  lea r9,[r14-64]
.Lzmm_loop:
  cmp r8,r9
  ja .Lxor_zmm_done
  vmovdqu64 zmm0,zmmword ptr [r12+r8]
  vpxord zmm0,zmm0,zmmword ptr [r13+r8]
  vmovdqu64 zmmword ptr [r12+r8],zmm0
  add r8,64
  jmp .Lzmm_loop
.Lxor_zmm_done:
  vzeroupper
  jmp .Lxor_tail

.Lxor_ymm:
  lea r9,[r14-32]
.Lymm_loop:
  cmp r8,r9
  ja .Lxor_ymm_done
  vmovdqu ymm0,ymmword ptr [r12+r8]
  vpxor ymm0,ymm0,ymmword ptr [r13+r8]
  vmovdqu ymmword ptr [r12+r8],ymm0
  add r8,32
  jmp .Lymm_loop
.Lxor_ymm_done:
  vzeroupper
  jmp .Lxor_tail

.Lxor_xmm:
  cmp r14,16
  jb .Lxor_tail
  lea r9,[r14-16]
.Lxmm_loop:
  cmp r8,r9
  ja .Lxor_tail
  movdqu xmm0,xmmword ptr [r12+r8]
  movdqu xmm1,xmmword ptr [r13+r8]
  pxor xmm0,xmm1
  movdqu xmmword ptr [r12+r8],xmm0
  add r8,16
  jmp .Lxmm_loop

.Lxor_tail:
  cmp r8,r14
  jae .Lxor_done
.Lxor_tail_loop:
  mov al,byte ptr [r13+r8]
  xor byte ptr [r12+r8],al
  inc r8
  cmp r8,r14
  jb .Lxor_tail_loop
.Lxor_done:
  pop r15
  pop r14
  pop r13
  pop r12
  pop rbx
.Lxor_ok:
  xor eax,eax
  ret
.Lxor_scalar_fast:
  xor r8d,r8d
.Lxor_scalar_fast_loop:
  mov al,byte ptr [rsi+r8]
  xor byte ptr [rdi+r8],al
  inc r8
  cmp r8,rdx
  jb .Lxor_scalar_fast_loop
  xor eax,eax
  ret
.Lxor_bad:
  mov rax,-22
  ret
KEND kru_xor_bytes181

KFUNC kru_sum_u64_181
/* i64 sum_u64(const u64 *src, u64 count, u64 *out, u32 allowed_features)
 * Status 0/-EINVAL, wrapping modulo 2^64. No writes to out on bad input.
 * Source and out may alias because the final store follows the last read.
 */
  test rdx,rdx
  jz .Lsum_bad
  mov rax,rdx
  add rax,8
  jc .Lsum_bad
  test rsi,rsi
  jz .Lsum_zero
  test rdi,rdi
  jz .Lsum_bad
  mov rax,0x1fffffffffffffff
  cmp rsi,rax
  ja .Lsum_bad
  lea rax,[rsi*8]
  add rax,rdi
  jc .Lsum_bad
  push rbx
  push r12
  push r13
  push r14
  push r15
  mov r12,rdi            /* pointer */
  mov r13,rsi            /* element count */
  mov r14,rdx            /* out */
  mov r15d,ecx           /* policy */
  xor r8d,r8d           /* element index */
  xor ebx,ebx           /* wrapping sum */
  mov eax,ecx
  and eax,7
  test eax,eax
  jz .Lsum_scalar
  cmp r13,4
  jb .Lsum_scalar
  cmp eax,1
  je .Lsum_sse2
  lea rdi,[r13*8]
  mov esi,r15d
  call kru_xor_path181    /* shared CPU + OS feature/size chooser */
  cmp eax,3
  je .Lsum_zmm
  cmp eax,2
  je .Lsum_ymm
  cmp eax,1
  je .Lsum_sse2
  jmp .Lsum_scalar

.Lsum_zmm:
  vpxord zmm0,zmm0,zmm0
  mov r9,r13
  and r9,-8
.Lsum_zmm_loop:
  cmp r8,r9
  jae .Lsum_zmm_reduce
  vpaddq zmm0,zmm0,zmmword ptr [r12+r8*8]
  add r8,8
  jmp .Lsum_zmm_loop
.Lsum_zmm_reduce:
  sub rsp,64
  vmovdqu64 zmmword ptr [rsp],zmm0
  xor ecx,ecx
.Lsum_zmm_sum:
  add rbx,qword ptr [rsp+rcx*8]
  inc ecx
  cmp ecx,8
  jne .Lsum_zmm_sum
  add rsp,64
  vzeroupper
  jmp .Lsum_scalar

.Lsum_ymm:
  vpxor ymm0,ymm0,ymm0
  mov r9,r13
  and r9,-4
.Lsum_ymm_loop:
  cmp r8,r9
  jae .Lsum_ymm_reduce
  vpaddq ymm0,ymm0,ymmword ptr [r12+r8*8]
  add r8,4
  jmp .Lsum_ymm_loop
.Lsum_ymm_reduce:
  vextracti128 xmm1,ymm0,1
  paddq xmm0,xmm1
  movq rax,xmm0
  add rbx,rax
  psrldq xmm0,8
  movq rax,xmm0
  add rbx,rax
  vzeroupper
  jmp .Lsum_scalar

.Lsum_sse2:
  pxor xmm0,xmm0
  mov r9,r13
  and r9,-2
.Lsum_xmm_loop:
  cmp r8,r9
  jae .Lsum_xmm_reduce
  movdqu xmm1,xmmword ptr [r12+r8*8]
  paddq xmm0,xmm1
  add r8,2
  jmp .Lsum_xmm_loop
.Lsum_xmm_reduce:
  movq rax,xmm0
  add rbx,rax
  psrldq xmm0,8
  movq rax,xmm0
  add rbx,rax

.Lsum_scalar:
  cmp r8,r13
  jae .Lsum_done
.Lsum_scalar_loop:
  add rbx,qword ptr [r12+r8*8]
  inc r8
  cmp r8,r13
  jb .Lsum_scalar_loop
.Lsum_done:
  mov [r14],rbx
  pop r15
  pop r14
  pop r13
  pop r12
  pop rbx
  xor eax,eax
  ret
.Lsum_zero:
  mov qword ptr [rdx],0
  xor eax,eax
  ret
.Lsum_bad:
  mov rax,-22
  ret
KEND kru_sum_u64_181

.section .note.GNU-stack,"",@progbits
