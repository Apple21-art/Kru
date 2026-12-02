/* First-party Kru demand-pack v3 loader. Linux x86-64, no libc.
 * Catalog is a developer-generated, trusted assembly include. Never obtain a
 * trust root from argv or the input file. See docs/pack164-loader.md. */
.intel_syntax noprefix
.include "compiler/pack164/catalog.inc"
.text
.global _start
_start:
    mov r12,rsp
    mov rax,[r12]
    cmp rax,3
    jb .Lfail
    cmp rax,9
    ja .Lfail
    mov rsi,[r12+16]
    lea rdi,[rip+.Lemit_option]
    call .Lstring_equal
    test eax,eax
    jz .Lrun_args
    cmp qword ptr [r12],4
    jne .Lfail
    mov byte ptr [rip+.Lemit],1
    mov rdi,[r12+24]
    mov [rip+.Lpath],rdi
    mov rdi,[r12+32]
    call .Lselect
    mov [rip+.Lselected],rax
    jmp .Lopen
.Lrun_args:
    mov rax,[r12+16]
    mov [rip+.Lpath],rax
    mov rdi,[r12+24]
    call .Lselect
    mov [rip+.Lselected],rax
    mov r13,[r12]
    sub r13,3
    mov [rip+.Lnargs],r13
    xor r14d,r14d
.Lparse_args:
    cmp r14,r13
    jae .Lopen
    mov rdi,[r12+r14*8+32]
    call .Ldecimal
    lea rdx,[rip+.Largs]
    mov [rdx+r14*8],rax
    inc r14
    jmp .Lparse_args
.Lopen:
    mov eax,2              /* open, RDONLY|CLOEXEC|NOFOLLOW|NONBLOCK */
    mov rdi,[rip+.Lpath]
    mov esi,0xa0800              /* NONBLOCK permits rejecting hostile FIFOs */
    xor edx,edx
    syscall
    test rax,rax
    js .Lfail
    mov [rip+.Lfd],rax
    mov rdi,rax
    lea rsi,[rip+.Lstat]
    mov eax,5                     /* fstat on opened descriptor */
    syscall
    test rax,rax
    jnz .Lfail
    mov eax,[rip+.Lstat+24]
    and eax,0xf000
    cmp eax,0x8000
    jne .Lfail
    mov rax,[rip+.Lstat+48]
    cmp rax,[rip+.Lpack_header+48]
    jne .Lfail
    lea rsi,[rip+.Lheader_copy]
    mov edx,64
    xor r10d,r10d
    call .Lpread_exact
    lea rsi,[rip+.Lheader_copy]
    lea rdi,[rip+.Lpack_header]
    mov ecx,8
    repe cmpsq
    jne .Lfail
    /* Check the pinned format as well: fail closed on invalid build inputs. */
    mov rax,0x3436314b5055524b
    cmp [rip+.Lpack_header],rax
    jne .Lfail
    cmp dword ptr [rip+.Lpack_header+8],3
    jne .Lfail
    mov eax,[rip+.Lpack_header+12]
    test eax,eax
    jz .Lfail
    cmp eax,256
    ja .Lfail
    mov [rip+.Lcount],eax
    cmp [rip+.Lpack_header+20],eax
    jae .Lfail
    mov ecx,[rip+.Lpack_header+16]
    cmp ecx,eax
    jb .Lfail
    cmp ecx,256
    ja .Lfail
    lea edx,[rcx-1]
    test ecx,edx
    jnz .Lfail
    bsr ecx,ecx
    mov [rip+.Ldepth],ecx
    mov edx,2
    cmp ecx,edx
    cmovb edx,ecx
    mov [rip+.Lbottom],edx
    sub ecx,edx
    mov [rip+.Lupper],ecx
    cmp qword ptr [rip+.Lpack_header+24],64
    jne .Lfail
    shl rax,6
    add rax,64
    cmp [rip+.Lpack_header+32],rax
    jne .Lfail
    mov edx,[rip+.Lcount]
    add edx,3
    shr edx,2
    mov [rip+.Lgroups],edx
    /* No front proof table: first payload starts at directory end. */
    cmp [rip+.Lpack_header+40],rax
    jne .Lfail
    cmp rax,[rip+.Lpack_header+48]
    ja .Lfail
    mov rsi,[rip+.Lpack_header+56]
    test rsi,rsi
    jz .Lfail
    cmp rsi,4194304
    ja .Lfail
    mov rax,[rip+.Lselected]
    test rax,rax                /* panic is never an external root */
    jz .Lfail
    cmp eax,[rip+.Lcount]
    jae .Lfail
    cmp rax,255
    ja .Lfail
    mov [rip+.Lbudget],rsi
    mov eax,[rip+.Ldepth]
    shl eax,5
    add rsi,rax
    add rsi,4095
    and rsi,-4096
    mov [rip+.Lmapsize],rsi
    xor edi,edi
    mov edx,3                    /* anonymous private RW, never RWX */
    mov r10d,34
    mov r8,-1
    xor r9d,r9d
    mov eax,9
    syscall
    cmp rax,-4095
    jae .Lfail
    mov [rip+.Larena],rax
    mov edi,[rip+.Lselected]
    call .Lload
    mov ecx,[rip+.Lselected]
    lea rdx,[rip+.Ltags]
    movzx eax,byte ptr [rdx+rcx]
    cmp eax,1
    jb .Lfail
    cmp eax,4
    ja .Lfail
    lea rdx,[rip+.Lhigh_tags]
    cmp byte ptr [rdx+rcx],0
    jne .Lfail
    lea rdx,[rip+.Larities]
    movzx eax,byte ptr [rdx+rcx]
    cmp byte ptr [rip+.Lemit],0
    jne .Lemit_arity
    cmp rax,[rip+.Lnargs]
    jne .Lfail
    jmp .Lcompact_closure
.Lemit_arity:
    cmp eax,1
    ja .Lfail
.Lcompact_closure:
    call .Lcompact
    /* Drop every full metadata/scratch page before RX, for run and emit. */
    mov rsi,[rip+.Lused]
    add rsi,4095
    and rsi,-4096
    mov rdx,[rip+.Lmapsize]
    sub rdx,rsi
    jz .Ltrim_done
    mov rdi,[rip+.Larena]
    add rdi,rsi
    mov [rip+.Lmapsize],rsi
    mov rsi,rdx
    mov eax,11
    syscall
    test rax,rax
    jnz .Lfail
.Ltrim_done:
.Lprotect:
    mov eax,3
    mov rdi,[rip+.Lfd]
    syscall
    mov eax,10
    mov rdi,[rip+.Larena]
    mov rsi,[rip+.Lmapsize]
    mov edx,5                    /* whole closure becomes RX together */
    syscall
    test rax,rax
    jnz .Lfail
    cmp byte ptr [rip+.Lemit],0
    jne .Lemit_elf
    mov ecx,[rip+.Lselected]
    lea rax,[rip+.Lcodes]
    mov rax,[rax+rcx*8]
    mov rdi,[rip+.Largs]
    mov rsi,[rip+.Largs+8]
    mov rdx,[rip+.Largs+16]
    mov rcx,[rip+.Largs+24]
    mov r8,[rip+.Largs+32]
    mov r9,[rip+.Largs+40]
    call rax
    mov [rip+.Lresult],rax       /* full actual native RAX, no conversion */
    lea rsi,[rip+.Lresult]
    mov edx,8
    call .Lwrite_all
    jmp .Lsuccess

/* A frame owns its untrusted directory entry throughout recursive loads.
 * r12=id, r13=copied block, r14=code, r15=fixup/proof index, rbx=entry.
 * Nonzero state means a fully authenticated stencil has an address reserved;
 * state 2 additionally means all its fixups are complete. Cycles use state1. */
.Lload:
    push rbp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp,104
    mov r12d,edi
    lea rax,[rip+.Lstates]
    cmp byte ptr [rax+r12],0
    jne .Lload_done
    mov rbx,rsp
    mov rsi,rbx
    mov edx,64
    mov r10,r12
    shl r10,6
    add r10,64
    call .Lpread_exact
    mov rax,[rbx]
    cmp rax,[rip+.Lpack_header+40]
    jb .Lfail
    test al,15
    jnz .Lfail
    mov edx,[rbx+8]
    test edx,edx
    jz .Lfail
    cmp edx,65536
    ja .Lfail
    add rax,rdx
    jc .Lfail
    cmp rax,[rip+.Lpack_header+48]
    ja .Lfail
    mov eax,[rbx+20]
    shl rax,3
    add rax,16
    cmp eax,[rbx+16]
    jne .Lfail
    cmp rax,65536
    ja .Lfail
    mov ecx,[rbx+12]
    test ecx,ecx
    jz .Lfail
    add rax,rcx
    /* Full block is payload + bottom proof + optional anchor upper path.
     * Flags are exactly bit1 or zero; both unused u64 slots remain zero. */
    mov ecx,[rbx+36]
    test ecx,-3
    jnz .Lfail
    mov ecx,[rip+.Lbottom]
    shl rcx,5
    add rax,rcx
    test dword ptr [rbx+36],2
    jz .Llength_done
    mov ecx,[rip+.Lupper]
    shl rcx,5
    add rax,rcx
.Llength_done:
    cmp rax,rdx
    jne .Lfail
    cmp dword ptr [rbx+24],16
    ja .Lfail
    mov rax,[rbx+48]
    or rax,[rbx+56]
    jnz .Lfail
    /* Proof offsets describe byte strings, intentionally possibly unaligned.
     * Never cast them to executable or native file-backed pointers. */
    mov rax,[rbx+40]
    cmp rax,[rip+.Lpack_header+40]
    jb .Lfail
    mov ecx,[rip+.Lupper]
    shl rcx,5
    add rax,rcx
    jc .Lfail
    cmp rax,[rip+.Lpack_header+48]
    ja .Lfail
    mov rdx,[rbx]
    mov ecx,[rbx+8]
    add rdx,rcx                 /* bounded full block end, checked above */
    test dword ptr [rbx+36],2
    jz .Lnonanchor_pointer
    cmp rax,rdx                /* anchor upper pointer is exact block tail */
    jne .Lfail
    jmp .Lpointer_done
.Lnonanchor_pointer:
    cmp rax,[rbx]               /* disjoint from whole own block */
    jbe .Lpointer_done
    cmp [rbx+40],rdx
    jb .Lfail
.Lpointer_done:
    test r12d,r12d
    jnz .Lordinary_abi
    mov eax,[rbx+24]
    or eax,[rbx+28]
    or eax,[rbx+32]
    jnz .Lfail
    jmp .Lreserve
.Lordinary_abi:
    mov eax,[rbx+28]
    sub eax,1
    cmp eax,5
    ja .Lfail
    cmp dword ptr [rbx+32],6
    ja .Lfail
.Lreserve:
    mov eax,[rbx+16]
    add eax,[rbx+12]            /* permanent payload only; proofs transient */
    add rax,15
    and rax,-16
    mov rcx,[rip+.Lused]
    add rax,rcx
    jc .Lfail
    cmp rax,[rip+.Lbudget]
    ja .Lfail
    mov [rip+.Lused],rax
    mov r13,[rip+.Larena]
    add r13,rcx
    mov eax,[rbx+16]
    add eax,[rbx+12]
    mov edx,[rip+.Lbottom]
    shl edx,5
    add eax,edx
    lea rdx,[r13+rax]
    mov [rsp+72],rdx           /* private upper proof destination */
    mov edx,eax                /* payload + bottom always copied */
    test dword ptr [rbx+36],2
    jz .Lblock_read
    mov eax,r12d
    shr eax,2
    lea rcx,[rip+.Lelf_copy]
    cmp byte ptr [rcx+rax],0
    jne .Lblock_read           /* cached anchor omits its upper bytes */
    mov edx,[rbx+8]            /* uncached anchor: one contiguous pread */
.Lblock_read:
    mov rsi,r13
    mov r10,[rbx]
    call .Lpread_exact
    mov rax,0x343631304b42524b
    cmp [r13],rax
    jne .Lfail
    cmp [r13+8],r12d
    jne .Lfail
    cmp dword ptr [r13+12],0
    jne .Lfail
    mov eax,[rbx+16]
    lea r14,[r13+rax]
    /* Leaf SHA256(0 || id || exact entry || block through code end). */
    mov byte ptr [rsp+80],0
    mov [rsp+81],r12d
    lea rdi,[rip+.Lsha_ctx]
    call kru_sha256_init
    lea rsi,[rsp+80]
    mov edx,5
    call .Lhash_update
    mov rsi,rbx
    mov edx,64
    call .Lhash_update
    mov rsi,r13
    mov edx,[rbx+16]
    add edx,[rbx+12]
    call .Lhash_update
    lea rdi,[rip+.Lsha_ctx]
    lea rsi,[rip+.Ldigest]
    call kru_sha256_final
    xor r15d,r15d
.Lproof:
    cmp r15d,[rip+.Lbottom]
    jae .Lbottom_done
    mov eax,[rbx+12]
    lea rdx,[r14+rax]
    mov eax,r15d
    shl eax,5
    add rdx,rax
    lea rsi,[rip+.Ldigest]
    mov eax,r12d
    mov ecx,r15d
    shr eax,cl
    test al,1
    jz .Lproof_ordered
    xchg rsi,rdx
.Lproof_ordered:
    lea rdi,[rip+.Lnode+1]
    mov ecx,4
    rep movsq
    mov rsi,rdx
    mov ecx,4
    rep movsq
    lea rdi,[rip+.Lsha_ctx]
    call kru_sha256_init
    lea rsi,[rip+.Lnode]
    mov edx,65
    call .Lhash_update
    lea rdi,[rip+.Lsha_ctx]
    lea rsi,[rip+.Ldigest]
    call kru_sha256_final
    inc r15d
    jmp .Lproof
.Lbottom_done:
    /* Every payload was copied and hashed above. A verified group commitment
     * only saves its upper path; it never authenticates another payload. */
    mov eax,r12d
    shr eax,2
    lea rdx,[rip+.Lelf_copy]       /* valid bits, dead before ELF emission */
    cmp byte ptr [rdx+rax],0
    je .Lupper_read
    shl eax,5
    lea rdi,[rip+.Lnew_codes]      /* 64 group roots, dead before compact */
    add rdi,rax
    lea rsi,[rip+.Ldigest]
    mov ecx,4
    repe cmpsq
    jne .Lfail
    jmp .Lproof_done
.Lupper_read:
    shl eax,5
    lea rdi,[rip+.Lnew_codes]
    add rdi,rax
    lea rsi,[rip+.Ldigest]
    mov ecx,4
    rep movsq                     /* tentative root; valid only after proof */
    test dword ptr [rbx+36],2
    jnz .Lupper_proof          /* anchor upper was copied with its block */
    mov r10,[rbx+40]
    mov rsi,[rsp+72]
    mov edx,[rip+.Lupper]
    shl edx,5
    call .Lpread_exact
.Lupper_proof:
    cmp r15d,[rip+.Ldepth]
    jae .Lupper_done
    mov eax,r15d
    sub eax,[rip+.Lbottom]
    shl eax,5
    mov rdx,[rsp+72]
    add rdx,rax
    lea rsi,[rip+.Ldigest]
    mov eax,r12d
    mov ecx,r15d
    shr eax,cl
    test al,1
    jz .Lupper_ordered
    xchg rsi,rdx
.Lupper_ordered:
    lea rdi,[rip+.Lnode+1]
    mov ecx,4
    rep movsq
    mov rsi,rdx
    mov ecx,4
    rep movsq
    lea rdi,[rip+.Lsha_ctx]
    call kru_sha256_init
    lea rsi,[rip+.Lnode]
    mov edx,65
    call .Lhash_update
    lea rdi,[rip+.Lsha_ctx]
    lea rsi,[rip+.Ldigest]
    call kru_sha256_final
    inc r15d
    jmp .Lupper_proof
.Lupper_done:
    lea rsi,[rip+.Ldigest]
    lea rdi,[rip+.Lpack_root]
    mov ecx,4
    repe cmpsq
    jne .Lfail
    mov eax,r12d
    shr eax,2
    lea rdx,[rip+.Lelf_copy]
    mov byte ptr [rdx+rax],1
.Lproof_done:
    /* Check every relocation before reserving a publicly usable address. */
    xor r15d,r15d
    mov qword ptr [rsp+64],0
.Lcheck_fixups:
    cmp r15d,[rbx+20]
    jae .Lpublish_address
    mov eax,[r13+r15*8+16]
    cmp rax,[rsp+64]
    jb .Lfail
    add rax,4
    mov ecx,[rbx+12]
    cmp rax,rcx
    ja .Lfail
    mov [rsp+64],rax
    mov eax,[r13+r15*8+20]
    cmp eax,[rip+.Lcount]
    jae .Lfail
    inc r15d
    jmp .Lcheck_fixups
.Lpublish_address:
    lea rax,[rip+.Lcodes]
    mov [rax+r12*8],r14
    lea rax,[rip+.Lblocks]
    mov [rax+r12*8],r13
    lea rax,[rip+.Lcode_sizes]
    mov edx,[rbx+12]
    mov [rax+r12*4],edx
    lea rax,[rip+.Lfixup_counts]
    mov edx,[rbx+20]
    mov [rax+r12*4],edx
    mov edx,[rip+.Lloaded]
    cmp edx,256
    jae .Lfail
    lea rax,[rip+.Lorder]
    mov [rax+rdx*4],r12d
    inc edx
    mov [rip+.Lloaded],edx
    lea rax,[rip+.Larities]
    mov edx,[rbx+24]
    mov [rax+r12],dl
    lea rax,[rip+.Ltags]
    mov edx,[rbx+28]
    mov [rax+r12],dl
    lea rax,[rip+.Lhigh_tags]
    mov edx,[rbx+32]
    mov [rax+r12],dl
    lea rax,[rip+.Lstates]
    mov byte ptr [rax+r12],1
    xor r15d,r15d
.Lpatch_fixups:
    cmp r15d,[rbx+20]
    jae .Lload_complete
    mov edi,[r13+r15*8+20]
    call .Lload
    mov edx,[r13+r15*8+20]
    lea rax,[rip+.Lcodes]
    mov rax,[rax+rdx*8]
    mov edx,[r13+r15*8+16]
    lea rcx,[r14+rdx+4]
    sub rax,rcx
    movsxd rcx,eax
    cmp rax,rcx
    jne .Lfail
    mov [r14+rdx],eax
    inc r15d
    jmp .Lpatch_fixups
.Lload_complete:
    lea rax,[rip+.Lstates]
    mov byte ptr [rax+r12],2
.Lload_done:
    add rsp,104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

/* Emit only aligned code, with three passes over authenticated loaded data.
 * First reserve every compact address, then repatch ALL old code while every
 * old fixup table is intact, then move in original allocation order. Since
 * code-only prefixes cannot exceed their old block prefixes, each move is
 * downward and cannot overwrite any later source block. Forward rep movsb is
 * therefore memmove-safe, even when an individual code region overlaps. */
.Lcompact:
    xor r12d,r12d
    xor r15d,r15d
.Lcompact_addresses:
    cmp r12d,[rip+.Lloaded]
    jae .Lcompact_addresses_done
    lea rax,[rip+.Lorder]
    mov r13d,[rax+r12*4]
    lea rax,[rip+.Lstates]
    cmp byte ptr [rax+r13],2
    jne .Lfail
    mov rax,[rip+.Larena]
    add rax,r15
    lea rdx,[rip+.Lnew_codes]
    mov [rdx+r13*8],rax
    lea rax,[rip+.Lcode_sizes]
    mov eax,[rax+r13*4]
    add rax,15
    and rax,-16
    add r15,rax
    jc .Lfail
    cmp r15,[rip+.Lbudget]
    ja .Lfail
    inc r12d
    jmp .Lcompact_addresses
.Lcompact_addresses_done:
    mov [rip+.Lcompact_used],r15
    xor r12d,r12d
.Lcompact_repatch:
    cmp r12d,[rip+.Lloaded]
    jae .Lcompact_repatch_done
    lea rax,[rip+.Lorder]
    mov r13d,[rax+r12*4]
    lea rax,[rip+.Lblocks]
    mov rbx,[rax+r13*8]
    lea rax,[rip+.Lcodes]
    mov r14,[rax+r13*8]
    lea r11,[rip+.Lnew_codes]
    mov r15,[r11+r13*8]
    lea rax,[rip+.Lfixup_counts]
    mov r8d,[rax+r13*4]
    xor r9d,r9d
.Lcompact_repatch_edge:
    cmp r9d,r8d
    jae .Lcompact_repatch_next
    mov edx,[rbx+r9*8+16]
    mov ecx,[rbx+r9*8+20]
    mov rax,[r11+rcx*8]
    lea rcx,[r15+rdx+4]
    sub rax,rcx
    movsxd rcx,eax
    cmp rax,rcx
    jne .Lfail
    mov [r14+rdx],eax
    inc r9d
    jmp .Lcompact_repatch_edge
.Lcompact_repatch_next:
    inc r12d
    jmp .Lcompact_repatch
.Lcompact_repatch_done:
    xor r12d,r12d
.Lcompact_move:
    cmp r12d,[rip+.Lloaded]
    jae .Lcompact_done
    lea rax,[rip+.Lorder]
    mov r13d,[rax+r12*4]
    lea rax,[rip+.Lcodes]
    mov rsi,[rax+r13*8]
    lea rdx,[rip+.Lnew_codes]
    mov rdi,[rdx+r13*8]
    cmp rdi,rsi
    ja .Lfail
    mov [rax+r13*8],rdi
    lea rax,[rip+.Lcode_sizes]
    mov ecx,[rax+r13*4]
    mov edx,ecx
    rep movsb
    neg edx
    and edx,15
    mov ecx,edx
    xor eax,eax
    rep stosb                   /* deterministic zero alignment padding */
    inc r12d
    jmp .Lcompact_move
.Lcompact_done:
    mov rax,[rip+.Lcompact_used]
    mov [rip+.Lused],rax
    ret

.Lhash_update:
    sub rsp,8
    lea rdi,[rip+.Lsha_ctx]
    call kru_sha256_update
    test eax,eax
    jz .Lfail
    add rsp,8
    ret

/* pread exact(rsi=destination, rdx=count, r10=file offset).
 * Retry EINTR; reject EOF, all other errors, or impossible oversized reads. */
.Lpread_exact:
    test rdx,rdx
    jz .Lpread_done
.Lpread_loop:
    mov eax,17
    mov rdi,[rip+.Lfd]
    syscall
    cmp rax,-4
    je .Lpread_loop
    test rax,rax
    jle .Lfail
    cmp rax,rdx
    ja .Lfail
    add rsi,rax
    add r10,rax
    sub rdx,rax
    jnz .Lpread_loop
.Lpread_done:
    ret

.Lwrite_all:
    mov eax,1
    mov edi,1
    syscall
    cmp rax,-4
    je .Lwrite_all
    test rax,rax
    jle .Lfail
    cmp rax,rdx
    ja .Lfail
    add rsi,rax
    sub rdx,rax
    jnz .Lwrite_all
    ret

.Lselect:
.ifdef kru_pack_bound_selectors
    /* Numeric selectors carry the complete catalog root. Public names are
     * resolved against the trusted table baked into this loader. */
    mov r10,rdi
    lea rsi,[rip+.Lpack_catalog_id]
    mov ecx,64
    repe cmpsb
    jne .Lselect_name
    cmp byte ptr [rdi],':'
    jne .Lselect_name
    inc rdi
    jmp .Ldecimal
.Lselect_name:
    xor r8d,r8d
    mov r9d,kru_pack_public_count
    lea r11,[rip+.Lpack_public]
.Lselect_probe:
    cmp r8d,r9d
    jae .Lbad_selector
    lea edx,[r8+r9]
    shr edx,1
    movsxd rsi,dword ptr [r11+rdx*8]
    add rsi,r11
    mov rdi,r10
.Lselect_cmp:
    mov al,[rdi]
    cmp al,[rsi]
    jb .Lselect_left
    ja .Lselect_right
    inc rdi
    inc rsi
    test al,al
    jnz .Lselect_cmp
    mov eax,dword ptr [r11+rdx*8+4]
    ret
.Lselect_left:
    mov r9d,edx
    jmp .Lselect_probe
.Lselect_right:
    lea r8d,[rdx+1]
    jmp .Lselect_probe
.Lbad_selector:
    lea rsi,[rip+.Lselector_error]
    mov edx,.Lselector_error_end-.Lselector_error
    jmp .Lfail_message
.endif
.Ldecimal:
    xor eax,eax
    mov ecx,10
    cmp byte ptr [rdi],0
    je .Lfail
.Ldecimal_loop:
    movzx r8d,byte ptr [rdi]
    test r8b,r8b
    jz .Ldecimal_done
    sub r8d,48
    cmp r8d,9
    ja .Lfail
    mul rcx
    test rdx,rdx
    jnz .Lfail
    add rax,r8
    jc .Lfail
    inc rdi
    jmp .Ldecimal_loop
.Ldecimal_done:
    ret

.Lstring_equal:
    mov al,[rdi]
    cmp al,[rsi]
    jne .Lstring_no
    inc rdi
    inc rsi
    test al,al
    jnz .Lstring_equal
    mov eax,1
    ret
.Lstring_no:
    xor eax,eax
    ret

.Lemit_elf:
    lea rdi,[rip+.Lelf_copy]
    lea rsi,[rip+.Lelf_template]
    mov ecx,512/8
    rep movsq
    mov rax,[rip+.Lused]
    add rax,512
    mov [rip+.Lelf_copy+96],rax
    mov [rip+.Lelf_copy+104],rax
    mov ecx,[rip+.Lselected]
    lea rax,[rip+.Lcodes]
    mov rax,[rax+rcx*8]
    sub rax,[rip+.Larena]
    add rax,512-(176+9)          /* call starts180, next instruction185 */
    mov [rip+.Lelf_copy+181],eax
    lea rsi,[rip+.Lelf_copy]
    mov edx,512
    call .Lwrite_all
    mov rsi,[rip+.Larena]
    mov rdx,[rip+.Lused]
    call .Lwrite_all
.Lsuccess:
    xor edi,edi
    mov eax,60
    syscall
.Lfail:
    lea rsi,[rip+.Lerror]
    mov edx,.Lerror_end-.Lerror
.Lfail_message:
    mov eax,1
    mov edi,2
    syscall
    mov eax,60
    mov edi,1
    syscall

.section .rodata
.Lemit_option: .asciz "--emit"
.Lerror: .ascii "pack164: rejected\n"
.Lerror_end:
.ifdef kru_pack_bound_selectors
.Lselector_error: .ascii "pack164: use a public name or CATALOG-ID:ID\n"
.Lselector_error_end:
.endif
.balign 8
.Lelf_template:
    .byte 0x7f,0x45,0x4c,0x46,2,1,1,0
    .zero 8
    .short 3,62
    .long 1
    .quad 176
    .quad 64,0
    .long 0
    .short 64,56,2,0,0,0
    .long 1,5
    .quad 0,0,0,0,0,4096
    .long 0x6474e551,6
    .quad 0,0,0,0,0,16
    /* Linux argc -> rdi, call scalar entry, exit(low32 RAX). */
    .byte 0x48,0x8b,0x3c,0x24,0xe8
    .long 0
    .byte 0x89,0xc7,0xb8
    .long 60
    .byte 0x0f,0x05
    .zero 512-(.-.Lelf_template)
.data
.Lnode: .byte 1
    .zero 64
.bss
.balign 16
.Lsha_ctx: .skip 112
.Ldigest: .skip 32
.Lheader_copy: .skip 64
.Lstat: .skip 144
.Lelf_copy: .skip 512
.Lcodes: .skip 256*8
.Lnew_codes: .skip 256*8
.Lblocks: .skip 256*8
.Lcode_sizes: .skip 256*4
.Lfixup_counts: .skip 256*4
.Lorder: .skip 256*4
.Lstates: .skip 256
.Larities: .skip 256
.Ltags: .skip 256
.Lhigh_tags: .skip 256
.Largs: .skip 48
.Lpath: .skip 8
.Lfd: .skip 8
.Larena: .skip 8
.Lused: .skip 8
.Lbudget: .skip 8
.Lmapsize: .skip 8
.Lselected: .skip 8
.Lnargs: .skip 8
.Lresult: .skip 8
.Lcompact_used: .skip 8
.Lcount: .skip 4
.Ldepth: .skip 4
.Lbottom: .skip 4
.Lupper: .skip 4
.Lgroups: .skip 4
.Lloaded: .skip 4
.Lemit: .skip 1
.include "compiler/native_driver/sha256.S"
.section .note.GNU-stack,"",@progbits
