/* Inline small scalar leaves at calls in reachable CFG cycles.
 * The original caller is already SSA-verified on entry. Each selected
 * callee keeps its own verification pass. Clones use fresh vregs and run
 * through the normal verifier, optimizer and allocator as part of the caller.
 */
.equ C304_LEAF_RECORDS,24
.equ C304_GROWTH,64
.equ C304_INLINE_VREGS,256
.equ C304_INLINE_RECORDS,1024
.section .bss
.balign 8
c304_has_call: .skip 4
c304_changed_module: .skip 4
c304_disabled: .skip 4
c304_fix_capacity: .skip 4
c304_n: .skip 4
c304_v: .skip 4
c304_sites: .skip 4
c304_growth: .skip 4
c304_plan: .skip C294_N*8      /* callee signature at bundle start, else zero */
c304_cycle: .skip C294_B       /* 0 unknown, 1 acyclic, 2 cyclic */
c304_visit: .skip C294_B*4
c304_queue: .skip C294_B*4
c304_map: .skip C294_N*4       /* old normalized PC to new PC */
c304_records: .skip C294_N*20
c304_tags: .skip C294_V
.section .rodata
c304_size_msg: .ascii "kru: module output limit reached with inlining; using original call graph\n"
c304_size_msg_end:
.section .text
c304_plan_function:
    mov dword ptr [rip+c304_has_call],0      /* at most one expansion pass */
    cmp dword ptr [rip+c304_disabled],0
    jne c304_checked
    cmp dword ptr [rip+c294_b],1
    jbe c304_checked
    mov eax,[rip+c294_n]
    mov [rip+c304_n],eax
    mov ecx,eax
    lea rdi,[rip+c304_plan]
    xor eax,eax
    rep stosq
    mov ecx,[rip+c294_b]
    lea rdi,[rip+c304_cycle]
    rep stosb
    mov ecx,[rip+c294_b]
    lea rdi,[rip+c304_visit]
    rep stosd
    mov eax,[rip+c294_v]
    mov [rip+c304_v],eax
    mov dword ptr [rip+c304_growth],0
    mov dword ptr [rip+c304_sites],0
    xor ebx,ebx
.L304_site:
    cmp ebx,[rip+c294_n]
    jae .L304_planned
    imul eax,ebx,20
    lea r14,[rip+c303_normal]
    add r14,rax
    cmp dword ptr [r14],C303_CALL
    jne .L304_next
    lea rdx,[rip+c294_owner]
    mov eax,[rdx+rbx*4]
    call c304_in_cycle
    test eax,eax
    jz .L304_next
    mov eax,[r14+16]
    shl rax,6
    add rax,[rip+r247_table]
    mov r13,rax
    mov ecx,[r13+4]
    cmp ecx,C304_LEAF_RECORDS
    ja .L304_next
    lea edi,[rcx-1]              /* final ret becomes a copy into caller dst */
    add edi,[rip+c304_growth]
    cmp edi,C304_GROWTH
    ja .L304_next
    mov eax,[rip+c294_n]
    add eax,edi
    cmp eax,C304_INLINE_RECORDS
    ja .L304_next
    mov eax,[r13+24]
    cmp eax,C304_INLINE_VREGS
    ja .L304_next
    add eax,[rip+c304_v]
    cmp eax,C304_INLINE_VREGS
    ja .L304_next
    call c304_leaf
    test eax,eax
    jz .L304_next
    mov eax,[r13+24]
    add [rip+c304_v],eax
    mov [rip+c304_growth],edi
    mov eax,ebx
    sub eax,[r13+8]
    lea rdx,[rip+c304_plan]
    mov [rdx+rax*8],r13
    or dword ptr [r13+40],1      /* body was expanded at a verified call site */
    inc dword ptr [rip+c304_sites]
.L304_next:
    inc ebx
    jmp .L304_site
.L304_planned:
    cmp dword ptr [rip+c304_sites],0
    je c304_checked
    mov dword ptr [rip+c304_changed_module],1
    jmp c304_rewrite

/* EAX = caller block; return whether a nonempty path leads back to it.
 * Memoize results for call sites within the same block. Edges come from
 * the verified CFG. Each node is enqueued at most once per search. */
c304_in_cycle:
    mov r8d,eax
    imul ecx,eax,20
    lea rsi,[rip+c294_blocks]
    cmp dword ptr [rsi+rcx+16],0
    je .L304_not_cycle
    lea rdi,[rip+c304_cycle]
    movzx eax,byte ptr [rdi+r8]
    test eax,eax
    jz .L304_walk
    dec eax
    ret
.L304_walk:
    lea r9d,[r8+1]
    lea rdi,[rip+c304_visit]
    lea r10,[rip+c304_queue]
    mov [r10],r8d
    mov [rdi+r8*4],r9d
    mov ecx,1
.L304_pop:
    dec ecx
    js .L304_acyclic
    imul eax,dword ptr [r10+rcx*4],20
    lea r11,[rsi+rax+8]
    mov edx,2
.L304_successor:
    mov eax,[r11]
    cmp eax,-1
    je .L304_next_edge
    cmp eax,r8d
    je .L304_cyclic
    cmp [rdi+rax*4],r9d
    je .L304_next_edge
    mov [rdi+rax*4],r9d
    mov [r10+rcx*4],eax
    inc ecx
.L304_next_edge:
    add r11,4
    dec edx
    jnz .L304_successor
    jmp .L304_pop
.L304_cyclic:
    lea rdi,[rip+c304_cycle]
    mov byte ptr [rdi+r8],2
    mov eax,1
    ret
.L304_acyclic:
    lea rdi,[rip+c304_cycle]
    mov byte ptr [rdi+r8],1
.L304_not_cycle:
    xor eax,eax
    ret

/* R13=directory entry, EDI=growth (preserved). Enforce a single final RET.
 * Allowed binary opcodes are exactly the integer operations of R294. The
 * unchecked callee may occur later in file order: reject bad indices before
 * rebasing. The normal validators check all type/reserved-field contracts. */
c304_leaf:
    mov eax,[r13]
    imul rax,rax,20
    add rax,[rip+r247_record_start]
    mov rsi,rax
    mov ecx,[r13+4]
    mov edx,[r13+24]
.L304_leaf_op:
    mov eax,[rsi]
    cmp [rsi+4],edx
    jae .L304_decline
    dec ecx
    jz .L304_leaf_end
    cmp eax,1
    je .L304_leaf_next
    cmp eax,25
    je .L304_leaf_next
    cmp eax,43
    je .L304_leaf_next
    cmp [rsi+8],edx
    jae .L304_decline
    cmp eax,11
    je .L304_leaf_next
    cmp eax,38
    je .L304_leaf_next
    cmp [rsi+12],edx
    jae .L304_decline
    cmp eax,41
    ja .L304_decline
    mov r10,0x2267df8521c   /* binary opcode bitmap, verified by regression */
    bt r10,rax
    jnc .L304_decline
.L304_leaf_next:
    add rsi,20
    jmp .L304_leaf_op
.L304_leaf_end:
    cmp eax,6
    sete al
    movzx eax,al
    ret
.L304_decline:
    xor eax,eax
    ret

/* Plan entries are disjoint consecutive ARG...CALL bundles. Copying each
 * formal into a new vreg preserves aliasing of actuals, including calls
 * that assign back to one of their inputs. Full-width literal data is copied
 * without applying the vreg base to immediate or unused fields. */
c304_rewrite:
    mov ecx,[rip+c294_v]
    mov r12d,ecx                   /* next fresh vreg */
    mov rsi,[rip+c294_tags]
    lea rdi,[rip+c304_tags]
    rep movsb
    xor ebx,ebx                    /* old PC */
    xor r8d,r8d                    /* new PC */
    lea rsi,[rip+c303_normal]
    lea rdi,[rip+c304_records]
.L304_copy:
    cmp ebx,[rip+c294_n]
    jae .L304_retarget
    lea rdx,[rip+c304_map]
    mov [rdx+rbx*4],r8d
    lea rdx,[rip+c304_plan]
    mov r13,[rdx+rbx*8]
    test r13,r13
    jnz .L304_bundle
    mov ecx,5
    rep movsd
    inc ebx
    inc r8d
    jmp .L304_copy
.L304_bundle:
    push rsi
    push rdi
    mov rsi,[r13+16]
    lea rdi,[rip+c304_tags]
    add rdi,r12
    mov ecx,[r13+24]
    rep movsb
    pop rdi
    pop rsi
    mov ecx,[r13+8]
.L304_arg_copy:
    test ecx,ecx
    jz .L304_clone_body
    dec ecx
    mov dword ptr [rdi],11
    lea eax,[r12+rcx]
    mov [rdi+4],eax
    mov eax,[rsi+8]
    mov [rdi+8],eax
    mov qword ptr [rdi+12],0
    add rsi,20
    add rdi,20
    inc ebx
    inc r8d
    jmp .L304_arg_copy
.L304_clone_body:
    mov eax,[r13]
    imul rax,rax,20
    add rax,[rip+r247_record_start]
    mov r11,rax
    mov r9d,[r13+4]
.L304_clone_op:
    dec r9d
    jz .L304_result
    movdqu xmm0,[r11]
    movdqu [rdi],xmm0
    mov eax,[r11+16]
    mov [rdi+16],eax
    add [rdi+4],r12d
    mov eax,[r11]
    cmp eax,1
    je .L304_cloned
    cmp eax,25
    je .L304_cloned
    cmp eax,43
    je .L304_cloned
    add [rdi+8],r12d
    cmp eax,11
    je .L304_cloned
    cmp eax,38
    je .L304_cloned
    add [rdi+12],r12d
.L304_cloned:
    add r11,20
    add rdi,20
    inc r8d
    jmp .L304_clone_op
.L304_result:
    mov dword ptr [rdi],11
    mov eax,[rsi+4]
    mov [rdi+4],eax
    mov eax,[r11+4]
    add eax,r12d
    mov [rdi+8],eax
    mov qword ptr [rdi+12],0
    add r12d,[r13+24]
    add rsi,20
    add rdi,20
    inc r8d
    inc ebx
    jmp .L304_copy
.L304_retarget:
    mov [rip+c304_n],r8d
    lea rsi,[rip+c304_records]
    lea r10,[rip+c304_map]
    mov ecx,r8d
1:  mov eax,[rsi]
    cmp eax,7
    je 2f
    cmp eax,8
    jne 3f
2:  mov eax,[rsi+16]
    mov eax,[r10+rax*4]
    mov [rsi+16],eax
3:  add rsi,20
    loop 1b
    call c303_clear_workspace
    mov r13,[rip+c303_fn]
    mov eax,[r13+12]
    mov [rip+c294_ret],eax
    mov eax,[rip+c304_n]
    mov [rip+c294_n],eax
    mov [rip+c294_slots],eax
    mov eax,[rip+c304_v]
    mov [rip+c294_v],eax
    lea rax,[rip+c304_tags]
    mov [rip+c294_tags],rax
    lea rax,[rip+c304_records]
    mov [rip+c294_records],rax
    mov byte ptr [rip+c294_leader],1
    xor ebx,ebx
    jmp c294_validate

/* An optimization cannot take a previously supported input over the module
 * output limit. Retry once using the original graph before publication. */
c304_retry_size:
    cmp dword ptr [rip+c308_used],0
    je .L308_retry_older
    mov dword ptr [rip+c308_used],0
    mov dword ptr [rip+c308_remaining],0
    lea rsi,[rip+c308_size_msg]
    mov edx,c308_size_msg_end-c308_size_msg
    jmp .L304_retry_reset
.L308_retry_older:
    cmp dword ptr [rip+c307_used],0
    je .L304_retry_inline
    /* First restore the exact R306 selection policy. Its inliner may
     * still need the original-graph retry on a subsequent pass. */
    mov dword ptr [rip+c307_used],0
    mov dword ptr [rip+c307_disabled],1
    lea rsi,[rip+c307_size_msg]
    mov edx,c307_size_msg_end-c307_size_msg
    jmp .L304_retry_reset
.L304_retry_inline:
    cmp dword ptr [rip+c304_changed_module],0
    je c294_bad
    mov dword ptr [rip+c304_disabled],1
    lea rsi,[rip+c304_size_msg]
    mov edx,c304_size_msg_end-c304_size_msg
.L304_retry_reset:
    mov dword ptr [rip+c304_changed_module],0
    mov dword ptr [rip+c303_fix_count],0
    mov dword ptr [rip+c303_function],0
    mov eax,1
    mov edi,2
    syscall
    mov rdi,[rip+c303_fix_table]
    test rdi,rdi
    jz 1f
    mov esi,[rip+c304_fix_capacity]
    shl rsi,3
    mov eax,11
    syscall
    test eax,eax
    jne c294_bad
    mov qword ptr [rip+c303_fix_table],0
1:  mov rdi,[rip+r247_table]
    mov ecx,[rip+r247_functions]
2:  mov dword ptr [rdi+40],0
    add rdi,64
    loop 2b
    mov rsi,[rip+r247_input_end]
    jmp c303_directory_ready

/* EDX=callee ordinal or a byte-I/O helper sentinel; R15=rel32 field.
 * Preserve call-emitter state in R8, R9 and R11. */
c304_fixup:
    mov ecx,[rip+c303_fix_count]
    cmp ecx,[rip+c304_fix_capacity]
    jae c294_bad
    inc dword ptr [rip+c303_fix_count]
    mov rsi,[rip+c303_fix_table]
    mov [rsi+rcx*8+4],edx
    mov rax,r15
    lea rdx,[rip+c294_output]
    sub rax,rdx
    add eax,[rip+c303_size]
    mov [rsi+rcx*8],eax
    ret

/* Slide validated function bodies and their relocations in ascending
 * offset order. Internal block jumps and self-tail branches move with the
 * function. Inter-function calls, sibling jumps and shared I/O calls are
 * patched only after every retained function has its final position. */
c304_compact:
    mov r13,[rip+r247_table]
    mov r9d,[r13+32]       /* output cursor; header and helper area are fixed */
    mov r11,[rip+c303_fix_table]
    lea rbp,[rip+outbuf]
    xor ebx,ebx            /* function ordinal */
    xor r12d,r12d          /* input relocation index */
    xor r14d,r14d          /* retained relocation count */
.L304_move_function:
    mov r8d,[r13+32]       /* old start */
    mov edx,[r13+36]
    lea r10d,[r8+rdx]      /* old end */
    mov [r13+32],r9d
    test ebx,ebx
    jz .L304_keep
    cmp dword ptr [r13+40],1
    jne .L304_keep
    mov dword ptr [r13+36],0
    jmp .L304_relocs
.L304_keep:
    cmp r8d,r9d
    je .L304_relocs
    lea rsi,[rbp+r8]
    lea rdi,[rbp+r9]
    mov ecx,edx
    rep movsb
.L304_relocs:
    cmp r12d,[rip+c303_fix_count]
    jae .L304_moved
    mov eax,[r11+r12*8]
    cmp eax,r10d
    jae .L304_moved
    cmp dword ptr [r13+36],0
    je .L304_discard_reloc
    sub eax,r8d
    add eax,r9d
    mov ecx,[r11+r12*8+4]
    mov [r11+r14*8],eax
    mov [r11+r14*8+4],ecx
    inc r14d
.L304_discard_reloc:
    inc r12d
    jmp .L304_relocs
.L304_moved:
    add r9d,[r13+36]
    inc ebx
    add r13,64
    cmp ebx,[rip+r247_functions]
    jb .L304_move_function
    mov [rip+c303_size],r9d
    mov [rip+c303_fix_count],r14d
    ret
