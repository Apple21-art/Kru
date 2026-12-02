/* Kru R172 freestanding checked memory, arena, slice and positional file core.
 * Linux x86-64 SysV ABI. Every symbol lives in its own ELF text section.
 * No libc, heap-manager dependencies, LLVM, C, global mutable state or SIMD.
 * Status: 0, otherwise negative Linux errno. Existing caller buffers and
 * outputs are unchanged on rejected arguments, except documented partial I/O.
 * Invalid *mapped* addresses cannot be detected without dereferencing.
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

KFUNC kru_mem_map172
/* (u64 bytes, void **out): anonymous RW mapping, zero-filled. */
 test rsi,rsi
 jz .Lmap_bad
 cmp rsi,-8
 ja .Lmap_bad
 test rdi,rdi
 jz .Lmap_bad
 push r12
 mov r12,rsi
 mov rsi,rdi
 xor edi,edi
 mov edx,3
 mov r10d,0x22
 mov r8,-1
 xor r9d,r9d
 mov eax,9
 syscall
 cmp rax,-4095
 jae .Lmap_return
 mov [r12],rax
 xor eax,eax
.Lmap_return:
 pop r12
 ret
.Lmap_bad:
 mov rax,-22
 ret
KEND kru_mem_map172

KFUNC kru_mem_unmap172
/* (void *ptr, u64 bytes) */
 test rdi,rdi
 jz .Lunmap_bad
 test rsi,rsi
 jz .Lunmap_bad
 test rdi,4095
 jnz .Lunmap_bad
 mov rax,rdi
 add rax,rsi
 jc .Lunmap_bad
 mov eax,11
 syscall
 ret
.Lunmap_bad:
 mov rax,-22
 ret
KEND kru_mem_unmap172

KFUNC kru_mem_protect172
/* (void *ptr, u64 bytes, u32 Linux PROT_*): never make RWX pages. */
 test rdi,rdi
 jz .Lprotect_bad
 test rsi,rsi
 jz .Lprotect_bad
 test rdi,4095
 jnz .Lprotect_bad
 cmp edx,7
 ja .Lprotect_bad
 mov eax,edx
 and eax,6
 cmp eax,6
 je .Lprotect_bad
 mov rax,rdi
 add rax,rsi
 jc .Lprotect_bad
 mov eax,10
 syscall
 ret
.Lprotect_bad:
 mov rax,-22
 ret
KEND kru_mem_protect172

KFUNC kru_arena_init172
/* (Arena* arena, u64 bytes): Arena={void *base,u64 capacity,u64 used} */
 test rdi,rdi
 jz .Lai_bad
 cmp rdi,-24
 ja .Lai_bad
 test rsi,rsi
 jz .Lai_bad
 push rbx
 sub rsp,16
 mov rbx,rdi
 mov [rsp+8],rsi /* capacity survives syscall wrapper */
 mov rdi,rsi
 mov rsi,rsp
 call kru_mem_map172
 test rax,rax
 jnz .Lai_ret
 mov rdx,[rsp]
 mov [rbx],rdx
 mov rdx,[rsp+8]
 mov [rbx+8],rdx
 mov qword ptr [rbx+16],0
.Lai_ret:
 add rsp,16
 pop rbx
 ret
.Lai_bad:
 mov rax,-22
 ret
KEND kru_arena_init172

KFUNC kru_arena_take172
/* (Arena*,u64 bytes,u64 align, void**out): no allocation syscall. */
 test rdi,rdi
 jz .Lat_bad
 cmp rdi,-24
 ja .Lat_bad
 test rcx,rcx
 jz .Lat_bad
 cmp rcx,-8
 ja .Lat_bad
 /* Reject output overlapping arena metadata. */
 lea rax,[rdi+24]
 cmp rcx,rax
 jae .Lat_no_alias
 lea rax,[rcx+8]
 cmp rax,rdi
 ja .Lat_bad
.Lat_no_alias:
 test rdx,rdx
 jz .Lat_bad
 cmp rdx,4096
 ja .Lat_bad
 lea rax,[rdx-1]
 test rdx,rax
 jnz .Lat_bad
 mov r8,[rdi]
 test r8,r8
 jz .Lat_bad
 mov r9,[rdi+8]
 mov r10,[rdi+16]
 cmp r10,r9
 ja .Lat_bad
 mov r11,r8
 add r11,r9
 jc .Lat_bad
 mov rax,r8
 add rax,r10
 jc .Lat_bad
 lea rdx,[rdx-1]
 add rax,rdx
 jc .Lat_bad
 not rdx
 and rax,rdx
 cmp rax,r8
 jb .Lat_bad
 mov rdx,rax
 sub rdx,r8
 cmp rdx,r9
 ja .Lat_range
 add rdx,rsi
 jc .Lat_range
 cmp rdx,r9
 ja .Lat_range
 mov [rcx],rax
 mov [rdi+16],rdx
 xor eax,eax
 ret
.Lat_range:
 mov rax,-34
 ret
.Lat_bad:
 mov rax,-22
 ret
KEND kru_arena_take172

KFUNC kru_arena_reset172
/* Reset does not erase existing bytes; caller owns lifetime and secrecy. */
 test rdi,rdi
 jz .Lar_bad
 cmp rdi,-24
 ja .Lar_bad
 cmp qword ptr [rdi],0
 je .Lar_bad
 mov rax,[rdi+16]
 cmp rax,[rdi+8]
 ja .Lar_bad
 mov qword ptr [rdi+16],0
 xor eax,eax
 ret
.Lar_bad:
 mov rax,-22
 ret
KEND kru_arena_reset172

KFUNC kru_arena_drop172
/* unmap and clear all arena metadata only on successful release. */
 test rdi,rdi
 jz .Lad_bad
 cmp rdi,-24
 ja .Lad_bad
 mov rax,[rdi]
 test rax,rax
 jz .Lad_bad
 mov rcx,[rdi+8]
 test rcx,rcx
 jz .Lad_bad
 mov rdx,[rdi+16]
 cmp rdx,rcx
 ja .Lad_bad
 push rbx
 mov rbx,rdi
 mov rdi,rax
 mov rsi,rcx
 call kru_mem_unmap172
 test rax,rax
 jnz .Lad_ret
 mov qword ptr [rbx],0
 mov qword ptr [rbx+8],0
 mov qword ptr [rbx+16],0
.Lad_ret:
 pop rbx
 ret
.Lad_bad:
 mov rax,-22
 ret
KEND kru_arena_drop172

KFUNC kru_slice172
/* (void*base,u64 len,u64 offset,u64 count,void**out) */
 test r8,r8
 jz .Lsl_bad
 cmp r8,-8
 ja .Lsl_bad
 cmp rdx,rsi
 ja .Lsl_range
 mov rax,rsi
 sub rax,rdx
 cmp rcx,rax
 ja .Lsl_range
 test rsi,rsi
 jz .Lsl_zero
 test rdi,rdi
 jz .Lsl_bad
 mov rax,rdi
 add rax,rsi
 jc .Lsl_bad
.Lsl_zero:
 lea rax,[rdi+rdx]
 mov [r8],rax
 xor eax,eax
 ret
.Lsl_range:
 mov rax,-34
 ret
.Lsl_bad:
 mov rax,-22
 ret
KEND kru_slice172

KFUNC kru_u8_load172
/* (const u8* base,u64 len,u64 index,u32* result) */
 test rcx,rcx
 jz .Lu8l_bad
 cmp rcx,-4
 ja .Lu8l_bad
 cmp rdx,rsi
 jae .Lu8l_range
 test rdi,rdi
 jz .Lu8l_bad
 mov rax,rdi
 add rax,rsi
 jc .Lu8l_bad
 movzx eax,byte ptr [rdi+rdx]
 mov [rcx],eax
 xor eax,eax
 ret
.Lu8l_range:
 mov rax,-34
 ret
.Lu8l_bad:
 mov rax,-22
 ret
KEND kru_u8_load172

KFUNC kru_u8_store172
/* (u8* base,u64 len,u64 index,u32 value) */
 cmp ecx,255
 ja .Lu8s_range
 cmp rdx,rsi
 jae .Lu8s_range
 test rdi,rdi
 jz .Lu8s_bad
 mov rax,rdi
 add rax,rsi
 jc .Lu8s_bad
 mov [rdi+rdx],cl
 xor eax,eax
 ret
.Lu8s_range:
 mov rax,-34
 ret
.Lu8s_bad:
 mov rax,-22
 ret
KEND kru_u8_store172

KFUNC kru_le64_load172
/* (const u8*base,u64 len,u64 offset,u64*result) */
 test rcx,rcx
 jz .Ll64_bad
 cmp rcx,-8
 ja .Ll64_bad
 cmp rdx,rsi
 ja .Ll64_range
 mov rax,rsi
 sub rax,rdx
 cmp rax,8
 jb .Ll64_range
 test rdi,rdi
 jz .Ll64_bad
 mov rax,rdi
 add rax,rsi
 jc .Ll64_bad
 mov rax,[rdi+rdx] /* x86-64 is little-endian, unaligned access valid */
 mov [rcx],rax
 xor eax,eax
 ret
.Ll64_range:
 mov rax,-34
 ret
.Ll64_bad:
 mov rax,-22
 ret
KEND kru_le64_load172

KFUNC kru_le64_store172
/* (u8*base,u64 len,u64 offset,u64 value) */
 cmp rdx,rsi
 ja .Ls64_range
 mov rax,rsi
 sub rax,rdx
 cmp rax,8
 jb .Ls64_range
 test rdi,rdi
 jz .Ls64_bad
 mov rax,rdi
 add rax,rsi
 jc .Ls64_bad
 mov [rdi+rdx],rcx
 xor eax,eax
 ret
.Ls64_range:
 mov rax,-34
 ret
.Ls64_bad:
 mov rax,-22
 ret
KEND kru_le64_store172

KFUNC kru_file_open172
/* (const char*path,u32 flags,u32 mode,int*out_fd), openat CWD. */
 test rdi,rdi
 jz .Lfo_bad
 test rcx,rcx
 jz .Lfo_bad
 cmp rcx,-4
 ja .Lfo_bad
 push r12
 mov r12,rcx
 mov r10d,edx
 mov edx,esi
 mov rsi,rdi
 mov rdi,-100 /* AT_FDCWD */
 mov eax,257
 syscall
 cmp rax,-4095
 jae .Lfo_ret
 mov dword ptr [r12],eax
 xor eax,eax
.Lfo_ret:
 pop r12
 ret
.Lfo_bad:
 mov rax,-22
 ret
KEND kru_file_open172

KFUNC kru_file_close172
/* (int fd): EINTR is returned, never retried (fd reuse ambiguity). */
 test edi,edi
 js .Lfc_bad
 mov eax,3
 syscall
 ret
.Lfc_bad:
 mov rax,-9
 ret
KEND kru_file_close172

KFUNC kru_file_pread172
/* (int fd,void*buf,u64 len,u64 offset,u64*out_read): one read, EINTR retry. */
 test edi,edi
 js .Lfr_badfd
 test r8,r8
 jz .Lfr_bad
 cmp r8,-8
 ja .Lfr_bad
 test rcx,rcx
 js .Lfr_bad
 test rdx,rdx
 jz .Lfr_zero
 test rsi,rsi
 jz .Lfr_bad
 mov rax,rsi
 add rax,rdx
 jc .Lfr_bad
 push r12
 mov r12,r8
 mov r10,rcx
 cmp rdx,0x7ffff000
 jbe .Lfr_call
 mov edx,0x7ffff000
.Lfr_call:
 mov eax,17
 syscall
 cmp rax,-4
 je .Lfr_call
 test rax,rax
 js .Lfr_ret
 mov [r12],rax
 xor eax,eax
.Lfr_ret:
 pop r12
 ret
.Lfr_zero:
 mov qword ptr [r8],0
 xor eax,eax
 ret
.Lfr_badfd:
 mov rax,-9
 ret
.Lfr_bad:
 mov rax,-22
 ret
KEND kru_file_pread172

KFUNC kru_file_pwrite_all172
/* (int fd,const void*buf,u64 len,u64 offset,u64*out_written).
 * On failure, committed prefix count is reported in *out_written. */
 test edi,edi
 js .Lfw_badfd
 test r8,r8
 jz .Lfw_bad
 cmp r8,-8
 ja .Lfw_bad
 test rcx,rcx
 js .Lfw_bad
 test rdx,rdx
 jz .Lfw_empty
 test rsi,rsi
 jz .Lfw_bad
 mov rax,rsi
 add rax,rdx
 jc .Lfw_bad
 push rbx
 push r12
 push r13
 push r14
 push r15
 mov r12d,edi
 mov r13,rsi
 mov r14,rdx
 mov r15,rcx
 mov rbx,r8
 mov qword ptr [rbx],0
.Lfw_loop:
 mov edx,0x7ffff000
 cmp r14,rdx
 cmovb rdx,r14
 mov r10,r15
 mov rsi,r13
 mov edi,r12d
 mov eax,18
 syscall
 cmp rax,-4
 je .Lfw_loop
 test rax,rax
 js .Lfw_done
 jz .Lfw_eio
 add qword ptr [rbx],rax
 sub r14,rax
 jz .Lfw_good
 add r13,rax
 add r15,rax
 js .Lfw_overflow
 jmp .Lfw_loop
.Lfw_eio:
 mov rax,-5
 jmp .Lfw_done
.Lfw_overflow:
 mov rax,-75
 jmp .Lfw_done
.Lfw_good:
 xor eax,eax
.Lfw_done:
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
.Lfw_empty:
 mov qword ptr [r8],0
 xor eax,eax
 ret
.Lfw_badfd:
 mov rax,-9
 ret
.Lfw_bad:
 mov rax,-22
 ret
KEND kru_file_pwrite_all172

KFUNC kru_clock_mono_ns172
/* (u64 *ns): monotonic nanoseconds since unspecified origin. */
 test rdi,rdi
 jz .Lclk_bad
 cmp rdi,-8
 ja .Lclk_bad
 push r12
 sub rsp,16
 mov r12,rdi
 mov edi,1 /* CLOCK_MONOTONIC */
 mov rsi,rsp
 mov eax,228
 syscall
 test rax,rax
 js .Lclk_ret
 mov rax,[rsp]
 mov rdx,1000000000
 mul rdx
 test rdx,rdx
 jnz .Lclk_overflow
 add rax,[rsp+8]
 jc .Lclk_overflow
 mov [r12],rax
 xor eax,eax
 jmp .Lclk_ret
.Lclk_overflow:
 mov rax,-75
.Lclk_ret:
 add rsp,16
 pop r12
 ret
.Lclk_bad:
 mov rax,-22
 ret
KEND kru_clock_mono_ns172


/* All narrow reads sign- or zero-extend into a full 32-bit output slot.
 * Stores refuse out-of-range values rather than silently truncating. */
.macro NARROW_LOAD name, width, signed, nbytes
KFUNC \name
 test rcx,rcx
 jz .Llbad\@
 cmp rcx,-4
 ja .Llbad\@
 cmp rdx,rsi
 ja .Llrange\@
 mov rax,rsi
 sub rax,rdx
 cmp rax,\nbytes
 jb .Llrange\@
 test rdi,rdi
 jz .Llbad\@
 mov rax,rdi
 add rax,rsi
 jc .Llbad\@
 .if \signed
 movsx eax,\width ptr [rdi+rdx]
 .else
 movzx eax,\width ptr [rdi+rdx]
 .endif
 mov [rcx],eax
 xor eax,eax
 ret
.Llrange\@:
 mov rax,-34
 ret
.Llbad\@:
 mov rax,-22
 ret
KEND \name
.endm

.macro NARROW_STORE name, width, nbytes, low, high, reg
KFUNC \name
 cmp ecx,\low
 jl .Lsrange\@
 cmp ecx,\high
 jg .Lsrange\@
 cmp rdx,rsi
 ja .Lsrange\@
 mov rax,rsi
 sub rax,rdx
 cmp rax,\nbytes
 jb .Lsrange\@
 test rdi,rdi
 jz .Lsbad\@
 mov rax,rdi
 add rax,rsi
 jc .Lsbad\@
 mov [rdi+rdx],\reg
 xor eax,eax
 ret
.Lsrange\@:
 mov rax,-34
 ret
.Lsbad\@:
 mov rax,-22
 ret
KEND \name
.endm

NARROW_LOAD kru_i8_load172, byte, 1, 1
NARROW_LOAD kru_i16_load172, word, 1, 2
NARROW_LOAD kru_u16_load172, word, 0, 2
NARROW_STORE kru_i8_store172, byte, 1, -128, 127, cl
NARROW_STORE kru_i16_store172, word, 2, -32768, 32767, cx
NARROW_STORE kru_u16_store172, word, 2, 0, 65535, cx

KFUNC kru_u32_load172
/* (const u8 *base,u64 len,u64 index,u32*out) */
 test rcx,rcx
 jz .Lu32l_bad
 cmp rcx,-4
 ja .Lu32l_bad
 cmp rdx,rsi
 ja .Lu32l_range
 mov rax,rsi
 sub rax,rdx
 cmp rax,4
 jb .Lu32l_range
 test rdi,rdi
 jz .Lu32l_bad
 mov rax,rdi
 add rax,rsi
 jc .Lu32l_bad
 mov eax,[rdi+rdx]
 mov [rcx],eax
 xor eax,eax
 ret
.Lu32l_range:
 mov rax,-34
 ret
.Lu32l_bad:
 mov rax,-22
 ret
KEND kru_u32_load172

KFUNC kru_u32_store172
/* (u8 *base,u64 len,u64 index,u32 value) */
 cmp rdx,rsi
 ja .Lu32s_range
 mov rax,rsi
 sub rax,rdx
 cmp rax,4
 jb .Lu32s_range
 test rdi,rdi
 jz .Lu32s_bad
 mov rax,rdi
 add rax,rsi
 jc .Lu32s_bad
 mov [rdi+rdx],ecx
 xor eax,eax
 ret
.Lu32s_range:
 mov rax,-34
 ret
.Lu32s_bad:
 mov rax,-22
 ret
KEND kru_u32_store172

.section .note.GNU-stack,"",@progbits
