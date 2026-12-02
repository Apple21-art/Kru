/* R295: global conservative linear-scan GPR allocation for the R294
 * single-function scalar SSA profile. Exact CFG liveness includes PHI
 * edge uses; interval hulls are conservative across linear block order.
 * Eight syscall-preserved GPRs, farthest-end eviction, real stack spills.
 * No general call/FFI/XMM ABI claim. No external compiler/runtime. */
.equ C295_MAX,C294_CELLS+C294_N+1
.equ C295_WORDS,(C295_MAX+63)/64
.section .bss
.balign 16
c295_stack_only: .skip 4
c295_m: .skip 4
c295_stride: .skip 4
c295_block: .skip 4
c295_position: .skip 4
c295_last_phase: .skip 4
c295_current: .skip 4
c295_budget: .skip 4
c295_assigned: .skip 4
c295_spilled: .skip 4
c295_frame: .skip 4
c295_dense: .skip C295_MAX*4
c295_back: .skip C295_MAX*4
c295_start: .skip C295_MAX*4
c295_end: .skip C295_MAX*4
c295_next: .skip C295_MAX*4
c295_phys: .skip C295_MAX
c295_heads: .skip (C294_N*2+2)*4
c295_active: .skip 8*4
c295_release: .skip (C294_N*2+3)*4
c295_release_next: .skip C295_MAX*4
c295_free_next: .skip C295_MAX*4
c295_free_head: .skip 4
c295_live: .skip C294_B*C295_WORDS*8
c295_work: .skip C295_WORDS*8
.section .rodata
c295_regs: .byte 0,3,5,8,9,10,13,14,15 /* RBX RBP R8 R9 R10 R13 R14 R15 */
c295_alloc_magic: .ascii "KREG295!"
c295_alloc_arg: .asciz "--cfg-alloc"
c295_stack_arg: .asciz "--stack-only"
.section .text
c295_allocate:
    cmp dword ptr [rip+c303_active],0
    je 9f
    call c303_index_clobbers
9:
    /* Dense allocation identities are separate from immutable SSA IDs. */
    mov ecx,1
1:  cmp ecx,[rip+c294_slots]
    ja 3f
    lea rdx,[rip+c294_stag]
    cmp byte ptr [rdx+rcx],0
    je 2f
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rcx],0
    jne 2f
    lea rdx,[rip+c296_flags]
    cmp byte ptr [rdx+rcx],0
    jne 2f
    mov eax,ecx
    call c294_root
    cmp eax,ecx
    jne 2f
    inc dword ptr [rip+c295_m]
    mov eax,[rip+c295_m]
    lea rdx,[rip+c295_dense]
    mov [rdx+rcx*4],eax
    lea rdx,[rip+c295_back]
    mov [rdx+rax*4],ecx
    lea rdx,[rip+c295_start]
    mov dword ptr [rdx+rax*4],-1
2:  inc ecx
    jmp 1b
3:  mov eax,[rip+c295_m]
    add eax,64 /* index zero is reserved */
    shr eax,6
    shl eax,3
    mov [rip+c295_stride],eax
c295_live_pass:
    mov dword ptr [rip+c294_changed],0
    mov ebx,[rip+c294_b]
    mov [rip+c295_block],ebx
c295_live_block:
    dec dword ptr [rip+c295_block]
    js c295_live_done
    mov ebx,[rip+c295_block]
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je c295_live_block
    call c295_collect_out
    mov ebx,[rip+c295_block]
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    mov r13d,[rdi+4]
c295_live_record:
    cmp r13d,[rdi]
    jbe c295_live_phis
    dec r13d
    imul rax,r13,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    cmp dword ptr [r14],11
    je c295_live_record /* coalesced copies do not execute */
    mov eax,[r14+4]
    call c295_clear
    mov eax,[r14+8]
    call c295_set
    mov eax,[r14+12]
    call c295_set
    jmp c295_live_record
c295_live_phis:
    mov r9d,ebx
    imul r9d,dword ptr [rip+c294_v]
    xor r10d,r10d
1:  cmp r10d,[rip+c294_v]
    jae c295_live_compare
    lea eax,[r9+r10]
    lea rdx,[rip+c294_phi]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz 2f
    lea rdx,[rip+c294_alias]
    cmp [rdx+rax*4],eax
    jne 2f /* aliased PHI is a live-through value, not a definition */
    call c295_clear
2:  inc r10d
    jmp 1b
c295_live_compare:
    mov eax,ebx
    imul eax,[rip+c295_stride]
    lea rdi,[rip+c295_live]
    add rdi,rax
    lea rsi,[rip+c295_work]
    mov ecx,[rip+c295_stride]
    shr ecx,3
1:  lodsq
    cmp [rdi],rax
    je 2f
    mov [rdi],rax
    mov dword ptr [rip+c294_changed],1
2:  add rdi,8
    loop 1b
    jmp c295_live_block
c295_live_done:
    cmp dword ptr [rip+c294_changed],0
    jne c295_live_pass
    mov dword ptr [rip+c295_block],0
c295_intervals:
    mov ebx,[rip+c295_block]
    cmp ebx,[rip+c294_b]
    jae c295_buckets
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    cmp dword ptr [rdi+16],0
    je c295_interval_next
    mov ecx,[rdi]
    lea ecx,[rcx*2+1]
    mov eax,ebx
    imul eax,[rip+c295_stride]
    lea rsi,[rip+c295_live]
    add rsi,rax
    call c295_touch_set
    call c295_collect_out
    mov ebx,[rip+c295_block]
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    mov ecx,[rdi+4]
    lea ecx,[rcx*2+1]
    lea rsi,[rip+c295_work]
    call c295_touch_set
    mov ecx,[rdi]
    lea ecx,[rcx*2+1]
    mov r9d,ebx
    imul r9d,dword ptr [rip+c294_v]
    xor r10d,r10d
1:  cmp r10d,[rip+c294_v]
    jae c295_interval_records
    lea eax,[r9+r10]
    lea rdx,[rip+c294_phi]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz 2f
    lea rdx,[rip+c294_alias]
    cmp [rdx+rax*4],eax
    jne 2f
    call c295_touch
2:  inc r10d
    jmp 1b
c295_interval_records:
    mov r13d,[rdi]
1:  cmp r13d,[rdi+4]
    jae c295_interval_next
    imul rax,r13,20
    lea r14,[rip+c294_ssa]
    add r14,rax
    cmp dword ptr [r14],11
    je 2f
    lea ecx,[r13*2+2]
    mov eax,[r14+4]
    call c295_touch
    /* R300: operands are read before the ordinary result is written. */
    dec ecx
    mov eax,[r14+8]
    call c295_touch
    mov eax,[r14+12]
    call c295_touch
2:  inc r13d
    jmp 1b
c295_interval_next:
    inc dword ptr [rip+c295_block]
    jmp c295_intervals
/* Live-out = successor live-ins plus ONLY this predecessor's PHI inputs.
 * Input EBX block. Registers RAX/RCX/RDX/RSI/RDI/R8..R11 are scratch. */
c295_collect_out:
    lea rdi,[rip+c295_work]
    xor eax,eax
    mov ecx,[rip+c295_stride]
    shr ecx,3
    rep stosq
    xor r11d,r11d
c295_collect_edge:
    cmp r11d,2
    jae 4f
    imul rax,rbx,20
    lea rdi,[rip+c294_blocks]
    add rdi,rax
    mov r8d,[rdi+r11*4+8]
    cmp r8d,-1
    je 3f
    mov eax,r8d
    imul eax,[rip+c295_stride]
    lea rsi,[rip+c295_live]
    add rsi,rax
    lea rdi,[rip+c295_work]
    mov ecx,[rip+c295_stride]
    shr ecx,3
1:  lodsq
    or [rdi],rax
    add rdi,8
    loop 1b
    mov r9d,ebx
    imul r9d,dword ptr [rip+c294_v]
    imul r8d,dword ptr [rip+c294_v]
    xor r10d,r10d
c295_collect_phi:
    cmp r10d,[rip+c294_v]
    jae 3f
    lea eax,[r8+r10]
    lea rdx,[rip+c294_phi]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz 2f
    lea rdx,[rip+c294_alias]
    cmp [rdx+rax*4],eax
    jne 2f
    lea eax,[r9+r10]
    lea rdx,[rip+c294_out]
    mov eax,[rdx+rax*4]
    call c295_set
2:  inc r10d
    jmp c295_collect_phi
3:  inc r11d
    jmp c295_collect_edge
4:  ret
c295_to_dense:
    test eax,eax
    jz 1f
    call c294_root
    lea rdx,[rip+c295_dense]
    mov eax,[rdx+rax*4]
1:  ret
c295_set:
    test eax,eax
    jz 1f
    call c295_to_dense
    test eax,eax
    jz 1f
    lea rdx,[rip+c295_work]
    bts qword ptr [rdx],rax
1:  ret
c295_clear:
    test eax,eax
    jz 1f
    call c295_to_dense
    test eax,eax
    jz 1f
    lea rdx,[rip+c295_work]
    btr qword ptr [rdx],rax
1:  ret
c295_touch:
    test eax,eax
    jz 2f
    call c295_to_dense
    test eax,eax
    jz 2f
c295_touch_dense:
    lea rdx,[rip+c295_start]
    cmp [rdx+rax*4],ecx
    jbe 1f
    mov [rdx+rax*4],ecx
1:  lea rdx,[rip+c295_end]
    cmp [rdx+rax*4],ecx
    jae 2f
    mov [rdx+rax*4],ecx
2:  ret
c295_touch_set:
    mov r10d,1
1:  cmp r10d,[rip+c295_m]
    ja 3f
    bt qword ptr [rsi],r10
    jnc 2f
    mov eax,r10d
    call c295_touch_dense
2:  inc r10d
    jmp 1b
3:  ret
/* Bucket order is linear in the bounded instruction-position range.
 * Allocation decisions are O(8) per interval, with no M*M matrix. */
c295_buckets:
    /* Reads, writes and the last live-out use at most 2*N+1. */
    mov eax,[rip+c294_n]
    lea eax,[rax*2+1]
    mov [rip+c295_last_phase],eax
    mov ecx,1
1:  cmp ecx,[rip+c295_m]
    ja 3f
    lea rdx,[rip+c295_start]
    mov eax,[rdx+rcx*4]
    cmp eax,-1
    je 2f
    cmp eax,[rip+c295_last_phase]
    ja c294_bad
    lea rdx,[rip+c295_heads]
    mov esi,[rdx+rax*4]
    mov [rdx+rax*4],ecx
    lea rdx,[rip+c295_next]
    mov [rdx+rcx*4],esi
2:  inc ecx
    jmp 1b
3:  mov dword ptr [rip+c295_budget],8
    cmp dword ptr [rip+c295_stack_only],0
    je 4f
    mov dword ptr [rip+c295_budget],0
4:  mov dword ptr [rip+c295_position],0
c295_scan_position:
    mov eax,[rip+c295_position]
    cmp eax,[rip+c295_last_phase]
    ja c295_allocation_done
    lea rdx,[rip+c295_heads]
    mov eax,[rdx+rax*4]
    mov [rip+c295_current],eax
c295_scan_interval:
    mov esi,[rip+c295_current]
    test esi,esi
    jz c295_scan_next_position
    cmp dword ptr [rip+c303_active],0
    je 9f
    call c303_register_mask
9:  mov r8d,-1 /* first free register */
    mov r9d,-1 /* farthest-end register */
    xor r11d,r11d
    xor r10d,r10d
c295_active_scan:
    cmp r10d,[rip+c295_budget]
    jae c295_choose
    cmp dword ptr [rip+c303_active],0
    je 1f
    bt dword ptr [rip+c303_allowed_regs],r10d
    jnc c295_active_next
1:  lea rdx,[rip+c295_active]
    mov eax,[rdx+r10*4]
    test eax,eax
    jz c295_free
    lea rdx,[rip+c295_end]
    mov eax,[rdx+rax*4]
    cmp eax,[rip+c295_position]
    jae c295_still_active
    lea rdx,[rip+c295_active]
    mov dword ptr [rdx+r10*4],0
c295_free:
    cmp r8d,-1
    je 1f
    /* Prefer a legal volatile register before charging the callee for
     * saving a nonvolatile register, but preserve prior single-unit choices. */
    cmp dword ptr [rip+c303_active],0
    je c295_active_next
    cmp r8d,2
    jae c295_active_next
    cmp r10d,2
    jb c295_active_next
    cmp r10d,4
    ja c295_active_next
1:  mov r8d,r10d
    jmp c295_active_next
c295_still_active:
    cmp eax,r11d
    jbe c295_active_next
    mov r11d,eax
    mov r9d,r10d
c295_active_next:
    inc r10d
    jmp c295_active_scan
c295_choose:
    call c300_prefer_lhs
    cmp r8d,-1
    jne c295_assign_reg
    cmp r9d,-1
    je c295_spill_new
    lea rdx,[rip+c295_end]
    cmp r11d,[rdx+rsi*4]
    jbe c295_spill_new
    lea rdx,[rip+c295_active]
    mov eax,[rdx+r9*4]
    call c295_spill /* evicted interval has a stack home for its entire life */
    mov r8d,r9d
c295_assign_reg:
    lea rdx,[rip+c295_active]
    mov [rdx+r8*4],esi
    lea rdx,[rip+c295_back]
    mov eax,[rdx+rsi*4]
    lea rdx,[rip+c295_phys]
    lea ecx,[r8+1]
    mov [rdx+rax],cl
    jmp c295_scan_next_interval
c295_spill_new:
    mov eax,esi
    call c295_spill
c295_scan_next_interval:
    lea rdx,[rip+c295_next]
    mov eax,[rdx+rsi*4]
    mov [rip+c295_current],eax
    jmp c295_scan_interval
c295_scan_next_position:
    inc dword ptr [rip+c295_position]
    jmp c295_scan_position
c295_spill:
    lea rdx,[rip+c295_back]
    mov eax,[rdx+rax*4]
    lea rdx,[rip+c295_phys]
    mov byte ptr [rdx+rax],0
    inc dword ptr [rip+c294_homes]
    mov ecx,[rip+c294_homes]
    lea rdx,[rip+c294_home]
    mov [rdx+rax*4],ecx
    ret
/* Reuse spill slots only after the conservative interval has ended.
 * Start/release buckets avoid quadratic scans and need no heap allocator. */
c295_allocation_done:
    mov dword ptr [rip+c294_homes],0
    mov dword ptr [rip+c295_position],0
c295_slot_position:
    mov ecx,[rip+c295_position]
    cmp ecx,[rip+c295_last_phase]
    ja c295_count_locations
    lea rdx,[rip+c295_release]
    mov eax,[rdx+rcx*4]
c295_release_slot:
    test eax,eax
    jz c295_slot_starts
    mov r8d,eax
    lea rdx,[rip+c295_back]
    mov eax,[rdx+rax*4]
    lea rdx,[rip+c294_home]
    mov eax,[rdx+rax*4]
    mov ecx,[rip+c295_free_head]
    lea rdx,[rip+c295_free_next]
    mov [rdx+rax*4],ecx
    mov [rip+c295_free_head],eax
    lea rdx,[rip+c295_release_next]
    mov eax,[rdx+r8*4]
    jmp c295_release_slot
c295_slot_starts:
    mov ecx,[rip+c295_position]
    lea rdx,[rip+c295_heads]
    mov r8d,[rdx+rcx*4]
c295_rehome_interval:
    test r8d,r8d
    jz c295_slot_next_position
    lea rdx,[rip+c295_back]
    mov r9d,[rdx+r8*4]
    lea rdx,[rip+c295_phys]
    cmp byte ptr [rdx+r9],0
    jne c295_rehome_next
    mov eax,[rip+c295_free_head]
    test eax,eax
    jz 1f
    lea rdx,[rip+c295_free_next]
    mov ecx,[rdx+rax*4]
    mov [rip+c295_free_head],ecx
    jmp 2f
1:  inc dword ptr [rip+c294_homes]
    mov eax,[rip+c294_homes]
2:  lea rdx,[rip+c294_home]
    mov [rdx+r9*4],eax
    lea rdx,[rip+c295_end]
    mov eax,[rdx+r8*4]
    inc eax
    lea rdx,[rip+c295_release]
    mov ecx,[rdx+rax*4]
    mov [rdx+rax*4],r8d
    lea rdx,[rip+c295_release_next]
    mov [rdx+r8*4],ecx
c295_rehome_next:
    lea rdx,[rip+c295_next]
    mov r8d,[rdx+r8*4]
    jmp c295_rehome_interval
c295_slot_next_position:
    inc dword ptr [rip+c295_position]
    jmp c295_slot_position
c295_count_locations:
    mov ecx,1
1:  cmp ecx,[rip+c295_m]
    ja 4f
    lea rdx,[rip+c295_start]
    cmp dword ptr [rdx+rcx*4],-1
    je 3f
    lea rdx,[rip+c295_back]
    mov eax,[rdx+rcx*4]
    lea rdx,[rip+c295_phys]
    cmp byte ptr [rdx+rax],0
    je 2f
    inc dword ptr [rip+c295_assigned]
    jmp 3f
2:  inc dword ptr [rip+c295_spilled]
3:  inc ecx
    jmp 1b
4:  mov eax,[rip+c294_homes]
    add eax,2
    shl eax,3
    add eax,15
    and eax,-16
    mov [rip+c295_frame],eax
    cmp dword ptr [rip+c303_active],0
    jne c303_plan_frame
    ret
/* Report immutable SSA IDs, resolved aliases and final physical locations.
 * Header magic + version,S,budget,homes,assigned,spilled,frame,B,N (9 u32).
 * S+1 entries: {root SSA, physical x86 register or 0xff, home, start, end}. */
c295_dump_alloc:
    call c294_coalesce
    call c296_prepare
    call c295_allocate
    lea rdi,[rip+c294_output]
    mov rax,[rip+c295_alloc_magic]
    stosq
    mov eax,3
    stosd
    mov eax,[rip+c294_slots]
    stosd
    mov eax,[rip+c295_budget]
    stosd
    mov eax,[rip+c294_homes]
    stosd
    mov eax,[rip+c295_assigned]
    stosd
    mov eax,[rip+c295_spilled]
    stosd
    mov eax,[rip+c295_frame]
    stosd
    mov eax,[rip+c294_b]
    stosd
    mov eax,[rip+c294_n]
    stosd
    xor ebx,ebx
1:  cmp ebx,[rip+c294_slots]
    ja 4f
    mov eax,ebx
    call c294_root
    stosd
    mov eax,0xfe
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rbx],0
    jne 2f
    mov eax,0xfd
    lea rdx,[rip+c296_flags]
    cmp byte ptr [rdx+rbx],0
    jne 2f
    mov eax,0xff
    lea rdx,[rip+c295_phys]
    movzx ecx,byte ptr [rdx+rbx]
    test ecx,ecx
    jz 2f
    lea rdx,[rip+c295_regs]
    movzx eax,byte ptr [rdx+rcx]
2:  stosd
    lea rdx,[rip+c294_home]
    mov eax,[rdx+rbx*4]
    stosd
    lea rdx,[rip+c295_dense]
    mov ecx,[rdx+rbx*4]
    mov eax,-1
    test ecx,ecx
    jz 3f
    lea rdx,[rip+c295_start]
    mov eax,[rdx+rcx*4]
3:  stosd
    xor eax,eax
    test ecx,ecx
    jz 5f
    lea rdx,[rip+c295_end]
    mov eax,[rdx+rcx*4]
5:  stosd
    inc ebx
    jmp 1b
4:  jmp c294_publish
/* Runtime moves use only RAX/RCX scratch; chosen persistent GPRs survive
 * GETC/PUTC's Linux SYSCALL clobbers and scratch argument setup. */
c295_load_rax:
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne c296_literal_rax
    lea rdx,[rip+c296_flags]
    cmp byte ptr [rdx+rax],0
    jne c294_bad
    lea rdx,[rip+c295_phys]
    movzx edx,byte ptr [rdx+rax]
    test edx,edx
    jz c295_rax_stack
    lea rax,[rip+c295_regs]
    movzx eax,byte ptr [rax+rdx]
    mov edx,eax
    shr edx,3
    shl edx,2
    or edx,0x48
    C294_BYTE dl
    C294_BYTE 0x89
    mov edx,eax
    and edx,7
    shl edx,3
    or edx,0xc0
    C294_BYTE dl
    ret
c295_rax_stack:
    lea rdx,[rip+c294_home]
    mov eax,[rdx+rax*4]
    jmp c294_load_home
c295_load_rcx:
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne c296_literal_rcx
    lea rdx,[rip+c296_flags]
    cmp byte ptr [rdx+rax],0
    jne c294_bad
    lea rdx,[rip+c295_phys]
    movzx edx,byte ptr [rdx+rax]
    test edx,edx
    jz c295_rcx_stack
    lea rax,[rip+c295_regs]
    movzx eax,byte ptr [rax+rdx]
    mov edx,eax
    shr edx,3
    shl edx,2
    or edx,0x48
    C294_BYTE dl
    C294_BYTE 0x89
    mov edx,eax
    and edx,7
    shl edx,3
    or edx,0xc1
    C294_BYTE dl
    ret
c295_rcx_stack:
    lea rdx,[rip+c294_home]
    mov eax,[rdx+rax*4]
    C294_BYTE 0x49
    C294_BYTE 0x8b
    C294_BYTE 0x8c
    C294_BYTE 0x24
    shl eax,3
    C294_DWORD eax
    ret
c295_store_rax:
    lea rdx,[rip+c295_phys]
    movzx edx,byte ptr [rdx+rax]
    test edx,edx
    jz c295_store_stack
    lea rax,[rip+c295_regs]
    movzx eax,byte ptr [rax+rdx]
    mov edx,eax
    shr edx,3
    or edx,0x48
    C294_BYTE dl
    C294_BYTE 0x89
    and eax,7
    or eax,0xc0
    C294_BYTE al
    ret
c295_store_stack:
    lea rdx,[rip+c294_home]
    mov eax,[rdx+rax*4]
    jmp c294_store_home
/* Machine-location parallel copy scheduling. Locations 1..8 are register
 * bank IDs; 0x10000000|slot denotes a stack home. One cycle scratch slot.
 * Source-use counts implement the safe-destination rule; cycles save the
 * old destination and redirect its pending uses to the scratch location. */
.section .bss
c295_copy_n: .skip 4
c295_copy_left: .skip 4
c295_move_dest: .skip 4
c295_copy_dest: .skip C294_V*4
c295_copy_src: .skip C294_V*4
c295_copy_alive: .skip C294_V
c295_loc_uses: .skip (C295_MAX+16)*2
.section .text
c295_location:
    call c294_root
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    je 2f
    or eax,0x20000000
    ret
2:
    lea rdx,[rip+c295_phys]
    movzx edx,byte ptr [rdx+rax]
    test edx,edx
    jz 1f
    mov eax,edx
    ret
1:  lea rdx,[rip+c294_home]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz c294_bad
    or eax,0x10000000
    ret
c295_loc_index:
    test eax,0x20000000
    jz 2f
    xor eax,eax
    ret
2:
    test eax,0x10000000
    jz 1f
    and eax,0x0fffffff
    add eax,8
1:  ret
c295_schedule_edge:
    mov dword ptr [rip+c295_copy_n],0
    xor r10d,r10d
    mov r8d,[rip+c294_succ]
    imul r8d,dword ptr [rip+c294_v]
    mov r9d,[rip+c294_block]
    imul r9d,dword ptr [rip+c294_v]
c295_copy_collect:
    cmp r10d,[rip+c294_v]
    jae c295_copy_counts
    lea eax,[r8+r10]
    lea rdx,[rip+c294_phi]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz 3f
    lea rdx,[rip+c294_alias]
    cmp [rdx+rax*4],eax
    jne 3f
    lea rdx,[rip+c296_const]
    cmp byte ptr [rdx+rax],0
    jne 3f
    call c295_location
    mov r11d,eax
    lea eax,[r9+r10]
    lea rdx,[rip+c294_out]
    mov eax,[rdx+rax*4]
    call c295_location
    cmp eax,r11d
    je 3f
    mov ecx,[rip+c295_copy_n]
    lea rdx,[rip+c295_copy_src]
    mov [rdx+rcx*4],eax
    lea rdx,[rip+c295_copy_dest]
    mov [rdx+rcx*4],r11d
    lea rdx,[rip+c295_copy_alive]
    mov byte ptr [rdx+rcx],1
    inc dword ptr [rip+c295_copy_n]
3:  inc r10d
    jmp c295_copy_collect
c295_copy_counts:
    mov eax,[rip+c295_copy_n]
    mov [rip+c295_copy_left],eax
    xor r10d,r10d
1:  cmp r10d,[rip+c295_copy_n]
    jae 3f
    lea rdx,[rip+c295_copy_src]
    mov eax,[rdx+r10*4]
    call c295_loc_index
    lea rdx,[rip+c295_loc_uses]
    mov word ptr [rdx+rax*2],0
    lea rdx,[rip+c295_copy_dest]
    mov eax,[rdx+r10*4]
    call c295_loc_index
    lea rdx,[rip+c295_loc_uses]
    mov word ptr [rdx+rax*2],0
    inc r10d
    jmp 1b
3:  mov eax,[rip+c294_homes]
    add eax,9 /* home count + cycle slot 1 + register-index offset 8 */
    lea rdx,[rip+c295_loc_uses]
    mov word ptr [rdx+rax*2],0
    xor r10d,r10d
1:  cmp r10d,[rip+c295_copy_n]
    jae c295_copy_ready_pass
    lea rdx,[rip+c295_copy_src]
    mov eax,[rdx+r10*4]
    call c295_loc_index
    lea rdx,[rip+c295_loc_uses]
    inc word ptr [rdx+rax*2]
    inc r10d
    jmp 1b
c295_copy_ready_pass:
    cmp dword ptr [rip+c295_copy_left],0
    je c295_copy_done
    xor r10d,r10d
c295_copy_ready:
    cmp r10d,[rip+c295_copy_n]
    jae c295_copy_cycle
    lea rdx,[rip+c295_copy_alive]
    cmp byte ptr [rdx+r10],0
    je 3f
    lea rdx,[rip+c295_copy_dest]
    mov eax,[rdx+r10*4]
    call c295_loc_index
    lea rdx,[rip+c295_loc_uses]
    cmp word ptr [rdx+rax*2],0
    jne 3f
    lea rdx,[rip+c295_copy_src]
    mov eax,[rdx+r10*4]
    lea rdx,[rip+c295_copy_dest]
    mov edx,[rdx+r10*4]
    call c296_move_locations
    lea rdx,[rip+c295_copy_alive]
    mov byte ptr [rdx+r10],0
    dec dword ptr [rip+c295_copy_left]
    lea rdx,[rip+c295_copy_src]
    mov eax,[rdx+r10*4]
    call c295_loc_index
    lea rdx,[rip+c295_loc_uses]
    dec word ptr [rdx+rax*2]
    jmp c295_copy_ready_pass
3:  inc r10d
    jmp c295_copy_ready
c295_copy_cycle:
    mov eax,[rip+c294_homes]
    add eax,9
    lea rdx,[rip+c295_loc_uses]
    cmp word ptr [rdx+rax*2],0
    jne c294_bad /* cycle scratch may never overwrite a pending use */
    xor r10d,r10d
1:  lea rdx,[rip+c295_copy_alive]
    cmp byte ptr [rdx+r10],0
    jne 2f
    inc r10d
    cmp r10d,[rip+c295_copy_n]
    jb 1b
    jmp c294_bad
2:  lea rdx,[rip+c295_copy_dest]
    mov r11d,[rdx+r10*4]
    mov eax,r11d
    call c295_load_location
    mov eax,[rip+c294_homes]
    inc eax
    call c294_store_home
    xor r10d,r10d
1:  cmp r10d,[rip+c295_copy_n]
    jae 3f
    lea rdx,[rip+c295_copy_alive]
    cmp byte ptr [rdx+r10],0
    je 2f
    lea rdx,[rip+c295_copy_src]
    cmp [rdx+r10*4],r11d
    jne 2f
    mov eax,[rip+c294_homes]
    inc eax
    or eax,0x10000000
    mov [rdx+r10*4],eax
    call c295_loc_index
    lea rdx,[rip+c295_loc_uses]
    inc word ptr [rdx+rax*2]
2:  inc r10d
    jmp 1b
3:  mov eax,r11d
    call c295_loc_index
    lea rdx,[rip+c295_loc_uses]
    mov word ptr [rdx+rax*2],0
    jmp c295_copy_ready_pass
c295_copy_done:
    ret
c295_load_location:
    test eax,0x20000000
    jz 2f
    and eax,0x1fffffff
    jmp c296_literal_rax
2:
    test eax,0x10000000
    jz 1f
    and eax,0x0fffffff
    jmp c294_load_home
1:  lea rdx,[rip+c295_regs]
    movzx eax,byte ptr [rdx+rax]
    mov edx,eax
    shr edx,3
    shl edx,2
    or edx,0x48
    C294_BYTE dl
    C294_BYTE 0x89
    mov edx,eax
    and edx,7
    shl edx,3
    or edx,0xc0
    C294_BYTE dl
    ret
c295_store_location:
    test eax,0x20000000
    jnz c294_bad
    test eax,0x10000000
    jz 1f
    and eax,0x0fffffff
    jmp c294_store_home
1:  lea rdx,[rip+c295_regs]
    movzx eax,byte ptr [rdx+rax]
    mov edx,eax
    shr edx,3
    or edx,0x48
    C294_BYTE dl
    C294_BYTE 0x89
    and eax,7
    or eax,0xc0
    C294_BYTE al
    ret
