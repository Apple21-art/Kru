/* Kru R291: native, fail-closed dual-runtime-input source CFG -> Machine-SSA bridge.
 * The original Kru frontend produces KRMIR242 with `kru emit-ir32`.
 * This independent syscall-only tool validates a tightly bounded, single-
 * function, scalar i64/u64 subset including one proven if/else join and introduces one unique SSA value
 * per definition. It generates two structurally valid R282 PHI edge blocks,
 * true-edge Machine operations and a synthetic always-true dispatch so that
 * R287 can emit and execute the source-derived arithmetic.  R290 adds
 * a single runtime i32 GETC and LT comparator, encoded in KCFG v3.
 *
 * Strictly NOT general SSA lowering: supports one acyclic source join; no calls,
 * aggregates, effects, memory ownership, f64, i32 wrapping or ABI.
 * Unsupported or malformed programs exit 64 with exactly zero output.
 */
.intel_syntax noprefix
.equ MAX_INPUT, 65536
.equ MAX_OUTPUT, 131072
.equ MAX_RECORDS, 512
.equ MAX_VREGS, 1024
.equ MAX_OPERATIONS, 256
.equ MAX_SLOTS, 1024
.section .rodata
ir_magic:    .ascii "KRMIR242"
type_magic:  .ascii "KRMTYP42"
cfg_magic:   .ascii "KCFG284!"
copy_magic:  .ascii "KMCF282!"
copy_tail:   .byte 0x41,0x5b,0xe9,0,0,0,0,0xc3
.section .bss
.balign 16
input_bytes:  .skip MAX_INPUT+1
output_bytes: .skip MAX_OUTPUT
vreg_slots:   .skip MAX_VREGS*4
slot_layout:  .skip MAX_SLOTS*8
slot_values:  .skip MAX_SLOTS*8
prelude_vregs:.skip MAX_VREGS*4
true_vregs:.skip MAX_VREGS*4
branch_mode:  .long 0
phase:        .long 0   /* 0=prelude, 1=true, 2=false */
true_jump_idx:.long 0
false_start:  .long 0
one_arm:     .long 0
true_op_count:.long 0
false_op_count:.long 0
constant_flag:.skip MAX_SLOTS
machine_ops:  .skip MAX_OPERATIONS*16
input_size:   .quad 0
records_count:.long 0
vreg_count:   .long 0
slot_count:   .long 0
op_count:     .long 0
record_idx:   .long 0
return_slot:  .long 0
phi_slot:     .long 0
false_slot:   .long 0
condition_slot:.long 0
runtime_input_slot:.long 0
runtime_second_slot:.long 0
runtime_compare_slot:.long 0
runtime_compare_mode:.long 0
runtime_inverted:.long 0
runtime_bool_slot:.long 0
record_opcode:.long 0
record_dst:  .long 0
record_a:    .long 0
record_b:    .long 0
record_imm:  .long 0
left_slot:   .long 0
right_slot:  .long 0
new_slot:    .long 0
machine_opcode:.long 0
current_record:.quad 0
output_size: .long 0
.section .text
.global _start
_start:
    cmp qword ptr [rsp],1
    jne bad_format
    xor r12d,r12d
.Lread:
    cmp r12d,MAX_INPUT+1
    jae bad_format
    xor eax,eax
    xor edi,edi
    lea rsi,[rip+input_bytes]
    add rsi,r12
    mov edx,MAX_INPUT+1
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
    cmp r12,75                /* minimum typed single-function envelope */
    jb bad_format
    cmp r12,MAX_INPUT
    ja bad_format
    mov [rip+input_size],r12
    mov rax,[rip+ir_magic]
    cmp [rip+input_bytes],rax
    jne bad_format
    cmp dword ptr [rip+input_bytes+8],1
    jne bad_format
    mov eax,[rip+input_bytes+12]
    cmp eax,2
    jb bad_format
    cmp eax,MAX_RECORDS
    ja bad_format
    mov [rip+records_count],eax
    cmp dword ptr [rip+input_bytes+16],0  /* first record */
    jne bad_format
    cmp dword ptr [rip+input_bytes+20],eax /* record count */
    jne bad_format
    cmp qword ptr [rip+input_bytes+24],0  /* argc=0,reserved=0 */
    jne bad_format
    /* 32 + 20*N + 37 typed fixed bytes + at least one tag & sentinel */
    imul rbx,rax,20
    lea r13,[rip+input_bytes+32]
    lea r14,[r13+rbx]       /* typed trailer */
    lea rcx,[r14+39]
    lea rdx,[rip+input_bytes]
    add rdx,r12
    cmp rcx,rdx
    ja bad_format
    mov rax,[rip+type_magic]
    cmp [r14],rax
    jne bad_format
    cmp dword ptr [r14+8],1
    jne bad_format
    mov eax,[rip+records_count]
    cmp [r14+12],eax
    jne bad_format
    movzx eax,byte ptr [r14+16]
    cmp eax,2
    je .Lret_tag_ok
    cmp eax,3
    jne bad_format
.Lret_tag_ok:
    mov r8d,eax
    lea rsi,[r14+17]
    mov ecx,16
.Lparams:
    cmp byte ptr [rsi],0
    jne bad_format
    inc rsi
    dec ecx
    jnz .Lparams
    mov eax,[r14+33]
    test eax,eax
    jz bad_format
    cmp eax,MAX_VREGS
    ja bad_format
    mov [rip+vreg_count],eax
    lea rax,[r14+38]
    mov ecx,[rip+vreg_count]
    add rax,rcx
    cmp rax,rdx             /* exact end: tags + one sentinel */
    jne bad_format
    cmp byte ptr [rax-1],0
    jne bad_format
    /* Inspect branch shape before accepting bool-typed source vregs.
     * A boolean vreg is legal only inside the single-join source mode. */
    mov ecx,[rip+records_count]
    mov rdi,r13
.Ldetect_branch:
    cmp byte ptr [rdi],8
    jne .Ldetect_next
    mov dword ptr [rip+branch_mode],1
.Ldetect_next:
    add rdi,20
    dec ecx
    jnz .Ldetect_branch
    lea rsi,[r14+37]
    mov ecx,[rip+vreg_count]
.Ltags:
    movzx eax,byte ptr [rsi]
    cmp eax,r8d
    je .Ltag_accepted
    cmp eax,1
    jne bad_format
    cmp dword ptr [rip+branch_mode],1
    jne bad_format
.Ltag_accepted:
    inc rsi
    dec ecx
    jnz .Ltags

    /* Fully checked definition walk. Every write gets a NEW SSA identity. */
.Lrecords:
    mov eax,[rip+record_idx]
    cmp eax,[rip+records_count]
    jae bad_format         /* must encounter a final RET */
    imul rax,rax,20
    lea r15,[r13+rax]
    mov [rip+current_record],r15
    cmp byte ptr [r15+1],0   /* lexical depth bounded to zero */
    jne bad_format
    cmp word ptr [r15+2],0
    jne bad_format
    movzx eax,byte ptr [r15]
    mov [rip+record_opcode],eax
    mov eax,[r15+4]
    mov [rip+record_dst],eax
    cmp eax,[rip+vreg_count]
    jae bad_format
    mov eax,[r15+8]
    mov [rip+record_a],eax
    mov eax,[r15+12]
    mov [rip+record_b],eax
    mov eax,[r15+16]
    mov [rip+record_imm],eax
    mov eax,[rip+record_opcode]
    cmp eax,6
    je .Lreturn
    cmp eax,8
    je .Lbranch_zero
    cmp eax,7
    je .Ljump_forward
    cmp eax,24
    je .Lcompare_signed_lt
    cmp eax,12
    je .Lruntime_less_than
    cmp eax,9
    je .Lruntime_equal
    cmp eax,14
    je .Lruntime_bool_not
    cmp eax,43
    je .Lread_byte
    cmp eax,1
    je .Lconstant
    cmp eax,11
    je .Lcopy
    cmp eax,2
    je .Ladd
    cmp eax,3
    je .Lsub
    cmp eax,4
    je .Lmultiply
    cmp eax,26
    je .Land
    cmp eax,27
    je .Lxor
    cmp eax,28
    je .Lor
    cmp eax,29
    je .Lshift_constant
    jmp bad_format
/* Only one strictly structured forward BRZ / unconditional BR pair is
 * accepted. The BRZ false target begins immediately after the true arm's
 * BR, and that BR targets the last RET record. No nested/loop branches. */
.Lbranch_zero:
    cmp dword ptr [rip+branch_mode],1
    jne bad_format
    cmp dword ptr [rip+phase],0
    jne bad_format
    cmp dword ptr [rip+record_dst],0
    jne bad_format
    cmp dword ptr [rip+record_b],0
    jne bad_format
    mov eax,[rip+record_a]
    call require_bool_reg
    mov eax,[rip+record_a]
    call lookup_source
    mov [rip+condition_slot],eax
    /* A nonconstant condition is admitted only when constructed by the
     * one verified i32 GETC / signed-less-than operation below. */
    cmp eax,[rip+runtime_bool_slot]
    je .Lbranch_condition_ready
    lea rdi,[rip+constant_flag]
    cmp byte ptr [rdi+rax-1],1
    jne bad_format
    lea rdi,[rip+slot_values]
    cmp qword ptr [rdi+rax*8-8],1
    ja bad_format
.Lbranch_condition_ready:
    mov eax,[rip+record_imm]
    mov edx,[rip+record_idx]
    add edx,2
    cmp eax,edx
    jb bad_format
    mov edx,[rip+records_count]
    dec edx
    cmp eax,edx
    ja bad_format
    mov [rip+false_start],eax
    mov edx,[rip+records_count]
    dec edx
    cmp eax,edx
    jne .Lhas_else
    /* A one-arm if jumps directly to the final RET. Its false arm is
     * the unchanged source state at the branch entry. */
    mov dword ptr [rip+one_arm],1
    mov [rip+true_jump_idx],eax
    jmp .Lbranch_save_prelude
.Lhas_else:
    dec eax
    mov [rip+true_jump_idx],eax
    imul rax,rax,20
    lea rdi,[r13+rax]
    cmp byte ptr [rdi],7
    jne bad_format
    cmp dword ptr [rdi+4],0
    jne bad_format
    cmp dword ptr [rdi+8],0
    jne bad_format
    cmp dword ptr [rdi+12],0
    jne bad_format
    mov eax,[rip+records_count]
    dec eax
    cmp [rdi+16],eax
    jne bad_format
.Lbranch_save_prelude:
    lea rsi,[rip+vreg_slots]
    lea rdi,[rip+prelude_vregs]
    mov ecx,[rip+vreg_count]
    rep movsd
    mov dword ptr [rip+phase],1
    inc dword ptr [rip+record_idx]
    jmp .Lrecords
.Ljump_forward:
    cmp dword ptr [rip+branch_mode],1
    jne bad_format
    cmp dword ptr [rip+phase],1
    jne bad_format
    mov eax,[rip+record_idx]
    cmp eax,[rip+true_jump_idx]
    jne bad_format
    cmp dword ptr [rip+record_dst],0
    jne bad_format
    cmp dword ptr [rip+record_a],0
    jne bad_format
    cmp dword ptr [rip+record_b],0
    jne bad_format
    mov eax,[rip+records_count]
    dec eax
    cmp [rip+record_imm],eax
    jne bad_format
    mov eax,[rip+op_count]
    mov [rip+true_op_count],eax
    lea rsi,[rip+vreg_slots]
    lea rdi,[rip+true_vregs]
    mov ecx,[rip+vreg_count]
    rep movsd
    lea rsi,[rip+prelude_vregs]
    lea rdi,[rip+vreg_slots]
    mov ecx,[rip+vreg_count]
    rep movsd
    mov dword ptr [rip+phase],2
    inc dword ptr [rip+record_idx]
    mov eax,[rip+record_idx]
    cmp eax,[rip+false_start]
    jne bad_format
    jmp .Lrecords
/* Runtime GETC: only one byte input, in the pure entry block, and only
 * when consumed by a single typed comparison driving this branch.  The
 * generated ELF performs the read; translation NEVER reads stdin as data. */
.Lread_byte:
    cmp dword ptr [rip+phase],0
    jne bad_format
    cmp dword ptr [rip+branch_mode],1
    jne bad_format
    /* Two input reads are permitted, in lexical source order. Each read
     * receives its own SSA value and must be consumed by the one predicate.
     * The code emitter must replay both reads in the same order. */
    cmp dword ptr [rip+runtime_second_slot],0
    jne bad_format
    cmp dword ptr [rip+record_a],0
    jne bad_format
    cmp dword ptr [rip+record_b],0
    jne bad_format
    cmp dword ptr [rip+record_imm],0
    jne bad_format
    mov eax,[rip+record_dst]
    call require_bool_reg /* getc() is i32; same IR tag 1 */
    xor eax,eax
    call allocate_slot
    cmp dword ptr [rip+runtime_input_slot],0
    jne .Lread_second
    mov [rip+runtime_input_slot],eax
    jmp .Lread_saved
.Lread_second:
    mov [rip+runtime_second_slot],eax
.Lread_saved:
    mov [rip+new_slot],eax
    jmp .Lcommit_dst
/* Runtime predicate opcodes 9 (i32 EQ) and 12 (signed i32 LT).
 * A single GETC value may occur in either operand position; the other
 * operand must be a verified constant. These tests do not execute I/O
 * during translation, and branches with unproved expressions fail closed.
 * Modes: 9 = EQ, 12 = constant < input, 13 = input < constant. */
.Lruntime_equal:
    mov dword ptr [rip+runtime_compare_mode],9
    jmp .Lruntime_compare
.Lruntime_less_than:
    mov dword ptr [rip+runtime_compare_mode],12
.Lruntime_compare:
    cmp dword ptr [rip+phase],0
    jne bad_format
    cmp dword ptr [rip+branch_mode],1
    jne bad_format
    cmp dword ptr [rip+runtime_input_slot],0
    je bad_format
    cmp dword ptr [rip+runtime_bool_slot],0
    jne bad_format
    cmp dword ptr [rip+record_imm],0
    jne bad_format
    mov eax,[rip+record_dst]
    call require_bool_reg
    mov eax,[rip+record_a]
    call require_bool_reg
    mov eax,[rip+record_b]
    call require_bool_reg
    /* A two-read predicate must compare exactly the two distinct runtime
     * SSA values, without silently treating either as an initializer. */
    cmp dword ptr [rip+runtime_second_slot],0
    jne .Lruntime_two_reads
    mov eax,[rip+record_a]
    call lookup_source
    cmp eax,[rip+runtime_input_slot]
    jne .Lruntime_const_left
    mov eax,[rip+record_b]
    call lookup_source
    lea rdi,[rip+constant_flag]
    cmp byte ptr [rdi+rax-1],1
    jne bad_format
    mov [rip+runtime_compare_slot],eax
    cmp dword ptr [rip+runtime_compare_mode],12
    jne .Lruntime_compare_done
    mov dword ptr [rip+runtime_compare_mode],13
    jmp .Lruntime_compare_done
.Lruntime_const_left:
    lea rdi,[rip+constant_flag]
    cmp byte ptr [rdi+rax-1],1
    jne bad_format
    mov [rip+runtime_compare_slot],eax
    mov eax,[rip+record_b]
    call lookup_source
    cmp eax,[rip+runtime_input_slot]
    jne bad_format
    jmp .Lruntime_compare_done
.Lruntime_two_reads:
    mov eax,[rip+record_a]
    call lookup_source
    cmp eax,[rip+runtime_input_slot]
    jne .Lruntime_two_reverse
    mov eax,[rip+record_b]
    call lookup_source
    cmp eax,[rip+runtime_second_slot]
    jne bad_format
    mov eax,[rip+runtime_second_slot]
    mov [rip+runtime_compare_slot],eax
    /* Mode 13 means first input < second input. */
    cmp dword ptr [rip+runtime_compare_mode],12
    jne .Lruntime_compare_done
    mov dword ptr [rip+runtime_compare_mode],13
    jmp .Lruntime_compare_done
.Lruntime_two_reverse:
    cmp eax,[rip+runtime_second_slot]
    jne bad_format
    mov eax,[rip+record_b]
    call lookup_source
    cmp eax,[rip+runtime_input_slot]
    jne bad_format
    mov eax,[rip+runtime_second_slot]
    mov [rip+runtime_compare_slot],eax
    /* Mode 12 means second input < first input. */
.Lruntime_compare_done:
    xor eax,eax
    call allocate_slot
    mov [rip+runtime_bool_slot],eax
    mov [rip+new_slot],eax
    jmp .Lcommit_dst
/* Invert exactly one verified runtime boolean via EQ32(source,0).
 * The source frontend uses this canonical form for !=, >= and <=.
 * No other boolean logic or side effects are admitted. */
.Lruntime_bool_not:
    cmp dword ptr [rip+phase],0
    jne bad_format
    cmp dword ptr [rip+record_imm],0
    jne bad_format
    cmp dword ptr [rip+runtime_bool_slot],0
    je bad_format
    cmp dword ptr [rip+runtime_inverted],0
    jne bad_format
    mov eax,[rip+record_dst]
    call require_bool_reg
    mov eax,[rip+record_a]
    call require_bool_reg
    mov eax,[rip+record_b]
    call require_bool_reg
    mov eax,[rip+record_a]
    call lookup_source
    cmp eax,[rip+runtime_bool_slot]
    je .Lruntime_not_rhs_constant
    lea rdi,[rip+constant_flag]
    cmp byte ptr [rdi+rax-1],1
    jne bad_format
    lea rdi,[rip+slot_values]
    cmp qword ptr [rdi+rax*8-8],0
    jne bad_format
    mov eax,[rip+record_b]
    call lookup_source
    cmp eax,[rip+runtime_bool_slot]
    jne bad_format
    jmp .Lruntime_not_commit
.Lruntime_not_rhs_constant:
    mov eax,[rip+record_b]
    call lookup_source
    lea rdi,[rip+constant_flag]
    cmp byte ptr [rdi+rax-1],1
    jne bad_format
    lea rdi,[rip+slot_values]
    cmp qword ptr [rdi+rax*8-8],0
    jne bad_format
.Lruntime_not_commit:
    xor eax,eax
    call allocate_slot
    mov [rip+new_slot],eax
    mov [rip+runtime_bool_slot],eax
    mov dword ptr [rip+runtime_inverted],1
    jmp .Lcommit_dst
.Lcompare_signed_lt:
    cmp dword ptr [rip+branch_mode],1
    jne bad_format
    cmp dword ptr [rip+phase],0
    jne bad_format
    cmp dword ptr [rip+record_imm],0
    jne bad_format
    mov eax,[rip+record_dst]
    call require_bool_reg
    mov eax,[rip+record_a]
    call require_i64_reg
    mov eax,[rip+record_b]
    call require_i64_reg
    mov dword ptr [rip+machine_opcode],24
    jmp .Ltwo_inputs
.Lconstant:
    cmp dword ptr [rip+record_a],0
    jne bad_format
    cmp dword ptr [rip+record_b],0
    jne bad_format
    mov eax,[rip+record_dst]
    call require_int_or_prelude_bool
    movsxd rax,dword ptr [rip+record_imm]
    call allocate_slot
    mov [rip+new_slot],eax
    /* Boolean IR constants must be canonical 0/1, not arbitrary u64. */
    mov ecx,[rip+record_dst]
    lea rdi,[r14+37]
    cmp byte ptr [rdi+rcx],1
    jne .Lconst_type_ok
    /* With runtime i32 input, tag 1 also represents integer constants
     * (not only canonical boolean definitions). The eventual BRZ still
     * separately verifies a canonical boolean source. */
    cmp dword ptr [rip+runtime_input_slot],0
    jne .Lconst_type_ok
    lea rdi,[rip+slot_values]
    cmp qword ptr [rdi+rax*8-8],1
    ja bad_format
.Lconst_type_ok:
    /* The wire CONST is sign-extended 32-bit; retain its constant provenance
     * solely to lower a VERIFIED bounded shift amount. */
    lea rdi,[rip+constant_flag]
    mov byte ptr [rdi+rax-1],1
    jmp .Lcommit_dst
.Lshift_constant:
    /* IR32 SHL64 opcode 29: only constant shift counts 0..63 admitted.
     * x * 2^k (mod 2^64) matches the validated SHL64 operation, avoiding
     * an unimplemented Machine opcode. Dynamic and oversized shifts reject. */
    cmp dword ptr [rip+record_imm],0
    jne bad_format
    mov eax,[rip+record_b]
    call lookup_source
    mov [rip+right_slot],eax
    lea rsi,[rip+constant_flag]
    cmp byte ptr [rsi+rax-1],1
    jne bad_format
    lea rsi,[rip+slot_values]
    mov rcx,[rsi+rax*8-8]
    cmp rcx,63
    ja bad_format
    mov rax,1
    shl rax,cl
    call allocate_slot
    lea rdi,[rip+constant_flag]
    mov byte ptr [rdi+rax-1],1
    mov [rip+right_slot],eax
    mov dword ptr [rip+machine_opcode],7
    jmp .Lcommon_input
.Lcopy:
    cmp dword ptr [rip+phase],0
    jne .Lcopy_regular
    cmp dword ptr [rip+branch_mode],1
    jne .Lcopy_regular
    mov eax,[rip+record_dst]
    cmp eax,[rip+vreg_count]
    jae bad_format
    lea rdi,[r14+37]
    cmp byte ptr [rdi+rax],1
    jne .Lcopy_regular
    mov eax,[rip+record_a]
    cmp eax,[rip+vreg_count]
    jae bad_format
    lea rdi,[r14+37]
    cmp byte ptr [rdi+rax],1
    jne .Lcopy_regular
    mov eax,[rip+record_b]
    test eax,eax
    jne bad_format
    cmp dword ptr [rip+record_imm],0
    jne bad_format
    mov eax,[rip+record_a]
    call lookup_source
    mov [rip+new_slot],eax
    jmp .Lcommit_dst
.Lcopy_regular:
    cmp dword ptr [rip+record_b],0
    jne bad_format
    cmp dword ptr [rip+record_imm],0
    jne bad_format
    mov dword ptr [rip+machine_opcode],1
    jmp .Lsingle_input
.Ladd:
    mov dword ptr [rip+machine_opcode],2
    jmp .Ltwo_inputs
.Lsub:
    mov dword ptr [rip+machine_opcode],3
    jmp .Ltwo_inputs
.Lmultiply:
    mov dword ptr [rip+machine_opcode],7
    jmp .Ltwo_inputs
.Land:
    mov dword ptr [rip+machine_opcode],5
    jmp .Ltwo_inputs
.Lxor:
    mov dword ptr [rip+machine_opcode],4
    jmp .Ltwo_inputs
.Lor:
    mov dword ptr [rip+machine_opcode],6
.Ltwo_inputs:
    cmp dword ptr [rip+record_imm],0
    jne bad_format
    mov eax,[rip+record_b]
    call lookup_source
    mov [rip+right_slot],eax
    jmp .Lcommon_input
.Lsingle_input:
    mov dword ptr [rip+right_slot],0
.Lcommon_input:
    /* Typed provenance for every source and definition, including a bool
     * intermediate from signed i64 less-than. */
    mov eax,[rip+machine_opcode]
    cmp eax,24
    je .Lcompare_type_ready
    mov eax,[rip+record_dst]
    call require_int_reg
    mov eax,[rip+record_a]
    call require_int_reg
    cmp dword ptr [rip+machine_opcode],1
    je .Lcompare_type_ready
    mov eax,[rip+record_b]
    call require_int_reg
.Lcompare_type_ready:
    mov eax,[rip+record_a]
    call lookup_source
    mov [rip+left_slot],eax
    cmp dword ptr [rip+branch_mode],1
    jne .Lruntime_operation
    cmp dword ptr [rip+phase],0
    jne .Lruntime_operation
    /* Whole entry block is pure and initialized by constants, so evaluate
     * its typed scalar SSA values once. This also gives the runtime branch
     * selector a verifiably initialized boolean slot. No side effects. */
    lea rdi,[rip+constant_flag]
    mov ecx,[rip+left_slot]
    cmp byte ptr [rdi+rcx-1],1
    jne bad_format
    mov eax,[rip+machine_opcode]
    cmp eax,1
    je .Lprelude_eval
    mov ecx,[rip+right_slot]
    cmp byte ptr [rdi+rcx-1],1
    jne bad_format
.Lprelude_eval:
    lea rdi,[rip+slot_values]
    mov ecx,[rip+left_slot]
    mov rax,[rdi+rcx*8-8]
    mov ecx,[rip+right_slot]
    mov edx,[rip+machine_opcode]
    cmp edx,1
    je .Lprelude_result
    mov rcx,[rdi+rcx*8-8]
    cmp edx,2
    je .Lprelude_add
    cmp edx,3
    je .Lprelude_sub
    cmp edx,4
    je .Lprelude_xor
    cmp edx,5
    je .Lprelude_and
    cmp edx,6
    je .Lprelude_or
    cmp edx,7
    je .Lprelude_mul
    cmp edx,24
    je .Lprelude_lt
    jmp bad_format
.Lprelude_add: add rax,rcx; jmp .Lprelude_result
.Lprelude_sub: sub rax,rcx; jmp .Lprelude_result
.Lprelude_xor: xor rax,rcx; jmp .Lprelude_result
.Lprelude_and: and rax,rcx; jmp .Lprelude_result
.Lprelude_or: or rax,rcx; jmp .Lprelude_result
.Lprelude_mul: imul rax,rcx; jmp .Lprelude_result
.Lprelude_lt:
    cmp rax,rcx
    setl al
    movzx eax,al
.Lprelude_result:
    call allocate_slot
    mov [rip+new_slot],eax
    lea rdi,[rip+constant_flag]
    mov byte ptr [rdi+rax-1],1
    jmp .Lcommit_dst
.Lruntime_operation:
    cmp dword ptr [rip+op_count],MAX_OPERATIONS
    jae bad_format
    xor eax,eax
    call allocate_slot
    mov [rip+new_slot],eax
    mov ecx,[rip+op_count]
    shl ecx,4
    lea rdi,[rip+machine_ops]
    add rdi,rcx
    mov eax,[rip+machine_opcode]
    mov [rdi],eax
    mov eax,[rip+new_slot]
    mov [rdi+4],eax
    mov eax,[rip+left_slot]
    mov [rdi+8],eax
    mov eax,[rip+right_slot]
    mov [rdi+12],eax
    inc dword ptr [rip+op_count]
.Lcommit_dst:
    mov eax,[rip+record_dst]
    mov ecx,[rip+new_slot]
    lea rdi,[rip+vreg_slots]
    mov [rdi+rax*4],ecx
    inc dword ptr [rip+record_idx]
    jmp .Lrecords
.Lreturn:
    mov eax,[rip+record_idx]
    inc eax
    cmp eax,[rip+records_count]
    jne bad_format
    cmp dword ptr [rip+record_a],0
    jne bad_format
    cmp dword ptr [rip+record_b],0
    jne bad_format
    cmp dword ptr [rip+record_imm],0
    jne bad_format
    mov eax,[rip+record_dst]
    call require_int_reg
    cmp dword ptr [rip+branch_mode],1
    jne .Lsingle_return
    cmp dword ptr [rip+one_arm],1
    jne .Ltwo_arm_return
    cmp dword ptr [rip+phase],1
    jne bad_format
    mov eax,[rip+record_dst]
    call lookup_source
    mov [rip+return_slot],eax
    mov eax,[rip+record_dst]
    lea rdi,[rip+prelude_vregs]
    mov eax,[rdi+rax*4]
    test eax,eax
    jz bad_format
    mov [rip+false_slot],eax
    mov eax,[rip+op_count]
    mov [rip+true_op_count],eax
    mov dword ptr [rip+false_op_count],0
    jmp .Lmerge_return
.Ltwo_arm_return:
    cmp dword ptr [rip+phase],2
    jne bad_format
    mov eax,[rip+record_dst]
    call lookup_source
    mov [rip+false_slot],eax
    mov eax,[rip+record_dst]
    lea rdi,[rip+true_vregs]
    mov eax,[rdi+rax*4]
    test eax,eax
    jz bad_format
    mov [rip+return_slot],eax
    mov eax,[rip+op_count]
    sub eax,[rip+true_op_count]
    mov [rip+false_op_count],eax
.Lmerge_return:
    xor eax,eax
    call allocate_slot
    mov [rip+phi_slot],eax
    jmp .Lreturn_slots_ready
.Lsingle_return:
    mov eax,[rip+record_dst]
    call lookup_source
    mov [rip+return_slot],eax
    /* A synthetic always-true two-edge CFG retains the original statement
     * order for straight-line R288 compatibility. */
    xor eax,eax
    call allocate_slot
    mov [rip+phi_slot],eax
    xor eax,eax
    call allocate_slot
    mov [rip+false_slot],eax
    mov eax,1
    call allocate_slot
    mov [rip+condition_slot],eax
.Lreturn_slots_ready:
    mov eax,[rip+runtime_input_slot]
    test eax,eax
    jz .Lruntime_input_consistent
    mov eax,[rip+runtime_bool_slot]
    test eax,eax
    jz bad_format
    /* With a second read, that exact read must supply the other operand
     * of the predicate. No unconsumed I/O may disappear. */
    mov ecx,[rip+runtime_second_slot]
    test ecx,ecx
    jz .Lruntime_second_consistent
    cmp ecx,[rip+runtime_compare_slot]
    jne bad_format
.Lruntime_second_consistent:
    cmp eax,[rip+condition_slot]
    jne bad_format
.Lruntime_input_consistent:
    xor eax,eax
    call allocate_slot
    lea rdi,[rip+slot_layout]
    mov dword ptr [rdi+rax*8-8],0xfffffffe
    mov dword ptr [rdi+rax*8-4],1
    xor eax,eax
    call allocate_slot
    lea rdi,[rip+slot_layout]
    mov dword ptr [rdi+rax*8-8],0xfffffffd
    mov dword ptr [rdi+rax*8-4],2
    /* Two extra scratch slots appear last as required by R282. */
    call build_output
    jmp write_output

/* Lookup virtual register EAX, prove defined. Returns 1-based SSA slot. */
lookup_source:
    cmp eax,[rip+vreg_count]
    jae bad_format
    lea rdx,[rip+vreg_slots]
    mov eax,[rdx+rax*4]
    test eax,eax
    jz bad_format
    ret

/* Type tags are checked independently of the packet's existence.
 * Source booleans are only admitted as materialized, pure-entry predicates. */
require_int_reg:
    cmp eax,[rip+vreg_count]
    jae bad_format
    lea rdi,[r14+37]
    mov dl,[rdi+rax]
    cmp dl,[r14+16]
    jne bad_format
    ret
require_i64_reg:
    cmp eax,[rip+vreg_count]
    jae bad_format
    lea rdi,[r14+37]
    cmp byte ptr [rdi+rax],2
    jne bad_format
    ret
require_bool_reg:
    cmp eax,[rip+vreg_count]
    jae bad_format
    lea rdi,[r14+37]
    cmp byte ptr [rdi+rax],1
    jne bad_format
    ret
require_int_or_prelude_bool:
    cmp eax,[rip+vreg_count]
    jae bad_format
    lea rdi,[r14+37]
    mov dl,[rdi+rax]
    cmp dl,[r14+16]
    je .Ltype_good
    cmp dl,1
    jne bad_format
    cmp dword ptr [rip+branch_mode],1
    jne bad_format
    cmp dword ptr [rip+phase],0
    jne bad_format
.Ltype_good:
    ret

/* Allocate a unique SSA identity and raw 64-bit initial value RAX.
 * Return 1-based location; no aliasing of mutable source register IDs. */
allocate_slot:
    mov ecx,[rip+slot_count]
    cmp ecx,MAX_SLOTS
    jae bad_format
    mov edx,ecx
    inc edx
    lea rdi,[rip+slot_values]
    mov [rdi+rcx*8],rax
    lea rdi,[rip+slot_layout]
    mov [rdi+rcx*8],edx
    mov dword ptr [rdi+rcx*8+4],1
    mov [rip+slot_count],edx
    mov eax,edx
    ret

/* Serialize KCFG284 v2 and two complete R282 executable PHI packets. */
build_output:
    lea rbx,[rip+output_bytes]
    mov rax,[rip+cfg_magic]
    mov [rbx],rax
    mov eax,[rip+runtime_input_slot]
    test eax,eax
    jz .Lpacket_v2
    mov dword ptr [rbx+8],3
    cmp dword ptr [rip+runtime_second_slot],0
    je .Lruntime_packet_version_ready
    mov dword ptr [rbx+8],4
.Lruntime_packet_version_ready:
    mov [rbx+40],eax
    mov eax,[rip+runtime_compare_slot]
    mov [rbx+44],eax
    mov eax,[rip+runtime_compare_mode]
    mov [rbx+48],eax
    mov eax,[rip+runtime_inverted]
    mov [rbx+52],eax
    jmp .Lpacket_header_done
.Lpacket_v2:
    mov dword ptr [rbx+8],2
.Lpacket_header_done:
    mov eax,[rip+condition_slot]
    mov [rbx+12],eax
    mov eax,[rip+phi_slot]
    mov [rbx+16],eax
    mov eax,[rip+slot_count]
    mov [rbx+20],eax
    mov eax,[rip+op_count]
    cmp dword ptr [rip+branch_mode],0
    je .Ltotal_true
    mov eax,[rip+true_op_count]
.Ltotal_true:
    mov [rbx+32],eax
    mov eax,[rip+false_op_count]
    mov [rbx+36],eax
    mov eax,[rip+slot_count]
    lea rdi,[rbx+40]
    cmp dword ptr [rbx+8],3
    jb .Llayout_start_ready
    add rdi,16
.Llayout_start_ready:
    lea rsi,[rip+slot_values]
    mov ecx,eax
    shl ecx,3
    rep movsb
    lea rsi,[rip+machine_ops]
    mov ecx,[rip+op_count]
    shl ecx,4
    rep movsb
    mov r14,rdi            /* beginning of first packet */
    mov esi,10
    mov edx,[rip+return_slot]
    call append_phi_packet
    mov rax,rdi
    sub rax,r14
    mov [rbx+24],eax
    mov r14,rdi
    mov esi,11
    mov edx,[rip+false_slot]
    call append_phi_packet
    mov rax,rdi
    sub rax,r14
    mov [rbx+28],eax
    mov rax,rdi
    sub rax,rbx
    cmp rax,MAX_OUTPUT
    ja bad_format
    mov [rip+output_size],eax
    ret

/* Input: RDI output ptr, ESI pred ordinal, EDX source SSA slot.
 * Saves RDI as main output cursor; only uses known good slot positions. */
append_phi_packet:
    mov r9d,edx        /* one selected source location */
    mov r8,rdi         /* packet base */
    mov rax,[rip+copy_magic]
    mov [rdi],rax
    mov dword ptr [rdi+8],1
    mov dword ptr [rdi+12],0       /* function index */
    mov [rdi+16],esi
    mov dword ptr [rdi+20],20      /* synthetic successor */
    mov dword ptr [rdi+24],0       /* virtual edge (not critical) */
    mov dword ptr [rdi+28],2
    mov eax,[rip+slot_count]
    mov [rdi+32],eax
    mov dword ptr [rdi+36],1       /* one PHI transfer */
    lea eax,[rax*8+15]
    and eax,-16
    mov [rdi+40],eax
    lea rdi,[rdi+48]
    lea rsi,[rip+slot_layout]
    mov ecx,[rip+slot_count]
    shl ecx,3
    rep movsb
    mov eax,[rip+phi_slot]
    mov [rdi],eax
    mov [rdi+4],r9d
    mov dword ptr [rdi+8],1
    add rdi,12
    /* push R11 */
    mov word ptr [rdi],0x5341
    add rdi,2
    mov ecx,r9d
    mov dl,0x8b
    call append_stack_copy
    mov ecx,[rip+phi_slot]
    mov dl,0x89
    call append_stack_copy
    /* pop R11; JMP rel32 placeholder; unreachable test RET */
    mov rax,[rip+copy_tail]
    mov [rdi],rax
    add rdi,8
    mov rax,rdi
    sub rax,r8
    mov edx,[rip+slot_count]
    shl edx,3
    add edx,60               /* packet fixed header, layout, move */
    sub eax,edx
    mov [r8+44],eax          /* code length */
    ret

/* EDX opcode (8b=load,89=store), ECX 1-based slot; RDI cursor.
 * Emit R282 canonical short displacement when possible. */
append_stack_copy:
    mov byte ptr [rdi],0x4c
    mov byte ptr [rdi+1],dl
    cmp ecx,16
    ja .Ldisp32
    mov byte ptr [rdi+2],0x5d
    mov eax,ecx
    neg eax
    shl eax,3
    mov [rdi+3],al
    add rdi,4
    ret
.Ldisp32:
    mov byte ptr [rdi+2],0x9d
    mov eax,ecx
    neg eax
    shl eax,3
    mov [rdi+3],eax
    add rdi,7
    ret

write_output:
    xor r12d,r12d
.Lwrite:
    cmp r12d,[rip+output_size]
    jae success
    mov eax,1
    mov edi,1
    lea rsi,[rip+output_bytes]
    add rsi,r12
    mov edx,[rip+output_size]
    sub edx,r12d
    syscall
    cmp rax,-4
    je .Lwrite
    test rax,rax
    jle io_error
    add r12,rax
    jmp .Lwrite
bad_format:
    mov edi,64
    jmp exit_now
io_error:
    mov edi,74
    jmp exit_now
success:
    xor edi,edi
exit_now:
    mov eax,60
    syscall
    ud2
