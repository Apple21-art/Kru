/* R297: verified two-block counted-loop recurrence summarization.
 * Signed i32 induction with constant entry/bound (R298: positive stride);
 * one i32/u32/i64/u64 recurrence, no effects or escaping body values.
 * Affine modular, bitwise affine, and complementary-shift rotates.
 */
.section .bss
.balign 16
c297_plans: .skip C294_B*72
c297_skip_body: .skip C294_B
c297_count: .skip 4
c297_epoch: .skip 4
c297_stamp: .skip C295_MAX*4
c297_kind: .skip C295_MAX
c297_x: .skip C295_MAX*8
c297_y: .skip C295_MAX*8
c297_h: .skip 4
c297_b: .skip 4
c297_e: .skip 4
c297_p: .skip 4
c297_i: .skip 4
c297_iv: .skip 4
c297_a: .skip 4
c297_av: .skip 4
c297_cmp: .skip 4
c297_back_i: .skip 4
c297_back_a: .skip 4
c297_width: .skip 4
c297_tag: .skip 4
c297_trip: .skip 8
c297_final_i: .skip 8
c297_mask: .skip 8
c297_lk: .skip 4
c297_rk: .skip 4
c297_lx: .skip 8
c297_ly: .skip 8
c297_rx: .skip 8
c297_ry: .skip 8
c297_result_k: .skip 4
c297_result_x: .skip 8
c297_result_y: .skip 8
c297_mul: .skip 8
c297_add: .skip 8
c297_power_x: .skip 8
c297_power_y: .skip 8
.section .rodata
c297_magic: .ascii "KLOP297!"
c297_arg: .asciz "--cfg-loops"
.section .text
c297_analyze:
    mov dword ptr [rip+c297_h],0
c297_next_header:
    mov ebx,[rip+c297_h]
    cmp ebx,[rip+c294_b]
    jae c297_done
    inc dword ptr [rip+c297_epoch]
    mov dword ptr [rip+c299_mode],0
    mov dword ptr [rip+c299_ready],0
    call c297_candidate
    call c299_try
    inc dword ptr [rip+c297_h]
    jmp c297_next_header
c297_done:
    ret
c297_reject:
    ret
c297_candidate:
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je c297_reject
    mov eax,[rdi+8]
    cmp eax,-1
    je c297_reject
    cmp eax,ebx
    je c297_reject
    mov [rip+c297_b],eax
    mov ecx,[rdi+12]
    cmp ecx,-1
    je c297_reject
    cmp ecx,ebx
    je c297_reject
    cmp ecx,eax
    je c297_reject
    mov [rip+c297_e],ecx
    mov eax,[rdi+4]
    dec eax
    imul rax,rax,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    cmp dword ptr [r14],8
    jne c297_reject
    mov eax,[r14+8]
    call c294_root
    mov [rip+c297_cmp],eax
    test eax,eax
    jz c297_reject
    cmp eax,[rip+c294_n]
    ja c297_reject
    dec eax
    lea rdx,[rip+c294_owner]
    cmp [rdx+rax*4],ebx
    jne c297_reject
    imul rax,rax,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    cmp dword ptr [r14],12 /* signed i32 less-than induction */
    jne c297_reject
    mov eax,[r14+8]
    call c294_root
    mov [rip+c297_i],eax
    mov eax,[r14+12]
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je c297_reject
    lea rdx,[rip+c296_value]
    mov eax,[rdx+rax*8]
    mov [rip+c297_final_i],rax /* raw i32 bound until trip calculation */
    /* Header contains only this CMP, its BRZ, and eliminated pure records. */
    mov r13d,[rdi]
1:  cmp r13d,[rdi+4]
    jae c297_check_body
    imul rax,r13,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    cmp dword ptr [r14],8
    je 2f
    cmp dword ptr [r14],11
    je 2f
    mov eax,[r14+4]
    cmp eax,[rip+c297_cmp]
    je 2f
    test eax,eax
    jz c297_reject
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je c297_reject
2:  inc r13d
    jmp 1b
c297_check_body:
    mov eax,[rip+c297_b]
    imul rax,rax,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp [rdi+8],ebx
    jne c297_reject
    cmp dword ptr [rdi+12],-1
    jne c297_reject
    mov eax,[rdi+4]
    dec eax
    imul rax,rax,20
    lea rdx,[rip+c294_ssa]
    cmp dword ptr [rdx+rax],7
    jne c297_reject
    /* Exactly one external predecessor of header; body only reached by H. */
    mov dword ptr [rip+c297_p],-1
    xor r10d,r10d
1:  cmp r10d,[rip+c294_b]
    jae c297_header_phis
    imul rax,r10,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je 4f
    mov eax,[rip+c297_b]
    cmp [rdi+8],eax
    je 2f
    cmp [rdi+12],eax
    jne 3f
2:  cmp r10d,ebx
    jne c297_reject
3:  cmp [rdi+8],ebx
    je 5f
    cmp [rdi+12],ebx
    jne 4f
5:  cmp r10d,[rip+c297_b]
    je 4f
    cmp dword ptr [rip+c297_p],-1
    jne c297_reject
    mov [rip+c297_p],r10d
4:  inc r10d
    jmp 1b
c297_header_phis:
    cmp dword ptr [rip+c297_p],-1
    je c297_reject
    mov dword ptr [rip+c297_a],0
    mov dword ptr [rip+c297_iv],-1
    mov r9d,ebx
    imul r9d,dword ptr [rip+c294_v]
    xor r10d,r10d
1:  cmp r10d,[rip+c294_v]
    jae 4f
    lea eax,[r9+r10]
    lea rdx,[rip+c294_phi]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz 3f
    lea rdx,[rip+c294_alias]
    cmp [rdx+rax*4],eax
    jne 3f
    cmp eax,[rip+c297_i]
    jne 2f
    mov [rip+c297_iv],r10d
    jmp 3f
2:  cmp dword ptr [rip+c297_a],0
    jne c297_reject
    mov [rip+c297_a],eax
    mov [rip+c297_av],r10d
3:  inc r10d
    jmp 1b
4:  cmp dword ptr [rip+c297_iv],-1
    je c297_reject
    cmp dword ptr [rip+c297_a],0
    je c297_reject
    mov eax,[rip+c297_a]
    lea rdx,[rip+c294_stag]
    movzx ecx,byte ptr [rdx+rax]
    mov [rip+c297_tag],ecx
    mov dword ptr [rip+c297_width],32
    mov rdx,0xffffffff
    cmp ecx,2
    je 5f
    cmp ecx,3
    jne 6f
5:  mov dword ptr [rip+c297_width],64
    mov rdx,-1
6:  mov [rip+c297_mask],rdx
    /* The preheader counter value is a proven constant. */
    mov eax,[rip+c297_p]
    imul eax,dword ptr [rip+c294_v]
    add eax,[rip+c297_iv]
    lea rdx,[rip+c294_out]
    mov eax,[rdx+rax*4]
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je c297_reject
    lea rdx,[rip+c296_value]
    movsxd r8,dword ptr [rdx+rax*8]
    movsxd r9,dword ptr [rip+c297_final_i]
    xor eax,eax
    cmp r8,r9
    jge 7f
    mov rax,r9
    sub rax,r8
    mov r8,r9
7:  mov [rip+c297_trip],rax
    mov r8d,r8d
    mov [rip+c297_final_i],r8
    mov eax,[rip+c297_b]
    imul eax,dword ptr [rip+c294_v]
    mov ecx,eax
    add eax,[rip+c297_iv]
    add ecx,[rip+c297_av]
    lea rdx,[rip+c294_out]
    mov r8d,[rdx+rcx*4]
    mov eax,[rdx+rax*4]
    call c294_root
    mov [rip+c297_back_i],eax
    mov eax,r8d
    call c294_root
    mov [rip+c297_back_a],eax
    /* Backedge induction is phi + a proved positive constant, either order. */
    mov eax,[rip+c297_back_i]
    test eax,eax
    jz c297_reject
    cmp eax,[rip+c294_n]
    ja c297_reject
    dec eax
    lea rdx,[rip+c294_owner]
    mov ecx,[rip+c297_b]
    cmp [rdx+rax*4],ecx
    jne c297_reject
    imul rax,rax,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    cmp dword ptr [r14],2
    jne c297_reject
    mov eax,[r14+8]
    call c294_root
    mov r8d,eax
    mov eax,[r14+12]
    call c294_root
    cmp r8d,[rip+c297_i]
    je 8f
    xchg eax,r8d
    cmp r8d,[rip+c297_i]
    jne c297_reject
8:  lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je c297_reject
    lea rdx,[rip+c296_value]
    mov rax,[rdx+rax*8]
    call c298_prove_stride
    test eax,eax
    jz c297_reject
    mov dword ptr [rip+c299_ready],1
    cmp dword ptr [rip+c299_mode],0
    jne c299_body
    /* Seed the symbolic accumulator; each candidate has a private epoch. */
    mov eax,[rip+c297_a]
    mov ecx,1
    mov r8,1
    xor r9d,r9d
    call c297_bind
    mov eax,[rip+c297_b]
    imul rax,rax,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    mov r13d,[rdi]
c297_body_record:
    cmp r13d,[rdi+4]
    jae c297_body_complete
    imul rax,r13,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    cmp dword ptr [r14],7
    je c297_body_next
    cmp dword ptr [r14],11
    je c297_body_next
    mov eax,[r14+4]
    test eax,eax
    jz c297_reject
    cmp eax,[rip+c297_back_i]
    je c297_body_next
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne c297_body_next
    lea rdx,[rip+c294_stag]
    movzx ecx,byte ptr [rdx+rax]
    cmp ecx,[rip+c297_tag]
    jne c297_reject
    mov eax,[r14+8]
    call c297_symbol
    test eax,eax
    jz c297_reject
    mov [rip+c297_lk],eax
    mov [rip+c297_lx],r8
    mov [rip+c297_ly],r9
    mov eax,[r14+12]
    call c297_symbol
    test eax,eax
    jz c297_reject
    mov [rip+c297_rk],eax
    mov [rip+c297_rx],r8
    mov [rip+c297_ry],r9
    mov r10d,[r14]
    cmp r10d,2
    je c297_affine_add
    cmp r10d,3
    je c297_affine_sub
    cmp r10d,4
    je c297_affine_mul
    cmp r10d,19
    je c297_bitwise
    cmp r10d,20
    je c297_bitwise
    cmp r10d,21
    je c297_bitwise
    cmp r10d,26
    je c297_bitwise
    cmp r10d,27
    je c297_bitwise
    cmp r10d,28
    je c297_bitwise
    cmp r10d,22
    je c297_symbol_shift
    cmp r10d,29
    je c297_symbol_shift
    cmp r10d,41
    je c297_symbol_shift
    cmp r10d,34
    je c297_symbol_shift
    jmp c297_reject
c297_bind:
    lea rdx,[rip+c297_stamp]
    mov r11d,[rip+c297_epoch]
    mov [rdx+rax*4],r11d
    lea rdx,[rip+c297_kind]
    mov [rdx+rax],cl
    and r8,[rip+c297_mask]
    and r9,[rip+c297_mask]
    lea rdx,[rip+c297_x]
    mov [rdx+rax*8],r8
    lea rdx,[rip+c297_y]
    mov [rdx+rax*8],r9
    ret
c297_symbol:
    test eax,eax
    jz 3f
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je 1f
    lea rdx,[rip+c296_value]
    mov r9,[rdx+rax*8]
    xor r8d,r8d
    mov eax,1
    ret
1:  lea rdx,[rip+c297_stamp]
    mov ecx,[rip+c297_epoch]
    cmp [rdx+rax*4],ecx
    jne 3f
    lea rdx,[rip+c297_x]
    mov r8,[rdx+rax*8]
    lea rdx,[rip+c297_y]
    mov r9,[rdx+rax*8]
    lea rdx,[rip+c297_kind]
    movzx eax,byte ptr [rdx+rax]
    ret
3:  xor eax,eax
    ret
c297_affine_add:
    call c297_require_affine
    mov r8,[rip+c297_lx]
    add r8,[rip+c297_rx]
    mov r9,[rip+c297_ly]
    add r9,[rip+c297_ry]
    jmp c297_affine_commit
c297_affine_sub:
    call c297_require_affine
    mov r8,[rip+c297_lx]
    sub r8,[rip+c297_rx]
    mov r9,[rip+c297_ly]
    sub r9,[rip+c297_ry]
    jmp c297_affine_commit
c297_affine_mul:
    call c297_require_affine
    cmp qword ptr [rip+c297_lx],0
    je 1f
    cmp qword ptr [rip+c297_rx],0
    jne c297_reject
    mov rax,[rip+c297_ry]
    mov r8,[rip+c297_lx]
    imul r8,rax
    mov r9,[rip+c297_ly]
    imul r9,rax
    jmp c297_affine_commit
1:  mov rax,[rip+c297_ly]
    mov r8,[rip+c297_rx]
    imul r8,rax
    mov r9,[rip+c297_ry]
    imul r9,rax
c297_affine_commit:
    mov ecx,1
    jmp c297_symbol_commit
c297_require_affine:
    cmp dword ptr [rip+c297_lk],1
    jne c297_abort_call
    cmp dword ptr [rip+c297_rk],1
    jne c297_abort_call
    ret
c297_abort_call:
    add rsp,8 /* abandon the helper, then return from candidate */
    jmp c297_reject
c297_symbol_commit:
    mov eax,[r14+4]
    call c297_bind
c297_body_next:
    inc r13d
    jmp c297_body_record
/* A valid shift is kept symbolic until a complementary OR/XOR proves a
 * rotate. A shift alone is not an accepted recurrence. */
c297_symbol_shift:
    cmp dword ptr [rip+c297_rk],1
    jne c297_reject
    cmp qword ptr [rip+c297_rx],0
    jne c297_reject
    mov r9,[rip+c297_ry]
    test r9,r9
    jz c297_reject
    cmp r9d,[rip+c297_width]
    jae c297_reject
    cmp r9,64
    jae c297_reject
    mov eax,[r14+8]
    call c294_root
    mov r8d,eax
    mov ecx,3
    cmp r10d,22
    je c297_symbol_commit
    cmp r10d,29
    je c297_symbol_commit
    mov ecx,4
    jmp c297_symbol_commit
c297_bitwise:
    /* Complementary shift pairing, before the bitwise-affine conversion. */
    cmp dword ptr [rip+c297_lk],3
    jne 1f
    cmp dword ptr [rip+c297_rk],4
    je c297_rotate_pair
1:  cmp dword ptr [rip+c297_lk],4
    jne c297_bit_convert
    cmp dword ptr [rip+c297_rk],3
    jne c297_bit_convert
    mov rax,[rip+c297_lx]
    xchg rax,[rip+c297_rx]
    mov [rip+c297_lx],rax
    mov rax,[rip+c297_ly]
    xchg rax,[rip+c297_ry]
    mov [rip+c297_ly],rax
c297_rotate_pair:
    cmp r10d,19
    je c297_reject
    cmp r10d,26
    je c297_reject
    mov rax,[rip+c297_lx]
    cmp rax,[rip+c297_rx]
    jne c297_reject
    mov r8,[rip+c297_ly]
    add r8,[rip+c297_ry]
    cmp r8d,[rip+c297_width]
    jne c297_reject
    call c297_symbol
    cmp eax,5
    je 2f
    cmp eax,1
    jne c297_reject
    cmp r8,1
    jne c297_reject
    test r9,r9
    jnz c297_reject
    xor r8d,r8d
2:  add r8,[rip+c297_ly]
    mov ecx,[rip+c297_width]
    dec ecx
    and r8d,ecx
    xor r9d,r9d
    mov ecx,5
    jmp c297_symbol_commit
c297_bit_convert:
    /* Each bit is a Boolean function of the corresponding input bit.
     * Convert affine identity/constants only; arbitrary modular multiply
     * is not bitwise affine. */
    cmp dword ptr [rip+c297_lk],2
    je 2f
    cmp dword ptr [rip+c297_lk],1
    jne c297_reject
    mov rax,[rip+c297_lx]
    test rax,rax
    jz 2f
    cmp rax,1
    jne c297_reject
    cmp qword ptr [rip+c297_ly],0
    jne c297_reject
    mov rax,[rip+c297_mask]
    mov [rip+c297_lx],rax
2:  cmp dword ptr [rip+c297_rk],2
    je 4f
    cmp dword ptr [rip+c297_rk],1
    jne c297_reject
    mov rax,[rip+c297_rx]
    test rax,rax
    jz 4f
    cmp rax,1
    jne c297_reject
    cmp qword ptr [rip+c297_ry],0
    jne c297_reject
    mov rax,[rip+c297_mask]
    mov [rip+c297_rx],rax
4:  mov r9,[rip+c297_ly] /* output for input all-zero */
    mov r8,[rip+c297_lx]
    xor r8,r9 /* output for input all-one */
    mov rdx,[rip+c297_ry]
    mov rax,[rip+c297_rx]
    xor rax,rdx
    cmp r10d,19
    je 5f
    cmp r10d,26
    je 5f
    cmp r10d,20
    je 6f
    cmp r10d,27
    je 6f
    or r9,rdx
    or r8,rax
    jmp 7f
5:  and r9,rdx
    and r8,rax
    jmp 7f
6:  xor r9,rdx
    xor r8,rax
7:  xor r8,r9 /* keep = f(0) XOR f(1) */
    mov ecx,2
    jmp c297_symbol_commit
c297_body_complete:
    mov eax,[rip+c297_back_a]
    call c297_symbol
    cmp eax,1
    je 1f
    cmp eax,2
    je 1f
    cmp eax,5
    jne c297_reject
1:  mov [rip+c297_result_k],eax
    mov [rip+c297_result_x],r8
    mov [rip+c297_result_y],r9
    /* No nonliteral body definition may be visible outside its block.
     * Check both actual record operands and the outgoing variable maps;
     * this deliberately rejects some otherwise optimizable dead values. */
    xor r13d,r13d
c297_escape_record:
    cmp r13d,[rip+c294_n]
    jae c297_escape_maps
    lea rdx,[rip+c294_owner]
    mov eax,[rdx+r13*4]
    cmp eax,[rip+c297_b]
    je 2f
    imul rax,r13,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    cmp dword ptr [r14],11
    je 2f
    mov eax,[r14+8]
    call c297_no_escape
    test eax,eax
    jz c297_reject
    mov eax,[r14+12]
    call c297_no_escape
    test eax,eax
    jz c297_reject
2:  inc r13d
    jmp c297_escape_record
c297_escape_maps:
    xor r13d,r13d
1:  cmp r13d,[rip+c294_b]
    jae c297_power
    cmp r13d,[rip+c297_b]
    je 4f
    imul rax,r13,20
    lea rdx,[rip+c294_blocks]
    cmp dword ptr [rdx+rax+16],0
    je 4f
    xor r14d,r14d
2:  cmp r14d,[rip+c294_v]
    jae 4f
    mov eax,r13d
    imul eax,dword ptr [rip+c294_v]
    add eax,r14d
    lea rdx,[rip+c294_out]
    mov eax,[rdx+rax*4]
    call c297_no_escape
    test eax,eax
    jz c297_reject
    inc r14d
    jmp 2b
4:  inc r13d
    jmp 1b
c297_no_escape:
    test eax,eax
    jz 2f
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne 2f
    cmp eax,[rip+c294_n]
    ja 2f
    dec eax
    lea rdx,[rip+c294_owner]
    mov eax,[rdx+rax*4]
    cmp eax,[rip+c297_b]
    je 3f
2:  mov eax,1
    ret
3:  xor eax,eax
    ret
c297_power:
    cmp dword ptr [rip+c297_result_k],3
    je c299_power
    mov r10,[rip+c297_trip]
    cmp dword ptr [rip+c297_result_k],1
    je c297_power_affine
    cmp dword ptr [rip+c297_result_k],5
    je c297_power_rotate
    test r10,r10
    jz c297_power_identity
    mov r8,[rip+c297_result_x]
    mov r9,[rip+c297_result_y]
    mov rax,r8
    not rax
    and rax,r9 /* bits made constant after first application */
    test r10b,1
    jz 1f
    and r9,r8 /* toggles inside keep mask survive odd counts only */
    or rax,r9
1:  mov [rip+c297_result_y],rax
    jmp c297_accept
c297_power_rotate:
    mov rax,[rip+c297_result_x]
    imul rax,r10
    mov ecx,[rip+c297_width]
    dec ecx
    and eax,ecx
    mov [rip+c297_result_x],rax
    jmp c297_accept
c297_power_identity:
    mov dword ptr [rip+c297_result_k],1
    mov qword ptr [rip+c297_result_x],1
    mov qword ptr [rip+c297_result_y],0
    jmp c297_accept
c297_power_affine:
    mov r8,1 /* accumulated M */
    xor r9d,r9d /* accumulated A */
    mov rax,[rip+c297_result_x] /* base M */
    mov rdx,[rip+c297_result_y] /* base A */
1:  test r10,r10
    jz 3f
    test r10b,1
    jz 2f
    imul r9,rax
    add r9,rdx
    imul r8,rax
2:  mov rcx,rdx
    imul rdx,rax
    add rdx,rcx
    imul rax,rax
    shr r10,1
    jmp 1b
3:  and r8,[rip+c297_mask]
    and r9,[rip+c297_mask]
    mov [rip+c297_result_x],r8
    mov [rip+c297_result_y],r9
c297_accept:
    mov eax,[rip+c297_h]
    imul rax,rax,72
    lea rdi,[rip+c297_plans]
    add rdi,rax
    mov eax,[rip+c297_h]
    stosd
    mov eax,[rip+c297_b]
    stosd
    mov eax,[rip+c297_e]
    stosd
    mov eax,[rip+c297_i]
    stosd
    mov eax,[rip+c297_a]
    stosd
    mov eax,[rip+c297_cmp]
    stosd
    mov eax,[rip+c297_result_k]
    stosd
    mov eax,[rip+c297_width]
    stosd
    mov rax,[rip+c297_trip]
    stosq
    mov rax,[rip+c297_final_i]
    stosq
    mov rax,[rip+c297_result_x]
    stosq
    mov rax,[rip+c297_result_y]
    stosq
    xor eax,eax
    stosq
    mov eax,[rip+c297_b]
    lea rdx,[rip+c297_skip_body]
    mov byte ptr [rdx+rax],1
    inc dword ptr [rip+c297_count]
    ret
/* Native audit export. Canonical SSA is unchanged, so consumers can
 * independently derive the recurrence, domain checks and final state. */
c297_dump:
    call c294_coalesce
    call c296_prepare
    call c295_allocate
    call c297_analyze
    lea rdi,[rip+c294_output]
    mov rax,[rip+c297_magic]
    stosq
    mov eax,2
    stosd
    mov eax,[rip+c294_n]
    stosd
    mov eax,[rip+c294_b]
    stosd
    mov eax,[rip+c297_count]
    stosd
    xor ebx,ebx
1:  cmp ebx,[rip+c294_b]
    jae 3f
    imul rax,rbx,72
    lea rsi,[rip+c297_plans]
    add rsi,rax
    cmp dword ptr [rsi+24],0
    je 2f
    lea rdx,[rip+c299_dump_records]
    mov [rdx+rbx*8],rdi
    mov ecx,9
    rep movsq
2:  inc ebx
    jmp 1b
3:  jmp c299_dump_append
/* Runtime instructions touch only existing RAX/RCX scratch registers.
 * Original allocation/liveness is conservatively retained. */
c297_emit:
    imul rax,rbx,72
    lea r14,[rip+c297_plans]
    add r14,rax
    mov r13d,[r14+28]
    cmp dword ptr [r14+24],3
    je c299_emit
    cmp dword ptr [r14+24],5
    je 8f
    cmp qword ptr [r14+48],0
    jne 8f
    C294_BYTE 0x31
    C294_BYTE 0xc0
    jmp 1f
8:  mov eax,[r14+16]
    call c295_load_rax
1:  cmp dword ptr [r14+24],5
    je c297_emit_rotate
    cmp dword ptr [r14+24],2
    je c297_emit_bit
    mov rax,[r14+48]
    cmp rax,1
    je c297_emit_add
    test rax,rax
    jz c297_emit_add
    movsxd rdx,eax
    cmp r13d,32
    je 2f
    cmp rax,rdx
    jne 5f
2:  cmp r13d,64
    jne 3f
    C294_BYTE 0x48
3:  movsx edx,al
    cmp eax,edx
    jne 4f
    C294_BYTE 0x6b
    C294_BYTE 0xc0
    C294_BYTE al
    jmp c297_emit_add
4:  C294_BYTE 0x69
    C294_BYTE 0xc0
    C294_DWORD eax
    jmp c297_emit_add
5:  call c297_literal_rcx
    C294_BYTE 0x48
    C294_BYTE 0x0f
    C294_BYTE 0xaf
    C294_BYTE 0xc1
c297_emit_add:
    mov rax,[r14+56]
    test rax,rax
    jz c297_emit_final
    mov edx,0x05
    call c297_emit_alu
    jmp c297_emit_final
c297_emit_bit:
    mov rax,[r14+48]
    test rax,rax
    jz 2f
    mov rdx,-1
    cmp r13d,64
    je 1f
    mov edx,edx
1:  cmp rax,rdx
    je 2f
    mov edx,0x25
    call c297_emit_alu
2:  mov rax,[r14+56]
    test rax,rax
    jz c297_emit_final
    mov edx,0x35
    call c297_emit_alu
    jmp c297_emit_final
c297_emit_rotate:
    cmp qword ptr [r14+48],0
    je c297_emit_final
    cmp r13d,64
    jne 1f
    C294_BYTE 0x48
1:  C294_BYTE 0xc1
    C294_BYTE 0xc0
    mov eax,[r14+48]
    C294_BYTE al
c297_emit_final:
    mov eax,[r14+16]
    call c295_store_rax
    mov rax,[r14+40]
    C294_BYTE 0x48
    C294_BYTE 0xb8
    mov [r15],rax
    add r15,8
    mov eax,[r14+12]
    call c295_store_rax
    mov eax,[r14+20]
    lea rdx,[rip+c296_flags]
    cmp byte ptr [rdx+rax],0
    jne 1f
    C294_BYTE 0x31
    C294_BYTE 0xc0
    call c295_store_rax
1:  mov eax,[r14+8]
    jmp c296_emit_selected_edge
/* RAX is the compile-time literal, EDX the accumulator imm32 opcode. */
c297_emit_alu:
    cmp r13d,32
    je 2f
    movsxd rcx,eax
    cmp rcx,rax
    jne 3f
    C294_BYTE 0x48
2:  C294_BYTE dl
    C294_DWORD eax
    ret
3:  push rdx
    call c297_literal_rcx
    pop rdx
    C294_BYTE 0x48
    sub edx,4
    C294_BYTE dl
    C294_BYTE 0xc8
    ret
c297_literal_rcx:
    C294_BYTE 0x48
    C294_BYTE 0xb9
    mov [r15],rax
    add r15,8
    ret
