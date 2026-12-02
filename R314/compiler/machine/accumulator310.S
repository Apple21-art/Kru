/* Compile a verified one-argument, straight-line integer leaf using RDI for
   the original parameter and RAX for the most recent arithmetic result.
   Each virtual register names an argument, a signed 32-bit literal or a
   particular accumulator generation. Older aliases cannot be consumed.
   Only commit the private code buffer after validating the complete leaf. */
.section .text
r310_try_accumulator:
 lea rbx,[r12+r9*8+16]
 cmp byte ptr [rbx+4],1
 jne .L310_no
 movzx r10d,word ptr [rbx]
 movzx r11d,word ptr [rbx+2]
 cmp r11d,511
 ja .L310_no
 add r11d,r10d
 lea rdi,[rip+r310_tags]
 mov ecx,256
 xor eax,eax
 rep stosd
 lea rdi,[rip+r310_tags]
 mov dword ptr [rdi],1
 mov r8d,3
 mov byte ptr [rip+r310_zero_upper],0
 push r15
 lea r15,[rip+r310_bytes]
.L310_record:
 cmp r10d,r11d
 jae .L310_decline
 mov eax,r10d
 call rec_of_index
 movzx ecx,byte ptr [rbx]
 movzx edx,byte ptr [rbx+1]
 cmp ecx,1
 je .L310_literal
 cmp ecx,11
 je .L310_copy
 cmp ecx,6
 je .L310_return
 cmp ecx,28
 ja .L310_decline
 lea rsi,[rip+r310_encoding]
 movzx eax,word ptr [rsi+rcx*2]
 test eax,eax
 jz .L310_decline
 /* AL is the register-register opcode. AH holds the immediate group and
    width. IMUL is the only two-byte register opcode and has its own immediate. */
 movzx esi,byte ptr [rbx+2]
 mov edx,[rdi+rsi*4]
 movzx esi,byte ptr [rbx+3]
 mov ecx,[rdi+rsi*4]
 /* Reverse commutative operands to put an available accumulator on the
    left, or an immediate on the right. SUB must preserve operand order. */
 cmp al,0x29
 je .L310_operands
 cmp ecx,r8d
 je .L310_swap
 cmp edx,2
 jne .L310_operands
.L310_swap:
 xchg edx,ecx
 movzx esi,byte ptr [rbx+2]
.L310_operands:
 cmp edx,r8d
 je .L310_rhs
 cmp edx,1
 jne .L310_decline
 /* Loading the parameter destroys RAX. A noncommutative operation still
    needing the old RAX must use the general allocator. */
 cmp ecx,r8d
 je .L310_decline
 /* Restarting from the argument discards the entire effect-free prefix.
    Any later read of an abandoned accumulator generation still declines. */
 lea r15,[rip+r310_bytes]
 test ah,0x80
 setz byte ptr [rip+r310_zero_upper]
 jz .L310_copy_arg
 B 0x48
.L310_copy_arg:
 B 0x89; B 0xf8
.L310_rhs:
 cmp ecx,2
 je .L310_immediate
 cmp ecx,1
 je .L310_rhs_rdi
 cmp ecx,r8d
 jne .L310_decline
 mov esi,0xc0
 jmp .L310_reg
.L310_rhs_rdi:
 mov esi,0xf8                 /* op rax,rdi for r/m destination */
.L310_reg:
 test ah,0x80
 jz .L310_reg_width
 B 0x48
.L310_reg_width:
 cmp al,0xaf
 jne .L310_reg_opcode
 B 0x0f
 /* IMUL uses a register destination and r/m source. */
 and esi,0x38
 shr esi,3
 or esi,0xc0
.L310_reg_opcode:
 mov [r15],al
 mov [r15+1],sil
 add r15,2
 jmp .L310_result

.L310_immediate:
 lea rdx,[rip+r310_literals]
 mov esi,[rdx+rsi*4]
 /* A low-byte XOR or OR with an unsigned byte, or AND with high ones,
    leaves the rest of RAX untouched. A 32-bit operation additionally
    promises upper-zero bits. Use AL only when that promise already holds. */
 test ah,0x80
 jnz .L310_byte_candidate
 cmp byte ptr [rip+r310_zero_upper],0
 je .L310_normal_imm
.L310_byte_candidate:
 cmp al,0x21
 je .L310_byte_and
 cmp esi,255
 ja .L310_normal_imm
 cmp al,0x31
 je .L310_byte_xor
 cmp al,0x09
 jne .L310_normal_imm
 mov edx,0x0c
 jmp .L310_byte_or_xor
.L310_byte_xor:
 mov edx,0x34
.L310_byte_or_xor:
 test esi,esi
 jz .L310_result
 jmp .L310_byte_emit
.L310_byte_and:
 cmp esi,-256
 jb .L310_normal_imm
 cmp esi,-1
 je .L310_result
 mov edx,0x24
.L310_byte_emit:
 mov [r15],dl
 mov [r15+1],sil
 add r15,2
 jmp .L310_result
.L310_normal_imm:
 test ah,0x80
 jz .L310_imm_width
 B 0x48
.L310_imm_width:
 cmp al,0xaf
 je .L310_imul
 mov edx,eax
 shr edx,8
 and edx,7
 cmp esi,-128
 jl .L310_long
 cmp esi,127
 jg .L310_long
 shl edx,3
 or edx,0xc0
 B 0x83
 mov [r15],dl
 mov [r15+1],sil
 add r15,2
 jmp .L310_result
.L310_long:
 /* Accumulator opcodes 05,0d,25,2d,35 follow the group index. */
 lea eax,[rdx*8+5]
 mov [r15],al
 inc r15
 jmp .L310_imm32
.L310_imul:
 cmp esi,-128
 jl .L310_imul_long
 cmp esi,127
 jg .L310_imul_long
 B 0x6b; B 0xc0
 mov [r15],sil
 inc r15
 jmp .L310_result
.L310_imul_long:
 B 0x69; B 0xc0
.L310_imm32:
 mov [r15],esi
 add r15,4
.L310_result:
 /* All supported 32-bit operations are in the contiguous 15..21 range.
    Conservatively forget any inferred mask after a 64-bit operation. */
 movzx ecx,byte ptr [rbx]
 sub ecx,15
 cmp ecx,6
 setbe byte ptr [rip+r310_zero_upper]
 inc r8d
 movzx edx,byte ptr [rbx+1]
 mov [rdi+rdx*4],r8d
 jmp .L310_next
.L310_literal:
 mov dword ptr [rdi+rdx*4],2
 lea rsi,[rip+r310_literals]
 mov eax,[rbx+4]
 mov [rsi+rdx*4],eax
 jmp .L310_next
.L310_copy:
 movzx ecx,byte ptr [rbx+2]
 mov eax,[rdi+rcx*4]
 mov [rdi+rdx*4],eax
 cmp eax,2
 jne .L310_next
 lea rsi,[rip+r310_literals]
 mov eax,[rsi+rcx*4]
 mov [rsi+rdx*4],eax
.L310_next:
 inc r10d
 jmp .L310_record
.L310_return:
 inc r10d
 cmp r10d,r11d
 jne .L310_decline
 cmp r8d,3
 je .L310_decline
 mov eax,[rdi+rdx*4]
 cmp eax,r8d
 je .L310_commit
 cmp eax,1
 jne .L310_decline
 lea r15,[rip+r310_bytes]
 B 0x48; B 0x89; B 0xf8
.L310_commit:
 B 0xc3
 lea rsi,[rip+r310_bytes]
 mov rcx,r15
 sub rcx,rsi
 pop r15
 mov rax,r15
 sub rax,r13
 add rax,rcx
 cmp rax,[rip+output_limit]
 ja fail
 mov rdi,r15
 rep movsb
 mov r15,rdi
 mov eax,1
 ret
.L310_decline:
 pop r15
.L310_no:
 xor eax,eax
 ret

.section .rodata
.balign 2
r310_encoding:
/* opcodes 0..28. High byte bit 7 = 64-bit, low three bits = x86 group. */
 .word 0,0,0x8001,0x8529,0x80af,0,0,0,0,0,0,0,0,0,0
 .word 0x0001,0x0529,0,0,0x0421,0x0631,0x0109,0,0,0,0
 .word 0x8421,0x8631,0x8109
.section .bss
.balign 8
r310_tags: .skip 256*4
r310_literals: .skip 256*4
/* At most 511 records, each emits at most ten bytes (MOV plus IMUL imm32). */
r310_bytes: .skip 511*10
r310_zero_upper: .skip 1
.section .text
