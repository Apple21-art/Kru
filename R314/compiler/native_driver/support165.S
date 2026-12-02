.intel_syntax noprefix
/* R165 native bootstrap and runtime support. Linux x86-64 syscalls only.
 * Included into driver75.S. No runtime shell, Python, C or external utilities.
 * Descriptor ABI documented in tools/development/build_support165.py.
 */
.section .text
.ifndef KRU_IMAGE_ONLY
native_support_dispatch:
    push rbx
    push rbp
    push r15
    mov dword ptr [rip+sup_is_alias],0
    cmp r12,2
    jb .Lsup_unhandled
    mov rdi,[r13+8]
    lea rsi,[rip+sup_cmd_bootstrap]
    call streq
    test eax,eax
    jnz .Lsup_bootstrap_cmd
    mov rdi,[r13+8]
    lea rsi,[rip+sup_cmd_native_bootstrap]
    call streq
    test eax,eax
    jnz .Lsup_bootstrap_cmd
    mov rdi,[r13+8]
    lea rsi,[rip+sup_cmd_seedbuild]
    call streq
    test eax,eax
    jnz .Lsup_seedbuild
    mov rdi,[r13+8]
    lea rsi,[rip+sup_cmd_imagebuild]
    call streq
    test eax,eax
    jnz .Lsup_imagebuild
    mov rdi,[r13+8]
    lea rsi,[rip+sup_cmd_runtime]
    call streq
    test eax,eax
    jnz .Lsup_runtime
    mov rdi,[r13+8]
    call strlen
    cmp eax,8
    jbe .Lsup_unhandled
    mov ebx,eax
    mov rdi,[r13+8]
    lea rdi,[rdi+rax-7]
    lea rsi,[rip+sup_alias_suffix]
    call streq
    test eax,eax
    jz .Lsup_unhandled
    sub ebx,7
    cmp ebx,127
    ja .Lsup_unhandled
    mov rsi,[r13+8]
    lea rdi,[rip+sup_alias]
    mov ecx,ebx
    rep movsb
    mov byte ptr [rdi],0
    lea rdi,[rip+sup_alias]
    lea rsi,[rip+sup_numeric]
    call streq
    test eax,eax
    jz .Lsup_alias_name
    lea rdi,[rip+sup_numeric42]
    jmp .Lsup_alias_find
.Lsup_alias_name:
    lea rdi,[rip+sup_alias]
.Lsup_alias_find:
    mov rbx,[r13+16]
    mov dword ptr [rip+sup_is_alias],1
    jmp .Lsup_object_lookup
.Lsup_unhandled:
    xor eax,eax
    pop r15
    pop rbp
    pop rbx
    ret
.Lsup_runtime:
    cmp r12,3
    jb support_fail2
    mov rdi,[r13+16]
    lea rsi,[rip+sup_cmd_list]
    call streq
    test eax,eax
    jnz .Lsup_runtime_list
    mov rdi,[r13+16]
    lea rsi,[rip+sup_cmd_object]
    call streq
    test eax,eax
    jz support_fail2
    cmp r12,5
    jne support_fail2
    mov rdi,[r13+24]
    mov rbx,[r13+32]
.Lsup_object_lookup:
    mov [rip+sup_wanted],rdi
    lea rbp,[rip+support_runtime_table]
.Lsup_find_runtime:
    lea rax,[rip+support_runtime_table_end]
    cmp rbp,rax
    jae .Lsup_runtime_unknown
    mov rdi,[rbp]
    mov rsi,[rip+sup_wanted]
    call streq
    test eax,eax
    jnz .Lsup_runtime_found
    add rbp,48
    jmp .Lsup_find_runtime
.Lsup_runtime_unknown:
    cmp dword ptr [rip+sup_is_alias],1
    je .Lsup_unhandled
    jmp support_fail2
.Lsup_runtime_found:
    cmp dword ptr [rip+sup_is_alias],1
    jne .Lsup_runtime_arity_ok
    cmp r12,3
    jne support_fail2
.Lsup_runtime_arity_ok:
    call support_verify_registry
    mov [rip+sup_runtime_row],rbp
    call support_bootstrap_ready
    mov [rip+sup_runtime_output],rbx
    mov rbp,[rip+sup_runtime_row]
    lea rdi,[rip+sup_input_a]
    mov rsi,[rbp+8]
    call root_join
    lea rdi,[rip+sup_input_a]
    mov rsi,[rbp+24]
    call support_verify
    lea rdi,[rip+sup_input_b]
    mov rsi,[rbp+16]
    call root_join
    lea rdi,[rip+sup_input_b]
    mov rsi,[rbp+32]
    call support_verify
    lea rdi,[rip+sup_input_a]
    mov rsi,[rip+sup_runtime_output]
    call support_same_inode
    test eax,eax
    jnz support_fail3
    lea rdi,[rip+sup_input_b]
    mov rsi,[rip+sup_runtime_output]
    call support_same_inode
    test eax,eax
    jnz support_fail3
    mov rdi,[rip+sup_runtime_output]
    call support_output_begin
    lea rdi,[rip+sup_seedpath]
    lea rsi,[rip+sup_input_a]
    lea rdx,[rip+sup_name_r0]
    call support_builder
    lea rdi,[rip+sup_imagepath]
    lea rsi,[rip+sup_input_b]
    lea rdx,[rip+sup_name_r2]
    call support_builder
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_name_r0]
    call support_work_path
    lea rdi,[rip+sup_path_b]
    lea rsi,[rip+sup_name_r2]
    call support_work_path
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_path_b]
    call support_compare
    test eax,eax
    jz support_fail4
    lea rdi,[rip+sup_path_b]
    mov rbp,[rip+sup_runtime_row]
    mov rsi,[rbp+40]
    call support_verify
    lea rdi,[rip+sup_name_r2]
    mov esi,0644
    call support_publish
    jmp support_success
.Lsup_runtime_list:
    cmp r12,3
    jne support_fail2
    call support_verify_registry
    lea rbp,[rip+support_runtime_table]
.Lsup_list_loop:
    lea rax,[rip+support_runtime_table_end]
    cmp rbp,rax
    jae support_success
    mov rdi,[rbp]
    call strlen
    mov edx,eax
    mov rsi,[rbp]
    mov edi,1
    call support_write_all
    lea rsi,[rip+sup_newline]
    mov edx,1
    mov edi,1
    call support_write_all
    add rbp,48
    jmp .Lsup_list_loop
.Lsup_seedbuild:
    lea r15,[rip+sup_seedpath]
    jmp .Lsup_construct
.Lsup_imagebuild:
    lea r15,[rip+sup_imagepath]
.Lsup_construct:
    cmp r12,4
    jne support_fail2
    call support_bootstrap_ready
    mov rdi,[r13+16]
    call support_open_regular
    test eax,eax
    js support_fail3
    mov edi,eax
    mov eax,3
    syscall
    mov rdi,[r13+24]
    call support_output_begin
    /* Forbid replacing an input, including a hardlink alias. */
    mov rdi,[r13+16]
    mov rsi,[r13+24]
    call support_same_inode
    test eax,eax
    jnz support_fail3
    mov rdi,r15
    mov rsi,[r13+16]
    lea rdx,[rip+sup_name_result]
    call support_builder
    lea rdi,[rip+sup_name_result]
    mov esi,0755
    call support_publish
    jmp support_success
.Lsup_bootstrap_cmd:
    cmp r12,2
    jne support_fail2
    call support_fixedpoint
    call support_self_proof
    /* Verify all source pins, reconstruct/repair caches, retain release policy. */
    lea r15,[rip+support_descriptor_table]
.Lsup_boot_all:
    mov rdi,[r15]
    test rdi,rdi
    jz .Lsup_boot_done
    call native_ensure_image
    mov rdi,[r15]
    call support_cache_image
    add r15,8
    jmp .Lsup_boot_all
.Lsup_boot_done:
    mov edi,1
    lea rsi,[rip+sup_boot_success]
    mov edx,sup_boot_success_end-sup_boot_success
    call support_write_all
    jmp support_success
.endif

/* rdi descriptor -> rax verified absolute release image pathname.
 * Present corrupt release images fail closed. Missing ones are reconstructed
 * through pinned native R0/R2. No timestamp or persistent verification cache.
 */
native_ensure_image:
    xor esi,esi
    jmp .Lsup_ensure_entry
/* Fused fast builds already verify all three stage source bundles. Check
 * their unused R0 chunks only when recovering or explicitly bootstrapping. */
native_ensure_fused:
    lea rdi,[rip+support_desc_fused]
    mov esi,1
.Lsup_ensure_entry:
    push rbx
    push rbp
    push r15
    mov rbp,rdi
    mov r15d,esi
.ifndef KRU_IMAGE_ONLY
    test r15d,r15d
    jnz .Lsup_image_locate
    call support_verify_sources
.endif
.Lsup_image_locate:
    lea rdi,[rip+support_selected]
    mov rsi,[rbp]
    test rsi,rsi
    jz support_fail78
    call root_join
    lea rdi,[rip+support_selected]
    call support_probe
    cmp eax,-2
    je .Lsup_image_missing
    test eax,eax
    js support_fail78
    lea rdi,[rip+support_selected]
    mov rsi,[rbp+32]
    call support_verify
    jmp .Lsup_image_ready
.Lsup_image_missing:
.ifdef KRU_IMAGE_ONLY
    jmp support_fail78
.else
    test r15d,r15d
    jz .Lsup_image_repair
    call support_verify_sources
.Lsup_image_repair:
    mov rdi,rbp
    call support_reconstruct_release
.endif
.Lsup_image_ready:
    /* Enforce executable bit by fd, only after verifying immutable bytes. */
    lea rdi,[rip+support_selected]
    call support_open_regular
    test eax,eax
    js support_fail78
    mov ebx,eax
    test dword ptr [rip+sup_stat+24],0100
    jnz .Lsup_image_executable
    mov edi,ebx
    mov esi,0755
    mov eax,91
    syscall
    test eax,eax
    js support_fail78
.Lsup_image_executable:
    mov edi,ebx
    mov eax,3
    syscall
    lea rax,[rip+support_selected]
    pop r15
    pop rbp
    pop rbx
    ret

/* Backward-compatible repair entry: requested absolute path in rdi. */
native_support_repair_image:
    push rbx
    push rbp
    mov rbx,rdi
    lea rbp,[rip+support_descriptor_table]
.Lsup_repair_find:
    mov rax,[rbp]
    test rax,rax
    jz support_fail78
    lea rdi,[rip+sup_auxpath]
    mov rsi,[rax]
    call root_join
    mov rdi,rbx
    lea rsi,[rip+sup_auxpath]
    call streq
    test eax,eax
    jnz .Lsup_repair_got
    mov rax,[rbp]
    lea rdi,[rip+sup_auxpath]
    mov rsi,[rax+8]
    call root_join
    mov rdi,rbx
    lea rsi,[rip+sup_auxpath]
    call streq
    test eax,eax
    jnz .Lsup_repair_cache
    add rbp,8
    jmp .Lsup_repair_find
.Lsup_repair_cache:
    mov rdi,[rbp]
    call native_ensure_image
    mov rdi,[rbp]
    call support_cache_image
    jmp .Lsup_repair_return
.Lsup_repair_got:
    mov rdi,[rbp]
    call native_ensure_image
.Lsup_repair_return:
    mov rax,rbx
    pop rbp
    pop rbx
    ret

support_verify_sources: /* rbp descriptor, preserves rbp. */
    push rbx
    push r15
    mov rsi,[rbp+16]
    test rsi,rsi
    jz .Lsup_verify_bundle
    lea rdi,[rip+sup_auxpath]
    call root_join
    lea rdi,[rip+sup_auxpath]
    mov rsi,[rbp+40]
    call support_verify
.Lsup_verify_bundle:
    mov rsi,[rbp+24]
    test rsi,rsi
    jz .Lsup_verify_parts
    lea rdi,[rip+sup_auxpath]
    call root_join
    lea rdi,[rip+sup_auxpath]
    mov rsi,[rbp+48]
    call support_verify
.Lsup_verify_parts:
    mov r15,[rbp+64]
    mov ebx,[rbp+72]
.Lsup_verify_part_loop:
    test ebx,ebx
    jz .Lsup_sources_done
    lea rdi,[rip+sup_auxpath]
    mov rsi,[r15]
    call root_join
    lea rdi,[rip+sup_auxpath]
    mov rsi,[r15+8]
    call support_verify
    add r15,16
    dec ebx
    jmp .Lsup_verify_part_loop
.Lsup_sources_done:
    pop r15
    pop rbx
    ret

support_bootstrap_ready:
    push rbp
    cmp dword ptr [rip+sup_boot_ready],1
    je .Lsup_boot_ready_return
    lea rdi,[rip+support_desc_seed]
    call native_ensure_image
    mov rdi,rax
    lea rsi,[rip+sup_seedpath]
    mov edx,4096
    call strcopy
    lea rdi,[rip+support_desc_image]
    call native_ensure_image
    mov rdi,rax
    lea rsi,[rip+sup_imagepath]
    mov edx,4096
    call strcopy
    mov dword ptr [rip+sup_boot_ready],1
.Lsup_boot_ready_return:
    pop rbp
    ret

/* Create a pinned release image. rbp descriptor, output context must be free.
 * R0 chunk generation and R2 generation are compared whenever both exist.
 */
support_reconstruct_release:
    push rbx
    push rbp
    push r15
    mov rbp,rdi
    /* Seed recovery cannot execute a missing seed. Its pinned literal is
     * decoded by this native driver, then independently verified before exec. */
    test qword ptr [rbp+56],1
    jnz .Lsup_reconstruct_start
    lea rdi,[rip+support_desc_seed]
    call native_ensure_image
    mov rdi,rax
    lea rsi,[rip+sup_seedpath]
    mov edx,4096
    call strcopy
    test qword ptr [rbp+56],2
    jnz .Lsup_reconstruct_start
    lea rdi,[rip+support_desc_image]
    call native_ensure_image
    mov rdi,rax
    lea rsi,[rip+sup_imagepath]
    mov edx,4096
    call strcopy
.Lsup_reconstruct_start:
    lea rdi,[rip+support_selected]
    mov rsi,[rbp]
    call root_join
    lea rdi,[rip+support_selected]
    call support_output_begin
    mov [rip+sup_reconstruct_desc],rbp
    test qword ptr [rbp+56],1
    jz .Lsup_reconstruct_chunks
    lea rdi,[rip+sup_input_a]
    mov rsi,[rbp+16]
    call root_join
    lea rdi,[rip+sup_input_a]
    lea rsi,[rip+sup_name_result]
    call support_decode_literal
    jmp .Lsup_reconstruct_verified
.Lsup_reconstruct_chunks:
    cmp qword ptr [rbp+72],0
    je .Lsup_reconstruct_raw
    mov r15,[rbp+64]
    mov ebx,[rbp+72]
    lea rdi,[rip+sup_name_result]
    call support_create_work
    mov [rip+sup_concat_fd],eax
.Lsup_reconstruct_chunk_loop:
    lea rdi,[rip+sup_input_a]
    mov rsi,[r15]
    call root_join
    lea rdi,[rip+sup_seedpath]
    lea rsi,[rip+sup_input_a]
    lea rdx,[rip+sup_name_chunk]
    call support_builder
    lea rdi,[rip+sup_name_chunk]
    call support_open_work
    mov edi,eax
    mov esi,[rip+sup_concat_fd]
    call support_copy_fd
    mov eax,263
    mov edi,[rip+sup_workfd]
    lea rsi,[rip+sup_name_chunk]
    xor edx,edx
    syscall
    add r15,16
    dec ebx
    jnz .Lsup_reconstruct_chunk_loop
    mov edi,[rip+sup_concat_fd]
    mov eax,3
    syscall
    jmp .Lsup_reconstruct_bundle
.Lsup_reconstruct_raw:
    mov rsi,[rbp+16]
    test rsi,rsi
    jz .Lsup_reconstruct_bundle
    lea rdi,[rip+sup_input_a]
    call root_join
    lea rdi,[rip+sup_seedpath]
    lea rsi,[rip+sup_input_a]
    lea rdx,[rip+sup_name_result]
    call support_builder
.Lsup_reconstruct_bundle:
    mov rsi,[rbp+24]
    test rsi,rsi
    jz .Lsup_reconstruct_verified
    /* R2 self bundle is a separate fixedpoint operation. Initial R2 recovery
     * is built by R0, so it does not require an already-present R2. */
    test qword ptr [rbp+56],2
    jnz .Lsup_reconstruct_verified
    lea rdi,[rip+sup_input_b]
    call root_join
    lea rdi,[rip+sup_imagepath]
    lea rsi,[rip+sup_input_b]
    lea rdx,[rip+sup_name_r2]
    call support_builder
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_name_result]
    call support_work_path
    lea rdi,[rip+sup_path_b]
    lea rsi,[rip+sup_name_r2]
    call support_work_path
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_path_b]
    call support_compare
    test eax,eax
    jz support_fail78
.Lsup_reconstruct_verified:
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_name_result]
    call support_work_path
    lea rdi,[rip+sup_path_a]
    mov rsi,[rbp+32]
    call support_verify
    lea rdi,[rip+sup_name_result]
    mov esi,0755
    call support_publish
    lea rdi,[rip+support_selected]
    mov rsi,[rbp]
    call root_join
    pop r15
    pop rbp
    pop rbx
    ret

support_cache_image: /* rdi descriptor; corrupt regular cache repaired. */
    push rbx
    push rbp
    mov rbp,rdi
    call support_make_cache_dirs
    lea rdi,[rip+sup_cachepath]
    mov rsi,[rbp+8]
    call root_join
    lea rdi,[rip+sup_cachepath]
    call support_probe
    cmp eax,-2
    je .Lsup_cache_copy
    test eax,eax
    js support_fail78
    test dword ptr [rip+sup_stat+24],0100
    jz .Lsup_cache_copy
    lea rdi,[rip+sup_cachepath]
    mov rsi,[rbp+32]
    call verify_file
    cmp eax,1
    je .Lsup_cache_done
.Lsup_cache_copy:
    lea rdi,[rip+sup_cachepath]
    call support_output_begin
    lea rdi,[rip+sup_name_result]
    call support_create_work
    mov ebx,eax
    lea rdi,[rip+sup_auxpath]
    mov rsi,[rbp]
    call root_join
    lea rdi,[rip+sup_auxpath]
    call support_open_regular
    test eax,eax
    js support_fail78
    mov edi,eax
    mov esi,ebx
    call support_copy_fd
    mov edi,ebx
    mov eax,3
    syscall
    lea rdi,[rip+sup_auxpath]
    lea rsi,[rip+sup_name_result]
    call support_work_path
    lea rdi,[rip+sup_auxpath]
    mov rsi,[rbp+32]
    call support_verify
    lea rdi,[rip+sup_name_result]
    mov esi,0755
    call support_publish
.Lsup_cache_done:
    pop rbp
    pop rbx
    ret

support_make_cache_dirs:
    push rbx
    lea rdi,[rip+sup_auxpath]
    lea rsi,[rip+sup_build_suffix]
    call root_join
    lea rdi,[rip+sup_auxpath]
    call support_mkdir_safe
    lea rdi,[rip+sup_auxpath]
    lea rsi,[rip+sup_boot_suffix]
    call root_join
    lea rdi,[rip+sup_auxpath]
    call support_mkdir_safe
    pop rbx
    ret
support_mkdir_safe:
    mov rbx,rdi
    mov eax,83
    mov esi,0755
    syscall
    test eax,eax
    jz .Lsup_mkdir_check
    cmp eax,-17
    jne support_fail78
.Lsup_mkdir_check:
    mov rsi,rbx
    mov eax,257
    mov edi,-100
    mov edx,0xb0000
    xor r10d,r10d
    syscall
    test eax,eax
    js support_fail78
    mov edi,eax
    mov eax,3
    syscall
    ret

support_fixedpoint:
    push rbx
    push rbp
    push r15
    call support_bootstrap_ready
    call support_make_cache_dirs
    lea rdi,[rip+sup_fixedtarget]
    lea rsi,[rip+sup_fixed_suffix]
    call root_join
    lea rdi,[rip+sup_fixedtarget]
    call support_output_begin
    lea rdi,[rip+sup_input_a]
    lea rsi,[rip+support_seed_image]
    call root_join
    lea rdi,[rip+sup_seedpath]
    lea rsi,[rip+sup_input_a]
    lea rdx,[rip+sup_name_seed]
    call support_builder
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_name_seed]
    call support_work_path
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+support_seed_elf_hash]
    call support_verify
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_seedpath]
    call support_compare
    test eax,eax
    jz support_fail78
    lea rdi,[rip+sup_name_seed]
    mov esi,0700
    call support_work_chmod
    lea rdi,[rip+sup_fixed_seed]
    lea rsi,[rip+sup_name_seed]
    call support_work_path
    lea rdi,[rip+sup_input_a]
    lea rsi,[rip+support_image_image]
    call root_join
    lea rdi,[rip+sup_fixed_seed]
    lea rsi,[rip+sup_input_a]
    lea rdx,[rip+sup_name_image1]
    call support_builder
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_name_image1]
    call support_work_path
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+support_image_elf_hash]
    call support_verify
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_imagepath]
    call support_compare
    test eax,eax
    jz support_fail78
    lea rdi,[rip+sup_name_image1]
    mov esi,0700
    call support_work_chmod
    lea rdi,[rip+sup_fixed_image]
    lea rsi,[rip+sup_name_image1]
    call support_work_path
    lea rdi,[rip+sup_input_b]
    lea rsi,[rip+support_image_bundle]
    call root_join
    lea rdi,[rip+sup_fixed_image]
    lea rsi,[rip+sup_input_b]
    lea rdx,[rip+sup_name_image2]
    call support_builder
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_name_image2]
    call support_work_path
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+support_image_elf_hash]
    call support_verify
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_imagepath]
    call support_compare
    test eax,eax
    jz support_fail78
    lea rdi,[rip+sup_name_image2]
    mov esi,0700
    call support_work_chmod
    lea rdi,[rip+sup_fixed_image]
    lea rsi,[rip+sup_name_image2]
    call support_work_path
    lea rdi,[rip+sup_fixed_image]
    lea rsi,[rip+sup_input_b]
    lea rdx,[rip+sup_name_image3]
    call support_builder
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_name_image3]
    call support_work_path
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_imagepath]
    call support_compare
    test eax,eax
    jz support_fail78
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+support_image_elf_hash]
    call support_verify
    call support_cleanup
    pop r15
    pop rbp
    pop rbx
    ret

/* The self digest is external data, avoiding a self-hash circularity. The final
 * independent byte comparison to /proc/self/exe anchors every metadata entry. */
support_self_proof:
    push rbx
    push rbp
    push r15
    lea rdi,[rip+sup_auxpath]
    lea rsi,[rip+sup_self_pins_suffix]
    call root_join
    lea rdi,[rip+sup_auxpath]
    call support_open_regular
    test eax,eax
    js support_fail78
    mov ebx,eax
    xor eax,eax
    mov edi,ebx
    lea rsi,[rip+sup_self_metadata]
    mov edx,16383
    syscall
    test eax,eax
    jle support_fail78
    cmp eax,16383
    jae support_fail78
    lea rdi,[rip+sup_self_metadata]
    /* Validate the physical read, before appending our own parser sentinel.
     * An embedded NUL must never hide trailing metadata bytes. */
    mov ecx,eax
    xor edx,edx
.Lsup_self_metadata_scan:
    cmp byte ptr [rdi+rdx],0
    je support_fail78
    inc edx
    cmp edx,ecx
    jb .Lsup_self_metadata_scan
    mov byte ptr [rdi+rax],0
    mov edi,ebx
    mov eax,3
    syscall
    lea rdi,[rip+sup_self_metadata]
    lea rsi,[rip+sup_self_digest_key]
    call support_expect_prefix
    mov rdi,rax
    lea rsi,[rip+sup_self_hash]
    call support_parse_hash
    mov rbx,rax
    xor ebp,ebp
.Lsup_self_parse_next:
    cmp byte ptr [rbx],10
    jne support_fail78
    inc rbx
    cmp byte ptr [rbx],0
    je .Lsup_self_parsed
    mov rdi,rbx
    lea rsi,[rip+sup_self_part_key]
    call support_expect_prefix
    mov rbx,rax
    xor r8d,r8d
    xor ecx,ecx
.Lsup_self_index:
    movzx eax,byte ptr [rbx]
    sub eax,'0'
    cmp eax,9
    ja .Lsup_self_index_done
    inc ecx
    cmp ecx,3
    ja support_fail78
    imul r8d,r8d,10
    add r8d,eax
    inc rbx
    jmp .Lsup_self_index
.Lsup_self_index_done:
    test ecx,ecx
    jz support_fail78
    cmp r8d,ebp
    jne support_fail78
    cmp ebp,128
    jae support_fail78
    mov rdi,rbx
    lea rsi,[rip+sup_self_part_digest_key]
    call support_expect_prefix
    mov rdi,rax
    lea rsi,[rip+sup_self_part_hashes]
    mov eax,ebp
    shl eax,5
    add rsi,rax
    call support_parse_hash
    mov rbx,rax
    inc ebp
    jmp .Lsup_self_parse_next
.Lsup_self_parsed:
    test ebp,ebp
    jz support_fail78
    mov [rip+sup_self_part_count],ebp
    lea rdi,[rip+sup_fixedtarget]
    lea rsi,[rip+sup_self_target_suffix]
    call root_join
    lea rdi,[rip+sup_fixedtarget]
    call support_output_begin
    lea rdi,[rip+sup_name_result]
    call support_create_work
    mov [rip+sup_concat_fd],eax
    xor ebp,ebp
.Lsup_self_reconstruct:
    lea rdi,[rip+sup_self_part_suffix]
    lea rsi,[rip+sup_self_part_prefix]
    xchg rdi,rsi
    mov edx,256
    call strcopy
    lea rdi,[rip+sup_self_part_suffix]
    call strlen
    lea rdi,[rip+sup_self_part_suffix]
    add rdi,rax
    mov eax,ebp
    call support_decimal
    lea rdi,[rip+sup_self_part_suffix]
    call strlen
    lea rdi,[rip+sup_self_part_suffix]
    add rdi,rax
    mov dword ptr [rdi],0x7865682e /* .hex */
    mov byte ptr [rdi+4],0
    lea rdi,[rip+sup_input_a]
    lea rsi,[rip+sup_self_part_suffix]
    call root_join
    lea rdi,[rip+sup_input_a]
    lea rsi,[rip+sup_self_part_hashes]
    mov eax,ebp
    shl eax,5
    add rsi,rax
    call support_verify
    lea rdi,[rip+sup_seedpath]
    lea rsi,[rip+sup_input_a]
    lea rdx,[rip+sup_name_chunk]
    call support_builder
    lea rdi,[rip+sup_name_chunk]
    call support_open_work
    mov edi,eax
    mov esi,[rip+sup_concat_fd]
    call support_copy_fd
    mov eax,263
    mov edi,[rip+sup_workfd]
    lea rsi,[rip+sup_name_chunk]
    xor edx,edx
    syscall
    inc ebp
    cmp ebp,[rip+sup_self_part_count]
    jb .Lsup_self_reconstruct
    mov edi,[rip+sup_concat_fd]
    mov eax,3
    syscall
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_name_result]
    call support_work_path
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_self_hash]
    call support_verify
    /* /proc/self/exe is a kernel symlink; open_regular intentionally rejects
     * symlinks, so readlink first and verify/compare its regular target. */
    mov eax,89
    lea rdi,[rip+proc_self]
    lea rsi,[rip+sup_path_b]
    mov edx,4095
    syscall
    test eax,eax
    js support_fail78
    cmp eax,4095
    jae support_fail78
    lea rdi,[rip+sup_path_b]
    mov byte ptr [rdi+rax],0
    lea rdi,[rip+sup_path_a]
    lea rsi,[rip+sup_path_b]
    call support_compare
    test eax,eax
    jz support_fail78
    call support_cleanup
    pop r15
    pop rbp
    pop rbx
    ret
support_expect_prefix:
    mov al,[rsi]
    test al,al
    jz .Lsup_prefix_done
    cmp al,[rdi]
    jne support_fail78
    inc rsi
    inc rdi
    jmp support_expect_prefix
.Lsup_prefix_done:
    mov rax,rdi
    ret
support_parse_hash: /* 64 ASCII hex chars rdi ->32 binary rsi, rax after. */
    mov ecx,32
.Lsup_hash_parse:
    movzx eax,byte ptr [rdi]
    call support_hex_nibble
    shl eax,4
    mov r8d,eax
    inc rdi
    movzx eax,byte ptr [rdi]
    call support_hex_nibble
    or eax,r8d
    mov [rsi],al
    inc rsi
    inc rdi
    dec ecx
    jnz .Lsup_hash_parse
    mov rax,rdi
    ret
support_hex_nibble:
    cmp eax,'0'
    jb support_fail78
    cmp eax,'9'
    ja .Lsup_hash_letter
    sub eax,'0'
    ret
.Lsup_hash_letter:
    cmp eax,'a'
    jb support_fail78
    cmp eax,'f'
    ja support_fail78
    sub eax,'a'-10
    ret

.ifndef KRU_IMAGE_ONLY
support_verify_registry:
    lea rdi,[rip+sup_auxpath]
    lea rsi,[rip+support_registry_suffix]
    call root_join
    lea rdi,[rip+sup_auxpath]
    lea rsi,[rip+support_registry_hash]
    jmp support_verify
.endif
support_verify:
    call verify_file
    test eax,eax
    js .Lsup_verify_io
    jz .Lsup_verify_hash
    ret
.Lsup_verify_io:
    call support_cleanup
    jmp fail_verify_io
.Lsup_verify_hash:
    call support_cleanup
    jmp fail_hash_mismatch

/* Open regular, singly linked, nofollow file, <=64MiB. Negative=error. */
support_open_regular:
    mov rsi,rdi
    mov eax,257
    mov edi,-100
    mov edx,0xa0800
    xor r10d,r10d
    syscall
    test eax,eax
    js .Lsup_open_return
    push rbx
    mov ebx,eax
    mov edi,ebx
    mov eax,5
    lea rsi,[rip+sup_stat]
    syscall
    test eax,eax
    js .Lsup_open_bad
    mov eax,[rip+sup_stat+24]
    and eax,0xf000
    cmp eax,0x8000
    jne .Lsup_open_bad
    cmp qword ptr [rip+sup_stat+16],1
    jne .Lsup_open_bad
    cmp qword ptr [rip+sup_stat+48],67108864
    ja .Lsup_open_bad
    mov eax,ebx
    pop rbx
    ret
.Lsup_open_bad:
    mov edi,ebx
    mov eax,3
    syscall
    mov eax,-1
    pop rbx
.Lsup_open_return:
    ret
support_probe: /* distinguish missing from invalid regular file. */
    call support_open_regular
    test eax,eax
    js .Lsup_probe_return
    mov edi,eax
    mov eax,3
    syscall
    xor eax,eax
.Lsup_probe_return:
    ret

/* Begin same-directory transactional publication. No output inode is opened
 * writable. openat/renameat bind final publication to the checked parent FD. */
support_output_begin:
    push rbx
    push rbp
    push r15
    cmp dword ptr [rip+sup_active],0
    jne support_fail78
    mov rsi,rdi
    lea rdi,[rip+sup_targetpath]
    xchg rdi,rsi
    mov edx,4096
    call strcopy
    test eax,eax
    jz support_fail3
    lea rdi,[rip+sup_targetpath]
    call strlen
    test eax,eax
    jz support_fail3
    cmp eax,3000
    ja support_fail3
    mov ebx,eax
    lea rdi,[rip+sup_targetpath]
    lea rsi,[rip+sup_parentpath]
    mov edx,4096
    call strcopy
    lea rbp,[rip+sup_parentpath]
    mov ecx,ebx
.Lsup_parent_scan:
    test ecx,ecx
    jz .Lsup_parent_dot
    dec ecx
    cmp byte ptr [rbp+rcx],'/'
    jne .Lsup_parent_scan
    lea rax,[rip+sup_targetpath]
    lea rax,[rax+rcx+1]
    mov [rip+sup_targetbase],rax
    test ecx,ecx
    jz .Lsup_parent_root
    mov byte ptr [rbp+rcx],0
    jmp .Lsup_parent_open
.Lsup_parent_root:
    mov byte ptr [rbp+1],0
    jmp .Lsup_parent_open
.Lsup_parent_dot:
    lea rax,[rip+sup_targetpath]
    mov [rip+sup_targetbase],rax
    mov word ptr [rbp],'.'
.Lsup_parent_open:
    mov rdi,[rip+sup_targetbase]
    cmp byte ptr [rdi],0
    je support_fail3
    lea rsi,[rip+sup_dot]
    call streq
    test eax,eax
    jnz support_fail3
    mov rdi,[rip+sup_targetbase]
    lea rsi,[rip+sup_dotdot]
    call streq
    test eax,eax
    jnz support_fail3
    mov eax,257
    mov edi,-100
    lea rsi,[rip+sup_parentpath]
    mov edx,0xb0000 /* directory,nofollow,cloexec */
    xor r10d,r10d
    syscall
    test eax,eax
    js support_fail3
    mov [rip+sup_parentfd],eax
    mov dword ptr [rip+sup_active],1
    call support_check_target
    test eax,eax
    jz support_fail3
    mov eax,318
    lea rdi,[rip+sup_random]
    mov esi,8
    xor edx,edx
    syscall
    cmp eax,8
    jne support_fail3
    lea rdi,[rip+sup_dirname]
    lea rsi,[rip+sup_dir_template]
    xchg rdi,rsi
    mov edx,64
    call strcopy
    mov rax,[rip+sup_random]
    lea rdi,[rip+sup_dirname+12]
    mov ecx,16
    lea rdx,[rip+hexdigits]
.Lsup_nonce_hex:
    mov r8,rax
    and r8d,15
    mov r8b,[rdx+r8]
    mov [rdi],r8b
    shr rax,4
    inc rdi
    dec ecx
    jnz .Lsup_nonce_hex
    mov eax,258
    mov edi,[rip+sup_parentfd]
    lea rsi,[rip+sup_dirname]
    mov edx,0700
    syscall
    test eax,eax
    js support_fail3
    mov eax,257
    mov edi,[rip+sup_parentfd]
    lea rsi,[rip+sup_dirname]
    mov edx,0x30000 /* O_DIRECTORY|O_NOFOLLOW; inherited for /proc/self/fd */
    xor r10d,r10d
    syscall
    test eax,eax
    js support_fail3
    mov [rip+sup_workfd],eax
    mov dword ptr [rip+sup_work_open],1
    lea rdi,[rip+sup_parentpath]
    lea rsi,[rip+sup_workpath]
    mov edx,4096
    call strcopy
    lea rdi,[rip+sup_workpath]
    call strlen
    lea rsi,[rip+sup_workpath]
    add rsi,rax
    mov byte ptr [rsi],'/'
    inc rsi
    lea rdi,[rip+sup_dirname]
    mov edx,64
    call strcopy
    pop r15
    pop rbp
    pop rbx
    ret

support_check_target:
    mov eax,262
    mov edi,[rip+sup_parentfd]
    mov rsi,[rip+sup_targetbase]
    lea rdx,[rip+sup_stat]
    mov r10d,256
    syscall
    cmp eax,-2
    je .Lsup_target_ok
    test eax,eax
    js .Lsup_target_bad
    mov eax,[rip+sup_stat+24]
    and eax,0xf000
    cmp eax,0x8000
    jne .Lsup_target_bad
    /* Concurrent atomic replacement may unlink the inode after lookup.
     * Zero links is safe: publication only replaces the name. Multiple links
     * are rejected; no existing output inode is ever opened writable. */
    cmp qword ptr [rip+sup_stat+16],1
    ja .Lsup_target_bad
.Lsup_target_ok:
    mov eax,1
    ret
.Lsup_target_bad:
    xor eax,eax
    ret
support_decimal: /* eax unsigned, rdi dst. */
    sub rsp,32
    lea rsi,[rsp+31]
    mov byte ptr [rsi],0
    mov ecx,10
.Lsup_dec_loop:
    xor edx,edx
    div ecx
    add dl,'0'
    dec rsi
    mov [rsi],dl
    test eax,eax
    jnz .Lsup_dec_loop
.Lsup_dec_copy:
    mov al,[rsi]
    mov [rdi],al
    inc rsi
    inc rdi
    test al,al
    jnz .Lsup_dec_copy
    add rsp,32
    ret

support_work_path: /* rdi dst,rsi filename */
    push rbx
    push rbp
    mov rbx,rdi
    mov rbp,rsi
    lea rdi,[rip+sup_workpath]
    mov rsi,rbx
    mov edx,4096
    call strcopy
    mov rdi,rbx
    call strlen
    lea rdi,[rbx+rax]
    mov byte ptr [rdi],'/'
    inc rdi
    mov rsi,rdi
    mov rdi,rbp
    mov edx,128
    call strcopy
    pop rbp
    pop rbx
    ret
support_create_work: /* basename -> O_EXCL fd */
    mov rsi,rdi
    mov edi,[rip+sup_workfd]
    mov eax,257
    mov edx,0xa00c2
    mov r10d,0600
    syscall
    test eax,eax
    js support_fail78
    ret
support_open_work:
    mov rsi,rdi
    mov edi,[rip+sup_workfd]
    mov eax,257
    mov edx,0xa0000
    xor r10d,r10d
    syscall
    test eax,eax
    js support_fail78
    ret
support_work_chmod:
    push rbx
    mov ebx,esi
    call support_open_work
    mov edi,eax
    mov esi,ebx
    mov ebx,eax
    mov eax,91
    syscall
    test eax,eax
    js support_fail78
    mov edi,ebx
    mov eax,3
    syscall
    pop rbx
    ret

support_builder: /* executable,input hex pathname,work basename */
    push rbx
    push rbp
    push r15
    mov [rip+sup_builder_path],rdi
    mov [rip+sup_builder_name],rdx
    mov rdi,rsi
    call support_open_regular
    test eax,eax
    js support_fail78
    mov ebx,eax
    mov eax,57
    syscall
    test eax,eax
    js support_fail78
    jz .Lsup_builder_child
    mov ebp,eax
    mov edi,ebx
    mov eax,3
    syscall
.Lsup_builder_wait:
    mov eax,61
    mov edi,ebp
    lea rsi,[rip+sup_status]
    xor edx,edx
    xor r10d,r10d
    syscall
    cmp eax,-4
    je .Lsup_builder_wait
    test eax,eax
    js support_fail78
    cmp dword ptr [rip+sup_status],0
    jne support_fail78
    mov rdi,[rip+sup_builder_name]
    mov esi,0600
    call support_work_chmod
    pop r15
    pop rbp
    pop rbx
    ret
.Lsup_builder_child:
    mov eax,95
    mov edi,077
    syscall
    mov eax,33
    mov edi,ebx
    xor esi,esi
    syscall
    test eax,eax
    js support_fail78
    mov rdi,[rip+sup_builder_path]
    lea rsi,[rip+sup_exec_args]
    mov [rsi],rdi
    lea rax,[rip+sup_exec_option]
    mov [rsi+8],rax
    lea rax,[rip+sup_workpath]
    mov [rsi+16],rax
    mov rax,[rip+sup_builder_name]
    mov [rsi+24],rax
    mov qword ptr [rsi+32],0
    mov rdx,r14
    mov eax,59
    syscall
    mov edi,78
    mov eax,60
    syscall

support_copy_fd: /* edi input(close on success), esi output */
    push rbx
    push rbp
    push r15
    mov ebx,edi
    mov ebp,esi
    xor r15d,r15d
.Lsup_copy_read:
    xor eax,eax
    mov edi,ebx
    lea rsi,[rip+sup_copybuf]
    mov edx,16384
    syscall
    cmp eax,-4
    je .Lsup_copy_read
    test rax,rax
    js support_fail78
    jz .Lsup_copy_done
    add r15,rax
    cmp r15,67108864
    ja support_fail78
    mov rdx,rax
    mov edi,ebp
    lea rsi,[rip+sup_copybuf]
    call support_write_all
    jmp .Lsup_copy_read
.Lsup_copy_done:
    mov edi,ebx
    mov eax,3
    syscall
    pop r15
    pop rbp
    pop rbx
    ret
support_write_all:
    test rdx,rdx
    jz .Lsup_write_done
.Lsup_write_loop:
    mov eax,1
    syscall
    cmp eax,-4
    je .Lsup_write_loop
    test rax,rax
    jle support_fail78
    add rsi,rax
    sub rdx,rax
    jnz .Lsup_write_loop
.Lsup_write_done:
    ret

support_publish: /* basename, final mode. Close/fchmod/fsync before rename. */
    push rbx
    push rbp
    mov rbp,rdi
    mov ebx,esi
    call support_open_work
    mov [rip+sup_publishfd],eax
    mov edi,eax
    mov esi,ebx
    mov eax,91
    syscall
    test eax,eax
    js support_fail78
    mov edi,[rip+sup_publishfd]
    mov eax,74
    syscall
    test eax,eax
    js support_fail78
    mov edi,[rip+sup_publishfd]
    mov eax,3
    syscall
    call support_check_target
    test eax,eax
    jz support_fail3
    mov eax,264
    mov edi,[rip+sup_workfd]
    mov rsi,rbp
    mov edx,[rip+sup_parentfd]
    mov r10,[rip+sup_targetbase]
    syscall
    test eax,eax
    js support_fail3
    call support_cleanup
    pop rbp
    pop rbx
    ret

support_cleanup:
    push rbx
    push rbp
    push r15
    cmp dword ptr [rip+sup_active],0
    je .Lsup_cleanup_return
    cmp dword ptr [rip+sup_work_open],0
    je .Lsup_cleanup_parent
.Lsup_cleanup_getdents:
    mov eax,217
    mov edi,[rip+sup_workfd]
    lea rsi,[rip+sup_dents]
    mov edx,8192
    syscall
    test eax,eax
    jle .Lsup_cleanup_close
    mov ebx,eax
    xor ebp,ebp
.Lsup_cleanup_entry:
    cmp ebp,ebx
    jae .Lsup_cleanup_getdents
    lea r15,[rip+sup_dents]
    add r15,rbp
    movzx eax,word ptr [r15+16]
    test eax,eax
    jz .Lsup_cleanup_close
    add ebp,eax
    lea rsi,[r15+19]
    cmp byte ptr [rsi],'.'
    jne .Lsup_cleanup_unlink
    cmp byte ptr [rsi+1],0
    je .Lsup_cleanup_entry
    cmp byte ptr [rsi+1],'.'
    jne .Lsup_cleanup_unlink
    cmp byte ptr [rsi+2],0
    je .Lsup_cleanup_entry
.Lsup_cleanup_unlink:
    mov eax,263
    mov edi,[rip+sup_workfd]
    xor edx,edx
    syscall
    jmp .Lsup_cleanup_entry
.Lsup_cleanup_close:
    mov eax,3
    mov edi,[rip+sup_workfd]
    syscall
    mov dword ptr [rip+sup_work_open],0
    mov eax,263
    mov edi,[rip+sup_parentfd]
    lea rsi,[rip+sup_dirname]
    mov edx,512
    syscall
.Lsup_cleanup_parent:
    mov eax,3
    mov edi,[rip+sup_parentfd]
    syscall
    mov dword ptr [rip+sup_active],0
.Lsup_cleanup_return:
    pop r15
    pop rbp
    pop rbx
    ret

support_compare:
    push rbx
    push rbp
    push r15
    mov r15,rsi
    call support_open_regular
    test eax,eax
    js support_fail78
    mov ebx,eax
    mov rdi,r15
    call support_open_regular
    test eax,eax
    js support_fail78
    mov ebp,eax
.Lsup_cmp_read:
    xor eax,eax
    mov edi,ebx
    lea rsi,[rip+sup_compare_a]
    mov edx,8192
    syscall
    cmp eax,-4
    je .Lsup_cmp_read
    test eax,eax
    js support_fail78
    mov r15,rax
.Lsup_cmp_read_b:
    xor eax,eax
    mov edi,ebp
    lea rsi,[rip+sup_compare_b]
    mov edx,8192
    syscall
    cmp eax,-4
    je .Lsup_cmp_read_b
    test eax,eax
    js support_fail78
    cmp rax,r15
    jne .Lsup_cmp_differ
    test rax,rax
    jz .Lsup_cmp_equal
    mov rcx,rax
    lea rdi,[rip+sup_compare_a]
    lea rsi,[rip+sup_compare_b]
    repe cmpsb
    jne .Lsup_cmp_differ
    jmp .Lsup_cmp_read
.Lsup_cmp_equal:
    mov r15d,1
    jmp .Lsup_cmp_close
.Lsup_cmp_differ:
    xor r15d,r15d
.Lsup_cmp_close:
    mov eax,3
    mov edi,ebx
    syscall
    mov eax,3
    mov edi,ebp
    syscall
    mov eax,r15d
    pop r15
    pop rbp
    pop rbx
    ret
support_same_inode:
    push rbx
    push rbp
    mov rbp,rsi
    mov rsi,rdi
    mov eax,262
    mov edi,-100
    lea rdx,[rip+sup_stat]
    mov r10d,256
    syscall
    test eax,eax
    js .Lsup_not_same
    mov rax,[rip+sup_stat]
    mov [rip+sup_compare_dev],rax
    mov rax,[rip+sup_stat+8]
    mov [rip+sup_compare_ino],rax
    mov rsi,rbp
    mov eax,262
    mov edi,-100
    lea rdx,[rip+sup_stat]
    mov r10d,256
    syscall
    test eax,eax
    js .Lsup_not_same
    mov rax,[rip+sup_stat]
    cmp rax,[rip+sup_compare_dev]
    jne .Lsup_not_same
    mov rax,[rip+sup_stat+8]
    cmp rax,[rip+sup_compare_ino]
    sete al
    movzx eax,al
    jmp .Lsup_same_return
.Lsup_not_same:
    xor eax,eax
.Lsup_same_return:
    pop rbp
    pop rbx
    ret

/* Native literal decoder is solely the missing-R0 root of recovery.
 * Strict hexadecimal pairs; whitespace/comments accepted as the R0 format.
 */
support_decode_literal:
    push rbx
    push rbp
    push r15
    mov rbp,rsi
    call support_open_regular
    test eax,eax
    js support_fail78
    mov ebx,eax
    mov rdi,rbp
    call support_create_work
    mov ebp,eax
    mov dword ptr [rip+sup_hexhigh],-1
    mov dword ptr [rip+sup_hexcomment],0
    xor r15d,r15d
.Lsup_hex_read:
    xor eax,eax
    mov edi,ebx
    lea rsi,[rip+sup_copybuf]
    mov edx,16384
    syscall
    cmp eax,-4
    je .Lsup_hex_read
    test eax,eax
    js support_fail78
    jz .Lsup_hex_done
    mov [rip+sup_hexcount],eax
    mov dword ptr [rip+sup_hexindex],0
    mov dword ptr [rip+sup_hexout],0
.Lsup_hex_next:
    mov ecx,[rip+sup_hexindex]
    cmp ecx,[rip+sup_hexcount]
    jae .Lsup_hex_flush
    lea rsi,[rip+sup_copybuf]
    movzx eax,byte ptr [rsi+rcx]
    inc dword ptr [rip+sup_hexindex]
    cmp eax,10
    jne .Lsup_hex_notnewline
    mov dword ptr [rip+sup_hexcomment],0
    jmp .Lsup_hex_next
.Lsup_hex_notnewline:
    cmp dword ptr [rip+sup_hexcomment],0
    jne .Lsup_hex_next
    cmp eax,'#'
    jne .Lsup_hex_space
    cmp dword ptr [rip+sup_hexhigh],-1
    jne support_fail78
    mov dword ptr [rip+sup_hexcomment],1
    jmp .Lsup_hex_next
.Lsup_hex_space:
    cmp eax,' '
    je .Lsup_hex_next
    cmp eax,9
    je .Lsup_hex_next
    cmp eax,13
    je .Lsup_hex_next
    cmp eax,'0'
    jb support_fail78
    cmp eax,'9'
    jbe .Lsup_hex_digit
    or eax,32
    cmp eax,'a'
    jb support_fail78
    cmp eax,'f'
    ja support_fail78
    sub eax,'a'-10
    jmp .Lsup_hex_nibble
.Lsup_hex_digit:
    sub eax,'0'
.Lsup_hex_nibble:
    cmp dword ptr [rip+sup_hexhigh],-1
    jne .Lsup_hex_pair
    mov [rip+sup_hexhigh],eax
    jmp .Lsup_hex_next
.Lsup_hex_pair:
    mov ecx,[rip+sup_hexhigh]
    shl ecx,4
    or eax,ecx
    mov ecx,[rip+sup_hexout]
    lea rsi,[rip+sup_hexbuf]
    mov [rsi+rcx],al
    inc dword ptr [rip+sup_hexout]
    inc r15d
    cmp r15d,32768
    ja support_fail78
    mov dword ptr [rip+sup_hexhigh],-1
    jmp .Lsup_hex_next
.Lsup_hex_flush:
    mov edi,ebp
    lea rsi,[rip+sup_hexbuf]
    mov edx,[rip+sup_hexout]
    call support_write_all
    jmp .Lsup_hex_read
.Lsup_hex_done:
    cmp dword ptr [rip+sup_hexhigh],-1
    jne support_fail78
    test r15d,r15d
    jz support_fail78
    mov edi,ebx
    mov eax,3
    syscall
    mov edi,ebp
    mov eax,3
    syscall
    pop r15
    pop rbp
    pop rbx
    ret
support_success:
    call support_cleanup
    xor edi,edi
    jmp exit_now
support_fail2:
    mov ebx,2
    jmp .Lsup_error
support_fail3:
    mov ebx,3
    jmp .Lsup_error
support_fail4:
    mov ebx,4
    jmp .Lsup_error
support_fail78:
    mov ebx,78
.Lsup_error:
    call support_cleanup
    mov edi,2
    lea rsi,[rip+sup_err]
    mov edx,sup_err_end-sup_err
    /* Diagnostics are best effort. Never re-enter support_fail78 when
     * stderr itself is closed, full, or otherwise unable to accept bytes. */
.Lsup_error_write:
    mov eax,1
    syscall
    cmp eax,-4
    je .Lsup_error_write
    test rax,rax
    jle .Lsup_error_exit
    add rsi,rax
    sub rdx,rax
    jnz .Lsup_error_write
.Lsup_error_exit:
    mov edi,ebx
    jmp exit_now

.include "compiler/native_driver/support165_data.inc"
.section .rodata
.ifdef KRU_IMAGE_ONLY
sup_self_pins_suffix: .asciz "/compiler/native_driver/image_only165.pins"
sup_self_digest_key: .asciz "image_only141_digest="
sup_self_part_key: .asciz "image_only141_part"
sup_self_part_prefix: .asciz "/compiler/native_driver/image_only141.part"
.else
.ifdef KRU_R314_BOOT
sup_self_pins_suffix: .asciz "/bootstrap-input/driver.pins"
.else
sup_self_pins_suffix: .asciz "/compiler/native_driver/native165.pins"
.endif
sup_self_digest_key: .asciz "native75_digest="
sup_self_part_key: .asciz "native75_part"
.ifdef KRU_R314_BOOT
sup_self_part_prefix: .asciz "/bootstrap-input/driver.part"
.else
sup_self_part_prefix: .asciz "/compiler/native_driver/driver75.part"
.endif
.endif
sup_self_part_digest_key: .asciz "_digest="
sup_self_target_suffix: .asciz "/build/bootstrap/.native-cli-proof"
sup_cmd_bootstrap: .asciz "bootstrap"
sup_cmd_native_bootstrap: .asciz "native-bootstrap"
sup_cmd_seedbuild: .asciz "seed-build"
sup_cmd_imagebuild: .asciz "image-build"
sup_cmd_runtime: .asciz "runtime"
sup_cmd_list: .asciz "list"
sup_cmd_object: .asciz "object"
sup_alias_suffix: .asciz "-object"
sup_numeric: .asciz "numeric"
sup_numeric42: .asciz "numeric42"
sup_exec_option: .asciz "--exec"
sup_name_result: .asciz "result"
sup_name_r0: .asciz "r0"
sup_name_r2: .asciz "r2"
sup_name_seed: .asciz "seed"
sup_name_image1: .asciz "image1"
sup_name_image2: .asciz "image2"
sup_name_image3: .asciz "image3"
sup_name_chunk: .asciz "chunk"
sup_dir_template: .asciz ".kru-native-0000000000000000"
sup_fd_prefix: .asciz "/proc/self/fd/"
sup_dot: .asciz "."
sup_dotdot: .asciz ".."
sup_build_suffix: .asciz "/build"
sup_boot_suffix: .asciz "/build/bootstrap"
sup_fixed_suffix: .asciz "/build/bootstrap/.fixedpoint-proof"
sup_newline: .ascii "\n"
sup_err: .ascii "Kru: native bootstrap/runtime rejected input or pin mismatch\n"
sup_err_end:
sup_boot_success: .ascii "Kru native bootstrap verified: R0 regeneration, R1 image, R2 fixed point and pinned compiler/runtime images\n"
sup_boot_success_end:
.section .bss
.balign 8
sup_self_part_count: .skip 4
sup_is_alias: .skip 4
sup_active: .skip 4
sup_work_open: .skip 4
sup_parentfd: .skip 4
sup_workfd: .skip 4
sup_publishfd: .skip 4
sup_concat_fd: .skip 4
sup_boot_ready: .skip 4
sup_status: .skip 4
sup_hexhigh: .skip 4
sup_hexcomment: .skip 4
sup_hexcount: .skip 4
sup_hexindex: .skip 4
sup_hexout: .skip 4
sup_runtime_output: .skip 8
sup_runtime_row: .skip 8
sup_wanted: .skip 8
sup_targetbase: .skip 8
sup_builder_path: .skip 8
sup_builder_name: .skip 8
sup_reconstruct_desc: .skip 8
sup_compare_dev: .skip 8
sup_compare_ino: .skip 8
sup_random: .skip 8
sup_exec_args: .skip 40
sup_stat: .skip 256
sup_alias: .skip 128
sup_dirname: .skip 64
support_selected: .skip 4096
sup_targetpath: .skip 4096
sup_parentpath: .skip 4096
sup_workpath: .skip 4096
sup_auxpath: .skip 4096
sup_cachepath: .skip 4096
sup_seedpath: .skip 4096
sup_imagepath: .skip 4096
sup_input_a: .skip 4096
sup_input_b: .skip 4096
sup_path_a: .skip 4096
sup_path_b: .skip 4096
sup_fixedtarget: .skip 4096
sup_fixed_seed: .skip 4096
sup_fixed_image: .skip 4096
sup_copybuf: .skip 16384
sup_hexbuf: .skip 16384
sup_compare_a: .skip 8192
sup_compare_b: .skip 8192
sup_dents: .skip 8192

sup_self_metadata: .skip 16384
sup_self_part_suffix: .skip 256
sup_self_hash: .skip 32
sup_self_part_hashes: .skip 4096
