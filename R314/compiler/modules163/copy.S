/* R163 qualified-module byte copier. Linux x86-64 syscalls only.
 * argv: file kind namespace. 0=copied; 2=ineligible, no stdout; 3=I/O error.
 * Entire input is checked before write. Scratch is anonymous RW, code RX.
 * Conservative fallback owns all source transformations and diagnostics.
 */
.intel_syntax noprefix
.global _start
.section .text
_start:
    cmp qword ptr [rsp], 4
    jne fallback
    mov r15, [rsp+32]             /* namespace */
    mov rax, [rsp+24]             /* kind: library / standard / legacy */
    xor ebp, ebp
    cmp byte ptr [rax], 'l'
    jne kind_standard
    cmp byte ptr [rax+1], 'i'
    jne kind_legacy
    cmp dword ptr [rax+2], 0x72617262 /* brar */
    jne fallback
    cmp word ptr [rax+6], 0x0079   /* y NUL */
    jne fallback
    inc ebp
    jmp kind_ok
kind_legacy:
    cmp dword ptr [rax+1], 0x63616765 /* egac */
    jne fallback
    cmp word ptr [rax+5], 0x0079
    jne fallback
    jmp kind_ok
kind_standard:
    cmp dword ptr [rax], 0x6e617473 /* stan */
    jne fallback
    cmp dword ptr [rax+4], 0x64726164 /* dard */
    jne fallback
    cmp byte ptr [rax+8], 0
    jne fallback
kind_ok:
    /* openat O_RDONLY|O_NOFOLLOW|O_NONBLOCK; fstat rejects non-regular. */
    mov eax, 257
    mov edi, -100
    mov rsi, [rsp+16]
    mov edx, 0x20800
    xor r10d, r10d
    syscall
    test eax, eax
    js fatal
    mov ebx, eax
    sub rsp, 160
    mov eax, 5
    mov edi, ebx
    mov rsi, rsp
    syscall
    test eax, eax
    js fatal
    mov eax, [rsp+24]
    and eax, 0xf000
    cmp eax, 0x8000
    jne fatal
    /* Ignore SIGPIPE so every failed write reaches exit 3. */
    mov qword ptr [rsp], 1
    mov qword ptr [rsp+8], 0
    mov qword ptr [rsp+16], 0
    mov qword ptr [rsp+24], 0
    mov eax, 13
    mov edi, 13
    mov rsi, rsp
    xor edx, edx
    mov r10d, 8
    syscall
    test eax, eax
    js fatal
    mov eax, 9
    xor edi, edi
    mov esi, 16781312
    mov edx, 3
    mov r10d, 0x22
    mov r8, -1
    xor r9d, r9d
    syscall
    cmp rax, -4095
    jae fatal
    mov r12, rax
    xor r13d, r13d
read_more:
    xor eax, eax
    mov edi, ebx
    lea rsi, [r12+r13]
    mov edx, 16777217
    sub rdx, r13
    syscall
    cmp eax, -4
    je read_more
    test rax, rax
    js fatal
    jz read_done
    add r13, rax
    cmp r13, 16777216
    ja fallback
    jmp read_more
read_done:
    mov eax, 3
    mov edi, ebx
    syscall
    test eax, eax
    js fatal
    lea r14, [r12+r13]            /* end, one scratch sentinel byte safe */
    mov rbx, r12                 /* line start */
line:
    cmp rbx, r14
    jae checked
    mov rsi, rbx
    xor r8d, r8d                 /* code ends at first // */
scan:
    cmp rsi, r14
    jae line_done
    mov al, [rsi]
    test al, al
    jz fallback
    cmp al, 10
    je line_done
    /* self:: replacement in library applies even in comments. Reject in all
     * kinds for a deliberately conservative, easily audited acceptance set. */
    cmp al, 's'
    jne not_self
    lea rax, [rsi+6]
    cmp rax, r14
    ja not_self
    cmp dword ptr [rsi], 0x666c6573
    jne not_self
    cmp word ptr [rsi+4], 0x3a3a
    je fallback
not_self:
    test r8d, r8d
    jnz next_byte
    cmp byte ptr [rsi], '/'
    jne not_comment
    lea rax, [rsi+1]
    cmp rax, r14
    jae not_comment
    cmp byte ptr [rsi+1], '/'
    jne not_comment
    mov r8d, 1
    jmp next_byte
not_comment:
    /* A dot in code may require dot-call rewriting; let Bash decide. */
    cmp byte ptr [rsi], '.'
    je fallback
next_byte:
    inc rsi
    jmp scan
line_done:
    mov r9, rsi                  /* line end (LF excluded) */
    mov rdi, rbx
    call skip_space
    /* Any line beginning `use` followed by whitespace is resolver-owned. */
    lea rax, [rdi+3]
    cmp rax, r9
    jae declaration
    cmp word ptr [rdi], 0x7375
    jne declaration
    cmp byte ptr [rdi+2], 'e'
    jne declaration
    mov al, [rdi+3]
    call is_space
    jc fallback
 declaration:
    test ebp, ebp
    jz line_next
    /* Mirror the Bash library declaration prefix. */
    lea rax, [rdi+3]
    cmp rax, r9
    jae fn_prefix
    cmp word ptr [rdi], 0x7570
    jne fn_prefix
    cmp byte ptr [rdi+2], 'b'
    jne fn_prefix
    mov al, [rdi+3]
    call is_space
    jnc fn_prefix
    add rdi, 4
    call skip_space
fn_prefix:
    lea rax, [rdi+2]
    cmp rax, r9
    jae line_next
    cmp word ptr [rdi], 0x6e66
    jne line_next
    mov al, [rdi+2]
    call is_space
    jnc line_next
    add rdi, 3
    call skip_space
    /* If first character isn't an identifier Bash also leaves this line. */
    cmp rdi, r9
    jae line_next
    mov al, [rdi]
    call is_alpha
    jnc line_next
    mov r10, rdi                 /* declaration identifier start */
    inc rdi
identifier:
    cmp rdi, r9
    jae identifier_done
    mov al, [rdi]
    cmp al, ':'
    je identifier_more
    call is_alpha
    jc identifier_more
    cmp al, '0'
    jb identifier_done
    cmp al, '9'
    ja identifier_done
identifier_more:
    inc rdi
    jmp identifier
identifier_done:
    /* Must contain ::; unqualified `fn pkg` must become pkg::pkg. */
    mov rsi, r10
    xor edx, edx
find_colons:
    lea rax, [rsi+1]
    cmp rax, rdi
    jae colons_done
    cmp word ptr [rsi], 0x3a3a
    jne colon_next
    inc edx
colon_next:
    inc rsi
    jmp find_colons
colons_done:
    test edx, edx
    jz fallback
    mov rsi, r10
    mov rdx, r15
compare_ns:
    mov al, [rdx]
    test al, al
    jz ns_end
    cmp rsi, rdi
    jae fallback
    cmp al, [rsi]
    jne fallback
    inc rdx
    inc rsi
    jmp compare_ns
ns_end:
    cmp rsi, rdi                 /* exact qualified leaf accepted */
    je line_next
    lea rax, [rsi+2]
    cmp rax, rdi
    ja fallback
    cmp word ptr [rsi], 0x3a3a
    jne fallback
line_next:
    lea rbx, [r9+1]
    jmp line
checked:
    test r13, r13
    jz success
    cmp byte ptr [r14-1], 10
    je write_start
    mov byte ptr [r14], 10
    inc r13
write_start:
    mov rsi, r12
    mov rdx, r13
write_more:
    mov eax, 1
    mov edi, 1
    syscall
    cmp eax, -4
    je write_more
    test rax, rax
    jle fatal
    add rsi, rax
    sub rdx, rax
    jnz write_more
success:
    xor edi, edi
    jmp exit
fallback:
    mov edi, 2
    jmp exit
fatal:
    mov edi, 3
exit:
    mov eax, 60
    syscall
/* Carry set iff ASCII C-locale whitespace, excluding LF (line boundary). */
is_space:
    cmp al, 32
    je yes
    cmp al, 9
    jb no
    cmp al, 13
    jbe yes
no:
    clc
    ret
yes:
    stc
    ret
skip_space:
    cmp rdi, r9
    jae space_done
    mov al, [rdi]
    call is_space
    jnc space_done
    inc rdi
    jmp skip_space
space_done:
    ret
is_alpha:
    cmp al, '_'
    je yes
    cmp al, 'A'
    jb no
    cmp al, 'Z'
    jbe yes
    cmp al, 'a'
    jb no
    cmp al, 'z'
    jbe yes
    jmp no
.section .note.GNU-stack,"",@progbits
