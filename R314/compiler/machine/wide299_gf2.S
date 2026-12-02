/* R299: GF(2)-affine word recurrence fallback. The existing counted-loop
 * shape, positive-stride overflow, effects and escape guards remain shared.
 * Column matrices represent f(x)=A*x XOR c. No external compiler/runtime.
 */
.section .bss
.balign 16
c299_mode: .skip 4
c299_ready: .skip 4
c299_epoch: .skip 4
c299_stamp: .skip (C294_N+1)*4
c299_cols: .skip (C294_N+1)*512
c299_const: .skip (C294_N+1)*8
c299_support: .skip (C294_N+1)*8
c299_plan_cols: .skip C294_B*512
c299_zero: .skip 512
c299_base: .skip 512
c299_tmp: .skip 512
c299_base_c: .skip 8
c299_result_c: .skip 8
c299_power_n: .skip 8
c299_result_ptr: .skip 8
c299_lp: .skip 8
c299_rp: .skip 8
c299_lc: .skip 8
c299_rc: .skip 8
c299_ls: .skip 8
c299_rs: .skip 8
c299_op: .skip 4
c299_shift: .skip 4
c299_work: .skip 4
c299_new_c: .skip 8
c299_dump_records: .skip C294_B*8
c299_lea_patch: .skip 8
c299_loop_start: .skip 8
.section .text
/* The primary affine/bitwise/rotate selector keeps priority. Retry only
 * after it reached the verified body, never bypassing its domain guards. */
c299_try:
    cmp dword ptr [rip+c299_ready],0
    je 2f
    mov eax,[rip+c297_h]
    imul rax,rax,72
    lea rdx,[rip+c297_plans]
    cmp dword ptr [rdx+rax+24],0
    jne 2f
    mov dword ptr [rip+c299_mode],1
    mov ebx,[rip+c297_h]
    call c297_candidate
2:  ret
c299_body:
    mov dword ptr [rip+c299_work],0
    inc dword ptr [rip+c299_epoch]
    lea rdi,[rip+c299_cols]
    xor ecx,ecx
1:  cmp ecx,[rip+c297_width]
    jae 2f
    mov rax,1
    shl rax,cl
    mov [rdi+rcx*8],rax
    inc ecx
    jmp 1b
2:  mov qword ptr [rip+c299_const],0
    mov rax,[rip+c297_mask]
    mov [rip+c299_support],rax
    mov eax,[rip+c297_b]
    imul rax,rax,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    mov r13d,[rdi]
c299_record:
    cmp r13d,[rdi+4]
    jae c299_complete
    imul rax,r13,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    mov eax,[r14]
    cmp eax,7
    je c299_next
    cmp eax,11
    je c299_next
    mov eax,[r14+4]
    test eax,eax
    jz c297_reject
    cmp eax,[rip+c297_back_i]
    je c299_next
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne c299_next
    lea rdx,[rip+c294_stag]
    movzx ecx,byte ptr [rdx+rax]
    cmp ecx,[rip+c297_tag]
    jne c297_reject
    mov eax,[r14]
    mov [rip+c299_op],eax
    inc dword ptr [rip+c299_work]
    cmp eax,19
    jb c297_reject
    cmp eax,30
    jbe 3f
    cmp eax,34
    je 3f
    cmp eax,41
    jne c297_reject
3:  /* Whitelist below excludes comparison/high-word opcodes in this span. */
    cmp eax,24
    je c297_reject
    cmp eax,25
    je c297_reject
    mov eax,[r14+8]
    call c299_get
    test eax,eax
    jz c297_reject
    mov [rip+c299_lp],rsi
    mov [rip+c299_lc],r8
    mov [rip+c299_ls],r9
    mov eax,[r14+12]
    call c299_get
    test eax,eax
    jz c297_reject
    mov [rip+c299_rp],rsi
    mov [rip+c299_rc],r8
    mov [rip+c299_rs],r9
    mov eax,[r14+4]
    shl rax,9
    lea r11,[rip+c299_cols]
    add r11,rax
    mov eax,[rip+c299_op]
    cmp eax,22
    je c299_shift_prepare
    cmp eax,23
    je c299_shift_prepare
    cmp eax,29
    je c299_shift_prepare
    cmp eax,30
    je c299_shift_prepare
    cmp eax,34
    je c299_shift_prepare
    cmp eax,41
    je c299_shift_prepare
    cmp eax,20
    je c299_xor_prepare
    cmp eax,27
    je c299_xor_prepare
    cmp eax,19
    je c299_and_prepare
    cmp eax,26
    je c299_and_prepare
    cmp eax,21
    je c299_or_prepare
    cmp eax,28
    jne c297_reject
c299_or_prepare:
    mov rax,[rip+c299_ls]
    or rax,[rip+c299_lc]
    mov rdx,[rip+c299_rs]
    or rdx,[rip+c299_rc]
    and rax,rdx
    test rax,rax
    jz c299_or_disjoint
    /* A constant mask may overlap: OR masks out affected variable bits. */
    cmp qword ptr [rip+c299_ls],0
    je c299_swap_constant
    cmp qword ptr [rip+c299_rs],0
    jne c297_reject
c299_or_mask:
    mov rax,[rip+c299_rc]
    not rax
    mov [rip+c299_new_c],rax /* column mask */
    mov rax,[rip+c299_lc]
    or rax,[rip+c299_rc]
    mov [rip+c299_result_c],rax
    jmp c299_mask_columns
c299_swap_constant:
    mov rax,[rip+c299_lp]
    xchg rax,[rip+c299_rp]
    mov [rip+c299_lp],rax
    mov rax,[rip+c299_lc]
    xchg rax,[rip+c299_rc]
    mov [rip+c299_lc],rax
    mov rax,[rip+c299_ls]
    xchg rax,[rip+c299_rs]
    mov [rip+c299_ls],rax
    cmp dword ptr [rip+c299_op],19
    je c299_and_mask
    cmp dword ptr [rip+c299_op],26
    je c299_and_mask
    jmp c299_or_mask
c299_and_prepare:
    cmp qword ptr [rip+c299_ls],0
    je c299_swap_constant
    cmp qword ptr [rip+c299_rs],0
    jne c297_reject
c299_and_mask:
    mov rax,[rip+c299_rc]
    mov [rip+c299_new_c],rax
    and rax,[rip+c299_lc]
    mov [rip+c299_result_c],rax
c299_mask_columns:
    mov rsi,[rip+c299_lp]
    mov rdx,[rip+c299_new_c]
    xor r10d,r10d
1:  cmp r10d,[rip+c297_width]
    jae c299_commit
    mov rax,[rsi+r10*8]
    and rax,rdx
    mov [r11+r10*8],rax
    inc r10d
    jmp 1b
c299_xor_prepare:
    mov rax,[rip+c299_lc]
    xor rax,[rip+c299_rc]
    mov [rip+c299_result_c],rax
    jmp c299_combine_columns
c299_or_disjoint:
    mov rax,[rip+c299_lc]
    or rax,[rip+c299_rc]
    mov [rip+c299_result_c],rax
c299_combine_columns:
    mov rsi,[rip+c299_lp]
    mov rdx,[rip+c299_rp]
    xor r10d,r10d
1:  cmp r10d,[rip+c297_width]
    jae c299_commit
    mov rax,[rsi+r10*8]
    xor rax,[rdx+r10*8] /* disjoint OR equals XOR */
    mov [r11+r10*8],rax
    inc r10d
    jmp 1b
c299_shift_prepare:
    mov eax,[r14+12]
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je c297_reject
    cmp qword ptr [rip+c299_rs],0
    jne c297_reject
    mov rcx,[rip+c299_rc]
    cmp ecx,[rip+c297_width]
    jae c297_reject
    cmp rcx,64
    jae c297_reject
    mov [rip+c299_shift],ecx
    mov rax,[rip+c299_lc]
    call c299_shift_word
    mov [rip+c299_result_c],rax
    mov rsi,[rip+c299_lp]
    xor r10d,r10d
1:  cmp r10d,[rip+c297_width]
    jae c299_commit
    mov rax,[rsi+r10*8]
    call c299_shift_word
    mov [r11+r10*8],rax
    inc r10d
    jmp 1b
c299_shift_word:
    mov ecx,[rip+c299_shift]
    mov edx,[rip+c299_op]
    cmp edx,22
    je 1f
    cmp edx,29
    je 1f
    cmp edx,23
    je 2f
    cmp edx,30
    je 2f
    shr rax,cl
    ret
1:  shl rax,cl
    and rax,[rip+c297_mask]
    ret
2:  cmp dword ptr [rip+c297_width],64
    je 3f
    sar eax,cl
    ret
3:  sar rax,cl
    ret
c299_commit:
    mov rax,[rip+c299_result_c]
    and rax,[rip+c297_mask]
    mov r8,rax
    mov eax,[r14+4]
    lea rdx,[rip+c299_const]
    mov [rdx+rax*8],r8
    xor r10d,r10d
    xor r9d,r9d
1:  cmp r10d,[rip+c297_width]
    jae 2f
    or r9,[r11+r10*8]
    inc r10d
    jmp 1b
2:  lea rdx,[rip+c299_support]
    mov [rdx+rax*8],r9
    lea rdx,[rip+c299_stamp]
    mov ecx,[rip+c299_epoch]
    mov [rdx+rax*4],ecx
c299_next:
    inc r13d
    jmp c299_record
/* Return EAX=status, RSI=columns, R8=bias, R9=variable-bit support. */
c299_get:
    test eax,eax
    jz 4f
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je 1f
    lea rdx,[rip+c296_value]
    mov r8,[rdx+rax*8]
    and r8,[rip+c297_mask]
    lea rsi,[rip+c299_zero]
    xor r9d,r9d
    mov eax,1
    ret
1:  cmp eax,[rip+c297_a]
    jne 2f
    xor eax,eax
    jmp 3f
2:  cmp eax,[rip+c294_n]
    ja 4f
    lea rdx,[rip+c299_stamp]
    mov ecx,[rip+c299_epoch]
    cmp [rdx+rax*4],ecx
    jne 4f
3:  lea rdx,[rip+c299_const]
    mov r8,[rdx+rax*8]
    lea rdx,[rip+c299_support]
    mov r9,[rdx+rax*8]
    shl rax,9
    lea rsi,[rip+c299_cols]
    add rsi,rax
    mov eax,1
    ret
4:  xor eax,eax
    ret
c299_complete:
    mov eax,[rip+c297_back_a]
    call c299_get
    test eax,eax
    jz c297_reject
    mov [rip+c299_base_c],r8
    lea rdi,[rip+c299_base]
    mov ecx,[rip+c297_width]
    rep movsq
    mov dword ptr [rip+c297_result_k],3
    mov qword ptr [rip+c297_result_x],0
    mov qword ptr [rip+c297_result_y],0
    xor r13d,r13d
    jmp c297_escape_record
/* Compiler-time application of a column matrix. RSI=matrix, RAX=input;
 * RAX=output; RCX,RDX,R8 scratch. All indexes are below the word width. */
c299_apply:
    mov r8,rax
    xor eax,eax
1:  test r8,r8
    jz 2f
    bsf rcx,r8
    xor rax,[rsi+rcx*8]
    lea rdx,[r8-1]
    and r8,rdx
    jmp 1b
2:  ret
c299_power:
    mov rax,[rip+c297_trip]
    mov [rip+c299_power_n],rax
    mov eax,[rip+c297_h]
    shl rax,9
    lea rdi,[rip+c299_plan_cols]
    add rdi,rax
    mov [rip+c299_result_ptr],rdi
    xor ecx,ecx
1:  cmp ecx,[rip+c297_width]
    jae 2f
    mov rax,1
    shl rax,cl
    mov [rdi+rcx*8],rax
    inc ecx
    jmp 1b
2:  mov qword ptr [rip+c299_result_c],0
c299_power_loop:
    cmp qword ptr [rip+c299_power_n],0
    je c299_reduce
    test byte ptr [rip+c299_power_n],1
    jz c299_power_shift
    lea rsi,[rip+c299_base]
    mov rax,[rip+c299_result_c]
    call c299_apply
    xor rax,[rip+c299_base_c]
    mov [rip+c299_result_c],rax
    xor r10d,r10d
    mov r11,[rip+c299_result_ptr]
1:  cmp r10d,[rip+c297_width]
    jae 2f
    mov rax,[r11+r10*8]
    call c299_apply
    lea rdx,[rip+c299_tmp]
    mov [rdx+r10*8],rax
    inc r10d
    jmp 1b
2:  lea rsi,[rip+c299_tmp]
    mov rdi,r11
    mov ecx,[rip+c297_width]
    rep movsq
c299_power_shift:
    shr qword ptr [rip+c299_power_n],1
    jz c299_reduce
    lea rsi,[rip+c299_base]
    mov rax,[rip+c299_base_c]
    call c299_apply
    xor rax,[rip+c299_base_c]
    mov [rip+c299_new_c],rax
    xor r10d,r10d
1:  cmp r10d,[rip+c297_width]
    jae 2f
    mov rax,[rsi+r10*8]
    call c299_apply
    lea rdx,[rip+c299_tmp]
    mov [rdx+r10*8],rax
    inc r10d
    jmp 1b
2:  lea rsi,[rip+c299_tmp]
    lea rdi,[rip+c299_base]
    mov ecx,[rip+c297_width]
    rep movsq
    mov rax,[rip+c299_new_c]
    mov [rip+c299_base_c],rax
    jmp c299_power_loop
/* Prefer compact existing representations whenever the powered map reduces
 * to a diagonal mask or pure rotation. Otherwise require at least 128 trips. */
c299_reduce:
    mov rax,[rip+c299_result_c]
    mov [rip+c297_result_y],rax
    mov rsi,[rip+c299_result_ptr]
    xor ecx,ecx
    xor r9d,r9d
1:  cmp ecx,[rip+c297_width]
    jae c299_diagonal
    mov rax,[rsi+rcx*8]
    test rax,rax
    jz 2f
    mov rdx,1
    shl rdx,cl
    cmp rax,rdx
    jne c299_rotation
    or r9,rdx
2:  inc ecx
    jmp 1b
c299_diagonal:
    mov dword ptr [rip+c297_result_k],2
    mov [rip+c297_result_x],r9
    test r9,r9
    jnz 1f
    mov dword ptr [rip+c297_result_k],1
    jmp c297_accept
1:  cmp r9,[rip+c297_mask]
    jne c297_accept
    cmp qword ptr [rip+c297_result_y],0
    jne c297_accept
    jmp c297_power_identity
c299_rotation:
    cmp qword ptr [rip+c297_result_y],0
    jne c299_general
    mov rax,[rsi]
    test rax,rax
    jz c299_general
    lea rdx,[rax-1]
    test rdx,rax
    jnz c299_general
    bsf r8,rax
    xor r10d,r10d
1:  cmp r10d,[rip+c297_width]
    jae 3f
    mov ecx,r10d
    add ecx,r8d
    mov edx,[rip+c297_width]
    dec edx
    and ecx,edx
    mov rax,1
    shl rax,cl
    cmp rax,[rsi+r10*8]
    jne c299_general
    inc r10d
    jmp 1b
3:  mov dword ptr [rip+c297_result_k],5
    mov [rip+c297_result_x],r8
    jmp c297_accept
c299_general:
    cmp qword ptr [rip+c297_trip],128
    jb c297_reject
    mov rax,[rip+c297_trip]
    mov ecx,[rip+c299_work]
    add ecx,3
    imul rax,rcx
    mov ecx,[rip+c297_width]
    shl ecx,4
    add ecx,64
    cmp rax,rcx
    jb c297_reject
    mov dword ptr [rip+c297_result_k],3
    mov qword ptr [rip+c297_result_x],0
    jmp c297_accept
/* Version-2 packet appendix; offset is relative to the packet beginning. */
c299_dump_append:
    xor ebx,ebx
1:  cmp ebx,[rip+c294_b]
    jae 3f
    imul rax,rbx,72
    lea rdx,[rip+c297_plans]
    cmp dword ptr [rdx+rax+24],3
    jne 2f
    mov ecx,[rdx+rax+28]
    lea rdx,[rip+c299_dump_records]
    mov rdx,[rdx+rbx*8]
    mov rax,rdi
    lea rsi,[rip+c294_output]
    sub rax,rsi
    mov [rdx+48],rax
    mov eax,ebx
    shl rax,9
    lea rsi,[rip+c299_plan_cols]
    add rsi,rax
    rep movsq
2:  inc ebx
    jmp 1b
3:  jmp c294_publish
/* Baseline x86-64 fixed-width application: no data-dependent branch or
 * table index. RAX/RCX/RDX/RSI/RDI/R11 are existing nonpersistent scratch. */
c299_emit:
    mov eax,[r14+16]
    call c295_load_rax
    C294_BYTE 0x31
    C294_BYTE 0xc9
    C294_BYTE 0xbe
    mov eax,r13d
    C294_DWORD eax
    C294_BYTE 0x48
    C294_BYTE 0x8d
    C294_BYTE 0x3d
    mov [rip+c299_lea_patch],r15
    xor eax,eax
    C294_DWORD eax
    mov [rip+c299_loop_start],r15
    C294_BYTE 0x48
    C294_BYTE 0x8b
    C294_BYTE 0x17
    C294_BYTE 0x49
    C294_BYTE 0x89
    C294_BYTE 0xc3
    C294_BYTE 0x41
    C294_BYTE 0x83
    C294_BYTE 0xe3
    C294_BYTE 0x01
    C294_BYTE 0x49
    C294_BYTE 0xf7
    C294_BYTE 0xdb
    C294_BYTE 0x4c
    C294_BYTE 0x21
    C294_BYTE 0xda
    C294_BYTE 0x48
    C294_BYTE 0x31
    C294_BYTE 0xd1
    C294_BYTE 0x48
    C294_BYTE 0xd1
    C294_BYTE 0xe8
    C294_BYTE 0x48
    C294_BYTE 0x83
    C294_BYTE 0xc7
    C294_BYTE 0x08
    C294_BYTE 0xff
    C294_BYTE 0xce
    C294_BYTE 0x75
    mov rax,[rip+c299_loop_start]
    sub rax,r15
    dec rax
    C294_BYTE al
    C294_BYTE 0x48
    C294_BYTE 0xb8
    mov rax,[r14+56]
    mov [r15],rax
    add r15,8
    C294_BYTE 0x48
    C294_BYTE 0x31
    C294_BYTE 0xc8
    C294_BYTE 0xe9
    mov eax,r13d
    shl eax,3
    C294_DWORD eax
    mov rdx,[rip+c299_lea_patch]
    mov rax,r15
    sub rax,rdx
    sub eax,4
    mov [rdx],eax
    mov eax,[r14]
    shl rax,9
    lea rsi,[rip+c299_plan_cols]
    add rsi,rax
    mov rdi,r15
    mov ecx,r13d
    rep movsq
    mov r15,rdi
    jmp c297_emit_final
