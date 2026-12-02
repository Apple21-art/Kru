/* R127: reclaim the sixth SysV GPR for scalar and one-eightbyte nominal aggregates;
   keep later two-eightbyte aggregates whole on the stack. */
/* R125: two-eightbyte INTEGER parameters allow mixed 32/64-bit fields. */
/* R126: reclaim a remaining sixth GPR for a scalar following a stack-spilled pair. */
/* R126: SysV spilled aggregate followed by sixth GPR scalar reclaim. */
/* R121: SysV AMD64 INTEGER-eightbyte packed two-i32/u32 aggregate returns. */
/* R120 SysV AMD64 packed two-field i32/u32 INTEGER eightbyte arguments. */
/* R118 SysV AMD64 whole-aggregate stack fallback after five consumed GPRs.
   Physical ABI slot #5 is a placeholder only until an optional following
   scalar reclaims the otherwise unused sixth argument GPR (R126). */
/* R117 first-party native two-eightbyte INTEGER aggregate argument ABI. */
/* R116 first-party native wrapper call composition and explicit field projection. */
/* R58.2 typed integer suffixes and checked literal parsing; see R58_2_ENGINEERING_REPORT.md. */
/* R58.1 experimental mixed-width scalar frontend; see R58_1_REPORT.md. */
/* R58 native 64-bit scalar extension: see R58_ENGINEERING_REPORT.md.
 * The preserved historical implementation commentary below predates R58. */
/* R40 larger bounded input and fast line comments, built on R39 scalar HIR.
 * Freestanding syscall-only Linux x86-64 development ledger.
 * Runtime uses R0/R2 images, never an assembler/linker or host compiler.
 * KRHIR037 has KRMACH31 record layout; all registers/conditions are i32.
 * Lexical scopes, calls/recursion/CFG, and Codex-precedence checked i32 ops.
 * Not general structured HIR or complete Codex support; see FORMAT.md.
 */
.intel_syntax noprefix
.global _start
.section .text
_start:
 /* R58.6 opt-in type-bearing HIR; old default stays binary compatible. */
 cmp qword ptr [rsp],2
 jne .Ltyped_flag_done
 mov rax,qword ptr [rsp+16]
 cmp dword ptr [rax],0x79742d2d /* --ty */
 jne error
 cmp dword ptr [rax+4],0x00646570 /* ped\0 */
 jne error
 cmp byte ptr [rax+7],0
 jne error
 mov dword ptr [rip+typed_mode],1
.Ltyped_flag_done:
 lea r12,[rip+source]
 xor r13d,r13d
.Lread:
 xor eax,eax
 xor edi,edi
 lea rsi,[r12+r13]
 mov edx,16777217
 sub edx,r13d
 jz error
 syscall
 test eax,eax
 js error
 jz .Lread_done
 add r13d,eax
 cmp r13d,16777216
 ja error
 jmp .Lread
.Lread_done:
.ifdef KRU_R309_CAPACITY
 mov [rip+r309_initial_stack],rsp
 mov [rip+r309_source_len],r13
.L309_parse_input:
.endif
 test r13d,r13d
 jz error
 lea rax,[r12+r13]
 mov qword ptr [rip+endptr],rax
 mov qword ptr [rip+cursor],r12
 /* Ignore a UTF-8 BOM at the start of input; preserve the underlying buffer
    so byte-based source diagnostics still refer to the original text. */
 cmp r13d,3
 jb .Lno_bom
 cmp byte ptr [r12],0xef
 jne .Lno_bom
 cmp byte ptr [r12+1],0xbb
 jne .Lno_bom
 cmp byte ptr [r12+2],0xbf
 jne .Lno_bom
 lea rax,[r12+3]
 mov qword ptr [rip+cursor],rax
.Lno_bom:
 /* Pass one: collect named functions, param signatures, and source bodies. */
.Lpre_fn:
 call skip
 mov rax,qword ptr [rip+cursor]
 cmp rax,qword ptr [rip+endptr]
 jae .Lpre_done
 mov eax,dword ptr [rip+nfunc]
 mov dword ptr [rip+scanfun],eax
 call take_id
 lea rdi,[rip+kw_pub]
 call word_eq
 test eax,eax
 jz .Lpre_fn_word
 call take_id
.Lpre_fn_word:
 /* Codex named structures: pass-one layout-only declarations. */
 lea rdi,[rip+kw_struct]
 call word_eq
 test eax,eax
 jz .Lpre_fn_real
 call parse_struct_decl
 jmp .Lpre_fn
.Lpre_fn_real:
 /* Definitions are processed once in source order, before any function
    body is compiled. They are immutable, typed and side-effect-free. */
 lea rdi,[rip+kw_const]
 call word_eq
 test eax,eax
 jz .Lpre_fn_actual
 call parse_global_const
 jmp .Lpre_fn
.Lpre_fn_actual:
 cmp dword ptr [rip+nfunc],256
 jae error_function_capacity
 lea rdi,[rip+kw_fn]
 call word_eq
 test eax,eax
 jz error
 call take_name
 mov edi,dword ptr [rip+scanfun]
 lea rdx,[rip+fnptr]
 mov qword ptr [rdx+rdi*8],rbx
 lea rdx,[rip+fnlen]
 mov dword ptr [rdx+rdi*4],ecx
 mov edi,'('
 call expect_chr
 mov dword ptr [rip+argscan],0
 call skip
 mov rax,qword ptr [rip+cursor]
 cmp byte ptr [rax],')'
 je .Lparams_done
.Lparam:
 mov eax,dword ptr [rip+argscan]
 cmp eax,16
 jae error_parameter_capacity
 call take_name
 mov edi,dword ptr [rip+scanfun]
 imul edi,edi,16
 add edi,dword ptr [rip+argscan]
 lea rdx,[rip+paramptr]
 mov qword ptr [rdx+rdi*8],rbx
 lea rdx,[rip+paramlen]
 mov dword ptr [rdx+rdi*4],ecx
 mov edi,':'
 call expect_chr
 call take_id
 call check_signature_type
 inc dword ptr [rip+argscan]
 call skip
 mov rax,qword ptr [rip+cursor]
 cmp byte ptr [rax],','
 jne .Lparams_done
 mov edi,','
 call expect_chr
 jmp .Lparam
.Lparams_done:
 mov edi,')'
 call expect_chr
 /* R172: omitted return annotations use implicit i32/zero on fallthrough.
    This is deliberately not a unit/void type: call sites see an i32. */
 call peek
 cmp al,'-'
 je .Lexplicit_return_annotation
 mov edx,dword ptr [rip+scanfun]
 lea rdi,[rip+fntype]
 mov dword ptr [rdi+rdx*4],1
 lea rdi,[rip+fnimplicit]
 mov byte ptr [rdi+rdx],1
 jmp .Lreturn_annotation_done
.Lexplicit_return_annotation:
 mov edi,'-'
 call expect_chr
 mov edi,'>'
 call expect_chr
 call take_id
 call read_function_type
.Lreturn_annotation_done:
 mov edi,'{'
 call expect_chr
 mov edi,dword ptr [rip+scanfun]
 mov rax,qword ptr [rip+cursor]
 lea rdx,[rip+bodystart]
 mov qword ptr [rdx+rdi*8],rax
 lea rdx,[rip+fnargc]
 mov eax,dword ptr [rip+argscan]
 mov dword ptr [rdx+rdi*4],eax
 /* Scan balanced braces including comments, without parsing body yet. */
 mov rbx,qword ptr [rip+cursor]
 mov ecx,1
.Lbody_scan:
 cmp rbx,qword ptr [rip+endptr]
 jae error
 mov al,byte ptr [rbx]
 cmp al,'/'
 jne .Lbrace_ch
 lea rdx,[rbx+1]
 cmp rdx,qword ptr [rip+endptr]
 jae .Lbrace_ch
 cmp byte ptr [rdx],'/'
 je .Lbody_line_comment
 cmp byte ptr [rdx],'*'
 jne .Lbrace_ch
 add rbx,2
 push r8
 mov r8d,1
.Lbody_block_comment:
 cmp rbx,qword ptr [rip+endptr]
 jae error
 cmp byte ptr [rbx],'/'
 jne .Lbody_block_close
 lea rdx,[rbx+1]
 cmp rdx,qword ptr [rip+endptr]
 jae .Lbody_block_close
 cmp byte ptr [rdx],'*'
 jne .Lbody_block_close
 inc r8d
 add rbx,2
 jmp .Lbody_block_comment
.Lbody_block_close:
 cmp byte ptr [rbx],'*'
 jne .Lbody_block_advance
 lea rdx,[rbx+1]
 cmp rdx,qword ptr [rip+endptr]
 jae .Lbody_block_advance
 cmp byte ptr [rdx],'/'
 jne .Lbody_block_advance
 dec r8d
 add rbx,2
 test r8d,r8d
 jnz .Lbody_block_comment
 pop r8
 jmp .Lbody_scan
.Lbody_block_advance:
 inc rbx
 jmp .Lbody_block_comment
.Lbody_line_comment:
 add rbx,2
.Lcomment:
 cmp rbx,qword ptr [rip+endptr]
 jae error
 cmp byte ptr [rbx],10
 je .Lbody_scan
 inc rbx
 jmp .Lcomment
.Lbrace_ch:
 cmp al,'{'
 jne .Lclose_check
 inc ecx
.Lclose_check:
 cmp al,'}'
 jne .Lscan_step
 dec ecx
 jnz .Lscan_step
 mov edi,dword ptr [rip+scanfun]
 lea rdx,[rip+bodyend]
 mov qword ptr [rdx+rdi*8],rbx
 inc rbx
 mov qword ptr [rip+cursor],rbx
 inc dword ptr [rip+nfunc]
 jmp .Lpre_fn
.Lscan_step:
 inc rbx
 jmp .Lbody_scan
.Lpre_done:
 cmp dword ptr [rip+nfunc],0
 je .Lerror_missing_main
 /* Reject duplicate function definitions before resolution. */
 xor r10d,r10d
.Ldup_outer:
 cmp r10d,dword ptr [rip+nfunc]
 jae .Ldups_checked
 xor r9d,r9d
.Ldup_inner:
 cmp r9d,r10d
 jae .Ldup_next
 lea rdx,[rip+fnlen]
 mov ecx,dword ptr [rdx+r10*4]
 cmp ecx,dword ptr [rdx+r9*4]
 jne .Ldup_inner_next
 lea rdx,[rip+fnptr]
 mov rbx,qword ptr [rdx+r10*8]
 mov rsi,qword ptr [rdx+r9*8]
 xor edi,edi
.Ldup_cmp:
 cmp edi,ecx
 jae .Lerror_duplicate_function
 mov al,byte ptr [rbx+rdi]
 cmp al,byte ptr [rsi+rdi]
 jne .Ldup_inner_next
 inc edi
 jmp .Ldup_cmp
.Ldup_inner_next:
 inc r9d
 jmp .Ldup_inner
.Ldup_next:
 inc r10d
 jmp .Ldup_outer
.Ldups_checked:
 /* Swap the main function to function index zero. Names/signatures/body pairs. */
 mov dword ptr [rip+mainidx],-1
 xor r15d,r15d
.Lfind_main:
 cmp r15d,dword ptr [rip+nfunc]
 jae .Lmain_found
 lea rbx,[rip+fnptr]
 mov rbx,qword ptr [rbx+r15*8]
 lea rdx,[rip+fnlen]
 mov ecx,dword ptr [rdx+r15*4]
 lea rdi,[rip+kw_main]
 call word_eq
 test eax,eax
 jz .Lmain_next
 mov dword ptr [rip+mainidx],r15d
.Lmain_next:
 inc r15d
 jmp .Lfind_main
.Lmain_found:
 mov eax,dword ptr [rip+mainidx]
 test eax,eax
 js .Lerror_missing_main
 cmp eax,0
 je .Lprep_output
 /* swap all descriptor fields including param table; no duplicate main allowed. */
 mov ecx,eax
 mov edx,16
 lea r8,[rip+paramptr]
 lea r9,[rip+paramlen]
 lea r11,[rip+paramtype]
 xor r10d,r10d
.Lswap_params:
 mov eax,dword ptr [r9+r10*4]
 mov esi,ecx
 imul esi,esi,16
 add esi,r10d
 mov edi,dword ptr [r9+rsi*4]
 mov dword ptr [r9+r10*4],edi
 mov dword ptr [r9+rsi*4],eax
 mov al,byte ptr [r11+r10]
 mov dil,byte ptr [r11+rsi]
 mov byte ptr [r11+r10],dil
 mov byte ptr [r11+rsi],al
 /* Aggregate signature metadata must follow the parameter permutation. */
 lea rdx,[rip+paramagg]
 mov al,byte ptr [rdx+r10]
 mov dil,byte ptr [rdx+rsi]
 mov byte ptr [rdx+r10],dil
 mov byte ptr [rdx+rsi],al
 mov rax,qword ptr [r8+r10*8]
 mov rdi,qword ptr [r8+rsi*8]
 mov qword ptr [r8+r10*8],rdi
 mov qword ptr [r8+rsi*8],rax
 inc r10d
 cmp r10d,16
 jb .Lswap_params
 lea r8,[rip+fnagg]
 call swap_byte
 lea r8,[rip+fnimplicit]
 call swap_byte
 lea r8,[rip+fnrethi]
 call swap_byte
 lea r8,[rip+fntype]
 call swap_dword
 lea r8,[rip+fnptr]
 call swap_qword
 lea r8,[rip+bodystart]
 call swap_qword
 lea r8,[rip+bodyend]
 call swap_qword
 lea r8,[rip+fnlen]
 call swap_dword
 lea r8,[rip+fnargc]
 call swap_dword
.Lprep_output:
 /* Original function indexes have been permuted, including parameter types. */
 xor r11d,r11d
.Lverify_param_fns:
 cmp r11d,dword ptr [rip+nfunc]
 jae .Lparam_types_valid
 lea rdx,[rip+fntype]
 mov r10d,dword ptr [rdx+r11*4]
 lea rdx,[rip+fnargc]
 mov r9d,dword ptr [rdx+r11*4]
 xor r8d,r8d
.Lverify_param_one:
 cmp r8d,r9d
 jae .Lverify_param_next
 mov edi,r11d
 imul edi,edi,16
 add edi,r8d
 lea rdx,[rip+paramtype]
 movzx eax,byte ptr [rdx+rdi]
 cmp eax,1
 jb error
 cmp eax,4
 ja error
 /* R127: when an INTEGER,INTEGER aggregate could not fit at GPR #6,
    SysV allocates the WHOLE aggregate on the stack. The remaining R9
    belongs to the first later argument whose ABI classification uses one
    eightbyte, including a nominal single-field or packed 2x32 struct.
    A second two-eightbyte aggregate must also spill whole and must NOT
    consume that register. Keep the hole until a fitting parameter occurs. */
 lea rdx,[rip+abi_hole_pending]
 cmp byte ptr [rdx+r11],0
 je .Lverify_no_hole_claim
 lea rdx,[rip+paramagg]
 movzx edx,byte ptr [rdx+rdi]
 test edx,edx
 jz .Lverify_claim_hole
 push rdx
 dec edx
 lea r10,[rip+struct_fields_total]
 cmp qword ptr [r10+rdx*8],1
 je .Lverify_claim_hole_popped
 mov edi,edx
 inc edi
 call is_packed_pair
 mov edi,r11d
 imul edi,edi,16
 add edi,r8d
 test eax,eax
 pop rdx
 jnz .Lverify_claim_hole_packed
 /* Not a one-eightbyte argument: leave the hole for a later value. */
 lea rdx,[rip+paramtype]
 movzx eax,byte ptr [rdx+rdi]
 jmp .Lverify_no_hole_claim
.Lverify_claim_hole_popped:
 pop rdx
.Lverify_claim_hole:
 lea rdx,[rip+paramstart]
 mov byte ptr [rdx+rdi],5
 mov edx,r11d
 imul edx,edx,16
 add edx,5
 lea r10,[rip+abitypes]
 mov byte ptr [r10+rdx],al
 jmp .Lverify_claim_finish
.Lverify_claim_hole_packed:
 /* Pack two u32/i32 fields into one u64 ABI slot, not two arguments. */
 mov eax,3
 jmp .Lverify_claim_hole
.Lverify_claim_finish:
 lea rdx,[rip+abi_hole_pending]
 mov byte ptr [rdx+r11],0
 inc r8d
 jmp .Lverify_param_one
.Lverify_no_hole_claim:
 /* The source parameter and the physical register slots are distinct.
    Multiword structs expand into two typed ABI slots, never a pointer. */
 lea rdx,[rip+fnabiargc]
 mov ecx,dword ptr [rdx+r11*4]
 cmp ecx,16
 jae error_parameter_capacity
 lea rdx,[rip+paramstart]
 mov byte ptr [rdx+rdi],cl
 mov edx,r11d
 imul edx,edx,16
 add edx,ecx
 lea r10,[rip+abitypes]
 mov byte ptr [r10+rdx],al
 inc ecx
 lea rdx,[rip+paramagg]
 movzx edx,byte ptr [rdx+rdi]
 test edx,edx
 jz .Lverify_phys_done
 dec edx
 lea r10,[rip+struct_fields_total]
 cmp qword ptr [r10+rdx*8],2
 jne .Lverify_phys_done
 /* Two 32-bit INTEGER fields share one little-endian eightbyte in SysV. */
 cmp eax,1
 je .Lverify_packed_first
 cmp eax,4
 jne .Lverify_pair64
.Lverify_packed_first:
 push rdx
 mov edi,edx
 shl edi,6
 lea r10,[rip+struct_field_scalar_type]
 movzx edi,byte ptr [r10+rdi+1]
 cmp edi,1
 je .Lverify_packed_second_ok
 cmp edi,4
 je .Lverify_packed_second_ok
 pop rdx
 jmp .Lverify_pair64
.Lverify_packed_second_ok:
 pop rdx
 mov edi,r11d
 imul edi,edi,16
 lea r10,[rip+abitypes]
 lea edi,[edi+ecx-1]
 mov byte ptr [r10+rdi],3 /* incoming ABI register is u64 */
 jmp .Lverify_phys_done
.Lverify_pair64:
 /* Two 64-bit fields classify as INTEGER, INTEGER. A two-eightbyte
    aggregate must fit wholly in GPR argument slots; reject a split. */
 cmp ecx,5
 jbe .Lverify_first64_check
 /* Stack-classified INTEGER pairs occupy two adjacent eightbyte slots. */
 cmp ecx,15
 ja error_parameter_capacity
 /* Once all six GPRs have been consumed, following parameters also stay
    on the stack in source order. No register hole needs special handling. */
 cmp ecx,7
 jae .Lverify_first64_check
 /* With exactly five GPRs consumed, the entire pair spills. If a
    scalar immediately follows, it reclaims the unused sixth GPR slot;
    all later arguments continue at their original stack offsets. */
 cmp ecx,6
 jne error_parameter_capacity
 mov edi,r9d
 dec edi
 cmp r8d,edi
 je .Lverify_hole_classified
 lea r10,[rip+abi_hole_pending]
 mov byte ptr [r10+r11],1
.Lverify_hole_classified:
 /* Move the first field's type from ABI slot 5 to slot 6 and insert a
    harmless scalar in slot 5; call lowering materializes its value. */
 mov edx,r11d
 imul edx,edx,16
 add edx,5
 lea r10,[rip+abitypes]
 mov byte ptr [r10+rdx+1],al
 mov byte ptr [r10+rdx],2
 mov edi,r11d
 imul edi,edi,16
 add edi,r8d
 lea r10,[rip+paramstart]
 mov byte ptr [r10+rdi],6
 /* Restore the nominal struct index after editing the physical ABI map. */
 lea r10,[rip+paramagg]
 movzx edx,byte ptr [r10+rdi]
 dec edx
 inc ecx
.Lverify_first64_check:
 cmp eax,1
 je .Lverify_first64
 cmp eax,2
 je .Lverify_first64
 cmp eax,3
 je .Lverify_first64
 cmp eax,4
 jne error
.Lverify_first64:
 shl edx,6
 inc edx
 lea r10,[rip+struct_field_scalar_type]
 movzx eax,byte ptr [r10+rdx]
 cmp eax,1
 je .Lverify_second64
 cmp eax,2
 je .Lverify_second64
 cmp eax,3
 je .Lverify_second64
 cmp eax,4
 jne error
.Lverify_second64:
 mov edx,r11d
 imul edx,edx,16
 add edx,ecx
 lea r10,[rip+abitypes]
 mov byte ptr [r10+rdx],al
 inc ecx
.Lverify_phys_done:
 lea rdx,[rip+fnabiargc]
 mov dword ptr [rdx+r11*4],ecx
 inc r8d
 jmp .Lverify_param_one
.Lverify_param_next:
 inc r11d
 jmp .Lverify_param_fns
.Lparam_types_valid:
 cmp dword ptr [rip+fnargc],1
 ja error /* ELF startup passes argc as a single integer */
 cmp byte ptr [rip+paramagg],0
 jne error /* main's argc is scalar, never an aggregate */
 cmp byte ptr [rip+fnagg],0
 jne error /* ELF startup requires scalar main return */
 lea r14,[rip+output]
 mov rax,0x373330524948524b /* KRHIR037 */
 mov qword ptr [r14],rax
 mov eax,dword ptr [rip+nfunc]
 mov dword ptr [r14+8],eax
 xor r15d,r15d
.Lcompile_fun:
 cmp r15d,dword ptr [rip+nfunc]
 jae .Lcompiled
 mov dword ptr [rip+curfun],r15d
 lea rdx,[rip+fntype]
 mov eax,dword ptr [rdx+r15*4]
 mov dword ptr [rip+curtype],eax
 lea rdx,[rip+fnargc]
 lea rdx,[rip+fnabiargc]
 mov eax,dword ptr [rdx+r15*4]
 mov dword ptr [rip+nextreg],eax
 test r15d,r15d
 jnz .Lmain_reg_reserved
 test eax,eax
 jnz .Lmain_reg_reserved
 /* Reserve an unbound v0 so main-only argc() can use the startup parameter. */
 mov dword ptr [rip+nextreg],1
.Lmain_reg_reserved:
.ifdef KRU_R309_CAPACITY
 /* Per-function pools. Old slots in the arrays are outside these counts. */
 mov qword ptr [rip+r309_scratch_counts],0
 mov qword ptr [rip+r309_scratch_counts+8],0
 mov dword ptr [rip+r309_trap_head],-1
.endif
 /* A per-vreg scalar type map belongs to each compiled function. */
 lea rdi,[rip+regtype]
 xor eax,eax
 mov ecx,256
 rep stosb
 lea r8,[rip+fnabiargc]
 mov ecx,dword ptr [r8+r15*4]
 xor edx,edx
.Ltype_params:
 cmp edx,ecx
 jae .Ltype_params_done
 mov eax,r15d
 imul eax,eax,16
 add eax,edx
 lea r8,[rip+abitypes]
 mov al,byte ptr [r8+rax]
 lea r8,[rip+regtype]
 mov byte ptr [r8+rdx],al
 inc edx
 jmp .Ltype_params
.Ltype_params_done:
 /* Reserve type information for implicit main(argc). */
 test r15d,r15d
 jne .Lparams_typed
 cmp dword ptr [rip+fnargc],0
 jne .Lparams_typed
 mov eax,dword ptr [rip+curtype]
 mov byte ptr [rip+regtype],al
.Lparams_typed:
 /* Names table v0..vargc-1, local temps unbound. */
 lea rdi,[rip+varptr]
 xor eax,eax
 mov ecx,256
 rep stosq
 lea rdi,[rip+varlen]
 mov ecx,256
 rep stosd
 lea rdi,[rip+vardepth]
 mov ecx,256
 rep stosd
 lea rdi,[rip+varmutable]
 mov ecx,256
 rep stosb
 lea rdi,[rip+ref_target]
 mov ecx,256
 rep stosb
 lea rdi,[rip+aggregate_type]
 mov ecx,256
 rep stosb
 /* Parameter-unpacking records belong to the function's instruction range. */
 lea rbx,[r14+r15*8+16]
 mov eax,dword ptr [rip+ninsn]
 mov word ptr [rbx],ax
 lea rdx,[rip+fnabiargc]
 mov eax,dword ptr [rdx+r15*4]
 mov byte ptr [rbx+4],al
 xor ebx,ebx
.Lcopy_param:
 lea rax,[rip+fnargc]
 cmp ebx,dword ptr [rax+r15*4]
 jae .Lparam_copied
 mov eax,r15d
 imul eax,eax,16
 add eax,ebx
 lea rdx,[rip+paramlen]
 mov ecx,dword ptr [rdx+rax*4]
 lea rdx,[rip+paramptr]
 mov rsi,qword ptr [rdx+rax*8]
 push rbx
 mov rbx,rsi
 push rsi
 push rcx
 call lookup_var
 cmp eax,-1
 jne error /* duplicate parameter identifier */
 pop rcx
 pop rsi
 pop rbx
 mov edi,r15d
 imul edi,edi,16
 add edi,ebx
 lea rdx,[rip+paramstart]
 movzx r10d,byte ptr [rdx+rdi]
 lea rdx,[rip+varptr]
 mov qword ptr [rdx+r10*8],rsi
 lea rdx,[rip+varlen]
 mov dword ptr [rdx+r10*4],ecx
 lea rdx,[rip+vardepth]
 mov dword ptr [rdx+r10*4],1
 /* Register slots belong to the ABI; names belong to source parameters.
    The second field of a 2x64 struct is a separate incoming SSA register. */
 lea rdx,[rip+paramagg]
 movzx eax,byte ptr [rdx+rdi]
 test eax,eax
 jz .Lcopy_param_done_agg
 lea rdx,[rip+aggregate_type]
 mov byte ptr [rdx+r10],al
 mov edx,r10d
 shl edx,6
 lea rdi,[rip+aggregate_fields]
 mov byte ptr [rdi+rdx],r10b
 movzx ecx,al
 dec ecx
 lea rdi,[rip+struct_fields_total]
 cmp qword ptr [rdi+rcx*8],2
 jne .Lcopy_param_done_agg
 /* Only two full eightbytes have independent vreg argument slots.
    Packed 32-bit fields are explicitly extracted into fresh typed SSA. */
 push r10
 mov edi,ecx
 inc edi
 call is_packed_pair
 pop r10
 test eax,eax
 jnz .Lcopy_param_unpack
 jmp .Lcopy_param_pair64
.Lcopy_param_unpack:
 push rbx
 mov edi,r10d
 call unpack_u32_pair_param
 pop rbx
 jmp .Lcopy_param_done_agg
.Lcopy_param_pair64:
 mov edx,r10d
 shl edx,6
 inc r10d
 lea rdi,[rip+aggregate_fields]
 mov byte ptr [rdi+rdx+1],r10b
.Lcopy_param_done_agg:
 inc ebx
 jmp .Lcopy_param
.Lparam_copied:
 lea rdx,[rip+bodystart]
 mov rax,qword ptr [rdx+r15*8]
 mov qword ptr [rip+cursor],rax
 call parse_block
 test eax,eax
 jnz .Lbody_has_return
 mov ecx,dword ptr [rip+curfun]
 lea rdx,[rip+fnimplicit]
 cmp byte ptr [rdx+rcx],1
 jne .Lerror_missing_return /* explicit return requires all paths */
 /* Zero-cost return-type shorthand: an omitted annotation returns i32(0)
    on fallthrough, with no new IR type or general ABI convention. */
 mov dword ptr [rip+curtype],1
 xor eax,eax
 call emit_const
 call emit_return
.Lbody_has_return:
.ifdef KRU_R309_CAPACITY
 cmp dword ptr [rip+r309_trap_head],-1
 je .L309_no_trap
 mov edi,[rip+r309_trap_head]
 mov esi,[rip+ninsn]
 lea r8,[r14+2064]
.L309_patch_trap:
 mov eax,[r8+rdi*8+4]
 mov [r8+rdi*8+4],esi
 mov edi,eax
 cmp edi,-1
 jne .L309_patch_trap
 call emit_runtime_trap
.L309_no_trap:
.endif
 /* A dead return makes patched end targets valid records in this wire ABI.
    The unreachable terminator MUST match the declared return ABI. */
 mov ecx,dword ptr [rip+curfun]
 lea r11,[rip+fnrethi]
 cmp byte ptr [r11+rcx],0
 je .Ldead_scalar_return
 xor eax,eax
 call emit_const
 push rax
 mov ecx,dword ptr [rip+curfun]
 lea r11,[rip+fnrethi]
 movzx eax,byte ptr [r11+rcx]
 mov dword ptr [rip+curtype],eax
 xor eax,eax
 call emit_const
 mov edi,eax
 pop rax
 call emit_return_two
 jmp .Ldead_return_done
.Ldead_scalar_return:
 xor eax,eax
 call emit_const
 call emit_return
.Ldead_return_done:
 lea rdx,[rip+bodyend]
 mov rax,qword ptr [rdx+r15*8]
 inc rax
 cmp qword ptr [rip+cursor],rax
 jne error
 /* Wire ABI requires a final return, including an unreachable epilogue. */
 mov ecx,dword ptr [rip+ninsn]
 test ecx,ecx
 jz error
 dec ecx
 lea rbx,[r14+2064]
 lea rbx,[rbx+rcx*8]
 mov ecx,dword ptr [rip+curfun]
 lea r11,[rip+fnrethi]
 cmp byte ptr [r11+rcx],0
 je .Lfinal_scalar
 cmp byte ptr [rbx],40
 jne error
 jmp .Lfinal_checked
.Lfinal_scalar:
 cmp byte ptr [rbx],6
 jne error
.Lfinal_checked:
 mov eax,dword ptr [rip+ninsn]
 mov dword ptr [rip+endinsn],eax
 lea rbx,[r14+r15*8+16]
 movzx ecx,word ptr [rbx]
 sub eax,ecx
 mov word ptr [rbx+2],ax
 /* Preserve the scalar type of every allocated vreg for typed HIR. */
 mov eax,r15d
 shl eax,8
 lea rdi,[rip+fnregtypes]
 add rdi,rax
 lea rsi,[rip+regtype]
 mov ecx,256
 rep movsb
 inc r15d
 jmp .Lcompile_fun
.Lcompiled:
 /* Program composition uses local SSA once the legacy carrier no longer fits. */
 mov eax,dword ptr [rip+nfunc]
 cmp eax,64
 ja .Lselect_program161
 mov eax,dword ptr [rip+ninsn]
 cmp eax,511
 jbe .Lprogram161_selected
.Lselect_program161:
 mov dword ptr [rip+program161_mode],1
 mov dword ptr [rip+typed_mode],1
 mov dword ptr [rip+pair_mode],1
.Lprogram161_selected:
 cmp dword ptr [rip+hiddenargc],0
 je .Lhidden_argc_checked
 cmp dword ptr [rip+callsmain],0
 jne error /* source main() has no explicit argument for this hidden parameter */
.Lhidden_argc_checked:
 mov eax,dword ptr [rip+ninsn]
 test eax,eax
 jz error
 mov dword ptr [r14+12],eax
 /* Compact records from the fixed scratch offset 2064 to the wire-format
    record start (16 + nfunc * 8), overlapping copy is forwards-safe. */
 mov ecx,eax
 shl ecx,3
 lea rsi,[r14+2064]
 mov edx,dword ptr [rip+nfunc]
 lea edx,[rdx*8+16]
 lea rdi,[r14+rdx]
 rep movsb
 mov eax,dword ptr [rip+ninsn]
 lea edx,[rdx+rax*8]
 /* A wide HIR can exceed PIPE_BUF. Handle short writes correctly. */
 /* R58.6 compact typed sidecar: KRHTYP59, counts, F return type
    IDs, then F * 256 virtual-register type IDs. No padding for unused
    function slots. The legacy instruction core is byte-identical. */
 cmp dword ptr [rip+typed_mode],0
 je .Lwrite_legacy
 mov rax,0x393550595448524b /* KRHTYP59 */
 cmp dword ptr [rip+pair_mode],0
 je .Lwrite_type_magic
 mov rax,0x323650595448524b /* KRHTYP62 */
.Lwrite_type_magic:
 mov qword ptr [rdi],rax
 mov eax,dword ptr [rip+nfunc]
 mov dword ptr [rdi+8],eax
 mov eax,dword ptr [rip+ninsn]
 mov dword ptr [rdi+12],eax
 add rdi,16
 lea rsi,[rip+fntype]
 mov ecx,dword ptr [rip+nfunc]
.Lwrite_ret_types:
 mov eax,dword ptr [rsi]
 mov byte ptr [rdi],al
 inc rdi
 add rsi,4
 loop .Lwrite_ret_types
 lea rsi,[rip+fnregtypes]
 mov ecx,dword ptr [rip+nfunc]
 shl ecx,8
 rep movsb
 mov eax,dword ptr [rip+nfunc]
 imul eax,eax,257
 add eax,16
 add edx,eax
 mov rax,0x393530524948524b /* KRHIR059 */
 cmp dword ptr [rip+pair_mode],0
 je .Ltyped_output_magic_ready
 mov ecx,dword ptr [rip+nfunc]
 lea rsi,[rip+fnrethi]
 rep movsb
 mov ecx,dword ptr [rip+nfunc]
 add edx,ecx
 mov rax,0x323630524948524b /* KRHIR062 */
.Ltyped_output_magic_ready:
 cmp dword ptr [rip+program161_mode],0
 je .Loutput_program_magic_ready
 movabs rax,0x313631524948524b /* KRHIR161 */
.Loutput_program_magic_ready:
 mov qword ptr [r14],rax
.Lwrite_legacy:
 lea rsi,[rip+output]
.Lwrite_hir:
 test edx,edx
 jz .Lwrite_complete
 mov eax,1
 mov edi,1
 syscall
 test eax,eax
 jle error
 add rsi,rax
 sub edx,eax
 jmp .Lwrite_hir
.Lwrite_complete:
 xor edi,edi
 mov eax,60
 syscall
/* swap descriptor indexes 0 and ecx */
swap_qword:
 mov rax,qword ptr [r8]
 mov rdx,qword ptr [r8+rcx*8]
 mov qword ptr [r8],rdx
 mov qword ptr [r8+rcx*8],rax
 ret
swap_byte: /* swap indexed bytes (index 0 and ecx), base r8 */
 mov al,byte ptr [r8]
 mov dl,byte ptr [r8+rcx]
 mov byte ptr [r8],dl
 mov byte ptr [r8+rcx],al
 ret
swap_dword:
 mov eax,dword ptr [r8]
 mov edx,dword ptr [r8+rcx*4]
 mov dword ptr [r8],edx
 mov dword ptr [r8+rcx*4],eax
 ret
/* skip ASCII spaces and line comments, leave cursor at next token */
skip:
 mov rsi,qword ptr [rip+cursor]
.Lskip_loop:
 cmp rsi,qword ptr [rip+endptr]
 jae .Lskip_end
 mov al,byte ptr [rsi]
 cmp al,' '
 je .Lskip_advance
 cmp al,9
 je .Lskip_advance
 cmp al,10
 je .Lskip_advance
 cmp al,13
 je .Lskip_advance
 cmp al,'/'
 jne .Lskip_end
 lea rdx,[rsi+1]
 cmp rdx,qword ptr [rip+endptr]
 jae .Lskip_end
 cmp byte ptr [rdx],'/'
 je .Lskip_line_comment
 cmp byte ptr [rdx],'*'
 jne .Lskip_end
 add rsi,2
 push r8
 mov r8d,1
.Lskip_block_comment:
 cmp rsi,qword ptr [rip+endptr]
 jae error
 cmp byte ptr [rsi],'/'
 jne .Lskip_block_close
 lea rdx,[rsi+1]
 cmp rdx,qword ptr [rip+endptr]
 jae .Lskip_block_close
 cmp byte ptr [rdx],'*'
 jne .Lskip_block_close
 inc r8d
 add rsi,2
 jmp .Lskip_block_comment
.Lskip_block_close:
 cmp byte ptr [rsi],'*'
 jne .Lskip_block_advance
 lea rdx,[rsi+1]
 cmp rdx,qword ptr [rip+endptr]
 jae .Lskip_block_advance
 cmp byte ptr [rdx],'/'
 jne .Lskip_block_advance
 dec r8d
 add rsi,2
 test r8d,r8d
 jnz .Lskip_block_comment
 pop r8
 jmp .Lskip_loop
.Lskip_block_advance:
 inc rsi
 jmp .Lskip_block_comment
.Lskip_line_comment:
 add rsi,2
 /* Baseline x86-64 SSE2 scans 16 comment bytes at a time. Never read
    beyond endptr, including when stdin has no terminating newline. */
 movdqu xmm0,xmmword ptr [rip+newline16]
.Lcomment_vector:
 lea rdx,[rsi+16]
 cmp rdx,qword ptr [rip+endptr]
 ja .Lcomment_tail
 movdqu xmm1,xmmword ptr [rsi]
 pcmpeqb xmm1,xmm0
 pmovmskb edx,xmm1
 test edx,edx
 jnz .Lcomment_found
 add rsi,16
 jmp .Lcomment_vector
.Lcomment_found:
 bsf edx,edx
 lea rsi,[rsi+rdx+1]
 jmp .Lskip_loop
.Lcomment_tail:
 cmp rsi,qword ptr [rip+endptr]
 jae .Lskip_end
 cmp byte ptr [rsi],10
 je .Lskip_loop
 inc rsi
 jmp .Lcomment_tail
.Lskip_advance:
 inc rsi
 jmp .Lskip_loop
.Lskip_end:
 mov qword ptr [rip+cursor],rsi
 ret
/* take ASCII identifier, return rbx=start ecx=length; updates cursor. */
take_id:
 call skip
 mov rbx,qword ptr [rip+cursor]
 cmp rbx,qword ptr [rip+endptr]
 jae error
 mov al,byte ptr [rbx]
 call is_alpha
 test eax,eax
 jz error
 mov rsi,rbx
.Lid_next:
 cmp rsi,qword ptr [rip+endptr]
 jae .Lid_end
 mov al,byte ptr [rsi]
 call is_alnum
 test eax,eax
 jnz .Lid_char
 /* Qualified names are first-class function identifiers: math::min.
    Single ':' is still the type annotation delimiter. */
 cmp byte ptr [rsi],':'
 jne .Lid_end
 lea rdi,[rsi+2]
 cmp rdi,qword ptr [rip+endptr]
 jae .Lid_end
 cmp byte ptr [rsi+1],':'
 jne .Lid_end
 mov al,byte ptr [rsi+2]
 call is_alpha
 test eax,eax
 jz error
 add rsi,2
.Lid_char:
 inc rsi
 jmp .Lid_next
.Lid_end:
 mov rcx,rsi
 sub rcx,rbx
 /* All symbol lengths are separately tracked; keep the lexical ceiling
    below one-byte aggregate name-length metadata (128 chars supported). */
 cmp ecx,127
 ja .Lerror_identifier_length
 mov qword ptr [rip+cursor],rsi
 mov qword ptr [rip+last_token_end],rsi
 ret
/* Declaration names reject reserved words. self/Self remain contextual. */
take_name:
 call take_id
reject_reserved:
 push rsi
 push rdi
 lea rsi,[rip+reserved_words]
.Lreserved_next:
 cmp byte ptr [rsi],0
 je .Lreserved_done
 mov rdi,rsi
 call word_eq
 test eax,eax
 jnz error
.Lreserved_skip:
 cmp byte ptr [rsi],0
 je .Lreserved_advance
 inc rsi
 jmp .Lreserved_skip
.Lreserved_advance:
 inc rsi
 jmp .Lreserved_next
.Lreserved_done:
 pop rdi
 pop rsi
 ret
is_alpha:
 cmp al,'_'
 je .Lalpha_true
 cmp al,'a'
 jb .Lalpha_caps
 cmp al,'z'
 jbe .Lalpha_true
.Lalpha_caps:
 cmp al,'A'
 jb .Lalpha_false
 cmp al,'Z'
 jbe .Lalpha_true
.Lalpha_false:
 xor eax,eax
 ret
.Lalpha_true:
 mov eax,1
 ret
is_alnum:
 cmp al,'0'
 jb is_alpha
 cmp al,'9'
 jbe .Ldigit_true
 jmp is_alpha
.Ldigit_true:
 mov eax,1
 ret
/* word_eq: rbx ptr, ecx len, rdi NUL string -> eax boolean. */
word_eq:
 xor eax,eax
 xor edx,edx
.Lword:
 cmp edx,ecx
 jae .Lword_done
 mov r8b,byte ptr [rdi+rdx]
 test r8b,r8b
 jz .Lword_no
 cmp r8b,byte ptr [rbx+rdx]
 jne .Lword_no
 inc edx
 jmp .Lword
.Lword_done:
 cmp byte ptr [rdi+rdx],0
 jne .Lword_no
 mov eax,1
.Lword_no:
 ret
/* expect exact ASCII char in edi, skip whitespace. */
expect_chr:
 push rdi
 call skip
 pop rdi
 mov rsi,qword ptr [rip+cursor]
 cmp rsi,qword ptr [rip+endptr]
 jae error
 cmp byte ptr [rsi],dil
 jne error
 inc rsi
 mov qword ptr [rip+cursor],rsi
 mov qword ptr [rip+last_token_end],rsi
 ret
/* Statement ending: explicit ';', or newline / closing block.
   A newline inside an expression is already consumed by parse_expr. Never
   accept two adjacent statements on one line without ';'. */
expect_stmt_end:
 /* Expression-parser lookahead may have skipped whitespace already. Use
    the end of the most recently consumed token, not the lookahead cursor. */
 mov rsi,qword ptr [rip+last_token_end]
.Lend_scan:
 cmp rsi,qword ptr [rip+endptr]
 jae error
 movzx edx,byte ptr [rsi]
 cmp dl,';'
 je .Lend_consume
 cmp dl,'}'
 je .Lend_close
 cmp dl,10
 je .Lend_newline
 cmp dl,' '
 je .Lend_space
 cmp dl,9
 je .Lend_space
 cmp dl,13
 je .Lend_space
 /* Trailing // comment is a statement terminator at its newline. */
 cmp dl,'/'
 jne error
 lea rdx,[rsi+1]
 cmp rdx,qword ptr [rip+endptr]
 jae error
 cmp byte ptr [rdx],'/'
 je .Lend_comment
 cmp byte ptr [rdx],'*'
 jne error
 add rsi,2
 push r8
 mov r8d,1
.Lend_block_comment:
 cmp rsi,qword ptr [rip+endptr]
 jae error
 cmp byte ptr [rsi],'/'
 jne .Lend_block_close
 lea rdx,[rsi+1]
 cmp rdx,qword ptr [rip+endptr]
 jae .Lend_block_close
 cmp byte ptr [rdx],'*'
 jne .Lend_block_close
 inc r8d
 add rsi,2
 jmp .Lend_block_comment
.Lend_block_close:
 cmp byte ptr [rsi],'*'
 jne .Lend_block_advance
 lea rdx,[rsi+1]
 cmp rdx,qword ptr [rip+endptr]
 jae .Lend_block_advance
 cmp byte ptr [rdx],'/'
 jne .Lend_block_advance
 dec r8d
 add rsi,2
 test r8d,r8d
 jnz .Lend_block_comment
 pop r8
 jmp .Lend_scan
.Lend_block_advance:
 inc rsi
 jmp .Lend_block_comment
.Lend_comment:
 inc rsi
 cmp rsi,qword ptr [rip+endptr]
 jae error
 cmp byte ptr [rsi],10
 jne .Lend_comment
 jmp .Lend_newline
.Lend_space:
 inc rsi
 jmp .Lend_scan
.Lend_newline:
 /* Already scanned lookahead is safe to leave in cursor. */
 ret
.Lend_consume:
 inc rsi
 mov qword ptr [rip+cursor],rsi
 mov qword ptr [rip+last_token_end],rsi
 ret
.Lend_close:
 /* Leave the block terminator unconsumed. */
 mov qword ptr [rip+cursor],rsi
 ret
/* peek: eax=next non-whitespace ASCII char, -1 at EOF. */
peek:
 call skip
 mov rsi,qword ptr [rip+cursor]
 cmp rsi,qword ptr [rip+endptr]
 jae error
 movzx eax,byte ptr [rsi]
 ret
/* All arithmetic values within one function have one machine width. This
 * transitional R58 gate keeps the existing flat 8-byte IR unambiguous.
 * Parameter tokens precede the return type, so compare them to cur scan
 * function's signature after it has been recorded. */
read_function_type:
 mov r9d,1
 lea rdi,[rip+kw_i32]
 call word_eq
 test eax,eax
 jnz .Lset_fntype
 mov r9d,2
 lea rdi,[rip+kw_i64]
 call word_eq
 test eax,eax
 jnz .Lset_fntype
 mov r9d,3
 lea rdi,[rip+kw_u64]
 call word_eq
 test eax,eax
 jnz .Lset_fntype
 mov r9d,4
 lea rdi,[rip+kw_u32]
 call word_eq
 test eax,eax
 jnz .Lset_fntype
 mov r9d,2
 lea rdi,[rip+kw_layout_isize]
 call word_eq
 test eax,eax
 jnz .Lset_fntype
 mov r9d,3
 lea rdi,[rip+kw_layout_usize]
 call word_eq
 test eax,eax
 jnz .Lset_fntype
 /* R121: one INTEGER eightbyte return in RAX, either a one-field
    integer wrapper or a nominal pair of 32-bit integer fields. */
 call lookup_struct_type
 test eax,eax
 js .Lerror_unknown_type
 push rax
 lea r10,[rip+struct_fields_total]
 cmp qword ptr [r10+rax*8],1
 je .Lfnret_one
 mov edi,eax
 inc edi
 call is_packed_pair
 test eax,eax
 jnz .Lfnret_packed
 /* R128: a two-eightbyte INTEGER-class nominal result needs RAX/RDX.
    Only materializable two-field integer structs are accepted, and the
    typed HIR/SSA pair form is mandatory. No implicit pointer/sret ABI. */
 mov eax,dword ptr [rsp]
 lea r10,[rip+struct_fields_total]
 cmp qword ptr [r10+rax*8],2
 jne error
 cmp dword ptr [rip+typed_mode],1
 jne error
 shl eax,6
 lea r10,[rip+struct_field_scalar_type]
 movzx r9d,byte ptr [r10+rax]
 movzx r8d,byte ptr [r10+rax+1]
 cmp r9d,1
 jb error
 cmp r9d,4
 ja error
 cmp r8d,1
 jb error
 cmp r8d,4
 ja error
 /* R129: SysV classifies both scalar integer widths into INTEGER
    eightbytes; preserve the actual source types in KRHTYP62. */
 mov eax,dword ptr [rip+scanfun]
 lea r10,[rip+fnrethi]
 mov byte ptr [r10+rax],r8b
 mov dword ptr [rip+pair_mode],1
 jmp .Lfnret_ok
.Lfnret_packed:
 mov r9d,3 /* packed result has type u64 */
 jmp .Lfnret_ok
.Lfnret_one:
 mov eax,dword ptr [rsp]
 shl eax,6
 lea r10,[rip+struct_field_scalar_type]
 movzx r9d,byte ptr [r10+rax]
 test r9d,r9d
 jz error
.Lfnret_ok:
 pop r8
 mov eax,dword ptr [rip+scanfun]
 lea rdi,[rip+fnagg]
 inc r8d
 mov byte ptr [rdi+rax],r8b
.Lset_fntype:
 mov edx,dword ptr [rip+scanfun]
 lea rdi,[rip+fntype]
 mov dword ptr [rdi+rdx*4],r9d
 ret
check_signature_type:
 /* Save each parameter's named width, defer checking until return known. */
 mov r9d,1
 lea rdi,[rip+kw_i32]
 call word_eq
 test eax,eax
 jnz .Lparam_type_ok
 mov r9d,2
 lea rdi,[rip+kw_i64]
 call word_eq
 test eax,eax
 jnz .Lparam_type_ok
 mov r9d,3
 lea rdi,[rip+kw_u64]
 call word_eq
 test eax,eax
 jnz .Lparam_type_ok
 mov r9d,4
 lea rdi,[rip+kw_u32]
 call word_eq
 test eax,eax
 jnz .Lparam_type_ok
 mov r9d,2
 lea rdi,[rip+kw_layout_isize]
 call word_eq
 test eax,eax
 jnz .Lparam_type_ok
 mov r9d,3
 lea rdi,[rip+kw_layout_usize]
 call word_eq
 test eax,eax
 jnz .Lparam_type_ok
 /* R117 additionally accepts exactly two full 64-bit INTEGER fields;
    classification and all-or-stack decisions happen after signatures parse. */
 call lookup_struct_type
 test eax,eax
 js .Lerror_unknown_type
 lea r10,[rip+struct_fields_total]
 mov rdx,qword ptr [r10+rax*8]
 cmp rdx,1
 je .Lsig_struct_count_ok
 cmp rdx,2
 jne error
 /* A packed INTEGER eightbyte may contain two 32-bit integer fields. */
 push rax
 mov ecx,eax
 shl ecx,6
 lea r10,[rip+struct_field_scalar_type]
 movzx eax,byte ptr [r10+rcx]
 cmp eax,1
 je .Lsig_two_small
 cmp eax,4
 jne .Lsig_check_wide
.Lsig_two_small:
 movzx edx,byte ptr [r10+rcx+1]
 cmp edx,1
 je .Lsig_two_ok
 cmp edx,4
 je .Lsig_two_ok
 /* A 32-bit field followed by a 64-bit field occupies two INTEGER
    eightbytes (offsets 0 and 8), rather than one packed eightbyte. */
 cmp edx,2
 je .Lsig_two_ok
 cmp edx,3
 jne error
.Lsig_two_ok:
 pop rax
 jmp .Lsig_struct_count_ok
.Lsig_check_wide:
 cmp eax,2
 je .Lsig_first_wide
 cmp eax,3
 jne error
.Lsig_first_wide:
 movzx edx,byte ptr [r10+rcx+1]
 cmp edx,1
 je .Lsig_wide_ok
 cmp edx,2
 je .Lsig_wide_ok
 cmp edx,3
 je .Lsig_wide_ok
 cmp edx,4
 jne error
.Lsig_wide_ok:
 pop rax
.Lsig_struct_count_ok:
 mov r8d,eax
 shl eax,6
 lea r10,[rip+struct_field_scalar_type]
 movzx r9d,byte ptr [r10+rax]
 test r9d,r9d
 jz error
 mov eax,dword ptr [rip+scanfun]
 imul eax,eax,16
 add eax,dword ptr [rip+argscan]
 lea rdi,[rip+paramagg]
 inc r8d
 mov byte ptr [rdi+rax],r8b
.Lparam_type_ok:
 mov eax,dword ptr [rip+scanfun]
 imul eax,eax,16
 add eax,dword ptr [rip+argscan]
 lea rdi,[rip+paramtype]
 mov byte ptr [rdi+rax],r9b
 ret
check_local_type:
 mov r9d,1
 lea rdi,[rip+kw_i32]
 call word_eq
 test eax,eax
 jnz .Llocal_type_check
 mov r9d,2
 lea rdi,[rip+kw_i64]
 call word_eq
 test eax,eax
 jnz .Llocal_type_check
 mov r9d,3
 lea rdi,[rip+kw_u64]
 call word_eq
 test eax,eax
 jnz .Llocal_type_check
 mov r9d,4
 lea rdi,[rip+kw_u32]
 call word_eq
 test eax,eax
 jnz .Llocal_type_check
 mov r9d,2
 lea rdi,[rip+kw_layout_isize]
 call word_eq
 test eax,eax
 jnz .Llocal_type_check
 mov r9d,3
 lea rdi,[rip+kw_layout_usize]
 call word_eq
 test eax,eax
 jz .Lerror_unknown_type
.Llocal_type_check:
 mov dword ptr [rip+curtype],r9d
 ret
.ifdef KRU_R309_CAPACITY
/* Reparse the same in-memory input at most once. No source, HIR or ELF
   has been published on either capacity error. Restore every parser BSS
   object, including the register map and all loop/aggregate/ABI state. */
r309_replay:
 mov rsp,[rip+r309_initial_stack]
 mov r13,[rip+r309_source_len]
 lea r12,[rip+source]
 mov r8d,[rip+typed_mode]
 /* Before serialization, output contains only the reserved descriptor
    area and ninsn records starting at byte 2064. Avoid first-touching
    the unused remainder of the 1 MiB output reservation on a retry. */
 mov ecx,[rip+ninsn]
 lea ecx,[rcx*8+2064]
 lea rdi,[rip+output]
 xor eax,eax
 rep stosb
 lea rdi,[rip+typed_mode]
 lea rcx,[rip+r309_reset_end]
 sub rcx,rdi
 xor eax,eax
 rep stosb
 mov [rip+typed_mode],r8d
 mov byte ptr [rip+r309_retry],1
 jmp .L309_parse_input

/* Four same-type pools serve only emit_const32/hi32/bin within an
   assertion, scalar return, ordinary scalar initializer or assignment.
   A result is consumed or snapshotted before the next region starts.
   No named binding, reference target, captured range bound, contiguous
   call argument or pair return lane is allocated by this routine. */
r309_begin_expr:
 cmp byte ptr [rip+r309_retry],0
 je .L309_begin_done
 mov dword ptr [rip+r309_in_expr],1
 mov qword ptr [rip+r309_used],0
 mov qword ptr [rip+r309_used+8],0
.L309_begin_done:
 ret
r309_temp:
 cmp dword ptr [rip+r309_in_expr],0
 je newreg
 mov r10d,[rip+curtype]
 dec r10d
 cmp r10d,3
 ja error
 lea r11,[rip+r309_used]
 mov eax,[r11+r10*4]
 inc dword ptr [r11+r10*4]
 lea r11,[rip+r309_scratch_counts]
 cmp eax,[r11+r10*4]
 jae .L309_grow
 shl r10d,8
 add r10d,eax
 lea r11,[rip+r309_slots]
 movzx eax,byte ptr [r11+r10]
 ret
.L309_grow:
 inc dword ptr [r11+r10*4]
 shl r10d,8
 add r10d,eax
 push r10
 call newreg
 pop r10
 lea r11,[rip+r309_slots]
 mov [r11+r10],al
 ret
.endif
/* Temporary append format, literal virtual registers v0..v254. */
newreg:
.ifdef KRU_R309_CAPACITY
 /* newreg is also used for names and contiguous ABI lanes. Those calls
    always keep their ordinary monotonic allocation. */
.endif
 mov eax,dword ptr [rip+nextreg]
 cmp eax,254
 jae error_register_capacity
 inc dword ptr [rip+nextreg]
 lea r11,[rip+regtype]
 mov r10d,dword ptr [rip+curtype]
 mov byte ptr [r11+rax],r10b
 ret
append:
 mov eax,dword ptr [rip+ninsn]
 cmp eax,65535
 jae error_program_capacity
 push rcx
 mov ecx,eax
 sub ecx,dword ptr [rip+endinsn]
 cmp ecx,511
 pop rcx
 jae error_instruction_capacity
 lea rbx,[r14+2064]
 lea rbx,[rbx+rax*8]
 mov dl,byte ptr [rip+emitop]
 mov byte ptr [rbx],dl
 mov dl,byte ptr [rip+emitdst]
 mov byte ptr [rbx+1],dl
 mov dl,byte ptr [rip+emita]
 mov byte ptr [rbx+2],dl
 mov dl,byte ptr [rip+emitb]
 mov byte ptr [rbx+3],dl
 mov edx,dword ptr [rip+emitimm]
 mov dword ptr [rbx+4],edx
 inc dword ptr [rip+ninsn]
 ret
patch_imm: /* edi=record index, esi=new instruction target */
 cmp edi,dword ptr [rip+ninsn]
 jae error
 lea rbx,[r14+2064]
 lea rbx,[rbx+rdi*8]
 mov dword ptr [rbx+4],esi
 ret
emit_const: /* rax signed literal (i64 mode), or eax i32 literal. */
 cmp dword ptr [rip+curtype],1
 je .Lconst_i32
 movsxd rcx,eax
 cmp rax,rcx
 je .Lconst_i32
 push rax
 /* Use signed low-half and high-half adjusted for its sign. */
 mov eax,dword ptr [rsp]
 call emit_const32
 push rax /* low virtual register */
 mov rcx,qword ptr [rsp+8]
 sar rcx,32
 test dword ptr [rsp+8],0x80000000
 jz .Lconst_high_ready
 inc ecx
.Lconst_high_ready:
 mov eax,ecx
 call emit_hi32
 mov esi,eax
 pop rdx /* low register */
 mov edi,15 /* mapped to true 64-bit add of halves */
 call emit_bin
 add rsp,8
 ret
.Lconst_i32:
 /* Assembly-generated -1 constants must sign-extend in wide mode. */
 jmp emit_const32
emit_const32:
 mov dword ptr [rip+emitimm],eax
.ifdef KRU_R309_CAPACITY
 call r309_temp
.else
 call newreg
.endif
 mov byte ptr [rip+emitop],1
 mov byte ptr [rip+emitdst],al
 mov byte ptr [rip+emita],0
 mov byte ptr [rip+emitb],0
 push rax
 call append
 pop rax
 ret
emit_hi32: /* eax=high 32 bits: vreg = sign_extend(eax) << 32 */
 mov dword ptr [rip+emitimm],eax
.ifdef KRU_R309_CAPACITY
 call r309_temp
.else
 call newreg
.endif
 mov byte ptr [rip+emitop],24
 mov byte ptr [rip+emitdst],al
 mov byte ptr [rip+emita],0
 mov byte ptr [rip+emitb],0
 push rax
 call append
 pop rax
 ret
emit_bin: /* typed scalar operation; no implicit cross-width coercion */
 movzx eax,sil
 lea r11,[rip+regtype]
 movzx r10d,byte ptr [r11+rax]
 movzx eax,dl
 cmp r10b,byte ptr [r11+rax]
 jne .Lerror_operand_type_message
.Lemit_bin_types_agree:
 cmp r10d,1
 jb error
 cmp r10d,4
 ja error
 /* R164 exact unsigned high product is one binary operation, never a
    low-product integer fold or a carrier with a hidden third operand. */
 cmp edi,60
 je .Lemit_exact_u64
 /* Unary carrier: two identical source IDs, exact unsigned width.
    Odd opcodes include R166 square root and carry u64. */
 cmp edi,61
 je .Lemit_unary_bits
 cmp edi,52
 jb .Lr138_not_native_bits
 cmp edi,59
 ja error
.Lemit_unary_bits:
 cmp esi,edx
 jne error
 mov eax,edi
 and eax,1
 mov ecx,4
 sub ecx,eax
 cmp r10d,ecx
 jne error
 push qword ptr [rip+curtype]
 mov dword ptr [rip+curtype],ecx
 jmp .Lemit_bin_ready
.Lr138_not_native_bits:
 cmp edi,48
 jb .Lr135_not_rotate
 cmp edi,51
 ja error
 mov eax,4
 cmp edi,50
 jb .Lr135_rotate_type
 mov eax,3
.Lr135_rotate_type:
 cmp r10d,eax
 jne error
 push qword ptr [rip+curtype]
 mov dword ptr [rip+curtype],eax
 jmp .Lemit_bin_ready
.Lr135_not_rotate:
 /* R133 bit-pattern intrinsics use a distinct typed opcode and are
    legal only for exact u64 sources/destination, never ordinary +, -, *. */
 cmp edi,44
 jb .Lr133_int_bin
 cmp edi,47
 ja error
.Lemit_exact_u64:
 cmp r10d,3
 jne error
 push qword ptr [rip+curtype]
 mov dword ptr [rip+curtype],3
 jmp .Lemit_bin_ready
.Lr133_int_bin:
 push qword ptr [rip+curtype] /* saved context for nested expression callers */
 mov dword ptr [rip+curtype],r10d
 cmp dword ptr [rip+curtype],1
 je .Lemit_bin_ready
 cmp dword ptr [rip+curtype],4
 je .Lu32_dispatch
 cmp dword ptr [rip+curtype],3
 jne .Lwide_dispatch
 cmp edi,12
 je .Lunsigned_lt
 cmp edi,23
 je .Lunsigned_shr
 cmp edi,17
 je .Lunsigned_div
 cmp edi,18
 je .Lunsigned_mod
 jmp .Lwide_dispatch
.Lu32_dispatch:
 /* u32 values are canonical zero-extended 32-bit machine values.
    Reuse i32 modular arithmetic, unsigned u64 compare/div/rem, and a
    dedicated checked 32-bit logical right shift. */
 cmp edi,12
 je .Lu32_lt
 cmp edi,23
 je .Lu32_shr
 cmp edi,17
 je .Lu32_div
 cmp edi,18
 je .Lu32_rem
 cmp edi,15
 je .Lemit_bin_ready
 cmp edi,16
 je .Lemit_bin_ready
 cmp edi,4
 je .Lemit_bin_ready
 cmp edi,14
 je .Lemit_bin_ready
 cmp edi,19
 je .Lemit_bin_ready
 cmp edi,20
 je .Lemit_bin_ready
 cmp edi,21
 je .Lemit_bin_ready
 cmp edi,22
 je .Lemit_bin_ready
 jmp error
.Lu32_lt: mov edi,34
 jmp .Lemit_bin_ready
.Lu32_shr: mov edi,38
 jmp .Lemit_bin_ready
.Lu32_div: mov edi,36
 jmp .Lemit_bin_ready
.Lu32_rem: mov edi,37
 jmp .Lemit_bin_ready
.Lwide_dispatch:
 cmp edi,15
 je .Lwide_add
 cmp edi,16
 je .Lwide_sub
 cmp edi,4
 je .Lwide_mul
 cmp edi,14
 je .Lwide_eq
 cmp edi,12
 je .Lwide_lt
 cmp edi,19
 je .Lwide_and
 cmp edi,20
 je .Lwide_xor
 cmp edi,21
 je .Lwide_or
 cmp edi,22
 je .Lwide_shl
 cmp edi,23
 je .Lwide_sar
 cmp edi,17
 je .Lwide_div
 cmp edi,18
 je .Lwide_mod
 /* Fail closed: no accidental 32-bit lowering of wide operators. */
 jmp error
.Lwide_add: mov edi,2
 jmp .Lemit_bin_ready
.Lwide_sub: mov edi,3
 jmp .Lemit_bin_ready
.Lwide_mul: mov edi,25 /* i64 mul: never truncate in SSA */
 jmp .Lemit_bin_ready
.Lwide_eq: mov edi,9
 jmp .Lemit_bin_ready
.Lwide_lt: mov edi,26
 jmp .Lemit_bin_ready
.Lwide_and: mov edi,27
 jmp .Lemit_bin_ready
.Lwide_xor: mov edi,28
 jmp .Lemit_bin_ready
.Lwide_or: mov edi,29
 jmp .Lemit_bin_ready
.Lwide_shl: mov edi,30
 jmp .Lemit_bin_ready
.Lwide_sar: mov edi,31
 jmp .Lemit_bin_ready
.Lwide_div: mov edi,32
 jmp .Lemit_bin_ready
.Lwide_mod: mov edi,33
 jmp .Lemit_bin_ready
.Lunsigned_lt: mov edi,34
 jmp .Lemit_bin_ready
.Lunsigned_shr: mov edi,35
 jmp .Lemit_bin_ready
.Lunsigned_div: mov edi,36
 jmp .Lemit_bin_ready
.Lunsigned_mod: mov edi,37
.Lemit_bin_ready:
 mov byte ptr [rip+emitop],dil
 mov byte ptr [rip+emita],sil
 mov byte ptr [rip+emitb],dl
 mov dword ptr [rip+emitimm],0
.ifdef KRU_R309_CAPACITY
 call r309_temp
.else
 call newreg
.endif
 mov byte ptr [rip+emitdst],al
 push rax
 call append
 pop rax
 pop qword ptr [rip+curtype]
 ret
emit_move: /* edi=destination, esi=source; fail closed on unequal types */
 lea r11,[rip+regtype]
 movzx r10d,dil
 movzx eax,sil
 mov r10b,byte ptr [r11+r10]
 cmp r10b,byte ptr [r11+rax]
 jne error
 test r10b,r10b
 jz error
 jmp .Lmove_encode
emit_move_bool: /* normalize_bool guarantees 0/1, invariant across integer widths */
.Lmove_encode:
 mov byte ptr [rip+emitop],11
 mov byte ptr [rip+emitdst],dil
 mov byte ptr [rip+emita],sil
 mov byte ptr [rip+emitb],0
 mov dword ptr [rip+emitimm],0
 call append
 ret
emit_return: /* eax=virtual register; ABI-compatible declared result */
 movzx edx,al
 lea r11,[rip+regtype]
 movzx edx,byte ptr [r11+rdx]
 mov ecx,dword ptr [rip+curfun]
 lea r11,[rip+fntype]
 cmp edx,dword ptr [r11+rcx*4]
 jne .Lerror_return_type
.Lemit_return_checked:
 mov byte ptr [rip+emitop],6
 mov byte ptr [rip+emitdst],al
 mov byte ptr [rip+emita],0
 mov byte ptr [rip+emitb],0
 mov dword ptr [rip+emitimm],0
 call append
 ret
/* R128: exact two-register return. No memory-backed aggregate shortcut.
   eax=RAX-bound low typed virtual register, edi=RDX-bound high register. */
emit_return_two:
 movzx edx,al
 lea r11,[rip+regtype]
 movzx edx,byte ptr [r11+rdx]
 mov ecx,dword ptr [rip+curfun]
 lea r11,[rip+fntype]
 cmp edx,dword ptr [r11+rcx*4]
 jne error
 movzx edx,dil
 lea r11,[rip+regtype]
 movzx edx,byte ptr [r11+rdx]
 lea r11,[rip+fnrethi]
 cmp dl,byte ptr [r11+rcx]
 jne error
 test dl,dl
 jz error
 mov byte ptr [rip+emitop],40 /* HIR RET2 distinct from Machine RET2(38) */
 mov byte ptr [rip+emitdst],al
 mov byte ptr [rip+emita],dil
 mov byte ptr [rip+emitb],0
 mov dword ptr [rip+emitimm],0
 call append
 ret
emit_branch: /* edi=condition register; returns eax=index of BRZ */
 mov eax,dword ptr [rip+ninsn]
 push rax
 mov byte ptr [rip+emitop],8
 mov byte ptr [rip+emitdst],0
 mov byte ptr [rip+emita],dil
 mov byte ptr [rip+emitb],0
 mov dword ptr [rip+emitimm],0
 call append
 pop rax
 ret
emit_jump: /* edi=target; returns eax=index */
 mov eax,dword ptr [rip+ninsn]
 push rax
 mov byte ptr [rip+emitop],7
 mov byte ptr [rip+emitdst],0
 mov byte ptr [rip+emita],0
 mov byte ptr [rip+emitb],0
 mov dword ptr [rip+emitimm],edi
 call append
 pop rax
 ret
/* rbx/ecx identifier -> eax virtual register or -1. */
lookup_var:
 mov r11d,dword ptr [rip+nextreg]
.Lvar_loop:
 test r11d,r11d
 jz .Lvar_missing
 dec r11d
 lea rdx,[rip+varlen]
 cmp ecx,dword ptr [rdx+r11*4]
 jne .Lvar_next
 lea rdx,[rip+varptr]
 mov rdx,qword ptr [rdx+r11*8]
 test rdx,rdx
 jz .Lvar_next
 push rcx
 xor edi,edi
.Lvar_cmp:
 cmp edi,ecx
 jae .Lvar_match
 mov al,byte ptr [rbx+rdi]
 cmp al,byte ptr [rdx+rdi]
 jne .Lvar_nomatch
 inc edi
 jmp .Lvar_cmp
.Lvar_match:
 pop rcx
 mov eax,r11d
 ret
.Lvar_nomatch:
 pop rcx
.Lvar_next:
 jmp .Lvar_loop
.Lvar_missing:
 mov eax,-1
 ret
/* eax: destination vreg; error if any in-scope ref aliases it.
 * Scope clear nulls varptr, so lexical lifetime is proven by this scan.
 * No pointer values or references cross function boundaries in R112. */
assert_not_borrowed:
 lea r8,[rip+ref_target]
 lea r9,[rip+varptr]
 mov ecx,dword ptr [rip+nextreg]
 inc eax
 xor edx,edx
.Lborrow_scan:
 cmp edx,ecx
 jae .Lborrow_clear
 cmp byte ptr [r8+rdx],al
 jne .Lborrow_next
 cmp qword ptr [r9+rdx*8],0
 jne error
.Lborrow_next:
 inc edx
 jmp .Lborrow_scan
.Lborrow_clear:
 ret
/* rbx/ecx function name -> eax index or -1. */
lookup_fn:
 xor r11d,r11d
.Lfn_loop:
 cmp r11d,dword ptr [rip+nfunc]
 jae .Lfn_missing
 lea rdx,[rip+fnlen]
 cmp ecx,dword ptr [rdx+r11*4]
 jne .Lfn_next
 lea rdx,[rip+fnptr]
 mov rdx,qword ptr [rdx+r11*8]
 xor edi,edi
.Lfn_cmp:
 cmp edi,ecx
 jae .Lfn_match
 mov al,byte ptr [rbx+rdi]
 cmp al,byte ptr [rdx+rdi]
 jne .Lfn_next
 inc edi
 jmp .Lfn_cmp
.Lfn_match:
 mov eax,r11d
 ret
.Lfn_next:
 inc r11d
 jmp .Lfn_loop
.Lfn_missing:
 mov eax,-1
 ret
/* parse statements until and including closing brace of current scope. */
parse_block:
 inc dword ptr [rip+blockdepth]
 cmp dword ptr [rip+blockdepth],64
 ja error
 mov eax,dword ptr [rip+blockdepth]
 lea rdx,[rip+blockreturns]
 mov dword ptr [rdx+rax*4],0
.Lstmt_loop:
.ifdef KRU_R309_CAPACITY
 mov dword ptr [rip+r309_in_expr],0
.endif
 call peek
 cmp al,'}'
 je .Lstmt_done
 cmp al,'{'
 je .Lstmt_nested
 call take_id
 lea rdi,[rip+kw_ret]
 call word_eq
 test eax,eax
 jnz .Lstmt_ret
 lea rdi,[rip+kw_var]
 call word_eq
 test eax,eax
 jnz .Lstmt_var
 lea rdi,[rip+kw_let]
 call word_eq
 test eax,eax
 jnz .Lstmt_let
 lea rdi,[rip+kw_if]
 call word_eq
 test eax,eax
 jnz .Lstmt_if
 lea rdi,[rip+kw_while]
 call word_eq
 test eax,eax
 jnz .Lstmt_while
 /* R173: range-for uses existing control-flow and scalar IR. */
 lea rdi,[rip+kw_for]
 call word_eq
 test eax,eax
 jnz .Lstmt_for
 lea rdi,[rip+kw_loop]
 call word_eq
 test eax,eax
 jnz .Lstmt_loop_infinite
 lea rdi,[rip+kw_break]
 call word_eq
 test eax,eax
 jnz .Lstmt_break
 lea rdi,[rip+kw_continue]
 call word_eq
 test eax,eax
 jnz .Lstmt_continue
 /* Codex runtime assertions are native checked control flow. */
 lea rdi,[rip+kw_assert]
 call word_eq
 test eax,eax
 jnz .Lstmt_assert
 lea rdi,[rip+kw_assert_equal]
 call word_eq
 test eax,eax
 jnz .Lstmt_assert_equal
 lea rdi,[rip+kw_panic]
 call word_eq
 test eax,eax
 jnz .Lstmt_panic
 call reject_reserved
 call lookup_var
 test eax,eax
 js .Lerror_undefined_variable
 /* The local SSA value model also permits assignments to a mutable
    aggregate field. Resolve the field to its stable scalar register, then
    use the same checked typed-assignment path as an ordinary scalar. */
 push rax
 call peek
 cmp al,'.'
 je .Lstmt_field_assignment
 pop rax
 /* R114: whole-local struct value assignment. This is NOT a memory ABI:
    same-type scalar fields are copied independently into the destination's
    existing SSA field registers; all outstanding field borrows block writes. */
 lea rdx,[rip+aggregate_type]
 cmp byte ptr [rdx+rax],0
 jne .Lstmt_aggregate_assignment
 lea rdx,[rip+varmutable]
 cmp byte ptr [rdx+rax],1
 jne .Lerror_immutable_assignment
 push rax
 call assert_not_borrowed
 pop rax
 push rax
 jmp .Lassignment_operator
/* rdi/rax are binding indices; both aggregate types must match, with
   lexical variables resolved before we emit any moves. Deliberately deny
   field expressions, constructors, and compound aggregate assignments. */
.Lstmt_aggregate_assignment:
 mov edi,eax
 lea r11,[rip+varmutable]
 cmp byte ptr [r11+rdi],1
 jne error
 push rdi
 mov edi,'='
 call expect_chr
 call take_id
 call lookup_var
 test eax,eax
 js error
 mov esi,eax
 pop rdi
 lea r11,[rip+aggregate_type]
 mov al,byte ptr [r11+rdi]
 test al,al
 jz error
 cmp al,byte ptr [r11+rsi]
 jne error
 push rdi                  /* destination binding */
 push rsi                  /* source binding */
 call expect_stmt_end
 /* Validate ALL source/destination fields and active borrows first. */
 mov edi,dword ptr [rsp+8]
 lea r11,[rip+aggregate_type]
 movzx edi,byte ptr [r11+rdi]
 dec edi
 lea r11,[rip+struct_fields_total]
 mov ecx,dword ptr [r11+rdi*8]
 mov dword ptr [rip+aggregate_copy_count],ecx
 mov dword ptr [rip+aggregate_copy_index],0
.Laggregate_assign_validate:
 mov edx,dword ptr [rip+aggregate_copy_index]
 cmp edx,dword ptr [rip+aggregate_copy_count]
 jae .Laggregate_assign_emit_begin
 mov edi,dword ptr [rsp+8]
 shl edi,6
 add edi,edx
 lea r11,[rip+aggregate_fields]
 movzx eax,byte ptr [r11+rdi]
 cmp eax,255
 je error
 call assert_not_borrowed
 inc dword ptr [rip+aggregate_copy_index]
 jmp .Laggregate_assign_validate
.Laggregate_assign_emit_begin:
 mov dword ptr [rip+aggregate_copy_index],0
.Laggregate_assign_emit:
 mov edx,dword ptr [rip+aggregate_copy_index]
 cmp edx,dword ptr [rip+aggregate_copy_count]
 jae .Laggregate_assign_complete
 mov edi,dword ptr [rsp+8]
 shl edi,6
 add edi,edx
 mov esi,dword ptr [rsp]
 shl esi,6
 add esi,edx
 lea r11,[rip+aggregate_fields]
 movzx edi,byte ptr [r11+rdi]
 movzx esi,byte ptr [r11+rsi]
 cmp edi,255
 je error
 cmp esi,255
 je error
 call emit_move
 inc dword ptr [rip+aggregate_copy_index]
 jmp .Laggregate_assign_emit
.Laggregate_assign_complete:
 add rsp,16
 jmp .Lstmt_loop
.Lstmt_field_assignment:
 pop rdi                    /* aggregate binding */
 lea rdx,[rip+varmutable]
 cmp byte ptr [rdx+rdi],1
 jne error
 lea rdx,[rip+aggregate_type]
 movzx eax,byte ptr [rdx+rdi]
 test eax,eax
 jz error
 push rax                  /* declared type index + 1 */
 push rdi                  /* aggregate binding */
 mov edi,'.'
 call expect_chr
 call take_id
 pop r8                   /* aggregate binding */
 pop rdi                  /* struct type index + 1 */
 dec edi
 push r8
 call lookup_struct_field
 test eax,eax
 js error
 pop rdi
 shl edi,6
 add edi,eax
 lea rdx,[rip+aggregate_fields]
 movzx eax,byte ptr [rdx+rdi]
 cmp eax,255
 je error
 push rax
 call assert_not_borrowed
 pop rax
 push rax
.Lassignment_operator:
 /* Compound assignments update the same field register, preserving width
    and denying mutation while an immutable field borrow is live. */
 call peek
 mov rsi,qword ptr [rip+cursor]
 xor eax,eax             /* opcode 0 means plain = */
 cmp byte ptr [rsi],'='
 je .Lassign_one_char
 cmp byte ptr [rsi],'<'
 je .Lassign_shift
 cmp byte ptr [rsi],'>'
 je .Lassign_shift
 cmp rsi,qword ptr [rip+endptr]
 jae error
 lea rdx,[rsi+1]
 cmp rdx,qword ptr [rip+endptr]
 jae error
 cmp byte ptr [rdx],'='
 jne error
 movzx ecx,byte ptr [rsi]
 cmp ecx,'+'
 je .Lassign_add
 cmp ecx,'-'
 je .Lassign_sub
 cmp ecx,'*'
 je .Lassign_mul
 cmp ecx,'/'
 je .Lassign_div
 cmp ecx,'%'
 je .Lassign_rem
 cmp ecx,'&'
 je .Lassign_and
 cmp ecx,'^'
 je .Lassign_xor
 cmp ecx,'|'
 je .Lassign_or
 jmp error
.Lassign_add:
 mov eax,15
 jmp .Lassign_two_char
.Lassign_sub:
 mov eax,16
 jmp .Lassign_two_char
.Lassign_mul:
 mov eax,4
 jmp .Lassign_two_char
.Lassign_div:
 mov eax,17
 jmp .Lassign_two_char
.Lassign_rem:
 mov eax,18
 jmp .Lassign_two_char
.Lassign_and:
 mov eax,19
 jmp .Lassign_two_char
.Lassign_xor:
 mov eax,20
 jmp .Lassign_two_char
.Lassign_or:
 mov eax,21
.Lassign_two_char:
 add rsi,2
 mov qword ptr [rip+cursor],rsi
 jmp .Lassign_rhs
.Lassign_shift:
 lea rdx,[rsi+2]
 cmp rdx,qword ptr [rip+endptr]
 jae error
 mov dl,byte ptr [rsi]
 cmp byte ptr [rsi+1],dl
 jne error
 cmp byte ptr [rsi+2],'='
 jne error
 mov eax,22
 cmp dl,'>'
 jne .Lassign_shift_ready
 mov eax,23
.Lassign_shift_ready:
 add rsi,3
 mov qword ptr [rip+cursor],rsi
 jmp .Lassign_rhs
.Lassign_one_char:
 inc rsi
 mov qword ptr [rip+cursor],rsi
.Lassign_rhs:
.ifdef KRU_R309_CAPACITY
 call r309_begin_expr
.endif
 push qword ptr [rip+curtype]
 push rax               /* keep operator across recursive expression parser */
 mov eax,dword ptr [rsp+16] /* original binding is below saved context and op */
 lea r11,[rip+regtype]
 movzx ecx,byte ptr [r11+rax]
 mov dword ptr [rip+curtype],ecx
 call skip
 push qword ptr [rip+cursor]
 call parse_expr
 movzx r10d,al
 lea r11,[rip+regtype]
 mov r10b,byte ptr [r11+r10]
 mov edx,dword ptr [rsp+24]
 cmp r10b,byte ptr [r11+rdx]
 jne .Lerror_assignment_at_token
 add rsp,8
 push rax
 call expect_stmt_end
 pop rdx                /* RHS SSA register */
 pop rdi                /* operation code */
 pop qword ptr [rip+curtype]
 pop rsi                /* original mutable register */
 test edi,edi
 jz .Lassign_store
 push rsi               /* save assigned-to register across emit_bin */
 call emit_bin
 mov esi,eax
 pop rdi
 call emit_move
 jmp .Lstmt_loop
.Lassign_store:
 mov rdi,rsi
 mov esi,edx
 call emit_move
 jmp .Lstmt_loop
.Lstmt_nested:
 mov edi,'{'
 call expect_chr
 call parse_block
 call mark_return
 jmp .Lstmt_loop
.Lstmt_ret:
 /* R115: return an exact-nominal local wrapper by value in RAX.
    This only represents one INTEGER field; no fictitious memory pointer. */
 mov eax,dword ptr [rip+curfun]
 lea r11,[rip+fnagg]
 movzx edx,byte ptr [r11+rax]
 test edx,edx
 jz .Lret_scalar
 push rdx
 call take_id
 call lookup_var
 test eax,eax
 jns .Lret_local_wrapper
 /* A wrapper-returning function may forward another exact-nominal
    wrapper function's result, with no hidden aggregate conversion. */
 call lookup_fn
 test eax,eax
 js error
 mov edi,eax
 lea r11,[rip+fnagg]
 movzx edx,byte ptr [r11+rdi]
 cmp edx,dword ptr [rsp]
 jne error
 mov eax,edi
 call .Lprimary_call_known
 mov ecx,dword ptr [rip+curfun]
 lea r11,[rip+fnrethi]
 cmp byte ptr [r11+rcx],0
 je .Lret_wrapper_scalar_ready
 add rsp,8 /* caller and callee nominal IDs matched */
 push rax
 call expect_stmt_end
 mov edi,dword ptr [rip+abi_call_hi]
 pop rax
 call emit_return_two
 mov eax,1
 call mark_return
 jmp .Lstmt_loop
.Lret_local_wrapper:
 lea r11,[rip+aggregate_type]
 movzx edx,byte ptr [r11+rax]
 cmp edx,dword ptr [rsp]
 jne error
 mov r8d,eax /* named local binding */
 mov edi,dword ptr [rsp]
 call is_packed_pair
 test eax,eax
 jz .Lret_wrapper_not_packed
 mov edi,r8d
 shl edi,6
 lea r11,[rip+aggregate_fields]
 movzx esi,byte ptr [r11+rdi+1]
 cmp esi,255
 je error
 movzx edi,byte ptr [r11+rdi]
 cmp edi,255
 je error
 call pack_u32_pair_values
 jmp .Lret_wrapper_scalar_ready
.Lret_wrapper_not_packed:
 mov ecx,dword ptr [rip+curfun]
 lea r11,[rip+fnrethi]
 cmp byte ptr [r11+rcx],0
 je .Lret_wrapper_one
 mov edi,r8d
 shl edi,6
 lea r11,[rip+aggregate_fields]
 movzx eax,byte ptr [r11+rdi]
 movzx edi,byte ptr [r11+rdi+1]
 cmp eax,255
 je error
 cmp edi,255
 je error
 add rsp,8 /* nominal type checked earlier */
 push rax
 push rdi
 call expect_stmt_end
 pop rdi
 pop rax
 call emit_return_two
 mov eax,1
 call mark_return
 jmp .Lstmt_loop
.Lret_wrapper_one:
 mov eax,r8d
 shl eax,6
 lea r11,[rip+aggregate_fields]
 movzx eax,byte ptr [r11+rax]
 cmp eax,255
 je error
.Lret_wrapper_scalar_ready:
 add rsp,8
 push rax
 call expect_stmt_end
 pop rax
 call emit_return
 mov eax,1
 call mark_return
 jmp .Lstmt_loop
.Lret_scalar:
.ifdef KRU_R309_CAPACITY
 call r309_begin_expr
.endif
 call skip
 push qword ptr [rip+cursor]
 call parse_expr
 push rax
 call expect_stmt_end
 pop rax
 call .Lemit_return_at_token
 add rsp,8
 mov eax,1
 call mark_return
 jmp .Lstmt_loop
.Lemit_return_at_token:
 movzx edx,al
 lea r11,[rip+regtype]
 movzx edx,byte ptr [r11+rdx]
 mov ecx,dword ptr [rip+curfun]
 lea r11,[rip+fntype]
 cmp edx,dword ptr [r11+rcx*4]
 je .Lemit_return_checked
 mov rbx,[rsp+8]
 mov qword ptr [rip+cursor],rbx
 jmp .Lerror_return_type
.Lstmt_var:
 mov eax,1
 jmp .Lstmt_declare
.Lstmt_let:
 xor eax,eax
.Lstmt_declare:
 mov dword ptr [rip+decl_ref_source],-1
 mov dword ptr [rip+decl_agg_type],-1
 mov dword ptr [rip+decl_expected],0
 mov dword ptr [rip+decl_expected_agg],-1
 push qword ptr [rip+literal_infer] /* restore nested declaration context */
 mov dword ptr [rip+literal_infer],1
 push qword ptr [rip+curtype] /* restore expression default after initializer */
 push rax /* binding mutability */
 call take_name
 push rbx
 push rcx
 mov edi,':'
 call expect_chr
 call peek
 cmp al,'='
 je .Ldecl_initializer
 call take_id
 /* Local named type annotations are checked against the exact declared
    struct identity; the runtime layout remains flattened SSA fields. */
 call lookup_struct_type
 test eax,eax
 js .Ldecl_explicit_scalar
 mov dword ptr [rip+decl_expected_agg],eax
 jmp .Ldecl_annotation_done
.Ldecl_explicit_scalar:
 call check_local_type
 mov eax,dword ptr [rip+curtype]
 mov dword ptr [rip+decl_expected],eax
.Ldecl_annotation_done:
 /* Accept both `let x: T := ...` (existing) and `let x: T = ...`.
    A typed binding remains statically checked, not an implicit cast. */
 call peek
 cmp al,':'
 jne .Ldecl_initializer
 mov edi,':'
 call expect_chr
 .Ldecl_initializer:
 mov edi,'='
 call expect_chr
 /* Recognize only `let alias := ref scalar` (borrow kept lexical). */
 mov rax,qword ptr [rip+cursor]
 push rax
 call peek
 cmp al,'r'
 jne .Ldecl_try_agg
 call take_id
 lea rdi,[rip+kw_ref]
 call word_eq
 test eax,eax
 jz .Ldecl_try_agg_restore
 add rsp,8                 /* token consumed, drop cursor snapshot */
 /* A borrowed binding is immutable, and not an explicitly scalar annotation. */
 cmp qword ptr [rsp+16],0 /* mutability saved below name and type */
 jne error
 cmp dword ptr [rip+decl_expected],0
 jne error
 call take_id
 call lookup_var
 test eax,eax
 js error
 /* R113: a field of an immutable, scalar-replaced aggregate may be
    immutably borrowed. The alias targets that field's stable SSA snapshot;
    no address is fabricated and whole-aggregate borrows still reject. */
 lea r11,[rip+aggregate_type]
 movzx edi,byte ptr [r11+rax]
 test edi,edi
 jz .Lref_plain_scalar
 push rax
 push rdi
 mov edi,'.'
 call expect_chr
 call take_id
 pop rdi
 dec edi
 call lookup_struct_field
 test eax,eax
 js error
 pop rdi
 shl edi,6
 add edi,eax
 lea r11,[rip+aggregate_fields]
 movzx eax,byte ptr [r11+rdi]
 cmp eax,255
 je error
.Lref_plain_scalar:
 lea r11,[rip+ref_target]
 cmp byte ptr [r11+rax],0 /* no borrow-of-borrow in bounded subset */
 jne error
 mov dword ptr [rip+decl_ref_source],eax
 movzx edx,al
 lea r11,[rip+regtype]
 movzx edx,byte ptr [r11+rdx]
 mov dword ptr [rip+curtype],edx
 jmp .Ldecl_parsed
.Ldecl_try_agg_restore:
 /* Return to the original token beginning before trying a struct name. */
 mov rax,qword ptr [rsp]
 mov qword ptr [rip+cursor],rax
.Ldecl_try_agg:
 /* A known named struct followed by `{` is a local immutable value;
    only scalar i32 fields are supported in this first SSA-lowered slice. */
 call peek
 mov rsi,qword ptr [rip+cursor]
 mov al,byte ptr [rsi]
 call is_alpha
 test eax,eax
 jz .Ldecl_regular
 call take_id
 call lookup_struct_type
 test eax,eax
 jns .Ldecl_named_struct
 /* R114: value-copy from an existing local named aggregate. Lookups are
    lexical, and each field receives a fresh SSA register (deep value copy
    for the currently supported scalar-only struct subset). */
 call lookup_var
 test eax,eax
 js .Ldecl_regular
 mov edi,eax
 lea r11,[rip+aggregate_type]
 movzx edx,byte ptr [r11+rdi]
 test edx,edx
 jz .Ldecl_regular
 /* Do not misread `let n := obj.field` as a whole-struct copy. */
 push rdi
 call peek
 pop rdi
 cmp al,'.'
 je .Ldecl_regular
 cmp dword ptr [rip+decl_expected],0
 jne error
 dec edx
 mov dword ptr [rip+decl_agg_type],edx
 push rdi
 lea rdi,[rip+decl_agg_field_regs]
 mov ecx,64
 mov eax,255
 rep stosb
 pop rdi
 mov dword ptr [rip+aggregate_copy_source],edi
 mov eax,dword ptr [rip+decl_agg_type]
 lea r11,[rip+struct_fields_total]
 mov ecx,dword ptr [r11+rax*8]
 mov dword ptr [rip+aggregate_copy_count],ecx
 mov dword ptr [rip+aggregate_copy_index],0
.Ldecl_agg_copy_loop:
 mov edx,dword ptr [rip+aggregate_copy_index]
 cmp edx,dword ptr [rip+aggregate_copy_count]
 jae .Ldecl_agg_copy_done
 mov eax,dword ptr [rip+aggregate_copy_source]
 shl eax,6
 add eax,edx
 lea r11,[rip+aggregate_fields]
 movzx esi,byte ptr [r11+rax]
 cmp esi,255
 je error
 push rsi
 push qword ptr [rip+curtype]
 lea r11,[rip+regtype]
 movzx eax,byte ptr [r11+rsi]
 test eax,eax
 jz error
 mov dword ptr [rip+curtype],eax
 call newreg
 pop qword ptr [rip+curtype]
 mov edi,eax
 pop rsi
 push rdi
 call emit_move
 pop rdi
 mov eax,dword ptr [rip+aggregate_copy_index]
 lea r11,[rip+decl_agg_field_regs]
 mov byte ptr [r11+rax],dil
 inc dword ptr [rip+aggregate_copy_index]
 jmp .Ldecl_agg_copy_loop
.Ldecl_agg_copy_done:
 mov dword ptr [rip+curtype],1
 xor eax,eax
 call emit_const
 add rsp,8             /* saved initializer cursor, now consumed */
 jmp .Ldecl_parsed
.Ldecl_named_struct:
 mov dword ptr [rip+decl_agg_type],eax
 /* Mutable local aggregate values are represented by writable SSA field
    registers. Whole-aggregate annotations, copies and escapes still reject. */
 cmp dword ptr [rip+decl_expected],0
 jne error
 /* Named value fields may be any native 32/64-bit integer scalar.
    Unsupported layout-only fields still reject in runtime materialization. */
 mov edx,eax
 shl edx,6
 lea r10,[rip+struct_fields_total]
 mov ecx,dword ptr [r10+rax*8]
 xor r9d,r9d
.Lagg_type_check:
 cmp r9d,ecx
 jae .Lagg_type_valid
 lea r10,[rip+struct_field_scalar_type]
 lea r11,[rdx+r9]
 cmp byte ptr [r10+r11],0
 je error
 inc r9d
 jmp .Lagg_type_check
.Lagg_type_valid:
 lea rdi,[rip+decl_agg_field_regs]
 mov ecx,64
 mov eax,255
 rep stosb
 /* Parse initializer with field-order independence, duplication checks. */
 mov edi,'{'
 call expect_chr
.Lagg_field_loop:
 call peek
 cmp al,'}'
 je .Lagg_fields_done
 call take_id
 mov edi,dword ptr [rip+decl_agg_type]
 call lookup_struct_field
 test eax,eax
 js error
 push rax
 lea r10,[rip+decl_agg_field_regs]
 cmp byte ptr [r10+rax],255
 jne error
 mov edi,':'
 call expect_chr
 push qword ptr [rip+curtype]
 /* Look up the ABI scalar type of this named field. */
 mov eax,dword ptr [rip+decl_agg_type]
 shl eax,6
 add eax,dword ptr [rsp+8] /* the field index was pushed before ':' */
 lea r10,[rip+struct_field_scalar_type]
 movzx eax,byte ptr [r10+rax]
 test eax,eax
 jz error
 mov dword ptr [rip+curtype],eax
 push qword ptr [rip+literal_infer]
 mov dword ptr [rip+literal_infer],0
 call parse_expr
 pop qword ptr [rip+literal_infer]
 pop qword ptr [rip+curtype]
 pop r9
 lea r10,[rip+regtype]
 mov ecx,dword ptr [rip+decl_agg_type]
 shl ecx,6
 add ecx,r9d
 lea r11,[rip+struct_field_scalar_type]
 movzx ecx,byte ptr [r11+rcx]
 cmp byte ptr [r10+rax],cl
 jne error
 /* Record a value COPY, not the initializer's possibly mutable vreg.
    Without this fresh scalar, a later write through the original binding
    would incorrectly mutate a previously constructed struct value. */
 push r9
 push rax
 push qword ptr [rip+curtype]
 mov dword ptr [rip+curtype],ecx
 call newreg
 pop qword ptr [rip+curtype]
 mov edi,eax
 pop rsi
 push rdi
 call emit_move
 pop rax
 pop r9
 lea r10,[rip+decl_agg_field_regs]
 mov byte ptr [r10+r9],al
 call peek
 cmp al,'}'
 je .Lagg_field_loop
 cmp al,','
 jne error
 mov edi,','
 call expect_chr
 jmp .Lagg_field_loop
.Lagg_fields_done:
 mov edi,'}'
 call expect_chr
 mov edi,dword ptr [rip+decl_agg_type]
 lea r10,[rip+struct_fields_total]
 mov ecx,dword ptr [r10+rdi*8]
 xor r9d,r9d
.Lagg_all_fields:
 cmp r9d,ecx
 jae .Lagg_complete
 lea r10,[rip+decl_agg_field_regs]
 cmp byte ptr [r10+r9],255
 je error
 inc r9d
 jmp .Lagg_all_fields
.Lagg_complete:
 /* Aggregate identity is compile-time metadata; fields remain runtime SSA
    scalars. Using an integer as the aggregate object itself is forbidden. */
 mov dword ptr [rip+curtype],1
 xor eax,eax
 call emit_const
 add rsp,8 /* saved cursor snapshot */
 jmp .Ldecl_parsed
.Ldecl_regular:
 pop rax
 mov qword ptr [rip+cursor],rax
 /* A call returning a named one-field wrapper is ONLY legal as a whole
    value initializer, never silently coerced into its underlying integer. */
 push rax
 call peek
 mov rsi,qword ptr [rip+cursor]
 mov al,byte ptr [rsi]
 call is_alpha
 test eax,eax
 jz .Ldecl_regular_scalar
 call take_id
 call lookup_fn
 test eax,eax
 js .Ldecl_regular_scalar
 mov edi,eax
 lea r11,[rip+fnagg]
 movzx edx,byte ptr [r11+rdi]
 test edx,edx
 jz .Ldecl_regular_scalar
 /* Ensure this is a function call rather than some other expression. */
 push rdi
 push rdx
 call peek
 pop rdx
 pop rdi
 cmp al,'('
 jne .Ldecl_regular_scalar
 cmp dword ptr [rip+decl_expected],0
 jne error
 mov dword ptr [rip+decl_agg_type],edx
 dec dword ptr [rip+decl_agg_type]
 mov eax,edi
 call .Lprimary_call_known
 /* Exact nominal result: reconstruct independent SSA field values. */
 mov edi,dword ptr [rip+decl_agg_type]
 inc edi
 push rax
 call is_packed_pair
 test eax,eax
 jz .Ldecl_return_one
 pop rax
 mov edi,dword ptr [rip+decl_agg_type]
 call unpack_u32_pair_return
 mov eax,dword ptr [rip+abi_ret_low]
 lea r11,[rip+decl_agg_field_regs]
 mov byte ptr [r11],al
 mov eax,dword ptr [rip+abi_ret_high]
 mov byte ptr [r11+1],al
 mov eax,dword ptr [rip+abi_ret_low]
 jmp .Ldecl_return_finish
.Ldecl_return_one:
 pop rax
 lea r11,[rip+decl_agg_field_regs]
 mov byte ptr [r11],al
 /* R128 CALL2: the high field is a real independent typed SSA value. */
 mov edx,dword ptr [rip+decl_agg_type]
 lea r10,[rip+struct_fields_total]
 cmp qword ptr [r10+rdx*8],2
 jne .Ldecl_return_finish
 mov edx,dword ptr [rip+abi_call_hi]
 cmp edx,0
 jl error
 mov byte ptr [r11+1],dl
.Ldecl_return_finish:
 add rsp,8
 jmp .Ldecl_parsed
.Ldecl_regular_scalar:
.ifdef KRU_R309_CAPACITY
 call r309_begin_expr
.endif
 pop rax
 mov qword ptr [rip+cursor],rax
 call parse_expr
.Ldecl_parsed:
 mov edx,dword ptr [rip+decl_expected_agg]
 test edx,edx
 js .Ldecl_parsed_type_ok
 cmp edx,dword ptr [rip+decl_agg_type]
 jne error
.Ldecl_parsed_type_ok:
 push rax
 call expect_stmt_end
 pop rsi
 lea r11,[rip+regtype]
 movzx eax,sil
 movzx eax,byte ptr [r11+rax]
 mov edx,dword ptr [rip+decl_expected]
 test edx,edx
 jz .Ldecl_infer
 cmp edx,eax
 jne error
.Ldecl_infer:
 mov dword ptr [rip+curtype],eax
 call newreg
 mov edi,eax
 /* Abstract immutable scalar borrow: a stable compile-time alias to
    the original mutable register. No pointer escapes or memory is forged. */
 mov edx,dword ptr [rip+decl_ref_source]
 test edx,edx
 js .Ldecl_no_ref
 inc edx
 lea r11,[rip+ref_target]
 mov byte ptr [r11+rdi],dl
.Ldecl_no_ref:
 /* preserve incoming name across emitter; save destination register */
 push rdi
 push rsi
 call emit_move
 pop rsi
 pop rdi
 mov edx,dword ptr [rip+decl_agg_type]
 test edx,edx
 js .Ldecl_nonaggregate
 inc edx
 lea r11,[rip+aggregate_type]
 mov byte ptr [r11+rdi],dl
 mov r9d,edi
 shl r9d,6
 lea r10,[rip+aggregate_fields]
 add r10,r9
 lea r11,[rip+decl_agg_field_regs]
 xor ecx,ecx
.Ldecl_copy_fields:
 cmp ecx,64
 jae .Ldecl_nonaggregate
 mov al,byte ptr [r11+rcx]
 mov byte ptr [r10+rcx],al
 inc ecx
 jmp .Ldecl_copy_fields
.Ldecl_nonaggregate:
 pop rcx
 pop rbx
 lea rdx,[rip+varptr]
 mov qword ptr [rdx+rdi*8],rbx
 lea rdx,[rip+varlen]
 mov dword ptr [rdx+rdi*4],ecx
 lea rdx,[rip+vardepth]
 mov eax,dword ptr [rip+blockdepth]
 mov dword ptr [rdx+rdi*4],eax
 pop rax
 lea rdx,[rip+varmutable]
 mov byte ptr [rdx+rdi],al
 pop qword ptr [rip+curtype]
 pop qword ptr [rip+literal_infer]
 jmp .Lstmt_loop
/* Ordinary and else-if branches share the same bounded parser. */
.Lstmt_if:
 call parse_if_stmt
 call mark_return
 jmp .Lstmt_loop
parse_if_stmt:
 inc dword ptr [rip+ifdepth]
 cmp dword ptr [rip+ifdepth],64
 ja error
 call parse_expr
 mov edi,eax
 call emit_branch
 push rax  /* BRZ index */
 mov edi,'{'
 call expect_chr
 call parse_block
 push rax /* whether then body guarantees return */
 mov edi,0
 call emit_jump
 push rax  /* jump around optional else */
 mov rsi,qword ptr [rip+cursor]
 mov rdi,rsi
 call skip
 call peek
 call is_alpha
 test eax,eax
 jz .Lif_no_else
 mov rsi,qword ptr [rip+cursor]
 push rsi
 call take_id
 lea rdi,[rip+kw_else]
 call word_eq
 test eax,eax
 jnz .Lif_else
 pop rax
 mov qword ptr [rip+cursor],rax
 jmp .Lif_no_else
.Lif_else:
 add rsp,8 /* discard source cursor snapshot */
 mov eax,dword ptr [rip+ninsn]
 mov esi,eax
 mov edi,dword ptr [rsp+16]
 call patch_imm
 call peek
 cmp al,'{'
 je .Lif_else_block
 call take_id
 lea rdi,[rip+kw_if]
 call word_eq
 test eax,eax
 jz error
 call parse_if_stmt /* right-associated else-if, no synthetic scope */
 jmp .Lif_else_finish
.Lif_else_block:
 mov edi,'{'
 call expect_chr
 call parse_block
.Lif_else_finish:
 and eax,dword ptr [rsp+8]
 mov dword ptr [rsp+8],eax
 jmp .Lif_join
.Lif_no_else:
 mov dword ptr [rsp+8],0
 mov eax,dword ptr [rip+ninsn]
 mov esi,eax
 mov edi,dword ptr [rsp+16]
 call patch_imm
.Lif_join:
 mov esi,dword ptr [rip+ninsn]
 pop rdi
 call patch_imm
 pop rax /* combined return guarantee */
 add rsp,8 /* BRZ index */
 dec dword ptr [rip+ifdepth]
 ret
/* A failed assertion uses the already verified checked division panic path.
 * BRZ goes to failure, the success path jumps past that operation. The
 * trap must remain observable even though its result is not used. */
.Lstmt_assert:
.ifdef KRU_R309_CAPACITY
 call r309_begin_expr
.endif
 mov edi,'('
 call expect_chr
 call parse_expr
 push rax
 mov edi,')'
 call expect_chr
 call expect_stmt_end
 pop rax
 call emit_runtime_assert
 jmp .Lstmt_loop
.Lstmt_assert_equal:
.ifdef KRU_R309_CAPACITY
 call r309_begin_expr
.endif
 mov edi,'('
 call expect_chr
 call parse_expr
 push rax
 mov edi,','
 call expect_chr
 call parse_expr
 mov edx,eax
 pop rsi
 mov edi,14
 call emit_bin        /* strict same-type equality, no implicit casts */
 push rax
 mov edi,')'
 call expect_chr
 call expect_stmt_end
 pop rax
 call emit_runtime_assert
 jmp .Lstmt_loop
.Lstmt_panic:
 mov edi,'('
 call expect_chr
 mov edi,')'
 call expect_chr
 call expect_stmt_end
 call emit_runtime_trap
 mov eax,1
 call mark_return
 jmp .Lstmt_loop
emit_runtime_assert:
.ifdef KRU_R309_CAPACITY
 cmp byte ptr [rip+r309_retry],0
 je .L309_old_assert
 mov edi,eax
 call emit_branch
 mov edi,eax
 mov esi,[rip+r309_trap_head]
 mov [rip+r309_trap_head],eax
 jmp patch_imm
.L309_old_assert:
.endif
 mov edi,eax
 call emit_branch
 push rax                 /* failing BRZ */
 xor edi,edi
 call emit_jump
 push rax                 /* passing jump */
 mov edi,dword ptr [rsp+8]
 mov esi,dword ptr [rip+ninsn]
 call patch_imm
 call emit_runtime_trap
 mov edi,dword ptr [rsp]
 mov esi,dword ptr [rip+ninsn]
 call patch_imm
 add rsp,16
 ret
emit_runtime_trap:
 push qword ptr [rip+curtype]
 mov dword ptr [rip+curtype],1
 mov eax,1
 call emit_const
 push rax
 xor eax,eax
 call emit_const
 mov edx,eax
 pop rsi
 mov edi,17
 call emit_bin       /* checked i32 division by zero -> native panic 101 */
 pop qword ptr [rip+curtype]
 ret
.Lstmt_break:
 call expect_stmt_end
 mov ecx,dword ptr [rip+loopdepth]
 test ecx,ecx
 jz error
 lea rdx,[rip+looptags]
 mov edi,dword ptr [rdx+rcx*4]
 neg edi
 call emit_jump
 jmp .Lstmt_loop
.Lstmt_continue:
 call expect_stmt_end
 mov ecx,dword ptr [rip+loopdepth]
 test ecx,ecx
 jz error
 /* R173 for-continue targets the increment rather than the test. */
 lea rdx,[rip+loopkind]
 cmp byte ptr [rdx+rcx],0
 je .Lcontinue_regular
 lea rdx,[rip+looptags]
 mov edi,dword ptr [rdx+rcx*4]
 or edi,0x40000000
 neg edi
 call emit_jump
 jmp .Lstmt_loop
.Lcontinue_regular:
 lea rdx,[rip+loopstarts]
 mov edi,dword ptr [rdx+rcx*4]
 call emit_jump
 jmp .Lstmt_loop
/* R173: signed/unsigned 32/64-bit exclusive range-for.
   `for index in start..end { body }`: each bound evaluated once before
   the scoped immutable index is introduced. An iteration's back edge
   increments the index. No new IR records or runtime dependencies. */
.Lstmt_for:
 /* Restore the enclosing expression/literal type context after lowering. */
 push qword ptr [rip+curtype]
 call take_name
 push rbx                   /* name */
 push rcx                   /* name length */
 call take_id
 lea rdi,[rip+kw_in]
 call word_eq
 test eax,eax
 jz error
 call parse_expr             /* start vreg */
 push rax
 movzx eax,al
 lea r11,[rip+regtype]
 movzx eax,byte ptr [r11+rax]
 cmp eax,1
 jb error
 cmp eax,4
 ja error
 push rax                   /* type */
 mov edi,'.'
 call expect_chr
 mov edi,'.'
 call expect_chr
 call parse_expr             /* end vreg */
 movzx edx,al
 lea r11,[rip+regtype]
 movzx edx,byte ptr [r11+rdx]
 cmp edx,dword ptr [rsp]
 jne error
 push rax                   /* end expression vreg */
 mov eax,dword ptr [rsp+8]
 mov dword ptr [rip+curtype],eax
 /* Snapshot the exclusive bound once: `end` may be a mutable local.
    Reusing its register would change loop extent while iterating. */
 call newreg
 mov edi,eax
 mov esi,dword ptr [rsp]
 push rdi
 call emit_move
 pop rdi
 mov dword ptr [rsp],edi    /* replace source with bound snapshot */
 call newreg
 push rax                   /* iterator, end, type, start, len, name */
 mov edi,eax
 mov esi,dword ptr [rsp+24]
 call emit_move
 mov edx,dword ptr [rsp]
 lea r11,[rip+varptr]
 mov rax,qword ptr [rsp+40]
 mov qword ptr [r11+rdx*8],rax
 lea r11,[rip+varlen]
 mov eax,dword ptr [rsp+32]
 mov dword ptr [r11+rdx*4],eax
 lea r11,[rip+vardepth]
 mov eax,dword ptr [rip+blockdepth]
 inc eax
 mov dword ptr [r11+rdx*4],eax
 lea r11,[rip+varmutable]
 mov byte ptr [r11+rdx],0
 inc dword ptr [rip+loopdepth]
 mov ecx,dword ptr [rip+loopdepth]
 cmp ecx,64
 ja error
 lea rdx,[rip+loopkind]
 mov byte ptr [rdx+rcx],1
 inc dword ptr [rip+nextlooptag]
 mov eax,dword ptr [rip+nextlooptag]
 lea rdx,[rip+looptags]
 mov dword ptr [rdx+rcx*4],eax
 mov eax,dword ptr [rip+ninsn]
 lea rdx,[rip+loopstarts]
 mov dword ptr [rdx+rcx*4],eax
 mov edi,12                 /* iterator < end */
 mov esi,dword ptr [rsp]
 mov edx,dword ptr [rsp+8]
 call emit_bin
 mov edi,eax
 call emit_branch
 push rax                   /* BRZ */
 mov edi,'{'
 call expect_chr
 call parse_block
 /* Patch only this loop's continue jumps to the following increment. */
 mov ecx,dword ptr [rip+loopdepth]
 lea rdx,[rip+looptags]
 mov r9d,dword ptr [rdx+rcx*4]
 or r9d,0x40000000
 neg r9d
 lea rdx,[rip+loopstarts]
 mov r10d,dword ptr [rdx+rcx*4]
.Lfor_continue_scan:
 cmp r10d,dword ptr [rip+ninsn]
 jae .Lfor_continue_done
 lea rbx,[r14+2064]
 lea rbx,[rbx+r10*8]
 cmp byte ptr [rbx],7
 jne .Lfor_continue_next
 cmp dword ptr [rbx+4],r9d
 jne .Lfor_continue_next
 mov eax,dword ptr [rip+ninsn]
 mov dword ptr [rbx+4],eax
.Lfor_continue_next:
 inc r10d
 jmp .Lfor_continue_scan
.Lfor_continue_done:
 mov eax,dword ptr [rsp+24] /* type */
 mov dword ptr [rip+curtype],eax
 mov eax,1
 call emit_const
 mov edx,eax
 mov esi,dword ptr [rsp+8]  /* iterator */
 mov edi,15
 call emit_bin               /* iterator + 1 */
 mov esi,eax
 mov edi,dword ptr [rsp+8]
 call emit_move
 mov ecx,dword ptr [rip+loopdepth]
 lea rdx,[rip+loopstarts]
 mov edi,dword ptr [rdx+rcx*4]
 call emit_jump
 mov edi,dword ptr [rsp]
 mov esi,dword ptr [rip+ninsn]
 call patch_imm             /* exit BRZ */
 /* Patch this loop's break jumps, preserving nesting. */
 mov ecx,dword ptr [rip+loopdepth]
 lea rdx,[rip+looptags]
 mov r9d,dword ptr [rdx+rcx*4]
 neg r9d
 lea rdx,[rip+loopstarts]
 mov r10d,dword ptr [rdx+rcx*4]
.Lfor_break_scan:
 cmp r10d,dword ptr [rip+ninsn]
 jae .Lfor_break_done
 lea rbx,[r14+2064]
 lea rbx,[rbx+r10*8]
 cmp byte ptr [rbx],7
 jne .Lfor_break_next
 cmp dword ptr [rbx+4],r9d
 jne .Lfor_break_next
 mov eax,dword ptr [rip+ninsn]
 mov dword ptr [rbx+4],eax
.Lfor_break_next:
 inc r10d
 jmp .Lfor_break_scan
.Lfor_break_done:
 dec dword ptr [rip+loopdepth]
 add rsp,56
 pop qword ptr [rip+curtype]
 jmp .Lstmt_loop
.Lstmt_loop_infinite:
 mov eax,1
 jmp .Lstmt_begin_loop
.Lstmt_while:
 xor eax,eax
.Lstmt_begin_loop:
 push rax               /* 0 = while, 1 = unconditional loop */
 inc dword ptr [rip+loopdepth]
 mov ecx,dword ptr [rip+loopdepth]
 cmp ecx,64
 ja error
 lea rdx,[rip+loopkind]
 mov byte ptr [rdx+rcx],0
 inc dword ptr [rip+nextlooptag]
 mov eax,dword ptr [rip+nextlooptag]
 lea rdx,[rip+looptags]
 mov dword ptr [rdx+rcx*4],eax
 mov eax,dword ptr [rip+ninsn]
 lea rdx,[rip+loopstarts]
 mov dword ptr [rdx+rcx*4],eax
 push rax /* loop entry */
 cmp qword ptr [rsp+8],0
 je .Lstmt_while_condition
 mov eax,1
 call emit_const
 jmp .Lstmt_condition_ready
.Lstmt_while_condition:
 call parse_expr
.Lstmt_condition_ready:
 mov edi,eax
 call emit_branch
 push rax /* BRZ exit index */
 mov edi,'{'
 call expect_chr
 call parse_block
 mov edi,dword ptr [rsp+8]
 call emit_jump
 mov edi,dword ptr [rsp]
 mov esi,dword ptr [rip+ninsn]
 call patch_imm
 add rsp,24
 /* Resolve only this loop's break placeholders; nested loops are resolved. */
 mov ecx,dword ptr [rip+loopdepth]
 lea rdx,[rip+looptags]
 mov r9d,dword ptr [rdx+rcx*4]
 neg r9d
 lea rdx,[rip+loopstarts]
 mov r10d,dword ptr [rdx+rcx*4]
.Lpatch_breaks:
 cmp r10d,dword ptr [rip+ninsn]
 jae .Lbreaks_patched
 lea rbx,[r14+2064]
 lea rbx,[rbx+r10*8]
 cmp byte ptr [rbx],7
 jne .Lbreak_patch_next
 cmp dword ptr [rbx+4],r9d
 jne .Lbreak_patch_next
 mov eax,dword ptr [rip+ninsn]
 mov dword ptr [rbx+4],eax
.Lbreak_patch_next:
 inc r10d
 jmp .Lpatch_breaks
.Lbreaks_patched:
 dec dword ptr [rip+loopdepth]
 jmp .Lstmt_loop
mark_return: /* eax nonzero means the statement guarantees return. */
 test eax,eax
 jz .Lmark_done
 mov eax,dword ptr [rip+blockdepth]
 lea rdx,[rip+blockreturns]
 mov dword ptr [rdx+rax*4],1
.Lmark_done:
 ret
.Lstmt_done:
 mov edi,'}'
 call expect_chr
 /* Deactivate this scope's names; earlier shadowed names become visible. */
 xor ecx,ecx
 mov edi,dword ptr [rip+blockdepth]
.Lscope_clear:
 cmp ecx,dword ptr [rip+nextreg]
 jae .Lscope_cleared
 lea rdx,[rip+vardepth]
 cmp dword ptr [rdx+rcx*4],edi
 jne .Lscope_next
 lea rdx,[rip+varptr]
 mov qword ptr [rdx+rcx*8],0
.Lscope_next:
 inc ecx
 jmp .Lscope_clear
.Lscope_cleared:
 lea rdx,[rip+blockreturns]
 mov eax,dword ptr [rdx+rdi*4]
 dec dword ptr [rip+blockdepth]
 ret
/* i32 truthiness, short-circuit logic, comparisons, arithmetic. */
parse_expr:
 inc dword ptr [rip+exprdepth]
 cmp dword ptr [rip+exprdepth],128
 ja error
 push qword ptr [rip+curtype]
 call parse_or
 pop qword ptr [rip+curtype]
 dec dword ptr [rip+exprdepth]
 ret
normalize_bool: /* eax value -> eax canonical 0/1 with operand width. */
 movzx edx,al
 lea r11,[rip+regtype]
 movzx ecx,byte ptr [r11+rdx]
 push qword ptr [rip+curtype]
 mov dword ptr [rip+curtype],ecx
 push rax
 xor eax,eax
 call emit_const
 push rax
 mov edx,eax
 mov esi,dword ptr [rsp+8]
 mov edi,14
 call emit_bin
 mov esi,eax
 pop rdx
 add rsp,8
 mov edi,14
 call emit_bin
 pop qword ptr [rip+curtype]
 ret
parse_or:
 call parse_and
.Lor_loop:
 push rax
 call peek
 cmp al,'|'
 jne .Lor_done
 mov rsi,qword ptr [rip+cursor]
 inc rsi
 cmp rsi,qword ptr [rip+endptr]
 jae .Lor_done
 cmp byte ptr [rsi],'|'
 jne .Lor_done
 mov edi,'|'
 call expect_chr
 mov edi,'|'
 call expect_chr
 pop rdi
 push rdi
 mov eax,1
 call emit_const
 pop rdi
 push rax /* mutable result, initialized true */
 call emit_branch
 push rax
 xor edi,edi
 call emit_jump
 push rax
 mov edi,dword ptr [rsp+8]
 mov esi,dword ptr [rip+ninsn]
 call patch_imm
 call parse_and
 call normalize_bool
 mov esi,eax
 mov edi,dword ptr [rsp+16]
 call emit_move_bool
 mov edi,dword ptr [rsp]
 mov esi,dword ptr [rip+ninsn]
 call patch_imm
 add rsp,16
 pop rax
 jmp .Lor_loop
.Lor_done:
 pop rax
 ret
parse_and:
 call parse_equal
.Land_loop:
 push rax
 call peek
 cmp al,'&'
 jne .Land_done
 mov rsi,qword ptr [rip+cursor]
 inc rsi
 cmp rsi,qword ptr [rip+endptr]
 jae .Land_done
 cmp byte ptr [rsi],'&'
 jne .Land_done
 mov edi,'&'
 call expect_chr
 mov edi,'&'
 call expect_chr
 pop rdi
 push rdi
 xor eax,eax
 call emit_const
 pop rdi
 push rax /* mutable result, initialized false */
 call emit_branch
 push rax
 call parse_equal
 call normalize_bool
 mov esi,eax
 mov edi,dword ptr [rsp+8]
 call emit_move_bool
 mov edi,dword ptr [rsp]
 mov esi,dword ptr [rip+ninsn]
 call patch_imm
 add rsp,8
 pop rax
 jmp .Land_loop
.Land_done:
 pop rax
 ret
/* Codex precedence (high to low): arithmetic, shifts, &, ^, |,
 * signed relations, equality, logical && and logical ||. */
parse_equal:
 call parse_compare
.Lequal_loop:
 push rax
 call peek
 cmp al,'='
 je .Lequal_operator
 cmp al,'!'
 je .Lequal_operator
 pop rax
 ret
.Lequal_operator:
 push rax
 mov edi,eax
 call expect_chr
 mov edi,'='
 call expect_chr
 call parse_compare
 mov edx,eax
 pop r9
 pop rsi
 mov edi,14
 call emit_bin
 cmp r9d,'!'
 jne .Lequal_loop
 push rax
 mov eax,1
 call emit_const
 mov esi,eax
 pop rdx
 mov edi,16
 call emit_bin
 jmp .Lequal_loop
parse_compare:
 call parse_bit_or
.Lcmp_loop:
 push rax
 call peek
 cmp al,'<'
 je .Lcmp_start
 cmp al,'>'
 je .Lcmp_start
 pop rax
 ret
.Lcmp_start:
 push rax
 mov edi,eax
 call expect_chr
 call peek
 xor r8d,r8d
 cmp al,'='
 jne .Lcmp_no_equals
 mov edi,'='
 call expect_chr
 mov r8d,1
.Lcmp_no_equals:
 push r8
 call parse_bit_or
 mov edx,eax
 pop r8
 pop r9
 pop rsi
 mov edi,12
 cmp r9d,'<'
 je .Lcmp_less
 test r8d,r8d
 jnz .Lcmp_compare_emit
 xchg esi,edx
 jmp .Lcmp_compare_emit
.Lcmp_less:
 test r8d,r8d
 jz .Lcmp_compare_emit
 xchg esi,edx
.Lcmp_compare_emit:
 call emit_bin
 test r8d,r8d
 jz .Lcmp_loop
 push rax
 mov eax,1
 call emit_const
 mov esi,eax
 pop rdx
 mov edi,16
 call emit_bin
 jmp .Lcmp_loop

parse_bit_or:
 call parse_bit_xor
.Lbor_loop:
 push rax
 call peek
 cmp al,'|'
 jne .Lbor_done
 mov rsi,qword ptr [rip+cursor]
 inc rsi
 cmp rsi,qword ptr [rip+endptr]
 jae .Lbor_done
 cmp byte ptr [rsi],'|'
 je .Lbor_done /* leave || to logical OR */
 mov edi,'|'
 call expect_chr
 call parse_bit_xor
 mov edx,eax
 pop rsi
 mov edi,21
 call emit_bin
 jmp .Lbor_loop
.Lbor_done:
 pop rax
 ret
parse_bit_xor:
 call parse_bit_and
.Lbxor_loop:
 push rax
 call peek
 cmp al,'^'
 jne .Lbxor_done
 mov edi,'^'
 call expect_chr
 call parse_bit_and
 mov edx,eax
 pop rsi
 mov edi,20
 call emit_bin
 jmp .Lbxor_loop
.Lbxor_done:
 pop rax
 ret
parse_bit_and:
 call parse_shift
.Lband_loop:
 push rax
 call peek
 cmp al,'&'
 jne .Lband_done
 mov rsi,qword ptr [rip+cursor]
 inc rsi
 cmp rsi,qword ptr [rip+endptr]
 jae .Lband_done
 cmp byte ptr [rsi],'&'
 je .Lband_done /* leave && to logical AND */
 push qword ptr [rip+cursor]
 mov edi,'&'
 call expect_chr
 call parse_shift
 mov edx,eax
 mov rsi,[rsp+8]
 mov edi,19
 call .Lemit_bin_at_operator
 add rsp,16
 jmp .Lband_loop
.Lband_done:
 pop rax
 ret
parse_shift:
 call parse_add
.Lshift_loop:
 push rax
 call peek
 cmp al,'<'
 je .Lshift_possible
 cmp al,'>'
 je .Lshift_possible
 pop rax
 ret
.Lshift_possible:
 mov rsi,qword ptr [rip+cursor]
 inc rsi
 cmp rsi,qword ptr [rip+endptr]
 jae .Lshift_done
 cmp byte ptr [rsi],al
 jne .Lshift_done
 push qword ptr [rip+cursor]
 push rax
 mov edi,eax
 call expect_chr
 call expect_chr
 call parse_add
 mov edx,eax
 pop r9
 mov rsi,[rsp+8]
 mov edi,22
 cmp r9d,'<'
 je .Lshift_emit
 mov edi,23
.Lshift_emit:
 call .Lemit_bin_at_operator
 add rsp,16
 jmp .Lshift_loop
.Lshift_done:
 pop rax
 ret
parse_add:
 call parse_mul
.Ladd_loop:
 push rax
 call peek
 cmp al,'+'
 je .Ladd_op
 cmp al,'-'
 je .Ladd_op
 pop rax
 ret
.Ladd_op:
 push qword ptr [rip+cursor]
 push rax
 mov edi,eax
 call expect_chr
 call parse_mul
 mov edx,eax
 pop rdi
 mov rsi,[rsp+8]
 cmp edi,'+'
 jne .Lsub_op
 mov edi,15
 jmp .Ladd_emit
.Lsub_op:
 mov edi,16
.Ladd_emit:
 call .Lemit_bin_at_operator
 add rsp,16
 jmp .Ladd_loop
.Lemit_bin_at_operator:
 movzx eax,sil
 lea r11,[rip+regtype]
 movzx r10d,byte ptr [r11+rax]
 movzx eax,dl
 cmp r10b,byte ptr [r11+rax]
 je .Lemit_bin_types_agree
 mov rax,[rsp+8] /* operator token saved across the RHS parse */
 mov qword ptr [rip+cursor],rax
 jmp .Lerror_operand_type_message
/* All multiplicative operators share left-associative precedence. */
parse_mul:
 call parse_unary
.Lmul_loop:
 push rax
 call peek
 cmp al,'*'
 je .Lmul_op
 cmp al,'/'
 je .Lmul_op
 cmp al,'%'
 je .Lmul_op
 pop rax
 ret
.Lmul_op:
 mov edi,eax
 call expect_chr
 push rdi
 call parse_unary
 mov edx,eax
 pop rdi
 pop rsi
 cmp edi,'*'
 je .Lmul_multiply
 cmp edi,'/'
 je .Lmul_divide
 mov edi,18 /* i32 signed remainder */
 jmp .Lmul_emit
.Lmul_divide:
 mov edi,17 /* i32 signed division */
 jmp .Lmul_emit
.Lmul_multiply:
 mov edi,4
.Lmul_emit:
 call emit_bin
 jmp .Lmul_loop
parse_unary:
 call peek
 cmp al,'!'
 je .Lunary_not
 cmp al,'~'
 je .Lunary_bitnot
 cmp al,'+'
 je .Lunary_plus
 cmp al,'-'
 jne parse_primary
 mov edi,'-'
 call expect_chr
 call peek
 cmp al,'0'
 jb .Lunary_expression
 cmp al,'9'
 jbe .Lnegative_number
.Lunary_expression:
 inc dword ptr [rip+unarydepth]
 cmp dword ptr [rip+unarydepth],128
 ja error
 call parse_unary
 dec dword ptr [rip+unarydepth]
 push rax
 xor eax,eax
 call emit_const
 mov esi,eax
 pop rdx
 mov edi,16
 jmp emit_bin
.Lunary_bitnot:
 mov edi,'~'
 call expect_chr
 inc dword ptr [rip+unarydepth]
 cmp dword ptr [rip+unarydepth],128
 ja error
 call parse_unary
 dec dword ptr [rip+unarydepth]
 push rax
 mov rax,-1
 call emit_const
 mov edx,eax
 pop rsi
 mov edi,20
 jmp emit_bin
.Lunary_not:
 mov edi,'!'
 call expect_chr
 inc dword ptr [rip+unarydepth]
 cmp dword ptr [rip+unarydepth],128
 ja error
 call parse_unary
 dec dword ptr [rip+unarydepth]
 push rax
 xor eax,eax
 call emit_const
 mov edx,eax
 pop rsi
 mov edi,14
 jmp emit_bin
.Lunary_plus:
 mov edi,'+'
 call expect_chr
 inc dword ptr [rip+unarydepth]
 cmp dword ptr [rip+unarydepth],128
 ja error
 call parse_unary
 dec dword ptr [rip+unarydepth]
 ret
parse_primary:
 call peek
 cmp al,'('
 je .Lprimary_paren
 cmp al,'0'
 jb .Lprimary_ident
 cmp al,'9'
 jbe .Lprimary_number
.Lprimary_ident:
 call take_id
 lea rdi,[rip+kw_cast]
 call word_eq
 test eax,eax
 jnz .Lprimary_cast
 lea rdi,[rip+kw_comptime]
 call word_eq
 test eax,eax
 jnz .Lprimary_comptime
 lea rdi,[rip+kw_mul_hi_u64]
 call word_eq
 test eax,eax
 jnz .Lprimary_mul_hi_u64
 /* R138 exact unary unsigned bit operations. */
 lea rdi,[rip+kw_popcount32]
 call word_eq
 test eax,eax
 jnz .Lprimary_popcount32
 lea rdi,[rip+kw_popcount64]
 call word_eq
 test eax,eax
 jnz .Lprimary_popcount64
 lea rdi,[rip+kw_clz32]
 call word_eq
 test eax,eax
 jnz .Lprimary_clz32
 lea rdi,[rip+kw_clz64]
 call word_eq
 test eax,eax
 jnz .Lprimary_clz64
 lea rdi,[rip+kw_ctz32]
 call word_eq
 test eax,eax
 jnz .Lprimary_ctz32
 lea rdi,[rip+kw_ctz64]
 call word_eq
 test eax,eax
 jnz .Lprimary_ctz64
 lea rdi,[rip+kw_bswap32]
 call word_eq
 test eax,eax
 jnz .Lprimary_bswap32
 lea rdi,[rip+kw_bswap64]
 call word_eq
 test eax,eax
 jnz .Lprimary_bswap64
 /* R135 exact unsigned rotates; counts wrap modulo width. */
 lea rdi,[rip+kw_rotl32]
 call word_eq
 test eax,eax
 jnz .Lprimary_rotl32
 lea rdi,[rip+kw_rotr32]
 call word_eq
 test eax,eax
 jnz .Lprimary_rotr32
 lea rdi,[rip+kw_rotl64]
 call word_eq
 test eax,eax
 jnz .Lprimary_rotl64
 lea rdi,[rip+kw_rotr64]
 call word_eq
 test eax,eax
 jnz .Lprimary_rotr64
 /* R133: typed u64 bit-pattern entry points to native SSE2 binary64.
    These are NOT implicit f64 arithmetic or source floating-point types. */
 lea rdi,[rip+kw_f64_add_bits]
 call word_eq
 test eax,eax
 jnz .Lprimary_f64_add_bits
 lea rdi,[rip+kw_f64_sub_bits]
 call word_eq
 test eax,eax
 jnz .Lprimary_f64_sub_bits
 lea rdi,[rip+kw_f64_mul_bits]
 call word_eq
 test eax,eax
 jnz .Lprimary_f64_mul_bits
 lea rdi,[rip+kw_f64_div_bits]
 call word_eq
 test eax,eax
 jnz .Lprimary_f64_div_bits
 lea rdi,[rip+kw_f64_sqrt_bits]
 call word_eq
 test eax,eax
 jnz .Lprimary_f64_sqrt_bits
 push rbx
 push rcx
 call peek
 cmp al,'('
 je .Lprimary_call
 pop rcx
 pop rbx
 call lookup_var
 test eax,eax
 jns .Lprimary_bound
 /* Read a typed compile-time constant as an ordinary immediate value. */
 call lookup_global_const
 test eax,eax
 js .Lprimary_not_global
 mov r9d,eax
 lea r10,[rip+global_const_type]
 movzx ecx,byte ptr [r10+r9]
 mov dword ptr [rip+curtype],ecx
 lea r10,[rip+global_const_value]
 mov rax,qword ptr [r10+r9*8]
 jmp emit_const
.Lprimary_not_global:
 lea rdi,[rip+kw_true]
 call word_eq
 test eax,eax
 jnz .Lprimary_true
 lea rdi,[rip+kw_false]
 call word_eq
 test eax,eax
 jz .Lerror_undefined_variable
 xor eax,eax
 jmp emit_const
.Lprimary_true:
 mov eax,1
 jmp emit_const
 .Lprimary_bound:
 /* Reference values are not first-class integers: only postfix @ reads.
    Its target register is stable across mutable assignments (which are
    separately denied while any immutable ref remains active). */
 movzx edi,al
 lea r11,[rip+aggregate_type]
 cmp byte ptr [r11+rdi],0
 jne .Lprimary_aggregate
 lea r11,[rip+ref_target]
 movzx ecx,byte ptr [r11+rdi]
 test ecx,ecx
 jnz .Lprimary_borrowed
 call peek
 cmp al,'@'
 je error
 mov eax,edi
 jmp .Lprimary_plain
.Lprimary_aggregate:
 /* p.field is a real runtime scalar field, represented by an SSA vreg.
    No struct pointer, escape, return or ABI aggregate is fabricated. */
 push rdi
 call peek
 cmp al,'.'
 jne error
 mov edi,'.'
 call expect_chr
 call take_id
 mov edi,dword ptr [rsp]
 lea r11,[rip+aggregate_type]
 movzx edi,byte ptr [r11+rdi]
 dec edi
 call lookup_struct_field
 test eax,eax
 js error
 pop rdi
 shl edi,6
 add edi,eax
 lea r11,[rip+aggregate_fields]
 movzx eax,byte ptr [r11+rdi]
 cmp eax,255
 je error
 jmp .Lprimary_plain
.Lprimary_borrowed:
 call peek
 cmp al,'@'
 jne error
 push rcx
 mov edi,'@'
 call expect_chr
 pop rcx
 lea eax,[rcx-1]
.Lprimary_plain:
 movzx edx,al
 lea r11,[rip+regtype]
 movzx edx,byte ptr [r11+rdx]
 mov dword ptr [rip+curtype],edx
 ret
/* R58.10: Codex compile-time primitive layout introspection. Strictly
 * comptime { size_of<T>() } / comptime { align_of<T>() }.
 * This is a fixed x86-64 layout table, not a runtime reflection system.
 * The result has the 64-bit usize representation (u64) of this target.
 * Unsupported / unsized types fail closed. */
 .p2align 3
/* R133: call syntax f64_add_bits(u64, u64) etc. Both operands and
   the output are raw binary64 bits represented as u64. The type checker
   forbids implicit integer/float mixing and exactly two arguments are parsed. */
.Lprimary_popcount32:
 mov edi,52
 jmp .Lprimary_native_bits
.Lprimary_popcount64:
 mov edi,53
 jmp .Lprimary_native_bits
.Lprimary_clz32:
 mov edi,54
 jmp .Lprimary_native_bits
.Lprimary_clz64:
 mov edi,55
 jmp .Lprimary_native_bits
.Lprimary_ctz32:
 mov edi,56
 jmp .Lprimary_native_bits
.Lprimary_ctz64:
 mov edi,57
 jmp .Lprimary_native_bits
.Lprimary_bswap32:
 mov edi,58
 jmp .Lprimary_native_bits
.Lprimary_bswap64:
 mov edi,59
 jmp .Lprimary_native_bits
.Lprimary_f64_sqrt_bits:
 mov edi,61
.Lprimary_native_bits:
 push rdi
 push qword ptr [rip+literal_infer]
 mov dword ptr [rip+literal_infer],0
 mov edi,'('
 call expect_chr
 mov edi,dword ptr [rsp+8]
 call .Lnative_bits_type
 call parse_expr
 push rax
 mov edi,')'
 call expect_chr
 pop rsi
 mov rdx,rsi                 /* canonical duplicated source */
 pop qword ptr [rip+literal_infer]
 pop rdi
 call .Lnative_bits_type
 push rdi
 call emit_bin
 pop rdi
 push rax
 call .Lnative_bits_type
 pop rax
 ret
.Lnative_bits_type:
 mov ecx,edi
 and ecx,1
 mov dword ptr [rip+curtype],4
 sub dword ptr [rip+curtype],ecx
 ret
.Lprimary_mul_hi_u64:
 mov edi,60
 jmp .Lprimary_f64_bits
.Lprimary_rotl32:
 mov edi,48
 jmp .Lprimary_f64_bits
.Lprimary_rotr32:
 mov edi,49
 jmp .Lprimary_f64_bits
.Lprimary_rotl64:
 mov edi,50
 jmp .Lprimary_f64_bits
.Lprimary_rotr64:
 mov edi,51
 jmp .Lprimary_f64_bits
.Lprimary_f64_add_bits:
 mov edi,44
 jmp .Lprimary_f64_bits
.Lprimary_f64_sub_bits:
 mov edi,45
 jmp .Lprimary_f64_bits
.Lprimary_f64_mul_bits:
 mov edi,46
 jmp .Lprimary_f64_bits
.Lprimary_f64_div_bits:
 mov edi,47
.Lprimary_f64_bits:
 push rdi               /* chosen binary64 opcode */
 push qword ptr [rip+literal_infer]
 mov dword ptr [rip+literal_infer],0
 mov edi,'('
 call expect_chr
 mov edi,dword ptr [rsp+8]
 call .Lintrinsic_scalar_type
 call parse_expr
 push rax               /* left vreg */
 mov edi,','
 call expect_chr
 mov edi,dword ptr [rsp+16]
 call .Lintrinsic_scalar_type
 call parse_expr
 push rax               /* right vreg */
 mov edi,')'
 call expect_chr
 pop rdx                /* right vreg */
 pop rsi                /* left vreg */
 pop qword ptr [rip+literal_infer]
 mov edi,dword ptr [rsp]
 add rsp,8
 /* emit_bin enforces exact register tags; it restores curtype after use. */
 call .Lintrinsic_scalar_type
 push rdi
 call emit_bin
 pop rdi
 push rax
 call .Lintrinsic_scalar_type
 pop rax
 ret
.Lintrinsic_scalar_type:
 mov dword ptr [rip+curtype],3
 cmp edi,48
 jb .Lintrinsic_type_done
 cmp edi,49
 ja .Lintrinsic_type_done
 mov dword ptr [rip+curtype],4
.Lintrinsic_type_done:
 ret
.Lprimary_comptime:
 mov edi,'{'
 call expect_chr
 call eval_const_expr
 push rax
 mov edi,'}'
 call expect_chr
 pop rax
 mov dword ptr [rip+curtype],3 /* usize is u64 on native x86-64 */
 jmp emit_const
/* R58.10 bounded, side-effect-free unsigned comptime evaluator.
 * Evaluates (+, -, *, /, %, parentheses) in source stage: overflow,
 * underflow, division by zero and unsupported tokens are hard compile
 * errors. No runtime IR is emitted during evaluation. Names and function
 * calls are forbidden except the approved size_of/align_of intrinsics.
 * Any expression carries u64/usize until the caller checks/casts it. */
eval_const_expr:
 inc dword ptr [rip+const_depth]
 cmp dword ptr [rip+const_depth],32
 ja error
 call eval_const_or
 dec dword ptr [rip+const_depth]
 ret
eval_const_or:
/* Codex precedence: arithmetic, shifts, &, ^, |. */
.Lco_entry:
 call eval_const_xor
.Lco_loop:
 push rax
 call peek
 cmp al,'|'
 jne .Lco_done
 mov edi,'|'
 call expect_chr
 call eval_const_xor
 pop rcx
 or rax,rcx
 jmp .Lco_loop
.Lco_done:
 pop rax
 ret
eval_const_xor:
 call eval_const_and
.Lcx_loop:
 push rax
 call peek
 cmp al,'^'
 jne .Lcx_done
 mov edi,'^'
 call expect_chr
 call eval_const_and
 pop rcx
 xor rax,rcx
 jmp .Lcx_loop
.Lcx_done:
 pop rax
 ret
eval_const_and:
 call eval_const_shift
.Lcb_loop:
 push rax
 call peek
 cmp al,'&'
 jne .Lcb_done
 mov edi,'&'
 call expect_chr
 call eval_const_shift
 pop rcx
 and rax,rcx
 jmp .Lcb_loop
.Lcb_done:
 pop rax
 ret
eval_const_shift:
 call eval_const_sum
.Lcshift_loop:
 push rax
 call peek
 cmp al,'<'
 je .Lcshift_possible
 cmp al,'>'
 jne .Lcshift_done
.Lcshift_possible:
 mov rsi,qword ptr [rip+cursor]
 lea rdx,[rsi+1]
 cmp rdx,qword ptr [rip+endptr]
 jae .Lcshift_done
 cmp al,byte ptr [rsi+1]
 jne .Lcshift_done
 push rax                 /* '<' or '>' */
 mov edi,eax
 call expect_chr
 mov edi,dword ptr [rsp]
 call expect_chr
 call eval_const_sum
 cmp rax,64
 jae error
 mov ecx,eax
 pop rdx                  /* operator */
 pop rax                  /* left operand */
 cmp dl,'>'
 je .Lcshift_right
 cmp dword ptr [rip+const_signed_mode],0
 je .Lcshift_left
 test rax,rax
 js error                /* reject shifting a negative signed value left */
.Lcshift_left:
 mov r8,rax
 shl rax,cl
 mov rdx,rax
 shr rdx,cl
 cmp rdx,r8
 jne error                /* left shift must not discard bits */
 cmp dword ptr [rip+const_signed_mode],0
 je .Lcshift_loop
 test rax,rax
 js error                /* signed left shift may not flip the sign */
 jmp .Lcshift_loop
.Lcshift_right:
 cmp dword ptr [rip+const_signed_mode],0
 je .Lcshift_right_unsigned
 sar rax,cl
 jmp .Lcshift_loop
.Lcshift_right_unsigned:
 shr rax,cl
 jmp .Lcshift_loop
.Lcshift_done:
 pop rax
 ret
eval_const_sum:
 call eval_const_mul
.Lcs_loop:
 push rax
 call peek
 cmp al,'+'
 je .Lcs_operator
 cmp al,'-'
 je .Lcs_operator
 pop rax
 ret
.Lcs_operator:
 push rax
 mov edi,eax
 call expect_chr
 call eval_const_mul
 pop rcx   /* operator in ASCII */
 pop rdx   /* left operand */
 cmp cl,'+'
 jne .Lcs_sub
 cmp dword ptr [rip+const_signed_mode],0
 jne .Lcs_signed_add
 add rax,rdx
 jc error
 jmp .Lcs_loop
.Lcs_signed_add:
 add rax,rdx
 jo error
 jmp .Lcs_loop
.Lcs_sub:
 cmp dword ptr [rip+const_signed_mode],0
 jne .Lcs_signed_sub
 sub rdx,rax
 jc error
 jmp .Lcs_sub_done
.Lcs_signed_sub:
 sub rdx,rax
 jo error
.Lcs_sub_done:
 mov rax,rdx
 jmp .Lcs_loop
eval_const_mul:
 call eval_const_atom
.Lcm_loop:
 push rax
 call peek
 cmp al,'*'
 je .Lcm_operator
 cmp al,'/'
 je .Lcm_operator
 cmp al,'%'
 je .Lcm_operator
 pop rax
 ret
.Lcm_operator:
 push rax
 mov edi,eax
 call expect_chr
 call eval_const_atom
 pop rcx  /* opcode */
 pop r8   /* left value */
 cmp cl,'*'
 jne .Lcm_div
 cmp dword ptr [rip+const_signed_mode],0
 jne .Lcm_signed_mul
 mul r8
 test rdx,rdx
 jnz error
 jmp .Lcm_loop
.Lcm_signed_mul:
 imul rax,r8
 jo error
 jmp .Lcm_loop
.Lcm_div:
 test rax,rax
 jz error
 mov r9,rax
 mov rax,r8
 cmp dword ptr [rip+const_signed_mode],0
 jne .Lcm_signed_div
 xor edx,edx
 div r9
 jmp .Lcm_div_finish
.Lcm_signed_div:
 /* MIN_I64 / -1 would trigger a hardware fault in the compiler. */
 mov r10,0x8000000000000000
 cmp rax,r10
 jne .Lcm_signed_safe
 cmp r9,-1
 je error
.Lcm_signed_safe:
 cqo
 idiv r9
.Lcm_div_finish:
 cmp cl,'/'
 je .Lcm_loop
 mov rax,rdx
 jmp .Lcm_loop
eval_const_atom:
 call peek
 cmp al,'('
 je .Lca_paren
 cmp al,'0'
 jb .Lca_not_digit
 cmp al,'9'
 jbe .Lca_digit
.Lca_not_digit:
 cmp al,'+'
 je .Lca_plus
 cmp al,'-'
 je .Lca_minus
 call take_id
 mov r9d,0                  /* 0=size_of; 1=align_of */
 lea rdi,[rip+kw_size_of]
 call word_eq
 test eax,eax
 jnz .Lca_layout_kind
 mov r9d,1
 lea rdi,[rip+kw_align_of]
 call word_eq
 test eax,eax
 jnz .Lca_layout_kind
 lea rdi,[rip+kw_offset_of]
 call word_eq
 test eax,eax
 jnz .Lca_field_offset
 call lookup_global_const
 test eax,eax
 js error
 mov ecx,eax
 lea r10,[rip+global_const_value]
 mov rax,qword ptr [r10+rcx*8]
 /* A negative signed value cannot silently become an unsigned
    comptime value; likewise a huge u64 cannot become an i64. */
 lea r10,[rip+global_const_type]
 movzx edx,byte ptr [r10+rcx]
 cmp dword ptr [rip+const_signed_mode],0
 jne .Lca_global_signed
 cmp edx,1
 je .Lca_global_unsigned_check
 cmp edx,2
 jne .Lca_global_done
.Lca_global_unsigned_check:
 test rax,rax
 js error
 jmp .Lca_global_done
.Lca_global_signed:
 cmp edx,3
 jne .Lca_global_done
 test rax,rax
 js error
.Lca_global_done:
 ret
.Lca_layout_kind:
 push r9
 mov edi,'<'
 call expect_chr
 call parse_layout_type       /* returns rax=size, rdx=align */
 cmp qword ptr [rsp],0
 je .Lca_layout_selected
 mov rax,rdx
.Lca_layout_selected:
 push rax
 mov edi,'>'
 call expect_chr
 mov edi,'('
 call expect_chr
 mov edi,')'
 call expect_chr
 pop rax
 add rsp,8
 ret
/* R58.12: field-offset reflection uses the very same padded layout
 * descriptors as size_of and align_of. No field is guessed from its type.
 * Forms: offset_of<NamedStruct>(field), offset_of<TupleStruct>(index).
 * A failed query aborts before any executable output is written. */
.Lca_field_offset:
 mov edi,'<'
 call expect_chr
 call take_id
 xor r9d,r9d
.Loffset_type_find:
 cmp r9d,dword ptr [rip+struct_count]
 jae error
 lea r10,[rip+struct_len]
 cmp ecx,dword ptr [r10+r9*4]
 jne .Loffset_type_next
 lea r10,[rip+struct_ptr]
 mov rsi,qword ptr [r10+r9*8]
 xor edi,edi
.Loffset_type_compare:
 cmp edi,ecx
 jae .Loffset_type_found
 mov al,byte ptr [rbx+rdi]
 cmp al,byte ptr [rsi+rdi]
 jne .Loffset_type_next
 inc edi
 jmp .Loffset_type_compare
.Loffset_type_next:
 inc r9d
 jmp .Loffset_type_find
.Loffset_type_found:
 mov dword ptr [rip+offset_struct_index],r9d
 mov edi,'>'
 call expect_chr
 mov edi,'('
 call expect_chr
 call peek
 cmp al,'0'
 jb .Loffset_name
 cmp al,'9'
 ja .Loffset_name
 /* Indexed tuple field lookup. Named structs also accept numeric indices,
    matching their stable declaration order. */
 mov r10,-1
 call parse_integer
 mov ecx,dword ptr [rip+offset_struct_index]
 lea r10,[rip+struct_fields_total]
 cmp rax,qword ptr [r10+rcx*8] /* kept count is stored as qword */
 jae error
 mov edx,ecx
 shl edx,6
 add edx,eax
 jmp .Loffset_selected
.Loffset_name:
 call take_name
 mov edx,dword ptr [rip+offset_struct_index]
 shl edx,6
 xor r9d,r9d
.Loffset_field_find:
 mov edi,dword ptr [rip+offset_struct_index]
 lea r10,[rip+struct_fields_total]
 cmp r9d,dword ptr [r10+rdi*8]
 jae error
 mov edi,edx
 add edi,r9d
 lea r10,[rip+struct_field_name_len]
 cmp ecx,dword ptr [r10+rdi*4]
 jne .Loffset_field_next
 lea r10,[rip+struct_field_name_ptr]
 mov rsi,qword ptr [r10+rdi*8]
 test rsi,rsi
 jz .Loffset_field_next
 xor r8d,r8d
.Loffset_field_compare:
 cmp r8d,ecx
 jae .Loffset_field_found
 mov al,byte ptr [rbx+r8]
 cmp al,byte ptr [rsi+r8]
 jne .Loffset_field_next
 inc r8d
 jmp .Loffset_field_compare
.Loffset_field_next:
 inc r9d
 jmp .Loffset_field_find
.Loffset_field_found:
 mov edx,edi
.Loffset_selected:
 lea r10,[rip+struct_field_offset]
 mov rax,qword ptr [r10+rdx*8]
 push rax
 mov edi,')'
 call expect_chr
 pop rax
 ret
.Lca_paren:
 mov edi,'('
 call expect_chr
 call eval_const_expr
 push rax
 mov edi,')'
 call expect_chr
 pop rax
 ret
.Lca_plus:
 mov edi,'+'
 call expect_chr
 jmp eval_const_atom
.Lca_minus:
 cmp dword ptr [rip+const_signed_mode],0
 je error
 inc dword ptr [rip+const_unary_depth]
 cmp dword ptr [rip+const_unary_depth],32
 ja error
 mov edi,'-'
 call expect_chr
 call peek
 cmp al,'0'
 jb .Lca_minus_expr
 cmp al,'9'
 ja .Lca_minus_expr
 /* Allow exactly 2^63 as the magnitude of INT64_MIN. */
 mov r10,-1
 call parse_integer
 mov rdx,0x8000000000000000
 cmp rax,rdx
 ja error
 neg rax
 jmp .Lca_minus_done
.Lca_minus_expr:
 call eval_const_atom
 neg rax
 jo error
.Lca_minus_done:
 dec dword ptr [rip+const_unary_depth]
 ret
.Lca_digit:
 mov r10,-1
 call parse_integer
 cmp dword ptr [rip+const_signed_mode],0
 je .Lca_digit_done
 mov rdx,0x7fffffffffffffff
 cmp rax,rdx
 ja error
.Lca_digit_done:
 ret
/* R58.11: deterministic, declaration-order aggregate layouts. A named
 * structure's definition is compile-time-only for this transitional frontend;
 * no runtime struct constructor or pointer operation is implied.
 * Members are bounded, duplicates rejected, and sizes aligned at each field
 * and the final structure boundary. Only previously declared sized types may
 * occur by value, rejecting recursion and forward by-value dependencies. */
/* R58.12: checked, typed, top-level compile-time constants. The computed
 * value is stored only in the source stage and becomes a typed native
 * immediate wherever it is referenced. No runtime globals or memory are
 * implied. Forward references and unsized types fail closed. */
parse_global_const:
 mov eax,dword ptr [rip+global_const_count]
 cmp eax,64
 jae error
 call take_name
 push rbx
 push rcx
 call lookup_global_const
 test eax,eax
 jns error
 pop rcx
 pop rbx
 mov edi,dword ptr [rip+global_const_count]
 lea r10,[rip+global_const_ptr]
 mov qword ptr [r10+rdi*8],rbx
 lea r10,[rip+global_const_len]
 mov dword ptr [r10+rdi*4],ecx
 mov edi,':'
 call expect_chr
 call take_id
 mov r9d,1
 lea rdi,[rip+kw_i32]
 call word_eq
 test eax,eax
 jnz .Lglobal_type_found
 mov r9d,2
 lea rdi,[rip+kw_i64]
 call word_eq
 test eax,eax
 jnz .Lglobal_type_found
 mov r9d,3
 lea rdi,[rip+kw_u64]
 call word_eq
 test eax,eax
 jnz .Lglobal_type_found
 mov r9d,4
 lea rdi,[rip+kw_u32]
 call word_eq
 test eax,eax
 jz error
.Lglobal_type_found:
 mov dword ptr [rip+global_const_new_type],r9d
 mov edi,':'
 call expect_chr
 mov edi,'='
 call expect_chr
 call take_id
 lea rdi,[rip+kw_comptime]
 call word_eq
 test eax,eax
 jz error
 mov edi,'{'
 call expect_chr
 /* Compile-time signed arithmetic is allowed only when a signed
    integer constant explicitly establishes the result type. Layout
    reflection and standalone comptime retain unsigned semantics. */
 mov eax,dword ptr [rip+global_const_new_type]
 cmp eax,1
 je .Lglobal_eval_signed
 cmp eax,2
 je .Lglobal_eval_signed
 mov dword ptr [rip+const_signed_mode],0
 jmp .Lglobal_eval
.Lglobal_eval_signed:
 mov dword ptr [rip+const_signed_mode],1
.Lglobal_eval:
 call eval_const_expr
 mov dword ptr [rip+const_signed_mode],0
 push rax
 mov edi,'}'
 call expect_chr
 pop rax
 mov ecx,dword ptr [rip+global_const_new_type]
 cmp ecx,1
 jne .Lglobal_check_i64
 movsxd r10,eax        /* ensure signed i32 fits without truncation */
 cmp rax,r10
 jne error
 jmp .Lglobal_write
.Lglobal_check_i64:
 /* Signed 64-bit range was checked at every expression node. */
 cmp ecx,2
 je .Lglobal_write
 cmp ecx,4
 jne .Lglobal_write
 mov r10,0xffffffff
 cmp rax,r10
 ja error
.Lglobal_write:
 mov edi,dword ptr [rip+global_const_count]
 lea r10,[rip+global_const_value]
 mov qword ptr [r10+rdi*8],rax
 lea r10,[rip+global_const_type]
 mov byte ptr [r10+rdi],cl
 inc dword ptr [rip+global_const_count]
 call peek
 cmp al,';'
 jne .Lglobal_complete
 mov edi,';'
 call expect_chr
.Lglobal_complete:
 ret
/* Input (rbx,ecx): identifier address and length. Return eax=index or -1.
 * No bound is selected by the calling expression's surrounding context. */
lookup_global_const:
 xor r9d,r9d
.Lglobal_lookup_loop:
 cmp r9d,dword ptr [rip+global_const_count]
 jae .Lglobal_lookup_missing
 lea r10,[rip+global_const_len]
 cmp ecx,dword ptr [r10+r9*4]
 jne .Lglobal_lookup_next
 lea r10,[rip+global_const_ptr]
 mov rsi,qword ptr [r10+r9*8]
 xor edi,edi
.Lglobal_lookup_chars:
 cmp edi,ecx
 jae .Lglobal_lookup_found
 mov al,byte ptr [rbx+rdi]
 cmp al,byte ptr [rsi+rdi]
 jne .Lglobal_lookup_next
 inc edi
 jmp .Lglobal_lookup_chars
.Lglobal_lookup_next:
 inc r9d
 jmp .Lglobal_lookup_loop
.Lglobal_lookup_found:
 mov eax,r9d
 ret
.Lglobal_lookup_missing:
 mov eax,-1
 ret
/* Name rbx/ecx -> a declared layout struct index, or -1. */
lookup_struct_type:
 xor r9d,r9d
.Laggregate_find_type:
 cmp r9d,dword ptr [rip+struct_count]
 jae .Laggregate_type_missing
 lea r10,[rip+struct_len]
 cmp ecx,dword ptr [r10+r9*4]
 jne .Laggregate_next_type
 lea r10,[rip+struct_ptr]
 mov rsi,qword ptr [r10+r9*8]
 xor edx,edx
.Laggregate_cmp_type:
 cmp edx,ecx
 jae .Laggregate_type_found
 mov al,byte ptr [rbx+rdx]
 cmp al,byte ptr [rsi+rdx]
 jne .Laggregate_next_type
 inc edx
 jmp .Laggregate_cmp_type
.Laggregate_next_type:
 inc r9d
 jmp .Laggregate_find_type
.Laggregate_type_found:
 mov eax,r9d
 ret
.Laggregate_type_missing:
 mov eax,-1
 ret
/* Declared field rbx/ecx + edi=type -> eax=field index or -1. */
lookup_struct_field:
 mov r9d,edi
 shl r9d,6
 lea r10,[rip+struct_fields_total]
 mov r8d,dword ptr [r10+rdi*8]
 xor edx,edx
.Laggregate_find_field:
 cmp edx,r8d
 jae .Laggregate_field_missing
 lea r10,[rip+struct_field_name_len]
 mov edi,r9d
 add edi,edx
 cmp ecx,dword ptr [r10+rdi*4]
 jne .Laggregate_next_field
 lea r10,[rip+struct_field_name_ptr]
 mov rsi,qword ptr [r10+rdi*8]
 test rsi,rsi
 jz .Laggregate_next_field
 xor r11d,r11d
.Laggregate_cmp_field:
 cmp r11d,ecx
 jae .Laggregate_field_found
 mov al,byte ptr [rbx+r11]
 cmp al,byte ptr [rsi+r11]
 jne .Laggregate_next_field
 inc r11d
 jmp .Laggregate_cmp_field
.Laggregate_next_field:
 inc edx
 jmp .Laggregate_find_field
.Laggregate_field_found:
 mov eax,edx
 ret
.Laggregate_field_missing:
 mov eax,-1
 ret
parse_struct_decl:
 mov eax,dword ptr [rip+struct_count]
 cmp eax,64
 jae error
 mov dword ptr [rip+struct_current],eax
 call take_name
 /* Check duplicate names and collisions with builtin layout names. */
 push rbx
 push rcx
 lea r10,[rip+primitive_layouts]
.Lstruct_builtin:
 movsxd rdi,dword ptr [r10]
 test rdi,rdi
 jz .Lstruct_builtin_done
 lea rax,[rip+primitive_layouts]
 add rdi,rax
 push r10
 call word_eq
 pop r10
 test eax,eax
 jnz error
 add r10,16
 jmp .Lstruct_builtin
.Lstruct_builtin_done:
 xor r9d,r9d
.Lstruct_dups:
 cmp r9d,dword ptr [rip+struct_count]
 jae .Lstruct_dups_done
 lea r10,[rip+struct_len]
 cmp ecx,dword ptr [r10+r9*4]
 jne .Lstruct_dups_next
 lea r10,[rip+struct_ptr]
 mov rsi,qword ptr [r10+r9*8]
 xor edi,edi
.Lstruct_dup_chars:
 cmp edi,ecx
 jae error
 mov al,byte ptr [rsi+rdi]
 cmp al,byte ptr [rbx+rdi]
 jne .Lstruct_dups_next
 inc edi
 jmp .Lstruct_dup_chars
.Lstruct_dups_next:
 inc r9d
 jmp .Lstruct_dups
.Lstruct_dups_done:
 pop rcx
 pop rbx
 mov edi,dword ptr [rip+struct_current]
 lea r10,[rip+struct_ptr]
 mov qword ptr [r10+rdi*8],rbx
 lea r10,[rip+struct_len]
 mov dword ptr [r10+rdi*4],ecx
 mov qword ptr [rip+struct_running_size],0
 mov qword ptr [rip+struct_running_align],1
 mov dword ptr [rip+struct_field_count],0
 /* A bare unit struct is accepted; a named field struct uses braces. */
 call skip
 mov rsi,qword ptr [rip+cursor]
 cmp rsi,qword ptr [rip+endptr]
 jae error
 cmp byte ptr [rsi],'{'
 je .Lstruct_braced
 cmp byte ptr [rsi],'('
 je .Lstruct_tuple
 jmp .Lstruct_finish
.Lstruct_braced:
 mov edi,'{'
 call expect_chr
.Lstruct_field:
 call peek
 cmp al,'}'
 je .Lstruct_fields_done
 mov eax,dword ptr [rip+struct_field_count]
 cmp eax,64
 jae error
 /* Capture and compare field names to reject duplicate names. */
 call take_name
 mov edi,dword ptr [rip+struct_field_count]
 xor r9d,r9d
.Lstruct_field_dups:
 cmp r9d,edi
 jae .Lstruct_field_new
 lea r10,[rip+struct_field_len]
 cmp ecx,dword ptr [r10+r9*4]
 jne .Lstruct_field_next
 lea r10,[rip+struct_field_ptr]
 mov rsi,qword ptr [r10+r9*8]
 xor r8d,r8d
.Lstruct_field_bytes:
 cmp r8d,ecx
 jae error
 mov al,byte ptr [rsi+r8]
 cmp al,byte ptr [rbx+r8]
 jne .Lstruct_field_next
 inc r8d
 jmp .Lstruct_field_bytes
.Lstruct_field_next:
 inc r9d
 jmp .Lstruct_field_dups
.Lstruct_field_new:
 lea r10,[rip+struct_field_ptr]
 mov qword ptr [r10+rdi*8],rbx
 lea r10,[rip+struct_field_len]
 mov dword ptr [r10+rdi*4],ecx
 /* Keep declaration-order field names in an immutable per-type table. */
 mov r8d,dword ptr [rip+struct_current]
 shl r8d,6
 add r8d,edi
 lea r10,[rip+struct_field_name_ptr]
 mov qword ptr [r10+r8*8],rbx
 lea r10,[rip+struct_field_name_len]
 mov dword ptr [r10+r8*4],ecx
 inc dword ptr [rip+struct_field_count]
 mov edi,':'
 call expect_chr
 mov rax,qword ptr [rip+cursor]
 push rax
 call peek
 call is_alpha
 test eax,eax
 jz .Lstruct_field_non_i32
 call take_id
 mov r9d,1
 lea rdi,[rip+kw_i32]
 call word_eq
 test eax,eax
 jnz .Lstruct_scalar_recognized
 mov r9d,2
 lea rdi,[rip+kw_i64]
 call word_eq
 test eax,eax
 jnz .Lstruct_scalar_recognized
 mov r9d,3
 lea rdi,[rip+kw_u64]
 call word_eq
 test eax,eax
 jnz .Lstruct_scalar_recognized
 mov r9d,4
 lea rdi,[rip+kw_u32]
 call word_eq
 test eax,eax
 jnz .Lstruct_scalar_recognized
 mov r9d,2
 lea rdi,[rip+kw_layout_isize]
 call word_eq
 test eax,eax
 jnz .Lstruct_scalar_recognized
 mov r9d,3
 lea rdi,[rip+kw_layout_usize]
 call word_eq
 test eax,eax
 jz .Lstruct_field_non_i32
.Lstruct_scalar_recognized:
 mov edi,dword ptr [rip+struct_current]
 shl edi,6
 add edi,dword ptr [rip+struct_field_count]
 dec edi
 lea r10,[rip+struct_field_scalar_type]
 mov byte ptr [r10+rdi],r9b
.Lstruct_field_non_i32:
 pop rax
 mov qword ptr [rip+cursor],rax
 call parse_layout_type /* rax=size, rdx=align; power-of-two */
 call struct_store_field_offset
 call struct_add_field_layout
 call skip
 mov rsi,qword ptr [rip+cursor]
 cmp rsi,qword ptr [rip+endptr]
 jae error
 cmp byte ptr [rsi],','
 je .Lstruct_field_separator
 cmp byte ptr [rsi],';'
 jne .Lstruct_field
.Lstruct_field_separator:
 inc rsi
 mov qword ptr [rip+cursor],rsi
 jmp .Lstruct_field
.Lstruct_fields_done:
 mov edi,'}'
 call expect_chr
 jmp .Lstruct_finish
.Lstruct_tuple:
 /* Codex tuple-struct forms: struct Color(u8, u8, u8) */
 mov edi,'('
 call expect_chr
.Lstruct_tuple_field:
 call peek
 cmp al,')'
 je .Lstruct_tuple_done
 cmp dword ptr [rip+struct_field_count],64
 jae error
 inc dword ptr [rip+struct_field_count]
 call parse_layout_type
 call struct_store_field_offset
 call struct_add_field_layout
 call peek
 cmp al,','
 je .Lstruct_tuple_sep
 cmp al,')'
 jne error
 jmp .Lstruct_tuple_done
.Lstruct_tuple_sep:
 mov edi,','
 call expect_chr
 jmp .Lstruct_tuple_field
.Lstruct_tuple_done:
 mov edi,')'
 call expect_chr
 jmp .Lstruct_finish
/* Preserve each field's aligned byte offset before advancing aggregate size.
 * rax=size and rdx=align must survive for struct_add_field_layout. */
struct_store_field_offset:
 mov rcx,rdx
 dec rcx
 mov r8,qword ptr [rip+struct_running_size]
 add r8,rcx
 jc error
 mov rcx,rdx
 neg rcx
 and r8,rcx
 mov edi,dword ptr [rip+struct_current]
 shl edi,6
 add edi,dword ptr [rip+struct_field_count]
 dec edi
 lea r10,[rip+struct_field_offset]
 mov qword ptr [r10+rdi*8],r8
 ret
/* Shared overflow-checked and alignment-correct field layout. */
struct_add_field_layout:
 test rdx,rdx
 jz error
 mov rcx,rdx
 dec rcx
 mov r8,qword ptr [rip+struct_running_size]
 add r8,rcx
 jc error
 neg rdx
 and r8,rdx
 add r8,rax
 jc error
 mov qword ptr [rip+struct_running_size],r8
 mov r8,qword ptr [rip+struct_running_align]
 neg rdx
 mov rax,rdx
 cmp rax,r8
 cmovb rax,r8
 mov qword ptr [rip+struct_running_align],rax
 ret
.Lstruct_finish:
 mov rdx,qword ptr [rip+struct_running_align]
 mov rax,qword ptr [rip+struct_running_size]
 mov rcx,rdx
 dec rcx
 add rax,rcx
 jc error
 neg rdx
 and rax,rdx
 mov edi,dword ptr [rip+struct_current]
 lea r10,[rip+struct_size]
 mov qword ptr [r10+rdi*8],rax
 neg rdx
 lea r10,[rip+struct_align]
 mov qword ptr [r10+rdi*8],rdx
 lea r10,[rip+struct_fields_total]
 mov eax,dword ptr [rip+struct_field_count]
 mov qword ptr [r10+rdi*8],rax
 inc dword ptr [rip+struct_count]
 ret

/* Restricted but recursive layout resolver, accepting primitive scalar
 * names and [T; N] array descriptors with static unsigned lengths. There
 * is no allocation or runtime array object here; only type introspection.
 * Returns size in rax, alignment in rdx. Depth and size overflow checked. */
parse_layout_type:
 inc dword ptr [rip+layout_depth]
 cmp dword ptr [rip+layout_depth],16
 ja error
 call peek
 cmp al,'['
 je .Llayout_array
 call take_id
 lea r10,[rip+primitive_layouts]
.Llayout_search:
 movsxd rdi,dword ptr [r10]
 test rdi,rdi
 jz .Llayout_named
 lea rax,[rip+primitive_layouts]
 add rdi,rax
 push r10
 call word_eq
 pop r10
 test eax,eax
 jnz .Llayout_match
 add r10,16
 jmp .Llayout_search
.Llayout_match:
 mov eax,dword ptr [r10+4]
 mov edx,dword ptr [r10+8]
 dec dword ptr [rip+layout_depth]
 ret
.Llayout_named:
 /* Fixed, already declared named structs. Unsized/unknown names reject. */
 xor r9d,r9d
.Llayout_named_loop:
 cmp r9d,dword ptr [rip+struct_count]
 jae error
 lea r10,[rip+struct_len]
 cmp ecx,dword ptr [r10+r9*4]
 jne .Llayout_named_next
 lea r10,[rip+struct_ptr]
 mov rsi,qword ptr [r10+r9*8]
 xor edi,edi
.Llayout_named_bytes:
 cmp edi,ecx
 jae .Llayout_named_match
 mov al,byte ptr [rbx+rdi]
 cmp al,byte ptr [rsi+rdi]
 jne .Llayout_named_next
 inc edi
 jmp .Llayout_named_bytes
.Llayout_named_match:
 lea r10,[rip+struct_size]
 mov rax,qword ptr [r10+r9*8]
 lea r10,[rip+struct_align]
 mov rdx,qword ptr [r10+r9*8]
 dec dword ptr [rip+layout_depth]
 ret
.Llayout_named_next:
 inc r9d
 jmp .Llayout_named_loop
.Llayout_array:
 mov edi,'['
 call expect_chr
 call parse_layout_type
 push rdx                   /* element alignment */
 push rax                   /* element size */
 mov edi,';'
 call expect_chr
 call skip
 call eval_const_expr       /* checked constant usize length expression */
 mov rcx,qword ptr [rsp]    /* multiplication uses full 128-bit product */
 mul rcx
 test rdx,rdx
 jnz error                   /* fail-closed on layout overflow */
 push rax
 mov edi,']'
 call expect_chr
 pop rax
 add rsp,8                   /* element size */
 pop rdx                     /* element alignment */
 dec dword ptr [rip+layout_depth]
 ret
.Lprimary_paren:
 mov edi,'('
 call expect_chr
 call parse_expr
 push rax
 mov edi,')'
 call expect_chr
 pop rax
 ret
/* R58.2: literal suffixes bind the source value's width independently of
   the surrounding expression's expected width. The magnitude parser always
   checks unsigned 64-bit overflow; the semantic range check comes AFTER the
   optional i32/i64/u64 suffix has selected its type. */
.Lnegative_number:
 mov r10,-1
 call parse_integer
 push rax                    /* unsigned magnitude */
 mov edi,1                   /* literal has leading '-' */
 jmp finish_integer_literal
.Lprimary_number:
 mov r10,-1
 call parse_integer
 push rax
 xor edi,edi
 jmp finish_integer_literal
finish_integer_literal:
 push rdi                    /* [rsp] sign, [rsp+8] magnitude */
 push 0                      /* [rsp] explicit suffix flag */
 mov rsi,qword ptr [rip+cursor]
 cmp rsi,qword ptr [rip+endptr]
 jae .Lliteral_bounds
 movzx eax,byte ptr [rsi]
 call is_alpha
 test eax,eax
 jz .Lliteral_bounds
 /* No whitespace skipping: only a directly adjacent suffix is part of the
    literal. Unknown suffixes and identifier adjacency fail closed. */
 call take_id
 mov r9d,1
 lea rdi,[rip+kw_i32]
 call word_eq
 test eax,eax
 jnz .Lliteral_type
 mov r9d,2
 lea rdi,[rip+kw_i64]
 call word_eq
 test eax,eax
 jnz .Lliteral_type
 mov r9d,3
 lea rdi,[rip+kw_u64]
 call word_eq
 test eax,eax
 jnz .Lliteral_type
 mov r9d,4
 lea rdi,[rip+kw_u32]
 call word_eq
 test eax,eax
 jz error
.Lliteral_type:
 mov dword ptr [rip+curtype],r9d
 mov qword ptr [rsp],1
.Lliteral_bounds:
 mov eax,dword ptr [rip+curtype]
 cmp eax,1
 jne .Lliteral_not_default_i32
 /* Revised 6 default promotion: in an inferred local, only an unsuffixed
    literal beyond i32's bounds is promoted to i64; i128 is not yet native. */
 cmp dword ptr [rip+literal_infer],0
 je .Lliteral_bound_i32
 cmp qword ptr [rsp],0 /* explicit type suffix wins */
 jne .Lliteral_bound_i32
 mov r10d,2147483647
 cmp qword ptr [rsp+8],0
 je .Lliteral_infer_compare
 mov r10d,2147483648
.Lliteral_infer_compare:
 mov rax,qword ptr [rsp+16]
 cmp rax,r10
 jbe .Lliteral_bound_i32
 mov dword ptr [rip+curtype],2
 jmp .Lliteral_bound_i64
.Lliteral_not_default_i32:
 cmp eax,1
 je .Lliteral_bound_i32
 cmp eax,2
 je .Lliteral_bound_i64
 cmp eax,3
 je .Lliteral_unsigned64
 cmp eax,4
 jne error
 cmp qword ptr [rsp+8],0
 jne error                   /* negative unsigned u32 literal */
 mov r10d,0xffffffff          /* UINT32_MAX */
 jmp .Lliteral_compare
.Lliteral_unsigned64:
 cmp qword ptr [rsp+8],0
 jne error                   /* negative unsigned literal */
 mov r10,-1                  /* UINT64_MAX */
 jmp .Lliteral_compare
.Lliteral_bound_i32:
 mov r10d,2147483647
 cmp qword ptr [rsp+8],0
 je .Lliteral_compare
 mov r10d,2147483648
 jmp .Lliteral_compare
.Lliteral_bound_i64:
 mov r10,0x7fffffffffffffff
 cmp qword ptr [rsp+8],0
 je .Lliteral_compare
 mov r10,0x8000000000000000
.Lliteral_compare:
 mov rax,qword ptr [rsp+16]
 cmp rax,r10
 ja error
 cmp qword ptr [rsp+8],0
 je .Lliteral_done
 neg rax
.Lliteral_done:
 add rsp,24
 jmp emit_const
parse_integer:
 /* Unsigned-magnitude decimal, hex, binary, octal, underscores.
    r10 bounds accumulation to UINT64_MAX; semantic range follows suffix. */
 xor r9d,r9d
 mov r8d,10
 xor r11d,r11d         /* nonzero iff the previous character was a digit */
 mov rsi,qword ptr [rip+cursor]
 cmp byte ptr [rsi],'0'
 jne .Ldigit_loop
 lea rdx,[rsi+1]
 cmp rdx,qword ptr [rip+endptr]
 jae .Ldigit_loop
 movzx ecx,byte ptr [rdx]
 cmp cl,'x'
 je .Lbase_hex
 cmp cl,'b'
 je .Lbase_bin
 cmp cl,'o'
 je .Lbase_oct
 jmp .Ldigit_loop
.Lbase_hex:
 mov r8d,16
 jmp .Lbase_start
.Lbase_bin:
 mov r8d,2
 jmp .Lbase_start
.Lbase_oct:
 mov r8d,8
.Lbase_start:
 add rsi,2
.Ldigit_loop:
 cmp rsi,qword ptr [rip+endptr]
 jae .Ldigit_end
 movzx ecx,byte ptr [rsi]
 cmp ecx,'_'
 je .Ldigit_separator
 cmp ecx,'0'
 jb .Ldigit_end
 cmp ecx,'9'
 jbe .Ldigit_decimal
 cmp ecx,'A'
 jb .Ldigit_end
 cmp ecx,'F'
 jbe .Ldigit_upper
 cmp ecx,'a'
 jb .Ldigit_end
 cmp ecx,'f'
 ja .Ldigit_end
 sub ecx,'a'-10
 jmp .Ldigit_accum
.Ldigit_upper:
 sub ecx,'A'-10
 jmp .Ldigit_accum
.Ldigit_decimal:
 sub ecx,'0'
.Ldigit_accum:
 cmp ecx,r8d
 jae .Ldigit_end
 mov rax,r9
 mul r8 /* full unsigned product; check overflow before addition */
 test rdx,rdx
 jnz error
 add rax,rcx
 jc error
 cmp rax,r10
 ja error
 mov r9,rax
 mov r11d,1
 inc rsi
 jmp .Ldigit_loop
.Ldigit_separator:
 test r11d,r11d
 jz error
 xor r11d,r11d
 inc rsi
 jmp .Ldigit_loop
.Ldigit_end:
 test r11d,r11d
 jz error
 mov qword ptr [rip+cursor],rsi
 mov qword ptr [rip+last_token_end],rsi
 mov rax,r9
 ret
/* Codex cast<T>(value) for the three integrated integer types.
   All narrowing and signed-to-unsigned conversions use dynamic bounds checks.
   Range failures use the checked arithmetic panic ABI (exit 101). */
.Lprimary_cast:
 mov edi,'<'
 call expect_chr
 call take_id
 mov r9d,1
 lea rdi,[rip+kw_i32]
 call word_eq
 test eax,eax
 jnz .Lcast_type_ok
 mov r9d,2
 lea rdi,[rip+kw_i64]
 call word_eq
 test eax,eax
 jnz .Lcast_type_ok
 mov r9d,3
 lea rdi,[rip+kw_u64]
 call word_eq
 test eax,eax
 jnz .Lcast_type_ok
 mov r9d,4
 lea rdi,[rip+kw_u32]
 call word_eq
 test eax,eax
 jz error
.Lcast_type_ok:
 push r9
 /* Unsuffixed integer literal arguments are parsed in target width. */
 mov dword ptr [rip+curtype],r9d
 mov edi,'>'
 call expect_chr
 mov edi,'('
 call expect_chr
 push qword ptr [rip+literal_infer]
 mov dword ptr [rip+literal_infer],0 /* target cast decides width */
 call parse_expr
 pop qword ptr [rip+literal_infer]
 push rax
 mov edi,')'
 call expect_chr
 pop rsi /* operand vreg */
 pop r9  /* destination type */
 lea r11,[rip+regtype]
 movzx eax,sil
 movzx edx,byte ptr [r11+rax]
 cmp edx,r9d
 je .Lcast_same_type
 push rsi               /* [rsp+16] after saving mode and target */
 push r9
 push qword ptr [rip+curtype]
 mov dword ptr [rip+curtype],edx
 /* R139: the immediately produced count is a fresh temporary in0..64.
    Do not infer ranges from mutable locals or search across control flow.
    Every integer target fits; preserve the typed copy and its producer. */
 mov eax,dword ptr [rip+ninsn]
 test eax,eax
 jz .Lcast_no_count_proof
 dec eax
 lea r11,[r14+2064]
 lea r11,[r11+rax*8]
 cmp byte ptr [r11],52
 jb .Lcast_no_count_proof
 cmp byte ptr [r11],57
 ja .Lcast_no_count_proof
 cmp byte ptr [r11+1],sil
 jne .Lcast_no_count_proof
 mov ecx,dword ptr [rip+nextreg]
 dec ecx
 cmp ecx,esi
 jne .Lcast_no_count_proof
 mov al,byte ptr [r11+2]
 cmp al,byte ptr [r11+3]
 jne .Lcast_no_count_proof
 cmp dword ptr [r11+4],0
 jne .Lcast_no_count_proof
 jmp .Lcast_copy
.Lcast_no_count_proof:
 cmp edx,1
 je .Lcast_from_i32
 cmp edx,2
 je .Lcast_from_i64
 cmp edx,3
 je .Lcast_from_u64
 cmp edx,4
 je .Lcast_from_u32
 jmp error
.Lcast_from_i32:
 cmp r9d,2
 je .Lcast_signextend
 /* i32 -> u64: fail for negative source */
 mov esi,dword ptr [rsp+16]
 xor eax,eax
 call emit_const
 mov edx,eax
 mov edi,12
 call emit_cast_guard
 jmp .Lcast_copy
.Lcast_from_i64:
 cmp r9d,4
 je .Lcast_i64_to_u32
 cmp r9d,3
 jne .Lcast_i64_to_i32
 /* i64 -> u64: negative values are not representable */
 mov esi,dword ptr [rsp+16]
 xor eax,eax
 call emit_const
 mov edx,eax
 mov edi,12
 call emit_cast_guard
 jmp .Lcast_copy
.Lcast_i64_to_u32:
 /* reject x<0 and x>UINT32_MAX; direct machine u64 compares use
    canonical zero-extended 32-bit value after the checked narrowing. */
 mov esi,dword ptr [rsp+16]
 xor eax,eax
 call emit_const
 mov edx,eax
 mov edi,12
 call emit_cast_guard
 mov rax,4294967295
 call emit_const
 mov esi,eax
 mov edx,dword ptr [rsp+16]
 mov edi,12
 call emit_cast_guard
 jmp .Lcast_copy
.Lcast_i64_to_i32:
 /* reject x < INT32_MIN */
 mov rax,-2147483648
 call emit_const
 mov esi,dword ptr [rsp+16]
 mov edx,eax
 mov edi,12
 call emit_cast_guard
 /* reject INT32_MAX < x */
 mov eax,2147483647
 call emit_const
 mov esi,eax
 mov edx,dword ptr [rsp+16]
 mov edi,12
 call emit_cast_guard
 jmp .Lcast_copy
.Lcast_from_u64:
 /* Reject target max < unsigned source. */
 cmp r9d,4
 je .Lcast_unsigned_u32
 cmp r9d,1
 jne .Lcast_unsigned_i64
 mov eax,2147483647
 jmp .Lcast_unsigned_limit
.Lcast_unsigned_u32:
 mov rax,4294967295
 jmp .Lcast_unsigned_limit
.Lcast_unsigned_i64:
 mov rax,0x7fffffffffffffff
.Lcast_unsigned_limit:
 call emit_const
 mov esi,eax
 mov edx,dword ptr [rsp+16]
 mov edi,12
 call emit_cast_guard
 jmp .Lcast_copy
.Lcast_from_u32:
 cmp r9d,1
 jne .Lcast_copy /* u32 -> i64/u64 is always exact */
 /* u32 -> i32 only when the high sign bit is clear. */
 mov eax,2147483647
 call emit_const
 mov esi,eax
 mov edx,dword ptr [rsp+16]
 mov edi,12 /* unsigned less-than is dispatched for u32 */
 call emit_cast_guard
 jmp .Lcast_copy
.Lcast_signextend:
 /* i32 sign-extension: zero-extended input <<32 then signed >>32. */
 mov dword ptr [rip+curtype],2
 call newreg
 mov edi,eax
 push rdi
 mov esi,dword ptr [rsp+24]
 call emit_move_bool
 pop rsi
 push rsi
 mov eax,32
 call emit_const
 mov edx,eax
 pop rsi
 mov edi,22
 call emit_bin
 push rax
 mov eax,32
 call emit_const
 mov edx,eax
 pop rsi
 mov edi,23
 call emit_bin
 jmp .Lcast_finish
.Lcast_copy:
 mov eax,dword ptr [rsp+8] /* typed copy with checked preconditions */
 mov dword ptr [rip+curtype],eax
 call newreg
 mov edi,eax
 push rdi
 mov esi,dword ptr [rsp+24]
 call emit_move_bool
 pop rax
.Lcast_finish:
 pop qword ptr [rip+curtype]
 add rsp,16 /* target type and source vreg */
 movzx edx,al
 lea r11,[rip+regtype]
 movzx edx,byte ptr [r11+rdx]
 mov dword ptr [rip+curtype],edx
 ret
.Lcast_same_type:
 mov eax,esi
 mov dword ptr [rip+curtype],edx
 ret
/* Comparison is true -> native checked division by zero; false skips it.
   A branch is emitted into the existing typed HIR/SSA CFG. */
emit_cast_guard:
 call emit_bin
 mov edi,eax
 call emit_branch
 push rax
.ifdef KRU_R310_ACCUMULATOR
 /* Invalid casts branch on true. In replay mode a failed check jumps to
    the same cold checked trap as assertions. Never retype a pooled vreg
    as the enclosing return type. The zero branch continues the expression. */
 cmp byte ptr [rip+r309_retry],0
 je .L310_original_cast_guard
 xor edi,edi
 call emit_jump
 mov edi,eax
 mov esi,[rip+r309_trap_head]
 mov [rip+r309_trap_head],eax
 call patch_imm
 jmp .Lcast_trap_done
.L310_original_cast_guard:
.endif
 mov ecx,dword ptr [rip+curfun]
 lea r11,[rip+fnrethi]
 cmp byte ptr [r11+rcx],0
 je .Lcast_scalar_trap
 /* A scalar return in this branch violates the aggregate ABI. Use the
    effectful checked division that also backs runtime assertions. */
 call emit_runtime_trap
 jmp .Lcast_trap_done
.Lcast_scalar_trap:
 xor eax,eax
 call emit_const
 push rax
 xor eax,eax
 call emit_const
 mov edx,eax
 pop rsi
 mov edi,17
 call emit_bin
 /* Keep the historical scalar trap encoding used by older typed HIR. */
 movzx edx,al
 lea r11,[rip+regtype]
 mov ecx,dword ptr [rip+curfun]
 lea r10,[rip+fntype]
 mov cl,byte ptr [r10+rcx*4]
 mov byte ptr [r11+rdx],cl
 call emit_return
.Lcast_trap_done:
 mov esi,dword ptr [rip+ninsn]
 pop rdi
 call patch_imm
 ret
/* R120: integer eightbyte classifier for two 32-bit fields.
   edi=1-based nominal struct id; eax=1 when fields are i32/u32. */
is_packed_pair:
 xor eax,eax
 test edi,edi
 jz .Lpacked_ret
 dec edi
 lea r10,[rip+struct_fields_total]
 cmp qword ptr [r10+rdi*8],2
 jne .Lpacked_ret
 shl edi,6
 lea r10,[rip+struct_field_scalar_type]
 movzx ecx,byte ptr [r10+rdi]
 cmp ecx,1
 je .Lpacked_first_ok
 cmp ecx,4
 jne .Lpacked_ret
.Lpacked_first_ok:
 movzx ecx,byte ptr [r10+rdi+1]
 cmp ecx,1
 je .Lpacked_yes
 cmp ecx,4
 jne .Lpacked_ret
.Lpacked_yes:
 mov eax,1
.Lpacked_ret:
 ret

/* Pack two SSA i32/u32 field values into the single SysV eightbyte.
   edi=low vreg, esi=high vreg. Return eax=u64 packed vreg. */
pack_u32_pair_values:
 mov dword ptr [rip+abi_pack_lo],edi
 mov dword ptr [rip+abi_pack_hi],esi
 mov eax,dword ptr [rip+curtype]
 mov dword ptr [rip+abi_pack_type],eax
 mov dword ptr [rip+curtype],3
 /* Canonicalize each field's low 32 bits before widening. */
 mov eax,4294967295
 call emit_const
 mov dword ptr [rip+abi_pack_mask],eax
 mov eax,dword ptr [rip+abi_pack_lo]
 call abi_widen_32
 mov dword ptr [rip+abi_pack_lo64],eax
 mov eax,dword ptr [rip+abi_pack_hi]
 call abi_widen_32
 mov dword ptr [rip+abi_pack_hi64],eax
 mov eax,32
 call emit_const
 mov edx,eax
 mov esi,dword ptr [rip+abi_pack_hi64]
 mov edi,22
 call emit_bin
 mov edx,eax
 mov esi,dword ptr [rip+abi_pack_lo64]
 mov edi,21
 call emit_bin
 mov edx,dword ptr [rip+abi_pack_type]
 mov dword ptr [rip+curtype],edx
 ret
abi_widen_32:
 push rax
 call newreg
 mov edi,eax
 pop rsi
 push rdi
 call emit_move_bool
 pop rsi
 mov edx,dword ptr [rip+abi_pack_mask]
 mov edi,19
 call emit_bin
 ret

/* Unpack incoming u64 ABI eightbyte into two independent typed fields.
   edi=source physical incoming vreg, bound to the aggregate's local name. */
unpack_u32_pair_param:
 mov dword ptr [rip+abi_unpack_source],edi
 mov eax,dword ptr [rip+curtype]
 mov dword ptr [rip+abi_unpack_oldtype],eax
 mov dword ptr [rip+curtype],3
 mov eax,4294967295
 call emit_const
 mov esi,dword ptr [rip+abi_unpack_source]
 mov edx,eax
 mov edi,19
 call emit_bin
 mov dword ptr [rip+abi_unpack_low],eax
 mov eax,32
 call emit_const
 mov esi,dword ptr [rip+abi_unpack_source]
 mov edx,eax
 mov edi,23
 call emit_bin
 mov dword ptr [rip+abi_unpack_high],eax
 mov eax,dword ptr [rip+abi_unpack_source]
 mov edi,eax
 shl edi,6
 mov dword ptr [rip+abi_unpack_base],edi
 lea r10,[rip+aggregate_type]
 movzx eax,byte ptr [r10+rax]
 dec eax
 shl eax,6
 mov dword ptr [rip+abi_unpack_field_type_base],eax
 mov dword ptr [rip+abi_unpack_field_index],0
.Lunpack_field:
 mov eax,dword ptr [rip+abi_unpack_field_type_base]
 add eax,dword ptr [rip+abi_unpack_field_index]
 lea r10,[rip+struct_field_scalar_type]
 movzx eax,byte ptr [r10+rax]
 mov dword ptr [rip+curtype],eax
 call newreg
 push rax
 mov edi,eax
 mov esi,dword ptr [rip+abi_unpack_low]
 cmp dword ptr [rip+abi_unpack_field_index],0
 je .Lunpack_source_chosen
 mov esi,dword ptr [rip+abi_unpack_high]
.Lunpack_source_chosen:
 call emit_move_bool
 pop rax
 mov ecx,dword ptr [rip+abi_unpack_base]
 add ecx,dword ptr [rip+abi_unpack_field_index]
 lea r10,[rip+aggregate_fields]
 mov byte ptr [r10+rcx],al
 inc dword ptr [rip+abi_unpack_field_index]
 cmp dword ptr [rip+abi_unpack_field_index],2
 jb .Lunpack_field
 mov eax,dword ptr [rip+abi_unpack_oldtype]
 mov dword ptr [rip+curtype],eax
 ret

/* R121: unpack u64 RAX ABI result to two independent SSA field values.
   eax=packed SSA vreg, edi=zero-based nominal struct ID.
   Outputs abi_ret_low/high without fabricating an aggregate pointer. */
unpack_u32_pair_return:
 mov dword ptr [rip+abi_ret_source],eax
 shl edi,6
 mov dword ptr [rip+abi_ret_type_base],edi
 mov eax,dword ptr [rip+curtype]
 mov dword ptr [rip+abi_ret_oldtype],eax
 mov dword ptr [rip+curtype],3
 mov eax,4294967295
 call emit_const
 mov esi,dword ptr [rip+abi_ret_source]
 mov edx,eax
 mov edi,19
 call emit_bin
 mov dword ptr [rip+abi_ret_masked],eax
 mov eax,32
 call emit_const
 mov esi,dword ptr [rip+abi_ret_source]
 mov edx,eax
 mov edi,23
 call emit_bin
 mov dword ptr [rip+abi_ret_shifted],eax
 xor r8d,r8d
.Lret_unpack_loop:
 mov eax,dword ptr [rip+abi_ret_type_base]
 add eax,r8d
 lea r10,[rip+struct_field_scalar_type]
 movzx eax,byte ptr [r10+rax]
 mov dword ptr [rip+curtype],eax
 push r8
 call newreg
 pop r8
 mov edi,eax
 mov esi,dword ptr [rip+abi_ret_masked]
 test r8d,r8d
 jz .Lret_unpack_choice
 mov esi,dword ptr [rip+abi_ret_shifted]
.Lret_unpack_choice:
 push r8
 push rdi
 call emit_move_bool
 pop rdi
 pop r8
 test r8d,r8d
 jnz .Lret_unpack_save_hi
 mov dword ptr [rip+abi_ret_low],edi
 jmp .Lret_unpack_next
.Lret_unpack_save_hi:
 mov dword ptr [rip+abi_ret_high],edi
.Lret_unpack_next:
 inc r8d
 cmp r8d,2
 jb .Lret_unpack_loop
 mov eax,dword ptr [rip+abi_ret_oldtype]
 mov dword ptr [rip+curtype],eax
 ret

.Lprimary_call:
 pop rcx
 pop rbx
 call lookup_fn
 test eax,eax
 js .Lbuiltin_call
 mov edi,eax
 lea r11,[rip+fnagg]
 movzx edx,byte ptr [r11+rdi]
 test edx,edx
 jnz .Lprimary_named_result_field
 mov eax,edi
 jmp .Lprimary_call_known
/* R116: explicit projection from an INTEGER-class wrapper function result.
   The wrapper is not implicitly convertible to an integer: the matching
   named field MUST be present in the syntax (f().field). Only the single
   field representation is supported, without fabricating a pointer. */
.Lprimary_named_result_field:
 push rdx
 mov eax,edi
 call .Lprimary_call_known
 push rax                   /* resulting typed SSA scalar register */
 mov edi,'.'
 call expect_chr           /* bare wrapper result cannot be scalar */
 call take_id
 mov edi,dword ptr [rsp+8]
 dec edi
 call lookup_struct_field
 test eax,eax
 js error
 push rax /* selected field index */
 mov edi,dword ptr [rsp+16] /* nominal struct id + 1 */
 call is_packed_pair
 test eax,eax
 jnz .Lproject_packed_return
 mov edi,dword ptr [rsp+16]
 dec edi
 lea r11,[rip+struct_fields_total]
 cmp qword ptr [r11+rdi*8],2
 je .Lproject_two_register_return
 cmp dword ptr [rsp],0
 jne error
 pop rdx
 pop rax
 add rsp,8
 ret
.Lproject_two_register_return:
 pop rdx /* field index */
 pop rax /* low slot SSA vreg */
 add rsp,8 /* nominal type */
 test edx,edx
 jz .Lproject_done_two
 mov eax,dword ptr [rip+abi_call_hi]
.Lproject_done_two:
 ret
.Lproject_packed_return:
 mov edi,dword ptr [rsp+16]
 dec edi
 mov eax,dword ptr [rsp+8] /* ABI u64 result vreg */
 call unpack_u32_pair_return
 pop rdx
 mov eax,dword ptr [rip+abi_ret_low]
 test edx,edx
 jz .Lprojection_done
 mov eax,dword ptr [rip+abi_ret_high]
.Lprojection_done:
 add rsp,16 /* original return SSA vreg and nominal type */
 ret
.Lprimary_call_known:
 mov dword ptr [rip+abi_call_hi],-1
 test eax,eax
 jnz .Lnot_main_call
 inc dword ptr [rip+callsmain]
.Lnot_main_call:
 mov edi,eax
 inc dword ptr [rip+calldepth]
 mov ecx,dword ptr [rip+calldepth]
 cmp ecx,11
 ja error
 lea rbx,[rip+calltargets]
 mov dword ptr [rbx+rcx*4],edi
 lea rbx,[rip+argcounts]
 mov dword ptr [rbx+rcx*4],0
 lea rbx,[rip+argphcounts]
 mov dword ptr [rbx+rcx*4],0
 mov edi,'('
 call expect_chr
 call peek
 cmp al,')'
 je .Lcall_args_done
.Lcall_arg:
 call skip
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+argpositions]
 mov qword ptr [rbx+rcx*8],rsi
 mov dword ptr [rip+call_second_value],-1
 push qword ptr [rip+curtype]
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+calltargets]
 mov edx,dword ptr [rbx+rcx*4]
 mov eax,edx
 imul eax,eax,16
 lea rbx,[rip+argcounts]
 cmp dword ptr [rbx+rcx*4],16
 jae .Lerror_call_arity
 add eax,dword ptr [rbx+rcx*4]
 mov edi,eax
 lea rbx,[rip+paramagg]
 movzx edx,byte ptr [rbx+rdi]
 mov dword ptr [rip+call_aggregate_expected],edx
 lea rbx,[rip+paramtype]
 movzx eax,byte ptr [rbx+rdi]
 test eax,eax
 jz .Lerror_call_arity /* too many source arguments */
 mov dword ptr [rip+curtype],eax
 cmp dword ptr [rip+call_aggregate_expected],0
 jne .Lcall_arg_single_field_aggregate
 push qword ptr [rip+literal_infer]
 mov dword ptr [rip+literal_infer],0 /* fixed signature type */
 call parse_expr
 /* Nested calls may have lowered their own aggregate argument slots. */
 mov dword ptr [rip+call_second_value],-1
 pop qword ptr [rip+literal_infer]
 jmp .Lcall_arg_parsed
.Lcall_arg_single_field_aggregate:
 /* Bound wrapper values or calls returning the same nominal wrapper.
    Nested calls carry typed SSA values without aliasing or pointer escape. */
 call take_id
 call lookup_var
 test eax,eax
 js .Lcall_arg_wrapper_function
 lea r11,[rip+aggregate_type]
 movzx edx,byte ptr [r11+rax]
 cmp edx,dword ptr [rip+call_aggregate_expected]
 jne error
 mov r10d,eax
 shl r10d,6
 lea r11,[rip+aggregate_fields]
 movzx eax,byte ptr [r11+r10]
 cmp eax,255
 je error
 push rax
 mov edx,dword ptr [rip+call_aggregate_expected]
 dec edx
 lea r11,[rip+struct_fields_total]
 cmp qword ptr [r11+rdx*8],2
 jne .Lcall_wrapper_local_done
 /* A two-32-bit struct is one INTEGER ABI slot; pack fields first. */
 push r10
 mov edi,edx
 inc edi
 call is_packed_pair
 pop r10
 test eax,eax
 jz .Lcall_wrapper_two_slots
.Lcall_wrapper_packed:
 pop rax
 mov edi,eax
 mov esi,r10d
 lea r11,[rip+aggregate_fields]
 movzx esi,byte ptr [r11+rsi+1]
 cmp esi,255
 je error
 call pack_u32_pair_values
 mov dword ptr [rip+call_second_value],-1
 jmp .Lcall_arg_parsed
.Lcall_wrapper_two_slots:
 lea r11,[rip+aggregate_fields]
 movzx edx,byte ptr [r11+r10+1]
 cmp edx,255
 je error
 mov dword ptr [rip+call_second_value],edx
.Lcall_wrapper_local_done:
 pop rax
 jmp .Lcall_arg_parsed
.Lcall_arg_wrapper_function:
 call lookup_fn
 test eax,eax
 js error
 mov edi,eax
 lea r11,[rip+fnagg]
 movzx edx,byte ptr [r11+rdi]
 cmp edx,dword ptr [rip+call_aggregate_expected]
 jne error
 /* R121 packed pairs are also exactly one INTEGER eightbyte. */
 push rdi
 mov edi,edx
 call is_packed_pair
 pop rdi
 test eax,eax
 jnz .Lcall_return_one_slot
 dec edx
 lea r11,[rip+struct_fields_total]
 cmp qword ptr [r11+rdx*8],1
 je .Lcall_return_one_slot
 cmp qword ptr [r11+rdx*8],2
 jne error
 /* The actual CALL2 is emitted after arguments are evaluated. */
 jmp .Lcall_return_two_slots
.Lcall_return_one_slot:
 mov eax,edi
 call .Lprimary_call_known
 mov dword ptr [rip+call_second_value],-1
 jmp .Lcall_arg_parsed
.Lcall_return_two_slots:
 mov eax,edi
 call .Lprimary_call_known
 mov edx,dword ptr [rip+abi_call_hi]
 mov dword ptr [rip+call_second_value],edx
.Lcall_arg_parsed:
 pop qword ptr [rip+curtype]
 /* The signature may demand a whole-aggregate stack fallback. The
    argument stream then has one unused physical register slot before
    the first field, which is emitted as a synthetic typed zero. */
 push rax
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+calltargets]
 mov edi,dword ptr [rbx+rcx*4]
 imul edi,edi,16
 lea rbx,[rip+argcounts]
 add edi,dword ptr [rbx+rcx*4]
 lea rbx,[rip+paramstart]
 movzx edi,byte ptr [rbx+rdi]
 lea rbx,[rip+argphcounts]
 mov edx,dword ptr [rbx+rcx*4]
 cmp edi,edx
 je .Lcall_phys_aligned
 /* R127: a later one-eightbyte scalar/nominal aggregate may reclaim
    R9 even after multiple fully stacked aggregates. The original stack
    slots are retained; only the unused physical register slot changes. */
 cmp edi,5
 jne .Lcall_not_hole_reclaim
 cmp edx,8
 jb error
 pop rax
 push rax
 mov r9d,eax
 lea rbx,[rip+regtype]
 movzx r9d,byte ptr [rbx+r9]
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+calltargets]
 mov edi,dword ptr [rbx+rcx*4]
 imul edi,edi,16
 lea rbx,[rip+argcounts]
 add edi,dword ptr [rbx+rcx*4]
 /* Compare physical ABI scalar class, not the source-level first-field
    type: a packed 2x32 nominal argument uses a u64 register. */
 lea rbx,[rip+calltargets]
 mov edx,dword ptr [rbx+rcx*4]
 imul edx,edx,16
 lea rbx,[rip+abitypes]
 cmp r9b,byte ptr [rbx+rdx+5]
 jne error
 pop rax
 mov ecx,dword ptr [rip+calldepth]
 imul ecx,ecx,16
 add ecx,5
 lea rbx,[rip+argvalues]
 mov dword ptr [rbx+rcx*4],eax
 /* Common argument epilogue indexes argcounts by call depth, not slot. */
 mov ecx,dword ptr [rip+calldepth]
 jmp .Lcall_arg_no_second
.Lcall_not_hole_reclaim:
 cmp edx,5
 jne error
 cmp edi,6
 jne error
 cmp dword ptr [rip+call_second_value],0
 jl error
 /* Emit a harmless vreg with scalar type i64. The callee does not
    bind this to any source variable; it only occupies the sixth GPR. */
 push qword ptr [rip+curtype]
 mov dword ptr [rip+curtype],2
 xor eax,eax
 call emit_const
 pop qword ptr [rip+curtype]
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+argphcounts]
 mov edx,dword ptr [rbx+rcx*4]
 imul ecx,ecx,16
 add ecx,edx
 lea rbx,[rip+argvalues]
 mov dword ptr [rbx+rcx*4],eax
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+argphcounts]
 inc dword ptr [rbx+rcx*4]
.Lcall_phys_aligned:
 pop rax
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+argphcounts]
 mov edx,dword ptr [rbx+rcx*4]
 cmp edx,16
 jae error_parameter_capacity
 imul ecx,ecx,16
 add ecx,edx
 lea rbx,[rip+argvalues]
 mov dword ptr [rbx+rcx*4],eax
 /* Verify actual value's first scalar type against the source signature. */
 mov r9d,eax
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+calltargets]
 mov edx,dword ptr [rbx+rcx*4]
 imul edx,edx,16
 lea rbx,[rip+argcounts]
 add edx,dword ptr [rbx+rcx*4]
 lea rbx,[rip+paramtype]
 movzx edx,byte ptr [rbx+rdx]
 /* For packed 2x32 structs the ABI slot is a full 64-bit integer. */
 push r9
 push rdx
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+calltargets]
 mov edi,dword ptr [rbx+rcx*4]
 imul edi,edi,16
 lea rbx,[rip+argcounts]
 add edi,dword ptr [rbx+rcx*4]
 lea rbx,[rip+paramagg]
 movzx edi,byte ptr [rbx+rdi]
 test edi,edi
 jz .Lcall_no_packed_type
 call is_packed_pair
 test eax,eax
 jz .Lcall_no_packed_type
 mov dword ptr [rsp],3
.Lcall_no_packed_type:
 pop rdx
 pop r9
 lea rbx,[rip+regtype]
 cmp dl,byte ptr [rbx+r9]
 jne .Lerror_call_type
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+argphcounts]
 inc dword ptr [rbx+rcx*4]
 mov edx,dword ptr [rip+call_second_value]
 test edx,edx
 js .Lcall_arg_no_second
 cmp dword ptr [rbx+rcx*4],16
 jae error_parameter_capacity
 /* Check second INTEGER field is actually the declared width. */
 mov r9d,edx
 lea rbx,[rip+calltargets]
 mov edi,dword ptr [rbx+rcx*4]
 imul edi,edi,16
 lea rbx,[rip+argcounts]
 add edi,dword ptr [rbx+rcx*4]
 lea rbx,[rip+paramagg]
 movzx edi,byte ptr [rbx+rdi]
 test edi,edi
 jz error
 dec edi
 shl edi,6
 inc edi
 lea rbx,[rip+struct_field_scalar_type]
 movzx edi,byte ptr [rbx+rdi]
 lea rbx,[rip+regtype]
 cmp dil,byte ptr [rbx+r9]
 jne error
 lea rbx,[rip+argphcounts]
 mov edx,dword ptr [rbx+rcx*4]
 imul ecx,ecx,16
 add ecx,edx
 lea rbx,[rip+argvalues]
 mov dword ptr [rbx+rcx*4],r9d
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+argphcounts]
 inc dword ptr [rbx+rcx*4]
.Lcall_arg_no_second:
 lea rbx,[rip+argcounts]
 inc dword ptr [rbx+rcx*4]
 call peek
 cmp al,','
 jne .Lcall_args_done
 mov edi,','
 call expect_chr
 jmp .Lcall_arg
.Lcall_args_done:
 push qword ptr [rip+cursor]
 mov edi,')'
 call expect_chr
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+calltargets]
 mov edx,dword ptr [rbx+rcx*4]
 /* Heterogeneous signatures are allowed; each actual arg was checked. */
 lea rbx,[rip+fnargc]
 mov eax,dword ptr [rbx+rdx*4]
 lea rbx,[rip+argcounts]
 cmp eax,dword ptr [rbx+rcx*4]
 jne .Lerror_call_arity_at_token
 add rsp,8
 mov eax,dword ptr [rip+nextreg]
 cmp eax,255
 jae error
 lea rbx,[rip+argbases]
 mov dword ptr [rbx+rcx*4],eax
 xor r9d,r9d
.Lcall_copy_arg:
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+argphcounts]
 cmp r9d,dword ptr [rbx+rcx*4]
 jae .Lcall_emit
 imul ecx,ecx,16
 add ecx,r9d
 lea rbx,[rip+argvalues]
 mov esi,dword ptr [rbx+rcx*4]
 push rsi
 push qword ptr [rip+curtype]
 lea r11,[rip+regtype]
 movzx eax,byte ptr [r11+rsi]
 mov dword ptr [rip+curtype],eax
 call newreg
 pop qword ptr [rip+curtype]
 mov edi,eax
 pop rsi
 call emit_move
 inc r9d
 jmp .Lcall_copy_arg
.Lcall_emit:
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+calltargets]
 mov edx,dword ptr [rbx+rcx*4]
 mov byte ptr [rip+emita],dl
 lea rbx,[rip+argbases]
 mov eax,dword ptr [rbx+rcx*4]
 mov byte ptr [rip+emitb],al
 lea rbx,[rip+argphcounts]
 mov eax,dword ptr [rbx+rcx*4]
 mov dword ptr [rip+emitimm],eax
 mov byte ptr [rip+emitop],5
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+calltargets]
 mov edx,dword ptr [rbx+rcx*4]
 lea rbx,[rip+fnrethi]
 cmp byte ptr [rbx+rdx],0
 je .Lcall_mode_chosen
 mov byte ptr [rip+emitop],41 /* HIR CALL2 */
.Lcall_mode_chosen:
 push qword ptr [rip+curtype]
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+calltargets]
 mov edx,dword ptr [rbx+rcx*4]
 lea rbx,[rip+fntype]
 mov eax,dword ptr [rbx+rdx*4]
 mov dword ptr [rip+curtype],eax
 call newreg
 pop qword ptr [rip+curtype]
 mov byte ptr [rip+emitdst],al
 push rax
 call append
 pop rax
 /* A typed, explicit high-result producer follows CALL2 immediately.
    SSA assigns separate definition IDs; Machine IR guarantees adjacent
    destination vregs for the paired result after SSA legalization. */
 cmp byte ptr [rip+emitop],41
 jne .Lcall_result_done
 mov dword ptr [rip+abi_call_low],eax
 mov ecx,dword ptr [rip+calldepth]
 lea rbx,[rip+calltargets]
 mov edx,dword ptr [rbx+rcx*4]
 lea rbx,[rip+fnrethi]
 movzx eax,byte ptr [rbx+rdx]
 mov dword ptr [rip+curtype],eax
 call newreg
 mov edx,dword ptr [rip+abi_call_low]
 lea ecx,[rdx+1]
 cmp eax,ecx
 jne error
 mov dword ptr [rip+abi_call_hi],eax
 mov byte ptr [rip+emitop],42 /* HIR HIGHRESULT producer */
 mov byte ptr [rip+emitdst],al
 mov byte ptr [rip+emita],dl
 mov byte ptr [rip+emitb],0
 mov dword ptr [rip+emitimm],0
 call append
 mov eax,dword ptr [rip+abi_call_low]
.Lcall_result_done:
 movzx edx,al
 lea r11,[rip+regtype]
 movzx edx,byte ptr [r11+rdx]
 mov dword ptr [rip+curtype],edx
 dec dword ptr [rip+calldepth]
 ret

.Lbuiltin_call:
 lea rdi,[rip+kw_argc]
 call word_eq
 test eax,eax
 jz .Lerror_undefined_function
 cmp dword ptr [rip+curfun],0
 jne error /* argc() is a startup main-only builtin in this bounded subset */
 mov edi,'('
 call expect_chr
 mov edi,')'
 call expect_chr
 cmp dword ptr [rip+fnargc],0
 jne .Largc_existing
 mov byte ptr [r14+20],1
 mov dword ptr [rip+hiddenargc],1
.Largc_existing:
 xor eax,eax
 ret

/* R57 error reporting is intentionally small and freestanding. Errors emit
   no partial HIR on stdout; stderr gives a 1-based source location. */
 .Lerror_unknown_type:
 mov qword ptr [rip+cursor],rbx
 mov dword ptr [rip+error_code],16
 jmp error
.Lerror_missing_return:
 lea rdx,[rip+bodyend]
 mov rax,qword ptr [rdx+r15*8]
 mov qword ptr [rip+cursor],rax
 mov dword ptr [rip+error_code],17
 jmp error
.Lerror_immutable_assignment:
 mov qword ptr [rip+cursor],rbx
 mov dword ptr [rip+error_code],18
 jmp error
 .Lerror_identifier_length:
 mov qword ptr [rip+cursor],rbx
 mov dword ptr [rip+error_code],15
 jmp error
 .Lerror_duplicate_function:
 mov qword ptr [rip+cursor],rbx
 mov dword ptr [rip+error_code],13
 jmp error
.Lerror_missing_main:
 /* A missing entry point belongs to the module, not an imaginary EOF token. */
 lea rdx,[rip+fnptr]
 mov rax,qword ptr [rdx]
 test rax,rax
 jz .Lerror_empty_module
 mov qword ptr [rip+cursor],rax
 jmp .Lerror_missing_main_emit
.Lerror_empty_module:
 lea rax,[rip+source]
 mov qword ptr [rip+cursor],rax
.Lerror_missing_main_emit:
 mov dword ptr [rip+error_code],14
 jmp error
error_function_capacity:
 mov dword ptr [rip+error_code],1
 jmp error
error_parameter_capacity:
 mov dword ptr [rip+error_code],2
 jmp error
error_register_capacity:
.ifdef KRU_R309_CAPACITY
 cmp byte ptr [rip+r309_retry],0
 je r309_replay
.endif
 mov dword ptr [rip+error_code],3
 jmp error
error_program_capacity:
 mov dword ptr [rip+error_code],5
 jmp error
error_instruction_capacity:
.ifdef KRU_R309_CAPACITY
 cmp byte ptr [rip+r309_retry],0
 je r309_replay
.endif
 mov dword ptr [rip+error_code],4
 jmp error
.Lerror_operand_type_message:
 mov dword ptr [rip+error_code],6
 jmp error
.Lerror_return_type:
 mov dword ptr [rip+error_code],7
 jmp error
.Lerror_assignment_at_token:
 pop qword ptr [rip+cursor]
 mov dword ptr [rip+error_code],8
 jmp error
.Lerror_call_type:
 mov ecx,dword ptr [rip+calldepth]
 lea rdx,[rip+argpositions]
 mov rbx,[rdx+rcx*8]
 mov qword ptr [rip+cursor],rbx
 mov dword ptr [rip+error_code],9
 jmp error
.Lerror_call_arity_at_token:
 pop qword ptr [rip+cursor]
.Lerror_call_arity:
 mov dword ptr [rip+error_code],10
 jmp error
.Lerror_undefined_variable:
 mov qword ptr [rip+cursor],rbx
 mov dword ptr [rip+error_code],11
 jmp error
.Lerror_undefined_function:
 mov qword ptr [rip+cursor],rbx
 mov dword ptr [rip+error_code],12
 jmp error
error:
 mov r10d,1           /* line */
 mov r9d,1            /* column */
 lea rsi,[rip+source]
 mov rdx,qword ptr [rip+cursor]
 cmp rdx,rsi
 jb .Lerror_position_done
 mov r8,qword ptr [rip+endptr]
 test r8,r8
 jz .Lerror_position_done
 cmp rdx,r8
 jbe .Lerror_scan
 mov rdx,r8
.Lerror_scan:
 cmp rsi,rdx
 jae .Lerror_position_done
 cmp byte ptr [rsi],10
 jne .Lerror_column
 inc r10
 mov r9d,1
 jmp .Lerror_advance
.Lerror_column:
 inc r9
.Lerror_advance:
 inc rsi
 jmp .Lerror_scan
.Lerror_position_done:
 mov eax,1
 mov edi,2
 lea rsi,[rip+source_error_prefix]
 mov edx,source_error_prefix_end-source_error_prefix
 syscall
 mov rax,r10
 call .Lerror_decimal
 mov eax,1
 mov edi,2
 lea rsi,[rip+source_error_separator]
 mov edx,source_error_separator_end-source_error_separator
 syscall
 mov rax,r9
 call .Lerror_decimal
 /* Native fail-closed capacity diagnostics, no partial HIR emitted. */
 mov eax,dword ptr [rip+error_code]
 lea r8,[rip+source_error_table]
 movsxd rsi,dword ptr [r8+rax*8]
 mov edx,dword ptr [r8+rax*8+4]
 add rsi,r8
.Lerror_emit_suffix:
 mov eax,1
 mov edi,2
 syscall
 mov eax,60
 mov edi,1
 syscall
.Lerror_decimal:       /* rax unsigned -> printed on stderr; preserves r9/r10 */
 lea r8,[rip+error_digits+24]
 mov rsi,r8
 mov ebx,10
.Lerror_decimal_digit:
 xor edx,edx
 div rbx
 add dl,'0'
 dec rsi
 mov byte ptr [rsi],dl
 test rax,rax
 jnz .Lerror_decimal_digit
 mov rdx,r8
 sub rdx,rsi
 mov edi,2
 mov eax,1
 syscall
 ret
.section .rodata
source_error_prefix: .ascii "kru: source error at "
source_error_prefix_end:
source_error_separator: .ascii ":"
source_error_separator_end:
source_error_suffix: .ascii " (invalid or unsupported syntax)\n"
source_error_suffix_end:
source_error_operand_type: .ascii " (type mismatch: binary operands must have the same type)\n"
source_error_operand_type_end:
source_error_functions: .ascii " (compiler capacity: maximum 256 functions)\n"
source_error_functions_end:
source_error_parameters: .ascii " (compiler capacity: maximum 16 parameters per function)\n"
source_error_parameters_end:
source_error_registers: .ascii " (compiler capacity: maximum 254 virtual registers per function)\n"
source_error_registers_end:
source_error_instructions: .ascii " (compiler capacity: maximum 511 IR instructions per function)\n"
source_error_instructions_end:
source_error_program: .ascii " (compiler capacity: maximum 65535 program IR records in this wire format)\n"
source_error_program_end:
source_error_return_type: .ascii " (return type mismatch)\n"
source_error_return_type_end:
source_error_assignment_type: .ascii " (assignment type mismatch)\n"
source_error_assignment_type_end:
source_error_call_type: .ascii " (argument type mismatch)\n"
source_error_call_type_end:
source_error_call_arity: .ascii " (argument count mismatch)\n"
source_error_call_arity_end:
source_error_undefined_variable: .ascii " (undefined variable)\n"
source_error_undefined_variable_end:
source_error_undefined_function: .ascii " (undefined function)\n"
source_error_undefined_function_end:
source_error_duplicate_function: .ascii " (duplicate function definition)\n"
source_error_duplicate_function_end:
source_error_missing_main: .ascii " (missing main entry point)\n"
source_error_missing_main_end:
source_error_identifier_length: .ascii " (identifier exceeds 127 characters)\n"
source_error_identifier_length_end:
source_error_unknown_type: .ascii " (unknown or unsupported type)\n"
source_error_unknown_type_end:
source_error_missing_return: .ascii " (not all control-flow paths return a value)\n"
source_error_missing_return_end:
source_error_immutable_assignment: .ascii " (cannot assign to immutable let binding)\n"
source_error_immutable_assignment_end:
.balign 4
source_error_table:
 .long source_error_suffix-source_error_table,source_error_suffix_end-source_error_suffix
 .long source_error_functions-source_error_table,source_error_functions_end-source_error_functions
 .long source_error_parameters-source_error_table,source_error_parameters_end-source_error_parameters
 .long source_error_registers-source_error_table,source_error_registers_end-source_error_registers
 .long source_error_instructions-source_error_table,source_error_instructions_end-source_error_instructions
 .long source_error_program-source_error_table,source_error_program_end-source_error_program
 .long source_error_operand_type-source_error_table,source_error_operand_type_end-source_error_operand_type
 .long source_error_return_type-source_error_table,source_error_return_type_end-source_error_return_type
 .long source_error_assignment_type-source_error_table,source_error_assignment_type_end-source_error_assignment_type
 .long source_error_call_type-source_error_table,source_error_call_type_end-source_error_call_type
 .long source_error_call_arity-source_error_table,source_error_call_arity_end-source_error_call_arity
 .long source_error_undefined_variable-source_error_table,source_error_undefined_variable_end-source_error_undefined_variable
 .long source_error_undefined_function-source_error_table,source_error_undefined_function_end-source_error_undefined_function
 .long source_error_duplicate_function-source_error_table,source_error_duplicate_function_end-source_error_duplicate_function
 .long source_error_missing_main-source_error_table,source_error_missing_main_end-source_error_missing_main
 .long source_error_identifier_length-source_error_table,source_error_identifier_length_end-source_error_identifier_length
 .long source_error_unknown_type-source_error_table,source_error_unknown_type_end-source_error_unknown_type
 .long source_error_missing_return-source_error_table,source_error_missing_return_end-source_error_missing_return
 .long source_error_immutable_assignment-source_error_table,source_error_immutable_assignment_end-source_error_immutable_assignment
.align 16
newline16: .fill 16,1,10
kw_pub: .asciz "pub"
kw_fn: .asciz "fn"
kw_i32: .asciz "i32"
kw_i64: .asciz "i64"
kw_u64: .asciz "u64"
kw_u32: .asciz "u32"
kw_cast: .asciz "cast"
kw_popcount32: .asciz "popcount32"
kw_popcount64: .asciz "popcount64"
kw_clz32: .asciz "clz32"
kw_clz64: .asciz "clz64"
kw_ctz32: .asciz "ctz32"
kw_ctz64: .asciz "ctz64"
kw_bswap32: .asciz "bswap32"
kw_bswap64: .asciz "bswap64"
kw_mul_hi_u64: .asciz "mul_hi_u64"
kw_rotl32: .asciz "rotl32"
kw_rotr32: .asciz "rotr32"
kw_rotl64: .asciz "rotl64"
kw_rotr64: .asciz "rotr64"
kw_f64_add_bits: .asciz "f64_add_bits"
kw_f64_sub_bits: .asciz "f64_sub_bits"
kw_f64_mul_bits: .asciz "f64_mul_bits"
kw_f64_div_bits: .asciz "f64_div_bits"
kw_f64_sqrt_bits: .asciz "f64_sqrt_bits"
kw_comptime: .asciz "comptime"
kw_struct: .asciz "struct"
kw_ref: .asciz "ref"
kw_const: .asciz "const"
kw_size_of: .asciz "size_of"
kw_align_of: .asciz "align_of"
kw_offset_of: .asciz "offset_of"
kw_layout_i8: .asciz "i8"
kw_layout_u8: .asciz "u8"
kw_layout_i16: .asciz "i16"
kw_layout_u16: .asciz "u16"
kw_layout_i128: .asciz "i128"
kw_layout_u128: .asciz "u128"
kw_layout_f32: .asciz "f32"
kw_layout_f64: .asciz "f64"
kw_layout_f16: .asciz "f16"
kw_layout_bf16: .asciz "bf16"
kw_layout_f128: .asciz "f128"
kw_layout_bool: .asciz "bool"
kw_layout_char: .asciz "char"
kw_layout_isize: .asciz "isize"
kw_layout_usize: .asciz "usize"
kw_layout_f8e4m3fn: .asciz "f8e4m3fn"
kw_layout_f8e5m2: .asciz "f8e5m2"
kw_main: .asciz "main"
kw_ret: .asciz "ret"
kw_assert: .asciz "assert"
kw_assert_equal: .asciz "assert_equal"
kw_panic: .asciz "panic"
kw_var: .asciz "var"
kw_let: .asciz "let"
reserved_words: .asciz "fn", "pub", "ret", "let", "var", "ref", "const", "if", "else", "match", "while", "loop", "break", "continue", "struct", "enum", "type", "trait", "impl", "arena", "unsafe", "secure", "comptime", "inline", "use", "extern", "cast", "test", "for", "in", "async", "await", "actor", "interface", "where", "yield", "defer", "operator", "macro", "f64_add_bits", "f64_sub_bits", "f64_mul_bits", "f64_div_bits", "f64_sqrt_bits", "rotl32", "rotr32", "rotl64", "rotr64", "popcount32", "popcount64", "clz32", "clz64", "ctz32", "ctz64", "bswap32", "bswap64", "mul_hi_u64", ""
kw_if: .asciz "if"
kw_else: .asciz "else"
kw_for: .asciz "for"
kw_in: .asciz "in"
kw_while: .asciz "while"
kw_loop: .asciz "loop"
kw_break: .asciz "break"
kw_continue: .asciz "continue"
kw_argc: .asciz "argc"
kw_true: .asciz "true"
kw_false: .asciz "false"
/* Immutable native type-layout registry. Pointer-size and integer/FP scalar
 * alignments follow Linux x86-64 SysV; do not infer aggregate layouts yet. */
.align 8
primitive_layouts:
 .long kw_layout_i8 - primitive_layouts
 .long 1, 1, 0
 .long kw_layout_u8 - primitive_layouts
 .long 1, 1, 0
 .long kw_layout_i16 - primitive_layouts
 .long 2, 2, 0
 .long kw_layout_u16 - primitive_layouts
 .long 2, 2, 0
 .long kw_i32 - primitive_layouts
 .long 4, 4, 0
 .long kw_u32 - primitive_layouts
 .long 4, 4, 0
 .long kw_i64 - primitive_layouts
 .long 8, 8, 0
 .long kw_u64 - primitive_layouts
 .long 8, 8, 0
 .long kw_layout_i128 - primitive_layouts
 .long 16, 16, 0
 .long kw_layout_u128 - primitive_layouts
 .long 16, 16, 0
 .long kw_layout_f32 - primitive_layouts
 .long 4, 4, 0
 .long kw_layout_f64 - primitive_layouts
 .long 8, 8, 0
 .long kw_layout_f16 - primitive_layouts
 .long 2, 2, 0
 .long kw_layout_bf16 - primitive_layouts
 .long 2, 2, 0
 .long kw_layout_f128 - primitive_layouts
 .long 16, 16, 0
 .long kw_layout_bool - primitive_layouts
 .long 1, 1, 0
 .long kw_layout_char - primitive_layouts
 .long 4, 4, 0
 .long kw_layout_isize - primitive_layouts
 .long 8, 8, 0
 .long kw_layout_usize - primitive_layouts
 .long 8, 8, 0
 .long kw_layout_f8e4m3fn - primitive_layouts
 .long 1, 1, 0
 .long kw_layout_f8e5m2 - primitive_layouts
 .long 1, 1, 0
 .long 0, 0, 0, 0
.section .bss
.align 16
source: .skip 16777217
output: .skip 1048576
typed_mode: .long 0
error_code: .long 0
fnregtypes: .skip 65536
endptr: .quad 0
cursor: .quad 0
last_token_end: .quad 0
error_digits: .skip 24
nfunc: .long 0
scanfun: .long 0
argscan: .long 0
mainidx: .long 0
curfun: .long 0
hiddenargc: .long 0
callsmain: .long 0
nextreg: .long 0
ninsn: .long 0
endinsn: .long 0
program161_mode: .long 0
fnptr: .skip 2048
fnlen: .skip 1024
bodystart: .skip 2048
bodyend: .skip 2048
fnargc: .skip 1024 /* source parameters */
fnabiargc: .skip 1024 /* actual physical scalar argument register slots */
paramstart: .skip 4096 /* 256 functions x 16 source args -> physical offset */
abi_hole_pending: .zero 256 /* R126 reclaimable register-hole per function */
abitypes: .skip 4096 /* 256 functions x 16 physical slots */
fntype: .skip 1024 /* 1=i32, 2=i64, 3=u64, 4=u32 */
fnagg: .skip 256 /* 0=scalar; 1..64=nominal aggregate */
fnimplicit: .skip 256 /* R172: bare fn(...){...} has i32 result, implicit ret 0 */
fnrethi: .skip 256 /* second independently typed ABI result; 0 if scalar */
pair_mode: .long 0 /* require KRHIR062/KRHTYP62 */
curtype: .long 0
paramptr: .skip 32768
paramlen: .skip 16384
paramtype: .skip 4096
paramagg: .skip 4096 /* 0 = scalar, 1..64 = one-field struct type index + 1 */
varptr: .skip 2048
varlen: .skip 1024
vardepth: .skip 1024
varmutable: .skip 256
ref_target: .skip 256 /* 0 none, 1..255 = borrowed vreg + 1 */
aggregate_type: .skip 256 /* 0 none; 1..64 = named struct index + 1 */
aggregate_fields: .skip 16384 /* register[256] * 64 scalar SSA fields */
decl_agg_field_regs: .skip 64
regtype: .skip 256 /* i32=1 i64=2 u64=3 u32=4 */
layout_depth: .long 0
/* R58.11 compile-time-only named aggregate layout table (max 64 types). */
struct_count: .long 0
struct_current: .long 0
struct_field_count: .long 0
struct_ptr: .skip 512
struct_len: .skip 256
struct_size: .skip 512
struct_align: .skip 512
struct_running_size: .quad 0
struct_running_align: .quad 0
struct_field_ptr: .skip 512
struct_field_len: .skip 256
/* R58.12: 64 types, each with up to 64 fields; stable offsets. */
struct_fields_total: .skip 512
struct_field_name_ptr: .skip 32768
struct_field_name_len: .skip 16384
struct_field_offset: .skip 32768
struct_field_scalar_type: .skip 4096 /* native scalar field: 1=i32 2=i64 3=u64 4=u32, 0=layout only */
offset_struct_index: .long 0
/* Compile-time scalar constants (max 64), no runtime data section. */
global_const_count: .long 0
global_const_new_type: .long 0
global_const_ptr: .skip 512
global_const_len: .skip 256
global_const_type: .skip 64
global_const_value: .skip 512
const_depth: .long 0
const_signed_mode: .long 0 /* 0=unsigned layout/comptime, 1=typed i32/i64 */
const_unary_depth: .long 0
decl_ref_source: .long 0 /* only set for `let r := ref scalar` */
decl_agg_type: .long 0 /* local struct constructor or copy */
aggregate_copy_source: .long 0
aggregate_copy_count: .long 0
aggregate_copy_index: .long 0
decl_expected: .long 0
decl_expected_agg: .long 0
literal_infer: .long 0 /* automatic signed-width promotion in inferred locals */
blockreturns: .skip 260
loopdepth: .long 0
nextlooptag: .long 0
loopstarts: .skip 260
loopkind: .zero 65 /* R173 1 = range-for */
looptags: .skip 260
emitop: .byte 0
emitdst: .byte 0
emita: .byte 0
emitb: .byte 0
emitimm: .long 0
blockdepth: .long 0
ifdepth: .long 0
cmp_inclusive: .long 0
exprdepth: .long 0
unarydepth: .long 0
calldepth: .long 0
calltargets: .skip 48
call_aggregate_expected: .long 0
abi_pack_lo: .long 0
abi_pack_hi: .long 0
abi_pack_type: .long 0
abi_pack_mask: .long 0
abi_pack_lo64: .long 0
abi_pack_hi64: .long 0
abi_unpack_source: .long 0
abi_unpack_oldtype: .long 0
abi_unpack_low: .long 0
abi_unpack_high: .long 0
abi_unpack_base: .long 0
abi_unpack_field_type_base: .long 0
abi_ret_source: .long 0
abi_ret_type_base: .long 0
abi_ret_oldtype: .long 0
abi_ret_masked: .long 0
abi_ret_shifted: .long 0
abi_ret_low: .long 0
abi_ret_high: .long 0
abi_call_low: .long 0
abi_call_hi: .long 0
abi_unpack_field_index: .long 0
call_second_value: .skip 4
argphcounts: .skip 48
argcounts: .skip 48
.balign 8
argpositions: .skip 96
argbases: .skip 48
argvalues: .skip 768 /* 12 call depths * 16 physical args * 4 bytes */

.ifdef KRU_R309_CAPACITY
.section .bss
.balign 8
r309_scratch_counts: .skip 16
r309_used: .skip 16
r309_slots: .skip 1024
r309_in_expr: .skip 4
r309_trap_head: .skip 4
r309_reset_end:
r309_initial_stack: .quad 0
r309_source_len: .quad 0
r309_retry: .byte 0
.endif
