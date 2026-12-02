/* R242 proposed versioned Machine IR transport (KRMIR242/KRMTYP42).
 * Emitter from fully verified KRMAC178/KRMTYP78. The new format has 32-bit
 * first/count, destination/source IDs, and typed register counts; this
 * exporter does not widen the existing native lowering backend. It retains
 * exactly the validated record semantics and optional string trailer.
 * All buffer writes are preceded by an overflow-safe 64-bit size check.
 * See compiler/machine/WIDE242.md for byte-level wire contract.
 */
.section .text
r242_emit_ir32:
    /* New layout: 16 + F*16 + N*20 +16 + sum(22 + nregs) + literal trailer. */
    mov eax,[rip+nf]
    mov r10,rax
    shl r10,4
    add r10,32
    mov eax,[rip+nr]
    imul rax,rax,20
    add r10,rax
    xor ebx,ebx
.L242_size_fn:
    cmp ebx,[rip+nf]
    jae .L242_size_tail
    lea rsi,[rip+reg_count]
    mov eax,[rsi+rbx*4]
    add r10,rax
    add r10,22
    inc ebx
    jmp .L242_size_fn
.L242_size_tail:
    mov eax,[rip+string_size]
    test eax,eax
    jz .L242_size_valid
    add rax,12
    add r10,rax
.L242_size_valid:
    cmp r10,MAX_OUTPUT
    ja r239_output_capacity
    mov [rip+r242_expected_bytes],r10d
    lea rdi,[rip+outbuf]
    mov rax,0x32343252494d524b  /* KRMIR242 */
    stosq
    mov eax,[rip+nf]
    stosd
    mov eax,[rip+nr]
    stosd
    xor ebx,ebx
.L242_dir:
    cmp ebx,[rip+nf]
    jae .L242_records
    lea rsi,[rip+inbuf+16]
    lea rsi,[rsi+rbx*8]
    movzx eax,word ptr [rsi]
    stosd                   /* first: u32 */
    movzx eax,word ptr [rsi+2]
    stosd                   /* count: u32 */
    movzx eax,byte ptr [rsi+4]
    stosd                   /* argc: u32 */
    xor eax,eax
    stosd                   /* reserved zero */
    inc ebx
    jmp .L242_dir
.L242_records:
    mov esi,[rip+instbase]
    lea rax,[rip+inbuf]
    add rsi,rax
    xor ebx,ebx
.L242_record_loop:
    cmp ebx,[rip+nr]
    jae .L242_types
    mov al,[rsi]
    stosb
    mov al,[rsi+11]
    stosb
    xor eax,eax
    stosw                   /* two reserved bytes */
    movzx eax,word ptr [rsi+1]
    stosd
    movzx eax,word ptr [rsi+3]
    stosd
    movzx eax,word ptr [rsi+5]
    stosd
    mov eax,[rsi+7]
    stosd
    add rsi,12
    inc ebx
    jmp .L242_record_loop
.L242_types:
    mov rax,0x32345059544d524b /* KRMTYP42 */
    stosq
    mov eax,[rip+nf]
    stosd
    mov eax,[rip+nr]
    stosd
    xor ebx,ebx
.L242_type_loop:
    cmp ebx,[rip+nf]
    jae .L242_strings
    lea rsi,[rip+ret_tag]
    mov al,[rsi+rbx]
    stosb
    /* The 16 ABI tags precede the per-function register tag array. */
    lea rdx,[rip+tagptr]
    mov rsi,[rdx+rbx*8]
    sub rsi,18          /* original tags start at tagptr-18 */
    mov ecx,16
    rep movsb
    lea rsi,[rip+reg_count]
    mov eax,[rsi+rbx*4]
    stosd               /* vreg tags count now u32 */
    mov ecx,eax
    lea rdx,[rip+tagptr]
    mov rsi,[rdx+rbx*8]
    rep movsb
    xor eax,eax
    stosb
    inc ebx
    jmp .L242_type_loop
.L242_strings:
    mov rsi,[rip+stringbase]
    test rsi,rsi
    jz .L242_finish
    sub rsi,12
    mov ecx,[rip+string_size]
    add ecx,12
    rep movsb
.L242_finish:
    lea rax,[rip+outbuf]
    sub rdi,rax
    cmp edi,[rip+r242_expected_bytes]
    jne fail_bad
    mov [rip+output_size],edi
    cmp dword ptr [rip+r247_source_wide],0
    je r222_publish
    /* The finished IR32 packet is in outbuf. Copy to the independent input
     * region BEFORE native emission reuses outbuf for executable bytes. */
    cmp edi,MAX_INPUT
    ja r239_input_capacity
    mov ecx,edi
    mov r8d,edi
    lea rsi,[rip+outbuf]
    lea rdi,[rip+inbuf]
    rep movsb
    lea r12,[rip+inbuf]
    mov dword ptr [rip+r222_mode],0
    mov dword ptr [rip+r242_export],0
    cmp dword ptr [rip+c294_mode],0
    jne r294_compile_ir32
    jmp r246_compile_ir32
.section .bss
r242_export: .skip 4
r242_expected_bytes: .skip 4

/* R242 32-bit IR importer. Called only for KRMIR242 input.
 * All fields are range checked before reducing to KRMAC178 and the resulting
 * packet is passed through the *existing* typed + CFG + definite-assignment
 * verifiers. Genuine IDs/counts beyond the legacy limits reject cleanly;
 * they must not be silently truncated into executable code.
 * in: r12 input buffer, r8d input byte count; out: same buffer, r8d new size.
 */
.section .text
r242_import_ir32:
    lea r14,[r12+r8]
    cmp r8d,32
    jb fail_bad
    mov r9d,[r12+8]                /* function count */
    mov r10d,[r12+12]              /* record count */
    test r9d,r9d
    jz fail_bad
    cmp r9d,KRU_MAX_FUNCTIONS
    ja r238_function_capacity
    test r10d,r10d
    jz fail_bad
    cmp r10d,65535
    ja fail_bad                    /* old backend cannot represent it */
    mov eax,r9d
    shl rax,4
    add rax,16
    mov edx,r10d
    imul rdx,rdx,20
    add rax,rdx
    lea rdx,[r12+rax+16]
    cmp rdx,r14
    ja fail_bad
    /* R262: Every converted directory (8 vs 16), record (12 vs 20),
     * and typed function block (20+regs vs 22+regs) is smaller than its
     * IR32 original. The two headers and optional string trailer are the
     * same size. Therefore any structurally bounded packet whose raw bytes
     * already fit MAX_OUTPUT can NEVER overrun outbuf. Skip the second
     * type-table scan in that common case; the normal importer continues
     * validating all fields before publishing an executable. */
    cmp r8d,MAX_OUTPUT
    jbe .L262_preflight_complete
    /* R262: strict output-capacity preflight BEFORE the first store. The
     * compatibility import shrinks record and directory entries, but its
     * type arrays may still exceed the selected output arena when input
     * and output resource profiles differ. A post-write capacity check is
     * too late: it allows hostile IR32 to overwrite adjacent .bss state.
     *
     * Converted size: 32 + 8*F + 12*N + sum(20 + register_count[F])
     *                 + optional(12 + string_bytes).
     * The probe has only bounded reads from the input and uses u64 math.
     * It never touches the output arena. Later parsing still validates all
     * semantic fields and the final byte count independently. */
    mov eax,r9d
    shl rax,4
    lea rsi,[r12+rax+16]
    mov eax,r10d
    imul rax,rax,20
    add rsi,rax
    lea rax,[rsi+16]
    cmp rax,r14
    ja fail_bad
    movabs rax,0x32345059544d524b /* KRMTYP42 */
    cmp qword ptr [rsi],rax
    jne fail_bad
    cmp dword ptr [rsi+8],r9d
    jne fail_bad
    cmp dword ptr [rsi+12],r10d
    jne fail_bad
    add rsi,16
    mov eax,r9d
    imul rax,rax,28
    mov rdi,rax
    mov eax,r10d
    imul rax,rax,12
    add rdi,rax
    add rdi,32
    xor ebx,ebx
.L262_type_size:
    cmp ebx,r9d
    jae .L262_optional_string
    lea rax,[rsi+22]
    cmp rax,r14
    ja fail_bad
    mov ecx,[rsi+17]
    test ecx,ecx
    jz fail_bad
    cmp ecx,65535
    ja fail_bad
    lea rax,[rsi+rcx+22]
    cmp rax,r14
    ja fail_bad
    add rdi,rcx
    cmp rdi,MAX_OUTPUT
    ja r239_output_capacity
    mov rsi,rax
    inc ebx
    jmp .L262_type_size
.L262_optional_string:
    cmp rsi,r14
    je .L262_size_complete
    lea rax,[rsi+12]
    cmp rax,r14
    ja fail_bad
    movabs rax,0x37385254534d524b /* KRMSTR87 */
    cmp qword ptr [rsi],rax
    jne fail_bad
    mov ecx,[rsi+8]
    test ecx,ecx
    jz fail_bad
    cmp ecx,KRU_MAX_STRING_BYTES
    ja r239_string_capacity
    lea rax,[rsi+rcx+12]
    cmp rax,r14
    jne fail_bad
    add rdi,rcx
    add rdi,12
.L262_size_complete:
    cmp rdi,MAX_OUTPUT
    ja r239_output_capacity
    cmp rdi,MAX_INPUT
    ja r239_input_capacity
    /* Read-only preflight complete: the old format can now be materialized
     * without an unchecked write past outbuf, even under asymmetric caps. */
.L262_preflight_complete:
    lea r13,[r12+16]
    lea rdi,[rip+outbuf]
    mov rax,0x38373143414d524b /* KRMAC178 */
    stosq
    mov eax,r9d
    stosd
    mov eax,r10d
    stosd
    xor ebx,ebx
    xor r11d,r11d                 /* expected next-record ordinal */
.L242_import_dir:
    cmp ebx,r9d
    jae .L242_import_dir_done
    mov eax,[r13]                /* 32-bit first */
    cmp eax,r11d
    jne fail_bad
    cmp eax,65535
    ja fail_bad
    stosw
    mov eax,[r13+4]              /* 32-bit count */
    test eax,eax
    jz fail_bad
    cmp eax,32767
    ja fail_bad
    add r11d,eax
    cmp r11d,r10d
    ja fail_bad
    stosw
    mov eax,[r13+8]              /* 32-bit argc */
    cmp eax,16
    ja fail_bad
    test ebx,ebx
    jnz .L242_import_helper
    cmp eax,1
    ja fail_bad
.L242_import_helper:
    stosd                         /* old 1-byte argc + 3 reserved zero */
    cmp dword ptr [r13+12],0
    jne fail_bad
    add r13,16
    inc ebx
    jmp .L242_import_dir
.L242_import_dir_done:
    cmp r11d,r10d
    jne fail_bad
    xor ebx,ebx
.L242_import_record:
    cmp ebx,r10d
    jae .L242_import_type_head
    cmp word ptr [r13+2],0
    jne fail_bad
    mov al,[r13]
    stosb
    mov eax,[r13+4]
    cmp eax,65535
    ja fail_bad
    stosw
    mov eax,[r13+8]
    cmp eax,65535
    ja fail_bad
    stosw
    mov eax,[r13+12]
    cmp eax,65535
    ja fail_bad
    stosw
    mov eax,[r13+16]
    stosd
    mov al,[r13+1]
    stosb
    add r13,20
    inc ebx
    jmp .L242_import_record
.L242_import_type_head:
    mov rax,0x32345059544d524b /* KRMTYP42 */
    cmp qword ptr [r13],rax
    jne fail_bad
    mov eax,[r13+8]
    cmp eax,r9d
    jne fail_bad
    mov eax,[r13+12]
    cmp eax,r10d
    jne fail_bad
    add r13,16
    mov rax,0x38375059544d524b /* KRMTYP78 */
    stosq
    mov eax,r9d
    stosd
    mov eax,r10d
    stosd
    xor ebx,ebx
.L242_import_type_loop:
    cmp ebx,r9d
    jae .L242_import_strings
    lea rax,[r13+21]
    cmp rax,r14
    ja fail_bad
    mov eax,[r13+17]
    test eax,eax
    jz fail_bad
    cmp eax,65535
    ja fail_bad
    lea rdx,[r13+rax+22]
    cmp rdx,r14
    ja fail_bad
    cmp byte ptr [rdx-1],0
    jne fail_bad
    mov rsi,r13
    mov ecx,17
    rep movsb
    mov eax,[r13+17]
    stosw
    mov ecx,eax
    inc ecx
    lea rsi,[r13+21]
    rep movsb
    mov r13,rdx
    inc ebx
    jmp .L242_import_type_loop
.L242_import_strings:
    cmp r13,r14
    je .L242_import_finish
    lea rax,[r13+12]
    cmp rax,r14
    ja fail_bad
    mov rax,0x37385254534d524b /* KRMSTR87 */
    cmp qword ptr [r13],rax
    jne fail_bad
    mov ecx,[r13+8]
    test ecx,ecx
    jz fail_bad
    cmp ecx,KRU_MAX_STRING_BYTES
    ja r239_string_capacity
    lea rax,[r13+rcx+12]
    cmp rax,r14
    jne fail_bad
    add ecx,12
    mov rsi,r13
    rep movsb
.L242_import_finish:
    lea rax,[rip+outbuf]
    sub rdi,rax
    cmp rdi,MAX_INPUT
    ja r239_input_capacity
    mov r8d,edi
    mov rsi,rax
    lea rdi,[rip+inbuf]
    mov ecx,r8d
    rep movsb
    ret
