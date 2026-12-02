/* Bounded partial evaluation of verified unary scalar loop functions.
 * Run the normalized register program before code emission. The interpreter
 * has no access to the host through input operations. Every unsupported
 * instruction rejects the whole candidate, including unreachable arms.
 * Publish a guarded table only after all entries have completed.
 */
.equ C308_ENTRIES, 32
.equ C308_INDEX_STEPS, 2048
.equ C308_MODULE_STEPS, 262144
.section .bss
.balign 8
c308_values:    .skip 64*8
c308_results:   .skip C308_ENTRIES*8
c308_union:     .skip 8
c308_remaining: .skip 4
c308_backedge:  .skip 4
c308_used:      .skip 4
c308_mask:      .skip 4      /* -1 for partial coverage */
.section .rodata
c308_size_msg: .ascii "kru: module output limit reached with loop lookup tables; retrying without tables\n"
c308_size_msg_end:
/* Indexed by verified public opcode. Zero marks unsupported operations. */
.balign 4
c308_actions:
.macro C308_ACTION name
    .long .L308_\name - c308_actions
.endm
    .long 0
    C308_ACTION literal
    C308_ACTION add
    C308_ACTION sub
    C308_ACTION mul
    .long 0
    C308_ACTION result
    C308_ACTION jump
    C308_ACTION branch
    C308_ACTION eq
    .long 0
    C308_ACTION copy
    C308_ACTION slt32
    .long 0
    C308_ACTION eq
    .rept 4
    .long 0
    .endr
    C308_ACTION and
    C308_ACTION xor
    C308_ACTION or
    C308_ACTION shl32
    C308_ACTION sar32
    C308_ACTION slt64
    C308_ACTION high
    C308_ACTION and
    C308_ACTION xor
    C308_ACTION or
    C308_ACTION shl64
    C308_ACTION sar64
    .long 0,0
    C308_ACTION ult
    C308_ACTION shr64
    .long 0,0
    C308_ACTION ult
    .long 0,0,0
    C308_ACTION shr32
c308_actions_end:

.section .text
c308_prefix:
    cmp dword ptr [rip+c295_stack_only],0
    jne .L308_empty
    cmp dword ptr [rip+c303_function],0
    je .L308_empty
    mov rdx,[rip+c303_fn]
    cmp dword ptr [rdx+8],1
    jne .L308_empty
    mov ecx,[rip+c294_n]
    cmp ecx,64
    ja .L308_empty
    cmp ecx,4
    jb .L308_empty
    cmp dword ptr [rip+c294_v],64
    ja .L308_empty
    mov r9d,[rip+c308_remaining]
    cmp r9d,C308_ENTRIES
    jb .L308_empty
    mov ebp,r9d
    mov r14,[rip+c294_tags]
    mov r13,[rip+c294_records]
    cmp dword ptr [r13],C303_ENTRY
    jne .L308_empty
    cmp dword ptr [r13+20],C303_PARAM
    jne .L308_empty
    /* The unary verifier binds formal zero in slot zero. Verify that the
     * control opcodes throughout the graph cannot jump into this prefix. */
    xor r8d,r8d
    mov edi,2
    lea rsi,[r13+40]
    lea rbx,[rip+c308_actions]
.L308_scan:
    mov eax,[rsi]
    cmp eax,(c308_actions_end-c308_actions)/4
    jae .L308_empty
    cmp dword ptr [rbx+rax*4],0
    je .L308_empty
    cmp eax,7
    je .L308_edge
    cmp eax,8
    jne .L308_scanned
.L308_edge:
    mov eax,[rsi+16]
    cmp eax,2
    jb .L308_empty
    cmp eax,edi
    seta dl                       /* fall through or forward is not a cycle */
    xor dl,1
    or r8b,dl
.L308_scanned:
    inc edi
    add rsi,20
    cmp edi,ecx
    jb .L308_scan
    test r8d,r8d
    jz .L308_empty
    lea r12,[rip+c308_values]
    xor r11d,r11d
    mov [rip+c308_union],r11
    mov [rip+c308_backedge],r11d
.L308_input:
    mov [r12],r11
    mov r10d,1                    /* definitely initialized runtime slots */
    mov r8d,C308_INDEX_STEPS
    lea rsi,[r13+40]
.L308_step:
    test r9d,r9d
    jz .L308_decline
    dec r9d
    dec r8d
    js .L308_decline
    /* Decode just the verified uses. Branch and return have different
     * operand layouts from binary instructions. No literal is a slot. */
    mov ecx,[rsi]
    cmp ecx,6
    je .L308_result
    cmp ecx,7
    je .L308_jump
    cmp ecx,1
    je .L308_literal
    cmp ecx,25
    je .L308_high
    mov edx,[rsi+8]
    bt r10,rdx
    jnc .L308_decline
    mov rax,[r12+rdx*8]
    cmp ecx,8
    je .L308_branch
    cmp ecx,11
    je .L308_copy
    mov edx,[rsi+12]
    bt r10,rdx
    jnc .L308_decline
    mov rdx,[r12+rdx*8]
    movsxd rcx,dword ptr [rbx+rcx*4]
    add rcx,rbx
    jmp rcx
.L308_literal:
    movsxd rax,dword ptr [rsi+16]
    jmp .L308_store
.L308_high:
    mov eax,[rsi+16]
    shl rax,32
    jmp .L308_store
.L308_add:
    add rax,rdx
    jmp .L308_store
.L308_sub:
    sub rax,rdx
    jmp .L308_store
.L308_mul:
    imul rax,rdx
    jmp .L308_store
.L308_and:
    and rax,rdx
    jmp .L308_store
.L308_xor:
    xor rax,rdx
    jmp .L308_store
.L308_or:
    or rax,rdx
    jmp .L308_store
.L308_eq:
    cmp rax,rdx
    sete al
    jmp .L308_bool
.L308_slt32:
    cmp eax,edx
    setl al
    jmp .L308_bool
.L308_slt64:
    cmp rax,rdx
    setl al
    jmp .L308_bool
.L308_ult:
    cmp rax,rdx
    setb al
.L308_bool:
    movzx eax,al
    jmp .L308_store
.macro C308_SHIFT name, op, reg, width
.L308_\name:
    cmp rdx,\width
    jae .L308_decline             /* preserve every checked-shift trap */
    mov ecx,edx
    \op \reg,cl
    jmp .L308_store
.endm
C308_SHIFT shl32, shl, eax, 32
C308_SHIFT sar32, sar, eax, 32
C308_SHIFT shr32, shr, eax, 32
C308_SHIFT shl64, shl, rax, 64
C308_SHIFT sar64, sar, rax, 64
C308_SHIFT shr64, shr, rax, 64
.L308_copy:
.L308_store:
    mov ecx,[rsi+4]
    movzx edx,byte ptr [r14+rcx]
    sub edx,2
    cmp edx,1
    jbe 1f
    mov eax,eax                   /* canonical 32-bit value */
1:  mov [r12+rcx*8],rax
    bts r10,rcx
.L308_next:
    add rsi,20
    jmp .L308_step
.L308_branch:
    test eax,eax                  /* BRZ requires an i32 condition */
    jnz .L308_next
.L308_jump:
    mov eax,[rsi+16]
    imul eax,eax,20
    lea rax,[r13+rax]
    cmp rax,rsi
    ja 1f
    mov dword ptr [rip+c308_backedge],1
1:  mov rsi,rax
    jmp .L308_step
.L308_result:
    mov ecx,[rsi+4]
    bt r10,rcx
    jnc .L308_decline
    mov rax,[r12+rcx*8]
    lea rdi,[rip+c308_results]
    mov [rdi+r11*8],rax
    or [rip+c308_union],rax
    inc r11d
    cmp r11d,C308_ENTRIES
    jb .L308_input
    cmp dword ptr [rip+c308_backedge],0
    je .L308_decline
    sub ebp,r9d
    cmp ebp,16*C308_ENTRIES       /* avoid expanding cheap leaf functions */
    jb .L308_decline
    mov [rip+c308_remaining],r9d
    mov dword ptr [rip+c308_used],1
    call .L308_prove_mask
    lea rdi,[rip+c308_results]
    /* The table is position-independent, inside the leaf body. JA covers
     * negative inputs and all indices outside the completed prefix. */
    lea r15,[rip+c294_output]
    mov eax,[rip+c308_mask]
    cmp eax,-1
    je .L308_guard
    C294_BYTE 0x83
    C294_BYTE 0xe7
    C294_BYTE al                 /* and edi,mask zero-extends the index */
    jmp .L308_address
.L308_guard:
    movzx eax,byte ptr [r14]
    sub eax,2
    cmp eax,1
    ja 1f
    C294_BYTE 0x48
1:  C294_BYTE 0x83
    C294_BYTE 0xff
    C294_BYTE C308_ENTRIES-1
    C294_BYTE 0x0f
    C294_BYTE 0x87
    mov r8,r15                    /* rel32 to original body */
    add r15,4
.L308_address:
    C294_BYTE 0x89
    C294_BYTE 0xf8                /* mov eax,edi; clean ABI padding */
    C294_BYTE 0x48
    C294_BYTE 0x8d
    C294_BYTE 0x0d                /* lea rcx,[rip+table] */
    mov r9,r15
    add r15,4
    mov rax,[rip+c308_union]
    mov ecx,1
    cmp rax,255
    ja 2f
    C294_BYTE 0x0f
    C294_BYTE 0xb6
    C294_BYTE 0x04
    C294_BYTE 0x01
    jmp 5f
2:  mov ecx,2
    cmp rax,65535
    ja 3f
    C294_BYTE 0x0f
    C294_BYTE 0xb7
    C294_BYTE 0x04
    C294_BYTE 0x41
    jmp 5f
3:  mov ecx,4
    mov edx,eax
    cmp rax,rdx
    jne 4f
    C294_BYTE 0x8b
    C294_BYTE 0x04
    C294_BYTE 0x81
    jmp 5f
4:  mov ecx,8
    C294_BYTE 0x48
    C294_BYTE 0x8b
    C294_BYTE 0x04
    C294_BYTE 0xc1
5:  C294_BYTE 0xc3
    mov rax,r15
    sub rax,r9
    sub eax,4
    mov [r9],eax
    mov r11d,[rip+c308_mask]
    inc r11d
    jnz 7f
    mov r11d,C308_ENTRIES
7:  xor edx,edx
6:  mov rax,[rdi+rdx*8]          /* RDI still points at verified results */
    mov [r15],rax
    add r15,rcx
    inc edx
    cmp edx,r11d
    jb 6b
    mov eax,1
    cmp dword ptr [rip+c308_mask],-1
    jne .L308_done
    mov rax,r15
    sub rax,r8
    sub eax,4
    mov [r8],eax
    xor eax,eax
.L308_done:
    ret
.L308_decline:
    mov [rip+c308_remaining],r9d
.L308_empty:
    xor eax,eax
    lea r15,[rip+c294_output]
    ret


/* If the verified raw program reads its sole formal only through one
 * AND by a proved constant K < 32, every argument n is equivalent to n&K.
 * Scan verified use/def slots, not liveness: effects and dead uses cannot
 * disappear from this proof. Require the formal slot to stay immutable.
 * R14 (type array) survives. Inconclusive proofs retain the range guard. */
.L308_prove_mask:
    mov dword ptr [rip+c308_mask],-1
    mov r11d,-1
    mov ecx,2                    /* skip private entry and formal bind */
    lea rsi,[r13+40]
.L308_mask_record:
    lea rdi,[rip+c294_dv]
    cmp dword ptr [rdi+rcx*4],1
    je .L308_mask_end
    lea rdi,[rip+c294_ua]
    lea rbx,[rip+c294_ub]
    cmp dword ptr [rdi+rcx*4],1
    je .L308_mask_left
    cmp dword ptr [rbx+rcx*4],1
    jne .L308_mask_next
    mov edi,8                    /* opposite operand in SSA record */
    jmp .L308_mask_use
.L308_mask_left:
    mov edi,12
.L308_mask_use:
    cmp r11d,-1
    jne .L308_mask_end
    cmp dword ptr [rsi],19
    je 1f
    cmp dword ptr [rsi],26
    jne .L308_mask_end
1:  imul eax,ecx,20
    add rax,rdi
    lea rdx,[rip+c294_ssa]
    mov eax,[rdx+rax]
    test eax,eax
    jz .L308_mask_end
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je .L308_mask_end
    lea rdx,[rip+c296_value]
    mov rax,[rdx+rax*8]
    cmp rax,C308_ENTRIES
    jae .L308_mask_end
    mov r11d,eax
.L308_mask_next:
    add rsi,20
    inc ecx
    cmp ecx,[rip+c294_n]
    jb .L308_mask_record
    mov [rip+c308_mask],r11d
.L308_mask_end:
    ret
