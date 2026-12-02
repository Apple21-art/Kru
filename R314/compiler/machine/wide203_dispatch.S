/* R203/R204: actual runtime x86 CPU-feature dispatch for unsigned popcount.
 * 80 popcnt32(u32)->i32; 81 popcnt64(u64)->i32.
 * R204 loads once-initialized process feature bits before executing POPCNT.
 * The fallback uses baseline x86-64 scalar SWAR, no SSE4.2/AVX/BMI.
 * An opt-in --baseline compilation omits CPUID and POPCNT altogether.
 * All emitted instruction bytes are independent of vendor; CF is preserved
 * between BT and the JNC even as the original operand and RBX are restored.
 */
.section .text
ws203_popcnt32:
    mov edi,80
    mov esi,1
    mov edx,4
    jmp ws_float_cast_core189
ws203_popcnt64:
    mov edi,81
    mov esi,1
    mov edx,3
    jmp ws_float_cast_core189
ws203_ctz32:
    mov edi,82
    mov esi,1
    mov edx,4
    jmp ws_float_cast_core189
ws203_ctz64:
    mov edi,83
    mov esi,1
    mov edx,3
    jmp ws_float_cast_core189

gen203_popcnt:
    call emit_load_a_peep
    cmp dword ptr [rip+r203_force_baseline],0
    jne .L203_software_only
    /* Cached CPUID bit 23 from the process-wide RW ELF page. BT leaves CF. */
    BYTE 0x0f; BYTE 0xba; BYTE 0x25 /* BT [RIP+rel32],23 */
    mov eax,0x20000000
    call record_fixup
    BYTE 23                       /* bt dword [rbp-offset],23 */
    BYTE 0x0f; BYTE 0x83         /* jnc portable fallback */
    push r15                      /* compiler-time JNC rel32 location */
    mov dword ptr [r15],0
    add r15,4
    BYTE 0xf3; BYTE 0x48; BYTE 0x0f; BYTE 0xb8; BYTE 0xc0 /* popcnt */
    BYTE 0xe9
    push r15                      /* compiler-time JMP rel32 location */
    mov dword ptr [r15],0
    add r15,4
    mov rcx,[rsp+8]
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    call gen203_swar64
    /* Patch fast-path jump to the common store. */
    pop rcx
    pop rdx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    jmp gen_store
.L203_software_only:
    call gen203_swar64
    jmp gen_store

/* Ctz(0) is defined as the input width. BMI1 TZCNT handles zero, but
 * a legacy processor decodes F3 0F BC as BSF (undefined output on zero).
 * Thus TZCNT must only execute after testing CPUID.07H:EBX.BMI1[3]. */
gen203_ctz:
    call emit_load_a_peep
    cmp dword ptr [rip+r203_force_baseline],0
    jne .L203_ctz_baseline
    BYTE 0x0f; BYTE 0xba; BYTE 0x25 /* BT [RIP+rel32],3 */
    mov eax,0x20000004
    call record_fixup
    BYTE 3                       /* bt dword [rbp-offset+4],3 */
    BYTE 0x0f; BYTE 0x83         /* jnc fallback */
    push r15
    mov dword ptr [r15],0
    add r15,4
    cmp r10d,82
    je .L203_tzcnt32
    BYTE 0xf3; BYTE 0x48; BYTE 0x0f; BYTE 0xbc; BYTE 0xc0
    jmp .L203_tzcnt_join
.L203_tzcnt32:
    BYTE 0xf3; BYTE 0x0f; BYTE 0xbc; BYTE 0xc0
.L203_tzcnt_join:
    BYTE 0xe9
    push r15
    mov dword ptr [r15],0
    add r15,4
    mov rcx,[rsp+8]
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    call gen203_bsf_fallback
    pop rcx
    pop rdx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    jmp gen_store
.L203_ctz_baseline:
    call gen203_bsf_fallback
    jmp gen_store

/* The legacy BSF encoding is safe only for a nonzero operand.
 * Explicitly handle zero before invoking it and store width exactly. */
gen203_bsf_fallback:
    BYTE 0x48; BYTE 0x85; BYTE 0xc0  /* test rax,rax */
    BYTE 0x0f; BYTE 0x84              /* jz zero */
    push r15
    mov dword ptr [r15],0
    add r15,4
    cmp r10d,82
    je .L203_bsf32
    BYTE 0x48; BYTE 0x0f; BYTE 0xbc; BYTE 0xc0  /* bsf rax,rax */
    jmp .L203_bsfjoin
.L203_bsf32:
    BYTE 0x0f; BYTE 0xbc; BYTE 0xc0  /* bsf eax,eax */
.L203_bsfjoin:
    BYTE 0xe9
    push r15
    mov dword ptr [r15],0
    add r15,4
    mov rcx,[rsp+8]
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    BYTE 0xb8
    mov eax,64
    cmp r10d,82
    jne .L203_bsf_width
    mov eax,32
.L203_bsf_width:
    DWORD_EAX
    pop rcx
    pop rdx
    mov rax,r15
    sub rax,rcx
    sub rax,4
    mov [rcx],eax
    ret

/* Detect live bit-count records, once per function (post-DCE). */
r203_analyze:
    mov dword ptr [rip+r203_has_popcnt],0
    cmp dword ptr [rip+r203_force_baseline],0
    jne .L203_analyze_done
    lea rsi,[rip+first_rec]
    mov r8d,[rsi+rbx*4]
    lea rsi,[rip+end_rec]
    mov r9d,[rsi+rbx*4]
.L203_analyze_next:
    cmp r8d,r9d
    jae .L203_analyze_done
    lea rsi,[rip+o182_dead]
    cmp byte ptr [rsi+r8],0
    jne .L203_analyze_advance
    mov eax,r8d
    call rec_address
    movzx ecx,byte ptr [rax]
    cmp ecx,80
    je .L203_analyze_found
    cmp ecx,81
    je .L203_analyze_found
    cmp ecx,82
    je .L203_analyze_found
    cmp ecx,83
    je .L203_analyze_found
.L203_analyze_advance:
    inc r8d
    jmp .L203_analyze_next
.L203_analyze_found:
    mov dword ptr [rip+r203_has_popcnt],1
.L203_analyze_done:
    ret

/* R204: CPU flags are initialized once in _start and read from the
 * separately mapped feature page. No function prologue work remains. */
r203_emit_init:
    ret

/* SWAR popcount for *zero-extended* u32 or full-width u64 in RAX. 
 * x = x-((x>>1)&0x555..); x=(x&0x333..)+((x>>2)&0x333..);
 * x=(x+(x>>4))&0x0f0f..; count=(x*0x0101..)>>56.
 * Inputs with arbitrary top bits work, including 0 and UINT64_MAX. */
gen203_swar64:
    BYTE 0x48; BYTE 0x89; BYTE 0xc1 /* mov rcx,rax */
    BYTE 0x48; BYTE 0xd1; BYTE 0xe9 /* shr rcx,1 */
    BYTE 0x48; BYTE 0xba          /* movabs rdx,0x5555555555555555 */
    mov rax,0x5555555555555555
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x21; BYTE 0xd1 /* and rcx,rdx */
    BYTE 0x48; BYTE 0x29; BYTE 0xc8 /* sub rax,rcx */
    BYTE 0x48; BYTE 0x89; BYTE 0xc1 /* mov rcx,rax */
    BYTE 0x48; BYTE 0xc1; BYTE 0xe9; BYTE 2 /* shr rcx,2 */
    BYTE 0x48; BYTE 0xba
    mov rax,0x3333333333333333
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x21; BYTE 0xd0 /* and rax,rdx */
    BYTE 0x48; BYTE 0x21; BYTE 0xd1 /* and rcx,rdx */
    BYTE 0x48; BYTE 0x01; BYTE 0xc8 /* add rax,rcx */
    BYTE 0x48; BYTE 0x89; BYTE 0xc1 /* mov rcx,rax */
    BYTE 0x48; BYTE 0xc1; BYTE 0xe9; BYTE 4 /* shr rcx,4 */
    BYTE 0x48; BYTE 0x01; BYTE 0xc8 /* add rax,rcx */
    BYTE 0x48; BYTE 0xba
    mov rax,0x0f0f0f0f0f0f0f0f
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x21; BYTE 0xd0 /* and rax,rdx */
    BYTE 0x48; BYTE 0xba
    mov rax,0x0101010101010101
    mov [r15],rax
    add r15,8
    BYTE 0x48; BYTE 0x0f; BYTE 0xaf; BYTE 0xc2 /* imul rax,rdx */
    BYTE 0x48; BYTE 0xc1; BYTE 0xe8; BYTE 56 /* shr rax,56 */
    ret

.section .bss
.p2align 2
r203_force_baseline: .skip 4
r203_has_popcnt: .skip 4
r203_flag_offset: .skip 4
