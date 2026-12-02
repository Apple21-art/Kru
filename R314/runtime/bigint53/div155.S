/* Normalized 2/1 division, Moller/Granlund 2011 Algorithm 4.
 * Independently written from the published arithmetic, not GMP source.
 * d >= 2^63, h < d, inv=floor((2^128-1)/d)-2^64.
 * SysV: (h,lo,d,inv) -> {q,r} in RAX:RDX. Baseline AMD64.
 * No memory, stack, calls, optional ISA, or callee-saved clobbers.
 */
.intel_syntax noprefix
.text
.macro DIVSTEP155 inverse
 mov rax,rdi
 mul \inverse
 add rax,rsi
 adc rdx,rdi
 mov r10,rax
 lea r11,[rdx+1]
 mov rcx,r11
 imul rcx,r8
 sub rsi,rcx
 lea rcx,[rsi+r8]
 cmp r10,rsi
 cmovc rsi,rcx
 sbb r11,0
 mov rax,r11
 mov rdx,rsi
 sub rsi,r8
 cmovnc rdx,rsi
 sbb rax,-1
.endm
.global kru_divstep155
.hidden kru_divstep155
.type kru_divstep155,@function
kru_divstep155:
 mov r8,rdx
 DIVSTEP155 rcx
 ret
.size kru_divstep155,.-kru_divstep155
.section .note.GNU-stack,"",@progbits

/* Fused stream: (a,n,q,normalized_d,inv,shift) -> remainder >> shift.
 * n>=1, shift<64, a/q disjoint, n writable quotient limbs. Unlike the
 * single step, saves four registers (32 bytes); still no calls/heap.
 * Two loops keep variable shifts out of the already-normalized stream. */
.text
.global kru_divword155
.hidden kru_divword155
.type kru_divword155,@function
kru_divword155:
 push rbx
 push r12
 push r13
 push r14
 mov r12,rdi
 mov rbx,rsi
 mov r13,rdx
 mov r14,r9
 mov r9,r8
 mov r8,rcx
 xor edi,edi
 test r14d,r14d
 jnz .Lword_shift155
.Lword_plain155:
 dec rbx
 mov rsi,[r12+rbx*8]
 DIVSTEP155 r9
 mov [r13+rbx*8],rax
 mov rdi,rdx
 test rbx,rbx
 jnz .Lword_plain155
 jmp .Lword_done155
.Lword_shift155:
 mov rax,[r12+rbx*8-8]
 mov ecx,64
 sub ecx,r14d
 shr rax,cl
 mov rdi,rax
.Lword_next155:
 dec rbx
 mov rsi,[r12+rbx*8]
 xor eax,eax
 test rbx,rbx
 jz .Lword_low155
 mov rax,[r12+rbx*8-8]
.Lword_low155:
 mov ecx,r14d
 shld rsi,rax,cl
 DIVSTEP155 r9
 mov [r13+rbx*8],rax
 mov rdi,rdx
 test rbx,rbx
 jnz .Lword_next155
 mov ecx,r14d
 shr rdx,cl
.Lword_done155:
 mov rax,rdx
 pop r14
 pop r13
 pop r12
 pop rbx
 ret
.size kru_divword155,.-kru_divword155
