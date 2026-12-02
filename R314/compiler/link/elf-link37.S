/* R37 freestanding bounded ELF64 static-PIE linker, development assembly ledger.
 * Release uses literal ELF/R2 bytes, never host assembler/linker at runtime.
 * Wire remains KRULNK35; 1..8 ET_REL inputs, each <=32MiB.
 * Multiple RX/R/RW PROGBITS and RW NOBITS sections; PC32/PLT32/PC64.
 * Absolute 32/32S/64 permitted ONLY against SHN_ABS (load-independent).
 * No dynamic loader or runtime relocations; alloc absolute pointers rejected.
 */
.intel_syntax noprefix
.equ LINK_OBJECT_LIMIT,33554432
.equ LINK_PACKET_LIMIT,268435504 /* 16+8*4+8*32MiB. */
.equ LINK_IMAGE_LIMIT,67108864   /* 64MiB initialized image. */
.equ LINK_MEMORY_LIMIT,134217728 /* 128MiB including zero-fill BSS. */
.global _start
.section .text
_start:
 cld
.ifdef KRU_R311_LAYOUT
 cmp qword ptr [rsp],1
 je .L311_args_ok
 cmp qword ptr [rsp],2
 jne bad
 mov rdi,[rsp+16]
 lea rsi,[rip+compact_option]
 call streq
 test eax,eax
 jz bad
 mov byte ptr [rip+compact_layout],1
.L311_args_ok:
.endif
 lea r12,[rip+input]
 xor r14d,r14d
read_input:
 xor eax,eax
 xor edi,edi
 lea rsi,[r12+r14]
 mov edx,LINK_PACKET_LIMIT+1
 sub edx,r14d
 jbe bad
 syscall
 test rax,rax
 js bad
 jz input_done
 add r14d,eax
 cmp r14d,LINK_PACKET_LIMIT
 ja bad
 jmp read_input
input_done:
 cmp r14d,20
 jb bad
 mov rax,0x35334b4e4c55524b
 cmp [r12],rax
 jne bad
 mov eax,[r12+8]
 test eax,eax
 jz bad
 cmp eax,8
 ja bad
 mov [rip+nobj],eax
 cmp dword ptr [r12+12],0
 jne bad
 lea eax,[rax*4+16]
 cmp eax,r14d
 ja bad
 lea r15,[r12+rax]
 xor r9d,r9d
packet_loop:
 cmp r9d,[rip+nobj]
 jae packet_done
 mov eax,[r12+r9*4+16]
 cmp eax,64
 jb bad
 cmp eax,LINK_OBJECT_LIMIT
 ja bad
 mov edx,eax
 lea rcx,[r15+rdx]
 lea rbx,[r12+r14]
 cmp rcx,rbx
 ja bad
 mov edi,r9d
 call object_at
 mov [rbp],r15
 mov [rbp+8],eax
 mov r15,rcx
 inc r9d
 jmp packet_loop
packet_done:
 lea rax,[r12+r14]
 cmp r15,rax
 jne bad
 xor r9d,r9d
validate_loop:
 cmp r9d,[rip+nobj]
 jae validated
 mov edi,r9d
 call validate_object
 inc r9d
 jmp validate_loop
validated:
 /* Layout in protection order. Align later LOAD addresses to pages.
  * BSS follows all initialized RW bytes and consumes memory only. */
.ifdef KRU_R311_LAYOUT
 /* Validation already established all nonempty segment classes. Align each
    individual section afterwards, exactly as for the historical layout. */
 mov eax,512
 cmp byte ptr [rip+compact_layout],0
 je .L311_text_base
 mov eax,176                  /* ELF64 header, RX LOAD and NX GNU_STACK */
 cmp dword ptr [rip+have_ro],0
 je .L311_no_ro
 add eax,56
.L311_no_ro:
 cmp dword ptr [rip+have_rw],0
 je .L311_text_base
 add eax,56
.L311_text_base:
 mov [rip+text_base],eax
 mov [rip+cursor],eax
.else
 mov dword ptr [rip+cursor],512
.endif
 mov dword ptr [rip+layoutclass],1
class_loop:
 mov eax,[rip+layoutclass]
 cmp eax,4
 ja layout_done
 cmp eax,1
 je layout_objects
 cmp eax,4
 je layout_objects
 mov eax,[rip+cursor]
 add eax,4095
 and eax,-4096
 mov [rip+cursor],eax
 mov ecx,[rip+layoutclass]
 cmp ecx,2
 jne save_rwstart
 mov [rip+rostart],eax
 jmp layout_objects
save_rwstart:
 mov [rip+rwstart],eax
layout_objects:
 xor r9d,r9d
layout_obj:
 cmp r9d,[rip+nobj]
 jae class_done
 mov edi,r9d
 call object_at
 xor r10d,r10d
layout_sec:
 cmp r10d,[rbp+24]
 jae layout_next_obj
 mov edi,r9d
 mov esi,r10d
 call map_at
 mov eax,[rip+layoutclass]
 cmp [rbx+8],eax
 jne layout_next_sec
 mov eax,[rip+cursor]
 mov edx,[rbx+12]
 dec edx
 add eax,edx
 jc bad
 not edx
 and eax,edx
 mov [rbx],eax
 add eax,[rbx+4]
 jc bad
 cmp eax,LINK_MEMORY_LIMIT
 ja bad
 cmp dword ptr [rip+layoutclass],4
 je layout_limit_ok
 cmp eax,LINK_IMAGE_LIMIT
 ja bad
layout_limit_ok:
 mov [rip+cursor],eax
layout_next_sec:
 inc r10d
 jmp layout_sec
layout_next_obj:
 inc r9d
 jmp layout_obj
class_done:
 mov eax,[rip+cursor]
 mov ecx,[rip+layoutclass]
 cmp ecx,1
 jne class_not_text
.ifdef KRU_R311_LAYOUT
 cmp eax,[rip+text_base]
.else
 cmp eax,512
.endif
 je bad
 mov [rip+textend],eax
class_not_text:
 cmp ecx,2
 jne class_not_ro
 mov [rip+roend],eax
class_not_ro:
 cmp ecx,3
 jne class_not_data
 mov [rip+dataend],eax
class_not_data:
 inc dword ptr [rip+layoutclass]
 jmp class_loop
layout_done:
 mov eax,[rip+cursor]
 mov [rip+memend],eax
 /* File must include RW page gap only if a RW segment actually exists. */
 mov eax,[rip+dataend]
.ifdef KRU_R311_LAYOUT
 cmp byte ptr [rip+compact_layout],0
 je .L311_rw_file
 cmp eax,[rip+rwstart]
 je .L311_last_initialized
.L311_rw_file:
.endif
 cmp dword ptr [rip+have_rw],0
 jne file_length_ready
.ifdef KRU_R311_LAYOUT
.L311_last_initialized:
.endif
 mov eax,[rip+roend]
 cmp dword ptr [rip+have_ro],0
 jne file_length_ready
 mov eax,[rip+textend]
file_length_ready:
 mov [rip+filelen],eax
 lea r13,[rip+output]
 xor r9d,r9d
copy_obj:
 cmp r9d,[rip+nobj]
 jae copy_done
 mov edi,r9d
 call object_at
 xor r10d,r10d
copy_sec:
 cmp r10d,[rbp+24]
 jae copy_next_obj
 mov edi,r9d
 mov esi,r10d
 call map_at
 cmp dword ptr [rbx+8],0
 je copy_next_sec
 cmp dword ptr [rbx+8],4
 je copy_next_sec
 mov ecx,[rbx+4]
 mov edi,[rbx]
 add rdi,r13
 push rdi
 push rcx
 mov ecx,r10d
 call section_at
 mov rsi,[rbx+24]
 add rsi,[rbp]
 pop rcx
 pop rdi
 rep movsb
copy_next_sec:
 inc r10d
 jmp copy_sec
copy_next_obj:
 inc r9d
 jmp copy_obj
copy_done:
 /* Validate EVERY symbol's string, binding, section, extent. Duplicate strong
  * definitions rejected; strong overrides weak even same-object references. */
 mov dword ptr [rip+entry],-1
 xor r9d,r9d
symbols_obj:
 cmp r9d,[rip+nobj]
 jae symbols_done
 mov edi,r9d
 call object_at
 xor r10d,r10d
symbols_sym:
 cmp r10d,[rbp+28]
 jae symbols_next_obj
 mov edi,r9d
 mov esi,r10d
 call symbol_name
 mov [rip+currentname],rax
 mov edi,r9d
 mov esi,r10d
 call get_symbol
 movzx eax,byte ptr [rbx+4]
 shr eax,4
 cmp eax,2
 ja bad
 mov [rip+currentbind],eax
 movzx eax,word ptr [rbx+6]
 test eax,eax
 jz symbols_next_sym
 mov edi,r9d
 call defined_position
 cmp dword ptr [rip+currentbind],0
 je symbols_next_sym
 mov rdi,[rip+currentname]
 call lookup_global
 cmp edx,1
 jne bad
 mov rdi,[rip+currentname]
 lea rsi,[rip+start_name]
 call streq
 test eax,eax
 jz symbols_next_sym
 /* Chosen _start must be defined in executable storage. */
 mov rdi,[rip+currentname]
 call lookup_global
 mov [rip+entry],eax
 cmp dword ptr [rip+foundclass],1
 jne bad
 /* A label at end-of-text may relocate, but cannot be the entrypoint. */
 mov eax,[rip+foundvalue]
 cmp eax,[rip+foundsize]
 jae bad
symbols_next_sym:
 inc r10d
 jmp symbols_sym
symbols_next_obj:
 inc r9d
 jmp symbols_obj
symbols_done:
 cmp dword ptr [rip+entry],-1
 je bad
 /* Relocation validation and application: SHT_RELA may target any supported
  * allocated section except NOBITS. Nonallocated targets are rejected too. */
 xor r9d,r9d
reloc_obj:
 cmp r9d,[rip+nobj]
 jae reloc_done
 mov edi,r9d
 call object_at
 xor r10d,r10d
reloc_sec:
 cmp r10d,[rbp+24]
 jae reloc_next_obj
 mov ecx,r10d
 call section_at
 cmp dword ptr [rbx+4],4
 jne reloc_next_sec
 mov eax,[rbx+40]
 cmp eax,[rbp+52]
 jne bad
 mov esi,[rbx+44]
 cmp esi,[rbp+24]
 jae bad
 mov edi,r9d
 push rbx
 call map_at
 mov eax,[rbx+8]
 test eax,eax
 jz bad
 cmp eax,4
 je bad
 mov eax,[rbx]
 mov [rip+targetoff],eax
 mov eax,[rbx+4]
 mov [rip+targetsize],eax
 pop rbx
 mov rax,[rbx+24]
 add rax,[rbp]
 mov [rip+relaptr],rax
 mov eax,[rbx+32]
 mov [rip+relabytes],eax
 mov dword ptr [rip+relacursor],0
reloc_entry:
 mov eax,[rip+relacursor]
 cmp eax,[rip+relabytes]
 jae reloc_next_sec
 mov rbx,[rip+relaptr]
 add rbx,rax
 mov rax,[rbx]
 mov rdx,rax
 shr rdx,32
 jnz bad
 mov [rip+relocoff],eax
 mov ecx,[rbx+8]
 mov [rip+reloctype],ecx
 mov edx,4
 cmp ecx,2
 je reloc_type_ready
 cmp ecx,4
 je reloc_type_ready
 cmp ecx,10
 je reloc_type_ready
 cmp ecx,11
 je reloc_type_ready
 mov edx,8
 cmp ecx,24
 je reloc_type_ready
 cmp ecx,1
 jne bad
reloc_type_ready:
 mov [rip+relocwidth],edx
 mov ecx,[rip+targetsize]
 cmp ecx,edx
 jb bad
 sub ecx,edx
 cmp eax,ecx
 ja bad
 mov rax,[rbx+16]
 mov [rip+relocadd],rax
 mov esi,[rbx+12]
 mov edi,r9d
 call resolve_symbol
 /* edx is provenance: 0 section-relative, 1 absolute, 2 weak-zero. */
 mov ecx,[rip+reloctype]
 cmp ecx,2
 je reloc_pc
 cmp ecx,4
 je reloc_pc
 cmp ecx,24
 je reloc_pc
 cmp edx,1
 je reloc_absolute
 cmp edx,2
 jne bad /* load bias would be required for a section absolute pointer */
reloc_absolute:
 cmp dword ptr [rip+reloctype],1
 je reloc_absolute64
 add rax,[rip+relocadd]
 jo bad
 mov ecx,[rip+reloctype]
 cmp ecx,10
 jne reloc_signed32
 mov edx,eax
 cmp rdx,rax
 jne bad
 jmp reloc_store32
reloc_signed32:
 movsxd rdx,eax
 cmp rdx,rax
 jne bad
 jmp reloc_store32
reloc_absolute64:
 /* ELF64 R_X86_64_64 stores the low 64 bits of S+A. Neither signed
  * overflow nor unsigned carry is an error for this full-width field. */
 add rax,[rip+relocadd]
 jmp reloc_store64
reloc_pc:
 test edx,edx
 jnz bad /* PC-relative SHN_ABS or weak-zero would depend on load bias */
.ifdef KRU_R311_LAYOUT
 cmp dword ptr [rip+reloctype],24
 jne .L311_pc32
 add rax,[rip+relocadd]
 mov ecx,[rip+targetoff]
 add ecx,[rip+relocoff]
 sub rax,rcx
 jmp reloc_store64
.L311_pc32:
.endif
 add rax,[rip+relocadd]
 jo bad
 mov ecx,[rip+targetoff]
 add ecx,[rip+relocoff]
 sub rax,rcx
 jo bad
 cmp dword ptr [rip+reloctype],24
 je reloc_store64
 movsxd rdx,eax
 cmp rdx,rax
 jne bad
reloc_store32:
 mov ecx,[rip+targetoff]
 add ecx,[rip+relocoff]
 mov [r13+rcx],eax
 jmp reloc_stored
reloc_store64:
 mov ecx,[rip+targetoff]
 add ecx,[rip+relocoff]
 mov [r13+rcx],rax
reloc_stored:
 add dword ptr [rip+relacursor],24
 jmp reloc_entry
reloc_next_sec:
 inc r10d
 jmp reloc_sec
reloc_next_obj:
 inc r9d
 jmp reloc_obj
reloc_done:
 /* ELF image: RX headers/text, optional R, optional RW, NX GNU_STACK. */
 mov rax,0x00010102464c457f
 mov [r13],rax
 mov word ptr [r13+16],3
 mov word ptr [r13+18],62
 mov dword ptr [r13+20],1
 mov eax,[rip+entry]
 mov [r13+24],rax
 mov qword ptr [r13+32],64
 mov word ptr [r13+52],64
 mov word ptr [r13+54],56
 mov dword ptr [r13+64],1
 mov dword ptr [r13+68],5
 mov eax,[rip+textend]
 mov [r13+96],rax
 mov [r13+104],rax
 mov qword ptr [r13+112],4096
 mov edi,120
 mov ecx,2
 cmp dword ptr [rip+have_ro],0
 je headers_rw
 mov dword ptr [r13+rdi],1
 mov dword ptr [r13+rdi+4],4
 mov eax,[rip+rostart]
 mov [r13+rdi+8],rax
 mov [r13+rdi+16],rax
 mov [r13+rdi+24],rax
 mov edx,[rip+roend]
 sub edx,eax
 mov [r13+rdi+32],rdx
 mov [r13+rdi+40],rdx
 mov qword ptr [r13+rdi+48],4096
 add edi,56
 inc ecx
headers_rw:
 cmp dword ptr [rip+have_rw],0
 je headers_stack
 mov dword ptr [r13+rdi],1
 mov dword ptr [r13+rdi+4],6
 mov eax,[rip+rwstart]
 mov [r13+rdi+8],rax
 mov [r13+rdi+16],rax
 mov [r13+rdi+24],rax
 mov edx,[rip+dataend]
 sub edx,eax
 mov [r13+rdi+32],rdx
.ifdef KRU_R311_LAYOUT
 /* A BSS-only segment has no bytes in the file. A page-aligned offset
    of zero is congruent with its independently page-aligned address. */
 test edx,edx
 jnz .L311_bss_done
 cmp byte ptr [rip+compact_layout],0
 je .L311_bss_done
 mov qword ptr [r13+rdi+8],0
.L311_bss_done:
.endif
 mov edx,[rip+memend]
 sub edx,eax
 mov [r13+rdi+40],rdx
 mov qword ptr [r13+rdi+48],4096
 add edi,56
 inc ecx
headers_stack:
 mov [r13+56],cx
 mov dword ptr [r13+rdi],0x6474e551
 mov dword ptr [r13+rdi+4],6
 /* Match the direct Machine ELF GNU_STACK p_align=16. */
 mov qword ptr [r13+rdi+48],16
 mov edx,[rip+filelen]
 mov rsi,r13
write_output:
 mov eax,1
 mov edi,1
 syscall
 test rax,rax
 jle bad
 add rsi,rax
 sub rdx,rax
 jnz write_output
 xor edi,edi
 mov eax,60
 syscall
/* edi object => rbp record; preserves all except rbp. */
object_at:
 lea rbp,[rip+objects]
 push rax
 mov eax,edi
 shl eax,6
 add rbp,rax
 pop rax
 ret
/* edi object, esi section => rbx map. Preserves rcx,rdx,rax. */
map_at:
 push rax
 mov eax,edi
 shl eax,5
 add eax,esi
 shl eax,4
 lea rbx,[rip+maps]
 add rbx,rax
 pop rax
 ret
/* rbp object, ecx section => rbx shdr. Preserves rcx. */
section_at:
 mov rbx,[rbp+16]
 push rcx
 shl rcx,6
 add rbx,rcx
 pop rcx
 ret
/* rbp object, eax offset edx size => checked. */
range_check:
 mov ecx,[rbp+8]
 cmp eax,ecx
 ja bad
 sub ecx,eax
 cmp edx,ecx
 ja bad
 ret
/* edi object => validate header, bounded sections and single symtab. */
validate_object:
 call object_at
 mov r11,[rbp]
 cmp dword ptr [r11],0x464c457f
 jne bad
 cmp byte ptr [r11+4],2
 jne bad
 cmp byte ptr [r11+5],1
 jne bad
 cmp byte ptr [r11+6],1
 jne bad
 cmp word ptr [r11+16],1
 jne bad
 cmp word ptr [r11+18],62
 jne bad
 cmp dword ptr [r11+20],1
 jne bad
 cmp word ptr [r11+52],64
 jne bad
 cmp word ptr [r11+58],64
 jne bad
 movzx eax,word ptr [r11+60]
 test eax,eax
 jz bad
 cmp eax,32
 ja bad
 mov [rbp+24],eax
 mov edx,eax
 shl edx,6
 mov rax,[r11+40]
 mov rcx,rax
 shr rcx,32
 jnz bad
 call range_check
 add rax,r11
 mov [rbp+16],rax
 /* Extended numbering is unsupported: canonical null section is all zero. */
 mov rbx,rax
 xor ecx,ecx
validate_null_section:
 cmp qword ptr [rbx+rcx*8],0
 jne bad
 inc ecx
 cmp ecx,8
 jb validate_null_section
 xor r10d,r10d
validate_section:
 cmp r10d,[rbp+24]
 jae validate_sections_done
 mov ecx,r10d
 call section_at
 mov rax,[rbx+24]
 mov rdx,[rbx+32]
 mov rcx,rax
 or rcx,rdx
 shr rcx,32
 jnz bad
 cmp dword ptr [rbx+4],8
 je section_nobits
 call range_check
 jmp section_range_done
section_nobits:
 /* sh_offset is conceptual for NOBITS, size has no backing bytes. */
 cmp eax,[rbp+8]
 ja bad
section_range_done:
 mov r8,[rbx+8]
 test r8,2
 jz section_nonalloc
 /* Plain allocated sections accept A/W/X. R311 additionally validates readonly literals. */
.ifdef KRU_R311_LAYOUT
 test r8,0x30
 jz .L311_plain_section
 /* SHF_MERGE input is retained verbatim. Restrict this domain to readonly
    allocated PROGBITS. Every element and every multi-byte terminator fits. */
 cmp r8,0x12
 je .L311_merge_elements
 cmp r8,0x32
 jne bad
.L311_merge_elements:
 cmp dword ptr [rbx+4],1
 jne bad
 mov rcx,[rbx+56]
 test rcx,rcx
 jz bad
 mov rax,[rbx+32]
 xor edx,edx
 div rcx
 test rdx,rdx
 jnz bad
 test r8,0x20
 jz .L311_flags_ok
 cmp qword ptr [rbx+32],0
 je .L311_flags_ok
 mov rsi,[rbx+24]
 add rsi,[rbp]
 add rsi,[rbx+32]
 sub rsi,rcx
.L311_terminator:
 cmp byte ptr [rsi],0
 jne bad
 inc rsi
 dec rcx
 jnz .L311_terminator
 jmp .L311_flags_ok
.L311_plain_section:
.endif
 mov rcx,r8
 and rcx,-8
 jnz bad
.ifdef KRU_R311_LAYOUT
.L311_flags_ok:
.endif
 mov eax,[rbx+4]
 cmp eax,1
 je section_progbits
 cmp eax,8
 jne bad
 mov eax,4
 test r8,1
 jz bad
 test r8,4
 jnz bad
 jmp section_alloc_class
section_progbits:
 mov eax,2
 test r8,4
 jz section_check_writable
 test r8,1
 jnz bad
 mov eax,1
 jmp section_alloc_class
section_check_writable:
 test r8,1
 jz section_alloc_class
 mov eax,3
section_alloc_class:
 mov rdx,[rbx+48]
 test rdx,rdx
 jnz section_alignment_nonzero
 mov edx,1
section_alignment_nonzero:
 cmp rdx,4096
 ja bad
 lea rcx,[rdx-1]
 test rcx,rdx
 jnz bad
 mov r8d,[rbx+32]
 push rax
 mov edi,r9d
 mov esi,r10d
 call map_at
 pop rax
 mov [rbx+4],r8d
 mov [rbx+8],eax
 mov [rbx+12],edx
 test r8d,r8d
 jz section_next
 cmp eax,2
 jne section_have_rw
 mov dword ptr [rip+have_ro],1
 jmp section_next
section_have_rw:
 cmp eax,3
 jb section_next
 mov dword ptr [rip+have_rw],1
 jmp section_next
section_nonalloc:
 mov eax,[rbx+4]
 cmp eax,2
 je section_symtab
 cmp eax,4
 je section_rela
 cmp eax,9
 je bad /* REL cannot be silently ignored */
 cmp eax,17
 je bad /* COMDAT/group selection is not implemented */
 jmp section_next
section_symtab:
 cmp qword ptr [rbp+32],0
 jne bad
 cmp qword ptr [rbx+56],24
 jne bad
 mov eax,[rbx+32]
 xor edx,edx
 mov ecx,24
 div ecx
 test edx,edx
 jnz bad
 test eax,eax
 jz bad
 cmp eax,512
 ja bad
 mov [rbp+28],eax
 mov rax,[rbx+24]
 add rax,[rbp]
 mov [rbp+32],rax
 mov [rbp+52],r10d
 mov eax,[rbx+40]
 mov [rbp+56],eax
 jmp section_next
section_rela:
 cmp qword ptr [rbx+56],24
 jne bad
 mov eax,[rbx+32]
 xor edx,edx
 mov ecx,24
 div ecx
 test edx,edx
 jnz bad
 cmp eax,1024
 ja bad
section_next:
 inc r10d
 jmp validate_section
validate_sections_done:
 cmp qword ptr [rbp+32],0
.ifdef KRU_R311_LAYOUT
 jne .L311_validate_symbols
 /* GNU as omits .symtab for literal-only objects. All symbol walkers use
    the zero per-object count. Even an empty relocation table needs a
    genuine linked symbol table. Dynamic symbol tables are outside this ABI. */
 xor r10d,r10d
.L311_symbolless_section:
 cmp r10d,[rbp+24]
 jae .L311_symbolless_done
 mov ecx,r10d
 call section_at
 cmp dword ptr [rbx+4],4
 je bad
 cmp dword ptr [rbx+4],11
 je bad
 inc r10d
 jmp .L311_symbolless_section
.L311_symbolless_done:
 ret
.L311_validate_symbols:
.else
 je bad
.endif
 mov rbx,[rbp+32]
 mov rax,[rbx]
 or rax,[rbx+8]
 or rax,[rbx+16]
 jnz bad
 mov ecx,[rbp+56]
 cmp ecx,[rbp+24]
 jae bad
 call section_at
 cmp dword ptr [rbx+4],3
 jne bad
 mov rax,[rbx+24]
 add rax,[rbp]
 mov [rbp+40],rax
 mov eax,[rbx+32]
 test eax,eax
 jz bad
 mov [rbp+48],eax
 ret
/* edi obj esi symbol => rbx symbol; rbp updated. */
get_symbol:
 call object_at
 cmp esi,[rbp+28]
 jae bad
 mov rbx,[rbp+32]
 push rax
 imul eax,esi,24
 add rbx,rax
 pop rax
 ret
/* edi obj esi symbol => rax valid NUL terminated symbol name. */
symbol_name:
 call get_symbol
 mov eax,[rbx]
 cmp eax,[rbp+48]
 jae bad
 add rax,[rbp+40]
 mov rdx,rax
 mov ecx,[rbp+48]
 add rcx,[rbp+40]
name_loop:
 cmp rdx,rcx
 jae bad
 cmp byte ptr [rdx],0
 je name_done
 inc rdx
 jmp name_loop
name_done:
 ret
/* String equality, clobber eax/edx/rdi/rsi. */
streq:
 xor eax,eax
strcmp_loop:
 mov dl,[rdi]
 cmp dl,[rsi]
 jne strcmp_done
 test dl,dl
 jz strcmp_equal
 inc rdi
 inc rsi
 jmp strcmp_loop
strcmp_equal:
 mov eax,1
strcmp_done:
 ret
/* edi obj rbx symbol => rax image address, edx provenance 0=section/1=ABS.
 * Accept end labels for ordinary relocations, validate st_size within section.
 * Preserves r8/r9/r10/r11. rbp is object on return. */
defined_position:
 movzx esi,word ptr [rbx+6]
 mov rax,[rbx+8]
 cmp esi,0xfff1
 je defined_abs
 cmp esi,[rbp+24]
 jae bad
 test esi,esi
 jz bad
 mov rcx,rax
 shr rcx,32
 jnz bad
 push rax
 push qword ptr [rbx+16]
 call map_at
 cmp dword ptr [rbx+8],0
 je bad
 pop rdx
 pop rax
 cmp eax,[rbx+4]
 ja bad
 mov ecx,[rbx+4]
 sub ecx,eax
 cmp rdx,rcx
 ja bad
 mov ecx,[rbx+8]
 mov [rip+positionclass],ecx
 mov [rip+positionvalue],eax
 mov ecx,[rbx+4]
 mov [rip+positionsize],ecx
 add eax,[rbx]
 xor edx,edx
 ret
defined_abs:
 mov dword ptr [rip+positionclass],0
 mov edx,1
 ret
/* Global resolver rdi name. eax value, edx 1=chosen/0=missing.
 * Strong duplicates rejected; first weak wins. Preserve outer r9/r10/rbp.
 * Result provenance/class retained in found* globals. */
lookup_global:
 push r9
 push r10
 push rbp
 mov [rip+query],rdi
 mov dword ptr [rip+foundbind],0
 mov dword ptr [rip+foundcount],0
 xor r9d,r9d
lookup_obj:
 cmp r9d,[rip+nobj]
 jae lookup_done
 mov edi,r9d
 call object_at
 xor r10d,r10d
lookup_sym:
 cmp r10d,[rbp+28]
 jae lookup_next_obj
 mov edi,r9d
 mov esi,r10d
 call get_symbol
 movzx eax,word ptr [rbx+6]
 test eax,eax
 jz lookup_next_sym
 movzx eax,byte ptr [rbx+4]
 shr eax,4
 cmp eax,1
 je lookup_candidate
 cmp eax,2
 jne lookup_next_sym
lookup_candidate:
 mov [rip+candidatebind],eax
 mov edi,r9d
 mov esi,r10d
 call symbol_name
 mov rsi,rax
 mov rdi,[rip+query]
 call streq
 test eax,eax
 jz lookup_next_sym
 mov eax,[rip+candidatebind]
 cmp eax,1
 jne lookup_weak
 cmp dword ptr [rip+foundbind],1
 je bad
 jmp lookup_choose
lookup_weak:
 cmp dword ptr [rip+foundbind],0
 jne lookup_next_sym
lookup_choose:
 mov [rip+foundbind],eax
 mov edi,r9d
 mov esi,r10d
 call get_symbol
 call defined_position
 mov [rip+foundaddress],rax
 mov [rip+foundprovenance],edx
 mov eax,[rip+positionclass]
 mov [rip+foundclass],eax
 mov eax,[rip+positionvalue]
 mov [rip+foundvalue],eax
 mov eax,[rip+positionsize]
 mov [rip+foundsize],eax
 mov dword ptr [rip+foundcount],1
lookup_next_sym:
 inc r10d
 jmp lookup_sym
lookup_next_obj:
 inc r9d
 jmp lookup_obj
lookup_done:
 mov rax,[rip+foundaddress]
 mov edx,[rip+foundcount]
 pop rbp
 pop r10
 pop r9
 ret
/* edi obj esi symbol => rax address edx provenance; globals always resolved. */
resolve_symbol:
 call get_symbol
 movzx eax,byte ptr [rbx+4]
 shr eax,4
 test eax,eax
 jz resolve_local
 mov [rip+resolvebind],eax
 call symbol_name
 mov rdi,rax
 call lookup_global
 test edx,edx
 jnz resolve_found
 cmp dword ptr [rip+resolvebind],2
 jne bad
 xor eax,eax
 mov edx,2
 ret
resolve_found:
 mov edx,[rip+foundprovenance]
 ret
resolve_local:
 jmp defined_position
bad:
.ifdef KRU_R311_LAYOUT
 cmp byte ptr [rip+compact_layout],0
 je .L311_status_only
 mov eax,1
 mov edi,2
 lea rsi,[rip+compact_invalid]
 mov edx,compact_invalid_end-compact_invalid
 syscall
.L311_status_only:
.endif
 mov eax,60
 mov edi,1
 syscall
.section .rodata
start_name: .asciz "_start"
.section .bss
.align 16
/* Linear demand-paged byte buffers, not a program-size graph. */
input: .skip LINK_PACKET_LIMIT+8
output: .skip LINK_IMAGE_LIMIT
objects: .skip 512
maps: .skip 4096
nobj: .long 0
cursor: .long 0
layoutclass: .long 0
textend: .long 0
rostart: .long 0
roend: .long 0
rwstart: .long 0
dataend: .long 0
memend: .long 0
filelen: .long 0
have_ro: .long 0
have_rw: .long 0
entry: .long 0
currentname: .quad 0
currentbind: .long 0
query: .quad 0
candidatebind: .long 0
foundbind: .long 0
foundcount: .long 0
foundaddress: .quad 0
foundprovenance: .long 0
foundclass: .long 0
foundvalue: .long 0
foundsize: .long 0
positionclass: .long 0
positionvalue: .long 0
positionsize: .long 0
resolvebind: .long 0
targetoff: .long 0
targetsize: .long 0
relaptr: .quad 0
relabytes: .long 0
relacursor: .long 0
relocoff: .long 0
reloctype: .long 0
relocwidth: .long 0
relocadd: .quad 0

.ifdef KRU_R311_LAYOUT
.section .rodata
compact_option: .asciz "--compact"
compact_invalid: .ascii "kru link: invalid or unsupported object, symbol, or relocation\n"
compact_invalid_end:
.section .bss
.balign 4
text_base: .skip 4
compact_layout: .skip 1
.endif
