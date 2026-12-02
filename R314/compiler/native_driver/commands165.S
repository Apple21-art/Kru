/* R165 syscall-only public command dispatch. Root is initialized by _start. */
.section .text
native165_dispatch:
.ifndef KRU_IMAGE_ONLY
    /* R222: expose the same wide backend as a production native semantic
     * checker; unlike old `check` there is no narrow-language retry. */
    cmp r12,3
    je .L222_maybe_wide_check
    cmp r12,4
    jne .L222_not_check
.L222_maybe_wide_check:
    mov rdi,[r13+8]
    lea rsi,[rip+n222_check_cmd]
    call streq
    test eax,eax
    jnz n222_exec_check
    mov rdi,[r13+8]
    lea rsi,[rip+n226_check_cmd]
    call streq
    test eax,eax
    jnz n226_exec_check
    mov rdi,[r13+8]
    lea rsi,[rip+n245_inspect_cmd]
    call streq
    test eax,eax
    jnz n245_exec_check
.L222_not_check:
    /* R179: native-only wide-register Machine emitter. */
    cmp r12,4
    je .L202_wide_command
    cmp r12,5
    je .L202_wide_command
    cmp r12,6
    jne .L179_other_command
.L202_wide_command:
    mov rdi,[r13+8]
    lea rsi,[rip+n297_cmd]
    call streq
    test eax,eax
    jnz n297_exec_loops
    mov rdi,[r13+8]
    lea rsi,[rip+n295_alloc_cmd]
    call streq
    test eax,eax
    jnz n295_exec_alloc
    mov rdi,[r13+8]
    lea rsi,[rip+n294_cmd]
    call streq
    test eax,eax
    jnz n294_exec_cfg
    mov rdi,[r13+8]
    lea rsi,[rip+n294_ssa_cmd]
    call streq
    test eax,eax
    jnz n294_exec_ssa
    mov rdi,[r13+8]
    lea rsi,[rip+n222_cmd]
    call streq
    test eax,eax
    jnz n222_exec_ir
    mov rdi,[r13+8]
    lea rsi,[rip+n242_cmd]
    call streq
    test eax,eax
    jnz n242_exec_ir
    mov rdi,[r13+8]
    lea rsi,[rip+n246_cmd]
    call streq
    test eax,eax
    jnz n246_exec_wide
    mov rdi,[r13+8]
    lea rsi,[rip+n249_cmd]
    call streq
    test eax,eax
    jnz n249_exec_wide
    mov rdi,[r13+8]
    lea rsi,[rip+n274_cmd]
    call streq
    test eax,eax
    jnz n274_exec_wide
    mov rdi,[r13+8]
    lea rsi,[rip+n277_cmd]
    call streq
    test eax,eax
    jnz n277_exec_wide
    mov rdi,[r13+8]
    lea rsi,[rip+n280_cmd]
    call streq
    test eax,eax
    jnz n280_exec_wide
    mov rdi,[r13+8]
    lea rsi,[rip+n223_cmd]
    call streq
    test eax,eax
    jnz n223_exec_ssa
    mov rdi,[r13+8]
    lea rsi,[rip+n225_cmd]
    call streq
    test eax,eax
    jnz n225_exec_effects
    mov rdi,[r13+8]
    lea rsi,[rip+n225_opt_cmd]
    call streq
    test eax,eax
    jnz n225_exec_effect_opt
    mov rdi,[r13+8]
    lea rsi,[rip+n228_cfg_cmd]
    call streq
    test eax,eax
    jnz n228_exec_cfg
    mov rdi,[r13+8]
    lea rsi,[rip+n228_emit_cmd]
    call streq
    test eax,eax
    jnz n228_exec_emit
    mov rdi,[r13+8]
    lea rsi,[rip+n228_hir_cmd]
    call streq
    test eax,eax
    jnz n228_exec_hir
    mov rdi,[r13+8]
    lea rsi,[rip+n228_hir_ssa_cmd]
    call streq
    test eax,eax
    jnz n228_exec_hir_ssa
    mov rdi,[r13+8]
    lea rsi,[rip+n227_lower_cmd]
    call streq
    test eax,eax
    jnz n227_exec_lower
    mov rdi,[r13+8]
    lea rsi,[rip+n224_build_cmd]
    call streq
    test eax,eax
    jnz n224_exec_ssa_opt
    mov rdi,[r13+8]
    lea rsi,[rip+n223_build_cmd]
    call streq
    test eax,eax
    jnz n223_exec_ssa_build
    mov rdi,[r13+8]
    lea rsi,[rip+n179_cmd]
    call streq
    test eax,eax
    jnz n179_exec_wide
.L179_other_command:
.endif
    cmp r12,1
    je native165_help
    mov rdi,[r13+8]
    lea rsi,[rip+cmd_version]
    call streq
    test eax,eax
    jnz native165_version
    mov rdi,[r13+8]
    lea rsi,[rip+cmd_dash_version]
    call streq
    test eax,eax
    jnz native165_version
    mov rdi,[r13+8]
    lea rsi,[rip+n165_help]
    call streq
    test eax,eax
    jnz native165_help
    mov rdi,[r13+8]
    lea rsi,[rip+n165_h]
    call streq
    test eax,eax
    jnz native165_help
    mov rdi,[r13+8]
    lea rsi,[rip+n165_dashhelp]
    call streq
    test eax,eax
    jnz native165_help
    mov rdi,[r13+8]
    lea rsi,[rip+n165_doctor]
    call streq
    test eax,eax
    jnz native165_doctor
.ifndef KRU_IMAGE_ONLY
    mov rdi,[r13+8]
    lea rsi,[rip+cmd_numeric]
    call streq
    test eax,eax
    jz 1f
    mov dword ptr [rip+numeric_mode],42
    jmp numeric_entry
1:  mov rdi,[r13+8]
    lea rsi,[rip+cmd_numeric41]
    call streq
    test eax,eax
    jz 1f
    mov dword ptr [rip+numeric_mode],41
    jmp numeric_entry
.endif
1:  lea r15,[rip+n165_commands]
2:  cmp qword ptr [r15],0
    je native165_usage_error
    mov rdi,[r13+8]
    mov rsi,[r15]
    call streq
    test eax,eax
    jnz 3f
    add r15,24
    jmp 2b
3:  xor eax,eax
.ifndef KRU_IMAGE_ONLY
    lea rdx,[rip+n165_commands]
    cmp r15,rdx
    je .L184_auto_on
    lea rdx,[rip+n165_commands+24]
    cmp r15,rdx
    je .L184_auto_on
    lea rdx,[rip+n165_commands+48] /* unified-build: native two-backend retry */
    cmp r15,rdx
    je .L293_unified_route
    lea rdx,[rip+n165_commands+192] /* unified-check */
    cmp r15,rdx
    je .L293_unified_route
    lea rdx,[rip+n165_commands+120] /* fast-run */
    cmp r15,rdx
    je .L184_auto_on
    lea rdx,[rip+n165_commands+144] /* run */
    cmp r15,rdx
    je .L184_auto_on
    lea rdx,[rip+n165_commands+168] /* check */
    cmp r15,rdx
    je .L184_auto_on
    lea rdx,[rip+n165_commands+192] /* unified-check */
    cmp r15,rdx
    jne .L184_auto_off
    jmp .L293_unified_route
.L293_unified_route:
    mov dword ptr [rip+n293_dual_fallback],1
.L184_auto_on:
    mov eax,1
.L184_auto_off:
    mov [rip+n184_auto],eax
.endif
    mov eax,[r15+8]
    mov [rip+n165_from],eax
    mov eax,[r15+12]
    mov [rip+n165_mode],eax
    mov eax,[r15+16]
    mov [rip+n165_typed],eax
    mov eax,[r15+20]
    mov [rip+n165_run],eax
.ifdef KRU_R311_LAYOUT
    /* Consume the option only in the build/link families. The stage
       argv and the inherited environment pointers remain independent. */
    cmp r12,3
    jb .L311_options_done
    test eax,eax
    jnz .L311_options_done
    cmp dword ptr [rip+n165_mode],5
    je .L311_look_option
    cmp dword ptr [rip+n165_mode],7
    je .L311_look_option
    cmp dword ptr [rip+n165_mode],9
    jne .L311_options_done
.L311_look_option:
    mov rdi,[r13+16]
    lea rsi,[rip+r311_compact]
    call streq
    test eax,eax
.ifdef KRU_R313_SPEED
    jnz .L313_enable_layout
    cmp dword ptr [rip+n165_mode],9
    je .L311_options_done
    mov rdi,[r13+16]
    lea rsi,[rip+r313_speed]
    call streq
    test eax,eax
    jz .L311_options_done
    mov byte ptr [rip+r313_speed_enabled],1
.L313_enable_layout:
.else
    jz .L311_options_done
.endif
    mov byte ptr [rip+r311_compact_enabled],1
    add r13,8
    dec r12
.L311_options_done:
.endif
.ifdef KRU_IMAGE_ONLY
    cmp dword ptr [rip+n165_from],0
    jne image_only_unsupported
    cmp dword ptr [rip+n165_run],0
    jne image_only_unsupported
    cmp dword ptr [rip+n165_mode],5
    jb image_only_unsupported
    cmp dword ptr [rip+n165_mode],7
    ja image_only_unsupported
.endif
    cmp dword ptr [rip+n165_mode],9
    je native165_link
    jmp native165_compile
native165_version:
    cmp r12,2
    jne native165_usage_error
    lea rsi,[rip+version_text]
    mov edx,version_text_end-version_text
    jmp native165_print
native165_help:
    cmp r12,2
    ja native165_usage_error
    lea rsi,[rip+n165_helptext]
    mov edx,n165_helptext_end-n165_helptext
    jmp native165_print
native165_doctor:
    cmp r12,2
    jne native165_usage_error
.ifndef KRU_IMAGE_ONLY
    call support_bootstrap_ready
.endif
    lea rsi,[rip+n165_doctortext]
    mov edx,n165_doctortext_end-n165_doctortext
native165_print:
    mov eax,1
    mov edi,1
    syscall
    xor edi,edi
    jmp exit_now
native165_usage_error:
.ifdef KRU_IMAGE_ONLY
    jmp image_only_unsupported
.endif
    mov eax,1
    mov edi,2
    lea rsi,[rip+n165_usage]
    mov edx,n165_usage_end-n165_usage
    syscall
    mov edi,2
    jmp exit_now
.ifndef KRU_IMAGE_ONLY
n245_exec_check:
    cmp r12,3                /* only packet input, no options */
    jne native165_usage_error
    lea rax,[rip+n245_inspect_opt]
    mov [rip+n179_argv+24],rax
    jmp .L226_check_common
n222_exec_check:
    lea rax,[rip+n222_check_opt]
    mov [rip+n179_argv+24],rax
    jmp .L226_check_common
n226_exec_check:
    lea rax,[rip+n226_check_opt]
    mov [rip+n179_argv+24],rax
.L226_check_common:
    /* `kru wide-check` and `kru ssa-check` run full proofs with no ELF or
     * SSA data artifact. The latter also computes value/effect dominance. */
    /* `kru wide-check SOURCE [--baseline]` runs both raw type/dataflow
     * and transformed-CFG verification in the pinned native frontend.
     * The dummy destination path is never opened: --check exits after
     * proof, prior to code emission/publication. */
    cmp r12,3
    jb native165_usage_error
    cmp r12,4
    ja native165_usage_error
    lea rdi,[rip+n179_path]
    lea rsi,[rip+n179_suffix]
    call root_join
    lea rdi,[rip+n179_path]
    lea rsi,[rip+n179_pin]
    call verify_numeric_pin
    lea rax,[rip+n179_path]
    mov [rip+n179_argv],rax
    mov rax,[r13+16]
    mov [rip+n179_argv+8],rax
    lea rax,[rip+n222_check_out]
    mov [rip+n179_argv+16],rax
    mov qword ptr [rip+n179_argv+32],0
    cmp r12,4
    jne .L222_check_exec
    mov rax,[r13+24]
    mov [rip+n179_argv+32],rax
.L222_check_exec:
    mov qword ptr [rip+n179_argv+40],0
    mov eax,59
    lea rdi,[rip+n179_path]
    lea rsi,[rip+n179_argv]
    mov rdx,r14
    syscall
    jmp fail78

n224_exec_ssa_opt:
    cmp r12,4
    jne native165_usage_error
    lea rax,[rip+n224_build_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n223_exec_ssa_build:
    cmp r12,4
    jne native165_usage_error
    lea rax,[rip+n223_build_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n228_exec_cfg:
    cmp r12,6
    ja native165_usage_error
    cmp r12,4
    jb native165_usage_error
    lea rax,[rip+n228_cfg_arg]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n228_exec_emit:
    lea rax,[rip+n228_emit_arg]
    jmp .L228_prepare
n228_exec_hir:
    lea rax,[rip+n228_hir_arg]
    jmp .L228_prepare
n228_exec_hir_ssa:
    lea rax,[rip+n228_hir_ssa_arg]
.L228_prepare:
    cmp r12,4
    jb native165_usage_error
    cmp r12,5
    ja native165_usage_error
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n227_exec_lower:
    cmp r12,4
    jne native165_usage_error
    lea rax,[rip+n227_lower_arg]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n225_exec_effect_opt:
    cmp r12,4
    jne native165_usage_error
    lea rax,[rip+n225_opt_arg]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n225_exec_effects:
    /* New effect-token SSA graph; output is data, never executable. */
    cmp r12,4
    jne native165_usage_error
    lea rax,[rip+n225_emit_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n223_exec_ssa:
    /* Verified native SSA use/phi graph over the full wide Machine IR. */
    cmp r12,4
    jne native165_usage_error
    lea rax,[rip+n223_emit_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n297_exec_loops:
    lea rax,[rip+n297_opt]
    jmp .L294_prepare
n295_exec_alloc:
    lea rax,[rip+n295_alloc_opt]
    jmp .L295_cfg_prepare
n294_exec_cfg:
    lea rax,[rip+n294_opt]
.L295_cfg_prepare:
    cmp r12,4
    jb native165_usage_error
    cmp r12,5
    ja native165_usage_error
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n294_exec_ssa:
    lea rax,[rip+n294_ssa_opt]
.L294_prepare:
    cmp r12,4
    jne native165_usage_error
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n246_exec_wide:
    /* R246 strict 32-bit Machine IR integer lowering. */
    cmp r12,4
    jb native165_usage_error
    cmp r12,5
    ja native165_usage_error
    lea rax,[rip+n246_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n280_exec_wide:
    cmp r12,4
    jb native165_usage_error
    cmp r12,5
    ja native165_usage_error
    lea rax,[rip+n280_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n277_exec_wide:
    /* Opt-in SSA-guided selective Machine emission. */
    cmp r12,4
    jb native165_usage_error
    cmp r12,5
    ja native165_usage_error
    lea rax,[rip+n277_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n274_exec_wide:
    /* R274 opt-in pair-specific native SSA use-definition proof. */
    cmp r12,4
    jb native165_usage_error
    cmp r12,5
    ja native165_usage_error
    lea rax,[rip+n274_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n249_exec_wide:
    /* R249 explicit shared full HIR/SSA -> wide codegen. */
    cmp r12,4
    jb native165_usage_error
    cmp r12,5
    ja native165_usage_error
    lea rax,[rip+n249_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n242_exec_ir:
    /* Native, pinned public command for the versioned wide-ID wire format. */
    cmp r12,4
    jne native165_usage_error
    lea rax,[rip+n242_emit_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n222_exec_ir:
    /* Pin-check and exec the real wide frontend. Append --emit-ir so
     * public `kru emit-ir SOURCE OUTPUT` has the same semantics as direct
     * `kru-wide180 SOURCE OUTPUT --emit-ir` and never uses narrow stages. */
    cmp r12,4
    jne native165_usage_error
    lea rax,[rip+n222_emit_opt]
    mov [rip+n179_argv+24],rax
    jmp n179_prepare
n179_exec_wide:
n179_prepare:
    lea rdi,[rip+n179_path]
    lea rsi,[rip+n179_suffix]
    call root_join
    lea rdi,[rip+n179_path]
    lea rsi,[rip+n179_pin]
    call verify_numeric_pin
    lea rax,[rip+n179_path]
    mov [rip+n179_argv],rax
    mov rax,[r13+16]
    mov [rip+n179_argv+8],rax
    mov rax,[r13+24]
    mov [rip+n179_argv+16],rax
    mov qword ptr [rip+n179_argv+32],0
    lea rax,[rip+n228_cfg_arg]
    cmp [rip+n179_argv+24],rax
    je .L230_cfg_options
    lea rax,[rip+n228_emit_arg]
    cmp [rip+n179_argv+24],rax
    je .L228_extra
    lea rax,[rip+n228_hir_arg]
    cmp [rip+n179_argv+24],rax
    je .L228_extra
    lea rax,[rip+n228_hir_ssa_arg]
    cmp [rip+n179_argv+24],rax
    jne .L228_not_command
.L230_cfg_options:
    cmp r12,5
    jb .L222_ir_ready
    mov rax,[r13+32]
    mov [rip+n179_argv+32],rax
    cmp r12,6
    jb .L222_ir_ready
    mov rax,[r13+40]
    mov [rip+n179_argv+40],rax
    jmp .L230_exec
.L228_extra:
    cmp r12,5
    jb .L222_ir_ready
    mov rax,[r13+32]
    lea rsi,[rip+n228_baseline]
    mov rdi,rax
    call streq
    test eax,eax
    jz native165_usage_error
    lea rax,[rip+n228_baseline]
    mov [rip+n179_argv+32],rax
    jmp .L222_ir_ready
.L228_not_command:
    mov rdi,[r13+8]
    lea rsi,[rip+n297_cmd]
    call streq
    test eax,eax
    jnz .L222_ir_ready
    mov rdi,[r13+8]
    lea rsi,[rip+n295_alloc_cmd]
    call streq
    test eax,eax
    jnz .L295_cfg_options
    mov rdi,[r13+8]
    lea rsi,[rip+n294_cmd]
    call streq
    test eax,eax
    jnz .L295_cfg_options
    mov rdi,[r13+8]
    lea rsi,[rip+n294_ssa_cmd]
    call streq
    test eax,eax
    jnz .L222_ir_ready
    mov rdi,[r13+8]
    lea rsi,[rip+n246_cmd]
    call streq
    test eax,eax
    jnz .L255_check_native_baseline
    mov rdi,[r13+8]
    lea rsi,[rip+n249_cmd]
    call streq
    test eax,eax
    jnz .L255_check_native_baseline
    mov rdi,[r13+8]
    lea rsi,[rip+n274_cmd]
    call streq
    test eax,eax
    jnz .L255_check_native_baseline
    mov rdi,[r13+8]
    lea rsi,[rip+n277_cmd]
    call streq
    test eax,eax
    jnz .L255_check_native_baseline
    mov rdi,[r13+8]
    lea rsi,[rip+n280_cmd]
    call streq
    test eax,eax
    jnz .L255_check_native_baseline
    jmp .L228_native_other
.L295_cfg_options:
    cmp r12,5
    jb .L222_ir_ready
    mov rdi,[r13+32]
    lea rsi,[rip+n295_stack_opt]
    call streq
    test eax,eax
    jz native165_usage_error
    lea rax,[rip+n295_stack_opt]
    mov [rip+n179_argv+32],rax
    jmp .L222_ir_ready
.L255_check_native_baseline:
    cmp r12,5
    jb .L222_ir_ready
    mov rdi,[r13+32]
    lea rsi,[rip+n228_baseline]
    call streq
    test eax,eax
    jz native165_usage_error
    lea rax,[rip+n228_baseline]
    mov [rip+n179_argv+32],rax
    jmp .L222_ir_ready
.L228_native_other:
    mov rdi,[r13+8]
    lea rsi,[rip+n242_cmd]
    call streq
    test eax,eax
    jnz .L222_ir_ready
    mov rdi,[r13+8]
    lea rsi,[rip+n222_cmd]
    call streq
    test eax,eax
    jnz .L222_ir_ready
    mov rdi,[r13+8]
    lea rsi,[rip+n223_cmd]
    call streq
    test eax,eax
    jnz .L222_ir_ready
    mov rdi,[r13+8]
    lea rsi,[rip+n225_cmd]
    call streq
    test eax,eax
    jnz .L222_ir_ready
    mov rdi,[r13+8]
    lea rsi,[rip+n225_opt_cmd]
    call streq
    test eax,eax
    jnz .L222_ir_ready
    mov rdi,[r13+8]
    lea rsi,[rip+n227_lower_cmd]
    call streq
    test eax,eax
    jnz .L222_ir_ready
    mov rdi,[r13+8]
    lea rsi,[rip+n223_build_cmd]
    call streq
    test eax,eax
    jnz .L222_ir_ready
    mov rdi,[r13+8]
    lea rsi,[rip+n224_build_cmd]
    call streq
    test eax,eax
    jnz .L222_ir_ready
    mov qword ptr [rip+n179_argv+24],0
    cmp r12,5
    jb .L202_no_extra
    mov rax,[r13+32]
    mov [rip+n179_argv+24],rax
    cmp r12,6
    jne .L202_no_extra
    mov rax,[r13+40]
    mov [rip+n179_argv+32],rax
.L202_no_extra:
.L222_ir_ready:
    mov qword ptr [rip+n179_argv+40],0
.L230_exec:
    mov qword ptr [rip+n179_argv+48],0
    mov eax,59                   /* execve: pure native chain */
    lea rdi,[rip+n179_path]
    lea rsi,[rip+n179_argv]
    mov rdx,r14
    syscall
    jmp fail78
.endif
.section .rodata
n179_cmd: .asciz "wide-build"
n224_build_cmd: .asciz "ssa-opt-build"
n224_build_opt: .asciz "--ssa-opt"
n223_build_cmd: .asciz "ssa-build"
n223_build_opt: .asciz "--ssa-verify"
n225_cmd: .asciz "emit-ssa-effects"
n225_emit_opt: .asciz "--ssa-effects"
n225_opt_cmd: .asciz "ssa-effect-opt-build"
n225_opt_arg: .asciz "--ssa-effect-opt"
n228_cfg_cmd: .asciz "ssa-cfg-build"
n228_cfg_arg: .asciz "--ssa-cfg"
n228_emit_cmd: .asciz "emit-ssa-machine"
n228_emit_arg: .asciz "--ssa-cfg-emit"
n228_hir_cmd: .asciz "emit-hir"
n228_hir_arg: .asciz "--emit-hir"
n228_hir_ssa_cmd: .asciz "emit-hir-ssa"
n228_hir_ssa_arg: .asciz "--emit-hir-ssa"
n228_baseline: .asciz "--baseline"
n227_lower_cmd: .asciz "ssa-lower-build"
n227_lower_arg: .asciz "--ssa-lower"
n223_cmd: .asciz "emit-ssa"
n223_emit_opt: .asciz "--emit-ssa"
n246_cmd: .asciz "wide-native"
n246_opt: .asciz "--wide-native"
n249_cmd: .asciz "ssa-wide-native"
n249_opt: .asciz "--ssa-wide"
n274_cmd: .asciz "ssa-pair-native"
n274_opt: .asciz "--ssa-pair"
n280_cmd: .asciz "ssa-edge-native"
n280_opt: .asciz "--ssa-edges"
n277_cmd: .asciz "ssa-dce-native"
n277_opt: .asciz "--ssa-dce"
n242_cmd: .asciz "emit-ir32"
n242_emit_opt: .asciz "--emit-ir32"
n245_inspect_cmd: .asciz "inspect-ir32"
n245_inspect_opt: .asciz "--inspect-ir32"
n222_cmd: .asciz "emit-ir"
n222_emit_opt: .asciz "--emit-ir"
n222_check_cmd: .asciz "wide-check"
n226_check_cmd: .asciz "ssa-check"
n226_check_opt: .asciz "--ssa-check"
n222_check_opt: .asciz "--check"
n222_check_out: .asciz "/dev/null"
n179_suffix: .asciz "/kru-wide180"
.ifdef KRU_R309_CAPACITY
r309_source_suffix: .asciz "/kru-source"
.ifdef KRU_R310_ACCUMULATOR
r310_machine_suffix: .asciz "/kru-machine"
.endif
r309_ssa_suffix: .asciz "/kru-ssa"
r309_fused_suffix: .asciz "/kru-fused"
.include "r309-stage-pins.inc"
.endif
.ifdef KRU_R308_STDLIB
r308_resolver_suffix: .asciz "/kru-stdlib-resolver"
r308_resolver_pin: .incbin "compiler/resolver165/r308-resolver.sha256"
.endif
n179_pin: .incbin "compiler/machine/wide180.sha256"
n165_help: .asciz "help"
n165_h: .asciz "-h"
n165_dashhelp: .asciz "--help"
n165_doctor: .asciz "doctor"
n165_usage: .ascii "Kru: invalid command or arguments (see ./kru help)\n"
n165_usage_end:
n165_helptext: .ascii "Kru R308 native compiler (bounded integer loop evaluation and mature full-language paths) — first-party native Linux x86-64 toolchain\nUsage: ./kru COMMAND [arguments]\n  build|fast-build SOURCE.kru [OUTPUT] (existing stable path)\n  unified-build SOURCE.kru [OUTPUT] (native build -> verified wide -> verified IR32 source fallback)\n  unified-check SOURCE.kru (check all supported paths without ELF publication)\n  run|fast-run SOURCE.kru [OUTPUT] [-- ARGS...]\n  check SOURCE.kru\n  source-hir|source-ssa|source-machine SOURCE OUT\n  typed-hir|typed-ssa|typed-machine|typed-fnir SOURCE OUT\n  wide-build WIDE.wmach|SCALAR.kru OUTPUT.elf [--debug|--legacy|--scalar-loops] [--baseline|--aggressive-loops|--no-unroll|--no-vector]\n  emit-ir SOURCE.kru OUTPUT.krmach (verified typed native IR)\n  cfg-native SOURCE.kru|INPUT.krir32 OUTPUT.elf (typed integer CFG SSA, direct calls and recursion; optional --stack-only)\n  emit-cfg-loops SOURCE|PACKET OUTPUT.klop (v2 audit, including bit-matrix summaries)\n  emit-cfg-alloc SOURCE|PACKET OUTPUT.kreg [--stack-only] (physical location audit)\n  emit-cfg-ssa SOURCE.kru|INPUT.krir32 OUTPUT.kssa (canonical scalar SSA graph or typed module directory)\n  emit-ir32 SOURCE.kru|INPUT.krmach OUTPUT.krir32 (versioned 32-bit typed transport)\n  inspect-ir32 PACKET.krir32 (native, no-narrowing structural check only)\n  wide-native SOURCE.kru|PACKET.krir32 OUTPUT.elf [--baseline] (verified IR32 fast path)\n  ssa-wide-native SOURCE.kru OUTPUT.elf [--baseline] (verified HIR/SSA/CFG to adaptive IR32 native)\n  ssa-pair-native SOURCE.kru OUTPUT.elf [--baseline] (SSA32 proof for pair calls, CFG joins and loops; unchanged emission)\n  ssa-dce-native SOURCE.kru OUTPUT.elf [--baseline] (experimental SSA-guided dead scalar Machine definitions)\n  ssa-edge-native SOURCE.kru OUTPUT.elf [--baseline] (emit verified SSA predecessor-edge manifest to stdout after ELF publication)\n  emit-ssa SOURCE.kru|INPUT.krmach OUTPUT.krssa (legacy KRSSA223 PHI value graph)\n  emit-ssa-effects SOURCE.kru|INPUT.krmach OUTPUT.krssa (KRSSA225 typed value + effect ordering)\n  ssa-build SOURCE.kru|INPUT.krmach OUTPUT.elf (SSA-verified legacy emitter)\n  ssa-opt-build SOURCE.kru|INPUT.krmach OUTPUT.elf (legacy SSA-guided PHI constant propagation)\n  ssa-effect-opt-build SOURCE.kru|INPUT.krmach OUTPUT.elf (effect-verified SSA codegen)\n  emit-hir SOURCE.kru OUTPUT.krhir\n  emit-hir-ssa SOURCE.kru|INPUT.krhir|INPUT.krmach OUTPUT.krssa\n  ssa-cfg-build SOURCE.kru|INPUT.krhir|INPUT.krmach OUTPUT.elf [--baseline] [--scalar-loops|--aggressive-loops]\n  emit-ssa-machine SOURCE.kru|INPUT.krhir|INPUT.krmach OUTPUT.krmach [--baseline]\n  ssa-lower-build SOURCE.kru|INPUT.krmach OUTPUT.elf (SSA-to-Machine versioned scalar lowering; CFG/effects safely fall back)\n  wide-check SOURCE.kru|INPUT.krmach [--baseline] (no output)\n  ssa-check SOURCE.kru|INPUT.krmach [--baseline] (verify PHI, effects, dominance, no output)\n  Direct wide compiler: --emit-ir32, --emit-hir, --emit-hir-ssa, --ssa-cfg, --ssa-cfg-emit, --legacy, --emit-ir, --emit-ssa, --ssa-effects, --ssa-verify, --ssa-opt, --ssa-effect-opt, --ssa-lower, --ssa-check or --check\n  Source: u8/u16/i8/i16/i32/u32/i64/u64; bool; buffer; f64 (bit conversions)\n  buf(len), get(buffer,index), set(buffer,index,byte), buffer[index]\n  buflen(buffer), readbuf(buffer,count), writebuf(buffer,count)\n  fillbuf(buffer,byte,count), copybuf(dst,src,count), subbuf(buffer,offset,count)\n  buf64(i64), buflen64(buffer), get64(buffer,i64), set64(buffer,i64,i32)\n  subbuf64(buffer,i64,i64), fillbuf64(buffer,i32,i64), copybuf64(dst,src,i64)\n  readbuf64(buffer,i64), writebuf64(buffer,i64)\n  releasebuf(owner)->i32: unmap native data, revoke all aliases and nested views (trap 101)\n  own name:buffer=buf(N)|buf64(N)|owned_call(args)|moveown(local) (scope-bound owner)\n  fn f(...)->own buffer {own x:buffer=buf(N); ret moveown(x);} (typed owner transfer)\n  fn take(own x:buffer)->i32 {ret x[0];} ; take(moveown(local)) (move-only args)\n  defer releasebuf(buffer); defer function(args...); (LIFO on every scope exit)\n  Standalone { statements } scopes; owned returns verified across all CFG paths\n  float64(i32), float64i64(i64), trunci64(f64), float64u64(u64), truncu64(f64), f64bits(u64), bits64(f64), f64 arithmetic and comparisons\n  isnan64/isinf64/isfinite64/signbit64(f64)->bool, abs64(f64)->f64, copysign64(f64,f64)->f64\n  sqrt64(f64)->f64 (native SSE2), nextup64/nextdown64(f64)->f64, totalorder64(f64,f64)->bool\n  isnormal64/issubnormal64/iszero64(f64)->bool, clz32(u32), clz64(u64)\n  fpgetround(), fpsetround(i32), fpflags(), fpclearflags() (MXCSR native fenv)\n  linux_syscall(number:i64, up to 6 i64 args)->i64 (unsafe raw Linux x86-64 ABI; negative -errno; NO libc, no buffer-handle pointers)\n  readfd64(buffer,fd:i64,count:i64), writefd64(buffer,fd:i64,count:i64) -> i64 (checked revocable buffer, errno/partial I/O)\n  popcnt32/64, ctz32/64, clz32/64 (wide-native runtime CPUID dispatch with portable fallback)\n  putc(i32); puts(literal); getc()\n  hir-ssa|ssa-machine|machine-build|fnir-machine|fnir-build IN OUT\n  object SOURCE OUT.o | link OUT.elf IN.o [IN2.o...]\n  seed-build|image-build INPUT OUTPUT\n  bootstrap|native-bootstrap | runtime list | runtime object NAME OUT.o\n  numeric|numeric41 OP IN [IN2] OUT\n  doctor | verify (Working Kit) | version | help\nR235: static small-bound SIMD exclusion and spill-frame pressure-aware loop budget.\nLoop controls (wide-build): --aggressive-loops (R233-style clones), --no-unroll (keep SIMD), --no-vector (keep scalar unrolling).\nWide backend: CFG/CSE, GPR+stack allocation, guarded ABI-safe tail calls, IEEE bitwise constant-folding, DWARF lexical locals/unwind info, process-wide CPU dispatch.\nAll production paths use pinned native images and Linux syscalls.\n"
.ifdef KRU_R311_LAYOUT
.ifdef KRU_R313_SPEED
.ascii "  build|unified-build|fast-build|fnir-build|machine-build --speed IN OUT\n  --speed selects compact native code, direct nonleaf argument moves and short frame addressing.\n"
.endif
.ascii "  build|unified-build|fast-build [--compact] SOURCE [OUT]\n  machine-build|fnir-build [--compact] IN OUT\n  link [--compact] OUT OBJECT [OBJECT...]\n  --compact packs native linker headers and reports a wide-backend layout fallback.\n"
.endif
n165_helptext_end:
n165_doctortext: .ascii "Platform: Linux x86-64; syscall-only native driver and import resolver\nWide source pipeline: typed HIR -> verified value/effect/memory SSA -> Machine IR -> Linux ELF\nNo host shell, C compiler, Python, assembler or linker in production paths\nLimits: narrow 254-value and 511-record caps; native wide fallback including typed scalar source; 16 arguments\n"
n165_doctortext_end:
/* command, starting IR(0 source/1 HIR/2 SSA/3 Machine), destination,
 * typed source flag, execute flag; destination 1 HIR/2 SSA/3 Machine/4 FNIR/
 * 5 direct ELF/6 object/7 linked ELF/8 check/9 framed link. */
.macro N165_COMMAND label,name,from,mode,typed,run
\label: .asciz "\name"
.endm
N165_COMMAND n165_c0,fast-build,0,5,1,0
N165_COMMAND n165_c1,build,0,7,1,0
N165_COMMAND n165_c2,unified-build,0,7,1,0
N165_COMMAND n165_c3,object,0,6,1,0
N165_COMMAND n165_c4,unified-object,0,6,1,0
N165_COMMAND n165_c5,fast-run,0,5,1,1
N165_COMMAND n165_c6,run,0,7,1,1
N165_COMMAND n165_c7,check,0,8,1,0
N165_COMMAND n165_c8,unified-check,0,8,1,0
N165_COMMAND n165_c9,source-hir,0,1,0,0
N165_COMMAND n165_c10,source-ssa,0,2,0,0
N165_COMMAND n165_c11,source-machine,0,3,0,0
N165_COMMAND n165_c12,typed-hir,0,1,1,0
N165_COMMAND n165_c13,typed-ssa,0,2,1,0
N165_COMMAND n165_c14,typed-machine,0,3,1,0
N165_COMMAND n165_c15,typed-fnir,0,4,1,0
N165_COMMAND n165_c16,hir-ssa,1,2,0,0
N165_COMMAND n165_c17,ssa-machine,2,3,0,0
N165_COMMAND n165_c18,machine-build,3,5,0,0
N165_COMMAND n165_c19,fnir-machine,2,3,0,0
N165_COMMAND n165_c20,fnir-build,2,5,0,0
N165_COMMAND n165_c21,link,0,9,0,0
N165_COMMAND n165_c22,link37,0,9,0,0
.section .data
n165_commands:
.quad n165_c0; .long 0,5,1,0
.quad n165_c1; .long 0,7,1,0
.quad n165_c2; .long 0,7,1,0
.quad n165_c3; .long 0,6,1,0
.quad n165_c4; .long 0,6,1,0
.quad n165_c5; .long 0,5,1,1
.quad n165_c6; .long 0,7,1,1
.quad n165_c7; .long 0,8,1,0
.quad n165_c8; .long 0,8,1,0
.quad n165_c9; .long 0,1,0,0
.quad n165_c10; .long 0,2,0,0
.quad n165_c11; .long 0,3,0,0
.quad n165_c12; .long 0,1,1,0
.quad n165_c13; .long 0,2,1,0
.quad n165_c14; .long 0,3,1,0
.quad n165_c15; .long 0,4,1,0
.quad n165_c16; .long 1,2,0,0
.quad n165_c17; .long 2,3,0,0
.quad n165_c18; .long 3,5,0,0
.quad n165_c19; .long 2,3,0,0
.quad n165_c20; .long 2,5,0,0
.quad n165_c21; .long 0,9,0,0
.quad n165_c22; .long 0,9,0,0
.quad 0
.section .bss
.ifndef KRU_IMAGE_ONLY
n179_path: .skip 4096
n179_argv: .skip 56
.endif
n165_from: .skip 4
n165_mode: .skip 4
n165_typed: .skip 4
n165_run: .skip 4

.ifndef KRU_IMAGE_ONLY
.include "compiler/native_driver/auto184.S"
.endif

.section .rodata
n294_cmd: .asciz "cfg-native"
n294_ssa_cmd: .asciz "emit-cfg-ssa"
n294_opt: .asciz "--cfg-native"
n294_ssa_opt: .asciz "--cfg-ssa"

.section .rodata
n295_alloc_cmd: .asciz "emit-cfg-alloc"
n295_alloc_opt: .asciz "--cfg-alloc"
n295_stack_opt: .asciz "--stack-only"

.section .rodata
n297_cmd: .asciz "emit-cfg-loops"
n297_opt: .asciz "--cfg-loops"
