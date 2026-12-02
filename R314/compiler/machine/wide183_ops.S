/* R183: source integer expression ladder, directly emitting wide typed
 * Machine operations. These are optimized by the existing R182 native passes.
 * Precedence: primary > multiply/divide/remainder > add/subtract > shifts >
 * comparison > bit-and > bit-xor > bit-or.
 * Checked shifts and division preserve their trapping semantics.
 */
.section .text
ws_shift:
    call ws_add
.ws_shift_again:
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .ws_shift_done
    movzx edx,byte ptr [rax]
    cmp edx,'<'
    je .ws_shift_check
    cmp edx,'>'
    jne .ws_shift_done
.ws_shift_check:
    lea rcx,[rax+1]
    cmp rcx,[rip+ws_end]
    jae .ws_shift_done
    cmp byte ptr [rcx],dl
    jne .ws_shift_done
    add rax,2
    mov [rip+ws_cur],rax
    push rdx
    mov eax,[rip+ws_lasttype]
    push rax
    mov [rip+ws_expect],eax
    call ws_add
    pop rcx
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    mov edx,eax
    pop rdi
    mov r9d,edi
    cmp ecx,1
    je .ws_shift_i32
    cmp ecx,7
    je .ws_shift_i32
    cmp ecx,8
    je .ws_shift_i32
    cmp ecx,4
    je .ws_shift_u32
    cmp ecx,5
    je .ws_shift_u32
    cmp ecx,6
    je .ws_shift_u32
    cmp ecx,2
    je .ws_shift_i64
    cmp ecx,3
    je .ws_shift_u64
    jmp fail_bad
.ws_shift_i32:
    mov edi,22
    cmp r9d,'<'
    je .ws_shift_emit
    mov edi,23
    jmp .ws_shift_emit
.ws_shift_u32:
    mov edi,22
    cmp r9d,'<'
    je .ws_shift_emit
    mov edi,41            /* checked logical u32 SHR */
    jmp .ws_shift_emit
.ws_shift_i64:
    mov edi,29
    cmp r9d,'<'
    je .ws_shift_emit
    mov edi,30
    jmp .ws_shift_emit
.ws_shift_u64:
    mov edi,29
    cmp r9d,'<'
    je .ws_shift_emit
    mov edi,34
.ws_shift_emit:
    pop rsi
    call ws_bin
    jmp .ws_shift_again
.ws_shift_done:
    pop rax
    ret

ws_band:
    call ws_compare
.ws_band_again:
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .ws_band_done
    cmp byte ptr [rax],'&'
    jne .ws_band_done
    cmp byte ptr [rax+1],'&'
    je .ws_band_done
    inc rax
    mov [rip+ws_cur],rax
    mov eax,[rip+ws_lasttype]
    push rax
    mov [rip+ws_expect],eax
    call ws_compare
    pop rcx
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    mov edx,eax
    pop rsi
    mov edi,19
    cmp ecx,2
    je .ws_band_64
    cmp ecx,3
    jne .ws_band_emit
.ws_band_64:
    mov edi,26
.ws_band_emit:
    call ws_bin
    jmp .ws_band_again
.ws_band_done:
    pop rax
    ret

ws_bxor:
    call ws_band
.ws_bxor_again:
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .ws_bxor_done
    cmp byte ptr [rax],'^'
    jne .ws_bxor_done
    inc rax
    mov [rip+ws_cur],rax
    mov eax,[rip+ws_lasttype]
    push rax
    mov [rip+ws_expect],eax
    call ws_band
    pop rcx
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    mov edx,eax
    pop rsi
    mov edi,20
    cmp ecx,2
    je .ws_bxor_64
    cmp ecx,3
    jne .ws_bxor_emit
.ws_bxor_64:
    mov edi,27
.ws_bxor_emit:
    call ws_bin
    jmp .ws_bxor_again
.ws_bxor_done:
    pop rax
    ret

ws_bor:
    call ws_bxor
.ws_bor_again:
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .ws_bor_done
    cmp byte ptr [rax],'|'
    jne .ws_bor_done
    cmp byte ptr [rax+1],'|'
    je .ws_bor_done
    inc rax
    mov [rip+ws_cur],rax
    mov eax,[rip+ws_lasttype]
    push rax
    mov [rip+ws_expect],eax
    call ws_bxor
    pop rcx
    cmp ecx,[rip+ws_lasttype]
    jne fail_bad
    mov edx,eax
    pop rsi
    mov edi,21
    cmp ecx,2
    je .ws_bor_64
    cmp ecx,3
    jne .ws_bor_emit
.ws_bor_64:
    mov edi,28
.ws_bor_emit:
    call ws_bin
    jmp .ws_bor_again
.ws_bor_done:
    pop rax
    ret

/* R187: short-circuit boolean conjunction and disjunction.
 * Each result owns a fresh i32 slot and is canonical (0/1). Both operators
 * branch around the unevaluated RHS; checked traps and putc() in a future
 * expression context must never be evaluated on the skipped path.
 * The parser keeps boolean expression stack state in call frames. */
ws_land:
    call ws_bor
.land_more:
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .land_done
    cmp byte ptr [rax],'&'
    jne .land_done
    cmp byte ptr [rax+1],'&'
    jne .land_done
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    add rax,2
    mov [rip+ws_cur],rax
    /* dest=0; if lhs==0 skip evaluation of rhs */
    mov edi,1
    xor esi,esi
    call ws_const
    push rax                           /* const zero reg */
    mov edi,1
    call ws_newreg
    mov r10d,eax                        /* mutable temp destination */
    pop rdx                            /* zero reg */
    push r10
    mov esi,r10d
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov edx,[rsp+8]                    /* lhs register */
    mov edi,8                          /* BRZ lhs */
    xor esi,esi
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    push rax                           /* branch record index */
    mov dword ptr [rip+ws_expect],1
    call ws_bor
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    /* Canonical rhs: !!rhs, implemented using eq and xor 1. */
    mov esi,eax
    call ws187_truth
    mov edx,eax
    mov esi,[rsp+8]                    /* dest */
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov edi,[rip+ws_nrec]
    pop rsi
    call ws_patch
    pop rax                            /* dest */
    add rsp,8                          /* discard lhs */
    mov dword ptr [rip+ws_lasttype],1
    jmp .land_more
.land_done:
    pop rax
    ret

ws_lor:
    call ws_land
.lor_more:
    push rax
    call ws_skip
    mov rax,[rip+ws_cur]
    cmp rax,[rip+ws_end]
    jae .lor_done
    cmp byte ptr [rax],'|'
    jne .lor_done
    cmp byte ptr [rax+1],'|'
    jne .lor_done
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    add rax,2
    mov [rip+ws_cur],rax
    /* dest=1; BRZ lhs -> rhs, else unconditional jump to after rhs */
    mov edi,1
    mov esi,1
    call ws_const
    push rax
    mov edi,1
    call ws_newreg
    mov r10d,eax
    pop rdx
    push r10
    mov edi,11
    mov esi,r10d
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov edx,[rsp+8]
    mov edi,8
    xor esi,esi
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    push rax                           /* conditional branch record */
    mov edi,7
    xor esi,esi
    xor edx,edx
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    push rax                           /* skip-RHS jump record */
    mov edi,[rip+ws_nrec]
    mov rsi,[rsp+8]
    call ws_patch                       /* branch to start of rhs */
    mov dword ptr [rip+ws_expect],1
    call ws_land
    cmp dword ptr [rip+ws_lasttype],1
    jne fail_bad
    mov esi,eax
    call ws187_truth
    mov edx,eax
    mov esi,[rsp+16]                   /* dest */
    mov edi,11
    xor ecx,ecx
    xor r8d,r8d
    call ws_emit
    mov edi,[rip+ws_nrec]
    pop rsi
    call ws_patch                      /* jump over rhs */
    add rsp,8                          /* discard branch index */
    pop rax                            /* dest */
    add rsp,8                          /* discard lhs */
    mov dword ptr [rip+ws_lasttype],1
    jmp .lor_more
.lor_done:
    pop rax
    ret

/* Input esi=truthy i32 wide register; returns a canonical 0/1 new reg. */
ws187_truth:
    push rsi
    mov edi,1
    xor esi,esi
    call ws_const
    mov edx,eax
    pop rsi
    mov edi,14                         /* Eq32 value==0 */
    mov ecx,1
    call ws_bin
    push rax
    mov edi,1
    mov esi,1
    call ws_const
    mov edx,eax
    pop rsi
    mov edi,20                         /* xor 1 */
    mov ecx,1
    call ws_bin
    mov dword ptr [rip+ws_lasttype],1
    ret

ws_expr:
    jmp ws_lor
