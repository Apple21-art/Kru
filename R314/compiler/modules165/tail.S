/* R165 qualified-module tail copier and scoped namespace alias lowerer.
 * argv: file kind namespace skip-lines [alias namespace direct-function]... .
 * Complete selected tail validates privately before any output.
 * R163 qualified-module byte copier basis. Linux x86-64 syscalls only.
 * argv: file kind namespace. 0=copied; 2=ineligible, no stdout; 3=I/O error.
 * Entire input is checked before write. Scratch is anonymous RW, code RX.
 * Conservative fallback owns all source transformations and diagnostics.
 */
.intel_syntax noprefix
.global _start
.section .text
_start:
    mov r8,rsp
    mov rax,[r8]
    cmp rax,5
    jb fallback
    sub rax,5
    xor edx,edx
    mov ecx,3
    div rcx
    test edx,edx
    jnz fallback
    cmp rax,256
    ja fallback
    sub rsp,128
    mov r15,rsp
    mov [r15+0],r8              /* argv base */
    mov [r15+32],rax            /* aliases */
    lea rax,[r8+48]
    mov [r15+40],rax            /* first alias */
    mov rax,[r8+32]
    mov [r15+112],rax           /* namespace */
    mov rsi,[r8+40]             /* skip decimal */
    xor edx,edx
    cmp byte ptr [rsi],0
    je fallback
parse_skip:
    movzx ecx,byte ptr [rsi]
    test ecx,ecx
    jz parsed_skip
    sub ecx,'0'
    cmp ecx,9
    ja fallback
    imul rdx,rdx,10
    add rdx,rcx
    cmp rdx,16777216
    ja fallback
    inc rsi
    jmp parse_skip
parsed_skip:
    mov [r15+24],rdx
    mov rcx,[r15+32]
    mov rsi,[r15+40]
check_targets:
    test rcx,rcx
    jz checked_targets
    mov rdx,[rsi]
    cmp byte ptr [rdx],0
    je fallback
    mov rdx,[rsi+8]
    cmp byte ptr [rdx],0
    je fallback
    xor edi,edi
check_target_byte:
    cmp byte ptr [rdx],0
    je next_target
    cmp byte ptr [rdx],'s'
    jne next_target_byte
    cmp byte ptr [rdx+1],'e'
    jne next_target_byte
    cmp byte ptr [rdx+2],'l'
    jne next_target_byte
    cmp byte ptr [rdx+3],'f'
    jne next_target_byte
    cmp byte ptr [rdx+4],':'
    jne next_target_byte
    cmp byte ptr [rdx+5],':'
    je fallback
next_target_byte:
    inc rdx
    jmp check_target_byte
next_target:
    test edi,edi
    jnz targets_done
    inc edi
    mov rdx,[rsi+16]
    jmp check_target_byte
targets_done:
    add rsi,24
    dec rcx
    jmp check_targets
checked_targets:
    mov rax,[r8+24]
    cmp dword ptr [rax],0x746f6f72 /* root */
    jne other_kind
    cmp byte ptr [rax+4],0
    jne fallback
    xor ebp,ebp
    jmp kind_ok
other_kind:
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
    mov rsi,[r15]
    mov rsi,[rsi+16]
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
    mov [r15+56],rax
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
    mov rbx,r12
    mov rcx,[r15+24]
skip_lines:
    test rcx,rcx
    jz skipped
    cmp rbx,r14
    jae fallback
skip_line_byte:
    cmp rbx,r14
    jae skip_line_end
    mov al,[rbx]
    inc rbx
    cmp al,10
    jne skip_line_byte
skip_line_end:
    dec rcx
    jmp skip_lines
skipped:
    mov [r15+8],rbx              /* tail beginning */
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
    /* Only dotted calls need lowering. Plain fields remain parser-owned.
     * Conservatively reject any dot whose following identifier ends at `(`.
     * A multi-component call is caught by its last dot. */
    cmp byte ptr [rsi],'.'
    jne next_byte
    lea rdi,[rsi+1]
    cmp rdi,r14
    jae next_byte
    mov al,[rdi]
    call is_alpha
    jnc next_byte
dot_ident:
    inc rdi
    cmp rdi,r14
    jae next_byte
    mov al,[rdi]
    call is_alpha
    jc dot_ident
    cmp al,'0'
    jb dot_space
    cmp al,'9'
    jbe dot_ident
dot_space:
    cmp rdi,r14
    jae next_byte
    mov al,[rdi]
    cmp al,10
    je next_byte
    call is_space
    jnc dot_call
    inc rdi
    jmp dot_space
dot_call:
    cmp al,'('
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
    /* Reject a bare declaration conflicting with an active alias. */
    mov rsi,[r15+40]
    mov rcx,[r15+32]
alias_conflict:
    test rcx,rcx
    jz checked_alias_conflict
    mov rdx,[rsi]
    mov rax,r10
alias_conflict_char:
    cmp rax,rdi
    je alias_conflict_end
    cmp byte ptr [rdx],0
    jne alias_conflict_continue
    lea r11,[rax+2]
    cmp r11,rdi
    ja alias_conflict_next
    cmp word ptr [rax],0x3a3a
    je fallback
    jmp alias_conflict_next
alias_conflict_continue:
    mov r11b,[rax]
    cmp r11b,[rdx]
    jne alias_conflict_next
    inc rax
    inc rdx
    jmp alias_conflict_char
alias_conflict_end:
    cmp byte ptr [rdx],0
    je fallback
alias_conflict_next:
    add rsi,24
    dec rcx
    jmp alias_conflict
checked_alias_conflict:
    test ebp,ebp
    jz line_next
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
    mov rdx,[r15+112]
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
    mov r12,[r15+8]
    mov r13,r14
    sub r13,r12
    cmp qword ptr [r15+32],0
    je aliases_done
    mov eax,9
    xor edi,edi
    mov esi,16781312
    mov edx,3
    mov r10d,0x22
    mov r8,-1
    xor r9d,r9d
    syscall
    cmp rax,-4095
    jae fatal
    mov [r15+48],rax
    mov rax,[r15+40]
    mov [r15+72],rax
    mov qword ptr [r15+120],0
alias_pass:
    mov rax,[r15+72]
    mov r10,[rax]               /* alias */
    mov r11,[rax+8]             /* namespace target */
    cmp qword ptr [r15+120],0
    je have_target
    mov r11,[rax+16]            /* direct call target */
have_target:
    mov rbx,[r15+56]
    cmp r12,rbx
    je choose_buffer2
    /* Initial source is an interior pointer into buffer1. */
    cmp r12,[r15+8]
    jne chosen_buffer
choose_buffer2:
    mov rbx,[r15+48]
chosen_buffer:
    mov rdi,rbx
    mov rsi,r12
    lea r14,[r12+r13]
    xor ebp,ebp                 /* comment state */
rewrite_byte:
    cmp rsi,r14
    jae rewritten
    test ebp,ebp
    jnz copy_byte
    cmp byte ptr [rsi],'/'
    jne boundary
    lea rax,[rsi+1]
    cmp rax,r14
    jae boundary
    cmp byte ptr [rax],'/'
    jne boundary
    mov ebp,1
    jmp copy_byte
boundary:
    cmp rsi,r12
    je try_alias
    mov al,[rsi-1]
    cmp al,':'
    je copy_byte
    call is_alpha
    jc copy_byte
    cmp al,'0'
    jb try_alias
    cmp al,'9'
    jbe copy_byte
try_alias:
    mov rdx,r10
    mov r9,rsi
match_alias:
    cmp byte ptr [rdx],0
    je alias_end
    cmp r9,r14
    jae copy_byte
    mov al,[rdx]
    cmp al,[r9]
    jne copy_byte
    inc rdx
    inc r9
    jmp match_alias
alias_end:
    cmp qword ptr [r15+120],0
    jne direct_space
    lea rax,[r9+2]
    cmp rax,r14
    ja copy_byte
    cmp word ptr [r9],0x3a3a
    jne copy_byte
    mov rdx,r11
    jmp copy_target
direct_space:
    cmp r9,r14
    jae copy_byte
    mov al,[r9]
    cmp al,10
    je copy_byte
    call is_space
    jnc direct_open
    inc r9
    jmp direct_space
direct_open:
    cmp al,'('
    jne copy_byte
    mov rdx,r11
copy_target:
    mov al,[rdx]
    test al,al
    jz copy_colons
    call put_byte
    inc rdx
    jmp copy_target
copy_colons:
    cmp qword ptr [r15+120],0
    jne copy_direct_open
    mov al,':'
    call put_byte
    call put_byte
    lea rsi,[r9+2]
    jmp rewrite_byte
copy_direct_open:
    mov al,'('
    call put_byte
    lea rsi,[r9+1]
    jmp rewrite_byte
copy_byte:
    mov al,[rsi]
    cmp al,10
    jne not_newline
    xor ebp,ebp
not_newline:
    call put_byte
    inc rsi
    jmp rewrite_byte
rewritten:
    mov r12,rbx
    mov r13,rdi
    sub r13,rbx
    cmp qword ptr [r15+120],0
    jne next_alias
    mov rax,[r15+72]
    mov rax,[rax+16]
    cmp byte ptr [rax],0
    je next_alias
    mov qword ptr [r15+120],1
    jmp alias_pass
next_alias:
    mov qword ptr [r15+120],0
    add qword ptr [r15+72],24
    dec qword ptr [r15+32]
    jnz alias_pass
aliases_done:
    lea r14,[r12+r13]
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
/* Append only within the fixed source cap; scratch has sentinel space. */
put_byte:
    push rcx
    mov rcx,rdi
    sub rcx,rbx
    cmp rcx,16777216
    jae fallback
    mov [rdi],al
    inc rdi
    pop rcx
    ret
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
