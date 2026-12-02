/* R184 native register-capacity fallback, integrated into the first-party
 * compiler pipeline. No extra compiler process on the successful narrow path.
 * Assembly-only, Linux x86-64, no library/host compiler in production.
 */
.section .text
n184_start_capture:
    cmp dword ptr [rip+n184_auto],0
    jz 1f
    mov eax,319                  /* memfd_create */
    lea rdi,[rip+n184_diagname]
    mov esi,1                    /* close on exec */
    syscall
    test eax,eax
    js fail78
    mov [rip+n184_diagfd],eax
1:  ret
n184_child_capture:
    cmp dword ptr [rip+n184_auto],0
    jz 1f
    mov eax,33                   /* dup2 captured stderr, child only */
    mov edi,[rip+n184_diagfd]
    mov esi,2
    syscall
    test eax,eax
    js fail78
1:  ret
/* R187: retry on the precise register-capacity diagnostic, or on an
 * undefined-name diagnostic which the wide source compiler can resolve as
 * a first-party builtin (e.g. putc). The wide compiler remains authoritative:
 * it must fully parse and verify the source; failures preserve narrow errors
 * and never publish output. No fallback process on successful compilations. */
n184_check_capacity:
    cmp dword ptr [rip+n184_auto],0
    je .L184_check_no
    cmp dword ptr [rip+n165_stage_status],1
    jne .L184_check_no
    mov eax,8                   /* lseek diagnostic memfd */
    mov edi,[rip+n184_diagfd]
    xor esi,esi
    xor edx,edx
    syscall
    test rax,rax
    js .L184_check_no
    xor eax,eax
    mov edi,[rip+n184_diagfd]
    lea rsi,[rip+n184_diagbuf]
    mov edx,8192
    syscall
    test rax,rax
    jle .L184_check_no
    mov r9,rax
    lea rsi,[rip+n184_capacity]
    mov edx,n184_capacity_end-n184_capacity
    call n184_diag_contains
    test eax,eax
    jnz .L184_check_yes
    /* R238: the narrow compiler can only index 256 functions. A developer
     * configured wide backend gets the same transactional fallback used for
     * register capacity, without reserving any extra resources in the CLI.
     */
    lea rsi,[rip+n238_fn_capacity]
    mov edx,n238_fn_capacity_end-n238_fn_capacity
    call n184_diag_contains
    test eax,eax
    jnz .L238_fn_fallback_yes
    lea rsi,[rip+n184_undefined]
    mov edx,n184_undefined_end-n184_undefined
    call n184_diag_contains
    test eax,eax
    jnz .L184_check_yes
    /* R219: the narrow frontend reports unknown wide-native intrinsics
     * as functions, not variables. Retry using the pinned wide compiler;
     * only publish an output if the wide compiler validates everything. */
    lea rsi,[rip+n219_undefined_fn]
    mov edx,n219_undefined_fn_end-n219_undefined_fn
    call n184_diag_contains
    test eax,eax
    jnz .L184_check_yes
    lea rsi,[rip+n184_typename]
    mov edx,n184_typename_end-n184_typename
    call n184_diag_contains
    test eax,eax
    jnz .L184_check_yes
    lea rsi,[rip+n184_syntax]
    mov edx,n184_syntax_end-n184_syntax
    call n184_diag_contains
    test eax,eax
    jnz .L184_check_yes
.ifdef KRU_R309_CAPACITY
    cmp dword ptr [rip+r309_check_legacy],1
    je r309_prior_register_failure
.endif
.L184_check_no:
    xor eax,eax
    ret
.L238_fn_fallback_yes:
    mov dword ptr [rip+n238_function_fallback],1
.L184_check_yes:
    mov eax,1
    ret
/* r9=valid diagnostic length, rsi=literal, edx=literal size.
 * Bounds-checked substring search; only executed on a failed narrow stage. */
n184_diag_contains:
    cmp r9,rdx
    jb .L184_search_none
    lea rdi,[rip+n184_diagbuf]
    mov rcx,r9
.L184_search_loop:
    push rsi
    push rdi
    push rcx
    mov ecx,edx
    repe cmpsb
    pop rcx
    pop rdi
    pop rsi
    je .L184_search_found
    inc rdi
    dec rcx
    cmp rcx,rdx
    jae .L184_search_loop
.L184_search_none:
    xor eax,eax
    ret
.L184_search_found:
    mov eax,1
    ret
n184_fallback:
    /* The normal pipeline already validated file and output identities and
       created a private temporary. Remove it before staging a wide output. */
    call n165_unlink_temp
    lea rdi,[rip+outpath]
    lea rsi,[rip+tmppath]
    lea rdx,[rip+n184_tempsuffix]
    call temp_derive
    lea rdi,[rip+tmppath]
    call n165_randomize
    /* Verify the wide emitter using the same pin as explicit wide-build. */
    lea rdi,[rip+n179_path]
    lea rsi,[rip+n179_suffix]
    call root_join
    lea rdi,[rip+n179_path]
    lea rsi,[rip+n179_pin]
    call verify_numeric_pin
    lea rax,[rip+n179_path]
    mov [rip+n184_wideargv],rax
    mov rax,[rip+n165_input]
    mov [rip+n184_wideargv+8],rax
    lea rax,[rip+tmppath]
    mov [rip+n184_wideargv+16],rax
    mov qword ptr [rip+n184_wideargv+24],0
    mov eax,57                  /* fork, only on confirmed capacity */
    syscall
    test eax,eax
    js n184_wide_failed
    jz n184_wide_child
    mov [rip+n184_childpid],eax
    call n184_wait
    test eax,eax
    jz .L293_verified_stage
    /* Only unified-build/unified-check may attempt the independently
     * verified IR32 source backend, and only on a *normal* compiler
     * rejection. Signals, exec failures, and infrastructure errors are
     * not treated as language fallback conditions. */
    cmp dword ptr [rip+n293_dual_fallback],1
    jne n184_wide_failed
    cmp dword ptr [rip+n293_ir32_attempted],0
    jne n184_wide_failed
    cmp eax,1
    jb n184_wide_failed
    cmp eax,3
    ja n184_wide_failed
    mov dword ptr [rip+n293_ir32_attempted],1
    mov eax,263                 /* private candidate must be clean */
    mov edi,-100
    lea rsi,[rip+tmppath]
    xor edx,edx
    syscall
    lea rax,[rip+n293_ir32_option]
    mov [rip+n184_wideargv+24],rax
    mov qword ptr [rip+n184_wideargv+32],0
    mov eax,57
    syscall
    test eax,eax
    js n184_wide_failed
    jz n184_wide_child
    mov [rip+n184_childpid],eax
    call n184_wait
    test eax,eax
    jnz n184_wide_failed
.L293_verified_stage:
    /* Regular nonempty ELF only; no symlink or empty output. */
    mov eax,262
    mov edi,-100
    lea rsi,[rip+tmppath]
    lea rdx,[rip+statbuf]
    mov r10d,256
    syscall
    test eax,eax
    js n184_wide_failed
    mov eax,[rip+statbuf+24]
    and eax,0xf000
    cmp eax,0x8000
    jne n184_wide_failed
    cmp qword ptr [rip+statbuf+48],0
    je n184_wide_failed
    cmp dword ptr [rip+n165_mode],8
    je n184_check_success
    lea rdi,[rip+outpath]
    call check_output
    test eax,eax
    jz n184_wide_failed
    mov eax,316                  /* renameat2 RENAME_NOREPLACE */
    mov edi,-100
    lea rsi,[rip+tmppath]
    mov edx,-100
    lea r10,[rip+outpath]
    mov r8d,1
    syscall
    test eax,eax
    js n184_wide_failed
.ifdef KRU_R311_LAYOUT
    cmp byte ptr [rip+r311_compact_enabled],0
    je .L311_wide_reported
    mov eax,1
    mov edi,2
    lea rsi,[rip+r311_wide_notice]
    mov edx,r311_wide_notice_end-r311_wide_notice
.ifdef KRU_R313_SPEED
    cmp byte ptr [rip+r313_speed_enabled],0
    je .L313_write_notice
    lea rsi,[rip+r313_wide_notice]
    mov edx,r313_wide_notice_end-r313_wide_notice
.L313_write_notice:
.endif
    syscall
.L311_wide_reported:
.endif
    cmp dword ptr [rip+n293_ir32_attempted],1
    jne .L293_no_notice
    mov eax,1
    mov edi,2
    lea rsi,[rip+n293_notice]
    mov edx,n293_notice_end-n293_notice
    syscall
.L293_no_notice:
    cmp dword ptr [rip+n165_run],0
    jne n165_execute             /* preserve run exit/argument semantics */
    xor edi,edi
    jmp exit_now
n184_check_success:
    mov eax,263                 /* check never publishes an executable */
    mov edi,-100
    lea rsi,[rip+tmppath]
    xor edx,edx
    syscall
    mov eax,1
    mov edi,1
    lea rsi,[rip+n165_checktext]
    mov edx,n165_checktext_end-n165_checktext
    syscall
    xor edi,edi
    jmp exit_now
n184_wide_failed:
    mov eax,263                  /* unlink failed private wide output */
    mov edi,-100
    lea rsi,[rip+tmppath]
    xor edx,edx
    syscall
    /* On a source function-capacity retry, preserve the wide backend's
     * accurate diagnostic (rather than showing the narrow 256-function cap). */
    cmp dword ptr [rip+n238_function_fallback],0
    jne .L238_skip_narrow_diagnostic
    call n184_flush_diag
.L238_skip_narrow_diagnostic:
    mov edi,[rip+n165_stage_status]
    test edi,edi
    jnz exit_now
    jmp fail3
n184_wide_child:
    /* The larger-function fallback uses the wide compiler's own precise
     * diagnostics when it fails, and emits nothing if successful. */
    cmp dword ptr [rip+n238_function_fallback],0
    jne .L238_wide_exec
    /* Keep fallback diagnostics transactional too: an unsuccessful wide
     * retry must not prepend its generic error to the original narrow
     * diagnostic. Explicit wide-build still prints its own errors. */
    mov eax,319                 /* private memfd_create for wide stderr */
    lea rdi,[rip+n184_diagname]
    mov esi,1
    syscall
    test eax,eax
    js .L184_child_fail
    mov edi,eax
    mov esi,2
    mov eax,33                  /* dup2 wide stderr to isolated memfd */
    syscall
    test eax,eax
    js .L184_child_fail
.L238_wide_exec:
    mov eax,59                  /* execve of pinned native wide backend */
    lea rdi,[rip+n179_path]
    lea rsi,[rip+n184_wideargv]
    mov rdx,r14
    syscall
.L184_child_fail:
    mov edi,126
    jmp exit_now
n184_wait:
    mov eax,61                  /* wait4 */
    mov edi,[rip+n184_childpid]
    lea rsi,[rip+n184_waitstatus]
    xor edx,edx
    xor r10d,r10d
    syscall
    cmp eax,-4
    je n184_wait
    test eax,eax
    js 1f
    mov eax,[rip+n184_waitstatus]
    mov edx,eax
    and edx,127
    jnz 2f
    shr eax,8
    and eax,255
    ret
2:  lea eax,[rdx+128]
    ret
1:  mov eax,126
    ret
n184_flush_diag:
    cmp dword ptr [rip+n184_auto],0
    je 3f
    mov eax,8
    mov edi,[rip+n184_diagfd]
    xor esi,esi
    xor edx,edx
    syscall
    test rax,rax
    js 3f
1:  xor eax,eax
    mov edi,[rip+n184_diagfd]
    lea rsi,[rip+n184_diagbuf]
    mov edx,8192
    syscall
    cmp eax,-4
    je 1b
    test eax,eax
    jle 3f
    mov r8,rax
    lea r9,[rip+n184_diagbuf]
2:  mov eax,1
    mov edi,2
    mov rsi,r9
    mov rdx,r8
    syscall
    cmp rax,-4
    je 2b
    test eax,eax
    jle 3f
    add r9,rax
    sub r8,rax
    jnz 2b
    jmp 1b
3:  ret
.section .rodata
n293_ir32_option: .asciz "--wide-native"
n293_notice: .ascii "Kru unified-build: verified wide-native IR32 source route selected (not full SSA replacement)\n"
n293_notice_end:
n184_diagname: .asciz "kru-capacity-diagnostics"
n184_capacity: .ascii "compiler capacity: maximum 254 virtual registers per function"
n184_capacity_end:
n238_fn_capacity: .ascii "compiler capacity: maximum 256 functions"
n238_fn_capacity_end:
n184_undefined: .ascii "undefined variable"
n184_undefined_end:
n219_undefined_fn: .ascii "undefined function"
n219_undefined_fn_end:
n184_typename: .ascii "unknown or unsupported type"
n184_typename_end:
n184_syntax: .ascii "invalid or unsupported syntax"
n184_syntax_end:
n184_tempsuffix: .asciz ".kru-wide-0000000000000000"
.section .bss
n184_auto: .skip 4
n238_function_fallback: .skip 4
n184_diagfd: .skip 4
n184_childpid: .skip 4
n184_waitstatus: .skip 4
n184_wideargv: .skip 40
n293_dual_fallback: .skip 4
n293_ir32_attempted: .skip 4
n184_diagbuf: .skip 8192

.ifdef KRU_R309_CAPACITY
.section .text
/* A successful compact frontend replay can expose a later failure, such
   as the 511-record limit. Determine whether the R308 frontend would have
   selected the existing wide compiler. Keep both diagnostics isolated.
   Only a normal stage rejection enters here, before object publication. */
r309_prior_register_failure:
    mov dword ptr [rip+r309_check_legacy],0
    mov edi,[rip+r309_compat_input]
    call rewind_fd
    test rax,rax
    js .L184_check_no
    lea rdi,[rip+support_desc_source]
    lea rsi,[rip+n165_stagepath]
    call n165_ensure
    /* Allocate private output first. A failed memfd allocation keeps the
       original diagnostic and can never authorize a fallback. */
    call .L309_private_fd
    test eax,eax
    js .L184_check_no
    mov [rip+r309_compat_output],eax
    call .L309_private_fd
    test eax,eax
    js .L309_only_output
    mov edi,[rip+n184_diagfd]
    push rdi
    mov [rip+n184_diagfd],eax
    lea rdi,[rip+n165_stagepath]
    lea rcx,[rip+n165_stageargv]
    mov [rcx],rdi
    lea rax,[rip+n165_typedflag]
    mov [rcx+8],rax
    mov qword ptr [rcx+16],0
    mov esi,[rip+r309_compat_input]
    mov edx,[rip+r309_compat_output]
    call run_stage_args
    test eax,eax
    jnz .L309_no_match
    cmp dword ptr [rip+n165_stage_status],1
    jne .L309_no_match
    mov eax,17                      /* pread64: read the private diagnostic */
    mov edi,[rip+n184_diagfd]
    lea rsi,[rip+n184_diagbuf]
    mov edx,8192
    xor r10d,r10d
    syscall
    test rax,rax
    jle .L309_no_match
    mov r9,rax
    lea rsi,[rip+n184_capacity]
    mov edx,n184_capacity_end-n184_capacity
    call n184_diag_contains
    jmp .L309_restore
.L309_no_match:
    xor eax,eax
.L309_restore:
    pop rdx
    mov edi,[rip+n184_diagfd]
    mov [rip+n184_diagfd],edx
    push rax
    mov eax,3
    syscall
    mov dword ptr [rip+n165_stage_status],1
    jmp .L309_close_output
.L309_only_output:
    push 0
.L309_close_output:
    mov eax,3
    mov edi,[rip+r309_compat_output]
    syscall
    pop rax
    ret
.L309_private_fd:
    mov eax,319
    lea rdi,[rip+n184_diagname]
    mov esi,1
    syscall
    ret
.section .bss
.balign 4
r309_compat_input: .skip 4
r309_check_legacy: .skip 4
r309_compat_output: .skip 4
.endif
