/* R260 — native demand-allocated lexical local-name index.
 * One bucket-head + epoch per hash bucket, one next link per active local.
 * Hash collisions use exact-byte comparison and singly-linked chains.
 * At lexical scope exit, reverse insertion order restores previous heads,
 * including shadowed outer bindings and moved-from owner tombstones.
 * Each new function uses a new epoch, so no clearing all hash buckets.
 * Memory: one 80-KiB mmap only if a function has >=64 simultaneously
 * live local bindings; small functions keep their exact legacy lookup path.
 */
.equ R260_LOCAL_BUCKETS, 8192
.equ R260_LOCAL_HEAD_BYTES, R260_LOCAL_BUCKETS*4
.equ R260_LOCAL_EPOCH_BYTES, R260_LOCAL_BUCKETS*4
.equ R260_LOCAL_LINK_OFF, R260_LOCAL_HEAD_BYTES+R260_LOCAL_EPOCH_BYTES
.equ R260_LOCAL_MAP_BYTES, R260_LOCAL_LINK_OFF+KRU_MAX_LOCALS*4
.if (R260_LOCAL_BUCKETS & (R260_LOCAL_BUCKETS-1)) != 0
.error "R260 local index requires power-of-two buckets"
.endif
.section .text
/* rbx/ecx search key, eax=most recent matching local, CF=0; absent CF=1. */
ws260_local_lookup:
    call ws260_hash
    /* Function and local index sizes are independent build-time profiles. */
    and eax,R260_LOCAL_BUCKETS-1
    mov r11d,eax
    mov r10,[rip+ws260_local_map]
    mov eax,[rip+ws260_local_generation]
    cmp [r10+r11*4+R260_LOCAL_HEAD_BYTES],eax
    jne .L260_ll_miss
    mov r9d,[r10+r11*4]
    xor esi,esi
.L260_ll_loop:
    test r9d,r9d
    jz .L260_ll_miss
    cmp esi,[rip+ws_nlocal]
    jae fail_bad
    mov r8d,r9d
    dec r8d
    cmp r8d,[rip+ws_nlocal]
    jae fail_bad
    mov eax,r8d
    imul rax,rax,24
    lea rdi,[rip+ws_locals]
    add rdi,rax
    cmp [rdi+8],ecx
    jne .L260_ll_next
    mov rdx,[rdi]
    xor r8d,r8d
.L260_ll_bytes:
    cmp r8d,ecx
    jae .L260_ll_match
    mov al,[rbx+r8]
    cmp al,[rdx+r8]
    jne .L260_ll_next
    inc r8d
    jmp .L260_ll_bytes
.L260_ll_match:
    cmp dword ptr [rdi+16],0
    jne .L260_ll_live
    cmp dword ptr [rip+ws216_allow_shadow],0
    je fail_bad
.L260_ll_live:
    mov eax,r9d
    dec eax
    clc
    ret
.L260_ll_next:
    mov eax,r9d
    dec eax
    mov r9d,[r10+rax*4+R260_LOCAL_LINK_OFF]
    inc esi
    jmp .L260_ll_loop
.L260_ll_miss:
    stc
    ret

/* EAX=local index; hash its already parsed exact name and push onto head. */
ws260_local_insert:
    push rax
    mov edx,eax
    imul rdx,rdx,24
    lea r10,[rip+ws_locals]
    mov rbx,[r10+rdx]
    mov ecx,[r10+rdx+8]
    call ws260_hash
    /* Function and local index sizes are independent build-time profiles. */
    and eax,R260_LOCAL_BUCKETS-1
    mov r10,[rip+ws260_local_map]
    mov edx,[rip+ws260_local_generation]
    cmp [r10+rax*4+R260_LOCAL_HEAD_BYTES],edx
    je .L260_li_epoch_set
    mov [r10+rax*4+R260_LOCAL_HEAD_BYTES],edx
    mov dword ptr [r10+rax*4],0
.L260_li_epoch_set:
    pop rdx                      /* original local index */
    mov r8d,[r10+rax*4]
    mov [r10+rdx*4+R260_LOCAL_LINK_OFF],r8d
    inc edx
    mov [r10+rax*4],edx
    ret

/* Invoked after each local append, after all original checks and fields.
 * The first 63 locals incur no map allocation or hashing overhead. */
ws260_local_add:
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
    cmp dword ptr [rip+ws260_local_enabled],0
    jne .L260_la_current
    cmp dword ptr [rip+ws_nlocal],64
    jb .L260_la_done
    cmp qword ptr [rip+ws260_local_map],0
    jne .L260_la_reuse
.ifdef R260_FAIL_INDEX_ALLOC
    jmp fail_bad  /* test-only simulated allocation failure */
.endif
    mov esi,R260_LOCAL_MAP_BYTES
    mov edx,3
    call r242_mmap
    mov [rip+ws260_local_map],rax
.L260_la_reuse:
    call ws261_seed_init
    inc dword ptr [rip+ws260_local_generation]
    jz fail_bad            /* no unchecked epoch wraparound */
    mov dword ptr [rip+ws260_local_enabled],1
    xor r11d,r11d
.L260_la_backfill:
    cmp r11d,[rip+ws_nlocal]
    jae .L260_la_done
    mov eax,r11d
    push r11
    call ws260_local_insert
    pop r11
    inc r11d
    jmp .L260_la_backfill
.L260_la_current:
    mov eax,[rip+ws_nlocal]
    dec eax
    call ws260_local_insert
.L260_la_done:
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

/* EAX=target local count on scope exit. Pop all newer bindings in strict
 * reverse order, preserving shadow chains and all parser registers. */
ws260_local_pop_to:
    cmp dword ptr [rip+ws260_local_enabled],0
    je .L260_lp_no_index
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    mov r11d,[rip+ws_nlocal]
.L260_lp_next:
    cmp r11d,[rsp+72]   /* target EAX saved after nine pushes */
    jbe .L260_lp_done
    dec r11d
    mov rdx,r11
    imul rdx,rdx,24
    lea r10,[rip+ws_locals]
    mov rbx,[r10+rdx]
    mov ecx,[r10+rdx+8]
    push r11
    call ws260_hash
    /* Function and local index sizes are independent build-time profiles. */
    and eax,R260_LOCAL_BUCKETS-1
    pop r11
    mov r10,[rip+ws260_local_map]
    mov edx,[rip+ws260_local_generation]
    cmp [r10+rax*4+R260_LOCAL_HEAD_BYTES],edx
    jne fail_bad
    lea edx,[r11+1]
    cmp [r10+rax*4],edx
    jne fail_bad
    mov edx,[r10+r11*4+R260_LOCAL_LINK_OFF]
    mov [r10+rax*4],edx
    jmp .L260_lp_next
.L260_lp_done:
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
.L260_lp_no_index:
    ret
.section .bss
.p2align 3
ws260_local_map: .skip 8
ws260_local_generation: .skip 4
ws260_local_enabled: .skip 4
