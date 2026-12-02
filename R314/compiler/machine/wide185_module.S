/* R185: native multi-function source frontend for the 16-bit Machine backend.
 * No host compiler, no script, no narrow-value translation in the production
 * path. Scan signatures once; compile main as function zero and the remaining
 * functions in declaration order. Functions have up to 16 typed integer args.
 * Temporary module records and type witnesses reuse the existing output
 * buffer, which is free until native ELF emission begins.
 */
.section .text
ws185_compile:
    mov [rip+ws_cur],r12
    lea rax,[r12+r8]
    mov [rip+ws_end],rax
    cmp r8d,3
    jb .no_bom
    cmp byte ptr [r12],0xef
    jne .no_bom
    cmp byte ptr [r12+1],0xbb
    jne fail_bad
    cmp byte ptr [r12+2],0xbf
    jne fail_bad
    lea rax,[r12+3]
    mov [rip+ws_cur],rax
.no_bom:
    call r242_arena_init
    mov dword ptr [rip+ws265_type_count],0
    mov dword ptr [rip+ws271_pair_source_seen],0
    mov dword ptr [rip+ws185_next],1
    mov dword ptr [rip+ws185_main],0
    mov dword ptr [rip+ws185_total],0
    mov dword ptr [rip+ws185_type_size],16
    mov dword ptr [rip+ws_strsize],0
    mov dword ptr [rip+ws228_hir_count],0
    call ws185_scan
    mov dword ptr [rip+ws185_current],0
.parse_function:
    mov eax,[rip+ws185_current]
    cmp eax,[rip+ws185_next]
    jae .serialize
    call ws185_compile_one
    inc dword ptr [rip+ws185_current]
    jmp .parse_function
.serialize:
    call r240_report_source
    call r242_arena_report
    lea rdi,[rip+outbuf+1048576]
    mov rax,0x38375059544d524b
    stosq
    mov eax,[rip+ws185_next]
    stosd
    mov eax,[rip+ws185_total]
    stosd
    /* Materialize KRMAC178 + KRMTYP78 directly into the old input buffer. */
    mov eax,[rip+ws185_next]
    mov edx,[rip+ws185_total]
    lea r10d,[rax*8+16]
    lea eax,[rdx*2+rdx]
    shl eax,2
    add r10d,eax
    jc fail_bad
    add r10d,[rip+ws185_type_size]
    jc fail_bad
    cmp dword ptr [rip+r228_hir],0
    je .L228_hir_size_ready
    mov eax,[rip+ws228_hir_count]
    lea r10d,[r10+rax*2+24]
    mov eax,[rip+ws185_next]
    lea eax,[rax+rax*2]
    add r10d,eax
.L228_hir_size_ready:
    mov eax,[rip+ws_strsize]
    test eax,eax
    jz .no_strings_in_size
    add r10d,eax
    jc fail_bad
    add r10d,12                 /* KRMSTR87 + size */
    jc fail_bad
.no_strings_in_size:
    cmp r10d,MAX_INPUT
    ja r228_capacity
    lea rdi,[rip+inbuf]
    mov rax,0x38373143414d524b
    cmp dword ptr [rip+r228_hir],0
    je .L228_write_module_magic
    mov rax,0x383232524948524b
.L228_write_module_magic:
    stosq
    mov eax,[rip+ws185_next]
    stosd
    mov eax,[rip+ws185_total]
    stosd
    xor ebx,ebx
.directory:
    cmp ebx,[rip+ws185_next]
    jae .records
    lea rsi,[rip+ws185_first]
    mov eax,[rsi+rbx*4]
    stosw
    lea rsi,[rip+ws185_count]
    mov eax,[rsi+rbx*4]
    stosw
    imul edx,ebx,32
    mov rsi,qword ptr [rip+ws185_functions]
    mov eax,[rsi+rdx+16]
    stosd
    inc ebx
    jmp .directory
.records:
    lea rsi,[rip+outbuf]
    mov ecx,[rip+ws185_total]
    lea ecx,[rcx*2+rcx]
    shl ecx,2
    rep movsb
    lea rsi,[rip+outbuf+1048576]
    mov ecx,[rip+ws185_type_size]
    rep movsb
    cmp dword ptr [rip+r228_hir],0
    je .L228_no_explicit_arguments
    mov rax,0x383247524148524b
    stosq
    mov eax,[rip+ws228_hir_count]
    stosd
    lea rsi,[rip+R228_HIR_ARGS]
    lea ecx,[rax+rax]
    rep movsb
    call ws228_hir_write_ownership
.L228_no_explicit_arguments:
    mov eax,[rip+ws_strsize]
    test eax,eax
    jz .no_string_trailer
    mov rax,0x37385254534d524b  /* KRMSTR87 */
    stosq
    mov eax,[rip+ws_strsize]
    stosd
    mov ecx,eax
    lea rsi,[rip+ws_strpool]
    rep movsb
.no_string_trailer:
    lea rax,[rip+inbuf]
    sub rdi,rax
    mov r8d,edi
    ret

/* Lookup a global function by name. rbx=name, ecx=len; eax=ordinal, CF=0.
 * rbx and ecx preserved, no source name is copied or truncated. */
ws185_find:
    /* R260: hash lookup only after lazy index construction. The existing
     * linear path remains for small sources (and before the table exists). */
    cmp qword ptr [rip+ws260_index],0
    jne ws260_find_indexed
    push rcx
    mov r9d,0
.lookup:
    cmp r9d,[rip+ws185_next]
    jae .missing
    test r9d,r9d
    jnz .nonmain
    cmp dword ptr [rip+ws185_main],0
    je .advance
.nonmain:
    imul r10,r9,32
    mov r11,qword ptr [rip+ws185_functions]
    add r11,r10
    cmp ecx,[r11+8]
    jne .advance
    mov rsi,[r11]
    mov rdi,rbx
    push rcx
    repe cmpsb
    pop rcx
    jne .advance
    mov eax,r9d
    pop rcx
    clc
    ret
.advance:
    inc r9d
    jmp .lookup
.missing:
    pop rcx
    stc
    ret

/* Discover signatures first so forward calls and recursion are legal. */
ws185_scan:
.next:
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .complete
    lea rdi,[rip+ws265_kw_pub]
    call ws_word  /* optional source-visibility qualifier */
    lea rdi,[rip+ws265_kw_struct]
    call ws_word
    test eax,eax
    jz .L265_not_struct
    call ws265_scan_struct
    jmp .next
.L265_not_struct:
    lea rdi,[rip+ws_kw_fn]
    call ws_word
    test eax,eax
    jz fail_bad
    call ws_ident
    call ws185_find
    jnc fail_bad           /* duplicate function name */
    mov edi,[rip+ws185_next]
    cmp ecx,4
    jne .helper
    cmp dword ptr [rbx],0x6e69616d
    jne .helper
    cmp dword ptr [rip+ws185_main],0
    jne fail_bad
    mov dword ptr [rip+ws185_main],1
    xor edi,edi
    jmp .slot
.helper:
    cmp edi,KRU_MAX_FUNCTIONS
    jae r238_function_capacity
    inc dword ptr [rip+ws185_next]
.slot:
    call dbg202_capture_name
    mov [rip+ws185_scanning],edi
    imul r10,rdi,32
    mov r11,qword ptr [rip+ws185_functions]
    add r11,r10
    mov [r11],rbx
    mov [r11+8],ecx
    mov dword ptr [r11+12],1
    mov dword ptr [r11+16],0
    mov dword ptr [r11+20],0 /* R215 owned buffer return contract */
    /* R260: index the newly declared signature, after exact duplicate check. */
    call ws260_index_add
    mov dil,'('
    call ws_char
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp byte ptr [rax],')'
    je .params_done
.params:
    /* R266: scalar parameters retain their original ABI. Flat nominal
     * parameters are expanded to independently typed Machine arguments;
     * the source name is bound to one aggregate local in the callee. */
    lea rdi,[rip+ws_kw_own214]
    call ws_word
    mov [rip+ws217_scan_own],eax
    call ws_ident
    mov [rip+ws266_sig_ptr],rbx
    mov [rip+ws266_sig_len],ecx
    mov dil,':'
    call ws_char
    call ws266_scan_param
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp byte ptr [rax],','
    jne .params_done
    inc rax
    mov [rip+ws_cur],rax
    jmp .params
.params_done:
    mov dil,')'
    call ws_char
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp byte ptr [rax],'-'
    jne .ret_default
    lea rcx,[rax+1]
    cmp rcx,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rcx],'>'
    jne fail_bad
    add rax,2
    mov [rip+ws_cur],rax
    /* An owned-return function promises to transfer an owning root, never
     * a view or a borrowed input. Checked by ws215_return_owned below. */
    lea rdi,[rip+ws_kw_own214]
    call ws_word
    mov [rip+ws215_scan_own],eax
    /* R267: a one-scalar-field nominal result uses the established scalar
     * Kru-to-Kru return slot, while preserving its exact nominal identity.
     * Never advertise this as a multi-field or external aggregate ABI. */
    mov rax,[rip+ws_cur]
    mov [rip+ws267_return_cursor],rax
    call ws_ident
    call ws265_find_type
    jc .L267_scalar_return
    cmp dword ptr [rip+ws215_scan_own],0
    jne fail_bad
    cmp dword ptr [rip+ws185_scanning],0
    je fail_bad
    mov edx,eax
    inc edx
    mov ecx,[rip+ws185_scanning]
    lea r10,[rip+ws267_return_kind]
    mov [r10+rcx*4],edx
    imul rax,rax,272 /* WS265_TYPE_SIZE; defined in later include */
    lea r10,[rip+ws265_types]
    add r10,rax
    cmp dword ptr [r10+12],1
    je .L271_count_ok
    cmp dword ptr [r10+12],2
    jne fail_bad
    mov dword ptr [rip+ws271_pair_source_seen],1
.L271_count_ok:
    mov eax,[r10+28]
    /* The strict native return verifier currently supports scalar
     * i32/i64/u64/u32/f64 slots, not the narrow integer scalar ABIs.
     * Reject nominal narrow return types at source scanning instead of
     * generating an IR32 packet the backend must later reject. */
    cmp eax,4
    jbe .L267_return_type_ready
    cmp eax,10
    jne fail_bad
    jmp .L267_return_type_ready
.L267_scalar_return:
    mov rax,[rip+ws267_return_cursor]
    mov [rip+ws_cur],rax
    call ws_type
.L267_return_type_ready:
    cmp dword ptr [rip+ws215_scan_own],0
    je .L215_scan_ret_type
    cmp eax,9
    jne fail_bad
    cmp dword ptr [rip+ws185_scanning],0
    je fail_bad /* main must return an integer process status */
.L215_scan_ret_type:
    mov edi,[rip+ws185_scanning]
    imul edi,edi,32
    mov r11,qword ptr [rip+ws185_functions]
    mov [r11+rdi+12],eax
    mov ecx,[rip+ws215_scan_own]
    mov [r11+rdi+20],ecx
    mov dword ptr [rip+ws215_scan_own],0
.ret_default:
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],'{'
    jne fail_bad
    mov ecx,[rip+ws185_scanning]
    imul ecx,ecx,32
    mov rdx,qword ptr [rip+ws185_functions]
    mov [rdx+rcx+24],rax
    /* Skip a balanced body. ws_skip skips both comment styles, including
     * nested comments, so braces appearing in comments do not count. */
    mov r9d,0
.skip_body:
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    mov dl,[rax]
    cmp dl,'"'
    je .skip_literal
    cmp dl,'{'
    jne .close_check
    inc r9d
    cmp r9d,64
    ja fail_bad
.close_check:
    cmp dl,'}'
    jne .advance_body
    dec r9d
    js fail_bad
    jmp .advance_body
/* Lexical string body: consume escaped next byte literally; do not
 * treat braces, comment delimiters, or quotes inside literals as code. */
.skip_literal:
    inc rax
.skip_literal_loop:
    cmp rax,[rip+ws_end]
    jae fail_bad
    mov dl,[rax]
    cmp dl,10
    je fail_bad
    cmp dl,'\\'
    je .skip_literal_escape
    cmp dl,'"'
    je .skip_literal_done
    inc rax
    jmp .skip_literal_loop
.skip_literal_escape:
    add rax,2
    cmp rax,[rip+ws_end]
    jae fail_bad
    jmp .skip_literal_loop
.skip_literal_done:
    inc rax
    mov [rip+ws_cur],rax
    jmp .skip_body
.advance_body:
    inc rax
    mov [rip+ws_cur],rax
    test r9d,r9d
    jnz .skip_body
    jmp .next
.complete:
    cmp dword ptr [rip+ws185_main],1
    jne fail_bad
    mov rax,qword ptr [rip+ws185_functions]
    cmp dword ptr [rax+16],0 /* main has no arguments */
    jne fail_bad
    ret

ws185_compile_one:
    /* Each function gets a fresh generation of the demand-created local map. */
    mov dword ptr [rip+ws260_local_enabled],0
    mov dword ptr [rip+ws_nrec],0
    mov dword ptr [rip+ws_nreg],0
    mov dword ptr [rip+ws_nlocal],0
    mov dword ptr [rip+ws_has_ret],0
    mov dword ptr [rip+ws_block_depth],0
    mov dword ptr [rip+ws_expr_depth],0
    mov dword ptr [rip+ws_if_depth],0
    mov dword ptr [rip+ws_loop_depth],0
    mov dword ptr [rip+ws_nbreak],0
    mov dword ptr [rip+ws_ncontinue],0
    mov dword ptr [rip+ws_defer_count214],0
    mov dword ptr [rip+ws_defer_mode214],0
    mov dword ptr [rip+ws_own214],0
    mov dword ptr [rip+ws215_skip_defer],-1
    mov dword ptr [rip+ws215_top_last_return],0
    mov edi,[rip+ws185_current]
    imul edi,edi,32
    mov r10,qword ptr [rip+ws185_functions]
    mov eax,[r10+rdi+12]
    mov [rip+ws_ret_tag],eax
    mov [rip+ws_expect],eax
    mov eax,[rip+ws185_current]
    lea r10,[rip+ws267_return_kind]
    mov eax,[r10+rax*4]
    mov [rip+ws267_return_active],eax
    mov r10,qword ptr [rip+ws185_functions] /* restore function metadata base */
    mov eax,[r10+rdi+20]
    mov [rip+ws215_owned_ret],eax
    mov rax,[r10+rdi+24]
    mov [rip+ws_cur],rax
    mov dword ptr [rip+ws185_argpos],0
.formals:
    mov eax,[rip+ws185_current]
    imul eax,eax,32
    mov r10,qword ptr [rip+ws185_functions]
    mov ecx,[r10+rax+16]
    mov eax,[rip+ws185_argpos]
    cmp eax,ecx
    jae .body
    mov ecx,[rip+ws185_current]
    shl ecx,4
    add ecx,eax
    lea r10,[rip+ws266_arg_kind]
    mov edx,[r10+rcx*4]
    test edx,edx
    jz .L266_scalar_formal
    cmp edx,-1
    je fail_bad
    call ws266_bind_formal
    jmp .formals
.L266_scalar_formal:
    mov ecx,[rip+ws185_current]
    imul ecx,ecx,256
    shl eax,4
    add ecx,eax
    mov r10,qword ptr [rip+ws185_args]
    add r10,rcx
    mov eax,[r10+12]
    push rax
    mov edi,eax
    call ws_newreg
    mov edx,eax
    pop rdi
    mov eax,[rip+ws185_current]
    imul eax,eax,256
    mov ecx,[rip+ws185_argpos]
    shl ecx,4
    add eax,ecx
    mov r10,qword ptr [rip+ws185_args]
    add r10,rax
    mov rbx,[r10]
    mov ecx,[r10+8]
    xor r8d,r8d
    call ws_local
    inc dword ptr [rip+ws185_argpos]
    jmp .formals
.body:
    call ws_block
    /* R216: check all reachable CFG paths, not the old syntactic rule that
     * only permitted a final top-level `ret moveown(...)`. Conditional and
     * loop paths which provably return a valid owner are also accepted. */
    cmp dword ptr [rip+ws215_owned_ret],0
    je .L215_regular_end
    call ws216_verify_owned_returns
    jmp .compiled
.L215_regular_end:
    mov ecx,[rip+ws_nrec]
    test ecx,ecx
    jz .implicit
    dec ecx
    lea rax,[rcx*2+rcx]
    shl rax,2
    mov rdx,qword ptr [rip+ws_records]
    cmp byte ptr [rdx+rax],6
    je .compiled
    cmp byte ptr [rdx+rax],110
    je .compiled
.implicit:
    cmp dword ptr [rip+ws267_return_active],0
    jne fail_bad /* no implicit synthetic nominal return */
    cmp dword ptr [rip+ws215_owned_ret],0
    jne fail_bad /* no implicit null owner return */
    mov edi,[rip+ws_ret_tag]
    xor esi,esi
    call ws_const
    mov esi,eax
    call ws_ret
.compiled:
    /* Record the byte-exact directory; each function has its own IDs. */
    mov ecx,[rip+ws185_current]
    lea r10,[rip+ws185_first]
    mov eax,[rip+ws185_total]
    mov [r10+rcx*4],eax
    lea r10,[rip+ws185_count]
    mov edx,[rip+ws_nrec]
    mov [r10+rcx*4],edx
    add edx,eax
    cmp edx,65535
    ja fail_bad
    mov [rip+ws185_total],edx
    call dbg202_commit_lines
    /* Copy the records, then rebase source CFG branches to module indices. */
    imul eax,eax,12
    lea rdi,[rip+outbuf]
    add rdi,rax
    mov rsi,qword ptr [rip+ws_records]
    mov ecx,[rip+ws_nrec]
    imul ecx,ecx,12
    rep movsb
    xor r9d,r9d
.rebase:
    cmp r9d,[rip+ws_nrec]
    jae .types
    mov eax,[rip+ws185_current]
    lea rsi,[rip+ws185_first]
    mov eax,[rsi+rax*4]
    add eax,r9d
    imul eax,eax,12
    lea rsi,[rip+outbuf]
    add rsi,rax
    cmp byte ptr [rsi],7
    je .rebase_one
    cmp byte ptr [rsi],8
    jne .next_rec
.rebase_one:
    mov eax,[rip+ws185_current]
    lea r10,[rip+ws185_first]
    mov eax,[r10+rax*4]
    add dword ptr [rsi+7],eax
.next_rec:
    inc r9d
    jmp .rebase
.types:
    lea rdi,[rip+outbuf+1048576]
    mov eax,[rip+ws185_type_size]
    add rdi,rax
    mov eax,[rip+ws_ret_tag]
    stosb
    xor r9d,r9d
.typ_arg:
    cmp r9d,16
    jae .typ_regs
    mov eax,[rip+ws185_current]
    imul eax,eax,256
    mov ecx,r9d
    shl ecx,4
    add eax,ecx
    mov rsi,qword ptr [rip+ws185_args]
    mov eax,[rsi+rax+12]
    /* Unused parameters must have a zero witness. */
    mov ecx,[rip+ws185_current]
    imul ecx,ecx,32
    mov rsi,qword ptr [rip+ws185_functions]
    cmp r9d,[rsi+rcx+16]
    jb .tag_write
    xor eax,eax
.tag_write:
    stosb
    inc r9d
    jmp .typ_arg
.typ_regs:
    mov eax,[rip+ws_nreg]
    stosw
    mov ecx,eax
    lea rsi,[rip+ws_tags]
    rep movsb
    xor eax,eax
    stosb
    lea rax,[rip+outbuf+1048576]
    sub rdi,rax
    cmp dword ptr [rip+r228_hir],0
    je .L228_legacy_types_limit
    cmp rdi,MAX_INPUT-1048576-131072
    ja r228_capacity
.L228_legacy_types_limit:
    cmp rdi,MAX_INPUT-1048576
    ja fail_bad
    mov [rip+ws185_type_size],edi
    ret

/* Parse a direct call with 0..16 arguments. Evaluation is completed before
 * an uninterrupted packet of MOVs, satisfying native call ABI validation.
 * Stack-frame storage is recursive, so nested calls cannot clobber arguments.
 * Input eax=callee ordinal; output eax=new typed wide result ID. */
ws185_call_expr:
    push rbp
    mov rbp,rsp
    sub rsp,192
    /* A deferred user-call is recorded rather than executed now. Clear the
     * global mode while parsing args so nested calls execute normally. */
    mov ecx,[rip+ws_defer_mode214]
    mov [rbp-184],ecx
    mov dword ptr [rip+ws_defer_mode214],0
    /* A nominal-return CALL is only legal when consumed by the dedicated
     * aggregate initializer. Clear permission while parsing arguments so a
     * nested nominal call cannot masquerade as a scalar expression. */
    mov ecx,[rip+ws267_allow_call]
    mov [rbp-188],ecx
    mov dword ptr [rip+ws267_allow_call],0
    mov [rbp-8],eax
    mov dword ptr [rbp-16],0
    mov eax,[rip+ws_expect]
    mov [rbp-24],eax
    mov dil,'('
    call ws_char
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp byte ptr [rax],')'
    je .args_done
.arg:
    mov ecx,[rbp-16]
    cmp ecx,16
    jae fail_bad
    mov edx,[rbp-8]
    shl edx,4
    add edx,ecx
    lea r10,[rip+ws266_arg_kind]
    mov eax,[r10+rdx*4]
    test eax,eax
    jz .L266_scalar_call_argument
    cmp eax,-1
    je fail_bad
    mov edi,[rbp-8]
    lea rdx,[rbp-160]
    call ws266_collect_struct_arg
    add dword ptr [rbp-16],eax
    jmp .L266_call_arg_finished
.L266_scalar_call_argument:
    mov edx,[rbp-8]
    imul edx,edx,32
    mov r10,qword ptr [rip+ws185_functions]
    cmp ecx,[r10+rdx+16]
    jae fail_bad
    mov eax,[rbp-8]
    imul eax,eax,256
    shl ecx,4
    add eax,ecx
    mov r10,qword ptr [rip+ws185_args]
    mov eax,[r10+rax+12]
    mov [rip+ws_expect],eax
    /* An owned parameter must receive an explicit local-owner transfer.
     * Ordinary borrowed parameters still evaluate normal expressions. */
    mov edx,[rbp-8]
    shl edx,4
    add edx,[rbp-16]
    lea r10,[rip+ws217_argown]
    cmp byte ptr [r10+rdx],0
    je .L217_borrowed_arg
    lea rdi,[rip+ws_kw_moveown215]
    call ws_word
    test eax,eax
    jz fail_bad
    call ws216_move_initializer
    jmp .L217_arg_parsed
.L217_borrowed_arg:
    call ws_expr
.L217_arg_parsed:
    mov ecx,[rbp-16]
    mov [rbp+rcx*8-160],eax
    mov edx,[rbp-8]
    imul edx,edx,256
    mov ecx,[rbp-16]
    shl ecx,4
    add edx,ecx
    mov r10,qword ptr [rip+ws185_args]
    mov eax,[r10+rdx+12]
    cmp eax,[rip+ws_lasttype]
    jne fail_bad
    inc dword ptr [rbp-16]
.L266_call_arg_finished:
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp byte ptr [rax],','
    jne .args_done
    inc rax
    mov [rip+ws_cur],rax
    jmp .arg
.args_done:
    mov dil,')'
    call ws_char
    mov eax,[rbp-8]
    imul eax,eax,32
    mov r10,qword ptr [rip+ws185_functions]
    mov edx,[r10+rax+16]
    cmp edx,[rbp-16]
    jne fail_bad
    /* Stage all arguments in consecutive typed IDs immediately before CALL. */
    mov dword ptr [rbp-168],0
    mov dword ptr [rbp-172],0
    cmp dword ptr [rip+r228_hir],0
    je .stage
    cmp dword ptr [rbp-184],0
    jne .stage                    /* defer still captures at declaration */
    mov ecx,[rbp-16]
    lea rsi,[rbp-160]
    call ws228_hir_append
    mov [rbp-168],eax
    jmp .emit_call
.stage:
    mov ecx,[rbp-172]
    cmp ecx,[rbp-16]
    jae .emit_call
    mov eax,[rbp-8]
    imul eax,eax,256
    shl ecx,4
    add eax,ecx
    mov r10,qword ptr [rip+ws185_args]
    mov edi,[r10+rax+12]
    call ws_newreg
    cmp dword ptr [rbp-172],0
    jne .not_first
    mov [rbp-168],eax
.not_first:
    mov esi,eax
    mov ecx,[rbp-172]
    mov edx,[rbp+rcx*8-160]
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    inc dword ptr [rbp-172]
    jmp .stage
.emit_call:
    mov eax,[rbp-8]
    lea r10,[rip+ws267_return_kind]
    cmp dword ptr [r10+rax*4],0
    je .L267_call_result_allowed
    inc eax
    cmp [rbp-188],eax
    jne fail_bad
    /* Nominal return calls cannot be deferred. The result has an exact
     * aggregate identity, not a scalar effect-only deferred signature. */
    cmp dword ptr [rbp-184],0
    jne fail_bad
.L267_call_result_allowed:
    cmp dword ptr [rbp-184],0
    jne .L214_defer_call
    mov eax,[rbp-8]
    imul eax,eax,32
    mov r10,qword ptr [rip+ws185_functions]
    mov edi,[r10+rax+12]
    mov [rip+ws_lasttype],edi
    call ws_newreg
    mov [rbp-176],eax
    mov esi,eax
    mov edi,5
    mov edx,[rbp-8]
    mov ecx,[rbp-168]
    mov r8d,[rbp-16]
    call ws_emit
    /* R271: pair-result internal calling contract. CAPTURE_PAIR is emitted
     * directly after CALL, with its second typed output slot. */
    mov eax,[rbp-8]
    lea r10,[rip+ws267_return_kind]
    mov ecx,[r10+rax*4]
    test ecx,ecx
    jz .L271_no_pair_capture
    dec ecx
    imul ecx,ecx,272
    lea r10,[rip+ws265_types]
    add r10,rcx
    cmp dword ptr [r10+12],2
    jne .L271_no_pair_capture
    mov edi,[r10+44]  /* type of second declared field */
    call ws_newreg
    mov [rip+ws271_call_second],eax
    mov esi,eax
    mov edi,111
    xor edx,edx
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
.L271_no_pair_capture:
    mov eax,[rbp-24]
    mov [rip+ws_expect],eax
    mov eax,[rbp-176]
    leave
    ret
.L214_defer_call:
    /* Stage and snapshot all user arguments NOW. A deferred CALL itself is
     * inserted later on every lexical exit, preserving SysV GPR/XMM order. */
    mov ecx,[rip+ws_defer_count214]
    cmp ecx,4096
    jae fail_bad
    mov eax,[rbp-8]
    inc eax
    lea rdx,[rip+ws_defer_kind214]
    mov [rdx+rcx*4],eax
    mov eax,[rbp-168]
    lea rdx,[rip+ws_defer_regs214]
    mov [rdx+rcx*4],eax
    mov eax,[rbp-16]
    lea rdx,[rip+ws_defer_argc214]
    mov [rdx+rcx*4],eax
    inc dword ptr [rip+ws_defer_count214]
    mov eax,[rbp-24]
    mov [rip+ws_expect],eax
    xor eax,eax
    leave
    ret

.section .bss
.p2align 4
ws185_next:         .skip 4
ws185_main:         .skip 4
ws185_current:      .skip 4
ws185_scanning:     .skip 4
ws185_total:        .skip 4
ws185_type_size:    .skip 4
ws185_argpos:       .skip 4
ws185_functions: .skip 8
ws185_args: .skip 8
ws185_first: .skip KRU_MAX_FUNCTIONS*4
ws185_count: .skip KRU_MAX_FUNCTIONS*4
/* Fail clearly rather than report a misleading syntax error or overrun metadata.
 * Both the source scanner and the Machine decoder use this path.
 */
.section .text
r238_function_capacity:
    lea rsi,[rip+r238_msg_capacity]
    mov edx,r238_msg_capacity_end-r238_msg_capacity
    call ws_diag_write192
    mov eax,KRU_MAX_FUNCTIONS
    call ws_diag_decimal192
    lea rsi,[rip+r238_msg_capacity_suffix]
    mov edx,r238_msg_capacity_suffix_end-r238_msg_capacity_suffix
    call ws_diag_write192
    lea rsi,[rip+ws_diag_newline192]
    mov edx,1
    call ws_diag_write192
    mov edi,2
    mov eax,60
    syscall
    ud2
.section .rodata
r238_msg_capacity: .ascii "kru-wide180: function capacity exceeded (configured maximum: "
r238_msg_capacity_end:


r238_msg_capacity_suffix: .ascii ")"
r238_msg_capacity_suffix_end:
