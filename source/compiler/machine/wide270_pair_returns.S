/* R270: independent pair-return signature preflight for direct IR32.
 * Only a checked two-scalar internal ABI, never an FFI or source shortcut.
 * Each function's pair tag occupies the unused table dword at +32 and the
 * ordinary-RET / paired-RET mask the dword at +40. Both are precomputed
 * before call-site checks to support calls to functions declared later. */
.section .text
r270_pair_preflight:
    mov rbx,[rip+r247_table]
    mov r14,[rip+r247_record_start]
    xor r9d,r9d
.L270_pre_fn:
    cmp r9d,[rip+r247_functions]
    jae .L270_pre_done
    mov r10,r9
    shl r10,6
    add r10,rbx
    mov dword ptr [r10+32],0
    mov dword ptr [r10+40],0
    mov r11d,[r10+4]
.L270_pre_rec:
    test r11d,r11d
    jz .L270_pre_fn_end
    movzx eax,byte ptr [r14]
    cmp eax,6
    je .L270_pre_single
    cmp eax,110
    je .L270_pre_pair
    jmp .L270_pre_next
.L270_pre_single:
    or dword ptr [r10+40],1
    jmp .L270_pre_next
.L270_pre_pair:
    test r9d,r9d
    jz r246_bad  /* main returns only one process status */
    cmp dword ptr [r14+12],0
    jne r246_bad
    cmp dword ptr [r14+16],0
    jne r246_bad
    mov eax,[r14+4]
    cmp eax,[r10+24]
    jae r246_bad
    mov rdx,[r10+16]
    movzx ecx,byte ptr [rdx+rax]
    cmp ecx,[r10+12]    /* primary return type */
    jne r246_bad
    /* Ownership-bearing handles are not safe to return in this new ABI
     * until the paired owner-unwind/transfer contract is implemented. */
    cmp ecx,9
    je r246_bad
    mov eax,[r14+8]
    cmp eax,[r10+24]
    jae r246_bad
    movzx ecx,byte ptr [rdx+rax]
    cmp ecx,1
    jb r246_bad
    cmp ecx,4
    jbe .L270_valid_second
    cmp ecx,10
    jne r246_bad
.L270_valid_second:
    mov eax,[r10+32]
    test eax,eax
    jz .L270_set_second
    cmp eax,ecx
    jne r246_bad
    jmp .L270_mark_pair
.L270_set_second:
    mov [r10+32],ecx
.L270_mark_pair:
    or dword ptr [r10+40],2
.L270_pre_next:
    add r14,20
    dec r11d
    jmp .L270_pre_rec
.L270_pre_fn_end:
    cmp dword ptr [r10+40],3 /* mismatched return modes */
    je r246_bad
    inc r9d
    jmp .L270_pre_fn
.L270_pre_done:
    ret
