/* R48 optimized checked first-party Linux x86-64 multicore array kernels.
 * No libc, pthreads, compiler/runtime thread pool, malloc, or host compiler.
 * Uses clone + kernel clear_child_tid futex join, mmap/munmap. Every spawned
 * worker exits before stack unmapping; failure to spawn falls back to serial
 * completion. Array arguments must remain live and must not partially alias.
 */
.intel_syntax noprefix
.text
.equ STACK_BYTES, 65536
.equ KRU43_CLONE, 0x350f00 /* VM FS FILES SIGHAND THREAD SYSVSEM PARENT_SETTID CHILD_CLEARTID */

/* int kru_f64_add_mt(double*out,const double*a,const double*b,size_t n,unsigned threads) */
.global kru_f64_add_mt
.type kru_f64_add_mt,@function
kru_f64_add_mt:
 mov r9,r8
 mov r8,rcx
 mov rcx,rdx
 mov rdx,rsi
 mov rsi,rdi
 mov edi,1
 jmp kru_numeric43_parallel_binary
.size kru_f64_add_mt,.-kru_f64_add_mt
.global kru_f64_mul_mt
.type kru_f64_mul_mt,@function
kru_f64_mul_mt:
 mov r9,r8
 mov r8,rcx
 mov rcx,rdx
 mov rdx,rsi
 mov rsi,rdi
 mov edi,2
 jmp kru_numeric43_parallel_binary
.size kru_f64_mul_mt,.-kru_f64_mul_mt
.global kru_i32_add_mt
.type kru_i32_add_mt,@function
kru_i32_add_mt:
 mov r9,r8
 mov r8,rcx
 mov rcx,rdx
 mov rdx,rsi
 mov rsi,rdi
 mov edi,3
 jmp kru_numeric43_parallel_binary
.size kru_i32_add_mt,.-kru_i32_add_mt


/* Reductions write a scalar to *result only after ALL input reads complete.
 * Floating reductions use deterministic (slot-order) partial combination;
 * as in NumPy, addition order and final low bits may differ from sequential.
 */
.global kru_f64_sum_mt
.type kru_f64_sum_mt,@function
kru_f64_sum_mt:
 mov r9,rcx
 mov r8,rdx
 xor ecx,ecx
 mov rdx,rsi
 mov rsi,rdi
 mov edi,4
 jmp kru_numeric43_parallel_binary
.size kru_f64_sum_mt,.-kru_f64_sum_mt
.global kru_f64_dot_mt
.type kru_f64_dot_mt,@function
kru_f64_dot_mt:
 mov r9,r8
 mov r8,rcx
 mov rcx,rdx
 mov rdx,rsi
 mov rsi,rdi
 mov edi,5
 jmp kru_numeric43_parallel_binary
.size kru_f64_dot_mt,.-kru_f64_dot_mt
.global kru_i32_sum_mt
.type kru_i32_sum_mt,@function
kru_i32_sum_mt:
 mov r9,rcx
 mov r8,rdx
 xor ecx,ecx
 mov rdx,rsi
 mov rsi,rdi
 mov edi,6
 jmp kru_numeric43_parallel_binary
.size kru_i32_sum_mt,.-kru_i32_sum_mt

/* int kru_numeric43_parallel_binary(int op,void*out,const void*a,
 *                                   const void*b,size_t n,unsigned threads)
 * op: 1=f64_add, 2=f64_mul, 3=i32_add, 4=f64_sum, 5=f64_dot,
 *     6=i32_sum_wrap; threads=0 affinity-aware automatic.
 * Return: 0 successful, -1 invalid argument; resource shortages -> safe
 * single-threaded fallback (still 0). No other worker must mutate a/b/out. Partial overlaps fail closed.
 */
.global kru_numeric43_parallel_binary
.type kru_numeric43_parallel_binary,@function
kru_numeric43_parallel_binary:
 cmp edi,1
 jb .Linvalid
 cmp edi,6
 ja .Linvalid
 test r8,r8
 jz .Lsuccess_empty
 test rsi,rsi
 jz .Linvalid
 test rdx,rdx
 jz .Linvalid
 cmp edi,4
 je .Lno_b_required
 cmp edi,6
 je .Lno_b_required
 test rcx,rcx
 jz .Linvalid
.Lno_b_required:
 mov rax,-1
 cmp edi,3
 je .Lcheck_i32
 cmp edi,6
 je .Lcheck_i32
 shr rax,3
 jmp .Lcheck_n
.Lcheck_i32:
 shr rax,2
.Lcheck_n:
 cmp r8,rax
 ja .Linvalid
 /* R44: checked pointer spans and destructive-alias protection.
  * A caller still must provide accessible memory of the promised sizes,
  * but wrapped pointers and partially overlapping elementwise outputs are
  * rejected BEFORE launching workers or touching output.
  * src A always consumes n elements; src B except for unary reductions.
  */
 mov r10,r8
 cmp edi,3
 je .Lr44_scale_i32
 cmp edi,6
 je .Lr44_scale_i32
 shl r10,3
 jmp .Lr44_checked_len
.Lr44_scale_i32:
 shl r10,2
.Lr44_checked_len:
 mov r11,rdx
 add r11,r10
 jc .Linvalid
 cmp edi,4
 je .Lr44_reduction_f64
 cmp edi,6
 je .Lr44_reduction_i32
 mov r11,rcx
 add r11,r10
 jc .Linvalid
 mov r11,rsi
 add r11,r10
 jc .Linvalid
 /* For elementwise operations, exact in-place aliases are valid.
  * All other dst/input span intersections are rejected atomically.
  * Input A and input B may overlap: both are read-only. */
 cmp rsi,rdx
 je .Lr44_check_b_overlap
 mov rax,rdx
 add rax,r10
 cmp rsi,rax
 jae .Lr44_check_b_overlap
 cmp rdx,r11
 jb .Linvalid
.Lr44_check_b_overlap:
 cmp rsi,rcx
 je .Lr44_span_valid
 mov rax,rcx
 add rax,r10
 cmp rsi,rax
 jae .Lr44_span_valid
 cmp rcx,r11
 jb .Linvalid
 jmp .Lr44_span_valid
.Lr44_reduction_f64:
 mov r11,rsi
 add r11,8
 jc .Linvalid
 jmp .Lr44_span_valid
.Lr44_reduction_i32:
 mov r11,rsi
 add r11,4
 jc .Linvalid
.Lr44_span_valid:
 push rbx
 push rbp
 push r12
 push r13
 push r14
 push r15
 sub rsp,248 /* ABI alignment, stack locals and affinity set */
 mov [rsp],rsi             /* dst */
 mov [rsp+8],rdx           /* a */
 mov [rsp+16],rcx          /* b */
 mov [rsp+24],r8           /* count */
 mov [rsp+32],rdi          /* op */
 mov [rsp+40],r9           /* requested workers */
 mov qword ptr [rsp+48],0  /* mmap base */
 mov qword ptr [rsp+56],0  /* mmap len */
 /* Count available logical CPUs in the current Linux affinity mask. Unlike
  * sysconf's online CPU count, this respects cgroup/cpuset affinity masks. */
 mov eax,204       /* sched_getaffinity(0,128,mask) */
 xor edi,edi
 mov esi,128
 lea rdx,[rsp+96]
 syscall
 mov ebx,1        /* fallback when too many CPUs for 1024-bit mask */
 test rax,rax
 jle .Lgot_cpus
 xor ebx,ebx
 xor ecx,ecx
.Lcpu_byte:
 cmp rcx,rax
 jae .Lcpu_done
 movzx edx,byte ptr [rsp+96+rcx]
.Lcpu_bits:
 test edx,edx
 jz .Lnext_byte
 lea edi,[rdx-1]
 and edx,edi
 inc ebx
 jmp .Lcpu_bits
.Lnext_byte:
 inc rcx
 jmp .Lcpu_byte
.Lcpu_done:
 test ebx,ebx
 jnz .Lgot_cpus
 mov ebx,1
.Lgot_cpus:
 cmp ebx,32
 jbe .Lcpu_cap
 mov ebx,32
.Lcpu_cap:
 /* R45: affinity is not enough inside CPU-bandwidth-limited cgroups.
  * Only AUTO mode is capped by the v2 CPU time quota. Explicit thread
  * requests remain an override for profiling (still affinity-capped).
  * Do not open the cgroup file for workloads which stay serial anyway. */
 cmp qword ptr [rsp+40],0
 jne .Lr45_quota_done
 cmp qword ptr [rsp+24],262144
 jb .Lr45_quota_done
 call kru_numeric45_quota_cpus
 test eax,eax
 jz .Lr45_quota_done
 cmp eax,ebx
 jae .Lr45_quota_done
 mov ebx,eax
.Lr45_quota_done:
 mov rax,[rsp+40]
 test rax,rax
 jz .Lchosen
 cmp rax,rbx
 jae .Lchosen
 mov ebx,eax
.Lchosen:
 /* Each thread gets at least 262144 elements. Tiny tasks stay serial. */
 mov rax,[rsp+24]
 shr rax,18
 test rax,rax
 jnz .Lthreshold
 mov eax,1
.Lthreshold:
 cmp rax,rbx
 jae .Lthread_count
 mov ebx,eax
.Lthread_count:
 cmp ebx,1
 jbe .Lserial
 /* Use one contiguous mapping for private 64 KiB worker stacks/tasks.
  * The mmap region is unmapped ONLY after clear_child_tid futex joins. */
 mov eax,ebx
 dec eax
 shl rax,16
 mov [rsp+56],rax
 xor edi,edi
 mov rsi,rax
 mov edx,3
 mov r10d,34
 mov r8,-1
 xor r9d,r9d
 mov eax,9 /* mmap */
 syscall
 cmp rax,-4095
 jae .Lserial
 mov [rsp+48],rax
 mov r13,rax
 mov r14d,ebx
 dec r14d
 xor r15d,r15d
 /* Chunk size = floor(n / selected worker count), last chunk gets rem. */
 mov rax,[rsp+24]
 xor edx,edx
 div rbx
 mov [rsp+80],rax
 /* Prime dispatch in parent, never race CPUID initialization. */
 call kru_numeric42_isa
.Lspawn:
 cmp r15,r14
 jae .Lmain_work
 mov rax,r15
 shl rax,16
 lea r12,[r13+rax]
 mov dword ptr [r12],0
 mov rax,r15
 imul rax,[rsp+80]
 mov r11,rax
 cmp qword ptr [rsp+32],3
 je .Loffset_i32
 cmp qword ptr [rsp+32],6
 je .Loffset_i32
 shl rax,3
 jmp .Loffset_done
.Loffset_i32:
 shl rax,2
.Loffset_done:
 mov rcx,[rsp]
 add rcx,rax
 mov [r12+8],rcx
 mov rcx,[rsp+8]
 add rcx,rax
 mov [r12+16],rcx
 mov rcx,[rsp+16]
 add rcx,rax
 mov [r12+24],rcx
 mov rcx,[rsp+80]
 mov [r12+32],rcx
 mov qword ptr [r12+48],0 /* worker reduction partial */
 mov rcx,[rsp+32]
 mov [r12+40],rcx
 lea rsi,[r12+STACK_BYTES-16]
 mov [rsi],r12 /* child reads its task pointer directly off its stack */
 mov eax,56    /* clone(flags, child_stack, ptid, ctid, tls) */
 mov edi,KRU43_CLONE
 lea rdx,[r12] /* CLONE_PARENT_SETTID */
 mov r10,rdx   /* CLONE_CHILD_CLEARTID */
 xor r8d,r8d
 syscall
 test rax,rax
 jz .Lchild
 js .Lmain_work /* remaining partitions computed in current thread */
 inc r15
 jmp .Lspawn
.Lchild:
 mov rdi,[rsp]
 call .Lworker
 mov eax,60  /* sys_exit; must NEVER return on cloned stack */
 xor edi,edi
 syscall
 ud2
.Lmain_work:
 /* Parent finishes all unspawned partitions in one sequential call. */
 mov rax,r15
 imul rax,[rsp+80]
 mov rbp,rax
 cmp qword ptr [rsp+32],3
 je .Lmain_i32
 cmp qword ptr [rsp+32],6
 je .Lmain_i32
 shl rax,3
 jmp .Lmain_offsets
.Lmain_i32:
 shl rax,2
.Lmain_offsets:
 mov rdi,[rsp]
 add rdi,rax
 mov rsi,[rsp+8]
 add rsi,rax
 mov rdx,[rsp+16]
 add rdx,rax
 mov rcx,[rsp+24]
 sub rcx,rbp
 mov eax,dword ptr [rsp+32]
 cmp eax,1
 je .Lcall_add
 cmp eax,2
 je .Lcall_mul
 cmp eax,3
 je .Lcall_iadd
 cmp eax,4
 je .Lcall_sum
 cmp eax,5
 je .Lcall_dot
 /* i32 sum, rsi points to input in elementwise convention */
 mov rdi,rsi
 mov rsi,rcx
 call kru_i32_sum_wrap
 mov [rsp+72],eax
 jmp .Ljoin
.Lcall_iadd:
 call kru_i32_add
 jmp .Ljoin
.Lcall_sum:
 mov rdi,rsi
 mov rsi,rcx
 call kru_f64_sum
 movsd qword ptr [rsp+72],xmm0
 jmp .Ljoin
.Lcall_dot:
 mov rdi,rsi
 mov rsi,rdx
 mov rdx,rcx
 call kru_f64_dot
 movsd qword ptr [rsp+72],xmm0
 jmp .Ljoin
.Lcall_add:
 call kru_f64_add
 jmp .Ljoin
.Lcall_mul:
 call kru_f64_mul
.Ljoin:
 xor ebp,ebp
.Ljoin_next:
 cmp rbp,r15
 jae .Lfree_mapping
 mov rax,rbp
 shl rax,16
 lea r12,[r13+rax]
.Lwait_one:
 mov edx,dword ptr [r12]
 test edx,edx
 jz .Ljoined
 mov eax,202 /* futex(&child_tid, FUTEX_WAIT, observed_tid) */
 mov rdi,r12
 xor esi,esi
 xor r10d,r10d
 xor r8d,r8d
 xor r9d,r9d
 syscall
 jmp .Lwait_one /* handle EINTR and EAGAIN by rechecking tid */
.Ljoined:
 inc rbp
 jmp .Ljoin_next
/* All worker partials are now stable; fold them in logical slot order.
 * No write is made to a user's scalar output until after the joins. */
.Lfree_mapping:
 cmp qword ptr [rsp+32],4
 jb .Lrelease_map
 mov rax,[rsp+72]
 cmp qword ptr [rsp+32],6
 je .Lfold_int
 movq xmm0,rax
 xor rbp,rbp
.Lfold_f64_loop:
 cmp rbp,r15
 jae .Lfold_f64_done
 mov rdx,rbp
 shl rdx,16
 addsd xmm0,qword ptr [r13+rdx+48]
 inc rbp
 jmp .Lfold_f64_loop
.Lfold_f64_done:
 mov rdi,[rsp]
 movsd qword ptr [rdi],xmm0
 jmp .Lrelease_map
.Lfold_int:
 xor ebp,ebp
.Lfold_int_loop:
 cmp rbp,r15
 jae .Lfold_int_done
 mov rdx,rbp
 shl rdx,16
 add eax,dword ptr [r13+rdx+48]
 inc rbp
 jmp .Lfold_int_loop
.Lfold_int_done:
 mov rdi,[rsp]
 mov dword ptr [rdi],eax
.Lrelease_map:
 mov eax,11 /* munmap only after ALL workers exited */
 mov rdi,[rsp+48]
 mov rsi,[rsp+56]
 syscall
 /* This mapping was valid and owned; kernel should not fail unmapping. */
 test rax,rax
 js .Lbad_after_join
 xor eax,eax
 jmp .Lreturn
.Lserial:
 mov rdi,[rsp]
 mov rsi,[rsp+8]
 mov rdx,[rsp+16]
 mov rcx,[rsp+24]
 mov eax,dword ptr [rsp+32]
 cmp eax,1
 je .Lserial_add
 cmp eax,2
 je .Lserial_mul
 cmp eax,3
 je .Lserial_iadd
 cmp eax,4
 je .Lserial_sum
 cmp eax,5
 je .Lserial_dot
 mov rdi,rsi
 mov rsi,rcx
 call kru_i32_sum_wrap
 mov rdi,[rsp]
 mov [rdi],eax
 jmp .Lserial_done
.Lserial_iadd:
 call kru_i32_add
 jmp .Lserial_done
.Lserial_sum:
 mov rdi,rsi
 mov rsi,rcx
 call kru_f64_sum
 mov rdi,[rsp]
 movsd qword ptr [rdi],xmm0
 jmp .Lserial_done
.Lserial_dot:
 mov rdi,rsi
 mov rsi,rdx
 mov rdx,rcx
 call kru_f64_dot
 mov rdi,[rsp]
 movsd qword ptr [rdi],xmm0
 jmp .Lserial_done
.Lserial_add:
 call kru_f64_add
 jmp .Lserial_done
.Lserial_mul:
 call kru_f64_mul
.Lserial_done:
 xor eax,eax
 jmp .Lreturn
.Lbad_after_join:
 mov eax,-1
.Lreturn:
 add rsp,248
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
 ret
/* Empty arrays: reductions return identity (0); other ops are no-op. */
.Lsuccess_empty:
 cmp edi,4
 jb .Lempty_ok
 test rsi,rsi
 jz .Linvalid
 cmp edi,6
 je .Lempty_int
 mov qword ptr [rsi],0
 jmp .Lempty_ok
.Lempty_int:
 mov dword ptr [rsi],0
.Lempty_ok:
 xor eax,eax
 ret
.Linvalid:
 mov eax,-1
 ret
.size kru_numeric43_parallel_binary,.-kru_numeric43_parallel_binary

/* Worker executed on private clone stack; task is in a disjoint mapped slot.
 * Normal SysV ABI, worker never uses libc/glibc's TLS or malloc.
 */
.Lworker:
 push rbx
 mov rbx,rdi
 mov rdi,[rbx+8]
 mov rsi,[rbx+16]
 mov rdx,[rbx+24]
 mov rcx,[rbx+32]
 mov eax,dword ptr [rbx+40]
 cmp eax,1
 je .Lworker_add
 cmp eax,2
 je .Lworker_mul
 cmp eax,3
 je .Lworker_iadd
 cmp eax,4
 je .Lworker_sum
 cmp eax,5
 je .Lworker_dot
 mov rdi,rsi
 mov rsi,rcx
 call kru_i32_sum_wrap
 mov dword ptr [rbx+48],eax
 jmp .Lworker_done
.Lworker_iadd:
 call kru_i32_add
 jmp .Lworker_done
.Lworker_sum:
 mov rdi,rsi
 mov rsi,rcx
 call kru_f64_sum
 movsd qword ptr [rbx+48],xmm0
 jmp .Lworker_done
.Lworker_dot:
 mov rdi,rsi
 mov rsi,rdx
 mov rdx,rcx
 call kru_f64_dot
 movsd qword ptr [rbx+48],xmm0
 jmp .Lworker_done
.Lworker_add:
 call kru_f64_add
 jmp .Lworker_done
.Lworker_mul:
 call kru_f64_mul
.Lworker_done:
 pop rbx
 ret
/* Linux cgroup v2 cpu.max reader. Returns ceil(quota/period), zero when
 * unlimited, unavailable, malformed or too large. No libc/TLS/state/caching;
 * the call is only reached on substantial automatic-mode workloads.
 * The quota may change while a process is running. Caller intersects it
 * with sched_getaffinity and its 32-worker implementation ceiling.
 * This does not claim to support every cgroup v1 or nested mount layout.
 */
.global kru_numeric45_quota_cpus
.type kru_numeric45_quota_cpus,@function
kru_numeric45_quota_cpus:
 sub rsp,128
 mov eax,257             /* openat(AT_FDCWD, path, O_RDONLY, 0) */
 mov edi,-100
 lea rsi,[rip+.Lr45_cpu_max_path]
 xor edx,edx
 xor r10d,r10d
 syscall
 test eax,eax
 js .Lr45_quota_invalid
 mov r8d,eax             /* fd */
 xor eax,eax             /* read(fd, buf, 96) */
 mov edi,r8d
 lea rsi,[rsp]
 mov edx,96
 syscall
 mov r9,rax             /* read length, also across close syscall */
 mov eax,3               /* close(fd) */
 mov edi,r8d
 syscall
 cmp r9,3
 jl .Lr45_quota_invalid
 lea rsi,[rsp]
 lea rdi,[rsp+r9]        /* exclusive end */
 xor eax,eax
 xor ecx,ecx            /* digit count */
.Lr45_quota_first:
 cmp rsi,rdi
 jae .Lr45_quota_invalid
 movzx edx,byte ptr [rsi]
 cmp dl,'0'
 jb .Lr45_quota_space
 cmp dl,'9'
 ja .Lr45_quota_space
 imul rax,rax,10
 jo .Lr45_quota_invalid
 sub edx,'0'
 add rax,rdx
 jc .Lr45_quota_invalid
 inc ecx
 inc rsi
 jmp .Lr45_quota_first
.Lr45_quota_space:
 test ecx,ecx
 jz .Lr45_quota_invalid      /* catches 'max' unlimited */
 cmp dl,' '
 jne .Lr45_quota_invalid
 test rax,rax
 jz .Lr45_quota_invalid
 mov r8,rax              /* positive quota usec */
 inc rsi
 xor eax,eax
 xor ecx,ecx
.Lr45_quota_second:
 cmp rsi,rdi
 jae .Lr45_quota_period_done
 movzx edx,byte ptr [rsi]
 cmp dl,'0'
 jb .Lr45_quota_period_done
 cmp dl,'9'
 ja .Lr45_quota_period_done
 imul rax,rax,10
 jo .Lr45_quota_invalid
 sub edx,'0'
 add rax,rdx
 jc .Lr45_quota_invalid
 inc ecx
 inc rsi
 jmp .Lr45_quota_second
.Lr45_quota_period_done:
 test ecx,ecx
 jz .Lr45_quota_invalid
 test rax,rax
 jz .Lr45_quota_invalid
 mov rcx,rax
 mov rax,r8
 xor edx,edx
 div rcx
 test rdx,rdx
 jz .Lr45_quota_ceiled
 inc rax
.Lr45_quota_ceiled:
 cmp rax,32
 jbe .Lr45_quota_exit
 mov eax,32
 jmp .Lr45_quota_exit
.Lr45_quota_invalid:
 xor eax,eax
.Lr45_quota_exit:
 add rsp,128
 ret
.size kru_numeric45_quota_cpus,.-kru_numeric45_quota_cpus
.section .rodata
.Lr45_cpu_max_path: .asciz "/sys/fs/cgroup/cpu.max"
.text

/* R44_NUMERIC_VIEW_BEGIN: generated and frozen developer ledger */
.global kru_f64_add_broadcast2_mt
.type kru_f64_add_broadcast2_mt,@function
kru_f64_add_broadcast2_mt:
 test rdi,rdi
 jz .Lr44vadd_null
 test rsi,rsi
 jz .Lr44vadd_null
 test rdx,rdx
 jz .Lr44vadd_null
 push rbx
 push r12
 push r13
 push r14
 push r15
 sub rsp,16
 mov [rsp],rcx /* preserve requested thread count */
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 mov rbx,qword ptr [r12+16]   /* output rows */
 mov r15,qword ptr [r12+24]   /* output cols */
 test rbx,rbx
 jz .Lr44vadd_badshape
 test r15,r15
 jz .Lr44vadd_badshape
 mov rax,rbx
 mul r15
 test rdx,rdx
 jnz .Lr44vadd_badbounds
 mov r10,0x0fffffffffffffff /* PTRDIFF_MAX / 8 */
 cmp rax,r10
 ja .Lr44vadd_badbounds
 cmp rax,qword ptr [r12+8]
 ja .Lr44vadd_badbounds
 cmp qword ptr [r12+40],1
 jne .Lr44vadd_badshape
 cmp qword ptr [r12+32],r15
 jne .Lr44vadd_badshape
 cmp qword ptr [r12],0
 je .Lr44vadd_badbounds
 mov rdi,r13
 mov rsi,rbx
 mov rdx,r15
 call .Lr44vadd_validate_input
 test eax,eax
 jnz .Lr44vadd_done
 mov rdi,r14
 mov rsi,rbx
 mov rdx,r15
 call .Lr44vadd_validate_input
 test eax,eax
 jnz .Lr44vadd_done
 /* R44: validate pointer extents and output-vs-input overlap,
  * before doing even a single element store. Input views are read-only. */
 mov rdi,r12
 mov rsi,r13
 call .Lr44_check_view_overlap
 test eax,eax
 jnz .Lr44vadd_badbounds
 mov rdi,r12
 mov rsi,r14
 call .Lr44_check_view_overlap
 test eax,eax
 jnz .Lr44vadd_badbounds
 /* A singleton broadcasting in-place would feed back into later elements. */
 mov rax,qword ptr [r12]
 cmp rax,qword ptr [r13]
 jne .Lr44vadd_alias_b
 cmp qword ptr [r13+16],rbx
 jne .Lr44vadd_badbounds
 cmp qword ptr [r13+24],r15
 jne .Lr44vadd_badbounds
 cmp qword ptr [r13+32],r15
 jne .Lr44vadd_badbounds
 cmp qword ptr [r13+40],1
 jne .Lr44vadd_badbounds
.Lr44vadd_alias_b:
 cmp rax,qword ptr [r14]
 jne .Lr44vadd_start
 cmp qword ptr [r14+16],rbx
 jne .Lr44vadd_badbounds
 cmp qword ptr [r14+24],r15
 jne .Lr44vadd_badbounds
 cmp qword ptr [r14+32],r15
 jne .Lr44vadd_badbounds
 cmp qword ptr [r14+40],1
 jne .Lr44vadd_badbounds
/* Common NumPy case: dense same-shape arrays. Use packed SSE2 path. */
.Lr44vadd_start:
 /* R48: large scalar broadcast can use the same validated row workers,
  * whose serial partitions use the contiguous scalar-vector fast path. */
 cmp qword ptr [r14+16],1
 jne .Lr48add_consider_left
 cmp qword ptr [r14+24],1
 je .Lr48add_parallel_scalar
.Lr48add_consider_left:
 cmp qword ptr [r13+16],1
 jne .Lr48add_scalar_serial
 cmp qword ptr [r13+24],1
 jne .Lr48add_scalar_serial
.Lr48add_parallel_scalar:
 cmp qword ptr [rsp],1
 je .Lr48add_scalar_serial
 lea rdi,[rip+kru_f64_add_broadcast2_mt]
 mov rsi,r12
 mov rdx,r13
 mov rcx,r14
 mov r8,[rsp]
 call .Lr48_view_dispatch
 test eax,eax
 jnz .Lr44vadd_ok
.Lr48add_scalar_serial:
 cmp qword ptr [r14+16],1
 jne .Lr48add_left_scalar
 cmp qword ptr [r14+24],1
 jne .Lr48add_left_scalar
 mov r10,r13
 mov r11,r14
 jmp .Lr48add_check_dense
.Lr48add_try_left:
/* R48: flatten scalar + contiguous array into one vector walk. The full
 * view and alias guards above have already run, before any store. */
.Lr48add_left_scalar:
 cmp qword ptr [r13+16],1
 jne .Lr48add_regular
 cmp qword ptr [r13+24],1
 jne .Lr48add_regular
 mov r10,r14
 mov r11,r13
 jmp .Lr48add_check_dense
.Lr48add_check_right:
 cmp qword ptr [r14+16],1
 jne .Lr48add_regular
 cmp qword ptr [r14+24],1
 jne .Lr48add_regular
 mov r10,r13
 mov r11,r14
.Lr48add_check_dense:
 cmp qword ptr [r10+16],rbx
 jne .Lr48add_regular
 cmp qword ptr [r10+24],r15
 jne .Lr48add_regular
 cmp qword ptr [r10+32],r15
 jne .Lr48add_regular
 cmp qword ptr [r10+40],1
 jne .Lr48add_regular
 mov r12,[r12]
 mov r13,[r10]
 mov r14,[r11]
 imul r15,rbx
 call kru_numeric42_isa
 cmp eax,1
 jb .Lr48add_sse_setup
 vbroadcastsd ymm2,qword ptr [r14]
.Lr48add_avx_loop:
 cmp r15,4
 jb .Lr48add_avx_end
 vmovupd ymm0,ymmword ptr [r13]
 vaddpd ymm0,ymm0,ymm2
 vmovupd ymmword ptr [r12],ymm0
 add r12,32
 add r13,32
 sub r15,4
 jmp .Lr48add_avx_loop
.Lr48add_avx_end:
 vzeroupper
 jmp .Lr48add_sse_setup
.Lr48add_sse_setup:
 movsd xmm2,qword ptr [r14]
 unpcklpd xmm2,xmm2
.Lr48add_sse_loop:
 cmp r15,2
 jb .Lr48add_tail
 movupd xmm0,xmmword ptr [r13]
 addpd xmm0,xmm2
 movupd xmmword ptr [r12],xmm0
 add r12,16
 add r13,16
 sub r15,2
 jmp .Lr48add_sse_loop
.Lr48add_tail:
 test r15,r15
 jz .Lr44vadd_ok
 movsd xmm0,qword ptr [r13]
 addsd xmm0,qword ptr [r14]
 movsd qword ptr [r12],xmm0
 jmp .Lr44vadd_ok
.Lr48add_regular:
 cmp qword ptr [r13+16],rbx
 jne .Lr44vadd_strided
 cmp qword ptr [r14+16],rbx
 jne .Lr44vadd_strided
 cmp qword ptr [r13+24],r15
 jne .Lr44vadd_strided
 cmp qword ptr [r14+24],r15
 jne .Lr44vadd_strided
 cmp qword ptr [r13+32],r15
 jne .Lr44vadd_strided
 cmp qword ptr [r14+32],r15
 jne .Lr44vadd_strided
 cmp qword ptr [r13+40],1
 jne .Lr44vadd_strided
 cmp qword ptr [r14+40],1
 jne .Lr44vadd_strided
 mov rdi,qword ptr [r12]
 mov rsi,qword ptr [r13]
 mov rdx,qword ptr [r14]
 mov rcx,rbx
 imul rcx,r15
 mov r8,[rsp] /* worker limit, 0 = automatic */
 call kru_f64_add_mt
 test eax,eax
 jnz .Lr44vadd_badbounds
 jmp .Lr44vadd_ok
.Lr44vadd_strided:
 /* R48: validated large non-dense views can split by rows. */
 mov rdi,[rsp]
 cmp rdi,1
 je .Lr48add_skip_workers
 lea rdi,[rip+kru_f64_add_broadcast2_mt]
 mov rsi,r12
 mov rdx,r13
 mov rcx,r14
 mov r8,[rsp]
 call .Lr48_view_dispatch
 test eax,eax
 jnz .Lr44vadd_ok
.Lr48add_skip_workers:
 /* Probe once per view, never once per row. Forced SSE2 stays SSE2. */
 mov qword ptr [rsp+8],0
 cmp r15,4
 jb .Lr45add_isa_done
 call kru_numeric42_isa
 mov [rsp+8],eax
.Lr45add_isa_done:
 mov r12,qword ptr [r12]
 xor r8d,r8d
.Lr44vadd_row:
 cmp r8,rbx
 jae .Lr44vadd_ok
 mov r10,qword ptr [r13]
 cmp qword ptr [r13+16],1
 je .Lr44vadd_a_row_done
 mov rax,r8
 imul rax,qword ptr [r13+32]
 lea r10,[r10+rax*8]
.Lr44vadd_a_row_done:
 mov r11,qword ptr [r14]
 cmp qword ptr [r14+16],1
 je .Lr44vadd_b_row_done
 mov rax,r8
 imul rax,qword ptr [r14+32]
 lea r11,[r11+rax*8]
.Lr44vadd_b_row_done:
 mov rcx,qword ptr [r13+40]
 cmp qword ptr [r13+24],1
 jne .Lr44vadd_a_col_step
 xor ecx,ecx
.Lr44vadd_a_col_step:
 shl rcx,3
 mov rdi,qword ptr [r14+40]
 cmp qword ptr [r14+24],1
 jne .Lr44vadd_b_col_step
 xor edi,edi
.Lr44vadd_b_col_step:
 shl rdi,3
 /* R45: SSE2 2-element vectorization for unit/zero strides.
  * Covers dense rows and both singleton-column broadcasting directions.
  * Unaligned load/store, no temporary broadcast array. All bounds and
  * overlap checks are performed in the view preamble. */
 xor r9d,r9d
 cmp rcx,0
 je .Lr45add_a_unit
 cmp rcx,8
 jne .Lr44vadd_col
.Lr45add_a_unit:
 cmp rdi,0
 je .Lr45add_vector
 cmp rdi,8
 jne .Lr44vadd_col
.Lr45add_vector:
 cmp dword ptr [rsp+8],1
 jb .Lr45add_vector2
.Lr45add_vector4:
 lea rax,[r9+4]
 cmp rax,r15
 ja .Lr45add_end4
 test rcx,rcx
 jz .Lr45add_broadcast_a4
 vmovupd ymm0,ymmword ptr [r10]
 jmp .Lr45add_a4_done
.Lr45add_broadcast_a4:
 vbroadcastsd ymm0,qword ptr [r10]
.Lr45add_a4_done:
 test rdi,rdi
 jz .Lr45add_broadcast_b4
 vmovupd ymm1,ymmword ptr [r11]
 jmp .Lr45add_b4_done
.Lr45add_broadcast_b4:
 vbroadcastsd ymm1,qword ptr [r11]
.Lr45add_b4_done:
 vaddpd ymm0,ymm0,ymm1
 vmovupd ymmword ptr [r12],ymm0
 add r12,32
 lea r10,[r10+rcx*4]
 lea r11,[r11+rdi*4]
 add r9,4
 jmp .Lr45add_vector4
.Lr45add_end4:
 vzeroupper
.Lr45add_vector2:
 lea rax,[r9+2]
 cmp rax,r15
 ja .Lr44vadd_col
 test rcx,rcx
 jz .Lr45add_scalar_a
 movupd xmm0,xmmword ptr [r10]
 jmp .Lr45add_a_loaded
.Lr45add_scalar_a:
 movsd xmm0,qword ptr [r10]
 unpcklpd xmm0,xmm0
.Lr45add_a_loaded:
 test rdi,rdi
 jz .Lr45add_scalar_b
 movupd xmm1,xmmword ptr [r11]
 jmp .Lr45add_b_loaded
.Lr45add_scalar_b:
 movsd xmm1,qword ptr [r11]
 unpcklpd xmm1,xmm1
.Lr45add_b_loaded:
 addpd xmm0,xmm1
 movupd xmmword ptr [r12],xmm0
 add r12,16
 lea r10,[r10+rcx*2]
 lea r11,[r11+rdi*2]
 add r9,2
 jmp .Lr45add_vector
.Lr44vadd_col:
 cmp r9,r15
 jae .Lr44vadd_nextrow
 movsd xmm0,qword ptr [r10]
 addsd xmm0,qword ptr [r11]
 movsd qword ptr [r12],xmm0
 add r12,8
 add r10,rcx
 add r11,rdi
 inc r9
 jmp .Lr44vadd_col
.Lr44vadd_nextrow:
 inc r8
 jmp .Lr44vadd_row
.Lr44vadd_ok:
 xor eax,eax
 jmp .Lr44vadd_done
.Lr44vadd_badshape:
 mov eax,-1
 jmp .Lr44vadd_done
.Lr44vadd_badbounds:
 mov eax,-2
.Lr44vadd_done:
 add rsp,16
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
.Lr44vadd_null:
 mov eax,-3
 ret

/* caller-save only. rdi=view, rsi=expected rows, rdx=expected cols */
.Lr44vadd_validate_input:
 test qword ptr [rdi],-1
 jz .Lr44vadd_vi_null
 mov r8,qword ptr [rdi+16]
 mov r9,qword ptr [rdi+24]
 test r8,r8
 jz .Lr44vadd_vi_shape
 test r9,r9
 jz .Lr44vadd_vi_shape
 cmp r8,1
 je .Lr44vadd_vi_row
 cmp r8,rsi
 jne .Lr44vadd_vi_shape
.Lr44vadd_vi_row:
 cmp r9,1
 je .Lr44vadd_vi_col
 cmp r9,rdx
 jne .Lr44vadd_vi_shape
.Lr44vadd_vi_col:
 mov r10,qword ptr [rdi+32]
 mov r11,qword ptr [rdi+40]
 test r10,r10
 js .Lr44vadd_vi_bounds
 test r11,r11
 js .Lr44vadd_vi_bounds
 mov rax,r8
 dec rax
 mul r10
 test rdx,rdx
 jnz .Lr44vadd_vi_bounds
 mov rcx,rax
 mov rax,r9
 dec rax
 mul r11
 test rdx,rdx
 jnz .Lr44vadd_vi_bounds
 add rax,rcx
 jc .Lr44vadd_vi_bounds
 cmp rax,qword ptr [rdi+8]
 jae .Lr44vadd_vi_bounds
 xor eax,eax
 ret
.Lr44vadd_vi_shape:
 mov eax,-1
 ret
.Lr44vadd_vi_bounds:
 mov eax,-2
 ret
.Lr44vadd_vi_null:
 mov eax,-3
 ret
.size kru_f64_add_broadcast2_mt,.-kru_f64_add_broadcast2_mt
.global kru_f64_mul_broadcast2_mt
.type kru_f64_mul_broadcast2_mt,@function
kru_f64_mul_broadcast2_mt:
 test rdi,rdi
 jz .Lr44vmul_null
 test rsi,rsi
 jz .Lr44vmul_null
 test rdx,rdx
 jz .Lr44vmul_null
 push rbx
 push r12
 push r13
 push r14
 push r15
 sub rsp,16
 mov [rsp],rcx /* preserve requested thread count */
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 mov rbx,qword ptr [r12+16]   /* output rows */
 mov r15,qword ptr [r12+24]   /* output cols */
 test rbx,rbx
 jz .Lr44vmul_badshape
 test r15,r15
 jz .Lr44vmul_badshape
 mov rax,rbx
 mul r15
 test rdx,rdx
 jnz .Lr44vmul_badbounds
 mov r10,0x0fffffffffffffff /* PTRDIFF_MAX / 8 */
 cmp rax,r10
 ja .Lr44vmul_badbounds
 cmp rax,qword ptr [r12+8]
 ja .Lr44vmul_badbounds
 cmp qword ptr [r12+40],1
 jne .Lr44vmul_badshape
 cmp qword ptr [r12+32],r15
 jne .Lr44vmul_badshape
 cmp qword ptr [r12],0
 je .Lr44vmul_badbounds
 mov rdi,r13
 mov rsi,rbx
 mov rdx,r15
 call .Lr44vmul_validate_input
 test eax,eax
 jnz .Lr44vmul_done
 mov rdi,r14
 mov rsi,rbx
 mov rdx,r15
 call .Lr44vmul_validate_input
 test eax,eax
 jnz .Lr44vmul_done
 /* R44: validate pointer extents and output-vs-input overlap,
  * before doing even a single element store. Input views are read-only. */
 mov rdi,r12
 mov rsi,r13
 call .Lr44_check_view_overlap
 test eax,eax
 jnz .Lr44vmul_badbounds
 mov rdi,r12
 mov rsi,r14
 call .Lr44_check_view_overlap
 test eax,eax
 jnz .Lr44vmul_badbounds
 /* A singleton broadcasting in-place would feed back into later elements. */
 mov rax,qword ptr [r12]
 cmp rax,qword ptr [r13]
 jne .Lr44vmul_alias_b
 cmp qword ptr [r13+16],rbx
 jne .Lr44vmul_badbounds
 cmp qword ptr [r13+24],r15
 jne .Lr44vmul_badbounds
 cmp qword ptr [r13+32],r15
 jne .Lr44vmul_badbounds
 cmp qword ptr [r13+40],1
 jne .Lr44vmul_badbounds
.Lr44vmul_alias_b:
 cmp rax,qword ptr [r14]
 jne .Lr44vmul_start
 cmp qword ptr [r14+16],rbx
 jne .Lr44vmul_badbounds
 cmp qword ptr [r14+24],r15
 jne .Lr44vmul_badbounds
 cmp qword ptr [r14+32],r15
 jne .Lr44vmul_badbounds
 cmp qword ptr [r14+40],1
 jne .Lr44vmul_badbounds
/* Common NumPy case: dense same-shape arrays. Use packed SSE2 path. */
.Lr44vmul_start:
 /* R48: large scalar broadcast can use the same validated row workers,
  * whose serial partitions use the contiguous scalar-vector fast path. */
 cmp qword ptr [r14+16],1
 jne .Lr48mul_consider_left
 cmp qword ptr [r14+24],1
 je .Lr48mul_parallel_scalar
.Lr48mul_consider_left:
 cmp qword ptr [r13+16],1
 jne .Lr48mul_scalar_serial
 cmp qword ptr [r13+24],1
 jne .Lr48mul_scalar_serial
.Lr48mul_parallel_scalar:
 cmp qword ptr [rsp],1
 je .Lr48mul_scalar_serial
 lea rdi,[rip+kru_f64_mul_broadcast2_mt]
 mov rsi,r12
 mov rdx,r13
 mov rcx,r14
 mov r8,[rsp]
 call .Lr48_view_dispatch
 test eax,eax
 jnz .Lr44vmul_ok
.Lr48mul_scalar_serial:
 cmp qword ptr [r14+16],1
 jne .Lr48mul_left_scalar
 cmp qword ptr [r14+24],1
 jne .Lr48mul_left_scalar
 mov r10,r13
 mov r11,r14
 jmp .Lr48mul_check_dense
.Lr48mul_try_left:
/* R48: flatten scalar + contiguous array into one vector walk. The full
 * view and alias guards above have already run, before any store. */
.Lr48mul_left_scalar:
 cmp qword ptr [r13+16],1
 jne .Lr48mul_regular
 cmp qword ptr [r13+24],1
 jne .Lr48mul_regular
 mov r10,r14
 mov r11,r13
 jmp .Lr48mul_check_dense
.Lr48mul_check_right:
 cmp qword ptr [r14+16],1
 jne .Lr48mul_regular
 cmp qword ptr [r14+24],1
 jne .Lr48mul_regular
 mov r10,r13
 mov r11,r14
.Lr48mul_check_dense:
 cmp qword ptr [r10+16],rbx
 jne .Lr48mul_regular
 cmp qword ptr [r10+24],r15
 jne .Lr48mul_regular
 cmp qword ptr [r10+32],r15
 jne .Lr48mul_regular
 cmp qword ptr [r10+40],1
 jne .Lr48mul_regular
 mov r12,[r12]
 mov r13,[r10]
 mov r14,[r11]
 imul r15,rbx
 call kru_numeric42_isa
 cmp eax,1
 jb .Lr48mul_sse_setup
 vbroadcastsd ymm2,qword ptr [r14]
.Lr48mul_avx_loop:
 cmp r15,4
 jb .Lr48mul_avx_end
 vmovupd ymm0,ymmword ptr [r13]
 vmulpd ymm0,ymm0,ymm2
 vmovupd ymmword ptr [r12],ymm0
 add r12,32
 add r13,32
 sub r15,4
 jmp .Lr48mul_avx_loop
.Lr48mul_avx_end:
 vzeroupper
 jmp .Lr48mul_sse_setup
.Lr48mul_sse_setup:
 movsd xmm2,qword ptr [r14]
 unpcklpd xmm2,xmm2
.Lr48mul_sse_loop:
 cmp r15,2
 jb .Lr48mul_tail
 movupd xmm0,xmmword ptr [r13]
 mulpd xmm0,xmm2
 movupd xmmword ptr [r12],xmm0
 add r12,16
 add r13,16
 sub r15,2
 jmp .Lr48mul_sse_loop
.Lr48mul_tail:
 test r15,r15
 jz .Lr44vmul_ok
 movsd xmm0,qword ptr [r13]
 mulsd xmm0,qword ptr [r14]
 movsd qword ptr [r12],xmm0
 jmp .Lr44vmul_ok
.Lr48mul_regular:
 cmp qword ptr [r13+16],rbx
 jne .Lr44vmul_strided
 cmp qword ptr [r14+16],rbx
 jne .Lr44vmul_strided
 cmp qword ptr [r13+24],r15
 jne .Lr44vmul_strided
 cmp qword ptr [r14+24],r15
 jne .Lr44vmul_strided
 cmp qword ptr [r13+32],r15
 jne .Lr44vmul_strided
 cmp qword ptr [r14+32],r15
 jne .Lr44vmul_strided
 cmp qword ptr [r13+40],1
 jne .Lr44vmul_strided
 cmp qword ptr [r14+40],1
 jne .Lr44vmul_strided
 mov rdi,qword ptr [r12]
 mov rsi,qword ptr [r13]
 mov rdx,qword ptr [r14]
 mov rcx,rbx
 imul rcx,r15
 mov r8,[rsp] /* worker limit, 0 = automatic */
 call kru_f64_mul_mt
 test eax,eax
 jnz .Lr44vmul_badbounds
 jmp .Lr44vmul_ok
.Lr44vmul_strided:
 /* R48: validated large non-dense views can split by rows. */
 mov rdi,[rsp]
 cmp rdi,1
 je .Lr48mul_skip_workers
 lea rdi,[rip+kru_f64_mul_broadcast2_mt]
 mov rsi,r12
 mov rdx,r13
 mov rcx,r14
 mov r8,[rsp]
 call .Lr48_view_dispatch
 test eax,eax
 jnz .Lr44vmul_ok
.Lr48mul_skip_workers:
 /* Probe once per view, never once per row. Forced SSE2 stays SSE2. */
 mov qword ptr [rsp+8],0
 cmp r15,4
 jb .Lr45mul_isa_done
 call kru_numeric42_isa
 mov [rsp+8],eax
.Lr45mul_isa_done:
 mov r12,qword ptr [r12]
 xor r8d,r8d
.Lr44vmul_row:
 cmp r8,rbx
 jae .Lr44vmul_ok
 mov r10,qword ptr [r13]
 cmp qword ptr [r13+16],1
 je .Lr44vmul_a_row_done
 mov rax,r8
 imul rax,qword ptr [r13+32]
 lea r10,[r10+rax*8]
.Lr44vmul_a_row_done:
 mov r11,qword ptr [r14]
 cmp qword ptr [r14+16],1
 je .Lr44vmul_b_row_done
 mov rax,r8
 imul rax,qword ptr [r14+32]
 lea r11,[r11+rax*8]
.Lr44vmul_b_row_done:
 mov rcx,qword ptr [r13+40]
 cmp qword ptr [r13+24],1
 jne .Lr44vmul_a_col_step
 xor ecx,ecx
.Lr44vmul_a_col_step:
 shl rcx,3
 mov rdi,qword ptr [r14+40]
 cmp qword ptr [r14+24],1
 jne .Lr44vmul_b_col_step
 xor edi,edi
.Lr44vmul_b_col_step:
 shl rdi,3
 /* R45: SSE2 2-element vectorization for unit/zero strides.
  * Covers dense rows and both singleton-column broadcasting directions.
  * Unaligned load/store, no temporary broadcast array. All bounds and
  * overlap checks are performed in the view preamble. */
 xor r9d,r9d
 cmp rcx,0
 je .Lr45mul_a_unit
 cmp rcx,8
 jne .Lr44vmul_col
.Lr45mul_a_unit:
 cmp rdi,0
 je .Lr45mul_vector
 cmp rdi,8
 jne .Lr44vmul_col
.Lr45mul_vector:
 cmp dword ptr [rsp+8],1
 jb .Lr45mul_vector2
.Lr45mul_vector4:
 lea rax,[r9+4]
 cmp rax,r15
 ja .Lr45mul_end4
 test rcx,rcx
 jz .Lr45mul_broadcast_a4
 vmovupd ymm0,ymmword ptr [r10]
 jmp .Lr45mul_a4_done
.Lr45mul_broadcast_a4:
 vbroadcastsd ymm0,qword ptr [r10]
.Lr45mul_a4_done:
 test rdi,rdi
 jz .Lr45mul_broadcast_b4
 vmovupd ymm1,ymmword ptr [r11]
 jmp .Lr45mul_b4_done
.Lr45mul_broadcast_b4:
 vbroadcastsd ymm1,qword ptr [r11]
.Lr45mul_b4_done:
 vmulpd ymm0,ymm0,ymm1
 vmovupd ymmword ptr [r12],ymm0
 add r12,32
 lea r10,[r10+rcx*4]
 lea r11,[r11+rdi*4]
 add r9,4
 jmp .Lr45mul_vector4
.Lr45mul_end4:
 vzeroupper
.Lr45mul_vector2:
 lea rax,[r9+2]
 cmp rax,r15
 ja .Lr44vmul_col
 test rcx,rcx
 jz .Lr45mul_scalar_a
 movupd xmm0,xmmword ptr [r10]
 jmp .Lr45mul_a_loaded
.Lr45mul_scalar_a:
 movsd xmm0,qword ptr [r10]
 unpcklpd xmm0,xmm0
.Lr45mul_a_loaded:
 test rdi,rdi
 jz .Lr45mul_scalar_b
 movupd xmm1,xmmword ptr [r11]
 jmp .Lr45mul_b_loaded
.Lr45mul_scalar_b:
 movsd xmm1,qword ptr [r11]
 unpcklpd xmm1,xmm1
.Lr45mul_b_loaded:
 mulpd xmm0,xmm1
 movupd xmmword ptr [r12],xmm0
 add r12,16
 lea r10,[r10+rcx*2]
 lea r11,[r11+rdi*2]
 add r9,2
 jmp .Lr45mul_vector
.Lr44vmul_col:
 cmp r9,r15
 jae .Lr44vmul_nextrow
 movsd xmm0,qword ptr [r10]
 mulsd xmm0,qword ptr [r11]
 movsd qword ptr [r12],xmm0
 add r12,8
 add r10,rcx
 add r11,rdi
 inc r9
 jmp .Lr44vmul_col
.Lr44vmul_nextrow:
 inc r8
 jmp .Lr44vmul_row
.Lr44vmul_ok:
 xor eax,eax
 jmp .Lr44vmul_done
.Lr44vmul_badshape:
 mov eax,-1
 jmp .Lr44vmul_done
.Lr44vmul_badbounds:
 mov eax,-2
.Lr44vmul_done:
 add rsp,16
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
.Lr44vmul_null:
 mov eax,-3
 ret

/* caller-save only. rdi=view, rsi=expected rows, rdx=expected cols */
.Lr44vmul_validate_input:
 test qword ptr [rdi],-1
 jz .Lr44vmul_vi_null
 mov r8,qword ptr [rdi+16]
 mov r9,qword ptr [rdi+24]
 test r8,r8
 jz .Lr44vmul_vi_shape
 test r9,r9
 jz .Lr44vmul_vi_shape
 cmp r8,1
 je .Lr44vmul_vi_row
 cmp r8,rsi
 jne .Lr44vmul_vi_shape
.Lr44vmul_vi_row:
 cmp r9,1
 je .Lr44vmul_vi_col
 cmp r9,rdx
 jne .Lr44vmul_vi_shape
.Lr44vmul_vi_col:
 mov r10,qword ptr [rdi+32]
 mov r11,qword ptr [rdi+40]
 test r10,r10
 js .Lr44vmul_vi_bounds
 test r11,r11
 js .Lr44vmul_vi_bounds
 mov rax,r8
 dec rax
 mul r10
 test rdx,rdx
 jnz .Lr44vmul_vi_bounds
 mov rcx,rax
 mov rax,r9
 dec rax
 mul r11
 test rdx,rdx
 jnz .Lr44vmul_vi_bounds
 add rax,rcx
 jc .Lr44vmul_vi_bounds
 cmp rax,qword ptr [rdi+8]
 jae .Lr44vmul_vi_bounds
 xor eax,eax
 ret
.Lr44vmul_vi_shape:
 mov eax,-1
 ret
.Lr44vmul_vi_bounds:
 mov eax,-2
 ret
.Lr44vmul_vi_null:
 mov eax,-3
 ret
.size kru_f64_mul_broadcast2_mt,.-kru_f64_mul_broadcast2_mt

/* int check_view_overlap(KruF64View2 *dst, KruF64View2 *input).
 * Descriptors have already passed R42 shape/stride/capacity checks.
 * Conservative interval validation: a sparse view may be rejected if its
 * covering address interval overlaps output even when logical elements do not.
 * The pointer/offset arithmetic is checked against 64-bit wraparound.
 */
.Lr44_check_view_overlap:
 mov r8,[rdi]                   /* dst pointer */
 mov r9,[rdi+16]                /* dst rows */
 imul r9,[rdi+24]               /* validated rows*cols */
 shl r9,3
 mov r10,r8                    /* dst end exclusive */
 add r10,r9
 jc .Lr44_overlap_bad
 mov r11,[rsi]                  /* input start */
 mov rax,[rsi+16]
 dec rax
 mul qword ptr [rsi+32]
 test rdx,rdx
 jnz .Lr44_overlap_bad
 mov rcx,rax
 mov rax,[rsi+24]
 dec rax
 mul qword ptr [rsi+40]
 test rdx,rdx
 jnz .Lr44_overlap_bad
 add rcx,rax
 jc .Lr44_overlap_bad
 inc rcx
 jz .Lr44_overlap_bad
 mov rax,0x1fffffffffffffff
 cmp rcx,rax
 ja .Lr44_overlap_bad
 shl rcx,3
 mov rax,r11
 add rax,rcx
 jc .Lr44_overlap_bad
 /* Exact in-place output allowed ONLY for identically dense layouts. */
 cmp r8,r11
 je .Lr44_overlap_exact
 cmp r8,rax
 jae .Lr44_overlap_ok
 cmp r11,r10
 jb .Lr44_overlap_bad
 jmp .Lr44_overlap_ok
.Lr44_overlap_exact:
 mov rcx,[rsi+16]
 cmp rcx,[rdi+16]
 jne .Lr44_overlap_bad
 mov rcx,[rsi+24]
 cmp rcx,[rdi+24]
 jne .Lr44_overlap_bad
 cmp qword ptr [rsi+40],1
 jne .Lr44_overlap_bad
 cmp rcx,[rsi+32]
 jne .Lr44_overlap_bad
.Lr44_overlap_ok:
 xor eax,eax
 ret
.Lr44_overlap_bad:
 mov eax,-1
 ret

/* R44_NUMERIC_VIEW_END */
.section .note.GNU-stack,"",@progbits

.text
/* R48 row-chunk multicore dispatcher for previously validated 2D views.
 * Contract: callers validate shape, capacity, pointer arithmetic and aliasing
 * before entering. Return 1 when work completed, 0 to take serial fallback.
 * Each clone receives a private 64KiB stack + three adjusted view records.
 * No libc/TLS allocation, and all clear_child_tid futex joins precede munmap.
 * Scratch layout [rsp]: fn/out/a/b/request, mapping, partition data,
 * affinity set at +96, parent task at +224. */
.Lr48_view_dispatch:
 push rbx
 push rbp
 push r12
 push r13
 push r14
 push r15
 sub rsp,456
 mov [rsp],rdi
 mov [rsp+8],rsi
 mov [rsp+16],rdx
 mov [rsp+24],rcx
 mov [rsp+32],r8
 mov r12,[rsi+16]          /* rows */
 mov r13,[rsi+24]          /* cols */
 cmp r12,8
 jb .L48pv_fallback
 mov rax,r12
 imul rax,r13               /* guaranteed bounded by caller */
 cmp qword ptr [rsp+32],0
 jne .L48pv_explicit
 cmp rax,4194304            /* auto requires >=32MiB of output */
 jb .L48pv_fallback
 jmp .L48pv_affinity
.L48pv_explicit:
 cmp qword ptr [rsp+32],1
 jbe .L48pv_fallback
 cmp rax,131072             /* explicit request: >=1MiB */
 jb .L48pv_fallback
.L48pv_affinity:
 mov eax,204
 xor edi,edi
 mov esi,128
 lea rdx,[rsp+96]
 syscall
 mov ebx,1
 test rax,rax
 jle .L48pv_have_cpus
 xor ebx,ebx
 xor ecx,ecx
.L48pv_cpu_byte:
 cmp rcx,rax
 jae .L48pv_cpu_done
 movzx edx,byte ptr [rsp+96+rcx]
.L48pv_cpu_bits:
 test edx,edx
 jz .L48pv_next_byte
 lea edi,[rdx-1]
 and edx,edi
 inc ebx
 jmp .L48pv_cpu_bits
.L48pv_next_byte:
 inc rcx
 jmp .L48pv_cpu_byte
.L48pv_cpu_done:
 test ebx,ebx
 jnz .L48pv_have_cpus
 mov ebx,1
.L48pv_have_cpus:
 cmp ebx,32
 jbe .L48pv_cpu_cap
 mov ebx,32
.L48pv_cpu_cap:
 cmp qword ptr [rsp+32],0
 jne .L48pv_requested
 call kru_numeric45_quota_cpus
 test eax,eax
 jz .L48pv_requested
 cmp eax,ebx
 jae .L48pv_requested
 mov ebx,eax
.L48pv_requested:
 mov rax,[rsp+32]
 test rax,rax
 jz .L48pv_chunk_cap
 cmp rax,rbx
 jae .L48pv_chunk_cap
 mov ebx,eax
.L48pv_chunk_cap:
 /* Cap serial chunks to >=8MiB output for auto; row cuts exact. */
 cmp qword ptr [rsp+32],0
 jne .L48pv_rows_cap
 mov rax,r12
 imul rax,r13
 shr rax,20                /* each worker gets >=8MiB */
 cmp rax,rbx
 jae .L48pv_rows_cap
 mov ebx,eax
.L48pv_rows_cap:
 cmp r12,rbx
 jae .L48pv_selected
 mov ebx,r12d
.L48pv_selected:
 cmp ebx,1
 jbe .L48pv_fallback
 mov r14d,ebx
 dec r14d
 mov rax,r14
 shl rax,16
 mov [rsp+64],rax          /* mmap bytes */
 xor edi,edi
 mov rsi,rax
 mov edx,3
 mov r10d,34
 mov r8,-1
 xor r9d,r9d
 mov eax,9
 syscall
 cmp rax,-4095
 jae .L48pv_fallback
 mov [rsp+56],rax
 mov r13,rax                /* mmap base */
 xor edx,edx
 mov rax,r12
 div rbx
 mov rbp,rax               /* rows per worker */
 /* Initialize CPU dispatch in parent before cloned workers share cache. */
 call kru_numeric42_isa
 xor r15d,r15d             /* spawned */
.L48pv_spawn:
 cmp r15,r14
 jae .L48pv_parent
 mov rax,r15
 shl rax,16
 lea rbx,[r13+rax]        /* per-worker task base */
 mov dword ptr [rbx],0
 mov rax,[rsp]
 mov [rbx+8],rax           /* function pointer */
 mov rdi,rbx
 mov rsi,[rsp+8]
 mov rdx,[rsp+16]
 mov rcx,[rsp+24]
 mov r8,r15
 imul r8,rbp              /* starting output row */
 mov r9,rbp               /* rows assigned */
 call .L48pv_make_views
 lea rsi,[rbx+65520]
 mov [rsi],rbx
 mov eax,56
 mov edi,KRU43_CLONE
 mov rdx,rbx
 mov r10,rbx
 xor r8d,r8d
 syscall
 test rax,rax
 jz .L48pv_child
 js .L48pv_parent          /* safe: parent computes unscheduled tail */
 inc r15
 jmp .L48pv_spawn
.L48pv_child:
 mov rdi,[rsp]            /* clone-installed stack holds task pointer */
 call .L48pv_worker
 mov eax,60
 xor edi,edi
 syscall
 ud2
.L48pv_parent:
 /* Prepare parent descriptor for every not-spawned partition. */
 lea rbx,[rsp+224]
 mov rax,[rsp]
 mov [rbx+8],rax
 mov rdi,rbx
 mov rsi,[rsp+8]
 mov rdx,[rsp+16]
 mov rcx,[rsp+24]
 mov r8,r15
 imul r8,rbp
 mov r9,r12
 sub r9,r8               /* parent finishes remainder and failed clones */
 call .L48pv_make_views
 mov rdi,rbx
 call .L48pv_worker
 mov [rsp+72],eax
 xor ebx,ebx
.L48pv_join:
 cmp rbx,r15
 jae .L48pv_release
 mov rax,rbx
 shl rax,16
 lea r12,[r13+rax]
.L48pv_wait:
 mov edx,dword ptr [r12]
 test edx,edx
 jz .L48pv_joined
 mov eax,202
 mov rdi,r12
 xor esi,esi
 xor r10d,r10d
 xor r8d,r8d
 xor r9d,r9d
 syscall
 jmp .L48pv_wait
.L48pv_joined:
 mov eax,[r12+160]
 or dword ptr [rsp+72],eax
 inc rbx
 jmp .L48pv_join
.L48pv_release:
 mov eax,11
 mov rdi,[rsp+56]
 mov rsi,[rsp+64]
 syscall
 /* All views were fully validated before launch. A nonzero worker result
  * or munmap error is a hard programmer/runtime failure; trap instead of
  * silently running serial and writing the output twice. */
 test eax,eax
 jnz .L48pv_trap
 cmp dword ptr [rsp+72],0
 jne .L48pv_trap
 mov eax,1
 jmp .L48pv_done
.L48pv_trap:
 ud2
.L48pv_fallback:
 xor eax,eax
.L48pv_done:
 add rsp,456
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
 ret


/* A task is 168 bytes: tid(0), function(8), views(16,64,112), result(160).
 * rdi=task, rsi=output, rdx=a, rcx=b, r8=startrow, r9=chunkrows. */
.L48pv_make_views:
 push rbx
 push r12
 push r13
 push r14
 push r15
 mov r12,rdi
 mov r13,r8
 mov r14,r9
 mov rbx,rdx
 mov r15,rcx
 lea rdi,[r12+16]
 mov ecx,6
 rep movsq
 mov rsi,rbx
 mov ecx,6
 rep movsq
 mov rsi,r15
 mov ecx,6
 rep movsq
 /* Output always dense: position view at start row and shorten capacity. */
 mov rax,r13
 imul rax,qword ptr [r12+40]
 mov r10,rax
 shl rax,3
 add qword ptr [r12+16],rax
 sub qword ptr [r12+24],r10
 mov [r12+32],r14
 /* Inputs with a singleton row repeat their first row for every task;
  * other inputs advance their base and reduce remaining capacity. */
 cmp qword ptr [r12+80],1
 je .L48pv_view_a_ready
 mov rax,r13
 imul rax,qword ptr [r12+96]
 mov r10,rax
 shl rax,3
 add qword ptr [r12+64],rax
 sub qword ptr [r12+72],r10
 mov [r12+80],r14
.L48pv_view_a_ready:
 cmp qword ptr [r12+128],1
 je .L48pv_views_ready
 mov rax,r13
 imul rax,qword ptr [r12+144]
 mov r10,rax
 shl rax,3
 add qword ptr [r12+112],rax
 sub qword ptr [r12+120],r10
 mov [r12+128],r14
.L48pv_views_ready:
 mov dword ptr [r12+160],0
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret

/* Child and parent execute the same validated partition. */
.L48pv_worker:
 push rbx
 mov rbx,rdi
 lea rdi,[rbx+16]
 lea rsi,[rbx+64]
 lea rdx,[rbx+112]
 mov ecx,1                 /* no nested worker launches */
 call qword ptr [rbx+8]
 mov [rbx+160],eax
 pop rbx
 ret

.section .note.GNU-stack,"",@progbits
