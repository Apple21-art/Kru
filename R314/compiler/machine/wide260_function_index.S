/* R260 — demand-created, collision-verified native function signature index.
 * The small-program path uses the R185 linear lookup unchanged. Once a module
 * reaches 64 function descriptors, construct an open-addressed index using
 * one mmap; no external libc, Python, C, LLVM, or generated runtime.
 * Entries store ordinal+1, so zero is an empty bucket. Table load <=50%.
 * Compilation-local: no state is embedded into the generated executable.
 */
.if KRU_MAX_FUNCTIONS <= 256
.equ R260_INDEX_SLOTS, 512
.elseif KRU_MAX_FUNCTIONS <= 512
.equ R260_INDEX_SLOTS, 1024
.elseif KRU_MAX_FUNCTIONS <= 1024
.equ R260_INDEX_SLOTS, 2048
.elseif KRU_MAX_FUNCTIONS <= 2048
.equ R260_INDEX_SLOTS, 4096
.elseif KRU_MAX_FUNCTIONS <= 4096
.equ R260_INDEX_SLOTS, 8192
.elseif KRU_MAX_FUNCTIONS <= 8192
.equ R260_INDEX_SLOTS, 16384
.elseif KRU_MAX_FUNCTIONS <= 16384
.equ R260_INDEX_SLOTS, 32768
.elseif KRU_MAX_FUNCTIONS <= 32768
.equ R260_INDEX_SLOTS, 65536
.else
.equ R260_INDEX_SLOTS, 131072
.endif
.if (R260_INDEX_SLOTS & (R260_INDEX_SLOTS-1)) != 0
.error "R260 hash table requires a power of two"
.endif
.if R260_INDEX_SLOTS < KRU_MAX_FUNCTIONS*2
.error "R260 hash table must be <= 50% loaded"
.endif
.section .text
/* R261: lazy per-invocation hash seed shared by function/local maps.
 * getrandom(2) supplies 64 bits of unpredictable seed on modern Linux.
 * Older kernels retain functionality with a best-effort ASLR/time seed;
 * that fallback is not a cryptographic DoS guarantee. No extra allocation.
 * Caller preserves any registers it needs across the syscall, including
 * rcx and r11. Do not emit the random seed into any generated executable.
 */
ws261_seed_init:
    cmp byte ptr [rip+ws261_seed_ready],0
    jne .L261_seed_done
.ifdef R261_TEST_HASH_SEED
    movabs rax,R261_TEST_HASH_SEED
    mov [rip+ws261_hash_seed],rax
.else
.ifndef R261_FORCE_ENTROPY_FALLBACK
    lea rdi,[rip+ws261_hash_seed]
    mov esi,8
.L261_random_again:
    mov eax,318                 /* Linux x86-64 getrandom */
    xor edx,edx                 /* flags=0 */
    syscall
    test rax,rax
    jle .L261_random_fallback
    cmp eax,esi
    je .L261_random_ok
    sub esi,eax
    add rdi,rax
    jmp .L261_random_again
.L261_random_fallback:
.endif
    mov eax,228                 /* clock_gettime for old Linux fallback */
    mov edi,1                   /* CLOCK_MONOTONIC */
    lea rsi,[rip+ws261_fallback_time]
    syscall
    mov rax,[rip+ws261_fallback_time]
    rol rax,17
    xor rax,[rip+ws261_fallback_time+8]
    xor rax,rsp                 /* stack ASLR when enabled */
    xor rax,[rip+ws185_functions]
    mov r9d,0xa5a5a5a5       /* further distinguish predictable inputs */
    xor rax,r9
    mov [rip+ws261_hash_seed],rax
.ifndef R261_FORCE_ENTROPY_FALLBACK
.L261_random_ok:
.endif
.endif
    mov byte ptr [rip+ws261_seed_ready],1
.L261_seed_done:
    ret

/* Exact identifier bytes -> full 64-bit keyed FNV1a with final avalanche.
 * RBX=name, ECX=length, RAX=hash; clobbers RDX/R9. Critically, the caller
 * masks into its OWN bucket count: function and local index capacities
 * must not constrain one another under custom resource profiles. */
ws260_hash:
    push r8
    movabs r8,0x100000001b3
    movabs rax,0xcbf29ce484222325
    xor rax,[rip+ws261_hash_seed]
    xor edx,edx
.L260_hash_next:
    cmp edx,ecx
    jae .L260_hash_done
    movzx r9d,byte ptr [rbx+rdx]
    xor rax,r9
    imul rax,r8
    inc edx
    jmp .L260_hash_next
.L260_hash_done:
    mov r9,rax
    shr r9,33
    xor rax,r9
    movabs r9,0xff51afd7ed558ccd
    imul rax,r9
    mov r9,rax
    shr r9,33
    xor rax,r9
    movabs r9,0xc4ceb9fe1a85ec53
    imul rax,r9
    mov r9,rax
    shr r9,33
    xor rax,r9
    pop r8
    ret

/* Same public contract as ws185_find: input rbx/ecx, output ordinal EAX
 * and CF=0, or CF=1 if absent. Preserve rbx and ecx. Compare entire name
 * after any hash collision; never resolve functions by hash alone. */
ws260_find_indexed:
    call ws260_hash
    and eax,R260_INDEX_SLOTS-1
    mov r10,[rip+ws260_index]
    mov r11d,eax
    xor esi,esi
.L260_lookup:
    cmp esi,R260_INDEX_SLOTS
    jae fail_bad  /* impossible on valid index; corruption fails closed */
    mov r8d,[r10+r11*4]
    test r8d,r8d
    jz .L260_missing
    dec r8d
    cmp r8d,[rip+ws185_next]
    jae fail_bad
    mov eax,r8d
    shl r8,5
    mov rdi,[rip+ws185_functions]
    add rdi,r8
    cmp ecx,[rdi+8]
    jne .L260_probe_next
    mov rdx,[rdi]
    xor r8d,r8d
.L260_compare:
    cmp r8d,ecx
    jae .L260_found
    mov al,[rbx+r8]
    cmp al,[rdx+r8]
    jne .L260_probe_next
    inc r8d
    jmp .L260_compare
.L260_found:
    mov eax,[r10+r11*4]
    dec eax
    clc
    ret
.L260_probe_next:
    inc r11d
    and r11d,R260_INDEX_SLOTS-1
    inc esi
    jmp .L260_lookup
.L260_missing:
    stc
    ret

/* eax = ordinal of already validated signature. Table must be mmap'd.
 * `ws185_functions[ordinal].{name,len}` are populated before insertion. */
ws260_insert_one:
    push rbx
    push rcx
    push r8
    mov r8d,eax
    mov edx,eax
    shl rdx,5
    mov rbx,[rip+ws185_functions]
    mov ecx,[rbx+rdx+8]
    mov rbx,[rbx+rdx]
    call ws260_hash
    and eax,R260_INDEX_SLOTS-1
    mov r10,[rip+ws260_index]
    xor esi,esi
.L260_insert:
    cmp esi,R260_INDEX_SLOTS
    jae fail_bad
    cmp dword ptr [r10+rax*4],0
    je .L260_insert_here
    inc eax
    and eax,R260_INDEX_SLOTS-1
    inc esi
    jmp .L260_insert
.L260_insert_here:
    lea edx,[r8+1]
    mov [r10+rax*4],edx
    pop r8
    pop rcx
    pop rbx
    ret

/* Called after each descriptor insertion. Build the table only when the
 * module reaches 64 slots, backfilling prior declarations including main
 * only if main has actually been declared. All caller registers are saved
 * because the scanning parser has live source pointers and token lengths. */
ws260_index_add:
    push rax
    push rbx
    push rcx
    push rdx
    push rdi
    push rsi
    push r8
    push r9
    push r10
    push r11
    cmp qword ptr [rip+ws260_index],0
    jne .L260_add_current
    cmp dword ptr [rip+ws185_next],64
    jb .L260_add_end
.ifdef R260_FAIL_INDEX_ALLOC
    jmp fail_bad  /* test-only simulated allocation failure */
.endif
    mov esi,R260_INDEX_SLOTS*4
    mov edx,3
    call r242_mmap
    mov [rip+ws260_index],rax
    call ws261_seed_init
    xor r11d,r11d
.L260_backfill:
    cmp r11d,[rip+ws185_next]
    jae .L260_add_end
    test r11d,r11d
    jnz .L260_backfill_one
    cmp dword ptr [rip+ws185_main],0
    je .L260_backfill_next
.L260_backfill_one:
    mov eax,r11d
    push r11
    call ws260_insert_one
    pop r11
.L260_backfill_next:
    inc r11d
    jmp .L260_backfill
.L260_add_current:
    mov eax,[rip+ws185_scanning]
    call ws260_insert_one
.L260_add_end:
    pop r11
    pop r10
    pop r9
    pop r8
    pop rsi
    pop rdi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret
.section .bss
.p2align 3
ws260_index: .skip 8
.p2align 3
ws261_hash_seed: .skip 8
ws261_fallback_time: .skip 16
ws261_seed_ready: .skip 1
