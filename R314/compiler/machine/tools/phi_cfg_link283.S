/* Kru R283: fail-closed, syscall-only native linker for two predecessor-
 * specific R282 Machine PHI edge blocks and a shared successor. It builds
 * an executable ET_EXEC test CFG with both real branch relocations and
 * patched edge successor jumps. No runtime C/LLVM/Python, heap, or loader.
 * This is a *bounded Machine-CFG integration test*, not full-function
 * source/SSA lowering or physical register allocation.
 *
 * Input KCFG283! v1: magic8, version u32, cond_slot u32, output_slot u32,
 * layout_slot_count u32, true_packet_len u32, false_packet_len u32;
 * then slot_count raw initial u64 values, then two complete KMCF282! packets.
 * Both packets must have equal typed layout/frame/function/successor and
 * different predecessors; the first is the true branch. Output is one
 * static x86-64 ET_EXEC ELF, printing exactly one output slot's 8 raw bytes.
 * Invalid packets: status 64, zero stdout. I/O error: status 74.
 */
.intel_syntax noprefix
.equ MAX_IN, 1000000
.equ MAX_OUT, 1000000
.equ ELF_TEXT, 4096
.equ ELF_BASE, 0x400000
.section .rodata
kcfg_magic: .ascii "KCFG283!"
kmcf_magic: .ascii "KMCF282!"
/* 41 5b e9 00 00 00 00 c3 (restore R11; jump; test-only RET). */
tail_magic: .byte 0x41,0x5b,0xe9,0,0,0,0,0xc3
.section .bss
.balign 16
input_data: .skip MAX_IN+1
output_data: .skip MAX_OUT
layout_hash: .skip 32768*4
input_size: .quad 0
slot_count: .long 0
cond_slot: .long 0
observe_slot: .long 0
ptrue: .quad 0
pfalse: .quad 0
true_len: .long 0
false_len: .long 0
true_code: .quad 0
false_code: .quad 0
true_code_len: .long 0
false_code_len: .long 0
patch_table: .long 0
patch_true_branch: .long 0
patch_false_branch: .long 0
patch_true_exit: .long 0
patch_false_exit: .long 0
true_entry: .long 0
false_entry: .long 0
successor_entry: .long 0
output_len: .long 0
.section .text
.global _start
.macro E8 imm
    mov byte ptr [r10+r15],\imm
    inc r15d
.endm
.macro E32 src
    mov dword ptr [r10+r15],\src
    add r15d,4
.endm
_start:
    /* No CLI arguments; all data must be encoded in a bounded packet. */
    cmp qword ptr [rsp],1
    jne format_error
    xor r12d,r12d
.Lread:
    cmp r12d,MAX_IN+1
    jae format_error
    xor eax,eax
    xor edi,edi
    lea rsi,[rip+input_data]
    add rsi,r12
    mov edx,MAX_IN+1
    sub edx,r12d
    syscall
    cmp rax,-4
    je .Lread
    test rax,rax
    js io_error
    jz .Lread_done
    add r12,rax
    jmp .Lread
.Lread_done:
    cmp r12,32
    jb format_error
    mov rax,qword ptr [rip+kcfg_magic]
    cmp qword ptr [rip+input_data],rax
    jne format_error
    cmp dword ptr [rip+input_data+8],1
    jne format_error
    mov eax,[rip+input_data+20]
    cmp eax,2
    jb format_error
    cmp eax,8194
    ja format_error
    mov [rip+slot_count],eax
    mov eax,[rip+input_data+12]
    test eax,eax
    jz format_error
    cmp eax,[rip+slot_count]
    ja format_error
    mov [rip+cond_slot],eax
    mov eax,[rip+input_data+16]
    test eax,eax
    jz format_error
    cmp eax,[rip+slot_count]
    ja format_error
    mov [rip+observe_slot],eax
    mov eax,[rip+input_data+24]
    cmp eax,70
    jb format_error
    cmp eax,300000
    ja format_error
    mov [rip+true_len],eax
    mov eax,[rip+input_data+28]
    cmp eax,70
    jb format_error
    cmp eax,300000
    ja format_error
    mov [rip+false_len],eax
    mov eax,[rip+slot_count]
    lea rbx,[rax*8+32]
    mov eax,[rip+true_len]
    add rbx,rax
    mov eax,[rip+false_len]
    add rbx,rax
    cmp rbx,r12
    jne format_error
    mov eax,[rip+slot_count]
    shl eax,3
    lea r13,[rip+input_data+32]
    add r13,rax
    mov [rip+ptrue],r13
    mov r14d,[rip+true_len]
    lea r14,[r13+r14]
    mov [rip+pfalse],r14
    mov rdi,r13
    mov esi,[rip+true_len]
    call check_packet
    mov [rip+true_code],rax
    mov [rip+true_code_len],edx
    mov rdi,r14
    mov esi,[rip+false_len]
    call check_packet
    mov [rip+false_code],rax
    mov [rip+false_code_len],edx
    /* Both copies must be join inputs for the same verified function and
     * successor with distinct predecessors and exactly the same slot map. */
    mov eax,[r13+12]
    cmp eax,[r14+12]
    jne format_error
    mov eax,[r13+20]
    cmp eax,[r14+20]
    jne format_error
    mov eax,[r13+16]
    cmp eax,[r14+16]
    je format_error
    mov eax,[r13+40]
    cmp eax,[r14+40]
    jne format_error
    mov ecx,[rip+slot_count]
    shl ecx,3
    lea rsi,[r13+48]
    lea rdi,[r14+48]
    repe cmpsb
    jne format_error

    /* Build a single executable, RX ELF segment. All mutable PHI slots
     * live in a private stack frame, never in an RWX data section. */
    lea r10,[rip+output_data]
    mov dword ptr [r10],0x464c457f
    mov dword ptr [r10+4],0x00010102  /* ELF64, little endian */
    mov word ptr [r10+16],2            /* ET_EXEC */
    mov word ptr [r10+18],0x3e        /* x86-64 */
    mov dword ptr [r10+20],1
    mov qword ptr [r10+24],ELF_BASE+ELF_TEXT
    mov qword ptr [r10+32],64
    mov word ptr [r10+52],64
    mov word ptr [r10+54],56
    mov word ptr [r10+56],2
    mov dword ptr [r10+120],0x6474e551  /* PT_GNU_STACK */
    mov dword ptr [r10+124],6           /* stack RW, not executable */
    mov qword ptr [r10+168],16          /* stack alignment */
    mov dword ptr [r10+64],1           /* PT_LOAD */
    mov dword ptr [r10+68],5           /* PF_R | PF_X */
    mov qword ptr [r10+72],0
    mov qword ptr [r10+80],ELF_BASE
    mov qword ptr [r10+88],ELF_BASE
    mov qword ptr [r10+112],4096      /* p_align */
    mov r15d,ELF_TEXT
    /* Establish the R282 frame contract. */
    E8 0x55
    E8 0x48
    E8 0x89
    E8 0xe5                        /* push rbp; mov rbp,rsp */
    E8 0x48
    E8 0x81
    E8 0xec                        /* sub rsp,frame_bytes */
    mov eax,[r13+40]
    E32 eax
    /* LEA RSI,[RIP + slot_data]; patched after code and data layout. */
    E8 0x48
    E8 0x8d
    E8 0x35
    mov [rip+patch_table],r15d
    E32 0
    /* RDI points to first slot at RBP-8; load every initial u64. */
    E8 0x48
    E8 0x8d
    E8 0x7d
    E8 0xf8
    E8 0xb9
    mov eax,[rip+slot_count]
    E32 eax
    /* 18-byte copy loop, JNZ -18. */
    E8 0x48
    E8 0x8b
    E8 0x06
    E8 0x48
    E8 0x89
    E8 0x07
    E8 0x48
    E8 0x83
    E8 0xc6
    E8 0x08
    E8 0x48
    E8 0x83
    E8 0xef
    E8 0x08
    E8 0xff
    E8 0xc9
    E8 0x75
    E8 0xee
    /* if (slot[cond_slot] != 0) -> true edge; else -> false. */
    E8 0x48
    E8 0x8b
    E8 0x85
    mov eax,[rip+cond_slot]
    neg eax
    shl eax,3
    E32 eax
    E8 0x48
    E8 0x85
    E8 0xc0
    E8 0x0f
    E8 0x85
    mov [rip+patch_true_branch],r15d
    E32 0
    E8 0xe9
    mov [rip+patch_false_branch],r15d
    E32 0
    /* Actual Machine PHI code from both R282 blocks. */
    mov [rip+true_entry],r15d
    mov rsi,[rip+true_code]
    mov ecx,[rip+true_code_len]
    lea rdi,[r10+r15]
    rep movsb
    add r15d,[rip+true_code_len]
    mov eax,r15d
    sub eax,5
    mov [rip+patch_true_exit],eax
    mov [rip+false_entry],r15d
    mov rsi,[rip+false_code]
    mov ecx,[rip+false_code_len]
    lea rdi,[r10+r15]
    rep movsb
    add r15d,[rip+false_code_len]
    mov eax,r15d
    sub eax,5
    mov [rip+patch_false_exit],eax
    /* Shared Machine CFG successor: write raw eight-byte PHI result. */
    mov [rip+successor_entry],r15d
    E8 0x48
    E8 0x8d
    E8 0xb5
    mov eax,[rip+observe_slot]
    neg eax
    shl eax,3
    E32 eax
    E8 0xbf
    E32 1                          /* fd=1 */
    E8 0xba
    E32 8                          /* byte count=8 */
    E8 0xb8
    E32 1                          /* SYS_write */
    E8 0x0f
    E8 0x05
    E8 0x31
    E8 0xff                       /* exit status 0 */
    E8 0xb8
    E32 60
    E8 0x0f
    E8 0x05
    /* Read-only table of initial values, reached through RIP-relative LEA. */
    mov eax,[rip+patch_table]
    lea ecx,[rax+4]
    mov eax,r15d
    sub eax,ecx
    mov ecx,[rip+patch_table]
    mov dword ptr [r10+rcx],eax
    lea rsi,[rip+input_data+32]
    mov eax,[rip+slot_count]
    shl eax,3
    mov ecx,eax
    lea rdi,[r10+r15]
    rep movsb
    add r15d,eax
    cmp r15d,MAX_OUT
    ja format_error
    /* Branch displacement = target - address immediately after rel32. */
    mov eax,[rip+true_entry]
    mov ecx,[rip+patch_true_branch]
    lea edx,[rcx+4]
    sub eax,edx
    mov [r10+rcx],eax
    mov eax,[rip+false_entry]
    mov ecx,[rip+patch_false_branch]
    lea edx,[rcx+4]
    sub eax,edx
    mov [r10+rcx],eax
    mov eax,[rip+successor_entry]
    mov ecx,[rip+patch_true_exit]
    lea edx,[rcx+4]
    sub eax,edx
    mov [r10+rcx],eax
    mov eax,[rip+successor_entry]
    mov ecx,[rip+patch_false_exit]
    lea edx,[rcx+4]
    sub eax,edx
    mov [r10+rcx],eax
    mov [r10+96],r15             /* p_filesz */
    mov [r10+104],r15            /* p_memsz */
    mov [rip+output_len],r15d
    /* Validated and fully linked: only now publish stdout. */
    xor r12d,r12d
.Lwrite:
    cmp r12d,[rip+output_len]
    jae success
    mov eax,1
    mov edi,1
    lea rsi,[r10+r12]
    mov edx,[rip+output_len]
    sub edx,r12d
    syscall
    cmp rax,-4
    je .Lwrite
    test rax,rax
    jle io_error
    add r12,rax
    jmp .Lwrite

/* Check entire R282 packet, including exact opcodes/displacements and
 * typed move layout, before any ELF code is exposed to callers. */
check_packet:
    /* Reinitialize per-packet uniqueness proof; two join edges intentionally
     * contain the exact same SSA destination identities. */
    push rsi
    mov rsi,rdi
    lea rdi,[rip+layout_hash]
    xor eax,eax
    mov ecx,32768
    rep stosd
    mov rdi,rsi
    pop rsi
    cmp esi,70
    jb format_error
    mov rax,[rip+kmcf_magic]
    cmp [rdi],rax
    jne format_error
    cmp dword ptr [rdi+8],1
    jne format_error
    mov eax,[rdi+32]
    cmp eax,[rip+slot_count]
    jne format_error
    mov eax,[rdi+28]
    cmp dword ptr [rdi+24],0
    je .Lno_split
    cmp eax,1
    jne format_error
    jmp .Lkind_ok
.Lno_split:
    cmp eax,2
    jne format_error
.Lkind_ok:
    mov eax,[rdi+32]
    lea eax,[rax*8+15]
    and eax,-16
    cmp eax,[rdi+40]
    jne format_error
    mov ecx,[rdi+36]
    cmp ecx,8192
    ja format_error
    mov r9d,[rdi+44]
    cmp r9d,10
    jb format_error
    cmp r9d,131082
    ja format_error
    /* strict packet bounds */
    mov eax,[rip+slot_count]
    shl eax,3
    mov r8d,eax
    lea eax,[rcx+rcx*2]
    shl eax,2
    add eax,r8d
    add eax,48
    add eax,r9d
    cmp eax,esi
    jne format_error
    /* Typed scratch slots and disallow zero SSA value entries. */
    lea rbx,[rdi+48]
    xor ecx,ecx
.Llayout:
    cmp ecx,[rip+slot_count]
    jae .Llayout_done
    mov eax,[rbx+rcx*8]
    test eax,eax
    jz format_error
    mov eax,[rbx+rcx*8+4]
    cmp eax,1
    je .Lbank_ok
    cmp eax,2
    jne format_error
.Lbank_ok:
    /* Each nonscratch SSA identity maps to exactly one typed location.
     * Hash table avoids quadratic validation on the 8,194-slot budget. */
    mov eax,[rip+slot_count]
    sub eax,2
    cmp ecx,eax
    jae .Llayout_next
    mov eax,[rbx+rcx*8]
    cmp eax,0xfffffffd
    jae format_error
    imul edx,eax,0x9e3779b1
    and edx,32767
    lea rsi,[rip+layout_hash]
.Lhash_lookup:
    mov ebp,[rsi+rdx*4]
    test ebp,ebp
    jz .Lhash_insert
    cmp ebp,eax
    je format_error
    inc edx
    and edx,32767
    jmp .Lhash_lookup
.Lhash_insert:
    mov [rsi+rdx*4],eax
.Llayout_next:
    inc ecx
    jmp .Llayout
.Llayout_done:
    mov ecx,[rip+slot_count]
    mov eax,[rbx+rcx*8-16]
    cmp eax,0xfffffffe
    jne format_error
    cmp dword ptr [rbx+rcx*8-12],1
    jne format_error
    cmp dword ptr [rbx+rcx*8-8],0xfffffffd
    jne format_error
    cmp dword ptr [rbx+rcx*8-4],2
    jne format_error
    mov ecx,[rdi+36]
    mov r9d,[rdi+44]
    lea r11,[rdi+48]
    mov eax,[rip+slot_count]
    shl eax,3
    add r11,rax             /* ordered move array */
    lea r8,[rcx+rcx*2]
    shl r8,2
    add r8,r11              /* code start */
    mov rax,r8              /* return code pointer */
    mov rdx,r9              /* return code length */
    /* Track parser code cursor in R8 and end (minus suffix) in R9. */
    lea r9,[r8+r9-8]
    cmp word ptr [r8],0x5341  /* PUSH R11 */
    jne format_error
    add r8,2
    xor r10d,r10d
.Lmove:
    cmp r10d,[rdi+36]
    jae .Lmove_done
    /* fix indexed records through 3* index */
    lea ecx,[r10+r10*2]
    mov esi,[r11+rcx*4]    /* destination slot */
    mov edx,[r11+rcx*4+4]  /* source slot */
    mov ebp,[r11+rcx*4+8]  /* bank */
    test esi,esi
    jz format_error
    cmp esi,[rip+slot_count]
    ja format_error
    test edx,edx
    jz format_error
    cmp edx,[rip+slot_count]
    ja format_error
    cmp ebp,1
    je .Lmove_bank
    cmp ebp,2
    jne format_error
.Lmove_bank:
    mov ecx,[rbx+rsi*8-4]
    cmp ecx,ebp
    jne format_error
    mov ecx,[rbx+rdx*8-4]
    cmp ecx,ebp
    jne format_error
    mov ecx,edx
    mov edx,0x8b
    call check_copy
    mov ecx,esi
    mov edx,0x89
    call check_copy
    inc r10d
    jmp .Lmove
.Lmove_done:
    cmp r8,r9
    jne format_error
    /* Directly compare code tail (R8) using qword. */
    mov rsi,[rip+tail_magic]
    cmp qword ptr [r8],rsi
    jne format_error
    /* Return validated code ptr and length; use original saved packet RDI. */
    /* Reconstruct: code pointer = tail_cursor + 8 - code_length */
    mov edx,[rdi+44]
    lea rax,[r8+8]
    sub rax,rdx
    ret

/* ECX slot (1-based), EDX opcode, R8 next instruction, R9 code end. */
check_copy:
    cmp ecx,16
    ja .Lwide
    cmp r8,r9
    ja format_error
    lea rax,[r8+4]
    cmp rax,r9
    ja format_error
    cmp byte ptr [r8],0x4c
    jne format_error
    cmp byte ptr [r8+1],dl
    jne format_error
    cmp byte ptr [r8+2],0x5d
    jne format_error
    mov eax,ecx
    neg eax
    shl eax,3
    cmp byte ptr [r8+3],al
    jne format_error
    add r8,4
    ret
.Lwide:
    lea rax,[r8+7]
    cmp rax,r9
    ja format_error
    cmp byte ptr [r8],0x4c
    jne format_error
    cmp byte ptr [r8+1],dl
    jne format_error
    cmp byte ptr [r8+2],0x9d
    jne format_error
    mov eax,ecx
    neg eax
    shl eax,3
    cmp dword ptr [r8+3],eax
    jne format_error
    add r8,7
    ret
success:
    xor edi,edi
    jmp terminate
format_error:
    mov edi,64
    jmp terminate
io_error:
    mov edi,74
terminate:
    mov eax,60
    syscall
