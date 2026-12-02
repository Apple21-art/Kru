/* Kru R34: freestanding ELF64 ET_DYN -> ELF64 ET_REL code-section writer.
 * Consumes ONLY deterministic R31-R34 native emitter images of layout
 * [512-byte self-contained ELF header][single contiguous position-independent
 * x86-64 code section].  Internal rel32 fixups are already resolved.
 * Exports _start; no unsupported external symbol/relocation claims.
 * Syscall-only, image reconstructed by R0/R2. No host linker/compiler at runtime.
 * The assembly is an auditable development ledger, not the runtime assembler.
 */
.intel_syntax noprefix
.equ OBJECT_FILE_LIMIT,33554432 /* 32MiB ET_REL, shared with native linker. */
.equ OBJECT_INPUT_LIMIT,33554368 /* Leave64B for serializer overhead. */
.global _start
.section .text
_start:
 lea r12,[rip+input]
 xor r8d,r8d
read_again:
 xor eax,eax
 xor edi,edi
 lea rsi,[r12+r8]
 mov edx,OBJECT_INPUT_LIMIT+1
 sub edx,r8d
 syscall
 test eax,eax
 js bad
 jz read_done
 add r8d,eax
 cmp r8d,OBJECT_INPUT_LIMIT
 ja bad
 jmp read_again
read_done:
 cmp r8d,513
 jb bad
 cmp dword ptr [r12],0x464c457f
 jne bad
 cmp byte ptr [r12+4],2
 jne bad
 cmp byte ptr [r12+5],1
 jne bad
 cmp word ptr [r12+16],3
 jne bad
 cmp word ptr [r12+18],62
 jne bad
 cmp dword ptr [r12+20],1
 jne bad
 cmp qword ptr [r12+24],512
 jne bad
 cmp qword ptr [r12+32],64
 jne bad
 /* The R31-34 emitter has two program headers: RX image and NX stack.
  * Reject arbitrary ELF objects that could rely on dynamic relocations or
  * additional sections not representable by this bounded serializer. */
 cmp word ptr [r12+54],56
 jne bad
 cmp word ptr [r12+56],2
 jne bad
 cmp dword ptr [r12+64],1
 jne bad
 cmp dword ptr [r12+68],5
 jne bad
 cmp qword ptr [r12+72],0
 jne bad
 mov rax,qword ptr [r12+96]
 cmp rax,r8
 jne bad
 cmp qword ptr [r12+104],rax
 jne bad
 sub r8d,512
 mov dword ptr [rip+code_size],r8d
 /* Offsets: ELF header 64, text, strtab, aligned symtab, shstrtab,
  * aligned 5 section headers. All bounds checked before any output. */
 mov r9d,r8d
 add r9d,64
 mov dword ptr [rip+strtab_off],r9d
 lea eax,[r9+15]
 and eax,-8
 mov dword ptr [rip+symtab_off],eax
 lea edx,[rax+48]
 mov dword ptr [rip+shstr_off],edx
 lea eax,[rdx+49+7]
 and eax,-8
 mov dword ptr [rip+sht_off],eax
 lea edx,[rax+384]
 cmp edx,OBJECT_FILE_LIMIT
 ja bad
 mov dword ptr [rip+filelen],edx
 /* Output is zero-initialized .bss, no uninitialized section holes. */
 lea r13,[rip+output]
 mov rax,0x00010102464c457f
 mov qword ptr [r13],rax
 mov word ptr [r13+16],1   /* ET_REL */
 mov word ptr [r13+18],62  /* EM_X86_64 */
 mov dword ptr [r13+20],1  /* EV_CURRENT */
 mov eax,dword ptr [rip+sht_off]
 mov qword ptr [r13+40],rax
 mov word ptr [r13+52],64
 mov word ptr [r13+58],64
 mov word ptr [r13+60],6
 mov word ptr [r13+62],4
 /* Copy entire PIC code segment, including _start + internal functions. */
 lea rdi,[r13+64]
 lea rsi,[r12+512]
 mov ecx,dword ptr [rip+code_size]
 rep movsb
 /* strtab: empty-string + _start. */
 mov ecx,dword ptr [rip+strtab_off]
 lea rdi,[r13+rcx]
 lea rsi,[rip+strtab]
 mov ecx,8
 rep movsb
 /* symtab[0]=null, symtab[1]=_start global function in .text. */
 mov ecx,dword ptr [rip+symtab_off]
 lea rbx,[r13+rcx+24]
 mov dword ptr [rbx],1
 mov byte ptr [rbx+4],0x12
 mov word ptr [rbx+6],1
 mov eax,dword ptr [rip+code_size]
 mov qword ptr [rbx+16],rax
 /* shstrtab name offsets 1,7,15,23. */
 mov ecx,dword ptr [rip+shstr_off]
 lea rdi,[r13+rcx]
 lea rsi,[rip+shstrtab]
 mov ecx,49
 rep movsb
 mov ecx,dword ptr [rip+sht_off]
 lea rbx,[r13+rcx]
 /* Section 1: executable .text. */
 mov dword ptr [rbx+64],1
 mov dword ptr [rbx+68],1
 mov qword ptr [rbx+72],6
 mov qword ptr [rbx+88],64
 mov eax,dword ptr [rip+code_size]
 mov qword ptr [rbx+96],rax
 mov qword ptr [rbx+112],16
 /* Section 2: .symtab. Linked to section 3, 1st global is symbol 1. */
 mov dword ptr [rbx+128],7
 mov dword ptr [rbx+132],2
 mov eax,dword ptr [rip+symtab_off]
 mov qword ptr [rbx+152],rax
 mov qword ptr [rbx+160],48
 mov dword ptr [rbx+168],3
 mov dword ptr [rbx+172],1
 mov qword ptr [rbx+176],8
 mov qword ptr [rbx+184],24
 /* Section 3: .strtab. */
 mov dword ptr [rbx+192],15
 mov dword ptr [rbx+196],3
 mov eax,dword ptr [rip+strtab_off]
 mov qword ptr [rbx+216],rax
 mov qword ptr [rbx+224],8
 mov qword ptr [rbx+240],1
 /* Section 4: .shstrtab. */
 mov dword ptr [rbx+256],23
 mov dword ptr [rbx+260],3
 mov eax,dword ptr [rip+shstr_off]
 mov qword ptr [rbx+280],rax
 mov qword ptr [rbx+288],49
 /* Section 5: .note.GNU-stack; zero-size non-exec stack descriptor. */
 mov dword ptr [rbx+320],33
 mov dword ptr [rbx+324],1
 mov eax,dword ptr [rip+shstr_off]
 add eax,49
 mov qword ptr [rbx+344],rax
 mov qword ptr [rbx+368],1
 mov qword ptr [rbx+304],1
 /* Complete short-write-safe stdout output. */
 mov rbx,r13
 mov r14d,dword ptr [rip+filelen]
write_again:
 test r14d,r14d
 jz good
 mov eax,1
 mov edi,1
 mov rsi,rbx
 mov edx,r14d
 syscall
 test eax,eax
 jle bad
 add rbx,rax
 sub r14d,eax
 jmp write_again
good:
 xor edi,edi
 mov eax,60
 syscall
bad:
 mov edi,2
 mov eax,60
 syscall
.section .rodata
strtab: .asciz ""
 .asciz "_start"
shstrtab: .ascii "\0.text\0.symtab\0.strtab\0.shstrtab\0.note.GNU-stack\0"
.section .bss
.align 16
/* Demand-paged linear byte spans; only actual packet/output pages are used. */
input: .skip OBJECT_INPUT_LIMIT+8
output: .skip OBJECT_FILE_LIMIT
code_size: .long 0
strtab_off: .long 0
symtab_off: .long 0
shstr_off: .long 0
sht_off: .long 0
filelen: .long 0
