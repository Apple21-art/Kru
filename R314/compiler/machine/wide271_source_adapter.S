/* R271: checked source-origin KRMAC178 -> native IR32 adapter.
 * Source records are emitted by the native parser; the direct IR32 verifier
 * remains authoritative and validates complete source semantics. No public
 * raw KRMAC packet is allowed through this adapter. */
.section .text
r271_export_pair_source:
    /* Verify the parser-owned packet headers before populating exporter data.
     * 64-bit arithmetic bounds every offset before inbuf dereferences. */
    /* Source parser always serializes into the fixed inbuf region. */
    lea r12,[rip+inbuf]
    mov rax,0x38373143414d524b
    cmp qword ptr [r12],rax
    jne fail_bad
    mov eax,[r12+8]
    cmp eax,[rip+ws185_next]
    jne fail_bad
    mov [rip+nf],eax
    mov eax,[r12+12]
    cmp eax,[rip+ws185_total]
    jne fail_bad
    mov [rip+nr],eax
    mov eax,[rip+nf]
    lea edx,[rax*8+16]
    mov [rip+instbase],edx
    mov eax,[rip+nr]
    imul rax,rax,12
    add rax,rdx
    jc fail_bad
    lea r13,[r12+rax]
    lea rdx,[r13+16]
    lea rcx,[r12+r8]
    cmp rdx,rcx
    ja fail_bad
    mov rax,0x38375059544d524b
    cmp qword ptr [r13],rax
    jne fail_bad
    mov eax,[r13+8]
    cmp eax,[rip+nf]
    jne fail_bad
    mov eax,[r13+12]
    cmp eax,[rip+nr]
    jne fail_bad
    add r13,16
    /* R272 adversarial fixture: corrupt a parser-owned directory, then prove
     * the adapter rejects it before any native executable is published.
     * The production build does not define this symbol. */
.ifdef R272_TEST_DIRECTORY_GAP
    add dword ptr [rip+ws185_first],1
.endif
.ifdef R272_TEST_DIRECTORY_OVERLAP
    sub dword ptr [rip+ws185_first+4],1
.endif
.ifdef R272_TEST_DIRECTORY_EMPTY
    mov dword ptr [rip+ws185_count],0
.endif
.ifdef R272_TEST_DIRECTORY_OVERRUN
    mov eax,[rip+ws185_total]
    inc eax
    mov [rip+ws185_count],eax
.endif
.ifdef R272_TEST_DIRECTORY_TAIL
    mov eax,[rip+ws185_next]
    dec eax
    lea r10,[rip+ws185_count]
    dec dword ptr [r10+rax*4]
.endif
    /* R272: independently check that parser-owned function record ranges
     * form one contiguous partition. Never allow an inconsistent directory
     * to reach IR32 serialization, even though its verifier also checks. */
    xor r9d,r9d
    xor ebx,ebx
.L271_adapt_function:
    cmp ebx,[rip+nf]
    jae .L271_adapt_tail
    lea r10,[rip+ws185_first]
    mov eax,[r10+rbx*4]
    cmp eax,r9d            /* no gap, overlap or wraparound */
    jne fail_bad
    lea r10,[rip+ws185_count]
    mov ecx,[r10+rbx*4]
    test ecx,ecx           /* zero-record function is never valid */
    jz fail_bad
    add r9d,ecx
    jc fail_bad
    cmp r9d,[rip+nr]
    ja fail_bad
    lea r11,[rip+first_rec]
    mov [r11+rbx*4],eax
    lea r11,[rip+end_rec]
    mov [r11+rbx*4],r9d
    lea r10,[r12+rbx*8+16]
    movzx eax,byte ptr [r10+4]
    lea r11,[rip+argcount]
    mov [r11+rbx*4],eax
    /* Each KRMTYP78 entry has 20-byte fixed prefix, variable tags. */
    lea rdx,[r13+20]
    lea rcx,[r12+r8]
    cmp rdx,rcx
    ja fail_bad
    movzx eax,byte ptr [r13]
    lea r11,[rip+ret_tag]
    mov [r11+rbx],al
    movzx ecx,word ptr [r13+17]
    test ecx,ecx
    jz fail_bad
    lea r11,[rip+reg_count]
    mov [r11+rbx*4],ecx
    lea rdx,[r13+20]
    add rdx,rcx
    jc fail_bad
    lea rax,[r12+r8]
    cmp rdx,rax
    ja fail_bad
    cmp byte ptr [r13+19+rcx],0
    jne fail_bad
    lea r11,[rip+tagptr]
    lea rax,[r13+19]
    mov [r11+rbx*8],rax
    mov r13,rdx
    inc ebx
    jmp .L271_adapt_function
.L271_adapt_tail:
    cmp r9d,[rip+nr]     /* final record must be owned by one function */
    jne fail_bad
    mov qword ptr [rip+stringbase],0
    mov dword ptr [rip+string_size],0
    lea rcx,[r12+r8]
    cmp r13,rcx
    je .L271_adapt_done
    lea rdx,[r13+12]
    cmp rdx,rcx
    ja fail_bad
    mov rax,0x37385254534d524b
    cmp qword ptr [r13],rax
    jne fail_bad
    mov edx,[r13+8]
    test edx,edx
    jz fail_bad
    cmp edx,KRU_MAX_STRING_BYTES
    ja fail_bad
    lea rax,[r13+12]
    add rax,rdx
    jc fail_bad
    cmp rax,rcx
    jne fail_bad
    mov [rip+string_size],edx
    lea rax,[r13+12]
    mov [rip+stringbase],rax
.L271_adapt_done:
    /* Exporter owns typed layout + explicit overflow checks. It immediately
     * invokes independent direct IR32 verification and native emission. */
    jmp r242_emit_ir32
