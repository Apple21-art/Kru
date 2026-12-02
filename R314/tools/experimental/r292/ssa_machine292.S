/* Kru R292 ABI-compatible dual-runtime-input ELF frontend: R287-derived: four physical RHS caches per bank and O(n) next-use planning, local SSA last-use and store-elision on R284 typed SSA defs/uses + PHI Machine CFG for two predecessor-
 * specific R282 Machine PHI edge blocks and a shared successor. It builds
 * an executable ET_EXEC test CFG with both real branch relocations and
 * patched edge successor jumps. No runtime C/LLVM/Python, heap, or loader.
 * This is a *bounded Machine-CFG integration test*, not full-function
 * source/SSA lowering or physical register allocation.
 * R289 variant uses 256-byte ELF header/text offset rather than 4096;
 * no changes to ALU, SSA checks, registers, or branch relocation semantics.
 *
 * Input KCFG284! v2: R283 header with an additional true/false op-count
 * at offsets 32/36; initial values begin at offset 40, then two arrays
 * of 16-byte typed SSA instructions, then KMCF282! true/false packets.
 * Supported: copy, integer add/sub/xor/and/or/mul, f64 add/sub/mul/div.
 * SSA source/destination provenance validated before ELF emission.
 * Both packets must have equal typed layout/frame/function/successor and
 * different predecessors; the first is the true branch. Output is one
 * static x86-64 ET_EXEC ELF, printing exactly one output slot's 8 raw bytes.
 * Invalid packets: status 64, zero stdout. I/O error: status 74.
 */
.intel_syntax noprefix
.equ MAX_IN, 1000000
.equ MAX_OUT, 1000000
.equ ELF_TEXT, 256
.equ ELF_BASE, 0x400000
.section .rodata
kcfg_magic: .ascii "KCFG284!"
kmcf_magic: .ascii "KMCF282!"
/* 41 5b e9 00 00 00 00 c3 (restore R11; jump; test-only RET). */
tail_magic: .byte 0x41,0x5b,0xe9,0,0,0,0,0xc3
.section .bss
.balign 16
input_data: .skip MAX_IN+1
output_data: .skip MAX_OUT
layout_hash: .skip 32768*4
/* Branch-local SSA use/def validation. No source may use an SSA result
 * defined on the opposite branch or before its own definition. */
op_dests: .skip 8195
op_defined: .skip 8195
true_defined: .skip 8195
false_defined: .skip 8195
true_ops: .quad 0
false_ops: .quad 0
true_op_count: .long 0
false_op_count: .long 0
prev_result_slot: .long 0
prev_result_bank: .long 0
/* Four RHS physical locations per bank; immutable source identities.
 * GPRs RCX,RDX,R8,R9; XMM1..XMM4.  All PHI sources and successor
 * values remain spill-backed at block boundaries. */
cached_rhs_gpr: .skip 4*4
cached_rhs_xmm: .skip 4*4
/* Next RHS use after the instruction currently being emitted: zero=never.
 * Precomputed with one reverse pass; allocation decisions are O(1). */
next_rhs_pos: .skip 8195*2
rhs_after_current: .skip 256*2
/* R285 preview: branch-local last-use metadata, precomputed once O(n),
 * with successor and PHI roots forcing materialization. */
last_use_index: .skip 8195*4
must_store_slot: .skip 8195
/* Backward SSA transitive liveness; only reachable pure definitions emit. */
live_value: .skip 8195
active_phi: .quad 0
emit_index: .long 0
input_size: .quad 0
packet_version: .long 0
input_offset: .long 0
input_slot: .long 0
threshold_slot: .long 0
slot_count: .long 0
cond_slot: .long 0
observe_slot: .long 0
ptrue: .quad 0
pfalse: .quad 0
true_len: .long 0
false_len: .long 0
true_code: .quad 0
false_code: .quad 0
true_code_len: .long 0
false_code_len: .long 0
patch_table: .long 0
patch_true_branch: .long 0
patch_false_branch: .long 0
patch_true_exit: .long 0
patch_false_exit: .long 0
true_entry: .long 0
false_entry: .long 0
successor_entry: .long 0
output_len: .long 0
.section .text
.global _start
.macro E8 imm
    mov byte ptr [r10+r15],\imm
    inc r15d
.endm
.macro E32 src
    mov dword ptr [r10+r15],\src
    add r15d,4
.endm
_start:
    /* No CLI arguments; all data must be encoded in a bounded packet. */
    cmp qword ptr [rsp],1
    jne format_error
    xor r12d,r12d
.Lread:
    cmp r12d,MAX_IN+1
    jae format_error
    xor eax,eax
    xor edi,edi
    lea rsi,[rip+input_data]
    add rsi,r12
    mov edx,MAX_IN+1
    sub edx,r12d
    syscall
    cmp rax,-4
    je .Lread
    test rax,rax
    js io_error
    jz .Lread_done
    add r12,rax
    jmp .Lread
.Lread_done:
    cmp r12,40
    jb format_error
    mov rax,qword ptr [rip+kcfg_magic]
    cmp qword ptr [rip+input_data],rax
    jne format_error
    mov dword ptr [rip+input_offset],40
    mov eax,[rip+input_data+8]
    mov [rip+packet_version],eax
    cmp eax,2
    je .Lpacket_version_ok
    cmp eax,3
    je .Lpacket_runtime_version
    cmp eax,4
    jne format_error
.Lpacket_runtime_version:
    cmp r12,56
    jb format_error
    mov dword ptr [rip+input_offset],56
.Lpacket_version_ok:
    mov eax,[rip+input_data+20]
    cmp eax,2
    jb format_error
    cmp eax,8194
    ja format_error
    mov [rip+slot_count],eax
    mov eax,[rip+input_data+12]
    test eax,eax
    jz format_error
    cmp eax,[rip+slot_count]
    ja format_error
    mov [rip+cond_slot],eax
    mov eax,[rip+input_data+16]
    test eax,eax
    jz format_error
    cmp eax,[rip+slot_count]
    ja format_error
    mov [rip+observe_slot],eax
    mov eax,[rip+input_data+24]
    cmp eax,70
    jb format_error
    cmp eax,300000
    ja format_error
    mov [rip+true_len],eax
    mov eax,[rip+input_data+28]
    cmp eax,70
    jb format_error
    cmp eax,300000
    ja format_error
    mov [rip+false_len],eax
    mov eax,[rip+input_data+32]
    cmp eax,256
    ja format_error
    mov [rip+true_op_count],eax
    mov eax,[rip+input_data+36]
    cmp eax,256
    ja format_error
    mov [rip+false_op_count],eax
    mov eax,[rip+slot_count]
    mov ecx,[rip+input_offset]
    lea rbx,[rax*8]
    add rbx,rcx
    mov eax,[rip+true_op_count]
    shl eax,4
    add rbx,rax
    mov eax,[rip+false_op_count]
    shl eax,4
    add rbx,rax
    mov eax,[rip+true_len]
    add rbx,rax
    mov eax,[rip+false_len]
    add rbx,rax
    cmp rbx,r12
    jne format_error
    mov eax,[rip+slot_count]
    shl eax,3
    lea r11,[rip+input_data]
    mov edx,[rip+input_offset]
    add r11,rdx
    add r11,rax
    mov [rip+true_ops],r11
    mov eax,[rip+true_op_count]
    shl eax,4
    add r11,rax
    mov [rip+false_ops],r11
    mov eax,[rip+false_op_count]
    shl eax,4
    add r11,rax
    mov r13,r11
    mov [rip+ptrue],r13
    mov r14d,[rip+true_len]
    lea r14,[r13+r14]
    mov [rip+pfalse],r14
    mov rdi,r13
    mov esi,[rip+true_len]
    call check_packet
    mov [rip+true_code],rax
    mov [rip+true_code_len],edx
    mov rdi,r14
    mov esi,[rip+false_len]
    call check_packet
    mov [rip+false_code],rax
    mov [rip+false_code_len],edx
    /* Both copies must be join inputs for the same verified function and
     * successor with distinct predecessors and exactly the same slot map. */
    mov eax,[r13+12]
    cmp eax,[r14+12]
    jne format_error
    mov eax,[r13+20]
    cmp eax,[r14+20]
    jne format_error
    mov eax,[r13+16]
    cmp eax,[r14+16]
    je format_error
    mov eax,[r13+40]
    cmp eax,[r14+40]
    jne format_error
    mov ecx,[rip+slot_count]
    shl ecx,3
    lea rsi,[r13+48]
    lea rdi,[r14+48]
    repe cmpsb
    jne format_error
    /* KCFG v3 authorizes one runtime byte input and a signed less-than
     * comparison.  Exactly two distinct nonzero, in-range GPR source slots
     * are required; no alternative unvalidated sentinel encodings. */
    cmp dword ptr [rip+packet_version],3
    jb .Lruntime_header_done
    mov eax,[rip+input_data+48]
    cmp eax,9
    je .Lruntime_mode_ok
    cmp eax,12
    je .Lruntime_mode_ok
    cmp eax,13
    jne format_error
.Lruntime_mode_ok:
    cmp dword ptr [rip+input_data+52],1
    ja format_error
    mov eax,[rip+input_data+40]
    mov [rip+input_slot],eax
    test eax,eax
    jz format_error
    cmp eax,[rip+slot_count]
    ja format_error
    mov edx,[rip+input_data+44]
    mov [rip+threshold_slot],edx
    test edx,edx
    jz format_error
    cmp edx,[rip+slot_count]
    ja format_error
    cmp eax,edx
    je format_error
    cmp eax,[rip+cond_slot]
    je format_error
    cmp edx,[rip+cond_slot]
    je format_error
    lea rsi,[r13+48]
    cmp dword ptr [rsi+rax*8-4],1
    jne format_error
    cmp dword ptr [rsi+rdx*8-4],1
    jne format_error
    mov eax,[rip+cond_slot]
    cmp dword ptr [rsi+rax*8-4],1
    jne format_error
.Lruntime_header_done:
    /* Two-pass validation: collect all SSA definitions first, then reject
     * cross-edge use, use-before-definition and repeated identity. */
    mov rsi,[rip+true_ops]
    mov ecx,[rip+true_op_count]
    call collect_defs
    mov rsi,[rip+false_ops]
    mov ecx,[rip+false_op_count]
    call collect_defs
    mov rsi,[rip+true_ops]
    mov ecx,[rip+true_op_count]
    call validate_ops
    lea rsi,[rip+op_defined]
    lea rdi,[rip+true_defined]
    mov ecx,8195
    rep movsb
    lea rdi,[rip+op_defined]
    xor eax,eax
    mov ecx,8195
    rep stosb
    mov rsi,[rip+false_ops]
    mov ecx,[rip+false_op_count]
    call validate_ops
    lea rsi,[rip+op_defined]
    lea rdi,[rip+false_defined]
    mov ecx,8195
    rep movsb
    mov rdi,[rip+ptrue]
    lea rsi,[rip+true_defined]
    call check_phi_uses
    mov rdi,[rip+pfalse]
    lea rsi,[rip+false_defined]
    call check_phi_uses

    /* Build a single executable, RX ELF segment. All mutable PHI slots
     * live in a private stack frame, never in an RWX data section. */
    lea r10,[rip+output_data]
    mov dword ptr [r10],0x464c457f
    mov dword ptr [r10+4],0x00010102  /* ELF64, little endian */
    mov word ptr [r10+16],2            /* ET_EXEC */
    mov word ptr [r10+18],0x3e        /* x86-64 */
    mov dword ptr [r10+20],1
    mov qword ptr [r10+24],ELF_BASE+ELF_TEXT
    mov qword ptr [r10+32],64
    mov word ptr [r10+52],64
    mov word ptr [r10+54],56
    mov word ptr [r10+56],2
    mov dword ptr [r10+120],0x6474e551  /* PT_GNU_STACK */
    mov dword ptr [r10+124],6           /* stack RW, not executable */
    mov qword ptr [r10+168],16          /* stack alignment */
    mov dword ptr [r10+64],1           /* PT_LOAD */
    mov dword ptr [r10+68],5           /* PF_R | PF_X */
    mov qword ptr [r10+72],0
    mov qword ptr [r10+80],ELF_BASE
    mov qword ptr [r10+88],ELF_BASE
    mov qword ptr [r10+112],4096      /* p_align */
    mov r15d,ELF_TEXT
    /* Establish the R282 frame contract. */
    E8 0x55
    E8 0x48
    E8 0x89
    E8 0xe5                        /* push rbp; mov rbp,rsp */
    E8 0x48
    E8 0x81
    E8 0xec                        /* sub rsp,frame_bytes */
    mov eax,[r13+40]
    E32 eax
    /* LEA RSI,[RIP + slot_data]; patched after code and data layout. */
    E8 0x48
    E8 0x8d
    E8 0x35
    mov [rip+patch_table],r15d
    E32 0
    /* RDI points to first slot at RBP-8; load every initial u64. */
    E8 0x48
    E8 0x8d
    E8 0x7d
    E8 0xf8
    E8 0xb9
    mov eax,[rip+slot_count]
    E32 eax
    /* 18-byte copy loop, JNZ -18. */
    E8 0x48
    E8 0x8b
    E8 0x06
    E8 0x48
    E8 0x89
    E8 0x07
    E8 0x48
    E8 0x83
    E8 0xc6
    E8 0x08
    E8 0x48
    E8 0x83
    E8 0xef
    E8 0x08
    E8 0xff
    E8 0xc9
    E8 0x75
    E8 0xee
    /* Version 3 evaluates a genuine runtime source predicate BEFORE
     * dispatch. The input byte is read into the last reserved stack slot.
     * read(0, buf, 1) returns a 0..255 byte, -1 on EOF and -errno on error,
     * matching the freestanding Kru getc() contract. */
    cmp dword ptr [rip+packet_version],3
    jb .Lruntime_input_done
    /* SYS_read */
    E8 0xb8
    E32 0
    E8 0x31
    E8 0xff
    /* lea rsi,[rbp-last-slot*8] */
    E8 0x48
    E8 0x8d
    E8 0xb5
    mov eax,[rip+slot_count]
    neg eax
    shl eax,3
    E32 eax
    E8 0xba
    E32 1
    E8 0x0f
    E8 0x05
    /* rdx=read result, rax=unsigned byte in scratch */
    E8 0x48
    E8 0x89
    E8 0xc2
    E8 0x0f
    E8 0xb6
    E8 0x85
    mov eax,[rip+slot_count]
    neg eax
    shl eax,3
    E32 eax
    /* if read result != 1, propagate 0 or negative errno */
    E8 0x48
    E8 0x83
    E8 0xfa
    E8 0x01
    E8 0x48
    E8 0x0f
    E8 0x45
    E8 0xc2
    /* EOF (read result == 0) maps to -1 */
    E8 0x48
    E8 0xc7
    E8 0xc1
    E32 -1
    E8 0x48
    E8 0x85
    E8 0xd2
    E8 0x48
    E8 0x0f
    E8 0x44
    E8 0xc1
    /* Store the signed 64-bit widened byte value in its SSA slot. */
    E8 0x48
    E8 0x89
    E8 0x85
    mov eax,[rip+input_slot]
    neg eax
    shl eax,3
    E32 eax
    /* Version 4 reads a second byte into the comparison operand slot.
     * Both reads occur in source order. The scratch byte is intentionally
     * reused only after the first value is widened and saved. */
    cmp dword ptr [rip+packet_version],4
    jne .Lruntime_second_read_done
    E8 0xb8                        /* mov eax,SYS_read */
    E32 0
    E8 0x31                        /* xor edi,edi */
    E8 0xff
    E8 0x48                        /* lea rsi,[rbp-last-slot*8] */
    E8 0x8d
    E8 0xb5
    mov eax,[rip+slot_count]
    neg eax
    shl eax,3
    E32 eax
    E8 0xba                        /* mov edx,1 */
    E32 1
    E8 0x0f                        /* syscall */
    E8 0x05
    E8 0x48                        /* mov rdx,rax */
    E8 0x89
    E8 0xc2
    E8 0x0f                        /* movzx eax, byte [rbp-last-slot*8] */
    E8 0xb6
    E8 0x85
    mov eax,[rip+slot_count]
    neg eax
    shl eax,3
    E32 eax
    E8 0x48                        /* cmp rdx,1 */
    E8 0x83
    E8 0xfa
    E8 0x01
    E8 0x48                        /* cmovne rax,rdx */
    E8 0x0f
    E8 0x45
    E8 0xc2
    E8 0x48                        /* mov rcx,-1 */
    E8 0xc7
    E8 0xc1
    E32 -1
    E8 0x48                        /* test rdx,rdx */
    E8 0x85
    E8 0xd2
    E8 0x48                        /* cmove rax,rcx */
    E8 0x0f
    E8 0x44
    E8 0xc1
    E8 0x48                        /* store second widened value */
    E8 0x89
    E8 0x85
    mov eax,[rip+threshold_slot]
    neg eax
    shl eax,3
    E32 eax
.Lruntime_second_read_done:
    /* predicate: signed i32 comparison of threshold/second input to first */
    E8 0x48
    E8 0x8b
    E8 0x85
    mov eax,[rip+threshold_slot]
    neg eax
    shl eax,3
    E32 eax
    E8 0x48
    E8 0x3b
    E8 0x85
    mov eax,[rip+input_slot]
    neg eax
    shl eax,3
    E32 eax
    E8 0x0f
    mov eax,[rip+input_data+48]
    cmp eax,9
    je .Lruntime_eq_opcode
    cmp eax,13
    je .Lruntime_gt_opcode
    E8 0x9c                       /* setl: threshold < input */
    jmp .Lruntime_setcc_done
.Lruntime_gt_opcode:
    E8 0x9f                       /* setg: input < threshold */
    jmp .Lruntime_setcc_done
.Lruntime_eq_opcode:
    E8 0x94                       /* sete: input == threshold */
.Lruntime_setcc_done:
    E8 0xc0
    E8 0x0f
    E8 0xb6
    E8 0xc0
    cmp dword ptr [rip+input_data+52],1
    jne .Lruntime_no_invert
    E8 0x83                 /* xor eax, 1 */
    E8 0xf0
    E8 0x01
.Lruntime_no_invert:
    E8 0x48
    E8 0x89
    E8 0x85
    mov eax,[rip+cond_slot]
    neg eax
    shl eax,3
    E32 eax
.Lruntime_input_done:
    /* if (slot[cond_slot] != 0) -> true edge; else -> false. */
    E8 0x48
    E8 0x8b
    E8 0x85
    mov eax,[rip+cond_slot]
    neg eax
    shl eax,3
    E32 eax
    E8 0x48
    E8 0x85
    E8 0xc0
    E8 0x0f
    E8 0x85
    mov [rip+patch_true_branch],r15d
    E32 0
    E8 0xe9
    mov [rip+patch_false_branch],r15d
    E32 0
    /* Real typed SSA definitions/uses are emitted in their respective
     * predecessor basic block before entering the R282 PHI edge block. */
    mov [rip+true_entry],r15d
    mov rax,[rip+ptrue]
    mov [rip+active_phi],rax
    mov rsi,[rip+true_ops]
    mov ecx,[rip+true_op_count]
    call emit_ops
    mov rsi,[rip+true_code]
    mov ecx,[rip+true_code_len]
    lea rdi,[r10+r15]
    rep movsb
    add r15d,[rip+true_code_len]
    mov eax,r15d
    sub eax,5
    mov [rip+patch_true_exit],eax
    mov [rip+false_entry],r15d
    mov rax,[rip+pfalse]
    mov [rip+active_phi],rax
    mov rsi,[rip+false_ops]
    mov ecx,[rip+false_op_count]
    call emit_ops
    mov rsi,[rip+false_code]
    mov ecx,[rip+false_code_len]
    lea rdi,[r10+r15]
    rep movsb
    add r15d,[rip+false_code_len]
    mov eax,r15d
    sub eax,5
    mov [rip+patch_false_exit],eax
    /* R292: ABI-compatible entry-point result.  Linux process exit observes
     * the low eight bits of the Kru main() integer result.  Read the verified
     * shared-successor PHI slot, preserving the source program's stdout.
     * The former eight-byte output stream remains available unchanged from
     * the independently versioned R291 experimental emitter. */
    mov [rip+successor_entry],r15d
    E8 0x8b                          /* mov edi,[rbp-disp32] */
    E8 0xbd
    mov eax,[rip+observe_slot]
    neg eax
    shl eax,3
    E32 eax
    E8 0xb8                          /* mov eax,SYS_exit */
    E32 60
    E8 0x0f
    E8 0x05
    /* Read-only table of initial values, reached through RIP-relative LEA. */
    mov eax,[rip+patch_table]
    lea ecx,[rax+4]
    mov eax,r15d
    sub eax,ecx
    mov ecx,[rip+patch_table]
    mov dword ptr [r10+rcx],eax
    lea rsi,[rip+input_data]
    mov eax,[rip+input_offset]
    add rsi,rax
    mov eax,[rip+slot_count]
    shl eax,3
    mov ecx,eax
    lea rdi,[r10+r15]
    rep movsb
    add r15d,eax
    cmp r15d,MAX_OUT
    ja format_error
    /* Branch displacement = target - address immediately after rel32. */
    mov eax,[rip+true_entry]
    mov ecx,[rip+patch_true_branch]
    lea edx,[rcx+4]
    sub eax,edx
    mov [r10+rcx],eax
    mov eax,[rip+false_entry]
    mov ecx,[rip+patch_false_branch]
    lea edx,[rcx+4]
    sub eax,edx
    mov [r10+rcx],eax
    mov eax,[rip+successor_entry]
    mov ecx,[rip+patch_true_exit]
    lea edx,[rcx+4]
    sub eax,edx
    mov [r10+rcx],eax
    mov eax,[rip+successor_entry]
    mov ecx,[rip+patch_false_exit]
    lea edx,[rcx+4]
    sub eax,edx
    mov [r10+rcx],eax
    mov [r10+96],r15             /* p_filesz */
    mov [r10+104],r15            /* p_memsz */
    mov [rip+output_len],r15d
    /* Validated and fully linked: only now publish stdout. */
    xor r12d,r12d
.Lwrite:
    cmp r12d,[rip+output_len]
    jae success
    mov eax,1
    mov edi,1
    lea rsi,[r10+r12]
    mov edx,[rip+output_len]
    sub edx,r12d
    syscall
    cmp rax,-4
    je .Lwrite
    test rax,rax
    jle io_error
    add r12,rax
    jmp .Lwrite

/* R285: liveness for the two straight-line predecessor blocks.  A last
 * use index is recorded for every source SSA identity.  The plan is built
 * in linear time with fixed bounded storage (max 256 ops per block).
 * Observable output and predecessor-specific PHI sources are pinned.
 * An SSA store may be omitted only if it is never read again, or its
 * SINGLE remaining use is the very next operation's LHS (which consumes
 * the still-live RAX/XMM0 result). RHS consumers always require a spill.
 */
plan_store_liveness:
    push rsi
    push rcx
    lea rdi,[rip+last_use_index]
    xor eax,eax
    mov ecx,8195
    rep stosd
    lea rdi,[rip+must_store_slot]
    mov ecx,8195
    rep stosb
    lea rdi,[rip+must_store_slot]
    mov edx,[rip+observe_slot]
    mov byte ptr [rdi+rdx],1
    mov rbx,[rip+active_phi]
    mov eax,[rip+slot_count]
    lea rbx,[rbx+rax*8+48]
    mov r8,[rip+active_phi]
    mov r8d,[r8+36]
.Lplan_phi:
    test r8d,r8d
    jz .Lplan_phi_done
    mov edx,[rbx+4]
    mov byte ptr [rdi+rdx],1
    add rbx,12
    dec r8d
    jmp .Lplan_phi
.Lplan_phi_done:
    mov rsi,[rsp+8]
    mov r8d,[rsp]
    mov r9d,1
    lea rdi,[rip+last_use_index]
.Lplan_op:
    test r8d,r8d
    jz .Lplan_done
    mov edx,[rsi+8]
    mov [rdi+rdx*4],r9d
    mov edx,[rsi+12]
    test edx,edx
    jz .Lplan_next
    mov [rdi+rdx*4],r9d
.Lplan_next:
    add rsi,16
    inc r9d
    dec r8d
    jmp .Lplan_op
.Lplan_done:
    /* Construct the reverse RHS use chain using indices 1..256.  Each
     * repeated SSA RHS gets its next reference without quadratic scans. */
    lea rdi,[rip+next_rhs_pos]
    xor eax,eax
    mov ecx,8195
    rep stosw
    mov rsi,[rsp+8]
    mov ecx,[rsp]
    mov edx,ecx
    shl edx,4
    lea rbx,[rsi+rdx]
    lea rdi,[rip+next_rhs_pos]
    lea r11,[rip+rhs_after_current]
.Lnext_rhs_reverse:
    test ecx,ecx
    jz .Lnext_rhs_done
    sub rbx,16
    dec ecx
    mov edx,[rbx+12]
    test edx,edx
    jz .Lnext_rhs_zero
    movzx eax,word ptr [rdi+rdx*2]
    mov [r11+rcx*2],ax
    lea eax,[rcx+1]
    mov [rdi+rdx*2],ax
    jmp .Lnext_rhs_reverse
.Lnext_rhs_zero:
    mov word ptr [r11+rcx*2],0
    jmp .Lnext_rhs_reverse
.Lnext_rhs_done:
    pop rcx
    pop rsi
    ret

/* Exact backward transitive pure-def liveness for one predecessor.
 * Roots are the externally observed slot and every PHI source on this
 * predecessor edge.  Def-use edges run from each SSA dest to its operands;
 * validated SSA enforces single assignment and definition-before-use.
 * The ten scalar ALU opcodes here have no I/O/ownership effects, so a
 * non-live definition can be omitted without changing this bounded model.
 * This intentionally does not generalize to calls, traps or volatile ops.
 */
plan_live_defs:
    push rsi
    push rcx
    lea rdi,[rip+live_value]
    xor eax,eax
    mov ecx,8195
    rep stosb
    lea rdi,[rip+live_value]
    mov eax,[rip+observe_slot]
    mov byte ptr [rdi+rax],1
    mov rbx,[rip+active_phi]
    mov eax,[rip+slot_count]
    lea rbx,[rbx+rax*8+48]
    mov rdx,[rip+active_phi]
    mov edx,[rdx+36]
.Llive_phi:
    test edx,edx
    jz .Llive_phi_done
    mov eax,[rbx+4]
    mov byte ptr [rdi+rax],1
    add rbx,12
    dec edx
    jmp .Llive_phi
.Llive_phi_done:
    mov rsi,[rsp+8]
    mov ecx,[rsp]
    mov eax,ecx
    shl eax,4
    lea rbx,[rsi+rax]
.Llive_reverse:
    test ecx,ecx
    jz .Llive_done
    sub rbx,16
    mov eax,[rbx+4]
    cmp byte ptr [rdi+rax],0
    je .Llive_next
    mov eax,[rbx+8]
    mov byte ptr [rdi+rax],1
    mov eax,[rbx+12]
    test eax,eax
    jz .Llive_next
    mov byte ptr [rdi+rax],1
.Llive_next:
    dec ecx
    jmp .Llive_reverse
.Llive_done:
    pop rcx
    pop rsi
    ret

/* Four-physical-register Belady next-use assignment in a basic block.
 * Input: ESI = verified immutable RHS identity; RDI = array of 4 ids.
 * Output EAX = 0..3 on cache hit, 4..7 on miss (physical index EAX&3).
 * A zero next-use means the resident is dead and is evicted first.
 * Uses constant bound of 4 probes; preserves pointer/output/opcode regs.
 */
choose_rhs_register:
    push r14
    mov eax,[rip+emit_index]
    lea r11,[rip+rhs_after_current]
    movzx edx,word ptr [r11+rax*2]
    lea r11,[rip+next_rhs_pos]
    mov [r11+rsi*2],dx
    xor ecx,ecx
.Lrhs_find_hit:
    cmp dword ptr [rdi+rcx*4],esi
    je .Lrhs_hit
    inc ecx
    cmp ecx,4
    jb .Lrhs_find_hit
    xor ecx,ecx
.Lrhs_find_empty:
    cmp dword ptr [rdi+rcx*4],0
    je .Lrhs_select_empty
    inc ecx
    cmp ecx,4
    jb .Lrhs_find_empty
    xor eax,eax
    xor r14d,r14d
    xor ecx,ecx
.Lrhs_find_victim:
    mov edx,[rdi+rcx*4]
    movzx edx,word ptr [r11+rdx*2]
    test edx,edx
    jz .Lrhs_select_victim
    cmp edx,r14d
    jbe .Lrhs_next_victim
    mov r14d,edx
    mov eax,ecx
.Lrhs_next_victim:
    inc ecx
    cmp ecx,4
    jb .Lrhs_find_victim
    jmp .Lrhs_install
.Lrhs_select_victim:
    mov eax,ecx
    jmp .Lrhs_install
.Lrhs_select_empty:
    mov eax,ecx
.Lrhs_install:
    mov [rdi+rax*4],esi
    add eax,4
    pop r14
    ret
.Lrhs_hit:
    mov eax,ecx
    pop r14
    ret

may_elide_store:
    lea rax,[rip+must_store_slot]
    cmp byte ptr [rax+r9],0
    jne .Lmust_materialize
    lea rax,[rip+last_use_index]
    mov edx,[rax+r9*4]
    test edx,edx
    jz .Lstore_unneeded
    mov eax,[rip+emit_index]
    add eax,2
    cmp edx,eax
    jne .Lmust_materialize
    cmp r12d,1
    jbe .Lmust_materialize
    cmp dword ptr [rbx+24],r9d /* next op LHS */
    jne .Lmust_materialize
    cmp dword ptr [rbx+28],r9d /* next op RHS: no cache */
    je .Lmust_materialize
.Lstore_unneeded:
    mov eax,1
    ret
.Lmust_materialize:
    xor eax,eax
    ret

/* Check each actual scheduled PHI transfer against the correct
 * predecessor's definitions. A result defined on only one branch must
 * never silently use its preinitialized slot on the other branch.
 * Reject a scalar def that aliases any PHI move destination. */
check_phi_uses:
    mov eax,[rip+slot_count]
    lea rbx,[rdi+48+rax*8]
    mov r8d,[rdi+36]
    lea r11,[rip+op_dests]
.Lphi_use:
    test r8d,r8d
    jz .Lphi_uses_done
    mov eax,[rbx]
    cmp byte ptr [r11+rax],0
    jne format_error
    mov edx,[rbx+4]
    cmp byte ptr [r11+rdx],0
    je .Lphi_next
    cmp byte ptr [rsi+rdx],1
    jne format_error
.Lphi_next:
    add rbx,12
    dec r8d
    jmp .Lphi_use
.Lphi_uses_done:
    ret

/* SSA op record: u32 opcode, u32 destination-slot, u32 lhs-slot,
 * u32 rhs-slot (zero for MOV). Slot types come exclusively from the
 * verifier-approved KMCF282 layout, never the source packet alone.
 * Opcode 1=MOV; 2..7=i64 ALU; 8..11=f64 arithmetic.
 * Ten physical scratch registers are reserved: result RAX/XMM0 and four
 * independent operand caches per class (RCX/RDX/R8/R9, XMM1..XMM4).
 * PHI/successor-visible values remain in distinct stack locations. */
collect_defs:
    mov rbx,rsi
    mov r8d,ecx
.Lcollect:
    test r8d,r8d
    jz .Lcollect_done
    mov edx,[rbx+4]
    test edx,edx
    jz format_error
    mov eax,[rip+slot_count]
    sub eax,2
    cmp edx,eax
    ja format_error
    cmp edx,[rip+cond_slot]
    je format_error
    cmp dword ptr [rip+packet_version],3
    jb .Lruntime_def_check_done
    cmp edx,[rip+input_slot]
    je format_error
    cmp edx,[rip+threshold_slot]
    je format_error
.Lruntime_def_check_done:
    lea rdi,[rip+op_dests]
    cmp byte ptr [rdi+rdx],0
    jne format_error
    mov byte ptr [rdi+rdx],1
    add rbx,16
    dec r8d
    jmp .Lcollect
.Lcollect_done:
    ret

validate_ops:
    mov rbx,rsi
    mov r8d,ecx
    mov r11,[rip+ptrue]
    lea r11,[r11+48] /* immutable layout common to both edges */
.Lvalidate:
    test r8d,r8d
    jz .Lvalidate_done
    mov eax,[rbx]
    cmp eax,1
    jb format_error
    cmp eax,11
    ja format_error
    mov r9d,eax
    mov edx,[rbx+4]
    mov esi,[rbx+8]
    mov ecx,[rbx+12]
    test esi,esi
    jz format_error
    mov eax,[rip+slot_count]
    sub eax,2
    cmp esi,eax
    ja format_error
    cmp edx,esi
    je format_error
    mov eax,[r11+rdx*8-4]
    cmp eax,1
    je .Ldest_gpr
    cmp eax,2
    jne format_error
    cmp r9d,1
    je .Ldest_bank_ok
    cmp r9d,8
    jb format_error
    jmp .Ldest_bank_ok
.Ldest_gpr:
    cmp r9d,7
    ja format_error
.Ldest_bank_ok:
    cmp eax,[r11+rsi*8-4]
    jne format_error
    lea rdi,[rip+op_dests]
    cmp byte ptr [rdi+rsi],0
    je .Lleft_ready
    lea rdi,[rip+op_defined]
    cmp byte ptr [rdi+rsi],1
    jne format_error
.Lleft_ready:
    cmp r9d,1
    jne .Lbinary
    test ecx,ecx
    jne format_error
    jmp .Lmark_def
.Lbinary:
    test ecx,ecx
    jz format_error
    mov eax,[rip+slot_count]
    sub eax,2
    cmp ecx,eax
    ja format_error
    cmp ecx,edx
    je format_error
    mov eax,[r11+rdx*8-4]
    cmp eax,[r11+rcx*8-4]
    jne format_error
    lea rdi,[rip+op_dests]
    cmp byte ptr [rdi+rcx],0
    je .Lmark_def
    lea rdi,[rip+op_defined]
    cmp byte ptr [rdi+rcx],1
    jne format_error
.Lmark_def:
    lea rdi,[rip+op_defined]
    cmp byte ptr [rdi+rdx],0
    jne format_error
    mov byte ptr [rdi+rdx],1
    add rbx,16
    dec r8d
    jmp .Lvalidate
.Lvalidate_done:
    ret

/* Typed SSA scalar codegen: exact backward pure-def DCE, last-use store
 * elimination, and a four-register bounded next-use RHS allocator.
 * Live values crossing CFG edges remain spill-backed; not full RA. */
emit_ops:
    call plan_store_liveness
    call plan_live_defs
    mov dword ptr [rip+emit_index],0
    mov dword ptr [rip+prev_result_slot],0
    mov dword ptr [rip+prev_result_bank],0
    push rcx
    lea rdi,[rip+cached_rhs_gpr]
    xor eax,eax
    mov ecx,8
    rep stosd
    pop rcx
    mov rbx,rsi
    mov r12d,ecx
.Lemit_loop:
    test r12d,r12d
    jz .Lemit_done
    mov r8d,[rbx]  /* opcode */
    mov r9d,[rbx+4] /* dst slot */
    mov r11d,[rbx+8] /* lhs */
    mov esi,[rbx+12] /* rhs */
    lea rax,[rip+live_value]
    cmp byte ptr [rax+r9],0
    jne .Lemit_live_def
    /* Only this validated pure scalar definition is dead.  Keep the
     * original SSA index for precomputed next-use/store liveness, while
     * preserving the last *emitted* physical result identity. */
    inc dword ptr [rip+emit_index]
    add rbx,16
    dec r12d
    jmp .Lemit_loop
.Lemit_live_def:
    /* Opcode MOV=1 is shared by integer and f64 banks. Select its
     * actual typed bank, or a skipped GPR store would leave XMM0 stale. */
    cmp r8d,1
    jne .Lselect_nonmove
    mov rax,[rip+ptrue]
    cmp dword ptr [rax+r9*8+44],2
    je .Lemit_fp
.Lselect_nonmove:
    cmp r8d,8
    jae .Lemit_fp
    /* One-register local live-range reuse: if the immediately preceding
     * scalar definition remains in RAX, avoid reloading its spilled slot.
     * It is reset at each branch entry; no across-edge assumptions. */
    cmp r11d,[rip+prev_result_slot]
    jne .Lload_gpr
    cmp dword ptr [rip+prev_result_bank],1
    je .Lgot_gpr
.Lload_gpr:
    E8 0x48
    E8 0x8b
    E8 0x85
    mov eax,r11d
    neg eax
    shl eax,3
    E32 eax
.Lgot_gpr:
    cmp r8d,1
    je .Lstore_int
    /* RCX,RDX,R8,R9: four independently cached RHS SSA identities.
     * ESI is the source SSA slot; the four-way allocator returns index. */
    lea rdi,[rip+cached_rhs_gpr]
    call choose_rhs_register
    mov r11d,eax
    and r11d,3
    cmp eax,4
    jb .Lrhs_gpr_cached
    cmp r11d,0
    je .Lload_gpr0
    cmp r11d,1
    je .Lload_gpr1
    cmp r11d,2
    je .Lload_gpr2
    /* mov r9,[rbp-disp32] */
    E8 0x4c
    E8 0x8b
    E8 0x8d
    jmp .Lload_gpr_disp
.Lload_gpr0:
    E8 0x48
    E8 0x8b
    E8 0x8d
    jmp .Lload_gpr_disp
.Lload_gpr1:
    E8 0x48
    E8 0x8b
    E8 0x95
    jmp .Lload_gpr_disp
.Lload_gpr2:
    E8 0x4c
    E8 0x8b
    E8 0x85
.Lload_gpr_disp:
    mov eax,esi
    neg eax
    shl eax,3
    E32 eax
.Lrhs_gpr_cached:
    cmp r8d,7
    je .Lemit_mul
    /* Integer binary ALU: source is the register field in ModRM. */
    cmp r11d,2
    jb .Lalu_low_rex
    E8 0x4c  /* REX.W | REX.R for R8/R9 */
    jmp .Lalu_opcode
.Lalu_low_rex:
    E8 0x48
.Lalu_opcode:
    cmp r8d,2
    je .Lemit_add
    cmp r8d,3
    je .Lemit_sub
    cmp r8d,4
    je .Lemit_xor
    cmp r8d,5
    je .Lemit_and
    E8 0x09
    jmp .Lalu_modrm
.Lemit_add:
    E8 0x01
    jmp .Lalu_modrm
.Lemit_sub:
    E8 0x29
    jmp .Lalu_modrm
.Lemit_xor:
    E8 0x31
    jmp .Lalu_modrm
.Lemit_and:
    E8 0x21
.Lalu_modrm:
    cmp r11d,1
    je .Lalu_rdx
    cmp r11d,2
    je .Lalu_r8
    E8 0xc8   /* RCX or R9 with REX.R */
    jmp .Lstore_int
.Lalu_rdx:
    E8 0xd0
    jmp .Lstore_int
.Lalu_r8:
    E8 0xc0
    jmp .Lstore_int
.Lemit_mul:
    cmp r11d,2
    jb .Lmul_low_rex
    E8 0x49  /* REX.W | REX.B for r8/r9 as r/m operand */
    jmp .Lmul_opcode
.Lmul_low_rex:
    E8 0x48
.Lmul_opcode:
    E8 0x0f
    E8 0xaf
    cmp r11d,1
    je .Lmul_rdx
    cmp r11d,2
    je .Lmul_r8
    E8 0xc1  /* RCX or R9 */
    jmp .Lstore_int
.Lmul_rdx:
    E8 0xc2
    jmp .Lstore_int
.Lmul_r8:
    E8 0xc0
    jmp .Lstore_int
.Lstore_int:
    call may_elide_store
    test eax,eax
    jnz .Lstore_int_done
    E8 0x48
    E8 0x89
    E8 0x85
    mov eax,r9d
    neg eax
    shl eax,3
    E32 eax
.Lstore_int_done:
    mov dword ptr [rip+prev_result_bank],1
    jmp .Lemit_next
.Lemit_fp:
    cmp r11d,[rip+prev_result_slot]
    jne .Lload_xmm
    cmp dword ptr [rip+prev_result_bank],2
    je .Lgot_xmm
.Lload_xmm:
    /* MOVSD XMM0, qword ptr [RBP - lhs*8] */
    E8 0xf2
    E8 0x0f
    E8 0x10
    E8 0x85
    mov eax,r11d
    neg eax
    shl eax,3
    E32 eax
.Lgot_xmm:
    cmp r8d,1
    je .Lstore_fp
    /* XMM1..XMM4: immutable RHS values resident until next-use eviction. */
    lea rdi,[rip+cached_rhs_xmm]
    call choose_rhs_register
    mov r11d,eax
    and r11d,3
    cmp eax,4
    jb .Lrhs_xmm_cached
    E8 0xf2
    E8 0x0f
    E8 0x10
    cmp r11d,0
    je .Lload_xmm1
    cmp r11d,1
    je .Lload_xmm2
    cmp r11d,2
    je .Lload_xmm3
    E8 0xa5       /* MOVSD XMM4,[RBP-disp32] */
    jmp .Lload_xmm_disp
.Lload_xmm1:
    E8 0x8d
    jmp .Lload_xmm_disp
.Lload_xmm2:
    E8 0x95
    jmp .Lload_xmm_disp
.Lload_xmm3:
    E8 0x9d
.Lload_xmm_disp:
    mov eax,esi
    neg eax
    shl eax,3
    E32 eax
.Lrhs_xmm_cached:
    E8 0xf2
    E8 0x0f
    cmp r8d,8
    je .Lfp_add
    cmp r8d,9
    je .Lfp_sub
    cmp r8d,10
    je .Lfp_mul
    E8 0x5e
    jmp .Lfp_tail
.Lfp_add:
    E8 0x58
    jmp .Lfp_tail
.Lfp_sub:
    E8 0x5c
    jmp .Lfp_tail
.Lfp_mul:
    E8 0x59
.Lfp_tail:
    lea eax,[r11+0xc1]
    mov byte ptr [r10+r15],al
    inc r15d
.Lstore_fp:
    call may_elide_store
    test eax,eax
    jnz .Lstore_fp_done
    E8 0xf2
    E8 0x0f
    E8 0x11
    E8 0x85
    mov eax,r9d
    neg eax
    shl eax,3
    E32 eax
.Lstore_fp_done:
    mov dword ptr [rip+prev_result_bank],2
.Lemit_next:
    inc dword ptr [rip+emit_index]
    mov [rip+prev_result_slot],r9d
    add rbx,16
    dec r12d
    jmp .Lemit_loop
.Lemit_done:
    ret

/* Check entire R282 packet, including exact opcodes/displacements and
 * typed move layout, before any ELF code is exposed to callers. */
check_packet:
    /* Reinitialize per-packet uniqueness proof; two join edges intentionally
     * contain the exact same SSA destination identities. */
    push rsi
    mov rsi,rdi
    lea rdi,[rip+layout_hash]
    xor eax,eax
    mov ecx,32768
    rep stosd
    mov rdi,rsi
    pop rsi
    cmp esi,70
    jb format_error
    mov rax,[rip+kmcf_magic]
    cmp [rdi],rax
    jne format_error
    cmp dword ptr [rdi+8],1
    jne format_error
    mov eax,[rdi+32]
    cmp eax,[rip+slot_count]
    jne format_error
    mov eax,[rdi+28]
    cmp dword ptr [rdi+24],0
    je .Lno_split
    cmp eax,1
    jne format_error
    jmp .Lkind_ok
.Lno_split:
    cmp eax,2
    jne format_error
.Lkind_ok:
    mov eax,[rdi+32]
    lea eax,[rax*8+15]
    and eax,-16
    cmp eax,[rdi+40]
    jne format_error
    mov ecx,[rdi+36]
    cmp ecx,8192
    ja format_error
    mov r9d,[rdi+44]
    cmp r9d,10
    jb format_error
    cmp r9d,131082
    ja format_error
    /* strict packet bounds */
    mov eax,[rip+slot_count]
    shl eax,3
    mov r8d,eax
    lea eax,[rcx+rcx*2]
    shl eax,2
    add eax,r8d
    add eax,48
    add eax,r9d
    cmp eax,esi
    jne format_error
    /* Typed scratch slots and disallow zero SSA value entries. */
    lea rbx,[rdi+48]
    xor ecx,ecx
.Llayout:
    cmp ecx,[rip+slot_count]
    jae .Llayout_done
    mov eax,[rbx+rcx*8]
    test eax,eax
    jz format_error
    mov eax,[rbx+rcx*8+4]
    cmp eax,1
    je .Lbank_ok
    cmp eax,2
    jne format_error
.Lbank_ok:
    /* Each nonscratch SSA identity maps to exactly one typed location.
     * Hash table avoids quadratic validation on the 8,194-slot budget. */
    mov eax,[rip+slot_count]
    sub eax,2
    cmp ecx,eax
    jae .Llayout_next
    mov eax,[rbx+rcx*8]
    cmp eax,0xfffffffd
    jae format_error
    imul edx,eax,0x9e3779b1
    and edx,32767
    lea rsi,[rip+layout_hash]
.Lhash_lookup:
    mov ebp,[rsi+rdx*4]
    test ebp,ebp
    jz .Lhash_insert
    cmp ebp,eax
    je format_error
    inc edx
    and edx,32767
    jmp .Lhash_lookup
.Lhash_insert:
    mov [rsi+rdx*4],eax
.Llayout_next:
    inc ecx
    jmp .Llayout
.Llayout_done:
    mov ecx,[rip+slot_count]
    mov eax,[rbx+rcx*8-16]
    cmp eax,0xfffffffe
    jne format_error
    cmp dword ptr [rbx+rcx*8-12],1
    jne format_error
    cmp dword ptr [rbx+rcx*8-8],0xfffffffd
    jne format_error
    cmp dword ptr [rbx+rcx*8-4],2
    jne format_error
    mov ecx,[rdi+36]
    mov r9d,[rdi+44]
    lea r11,[rdi+48]
    mov eax,[rip+slot_count]
    shl eax,3
    add r11,rax             /* ordered move array */
    lea r8,[rcx+rcx*2]
    shl r8,2
    add r8,r11              /* code start */
    mov rax,r8              /* return code pointer */
    mov rdx,r9              /* return code length */
    /* Track parser code cursor in R8 and end (minus suffix) in R9. */
    lea r9,[r8+r9-8]
    cmp word ptr [r8],0x5341  /* PUSH R11 */
    jne format_error
    add r8,2
    xor r10d,r10d
.Lmove:
    cmp r10d,[rdi+36]
    jae .Lmove_done
    /* fix indexed records through 3* index */
    lea ecx,[r10+r10*2]
    mov esi,[r11+rcx*4]    /* destination slot */
    mov edx,[r11+rcx*4+4]  /* source slot */
    mov ebp,[r11+rcx*4+8]  /* bank */
    test esi,esi
    jz format_error
    cmp esi,[rip+slot_count]
    ja format_error
    test edx,edx
    jz format_error
    cmp edx,[rip+slot_count]
    ja format_error
    cmp ebp,1
    je .Lmove_bank
    cmp ebp,2
    jne format_error
.Lmove_bank:
    mov ecx,[rbx+rsi*8-4]
    cmp ecx,ebp
    jne format_error
    mov ecx,[rbx+rdx*8-4]
    cmp ecx,ebp
    jne format_error
    mov ecx,edx
    mov edx,0x8b
    call check_copy
    mov ecx,esi
    mov edx,0x89
    call check_copy
    inc r10d
    jmp .Lmove
.Lmove_done:
    cmp r8,r9
    jne format_error
    /* Directly compare code tail (R8) using qword. */
    mov rsi,[rip+tail_magic]
    cmp qword ptr [r8],rsi
    jne format_error
    /* Return validated code ptr and length; use original saved packet RDI. */
    /* Reconstruct: code pointer = tail_cursor + 8 - code_length */
    mov edx,[rdi+44]
    lea rax,[r8+8]
    sub rax,rdx
    ret

/* ECX slot (1-based), EDX opcode, R8 next instruction, R9 code end. */
check_copy:
    cmp ecx,16
    ja .Lwide
    cmp r8,r9
    ja format_error
    lea rax,[r8+4]
    cmp rax,r9
    ja format_error
    cmp byte ptr [r8],0x4c
    jne format_error
    cmp byte ptr [r8+1],dl
    jne format_error
    cmp byte ptr [r8+2],0x5d
    jne format_error
    mov eax,ecx
    neg eax
    shl eax,3
    cmp byte ptr [r8+3],al
    jne format_error
    add r8,4
    ret
.Lwide:
    lea rax,[r8+7]
    cmp rax,r9
    ja format_error
    cmp byte ptr [r8],0x4c
    jne format_error
    cmp byte ptr [r8+1],dl
    jne format_error
    cmp byte ptr [r8+2],0x9d
    jne format_error
    mov eax,ecx
    neg eax
    shl eax,3
    cmp dword ptr [r8+3],eax
    jne format_error
    add r8,7
    ret
success:
    xor edi,edi
    jmp terminate
format_error:
    mov edi,64
    jmp terminate
io_error:
    mov edi,74
terminate:
    mov eax,60
    syscall
