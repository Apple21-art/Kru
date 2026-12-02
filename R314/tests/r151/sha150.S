/* Kru first-party scalar SHA-256, authored from NIST FIPS 180-4 §§4–6.
 * Private streaming API, SysV x86-64. No syscalls, heap, SIMD or SHA extensions.
 * Context (112 bytes): state[8] u32, total_bytes u64, used u64, block[64].
 * Caller supplies a valid initialized context and accessible input/output.
 * update rejects a byte count above 2^61-1 without changing the context.
 * final consumes the context; call init before starting another message.
 */
.intel_syntax noprefix
.text
.global kru_sha256_init
.global kru_sha256_update
.global kru_sha256_final
kru_sha256_init: /* rdi=context */
    lea rsi,[rip+.Lsha256_initial]
    mov ecx,4
    rep movsq
    mov qword ptr [rdi],0         /* context+32: total byte count */
    mov qword ptr [rdi+8],0       /* context+40: pending byte count */
    ret

kru_sha256_update: /* rdi=context, rsi=bytes, rdx=len -> eax success */
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov rbx,rdi
    mov r12,rsi
    mov r13,rdx
    mov rax,[rbx+32]
    add rax,rdx
    jc .Lsha256_update_bad
    mov r8,0x1fffffffffffffff
    cmp rax,r8
    ja .Lsha256_update_bad
    mov [rbx+32],rax
.Lsha256_update_loop:
    test r13,r13
    jz .Lsha256_update_ok
    mov rbp,[rbx+40]
    test rbp,rbp
    jnz .Lsha256_buffer
    cmp r13,64
    jb .Lsha256_buffer
    /* Full aligned-in-stream blocks need not be copied; x86 permits
     * unaligned word loads, and exactly 64 input bytes are read. */
    mov rdi,rbx
    mov rsi,r12
    call .Lsha256_compress
    add r12,64
    sub r13,64
    jmp .Lsha256_update_loop
.Lsha256_buffer:
    mov r14,64
    sub r14,rbp
    cmp r14,r13
    cmova r14,r13
    lea rdi,[rbx+rbp+48]
    mov rsi,r12
    mov rcx,r14
    rep movsb
    add r12,r14
    sub r13,r14
    add rbp,r14
    mov [rbx+40],rbp
    cmp rbp,64
    jne .Lsha256_update_loop
    mov qword ptr [rbx+40],0
    mov rdi,rbx
    lea rsi,[rbx+48]
    call .Lsha256_compress
    jmp .Lsha256_update_loop
.Lsha256_update_ok:
    mov eax,1
    jmp .Lsha256_update_done
.Lsha256_update_bad:
    xor eax,eax
.Lsha256_update_done:
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

kru_sha256_final: /* rdi=context, rsi=32 output bytes */
    push rbx
    push r12
    push r13
    mov rbx,rdi
    mov r12,rsi
    mov r13,[rbx+40]
    lea rdi,[rbx+r13+48]
    mov byte ptr [rdi],0x80
    inc rdi
    mov rcx,63
    sub rcx,r13
    xor eax,eax
    rep stosb
    cmp r13,56
    jb .Lsha256_length
    mov rdi,rbx
    lea rsi,[rbx+48]
    call .Lsha256_compress
    lea rdi,[rbx+48]
    xor eax,eax
    mov ecx,8
    rep stosq
.Lsha256_length:
    mov rax,[rbx+32]
    shl rax,3
    bswap rax
    mov [rbx+104],rax             /* final 64-bit big-endian bit length */
    mov rdi,rbx
    lea rsi,[rbx+48]
    call .Lsha256_compress
    xor ecx,ecx
.Lsha256_digest:
    mov eax,[rbx+rcx*4]
    bswap eax
    mov [r12+rcx*4],eax
    inc ecx
    cmp ecx,8
    jb .Lsha256_digest
    mov qword ptr [rbx+40],0
    pop r13
    pop r12
    pop rbx
    ret

/* FIPS 180-4 §6.2.2. Stack holds 64 u32 schedule words. */
.Lsha256_compress: /* rdi=context, rsi=exactly one accessible 64-byte block */
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,256
    mov rbx,rdi
    xor ecx,ecx
.Lsha256_load:
    mov eax,[rsi+rcx*4]
    bswap eax
    mov [rsp+rcx*4],eax
    inc ecx
    cmp ecx,16
    jb .Lsha256_load
.Lsha256_schedule:
    mov eax,[rsp+rcx*4-60]        /* sigma0(W[t-15]) */
    mov edx,eax
    mov edi,eax
    ror eax,7
    ror edx,18
    shr edi,3
    xor eax,edx
    xor eax,edi
    add eax,[rsp+rcx*4-64]
    add eax,[rsp+rcx*4-28]
    mov edx,[rsp+rcx*4-8]        /* sigma1(W[t-2]) */
    mov edi,edx
    mov esi,edx
    ror edx,17
    ror edi,19
    shr esi,10
    xor edx,edi
    xor edx,esi
    add eax,edx
    mov [rsp+rcx*4],eax
    inc ecx
    cmp ecx,64
    jb .Lsha256_schedule
    mov r8d,[rbx]
    mov r9d,[rbx+4]
    mov r10d,[rbx+8]
    mov r11d,[rbx+12]
    mov r12d,[rbx+16]
    mov r13d,[rbx+20]
    mov r14d,[rbx+24]
    mov r15d,[rbx+28]
    lea rbp,[rip+.Lsha256_k]
    xor ecx,ecx
.Lsha256_round:
    mov eax,r12d                 /* Sigma1(e) */
    mov edx,r12d
    mov edi,r12d
    ror eax,6
    ror edx,11
    ror edi,25
    xor eax,edx
    xor eax,edi
    mov edx,r13d                 /* Ch(e,f,g) = g ^ (e & (f ^ g)) */
    xor edx,r14d
    and edx,r12d
    xor edx,r14d
    add eax,edx
    add eax,r15d
    add eax,[rbp+rcx*4]
    add eax,[rsp+rcx*4]           /* eax = T1 */
    mov esi,r8d                  /* Sigma0(a) */
    mov edx,r8d
    mov edi,r8d
    ror esi,2
    ror edx,13
    ror edi,22
    xor esi,edx
    xor esi,edi
    mov edx,r8d                  /* Maj(a,b,c) = (a & b) ^ (c & (a ^ b)) */
    xor edx,r9d
    and edx,r10d
    mov edi,r8d
    and edi,r9d
    xor edx,edi
    add esi,edx                  /* esi = T2 */
    mov r15d,r14d
    mov r14d,r13d
    mov r13d,r12d
    lea r12d,[r11+rax]
    mov r11d,r10d
    mov r10d,r9d
    mov r9d,r8d
    lea r8d,[rax+rsi]
    inc ecx
    cmp ecx,64
    jb .Lsha256_round
    add [rbx],r8d
    add [rbx+4],r9d
    add [rbx+8],r10d
    add [rbx+12],r11d
    add [rbx+16],r12d
    add [rbx+20],r13d
    add [rbx+24],r14d
    add [rbx+28],r15d
    add rsp,256
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.section .rodata
.balign 4
.Lsha256_initial: /* FIPS 180-4 §5.3.3 */
    .long 0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a
    .long 0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19
.Lsha256_k: /* FIPS 180-4 §4.2.2 */
    .long 0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5
    .long 0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5
    .long 0xd807aa98,0x12835b01,0x243185be,0x550c7dc3
    .long 0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174
    .long 0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc
    .long 0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da
    .long 0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7
    .long 0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967
    .long 0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13
    .long 0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85
    .long 0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3
    .long 0xd192e819,0xd6990624,0xf40e3585,0x106aa070
    .long 0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5
    .long 0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3
    .long 0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208
    .long 0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2
.section .note.GNU-stack,"",@progbits
