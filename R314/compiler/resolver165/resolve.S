/* Complete R165 import resolver. Linux x86-64 syscalls only.
 * resolver INSTALL_ROOT INPUT.kru -> complete resolved source on stdout.
 * Exit 2: syntax/cycle/published source, output, or module cap. Exit 3: I/O/path.
 * Sources are private checked snapshots. No output is written until DFS succeeds.
 */
.intel_syntax noprefix
.global _start
.equ CAP,16777216
.equ REWRITE_INITIAL,65536
.equ MSIZE,96
.equ MPATH,0
.equ MNS,8
.equ MKIND,16
.equ MSTATE,24
.equ MDATA,32
.equ MLEN,40
.equ MPOS,48
.equ MALIAS,56
.equ MLAST,64
.equ MFD,72
.equ MCHILD,80
.section .text
_start:
    cmp qword ptr [rsp],3
    jne fail3
    mov r12,[rsp+16]
    mov r13,[rsp+24]
    /* Explicit opt-out for compiler developers with local library edits. */
    lea r15,[rsp+40]
.Lstdlib_env:
    mov rdi,[r15]
    test rdi,rdi
    jz .Lstdlib_env_done
    lea rsi,[rip+stdlib_dev_option]
    call streq
    test eax,eax
    jnz .Lstdlib_dev
    add r15,8
    jmp .Lstdlib_env
.Lstdlib_dev:
    mov byte ptr [rip+stdlib_dev],1
.Lstdlib_env_done:
    /* SIGPIPE ignored: failed pipes follow the documented I/O exit. */
    sub rsp,32
    mov qword ptr [rsp],1
    mov qword ptr [rsp+8],0
    mov qword ptr [rsp+16],0
    mov qword ptr [rsp+24],0
    mov eax,13
    mov edi,13
    mov rsi,rsp
    xor edx,edx
    mov r10d,8
    syscall
    test rax,rax
    js fail3
    add rsp,32
    mov edi,CAP+4096
    call map
    mov [rip+outbuf],rax
    mov edi,REWRITE_INITIAL
    call map
    mov [rip+bufa],rax
    mov qword ptr [rip+bufa_size],REWRITE_INITIAL
    mov edi,REWRITE_INITIAL
    call map
    mov [rip+bufb],rax
    mov qword ptr [rip+bufb_size],REWRITE_INITIAL
    mov rdi,r12
    call safe_open
    cmp edx,2
    jne fail3
    mov ebx,eax
    mov edi,eax
    call fd_path
    mov [rip+install],rax
    mov edi,ebx
    call closefd
    mov rdi,[rip+install]
    lea rsi,[rip+s_stdlib]
    call join_path
    mov [rip+stdlib_root],rax
    /* Root permits symlinked ancestor directories, but never a final symlink. */
    mov eax,257
    mov edi,-100
    mov rsi,r13
    mov edx,0x20800
    xor r10d,r10d
    syscall
    test rax,rax
    js fail3
    mov ebx,eax
    mov edi,eax
    call fd_path
    mov r12,rax
    mov rdi,rax
    call dirname
    mov [rip+project],rax
    mov edi,ebx
    xor esi,esi
    lea rdx,[rip+empty]
    call register_module
    mov r12,rax
    mov rdi,rax
    call has_import
    test eax,eax
    jnz root_import_layout
    mov rdi,[r12+MDATA]
    mov rsi,[r12+MLEN]
    call append
    jmp publish
root_import_layout:
    /* Conventional src/main.kru with sibling libs/. */
    mov rdi,[rip+project]
    call basename
    cmp dword ptr [rax],0x00637273
    jne root_layout_done
    mov rdi,[rip+project]
    call dirname
    mov r14,rax
    mov rdi,rax
    lea rsi,[rip+s_libs]
    call join_path
    mov rdi,rax
    call safe_open
    test eax,eax
    js root_layout_done
    mov edi,eax
    cmp edx,2
    jne root_layout_close
    mov [rip+project],r14
root_layout_close:
    call closefd
root_layout_done:
root_resolve:
    mov rdi,r12
    call resolve
publish:
    mov rsi,[rip+outbuf]
    mov rdx,[rip+outlen]
write_more:
    test rdx,rdx
    jz success
    mov eax,1
    mov edi,1
    syscall
    cmp rax,-4
    je write_more
    test rax,rax
    jle fail3
    add rsi,rax
    sub rdx,rax
    jmp write_more
success:
    xor edi,edi
    jmp terminate
/* Keep the public import diagnostics while publishing nothing to stdout. */
.macro IMPORT_DIAG label, message
\label:
    lea rsi,[rip+\label\()_text]
    mov edx,\label\()_end-\label\()_text
    jmp report_import_error
.pushsection .rodata
\label\()_text: .ascii "Kru: \message\n"
\label\()_end:
.popsection
.endm
IMPORT_DIAG missing_import,"import module not found (check module path and spelling)"
IMPORT_DIAG bad_import,"unsupported import"
IMPORT_DIAG reserved_alias,"reserved import alias"
IMPORT_DIAG duplicate_alias,"duplicate import alias"
IMPORT_DIAG alias_conflict,"declaration conflicts with import alias"
IMPORT_DIAG namespace_conflict,"a function cannot declare another library's namespace"
IMPORT_DIAG import_cycle,"import cycle"
IMPORT_DIAG module_limit,"maximum 256 resolved source modules exceeded"
IMPORT_DIAG stdlib_hash_mismatch,"stdlib snapshot SHA-256 pin mismatch"
report_import_error:
    mov eax,1
    mov edi,2
    syscall
fail2:
    mov edi,2
    jmp terminate
fail3:
    mov eax,1
    mov edi,2
    lea rsi,[rip+resolver_io_text]
    mov edx,resolver_io_text_end-resolver_io_text
    syscall
    mov edi,3
terminate:
    mov eax,60
    syscall

.section .rodata
resolver_io_text: .ascii "Kru: import resolver could not read or validate a file or module path\n"
resolver_io_text_end:
.section .text
/* Anonymous allocation touches only the bytes actually used. */
map:
    mov rsi,rdi
    mov eax,9
    xor edi,edi
    mov edx,3
    mov r10d,0x4022
    mov r8,-1
    xor r9d,r9d
    syscall
    cmp rax,-4095
    jae fail3
    ret
alloc:
    add rdi,15
    jc fail3
    and rdi,-16
    mov rax,[rip+heapcur]
    mov rdx,rax
    add rdx,rdi
    jc fail3
    cmp rdx,[rip+heapend]
    jbe alloc_have
    push rdi
    cmp rdi,1048576
    jae alloc_size
    mov edi,1048576
alloc_size:
    push rdi
    call map
    pop rcx
    lea rdx,[rax+rcx]
    mov [rip+heapend],rdx
    pop rdi
    lea rdx,[rax+rdi]
alloc_have:
    mov [rip+heapcur],rdx
    ret
strlen:
    xor eax,eax
strlen_loop:
    cmp byte ptr [rdi+rax],0
    je strlen_end
    inc rax
    jmp strlen_loop
strlen_end:
    ret
/* dup_range(rdi bytes,rsi length), NUL terminated. */
dup_range:
    push rbx
    push r12
    mov rbx,rdi
    mov r12,rsi
    lea rdi,[rsi+1]
    call alloc
    mov rdi,rax
    mov rsi,rbx
    mov rcx,r12
    rep movsb
    mov byte ptr [rdi],0
    pop r12
    pop rbx
    ret
strdup:
    push rdi
    call strlen
    mov rsi,rax
    pop rdi
    jmp dup_range
/* Equality of terminated strings. */
streq:
    xor eax,eax
streq_loop:
    mov dl,[rdi]
    cmp dl,[rsi]
    jne streq_end
    test dl,dl
    jz streq_yes
    inc rdi
    inc rsi
    jmp streq_loop
streq_yes:
    inc eax
streq_end:
    ret
/* Concatenate terminated strings, optionally inserting / or ::. */
join_path:
    mov edx,1
    jmp concat
join_ns:
    mov edx,2
    jmp concat
cat:
    xor edx,edx
concat:
    push rbx
    push r12
    push r13
    push r14
    mov rbx,rdi
    mov r12,rsi
    mov r13,rdx
    call strlen
    mov r14,rax
    mov rdi,r12
    call strlen
    lea rdi,[rax+r14+1]
    add rdi,r13
    cmp r13,1
    jne concat_alloc
    cmp rdi,4096
    ja fail3
concat_alloc:
    push rax
    call alloc
    pop rdx
    push rax
    mov rdi,rax
    mov rsi,rbx
    mov rcx,r14
    rep movsb
    test r13,r13
    jz concat_tail
    cmp r13,1
    jne concat_ns
    mov byte ptr [rdi],'/'
    inc rdi
    jmp concat_tail
concat_ns:
    mov word ptr [rdi],0x3a3a
    add rdi,2
concat_tail:
    mov rsi,r12
    mov rcx,rdx
    rep movsb
    mov byte ptr [rdi],0
    pop rax
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
dirname:
    push rdi
    call strlen
    pop rdi
    mov rsi,rax
dirname_back:
    test rsi,rsi
    jz dirname_dot
    dec rsi
    cmp byte ptr [rdi+rsi],'/'
    jne dirname_back
    test rsi,rsi
    jnz dup_range
    inc rsi
    jmp dup_range
dirname_dot:
    lea rdi,[rip+dot]
    jmp strdup
basename:
    mov rax,rdi
basename_next:
    cmp byte ptr [rdi],0
    je basename_end
    cmp byte ptr [rdi],'/'
    jne basename_inc
    lea rax,[rdi+1]
basename_inc:
    inc rdi
    jmp basename_next
basename_end:
    ret
closefd:
    mov eax,3
    syscall
    test rax,rax
    js fail3
    ret

/* Traverse by directory descriptors. Every component is opened NOFOLLOW;
 * O_PATH intermediates are fstat-checked, preventing symlink/race escapes.
 * Return eax fd and edx 1 regular,2 directory,3 other; -1 missing.
 */
safe_open:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,160
    call strdup
    mov r12,rax
    mov rdi,rax
    call strlen
    cmp rax,4095
    ja fail3
    lea rsi,[rip+dot]
    cmp byte ptr [r12],'/'
    jne safe_initial
    lea rsi,[rip+slash]
safe_initial:
    mov eax,257
    mov edi,-100
    mov edx,0x290000
    xor r10d,r10d
    syscall
    test eax,eax
    js fail3
    mov ebx,eax
safe_skip:
    cmp byte ptr [r12],'/'
    jne safe_component
    inc r12
    jmp safe_skip
safe_component:
    cmp byte ptr [r12],0
    je safe_return_dir
    mov r13,r12
safe_find:
    mov al,[r13]
    test al,al
    jz safe_last
    cmp al,'/'
    je safe_split
    inc r13
    jmp safe_find
safe_split:
    mov byte ptr [r13],0
    lea r14,[r13+1]
safe_after_slash:
    cmp byte ptr [r14],'/'
    jne safe_flag
    inc r14
    jmp safe_after_slash
safe_flag:
    mov ebp,0x2a0000
    cmp byte ptr [r14],0
    jne safe_do_open
safe_last:
    xor r14d,r14d
    mov ebp,0x20800
safe_do_open:
    mov eax,257
    mov edi,ebx
    mov rsi,r12
    mov edx,ebp
    xor r10d,r10d
    syscall
    cmp eax,-2
    je safe_missing
    cmp eax,-20
    je safe_missing
    test eax,eax
    js fail3
    mov r15d,eax
    mov edi,ebx
    call closefd
    mov ebx,r15d
    mov eax,5
    mov edi,ebx
    mov rsi,rsp
    syscall
    test eax,eax
    js fail3
    mov eax,[rsp+24]
    and eax,0xf000
    cmp eax,0xa000
    je fail3
    test r14,r14
    jz safe_type
    cmp eax,0x4000
    jne safe_missing
    mov r12,r14
    jmp safe_component
safe_type:
    mov edx,3
    cmp eax,0x8000
    jne safe_type_dir
    mov edx,1
    jmp safe_return
safe_type_dir:
    cmp eax,0x4000
    jne safe_return
safe_return_dir:
    mov edx,2
safe_return:
    mov eax,ebx
    add rsp,160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
safe_missing:
    mov edi,ebx
    call closefd
    mov eax,-1
    xor edx,edx
    jmp safe_return_fix
safe_return_fix:
    add rsp,160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
/* Canonical descriptor path, independent of cwd and textual ../ spellings. */
fd_path:
    push rbx
    push r12
    sub rsp,80
    mov ebx,edi
    lea rdi,[rsp+32]
    mov byte ptr [rdi],0
    mov eax,ebx
    mov ecx,10
fd_decimal:
    xor edx,edx
    div ecx
    add dl,'0'
    dec rdi
    mov [rdi],dl
    test eax,eax
    jnz fd_decimal
    mov r12,rdi
    lea rdi,[rip+procfd]
    mov rsi,r12
    call cat
    mov r12,rax
    mov edi,4096
    call alloc
    mov rbx,rax
    mov eax,267
    mov edi,-100
    mov rsi,r12
    mov rdx,rbx
    mov r10d,4096
    syscall
    test rax,rax
    js fail3
    cmp rax,4096
    jae fail3
    mov byte ptr [rbx+rax],0
    mov rax,rbx
    add rsp,80
    pop r12
    pop rbx
    ret

/* fd, kind, namespace -> canonical keyed record; one private read per file. */
register_module:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov ebx,edi
    mov ebp,esi
    mov r12,rdx
    call fd_path
    mov r13,rax
    xor r14d,r14d
register_find:
    cmp r14,[rip+nmodules]
    jae register_new
    lea rax,[rip+modules]
    mov rax,[rax+r14*8]
    push rax
    mov rdi,[rax+MPATH]
    mov rsi,r13
    call streq
    mov ecx,eax
    pop rax
    test ecx,ecx
    jnz register_existing
    inc r14
    jmp register_find
register_existing:
    push rax
    mov edi,ebx
    call closefd
    pop rax
    jmp register_return
register_new:
    cmp r14,256
    jae module_limit
    mov edi,MSIZE
    call alloc
    push rax
    mov rdi,rax
    xor eax,eax
    mov ecx,MSIZE/8
    rep stosq
    pop r14
    mov [r14+MPATH],r13
    mov [r14+MNS],r12
    mov [r14+MKIND],rbp
    mov [r14+MFD],rbx
    mov rcx,[rip+nmodules]
    lea rax,[rip+modules]
    mov [rax+rcx*8],r14
    inc qword ptr [rip+nmodules]
    cmp ebp,4
    je register_dir
    mov rdi,r14
    call read_source
    mov rdi,r14
    call verify_stdlib_snapshot
register_dir:
    mov rax,r14
register_return:
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

/* Validate only the file snapshots this resolver actually consumes. The
 * canonical path comes from the same fd that supplied the private bytes. */
verify_stdlib_snapshot:
    cmp byte ptr [rip+stdlib_dev],0
    jne .Lstdlib_return
    mov r11,rdi
    mov rdi,[rdi+MPATH]
    mov rsi,[rip+stdlib_root]
    call prefix
    test eax,eax
    jz .Lstdlib_return
    cmp byte ptr [rdi],'/'
    jne .Lstdlib_return
    inc rdi
    push r12
    push r13
    push r14
    mov r12,r11
    mov r13,rdi
    xor r8d,r8d
    mov r9d,OFFSET stdlib_count
    lea r14,[rip+stdlib_table]
.Lstdlib_probe:
    cmp r8d,r9d
    jae stdlib_hash_mismatch
    lea r10d,[r8+r9]
    shr r10d,1
    mov ecx,r10d
    shl ecx,4
    mov rdi,r13
    mov rsi,[r14+rcx]
    call strcmp
    test eax,eax
    js .Lstdlib_left
    jnz .Lstdlib_right
    shl r10d,4
    mov r14,[r14+r10+8]
    sub rsp,144
    mov rdi,rsp
    call kru_sha256_init
    mov rdi,rsp
    mov rsi,[r12+MDATA]
    mov rdx,[r12+MLEN]
    call kru_sha256_update
    test eax,eax
    jz stdlib_hash_mismatch
    mov rdi,rsp
    lea rsi,[rsp+112]
    call kru_sha256_final
    lea rsi,[rsp+112]
    mov rdi,r14
    mov ecx,4
    repe cmpsq
    jne stdlib_hash_mismatch
    add rsp,144
    pop r14
    pop r13
    pop r12
.Lstdlib_return:
    ret
.Lstdlib_left:
    mov r9d,r10d
    jmp .Lstdlib_probe
.Lstdlib_right:
    lea r8d,[r10+1]
    jmp .Lstdlib_probe
read_source:
    push rbx
    push r12
    push r13
    push r14
    sub rsp,304
    mov r12,rdi
    mov ebx,[r12+MFD]
    mov eax,5
    mov edi,ebx
    mov rsi,rsp
    syscall
    test eax,eax
    js fail3
    mov eax,[rsp+24]
    and eax,0xf000
    cmp eax,0x8000
    jne fail3
    cmp qword ptr [rsp+48],CAP
    ja fail2
    mov edi,CAP+4096
    call map
    mov [r12+MDATA],rax
    mov r13,rax
    xor r14d,r14d
read_source_more:
    xor eax,eax
    mov edi,ebx
    lea rsi,[r13+r14]
    mov edx,CAP+1
    sub rdx,r14
    syscall
    cmp eax,-4
    je read_source_more
    test rax,rax
    js fail3
    jz read_source_done
    add r14,rax
    cmp r14,CAP
    ja fail2
    jmp read_source_more
read_source_done:
    mov eax,5
    mov edi,ebx
    lea rsi,[rsp+152]
    syscall
    test eax,eax
    js fail3
    /* Detect concurrent replacement/truncation/in-place writes during reads. */
    mov ecx,0
read_stat_compare:
    mov rax,[rsp+rcx]
    cmp rax,[rsp+rcx+152]
    jne fail3
    add ecx,8
    cmp ecx,16
    jb read_stat_compare
    mov rax,[rsp+48]
    cmp rax,r14
    jne fail3
    cmp rax,[rsp+200]
    jne fail3
    mov ecx,88
read_time_compare:
    mov rax,[rsp+rcx]
    cmp rax,[rsp+rcx+152]
    jne fail3
    add ecx,8
    cmp ecx,120
    jb read_time_compare
    mov rdi,r13
    mov rcx,r14
    test rcx,rcx
    jz read_no_nul
    xor eax,eax
    repne scasb
    je fail2
read_no_nul:
    mov [r12+MLEN],r14
    mov byte ptr [r13+r14],0
    mov edi,ebx
    call closefd
    mov qword ptr [r12+MFD],-1
    add rsp,304
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

/* ASCII predicates match LC_ALL=C Bash regex classes. Carry means yes. */
alpha:
    cmp al,'_'
    je pred_yes
    cmp al,'A'
    jb pred_no
    cmp al,'Z'
    jbe pred_yes
    cmp al,'a'
    jb pred_no
    cmp al,'z'
    jbe pred_yes
pred_no:
    clc
    ret
pred_yes:
    stc
    ret
ident:
    call alpha
    jc pred_yes
    cmp al,'0'
    jb pred_no
    cmp al,'9'
    jbe pred_yes
    jmp pred_no
space:
    cmp al,32
    je pred_yes
    cmp al,9
    jb pred_no
    cmp al,13
    jbe pred_yes
    jmp pred_no
/* rsi cursor, rdx exclusive end -> skip C whitespace. */
skip_space:
    cmp rsi,rdx
    jae skip_space_done
    /* A UTF-8 BOM is allowed at the beginning of a source/import line. */
    cmp byte ptr [rsi],0xef
    jne .Lskip_regular_space
    lea rax,[rsi+3]
    cmp rax,rdx
    ja skip_space_done
    cmp byte ptr [rsi+1],0xbb
    jne .Lskip_regular_space
    cmp byte ptr [rsi+2],0xbf
    jne .Lskip_regular_space
    add rsi,3
    jmp skip_space
.Lskip_regular_space:
    mov al,[rsi]
    call space
    jnc skip_space_done
    inc rsi
    jmp skip_space
skip_space_done:
    ret
/* rdi module -> boolean any line begins whitespace use whitespace. */
has_import:
    push rbx
    mov rsi,[rdi+MDATA]
    mov rdx,[rdi+MLEN]
    add rdx,rsi
has_import_line:
    cmp rsi,rdx
    jae has_import_no
    call skip_space
    lea rax,[rsi+3]
    cmp rax,rdx
    jae has_import_skip
    cmp word ptr [rsi],0x7375
    jne has_import_skip
    cmp byte ptr [rsi+2],'e'
    jne has_import_skip
    mov al,[rsi+3]
    cmp al,10
    je has_import_skip
    call space
    jc has_import_yes
has_import_skip:
    cmp rsi,rdx
    jae has_import_no
    mov al,[rsi]
    inc rsi
    cmp al,10
    jne has_import_skip
    jmp has_import_line
has_import_no:
    xor eax,eax
    pop rbx
    ret
has_import_yes:
    mov eax,1
    pop rbx
    ret

/* parse_import(line,len): eax0 ordinary,1 valid (rdx=name,rcx=alias),
 * malformed import exits2. Allocated strings survive recursive resolution.
 */
parse_import:
    jmp parse_import_actual
parse_import_actual:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    lea r14,[rdi+rsi]
    mov rsi,rdi
    mov rdx,r14
    call skip_space
    lea rax,[rsi+3]
    cmp rax,r14
    jae import_ordinary
    cmp word ptr [rsi],0x7375
    jne import_ordinary
    cmp byte ptr [rsi+2],'e'
    jne import_ordinary
    mov al,[rsi+3]
    call space
    jnc import_ordinary
    add rsi,4
    call skip_space
    cmp rsi,r14
    jae bad_import
    mov al,[rsi]
    call alpha
    jnc bad_import
    mov r12,rsi
import_name:
    inc rsi
    cmp rsi,r14
    jae bad_import
    mov al,[rsi]
    cmp al,':'
    je import_name
    call ident
    jc import_name
    mov rbx,rsi
    call skip_space
    xor ebp,ebp
    cmp rsi,r14
    jae bad_import
    cmp byte ptr [rsi],';'
    je import_semicolon
    cmp rsi,rbx
    je bad_import
    lea rax,[rsi+2]
    cmp rax,r14
    jae bad_import
    cmp word ptr [rsi],0x7361
    jne bad_import
    mov al,[rsi+2]
    call space
    jnc bad_import
    add rsi,3
    call skip_space
    cmp rsi,r14
    jae bad_import
    mov al,[rsi]
    call alpha
    jnc bad_import
    mov rbp,rsi
import_alias:
    inc rsi
    cmp rsi,r14
    jae bad_import
    mov al,[rsi]
    call ident
    jc import_alias
    mov r13,rsi
    call skip_space
    cmp rsi,r14
    jae bad_import
    cmp byte ptr [rsi],';'
    jne bad_import
import_semicolon:
    inc rsi
    call skip_space
    cmp rsi,r14
    je import_valid
    lea rax,[rsi+2]
    cmp rax,r14
    ja bad_import
    cmp word ptr [rsi],0x2f2f
    jne bad_import
import_valid:
    mov rdi,r12
    mov rsi,rbx
    sub rsi,r12
    call dup_range
    mov r12,rax
    lea rcx,[rip+empty]
    test rbp,rbp
    jz import_return
    mov rdi,rbp
    mov rsi,r13
    sub rsi,rbp
    call dup_range
    mov rcx,rax
import_return:
    mov rdx,r12
    mov eax,1
    jmp import_pop
import_ordinary:
    xor eax,eax
import_pop:
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

/* parse_decl(start,len): rax identifier or0,rdx length,rcx suffix.
 * Optional pub followed by whitespace, fn followed by whitespace.
 */
parse_decl:
    push rbx
    lea rdx,[rdi+rsi]
    mov rsi,rdi
    call skip_space
    lea rax,[rsi+3]
    cmp rax,rdx
    jae decl_fn
    cmp word ptr [rsi],0x7570
    jne decl_fn
    cmp byte ptr [rsi+2],'b'
    jne decl_fn
    mov al,[rsi+3]
    call space
    jnc decl_fn
    add rsi,4
    call skip_space
decl_fn:
    lea rax,[rsi+2]
    cmp rax,rdx
    jae decl_no
    cmp word ptr [rsi],0x6e66
    jne decl_no
    mov al,[rsi+2]
    call space
    jnc decl_no
    add rsi,3
    call skip_space
    cmp rsi,rdx
    jae decl_no
    mov al,[rsi]
    call alpha
    jnc decl_no
    mov rbx,rsi
decl_ident:
    inc rsi
    cmp rsi,rdx
    jae decl_ident_end
    mov al,[rsi]
    cmp al,':'
    je decl_ident
    call ident
    jc decl_ident
decl_ident_end:
    mov rcx,rsi
    mov rdx,rsi
    sub rdx,rbx
    mov rax,rbx
    pop rbx
    ret
decl_no:
    xor eax,eax
    pop rbx
    ret

/* File/namespace selection for a validated import token. */
module_path:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,32
    mov r12,rdi
    /* Validate identifier (:: identifier)*, without accepting colon suffixes. */
    mov rsi,rdi
module_validate_first:
    mov al,[rsi]
    call alpha
    jnc fail2
module_validate_ident:
    inc rsi
    mov al,[rsi]
    call ident
    jc module_validate_ident
    test al,al
    jz module_classify
    cmp word ptr [rsi],0x3a3a
    jne fail2
    add rsi,2
    jmp module_validate_first
module_classify:
    mov ebp,3
    mov r13,[rip+project]
    lea r14,[rip+s_libs]
    mov rdi,r12
    lea rsi,[rip+kru_prefix]
    call prefix
    test eax,eax
    jz module_community
    add r12,5
    mov ebp,1
    jmp module_std_base
module_community:
    mov rdi,r12
    lea rsi,[rip+community_prefix]
    call prefix
    test eax,eax
    jz module_standard
    add r12,11
    mov ebp,1
    lea r14,[rip+s_modules]
    jmp module_base
module_standard:
    mov rdi,r12
    lea rsi,[rip+std_prefix]
    call prefix
    test eax,eax
    jz module_math
    add r12,5
    mov ebp,2
    jmp module_std_base
module_math:
    cmp dword ptr [r12],0x6874616d
    jne module_base
    cmp byte ptr [r12+4],0
    je module_math_yes
    cmp word ptr [r12+4],0x3a3a
    jne module_base
module_math_yes:
    mov ebp,2
module_std_base:
    mov r13,[rip+install]
    lea r14,[rip+s_stdlib]
module_base:
    mov rdi,r13
    mov rsi,r14
    call join_path
    mov r13,rax
    mov rdi,rax
    call safe_open
    test eax,eax
    js fail3
    cmp edx,2
    jne fail3
    mov edi,eax
    call closefd
    mov rdi,r12
    call ns_to_path
    mov rsi,rax
    mov rdi,r13
    call join_path
    mov r13,rax
    mov rdi,rax
    call safe_open
    mov [rsp],eax             /* directory candidate fd */
    mov [rsp+4],edx
    test eax,eax
    js module_candidate_ok
    cmp edx,2
    je module_candidate_ok
    /* An unrelated extensionless file does not shadow candidate.kru. */
    mov edi,eax
    call closefd
    mov dword ptr [rsp],-1
module_candidate_ok:
    mov rdi,r13
    lea rsi,[rip+kru_suffix]
    call cat
    mov rdi,rax
    call safe_open
    mov [rsp+8],eax           /* .kru fd */
    test eax,eax
    js module_try_roots
    cmp edx,1
    jne fail3
module_try_roots:
    mov dword ptr [rsp+12],-1 /* mod fd */
    mov dword ptr [rsp+16],-1 /* lib fd */
    cmp dword ptr [rsp],0
    jl module_select
    mov rdi,r13
    lea rsi,[rip+mod_file]
    call join_path
    mov rdi,rax
    call safe_open
    mov [rsp+12],eax
    test eax,eax
    js module_try_lib
    cmp edx,1
    jne fail3
module_try_lib:
    mov rdi,r13
    lea rsi,[rip+lib_file]
    call join_path
    mov rdi,rax
    call safe_open
    mov [rsp+16],eax
    test eax,eax
    js module_select
    cmp edx,1
    jne fail3
module_select:
    mov ebx,[rsp+8]
    test ebx,ebx
    js module_select_mod
    cmp dword ptr [rsp+12],0
    jge fail3
    cmp dword ptr [rsp+16],0
    jge fail3
    jmp module_selected
module_select_mod:
    mov ebx,[rsp+12]
    test ebx,ebx
    jns module_selected
    mov ebx,[rsp+16]
    test ebx,ebx
    jns module_selected
    mov ebx,[rsp]
    test ebx,ebx
    js missing_import
    mov ebp,4
module_selected:
    xor r15d,r15d
module_close_others:
    mov edi,[rsp+r15*4]
    cmp r15,1
    je module_close_next /* +4 contains type, not a descriptor */
    test edi,edi
    js module_close_next
    cmp edi,ebx
    je module_close_next
    call closefd
module_close_next:
    inc r15
    cmp r15,5
    jb module_close_others
    mov edi,ebx
    mov esi,ebp
    mov rdx,r12
    call register_module
    add rsp,32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
ns_to_path:
    push rbx
    push r12
    mov r12,rdi
    call strlen
    lea rdi,[rax+1]
    call alloc
    mov rbx,rax
    mov rdi,rax
ns_path_loop:
    mov al,[r12]
    test al,al
    jz ns_path_done
    cmp word ptr [r12],0x3a3a
    jne ns_path_copy
    mov al,'/'
    inc r12
ns_path_copy:
    mov [rdi],al
    inc rdi
    inc r12
    jmp ns_path_loop
ns_path_done:
    mov byte ptr [rdi],0
    mov rax,rbx
    pop r12
    pop rbx
    ret
prefix:
    xor eax,eax
prefix_loop:
    mov dl,[rsi]
    test dl,dl
    jz prefix_yes
    cmp dl,[rdi]
    jne prefix_return
    inc rdi
    inc rsi
    jmp prefix_loop
prefix_yes:
    inc eax
prefix_return:
    ret

/* DFS: aliases live in their owning module record, never in caller globals. */
resolve:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,32
    mov r12,rdi
    cmp qword ptr [r12+MSTATE],1
    je import_cycle
    cmp qword ptr [r12+MSTATE],2
    je resolve_return
    mov qword ptr [r12+MSTATE],1
    cmp qword ptr [r12+MKIND],4
    jne resolve_line
    call directory
    jmp resolve_done
resolve_line:
    mov rax,[r12+MPOS]
    cmp rax,[r12+MLEN]
    jae resolve_done
    mov r13,[r12+MDATA]
    add r13,rax
    mov r14,r13
    mov r15,[r12+MDATA]
    add r15,[r12+MLEN]
resolve_find_lf:
    cmp r14,r15
    jae resolve_have_line
    cmp byte ptr [r14],10
    je resolve_have_line
    inc r14
    jmp resolve_find_lf
resolve_have_line:
    mov rax,r14
    cmp rax,r15
    jae resolve_pos
    inc rax
resolve_pos:
    sub rax,[r12+MDATA]
    mov [r12+MPOS],rax
    mov rdi,r13
    mov rsi,r14
    sub rsi,r13
    call parse_import_actual
    test eax,eax
    jz resolve_ordinary
    mov rbx,rdx
    mov rbp,rcx
    /* Expand first prior alias root for nested imports, once only. */
    mov r15,[r12+MALIAS]
resolve_import_alias:
    test r15,r15
    jz resolve_import_path
    mov rdi,rbx
    mov rsi,[r15+8]
    call prefix
    test eax,eax
    jz resolve_import_next
    cmp word ptr [rdi],0x3a3a
    jne resolve_import_next
    mov rsi,rdi
    mov rdi,[r15+16]
    call cat
    mov rbx,rax
    jmp resolve_import_path
resolve_import_next:
    mov r15,[r15]
    jmp resolve_import_alias
resolve_import_path:
    mov rdi,rbx
    call module_path
    mov rbx,rax
    cmp byte ptr [rbp],0
    je resolve_import_recurse
    mov rdi,r12
    mov rsi,rbp
    mov rdx,rbx
    call add_alias
resolve_import_recurse:
    mov rdi,rbx
    call resolve
    jmp resolve_line
resolve_ordinary:
    mov rdi,r12
    mov rsi,r13
    mov rdx,r14
    sub rdx,r13
    call rewrite_line
    jmp resolve_line
resolve_done:
    mov qword ptr [r12+MSTATE],2
resolve_return:
    add rsp,32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

/* Alias reservation, duplicate checks, and one-function direct target. */
add_alias:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov r12,rdi
    mov r13,rsi
    mov r14,rdx
    lea rbx,[rip+reserved]
alias_reserved:
    cmp byte ptr [rbx],0
    je alias_unique
    mov rdi,r13
    mov rsi,rbx
    call streq
    test eax,eax
    jnz reserved_alias
    mov rdi,rbx
    call strlen
    lea rbx,[rbx+rax+1]
    jmp alias_reserved
alias_unique:
    mov rbx,[r12+MALIAS]
alias_duplicate:
    test rbx,rbx
    jz alias_new
    mov rdi,r13
    mov rsi,[rbx+8]
    call streq
    test eax,eax
    jnz duplicate_alias
    mov rbx,[rbx]
    jmp alias_duplicate
alias_new:
    mov edi,32
    call alloc
    mov r15,rax
    mov qword ptr [rax],0
    mov [rax+8],r13
    mov rax,[r14+MNS]
    mov [r15+16],rax
    lea rax,[rip+empty]
    mov [r15+24],rax
    cmp qword ptr [r14+MKIND],4
    je alias_link
    xor ebp,ebp
    mov rbx,[r14+MDATA]
    mov r13,rbx
    add r13,[r14+MLEN]
alias_scan_line:
    cmp rbx,r13
    jae alias_scanned
    mov rsi,rbx
alias_scan_lf:
    cmp rsi,r13
    jae alias_scan_decl
    cmp byte ptr [rsi],10
    je alias_scan_decl
    inc rsi
    jmp alias_scan_lf
alias_scan_decl:
    push rsi
    mov rdi,rbx
    sub rsi,rbx
    call parse_decl
    test rax,rax
    jz alias_scan_next
    /* A declaration only counts when optional whitespace ends at (. */
    push rax
    push rdx
    mov rsi,rcx
    mov rdx,[rsp+16]
    call skip_space
    cmp rsi,rdx
    jae alias_scan_notcall
    cmp byte ptr [rsi],'('
    jne alias_scan_notcall
    inc ebp
    cmp ebp,1
    jne alias_scan_notcall
    mov rdi,[rsp+8]
    mov rsi,[rsp]
    call dup_range
    mov rbx,rax
    mov rsi,rax
alias_scan_colon:
    cmp byte ptr [rsi],0
    je alias_scan_qualify
    cmp word ptr [rsi],0x3a3a
    je alias_scan_target
    inc rsi
    jmp alias_scan_colon
alias_scan_qualify:
    mov rdi,[r14+MNS]
    mov rsi,rbx
    call join_ns
    mov rbx,rax
alias_scan_target:
    mov [r15+24],rbx
alias_scan_notcall:
    add rsp,16
alias_scan_next:
    pop rbx
    cmp rbx,r13
    jae alias_scanned
    inc rbx
    jmp alias_scan_line
alias_scanned:
    cmp ebp,1
    je alias_link
    lea rax,[rip+empty]
    mov [r15+24],rax
alias_link:
    mov rax,[r12+MLAST]
    test rax,rax
    jz alias_first
    mov [rax],r15
    jmp alias_last
alias_first:
    mov [r12+MALIAS],r15
alias_last:
    mov [r12+MLAST],r15
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

/* Output and shared bounded rewrite-buffer primitives. */
append:
    mov rax,[rip+outlen]
    add rax,rsi
    jc fail2
    cmp rax,CAP
    ja fail2
    mov rdx,[rip+outbuf]
    add rdx,[rip+outlen]
    mov [rip+outlen],rax
    mov rcx,rsi
    mov rsi,rdi
    mov rdi,rdx
    rep movsb
    ret
/* Output scratch can exceed the final source cap temporarily. A later
 * alias can shrink an earlier expansion. Grow only the destination map,
 * leaving the other map (and pointers into the input) in place. */
select_rewrite_buffer:
    lea rax,[rip+bufa]
    cmp rbx,[rax]
    je 1f
    lea rax,[rip+bufb]
1:  mov [rip+rewrite_slot],rax
    mov rax,[rax+8]
    mov [rip+rewrite_size],rax
    ret
putc:
    push rdx
    mov rdx,rdi
    sub rdx,rbx
    cmp rdx,[rip+rewrite_size]
    jb putc_store
    push rax
    push rcx
    push rsi
    push r10
    push r11
    push rdx
    mov rdi,rbx
    mov rsi,[rip+rewrite_size]
    mov rdx,rsi
    add rdx,rsi
    jc fail3
    mov r10d,1                  /* MREMAP_MAYMOVE */
    mov eax,25
    syscall
    cmp rax,-4095
    jae fail3
    mov rbx,rax
    mov rcx,[rip+rewrite_slot]
    mov [rcx],rax
    mov [rcx+8],rdx
    mov [rip+rewrite_size],rdx
    pop rdx
    lea rdi,[rbx+rdx]
    pop r11
    pop r10
    pop rsi
    pop rcx
    pop rax
putc_store:
    mov [rdi],al
    inc rdi
    pop rdx
    ret
putstr:
    mov al,[rdx]
    test al,al
    jz putstr_end
    call putc
    inc rdx
    jmp putstr
putstr_end:
    ret

/* rewrite_line(module,start,len). Four passes: dotted calls; each alias;
 * library declarations; self::. Comment bytes excluded except legacy self.
 */
rewrite_line:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,64
    mov r12,rdi
    mov r13,rsi
    mov r14,rdx
    /* Find first //; save comment source separately. */
    xor ecx,ecx
rewrite_comment_scan:
    lea rax,[rcx+1]
    cmp rax,r14
    jae rewrite_comment_found_end
    cmp word ptr [r13+rcx],0x2f2f
    je rewrite_comment_found
    inc rcx
    jmp rewrite_comment_scan
rewrite_comment_found_end:
    mov rcx,r14
rewrite_comment_found:
    lea rax,[r13+rcx]
    mov [rsp],rax
    mov rax,r14
    sub rax,rcx
    mov [rsp+8],rax
    mov r14,rcx
    /* Function conflict check is on original code before dotted lowering. */
    mov rdi,r13
    mov rsi,r14
    call parse_decl
    test rax,rax
    jz rewrite_dots
    mov [rsp+16],rax
    mov [rsp+24],rdx
    lea rsi,[r13+r14]
    mov [rsp+32],rsi
    mov rsi,rcx
    mov rdx,[rsp+32]
    call skip_space
    cmp rsi,rdx
    jae rewrite_dots
    cmp byte ptr [rsi],'('
    jne rewrite_dots
    /* Only bare declaration names conflict. */
    mov rsi,[rsp+16]
    mov rcx,[rsp+24]
rewrite_conflict_colon:
    test rcx,rcx
    jz rewrite_conflict_alias
    cmp byte ptr [rsi],':'
    je rewrite_dots
    inc rsi
    dec rcx
    jmp rewrite_conflict_colon
rewrite_conflict_alias:
    mov r15,[r12+MALIAS]
rewrite_conflict_loop:
    test r15,r15
    jz rewrite_dots
    mov rdi,[r15+8]
    call strlen
    cmp rax,[rsp+24]
    jne rewrite_conflict_next
    mov rdi,[r15+8]
    mov rsi,[rsp+16]
    mov rcx,rax
    repe cmpsb
    je alias_conflict
rewrite_conflict_next:
    mov r15,[r15]
    jmp rewrite_conflict_loop
rewrite_dots:
    mov rbx,[rip+bufa]
    call select_rewrite_buffer
    mov rdi,rbx
    mov rsi,r13
    lea r15,[r13+r14]
dots_byte:
    cmp rsi,r15
    jae dots_done
    mov al,[rsi]
    call alpha
    jnc dots_copy
    mov r8,rsi
    mov r9,rsi
    xor ebp,ebp
dots_ident:
    inc r9
    cmp r9,r15
    jae dots_candidate_end
    mov al,[r9]
    call ident
    jc dots_ident
    cmp al,'.'
    jne dots_candidate_end
    lea rax,[r9+1]
    cmp rax,r15
    jae dots_candidate_end
    mov al,[r9+1]
    call alpha
    jnc dots_candidate_end
    inc ebp
    add r9,1
    jmp dots_ident
dots_candidate_end:
    test ebp,ebp
    jz dots_copy
    mov r10,r9
dots_space:
    cmp r10,r15
    jae dots_copy
    mov al,[r10]
    call space
    jnc dots_open
    inc r10
    jmp dots_space
dots_open:
    cmp al,'('
    jne dots_copy
dots_emit:
    cmp rsi,r9
    jae dots_byte
    mov al,[rsi]
    cmp al,'.'
    jne dots_emit_one
    mov al,':'
    call putc
    call putc
    inc rsi
    jmp dots_emit
dots_emit_one:
    call putc
    inc rsi
    jmp dots_emit
dots_copy:
    mov al,[rsi]
    call putc
    inc rsi
    jmp dots_byte
dots_done:
    mov r13,rbx
    mov r14,rdi
    sub r14,rbx
    mov r15,[r12+MALIAS]
rewrite_alias_loop:
    test r15,r15
    jz rewrite_library
    xor ebp,ebp
rewrite_alias_pass:
    mov rbx,[rip+bufa]
    cmp r13,rbx
    jne rewrite_alias_buffer
    mov rbx,[rip+bufb]
rewrite_alias_buffer:
    call select_rewrite_buffer
    mov rdi,rbx
    mov rsi,r13
    lea r8,[r13+r14]
alias_byte:
    cmp rsi,r8
    jae alias_pass_done
    cmp rsi,r13
    je alias_try
    mov al,[rsi-1]
    cmp al,':'
    je alias_copy
    call ident
    jc alias_copy
alias_try:
    mov rdx,[r15+8]
    mov r9,rsi
alias_match:
    cmp byte ptr [rdx],0
    je alias_matched
    cmp r9,r8
    jae alias_copy
    mov al,[rdx]
    cmp al,[r9]
    jne alias_copy
    inc rdx
    inc r9
    jmp alias_match
alias_matched:
    test ebp,ebp
    jnz alias_direct_space
    lea rax,[r9+2]
    cmp rax,r8
    ja alias_copy
    cmp word ptr [r9],0x3a3a
    jne alias_copy
    mov rdx,[r15+16]
    call putstr
    mov al,':'
    call putc
    call putc
    lea rsi,[r9+2]
    jmp alias_byte
alias_direct_space:
    cmp r9,r8
    jae alias_copy
    mov al,[r9]
    call space
    jnc alias_direct_open
    inc r9
    jmp alias_direct_space
alias_direct_open:
    cmp al,'('
    jne alias_copy
    mov rdx,[r15+24]
    call putstr
    mov al,'('
    call putc
    lea rsi,[r9+1]
    jmp alias_byte
alias_copy:
    mov al,[rsi]
    call putc
    inc rsi
    jmp alias_byte
alias_pass_done:
    mov r13,rbx
    mov r14,rdi
    sub r14,rbx
    test ebp,ebp
    jnz rewrite_alias_next
    mov rax,[r15+24]
    cmp byte ptr [rax],0
    je rewrite_alias_next
    inc ebp
    jmp rewrite_alias_pass
rewrite_alias_next:
    mov r15,[r15]
    jmp rewrite_alias_loop
rewrite_library:
    cmp qword ptr [r12+MKIND],3
    jne rewrite_finish
    mov rdi,r13
    mov rsi,r14
    call parse_decl
    test rax,rax
    jz rewrite_self
    mov [rsp+16],rax
    mov [rsp+24],rdx
    mov [rsp+32],rcx
    mov rsi,rax
    lea r8,[rax+rdx]
library_colons:
    lea rax,[rsi+1]
    cmp rax,r8
    jae library_unqualified
    cmp word ptr [rsi],0x3a3a
    je library_qualified
    inc rsi
    jmp library_colons
library_qualified:
    mov rdi,[rsp+16]
    mov rsi,[r12+MNS]
    call prefix
    test eax,eax
    jz namespace_conflict
    cmp rdi,[rsp+32]
    je rewrite_self
    cmp word ptr [rdi],0x3a3a
    jne namespace_conflict
    jmp rewrite_self
library_unqualified:
    mov rbx,[rip+bufa]
    cmp r13,rbx
    jne library_buffer
    mov rbx,[rip+bufb]
library_buffer:
    call select_rewrite_buffer
    mov rdi,rbx
    mov rsi,r13
library_prefix_copy:
    cmp rsi,[rsp+16]
    jae library_add_ns
    mov al,[rsi]
    call putc
    inc rsi
    jmp library_prefix_copy
library_add_ns:
    mov rdx,[r12+MNS]
    call putstr
    mov al,':'
    call putc
    call putc
    lea r8,[r13+r14]
library_suffix_copy:
    cmp rsi,r8
    jae library_copy_done
    mov al,[rsi]
    call putc
    inc rsi
    jmp library_suffix_copy
library_copy_done:
    mov r13,rbx
    mov r14,rdi
    sub r14,rbx
rewrite_self:
    /* Join comments first: old self:: is deliberately textual in comments. */
    mov rbx,[rip+bufa]
    cmp r13,rbx
    jne self_join_buffer
    mov rbx,[rip+bufb]
self_join_buffer:
    call select_rewrite_buffer
    mov rdi,rbx
    mov rsi,r13
    lea r8,[r13+r14]
self_join_code:
    cmp rsi,r8
    jae self_join_comment
    mov al,[rsi]
    call putc
    inc rsi
    jmp self_join_code
self_join_comment:
    mov rsi,[rsp]
    mov r8,[rsp+8]
    add r8,rsi
self_join_comment_byte:
    cmp rsi,r8
    jae self_join_done
    mov al,[rsi]
    call putc
    inc rsi
    jmp self_join_comment_byte
self_join_done:
    mov r13,rbx
    mov r14,rdi
    sub r14,rbx
    mov qword ptr [rsp+8],0
    mov rbx,[rip+bufa]
    cmp r13,rbx
    jne self_buffer
    mov rbx,[rip+bufb]
self_buffer:
    call select_rewrite_buffer
    mov rdi,rbx
    mov rsi,r13
    lea r8,[r13+r14]
self_byte:
    cmp rsi,r8
    jae self_done
    lea rax,[rsi+6]
    cmp rax,r8
    ja self_copy
    cmp dword ptr [rsi],0x666c6573
    jne self_copy
    cmp word ptr [rsi+4],0x3a3a
    jne self_copy
    mov rdx,[r12+MNS]
    call putstr
    mov al,':'
    call putc
    call putc
    add rsi,6
    jmp self_byte
self_copy:
    mov al,[rsi]
    call putc
    inc rsi
    jmp self_byte
self_done:
    mov r13,rbx
    mov r14,rdi
    sub r14,rbx
rewrite_finish:
    mov rdi,r13
    mov rsi,r14
    call append
    mov rdi,[rsp]
    mov rsi,[rsp+8]
    call append
    lea rdi,[rip+lf]
    mov esi,1
    call append
    add rsp,64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

/* Directory imports are completed below; enumeration records are unbounded
 * by arbitrary child counts and sorted bytewise before DFS visitation. */
directory:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,64
    mov r12,rdi
    mov edi,32768
    call map
    mov [rsp],rax
    mov qword ptr [rsp+8],0 /* sorted linked children */
directory_read:
    mov eax,217
    mov edi,[r12+MFD]
    mov rsi,[rsp]
    mov edx,32768
    syscall
    cmp eax,-4
    je directory_read
    test rax,rax
    js fail3
    jz directory_got
    mov r13,[rsp]
    lea r14,[r13+rax]
directory_entry:
    cmp r13,r14
    jae directory_read
    lea rax,[r13+20]
    cmp rax,r14
    ja fail3
    movzx ebx,word ptr [r13+16]
    cmp ebx,20
    jb fail3
    lea rax,[r13+rbx]
    cmp rax,r14
    ja fail3
    lea r15,[r13+19]
    /* Kernel dirents must contain a NUL within their own record. */
    mov rdi,r15
    mov rcx,rbx
    sub rcx,19
    xor eax,eax
    repne scasb
    jne fail3
    lea rbp,[rdi-1]
    sub rbp,r15
    cmp rbp,4
    jbe directory_next
    lea rax,[r15+rbp-4]
    cmp dword ptr [rax],0x75726b2e
    jne directory_next
    /* Bash's *.kru omits hidden files. */
    cmp byte ptr [r15],'.'
    je directory_next
    mov rdi,r15
    mov rsi,rbp
    call dup_range
    mov r15,rax
    /* Nodes contain next and filename. Validate all matching names before
     * visiting children; invalid/nonregular entries fail atomically. */
    mov rsi,r15
    mov al,[rsi]
    call alpha
    jnc fail2
    mov rcx,rbp
    sub rcx,4
directory_stem:
    mov al,[rsi]
    call ident
    jnc fail2
    inc rsi
    dec rcx
    jnz directory_stem
    mov edi,16
    call alloc
    mov [rax+8],r15
    mov rbp,rax
    /* Bytewise insertion into a linked list; no private child-count cap. */
    lea r15,[rsp+8]
directory_insert:
    mov rbx,[r15]
    test rbx,rbx
    jz directory_insert_here
    mov rdi,[rbp+8]
    mov rsi,[rbx+8]
    call strcmp
    test eax,eax
    js directory_insert_here
    mov r15,rbx
    jmp directory_insert
directory_insert_here:
    mov [rbp],rbx
    mov [r15],rbp
directory_next:
    movzx eax,word ptr [r13+16]
    add r13,rax
    jmp directory_entry
directory_got:
    mov edi,[r12+MFD]
    call closefd
    mov qword ptr [r12+MFD],-1
    cmp qword ptr [rsp+8],0
    je fail2
    mov r15,[rsp+8]
directory_child:
    test r15,r15
    jz directory_done
    mov rdi,[r12+MPATH]
    mov rsi,[r15+8]
    call join_path
    mov rdi,rax
    call safe_open
    test eax,eax
    js fail3
    cmp edx,1
    jne fail2
    mov ebx,eax
    mov rdi,[r15+8]
    call strlen
    mov rsi,rax
    sub rsi,4
    mov rdi,[r15+8]
    call dup_range
    mov rdi,[r12+MNS]
    mov rsi,rax
    call join_ns
    mov edi,ebx
    mov esi,3
    mov rdx,rax
    call register_module
    mov rdi,rax
    call resolve
    mov r15,[r15]
    jmp directory_child
directory_done:
    add rsp,64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
strcmp:
    movzx eax,byte ptr [rdi]
    movzx edx,byte ptr [rsi]
    cmp eax,edx
    jne strcmp_difference
    test eax,eax
    jz strcmp_return
    inc rdi
    inc rsi
    jmp strcmp
strcmp_difference:
    sub eax,edx
strcmp_return:
    ret

.section .rodata
empty: .byte 0
dot: .asciz "."
slash: .asciz "/"
procfd: .asciz "/proc/self/fd/"
s_libs: .asciz "libs"
s_modules: .asciz "modules"
s_stdlib: .asciz "stdlib"
stdlib_dev_option: .asciz "KRU_DEV_STDLIB=1"
kru_prefix: .asciz "kru::"
std_prefix: .asciz "std::"
community_prefix: .asciz "community::"
kru_suffix: .asciz ".kru"
mod_file: .asciz "mod.kru"
lib_file: .asciz "lib.kru"
lf: .byte 10
reserved: .asciz "fn","pub","ret","let","var","mut","ref","const","if","else","while","for","match","use","self","as","main","true","false",""
.section .bss
.align 8
outbuf: .skip 8
outlen: .skip 8
bufa: .skip 8
bufa_size: .skip 8
bufb: .skip 8
bufb_size: .skip 8
rewrite_slot: .skip 8
rewrite_size: .skip 8
install: .skip 8
stdlib_root: .skip 8
stdlib_dev: .skip 1
.balign 8
project: .skip 8
heapcur: .skip 8
heapend: .skip 8
nmodules: .skip 8
modules: .skip 2048
.include "compiler/resolver165/stdlib169.inc"
.include "compiler/native_driver/sha256.S"
.section .note.GNU-stack,"",@progbits
