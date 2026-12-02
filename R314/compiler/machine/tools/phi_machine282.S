/* Kru R282 native spill-backed Machine-CFG edge block planner.
 * Derives stable per-function spill-slot identities from the complete
 * verified KSED280 manifest; uses R279 proven parallel scheduler.
 * Emits typed, ordered Machine edge-copy blocks (KMCF282!).
 * This is NOT a full function allocator or code emitter.
 * No libc/C/LLVM/Python runtime.
 */
/* Kru R279 native PHI edge parallel-copy scheduler.
 * Independent buildable foundation for future SSA->Machine lowering.
 * Linux x86-64 syscalls only, no libc, C, LLVM, runtime heap or VM.
 *
 * stdin (binary, little endian):
 *   byte[8] "KPHI279!", u32 version=1, u32 move_count 0..4096
 *   move_count * {u32 dst, u32 src, u32 bank} (bank 1=GPR, 2=XMM)
 * stdout on success:
 *   byte[8] "KPMV279!", u32 version=1, u32 sequential_move_count
 *   sequential_move_count * {u32 dst, u32 src, u32 bank}
 *
 * Scratch location 0xfffffffe (GPR) or 0xfffffffd (XMM) is reserved.
 * All locations represent storage locations, not SSA value identities.
 * The caller must materialize the two reserved scratch locations and ensure
 * they cannot alias allocated physical locations. This tool does NOT assign
 * registers or insert instructions into the compiler's Machine IR.
 *
 * Semantics: all inputs are read from the state before any move on the edge.
 * Destinations must be unique. Source matching an input destination must
 * have the same bank. External source bank is defined by its move.
 * Self-copies are no-ops; all input validation precedes stdout emission.
 * Format error exit=64, I/O error exit=74, success exit=0.
 */
.intel_syntax noprefix
.equ MAX_MOVES, 4096
.ifdef KRU_R280_EDGE_MODE
.equ INPUT_MAX, (16 + MAX_MOVES*28)
.else
.equ INPUT_MAX, (16 + MAX_MOVES*12)
.endif
.equ OUTPUT_MAX, (16 + MAX_MOVES*24)
.section .rodata
input_magic:  .ascii "KPHI279!"
output_magic: .ascii "KPMV279!"
.section .bss
.balign 16
input_data: .skip INPUT_MAX+1
.ifdef KRU_R280_EDGE_MODE
edge_packet: .skip (16 + MAX_MOVES*12)
edge_record: .skip 16
edge_selection: .skip 4
edge_count: .skip 4
.endif
output_data: .skip OUTPUT_MAX
.ifdef KRU_R282_MACHINE_MODE
/* Up to 8192 distinct SSA nodes in the selected function, including
 * all manifest edges, plus two explicitly allocated scratch spill slots. */
.equ R282_MAX_SLOTS, 8192
.equ R282_HASH_SIZE, 16384
.equ R282_MAX_PACKET, (48+(R282_MAX_SLOTS+2)*8+MAX_MOVES*2*26+10)
r282_hash: .skip R282_HASH_SIZE*4
r282_ids: .skip R282_MAX_SLOTS*4
r282_banks: .skip R282_MAX_SLOTS*4
r282_packet: .skip R282_MAX_PACKET
r282_selected_fn: .skip 4
r282_slots: .skip 4
r282_layout_count: .skip 4
r282_frame_bytes: .skip 4
r282_packet_bytes: .skip 4
.endif
dest: .skip MAX_MOVES*4
source: .skip MAX_MOVES*4
bank: .skip MAX_MOVES*4
blocked: .skip MAX_MOVES*4
/* Sparse, open-addressed location index; zero = absent, index+1 = present. */
dest_map: .skip 8192*4
source_map: .skip 8192*4
/* Reverse source dependency linked lists keyed by destination index. */
dep_head: .skip MAX_MOVES*4
dep_next: .skip MAX_MOVES*4
ready_queue: .skip MAX_MOVES*4
queue_head: .skip 4
queue_tail: .skip 4
cycle_cursor: .skip 4
tmp_gpr_live: .skip 4
tmp_xmm_live: .skip 4
active: .skip MAX_MOVES
move_count: .skip 4
pending_count: .skip 4
emitted_count: .skip 4
read_size: .skip 8
write_size: .skip 8
.balign 16
.section .text
.global _start
_start:
.ifdef KRU_R280_EDGE_MODE
    /* Require a single decimal input-record index, not a raw offset. */
    cmp dword ptr [rsp],2
    jne format_error
    mov rsi,[rsp+16]
    xor eax,eax
    xor ecx,ecx
.L280_parse_index:
    movzx edx,byte ptr [rsi]
    test edx,edx
    jz .L280_index_done
    sub edx,48
    cmp edx,9
    ja format_error
    imul eax,eax,10
    add eax,edx
    cmp eax,4095
    ja format_error
    inc ecx
    inc rsi
    jmp .L280_parse_index
.L280_index_done:
    test ecx,ecx
    jz format_error
    mov [rip+edge_selection],eax
.endif
    /* Read the entire bounded packet; accept EOF only at a record boundary. */
    xor r12d,r12d
.read_loop:
    cmp r12d,INPUT_MAX+1
    jae format_error
    xor eax,eax                   /* read */
    xor edi,edi                   /* stdin */
    lea rsi,[rip+input_data]
    add rsi,r12
    mov edx,INPUT_MAX+1
    sub edx,r12d
    syscall
    cmp rax,-4                    /* EINTR */
    je .read_loop
    test rax,rax
    js io_error
    jz .read_done
    add r12,rax
    jmp .read_loop
.read_done:
.ifdef KRU_R280_EDGE_MODE
 .ifdef KRU_R282_MACHINE_MODE
    call r282_index_manifest
 .endif
    call r280_extract_edge
.endif
    cmp r12,16
    jb format_error
    lea rax,[rip+input_magic]
    mov rax,[rax]
    cmp qword ptr [rip+input_data],rax
    jne format_error
    cmp dword ptr [rip+input_data+8],1
    jne format_error
    mov r13d,[rip+input_data+12]
    cmp r13d,MAX_MOVES
    ja format_error
    lea eax,[r13+r13*2]
    shl eax,2
    add eax,16
    cmp r12d,eax
    jne format_error
    mov [rip+move_count],r13d

    /* Parse and validate the entire input before writing a single byte.
     * O(N^2) duplicate-destination / class consistency checks. */
    xor r14d,r14d
.parse:
    cmp r14d,r13d
    jae .parsed
    mov eax,r14d
    lea rbx,[rax+rax*2]
    shl rbx,2
    lea rdx,[rip+input_data+16]
    mov edi,[rdx+rbx]
    mov esi,[rdx+rbx+4]
    mov ecx,[rdx+rbx+8]
    cmp ecx,1
    je .valid_bank
    cmp ecx,2
    jne format_error
.valid_bank:
    /* Disallow reserved scratch values in ANY user input bank. */
    cmp edi,0xfffffffd
    jae format_error
    cmp esi,0xfffffffd
    jae format_error
    lea rdx,[rip+dest]
    mov [rdx+r14*4],edi
    lea rdx,[rip+source]
    mov [rdx+r14*4],esi
    lea rdx,[rip+bank]
    mov [rdx+r14*4],ecx
    lea rdx,[rip+active]
    cmp edi,esi
    je .self_move
    mov byte ptr [rdx+r14],1
    inc dword ptr [rip+pending_count]
.self_move:
    inc r14d
    jmp .parse
.parsed:
    /* Build the checked, bounded u32 location hash map. The source IDs
     * must retain their full 32 bits (no u16 truncation). */
    xor r14d,r14d
.index_dest:
    cmp r14d,r13d
    jae .index_done
    lea rdx,[rip+dest]
    mov edi,[rdx+r14*4]
    call lookup_dest
    cmp eax,-1
    jne format_error            /* duplicate destination */
    lea r8,[rip+dest_map]
    lea ecx,[r14+1]
    mov [r8+rdx*4],ecx          /* slot returned by lookup_dest */
    inc r14d
    jmp .index_dest
.index_done:
    /* Validate source bank, and build reverse dependencies in O(N).
     * Only active non-self copies participate in the scheduler. */
    xor r14d,r14d
.index_source:
    cmp r14d,r13d
    jae .ready_initial
    lea r8,[rip+source]
    mov edi,[r8+r14*4]
    call lookup_dest
    mov ebx,eax
    cmp ebx,-1
    je .source_not_dest
    lea r8,[rip+bank]
    mov ecx,[r8+r14*4]
    cmp ecx,[r8+rbx*4]
    jne format_error
.source_not_dest:
    /* Each physical location also has exactly one source register bank,
     * even if it is never a destination in this parallel-copy set. */
    lea r8,[rip+source]
    mov edi,[r8+r14*4]
    call lookup_source
    cmp eax,-1
    je .new_source
    lea r8,[rip+bank]
    mov ecx,[r8+r14*4]
    cmp ecx,[r8+rax*4]
    jne format_error
    jmp .source_bank_ok
.new_source:
    lea r8,[rip+source_map]
    lea ecx,[r14+1]
    mov [r8+rdx*4],ecx
.source_bank_ok:
    lea r8,[rip+active]
    cmp byte ptr [r8+r14],0
    je .source_done
    cmp ebx,-1
    je .source_done
    mov r15d,ebx
    cmp byte ptr [r8+r15],0
    je .source_done /* a self-copy is already satisfied */
    lea r8,[rip+blocked]
    inc dword ptr [r8+r15*4]
    lea r8,[rip+dep_head]
    mov edx,[r8+r15*4]
    lea r9,[rip+dep_next]
    mov [r9+r14*4],edx
    lea edx,[r14+1]
    mov [r8+r15*4],edx
.source_done:
    inc r14d
    jmp .index_source
.ready_initial:
    xor r14d,r14d
.init_ready_loop:
    cmp r14d,r13d
    jae .schedule
    lea r8,[rip+active]
    cmp byte ptr [r8+r14],0
    je .init_ready_next
    lea r8,[rip+blocked]
    cmp dword ptr [r8+r14*4],0
    jne .init_ready_next
    mov edi,r14d
    call enqueue_ready
.init_ready_next:
    inc r14d
    jmp .init_ready_loop
.schedule:
    cmp dword ptr [rip+pending_count],0
    je .write_output
    mov eax,[rip+queue_head]
    cmp eax,[rip+queue_tail]
    jae .break_cycle
    lea r8,[rip+ready_queue]
    mov r14d,[r8+rax*4]
    inc eax
    mov [rip+queue_head],eax
    lea r8,[rip+active]
    cmp byte ptr [r8+r14],0
    je format_error
    lea r8,[rip+blocked]
    cmp dword ptr [r8+r14*4],0
    jne format_error
    /* Perform the ready copy. No remaining copy reads its destination. */
    lea r8,[rip+dest]
    mov edi,[r8+r14*4]
    lea r8,[rip+source]
    mov esi,[r8+r14*4]
    lea r8,[rip+bank]
    mov edx,[r8+r14*4]
    call emit_move
    lea r8,[rip+active]
    mov byte ptr [r8+r14],0
    dec dword ptr [rip+pending_count]
    lea r8,[rip+source]
    mov esi,[r8+r14*4]
    cmp esi,0xfffffffe
    je .consumed_gpr_tmp
    cmp esi,0xfffffffd
    je .consumed_xmm_tmp
    mov edi,esi
    call lookup_dest
    cmp eax,-1
    je .schedule
    lea r8,[rip+active]
    cmp byte ptr [r8+rax],0
    je .schedule
    lea r8,[rip+blocked]
    cmp dword ptr [r8+rax*4],0
    je format_error
    dec dword ptr [r8+rax*4]
    jne .schedule
    mov edi,eax
    call enqueue_ready
    jmp .schedule
.consumed_gpr_tmp:
    cmp dword ptr [rip+tmp_gpr_live],0
    je format_error
    dec dword ptr [rip+tmp_gpr_live]
    jmp .schedule
.consumed_xmm_tmp:
    cmp dword ptr [rip+tmp_xmm_live],0
    je format_error
    dec dword ptr [rip+tmp_xmm_live]
    jmp .schedule
.break_cycle:
    /* No ready edge, so choose an unfinished move whose destination is
     * blocked. Save the old destination in one bank-local scratch slot. */
    mov r14d,[rip+cycle_cursor]
.find_cycle:
    cmp r14d,r13d
    jae format_error
    lea r8,[rip+active]
    cmp byte ptr [r8+r14],0
    jne .cycle_found
    inc r14d
    jmp .find_cycle
.cycle_found:
    lea eax,[r14+1]
    mov [rip+cycle_cursor],eax
    lea r8,[rip+bank]
    mov edx,[r8+r14*4]
    mov edi,0xfffffffe
    cmp edx,1
    je .cycle_gpr
    cmp dword ptr [rip+tmp_xmm_live],0
    jne format_error
    mov edi,0xfffffffd
    jmp .temp_set
.cycle_gpr:
    cmp dword ptr [rip+tmp_gpr_live],0
    jne format_error
.temp_set:
    mov r10d,edi
    lea r8,[rip+dest]
    mov esi,[r8+r14*4]
    call emit_move
    /* Redirect only the consumers of the selected destination; reverse
     * dependencies were indexed once during input validation. */
    lea r8,[rip+dest]
    mov r11d,[r8+r14*4]
    lea r8,[rip+dep_head]
    mov r15d,[r8+r14*4]   /* dependent index + 1, or 0 */
.redirect:
    test r15d,r15d
    jz .redirect_done
    dec r15d
    lea r8,[rip+dep_next]
    mov ebx,[r8+r15*4]   /* capture next before modifying this entry */
    lea r8,[rip+active]
    cmp byte ptr [r8+r15],0
    je .redirect_next
    lea r8,[rip+source]
    cmp [r8+r15*4],r11d
    jne .redirect_next
    mov [r8+r15*4],r10d
    lea r8,[rip+blocked]
    cmp dword ptr [r8+r14*4],0
    je format_error
    dec dword ptr [r8+r14*4]
    cmp r10d,0xfffffffe
    jne .count_xmm_tmp
    inc dword ptr [rip+tmp_gpr_live]
    jmp .redirect_next
.count_xmm_tmp:
    inc dword ptr [rip+tmp_xmm_live]
.redirect_next:
    mov r15d,ebx
    jmp .redirect
.redirect_done:
    lea r8,[rip+blocked]
    cmp dword ptr [r8+r14*4],0
    jne format_error
    mov edi,r14d
    call enqueue_ready
    jmp .schedule

.ifdef KRU_R280_EDGE_MODE
/* Transform exactly one verified predecessor-edge group from KSED280 into
 * a validated KPHI279 packet; the rest of this same native executable then
 * executes R279's normal parallel-copy scheduler. No intermediate process. */
r280_extract_edge:
    cmp r12,16
    jb format_error
    mov rax,0x213038324445534b /* KSED280! */
    cmp qword ptr [rip+input_data],rax
    jne format_error
    cmp dword ptr [rip+input_data+8],1
    jne format_error
    mov r13d,[rip+input_data+12]
    cmp r13d,MAX_MOVES
    ja format_error
    mov eax,r13d
    imul eax,28
    add eax,16
    cmp r12d,eax
    jne format_error
    mov eax,[rip+edge_selection]
    cmp eax,r13d
    jae format_error
    imul rax,28
    lea rdx,[rip+input_data+16]
    add rdx,rax
    movdqu xmm0,xmmword ptr [rdx]
    movdqu xmmword ptr [rip+edge_record],xmm0
    mov dword ptr [rip+edge_count],0
    xor r14d,r14d
.L280_scan:
    cmp r14d,r13d
    jae .L280_scan_done
    mov eax,r14d
    imul rax,28
    lea rdx,[rip+input_data+16]
    add rdx,rax
    /* Validate entire input, including unselected records. */
    mov eax,[rdx+16]
    test eax,eax
    jz format_error
    cmp eax,0xfffffffd
    jae format_error
    mov eax,[rdx+20]
    test eax,eax
    jz format_error
    cmp eax,0xfffffffd
    jae format_error
    mov eax,[rdx+24]
    cmp eax,1
    je .L280_bank_valid
    cmp eax,2
    jne format_error
.L280_bank_valid:
    movdqu xmm0,xmmword ptr [rdx]
    movdqu xmm1,xmmword ptr [rip+edge_record]
    pcmpeqd xmm0,xmm1
    pmovmskb eax,xmm0
    cmp eax,0xffff
    jne .L280_scan_next
    mov eax,[rip+edge_count]
    cmp eax,MAX_MOVES
    jae format_error
    imul rax,12
    lea rdi,[rip+edge_packet+16]
    add rdi,rax
    mov eax,[rdx+16]
    mov [rdi],eax
    mov eax,[rdx+20]
    mov [rdi+4],eax
    mov eax,[rdx+24]
    mov [rdi+8],eax
    inc dword ptr [rip+edge_count]
.L280_scan_next:
    inc r14d
    jmp .L280_scan
.L280_scan_done:
    mov rax,0x213937324948504b /* KPHI279! */
    mov [rip+edge_packet],rax
    mov dword ptr [rip+edge_packet+8],1
    mov eax,[rip+edge_count]
    mov [rip+edge_packet+12],eax
    imul eax,12
    add eax,16
    mov r12d,eax
    lea rdi,[rip+input_data]
    lea rsi,[rip+edge_packet]
    mov ecx,eax
    rep movsb
    ret
.endif


.ifdef KRU_R282_MACHINE_MODE
/* Slot identity is stable across all edge selections of ONE function,
 * because we index the complete manifest, not only the chosen edge. */
r282_index_manifest:
    cmp r12,16
    jb format_error
    mov rax,0x213038324445534b
    cmp qword ptr [rip+input_data],rax
    jne format_error
    cmp dword ptr [rip+input_data+8],1
    jne format_error
    mov r13d,[rip+input_data+12]
    cmp r13d,MAX_MOVES
    ja format_error
    mov eax,r13d
    imul eax,28
    add eax,16
    cmp r12d,eax
    jne format_error
    mov eax,[rip+edge_selection]
    cmp eax,r13d
    jae format_error
    imul rax,28
    lea rbx,[rip+input_data+16]
    mov eax,[rbx+rax]
    mov [rip+r282_selected_fn],eax
    xor r14d,r14d
.L282_index_loop:
    cmp r14d,r13d
    jae .L282_index_done
    mov eax,r14d
    imul rax,28
    lea rbx,[rip+input_data+16]
    add rbx,rax
    mov eax,[rbx]
    cmp eax,[rip+r282_selected_fn]
    jne .L282_index_next
    mov esi,[rbx+24]
    cmp esi,1
    je .L282_index_bank_ok
    cmp esi,2
    jne format_error
.L282_index_bank_ok:
    mov edi,[rbx+16]
    call r282_add_slot
    mov esi,[rbx+24]
    mov edi,[rbx+20]
    call r282_add_slot
.L282_index_next:
    inc r14d
    jmp .L282_index_loop
.L282_index_done:
    mov eax,[rip+r282_slots]
    add eax,2                   /* GPR and XMM cycle scratch slots */
    mov [rip+r282_layout_count],eax
    lea eax,[rax*8+15]
    and eax,-16
    mov [rip+r282_frame_bytes],eax
    ret

/* Hash key = original 32-bit SSA ID; only one function selected.
 * Input EDI id, ESI bank. Return EAX dense 1-based stack slot.
 * ABI: clobbers RAX, RCX, RDX, R8, R9 only. */
r282_add_slot:
    test edi,edi
    jz format_error
    cmp edi,0xfffffffd
    jae format_error
    cmp esi,1
    je .L282_add_valid_class
    cmp esi,2
    jne format_error
.L282_add_valid_class:
    mov eax,edi
    imul eax,eax,0x9e3779b1
    shr eax,18
    mov edx,R282_HASH_SIZE
    lea r8,[rip+r282_hash]
.L282_add_probe:
    mov ecx,[r8+rax*4]
    test ecx,ecx
    jz .L282_add_new
    lea r9,[rip+r282_ids]
    cmp edi,[r9+rcx*4-4]
    jne .L282_add_next
    lea r9,[rip+r282_banks]
    cmp esi,[r9+rcx*4-4]
    jne format_error
    mov eax,ecx
    ret
.L282_add_next:
    inc eax
    and eax,R282_HASH_SIZE-1
    dec edx
    jnz .L282_add_probe
    jmp format_error
.L282_add_new:
    mov ecx,[rip+r282_slots]
    cmp ecx,R282_MAX_SLOTS
    jae format_error
    lea r9,[rip+r282_ids]
    mov [r9+rcx*4],edi
    lea r9,[rip+r282_banks]
    mov [r9+rcx*4],esi
    inc ecx
    mov [r8+rax*4],ecx
    mov [rip+r282_slots],ecx
    mov eax,ecx
    ret

/* After R279 has fully planned and validated moves, translate all virtual
 * IDs to spill-stack slot indices and emit one complete edge block packet.
 * The compiler's future frame contract must reserve all these slots plus
 * the explicit scratch slots; no register is assumed live or free. */
r282_emit_packet:
    mov rax,0x2132383246434d4b  /* KMCF282! */
    mov [rip+r282_packet],rax
    mov dword ptr [rip+r282_packet+8],1
    mov eax,[rip+r282_selected_fn]
    mov [rip+r282_packet+12],eax
    mov eax,[rip+edge_record+4]
    mov [rip+r282_packet+16],eax
    mov eax,[rip+edge_record+8]
    mov [rip+r282_packet+20],eax
    mov eax,[rip+edge_record+12]
    mov [rip+r282_packet+24],eax
    mov ecx,2                   /* virtual edge copy block */
    test eax,eax
    jz .L282_emit_kind
    mov ecx,1                   /* critical edge; physical split required */
.L282_emit_kind:
    mov [rip+r282_packet+28],ecx
    mov eax,[rip+r282_layout_count]
    mov [rip+r282_packet+32],eax
    mov eax,[rip+emitted_count]
    mov [rip+r282_packet+36],eax
    mov eax,[rip+r282_frame_bytes]
    mov [rip+r282_packet+40],eax
    /* +44 becomes relocatable x86-64 edge-block code length. */
    mov dword ptr [rip+r282_packet+44],0
    xor r14d,r14d
.L282_emit_layout:
    cmp r14d,[rip+r282_slots]
    jae .L282_emit_scratch
    lea eax,[r14*8]
    lea r11,[rip+r282_packet+48]
    add r11,rax
    lea r8,[rip+r282_ids]
    mov eax,[r8+r14*4]
    mov [r11],eax
    lea r8,[rip+r282_banks]
    mov eax,[r8+r14*4]
    mov [r11+4],eax
    inc r14d
    jmp .L282_emit_layout
.L282_emit_scratch:
    lea r11,[rip+r282_packet+48]
    lea r11,[r11+r14*8]
    mov dword ptr [r11],0xfffffffe
    mov dword ptr [r11+4],1
    mov dword ptr [r11+8],0xfffffffd
    mov dword ptr [r11+12],2
    mov eax,[rip+r282_layout_count]
    lea rax,[rax*8+48]
    lea r11,[rip+r282_packet]
    add r11,rax
    xor r14d,r14d
.L282_emit_moves:
    cmp r14d,[rip+emitted_count]
    jae .L282_emit_write
    mov eax,r14d
    lea rax,[rax+rax*2]
    lea r10,[rip+output_data+16]
    lea r10,[r10+rax*4]
    mov r15d,[r10+8]
    mov edi,[r10]
    mov esi,r15d
    call r282_lookup_slot
    mov [r11],eax
    mov edi,[r10+4]
    mov esi,r15d
    call r282_lookup_slot
    mov [r11+4],eax
    mov [r11+8],r15d
    add r11,12
    inc r14d
    jmp .L282_emit_moves
.L282_emit_write:
    /* Assemble a genuine x86-64 Machine CFG edge-copy block. All
     * virtual SSA locations are spill slots based at RBP, and R11 is
     * preserved while copying raw 64-bit data (including f64 bitfields).
     * The final JMP rel32 has displacement zero until an ELF/Machine-CFG
     * linker patches it to the successor. A trailing RET makes an
     * *unpatched* fragment callable in an isolated validation harness. */
    mov r15,r11
    mov word ptr [r11],0x5341          /* push r11 */
    add r11,2
    mov r14d,0
    mov eax,[rip+r282_layout_count]
    lea rax,[rax*8+48]
    lea r10,[rip+r282_packet]
    add r10,rax
.L282_encode_move:
    cmp r14d,[rip+emitted_count]
    jae .L282_encode_done
    mov eax,[r10+4]                   /* source spill slot */
    mov edx,1                          /* R11 <- spill */
    call r282_encode_mov
    mov eax,[r10]                      /* destination spill slot */
    mov edx,2                          /* spill <- R11 */
    call r282_encode_mov
    add r10,12
    inc r14d
    jmp .L282_encode_move
.L282_encode_done:
    mov word ptr [r11],0x5b41          /* pop r11 */
    add r11,2
    mov byte ptr [r11],0xe9           /* JMP successor, rel32 relocation */
    mov dword ptr [r11+1],0
    add r11,5
    mov byte ptr [r11],0xc3           /* isolated unpatched test return */
    inc r11
    mov rax,r11
    sub rax,r15
    mov dword ptr [rip+r282_packet+44],eax
    lea rax,[rip+r282_packet]
    sub r11,rax
    cmp r11,R282_MAX_PACKET
    ja format_error
    mov [rip+r282_packet_bytes],r11d
    xor r13d,r13d
.L282_emit_write_loop:
    cmp r13d,[rip+r282_packet_bytes]
    jae .L282_emit_done
    mov eax,1
    mov edi,1
    lea rsi,[rip+r282_packet]
    add rsi,r13
    mov edx,[rip+r282_packet_bytes]
    sub edx,r13d
    syscall
    cmp eax,-4
    je .L282_emit_write_loop
    test eax,eax
    jle io_error
    add r13,rax
    jmp .L282_emit_write_loop
.L282_emit_done:
    ret

/* x86-64 encoding: 4 bytes for near slots (disp8 in [-128,-8]),
 * 7 bytes for farther spill slots (disp32). This reduces the common
 * edge block by up to 6 bytes per PHI copy, without changing semantics.
 * Input EAX=1-based spill slot, EDX=1(load) / 2(store), R11=write ptr.
 * Output R11 advanced. Clobbers EAX, EDX only. */
r282_encode_mov:
    test eax,eax
    jz format_error
    cmp eax,R282_MAX_SLOTS+2
    ja format_error
    mov byte ptr [r11],0x4c
    mov byte ptr [r11+1],0x8b
    cmp edx,1
    je .L282_encode_kind_ready
    cmp edx,2
    jne format_error
    mov byte ptr [r11+1],0x89
.L282_encode_kind_ready:
    cmp eax,16
    ja .L282_encode_long
    mov byte ptr [r11+2],0x5d       /* [rbp+disp8] */
    shl eax,3
    neg eax
    mov byte ptr [r11+3],al
    add r11,4
    ret
.L282_encode_long:
    mov byte ptr [r11+2],0x9d       /* [rbp+disp32] */
    shl eax,3
    neg eax
    mov dword ptr [r11+3],eax
    add r11,7
    ret

/* Read-only lookup; only accepted SSA ID + bank combinations may be
 * referenced by an ordered move. Scratch is mapped to actual spill slots. */
r282_lookup_slot:
    cmp esi,1
    je .L282_lookup_bank_ok
    cmp esi,2
    jne format_error
.L282_lookup_bank_ok:
    cmp edi,0xfffffffe
    je .L282_lookup_gpr_tmp
    cmp edi,0xfffffffd
    je .L282_lookup_xmm_tmp
    mov eax,edi
    imul eax,eax,0x9e3779b1
    shr eax,18
    mov edx,R282_HASH_SIZE
    lea r8,[rip+r282_hash]
.L282_lookup_probe:
    mov ecx,[r8+rax*4]
    test ecx,ecx
    jz format_error
    lea r9,[rip+r282_ids]
    cmp edi,[r9+rcx*4-4]
    jne .L282_lookup_next
    lea r9,[rip+r282_banks]
    cmp esi,[r9+rcx*4-4]
    jne format_error
    mov eax,ecx
    ret
.L282_lookup_next:
    inc eax
    and eax,R282_HASH_SIZE-1
    dec edx
    jnz .L282_lookup_probe
    jmp format_error
.L282_lookup_gpr_tmp:
    cmp esi,1
    jne format_error
    mov eax,[rip+r282_slots]
    inc eax
    ret
.L282_lookup_xmm_tmp:
    cmp esi,2
    jne format_error
    mov eax,[rip+r282_slots]
    add eax,2
    ret
.endif

/* Index all destination IDs in a fixed-size power-of-two hash map.
 * Input EDI=location; return EAX=index or -1, EDX=slot for insertion.
 * R8/R9/RCX clobbered; all other registers preserved. */
lookup_dest:
    mov eax,edi
    imul eax,eax,0x9e3779b1
    shr eax,19
    lea r8,[rip+dest_map]
    mov r9d,8192
.lookup_probe:
    mov ecx,[r8+rax*4]
    test ecx,ecx
    jz .lookup_empty
    dec ecx
    lea rdx,[rip+dest]
    cmp edi,[rdx+rcx*4]
    je .lookup_found
    inc eax
    and eax,8191
    dec r9d
    jnz .lookup_probe
    jmp format_error
.lookup_found:
    mov eax,ecx
    ret
.lookup_empty:
    mov edx,eax
    mov eax,-1
    ret

/* Open-addressed hash index for *source* class validation.
 * Inputs / outputs and clobbers match lookup_dest. */
lookup_source:
    mov eax,edi
    imul eax,eax,0x9e3779b1
    shr eax,19
    lea r8,[rip+source_map]
    mov r9d,8192
.source_probe:
    mov ecx,[r8+rax*4]
    test ecx,ecx
    jz .source_empty
    dec ecx
    lea rdx,[rip+source]
    cmp edi,[rdx+rcx*4]
    je .source_found
    inc eax
    and eax,8191
    dec r9d
    jnz .source_probe
    jmp format_error
.source_found:
    mov eax,ecx
    ret
.source_empty:
    mov edx,eax
    mov eax,-1
    ret

/* Queue each ready copy precisely once. At most N slots can be consumed. */
enqueue_ready:
    mov ecx,[rip+queue_tail]
    cmp ecx,MAX_MOVES
    jae format_error
    lea r8,[rip+ready_queue]
    mov [r8+rcx*4],edi
    inc ecx
    mov [rip+queue_tail],ecx
    ret

/* append {dst,src,bank} to the output buffer; input EDI ESI EDX.
 * Caller-saved registers RAX/RCX/R8/R9 may be changed; preserves others. */
emit_move:
    mov ecx,[rip+emitted_count]
    cmp ecx,MAX_MOVES*2
    jae format_error
    lea r8,[rcx+rcx*2]
    shl r8,2
    lea r9,[rip+output_data+16]
    mov [r9+r8],edi
    mov [r9+r8+4],esi
    mov [r9+r8+8],edx
    inc ecx
    mov [rip+emitted_count],ecx
    ret
.write_output:
.ifdef KRU_R282_MACHINE_MODE
    call r282_emit_packet
    jmp .success
.endif
    lea rax,[rip+output_magic]
    mov rax,[rax]
    mov [rip+output_data],rax
    mov dword ptr [rip+output_data+8],1
    mov ecx,[rip+emitted_count]
    mov [rip+output_data+12],ecx
    lea r12,[rcx+rcx*2]
    shl r12,2
    add r12,16
    xor r13d,r13d
.write_loop:
    cmp r13,r12
    jae .success
    mov eax,1
    mov edi,1
    lea rsi,[rip+output_data]
    add rsi,r13
    mov rdx,r12
    sub rdx,r13
    syscall
    cmp rax,-4
    je .write_loop
    test rax,rax
    jle io_error
    add r13,rax
    jmp .write_loop
.success:
    xor edi,edi
    mov eax,60
    syscall
format_error:
    mov edi,64
    mov eax,60
    syscall
io_error:
    mov edi,74
    mov eax,60
    syscall
.section .note.GNU-stack,"",@progbits
