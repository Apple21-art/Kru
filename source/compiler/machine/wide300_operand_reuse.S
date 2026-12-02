/* R300: favor a dying LHS in the phased linear-scan allocator, and
 * preserve a dying RHS if the independently chosen target overlaps it.
 * Canonical SSA, PHI scheduling and the persistent bank are unchanged. */
.section .bss
c300_rhs_saved: .skip 4
.section .text
/* RSI=dense destination, R8D=first free slot. Only use an expired LHS;
 * never evict a live register here. Keep scan state and R14 intact. */
c300_prefer_lhs:
    cmp r8d,-1
    je 9f
    lea rdx,[rip+c295_back]
    mov eax,[rdx+rsi*4]
    test eax,eax
    jz 9f
    cmp eax,[rip+c294_n]
    ja 9f /* PHI definitions have no ordinary defining instruction */
    dec eax
    imul rax,rax,20
    lea rdx,[rip+c294_ssa]
    add rdx,rax
    mov eax,[rdx]
    cmp eax,2
    je 1f
    cmp eax,3
    je 1f
    cmp eax,4
    je 1f
    cmp eax,41
    je 1f
    cmp eax,34
    je 1f
    cmp eax,19
    jb 9f
    cmp eax,30
    ja 9f
    /* Only use an actual arithmetic/bitwise instruction, never a
     * comparison, literal-high, PUTC or GETC. */
    cmp eax,24
    je 9f
    cmp eax,25
    je 9f
    cmp eax,33
    je 9f
    cmp eax,37
    jae 9f
1:  mov eax,[rdx+8]
    test eax,eax
    jz 9f
    call c294_root
    lea rdx,[rip+c295_phys]
    movzx eax,byte ptr [rdx+rax]
    test eax,eax
    jz 9f
    dec eax
    cmp eax,[rip+c295_budget]
    jae 9f
    cmp dword ptr [rip+c303_active],0
    je 7f
    bt dword ptr [rip+c303_allowed_regs],eax
    jnc 9f
7:
    lea rdx,[rip+c295_active]
    cmp dword ptr [rdx+rax*4],0
    jne 9f
    mov r8d,eax
9:  ret
/* Called after logical operand commuting and target selection, before
 * loading the LHS. RCX is nonpersistent; c296_load_target doesn't clobber
 * generated RCX. Root equality permits x op x without a preservation move. */
c300_preserve_rhs:
    mov dword ptr [rip+c300_rhs_saved],0
    mov eax,[rip+c296_rhs]
    cmp eax,[rip+c296_lhs]
    je 9f
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne 9f
    lea rdx,[rip+c295_phys]
    movzx edx,byte ptr [rdx+rax]
    test edx,edx
    jz 9f
    lea rcx,[rip+c295_regs]
    movzx edx,byte ptr [rcx+rdx]
    cmp edx,[rip+c296_target]
    jne 9f
    cmp r10d,2
    je 8f
    cmp r10d,4
    je 8f
    cmp r10d,19
    je 8f
    cmp r10d,20
    je 8f
    cmp r10d,21
    je 8f
    cmp r10d,26
    je 8f
    cmp r10d,27
    je 8f
    cmp r10d,28
    je 8f
    call c295_load_rcx
    mov dword ptr [rip+c300_rhs_saved],1
9:  ret
8:  /* A commutative operation can use the dying RHS directly. */
    mov edx,[rip+c296_lhs]
    mov [rip+c296_lhs],eax
    mov [rip+c296_rhs],edx
    ret
