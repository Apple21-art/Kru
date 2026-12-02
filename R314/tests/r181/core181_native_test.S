/* All-assembly integration tests; link with core181.o, no C/Python/libc. */
.intel_syntax noprefix
.global _start
.extern kru_cpu_features181
.extern kru_xor_path181
.extern kru_xor_bytes181
.section .rodata
lengths: .quad 0,1,15,31,32,33,63,64,127,255,256,257,511,1023,4096,16383,16384,16385,65535
lengths_end:
sumcounts: .quad 0,1,2,3,4,7,8,31,32,100,257,511,512,2048,4096,8192
policies: .long 0,1,2,3,4,7
msg_ok: .ascii "PASS core181 native hardware dispatch and fallback matrix\n"
.set MSG_LEN, .-msg_ok
msg_bad: .ascii "FAIL core181 native hardware dispatch\n"
.set BAD_LEN, .-msg_bad
.section .bss
.p2align 6
destbuf: .skip 65568
srcbuf: .skip 65568
sumout: .skip 8
.section .text
_start:
  and rsp,-16
  call kru_cpu_features181
  mov r15d,eax
  test eax,0xfffffff8
  jnz failed
  xor r14d,r14d          /* policy index */
.Lpolicy:
  cmp r14d,6
  jae .Lspecial
  lea rax,[rip+policies]
  mov r13d,[rax+r14*4]
  xor r12d,r12d          /* length index */
.Llength:
  cmp r12d,19
  jae .Lnext_policy
  lea rax,[rip+lengths]
  mov rbx,[rax+r12*8]    /* selected length */
  mov rdi,rbx
  mov esi,r13d
  call kru_xor_path181
  cmp eax,3
  ja failed
  cmp eax,3
  jne .Lcheck_avx2
  mov ecx,r13d
  and ecx,r15d
  test ecx,4
  jz failed
.Lcheck_avx2:
  cmp eax,2
  jne .Lcheck_sse
  mov ecx,r13d
  and ecx,r15d
  test ecx,2
  jz failed
.Lcheck_sse:
  cmp eax,1
  jne .Linit
  mov ecx,r13d
  and ecx,r15d
  test ecx,1
  jz failed
.Linit:
  xor r8,r8
  lea r9,[rip+destbuf+3]
  lea r10,[rip+srcbuf+5]
.Linit_loop:
  cmp r8,rbx
  jae .Lrun
  mov eax,r8d
  imul eax,eax,13
  xor eax,0x5a
  mov [r10+r8],al
  mov eax,r8d
  imul eax,eax,7
  xor eax,0xa3
  mov [r9+r8],al
  inc r8
  jmp .Linit_loop
.Lrun:
  lea rdi,[rip+destbuf+3]
  lea rsi,[rip+srcbuf+5]
  mov rdx,rbx
  mov ecx,r13d
  call kru_xor_bytes181
  test rax,rax
  jnz failed
  xor r8,r8
  lea r9,[rip+destbuf+3]
  lea r10,[rip+srcbuf+5]
.Lcheck_loop:
  cmp r8,rbx
  jae .Ldone_length
  mov eax,r8d
  imul eax,eax,7
  xor eax,0xa3
  mov edx,r8d
  imul edx,edx,13
  xor edx,0x5a
  xor eax,edx
  cmp byte ptr [r9+r8],al
  jne failed
  inc r8
  jmp .Lcheck_loop
.Ldone_length:
  inc r12
  jmp .Llength
.Lnext_policy:
  inc r14
  jmp .Lpolicy
.Lspecial:
  /* Zero size: null pointers are valid. */
  xor edi,edi
  xor esi,esi
  xor edx,edx
  mov ecx,7
  call kru_xor_bytes181
  test rax,rax
  jnz failed
  /* Reject null nonzero source. */
  lea rdi,[rip+destbuf]
  xor esi,esi
  mov edx,4
  mov ecx,7
  call kru_xor_bytes181
  cmp rax,-22
  jne failed
  /* Reject partially overlapping spans rather than corrupt silently. */
  lea rdi,[rip+destbuf+1]
  lea rsi,[rip+destbuf]
  mov edx,64
  mov ecx,7
  call kru_xor_bytes181
  cmp rax,-22
  jne failed
  /* Reject pointer+length overflow before reading memory. */
  mov rdi,-8
  lea rsi,[rip+srcbuf]
  mov edx,16
  mov ecx,7
  call kru_xor_bytes181
  cmp rax,-22
  jne failed
  /* Identical pointers are legal and the result is all zeros. */
  lea r8,[rip+destbuf]
  xor ecx,ecx
.Lalias_init:
  cmp ecx,4096
  jae .Lalias_run
  mov byte ptr [r8+rcx],0xa5
  inc ecx
  jmp .Lalias_init
.Lalias_run:
  lea rdi,[rip+destbuf]
  mov rsi,rdi
  mov edx,4096
  mov ecx,7
  call kru_xor_bytes181
  test rax,rax
  jnz failed
  lea r8,[rip+destbuf]
  xor ecx,ecx
.Lalias_check:
  cmp ecx,4096
  jae sum_begin
  cmp byte ptr [r8+rcx],0
  jne failed
  inc ecx
  jmp .Lalias_check
sum_begin:
  xor r13d,r13d   /* policy index */
.Lsum_policy:
  cmp r13d,6
  jae .Lsum_special
  lea rax,[rip+policies]
  mov r14d,[rax+r13*4]
  xor r12d,r12d   /* length index */
.Lsum_lengths:
  cmp r12d,16
  jae .Lsum_next_policy
  lea rax,[rip+sumcounts]
  mov rbx,[rax+r12*8]
  lea r10,[rip+srcbuf]
  xor r8,r8
  xor r15,r15
.Lsum_init:
  cmp r8,rbx
  jae .Lsum_run
  mov rax,0x9e3779b97f4a7c15
  imul rax,r8
  xor rax,0x7f4a7c15
  mov [r10+r8*8],rax
  add r15,rax
  inc r8
  jmp .Lsum_init
.Lsum_run:
  lea rdi,[rip+srcbuf]
  mov rsi,rbx
  lea rdx,[rip+sumout]
  mov ecx,r14d
  call kru_sum_u64_181
  test rax,rax
  jnz failed
  lea rax,[rip+sumout]
  cmp [rax],r15
  jne failed
  inc r12
  jmp .Lsum_lengths
.Lsum_next_policy:
  inc r13
  jmp .Lsum_policy
.Lsum_special:
  /* Correct empty sum with null input. */
  xor edi,edi
  xor esi,esi
  lea rdx,[rip+sumout]
  mov ecx,7
  call kru_sum_u64_181
  test rax,rax
  jnz failed
  lea rdx,[rip+sumout]
  cmp qword ptr [rdx],0
  jne failed
  /* Null nonempty input must reject and preserve output. */
  mov qword ptr [rdx],0x11223344
  xor edi,edi
  mov esi,16
  mov ecx,7
  call kru_sum_u64_181
  cmp rax,-22
  jne failed
  lea rdx,[rip+sumout]
  cmp qword ptr [rdx],0x11223344
  jne failed
  /* Reject count-to-bytes overflow without modifying the output. */
  lea rdi,[rip+srcbuf]
  mov rsi,-1
  mov ecx,7
  call kru_sum_u64_181
  cmp rax,-22
  jne failed
  /* Output alias is permitted, result stored only after all reads. */
  lea r8,[rip+srcbuf]
  mov qword ptr [r8],5
  mov qword ptr [r8+8],9
  mov qword ptr [r8+16],13
  mov rdi,r8
  mov esi,3
  mov rdx,r8
  mov ecx,7
  call kru_sum_u64_181
  test rax,rax
  jnz failed
  lea r8,[rip+srcbuf]
  cmp qword ptr [r8],27
  jne failed
passed:
  mov eax,1
  mov edi,1
  lea rsi,[rip+msg_ok]
  mov edx,MSG_LEN
  syscall
  mov eax,60
  xor edi,edi
  syscall
failed:
  mov eax,1
  mov edi,2
  lea rsi,[rip+msg_bad]
  mov edx,BAD_LEN
  syscall
  mov eax,60
  mov edi,1
  syscall
.section .note.GNU-stack,"",@progbits
