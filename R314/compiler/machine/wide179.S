/* Kru R179 native wide Machine backend (prototype, direct stack allocation).
 * Freestanding, syscall-only x86-64 assembly; no Python/C/LLVM runtime.
 * KRMAC178/KRMTYP78 -> ELF64 Linux x86-64 (integer scalar subset).
 */
.intel_syntax noprefix
/* R238: explicit compiler capacity; override with as --defsym KRU_MAX_FUNCTIONS=N.
 * This controls compiler BSS tables only, never the generated Kru program.
 * 256 is the backwards-compatible default; 65535 is the format ID ceiling.
 */
.ifndef KRU_MAX_FUNCTIONS
 .equ KRU_MAX_FUNCTIONS,256
.endif
.if KRU_MAX_FUNCTIONS < 1
 .error "KRU_MAX_FUNCTIONS must be >= 1"
.endif
.if KRU_MAX_FUNCTIONS > 65535
 .error "KRU_MAX_FUNCTIONS exceeds 16-bit Machine function IDs"
.endif
.global _start
/* R239 developer-provisioned source/IR and output-space budgets.
 * These are reserved virtual pages in .bss; the kernel commits only touched
 * pages. The source snapshot is mapped on demand in normal source mode.
 * Bounds are intentional until a wider staged-IR layout is implemented. */
.ifndef KRU_MAX_INPUT_MIB
 .equ KRU_MAX_INPUT_MIB,4
.endif
.ifndef KRU_MAX_OUTPUT_MIB
 .equ KRU_MAX_OUTPUT_MIB,8
.endif
.if KRU_MAX_INPUT_MIB < 4
 .error "KRU_MAX_INPUT_MIB must be >= 4"
.endif
.if KRU_MAX_INPUT_MIB > 256
 .error "KRU_MAX_INPUT_MIB must be <= 256"
.endif
.if KRU_MAX_OUTPUT_MIB < 8
 .error "KRU_MAX_OUTPUT_MIB must be >= 8"
.endif
.if KRU_MAX_OUTPUT_MIB > 512
 .error "KRU_MAX_OUTPUT_MIB must be <= 512"
.endif
.ifndef KRU_MAX_STRING_BYTES
 .equ KRU_MAX_STRING_BYTES,32768
.endif
.if KRU_MAX_STRING_BYTES < 256
 .error "KRU_MAX_STRING_BYTES must be >= 256"
.endif
.if KRU_MAX_STRING_BYTES > 65535
 .error "KRU_MAX_STRING_BYTES exceeds 16-bit string trailer length"
.endif
.ifndef KRU_MAX_LOCALS
 .equ KRU_MAX_LOCALS,4096
.endif
.if KRU_MAX_LOCALS < 4096
 .error "KRU_MAX_LOCALS must be >= 4096 to preserve public frontend behavior"
.endif
.if KRU_MAX_LOCALS > 8192
 .error "KRU_MAX_LOCALS exceeds current DWARF symbol metadata capacity"
.endif
/* SSA graph budget is an absolute compiler memory-commit ceiling. These
 * allocations never become part of the generated ELF. A release with a
 * higher limit still commits only the 64-KiB graph blocks it actually uses. */
.ifndef KRU_SSA_BUDGET_KIB
 .equ KRU_SSA_BUDGET_KIB,16384
.endif
.if KRU_SSA_BUDGET_KIB < 2048
 .error "KRU_SSA_BUDGET_KIB must be >= 2048"
.endif
.if KRU_SSA_BUDGET_KIB > 65536
 .error "KRU_SSA_BUDGET_KIB must be <= 65536"
.endif
.equ R241_SSA_BUDGET_BYTES, KRU_SSA_BUDGET_KIB*1024
.equ MAX_INPUT, KRU_MAX_INPUT_MIB*1048576
.equ MAX_OUTPUT, KRU_MAX_OUTPUT_MIB*1048576
.equ R228_MEMORY_REG, 65536 /* internal lookup key, outside wire vregs */
.equ R228_MEMORY_USE, 0xfffffffd
.macro BYTE n
 mov byte ptr [r15],\n
 inc r15
.endm
.macro DWORD_EAX
 mov dword ptr [r15],eax
 add r15,4
.endm
.section .text
_start:
 mov rbx,rsp
 mov r8d,[rbx]
 cmp r8d,3
 jb fail_usage
 cmp r8d,6
 ja fail_usage
 mov r9d,3
.L203_arg_loop:
 cmp r9d,r8d
 jae .L203_args_ok
 mov rax,[rbx+r9*8+8]
 /* R222 protocol commands: --emit-ir serializes verified, canonical
  * KRMAC178+KRMTYP78; --check verifies the *optimized* live CFG without
  * constructing or publishing an ELF. These are exclusive with each other
  * and with debugger mode (the binary protocol carries no source lines). */
 /* R242 export a versioned 32-bit typed Machine transport format. */
 mov rdx,0x692d74696d652d2d /* --emit-i */
 cmp qword ptr [rax],rdx
 jne .L242_not_ir32
 cmp dword ptr [rax+8],0x00323372     /* r32\0 */
 jne .L242_not_ir32
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],1
 mov dword ptr [rip+r242_export],1
 jmp .L203_arg_next
.L242_not_ir32:
 cmp dword ptr [rax],0x6d652d2d   /* --em */
 jne .L222_try_check
 cmp dword ptr [rax+4],0x692d7469 /* it-i */
 jne .L222_try_check
 cmp word ptr [rax+8],0x0072 /* r\0 */
 jne .L222_try_check
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],1
 jmp .L203_arg_next
.L222_try_check:
 cmp dword ptr [rax],0x68632d2d /* --ch */
 jne .L223_try_ssa
 cmp dword ptr [rax+4],0x006b6365 /* eck\0 */
 jne .L223_try_ssa
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],2
 jmp .L203_arg_next
/* R223: canonical typed-IR SSA-use/PHI graph witness. */
/* R223: use the SSA proof as an opt-in native ELF build gate. */
.L223_try_ssa:
 cmp dword ptr [rax],0x6d652d2d  /* --em */
 jne .L223_try_ssa_verify
 cmp dword ptr [rax+4],0x732d7469 /* it-s */
 jne .L223_try_ssa_verify
 cmp word ptr [rax+8],0x6173     /* sa */
 jne .L223_try_ssa_verify
 cmp byte ptr [rax+10],0
 jne .L223_try_ssa_verify
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],3
 jmp .L203_arg_next
.L223_try_ssa_verify:
 mov rdx,0x65762d6173732d2d /* --ssa-ve */
 cmp qword ptr [rax],rdx
 jne .L224_try_ssa_opt
 cmp dword ptr [rax+8],0x79666972 /* rify */
 jne .L224_try_ssa_opt
 cmp byte ptr [rax+12],0
 jne .L224_try_ssa_opt
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],4
 jmp .L203_arg_next
.L224_try_ssa_opt:
 /* --ssa-opt: verified SSA-based join propagation before native lowering. */
 mov rdx,0x706f2d6173732d2d   /* --ssa-op */
 cmp qword ptr [rax],rdx
 jne .L222_try_debug
 cmp byte ptr [rax+8],0x74 /* t */
 jne .L222_try_debug
 cmp byte ptr [rax+9],0
 jne .L222_try_debug
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],5
 jmp .L203_arg_next
.L222_try_debug:
 /* R225 opt-in native ELF compilation gated by effect-aware SSA. */
 mov rdx,0x66652d6173732d2d  /* --ssa-ef */
 cmp qword ptr [rax],rdx
 jne .L225_not_effect_opt
 mov rdx,0x74706f2d74636566  /* fect-opt */
 cmp qword ptr [rax+8],rdx
 jne .L225_not_effect_opt
 cmp byte ptr [rax+16],0
 jne .L225_not_effect_opt
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],7
 mov dword ptr [rip+r225_effect_mode],1
 jmp .L203_arg_next
.L225_not_effect_opt:
 /* R225 independent effect-aware SSA export, no ELF publication. */
 mov rdx,0x66652d6173732d2d   /* --ssa-ef */
 cmp qword ptr [rax],rdx
 jne .L225_not_effect
 cmp dword ptr [rax+8],0x74636566 /* fect */
 jne .L225_not_effect
 cmp word ptr [rax+12],0x0073 /* s\0 */
 jne .L225_not_effect
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],6
 mov dword ptr [rip+r225_effect_mode],1
 jmp .L203_arg_next
/* R226: source/IR -> full PHI/effect/dominator proof, no output. */
.L225_not_effect:
 mov rdx,0x68632d6173732d2d /* --ssa-ch */
 cmp qword ptr [rax],rdx
 jne .L226_not_ssa_check
 cmp dword ptr [rax+8],0x006b6365 /* eck\0 */
 jne .L226_not_ssa_check
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],8
 mov dword ptr [rip+r225_effect_mode],1
 jmp .L203_arg_next
/* R227 opt-in: SSA-def/use driven straight-line Machine lowering. */
.L226_not_ssa_check:
 mov rdx,0x6f6c2d6173732d2d /* --ssa-lo */
 cmp qword ptr [rax],rdx
 jne .L227_not_lower
 cmp dword ptr [rax+8],0x00726577 /* wer\0 */
 jne .L227_not_lower
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],9
 mov dword ptr [rip+r225_effect_mode],1
 jmp .L203_arg_next
.L227_not_lower:
 mov rdx,0x66632d6173732d2d /* --ssa-cf */
 cmp qword ptr [rax],rdx
 jne .L228_hir_option
 cmp word ptr [rax+8],0x0067
 jne .L228_emit
 mov edx,10
 jmp .L228_mode
.L228_emit:
 cmp dword ptr [rax+8],0x6d652d67 /* g-em */
 jne .L228_debug
 cmp word ptr [rax+12],0x7469 /* it */
 jne .L228_debug
 cmp byte ptr [rax+14],0
 jne .L228_debug
 mov edx,11
 jmp .L228_mode
.L228_hir_option:
 mov rdx,0x69682d74696d652d /* -emit-hi */
 cmp qword ptr [rax+1],rdx
 jne .L228_debug
 cmp byte ptr [rax],'-'
 jne .L228_debug
 cmp byte ptr [rax+9],'r'
 jne .L228_debug
 cmp byte ptr [rax+10],0
 jne .L228_hir_ssa_option
 mov edx,12
 jmp .L228_mode
.L228_hir_ssa_option:
 cmp dword ptr [rax+10],0x6173732d /* -ssa */
 jne .L228_debug
 cmp byte ptr [rax+14],0
 jne .L228_debug
 mov edx,13
.L228_mode:
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov [rip+r222_mode],edx
 mov dword ptr [rip+r225_effect_mode],1
 jmp .L203_arg_next
.L228_debug:
 /* Explicit pre-SSA wide backend for reproducible legacy byte comparisons. */
 mov rdx,0x79636167656c2d2d /* --legacy */
 cmp qword ptr [rax],rdx
 jne .L228_actual_debug
 cmp byte ptr [rax+8],0
 jne .L228_actual_debug
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r222_mode],14
 jmp .L203_arg_next
.L228_actual_debug:
 cmp dword ptr [rax],0x65642d2d   /* --de */
 jne .L203_try_baseline
 cmp dword ptr [rax+4],0x00677562 /* bug\0 */
 jne .L203_try_baseline
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 mov dword ptr [rip+dbg202_enabled],1
 jmp .L203_arg_next
.L203_try_baseline:
 cmp dword ptr [rax],0x61622d2d   /* --ba */
 jne .L230_scalar_option
 cmp dword ptr [rax+4],0x696c6573 /* seli */
 jne fail_usage
 cmp word ptr [rax+8],0x656e     /* ne */
 jne fail_usage
 cmp byte ptr [rax+10],0
 jne fail_usage
 cmp dword ptr [rip+r203_force_baseline],0
 jne fail_usage
 mov dword ptr [rip+r203_force_baseline],1
 jmp .L203_arg_next
.L230_scalar_option:
 /* R234: opt back into the R233 speed-first unrolling policy. The balanced
  * default has byte-based clone limits; SSE2 proofs are unchanged. */
 mov rdx,0x7365726767612d2d /* --aggres */
 cmp qword ptr [rax],rdx
 jne .L234_not_aggressive
 mov rdx,0x6f6f6c2d65766973 /* sive-loo */
 cmp qword ptr [rax+8],rdx
 jne fail_usage
 cmp word ptr [rax+16],0x7370 /* ps */
 jne fail_usage
 cmp byte ptr [rax+18],0
 jne fail_usage
 cmp dword ptr [rip+r234_aggressive],0
 jne fail_usage
 mov dword ptr [rip+r234_aggressive],1
 jmp .L203_arg_next
.L234_not_aggressive:
 /* Separate loop controls make optimizer cost/benefit measurable without
  * disabling direct compare branches and shift-immediate peepholes. */
 mov rdx,0x726e752d6f6e2d2d /* --no-unr */
 cmp qword ptr [rax],rdx
 jne .L234_no_vector_option
 cmp dword ptr [rax+8],0x006c6c6f /* oll\0 */
 jne fail_usage
 cmp dword ptr [rip+r234_no_unroll],0
 jne fail_usage
 mov dword ptr [rip+r234_no_unroll],1
 jmp .L203_arg_next
.L234_no_vector_option:
 mov rdx,0x6365762d6f6e2d2d /* --no-vec */
 cmp qword ptr [rax],rdx
 jne .L234_scalar_option
 cmp dword ptr [rax+8],0x00726f74 /* tor\0 */
 jne fail_usage
 cmp dword ptr [rip+r234_no_vector],0
 jne fail_usage
 mov dword ptr [rip+r234_no_vector],1
 jmp .L203_arg_next
/* R240: opt-in per-source top-five resource diagnostics. */
.L234_scalar_option:
 mov rdx,0x72756f7365722d2d /* --resour */
 cmp qword ptr [rax],rdx
 jne .L240_not_report
 mov rdx,0x726f7065722d6563 /* ce-repor */
 cmp qword ptr [rax+8],rdx
 jne .L240_not_report
 cmp word ptr [rax+16],0x0074 /* t\0 */
 jne fail_usage
 cmp dword ptr [rip+r240_report_flag],0
 jne fail_usage
 mov dword ptr [rip+r240_report_flag],1
 jmp .L203_arg_next
.L240_not_report:
 /* R245: inspect the full 32-bit transport directly; no truncating import,
  * no emitted ELF, and no output path opened. */
 mov rdx,0x636570736e692d2d /* --inspec */
 cmp qword ptr [rax],rdx
 jne .L245_not_inspect
 cmp dword ptr [rax+8],0x72692d74 /* t-ir */
 jne .L245_not_inspect
 cmp word ptr [rax+12],0x3233 /* 32 */
 jne .L245_not_inspect
 cmp byte ptr [rax+14],0
 jne fail_usage
 cmp dword ptr [rip+r245_inspect_flag],0
 jne fail_usage
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 mov dword ptr [rip+r245_inspect_flag],1
 jmp .L203_arg_next
.L245_not_inspect:
 /* R246 opt-in: lower strict straight-line integer IR32 without narrowing.
  * Other inputs and unsupported IR operations fail closed. */
 mov rdx,0x6e2d656469772d2d /* --wide-n */
 cmp qword ptr [rax],rdx
 jne .L246_not_wide_option
 cmp dword ptr [rax+8],0x76697461 /* ativ */
 jne .L246_not_wide_option
 cmp word ptr [rax+12],0x0065  /* e\0 */
 jne fail_usage
 cmp dword ptr [rip+r246_force],0
 jne fail_usage
 mov dword ptr [rip+r246_force],1
 jmp .L203_arg_next
.L246_not_wide_option:
 /* R249 source -> HIR -> typed value/effect SSA -> IR32 -> native. */
 mov rdx,0x69772d6173732d2d /* --ssa-wi */
 cmp qword ptr [rax],rdx
 jne .L249_not_source_ssa
 cmp word ptr [rax+8],0x6564 /* de */
 jne .L249_not_source_ssa
 cmp byte ptr [rax+10],0
 jne fail_usage
 cmp dword ptr [rip+r249_source_ssa],0
 jne fail_usage
 cmp dword ptr [rip+r246_force],0
 jne fail_usage
 mov dword ptr [rip+r249_source_ssa],1
 mov dword ptr [rip+r246_force],1
 jmp .L203_arg_next
.L249_not_source_ssa:
 /* R274 experimental source-only, straight-line multi-value SSA proof.
  * This is NOT the general PHI/ownership-bearing SSA pipeline. */
 mov rdx,0x61702d6173732d2d /* --ssa-pa */
 cmp qword ptr [rax],rdx
 jne .L274_not_pair_ssa
 cmp word ptr [rax+8],0x7269 /* ir */
 jne .L274_not_pair_ssa
 cmp byte ptr [rax+10],0
 jne .L274_not_pair_ssa
 cmp dword ptr [rip+r249_source_ssa],0
 jne fail_usage
 cmp dword ptr [rip+r246_force],0
 jne fail_usage
 mov dword ptr [rip+r249_source_ssa],2
 mov dword ptr [rip+r274_pair_ssa],1
 mov dword ptr [rip+r246_force],1
 jmp .L203_arg_next
.L274_not_pair_ssa:
 /* R277: experimental source-owned SSA live-definition elision. The
  * strict IR32 verifier and multi-result SSA verifier remain mandatory. */
 mov rdx,0x63642d6173732d2d
 cmp qword ptr [rax],rdx
 jne .L277_not_dce
 cmp word ptr [rax+8],0x0065 /* e\0 */
 jne fail_usage
 cmp dword ptr [rip+r249_source_ssa],0
 jne fail_usage
 cmp dword ptr [rip+r246_force],0
 jne fail_usage
 mov dword ptr [rip+r249_source_ssa],2
 mov dword ptr [rip+r274_pair_ssa],1
 mov dword ptr [rip+r277_dce],1
 mov dword ptr [rip+r246_force],1
 jmp .L203_arg_next
/* R280: source-proven SSA32 predecessor-edge PHI manifest. */
.L277_not_dce:
 mov rdx,0x64652d6173732d2d
 cmp qword ptr [rax],rdx
 jne .L280_not_edges
 cmp dword ptr [rax+8],0x00736567
 jne fail_usage
 cmp dword ptr [rip+r249_source_ssa],0
 jne fail_usage
 cmp dword ptr [rip+r246_force],0
 jne fail_usage
 mov dword ptr [rip+r249_source_ssa],2
 mov dword ptr [rip+r274_pair_ssa],1
 mov dword ptr [rip+r280_emit_edges],1
 mov dword ptr [rip+r246_force],1
 jmp .L203_arg_next
.L280_not_edges:
 push rax
 lea rdi,[rip+c297_arg]
 mov rsi,rax
 call c294_option_equal
 pop rax
 test ecx,ecx
 jnz c297_option_loops
 push rax
 lea rdi,[rip+c295_alloc_arg]
 mov rsi,rax
 call c294_option_equal
 pop rax
 test ecx,ecx
 jnz c295_option_alloc
 push rax
 lea rdi,[rip+c295_stack_arg]
 mov rsi,rax
 call c294_option_equal
 pop rax
 test ecx,ecx
 jnz c295_option_stack
 /* R294 strict scalar CFG SSA -> Machine, with no backend fallback. */
 push rax
 lea rdi,[rip+c294_native_arg]
 mov rsi,rax
 call c294_option_equal
 pop rax
 test ecx,ecx
 jnz c294_option_native
 push rax
 lea rdi,[rip+c294_ssa_arg]
 mov rsi,rax
 call c294_option_equal
 pop rax
 test ecx,ecx
 jnz c294_option_ssa
 mov rdx,0x72616c6163732d2d /* --scalar */
 cmp [rax],rdx
 jne fail_usage
 cmp dword ptr [rax+8],0x6f6f6c2d /* -loo */
 jne fail_usage
 cmp word ptr [rax+12],0x7370 /* ps */
 jne fail_usage
 cmp byte ptr [rax+14],0
 jne fail_usage
 cmp dword ptr [rip+r230_scalar],0
 jne fail_usage
 mov dword ptr [rip+r230_scalar],1
.L203_arg_next:
 inc r9d
 jmp .L203_arg_loop
.L203_args_ok:
 cmp dword ptr [rip+c294_mode],0
 jne .L295_check_cfg_options
 cmp dword ptr [rip+c295_stack_only],0
 jne fail_usage
 jmp .L294_args_ok
.L295_check_cfg_options:
 cmp dword ptr [rip+r222_mode],0
 jne fail_usage
 cmp dword ptr [rip+dbg202_enabled],0
 jne fail_usage
 cmp dword ptr [rip+c295_stack_only],0
 je .L295_no_stack_option
 cmp dword ptr [rip+c294_mode],2
 je fail_usage
 cmp dword ptr [rip+c294_mode],4
 je fail_usage
 cmp r8d,5
 jne fail_usage
 jmp .L294_args_ok
.L295_no_stack_option:
 cmp r8d,4
 jne fail_usage
.L294_args_ok:
 /* Normal wide source compilation uses the native HIR/SSA pipeline.
  * Explicit legacy/debug modes retain their historical wire contracts. */
 cmp dword ptr [rip+r222_mode],0
 jne .L228_configured
 cmp dword ptr [rip+dbg202_enabled],0
 jne .L228_configured
 mov dword ptr [rip+r228_default],1
.L228_configured:
 cmp dword ptr [rip+dbg202_enabled],0
 jne .L230_old_codegen
 cmp dword ptr [rip+r222_mode],0
 je .L230_configured
 cmp dword ptr [rip+r222_mode],10
 je .L230_configured
.L230_old_codegen:
 mov dword ptr [rip+r230_scalar],1
.L230_configured:
 cmp dword ptr [rip+r222_mode],14
 jne .L228_open
 mov dword ptr [rip+r222_mode],0
.L228_open:
 mov rax,[rbx+16]
 mov [rip+inpath],rax
 mov rax,[rbx+24]
 mov [rip+outpath],rax
 mov eax,257
 mov edi,-100
 mov rsi,[rip+inpath]
 xor edx,edx
 xor r10d,r10d
 syscall
 test eax,eax
 js fail_io
 mov dword ptr [rip+infd],eax
 xor r8d,r8d
 lea r12,[rip+inbuf]
read_more:
 mov eax,0
 mov edi,[rip+infd]
 lea rsi,[r12+r8]
 mov edx,MAX_INPUT
 sub edx,r8d
 test edx,edx
 jnz .L239_room
 /* Exactly MAX_INPUT bytes is legal only if the input has ended. Probe
  * one extra byte into a separate slot: never overwrite the input buffer. */
 mov eax,0
 mov edi,[rip+infd]
 lea rsi,[rip+r239_probe_byte]
 mov edx,1
 syscall
 test eax,eax
 je read_done
 cmp eax,-4
 je read_more
 js fail_io
 jmp r239_input_capacity
.L239_room:
 syscall
 test eax,eax
 jns .L206_read_ok
 cmp eax,-4              /* -EINTR: retry an interrupted read */
 je read_more
 jmp fail_io
.L206_read_ok:
 jz read_done
 add r8d,eax
 jmp read_more
read_done:
 mov [rip+input_size],r8d
 mov eax,3
 mov edi,[rip+infd]
 syscall
 /* R242: versioned wide Machine IR transport, narrowed only when safe. */
 cmp r8d,16
 jb .L242_not_import
 mov rax,0x32343252494d524b /* KRMIR242 */
 cmp qword ptr [r12],rax
 jne .L242_not_import
 cmp dword ptr [rip+r245_inspect_flag],0
 je .L245_import_for_codegen
 call r245_inspect_ir32
 mov eax,60              /* successful inspection does not publish output */
 xor edi,edi
 syscall
.L245_import_for_codegen:
 /* --ssa-wide only accepts source: no unproved IR32 input may bypass SSA. */
 cmp dword ptr [rip+r249_source_ssa],0
 jne fail_bad
 /* R246: use genuine 32-bit record+value IDs for large packets or explicit
  * --wide-native. No downcast and no partial generated output publication. */
 cmp dword ptr [rip+c294_mode],0
 jne r294_compile_ir32
 cmp dword ptr [rip+r246_force],0
 jne r246_compile_ir32
 cmp dword ptr [r12+12],65535
 ja r246_compile_ir32
 call r242_import_ir32
.L242_not_import:
 /* R249 SSA-wide is strictly a source front end. Do not accept a HIR or
  * Machine packet whose ownership/source provenance is not established. */
 cmp dword ptr [rip+r249_source_ssa],0
 je .L249_source_magic_checked
 cmp r8d,8
 jb .L249_source_magic_checked
 mov rax,0x38373143414d524b /* KRMAC178 */
 cmp qword ptr [r12],rax
 je fail_bad
 mov rax,0x383232524948524b /* KRHIR228 */
 cmp qword ptr [r12],rax
 je fail_bad
.L249_source_magic_checked:
 /* R247: --wide-native on SOURCE.kru uses the same native parser,
  * materializes canonical typed IR32 internally, then lowers it directly.
  * This path is source-limited until the frontend also uses wide indices. */
 cmp dword ptr [rip+r246_force],0
 je .L247_not_source_wide
 mov dword ptr [rip+r247_source_wide],1
 mov dword ptr [rip+r242_export],1
 cmp dword ptr [rip+r249_source_ssa],0
 je .L249_original_source
 cmp dword ptr [rip+r249_source_ssa],2
 je .L249_original_source /* R274 validates separate, native 32-bit SSA IDs */
 /* SSA-CFG verifier also requires the effect pipeline flag. */
 mov dword ptr [rip+r222_mode],10
 mov dword ptr [rip+r225_effect_mode],1
 jmp .L249_source_ready
.L249_original_source:
 mov dword ptr [rip+r222_mode],1
.L249_source_ready:
 mov dword ptr [rip+r228_default],0
.L247_not_source_wide:
 cmp dword ptr [rip+r245_inspect_flag],0
 jne r245_inspect_failure
 cmp r8d,8
 jb wide180_from_source
 mov rax,0x383232524948524b /* KRHIR228 */
 cmp qword ptr [r12],rax
 jne .L228_maybe_machine
 cmp dword ptr [rip+r222_mode],10
 jb fail_bad
 mov dword ptr [rip+r228_hir],1
 jmp wide180_input_ready
.L228_maybe_machine:
 mov rax,0x38373143414d524b  /* KRMAC178 */
 cmp r8d,32
 jb wide180_from_source
 cmp qword ptr [r12],rax
 jne wide180_from_source
 cmp dword ptr [rip+r222_mode],12
 je fail_bad
 jmp wide180_input_ready
wide180_from_source:
 cmp dword ptr [rip+r228_default],0
 je .L228_select_source
 /* R240: preserve source input in a bounded chain of anonymous mmap
  * slabs, one per 1 MiB (or final partial slab). No whole-source
  * duplicate VMA and no fixed secondary .bss array. This is a first
  * arena migration: the source parser and SSA tables remain contiguous. */
 call r240_snapshot_create
 mov [rip+r228_retry_stack],rsp
.L228_select_source:
 cmp dword ptr [rip+r228_default],0
 je .L228_source_mode
 mov dword ptr [rip+r222_mode],10
 mov dword ptr [rip+r225_effect_mode],1
.L228_source_mode:
 cmp dword ptr [rip+r222_mode],10
 jb .L228_legacy_source
 mov dword ptr [rip+r228_hir],1
.L228_legacy_source:
 mov dword ptr [rip+dbg202_source],1
 mov dword ptr [rip+ws_source_active192],1
 mov [rip+ws_source_begin192],r12
 call ws180_compile
 /* R271: the native direct-IR32 path understands paired returns, while the
  * old 16-bit SSA graph does not. This is intentionally *not* enabled for
  * ssa-wide-native, nor for mature/default builds. The independent IR32
  * verifier must approve the packet before executable publication. */
.ifdef KRU_R314_ARRAYS
 cmp dword ptr [rip+ws314_bounds_used],0
 je .L314_old_transport
 /* Only canonical source export or a direct IR32 backend understands INDEX.
    Legacy HIR/graph routes must reject it before optimization. */
 cmp dword ptr [rip+r242_export],1
 jne fail_bad
 cmp dword ptr [rip+r228_hir],0
 jne fail_bad
 cmp dword ptr [rip+r249_source_ssa],0
 jne fail_bad
 jmp r271_export_pair_source
.L314_old_transport:
.endif
 cmp dword ptr [rip+ws271_pair_source_seen],0
 je .L271_regular_source
 cmp dword ptr [rip+r247_source_wide],1
 jne fail_bad
 cmp dword ptr [rip+r249_source_ssa],1
 je fail_bad  /* legacy single-definition HIR/SSA cannot represent pairs */
 jmp r271_export_pair_source
.L271_regular_source:
 cmp dword ptr [rip+r274_pair_ssa],0
 jne fail_bad /* experimental mode requires an actual pair-return producer */
 /* R244 balanced policy: the corrected wide SSA-CFG path is available
  * explicitly, but profiling shows higher compilation cost for very large
  * CFGs with no profitable PHI transformations. Preserve the faster legacy
  * codegen for default builds above 16K records with branches. The retry
  * reconstructs the exact source and revalidates it before publication. */
 cmp dword ptr [rip+r228_default],0
 je .L244_source_balanced_ready
 cmp dword ptr [rip+ws_nrec],16383
 jbe .L244_source_balanced_ready
 mov r10,qword ptr [rip+ws_records]
 mov ecx,[rip+ws_nrec]
.L244_source_scan:
 mov al,byte ptr [r10]
 cmp al,7
 je r228_capacity
 cmp al,8
 je r228_capacity
 add r10,12
 dec ecx
 jnz .L244_source_scan
.L244_source_balanced_ready:
 /* Test-only compile-time fault injection to verify exact block restoration.
  * The published build never defines this symbol. */
.ifdef KRU_R240_TEST_RETRY
 cmp dword ptr [rip+r228_default],0
 je .L240_skip_test_retry
 jmp r228_capacity
.L240_skip_test_retry:
.endif
 mov dword ptr [rip+ws_source_active192],0
wide180_input_ready:
 mov [rip+r222_input_bytes],r8d  /* raw validated IR length */
 cmp r8d,32
 jb fail_bad
 mov rax,0x38373143414d524b
 cmp dword ptr [rip+r228_hir],0
 je .L228_magic_ready
 mov rax,0x383232524948524b
.L228_magic_ready:
 cmp qword ptr [r12],rax
 jne fail_bad
 mov eax,[r12+8]
 test eax,eax
 jz fail_bad
 cmp eax,KRU_MAX_FUNCTIONS
 ja r238_function_capacity
 mov [rip+nf],eax
 mov eax,[r12+12]
 test eax,eax
 jz fail_bad
 cmp eax,65535
 ja fail_bad
 mov [rip+nr],eax
 /* End of records, checked against four-MiB input buffer. */
 mov ecx,[rip+nf]
 lea rdx,[rcx*8+16]
 mov [rip+instbase],edx
 mov ecx,[rip+nr]
 lea rax,[rcx*2+rcx]
 shl rax,2
 add rax,rdx
 jc fail_bad
 lea rdx,[rax+16]
 cmp rdx,r8
 ja fail_bad
 lea r10,[r12+rax]
 mov rax,0x38375059544d524b  /* KRMTYP78 */
 cmp qword ptr [r10],rax
 jne fail_bad
 mov eax,[r10+8]
 cmp eax,[rip+nf]
 jne fail_bad
 mov eax,[r10+12]
 cmp eax,[rip+nr]
 jne fail_bad
 lea r13,[r10+16]
 mov dword ptr [rip+nextrec],0
 xor ebx,ebx
check_functions:
 cmp ebx,[rip+nf]
 jae check_tail
 lea r10,[r12+rbx*8+16]
 movzx eax,word ptr [r10]
 cmp eax,[rip+nextrec]
 jne fail_bad
 lea rsi,[rip+first_rec]
 mov [rsi+rbx*4],eax
 movzx edx,word ptr [r10+2]
 test edx,edx
 jz fail_bad
 cmp edx,32767
 ja fail_bad
 add eax,edx
 cmp eax,[rip+nr]
 ja fail_bad
 mov [rip+nextrec],eax
 lea rsi,[rip+end_rec]
 mov [rsi+rbx*4],eax
 mov ecx,[r10+4]
 cmp ecx,16
 ja fail_bad
 test ebx,ebx
 jnz 1f
 cmp ecx,1
 ja fail_bad
1: lea rsi,[rip+argcount]
 mov [rsi+rbx*4],ecx
 /* return byte, params[16], u16 nregs, tags[nregs], high zero */
 movzx eax,byte ptr [r13]
 cmp eax,1
 jb fail_bad
 cmp eax,10
 ja fail_bad
 lea rsi,[rip+ret_tag]
 mov [rsi+rbx],al
 movzx ecx,word ptr [r13+17]
 test ecx,ecx
 jz fail_bad
 cmp ecx,65535
 ja fail_bad
 lea rsi,[rip+reg_count]
 mov [rsi+rbx*4],ecx
 lea rax,[r13+20+rcx]
 lea rdx,[r12+r8]
 cmp rax,rdx
 ja fail_bad
 cmp byte ptr [r13+19+rcx],0
 jne fail_bad
 lea r10,[r13+19]
 lea rsi,[rip+tagptr]
 mov [rsi+rbx*8],r10
 xor edx,edx
2: cmp edx,16
 jae 3f
 movzx eax,byte ptr [r13+1+rdx]
 lea rsi,[rip+argcount]
 cmp edx,[rsi+rbx*4]
 jae 4f
 cmp eax,1
 jb fail_bad
 cmp eax,10
 ja fail_bad
 cmp al,[r10+rdx]
 jne fail_bad
 test ebx,ebx
 jne 5f
 test edx,edx
 jne 5f
 cmp al,1              /* main(argc) may receive only an i32 */
 jne fail_bad
 jmp 5f
4: test eax,eax
 jne fail_bad
5: inc edx
 jmp 2b
3: xor edx,edx
6: cmp edx,ecx
 jae 7f
 movzx eax,byte ptr [r10+rdx]
 cmp eax,10
 ja fail_bad
 inc edx
 jmp 6b
7: lea r13,[r13+20+rcx]
 inc ebx
 jmp check_functions
check_tail:
 mov eax,[rip+nextrec]
 cmp eax,[rip+nr]
 jne fail_bad
 mov dword ptr [rip+string_size],0
 mov qword ptr [rip+stringbase],0
 cmp dword ptr [rip+r228_hir],0
 je .L228_no_arg_table
 call r228_hir_read_args
.L228_no_arg_table:
 lea rax,[r12+r8]
 cmp r13,rax
 je .L187_string_tail_done
 ja fail_bad
 lea rdx,[r13+12]
 cmp rdx,rax
 ja fail_bad
 mov rcx,0x37385254534d524b  /* KRMSTR87 */
 cmp qword ptr [r13],rcx
 jne fail_bad
 mov ecx,[r13+8]
 test ecx,ecx
 jz fail_bad
 cmp ecx,KRU_MAX_STRING_BYTES
 ja r239_string_capacity
 lea rdx,[rdx+rcx]
 cmp rdx,rax
 jne fail_bad
 lea rdx,[r13+12]
 mov [rip+stringbase],rdx
 mov [rip+string_size],ecx
.L187_string_tail_done:
 /* Validate op shape, ID bounds, targets; fail before output publication. */
 xor ebx,ebx
validate_fn:
 cmp ebx,[rip+nf]
 jae validation_done
 lea rsi,[rip+first_rec]
 mov r8d,[rsi+rbx*4]
 lea rsi,[rip+end_rec]
 mov r9d,[rsi+rbx*4]
 mov eax,r9d
 dec eax
 call rec_address
 cmp byte ptr [rax],6
 jne fail_bad
validate_rec:
 cmp r8d,r9d
 jae validate_fn_next
 mov eax,r8d
 call rec_address
 mov r14,rax
 movzx eax,byte ptr [r14+11]
 cmp dword ptr [rip+r228_hir],0
 jne .L228_scope_depth
 test eax,eax
 jne fail_bad
 jmp .L228_scope_valid
.L228_scope_depth:
 cmp eax,64
 ja fail_bad
.L228_scope_valid:
 movzx r10d,byte ptr [r14]
 lea rsi,[rip+reg_count]
 mov ecx,[rsi+rbx*4]
 /* Supported: scalar integer subset, explicit rejection of unknown ops. */
 cmp r10d,1
 je validate_def
 cmp r10d,10
 je validate_def
 cmp r10d,25
 je validate_def
 cmp r10d,61
 je validate_unary
 cmp r10d,42
 je validate_literal
 cmp r10d,43
 je validate_getc188
 cmp r10d,52
 je validate_buf_new189
 cmp r10d,53
 je validate_buf_get189
 cmp r10d,54
 je validate_buf_set189
 cmp r10d,60
 je validate_buflen190
 cmp r10d,62
 je validate_bufio190
 cmp r10d,63
 je validate_bufio190
 cmp r10d,64
 je validate_buf3_190
 cmp r10d,65
 je validate_buf3_190
 cmp r10d,66
 je validate_buf3_190
 cmp r10d,67
 je validate_buf_new189
 cmp r10d,68
 je validate_buflen190
 cmp r10d,69
 je validate_buf_get189
 cmp r10d,70
 je validate_buf3_190
 cmp r10d,71
 je validate_buf3_190
 cmp r10d,72
 je validate_buf3_190
 cmp r10d,73
 je validate_buf3_190
 cmp r10d,74
 je validate_bufio190
 cmp r10d,75
 je validate_bufio190
 cmp r10d,76
 je validate_fp_unary189
 cmp r10d,77
 je validate_fp_unary189
 cmp r10d,78
 je validate_fp_unary189
 cmp r10d,79
 je validate_fp_unary189
 cmp r10d,80
 je validate_fp_unary189
 cmp r10d,81
 je validate_fp_unary189
 cmp r10d,82
 je validate_fp_unary189
 cmp r10d,83
 je validate_fp_unary189
 cmp r10d,84
 jb .L207_validate_old
 cmp r10d,88
 jbe validate_fp_unary189
.L207_validate_old:
 cmp r10d,89
 je validate_fp_binary189
 cmp r10d,90
 je validate_fp_unary189
 cmp r10d,91
 je validate_fp_unary189
 cmp r10d,92
 je validate_fp_binary189
 cmp r10d,93
 je validate_fp_unary189
 cmp r10d,94
 je validate_fp_unary189
 cmp r10d,95
 je validate_fp_unary189
 cmp r10d,96
 je validate_fp_unary189
 cmp r10d,97
 je validate_fp_unary189
 cmp r10d,98
 je validate_getc188
 cmp r10d,99
 je validate_fp_unary189
 cmp r10d,100
 je validate_getc188
 cmp r10d,101
 je validate_getc188
 cmp r10d,102
 je validate_buflen190
 cmp r10d,103
 je validate_syscall218
 cmp r10d,104
 je validate_buf3_190
 cmp r10d,105
 je validate_buf3_190
 cmp r10d,55
 je validate_fp_unary189
 cmp r10d,56
 je validate_fp_unary189
 cmp r10d,57
 je validate_fp_binary189
 cmp r10d,58
 je validate_fp_binary189
 cmp r10d,59
 je validate_fp_binary189
 cmp r10d,7
 je validate_jump
 cmp r10d,8
 je validate_branch
 cmp r10d,6
 je validate_ret
 cmp r10d,5
 je validate_call
 cmp r10d,11
 je validate_unary
 cmp r10d,2
 jb fail_bad
 cmp r10d,4
 jbe validate_binary
 cmp r10d,9
 je validate_binary
 cmp r10d,12
 je validate_binary
 cmp r10d,14
 jb fail_bad
 cmp r10d,18
 jbe validate_binary
 cmp r10d,19
 jb fail_bad
 cmp r10d,24
 jbe validate_binary
 cmp r10d,26
 jb fail_bad
 cmp r10d,37
 jbe validate_binary
 cmp r10d,38
 je validate_unary
 cmp r10d,41
 jbe validate_binary
 cmp r10d,44
 jb fail_bad
 cmp r10d,51
 jbe validate_binary
 cmp r10d,33
 je validate_binary
 cmp r10d,34
 je validate_binary
 cmp r10d,36
 je validate_binary
 jmp fail_bad
/* Static string references are byte offsets into the authenticated
 * input trailer, not virtual-register IDs. Check bounds before emitting. */
validate_literal:
 cmp word ptr [r14+5],0
 jne fail_bad
 movzx edx,word ptr [r14+3]          /* literal byte length */
 test edx,edx
 jz fail_bad
 mov eax,[r14+7]                   /* literal byte offset */
 cmp eax,[rip+string_size]
 jae fail_bad
 add eax,edx
 jc fail_bad
 cmp eax,[rip+string_size]
 ja fail_bad
 jmp validate_def
validate_getc188:
 cmp word ptr [r14+3],0
 jne fail_bad
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp validate_def
/* buf_new(len), buf_get(handle,index), buf_set(handle,index,byte).
 * The third operand for buf_set occupies the low 16 bits of imm. */
validate_buf_new189:
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp validate_unary
validate_buf_get189:
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp validate_binary
validate_buf_set189:
 cmp word ptr [r14+9],0
 jne fail_bad
 movzx edx,word ptr [r14+7]
 cmp edx,ecx
 jae fail_bad
 jmp validate_binary
validate_buflen190:
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp validate_unary
validate_bufio190:
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp validate_binary
validate_buf3_190:
 cmp word ptr [r14+9],0
 jne fail_bad
 movzx edx,word ptr [r14+7]
 cmp edx,ecx
 jae fail_bad
 jmp validate_binary
validate_fp_unary189:
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp validate_unary
validate_fp_binary189:
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp validate_binary
validate_branch:
 movzx edx,word ptr [r14+3]
 cmp edx,ecx
 jae fail_bad
 jmp validate_target
validate_jump:
validate_target:
 mov edx,[r14+7]
 lea rsi,[rip+first_rec]
 cmp edx,[rsi+rbx*4]
 jb fail_bad
 lea rsi,[rip+end_rec]
 cmp edx,[rsi+rbx*4]
 jae fail_bad
 jmp valid_next
validate_ret:
 movzx edx,word ptr [r14+1]
 cmp edx,ecx
 jae fail_bad
 jmp valid_next
validate_def:
 movzx edx,word ptr [r14+1]
 cmp edx,ecx
 jae fail_bad
 jmp valid_next
validate_unary:
 movzx edx,word ptr [r14+3]
 cmp edx,ecx
 jae fail_bad
 jmp validate_def
validate_binary:
 movzx edx,word ptr [r14+5]
 cmp edx,ecx
 jae fail_bad
 movzx edx,word ptr [r14+3]
 cmp edx,ecx
 jae fail_bad
 jmp validate_def
/* A syscall consumes 1..7 consecutive i64 staging IDs and imm=0. */
validate_syscall218:
 movzx eax,word ptr [r14+5]
 cmp eax,6
 ja fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 cmp dword ptr [rip+r228_hir],0
 jne validate_def
 movzx edx,word ptr [r14+3]
 lea edx,[rdx+rax+1]
 cmp edx,ecx
 ja fail_bad
 jmp validate_def
validate_call:
 movzx edx,word ptr [r14+3]
 cmp edx,[rip+nf]
 jae fail_bad
 mov eax,[r14+7]
 lea rsi,[rip+argcount]
 cmp eax,[rsi+rdx*4]
 jne fail_bad
 cmp dword ptr [rip+r228_hir],0
 jne validate_def
 movzx edx,word ptr [r14+5]
 add edx,eax
 cmp edx,ecx
 ja fail_bad
 jmp validate_def
valid_next:
 call wide179_check_types
 inc r8d
 jmp validate_rec
validate_fn_next:
 inc ebx
 jmp validate_fn
validation_done:
 /* Verify raw input before it can be optimized, never elide bad input. */
 call wide182_verify_input
 /* The default-only large-CFG profitability choice also applies after
  * full typed verification; explicit SSA-CFG bypasses this policy. */
 cmp qword ptr [rip+r228_retry_stack],0
 je .L244_default_balanced_ok
 cmp dword ptr [rip+nr],16383
 jbe .L244_default_balanced_ok
 mov rsi,r12
 mov eax,[rip+instbase]
 add rsi,rax
 mov ecx,[rip+nr]
.L244_scan_cfg:
 mov al,byte ptr [rsi]
 cmp al,7
 je r228_capacity
 cmp al,8
 je r228_capacity
 add rsi,12
 dec ecx
 jnz .L244_scan_cfg
.L244_default_balanced_ok:
 cmp dword ptr [rip+r222_mode],12
 je r222_emit_ir
 cmp dword ptr [rip+r222_mode],13
 je r223_publish_ssa
 cmp dword ptr [rip+r222_mode],10
 jb .L228_old_pipeline
 cmp dword ptr [rip+r228_ready],0
 je r228_finish_packet
 cmp dword ptr [rip+r222_mode],11
 je r222_emit_ir
 /* After SSA-lowered Machine revalidation, emit IR32 and native code. */
 cmp dword ptr [rip+r249_source_ssa],0
 jne r222_emit_ir
.L228_old_pipeline:
 cmp dword ptr [rip+r222_mode],8
 je r222_success /* no file publication for a successful SSA audit */
 cmp dword ptr [rip+r222_mode],3
 je r223_publish_ssa
 cmp dword ptr [rip+r222_mode],6
 je r223_publish_ssa
 cmp dword ptr [rip+r222_mode],1
 je r222_emit_ir
 call wide198_thread_jumps
 /* Typed whole-function/bounded-block native optimization. */
 call wide182_optimize
 /* R201 whole-function single-definition facts across verified CFG joins. */
 call wide201_global_facts
 /* Re-run local propagation after global facts/branches expose new blocks. */
 call wide198_thread_jumps
 call wide182_optimize
 call wide197_cse
 call wide182_prune
 /* Test-only fault injection: simulate an optimizer deleting an operand's
  * live definition. Never assembled in production release builds. */
.ifdef R221_VERIFY_NEGATIVE_TEST
 mov byte ptr [rip+o182_dead],1
.endif
 /* R220: audit transformed record types after CSE/pruning in all modes
  * before output publication. The original must-definition proof remains
  * before optimization; replaying it after sideband DVE without compacting
  * that IR would incorrectly reject valid programs. */
 call r218_post_typecheck
 /* R221: verify definite assignment on the final live CFG, not just
  * the original raw records. DVE records are represented as no-op edges;
  * all other reachable definitions and uses are checked. */
 mov dword ptr [rip+v221_post_mode],1
 call wide182_verify_input
 mov dword ptr [rip+v221_post_mode],0
 mov qword ptr [rip+r228_retry_stack],0
.L218_post_verify_done:
 /* Check-only runs *all* IR and post-optimization proofs, but does not
  * create an output artifact. This is not a syntactic parser shortcut. */
 cmp dword ptr [rip+r222_mode],2
 je r222_success
 /* R209's compact live-branch bitmap is separate from o182_target, whose
  * storage is intentionally overlaid by o182_dead during pruning. */
 call r209_mark_branch_targets
 call r204_scan_features /* final live typed Machine stream */
 /* Generate complete ELF in RAM, then publish. */
 lea rdi,[rip+outbuf]
 lea rsi,[rip+elf_header]
 mov ecx,256
 rep movsb
 lea r15,[rip+outbuf+256]
 /* _start: reserve r12/r13 for the per-thread buffer-view descriptor slab.
  * They are callee-saved under SysV and no emitted Kru operation changes them.
  * Zero state means no slab mapped yet; programs without views allocate none. */
 BYTE 0x45; BYTE 0x31; BYTE 0xe4  /* xor r12d,r12d: slab next */
 BYTE 0x45; BYTE 0x31; BYTE 0xed  /* xor r13d,r13d: slab end  */
 call r204_emit_start_cpu /* at most once per process, before main */
 /* mov rdi,[rsp]; and rsp,-16; call function 0; exit(rax). */
 BYTE 0x48; BYTE 0x8b; BYTE 0x3c; BYTE 0x24
 BYTE 0x48; BYTE 0x83; BYTE 0xe4; BYTE 0xf0
 BYTE 0xe8
 mov dword ptr [rip+root_call_patch],0
 mov [rip+root_call_patch],r15
 mov dword ptr [r15],0
 add r15,4
 BYTE 0x89; BYTE 0xc7
 BYTE 0xb8; BYTE 60; BYTE 0; BYTE 0; BYTE 0
 BYTE 0x0f; BYTE 0x05
 /* Generic checked-operation trap exit 101 (reachable via patches). */
 mov rax,r15
 lea rdx,[rip+outbuf]
 sub rax,rdx
 mov [rip+trap_offset],eax
 BYTE 0xbf; BYTE 101; BYTE 0; BYTE 0; BYTE 0
 BYTE 0xb8; BYTE 60; BYTE 0; BYTE 0; BYTE 0
 BYTE 0x0f; BYTE 0x05
 xor ebx,ebx
compile_fn:
 cmp ebx,[rip+nf]
 jae patch_all
 /* Dense stack slot mapping: 16-bit wide IDs are NOT stack offsets. */
 mov eax,ebx
 inc eax
 mov [rip+map_version],eax
 mov dword ptr [rip+slot_count],0
 mov dword ptr [rip+r196_dense_count],0
 xor r11d,r11d
reserve_formals179:
 lea rsi,[rip+argcount]
 cmp r11d,[rsi+rbx*4]
 jae reserve_records_start179
 mov edi,r11d
 call reserve_slot179
 inc r11d
 jmp reserve_formals179
reserve_records_start179:
 lea rsi,[rip+first_rec]
 mov r8d,[rsi+rbx*4]
 lea rsi,[rip+end_rec]
 mov r9d,[rsi+rbx*4]
reserve_records179:
 cmp r8d,r9d
 jae reserve_done179
 lea rsi,[rip+o182_dead]
 cmp byte ptr [rsi+r8],0
 jne reserve_next179
 mov eax,r8d
 call rec_address
 mov r14,rax
 movzx edi,word ptr [r14+1]
 call reserve_slot179
 movzx edi,word ptr [r14+3]
 call reserve_slot179
 movzx edi,word ptr [r14+5]
 call reserve_slot179
 movzx eax,byte ptr [r14]
 call r214_has_third_value
 test eax,eax
 jz .L214_no_third_reserve
 mov edi,[r14+7]
 call reserve_slot179
.L214_no_third_reserve:
 cmp byte ptr [r14],103
 je .L218_reserve_sys
 cmp byte ptr [r14],5
 jne reserve_next179
 mov r11d,[r14+7]
 xor ecx,ecx
reserve_args179:
 cmp ecx,r11d
 jae reserve_next179
 movzx edi,word ptr [r14+5]
 add edi,ecx
 push rcx
 call reserve_slot179
 pop rcx
 inc ecx
 jmp reserve_args179
/* SYS first ID includes number; count is b+1. */
.L218_reserve_sys:
 movzx r11d,word ptr [r14+5]
 inc r11d
 xor ecx,ecx
.L218_reserve_sys_loop:
 cmp ecx,r11d
 jae reserve_next179
 movzx edi,word ptr [r14+3]
 add edi,ecx
 push rcx
 call reserve_slot179
 pop rcx
 inc ecx
 jmp .L218_reserve_sys_loop
reserve_next179:
 inc r8d
 jmp reserve_records179
reserve_done179:
 /* Native R194 lifetime-based stack slot coloring: reuse frame locations
  * only after source-order intervals have been closed over all native
  * Machine backedges to conservatively model loop-carried liveness.
  * This deliberately allocates frame slots, NOT general-purpose registers. */
 call r194_color_stack
 call r195_choose_gprs
 /* R199: only straight-line/branching scalar-only leaf functions may use
  * caller-clobbered R10/R11 as additional non-spilled GPR locations. */
 call r199_analyze_leaf
 call r196_choose_gprs
 call r205_capture_debug_formals
 call dbg206_capture_frame
 call r203_analyze
 /* R205: plan ABI-classified integer/XMM/stack parameters. */
 mov edx,ebx
 call r205_plan_abi
 lea rsi,[rip+first_rec]
 mov r8d,[rsi+rbx*4]
 /* Raw IR has already passed full independent definite-assignment checks. */
 mov rax,r15
 lea rdx,[rip+outbuf]
 sub rax,rdx
 lea rsi,[rip+fn_codeoff]
 mov [rsi+rbx*4],eax
 /* push rbp; mov rbp,rsp; sub rsp, round_even(actual slots)*8 */
 BYTE 0x55
 BYTE 0x48; BYTE 0x89; BYTE 0xe5
 mov eax,[rip+r195_frame_slots]
 /* Only RBX/R14/R15 consume callee-save stack locations. R10/R11 are
  * caller-clobbered and exclusively assigned in proven syscall-free leaves. */
 mov ecx,[rip+r195_count]
 cmp ecx,3
 jbe .L199_saved_count
 mov ecx,3
.L199_saved_count:
 /* Private feature word follows spills and saved callee-saved registers. */
 mov edx,eax
 add edx,ecx
 inc edx
 shl edx,3
 mov [rip+r203_flag_offset],edx
 add eax,ecx
 inc eax
 /* No R203 per-invocation CPU flag spill is required in R204. */
 and eax,-2
 shl eax,3
 /* R222: if the frame can jump past the stack guard, probe each 4 KiB
  * page before allocating the next one. Emit baseline x86-64 only, with
  * a idempotent OR [rsp],0 that preserves incoming SysV argument registers.
  * Smaller functions retain their original byte-for-byte prologue. */
 cmp eax,4096
 jb .L222_frame_small
 mov [rip+r222_frame_remaining],eax
.L222_probe_page:
 cmp dword ptr [rip+r222_frame_remaining],4096
 jb .L222_probe_remainder
 BYTE 0x48; BYTE 0x81; BYTE 0xec      /* sub rsp, 4096 */
 mov eax,4096
 DWORD_EAX
 BYTE 0x48; BYTE 0x83; BYTE 0x0c; BYTE 0x24; BYTE 0x00 /* or qword [rsp],0 */
 sub dword ptr [rip+r222_frame_remaining],4096
 jmp .L222_probe_page
.L222_probe_remainder:
 mov eax,[rip+r222_frame_remaining]
 test eax,eax
 je .L199_sub_done
.L222_frame_small:
 /* R199: signed imm8 stack reservation for final reservation <= 127. */
 cmp eax,127
 ja .L199_sub_wide
 BYTE 0x48; BYTE 0x83; BYTE 0xec
 BYTE al
 jmp .L199_sub_done
.L199_sub_wide:
 BYTE 0x48; BYTE 0x81; BYTE 0xec
 DWORD_EAX
.L199_sub_done:
 call r195_save_gprs
 /* Save all SysV scalar parameters into independent typed value slots.
  * Integer and SSE banks are allocated separately; stack positions are
  * in overflow-argument source order (not absolute parameter index). */
 xor r11d,r11d
save_formals:
 lea rsi,[rip+argcount]
 cmp r11d,[rsi+rbx*4]
 jae formals_done
 call r205_load_formal
formal_store:
 /* Native ABI and source locals use canonical narrow values. Normalize
  * every incoming scalar, including six register and ten stack arguments. */
 lea rsi,[rip+tagptr]
 mov rsi,[rsi+rbx*8]
 movzx edi,byte ptr [rsi+r11]
 call emit_normalize_tag188
 mov edi,r11d
 call emit_store_rax
 inc r11d
 jmp save_formals
formals_done:
 call r203_emit_init
 call r230_vec_scan
 call r230_unroll_scan
 lea rsi,[rip+first_rec]
 mov r8d,[rsi+rbx*4]
 lea rsi,[rip+end_rec]
 mov r9d,[rsi+rbx*4]
compile_rec:
 cmp r8d,r9d
 jae compile_fn_next
 mov rax,r15
 lea rdx,[rip+outbuf]
 sub rax,rdx
 lea rsi,[rip+rec_codeoff]
 mov [rsi+r8*4],eax
 cmp r8d,[rip+r230_vec_head]
 jne .L230_rec_scalar
 call r230_vec_emit
.L230_rec_scalar:
 lea rsi,[rip+o182_dead]
 cmp byte ptr [rsi+r8],0
 jne rec_next
 lea rax,[rip+outbuf+MAX_OUTPUT-256]
 cmp r15,rax
 ja fail_bad
 mov eax,r8d
 call rec_address
 mov r14,rax
 movzx r10d,byte ptr [r14]
 cmp r10d,1
 je gen_const
 cmp r10d,5
 je gen_call
 cmp r10d,6
 je gen_return
 cmp r10d,7
 je gen_jump
 cmp r10d,8
 je gen_branch
 cmp r10d,10
 je gen_align
 cmp r10d,25
 je gen_const
 cmp r10d,11
 je gen_copy
 cmp r10d,61
 je gen_sqrtbits
 cmp r10d,38
 je gen_putc
 cmp r10d,42
 je gen_puts
 cmp r10d,43
 je gen_getc188
 cmp r10d,52
 je gen_buf_new189
 cmp r10d,53
 je gen_buf_get189
 cmp r10d,54
 je gen_buf_set189
 cmp r10d,60
 je gen_buflen190
 cmp r10d,62
 je gen_bufread190
 cmp r10d,63
 je gen_bufwrite190
 cmp r10d,64
 je gen_buffill190
 cmp r10d,65
 je gen_bufcopy190
 cmp r10d,66
 je gen_bufslice191
 cmp r10d,67
 je gen_buf_new193
 cmp r10d,68
 je gen_buflen193
 cmp r10d,69
 je gen_bufget193
 cmp r10d,70
 je gen_bufset193
 cmp r10d,71
 je gen_bufslice193
 cmp r10d,72
 je gen_buffill193
 cmp r10d,73
 je gen_bufcopy193
 cmp r10d,74
 je gen_bufread193
 cmp r10d,75
 je gen_bufwrite193
 cmp r10d,76
 je gen_float64i64_201
 cmp r10d,77
 je gen_trunci64_201
 cmp r10d,78
 je gen_float64u64_202
 cmp r10d,79
 je gen_truncu64_202
 cmp r10d,80
 je gen203_popcnt
 cmp r10d,81
 je gen203_popcnt
 cmp r10d,82
 je gen203_ctz
 cmp r10d,83
 je gen203_ctz
 cmp r10d,84
 jb .L207_codegen_old
 cmp r10d,87
 jbe gen207_classify
.L207_codegen_old:
 cmp r10d,88
 je gen207_abs
 cmp r10d,89
 je gen207_copysign
 cmp r10d,90
 je gen208_step
 cmp r10d,91
 je gen208_step
 cmp r10d,92
 je gen208_totalorder
 cmp r10d,93
 je gen208_classify
 cmp r10d,94
 je gen208_classify
 cmp r10d,95
 je gen208_classify
 cmp r10d,96
 je gen208_clz
 cmp r10d,97
 je gen208_clz
 cmp r10d,98
 je gen208_fpgetround
 cmp r10d,99
 je gen208_fpsetround
 cmp r10d,100
 je gen208_fpflags
 cmp r10d,101
 je gen208_fpclearflags
 cmp r10d,102
 je gen_bufrelease213
 cmp r10d,103
 je gen218_linux_syscall
 cmp r10d,104
 je gen219_readfd64
 cmp r10d,105
 je gen219_writefd64
 cmp r10d,55
 je gen_f64_cast189
 cmp r10d,56
 je gen_f64_from_i32_189
 cmp r10d,57
 je gen_f64_cmp189
 cmp r10d,58
 je gen_f64_cmp189
 cmp r10d,59
 je gen_f64_cmp189

 /* R187 local register reuse. The previous emitted instruction already
  * leaves its destination in RAX; skip the frame reload only when this is
  * the straight-line successor and is not a possible branch target. */
 call emit_load_a_peep
 call r230_emit_shift
 jc gen_store
 movzx edi,word ptr [r14+5]
 call emit_load_rcx
 cmp r10d,2
 je gen_add
 cmp r10d,3
 je gen_sub
 cmp r10d,4
 je gen_mul
 cmp r10d,15
 je gen_add32
 cmp r10d,16
 je gen_sub32
 cmp r10d,9
 je gen_eq64
 cmp r10d,14
 je gen_eq32
 cmp r10d,12
 je gen_slt32
 cmp r10d,24
 je gen_slt64
 cmp r10d,33
 je gen_ult64
 cmp r10d,37
 je gen_ult32
 cmp r10d,39
 je gen_udiv32
 cmp r10d,40
 je gen_urem32
 cmp r10d,41
 je gen_shr32
 cmp r10d,19
 je gen_and32
 cmp r10d,20
 je gen_xor32
 cmp r10d,21
 je gen_or32
 cmp r10d,26
 je gen_and64
 cmp r10d,27
 je gen_xor64
 cmp r10d,28
 je gen_or64
 cmp r10d,22
 je gen_shl32
 cmp r10d,23
 je gen_sar32
 cmp r10d,29
 je gen_shl64
 cmp r10d,30
 je gen_sar64
 cmp r10d,34
 je gen_shr64
 cmp r10d,36
 je gen_urem64
 cmp r10d,31
 je gen_sdiv64
 cmp r10d,32
 je gen_srem64
 cmp r10d,35
 je gen_udiv64
 cmp r10d,17
 je gen_sdiv32
 cmp r10d,18
 je gen_srem32
 cmp r10d,48
 je gen_rotl32
 cmp r10d,49
 je gen_rotr32
 cmp r10d,50
 je gen_rotl64
 cmp r10d,51
 je gen_rotr64
 cmp r10d,44
 jb fail_bad
 cmp r10d,47
 jbe gen_floatbits
 jmp fail_bad


 /* Encoding helpers preserve compile-time rbx/r8/r9/r10/r11/r14. */
gen_const:
 call r230_skip_shift_const
 jc rec_next
 /* R198: baseline x86-64 constant encoding. All-zero values use XOR,
  * small nonnegative i64 constants use 32-bit MOV with zero extension,
  * and negative i64 immediates retain sign extension. No ISA dispatch. */
 cmp dword ptr [r14+7],0
 je gen_const_zero198
 cmp r10d,25
 je gen_const_upper
 call get_dest_tag179
 cmp eax,1
 je gen_const32
 cmp eax,4
 je gen_const32
 cmp dword ptr [r14+7],0
 jl gen_const_signext198
 BYTE 0xb8
 mov eax,[r14+7]
 DWORD_EAX
 jmp gen_store
gen_const_signext198:
 BYTE 0x48; BYTE 0xc7; BYTE 0xc0
 mov eax,[r14+7]
 DWORD_EAX
 jmp gen_store
gen_const32:
 BYTE 0xb8
 mov eax,[r14+7]
 DWORD_EAX
 jmp gen_store
gen_const_upper:
 BYTE 0x48; BYTE 0xb8
 mov eax,0
 DWORD_EAX
 mov eax,[r14+7]
 DWORD_EAX
 jmp gen_store
gen_const_zero198:
 /* x86-64 XOR r32,r32 zeroes the entire 64-bit GPR. */
 BYTE 0x31; BYTE 0xc0
 jmp gen_store

/* R187 opcode 38: putc(i32) -> i32, exactly one Linux write(1,&byte,1).
 * Uses only baseline x86-64 syscalls. Value is kept in a private 16-byte
 * temporary on the stack; rcx/r11 are already call-clobbered by the ABI.
 * Return is the raw kernel syscall result (1 on successful byte write).
 * Never eliminate or hoist this operation: it has observable I/O. */
gen_putc:
 movzx edi,word ptr [r14+3]
 call emit_load_rax
 /* Strict byte range: reject negative and >255 rather than truncate. */
 BYTE 0x3d                             /* cmp eax,255 */
 mov eax,255
 DWORD_EAX
 BYTE 0x0f; BYTE 0x87                  /* ja trap101 */
 mov eax,-1
 call record_fixup
 BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 0x10   /* sub rsp,16 */
 BYTE 0x88; BYTE 0x04; BYTE 0x24              /* mov [rsp],al */
 BYTE 0xbf; BYTE 1; BYTE 0; BYTE 0; BYTE 0   /* mov edi,1 */
 BYTE 0x48; BYTE 0x89; BYTE 0xe6              /* mov rsi,rsp */
 BYTE 0xba; BYTE 1; BYTE 0; BYTE 0; BYTE 0   /* mov edx,1 */
 BYTE 0xb8; BYTE 1; BYTE 0; BYTE 0; BYTE 0   /* mov eax,1 */
 BYTE 0x0f; BYTE 0x05                         /* syscall */
 BYTE 0x83; BYTE 0xf8; BYTE 0xfc              /* cmp eax,-EINTR */
 BYTE 0x74; BYTE 0xf4                         /* je -12: retry syscall */
 BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 0x10   /* add rsp,16 */
 jmp gen_store

/* Opcode42: one syscall for an immutable static literal. The RIP-relative
 * relocation is patched after all executable code and the byte pool exist. */
gen_puts:
 BYTE 0x48; BYTE 0x8d; BYTE 0x35          /* lea rsi,[rip+rel32] */
 mov eax,[r14+7]
 or eax,0x40000000
 call record_fixup
 BYTE 0xbf; BYTE 1; BYTE 0; BYTE 0; BYTE 0 /* fd stdout */
 BYTE 0xba
 movzx eax,word ptr [r14+3]           /* length */
 DWORD_EAX
 BYTE 0xb8; BYTE 1; BYTE 0; BYTE 0; BYTE 0 /* sys_write */
 BYTE 0x0f; BYTE 0x05
 BYTE 0x83; BYTE 0xf8; BYTE 0xfc           /* -EINTR, no completed write */
 BYTE 0x74; BYTE 0xf4                      /* je -12: restart only EINTR */
 jmp gen_store

/* R188 GETC: Linux read(0, &byte, 1) through a 16-byte stack temporary.
 * Returns 0..255, -1 at EOF, or -errno on kernel errors. Syscall-clobbered
 * registers are excluded from Kru's stack-frame value representation. */
gen_getc188:
 BYTE 0x48; BYTE 0x83; BYTE 0xec; BYTE 0x10  /* sub rsp,16 */
 BYTE 0x31; BYTE 0xc0                       /* xor eax,eax (read) */
 BYTE 0x31; BYTE 0xff                       /* xor edi,edi (stdin) */
 BYTE 0x48; BYTE 0x89; BYTE 0xe6            /* mov rsi,rsp */
 BYTE 0xba; BYTE 1; BYTE 0; BYTE 0; BYTE 0  /* mov edx,1 */
 BYTE 0x0f; BYTE 0x05                       /* syscall */
 BYTE 0x83; BYTE 0xf8; BYTE 0xfc           /* cmp eax,-EINTR */
 BYTE 0x74; BYTE 0xed                      /* je -19: reload read arguments */
 BYTE 0x83; BYTE 0xf8; BYTE 1               /* cmp eax,1 */
 BYTE 0x75; BYTE 6                          /* jne fallback */
 BYTE 0x0f; BYTE 0xb6; BYTE 0x04; BYTE 0x24 /* movzx eax,byte [rsp] */
 BYTE 0xeb; BYTE 9                          /* jmp restore */
 BYTE 0x85; BYTE 0xc0                       /* test eax,eax */
 BYTE 0x75; BYTE 5                          /* jne restore */
 BYTE 0xb8; BYTE 0xff; BYTE 0xff; BYTE 0xff; BYTE 0xff /* EOF=-1 */
 BYTE 0x48; BYTE 0x83; BYTE 0xc4; BYTE 0x10 /* add rsp,16 */
 jmp gen_store

gen_align:
 /* mov rax,rsp; and eax,15 */
 BYTE 0x48; BYTE 0x89; BYTE 0xe0
 BYTE 0x83; BYTE 0xe0; BYTE 15
 jmp gen_store
gen_copy:
 call emit_load_a_peep
 call get_dest_tag179
 cmp eax,1
 je gen_copy32
 cmp eax,4
 je gen_copy32
 /* An identity MOVE to a GPR already containing the same virtual value
  * still leaves RAX current for the next-record peephole. Avoid storing
  * the value back into the identical physical register. */
 movzx edi,word ptr [r14+1]
 lea rsi,[rip+r196_value_reg]
 movzx ecx,byte ptr [rsi+rdi]
 test ecx,ecx
 jz gen_store
 movzx edi,word ptr [r14+3]
 movzx eax,byte ptr [rsi+rdi]
 cmp ecx,eax
 jne gen_store
 jmp rec_next
 jmp gen_store
gen_copy32:
 BYTE 0x89; BYTE 0xc0   /* mov eax,eax clears high half */
 jmp gen_store
gen_add:
 call get_dest_tag179
 cmp eax,1
 je gen_add32
 cmp eax,4
 je gen_add32
 BYTE 0x48; BYTE 0x01; BYTE 0xc8
 jmp gen_store
gen_sub:
 call get_dest_tag179
 cmp eax,1
 je gen_sub32
 cmp eax,4
 je gen_sub32
 BYTE 0x48; BYTE 0x29; BYTE 0xc8
 jmp gen_store
gen_mul:
 call get_dest_tag179
 cmp eax,1
 je gen_mul32
 cmp eax,4
 je gen_mul32
 BYTE 0x48; BYTE 0x0f; BYTE 0xaf; BYTE 0xc1
 jmp gen_store
gen_mul32:
 BYTE 0x0f; BYTE 0xaf; BYTE 0xc1
 jmp gen_store
gen_add32:
 BYTE 0x01; BYTE 0xc8
 jmp gen_store
gen_sub32:
 BYTE 0x29; BYTE 0xc8
 jmp gen_store
gen_eq64:
 BYTE 0x48
 jmp gen_eq_common
gen_eq32:
gen_eq_common:
 BYTE 0x39; BYTE 0xc8
 BYTE 0x0f; BYTE 0x94; BYTE 0xc0
 BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
 jmp gen_store
gen_slt64:
 BYTE 0x48
 jmp gen_slt_common
gen_slt32:
gen_slt_common:
 BYTE 0x39; BYTE 0xc8
 BYTE 0x0f; BYTE 0x9c; BYTE 0xc0
 BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
 jmp gen_store
gen_ult64:
 BYTE 0x48; BYTE 0x39; BYTE 0xc8
 BYTE 0x0f; BYTE 0x92; BYTE 0xc0
 BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
 jmp gen_store
/* Opcode 37: unsigned u32 less-than; setb uses unsigned CF. */
gen_ult32:
 BYTE 0x39; BYTE 0xc8
 BYTE 0x0f; BYTE 0x92; BYTE 0xc0
 BYTE 0x0f; BYTE 0xb6; BYTE 0xc0
 jmp gen_store
gen_and32:
 BYTE 0x21; BYTE 0xc8
 jmp gen_store
gen_xor32:
 BYTE 0x31; BYTE 0xc8
 jmp gen_store
gen_or32:
 BYTE 0x09; BYTE 0xc8
 jmp gen_store
gen_and64:
 BYTE 0x48; BYTE 0x21; BYTE 0xc8
 jmp gen_store
gen_xor64:
 BYTE 0x48; BYTE 0x31; BYTE 0xc8
 jmp gen_store
gen_or64:
 BYTE 0x48; BYTE 0x09; BYTE 0xc8
 jmp gen_store
/* Unsigned u32 remainder/quotient are 32-bit zero-extended operations. */
gen_udiv32:
 mov edi,39
 call r200_emit_pow2
 jc gen_store
 call emit_divisor_check
 BYTE 0x31; BYTE 0xd2     /* xor edx,edx */
 BYTE 0xf7; BYTE 0xf1     /* div ecx */
 jmp gen_store
gen_urem32:
 mov edi,40
 call r200_emit_pow2
 jc gen_store
 call emit_divisor_check
 BYTE 0x31; BYTE 0xd2
 BYTE 0xf7; BYTE 0xf1
 BYTE 0x89; BYTE 0xd0     /* mov eax,edx */
 jmp gen_store
gen_shr32:
 call gen_shift_width188
 call gen_shift_check
 BYTE 0xd3; BYTE 0xe8     /* shr eax,cl */
 jmp gen_store
gen_shl32:
 call gen_shift_width188
 call gen_shift_check
 BYTE 0xd3; BYTE 0xe0
 jmp gen_store
gen_sar32:
 call gen_shift_width188
 call gen_shift_check
 BYTE 0xd3; BYTE 0xf8
 jmp gen_store
gen_shl64:
 mov edi,64
 call gen_shift_check
 BYTE 0x48; BYTE 0xd3; BYTE 0xe0
 jmp gen_store
gen_sar64:
 mov edi,64
 call gen_shift_check
 BYTE 0x48; BYTE 0xd3; BYTE 0xf8
 jmp gen_store
gen_shr64:
 mov edi,64
 call gen_shift_check
 BYTE 0x48; BYTE 0xd3; BYTE 0xe8
 jmp gen_store
/* Checked signed/unsigned divide and remainder. The panic stub exits 101. */
gen_sdiv32:
 call emit_divisor_check
 call gen_narrow_div_overflow188
 BYTE 0x3d; BYTE 0; BYTE 0; BYTE 0; BYTE 0x80
 BYTE 0x75; BYTE 9              /* jne over comparison + jae */
 BYTE 0x83; BYTE 0xf9; BYTE 0xff
 BYTE 0x0f; BYTE 0x84
 mov eax,-1
 call record_fixup
 BYTE 0x99; BYTE 0xf7; BYTE 0xf9
 jmp gen_store
gen_srem32:
 call emit_divisor_check
 call gen_narrow_div_overflow188
 BYTE 0x3d; BYTE 0; BYTE 0; BYTE 0; BYTE 0x80
 BYTE 0x75; BYTE 9
 BYTE 0x83; BYTE 0xf9; BYTE 0xff
 BYTE 0x0f; BYTE 0x84
 mov eax,-1
 call record_fixup
 BYTE 0x99; BYTE 0xf7; BYTE 0xf9
 BYTE 0x89; BYTE 0xd0
 jmp gen_store
gen_sdiv64:
 call emit_divisor_check
 BYTE 0x48; BYTE 0xba
 mov eax,0
 DWORD_EAX
 mov eax,0x80000000
 DWORD_EAX
 BYTE 0x48; BYTE 0x39; BYTE 0xd0
 BYTE 0x75; BYTE 10
 BYTE 0x48; BYTE 0x83; BYTE 0xf9; BYTE 0xff
 BYTE 0x0f; BYTE 0x84
 mov eax,-1
 call record_fixup
 BYTE 0x48; BYTE 0x99
 BYTE 0x48; BYTE 0xf7; BYTE 0xf9
 jmp gen_store
gen_srem64:
 call emit_divisor_check
 BYTE 0x48; BYTE 0xba
 mov eax,0
 DWORD_EAX
 mov eax,0x80000000
 DWORD_EAX
 BYTE 0x48; BYTE 0x39; BYTE 0xd0
 BYTE 0x75; BYTE 10
 BYTE 0x48; BYTE 0x83; BYTE 0xf9; BYTE 0xff
 BYTE 0x0f; BYTE 0x84
 mov eax,-1
 call record_fixup
 BYTE 0x48; BYTE 0x99
 BYTE 0x48; BYTE 0xf7; BYTE 0xf9
 BYTE 0x48; BYTE 0x89; BYTE 0xd0
 jmp gen_store
gen_udiv64:
 mov edi,35
 call r200_emit_pow2
 jc gen_store
 mov eax,64
 call emit_divisor_check
 BYTE 0x31; BYTE 0xd2   /* xor edx,edx */
 BYTE 0x48; BYTE 0xf7; BYTE 0xf1
 jmp gen_store
gen_urem64:
 mov edi,36
 call r200_emit_pow2
 jc gen_store
 mov eax,64
 call emit_divisor_check
 BYTE 0x31; BYTE 0xd2
 BYTE 0x48; BYTE 0xf7; BYTE 0xf1
 BYTE 0x48; BYTE 0x89; BYTE 0xd0
 jmp gen_store
/* Retain entire carry before checking shift count. */
emit_divisor_check:
 BYTE 0x48; BYTE 0x85; BYTE 0xc9 /* test rcx,rcx */
 BYTE 0x0f; BYTE 0x84
 mov eax,-1
 call record_fixup
 ret

/* Signed narrow division must also trap on MIN / -1. The host x86 idiv
 * width is 32 bits, so without this guard the narrow overflow would be
 * silently truncated by the result normalizer. */
gen_narrow_div_overflow188:
 call get_dest_tag179
 cmp eax,7
 je .div_i8
 cmp eax,8
 je .div_i16
 ret
.div_i8:
 mov edx,-128
 jmp .div_check
.div_i16:
 mov edx,-32768
.div_check:
 BYTE 0x3d                            /* cmp eax,min_signed_width */
 mov eax,edx
 DWORD_EAX
 BYTE 0x75; BYTE 9                   /* jne after cmp/je */
 BYTE 0x83; BYTE 0xf9; BYTE 0xff      /* cmp ecx,-1 */
 BYTE 0x0f; BYTE 0x84
 mov eax,-1
 call record_fixup
 ret
/* Rotates wrap their count, unlike checked shifts. */
gen_rotl32:
 BYTE 0xd3; BYTE 0xc0
 jmp gen_store
gen_rotr32:
 BYTE 0xd3; BYTE 0xc8
 jmp gen_store
gen_rotl64:
 BYTE 0x48; BYTE 0xd3; BYTE 0xc0
 jmp gen_store
gen_rotr64:
 BYTE 0x48; BYTE 0xd3; BYTE 0xc8
 jmp gen_store
/* SSE2 arithmetic on binary64 opaque u64 carriers, not source-level f64. */
gen_floatbits:
 call r218_emit_xmm0_from_rax       /* retain XMM0 across consecutive math */
 BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc9 /* movq xmm1,rcx */
 BYTE 0xf2; BYTE 0x0f
 cmp r10d,44
 jne 1f
 BYTE 0x58
 jmp 4f
1: cmp r10d,45
 jne 2f
 BYTE 0x5c
 jmp 4f
2: cmp r10d,46
 jne 3f
 BYTE 0x59
 jmp 4f
3: BYTE 0x5e
4: BYTE 0xc1
 BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0 /* movq rax,xmm0 */
 jmp gen_store
gen_sqrtbits:
 call emit_load_a_peep
 call r218_emit_xmm0_from_rax
 BYTE 0xf2; BYTE 0x0f; BYTE 0x51; BYTE 0xc0
 BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0
 jmp gen_store

gen_store:
 /* Always canonicalize narrow results, including mutable redefinitions.
  * This makes the typed Machine boundary deterministic independently of
  * whether an operation was folded or emitted as a runtime instruction. */
 call get_dest_tag179
 mov edi,eax
 call emit_normalize_tag188
 movzx edi,word ptr [r14+1]
 call emit_store_rax
 jmp rec_next

/* Compile-time helper: emit zero- or sign-extension of the runtime RAX.
 * Distinct type tags: u8=5, u16=6, i8=7, i16=8. Other tags are untouched.
 * All encodings are baseline x86-64; there are no AVX/CPU feature gates. */
emit_normalize_tag188:
 cmp edi,5
 je .u8
 cmp edi,6
 je .u16
 cmp edi,7
 je .i8
 cmp edi,8
 je .i16
 ret
.u8:
 BYTE 0x0f; BYTE 0xb6; BYTE 0xc0   /* movzx eax,al */
 ret
.u16:
 BYTE 0x0f; BYTE 0xb7; BYTE 0xc0   /* movzx eax,ax */
 ret
.i8:
 BYTE 0x48; BYTE 0x0f; BYTE 0xbe; BYTE 0xc0 /* movsx rax,al */
 ret
.i16:
 BYTE 0x48; BYTE 0x0f; BYTE 0xbf; BYTE 0xc0 /* movsx rax,ax */
 ret

gen_shift_width188:
 call get_dest_tag179
 mov edi,32
 cmp eax,5
 je .b8
 cmp eax,7
 je .b8
 cmp eax,6
 je .b16
 cmp eax,8
 je .b16
 ret
.b8: mov edi,8; ret
.b16: mov edi,16; ret

gen_return:
 movzx edi,word ptr [r14+1]
 call emit_load_rax
 /* A function returning f64 returns its value in XMM0 under SysV. */
 lea rsi,[rip+ret_tag]
 cmp byte ptr [rsi+rbx],10
 jne .L205_ret_nonfloat
 BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x6e; BYTE 0xc0
.L205_ret_nonfloat:
 call r195_restore_gprs
 BYTE 0xc9  /* leave */
 call dbg206_capture_leave
 BYTE 0xc3  /* ret */
 jmp rec_next
gen_jump:
 call r230_unroll_latch
 jc rec_next
 BYTE 0xe9
 call r230_vec_jump
 jmp rec_next
gen_branch:
 call r230_emit_compare_branch
 jc rec_next
 movzx edi,word ptr [r14+3]
 call emit_load_rax
 BYTE 0x48; BYTE 0x85; BYTE 0xc0
 BYTE 0x0f; BYTE 0x84
 mov eax,[r14+7]
 call record_fixup
 jmp rec_next
gen_call:
 /* SysV AMD64 typed scalar ABI: integer and f64 register banks allocate
  * independently, then overflow arguments occupy ABI stack slots in
  * source order. This supports up to 16 arguments with mixed classes. */
 movzx edx,word ptr [r14+3]
 call r205_plan_abi
 /* R209: direct call immediately returned by the current function can be
  * lowered to a tail jump if the callee fits wholly in ABI registers. */
 call r209_plan_tail
 mov eax,[rip+r205_stack_count]
 add eax,1
 and eax,-2
 shl eax,3
 mov [rip+call_stack_bytes],eax
 cmp dword ptr [rip+r209_tail_enabled],0
 je .L209_outgoing_stack
 /* Tail recursion uses the original caller-supplied overflow slots. */
 mov dword ptr [rip+call_stack_bytes],0
 jmp call_stack_ready
.L209_outgoing_stack:
 test eax,eax
 jz call_stack_ready
 /* At most 16 scalar arguments => no more than ten spilled GPRs.
  * Aligned stack reservation is <=80 bytes: always sign-extended imm8. */
 BYTE 0x48; BYTE 0x83; BYTE 0xec
 BYTE al
call_stack_ready:
 xor r11d,r11d
call_stack_args:
 cmp r11d,[r14+7]
 jae call_reg_args_begin
 lea rsi,[rip+r205_arg_kind]
 cmp byte ptr [rsi+r11],2
 jne call_stack_next
 movzx edi,word ptr [r14+5]
 add edi,r11d
 call emit_load_rax
 /* All overflow slots fit a signed disp8. A self-tail call writes
  * [rbp+16+slot*8], the incoming area for this same ABI signature;
  * an ordinary call instead writes its temporary [rsp+slot*8]. */
 cmp dword ptr [rip+r209_tail_enabled],0
 je .L209_ordinary_stack_store
 BYTE 0x48; BYTE 0x89; BYTE 0x45 /* mov [rbp+disp8],rax */
 lea rsi,[rip+r205_arg_pos]
 movzx eax,byte ptr [rsi+r11]
 shl eax,3
 add eax,16
 BYTE al
 jmp call_stack_next
.L209_ordinary_stack_store:
 BYTE 0x48; BYTE 0x89; BYTE 0x44; BYTE 0x24
 lea rsi,[rip+r205_arg_pos]
 movzx eax,byte ptr [rsi+r11]
 shl eax,3
 BYTE al
call_stack_next:
 inc r11d
 jmp call_stack_args
call_reg_args_begin:
 xor r11d,r11d
call_reg_args:
 cmp r11d,[r14+7]
 jae call_emit
 lea rsi,[rip+r205_arg_kind]
 movzx ecx,byte ptr [rsi+r11]
 cmp ecx,2
 je call_reg_next
 movzx edi,word ptr [r14+5]
 add edi,r11d
 call emit_load_rax
 lea rsi,[rip+r205_arg_pos]
 movzx ecx,byte ptr [rsi+r11]
 lea rsi,[rip+r205_arg_kind]
 cmp byte ptr [rsi+r11],1
 jne call_int_reg205
 mov eax,ecx
 call r205_emit_rax_to_xmm
 jmp call_reg_next
call_int_reg205:
 call r205_emit_int_arg
call_reg_next:
 inc r11d
 jmp call_reg_args
call_emit:
 cmp dword ptr [rip+r209_tail_enabled],0
 je .L209_non_tail_call
 /* The outgoing SysV integer/XMM registers are now fully populated. Restore
  * the enclosing frame and preserved registers before jumping. The original
  * caller return address remains at [rsp], so the callee returns directly. */
 call r195_restore_gprs
 BYTE 0xc9                    /* leave */
 BYTE 0xe9                    /* jmp rel32 callee */
 movzx eax,word ptr [r14+3]
 or eax,0x80000000
 call record_fixup
 /* The successor RET has no fallthrough from this JMP. Avoid emitting an
  * unreachable epilogue only if the verified CFG has no incoming branch to
  * that RET. The existing raw record/target format stays unchanged. */
 lea eax,[r8+1]
 lea rsi,[rip+r209_target_bits]
 bt qword ptr [rsi],rax
 jc rec_next
 inc r8d
 jmp rec_next
.L209_non_tail_call:
 BYTE 0xe8
 movzx eax,word ptr [r14+3]
 or eax,0x80000000     /* function-index relocation */
 call record_fixup
 mov eax,[rip+call_stack_bytes]
 test eax,eax
 jz call_restore_done
 BYTE 0x48; BYTE 0x83; BYTE 0xc4
 BYTE al
call_restore_done:
 /* Return XMM0 to the internal 64-bit value carrier for IR consumers. */
 movzx edx,word ptr [r14+3]
 lea rsi,[rip+ret_tag]
 cmp byte ptr [rsi+rdx],10
 jne .L205_call_nonfloat
 BYTE 0x66; BYTE 0x48; BYTE 0x0f; BYTE 0x7e; BYTE 0xc0
.L205_call_nonfloat:
 jmp gen_store
rec_next:
 inc r8d
 jmp compile_rec
compile_fn_next:
 inc ebx
 jmp compile_fn

/* Incoming eax is encoded absolute record index or function highbit marker.
 * Output slot r15 is current rel32 address. */
record_fixup:
 mov edx,[rip+fix_count]
 cmp edx,65535
 jae fail_bad
 lea rcx,[rip+fix_ptr]
 mov [rcx+rdx*8],r15
 lea rcx,[rip+fix_target]
 mov [rcx+rdx*4],eax
 inc edx
 mov [rip+fix_count],edx
 mov dword ptr [r15],0
 add r15,4
 ret
/* check rcx>=width trap with unsigned compare; preserves rax result. */
gen_shift_check:
 BYTE 0x48; BYTE 0x83; BYTE 0xf9
 mov eax,edi
 BYTE al /* checked shift-width immediate, 32 or 64 */
 BYTE 0x0f; BYTE 0x83 /* JAE rel32 -> trap101; never silently mask count */
 mov eax,-1
 call record_fixup
 ret

patch_all:
 /* Put immutable text after all code, within RX PT_LOAD and before
  * relocation resolution. The final ELF size includes this pool. */
 mov rax,r15
 lea rdx,[rip+outbuf]
 sub rax,rdx
 mov [rip+string_codeoff],eax
 mov ecx,[rip+string_size]
 test ecx,ecx
 jz .L187_no_string_copy
 lea rax,[rip+outbuf+MAX_OUTPUT]
 lea rdx,[r15+rcx]
 cmp rdx,rax
 ja fail_bad
 mov rdi,r15
 mov rsi,[rip+stringbase]
 rep movsb
 mov r15,rdi
.L187_no_string_copy:
 call r204_layout_cache /* optional isolated RW CPU-feature page */
 /* Fix root call and all forward/backward control-flow/call displacements. */
 mov rax,[rip+root_call_patch]
 mov edx,[rip+fn_codeoff]
 lea rcx,[rip+outbuf]
 add rcx,rdx
 sub rcx,rax
 sub rcx,4
 mov [rax],ecx
 xor r8d,r8d
patch_loop:
 cmp r8d,[rip+fix_count]
 jae dbg202_dispatch
 lea rdx,[rip+fix_ptr]
 mov r10,[rdx+r8*8]
 lea rdx,[rip+fix_target]
 mov ecx,[rdx+r8*4]
 cmp ecx,-1
 je patch_trap
 cmp ecx,0x20000000
 je patch_cpu1_204
 cmp ecx,0x20000004
 je patch_cpu7_204
 test ecx,0x10000000
 jnz r230_patch_clone
 test ecx,0x80000000
 jnz patch_func
 test ecx,0x40000000
 jnz patch_string
 lea rdx,[rip+rec_codeoff]
 mov eax,[rdx+rcx*4]
 jmp patch_target
patch_cpu7_204:
 mov eax,[rip+r204_cache_offset]
 add eax,4
 jmp patch_target
patch_cpu1_204:
 mov eax,[rip+r204_cache_offset]
 jmp patch_target
patch_string:
 and ecx,0x3fffffff
 mov eax,[rip+string_codeoff]
 add eax,ecx
 jmp patch_target
patch_trap:
 mov eax,[rip+trap_offset]
 jmp patch_target
patch_func:
 and ecx,0x7fffffff
 lea rdx,[rip+fn_codeoff]
 mov eax,[rdx+rcx*4]
patch_target:
 lea rdx,[rip+outbuf]
 add rdx,rax
 sub rdx,r10
 sub rdx,4
 mov dword ptr [r10],edx
 inc r8d
 jmp patch_loop
/* Native typed Machine-IR interchange. The source frontend has already
 * produced its KRMAC178/KRMTYP78(+strings) serialization in inbuf. Raw
 * Machine inputs are copied exactly; both have passed typed shape and
 * must-definition checks. Reuse the same exclusive, fail-closed publisher. */
r222_emit_ir:
 cmp dword ptr [rip+r242_export],0
 jne r242_emit_ir32
 mov ecx,[rip+r222_input_bytes]
 cmp ecx,MAX_INPUT
 ja fail_bad
 lea rsi,[rip+inbuf]
 lea rdi,[rip+outbuf]
 rep movsb
 mov eax,[rip+r222_input_bytes]
 mov [rip+output_size],eax
 jmp r222_publish
r222_success:
 cmp dword ptr [rip+r280_emit_edges],0
 je .L280_no_manifest
 call r280_write_manifest
.L280_no_manifest:
 xor edi,edi
 mov eax,60
 syscall

dbg202_dispatch:
 cmp dword ptr [rip+dbg202_enabled],0
 je write_output
 call dbg202_emit
write_output:
 lea rax,[rip+outbuf]
 sub r15,rax
 cmp r15,MAX_OUTPUT
 ja r239_output_capacity
 mov [rip+output_size],r15d
 mov eax,r15d
 cmp dword ptr [rip+r204_feature],0
 jne .L204_program_text_size
 cmp dword ptr [rip+dbg202_enabled],0
 je .L202_pfilesz
 mov eax,[rip+dbg202_rx_end]
 jmp .L202_pfilesz
.L204_program_text_size:
 mov eax,[rip+r204_text_end]
.L202_pfilesz:
 mov dword ptr [rip+outbuf+64+32],eax
 mov dword ptr [rip+outbuf+64+40],eax
r222_publish:
.ifdef C294_TEST_STOP_COMMON
 mov eax,39
 syscall
 mov edi,eax
 mov esi,19
 mov eax,62
 syscall
.endif
 call r240_report_raw
 call r241_report_ssa
 /* File publication only after complete parsing and emission. */
 mov eax,257
 mov edi,-100
 mov rsi,[rip+outpath]
 mov edx,0x200c1    /* O_WRONLY|O_CREAT|O_EXCL|O_NOFOLLOW */
 /* R221: do not make a partially written ELF executable. The compiler
  * grants mode 0755 only after the final byte was successfully written. */
 mov r10d,0600
 syscall
 test eax,eax
 js fail_io
 mov [rip+outfd],eax
 mov dword ptr [rip+output_opened],1
 xor r8d,r8d
write_loop:
 cmp r8d,[rip+output_size]
 jae write_finished
 mov eax,1
 mov edi,[rip+outfd]
 lea rsi,[rip+outbuf]
 add rsi,r8
 mov edx,[rip+output_size]
 sub edx,r8d
 syscall
 test eax,eax
 jg .L206_write_ok
 cmp eax,-4              /* -EINTR: retry interrupted write */
 je write_loop
 jmp fail_io
.L206_write_ok:
 add r8d,eax
 jmp write_loop
write_finished:
 /* Honor the caller's process umask despite using mode 0600 for the
  * incomplete file. This compiler is single-threaded, so reading and
  * restoring umask cannot race with another compiler thread. */
 mov eax,95                     /* umask(0) returns old mask */
 xor edi,edi
 syscall
 mov r9d,eax                   /* saved old umask */
 mov edi,eax
 mov eax,95                     /* restore original umask */
 syscall
 /* ELF outputs receive 0755 & ~umask. Typed IR is DATA, not executable:
  * stage it nonexecutable and publish with 0644 & ~umask. */
 mov ecx,0755
 cmp dword ptr [rip+r222_mode],1
 je .L222_ir_data_mode
 cmp dword ptr [rip+r222_mode],3
 je .L222_ir_data_mode
 cmp dword ptr [rip+r222_mode],6
 je .L222_ir_data_mode
 cmp dword ptr [rip+r222_mode],11
 je .L222_ir_data_mode
 cmp dword ptr [rip+r222_mode],12
 je .L222_ir_data_mode
 cmp dword ptr [rip+r222_mode],13
 jne .L222_mode_ready
.L222_ir_data_mode:
 mov ecx,0644
.L222_mode_ready:
 mov eax,r9d
 not eax
 and eax,ecx
 mov esi,eax
 mov eax,91
 mov edi,[rip+outfd]
 syscall
 test eax,eax
 js fail_io
 /* Close exactly once; Linux close(EINTR) has already released the fd.
  * Retrying here could close another thread's reused descriptor. */
 mov eax,3
 mov edi,[rip+outfd]
 syscall
 test eax,eax
 js fail_io
 mov dword ptr [rip+output_opened],0
 cmp dword ptr [rip+r280_emit_edges],0
 je .L280_done_write
 call r280_write_manifest
.L280_done_write:
 xor edi,edi
 mov eax,60
 syscall

/* Source witness lookup is compile-time; emitted code has no metadata tables. */
get_dest_tag179:
 lea rsi,[rip+tagptr]
 mov rsi,[rsi+rbx*8]
 movzx eax,word ptr [r14+1]
 movzx eax,byte ptr [rsi+rax]
 ret

/* Version-stamped dense slots: constant-time access, no full table clear. */

reserve_slot179:
 lea rsi,[rip+slot_stamp]
 movzx eax,word ptr [rsi+rdi*2]
 cmp eax,[rip+map_version]
 je slot_existing179
 mov eax,[rip+map_version]
 mov word ptr [rsi+rdi*2],ax
 mov eax,[rip+slot_count]
 cmp eax,32768
 jae r228_capacity
 inc dword ptr [rip+slot_count]
 inc dword ptr [rip+r196_dense_count]
 lea rsi,[rip+slot_value]
 mov word ptr [rsi+rdi*2],ax
 lea rsi,[rip+r196_dense_index]
 mov word ptr [rsi+rdi*2],ax
 lea rsi,[rip+r196_value_reg]
 mov byte ptr [rsi+rdi],0
 lea rsi,[rip+r194_slot_ids]
 mov word ptr [rsi+rax*2],di
 lea rsi,[rip+r194_first]
 mov dword ptr [rsi+rax*4],0x7fffffff
 lea rsi,[rip+r194_last]
 mov dword ptr [rsi+rax*4],0
 ret
slot_existing179:
 lea rsi,[rip+slot_value]
 movzx eax,word ptr [rsi+rdi*2]
 ret

/* Zero-overhead straight-line peephole in the assembly-native wide emitter.
 * This is deliberately NOT a global allocation shortcut: it only reuses
 * runtime RAX when the immediately preceding non-dead IR record defines the
 * exact input, and no edge may enter at the current instruction. This avoids
 * liveness assumptions at joins, loop headers and call boundaries. */
emit_load_a_peep:
 movzx edi,word ptr [r14+3]
 lea rsi,[rip+first_rec]
 cmp r8d,[rsi+rbx*4]
 je .L187_peep_reload
 /* R218 correctness: o182_target is phase-overlaid with o182_dead.
  * Use the final surviving-branch bitmap, not the dead-record flags. */
 lea rsi,[rip+r209_target_bits]
 bt qword ptr [rsi],r8
 jc .L187_peep_reload
 mov eax,r8d
 dec eax
 lea rsi,[rip+o182_dead]
 cmp byte ptr [rsi+rax],0
 jne .L187_peep_reload
 call rec_address
 movzx ecx,byte ptr [rax]
 cmp ecx,6                         /* RET */
 je .L187_peep_reload
 cmp ecx,7                         /* JMP */
 je .L187_peep_reload
 cmp ecx,8                         /* BRZ */
 je .L187_peep_reload
 movzx eax,word ptr [rax+1]
 cmp eax,edi
 je .L187_peep_keep_rax
.L187_peep_reload:
 call emit_load_rax
.L187_peep_keep_rax:
 ret

/* emit register load/store via full-width signed disp32 frame addressing. */
emit_load_rax:
 call reserve_slot179
 lea rsi,[rip+r196_value_reg]
 movzx edx,byte ptr [rsi+rdi]
 cmp edx,1
 je .L195_rax_rbx
 cmp edx,2
 je .L195_rax_r14
 cmp edx,3
 je .L195_rax_r15
 cmp edx,4
 je .L199_rax_r10
 cmp edx,5
 je .L199_rax_r11
.L195_rax_frame:
 lea rsi,[rip+r195_frame_map]
 mov eax,[rsi+rax*4]
 inc eax
 shl eax,3
 neg eax
 cmp eax,-128
 jl .L199_rax_disp32
 BYTE 0x48; BYTE 0x8b; BYTE 0x45
 BYTE al
 ret
.L199_rax_disp32:
 BYTE 0x48; BYTE 0x8b; BYTE 0x85
 DWORD_EAX
 ret
.L195_rax_rbx:
 BYTE 0x48; BYTE 0x89; BYTE 0xd8      /* mov rax,rbx */
 ret
.L195_rax_r14:
 BYTE 0x4c; BYTE 0x89; BYTE 0xf0      /* mov rax,r14 */
 ret
.L195_rax_r15:
 BYTE 0x4c; BYTE 0x89; BYTE 0xf8      /* mov rax,r15 */
 ret
.L199_rax_r10:
 BYTE 0x4c; BYTE 0x89; BYTE 0xd0      /* mov rax,r10 */
 ret
.L199_rax_r11:
 BYTE 0x4c; BYTE 0x89; BYTE 0xd8      /* mov rax,r11 */
 ret
emit_load_rcx:
 call reserve_slot179
 lea rsi,[rip+r196_value_reg]
 movzx edx,byte ptr [rsi+rdi]
 cmp edx,1
 je .L195_rcx_rbx
 cmp edx,2
 je .L195_rcx_r14
 cmp edx,3
 je .L195_rcx_r15
 cmp edx,4
 je .L199_rcx_r10
 cmp edx,5
 je .L199_rcx_r11
.L195_rcx_frame:
 lea rsi,[rip+r195_frame_map]
 mov eax,[rsi+rax*4]
 inc eax
 shl eax,3
 neg eax
 cmp eax,-128
 jl .L199_rcx_disp32
 BYTE 0x48; BYTE 0x8b; BYTE 0x4d
 BYTE al
 ret
.L199_rcx_disp32:
 BYTE 0x48; BYTE 0x8b; BYTE 0x8d
 DWORD_EAX
 ret
.L195_rcx_rbx:
 BYTE 0x48; BYTE 0x89; BYTE 0xd9      /* mov rcx,rbx */
 ret
.L195_rcx_r14:
 BYTE 0x4c; BYTE 0x89; BYTE 0xf1      /* mov rcx,r14 */
 ret
.L195_rcx_r15:
 BYTE 0x4c; BYTE 0x89; BYTE 0xf9      /* mov rcx,r15 */
 ret
.L199_rcx_r10:
 BYTE 0x4c; BYTE 0x89; BYTE 0xd1      /* mov rcx,r10 */
 ret
.L199_rcx_r11:
 BYTE 0x4c; BYTE 0x89; BYTE 0xd9      /* mov rcx,r11 */
 ret
emit_store_rax:
 call reserve_slot179
 lea rsi,[rip+r196_value_reg]
 movzx edx,byte ptr [rsi+rdi]
 cmp edx,1
 je .L195_store_rbx
 cmp edx,2
 je .L195_store_r14
 cmp edx,3
 je .L195_store_r15
 cmp edx,4
 je .L199_store_r10
 cmp edx,5
 je .L199_store_r11
.L195_store_frame:
 lea rsi,[rip+r195_frame_map]
 mov eax,[rsi+rax*4]
 inc eax
 shl eax,3
 neg eax
 cmp eax,-128
 jl .L199_store_disp32
 BYTE 0x48; BYTE 0x89; BYTE 0x45
 BYTE al
 ret
.L199_store_disp32:
 BYTE 0x48; BYTE 0x89; BYTE 0x85
 DWORD_EAX
 ret
.L195_store_rbx:
 BYTE 0x48; BYTE 0x89; BYTE 0xc3      /* mov rbx,rax */
 ret
.L195_store_r14:
 BYTE 0x49; BYTE 0x89; BYTE 0xc6      /* mov r14,rax */
 ret
.L195_store_r15:
 BYTE 0x49; BYTE 0x89; BYTE 0xc7      /* mov r15,rax */
 ret
.L199_store_r10:
 BYTE 0x49; BYTE 0x89; BYTE 0xc2      /* mov r10,rax */
 ret
.L199_store_r11:
 BYTE 0x49; BYTE 0x89; BYTE 0xc3      /* mov r11,rax */
 ret
rec_address:
 /* eax is record index, r12 input; return rax */
 lea rax,[rax*2+rax]
 shl rax,2
 add eax,[rip+instbase]
 lea rax,[r12+rax]
 ret
/* R240 source snapshot block arena (Linux x86-64, syscalls only).
 * Each block: next:u64, used:u64, data:used bytes.
 * Source slices are immutable between compilation and fallback.
 * One allocation per <=1 MiB chunk; short sources use a single small map.
 * R8=source bytes, R12=inbuf; preserves all nonvolatile registers and r8.
 * Lifetime is the one-shot compiler process, reclaimed on exit. */
r240_snapshot_create:
 push rbx
 push r12
 push r13
 push r14
 push r15
 push r8
 mov r13,r12
 mov r14,r8
 xor r15,r15
 mov qword ptr [rip+r240_snapshot_first],0
 /* A one-page slab avoids an mmap syscall on ordinary tiny files.
  * Larger sources still use the linked, demand-provisioned mmap arena. */
 cmp r14,4096
 ja .L240_create_next
 lea rbx,[rip+r240_inline_block]
 mov [rip+r240_snapshot_first],rbx
 mov qword ptr [rbx],0
 mov [rbx+8],r14
 inc dword ptr [rip+r240_snapshot_blocks]
 lea rdi,[rbx+16]
 mov rsi,r13
 mov rcx,r14
 rep movsb
 jmp .L240_create_done
.L240_create_next:
 test r14,r14
 jz .L240_create_done
 mov r12,r14
 cmp r12,1048576
 jbe .L240_create_size
 mov r12,1048576
.L240_create_size:
 lea rsi,[r12+16]
 xor edi,edi
 mov edx,3                 /* PROT_READ | PROT_WRITE */
 mov r10d,0x22             /* MAP_PRIVATE | MAP_ANONYMOUS */
 mov r8,-1
 xor r9d,r9d
 mov eax,9                 /* mmap */
 syscall
 test rax,rax
 js .L240_create_fail
 mov rbx,rax
 inc dword ptr [rip+r240_snapshot_blocks]
 mov qword ptr [rbx],0
 mov qword ptr [rbx+8],r12
 test r15,r15
 jnz .L240_link_previous
 mov [rip+r240_snapshot_first],rbx
 jmp .L240_copy_block
.L240_link_previous:
 mov [r15],rbx
.L240_copy_block:
 mov r15,rbx
 lea rdi,[rbx+16]
 mov rsi,r13
 mov rcx,r12
 rep movsb
 add r13,r12
 sub r14,r12
 jmp .L240_create_next
.L240_create_done:
 pop r8
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
.L240_create_fail:
 /* No output has been opened. OS reclaims already mapped slabs. */
 jmp r239_snapshot_error

/* Restore exact input bytes from linked blocks for the legacy fallback.
 * RDI=destination; all block lengths were constructed from a checked
 * input bound. R8 is restored; the call site resets R12 to inbuf. */
r240_snapshot_restore:
 push r8
 mov r11,[rip+r240_snapshot_first]
.L240_restore_next:
 test r11,r11
 jz .L240_restore_done
 lea rsi,[r11+16]
 mov rcx,[r11+8]
 rep movsb
 mov r11,[r11]
 jmp .L240_restore_next
.L240_restore_done:
 pop r8
 ret

fail_usage:
 lea rsi,[rip+msg_usage]
 mov edx,msg_usage_end-msg_usage
 jmp fail_with_text
fail_bad:
 cmp dword ptr [rip+ws_source_active192],0
 jne ws_diag_source_error192
 lea rsi,[rip+msg_bad]
 mov edx,msg_bad_end-msg_bad
 jmp fail_with_text
r239_input_capacity:
 lea rsi,[rip+r239_input_msg]
 mov edx,r239_input_msg_end-r239_input_msg
 jmp fail_with_text
r239_locals_capacity:
 call r240_report_offender
 lea rsi,[rip+r239_locals_msg]
 mov edx,r239_locals_msg_end-r239_locals_msg
 jmp fail_with_text
r239_output_capacity:
 lea rsi,[rip+r239_output_msg]
 mov edx,r239_output_msg_end-r239_output_msg
 jmp fail_with_text
r239_string_capacity:
 call r240_report_offender
 lea rsi,[rip+r239_string_msg]
 mov edx,r239_string_msg_end-r239_string_msg
 jmp fail_with_text
r239_snapshot_error:
 lea rsi,[rip+r239_snapshot_msg]
 mov edx,r239_snapshot_msg_end-r239_snapshot_msg
 jmp fail_with_text
fail_io:
 cmp dword ptr [rip+output_opened],0
 je 1f
 mov eax,263              /* unlinkat only our exclusive output */
 mov edi,-100
 mov rsi,[rip+outpath]
 xor edx,edx
 syscall
1:
 lea rsi,[rip+msg_io]
 mov edx,msg_io_end-msg_io
fail_with_text:
 mov edi,2
 mov eax,1
 syscall
 mov edi,2
 mov eax,60
 syscall
 ud2
.section .rodata
msg_usage: .ascii "usage: kru-wide180 INPUT.krmach|INPUT.krhir|INPUT.kru OUTPUT [--baseline] [mode]\n"
msg_usage_end:
msg_bad: .ascii "kru-wide179: invalid or unsupported wide Machine program\n"
msg_bad_end:
msg_io: .ascii "kru-wide179: file I/O error\n"
msg_io_end:
r239_input_msg: .ascii "kru: configured input budget exhausted (increase input MiB with rebuild_r241.sh)\n"
r239_input_msg_end:
r239_snapshot_msg: .ascii "kru: could not map source retry workspace within process resources\n"
r239_snapshot_msg_end:
r239_string_msg: .ascii "kru: configured string pool budget exhausted (increase string bytes with rebuild_r241.sh)\n"
r239_string_msg_end:
r239_locals_msg: .ascii "kru: configured source local-variable budget exhausted (increase locals with rebuild_r241.sh)\n"
r239_locals_msg_end:
r239_output_msg: .ascii "kru: configured emitted-output budget exhausted (increase output MiB with rebuild_r241.sh)\n"
r239_output_msg_end:
.p2align 3
elf_header:
 .byte 0x7f,'E','L','F',2,1,1,0
 .zero 8
 .word 3                   /* ET_DYN (static PIE) */
 .word 62                  /* x86-64 */
 .long 1
 .quad 0x100               /* _start relative virtual address */
 .quad 64                  /* program headers */
 .quad 0                   /* no section table */
 .long 0
 .word 64
 .word 56
 .word 2                  /* PT_LOAD and PT_GNU_STACK */
 .word 0
 .word 0
 .word 0
 /* PT_LOAD: entire file RX, page-aligned. */
 .long 1
 .long 5
 .quad 0
 .quad 0
 .quad 0
 .quad 0                   /* patched p_filesz */
 .quad 0                   /* patched p_memsz */
 .quad 4096
 .long 0x6474e551        /* PT_GNU_STACK */
 .long 6                  /* readable+writable, never executable */
 .quad 0
 .quad 0
 .quad 0
 .quad 0
 .quad 0
 .quad 16
 .zero 256-(.-elf_header)
.section .bss
.p2align 4
inpath: .skip 8
outpath: .skip 8
infd: .skip 4
outfd: .skip 4
output_opened: .skip 4
input_size: .skip 4
stringbase: .skip 8
string_size: .skip 4
string_codeoff: .skip 4
output_size: .skip 4
r222_input_bytes: .skip 4
r249_source_ssa: .skip 4
r274_pair_ssa: .skip 4
r277_dce: .skip 4
r280_emit_edges: .skip 4
r228_default: .skip 4
r230_scalar: .skip 4
r234_aggressive: .skip 4
r234_no_unroll: .skip 4
r234_no_vector: .skip 4
.p2align 3
r228_retry_stack: .skip 8
r240_snapshot_first: .skip 8
r240_snapshot_blocks: .skip 4
r240_report_flag: .skip 4
r240_report_source_done: .skip 4
r240_top_table: .skip 5*8
.p2align 4
r240_inline_block: .skip 4096+16
r239_probe_byte: .skip 1
r222_mode: .skip 4             /* 0 ELF, 1 IR, 2 check, 3 SSA export, 4 SSA-verified ELF */
r222_frame_remaining: .skip 4  /* compile-time stack-clash guard budget */
nf: .skip 4
nr: .skip 4
instbase: .skip 4
nextrec: .skip 4
fix_count: .skip 4
call_stack_bytes: .skip 4
map_version: .skip 4
slot_count: .skip 4
r195_count: .skip 4
r195_selected: .skip 12
r195_scores: .skip 32768*4
r195_delta: .skip 262148
r195_weight: .skip 4
r195_hot_depth: .skip 4
r195_frame_slots: .skip 4
r195_frame_map: .skip 32768*4
r194_intervals_valid: .skip 4
r196_dense_count: .skip 4
r196_dense_index: .skip 131072
r196_value_reg: .skip 65536
r196_scores: .skip 32768*4
/* R212 all-candidate allocator, bounded by 32768 tracked values. */
r212_heap_count: .skip 4
r212_stall: .skip 4
r212_heap_nodes: .skip 32768*4
r212_busy: .skip 5*4096
slot_stamp: .skip 131072
slot_value: .skip 131072
r194_slot_ids: .skip 32768*2
r194_first: .skip 32768*4
r194_last: .skip 32768*4
r194_phys_end: .skip 32768*4
r194_phys_count: .skip 4
r194_loop_count: .skip 4
r194_loop_from: .skip 32767*4
r194_loop_to: .skip 32767*4
r199_leaf_safe: .skip 4
r199_fn_first: .skip 4
r199_order: .skip 32768*4
r199_bucket: .skip (32767+1)*4
trap_offset: .skip 4
root_call_patch: .skip 8
first_rec: .skip KRU_MAX_FUNCTIONS*4
end_rec: .skip KRU_MAX_FUNCTIONS*4
argcount: .skip KRU_MAX_FUNCTIONS*4
reg_count: .skip KRU_MAX_FUNCTIONS*4
ret_tag: .skip KRU_MAX_FUNCTIONS*1
tagptr: .skip KRU_MAX_FUNCTIONS*8
fn_codeoff: .skip KRU_MAX_FUNCTIONS*4
rec_codeoff: .skip 262144
fix_ptr: .skip 524288
fix_target: .skip 262144
.p2align 16
inbuf: .skip MAX_INPUT
.p2align 16
outbuf: .skip MAX_OUTPUT
.include "compiler/machine/wide179_verify.S"
.include "compiler/machine/wide223_ssa.S"
.include "compiler/machine/wide224_ssa_codegen.S"
.include "compiler/machine/wide225_effect_ssa.S"
.include "compiler/machine/wide226_ssa_dominance.S"
.include "compiler/machine/wide226_ssa_identity.S"
.include "compiler/machine/wide227_ssa_lower.S"
.include "compiler/machine/wide228_ssa_cfg.S"
.include "compiler/machine/wide228_ssa_opt.S"
.include "compiler/machine/wide228_memory_ssa.S"
.include "compiler/machine/wide228_hir.S"
.include "compiler/machine/wide179_types.S"

.include "compiler/machine/wide242_arenas.S"
.include "compiler/machine/wide242_ir32.S"
.include "compiler/machine/wide245_ir32_inspect.S"
.include "compiler/machine/wide246_native_ir32.S"
.include "compiler/machine/wide251_buffer_snippets.S"
.include "compiler/machine/wide180_source.S"
.include "compiler/machine/wide183_for.S"
.include "compiler/machine/wide183_ops.S"
.include "compiler/machine/wide182_opt.S"
.include "compiler/machine/wide182_prune.S"
.include "compiler/machine/wide182_verify.S"

.include "compiler/machine/wide185_module.S"
.include "compiler/machine/wide265_aggregates.S"
.ifdef KRU_R314_ARRAYS
.include "compiler/machine/wide314_arrays.S"
.endif
.include "compiler/machine/wide266_aggregate_params.S"
.include "compiler/machine/wide267_scalar_returns.S"
.include "compiler/machine/wide268_nominal_composition.S"
.include "compiler/machine/wide269_aggregate_literals.S"
.include "compiler/machine/wide271_aggregate_pair_source.S"
.include "compiler/machine/wide271_source_adapter.S"
.include "compiler/machine/wide270_pair_returns.S"
.include "compiler/machine/wide274_pair_ssa.S"
.include "compiler/machine/wide275_cfg_ssa.S"
.include "compiler/machine/wide276_loop_ssa.S"
.include "compiler/machine/wide277_ssa_dce.S"
.include "compiler/machine/wide280_phi_edges.S"
.include "compiler/machine/wide260_function_index.S"
.include "compiler/machine/wide260_local_index.S"
.include "compiler/machine/wide189_memory.S"
.include "compiler/machine/wide189_float.S"
.include "compiler/machine/wide190_bufferio.S"
.include "compiler/machine/wide191_slice.S"
.include "compiler/machine/wide213_ownership.S"
.include "compiler/machine/wide214_defer.S"
.include "compiler/machine/wide215_owner_transfer.S"
.include "compiler/machine/wide216_return_cfg.S"
.include "compiler/machine/wide217_owned_params.S"
.include "compiler/machine/wide218_math.S"
.include "compiler/machine/wide218_linux_syscall.S"
.include "compiler/machine/wide218_sanity.S"
.include "compiler/machine/wide219_fd_io.S"
.include "compiler/machine/wide192_diagnostics.S"
.include "compiler/machine/wide193_large_memory.S"
.include "compiler/machine/wide194_slots.S"
.include "compiler/machine/wide195_gpr.S"
.include "compiler/machine/wide196_global_gpr.S"
.include "compiler/machine/wide212_allocator.S"
.include "compiler/machine/wide197_cse.S"
.include "compiler/machine/wide198_cfg.S"
.include "compiler/machine/wide199_leaf.S"
.include "compiler/machine/wide200_strength.S"
.include "compiler/machine/wide201_global_facts.S"
.include "compiler/machine/wide201_float_conversions.S"
.include "compiler/machine/wide202_debug.S"
.include "compiler/machine/wide202_unsigned_float.S"
.include "compiler/machine/wide203_dispatch.S"
.include "compiler/machine/wide204_debugnames.S"
.include "compiler/machine/wide204_cpu_cache.S"
.include "compiler/machine/wide205_sysv_float_abi.S"
.include "compiler/machine/wide206_debug.S"
.include "compiler/machine/wide207_ieee.S"
.include "compiler/machine/wide208_ieee_bits.S"
.include "compiler/machine/wide209_tail.S"

.include "compiler/machine/wide230_vector.S"
.include "compiler/machine/wide230_unroll.S"
.include "compiler/machine/wide230_branch.S"

.include "compiler/machine/wide240_report.S"
.include "compiler/machine/wide241_report.S"

.include "compiler/machine/wide294_cfg_ssa.S"

.section .text
c295_option_alloc:
 mov ecx,3
 jmp c294_option_set
c295_option_stack:
 cmp dword ptr [rip+c295_stack_only],0
 jne fail_usage
 mov dword ptr [rip+c295_stack_only],1
 jmp .L203_arg_next

c297_option_loops:
 mov ecx,4
 jmp c294_option_set
