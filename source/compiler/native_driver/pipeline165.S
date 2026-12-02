/* R165 native pipeline. Anonymous stage files avoid shared cache state; only a
 * same-directory, exclusive random file is renamed to the caller's output. */
.section .text
native165_compile:
    cmp r12,3
    jb native165_usage_error
    mov rax,[r13+16]
    mov [rip+n165_input],rax
    cmp dword ptr [rip+n165_from],0
    jne 1f
    mov rdi,rax
    call check_kru_suffix
    test eax,eax
    jz native165_usage_error
1:  mov rdi,[rip+n165_input]
    call n165_open_input
    mov [rip+n165_currentfd],eax
    cmp dword ptr [rip+n165_from],0
    jne 160f
    cmp qword ptr [rip+statbuf+48],16777216
    ja n165_source_too_large
160: mov rax,[rip+statbuf]
    mov [rip+source_device],rax
    mov rax,[rip+statbuf+8]
    mov [rip+source_inode],rax
    mov dword ptr [rip+source_identity_valid],1
    mov dword ptr [rip+n165_argindex],0
    mov dword ptr [rip+n165_ephemeral],0
    cmp dword ptr [rip+n165_run],0
    jne n165_parse_run
    cmp dword ptr [rip+n165_mode],8
    je n165_parse_check
    cmp dword ptr [rip+n165_mode],5
    jb n165_parse_export
    cmp r12,4
    ja native165_usage_error
    je n165_explicit_output
    mov rdi,[rip+n165_input]
    lea rsi,[rip+outpath]
    mov edx,3072
    call strcopy
    test eax,eax
    jz fail3
    lea rdi,[rip+outpath]
    call strlen
    sub rax,4
    mov byte ptr [rdi+rax],0
    jmp n165_output_ready
n165_parse_export:
    cmp r12,4
    jne native165_usage_error
n165_explicit_output:
    mov rdi,[r13+24]
    lea rsi,[rip+outpath]
    mov edx,3072
    call strcopy
    test eax,eax
    jz fail3
    jmp n165_output_ready
n165_parse_check:
    cmp r12,3
    jne native165_usage_error
    mov dword ptr [rip+n165_ephemeral],1
    jmp n165_temp_output
n165_parse_run:
    mov ebx,3
    cmp r12,3
    je n165_default_run
    mov rdi,[r13+24]
    lea rsi,[rip+n165_dashdash]
    call streq
    test eax,eax
    jnz n165_default_run
    mov rdi,[r13+24]
    lea rsi,[rip+outpath]
    mov edx,3072
    call strcopy
    test eax,eax
    jz fail3
    mov ebx,4
    jmp n165_run_tail
n165_default_run:
    mov dword ptr [rip+n165_ephemeral],1
    push rbx
    call n165_random_output
    pop rbx
n165_run_tail:
    cmp rbx,r12
    je n165_output_ready
    mov rdi,[r13+rbx*8]
    lea rsi,[rip+n165_dashdash]
    call streq
    test eax,eax
    jz native165_usage_error
    inc ebx
    mov [rip+n165_argindex],ebx
    mov rax,r12
    sub rax,rbx
    cmp rax,240
    ja native165_usage_error
    jmp n165_output_ready
n165_temp_output:
    call n165_random_output
n165_output_ready:
    lea rdi,[rip+outpath]
    call check_output
    test eax,eax
    jz n165_bad_output
    call n165_create_temp
.ifndef KRU_IMAGE_ONLY
    /* Capture before resolver too, so diagnostic FD is initialized on every
       potential failure path (including a failing import resolver). */
    call n184_start_capture
.endif
    /* Source input is resolved by the independently pinned native resolver.
       The original inode remains the protected source identity. */
    cmp dword ptr [rip+n165_from],0
    jne n165_begin_pipeline
    call n165_has_imports
    test eax,eax
    jz n165_begin_pipeline
.ifdef KRU_IMAGE_ONLY
    jmp image_only_unsupported
.else
    .ifdef KRU_R308_STDLIB
    lea rdi,[rip+n165_resolverpath]
    lea rsi,[rip+r308_resolver_suffix]
    call root_join
    lea rdi,[rip+n165_resolverpath]
    lea rsi,[rip+r308_resolver_pin]
    call verify_numeric_pin
    .else
    lea rdi,[rip+support_desc_resolver]
    lea rsi,[rip+n165_resolverpath]
    call n165_ensure
    .endif
    call n165_memfd
    mov [rip+n165_nextfd],eax
    lea rax,[rip+n165_resolverpath]
    mov [rip+n165_stageargv],rax
    lea rax,[rip+rootpath]
    mov [rip+n165_stageargv+8],rax
    mov rax,[rip+n165_input]
    mov [rip+n165_stageargv+16],rax
    mov qword ptr [rip+n165_stageargv+24],0
    lea rdi,[rip+n165_resolverpath]
    mov esi,[rip+n165_currentfd]
    mov edx,[rip+n165_nextfd]
    lea rcx,[rip+n165_stageargv]
    call run_stage_args
    test eax,eax
    jz n165_pipeline_fail
    call n165_advance
.endif
n165_begin_pipeline:
.ifdef KRU_R309_CAPACITY
    /* Retain the resolved input for compatibility checking on a normal
       compiler rejection. n165_advance leaves earlier descriptors open. */
    cmp dword ptr [rip+n165_from],0
    jne .L309_input_recorded
    mov eax,[rip+n165_currentfd]
    mov [rip+r309_compat_input],eax
    mov eax,[rip+n184_auto]
    mov [rip+r309_check_legacy],eax
.L309_input_recorded:
.endif
    /* Fused source builds remain the warm fast path; explicit debugging knobs
       select the very same independently pinned standalone stages. */
    cmp dword ptr [rip+n165_from],0
    jne n165_hir
    cmp dword ptr [rip+n165_mode],5
    jb n165_source
    cmp dword ptr [rip+n165_mode],8
    je n165_source
    mov rbx,r14
1:  mov rdi,[rbx]
    test rdi,rdi
    jz n165_fused
    lea rsi,[rip+env_unfused]
    call streq
    test eax,eax
    jnz n165_debug_flow
    mov rdi,[rbx]
    lea rsi,[rip+env_files]
    call streq
    test eax,eax
    jnz n165_debug_flow
    mov rdi,[rbx]
    lea rsi,[rip+n165_envfiles]
    call streq
    test eax,eax
    jnz n165_debug_flow
    add rbx,8
    jmp 1b
n165_debug_flow:
.ifdef KRU_IMAGE_ONLY
    jmp image_only_unsupported
.else
    jmp n165_source
.endif
n165_fused:
    /* Preserve source-bundle integrity even when using the fused image. */
.ifndef KRU_IMAGE_ONLY
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+suffix_front_bundle]
    call root_join
    lea rdi,[rip+pathbuf]
    mov rsi,[rip+pin_front_bundle]
    call n165_verify
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+suffix_ssa_bundle]
    call root_join
    lea rdi,[rip+pathbuf]
    mov rsi,[rip+pin_ssa_bundle]
    call n165_verify
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+suffix_machine_bundle]
    call root_join
    lea rdi,[rip+pathbuf]
    mov rsi,[rip+pin_machine_bundle]
    call n165_verify
.endif
.ifdef KRU_R309_CAPACITY
    lea rdi,[rip+n165_stagepath]
    lea rsi,[rip+r309_fused_suffix]
    call root_join
    lea rdi,[rip+n165_stagepath]
    lea rsi,[rip+r309_fused_pin]
    call verify_numeric_pin
.else
    call native_ensure_fused
    mov rdi,rax
    lea rsi,[rip+n165_stagepath]
    call n165_copy_stagepath
.endif
    xor ecx,ecx
.ifdef KRU_R311_LAYOUT
    call r311_machine_flag
.endif
    call n165_stage
    jmp n165_elf
n165_source:
.ifdef KRU_R309_CAPACITY
    lea rdi,[rip+n165_stagepath]
    lea rsi,[rip+r309_source_suffix]
    call root_join
    lea rdi,[rip+n165_stagepath]
    lea rsi,[rip+r309_source_pin]
    call verify_numeric_pin
.else
    lea rdi,[rip+support_desc_source]
    lea rsi,[rip+n165_stagepath]
    call n165_ensure
.endif
    xor ecx,ecx
    cmp dword ptr [rip+n165_typed],0
    je 1f
    lea rcx,[rip+n165_typedflag]
1:  call n165_stage
    mov dword ptr [rip+n165_from],1
n165_hir:
    cmp dword ptr [rip+n165_from],1
    jne n165_ssa
    cmp dword ptr [rip+n165_mode],1
    je n165_publish
.ifdef KRU_R309_CAPACITY
    call r309_select_ssa
.else
    lea rdi,[rip+support_desc_ssa]
    lea rsi,[rip+n165_stagepath]
    call n165_ensure
.endif
    xor ecx,ecx
    cmp dword ptr [rip+n165_mode],4
    jne 1f
    lea rcx,[rip+n165_fnirflag]
1:  call n165_stage
    cmp dword ptr [rip+n165_mode],4
    je n165_publish
    mov dword ptr [rip+n165_from],2
n165_ssa:
    cmp dword ptr [rip+n165_from],2
    jne n165_machine
    cmp dword ptr [rip+n165_mode],2
    je n165_publish
.ifdef KRU_R309_CAPACITY
    call r309_select_ssa
.else
    lea rdi,[rip+support_desc_ssa]
    lea rsi,[rip+n165_stagepath]
    call n165_ensure
.endif
    xor ecx,ecx
    call n165_stage
    mov dword ptr [rip+n165_from],3
n165_machine:
    /* Machine export is verified by the backend before publication. */
.ifdef KRU_R310_ACCUMULATOR
    lea rdi,[rip+n165_stagepath]
    lea rsi,[rip+r310_machine_suffix]
    call root_join
    lea rdi,[rip+n165_stagepath]
    lea rsi,[rip+r309_machine_pin]
    call verify_numeric_pin
.else
    lea rdi,[rip+support_desc_machine]
    lea rsi,[rip+n165_stagepath]
    call n165_ensure
.endif
    cmp dword ptr [rip+n165_mode],3
    jne 1f
    mov eax,[rip+n165_currentfd]
    mov [rip+n165_machinefd],eax
    xor ecx,ecx
    call n165_stage
    mov eax,[rip+n165_machinefd]
    mov [rip+n165_currentfd],eax
    jmp n165_publish
1:  xor ecx,ecx
.ifdef KRU_R311_LAYOUT
    call r311_machine_flag
.endif
    call n165_stage
n165_elf:
.ifdef KRU_R309_CAPACITY
    mov dword ptr [rip+r309_check_legacy],0
.endif
    cmp dword ptr [rip+n165_mode],8
    je n165_check_done
.ifdef KRU_R311_LAYOUT
    /* Compact source builds already have the exact one-object link layout.
       Every call/branch displacement is finalized by the Machine emitter. */
    cmp byte ptr [rip+r311_compact_enabled],0
    jne n165_publish
.endif
    cmp dword ptr [rip+n165_mode],6
    jb n165_publish
    lea rdi,[rip+support_desc_object]
    lea rsi,[rip+n165_stagepath]
    call n165_ensure
    xor ecx,ecx
    call n165_stage
    cmp dword ptr [rip+n165_mode],6
    je n165_publish
    /* One object uses the same framing as public link (up to 8 objects). */
    mov dword ptr [rip+n165_linkcount],1
    mov eax,[rip+n165_currentfd]
    mov [rip+n165_linkfds],eax
    call n165_frame_link
    jmp n165_publish
n165_check_done:
.ifndef KRU_IMAGE_ONLY
    call n184_flush_diag
.endif
    call n165_unlink_temp
    mov eax,1
    mov edi,1
    lea rsi,[rip+n165_checktext]
    mov edx,n165_checktext_end-n165_checktext
    syscall
    xor edi,edi
    jmp exit_now
/* Stage runner takes optional argv[1] flag in rcx. */
n165_stage:
    mov [rip+n165_flag],rcx
    call n165_memfd
    mov [rip+n165_nextfd],eax
    lea rax,[rip+n165_stagepath]
    mov [rip+n165_stageargv],rax
    mov rax,[rip+n165_flag]
    mov [rip+n165_stageargv+8],rax
    mov qword ptr [rip+n165_stageargv+16],0
    lea rdi,[rip+n165_stagepath]
    mov esi,[rip+n165_currentfd]
    mov edx,[rip+n165_nextfd]
    lea rcx,[rip+n165_stageargv]
    call run_stage_args
    test eax,eax
    jz n165_pipeline_fail
n165_advance:
    mov eax,[rip+n165_nextfd]
    mov [rip+n165_currentfd],eax
    mov edi,eax
    call rewind_fd
    test rax,rax
    js n165_pipeline_fail
    ret
/* Detect only a line-leading lexical use token; carry scanner state across
 * reads so imports cannot hide at an 8192-byte boundary. */
n165_has_imports:
    xor r8d,r8d
    mov r9d,1
    mov dword ptr [rip+n165_first_chunk],1
1:  xor eax,eax
    mov edi,[rip+n165_currentfd]
    lea rsi,[rip+scanbuf]
    mov edx,8192
    syscall
    cmp rax,-4
    je 1b
    test rax,rax
    js fail3
    jz 8f
    lea rdi,[rsi+rax]
    cmp dword ptr [rip+n165_first_chunk],0
    je .Limports_chunk_ready
    mov dword ptr [rip+n165_first_chunk],0
    cmp rax,3
    jb .Limports_chunk_ready
    cmp byte ptr [rsi],0xef
    jne .Limports_chunk_ready
    cmp byte ptr [rsi+1],0xbb
    jne .Limports_chunk_ready
    cmp byte ptr [rsi+2],0xbf
    jne .Limports_chunk_ready
    add rsi,3
.Limports_chunk_ready:
2:  cmp rsi,rdi
    jae 1b
    test r9d,r9d
    jnz 11f
    lea rdx,[rsi+16]
    cmp rdx,rdi
    ja 11f
    movdqu xmm0,xmmword ptr [rip+scan_newlines]
    movdqu xmm1,xmmword ptr [rsi]
    pcmpeqb xmm1,xmm0
    pmovmskb edx,xmm1
    test edx,edx
    jnz 12f
    add rsi,16
    jmp 2b
12: bsf edx,edx
    add rsi,rdx
11: mov al,[rsi]
    inc rsi
    cmp al,10
    je 7f
    test r9d,r9d
    jz 2b
    cmp r8d,3
    je 6f
    cmp r8d,2
    je 5f
    cmp r8d,1
    je 4f
    cmp al,' '
    je 2b
    cmp al,9
    je 2b
    cmp al,13
    je 2b
    cmp al,11
    je 2b
    cmp al,12
    je 2b
    cmp al,'u'
    jne 3f
    mov r8d,1
    jmp 2b
3:  xor r9d,r9d
    jmp 2b
4:  cmp al,'s'
    jne 3b
    inc r8d
    jmp 2b
5:  cmp al,'e'
    jne 3b
    inc r8d
    jmp 2b
6:  cmp al,' '
    je 9f
    cmp al,9
    je 9f
    cmp al,13
    je 9f
    cmp al,11
    je 9f
    cmp al,12
    je 9f
    jmp 3b
7:  xor r8d,r8d
    mov r9d,1
    jmp 2b
8:  xor ebx,ebx
    jmp 10f
9:  mov ebx,1
10: mov edi,[rip+n165_currentfd]
    call rewind_fd
    test rax,rax
    js fail3
    mov eax,ebx
    ret
n165_ensure: /* descriptor, persistent destination */
    push rsi
    call native_ensure_image
    mov rdi,rax
    pop rsi
n165_copy_stagepath:
    mov edx,3072
    call strcopy
    test eax,eax
    jz fail78
    ret
n165_verify:
    call verify_file
    test eax,eax
    js fail_verify_io
    jz fail_hash_mismatch
    ret
n165_memfd:
    mov eax,319
    lea rdi,[rip+n165_memname]
    mov esi,1
    syscall
    test eax,eax
    js n165_pipeline_fail
    ret
n165_missing_input:
    lea rsi,[rip+n165_msg_missing_input]
    mov edx,n165_msg_missing_input_end-n165_msg_missing_input
    jmp reject_input
n165_nonregular_input:
    lea rsi,[rip+n165_msg_nonregular_input]
    mov edx,n165_msg_nonregular_input_end-n165_msg_nonregular_input
    jmp reject_input
n165_input_too_large:
    lea rsi,[rip+n165_msg_input_too_large]
    mov edx,n165_msg_input_too_large_end-n165_msg_input_too_large
    jmp reject_input
n165_source_too_large:
    lea rsi,[rip+n165_msg_source_too_large]
    mov edx,n165_msg_source_too_large_end-n165_msg_source_too_large
    jmp reject_input
n165_bad_output:
    lea rsi,[rip+n165_msg_bad_output]
    mov edx,n165_msg_bad_output_end-n165_msg_bad_output
    jmp reject_input
n165_bad_output_write:
    lea rsi,[rip+n165_msg_bad_output_write]
    mov edx,n165_msg_bad_output_write_end-n165_msg_bad_output_write
    jmp reject_input
n165_open_input: /* path -> eax fd, statbuf identity; regular and no symlinks */
    mov rsi,rdi
    mov eax,257
    mov edi,-100
    mov edx,0xa0800
    xor r10d,r10d
    syscall
    test eax,eax
    js n165_missing_input
    push rax
    mov edi,eax
    mov eax,5
    lea rsi,[rip+statbuf]
    syscall
    test eax,eax
    js n165_missing_input
    mov eax,[rip+statbuf+24]
    and eax,0xf000
    cmp eax,0x8000
    jne n165_nonregular_input
    cmp qword ptr [rip+statbuf+48],33554432
    ja n165_input_too_large
    pop rax
    ret
n165_random_output:
    mov rbx,r14
1:  mov rdi,[rbx]
    test rdi,rdi
    jz 3f
    lea rsi,[rip+n165_tmpdirenv]
    call prefix_eq
    test eax,eax
    jnz 2f
    add rbx,8
    jmp 1b
2:  mov rdi,[rbx]
    add rdi,7
    cmp byte ptr [rdi],0
    je 3f
    lea rsi,[rip+outpath]
    mov edx,3000
    call strcopy
    test eax,eax
    jz fail3
    lea rdi,[rip+outpath]
    call strlen
    lea rsi,[rdi+rax]
    lea rdi,[rip+n165_runfragment]
    mov edx,64
    call strcopy
    jmp 4f
3:  lea rdi,[rip+n165_runprefix]
    lea rsi,[rip+outpath]
    mov edx,3072
    call strcopy
4:  lea rdi,[rip+outpath]
    call n165_randomize
    ret
n165_create_temp:
    lea rdi,[rip+outpath]
    call strlen
    cmp eax,3000
    ja fail3
    lea rdi,[rip+outpath]
    lea rsi,[rip+tmppath]
    lea rdx,[rip+tempsuffix]
    call temp_derive
    lea rdi,[rip+tmppath]
    call n165_randomize
    mov eax,257
    mov edi,-100
    lea rsi,[rip+tmppath]
    mov edx,0xa00c2
    mov r10d,0600
    syscall
    test eax,eax
    js n165_bad_output_write
    mov [rip+tmpfd],eax
    mov dword ptr [rip+n165_temp_active],1
    ret
n165_randomize: /* rewrite last 16 chars with getrandom nonce */
    push rdi
    mov eax,318
    lea rdi,[rip+nonce]
    mov esi,8
    xor edx,edx
    syscall
    cmp rax,8
    jne fail3
    pop rdi
    call strlen
    lea rdi,[rdi+rax-16]
    mov rax,[rip+nonce]
    mov ecx,16
    lea rdx,[rip+hexdigits]
1:  mov r8,rax
    and r8d,15
    mov r8b,[rdx+r8]
    mov [rdi],r8b
    inc rdi
    shr rax,4
    loop 1b
    ret
n165_publish:
.ifndef KRU_IMAGE_ONLY
    call n184_flush_diag
.endif
    mov edi,[rip+n165_currentfd]
    call rewind_fd
    mov esi,[rip+n165_currentfd]
    mov edi,[rip+tmpfd]
    call n165_copy_fd
    test eax,eax
    jz n165_pipeline_fail
    mov eax,5
    mov edi,[rip+tmpfd]
    lea rsi,[rip+statbuf]
    syscall
    test eax,eax
    js n165_pipeline_fail
    cmp qword ptr [rip+statbuf+48],0
    je n165_pipeline_fail
    cmp dword ptr [rip+n165_mode],5
    je 1f
    cmp dword ptr [rip+n165_mode],7
    jne 2f
1:  mov eax,91
    mov edi,[rip+tmpfd]
    mov esi,0755
    syscall
    test eax,eax
    js n165_pipeline_fail
2:  lea rdi,[rip+outpath]
    call check_output
    test eax,eax
    jz n165_pipeline_fail
    /* Atomic no-clobber publication, even if another writer wins the race
     * between check_output and publication.  A failed attempt retains the
     * original destination and removes the private staging file. */
    mov eax,316                  /* renameat2 */
    mov edi,-100
    lea rsi,[rip+tmppath]
    mov edx,-100
    lea r10,[rip+outpath]
    mov r8d,1                    /* RENAME_NOREPLACE */
    syscall
    test rax,rax
    js n165_pipeline_fail
    mov dword ptr [rip+n165_temp_active],0
    mov eax,3
    mov edi,[rip+tmpfd]
    syscall
    mov dword ptr [rip+tmpfd],-1
    cmp dword ptr [rip+n165_run],0
    jne n165_execute
    xor edi,edi
    jmp exit_now
n165_execute:
    lea rax,[rip+outpath]
    mov [rip+n165_runargv],rax
    mov ebx,[rip+n165_argindex]
    mov ecx,1
    test ebx,ebx
    jz 2f
1:  cmp rbx,r12
    jae 2f
    mov rax,[r13+rbx*8]
    lea rdi,[rip+n165_runargv]
    mov [rdi+rcx*8],rax
    inc ebx
    inc ecx
    jmp 1b
2:  lea rdi,[rip+n165_runargv]
    mov qword ptr [rdi+rcx*8],0
    mov eax,57
    syscall
    test eax,eax
    js fail3
    jz 3f
    mov [rip+pid],eax
4:  mov eax,61
    mov edi,[rip+pid]
    lea rsi,[rip+childstatus]
    xor edx,edx
    xor r10d,r10d
    syscall
    cmp eax,-4
    je 4b
    test eax,eax
    js fail3
    cmp dword ptr [rip+n165_ephemeral],0
    je 5f
    mov eax,263
    mov edi,-100
    lea rsi,[rip+outpath]
    xor edx,edx
    syscall
5:  mov edi,[rip+childstatus]
    mov eax,edi
    and eax,127
    jnz 6f
    shr edi,8
    and edi,255
    test edi,edi
    jz exit_now
    jmp n165_report_program_status
6:  lea edi,[rax+128]
    jmp exit_now
3:  lea rdi,[rip+outpath]
    lea rsi,[rip+n165_runargv]
    mov rdx,r14
    mov eax,59
    syscall
    mov edi,126
    jmp exit_now
n165_report_program_status:
    /* An explicit successful build followed by a nonzero *program* exit is
       distinguishable from a compiler error, including status 1. */
    push rbx
    mov ebx,edi
    mov eax,1
    mov edi,2
    lea rsi,[rip+n165_run_exit_prefix]
    mov edx,n165_run_exit_prefix_end-n165_run_exit_prefix
    syscall
    mov eax,ebx
    lea rsi,[rip+n165_run_exit_digits+4]
    mov byte ptr [rsi],10
    mov ecx,10
.Lrun_decimal:
    xor edx,edx
    div ecx
    add dl,'0'
    dec rsi
    mov [rsi],dl
    test eax,eax
    jnz .Lrun_decimal
    lea rdx,[rip+n165_run_exit_digits+5]
    sub rdx,rsi
    mov eax,1
    mov edi,2
    syscall
    mov edi,ebx
    pop rbx
    jmp exit_now
n165_unlink_temp:
    mov dword ptr [rip+n165_temp_active],0
    mov eax,263
    mov edi,-100
    lea rsi,[rip+tmppath]
    xor edx,edx
    syscall
    ret
n165_pipeline_fail:
.ifndef KRU_IMAGE_ONLY
    call n184_check_capacity
    test eax,eax
    jnz n184_fallback
    call n184_flush_diag
.endif
    call n165_unlink_temp
    mov edi,[rip+n165_stage_status]
    test edi,edi
    jnz exit_now
    jmp fail3
/* Sequential native execution with explicit argv and exit status retention. */
run_stage_args:
    mov [rip+stage_path],rdi
    mov [rip+stage_in],esi
    mov [rip+stage_out],edx
    mov [rip+n165_execargv],rcx
    mov eax,57
    syscall
    test eax,eax
    js 5f
    jz 2f
    mov [rip+pid],eax
1:  mov eax,61
    mov edi,[rip+pid]
    lea rsi,[rip+childstatus]
    xor edx,edx
    xor r10d,r10d
    syscall
    cmp eax,-4
    je 1b
    test eax,eax
    js 5f
    mov eax,[rip+childstatus]
    test eax,eax
    jz 4f
    mov edi,eax
    and edi,127
    jnz 3f
    shr eax,8
    and eax,255
    mov [rip+n165_stage_status],eax
    xor eax,eax
    ret
3:  add edi,128
    mov [rip+n165_stage_status],edi
5:  xor eax,eax
    ret
4:  mov eax,1
    ret
2:  mov eax,33
    mov edi,[rip+stage_in]
    xor esi,esi
    syscall
    test eax,eax
    js fail78
    mov eax,33
    mov edi,[rip+stage_out]
    mov esi,1
    syscall
    test eax,eax
    js fail78
    /* dup2(old,new) is a no-op when old==new; explicitly clear CLOEXEC
       on standard descriptors so a caller may have closed stdin/stdout. */
    mov eax,72
    xor edi,edi
    mov esi,2
    xor edx,edx
    syscall
    test eax,eax
    js fail78
    mov eax,72
    mov edi,1
    mov esi,2
    xor edx,edx
    syscall
    test eax,eax
    js fail78
    /* Keep stage stderr recoverable for a capacity-triggered retry. */
.ifndef KRU_IMAGE_ONLY
    call n184_child_capture
.endif
    mov rdi,[rip+stage_path]
    mov rsi,[rip+n165_execargv]
    mov rdx,r14
    mov eax,59
    syscall
    jmp fail78
/* Copies complete regular input. Returns boolean; handles partial writes and
 * EINTR through sendfile rather than trusting one write/send operation. */
n165_copy_fd:
    mov [rip+n165_copyin],esi
    mov [rip+n165_copyout],edi
1:  mov eax,40
    mov edi,[rip+n165_copyout]
    mov esi,[rip+n165_copyin]
    xor edx,edx
    mov r10d,1048576
    syscall
    cmp rax,-4
    je 1b
    test rax,rax
    js 2f
    jnz 1b
    mov eax,1
    ret
2:  xor eax,eax
    ret
/* Public native linker validates all inputs before constructing KRULNK35. */
native165_link:
    cmp r12,4
    jb native165_usage_error
    cmp r12,11
    ja native165_usage_error
    mov eax,r12d
    sub eax,3
    mov [rip+n165_linkcount],eax
    mov rdi,[r13+16]
    lea rsi,[rip+outpath]
    mov edx,3072
    call strcopy
    test eax,eax
    jz fail3
    lea rdi,[rip+outpath]
    call check_output
    test eax,eax
    jz fail3
    xor ebx,ebx
1:  mov rdi,[r13+rbx*8+24]
    call n165_open_input
    lea rdi,[rip+n165_linkfds]
    mov [rdi+rbx*4],eax
    /* Reject output aliases for every input, including hard links. */
    mov rax,[rip+statbuf]
    mov [rip+source_device],rax
    mov rax,[rip+statbuf+8]
    mov [rip+source_inode],rax
    mov dword ptr [rip+source_identity_valid],1
    lea rdi,[rip+outpath]
    call check_output
    test eax,eax
    jz fail3
    inc ebx
    cmp ebx,[rip+n165_linkcount]
    jb 1b
    call n165_create_temp
    call n165_frame_link
    mov dword ptr [rip+n165_mode],7
    jmp n165_publish
n165_frame_link:
    call n165_memfd
    mov [rip+n165_framefd],eax
    mov eax,[rip+n165_linkcount]
    mov [rip+n165_frameheader+8],eax
    xor ebx,ebx
1:  lea rdi,[rip+n165_linkfds]
    mov edi,[rdi+rbx*4]
    mov eax,5
    lea rsi,[rip+statbuf]
    syscall
    test eax,eax
    js n165_pipeline_fail
    mov rax,[rip+statbuf+48]
    cmp rax,64
    jb n165_pipeline_fail
    cmp rax,33554432
    ja n165_pipeline_fail
    lea rdi,[rip+n165_frameheader+16]
    mov [rdi+rbx*4],eax
    inc ebx
    cmp ebx,[rip+n165_linkcount]
    jb 1b
    mov eax,1
    mov edi,[rip+n165_framefd]
    lea rsi,[rip+n165_frameheader]
    mov edx,[rip+n165_linkcount]
    lea edx,[rdx*4+16]
    syscall
    test eax,eax
    js n165_pipeline_fail
    xor ebx,ebx
2:  lea rdi,[rip+n165_linkfds]
    mov edi,[rdi+rbx*4]
    call rewind_fd
    lea rdi,[rip+n165_linkfds]
    mov esi,[rdi+rbx*4]
    mov edi,[rip+n165_framefd]
    call n165_copy_fd
    test eax,eax
    jz n165_pipeline_fail
    inc ebx
    cmp ebx,[rip+n165_linkcount]
    jb 2b
    mov edi,[rip+n165_framefd]
    call rewind_fd
    mov eax,[rip+n165_framefd]
    mov [rip+n165_currentfd],eax
.ifdef KRU_R311_LAYOUT
    lea rdi,[rip+n165_stagepath]
    lea rsi,[rip+r311_link_suffix]
    call root_join
    lea rdi,[rip+n165_stagepath]
    lea rsi,[rip+r309_link_pin]
    call verify_numeric_pin
    xor ecx,ecx
    cmp byte ptr [rip+r311_compact_enabled],0
    je .L311_link_stage
    lea rcx,[rip+r311_compact]
.L311_link_stage:
.else
    lea rdi,[rip+support_desc_link]
    lea rsi,[rip+n165_stagepath]
    call n165_ensure
    xor ecx,ecx
.endif
    call n165_stage
    ret
.section .rodata
n165_dashdash: .asciz "--"
n165_typedflag: .asciz "--typed"
n165_fnirflag: .asciz "--function-ir"
n165_envfiles: .asciz "KRU_NATIVE_FILES=1"
n165_memname: .asciz "kru-native-stage"
n165_tmpdirenv: .asciz "TMPDIR="
n165_run_exit_prefix: .ascii "kru: executed program exited with status "
n165_run_exit_prefix_end:
n165_msg_missing_input: .ascii "kru: cannot open input (missing, inaccessible, or symlinked)\n"
n165_msg_missing_input_end:
n165_msg_nonregular_input: .ascii "kru: input must be a regular file\n"
n165_msg_nonregular_input_end:
n165_msg_input_too_large: .ascii "kru: input exceeds the 32 MiB file limit\n"
n165_msg_input_too_large_end:
n165_msg_source_too_large: .ascii "kru: source exceeds the 16 MiB compiler limit\n"
n165_msg_source_too_large_end:
n165_msg_bad_output: .ascii "kru: output is invalid (directory, symlink, or input alias)\n"
n165_msg_bad_output_end:
n165_msg_bad_output_write: .ascii "kru: cannot create output (missing directory or insufficient permissions)\n"
n165_msg_bad_output_write_end:
n165_runfragment: .asciz "/kru-run-0000000000000000"
n165_runprefix: .asciz "/tmp/kru-run-0000000000000000"
n165_checktext: .ascii "Kru source/SSA/Machine checks passed\n"
n165_checktext_end:
.section .data
n165_frameheader: .ascii "KRULNK35"; .long 0,0; .space 32,0
.section .bss
n165_temp_active: .skip 4
n165_input: .skip 8
n165_flag: .skip 8
n165_execargv: .skip 8
n165_currentfd: .skip 4
n165_nextfd: .skip 4
n165_machinefd: .skip 4
n165_framefd: .skip 4
n165_linkcount: .skip 4
n165_linkfds: .skip 32
n165_copyin: .skip 4
n165_copyout: .skip 4
n165_argindex: .skip 4
n165_ephemeral: .skip 4
n165_stage_status: .skip 4
n165_resolverpath: .skip 4096
n165_stagepath: .skip 4096
n165_stageargv: .skip 32
n165_first_chunk: .long 0
n165_run_exit_digits: .skip 5
n165_runargv: .skip 2048

.ifdef KRU_R309_CAPACITY
.section .text
r309_select_ssa:
    lea rdi,[rip+n165_stagepath]
    lea rsi,[rip+r309_ssa_suffix]
    call root_join
    lea rdi,[rip+n165_stagepath]
    lea rsi,[rip+r309_ssa_pin]
    jmp verify_numeric_pin
.endif

.ifdef KRU_R311_LAYOUT
.section .rodata
.ifdef KRU_R313_SPEED
r313_speed: .asciz "--speed"
r313_wide_notice: .ascii "kru: --speed used the wide backend's native code and ELF layout\n"
r313_wide_notice_end:
.section .bss
r313_speed_enabled: .skip 1
.section .rodata
.endif
r311_link_suffix: .asciz "/kru-link"
r311_compact: .asciz "--compact"
r311_wide_notice: .ascii "kru: --compact used the wide backend's native ELF layout\n"
r311_wide_notice_end:
.section .bss
r311_compact_enabled: .skip 1
.section .text
.endif

.ifdef KRU_R311_LAYOUT
.section .text
r311_machine_flag:
    cmp byte ptr [rip+r311_compact_enabled],0
    je .L311_flag_done
    lea rcx,[rip+r311_compact]
.ifdef KRU_R313_SPEED
    cmp byte ptr [rip+r313_speed_enabled],0
    je .L311_flag_done
    lea rcx,[rip+r313_speed]
.endif
.L311_flag_done:
    ret
.endif
