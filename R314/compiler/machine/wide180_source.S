/* R180 native source-to-wide-Machine frontend.
 * Deliberately strict scalar subset, all assembly, no C/Python/LLVM in build.
 * Source is parsed before existing input buffer is overwritten.
 * Uses the same KRMAC178 16-bit value IDs as the native R179 code emitter.
 */
.section .text
ws180_compile:
    jmp ws185_compile

/* R183 skip ASCII whitespace, line comments, and nested block comments.
 * The depth gate and EOF check reject unterminated or hostile comment nests.
 * Preserve r8 so callers can hold pending branch/immediate operands. */
ws_skip:
    push r8
    mov rax,[rip+ws_cur]
.Lws_skip_again:
    cmp rax,[rip+ws_end]
    jae .Lws_skip_done
    mov dl,[rax]
    cmp dl,' '
    je .Lws_skip_space
    cmp dl,9
    je .Lws_skip_space
    cmp dl,10
    je .Lws_skip_space
    cmp dl,13
    je .Lws_skip_space
    cmp dl,'/'
    jne .Lws_skip_done
    lea rcx,[rax+1]
    cmp rcx,[rip+ws_end]
    jae .Lws_skip_done
    cmp byte ptr [rcx],'/'
    je .Lws_skip_line
    cmp byte ptr [rcx],'*'
    je .Lws_skip_block
    jmp .Lws_skip_done
.Lws_skip_line:
    add rax,2
.Lws_skip_line_loop:
    cmp rax,[rip+ws_end]
    jae .Lws_skip_done
    cmp byte ptr [rax],10
    je .Lws_skip_space
    inc rax
    jmp .Lws_skip_line_loop
.Lws_skip_block:
    add rax,2
    mov r8d,1
.Lws_skip_block_loop:
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],'/'
    je .Lws_skip_block_open
    cmp byte ptr [rax],'*'
    je .Lws_skip_block_close
.Lws_skip_block_advance:
    inc rax
    jmp .Lws_skip_block_loop
.Lws_skip_block_open:
    lea rcx,[rax+1]
    cmp rcx,[rip+ws_end]
    jae .Lws_skip_block_advance
    cmp byte ptr [rcx],'*'
    jne .Lws_skip_block_advance
    inc r8d
    cmp r8d,64
    ja fail_bad
    add rax,2
    jmp .Lws_skip_block_loop
.Lws_skip_block_close:
    lea rcx,[rax+1]
    cmp rcx,[rip+ws_end]
    jae .Lws_skip_block_advance
    cmp byte ptr [rcx],'/'
    jne .Lws_skip_block_advance
    add rax,2
    dec r8d
    jnz .Lws_skip_block_loop
    jmp .Lws_skip_again
.Lws_skip_space:
    inc rax
    jmp .Lws_skip_again
.Lws_skip_done:
.ifdef KRU_R314_ARRAYS
    mov r8,[rip+ws_cur]
    cmp rax,r8
    je .L314_gap_ready
    mov [rip+ws314_gap_begin],r8
    mov [rip+ws314_gap_end],rax
.L314_gap_ready:
.endif
    mov [rip+ws_cur],rax
    pop r8
    ret

/* ws_char expects dil at the cursor. */
ws_char:
    push rdi
    call ws_skip
    pop rdi
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],dil
.ifdef KRU_R314_ARRAYS
    je .L314_consume_char
    cmp dil,';'
    jne fail_bad
    call ws314_newline_before
    jnc fail_bad
    ret
.L314_consume_char:
.else
    jne fail_bad
.endif
    inc rax
    mov [rip+ws_cur],rax
    ret

/* ws_ident returns original source pointer rbx and byte count ecx. */
ws_ident:
    call ws_skip
    mov rbx,[rip+ws_cur]
    mov rax,rbx
    cmp rax,[rip+ws_end]
    jae fail_bad
    movzx edx,byte ptr [rax]
    call ws_alpha
    test eax,eax
    jz fail_bad
    mov r15,rbx
.Lws_ident_next:
    cmp r15,[rip+ws_end]
    jae .Lws_ident_done
    movzx edx,byte ptr [r15]
    call ws_alnum
    test eax,eax
    jz .Lws_ident_done
    inc r15
    jmp .Lws_ident_next
.Lws_ident_done:
    mov rcx,r15
    sub rcx,rbx
    cmp ecx,127
    ja fail_bad
    mov [rip+ws_cur],r15
    ret
ws_alpha:
    xor eax,eax
    cmp edx,'_'
    je .yes
    cmp edx,'a'
    jb .upper
    cmp edx,'z'
    jbe .yes
.upper:
    cmp edx,'A'
    jb .no
    cmp edx,'Z'
    ja .no
.yes:
    mov eax,1
.no:
    ret
ws_alnum:
    call ws_alpha
    test eax,eax
    jnz .done
    cmp edx,'0'
    jb .done
    cmp edx,'9'
    ja .done
    mov eax,1
.done:
    ret

/* Fixed keyword match; no identifier-prefix collisions. */
ws_word:
    push rdi
    call ws_skip
    pop rdi
    mov rax,[rip+ws_cur]
    mov rcx,rax
.Lws_word_cmp:
    mov dl,[rdi]
    test dl,dl
    jz .Lws_word_boundary
    cmp rcx,[rip+ws_end]
    jae .Lws_word_no
    cmp byte ptr [rcx],dl
    jne .Lws_word_no
    inc rcx
    inc rdi
    jmp .Lws_word_cmp
.Lws_word_boundary:
    cmp rcx,[rip+ws_end]
    jae .Lws_word_yes
    movzx edx,byte ptr [rcx]
    call ws_alnum
    test eax,eax
    jnz .Lws_word_no
.Lws_word_yes:
    mov [rip+ws_cur],rcx
    mov eax,1
    ret
.Lws_word_no:
    xor eax,eax
    ret

ws_type:
    call ws_ident
    cmp ecx,6
    je .buffer189
    cmp ecx,3
    je .maybe_float189
    cmp ecx,2
    je .narrow8
    cmp ecx,4
    je .aliasbool
    cmp ecx,5
    je .alias64
    cmp ecx,3
    jne fail_bad
.original3_189:
    mov ecx,[rbx]
    and ecx,0xffffff
    cmp ecx,0x323369 /* i32 */
    je .i32
    cmp ecx,0x343669 /* i64 */
    je .i64
    cmp ecx,0x323375 /* u32 */
    je .u32
    cmp ecx,0x343675 /* u64 */
    je .u64
    cmp ecx,0x363169 /* i16 */
    je .ws_type_i16
    cmp ecx,0x363175 /* u16 */
    je .ws_type_u16
    jmp fail_bad
.narrow8:
    cmp word ptr [rbx],0x3869 /* i8 */
    je .ws_type_i8
    cmp word ptr [rbx],0x3875 /* u8 */
    je .ws_type_u8
    jmp fail_bad
/* bool uses the stable i32 register/ABI representation in R187.
 * Source truth literals canonicalize to 0 or 1; nonzero i32 is truthy. */
.aliasbool:
    cmp dword ptr [rbx],0x6c6f6f62  /* bool */
    je .i32
    jmp fail_bad
.buffer189:
    cmp dword ptr [rbx],0x66667562 /* buff */
    jne fail_bad
    cmp word ptr [rbx+4],0x7265 /* er */
    jne fail_bad
    mov eax,9
    ret
.maybe_float189:
    cmp byte ptr [rbx],'f'
    jne .regular3_189
    cmp word ptr [rbx+1],0x3436  /* 64 */
    jne .regular3_189
.float189:
    mov eax,10
    ret
.regular3_189:
    mov ecx,3
    jmp .original3_189
.alias64:
    cmp byte ptr [rbx+4],'e'
    jne fail_bad
    cmp dword ptr [rbx],0x7a697369  /* isize */
    je .i64
    cmp dword ptr [rbx],0x7a697375  /* usize */
    je .u64
    jmp fail_bad
.i32: mov eax,1; ret
.i64: mov eax,2; ret
.u64: mov eax,3; ret
.u32: mov eax,4; ret
.ws_type_u8:  mov eax,5; ret
.ws_type_u16: mov eax,6; ret
.ws_type_i8:  mov eax,7; ret
.ws_type_i16: mov eax,8; ret

/* New source identity directly names a 16-bit wide virtual register. */
ws_newreg:
    mov eax,[rip+ws_nreg]
    cmp eax,65535
    jae fail_bad
    inc dword ptr [rip+ws_nreg]
    lea rdx,[rip+ws_tags]
    mov [rdx+rax],dil
    ret

/* Native record: edi=op, esi=dst, edx=a, ecx=b, r8d=imm. Returns index. */
ws_emit:
    push rax
    mov eax,[rip+ws_nrec]
    cmp eax,32767
    jae r242_record_capacity
    lea r11,[rax*2+rax]
    shl r11,2
    lea r10,[r11+12]
    cmp r10d,dword ptr [rip+r242_record_committed]
    jbe .L242_record_access
    /* `ws_emit` is called with live operands in caller-saved registers.
     * Preserve them across mprotect, including syscall-clobbered RCX/R11. */
    push rdi
    push rsi
    push rdx
    push rcx
    push r8
    push r9
    push r11
    mov rdi,r10
    call r242_record_ensure
    pop r11
    pop r9
    pop r8
    pop rcx
    pop rdx
    pop rsi
    pop rdi
.L242_record_access:
    mov r10,qword ptr [rip+ws_records]
    add r10,r11
    mov [r10],dil
    mov [r10+1],si
    mov [r10+3],dx
    mov [r10+5],cx
    mov [r10+7],r8d
    mov byte ptr [r10+11],0
    cmp dword ptr [rip+r228_hir],0
    je .L228_emit_depth_ready
    mov al,byte ptr [rip+ws_block_depth]
    mov [r10+11],al
    mov eax,[rip+ws_nrec]
.L228_emit_depth_ready:
    inc dword ptr [rip+ws_nrec]
    mov ecx,eax
    push rcx
    call dbg202_capture_line
    pop rcx
    pop rax
    mov eax,ecx
    ret

ws_const:
    /* edi = target type; esi = signed-32 literal. */
    push rsi
    call ws_newreg
    pop r8
    push rax
    mov esi,eax
    mov edi,1
    xor edx,edx
    xor ecx,ecx
    call ws_emit
    pop rax
    ret
ws_bin:
    /* edi op, esi left, edx right, ecx type. */
    push rdi
    push rsi
    push rdx
    mov edi,ecx
    call ws_newreg
    pop rdx
    pop rcx
    pop rdi
    push rax
    mov esi,eax
    mov r8d,0
    /* rcx is now left; correct operand ordering. */
    xchg edx,ecx
    call ws_emit
    pop rax
    ret
ws_ret:
    /* esi = returned register; emit RET as last instruction. */
    mov edi,6
    xor edx,edx
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov dword ptr [rip+ws_has_ret],1
    ret
ws_patch:
    /* esi = instruction index, edi = branch record target. */
    cmp esi,[rip+ws_nrec]
    jae fail_bad
    cmp edi,[rip+ws_nrec]
    ja fail_bad
    lea rax,[rsi*2+rsi]
    shl rax,2
    mov rdx,qword ptr [rip+ws_records]
    mov [rdx+rax+7],edi
    ret

/* Source locals: ptr,len,reg,tag,mutable = 24B. */
ws_lookup:
    /* rbx name ptr, ecx length; eax=index, CF=0 found / CF=1 absent */
    cmp dword ptr [rip+ws260_local_enabled],0
    jne ws260_local_lookup
    mov r9d,[rip+ws_nlocal]
.Lws_lookup_loop:
    test r9d,r9d
    jz .Lws_lookup_miss
    dec r9d
    imul rax,r9,24
    lea r10,[rip+ws_locals]
    add r10,rax
    cmp ecx,[r10+8]
    jne .Lws_lookup_loop
    mov rsi,[r10]
    mov rdi,rbx
    push rcx
    repe cmpsb
    pop rcx
    jne .Lws_lookup_loop
    /* R216: moved-from owners retain their names as tombstones. This
     * prevents both accidental later reads and an older shadowed binding
     * from silently becoming visible after a move. */
    cmp dword ptr [r10+16],0
    jne .L216_lookup_live
    cmp dword ptr [rip+ws216_allow_shadow],0
    je fail_bad
.L216_lookup_live:
    mov eax,r9d
    clc
    ret
.Lws_lookup_miss:
    stc
    ret
ws_local:
    /* rbx ptr, ecx len, edx reg, edi tag, r8d mutable */
    push rdx
    push rdi
    push r8
    push rcx
    mov dword ptr [rip+ws216_allow_shadow],1
    call ws_lookup
    mov dword ptr [rip+ws216_allow_shadow],0
    jc .Lws_local_new
    mov ecx,[rip+ws_block_depth]
    test ecx,ecx
    jz fail_bad
    dec ecx
    lea r10,[rip+ws_scope_start]
    cmp eax,[r10+rcx*4]
    jae fail_bad
.Lws_local_new:
    pop rcx
    mov eax,[rip+ws_nlocal]
    cmp eax,KRU_MAX_LOCALS
    jae r239_locals_capacity
    lea r10,[rip+ws215_owner_index]
    mov word ptr [r10+rax*2],0 /* packed owned-local -> defer index */
    imul rax,rax,24
    lea r10,[rip+ws_locals]
    add r10,rax
    mov [r10],rbx
    mov [r10+8],ecx
    pop r8
    pop rdi
    pop rdx
    mov [r10+12],edx
    mov [r10+16],edi
    mov [r10+20],r8d
    mov eax,[rip+ws_nlocal]
    lea r11,[rip+ws265_instance_type]
    mov dword ptr [r11+rax*4],0
    inc dword ptr [rip+ws_nlocal]
    call ws260_local_add
    ret

/* R186: exact unsigned-64 decimal scanner; type bounds are enforced
 * before emission. The wide IR CONST is a signed 32-bit immediate, so
 * large i64/u64 literals are assembled from 16-bit digits with typed
 * shifts and ORs, without requiring new IR opcodes or host helpers. */
ws_number:
    mov r10,[rip+ws_cur]
    xor r11d,r11d
.Lws_number_digit:
    cmp r10,[rip+ws_end]
    jae .Lws_number_finish
    movzx ecx,byte ptr [r10]
    sub ecx,'0'
    cmp ecx,9
    ja .Lws_number_finish
    mov rax,r11
    mov edx,10
    mul rdx
    test rdx,rdx
    jnz fail_bad
    add rax,rcx
    jc fail_bad
    mov r11,rax
    inc r10
    jmp .Lws_number_digit
.Lws_number_finish:
    mov [rip+ws_cur],r10
    mov [rip+ws_number_value],r11
    mov eax,[rip+ws_expect]
    cmp eax,1
    je .Lws_number_i32
    cmp eax,4
    je .Lws_number_u32
    cmp eax,2
    je .Lws_number_i64
    cmp eax,3
    je .Lws_number_lower
    cmp eax,5
    je .Lws_number_u8
    cmp eax,6
    je .Lws_number_u16
    cmp eax,7
    je .Lws_number_i8
    cmp eax,8
    je .Lws_number_i16
    jmp fail_bad
.Lws_number_u8:
    cmp r11,255
    ja fail_bad
    jmp .Lws_number_direct
.Lws_number_u16:
    cmp r11,65535
    ja fail_bad
    jmp .Lws_number_direct
.Lws_number_i8:
    mov eax,127
    add eax,[rip+ws_neg_context]
    cmp r11,rax
    ja fail_bad
    jmp .Lws_number_direct
.Lws_number_i16:
    mov eax,32767
    add eax,[rip+ws_neg_context]
    cmp r11,rax
    ja fail_bad
    jmp .Lws_number_direct
.Lws_number_i32:
    mov rax,2147483647
    cmp dword ptr [rip+ws_neg_context],0
    je .Lws_number_check32
    inc rax          /* direct unary minus permits INT32_MIN */
.Lws_number_check32:
    cmp r11,rax
    ja fail_bad
    jmp .Lws_number_lower
.Lws_number_u32:
    mov rax,4294967295
    cmp r11,rax
    ja fail_bad
    jmp .Lws_number_direct
.Lws_number_i64:
    mov rax,0x7fffffffffffffff
    cmp dword ptr [rip+ws_neg_context],0
    je .Lws_number_signed_check
    inc rax          /* only direct unary-minus may parse INT64_MAX+1 */
.Lws_number_signed_check:
    cmp r11,rax
    ja fail_bad
.Lws_number_lower:
    cmp r11,2147483647
    jbe .Lws_number_direct
    cmp dword ptr [rip+ws_expect],1
    je .Lws_number_direct  /* INT32_MIN source magnitude */
    jmp .Lws_number_big
.Lws_number_direct:
    mov esi,r11d
    mov edi,[rip+ws_expect]
    call ws_const
    mov edx,[rip+ws_expect]
    mov [rip+ws_lasttype],edx
    ret
.Lws_number_big:
    mov eax,[rip+ws_expect]
    cmp eax,2
    je .Lws_number_wide
    cmp eax,3
    jne fail_bad
.Lws_number_wide:
    /* Start with the highest nonzero 16-bit digit. */
    mov dword ptr [rip+ws_number_limb],3
.Lws_number_find_top:
    mov eax,[rip+ws_number_limb]
    mov ecx,eax
    shl ecx,4
    mov r11,[rip+ws_number_value]
    shr r11,cl
    and r11d,65535
    test r11d,r11d
    jnz .Lws_number_top
    dec dword ptr [rip+ws_number_limb]
    jmp .Lws_number_find_top
.Lws_number_top:
    mov esi,r11d
    mov edi,[rip+ws_expect]
    call ws_const
    push rax
.Lws_number_next:
    cmp dword ptr [rip+ws_number_limb],0
    je .Lws_number_done
    dec dword ptr [rip+ws_number_limb]
    /* acc <<= 16, with the shift operand carrying the same width. */
    mov edi,[rip+ws_expect]
    mov esi,16
    call ws_const
    mov edx,eax
    pop rsi
    mov edi,29
    mov ecx,[rip+ws_expect]
    call ws_bin
    push rax
    /* Skip OR for a zero digit. */
    mov eax,[rip+ws_number_limb]
    mov ecx,eax
    shl ecx,4
    mov r11,[rip+ws_number_value]
    shr r11,cl
    and r11d,65535
    test r11d,r11d
    jz .Lws_number_next
    mov edi,[rip+ws_expect]
    mov esi,r11d
    call ws_const
    mov edx,eax
    pop rsi
    mov edi,28
    mov ecx,[rip+ws_expect]
    call ws_bin
    push rax
    jmp .Lws_number_next
.Lws_number_done:
    pop rax
    mov edx,[rip+ws_expect]
    mov [rip+ws_lasttype],edx
    ret

ws_primary:
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],'('
    je .Lws_primary_paren
    cmp byte ptr [rax],'-'
    je .Lws_primary_negative
    cmp byte ptr [rax],'!'
    je .Lws_primary_not
    mov dl,[rax]
    cmp dl,'0'
    jb .Lws_primary_var
    cmp dl,'9'
    jbe ws_number
.Lws_primary_var:
    call ws_ident
    /* Boolean literals use one canonical i32 value, no runtime allocation. */
    cmp dword ptr [rip+ws_expect],1
    jne .Lws_primary_lookup
    cmp ecx,4
    jne .Lws_primary_checkfalse
    cmp dword ptr [rbx],0x65757274  /* true */
    jne .Lws_primary_checkfalse
    mov esi,1
    jmp .Lws_primary_bool
.Lws_primary_checkfalse:
    cmp ecx,5
    jne .Lws_primary_lookup
    cmp dword ptr [rbx],0x736c6166  /* fals */
    jne .Lws_primary_lookup
    cmp byte ptr [rbx+4],'e'
    jne .Lws_primary_lookup
    xor esi,esi
.Lws_primary_bool:
    mov edi,1
    call ws_const
    mov dword ptr [rip+ws_lasttype],1
    ret
.Lws_primary_lookup:
.ifdef KRU_R314_ARRAYS
    /* Member and index syntax always refer to a local even when its name
       also denotes a builtin call, such as the historical array named buf. */
    push rcx
    call ws314_peek
    pop rcx
    cmp al,'.'
    je .Lws_primary_lookup_user
    cmp al,'['
    je .Lws_primary_lookup_user
.endif
    /* Exact pure IEEE binary64 builtins are lowered to one typed record. */
    cmp ecx,7
    jne .L207_try_finite
    cmp dword ptr [rbx],0x616e7369 /* isna */
    jne .L207_try_isinf
    cmp word ptr [rbx+4],0x366e   /* n6 */
    jne .L207_try_isinf
    cmp byte ptr [rbx+6],'4'
    je ws207_isnan
.L207_try_isinf:
    cmp dword ptr [rbx],0x6e697369 /* isin */
    jne .L207_try_finite
    cmp word ptr [rbx+4],0x3666   /* f6 */
    jne .L207_try_finite
    cmp byte ptr [rbx+6],'4'
    je ws207_isinf
.L207_try_finite:
    cmp ecx,10
    jne .L207_try_signbit
    cmp dword ptr [rbx],0x69667369 /* isfi */
    jne .L207_try_copysign
    cmp dword ptr [rbx+4],0x6574696e /* nite */
    jne .L207_try_copysign
    cmp word ptr [rbx+8],0x3436   /* 64 */
    je ws207_isfinite
.L207_try_copysign:
    cmp dword ptr [rbx],0x79706f63 /* copy */
    jne .L207_try_signbit
    cmp dword ptr [rbx+4],0x6e676973 /* sign */
    jne .L207_try_signbit
    cmp word ptr [rbx+8],0x3436
    je ws207_copysign
.L207_try_signbit:
    cmp ecx,9
    jne .L207_try_abs
    cmp dword ptr [rbx],0x6e676973 /* sign */
    jne .L207_try_abs
    cmp dword ptr [rbx+4],0x36746962 /* bit6 */
    jne .L207_try_abs
    cmp byte ptr [rbx+8],'4'
    je ws207_signbit
.L207_try_abs:
    cmp ecx,5
    jne .L207_done
    cmp dword ptr [rbx],0x36736261 /* abs6 */
    jne .L207_done
    cmp byte ptr [rbx+4],'4'
    je ws207_abs
.L207_done:
    /* R218: typed Linux syscall ABI bridge, 0..6 integer arguments. */
    cmp ecx,13
    jne .L218_not_linux_syscall
    cmp dword ptr [rbx],0x756e696c /* linu */
    jne .L218_not_linux_syscall
    cmp dword ptr [rbx+4],0x79735f78 /* x_sy */
    jne .L218_not_linux_syscall
    cmp dword ptr [rbx+8],0x6c616373 /* scal */
    jne .L218_not_linux_syscall
    cmp byte ptr [rbx+12],'l'
    je ws218_linux_syscall
.L218_not_linux_syscall:
    /* R218: expose the existing SSE2 square-root emitter as a typed
     * f64 operation, preserving MXCSR rounding and IEEE exceptions. */
    cmp ecx,6
    jne .L218_sqrt_done
    cmp dword ptr [rbx],0x74727173 /* sqrt */
    jne .L218_sqrt_done
    cmp word ptr [rbx+4],0x3436 /* 64 */
    je ws218_sqrt64
.L218_sqrt_done:
    /* R208 IEEE bit stepping and total ordering. All names must match
     * exactly, including length, before parsing their argument lists. */
    cmp ecx,8
    jne .L208_try_order
    cmp dword ptr [rbx],0x7478656e  /* next */
    jne .L208_try_order
    cmp dword ptr [rbx+4],0x34367075 /* up64 */
    je ws208_nextup
.L208_try_order:
    cmp ecx,12
    jne .L208_try_down
    cmp dword ptr [rbx],0x61746f74 /* tota */
    jne .L208_try_down
    cmp dword ptr [rbx+4],0x64726f6c /* lord */
    jne .L208_try_down
    cmp dword ptr [rbx+8],0x34367265 /* er64 */
    je ws208_totalorder
.L208_try_down:
    cmp ecx,10
    jne .L208_try_class
    cmp dword ptr [rbx],0x7478656e /* next */
    jne .L208_try_class
    cmp dword ptr [rbx+4],0x6e776f64 /* down */
    jne .L208_try_class
    cmp word ptr [rbx+8],0x3436 /* 64 */
    je ws208_nextdown
.L208_try_class:
    cmp ecx,10
    jne .L208_try_sub
    cmp dword ptr [rbx],0x6f6e7369 /* isno */
    jne .L208_try_sub
    cmp dword ptr [rbx+4],0x6c616d72 /* rmal */
    jne .L208_try_sub
    cmp word ptr [rbx+8],0x3436
    je ws208_isnormal
.L208_try_sub:
    cmp ecx,13
    jne .L208_try_zero
    cmp dword ptr [rbx],0x75737369 /* issu */
    jne .L208_try_zero
    cmp dword ptr [rbx+4],0x726f6e62 /* bnor */
    jne .L208_try_zero
    cmp dword ptr [rbx+8],0x366c616d /* mal6 */
    jne .L208_try_zero
    cmp byte ptr [rbx+12],'4'
    je ws208_issubnormal
.L208_try_zero:
    cmp ecx,8
    jne .L208_try_env
    cmp dword ptr [rbx],0x657a7369 /* isze */
    jne .L208_try_env
    cmp dword ptr [rbx+4],0x34366f72 /* ro64 */
    je ws208_iszero
.L208_try_env:
    cmp ecx,10
    jne .L208_try_flags
    cmp dword ptr [rbx+4],0x756f7274 /* trou */
    jne .L208_try_flags
    cmp word ptr [rbx+8],0x646e /* nd */
    jne .L208_try_flags
    cmp dword ptr [rbx],0x65677066 /* fpge */
    je ws208_fpgetround
    cmp dword ptr [rbx],0x65737066 /* fpse */
    je ws208_fpsetround
.L208_try_flags:
    cmp ecx,7
    jne .L208_try_clear
    cmp dword ptr [rbx],0x6c667066 /* fpfl */
    jne .L208_try_clear
    cmp word ptr [rbx+4],0x6761 /* ag */
    jne .L208_try_clear
    cmp byte ptr [rbx+6],'s'
    je ws208_fpflags
.L208_try_clear:
    cmp ecx,12
    jne .L208_try_clz
    cmp dword ptr [rbx],0x6c637066 /* fpcl */
    jne .L208_try_clz
    cmp dword ptr [rbx+4],0x66726165 /* earf */
    jne .L208_try_clz
    cmp dword ptr [rbx+8],0x7367616c /* lags */
    je ws208_fpclearflags
.L208_try_clz:
    cmp ecx,5
    jne .L208_done
    cmp dword ptr [rbx],0x337a6c63 /* clz3 */
    jne .L208_try_clz64
    cmp byte ptr [rbx+4],'2'
    je ws208_clz32
.L208_try_clz64:
    cmp dword ptr [rbx],0x367a6c63 /* clz6 */
    jne .L208_done
    cmp byte ptr [rbx+4],'4'
    je ws208_clz64
.L208_done:
    /* R219: arbitrary-descriptor bulk I/O, retaining checked revocable
     * buffer ownership (no public raw pointer escape). */
    cmp ecx,8
    jne .L219_try_writefd
    cmp dword ptr [rbx],0x64616572 /* read */
    jne .L219_try_writefd
    cmp dword ptr [rbx+4],0x34366466 /* fd64 */
    jne .L219_try_writefd
    mov edi,104
    jmp ws_buf_three193
.L219_try_writefd:
    cmp ecx,9
    jne .L219_fd_done
    cmp dword ptr [rbx],0x74697277 /* writ */
    jne .L219_fd_done
    cmp dword ptr [rbx+4],0x36646665 /* efd6 */
    jne .L219_fd_done
    cmp byte ptr [rbx+8],'4'
    jne .L219_fd_done
    mov edi,105
    jmp ws_buf_three193
.L219_fd_done:
    /* R193 large-buffer operations: full signed-i64 extents and indices. */
    cmp ecx,5
    jne .Lws193_try_long
    cmp dword ptr [rbx],0x36667562  /* buf6 */
    jne .Lws193_get64
    cmp byte ptr [rbx+4],'4'
    je ws_buf_new193
.Lws193_get64:
    cmp dword ptr [rbx],0x36746567  /* get6 */
    jne .Lws193_set64
    cmp byte ptr [rbx+4],'4'
    je ws_buf_get193
.Lws193_set64:
    cmp dword ptr [rbx],0x36746573  /* set6 */
    jne .Lws193_try_long
    cmp byte ptr [rbx+4],'4'
    jne .Lws193_try_long
    mov edi,70
    jmp ws_buf_three193
.Lws193_try_long:
    cmp ecx,8
    jne .Lws193_try_bulk
    cmp dword ptr [rbx],0x6c667562  /* bufl */
    jne .Lws193_subbuf
    cmp dword ptr [rbx+4],0x34366e65 /* en64 */
    je ws_buflen193
.Lws193_subbuf:
    cmp dword ptr [rbx],0x62627573 /* subb */
    jne .Lws193_try_bulk
    cmp dword ptr [rbx+4],0x34366675 /* uf64 */
    jne .Lws193_try_bulk
    mov edi,71
    jmp ws_buf_three193
.Lws193_try_bulk:
    cmp ecx,9
    jne .Lws193_try_write
    cmp dword ptr [rbx],0x64616572 /* read */
    jne .Lws193_try_fill
    cmp dword ptr [rbx+4],0x36667562 /* buf6 */
    jne .Lws193_try_fill
    cmp byte ptr [rbx+8],'4'
    jne .Lws193_try_fill
    mov edi,74
    jmp ws_buf_io193
.Lws193_try_fill:
    cmp dword ptr [rbx+4],0x36667562 /* buf6 */
    jne .Lws_primary_fp_short189
    cmp byte ptr [rbx+8],'4'
    jne .Lws_primary_fp_short189
    cmp dword ptr [rbx],0x6c6c6966 /* fill */
    jne .Lws193_copybuf
    mov edi,72
    jmp ws_buf_three193
.Lws193_copybuf:
    cmp dword ptr [rbx],0x79706f63 /* copy */
    jne .Lws193_prev_dispatch
    mov edi,73
    jmp ws_buf_three193
.Lws193_try_write:
    cmp ecx,10
    jne .Lws193_prev_dispatch
    cmp dword ptr [rbx],0x74697277 /* writ */
    jne .Lws193_prev_dispatch
    cmp dword ptr [rbx+4],0x66756265 /* ebuf */
    jne .Lws193_prev_dispatch
    cmp word ptr [rbx+8],0x3436   /* 64 */
    jne .Lws193_prev_dispatch
    mov edi,75
    jmp ws_buf_io193
/* R201 extra native conversion intrinsics. */
.Lws193_prev_dispatch:
    cmp ecx,10
    jne .L201_try_trunci
    cmp dword ptr [rbx],0x616f6c66    /* floa */
    jne .L201_try_trunci
    cmp dword ptr [rbx+4],0x69343674  /* t64i */
    jne .L201_try_trunci
    cmp word ptr [rbx+8],0x3436       /* 64 */
    je ws_float64i64_expr201
.L201_try_trunci:
    cmp ecx,8
    jne .L201_prev_dispatch
    cmp dword ptr [rbx],0x6e757274  /* trun */
    jne .L201_prev_dispatch
    cmp dword ptr [rbx+4],0x34366963 /* ci64 */
    je ws_trunci64_expr201
.L201_prev_dispatch:
    cmp ecx,10
    jne .L202_try_truncu
    cmp dword ptr [rbx],0x616f6c66 /* floa */
    jne .L202_try_truncu
    cmp dword ptr [rbx+4],0x75343674 /* t64u */
    jne .L202_try_truncu
    cmp word ptr [rbx+8],0x3436 /* 64 */
    je ws_float64u64_expr202
.L202_try_truncu:
    cmp ecx,8
    jne .L202_prev_dispatch
    cmp dword ptr [rbx],0x6e757274 /* trun */
    jne .L202_prev_dispatch
    cmp dword ptr [rbx+4],0x34367563 /* cu64 */
    je ws_truncu64_expr202
.L202_prev_dispatch:
    /* Native popcount, automatic baseline or CPUID-gated POPCNT path. */
    cmp ecx,8
    jne .L203_popcnt_done
    cmp dword ptr [rbx],0x63706f70 /* popc */
    jne .L203_popcnt_done
    cmp dword ptr [rbx+4],0x3233746e /* nt32 */
    je ws203_popcnt32
    cmp dword ptr [rbx+4],0x3436746e /* nt64 */
    je ws203_popcnt64
.L203_popcnt_done:
    cmp ecx,5
    jne .L203_ctz_done
    cmp dword ptr [rbx],0x337a7463 /* ctz3 */
    jne .L203_ctz64
    cmp byte ptr [rbx+4],'2'
    je ws203_ctz32
.L203_ctz64:
    cmp dword ptr [rbx],0x367a7463 /* ctz6 */
    jne .L203_ctz_done
    cmp byte ptr [rbx+4],'4'
    je ws203_ctz64
.L203_ctz_done:
    cmp ecx,7
    jne .Lws_primary_fp_short189
    cmp dword ptr [rbx],0x62343666   /* f64b */
    jne .Lws_primary_try_float189
    cmp byte ptr [rbx+4],'i'
    jne .Lws_primary_try_float189
    cmp word ptr [rbx+5],0x7374      /* ts */
    je ws_f64bits_expr189
.Lws_primary_try_float189:
    cmp dword ptr [rbx],0x616f6c66   /* floa */
    jne .Lws_primary_fp_short189
    cmp byte ptr [rbx+4],'t'
    jne .Lws_primary_fp_short189
    cmp word ptr [rbx+5],0x3436      /* 64 */
    je ws_float64_expr189
.Lws_primary_fp_short189:
    cmp ecx,6
    jne .Lws_primary_buffer189
    cmp dword ptr [rbx],0x73746962 /* bits */
    jne .Lws_primary_buffer189
    cmp word ptr [rbx+4],0x3436     /* 64 */
    je ws_bits64_expr189
.Lws_primary_buffer189:
    cmp ecx,10
    jne .L213_not_release
    cmp dword ptr [rbx],0x656c6572 /* rele */
    jne .L213_not_release
    cmp dword ptr [rbx+4],0x62657361 /* aseb */
    jne .L213_not_release
    cmp word ptr [rbx+8],0x6675 /* uf */
    je ws_bufrelease_expr213
.L213_not_release:
    cmp ecx,3
    jne .Lws_primary_lookup_getc189
    cmp byte ptr [rbx],'b'
    jne .Lws_primary_try_get189
    cmp word ptr [rbx+1],0x6675  /* uf */
    je ws_buf_new_expr189
.Lws_primary_try_get189:
    cmp byte ptr [rbx],'g'
    jne .Lws_primary_lookup_getc189
    cmp word ptr [rbx+1],0x7465 /* et */
    je ws_buf_get_expr189
.Lws_primary_lookup_getc189:
    /* R191 zero-copy bounds-carrying buffer view: subbuf(buffer,offset,count). */
    cmp ecx,6
    jne .Lws_primary_no_subbuf191
    cmp dword ptr [rbx],0x62627573 /* subb */
    jne .Lws_primary_no_subbuf191
    cmp word ptr [rbx+4],0x6675  /* uf */
    jne .Lws_primary_no_subbuf191
    mov edi,66
    jmp ws_bulk3_expr190
.Lws_primary_no_subbuf191:
    /* R190: builtin buffer length and checked bulk stdin/stdout transfer. */
    cmp ecx,6
    jne .Lws_primary_r190_read
    cmp dword ptr [rbx],0x6c667562  /* bufl */
    jne .Lws_primary_r190_read
    cmp word ptr [rbx+4],0x6e65       /* en */
    je ws_buflen_expr190
.Lws_primary_r190_read:
    cmp ecx,7
    jne .Lws_primary_r190_write
    cmp dword ptr [rbx],0x64616572  /* read */
    jne .Lws_primary_r190_write
    cmp word ptr [rbx+4],0x7562     /* bu */
    jne .Lws_primary_r190_write
    cmp byte ptr [rbx+6],0x66       /* f */
    je .Lws_primary_r190_do_read
.Lws_primary_r190_write:
    cmp ecx,8
    jne .Lws_primary_r190_done
    cmp dword ptr [rbx],0x74697277  /* writ */
    jne .Lws_primary_r190_done
    cmp dword ptr [rbx+4],0x66756265 /* ebuf */
    jne .Lws_primary_r190_done
    mov edi,63
    jmp ws_rwbuf_expr190
.Lws_primary_r190_do_read:
    mov edi,62
    jmp ws_rwbuf_expr190
.Lws_primary_r190_done:
    cmp ecx,7
    jne .Lws_primary_r190_bulk_done
    cmp word ptr [rbx+4],0x7562  /* bu */
    jne .Lws_primary_r190_bulk_done
    cmp byte ptr [rbx+6],0x66    /* f */
    jne .Lws_primary_r190_bulk_done
    cmp dword ptr [rbx],0x79706f63 /* copy */
    jne .Lws_primary_r190_try_fill
    mov edi,65
    jmp ws_bulk3_expr190
.Lws_primary_r190_try_fill:
    cmp dword ptr [rbx],0x6c6c6966 /* fill */
    jne .Lws_primary_r190_bulk_done
    mov edi,64
    jmp ws_bulk3_expr190
.Lws_primary_r190_bulk_done:
    /* getc() -> i32: native checked stdin read. -1 denotes EOF,
     * negative Linux error values are otherwise passed through. */
    cmp ecx,4
    jne .Lws_primary_lookup_user
    cmp dword ptr [rbx],0x63746567  /* getc */
    jne .Lws_primary_lookup_user
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
    mov dil,'('
    call ws_char
    mov dil,')'
    call ws_char
    mov edi,1
    call ws_newreg
    mov esi,eax
    push rax
    mov edi,43
    xor edx,edx
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rax
    mov dword ptr [rip+ws_lasttype],1
    ret
.Lws_primary_lookup_user:
    call ws_lookup
    jnc .Lws_primary_local
    call ws185_find
    jc fail_bad
    lea r10,[rip+ws267_return_kind]
    cmp dword ptr [r10+rax*4],0
    jne ws268_nominal_call_field
    call ws185_call_expr
    ret
.Lws_primary_local:
    lea r11,[rip+ws265_instance_type]
    cmp dword ptr [r11+rax*4],0
    jne ws265_load_field
    imul rax,rax,24
    lea rdx,[rip+ws_locals]
    mov ecx,[rdx+rax+16]
    mov eax,[rdx+rax+12]
    mov [rip+ws_lasttype],ecx
    cmp ecx,9
    jne .Lws_primary_local_done189
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .Lws_primary_local_unindexed189
    cmp byte ptr [rax],'['
    jne .Lws_primary_local_unindexed189
    mov dil,'['
    call ws_char
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    push rax
    mov dil,']'
    call ws_char
    pop rdx
    pop rsi
    mov edi,53
    mov ecx,1
    call ws_bin
    mov dword ptr [rip+ws_lasttype],1
    ret
.Lws_primary_local_unindexed189:
    pop rax
.Lws_primary_local_done189:
    ret
 .Lws_primary_not:
    mov eax,[rip+ws_expr_depth]
    cmp eax,64
    jae fail_bad
    inc dword ptr [rip+ws_expr_depth]
    cmp dword ptr [rip+ws_expect],1
    jne fail_bad
    mov dil,'!'
    call ws_char
    call ws_primary
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    push rax
    mov edi,1
    xor esi,esi
    call ws_const
    mov edx,eax
    pop rsi
    mov edi,14                    /* eq_i32(rhs,0) */
    mov ecx,1
    call ws_bin
    mov dword ptr [rip+ws_lasttype],1
    dec dword ptr [rip+ws_expr_depth]
    ret
 .Lws_primary_negative:
    mov edx,[rip+ws_expect]
    cmp edx,1
    je .Lws_primary_neg_signed
    cmp edx,2
    je .Lws_primary_neg_signed
    cmp edx,7
    je .Lws_primary_neg_signed
    cmp edx,8
    jne fail_bad
.Lws_primary_neg_signed:
    mov eax,[rip+ws_expr_depth]
    cmp eax,64
    jae fail_bad
    inc dword ptr [rip+ws_expr_depth]
    mov dil,'-'
    call ws_char
    mov rax,[rip+ws_cur]
    xor edx,edx
    cmp rax,[rip+ws_end]
    jae .Lws_primary_neg_ctx
    movzx edx,byte ptr [rax]
    cmp edx,'0'
    jb .Lws_primary_neg_ctx
    cmp edx,'9'
    ja .Lws_primary_neg_ctx
    mov edx,1
.Lws_primary_neg_ctx:
    push qword ptr [rip+ws_neg_context]
    mov [rip+ws_neg_context],edx
    mov edi,[rip+ws_expect]
    xor esi,esi
    call ws_const
    push rax
    call ws_primary
    mov edx,eax
    pop rsi
    pop r10
    mov [rip+ws_neg_context],r10
    mov edi,3
    mov ecx,[rip+ws_lasttype]
    call ws_bin
    dec dword ptr [rip+ws_expr_depth]
    ret
.Lws_primary_paren:
    mov eax,[rip+ws_expr_depth]
    cmp eax,64
    jae fail_bad
    inc dword ptr [rip+ws_expr_depth]
    mov dil,'('
    call ws_char
    call ws_expr
    push rax
    mov dil,')'
    call ws_char
    pop rax
    dec dword ptr [rip+ws_expr_depth]
    ret

ws_term:
    call ws_primary
.Lws_term_again:
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .Lws_term_done
    movzx edx,byte ptr [rax]
    cmp dl,'*'
    je .Lws_term_op
    cmp dl,'/'
    je .Lws_term_op
    cmp dl,'%'
    jne .Lws_term_done
.Lws_term_op:
    inc rax
    mov [rip+ws_cur],rax
    push rdx
    mov eax,[rip+ws_lasttype]
    push rax
    mov [rip+ws_expect],eax
    call ws_primary
    pop rcx
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    mov edx,eax
    pop rdi
    mov r9d,edi
    cmp ecx,10
    jne .Lws_term_not_float189
    cmp edi,'%'
    je fail_bad
    cmp edi,'*'
    jne .Lws_term_fdiv189
    mov edi,46
    jmp .Lws_term_emit
.Lws_term_fdiv189:
    mov edi,47
    jmp .Lws_term_emit
.Lws_term_not_float189:
    cmp edi,'*'
    je .Lws_term_mul
    cmp ecx,1
    je .Lws_term_i32
    cmp ecx,7
    je .Lws_term_i32
    cmp ecx,8
    je .Lws_term_i32
    cmp ecx,2
    je .Lws_term_i64
    cmp ecx,3
    je .Lws_term_u64
    cmp ecx,4
    je .Lws_term_u32
    cmp ecx,5
    je .Lws_term_u32
    cmp ecx,6
    je .Lws_term_u32
    jmp fail_bad
.Lws_term_i32:
    mov edi,17
    jmp .Lws_term_remcheck
.Lws_term_i64:
    mov edi,31
    jmp .Lws_term_remcheck
.Lws_term_u64:
    mov edi,35
    jmp .Lws_term_remcheck
.Lws_term_u32:
    mov edi,39
.Lws_term_remcheck:
    cmp r9d,'%'
    jne .Lws_term_emit
    inc edi
    jmp .Lws_term_emit
.Lws_term_mul:
    mov edi,4
.Lws_term_emit:
    pop rsi
    call ws_bin
    jmp .Lws_term_again
.Lws_term_done:
    pop rax
    ret
ws_add:
    call ws_term
.Lws_add_again:
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .Lws_add_done
    movzx edx,byte ptr [rax]
    cmp edx,'+'
    je .Lws_add_op
    cmp edx,'-'
    jne .Lws_add_done
.Lws_add_op:
    inc rax
    mov [rip+ws_cur],rax
    push rdx
    mov eax,[rip+ws_lasttype]
    push rax
    mov [rip+ws_expect],eax
    call ws_term
    pop rcx
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    mov edx,eax
    pop rdi
    cmp ecx,10
    jne .Lws_add_not_float189
    cmp edi,'+'
    jne .Lws_add_fsub189
    mov edi,44
    jmp .Lws_add_emit
.Lws_add_fsub189:
    mov edi,45
    jmp .Lws_add_emit
.Lws_add_not_float189:
    cmp edi,'+'
    jne .Lws_add_sub
    mov edi,2
    jmp .Lws_add_emit
.Lws_add_sub:
    mov edi,3
.Lws_add_emit:
    pop rsi
    call ws_bin
    jmp .Lws_add_again
.Lws_add_done:
    pop rax
    ret
/* R186: typed comparisons. <=, >= and != lower as the logical
 * complement of <, > and == using the existing i32 boolean equality.
 * All operands are evaluated exactly once; no special backend opcode. */
ws_compare:
    call ws_shift
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .Lws_cmp_done
    movzx edx,byte ptr [rax]
    cmp edx,'<'
    je .Lws_cmp_operator
    cmp edx,'>'
    je .Lws_cmp_operator
    cmp edx,'='
    je .Lws_cmp_operator
    cmp edx,'!'
    jne .Lws_cmp_done
.Lws_cmp_operator:
    lea rcx,[rax+1]
    cmp rcx,[rip+ws_end]
    jae .Lws_cmp_missing_suffix
    cmp byte ptr [rcx],'='
    je .Lws_cmp_double
.Lws_cmp_missing_suffix:
    cmp edx,'='
    je fail_bad
    cmp edx,'!'
    je fail_bad
    inc rax
    jmp .Lws_cmp_suffix_ready
.Lws_cmp_double:
    add rax,2
    cmp edx,'='
    je .Lws_cmp_suffix_ready
    or edx,0x100  /* comparator needs logical complement */
.Lws_cmp_suffix_ready:
    mov [rip+ws_cur],rax
    push rdx
    mov eax,[rip+ws_lasttype]
    push rax
    mov [rip+ws_expect],eax
    call ws_shift
    pop rcx
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    mov edx,eax
    pop rdi
    pop rsi
    mov r9d,edi
    cmp ecx,10
    je ws_compare_f64_189
    and edi,255
    cmp edi,'='
    je .Lws_cmp_eq
    cmp edi,'!'
    je .Lws_cmp_eq
    cmp edi,'<'
    je .Lws_cmp_maybe_swap_lt
    /* > swaps operands; >= complements the unswapped <. */
    test r9d,0x100
    jnz .Lws_cmp_lt
    xchg esi,edx
    jmp .Lws_cmp_lt
.Lws_cmp_maybe_swap_lt:
    /* <= complements >, so swap before computing <. */
    test r9d,0x100
    jz .Lws_cmp_lt
    xchg esi,edx
.Lws_cmp_lt:
    cmp ecx,1
    je .Lws_cmp_signed32
    cmp ecx,7
    je .Lws_cmp_signed32
    cmp ecx,8
    je .Lws_cmp_signed32
    cmp ecx,2
    je .Lws_cmp_signed64
    cmp ecx,3
    je .Lws_cmp_unsigned64
    cmp ecx,4
    je .Lws_cmp_unsigned32
    cmp ecx,5
    je .Lws_cmp_unsigned32
    cmp ecx,6
    je .Lws_cmp_unsigned32
    jmp fail_bad
.Lws_cmp_signed32: mov edi,12; jmp .Lws_cmp_emit
.Lws_cmp_signed64: mov edi,24; jmp .Lws_cmp_emit
.Lws_cmp_unsigned64: mov edi,33; jmp .Lws_cmp_emit
.Lws_cmp_unsigned32: mov edi,37; jmp .Lws_cmp_emit
.Lws_cmp_eq:
    mov edi,9
.Lws_cmp_emit:
    push r9
    mov ecx,1
    call ws_bin
    pop r9
    test r9d,0x100
    jz .Lws_cmp_return
    /* Invert 0/1 comparison result without changing condition truth type. */
    push rax
    mov edi,1
    xor esi,esi
    call ws_const
    mov edx,eax
    pop rsi
    mov edi,14
    mov ecx,1
    call ws_bin
.Lws_cmp_return:
    mov dword ptr [rip+ws_lasttype],1
    ret
.Lws_cmp_done:
    pop rax
    ret

/* Parse { statements } with lexically scoped locals. */
ws_block:
    mov eax,[rip+ws_block_depth]
    cmp eax,64
    jae fail_bad
    inc dword ptr [rip+ws_block_depth]
    mov dil,'{'
    call ws_char
    mov eax,[rip+ws_nlocal]
    mov ecx,[rip+ws_block_depth]
    dec ecx
    lea rdx,[rip+ws_scope_start]
    mov [rdx+rcx*4],eax
    /* Snapshot pending defers when entering lexical block. */
    mov eax,[rip+ws_defer_count214]
    mov ecx,[rip+ws_block_depth]
    dec ecx
    lea rdx,[rip+ws_defer_scopes214]
    mov [rdx+rcx*4],eax
    push qword ptr [rip+ws_nlocal]
    /* Owned formals are live in the function's outer lexical block and
     * must be released on ret, fallthrough, break/continue unwinding. */
    cmp dword ptr [rip+ws_block_depth],1
    jne .L217_scope_ready
    call ws217_register_formals
.L217_scope_ready:
.Lws_block_stmt:
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],'}'
    je .Lws_block_end
    cmp dword ptr [rip+ws_block_depth],1
    jne .L215_nested_stmt
    mov dword ptr [rip+ws215_top_last_return],0
.L215_nested_stmt:
    call ws_stmt
    jmp .Lws_block_stmt
.Lws_block_end:
    mov dil,'}'
    call ws_char
    /* LIFO cleanup on normal lexical exit, before debug scope closes. */
    mov ecx,[rip+ws_block_depth]
    dec ecx
    lea rdx,[rip+ws_defer_scopes214]
    mov edi,[rdx+rcx*4]
    /* A terminal owned transfer has already unwound the active defers,
     * except its escaping owner. Do not append unreachable releases after
     * the terminal RET: the Machine verifier expects a valid terminator. */
    cmp dword ptr [rip+ws_block_depth],1
    jne .L215_block_fallthrough
    cmp dword ptr [rip+ws215_owned_ret],0
    je .L215_block_fallthrough
    cmp dword ptr [rip+ws215_top_last_return],1
    je .L215_no_fallthrough
.L215_block_fallthrough:
    call ws_defer_emit_from214
.L215_no_fallthrough:
    mov ecx,[rip+ws_block_depth]
    dec ecx
    lea rdx,[rip+ws_defer_scopes214]
    mov eax,[rdx+rcx*4]
    mov [rip+ws_defer_count214],eax
    call dbg206_close_scope
    pop rax
    /* Scope exit must undo indexed bindings before truncating locals. */
    call ws260_local_pop_to
    mov [rip+ws_nlocal],eax
    dec dword ptr [rip+ws_block_depth]
    ret

ws_stmt:
    lea rdi,[rip+ws_kw_defer214]
    call ws_word
    test eax,eax
    jnz ws_defer_stmt214
    lea rdi,[rip+ws_kw_own214]
    call ws_word
    test eax,eax
    jnz ws_decl_own214
    lea rdi,[rip+ws_kw_let]
    call ws_word
    test eax,eax
    jnz ws_decl_let
    lea rdi,[rip+ws_kw_var]
    call ws_word
    test eax,eax
    jnz ws_decl_var
    lea rdi,[rip+ws_kw_ret]
    call ws_word
    test eax,eax
    jnz ws_return
    lea rdi,[rip+ws_kw_for]
    call ws_word
    test eax,eax
    jnz ws_for
    lea rdi,[rip+ws_kw_while]
    call ws_word
    test eax,eax
    jnz ws_while
    lea rdi,[rip+ws_kw_if]
    call ws_word
    test eax,eax
    jnz ws_if
    lea rdi,[rip+ws_kw_break]
    call ws_word
    test eax,eax
    jnz ws_break
    lea rdi,[rip+ws_kw_continue]
    call ws_word
    test eax,eax
    jnz ws_continue
    /* R216: standalone `{...}` is a first-class lexical scope, using the
     * same local/defer/own lifecycle as an if/while body. This permits a
     * resource owner to be reclaimed before the enclosing block ends. */
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],'{'
    je ws_block
    /* existing mutable local assignment */
    call ws_ident
    cmp ecx,4
    jne .Lws_stmt_not_builtin
    cmp dword ptr [rbx],0x63747570   /* putc */
    je ws_putc_stmt
    cmp dword ptr [rbx],0x73747570   /* puts */
    je ws_puts_stmt
.Lws_stmt_not_builtin:
    cmp ecx,3
    jne .Lws_stmt_regular189
    cmp byte ptr [rbx],'s'
    jne .Lws_stmt_regular189
    cmp word ptr [rbx+1],0x7465 /* et */
    je ws_buf_set_stmt189
.Lws_stmt_regular189:
    call ws_lookup
    jc fail_bad
    lea r11,[rip+ws265_instance_type]
    cmp dword ptr [r11+rax*4],0
    je .L265_stmt_not_aggregate
.ifdef KRU_R314_ARRAYS
    mov ecx,[r11+rax*4]
    dec ecx
    imul ecx,ecx,272
    lea rdx,[rip+ws265_types]
    add rdx,rcx
    cmp dword ptr [rdx+8],0
    je ws314_assignment
.endif
    call ws265_prepare_assign
    jmp .Lws_stmt_not_indexed189
.L265_stmt_not_aggregate:
    imul rax,rax,24
    lea r10,[rip+ws_locals]
    add r10,rax
    cmp dword ptr [r10+16],9
    jne .Lws_stmt_not_indexed189
    push qword ptr [r10+12]
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .Lws_stmt_unindexed_pop189
    cmp byte ptr [rax],'['
    jne .Lws_stmt_unindexed_pop189
    pop rdi
    jmp ws_buf_index_assign189
.Lws_stmt_unindexed_pop189:
    pop rax
    /* r10 is caller-saved: ws_skip may use it in future; relookup safely. */
    call ws_lookup
    jc fail_bad
    imul rax,rax,24
    lea r10,[rip+ws_locals]
    add r10,rax
.Lws_stmt_not_indexed189:
    cmp dword ptr [r10+20],1
    jne fail_bad
    mov eax,[r10+12]
    push rax /* destination register */
    mov eax,[r10+16]
    push rax /* type */
    mov [rip+ws_expect],eax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    cmp byte ptr [rax],'='
    je .Lws_stmt_assign
    cmp byte ptr [rax],'+'
    je .Lws_stmt_plus_assign
    cmp byte ptr [rax],'-'
    je .Lws_stmt_minus_assign
    jmp fail_bad
.Lws_stmt_plus_assign:
    mov edi,2
    jmp .Lws_stmt_compound
.Lws_stmt_minus_assign:
    mov edi,3
.Lws_stmt_compound:
    cmp byte ptr [rax+1],'='
    jne fail_bad
    add rax,2
    mov [rip+ws_cur],rax
    push rdi
    call ws_expr
    pop rdi
    pop rcx
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    pop rsi
    mov ecx,eax /* right operand */
    mov edx,esi /* left operand is the mutable destination */
    xor r8d,r8d
    call ws_emit /* result stored to source mutable reg */
    jmp .Lws_stmt_semicolon
.Lws_stmt_assign:
    inc rax
    mov [rip+ws_cur],rax
    call ws_expr
    pop rcx
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    pop rsi
    mov edx,eax
    mov edi,11
    mov ecx,0
    xor r8d,r8d
    call ws_emit
.Lws_stmt_semicolon:
    mov dil,';'
    call ws_char
    ret

/* Freestanding source-level console byte output, no external libc.
 * Kept effectful by Machine verifier and optimizer; output order is source order. */
ws_putc_stmt:
    mov dil,'('
    call ws_char
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    push rax
    mov dil,')'
    call ws_char
    mov dil,';'
    call ws_char
    mov edi,1
    call ws_newreg
    pop rdx
    mov esi,eax
    mov edi,38
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    ret

/* R187: source `puts("...");` stores each UTF-8 byte exactly once in a
 * checked literal pool. The native wide backend emits one write(1,buf,len),
 * with PC-relative addressing into the read-only executable image. This
 * avoids one syscall / code sequence per character. Raw newlines are rejected;
 * accepted escapes: \n, \r, \t, \0, \\, \". */
ws_puts_stmt:
    mov dil,'('
    call ws_char
    mov dil,'"'
    call ws_char
    mov r11d,[rip+ws_strsize]
    push r11                          /* start of literal in pool */
.Lws_puts_byte:
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae fail_bad
    movzx edx,byte ptr [rax]
    cmp dl,'"'
    je .Lws_puts_end
    cmp dl,10
    je fail_bad
    cmp dl,'\\'
    jne .Lws_puts_append
    inc rax
    cmp rax,[rip+ws_end]
    jae fail_bad
    movzx edx,byte ptr [rax]
    cmp dl,'n'
    je .Lws_puts_newline
    cmp dl,'r'
    je .Lws_puts_cr
    cmp dl,'t'
    je .Lws_puts_tab
    cmp dl,'0'
    je .Lws_puts_zero
    cmp dl,'\\'
    je .Lws_puts_append
    cmp dl,'"'
    je .Lws_puts_append
    jmp fail_bad
.Lws_puts_newline:
    mov edx,10
    jmp .Lws_puts_append
.Lws_puts_cr:
    mov edx,13
    jmp .Lws_puts_append
.Lws_puts_tab:
    mov edx,9
    jmp .Lws_puts_append
.Lws_puts_zero:
    xor edx,edx
.Lws_puts_append:
    mov ecx,[rip+ws_strsize]
    cmp ecx,KRU_MAX_STRING_BYTES
    jae r239_string_capacity
    lea r10,[rip+ws_strpool]
    mov [r10+rcx],dl
    inc dword ptr [rip+ws_strsize]
    inc rax
    mov [rip+ws_cur],rax
    jmp .Lws_puts_byte
.Lws_puts_end:
    inc rax
    mov [rip+ws_cur],rax
    mov dil,')'
    call ws_char
    mov dil,';'
    call ws_char
    pop r11                             /* starting pool offset */
    mov ecx,[rip+ws_strsize]
    sub ecx,r11d
    jz .Lws_puts_noop
    cmp ecx,65535
    ja fail_bad
    push rcx                            /* length */
    push r11                            /* offset */
    mov edi,1
    call ws_newreg
    mov esi,eax
    pop r8                              /* literal offset u32 */
    pop rdx                              /* literal length u16 */
    mov edi,42
    xor ecx,ecx                         /* reserved */
    call ws_emit
.Lws_puts_noop:
    ret

ws_decl_let:
    mov dword ptr [rip+ws_own214],0
    xor r8d,r8d
    jmp ws_decl
ws_decl_var:
    mov dword ptr [rip+ws_own214],0
    mov r8d,1
ws_decl:
    push r8
    call ws_ident
    push rbx
    push rcx
.ifdef KRU_R314_ARRAYS
    mov dword ptr [rip+ws314_decl_type],0
.endif
    mov dword ptr [rip+ws265_can_aggregate],1
    mov dword ptr [rip+ws_expect],1
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp byte ptr [rax],':'
    jne .Lws_decl_initializer
    cmp byte ptr [rax+1],'='
    je .Lws_decl_initializer
    inc rax
    mov [rip+ws_cur],rax
.ifdef KRU_R314_ARRAYS
    call ws314_peek
    cmp al,'['
    jne .L314_scalar_annotation
    call ws314_array_type
    inc eax
    mov [rip+ws314_decl_type],eax
    jmp .Lws_decl_initializer
.L314_scalar_annotation:
.endif
    mov dword ptr [rip+ws265_can_aggregate],0
    call ws_type
    mov [rip+ws_expect],eax
.Lws_decl_initializer:
    mov eax,[rip+ws_expect]
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp byte ptr [rax],':'
    jne .Lws_decl_equal
    inc rax
    mov [rip+ws_cur],rax
.Lws_decl_equal:
    mov dil,'='
    call ws_char
    /* `own` is an owned, deterministic lifetime binding, NOT a borrowed
     * view. Restrict it to direct allocation constructors until an escape
     * and move analysis can prove ownership of arbitrary expressions. */
    cmp dword ptr [rip+ws_own214],0
    je .L214_decl_parse
    cmp dword ptr [rip+ws_expect],9
    jne fail_bad
    call ws215_check_initializer
.L214_decl_parse:
    /* R216: `own target:buffer=moveown(source)` transfers ownership between
     * same-scope locals; the consumed name becomes inaccessible. */
    cmp dword ptr [rip+ws_own214],0
    je .L216_regular_initializer
    lea rdi,[rip+ws_kw_moveown215]
    call ws_word
    test eax,eax
    jz .L216_regular_initializer
    call ws216_move_initializer
    jmp .L216_initializer_ready
.L216_regular_initializer:
.ifdef KRU_R314_ARRAYS
    call ws314_initializer
.else
    call ws265_try_initializer
.endif
    test eax,eax
    jnz .L265_decl_aggregate_complete
    call ws_expr
    jmp .L216_initializer_ready
.L265_decl_aggregate_complete:
    add rsp,32
    ret
.L216_initializer_ready:
    pop rdi
    cmp edi,[rip+ws_lasttype]
    jne fail_bad
    /* Variables always own a fresh virtual register. Reusing the
     * initializer ID would make `var b := a; b += 1` mutate `a` too. */
    push rax
    mov edi,[rip+ws_lasttype]
    call ws_newreg
    pop rdx
    push rax
    mov esi,eax
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    pop rdx
    pop rcx
    pop rbx
    pop r8
    mov edi,[rip+ws_lasttype]
    call ws_local
    call dbg206_capture_var
    mov dil,';'
    call ws_char
    ret
ws_return:
    cmp dword ptr [rip+ws215_owned_ret],0
    jne ws215_return_owned
    cmp dword ptr [rip+ws267_return_active],0
    jne ws267_return_local
    mov eax,[rip+ws_ret_tag]
    mov [rip+ws_expect],eax
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],0
    je fail_bad
    cmp dword ptr [rip+ws_lasttype],1
    jne .Lws_return_checkret
    cmp dword ptr [rip+ws_ret_tag],1
    je .Lws_return_checkret
.Lws_return_checkret:
    mov ecx,[rip+ws_lasttype]
    cmp ecx,[rip+ws_ret_tag]
    jne fail_bad
    /* Evaluate the return before unwinding; cleanup cannot clobber its
     * virtual register. A returned buffer may not borrow from a scope whose
     * ownership we are revoking: conservatively reject that pattern. */
    push rax
    mov dil,';'
    call ws_char
    cmp dword ptr [rip+ws_ret_tag],9
    jne .L214_ret_cleanup
    cmp dword ptr [rip+ws_defer_count214],0
    jne fail_bad
.L214_ret_cleanup:
    xor edi,edi
    call ws_defer_emit_from214
    pop rsi
    call ws_ret
    ret
ws_while:
    mov eax,[rip+ws_loop_depth]
    lea rdx,[rip+ws_loop_kind]
    mov dword ptr [rdx+rax*4],0
    mov eax,[rip+ws_loop_depth]
    cmp eax,64
    jae fail_bad
    lea rdx,[rip+ws_loop_heads]
    mov ecx,[rip+ws_nrec]
    mov [rdx+rax*4],ecx
    lea rdx,[rip+ws_loop_breaks]
    mov ecx,[rip+ws_nbreak]
    mov [rdx+rax*4],ecx
    /* A break or continue exits scopes above this saved depth. */
    mov eax,[rip+ws_loop_depth]
    lea rdx,[rip+ws_loop_scope214]
    mov ecx,[rip+ws_block_depth]
    mov [rdx+rax*4],ecx
    inc dword ptr [rip+ws_loop_depth]
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    mov edx,eax
    mov edi,8
    xor esi,esi
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    push rax
    call ws_block
    mov edi,7
    xor esi,esi
    xor edx,edx
    xor ecx,ecx
    mov eax,[rip+ws_loop_depth]
    dec eax
    lea rax,[rip+ws_loop_heads]
    mov edx,[rip+ws_loop_depth]
    dec edx
    mov r8d,[rax+rdx*4]
    xor edx,edx
    call ws_emit
    mov edi,[rip+ws_nrec]
    pop rsi
    call ws_patch
    mov ecx,[rip+ws_loop_depth]
    dec ecx
    lea rax,[rip+ws_loop_breaks]
    mov r9d,[rax+rcx*4]
.Lws_while_breakpatch:
    cmp r9d,[rip+ws_nbreak]
    jae .Lws_while_done
    lea rax,[rip+ws_break_records]
    mov esi,[rax+r9*4]
    mov edi,[rip+ws_nrec]
    call ws_patch
    inc r9d
    jmp .Lws_while_breakpatch
.Lws_while_done:
    mov eax,[rip+ws_loop_depth]
    dec eax
    lea rdx,[rip+ws_loop_breaks]
    mov ecx,[rdx+rax*4]
    mov [rip+ws_nbreak],ecx
    dec dword ptr [rip+ws_loop_depth]
    ret
ws_break:
    cmp dword ptr [rip+ws_loop_depth],0
    je fail_bad
    mov dil,';'
    call ws_char
    mov ecx,[rip+ws_loop_depth]
    dec ecx
    lea rdx,[rip+ws_loop_scope214]
    mov edi,[rdx+rcx*4]
    call ws_defer_emit_to_depth214
    mov edi,7
    xor esi,esi
    xor edx,edx
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov ecx,[rip+ws_nbreak]
    cmp ecx,32767
    jae fail_bad
    lea rdx,[rip+ws_break_records]
    mov [rdx+rcx*4],eax
    inc dword ptr [rip+ws_nbreak]
    ret
ws_continue:
    mov eax,[rip+ws_loop_depth]
    test eax,eax
    jz fail_bad
    dec eax
    lea rdx,[rip+ws_loop_kind]
    cmp dword ptr [rdx+rax*4],1
    je ws_for_continue
    lea rdx,[rip+ws_loop_heads]
    mov r8d,[rdx+rax*4]
    mov dil,';'
    push r8
    call ws_char
    mov ecx,[rip+ws_loop_depth]
    dec ecx
    lea rdx,[rip+ws_loop_scope214]
    mov edi,[rdx+rcx*4]
    call ws_defer_emit_to_depth214
    pop r8
    mov edi,7
    xor esi,esi
    xor edx,edx
    xor ecx,ecx
    call ws_emit
    ret
ws_if:
    /* Bound chained `else if` recursion independently of block depth. */
    cmp dword ptr [rip+ws_if_depth],64
    jae fail_bad
    inc dword ptr [rip+ws_if_depth]
    mov dword ptr [rip+ws_expect],1
    call ws_expr
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    mov edx,eax
    mov edi,8
    xor esi,esi
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    push rax
    call ws_block
    lea rdi,[rip+ws_kw_else]
    call ws_word
    test eax,eax
    jz .Lws_if_no_else
    mov edi,7
    xor esi,esi
    xor edx,edx
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    push rax
    mov edi,[rip+ws_nrec]
    mov rsi,[rsp+8]
    call ws_patch
    /* Either `else {}` or `else if ... {}`; the latter recurses only
     * after consuming `if`, so branch targets remain fully scoped. */
    lea rdi,[rip+ws_kw_if]
    call ws_word
    test eax,eax
    jz .Lws_if_else_block
    call ws_if
    jmp .Lws_if_else_done
.Lws_if_else_block:
    call ws_block
.Lws_if_else_done:
    mov edi,[rip+ws_nrec]
    pop rsi
    pop rax
    call ws_patch
    dec dword ptr [rip+ws_if_depth]
    ret
.Lws_if_no_else:
    mov edi,[rip+ws_nrec]
    pop rsi
    call ws_patch
    dec dword ptr [rip+ws_if_depth]
    ret

.section .rodata
ws_kw_fn:    .asciz "fn"
ws_kw_let:   .asciz "let"
ws_kw_var:   .asciz "var"
ws_kw_ret:   .asciz "ret"
ws_kw_if:    .asciz "if"
ws_kw_else:  .asciz "else"
ws_kw_while: .asciz "while"
ws_kw_for:   .asciz "for"
ws_kw_break: .asciz "break"
ws_kw_continue: .asciz "continue"
ws_kw_defer214: .asciz "defer"
ws_kw_own214: .asciz "own"
ws_kw_buf214: .asciz "buf"
ws_kw_buf64_214: .asciz "buf64"
.section .bss
.p2align 4
ws_cur:      .skip 8
ws_end:      .skip 8
ws_nrec:     .skip 4
ws_nreg:     .skip 4
ws_nlocal:   .skip 4
ws_ret_tag:  .skip 4
ws_expect:   .skip 4
ws_lasttype: .skip 4
ws_has_ret:  .skip 4
ws_tags:     .skip 65536
ws_records:  .skip 8
ws_locals:   .skip KRU_MAX_LOCALS*24
ws_block_depth: .skip 4
ws_expr_depth: .skip 4
ws_if_depth:   .skip 4
ws_number_value: .skip 8
ws_number_limb: .skip 4
ws_neg_context: .skip 8
ws_strsize: .skip 4
ws_strpool: .skip KRU_MAX_STRING_BYTES
ws_loop_depth: .skip 4
ws_nbreak: .skip 4
ws_for_reserved: .skip 4
ws_loop_heads: .skip 256
ws_loop_breaks: .skip 256
ws_break_records: .skip 32767*4
