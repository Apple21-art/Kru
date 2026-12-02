/* Kru first-party SHA-256, authored from NIST FIPS 180-4 §§4–6.
 * Private streaming API, SysV x86-64. The driver enables optional SHA ISA.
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
.ifdef KRU_SHA_DISPATCH
    cmp byte ptr [rip+.Lsha_hw],0
    jne .Lsha_init_state
    call .Lsha_select
.Lsha_init_state:
.endif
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

/* FIPS180-4 §6.2.2,16-word rolling schedule. Before round t,
 * slot t mod16 is W[t-16]; +1,+9,+14 select W[t-15],W[t-7],W[t-2].
 * Groups of8 keep the half-ring base in EDI: XOR8 crosses halves.
 * State rotation is register naming, not runtime moves;8 steps restore
 * the physical a..h order. Baseline scalar ISA,64 bytes of schedule. */
.macro SHA151_STEP expand,j,a,b,c,d,e,f,g,h
    mov edi,ecx
    and edi,8
.if \expand
.if \j==7
    xor edi,8
.endif
    mov eax,[rsp+rdi*4+4*((\j+1)&7)]
    mov edx,eax
    ror eax,7
    ror edx,18
    xor eax,edx
    mov edx,[rsp+rdi*4+4*((\j+1)&7)]
    shr edx,3
    xor eax,edx                  /* sigma0(W[t-15]) */
.if \j==7
    xor edi,8
.endif
    add eax,[rsp+rdi*4+4*\j]    /* W[t-16] */
.if \j!=7
    xor edi,8
.endif
    add eax,[rsp+rdi*4+4*((\j+9)&7)] /* W[t-7] */
.if (\j>=2)&&(\j<=6)
    xor edi,8
.endif
    mov edx,[rsp+rdi*4+4*((\j+14)&7)]
    mov esi,edx
    ror edx,17
    ror esi,19
    xor edx,esi
    mov esi,[rsp+rdi*4+4*((\j+14)&7)]
    shr esi,10
    xor edx,esi                 /* sigma1(W[t-2]) */
    add eax,edx
.if \j<=1
    xor edi,8
.endif
    mov [rsp+rdi*4+4*\j],eax
.endif
    mov eax,\e
    mov edx,\e
    ror eax,6
    ror edx,11
    xor eax,edx
    ror edx,14
    xor eax,edx                  /* Sigma1(e) */
    mov edx,\f
    xor edx,\g
    and edx,\e
    xor edx,\g
    add eax,edx
    add eax,\h
    add eax,[rbp+rcx*4+4*\j]
    add eax,[rsp+rdi*4+4*\j]    /* T1 */
    mov esi,\a
    mov edx,\a
    ror esi,2
    ror edx,13
    xor esi,edx
    ror edx,9
    xor esi,edx                  /* Sigma0(a) */
    mov edx,\a
    xor edx,\b
    and edx,\c
    mov edi,\a
    and edi,\b
    xor edx,edi
    add esi,edx                  /* T2 */
    add \d,eax                  /* new e in old d */
    add eax,esi
    mov \h,eax                  /* new a in old h */
.endm
.macro SHA151_EIGHT expand
    SHA151_STEP \expand,0,r8d,r9d,r10d,r11d,r12d,r13d,r14d,r15d
    SHA151_STEP \expand,1,r15d,r8d,r9d,r10d,r11d,r12d,r13d,r14d
    SHA151_STEP \expand,2,r14d,r15d,r8d,r9d,r10d,r11d,r12d,r13d
    SHA151_STEP \expand,3,r13d,r14d,r15d,r8d,r9d,r10d,r11d,r12d
    SHA151_STEP \expand,4,r12d,r13d,r14d,r15d,r8d,r9d,r10d,r11d
    SHA151_STEP \expand,5,r11d,r12d,r13d,r14d,r15d,r8d,r9d,r10d
    SHA151_STEP \expand,6,r10d,r11d,r12d,r13d,r14d,r15d,r8d,r9d
    SHA151_STEP \expand,7,r9d,r10d,r11d,r12d,r13d,r14d,r15d,r8d
.endm
/* Hardware mode is chosen once per process in the driver. Other pinned
 * payloads that include this file retain their original scalar image. */
.ifdef KRU_SHA_DISPATCH
.section .bss
.Lsha_hw: .skip 1            /* 0 unknown, 1 scalar, 2 SHA */
.section .text
.Lsha_select:
    push rax
    push rbx
    push rcx
    push rdx
    mov byte ptr [rip+.Lsha_hw],1
.ifndef KRU_SHA_FORCE_SCALAR
    xor eax,eax
    cpuid
    cmp eax,7
    jb .Lsha_select_done
    mov eax,1
    cpuid
    and ecx,0x80200         /* SSSE3 and SSE4.1 for lane permutations */
    cmp ecx,0x80200
    jne .Lsha_select_done
    mov eax,7
    xor ecx,ecx
    cpuid
    bt ebx,29               /* SHA extensions */
    jnc .Lsha_select_done
    mov byte ptr [rip+.Lsha_hw],2
.endif
.Lsha_select_done:
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

/* Produce W[t..t+3] from four vectors of previously scheduled words. */
.macro SHA229_EXPAND m0,m1,m2,m3
    sha256msg1 \m0,\m1
    movdqa xmm1,\m3
    palignr xmm1,\m2,4       /* W[t-7..t-4] */
    paddd \m0,xmm1
    sha256msg2 \m0,\m3
.endm

.macro SHA229_ROUNDS msg,offset
    movdqu xmm0,[rdx+\offset]
    paddd xmm0,\msg
    sha256rnds2 xmm3,xmm2,xmm0
    pshufd xmm0,xmm0,0x0e
    sha256rnds2 xmm2,xmm3,xmm0
.endm

.Lsha256_hardware:
    movdqu xmm1,[rdi]
    movdqu xmm3,[rdi+16]
    pshufd xmm1,xmm1,0xb1
    pshufd xmm3,xmm3,0x1b
    movdqa xmm2,xmm1
    palignr xmm2,xmm3,8      /* ABEF */
    pblendw xmm3,xmm1,0xf0   /* CDGH */
    movdqa xmm8,xmm2
    movdqa xmm9,xmm3

    movdqu xmm4,[rsi]
    movdqu xmm5,[rsi+16]
    movdqu xmm6,[rsi+32]
    movdqu xmm7,[rsi+48]
    movdqa xmm1,[rip+.Lsha229_endian]
    pshufb xmm4,xmm1
    pshufb xmm5,xmm1
    pshufb xmm6,xmm1
    pshufb xmm7,xmm1
    lea rdx,[rip+.Lsha256_k]
    SHA229_ROUNDS xmm4,0
    SHA229_ROUNDS xmm5,16
    SHA229_ROUNDS xmm6,32
    SHA229_ROUNDS xmm7,48
    mov ecx,3
.Lsha229_schedule:
    add rdx,64
    SHA229_EXPAND xmm4,xmm5,xmm6,xmm7
    SHA229_ROUNDS xmm4,0
    SHA229_EXPAND xmm5,xmm6,xmm7,xmm4
    SHA229_ROUNDS xmm5,16
    SHA229_EXPAND xmm6,xmm7,xmm4,xmm5
    SHA229_ROUNDS xmm6,32
    SHA229_EXPAND xmm7,xmm4,xmm5,xmm6
    SHA229_ROUNDS xmm7,48
    dec ecx
    jnz .Lsha229_schedule
    paddd xmm2,xmm8
    paddd xmm3,xmm9
    pshufd xmm1,xmm2,0x1b
    pshufd xmm3,xmm3,0xb1
    movdqa xmm2,xmm1
    pblendw xmm2,xmm3,0xf0
    palignr xmm3,xmm1,8
    movdqu [rdi],xmm2
    movdqu [rdi+16],xmm3
    ret
.purgem SHA229_EXPAND
.purgem SHA229_ROUNDS
.section .rodata
.balign 16
.Lsha229_endian: .byte 3,2,1,0,7,6,5,4,11,10,9,8,15,14,13,12
.section .text
.endif

.Lsha256_compress:
.ifdef KRU_SHA_DISPATCH
    cmp byte ptr [rip+.Lsha_hw],2
    je .Lsha256_hardware
.endif
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,64
    mov rbx,rdi
    xor ecx,ecx
.Lsha256_load:
    mov eax,[rsi+rcx*4]
    bswap eax
    mov [rsp+rcx*4],eax
    inc ecx
    cmp ecx,16
    jb .Lsha256_load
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
.Lsha151_initial:
    SHA151_EIGHT 0
    add ecx,8
    cmp ecx,16
    jb .Lsha151_initial
.Lsha151_expanded:
    SHA151_EIGHT 1
    add ecx,8
    cmp ecx,64
    jb .Lsha151_expanded
.purgem SHA151_EIGHT
.purgem SHA151_STEP
    add [rbx],r8d
    add [rbx+4],r9d
    add [rbx+8],r10d
    add [rbx+12],r11d
    add [rbx+16],r12d
    add [rbx+20],r13d
    add [rbx+24],r14d
    add [rbx+28],r15d
    add rsp,64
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
