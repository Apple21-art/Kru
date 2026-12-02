/* R294: pruned typed SSA construction and direct scalar CFG emission.
 * One zero-argument function, i32/u32/i64/u64. Real backedge PHIs,
 * edge-specific parallel copies, per-definition stack homes; no fallback.
 * Tables are bounded and all hostile input is checked before publication.
 * The mature frontend is reused; this emitter never calls its codegen.
 */
.intel_syntax noprefix
.equ C303_PARAM,240
.equ C303_ARG,241
.equ C303_CALL,242
.equ C303_ENTRY,243
.equ C305_RAW_RECORDS,1024
.equ C294_N,2048         /* normalized module records including explicit arguments */
.equ C294_V,1024
.equ C294_B,256
.equ C294_CELLS,65536    /* shared per-table cell capacity across all graph shapes */
.equ C294_OUT,8388608
.section .bss
.balign 4096
c303_workspace_begin:
.ifdef KRU_R314_ARRAYS
c314_bounds_trap: .skip 8
.endif
.ifdef KRU_R313_DIV
c313_div_trap_end: .skip 4  /* offset + 1 of first division trap, per function */
.endif
c294_mode: .skip 4
c294_n: .skip 4
c294_v: .skip 4
c294_b: .skip 4
c294_slots: .skip 4
c294_phis: .skip 4
c294_edges: .skip 4
c294_ret: .skip 4
c294_tags: .skip 8
c294_records: .skip 8
c294_changed: .skip 4
c294_fixn: .skip 4
c294_block: .skip 4
c294_index: .skip 4
c294_succ: .skip 4
c294_falsepatch: .skip 4
c294_output_size: .skip 4
c294_fd: .skip 4
c294_dir: .skip 4096
c294_procfd: .skip 64
c294_leader: .skip C294_N+1
c294_owner: .skip C294_N*4
/* Five u32 fields: first, end, nonzero/fallthrough, zero, reachable. */
c294_blocks: .skip C294_B*20
c294_ua: .skip C294_N*4
c294_ub: .skip C294_N*4
c294_dv: .skip C294_N*4
/* Canonical SSA records {opcode, definition, useA, useB, immediate}. */
c294_ssa: .skip C294_N*20
c294_use: .skip C294_CELLS
c294_def: .skip C294_CELLS
c294_live: .skip C294_CELLS
c294_phi: .skip C294_CELLS*4
c294_out: .skip C294_CELLS*4
c294_state: .skip C294_V*4
c294_alias: .skip (C294_CELLS+C294_N+1)*4
c294_home: .skip (C294_CELLS+C294_N+1)*4
c294_homes: .skip 4
c294_candidate: .skip 4
c294_stag: .skip C294_CELLS+C294_N+1
c294_offsets: .skip C294_B*4
c294_fixpos: .skip C294_B*2*4
c294_fixtarget: .skip C294_B*2*4
.balign 16
c294_output: .skip C294_OUT
.section .rodata
c294_elf:
.byte 0x7f,0x45,0x4c,0x46,2,1,1,0
.quad 0
.word 2,62
.long 1
.quad 0x400100,64,0
.long 0
.word 64,56,2,0,0,0
.long 1,5
.quad 0,0x400000,0x400000,0,0,4096
.long 0x6474e551,6
.quad 0,0,0,0,0,16
.zero 80
c294_elf_end:
c294_ssamagic: .ascii "KSSA294!"
/* Emitted syscall snippets: stack slot zero is private byte scratch.
 * No absolute pointers, extra ISA, libc, or compile-time input effects. */
c294_getc:
    xor eax,eax
    xor edi,edi
    mov rsi,r12
    mov edx,1
    syscall
    cmp eax,-4
    je c294_getc
    cmp eax,1
    jne 1f
    movzx eax,byte ptr [r12]
    jmp 2f
1:  mov eax,-1
2:
c294_getc_end:
c294_putc:
    cmp eax,255
    jbe 1f
    mov edi,101
    mov eax,60
    syscall
1:  mov [r12],al
    mov edi,1
    mov rsi,r12
    mov edx,1
2:  mov eax,1
    syscall
    cmp eax,-4
    je 2b
c294_putc_end:
.section .text
.macro C294_BYTE imm
    mov byte ptr [r15],\imm
    inc r15
.endm
.macro C294_DWORD reg
    mov dword ptr [r15],\reg
    add r15,4
.endm
/* Input r12=IR32, r8d=byte count; shares verified native publication only. */
r294_compile_ir32:
    cmp r8d,71
    jb c294_bad
    mov rax,0x32343252494d524b
    cmp [r12],rax
    jne c294_bad
    cmp dword ptr [r12+8],1
    jne c303_module
    /* Preserve the existing single-function ELF/packet formats; a recursive
     * zero-argument entry still needs a real frame and a return address. */
    mov ecx,[r12+12]
    cmp ecx,C305_RAW_RECORDS
    ja c294_bad
    imul eax,ecx,20
    add eax,32
    cmp eax,r8d
    ja c294_bad
    lea rsi,[r12+32]
1:  test ecx,ecx
    jz 2f
    cmp byte ptr [rsi],5
    je c303_module
    add rsi,20
    dec ecx
    jmp 1b
2:
    mov eax,[r12+12]
    test eax,eax
    jz c294_bad
    cmp eax,C305_RAW_RECORDS
    ja c294_bad
    mov [rip+c294_n],eax
    mov [rip+c294_slots],eax
    cmp dword ptr [r12+16],0
    jne c294_bad
    cmp [r12+20],eax
    jne c294_bad
    cmp qword ptr [r12+24],0
    jne c294_bad
    imul rax,rax,20
    lea r13,[r12+32]
    mov [rip+c294_records],r13
    lea r14,[r13+rax]
    lea rdx,[r12+r8]
    lea rax,[r14+39]
    cmp rax,rdx
    ja c294_bad
    mov rax,0x32345059544d524b
    cmp [r14],rax
    jne c294_bad
    cmp dword ptr [r14+8],1
    jne c294_bad
    mov eax,[rip+c294_n]
    cmp [r14+12],eax
    jne c294_bad
    movzx eax,byte ptr [r14+16]
    cmp eax,1
    jb c294_bad
    cmp eax,4
    ja c294_bad
    mov [rip+c294_ret],eax
    lea rsi,[r14+17]
    mov ecx,16
1:  cmp byte ptr [rsi],0
    jne c294_bad
    inc rsi
    loop 1b
    mov eax,[r14+33]
    test eax,eax
    jz c294_bad
    cmp eax,C294_V
    ja c294_bad
    mov [rip+c294_v],eax
    lea rsi,[r14+37]
    mov [rip+c294_tags],rsi
    lea rcx,[rsi+rax+1]
    cmp rcx,rdx
    jne c294_bad
    cmp byte ptr [rcx-1],0
    jne c294_bad
    mov ecx,eax
1:  movzx eax,byte ptr [rsi]
    dec eax
    cmp eax,3
    ja c294_bad
    inc rsi
    loop 1b
    /* Validate all records and operand types, including dead blocks. */
    xor ebx,ebx
    lea rdi,[rip+c294_leader]
    mov byte ptr [rdi],1
c294_validate:
    cmp ebx,[rip+c294_n]
    jae c294_build_blocks
    imul rax,rbx,20
    mov r14,[rip+c294_records]
    add r14,rax
    lea r15,[rip+c294_ssa]
    add r15,rax
    cmp byte ptr [r14+1],0
    jne c294_bad
    cmp word ptr [r14+2],0
    jne c294_bad
    movzx r10d,byte ptr [r14]
    mov [r15],r10d
    mov eax,[r14+16]
    mov [r15+16],eax
    cmp r10d,C303_PARAM
    jae c303_validate_private
    cmp r10d,6
    je c294_vret
    cmp r10d,7
    je c294_vjmp
    cmp r10d,8
    je c294_vbrz
    mov eax,[r14+4]
    call c294_tag
    mov r9d,eax
    lea rdx,[rip+c294_dv]
    mov eax,[r14+4]
    inc eax
    mov [rdx+rbx*4],eax
    lea eax,[ebx+1]
    mov [r15+4],eax
    lea rdx,[rip+c294_stag]
    mov [rdx+rax],r9b
    cmp r10d,1
    je c294_vconst
    cmp r10d,25
    je c294_vhigh
    cmp r10d,43
    je c294_vgetc
.ifdef KRU_R314_ARRAYS
    cmp r10d,112
    jne .L314_validate_other
    mov eax,[r14+16]
    dec eax
    cmp eax,WS265_MAX_FIELDS-1
    ja c294_bad
    jmp .L314_validate_unary
.L314_validate_other:
.endif
    cmp dword ptr [r14+16],0
    jne c294_bad
.ifdef KRU_R314_ARRAYS
.L314_validate_unary:
.endif
    mov eax,[r14+8]
    call c294_tag
    mov r11d,eax
    mov eax,[r14+8]
    inc eax
    lea rdx,[rip+c294_ua]
    mov [rdx+rbx*4],eax
    cmp r10d,11
    je c294_vcopy
.ifdef KRU_R314_ARRAYS
    cmp r10d,112
    je c294_vputc
.endif
    cmp r10d,38
    je c294_vputc
    mov eax,[r14+12]
    call c294_tag
    cmp eax,r11d
    jne c294_bad
    mov eax,[r14+12]
    inc eax
    lea rdx,[rip+c294_ub]
    mov [rdx+rbx*4],eax
    cmp r10d,9
    je c294_veq
    cmp r10d,14
    je c294_veq
    cmp r10d,12
    je c294_vslt32
    cmp r10d,24
    je c294_vslt64
    cmp r10d,37
    je c294_vult32
    cmp r10d,33
    je c294_vult64
    cmp r9d,r11d
    jne c294_bad
.ifdef KRU_R313_DIV
    cmp r10d,35
    jne .L313_other_binary
    cmp r9d,3                 /* unsigned 64-bit result and both inputs */
    jne c294_bad
    jmp c294_vnext
.L313_other_binary:
.endif
    cmp r10d,22
    je c294_vbit32
    cmp r10d,23
    je c294_vbit32
    cmp r10d,41
    je c294_vbit32
    cmp r10d,29
    je c294_vshift64
    cmp r10d,30
    je c294_vshift64
    cmp r10d,34
    je c294_vshift64
    cmp r10d,2
    jb c294_bad
    cmp r10d,4
    jbe c294_vnext
    cmp r10d,19
    jb c294_bad
    cmp r10d,21
    jbe c294_vbit32
    cmp r10d,26
    jb c294_bad
    cmp r10d,28
    ja c294_bad
c294_vshift64:
    cmp r9d,2
    je c294_vnext
    cmp r9d,3
    jne c294_bad
    jmp c294_vnext
c294_vbit32:
    cmp r9d,1
    je c294_vnext
    cmp r9d,4
    jne c294_bad
    jmp c294_vnext
c294_vhigh:
    cmp r9d,2
    je c294_vconst
    cmp r9d,3
    jne c294_bad
c294_vconst:
    cmp qword ptr [r14+8],0
    jne c294_bad
    jmp c294_vnext
c294_vgetc:
    cmp r9d,1
    jne c294_bad
    cmp dword ptr [r14+16],0
    jne c294_bad
    jmp c294_vconst
c294_vcopy:
    cmp r9d,r11d
    jne c294_bad
    cmp dword ptr [r14+12],0
    jne c294_bad
    jmp c294_vnext
c294_vputc:
    cmp r9d,1
    jne c294_bad
    cmp r11d,1
    jne c294_bad
    cmp dword ptr [r14+12],0
    jne c294_bad
    jmp c294_vnext
c294_vslt32:
    cmp r11d,1
    jne c294_bad
    jmp c294_veq
c294_vslt64:
    cmp r11d,2
    jne c294_bad
    jmp c294_veq
c294_vult32:
    cmp r11d,4
    jne c294_bad
    jmp c294_veq
c294_vult64:
    cmp r11d,3
    jne c294_bad
c294_veq:
    cmp r9d,1
    jne c294_bad
    jmp c294_vnext
c294_vret:
    cmp qword ptr [r14+8],0
    jne c294_bad
    cmp dword ptr [r14+16],0
    jne c294_bad
    mov eax,[r14+4]
    call c294_tag
    cmp eax,[rip+c294_ret]
    jne c294_bad
    mov eax,[r14+4]
    inc eax
    lea rdx,[rip+c294_ua]
    mov [rdx+rbx*4],eax
    jmp c294_control
c294_vjmp:
    cmp qword ptr [r14+4],0
    jne c294_bad
    cmp dword ptr [r14+12],0
    jne c294_bad
    jmp c294_target
c294_vbrz:
    cmp dword ptr [r14+4],0
    jne c294_bad
    cmp dword ptr [r14+12],0
    jne c294_bad
    mov eax,[r14+8]
    call c294_tag
    cmp eax,1
    jne c294_bad
    mov eax,[r14+8]
    inc eax
    lea rdx,[rip+c294_ua]
    mov [rdx+rbx*4],eax
c294_target:
    mov eax,[r14+16]
    test eax,eax /* entry must have no incoming CFG edges */
    jz c294_bad
    cmp eax,[rip+c294_n]
    jae c294_bad
    lea rdx,[rip+c294_leader]
    mov byte ptr [rdx+rax],1
c294_control:
    lea rdx,[rip+c294_leader]
    mov byte ptr [rdx+rbx+1],1
c294_vnext:
    inc ebx
    jmp c294_validate
c294_tag:
    cmp eax,[rip+c294_v]
    jae c294_bad
    mov rdx,[rip+c294_tags]
    movzx eax,byte ptr [rdx+rax]
    ret
c294_build_blocks:
    mov eax,[rip+c294_n]
    dec eax
    imul rax,rax,20
    mov rdx,[rip+c294_records]
    cmp byte ptr [rdx+rax],6
    jne c294_bad
    xor ebx,ebx
    mov r9d,-1
1:  cmp ebx,[rip+c294_n]
    jae 4f
    lea rdx,[rip+c294_leader]
    cmp byte ptr [rdx+rbx],0
    je 3f
    inc r9d
    cmp r9d,C294_B
    jae c294_bad
    imul rax,r9,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    mov [rdi],ebx
    mov dword ptr [rdi+8],-1
    mov dword ptr [rdi+12],-1
    test r9d,r9d
    jz 3f
    mov [rdi-16],ebx /* predecessor end, +4 in prior block */
3:  lea rdx,[rip+c294_owner]
    mov [rdx+rbx*4],r9d
    inc ebx
    jmp 1b
4:  inc r9d
    mov [rip+c294_b],r9d
    /* Validate before indexing any densely packed block-by-vreg table.
     * Both dimensions already have independent upper bounds. */
    mov eax,r9d
    imul eax,dword ptr [rip+c294_v]
    cmp eax,C294_CELLS
    ja c294_bad
    mov eax,[rip+c294_n]
    mov [rdi+4],eax
    xor ebx,ebx
c294_successors:
    cmp ebx,[rip+c294_b]
    jae c294_reach_start
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    mov eax,[rdi+4]
    dec eax
    imul rax,rax,20
    mov rsi,[rip+c294_records]
    add rsi,rax
    cmp byte ptr [rsi],6
    je 3f
    cmp byte ptr [rsi],7
    je 2f
    lea eax,[ebx+1]
    cmp eax,[rip+c294_b]
    jae c294_bad
    mov [rdi+8],eax
    cmp byte ptr [rsi],8
    jne 3f
    mov eax,[rsi+16]
    lea rdx,[rip+c294_owner]
    mov eax,[rdx+rax*4]
    mov [rdi+12],eax
    jmp 3f
2:  mov eax,[rsi+16]
    lea rdx,[rip+c294_owner]
    mov eax,[rdx+rax*4]
    mov [rdi+8],eax
3:  inc ebx
    jmp c294_successors
c294_reach_start:
    mov dword ptr [rip+c294_blocks+16],1
c294_reach_pass:
    mov dword ptr [rip+c294_changed],0
    xor ebx,ebx
1:  cmp ebx,[rip+c294_b]
    jae 4f
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je 3f
    mov eax,[rdi+8]
    call c294_mark_reach
    mov eax,[rdi+12]
    call c294_mark_reach
3:  inc ebx
    jmp 1b
4:  cmp dword ptr [rip+c294_changed],0
    jne c294_reach_pass
    xor ebx,ebx
    xor r9d,r9d
c294_use_def:
    cmp ebx,[rip+c294_n]
    jae c294_liveness
    lea rdx,[rip+c294_owner]
    mov r9d,[rdx+rbx*4]
    imul rax,r9,20
    lea rdx,[rip+c294_blocks]
    cmp dword ptr [rdx+rax+16],0
    je 3f
    imul r9d,dword ptr [rip+c294_v]
    lea rdx,[rip+c294_ua]
    mov eax,[rdx+rbx*4]
    call c294_mark_use
    lea rdx,[rip+c294_ub]
    mov eax,[rdx+rbx*4]
    call c294_mark_use
    lea rdx,[rip+c294_dv]
    mov eax,[rdx+rbx*4]
    test eax,eax
    jz 3f
    lea ecx,[r9+rax-1]
    lea rdx,[rip+c294_def]
    mov byte ptr [rdx+rcx],1
3:  inc ebx
    jmp c294_use_def
c294_mark_reach:
    cmp eax,-1
    je 2f
    imul rax,rax,20
    lea rdx,[rip+c294_blocks]
    cmp dword ptr [rdx+rax+16],1
    je 2f
    mov dword ptr [rdx+rax+16],1
    mov dword ptr [rip+c294_changed],1
2:  ret
c294_mark_use:
    test eax,eax
    jz 2f
    lea ecx,[r9+rax-1]
    lea rdx,[rip+c294_def]
    cmp byte ptr [rdx+rcx],0
    jne 2f
    lea rdx,[rip+c294_use]
    mov byte ptr [rdx+rcx],1
2:  ret
/* Monotone backwards live-in fixed point; loops need no shape recognizer. */
c294_liveness:
    mov dword ptr [rip+c294_changed],0
    mov ebx,[rip+c294_b]
c294_live_block:
    dec ebx
    js c294_live_done
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je c294_live_block
    mov r9d,ebx
    imul r9d,dword ptr [rip+c294_v]
    xor r10d,r10d
c294_live_var:
    cmp r10d,[rip+c294_v]
    jae c294_live_block
    lea ecx,[r9+r10]
    lea rdx,[rip+c294_use]
    movzx esi,byte ptr [rdx+rcx]
    lea rdx,[rip+c294_def]
    cmp byte ptr [rdx+rcx],0
    jne 3f
    mov eax,[rdi+8]
    call c294_live_succ
    mov eax,[rdi+12]
    call c294_live_succ
3:  lea rdx,[rip+c294_live]
    cmp [rdx+rcx],sil
    je 4f
    mov [rdx+rcx],sil
    mov dword ptr [rip+c294_changed],1
4:  inc r10d
    jmp c294_live_var
c294_live_succ:
    cmp eax,-1
    je 2f
    imul eax,dword ptr [rip+c294_v]
    add eax,r10d
    lea rdx,[rip+c294_live]
    or sil,[rdx+rax]
2:  ret
c294_live_done:
    cmp dword ptr [rip+c294_changed],0
    jne c294_liveness
    /* Entry live-ins imply an undefined value on a reachable path. */
    xor ecx,ecx
    lea rdx,[rip+c294_live]
1:  cmp ecx,[rip+c294_v]
    jae c294_alloc_phi
    cmp byte ptr [rdx+rcx],0
    jne c294_bad
    inc ecx
    jmp 1b
c294_alloc_phi:
    xor ebx,ebx
c294_phi_block:
    cmp ebx,[rip+c294_b]
    jae c294_rename_start
    mov r9d,ebx
    imul r9d,dword ptr [rip+c294_v]
    xor ecx,ecx
1:  cmp ecx,[rip+c294_v]
    jae 3f
    lea eax,[r9+rcx]
    lea rdx,[rip+c294_live]
    cmp byte ptr [rdx+rax],0
    je 2f
    inc dword ptr [rip+c294_slots]
    inc dword ptr [rip+c294_phis]
    mov esi,[rip+c294_slots]
    lea rdx,[rip+c294_phi]
    mov [rdx+rax*4],esi
    mov rdx,[rip+c294_tags]
    movzx eax,byte ptr [rdx+rcx]
    lea rdx,[rip+c294_stag]
    mov [rdx+rsi],al
2:  inc ecx
    jmp 1b
3:  inc ebx
    jmp c294_phi_block
c294_rename_start:
    mov dword ptr [rip+c294_block],0
c294_rename_block:
    mov ebx,[rip+c294_block]
    cmp ebx,[rip+c294_b]
    jae c294_check_edges
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je c294_rename_next
    mov r9d,ebx
    imul r9d,dword ptr [rip+c294_v]
    lea rsi,[rip+c294_phi]
    lea rsi,[rsi+r9*4]
    lea rdi,[rip+c294_state]
    mov ecx,[rip+c294_v]
    rep movsd
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    mov ebx,[rdi]
    mov r11d,[rdi+4]
c294_rename_record:
    cmp ebx,r11d
    jae c294_rename_out
    imul rax,rbx,20
    lea r15,[rip+c294_ssa]
    add r15,rax
    lea rdx,[rip+c294_ua]
    mov eax,[rdx+rbx*4]
    call c294_lookup
    mov [r15+8],eax
    lea rdx,[rip+c294_ub]
    mov eax,[rdx+rbx*4]
    call c294_lookup
    mov [r15+12],eax
    lea rdx,[rip+c294_dv]
    mov eax,[rdx+rbx*4]
    test eax,eax
    jz 2f
    dec eax
    lea rdx,[rip+c294_state]
    lea ecx,[ebx+1]
    mov [rdx+rax*4],ecx
2:  inc ebx
    jmp c294_rename_record
c294_lookup:
    test eax,eax
    jz 2f
    dec eax
    lea rdx,[rip+c294_state]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz c294_bad
2:  ret
c294_rename_out:
    mov eax,[rip+c294_block]
    imul eax,dword ptr [rip+c294_v]
    lea rdi,[rip+c294_out]
    lea rdi,[rdi+rax*4]
    lea rsi,[rip+c294_state]
    mov ecx,[rip+c294_v]
    rep movsd
c294_rename_next:
    inc dword ptr [rip+c294_block]
    jmp c294_rename_block
/* Every reachable incoming PHI operand must exist and match its type.
 * Construction gives local dominance; these checks prove backedge uses. */
c294_check_edges:
    xor ebx,ebx
1:  cmp ebx,[rip+c294_b]
    jae c294_dispatch_output
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je 3f
    mov eax,[rdi+8]
    call c294_check_edge
    mov eax,[rdi+12]
    call c294_check_edge
3:  inc ebx
    jmp 1b
c294_check_edge:
    cmp eax,-1
    je 4f
    inc dword ptr [rip+c294_edges]
    imul eax,dword ptr [rip+c294_v]
    mov r9d,ebx
    imul r9d,dword ptr [rip+c294_v]
    xor ecx,ecx
1:  cmp ecx,[rip+c294_v]
    jae 4f
    lea esi,[rax+rcx]
    lea rdx,[rip+c294_phi]
    mov esi,[rdx+rsi*4]
    test esi,esi
    jz 3f
    lea r10d,[r9+rcx]
    lea rdx,[rip+c294_out]
    mov r10d,[rdx+r10*4]
    test r10d,r10d
    jz c294_bad
    lea rdx,[rip+c294_stag]
    mov r11b,[rdx+r10]
    cmp r11b,[rdx+rsi]
    jne c294_bad
3:  inc ecx
    jmp 1b
4:  ret
c294_dispatch_output:
    cmp dword ptr [rip+c304_has_call],0
    je c304_checked
    jmp c304_plan_function
c304_checked:
    cmp dword ptr [rip+c294_mode],2
    je c294_dump_ssa
    cmp dword ptr [rip+c294_mode],3
    je c295_dump_alloc
    cmp dword ptr [rip+c294_mode],4
    je c297_dump
    jmp c294_emit_elf
/* KSSA294 v1: header 40; B*20 block directory; N*20 SSA records;
 * B rows of V u32 PHI IDs, B rows of V u32 outgoing IDs; V variable
 * type bytes, then slots+1 SSA type bytes (slot zero has type zero).
 * 0 means no definition; block successor -1 means none. */
c294_dump_ssa:
    lea rdi,[rip+c294_output]
    mov rax,[rip+c294_ssamagic]
    stosq
    mov eax,1
    stosd
    mov eax,[rip+c294_n]
    stosd
    mov eax,[rip+c294_v]
    stosd
    mov eax,[rip+c294_b]
    stosd
    mov eax,[rip+c294_slots]
    stosd
    mov eax,[rip+c294_ret]
    stosd
    mov eax,[rip+c294_phis]
    stosd
    mov eax,[rip+c294_edges]
    stosd
    lea rsi,[rip+c294_blocks]
    mov ecx,[rip+c294_b]
    imul ecx,ecx,5
    rep movsd
    lea rsi,[rip+c294_ssa]
    mov ecx,[rip+c294_n]
    imul ecx,ecx,5
    rep movsd
    lea r8,[rip+c294_phi]
    call c294_dump_rows
    lea r8,[rip+c294_out]
    call c294_dump_rows
    mov rsi,[rip+c294_tags]
    mov ecx,[rip+c294_v]
    rep movsb
    lea rsi,[rip+c294_stag]
    mov ecx,[rip+c294_slots]
    inc ecx
    rep movsb
    /* Native publisher treats this as data. */
    mov dword ptr [rip+r222_mode],1
    jmp c294_publish
c294_dump_rows:
    xor ebx,ebx
1:  cmp ebx,[rip+c294_b]
    jae 2f
    mov eax,ebx
    imul eax,dword ptr [rip+c294_v]
    lea rsi,[r8+rax*4]
    mov ecx,[rip+c294_v]
    rep movsd
    inc ebx
    jmp 1b
2:  ret
/* Copy coalescing and trivial-PHI elimination. A PHI may alias one
 * common incoming root, ignoring self-edges. Different incoming roots
 * retain the PHI. No constant guesses or source-vreg stack locations. */
c294_coalesce:
    xor eax,eax
    lea rdx,[rip+c294_alias]
1:  mov [rdx+rax*4],eax
    inc eax
    cmp eax,[rip+c294_slots]
    jbe 1b
c294_alias_pass:
    mov dword ptr [rip+c294_changed],0
    xor ebx,ebx
c294_alias_copies:
    cmp ebx,[rip+c294_n]
    jae c294_alias_phis
    imul rax,rbx,20
    lea rdi,[rip+c294_ssa]
    add rdi,rax
    cmp dword ptr [rdi],11
    jne 2f
    mov eax,[rdi+8]
    test eax,eax /* dead block records have no resolved uses */
    jz 2f
    call c294_root
    lea rdx,[rip+c294_alias]
    mov ecx,[rdi+4]
    cmp [rdx+rcx*4],eax
    je 2f
    mov [rdx+rcx*4],eax
    mov dword ptr [rip+c294_changed],1
2:  inc ebx
    jmp c294_alias_copies
c294_alias_phis:
    xor ebx,ebx
c294_alias_block:
    cmp ebx,[rip+c294_b]
    jae c294_alias_done
    xor r10d,r10d
c294_alias_var:
    cmp r10d,[rip+c294_v]
    jae c294_alias_next_block
    mov eax,ebx
    imul eax,dword ptr [rip+c294_v]
    add eax,r10d
    lea rdx,[rip+c294_phi]
    mov r8d,[rdx+rax*4]
    test r8d,r8d
    jz c294_alias_next_var
    lea rdx,[rip+c294_alias]
    cmp [rdx+r8*4],r8d
    jne c294_alias_next_var
    mov dword ptr [rip+c294_candidate],0
    xor r11d,r11d
c294_alias_pred:
    cmp r11d,[rip+c294_b]
    jae c294_alias_commit
    imul rax,r11,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je 3f
    cmp [rdi+8],ebx
    je 1f
    cmp [rdi+12],ebx
    jne 3f
1:  mov eax,r11d
    imul eax,dword ptr [rip+c294_v]
    add eax,r10d
    lea rdx,[rip+c294_out]
    mov eax,[rdx+rax*4]
    call c294_root
    cmp eax,r8d
    je 3f
    cmp dword ptr [rip+c294_candidate],0
    je 2f
    cmp eax,[rip+c294_candidate]
    jne c294_alias_next_var
2:  mov [rip+c294_candidate],eax
3:  inc r11d
    jmp c294_alias_pred
c294_alias_commit:
    mov eax,[rip+c294_candidate]
    test eax,eax
    jz c294_alias_next_var
    lea rdx,[rip+c294_alias]
    mov [rdx+r8*4],eax
    mov dword ptr [rip+c294_changed],1
c294_alias_next_var:
    inc r10d
    jmp c294_alias_var
c294_alias_next_block:
    inc ebx
    jmp c294_alias_block
c294_alias_done:
    cmp dword ptr [rip+c294_changed],0
    jne c294_alias_pass
    ret
c294_root:
    lea rdx,[rip+c294_alias]
1:  cmp [rdx+rax*4],eax
    je 2f
    mov eax,[rdx+rax*4]
    jmp 1b
2:  ret
c294_emit_elf:
    call c294_coalesce
    call c296_prepare
    call c295_allocate
    call c297_analyze
    cmp dword ptr [rip+c303_active],0
    jne c306_module_return
    call c301_layout
    lea rdi,[rip+c294_output]
    lea rsi,[rip+c294_elf]
    mov ecx,c294_elf_end-c294_elf
    rep movsb
    mov r15,rdi
    /* sub rsp,frame; mov r12,rsp. SSA 0 and V parallel-copy temporaries
     * have disjoint stack homes. Bounded frame < 536 KiB. */
    C294_BYTE 0x48
    C294_BYTE 0x81
    C294_BYTE 0xec
    mov eax,[rip+c295_frame]
    C294_DWORD eax
    C294_BYTE 0x49
    C294_BYTE 0x89
    C294_BYTE 0xe4
c303_body:
    mov dword ptr [rip+c301_position],0
c294_emit_block:
    mov dword ptr [rip+c296_pending],0
    mov ebx,[rip+c301_position]
    cmp ebx,[rip+c294_b]
    jae c294_patch
    lea rdx,[rip+c301_order]
    mov ebx,[rdx+rbx*4]
    mov [rip+c294_block],ebx
    lea rdx,[rip+c297_skip_body]
    cmp byte ptr [rdx+rbx],0
    jne c294_emit_next_block
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je c294_emit_next_block
    mov rax,r15
    lea rdx,[rip+c294_output]
    sub rax,rdx
    lea rdx,[rip+c294_offsets]
    mov [rdx+rbx*4],eax
    imul rax,rbx,72
    lea rdx,[rip+c297_plans]
    cmp dword ptr [rdx+rax+24],0
    jne c297_emit
    mov eax,[rdi]
    mov [rip+c294_index],eax
c294_emit_record:
    mov eax,[rip+c294_index]
    mov ebx,[rip+c294_block]
    imul rdx,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rdx
    cmp eax,[rdi+4]
    jae c294_emit_fallthrough
    imul rax,rax,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    mov r10d,[r14]
    cmp r10d,C303_PARAM
    jae c303_emit_private
    cmp r10d,6
    je c294_emit_return
    cmp r10d,7
    je c294_emit_fallthrough
    cmp r10d,8
    je c294_emit_cond
    cmp r10d,11
    je c294_emit_skip_copy
    mov eax,[r14+4]
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne c294_emit_skip_copy
    lea rdx,[rip+c296_skip]
    cmp byte ptr [rdx+rax],0
    jne c294_emit_skip_copy
    lea rdx,[rip+c294_stag]
    movzx r13d,byte ptr [rdx+rax]
    cmp r10d,1
    je c294_bad
    cmp r10d,25
    je c294_bad
    cmp r10d,43
    je c294_emit_getc
.ifdef KRU_R314_ARRAYS
    cmp r10d,112
    jne .L314_emit_other
    mov eax,[r14+8]
    call c295_load_rax
    call c314_prove_index
    jc c294_emit_store
    lea r9,[rip+c314_bounds_trap]
    call ws314_emit_bounds
    jmp c294_emit_store
.L314_emit_other:
.endif
    cmp r10d,38
    je .L296_putc
    cmp r10d,9
    je c296_emit_compare
    cmp r10d,14
    je c296_emit_compare
    cmp r10d,12
    je c296_emit_compare
    cmp r10d,24
    je c296_emit_compare
    cmp r10d,33
    je c296_emit_compare
    cmp r10d,37
    je c296_emit_compare
.ifdef KRU_R313_DIV
    cmp r10d,35
    je c313_emit_udiv
.endif
    jmp c296_emit_binary
.ifdef KRU_R314_ARRAYS
/* CF set only when the i32 input is already in [0,limit).
 * Exact masked SSA values are nonnegative if *either* constant AND operand
 * is unsigned-less-than the limit. Never transfer the proof through a
 * nontrivial PHI or arithmetic whose range has not been established. */
c314_prove_index:
    mov eax,[r14+8]
    call c294_root
    lea r8,[rip+c296_const]
    cmp byte ptr [r8+rax],0
    jne .L314_check_bound
    test eax,eax
    jz .L314_unknown
    cmp eax,[rip+c294_n]
    ja .L314_unknown                 /* PHI slot */
    dec eax
    imul eax,eax,20
    lea r9,[rip+c294_ssa]
    add r9,rax
    cmp dword ptr [r9],19            /* integer AND in the source width */
    jne .L314_unknown
    mov eax,[r9+8]
    call c294_root
    cmp byte ptr [r8+rax],0
    jne .L314_check_bound
    mov eax,[r9+12]
    call c294_root
    cmp byte ptr [r8+rax],0
    je .L314_unknown
.L314_check_bound:
    lea rdx,[rip+c296_value]
    mov eax,[rdx+rax*8]
    cmp eax,[r14+16]                 /* unsigned < leaves CF set */
    ret
.L314_unknown:
    clc
    ret
.endif
.ifdef KRU_R313_DIV
c313_emit_udiv:
    /* RAX, RCX and RDX are excluded from c295_regs. Both input values
       survive until staged even with output/input reuse or stack homes. */
    mov eax,[r14+8]
    call c295_load_rax
    mov eax,[r14+12]
    call c295_load_rcx
    C294_BYTE 0x48
    C294_BYTE 0x85
    C294_BYTE 0xc9                  /* test rcx,rcx */
    mov eax,[rip+c313_div_trap_end]
    test eax,eax
    jnz .L313_previous_trap
    C294_BYTE 0x75                  /* jnz over the cold diagnostic */
    C294_BYTE r252_integer_panic_end-r252_integer_panic_bytes
    lea rdx,[rip+c294_output]
    mov rax,r15
    sub rax,rdx
    inc eax
    mov [rip+c313_div_trap_end],eax
    lea rsi,[rip+r252_integer_panic_bytes]
    mov ecx,r252_integer_panic_end-r252_integer_panic_bytes
    mov rdi,r15
    rep movsb
    mov r15,rdi
    jmp .L313_quotient
.L313_previous_trap:
    C294_BYTE 0x0f
    C294_BYTE 0x84                  /* jz to this function's first trap */
    lea rdx,[rip+c294_output]
    lea rdx,[rdx+rax-1]
    sub rdx,r15
    sub edx,4
    C294_DWORD edx
.L313_quotient:
    C294_BYTE 0x31
    C294_BYTE 0xd2                  /* xor edx,edx */
    C294_BYTE 0x48
    C294_BYTE 0xf7
    C294_BYTE 0xf1                  /* div rcx, quotient in rax */
    jmp c294_emit_store
.endif
.L296_putc:
    mov eax,[r14+8]
    call c294_load_rax
    jmp c294_emit_putc
c294_emit_getc:
    cmp dword ptr [rip+c303_getc_offset],0
    jne c303_shared_getc
    lea rsi,[rip+c294_getc]
    mov ecx,c294_getc_end-c294_getc
    mov rdi,r15
    rep movsb
    mov r15,rdi
    jmp c294_emit_store
c294_emit_putc:
    cmp dword ptr [rip+c303_putc_offset],0
    jne c303_shared_putc
    lea rsi,[rip+c294_putc]
    mov ecx,c294_putc_end-c294_putc
    mov rdi,r15
    rep movsb
    mov r15,rdi
c294_emit_store:
    mov eax,[r14+4]
    call c294_store_rax
c294_emit_skip_copy:
    inc dword ptr [rip+c294_index]
    jmp c294_emit_record
c294_width_prefix:
    cmp r13d,2
    je 1f
    cmp r13d,3
    jne 2f
1:  C294_BYTE 0x48
2:  ret
c294_load_rax:
    jmp c295_load_rax
c294_load_home:
    C294_BYTE 0x49
    C294_BYTE 0x8b
    C294_BYTE 0x84
    C294_BYTE 0x24
    shl eax,3
    C294_DWORD eax
    ret
c294_store_rax:
    jmp c295_store_rax
c294_store_home:
    C294_BYTE 0x49
    C294_BYTE 0x89
    C294_BYTE 0x84
    C294_BYTE 0x24
    shl eax,3
    C294_DWORD eax
    ret
c294_emit_return:
    mov eax,[r14+8]
    call c294_load_rax
    cmp dword ptr [rip+c303_active],0
    jne c303_epilogue
    C294_BYTE 0x89
    C294_BYTE 0xc7
    C294_BYTE 0xb8
    mov eax,60
    C294_DWORD eax
    C294_BYTE 0x0f
    C294_BYTE 0x05
    jmp c294_emit_next_block
c294_emit_fallthrough:
    mov eax,[rdi+8]
    jmp c296_emit_selected_edge
c294_emit_cond:
    jmp c296_emit_cond
c296_cond_legacy:
    cmp dword ptr [rip+c296_pending],0
    je .L296_plain_cond
    C294_BYTE 0x0f
    mov eax,[rip+c296_pending]
    C294_BYTE al
    mov dword ptr [rip+c296_pending],0
    jmp .L296_cond_patch
.L296_plain_cond:
    mov eax,[r14+8]
    call c294_load_rax
    C294_BYTE 0x85
    C294_BYTE 0xc0
    C294_BYTE 0x0f
    C294_BYTE 0x84
.L296_cond_patch:
    mov rax,r15
    lea rdx,[rip+c294_output]
    sub rax,rdx
    mov [rip+c294_falsepatch],eax
    xor eax,eax
    C294_DWORD eax
    mov eax,[rdi+8]
    call c294_emit_edge
    /* The false branch lands in its own edge-copy block, so critical
     * edges never execute copies belonging to another predecessor. */
    lea rdx,[rip+c294_output]
    mov eax,[rip+c294_falsepatch]
    lea rcx,[rdx+rax]
    mov rax,r15
    sub rax,rcx
    sub eax,4
    mov [rcx],eax
    mov ebx,[rip+c294_block]
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    mov eax,[rdi+rax+12]
    call c294_emit_edge
c294_emit_next_block:
    inc dword ptr [rip+c301_position]
    jmp c294_emit_block
/* R295 schedules real physical-location copies, preserving cycles. */
c294_emit_edge:
    cmp eax,-1
    je c294_bad
    mov [rip+c294_succ],eax
    call c295_schedule_edge
c294_edge_jump:
    C294_BYTE 0xe9
    mov ecx,[rip+c294_fixn]
    cmp ecx,C294_B*2
    jae c294_bad
    mov rax,r15
    lea rdx,[rip+c294_output]
    sub rax,rdx
    lea rdx,[rip+c294_fixpos]
    mov [rdx+rcx*4],eax
    mov eax,[rip+c294_succ]
    lea rdx,[rip+c294_fixtarget]
    mov [rdx+rcx*4],eax
    inc dword ptr [rip+c294_fixn]
    xor eax,eax
    C294_DWORD eax
    ret
c294_patch:
    xor ecx,ecx
1:  cmp ecx,[rip+c294_fixn]
    jae 2f
    lea rdx,[rip+c294_fixpos]
    mov esi,[rdx+rcx*4]
    lea rdx,[rip+c294_fixtarget]
    mov eax,[rdx+rcx*4]
    lea rdx,[rip+c294_offsets]
    mov eax,[rdx+rax*4]
    sub eax,esi
    sub eax,4
    lea rdx,[rip+c294_output]
    mov [rdx+rsi],eax
    inc ecx
    jmp 1b
2:  cmp dword ptr [rip+c303_active],0
    jne c303_finish_code
    lea rdx,[rip+c294_output]
    mov rax,r15
    sub rax,rdx
    mov [rdx+96],rax /* PT_LOAD filesz/memsz */
    mov [rdx+104],rax
    mov rdi,r15
    mov dword ptr [rip+r222_mode],0
/* Atomic no-overwrite publication: anonymous inode, complete writes, final
 * mode, then a single linkat commit. Unsupported filesystems fail closed. */
c294_publish:
    cmp dword ptr [rip+c303_active],0
    jne c303_finish_unit
    lea rsi,[rip+c294_output]
    sub rdi,rsi
    cmp rdi,C294_OUT
    ja c294_bad
    mov [rip+c294_output_size],edi
    mov rsi,[rip+outpath]
    xor ecx,ecx
    mov r9d,-1
1:  cmp ecx,4095
    jae c294_bad
    mov al,[rsi+rcx]
    test al,al
    jz 3f
    cmp al,'/'
    jne 2f
    mov r9d,ecx
2:  inc ecx
    jmp 1b
3:  test ecx,ecx
    jz c294_bad
    lea eax,[r9+1]
    cmp eax,ecx
    je c294_bad
    lea rdi,[rip+c294_dir]
    cmp r9d,-1
    jne 4f
    mov word ptr [rdi],'.'
    jmp 6f
4:  test r9d,r9d
    jnz 5f
    mov word ptr [rdi],'/'
    jmp 6f
5:  mov ecx,r9d
    rep movsb
    mov byte ptr [rdi],0
6:  mov eax,257 /* openat(AT_FDCWD, parent, O_TMPFILE|O_RDWR, 0600) */
    mov edi,-100
    lea rsi,[rip+c294_dir]
    mov edx,0x410002
    mov r10d,0600
    syscall
    test eax,eax
    js fail_io
    mov [rip+c294_fd],eax
    xor r8d,r8d
c294_write:
    cmp r8d,[rip+c294_output_size]
    jae c294_commit_mode
    mov eax,1
    mov edi,[rip+c294_fd]
    lea rsi,[rip+c294_output]
    add rsi,r8
    mov edx,[rip+c294_output_size]
    sub edx,r8d
    syscall
    cmp eax,-4
    je c294_write
    test eax,eax
    jle fail_io
    add r8d,eax
    jmp c294_write
c294_commit_mode:
    mov eax,95
    xor edi,edi
    syscall
    mov r9d,eax
    mov edi,eax
    mov eax,95
    syscall
    mov esi,0755
    cmp dword ptr [rip+c294_mode],1
    je 1f
    mov esi,0644
1:  not r9d
    and esi,r9d
    mov eax,91
    mov edi,[rip+c294_fd]
    syscall
    test eax,eax
    js fail_io
.ifdef C294_TEST_STOP_BEFORE_COMMIT
    mov eax,39
    syscall
    mov edi,eax
    mov esi,19 /* SIGSTOP: deterministic test-only precommit barrier */
    mov eax,62
    syscall
.endif
.ifdef C294_TEST_PROC_LINK
    jmp c294_proc_link
.endif
    mov eax,265 /* linkat(fd, "", AT_FDCWD, output, AT_EMPTY_PATH) */
    mov edi,[rip+c294_fd]
    lea rsi,[rip+c294_empty]
    mov edx,-100
    mov r10,[rip+outpath]
    mov r8d,0x1000
    syscall
    test eax,eax
    jz c294_committed
    /* Unprivileged Linux may require /proc/self/fd + SYMLINK_FOLLOW.
     * The source fd is our private anonymous inode; the destination is
     * still created by atomic linkat and can never replace an entry. */
    cmp eax,-1
    je c294_proc_link
    cmp eax,-2
    je c294_proc_link
    cmp eax,-22
    jne fail_io
c294_proc_link:
    lea rdi,[rip+c294_procfd]
    lea rsi,[rip+c294_proc_prefix]
    mov ecx,14
    rep movsb
    mov eax,[rip+c294_fd]
    lea rsi,[rip+c294_procfd+63]
    mov byte ptr [rsi],0
    mov ecx,10
1:  xor edx,edx
    div ecx
    add dl,'0'
    dec rsi
    mov [rsi],dl
    test eax,eax
    jnz 1b
2:  lodsb
    stosb
    test al,al
    jnz 2b
    mov eax,265
    mov edi,-100
    lea rsi,[rip+c294_procfd]
    mov edx,-100
    mov r10,[rip+outpath]
    mov r8d,0x400
    syscall
    test eax,eax
    js fail_io
c294_committed:
    mov eax,3
    mov edi,[rip+c294_fd]
    syscall
    xor edi,edi
    mov eax,60
    syscall
c294_bad:
    /* Validation failures never enter the publisher. */
    jmp fail_bad

.section .rodata
c294_native_arg: .asciz "--cfg-native"
c294_ssa_arg: .asciz "--cfg-ssa"
.section .text
c294_option_equal:
    xor ecx,ecx
1:  mov dl,[rdi]
    cmp dl,[rsi]
    jne 2f
    inc rdi
    inc rsi
    test dl,dl
    jnz 1b
    inc ecx
2:  ret
c294_option_native:
    mov ecx,1
    jmp c294_option_set
c294_option_ssa:
    mov ecx,2
c294_option_set:
    cmp dword ptr [rip+r246_force],0
    jne fail_usage
    cmp dword ptr [rip+r222_mode],0
    jne fail_usage
    cmp dword ptr [rip+dbg202_enabled],0
    jne fail_usage
    mov [rip+c294_mode],ecx
    mov dword ptr [rip+r246_force],1
    jmp .L203_arg_next

.section .rodata
c294_empty: .asciz ""
c294_proc_prefix: .ascii "/proc/self/fd/"

.include "compiler/machine/wide295_regalloc.S"

.include "compiler/machine/wide296_scalar_opt.S"

.include "compiler/machine/wide297_loops.S"

.include "compiler/machine/wide298_loop_stride.S"

.include "compiler/machine/wide299_gf2.S"
.include "compiler/machine/wide300_operand_reuse.S"
.include "compiler/machine/wide301_layout.S"
.include "compiler/machine/wide302_const_mul.S"
.include "compiler/machine/wide303_calls.S"
