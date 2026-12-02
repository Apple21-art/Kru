/* Kru R75. Linux x86_64 native command driver. Freestanding, handwritten
 * syscall-only entrypoint; GNU as/ld only originate the development image.
 * The released ELF is a SHA-pinned R0-materializable machine-code seed.
 * For safe direct builds: hash pinned image AND source bundles with first-party scalar
 * SHA-256, run fused native compiler, atomically publish output.
 * All production command dispatch, import resolution and repair are native.
 */
.intel_syntax noprefix
.global _start
.section .text
_start:
    mov rbx,rsp
    mov r12,[rbx]
    lea r13,[rbx+8]
    lea r14,[r13+r12*8+8]
    mov dword ptr [rip+elffd],-1
    mov dword ptr [rip+objfd],-1
    mov dword ptr [rip+linkinputfd],-1
    /* Installation paths are resolved exactly once for every command. */
    mov eax,89
    lea rdi,[rip+proc_self]
    lea rsi,[rip+rootpath]
    mov edx,3072
    syscall
    test rax,rax
    js fail78
    lea r8,[rip+rootpath]
    lea r9,[r8+rax]
    mov byte ptr [r9],0
165:
    cmp r9,r8
    jbe fail78
    dec r9
    cmp byte ptr [r9],'/'
    jne 165b
    mov byte ptr [r9],0
.ifndef KRU_IMAGE_ONLY
    call native_support_dispatch
    call native165_developer_dispatch
.endif
    jmp native165_dispatch
fail78:
    mov edi,2
    lea rsi,[rip+err78]
    mov edx,err78_end-err78
    jmp verification_exit
.ifdef KRU_IMAGE_ONLY
image_only_unsupported:
    mov edi,2
    lea rsi,[rip+err_deployment]
    mov edx,err_deployment_end-err_deployment
    jmp verification_exit
.endif
fail_hash_mismatch:
    mov edi,2
    lea rsi,[rip+err_hash]
    mov edx,err_hash_end-err_hash
    jmp verification_exit
fail_verify_io:
    mov edi,2
    lea rsi,[rip+err_verify_io]
    mov edx,err_verify_io_end-err_verify_io
verification_exit:
    mov eax,1
    syscall
    mov edi,78
    jmp exit_now
fail3:
    lea rsi,[rip+err3]
    mov edx,err3_end-err3
reject_input:
    mov edi,2
    mov eax,1
    syscall
    mov edi,3
exit_now:
    cmp dword ptr [rip+n165_temp_active],0
    je 165f
    push rdi
    call n165_unlink_temp
    pop rdi
165: mov eax,60
    syscall
    hlt

.ifndef KRU_IMAGE_ONLY
/* R94 native numerical command path. Protects exactly the pinned binaries
 * and source images needed for execution, not an unrelated bootstrap cache.
 * Arguments/operation families match runtime/numeric4x/stream.sh.
 * No heap, host language, dynamic linker, kernel crypto or resident daemon.
 */
numeric_usage:
    lea rsi,[rip+err_numeric_usage]
    mov edx,err_numeric_usage_end-err_numeric_usage
    jmp reject_input
numeric_entry:
    cmp r12,5
    jb numeric_usage
    cmp r12,6
    ja numeric_usage
    mov rdi,[r13+16]          /* operation */
    lea rsi,[rip+op_f64_sum]
    call streq
    test eax,eax
    jnz .n_sum
    mov rdi,[r13+16]
    lea rsi,[rip+op_i32_sum]
    call streq
    test eax,eax
    jnz .n_sum
    mov rdi,[r13+16]
    lea rsi,[rip+op_i32_add]
    call streq
    test eax,eax
    jnz .n_pair
    mov rdi,[r13+16]
    lea rsi,[rip+op_f64_add]
    call streq
    test eax,eax
    jnz .n_pair
    mov rdi,[r13+16]
    lea rsi,[rip+op_f64_mul]
    call streq
    test eax,eax
    jnz .n_pair
    mov rdi,[r13+16]
    lea rsi,[rip+op_f64_dot]
    call streq
    test eax,eax
    jz numeric_usage
.n_pair:
    cmp r12,6
    jne numeric_usage
    mov dword ptr [rip+numeric_two_inputs],1
    mov rdi,[r13+40]
    jmp .n_out
.n_sum:
    cmp r12,5
    jne numeric_usage
    mov rdi,[r13+32]
.n_out:
    lea rsi,[rip+outpath]
    mov edx,3072
    call strcopy
    test eax,eax
    jz fail3
    lea rdi,[rip+outpath]
    call check_output
    test eax,eax
    jz fail3
    mov rdi,[r13+24]
    call numeric_input_check
    test eax,eax
    jz fail3
    cmp dword ptr [rip+numeric_two_inputs],0
    je .n_sources_ok
    mov rdi,[r13+32]
    call numeric_input_check
    test eax,eax
    jz fail3
.n_sources_ok:
    cmp dword ptr [rip+numeric_mode],41
    jne .n_42
    lea rdi,[rip+numericpath]
    lea rsi,[rip+suffix_numeric41_prebuilt]
    call root_join
    lea rsi,[rip+suffix_numeric41_binary]
    call numeric_select_image
    lea rdi,[rip+numericpath]
    lea rsi,[rip+.pin_numeric41_binary]
    call verify_numeric_pin
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+suffix_numeric41_bundle]
    call root_join
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+.pin_numeric41_bundle]
    call verify_numeric_pin
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+suffix_numeric41_image]
    call root_join
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+.pin_numeric41_image]
    call verify_numeric_pin
    jmp .n_pins_done
.n_42:
    lea rdi,[rip+numericpath]
    lea rsi,[rip+suffix_numeric42_prebuilt]
    call root_join
    lea rsi,[rip+suffix_numeric42_binary]
    call numeric_select_image
    lea rdi,[rip+numericpath]
    lea rsi,[rip+.pin_numeric42_binary]
    call verify_numeric_pin
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+suffix_numeric42_bundle]
    call root_join
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+.pin_numeric42_bundle]
    call verify_numeric_pin
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+suffix_numeric42_image]
    call root_join
    lea rdi,[rip+pathbuf]
    lea rsi,[rip+.pin_numeric42_image]
    call verify_numeric_pin
.n_pins_done:
    /* Output is a randomized O_EXCL temporary in the same directory.
     * Rename publishes only fully successful results. */
    lea rdi,[rip+outpath]
    lea rsi,[rip+tmppath]
    mov edx,3072
    call strcopy
    test eax,eax
    jz fail3
    lea rdi,[rip+tmppath]
    call strlen
    test eax,eax
    jz fail3
    cmp eax,3040                 /* leave room for full suffix */
    ja fail3
    lea r8,[rdi+rax]
    lea rsi,[rip+tempsuffix]
.n_suffix:
    mov al,[rsi]
    mov [r8],al
    inc r8
    inc rsi
    test al,al
    jnz .n_suffix
    mov eax,318
    lea rdi,[rip+nonce]
    mov esi,8
    xor edx,edx
    syscall
    cmp eax,8
    jne fail3
    lea rdi,[rip+tmppath]
    call strlen
    lea rdi,[rdi+rax-16]
    mov rax,[rip+nonce]              /* strlen must not replace the nonce */
    mov ecx,16
    lea rdx,[rip+hexdigits]
.n_hex:
    mov r8,rax
    and r8d,15
    mov r8b,[rdx+r8]
    mov [rdi],r8b
    shr rax,4
    inc rdi
    dec ecx
    jnz .n_hex
    lea rdi,[rip+tmppath]
    call open_scratch
    test eax,eax
    js fail3
    mov [rip+tmpfd],eax
    mov eax,57                 /* fork */
    syscall
    test eax,eax
    js numeric_cleanup_fail
    jz .n_child
    mov [rip+pid],eax
.n_wait:
    mov eax,61                 /* wait4 */
    mov edi,[rip+pid]
    lea rsi,[rip+childstatus]
    xor edx,edx
    xor r10d,r10d
    syscall
    cmp eax,-4
    je .n_wait
    test eax,eax
    js numeric_cleanup_fail
    mov eax,[rip+childstatus]
    test eax,eax
    jnz .n_child_failed
    mov eax,5                  /* fstat temporary output fd */
    mov edi,[rip+tmpfd]
    lea rsi,[rip+statbuf]
    syscall
    test eax,eax
    js numeric_cleanup_fail
    mov eax,91                 /* fchmod */
    mov edi,[rip+tmpfd]
    mov esi,0644
    syscall
    test eax,eax
    js numeric_cleanup_fail
    mov eax,3
    mov edi,[rip+tmpfd]
    syscall
    lea rdi,[rip+outpath]
    call check_output
    test eax,eax
    jz numeric_cleanup_fail
    mov eax,264                /* renameat */
    mov edi,-100
    lea rsi,[rip+tmppath]
    mov edx,-100
    lea r10,[rip+outpath]
    syscall
    test eax,eax
    js numeric_cleanup_fail
    xor edi,edi
    jmp exit_now
.n_child:
    mov eax,33                 /* dup2(temp, stdout) */
    mov edi,[rip+tmpfd]
    mov esi,1
    syscall
    test eax,eax
    js fail78
    lea rdi,[rip+numericpath]
    lea rsi,[rip+numeric_exec_args]
    mov [rsi],rdi
    mov rax,[r13+16]
    mov [rsi+8],rax
    mov rax,[r13+24]
    mov [rsi+16],rax
    cmp dword ptr [rip+numeric_two_inputs],0
    je .n_exec
    mov rax,[r13+32]
    mov [rsi+24],rax
.n_exec:
    mov rdx,r14
    mov eax,59
    syscall
    jmp fail78
.n_child_failed:
    /* Preserve exited child error status (e.g. Kru panic 101). */
    mov ebx,eax
    test ebx,127
    jnz .n_signal
    shr ebx,8
    jmp .n_error_exit
.n_signal:
    and ebx,127
    add ebx,128
.n_error_exit:
    mov eax,263
    mov edi,-100
    lea rsi,[rip+tmppath]
    xor edx,edx
    syscall
    mov edi,ebx
    jmp exit_now
numeric_cleanup_fail:
    mov eax,263
    mov edi,-100
    lea rsi,[rip+tmppath]
    xor edx,edx
    syscall
    jmp fail3

/* Verify/reconstruct the pinned native numerical image without a shell. */
numeric_select_image:
    lea rdi,[rip+support_desc_numeric42]
    cmp dword ptr [rip+numeric_mode],41
    jne 1f
    lea rdi,[rip+support_desc_numeric41]
1:  lea rsi,[rip+numericpath]
    call n165_ensure
    ret

/* Input must be a regular file and must not be a symlink. */
numeric_input_check:
    mov rsi,rdi
    mov eax,257
    mov edi,-100
    mov edx,0xa0800             /* O_NOFOLLOW, O_NONBLOCK, O_CLOEXEC */
    xor r10d,r10d
    syscall
    test eax,eax
    js .n_input_bad
    mov r9d,eax
    mov eax,5
    mov edi,r9d
    lea rsi,[rip+statbuf]
    syscall
    mov r10d,eax
    mov eax,3
    mov edi,r9d
    syscall
    test r10d,r10d
    js .n_input_bad
    mov eax,[rip+statbuf+24]
    and eax,0xf000
    cmp eax,0x8000
    jne .n_input_bad
    mov eax,1
    ret
.n_input_bad:
    xor eax,eax
    ret
verify_numeric_pin:
    call verify_file
    test eax,eax
    js fail_verify_io
    jz fail_hash_mismatch
    ret

.endif
/* rdi executable path, esi input FD, edx output FD. fork/exec/wait. */
run_stage:
    mov [rip+stage_path],rdi
    mov [rip+stage_in],esi
    mov [rip+stage_out],edx
    mov eax,57
    syscall
    test eax,eax
    js .stage_fail
    jz .stage_child
    mov [rip+pid],eax
.stage_wait:
    mov eax,61
    mov edi,[rip+pid]
    lea rsi,[rip+childstatus]
    xor edx,edx
    xor r10d,r10d
    syscall
    cmp rax,-4
    je .stage_wait
    test eax,eax
    js .stage_fail
    cmp dword ptr [rip+childstatus],0
    jne .stage_fail
    mov eax,1
    ret
.stage_child:
    mov eax,33
    mov edi,[rip+stage_in]
    xor esi,esi
    syscall
    test rax,rax
    js fail78
    mov eax,33
    mov edi,[rip+stage_out]
    mov esi,1
    syscall
    test rax,rax
    js fail78
    mov rdi,[rip+stage_path]
    lea rsi,[rip+exec_args]
    mov [rsi],rdi
    mov qword ptr [rsi+8],0
    mov rdx,r14
    mov eax,59
    syscall
    jmp fail78
.stage_fail:
    xor eax,eax
    ret
rewind_fd:
    mov eax,8
    xor esi,esi
    xor edx,edx
    syscall
    ret
open_scratch:
    mov rsi,rdi
    mov eax,257
    mov edi,-100
    mov edx,0x200c2 /* O_RDWR | O_EXCL | O_CREAT | O_NOFOLLOW */
    mov r10d,0600
    syscall
    ret
temp_derive: /* rdi existing temp path, rsi dst, rdx suffix */
    push rsi
    mov r10,rdx
    mov rdx,3072
    call strcopy
    pop rsi
    lea rdi,[rsi]
    call strlen
    lea rdi,[rsi+rax]
.copy_extension:
    mov al,[r10]
    mov [rdi],al
    inc r10
    inc rdi
    test al,al
    jne .copy_extension
    ret
cleanup_scratch:
    cmp dword ptr [rip+elffd],0
    jl .next_obj
    lea rsi,[rip+elfpath]
    mov eax,263
    mov edi,-100
    xor edx,edx
    syscall
.next_obj:
    cmp dword ptr [rip+objfd],0
    jl .next_link
    lea rsi,[rip+objpath]
    mov eax,263
    mov edi,-100
    xor edx,edx
    syscall
.next_link:
    cmp dword ptr [rip+linkinputfd],0
    jl .end_cleanup
    lea rsi,[rip+linkinputpath]
    mov eax,263
    mov edi,-100
    xor edx,edx
    syscall
.end_cleanup:
    ret

/* rdi s1 rsi s2 -> eax bool (also used for fixed env prefix). */
streq:
    mov al,[rdi]
    cmp al,[rsi]
    jne .no
    test al,al
    je .yes
    inc rdi
    inc rsi
    jmp streq
.yes:
    mov eax,1
    ret
.no:
    xor eax,eax
    ret
prefix_eq:
    mov al,[rsi]
    test al,al
    je .p_yes
    cmp al,[rdi]
    jne .p_no
    inc rsi
    inc rdi
    jmp prefix_eq
.p_yes:
    mov eax,1
    ret
.p_no:
    xor eax,eax
    ret
strlen:
    xor eax,eax
.loop:
    cmp byte ptr [rdi+rax],0
    je .end
    inc eax
    cmp eax,3072
    jae .toolong
    jmp .loop
.end:
    ret
.toolong:
    xor eax,eax
    ret
strcopy: /* rdi src, rsi dst, edx capacity */
    xor eax,eax
.next:
    cmp eax,edx
    jae .copy_bad
    mov r8b,[rdi+rax]
    mov [rsi+rax],r8b
    inc eax
    test r8b,r8b
    jnz .next
    mov eax,1
    ret
.copy_bad:
    xor eax,eax
    ret
root_join: /* rdi dst, rsi suffix, root in rootpath */
    push rdi
    mov r9,rsi
    lea rsi,[rip+rootpath]
.loop_root:
    mov al,[rsi]
    test al,al
    je .loop_suffix
    mov [rdi],al
    inc rdi
    inc rsi
    jmp .loop_root
.loop_suffix:
    mov al,[r9]
    mov [rdi],al
    inc rdi
    inc r9
    test al,al
    jnz .loop_suffix
    pop rdi
    ret
check_kru_suffix:
    call strlen
    cmp eax,4
    jb .suffix_bad
    lea rsi,[rdi+rax-4]
    lea rdi,[rip+ext_kru]
    xchg rdi,rsi
    call streq
    ret
.suffix_bad:
    xor eax,eax
    ret
check_output:
    /* Existing outputs must be regular, never a directory or symlink. */
    mov rsi,rdi
    mov edi,-100
    lea rdx,[rip+statbuf]
    mov r10d,256     /* AT_SYMLINK_NOFOLLOW */
    mov eax,262
    syscall
    cmp eax,-2
    je .okay
    test eax,eax
    js .output_bad
    mov eax,dword ptr [rip+statbuf+24]
    and eax,0xf000
    cmp eax,0x8000
    jne .output_bad
    cmp dword ptr [rip+source_identity_valid],0
    je .okay
    mov rax,[rip+statbuf]
    cmp rax,[rip+source_device]
    jne .okay
    mov rax,[rip+statbuf+8]
    cmp rax,[rip+source_inode]
    je .output_bad
.okay:
    mov eax,1
    ret
.output_bad:
    xor eax,eax
    ret

/* First-party streaming verification. eax: 1=match, 0=mismatch, -1=I/O.
 * All bytes are read; EINTR retries. No kernel crypto or external verifier.
 */
verify_file:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov [rip+expected_digest],rsi
    mov rbx,rdi
    mov eax,257
    mov edi,-100
    mov rsi,rbx
    mov edx,0xa0800               /* O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK */
    xor r10d,r10d
    syscall
    test eax,eax
    js .verify_error
    mov r13d,eax
    mov eax,5
    mov edi,r13d
    lea rsi,[rip+statbuf]
    syscall
    test eax,eax
    js .verify_close_error
    mov eax,dword ptr [rip+statbuf+24]
    and eax,0xf000
    cmp eax,0x8000
    jne .verify_close_error
    lea rdi,[rip+sha_context]
    call kru_sha256_init
.verify_read:
    xor eax,eax
    mov edi,r13d
    lea rsi,[rip+hashbuf]
    mov edx,16384
    syscall
    cmp rax,-4                    /* EINTR, no input consumed */
    je .verify_read
    test rax,rax
    js .verify_close_error
    jz .verify_finish
    lea rdi,[rip+sha_context]
    lea rsi,[rip+hashbuf]
    mov rdx,rax
    call kru_sha256_update
    test eax,eax
    jz .verify_close_error
    jmp .verify_read
.verify_finish:
    lea rdi,[rip+sha_context]
    lea rsi,[rip+digestbuf]
    call kru_sha256_final
    lea rsi,[rip+digestbuf]
    mov rdi,[rip+expected_digest]
    mov ecx,32
    repe cmpsb
    setz bl
    mov eax,3
    mov edi,r13d
    syscall
    movzx eax,bl
    jmp .verify_done
.verify_close_error:
    mov eax,3
    mov edi,r13d
    syscall
.verify_error:
    mov eax,-1
.verify_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.include "compiler/native_driver/commands165.S"
.include "compiler/native_driver/pipeline165.S"
.include "compiler/native_driver/support165.S"
.ifndef KRU_IMAGE_ONLY
.include "compiler/native_driver/developer165.S"
.endif
.ifndef KRU_IMAGE_ONLY
.set KRU_SHA_DISPATCH,1
.endif
.include "compiler/native_driver/sha256.S"
.section .rodata
proc_self: .asciz "/proc/self/exe"
cmd_version: .asciz "version"
cmd_dash_version: .asciz "--version"
version_text:
.ifdef KRU_IMAGE_ONLY
 .ascii "Kru R180 experimental (image-only deployment; first-party machine-code toolchain)\n"
.else
 .ascii "Kru R284 native compiler (opt-in typed SSA Machine ALU/PHI blocks)\n"
.endif
version_text_end:
.ifndef KRU_IMAGE_ONLY
cmd_numeric: .asciz "numeric"
cmd_numeric41: .asciz "numeric41"
op_f64_sum: .asciz "f64-sum"
op_i32_sum: .asciz "i32-sum"
op_f64_add: .asciz "f64-add"
op_f64_mul: .asciz "f64-mul"
op_f64_dot: .asciz "f64-dot"
op_i32_add: .asciz "i32-add"
suffix_numeric41_prebuilt: .asciz "/runtime/prebuilt/kru-numeric41.elf"
suffix_numeric41_binary: .asciz "/build/bootstrap/kru-numeric41.elf"
suffix_numeric41_bundle: .asciz "/runtime/numeric41/kru_numeric41_cli.bundle.hex"
suffix_numeric41_image: .asciz "/runtime/numeric41/kru_numeric41_cli.elf.hex"
suffix_numeric42_prebuilt: .asciz "/runtime/prebuilt/kru-numeric42.elf"
suffix_numeric42_binary: .asciz "/build/bootstrap/kru-numeric42.elf"
suffix_numeric42_bundle: .asciz "/runtime/numeric42/kru_numeric42_cli.bundle.hex"
suffix_numeric42_image: .asciz "/runtime/numeric42/kru_numeric42_cli.elf.hex"
.pin_numeric41_binary: .byte 0x1f, 0x2b, 0x0f, 0x68, 0xf1, 0xc4, 0x50, 0x33, 0x0a, 0x26, 0x46, 0xad, 0xeb, 0xaa, 0xe2, 0x6d, 0xd5, 0xfc, 0xe8, 0x27, 0x69, 0x94, 0x6c, 0x02, 0xb1, 0xb7, 0xe2, 0x44, 0x36, 0xd9, 0x94, 0xd0
.pin_numeric41_bundle: .byte 0xcd, 0x49, 0x39, 0xc9, 0xc6, 0x69, 0xc4, 0x37, 0xa0, 0x93, 0x44, 0xe7, 0x6d, 0x4d, 0x56, 0x81, 0xc3, 0x1f, 0xc5, 0xa8, 0x75, 0xfc, 0xb6, 0xfb, 0xa5, 0x7f, 0xd7, 0x1e, 0x1f, 0x4a, 0xbd, 0x89
.pin_numeric41_image: .byte 0xf3, 0xe5, 0x82, 0xe4, 0xc7, 0x69, 0x0e, 0x1a, 0x6e, 0xf4, 0xb7, 0xd0, 0x23, 0xe4, 0xf0, 0x3d, 0xe6, 0x84, 0x65, 0x28, 0x20, 0x4d, 0xf8, 0xad, 0x6b, 0x70, 0x33, 0x98, 0x67, 0x9e, 0x0d, 0x11
.pin_numeric42_binary: .byte 0xaa, 0x22, 0xe5, 0x74, 0x2e, 0xb8, 0x2b, 0x45, 0xed, 0xcc, 0x44, 0x5f, 0xdf, 0x06, 0x4f, 0xdd, 0x5f, 0x1a, 0x70, 0xdd, 0x41, 0xd2, 0x11, 0xc0, 0x15, 0x50, 0x81, 0xd5, 0x1d, 0x67, 0x98, 0x21
.pin_numeric42_bundle: .byte 0xc5, 0x77, 0x33, 0x5d, 0x33, 0x62, 0xda, 0x62, 0x6c, 0xf6, 0x49, 0x43, 0xcd, 0x03, 0x30, 0x51, 0xf8, 0x9b, 0xdf, 0x68, 0xa5, 0x88, 0x77, 0x24, 0x3e, 0x1c, 0xc0, 0xc3, 0x4e, 0xd2, 0x60, 0x30
.pin_numeric42_image: .byte 0x44, 0xa8, 0xfc, 0x1d, 0x4f, 0xbb, 0x74, 0xa0, 0x3c, 0xb9, 0xfd, 0x37, 0x9a, 0x4e, 0x8c, 0xb3, 0xa6, 0x3a, 0x2f, 0x41, 0x36, 0xab, 0xa9, 0xac, 0xe5, 0xed, 0x7d, 0x77, 0x0f, 0x48, 0x76, 0x58
.endif
cmd_fast: .asciz "fast-build"
cmd_build: .asciz "build"
cmd_object: .asciz "object"
env_unfused: .asciz "KRU_FUSED=0"
env_files: .asciz "KRU_STAGE_FLOW=files"
ext_kru: .asciz ".kru"
.ifndef KRU_IMAGE_ONLY

.endif
suffix_fused: .asciz "/compiler/prebuilt/kru-fused74.elf"
.ifndef KRU_IMAGE_ONLY
suffix_front_bundle: .asciz "/compiler/frontend/source37.bundle.hex"
suffix_ssa_bundle: .asciz "/compiler/ssa/ssa37.bundle.hex"
suffix_machine_bundle: .asciz "/compiler/machine/machine37.bundle.hex"
.endif
suffix_object_bin: .asciz "/compiler/prebuilt/kru-elf-object34.elf"
.ifndef KRU_IMAGE_ONLY
suffix_object_bundle: .asciz "/compiler/object/elf-object34.bundle.hex"
.endif
suffix_link_bin: .asciz "/compiler/prebuilt/kru-elf-link37.elf"
.ifndef KRU_IMAGE_ONLY
suffix_link_bundle: .asciz "/compiler/link/elf-link37.bundle.hex"
.endif
ext_elf: .asciz ".source-elf"
ext_obj: .asciz ".link-object"
ext_link: .asciz ".link-input"
hexdigits: .ascii "0123456789abcdef"
tempsuffix: .asciz ".kru-tmp-0000000000000000"
err78: .ascii "Kru: pinned compiler verification failed\n"
err78_end:
err_hash: .ascii "Kru: SHA-256 hash mismatch (pin mismatch)\n"
err_hash_end:
err_verify_io: .ascii "Kru: unable to read pinned file for SHA-256 verification\n"
err_verify_io_end:
.ifdef KRU_IMAGE_ONLY
err_deployment: .ascii "Kru: image-only deployment: unsupported command, imports, debug mode or missing image; use the full kit for recovery\n"
err_deployment_end:
.endif
err3: .ascii "kru: native command rejected input\n"
err3_end:
.ifndef KRU_IMAGE_ONLY
err_numeric_usage: .ascii "usage: kru numeric OP IN [IN2] OUT\n  f64-sum, i32-sum: one input\n  f64-add, f64-mul, f64-dot, i32-add: two inputs\n"
err_numeric_usage_end:
.endif
/* Pins injected from compiler/pins.sh in the development-only build script. */
.pin_fused: .byte 0x0f, 0xbc, 0x01, 0x25, 0x12, 0x46, 0xc4, 0xa6, 0x7f, 0xff, 0xa2, 0xe9, 0x5c, 0xfe, 0x7d, 0x52, 0x14, 0x91, 0xa6, 0x7b, 0x34, 0xcd, 0x6f, 0x57, 0x5f, 0xc3, 0x67, 0xb4, 0xe8, 0x4a, 0x1d, 0x8b
.ifndef KRU_IMAGE_ONLY
.pin_front: .byte 0xbb, 0xfe, 0x5f, 0xfb, 0x82, 0x7b, 0xc2, 0x37, 0xad, 0x0c, 0xdc, 0x4d, 0x5b, 0xbe, 0xf9, 0xbb, 0x46, 0xfc, 0x72, 0x8b, 0x72, 0x1d, 0x19, 0xd7, 0xd8, 0x38, 0xf4, 0x8c, 0x43, 0x19, 0x34, 0x30
.pin_ssa: .byte 0x4f, 0x97, 0x74, 0x95, 0xfa, 0x49, 0x7d, 0x7c, 0x35, 0x82, 0x23, 0x81, 0x87, 0x39, 0x78, 0xc9, 0xae, 0x57, 0xc5, 0x5b, 0x6b, 0xf9, 0x41, 0x81, 0x97, 0xa0, 0x78, 0xa6, 0x9a, 0xbd, 0x22, 0x83
.pin_machine: .byte 0x87, 0x56, 0x70, 0xed, 0x60, 0x4a, 0x27, 0xfc, 0xf3, 0x0b, 0xf4, 0xc8, 0xd1, 0x48, 0x3b, 0x0f, 0x8f, 0xf0, 0xcc, 0x30, 0xa5, 0x23, 0xe5, 0x6f, 0x2c, 0x8b, 0xe7, 0x15, 0xf2, 0x65, 0x68, 0x38
.endif
.pin_object_bin: .byte 0x93, 0x86, 0x14, 0x7d, 0x56, 0xe0, 0x15, 0xa8, 0xbb, 0xbd, 0xd2, 0xd0, 0x4d, 0xf3, 0xe4, 0xe8, 0x11, 0xe3, 0xb4, 0x88, 0x06, 0x4e, 0xbb, 0xd5, 0x86, 0x15, 0x00, 0x1c, 0x09, 0x1e, 0x92, 0x1a
.ifndef KRU_IMAGE_ONLY
.pin_object_bundle: .byte 0xcd, 0x46, 0x73, 0xd7, 0x02, 0x17, 0x3d, 0xc8, 0x66, 0xc8, 0x41, 0xf6, 0xe5, 0xa2, 0x2b, 0xcf, 0x4f, 0xdd, 0x3e, 0x68, 0xf9, 0x03, 0xe8, 0x4d, 0xb8, 0xd2, 0x24, 0x72, 0x8b, 0x42, 0x11, 0x15
.endif
.pin_link_bin: .byte 0xe4, 0x29, 0xef, 0x44, 0x82, 0x4d, 0x99, 0x5a, 0xd0, 0xf9, 0xad, 0xec, 0x98, 0x9e, 0xfd, 0x83, 0xc1, 0xec, 0xb9, 0xf5, 0x2e, 0x5b, 0x36, 0xc9, 0xd1, 0xdb, 0x2e, 0xc8, 0xba, 0x23, 0x9a, 0x46
.ifndef KRU_IMAGE_ONLY
.pin_link_bundle: .byte 0x56, 0xd2, 0xd8, 0xe2, 0x75, 0xfd, 0xb6, 0x50, 0x53, 0x99, 0x93, 0x42, 0x69, 0xee, 0x40, 0xe3, 0x00, 0x84, 0xd8, 0xcf, 0x38, 0xb8, 0x7d, 0x3e, 0xc4, 0x97, 0xd8, 0x99, 0x8a, 0xbc, 0x14, 0xbc
.endif
.section .data
pin_fused: .quad .pin_fused
.ifndef KRU_IMAGE_ONLY
pin_front_bundle: .quad .pin_front
pin_ssa_bundle: .quad .pin_ssa
pin_machine_bundle: .quad .pin_machine
.endif
pin_object_bin: .quad .pin_object_bin
.ifndef KRU_IMAGE_ONLY
pin_object_bundle: .quad .pin_object_bundle
.endif
pin_link_bin: .quad .pin_link_bin
.ifndef KRU_IMAGE_ONLY
pin_link_bundle: .quad .pin_link_bundle
.endif
link_header: .ascii "KRULNK35"
             .long 1,0,0
expected_digest: .quad 0
.section .bss
.balign 16
.ifndef KRU_IMAGE_ONLY
numericpath: .skip 4096
numeric_exec_args: .skip 40
numeric_mode: .skip 4
numeric_two_inputs: .skip 4
.endif
rootpath: .skip 4096
pathbuf: .skip 4096
outpath: .skip 4096
tmppath: .skip 4096
elfpath: .skip 4096
objpath: .skip 4096
linkinputpath: .skip 4096
objectpath: .skip 4096
linkpath: .skip 4096
build_mode: .skip 4
elffd: .skip 4
objfd: .skip 4
obj_size: .skip 4
linkinputfd: .skip 4
stage_path: .skip 8
stage_in: .skip 4
stage_out: .skip 4
scanbuf: .skip 8192
import_leading: .long 0
import_prefix: .long 0
hashbuf: .skip 16384
.balign 8
sha_context: .skip 112
digestbuf: .skip 32
statbuf: .skip 256
nonce: .skip 8
srcfd: .skip 4
tmpfd: .skip 4
pid: .skip 4
childstatus: .skip 4
exec_args: .skip 16
.ifndef KRU_IMAGE_ONLY

.endif

.section .rodata
scan_newlines: .fill 16,1,10
.section .bss
.balign 8
source_device: .skip 8
source_inode: .skip 8
source_identity_valid: .skip 4
