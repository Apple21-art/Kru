/* Handwritten x86-64 SysV/SSE2. No C/LLVM originator. See public header.
 * Fixed frame: 568 bytes including saved rbp and five saved registers;
 * internal calls add at most 8 bytes (576-byte maximum below entry rsp). No recursion or variable stack use. */
.intel_syntax noprefix
.text
.set MODE,-48
.set M,-56
.set N,-64
.set MN,-72
.set NEED,-80
.set A,-88
.set QR,-96
.set TAU,-104
.set B,-112
.set OUT,-120
.set OC,-128
.set TC,-136
.set W,-144
.set WC,-152
.set TRANS,-160
.set MX,-168
.set NS,-176
.set K,-184
.set RESULT,-192
.set P,-232
.set STEP,-240
.set SPANS,-512
.macro ENTER mode
 push rbp
 mov rbp,rsp
 push rbx
 push r12
 push r13
 push r14
 push r15
 sub rsp,520
 mov QWORD PTR [rbp+MODE],\mode
 stmxcsr [rbp+MX]
.endm
.macro EXPORT name
 .globl \name
 .type \name,@function
\name:
.endm
/* Packed tile macros use one accumulator and compensation per pair.
 * xmm15 holds the broadcast reflector until all pair products have read
 * it. In the eight-column tile it then serves as the fourth Kahan temp. */
.macro QR_PAIRS operation, width
 \operation xmm0,xmm1,xmm2,xmm3,0
 .if \width >= 4
  \operation xmm4,xmm5,xmm6,xmm7,16
 .endif
 .if \width >= 8
  \operation xmm8,xmm9,xmm10,xmm11,32
  \operation xmm12,xmm13,xmm14,xmm15,48
 .endif
.endm
.macro QR_START sum, correction, product, next, offset
 movupd \sum,[rax+\offset]
 pxor \correction,\correction
.endm
.macro QR_PRODUCT sum, correction, product, next, offset
 movupd \product,[rax+\offset]
 mulpd \product,xmm15
 subpd \product,\correction
.endm
.macro QR_ACCUMULATE sum, correction, product, next, offset
 movapd \next,\sum
 addpd \next,\product
 movapd \correction,\next
 subpd \correction,\sum
 subpd \correction,\product
 movapd \sum,\next
.endm
.macro QR_HEAD sum, correction, product, next, offset
 mulpd \sum,xmm15
 movupd \product,[rax+\offset]
 subpd \product,\sum
 movupd [rax+\offset],\product
.endm
.macro QR_UPDATE sum, correction, product, next, offset
 movapd \correction,xmm15
 mulpd \correction,\sum
 movupd \product,[rax+\offset]
 subpd \product,\correction
 movupd [rax+\offset],\product
.endm
.macro QR_TILE width
.Ltile\@:
 cmp rax,\width
 jb .Ltile_done\@
 lea rax,[r11+r10*8]
 QR_PAIRS QR_START,\width
 add rax,rdi
 mov rdx,r9
 mov rcx,r15
 sub rcx,r8
 dec rcx
 jz .Ltile_head\@
.Ltile_dot\@:
 movsd xmm15,[rdx]
 unpcklpd xmm15,xmm15
 QR_PAIRS QR_PRODUCT,\width
 QR_PAIRS QR_ACCUMULATE,\width
 add rax,rdi
 add rdx,rsi
 dec rcx
 jnz .Ltile_dot\@
.Ltile_head\@:
 movsd xmm15,[r14+r8*8]
 unpcklpd xmm15,xmm15
 lea rax,[r11+r10*8]
 QR_PAIRS QR_HEAD,\width
 add rax,rdi
 mov rdx,r9
 mov rcx,r15
 sub rcx,r8
 dec rcx
 jz .Ltile_next\@
.Ltile_update\@:
 movsd xmm15,[rdx]
 unpcklpd xmm15,xmm15
 QR_PAIRS QR_UPDATE,\width
 add rax,rdi
 add rdx,rsi
 dec rcx
 jnz .Ltile_update\@
.Ltile_next\@:
 add r10,\width
 .if \width > 2
  mov rax,[rbp+P]
  sub rax,r10
 .endif
 .if \width == 8
  jmp .Ltile\@
 .endif
.Ltile_done\@:
.endm
.macro QR_ZERO sum, correction, product, next, offset
 pxor \sum,\sum
 pxor \correction,\correction
.endm
.macro QR_QUOTIENT sum, correction, product, next, offset
 movupd \product,[rax+\offset]
 subpd \product,\sum
 divpd \product,xmm15
 movupd [rax+\offset],\product
.endm
/* Back substitution uses the same Kahan lanes. A coefficient now comes
 * from the contiguous upper-triangular R row, rather than a column of V. */
.macro QR_BACK_TILE width
.Lback_tile\@:
 cmp rax,\width
 jb .Lback_tile_done\@
 QR_PAIRS QR_ZERO,\width
 lea rax,[r11+r10*8]
 add rax,rdi
 lea rdx,[r9+8]
 mov rcx,rbx
 sub rcx,r8
 dec rcx
 jz .Lback_tile_head\@
.Lback_tile_dot\@:
 movsd xmm15,[rdx]
 unpcklpd xmm15,xmm15
 QR_PAIRS QR_PRODUCT,\width
 QR_PAIRS QR_ACCUMULATE,\width
 add rax,rdi
 add rdx,8
 dec rcx
 jnz .Lback_tile_dot\@
.Lback_tile_head\@:
 movsd xmm15,[r9]
 unpcklpd xmm15,xmm15
 lea rax,[r11+r10*8]
 QR_PAIRS QR_QUOTIENT,\width
 add r10,\width
 .if \width > 2
  mov rax,[rbp+P]
  sub rax,r10
 .endif
 .if \width == 8
  jmp .Lback_tile\@
 .endif
.Lback_tile_done\@:
.endm
EXPORT kru_sci164_qr_factor
 ENTER 0
 mov [rbp+A],rdi
 mov [rbp+M],rsi
 mov [rbp+N],rdx
 mov [rbp+QR],rcx
 mov [rbp+OUT],rcx
 mov [rbp+OC],r8
 mov [rbp+TAU],r9
 mov rax,[rbp+16]
 mov [rbp+TC],rax
 mov rax,[rbp+24]
 mov [rbp+W],rax
 mov rax,[rbp+32]
 mov [rbp+WC],rax
 jmp .Lsetup
EXPORT kru_sci164_qr_solve
 ENTER 1
 mov QWORD PTR [rbp+P],1
 mov [rbp+QR],rdi
 mov [rbp+TAU],rsi
 mov [rbp+M],rdx
 mov [rbp+N],rcx
 mov [rbp+B],r8
 mov [rbp+OUT],r9
 mov rax,[rbp+16]
 mov [rbp+OC],rax
 mov rax,[rbp+24]
 mov [rbp+W],rax
 mov rax,[rbp+32]
 mov [rbp+WC],rax
 mov QWORD PTR [rbp+TRANS],1
 jmp .Lsetup
EXPORT kru_sci164_qr_apply
 ENTER 2
 mov QWORD PTR [rbp+P],1
 mov [rbp+QR],rdi
 mov [rbp+TAU],rsi
 mov [rbp+M],rdx
 mov [rbp+N],rcx
 mov [rbp+B],r8
 cmp r9d,1
 ja .Linvalid
 mov eax,r9d
 mov [rbp+TRANS],rax
 mov rax,[rbp+16]
 mov [rbp+OUT],rax
 mov rax,[rbp+24]
 mov [rbp+OC],rax
 mov rax,[rbp+32]
 mov [rbp+W],rax
 mov rax,[rbp+40]
 mov [rbp+WC],rax
 jmp .Lsetup
EXPORT kru_sci164_qr_solve_many
 ENTER 1
 mov [rbp+QR],rdi
 mov [rbp+TAU],rsi
 mov [rbp+M],rdx
 mov [rbp+N],rcx
 mov [rbp+B],r8
 mov [rbp+P],r9
 mov QWORD PTR [rbp+TRANS],1
 lea rax,[rbp+16]
 jmp .Lpanel_buffers
EXPORT kru_sci164_qr_apply_many
 ENTER 2
 mov [rbp+QR],rdi
 mov [rbp+TAU],rsi
 mov [rbp+M],rdx
 mov [rbp+N],rcx
 mov [rbp+B],r8
 mov [rbp+P],r9
 mov eax,DWORD PTR [rbp+16]
 cmp eax,1
 ja .Linvalid
 mov [rbp+TRANS],rax
 lea rax,[rbp+24]
.Lpanel_buffers:
 mov rdx,[rax]
 mov [rbp+OUT],rdx
 mov rdx,[rax+8]
 mov [rbp+OC],rdx
 mov rdx,[rax+16]
 mov [rbp+W],rdx
 mov rdx,[rax+24]
 mov [rbp+WC],rdx
 jmp .Lsetup
EXPORT kru_sci164_qr_thin_q
 ENTER 3
 mov [rbp+QR],rdi
 mov [rbp+TAU],rsi
 mov [rbp+M],rdx
 mov [rbp+N],rcx
 mov [rbp+OUT],r8
 mov [rbp+OC],r9
 mov rax,[rbp+16]
 mov [rbp+W],rax
 mov rax,[rbp+24]
 mov [rbp+WC],rax
 mov QWORD PTR [rbp+TRANS],0
.Lsetup:
 mov eax,[rbp+MX]
 and eax,0xffc0
 cmp eax,0x1f80
 jne .Linvalid
 mov rax,[rbp+M]
 mov rcx,[rbp+N]
 test rcx,rcx
 jz .Linvalid
 cmp rax,rcx
 jb .Linvalid
 mul rcx
 test rdx,rdx
 jnz .Linvalid
 mov [rbp+MN],rax
 add rax,rcx
 jc .Linvalid
 mov rdx,0x1fffffffffffffff
 cmp rax,rdx
 ja .Linvalid
 mov rax,[rbp+M]
 cmp QWORD PTR [rbp+MODE],0
 je .Lneed_factor
 cmp QWORD PTR [rbp+MODE],3
 je .Lneed_q
 mov rcx,[rbp+P]
 cmp rcx,1
 je .Lneed_ready
 test rcx,rcx
 jz .Linvalid
 mul rcx
 test rdx,rdx
 jnz .Linvalid
 mov rdx,0x1fffffffffffffff
 cmp rax,rdx
 ja .Linvalid
 jmp .Lneed_ready
.Lneed_factor:
 mov rax,[rbp+MN]
 add rax,[rbp+N]
 jmp .Lneed_ready
.Lneed_q:
 mov rax,[rbp+MN]
.Lneed_ready:
 mov [rbp+NEED],rax
 cmp [rbp+WC],rax
 jb .Lcapacity
 cmp QWORD PTR [rbp+MODE],1
 jne .Loc_not_solve
 mov rax,[rbp+N]
 imul rax,[rbp+P]
 jmp .Loc_done
.Loc_not_solve:
 cmp QWORD PTR [rbp+MODE],0
 jne .Loc_done
 mov rax,[rbp+MN]
.Loc_done:
 mov [rbp+RESULT],rax
 cmp [rbp+OC],rax
 jb .Lcapacity
 cmp QWORD PTR [rbp+MODE],0
 jne .Lcaps_done
 mov rax,[rbp+N]
 cmp [rbp+TC],rax
 jb .Lcapacity
.Lcaps_done:
 /* Each descriptor is [start,end,mutable]. Validate ALL before any read. */
 lea rbx,[rbp+SPANS]
 mov QWORD PTR [rbp+NS],0
 cmp QWORD PTR [rbp+MODE],0
 jne .Linputs_factored
 mov rdi,[rbp+A]
 mov rsi,[rbp+MN]
 xor edx,edx
 call .Lspan
 test eax,eax
 jnz .Lreturn
 jmp .Loutput_spans
.Linputs_factored:
 mov rdi,[rbp+QR]
 mov rsi,[rbp+MN]
 xor edx,edx
 call .Lspan
 test eax,eax
 jnz .Lreturn
 mov rdi,[rbp+TAU]
 mov rsi,[rbp+N]
 xor edx,edx
 call .Lspan
 test eax,eax
 jnz .Lreturn
 cmp QWORD PTR [rbp+MODE],3
 je .Loutput_spans
 mov rdi,[rbp+B]
 mov rsi,[rbp+NEED]
 xor edx,edx
 call .Lspan
 test eax,eax
 jnz .Lreturn
.Loutput_spans:
 mov rdi,[rbp+OUT]
 mov rsi,[rbp+OC]
 mov edx,1
 call .Lspan
 test eax,eax
 jnz .Lreturn
 cmp QWORD PTR [rbp+MODE],0
 jne .Lwork_span
 mov rdi,[rbp+TAU]
 mov rsi,[rbp+TC]
 mov edx,1
 call .Lspan
 test eax,eax
 jnz .Lreturn
.Lwork_span:
 mov rdi,[rbp+W]
 mov rsi,[rbp+WC]
 mov edx,1
 call .Lspan
 test eax,eax
 jnz .Lreturn
 /* Every pair with at least one mutable member must be disjoint. */
 lea r8,[rbp+SPANS]
 xor r9d,r9d
.Lpair_i:
 inc r9
 cmp r9,[rbp+NS]
 jae .Lvalidated_spans
 lea r10,[r8+24]
 mov r11,r9
.Lpair_j:
 mov rax,[r8+16]
 or rax,[r10+16]
 jz .Lpair_next
 mov rax,[r8]
 cmp rax,[r10+8]
 jae .Lpair_next
 mov rax,[r10]
 cmp rax,[r8+8]
 jb .Lalias
.Lpair_next:
 add r10,24
 inc r11
 cmp r11,[rbp+NS]
 jb .Lpair_j
 add r8,24
 jmp .Lpair_i
.Lvalidated_spans:
 cmp QWORD PTR [rbp+MODE],0
 jne .Lfinite_factored
 mov rdi,[rbp+A]
 mov rsi,[rbp+MN]
 call .Lfinite
 test eax,eax
 jnz .Lnonfinite
 jmp .Lfactor
.Lfinite_factored:
 mov rdi,[rbp+QR]
 mov rsi,[rbp+MN]
 call .Lfinite
 test eax,eax
 jnz .Lnonfinite
 mov rdi,[rbp+TAU]
 mov rsi,[rbp+N]
 call .Lfinite
 test eax,eax
 jnz .Lnonfinite
 cmp QWORD PTR [rbp+MODE],3
 je .Lform_q
 mov rdi,[rbp+B]
 mov rsi,[rbp+NEED]
 call .Lfinite
 test eax,eax
 jnz .Lnonfinite
 cmp QWORD PTR [rbp+MODE],1
 jne .Lcopy_b
 /* Exact zero check before arithmetic; never confuse overflow with rank. */
 mov rdi,[rbp+QR]
 mov rcx,[rbp+N]
 lea rdx,[rcx*8+8]
 pxor xmm0,xmm0
.Ldiag:
 ucomisd xmm0,[rdi]
 je .Lsingular
 add rdi,rdx
 dec rcx
 jnz .Ldiag
.Lcopy_b:
 mov rsi,[rbp+B]
 mov rdi,[rbp+W]
 mov rcx,[rbp+NEED]
 rep movsq
 jmp .Lreflect_setup
.Lform_q:
 mov rdi,[rbp+W]
 mov rcx,[rbp+MN]
 xor eax,eax
 rep stosq
 mov rdi,[rbp+W]
 mov rcx,[rbp+N]
 lea rdx,[rcx*8+8]
 mov rax,0x3ff0000000000000
.Lidentity:
 mov [rdi],rax
 add rdi,rdx
 dec rcx
 jnz .Lidentity
 mov rax,[rbp+N]
 mov [rbp+P],rax
 jmp .Lreflect_setup
.Lfactor:
 mov rsi,[rbp+A]
 mov rdi,[rbp+W]
 mov rcx,[rbp+MN]
 rep movsq
 mov r12,[rbp+W]
 mov r13,r12
 mov rbx,[rbp+N]
 mov [rbp+P],rbx
 mov r15,[rbp+M]
 mov rax,[rbp+MN]
 lea r14,[r12+rax*8]
 mov QWORD PTR [rbp+K],0
.Lfactor_k:
 mov r8,[rbp+K]
 /* Walk the strided active column once per norm phase. */
 mov r11,r8
 imul r11,rbx
 add r11,r8
 lea r11,[r12+r11*8]
 lea rdi,[rbx*8]
 mov rax,r11
 mov r9,r15
 sub r9,r8
 pxor xmm0,xmm0
 cmp r9,2
 jb .Lmax_tail
.Lmax_pair:
 movsd xmm1,[rax]
 movhpd xmm1,[rax+rdi]
 andpd xmm1,XMMWORD PTR [rip+.Labs]
 maxpd xmm0,xmm1
 lea rax,[rax+rdi*2]
 sub r9,2
 cmp r9,2
 jae .Lmax_pair
 movapd xmm1,xmm0
 unpckhpd xmm1,xmm1
 maxsd xmm0,xmm1
.Lmax_tail:
 test r9,r9
 jz .Lmax_done
 movsd xmm1,[rax]
 andpd xmm1,XMMWORD PTR [rip+.Labs]
 maxsd xmm0,xmm1
.Lmax_done:
 pxor xmm1,xmm1
 ucomisd xmm0,xmm1
 jne .Lnorm
 movsd [r14+r8*8],xmm1
 jmp .Lfactor_next
.Lnorm:
 /* Compute two normalized squares together. Consume the resulting lanes
  * in scalar increasing-row order, with a single Kahan recurrence. */
 pxor xmm2,xmm2
 pxor xmm3,xmm3
 movapd xmm6,xmm0
 unpcklpd xmm6,xmm6
 mov rax,r11
 mov r9,r15
 sub r9,r8
 cmp r9,2
 jb .Lsquares_tail
.Lsquares_pair:
 movsd xmm1,[rax]
 movhpd xmm1,[rax+rdi]
 divpd xmm1,xmm6
 mulpd xmm1,xmm1
 movapd xmm5,xmm1
 unpckhpd xmm5,xmm5
 subsd xmm1,xmm3
 movapd xmm4,xmm2
 addsd xmm4,xmm1
 movapd xmm3,xmm4
 subsd xmm3,xmm2
 subsd xmm3,xmm1
 subsd xmm5,xmm3
 movapd xmm2,xmm4
 addsd xmm2,xmm5
 movapd xmm3,xmm2
 subsd xmm3,xmm4
 subsd xmm3,xmm5
 lea rax,[rax+rdi*2]
 sub r9,2
 cmp r9,2
 jae .Lsquares_pair
.Lsquares_tail:
 test r9,r9
 jz .Lsquares_done
 movsd xmm1,[rax]
 divsd xmm1,xmm0
 mulsd xmm1,xmm1
 subsd xmm1,xmm3
 addsd xmm2,xmm1
.Lsquares_done:
 sqrtsd xmm2,xmm2
 movsd xmm1,[r11]
 movapd xmm3,xmm1
 andpd xmm3,XMMWORD PTR [rip+.Lsign]
 xorpd xmm3,XMMWORD PTR [rip+.Lsign]
 orpd xmm2,xmm3
 divsd xmm1,xmm0
 movapd xmm4,xmm1
 divsd xmm4,xmm2
 movsd xmm5,[rip+.Lone]
 subsd xmm5,xmm4
 movsd [r14+r8*8],xmm5
 subsd xmm1,xmm2
 movapd xmm7,xmm1
 unpcklpd xmm7,xmm7
 mulsd xmm2,xmm0
 movsd [r11],xmm2
 movq rdx,xmm2
 shr rdx,52
 and edx,2047
 cmp edx,2047
 je .Lrange
 lea rax,[r11+rdi]
 mov r9,r15
 sub r9,r8
 dec r9
 jz .Lupdate_setup
 cmp r9,2
 jb .Lnormalize_tail
.Lnormalize_pair:
 movsd xmm1,[rax]
 movhpd xmm1,[rax+rdi]
 divpd xmm1,xmm6
 divpd xmm1,xmm7
 movlpd [rax],xmm1
 movhpd [rax+rdi],xmm1
 lea rax,[rax+rdi*2]
 sub r9,2
 cmp r9,2
 jae .Lnormalize_pair
.Lnormalize_tail:
 test r9,r9
 jz .Lupdate_setup
 movsd xmm1,[rax]
 divsd xmm1,xmm0
 divsd xmm1,xmm7
 movsd [rax],xmm1
.Lupdate_setup:
 lea r10,[r8+1]
 jmp .Lcolumns_setup
.Lfactor_next:
 inc QWORD PTR [rbp+K]
 mov rax,[rbp+K]
 cmp rax,rbx
 jb .Lfactor_k
 mov rdi,[rbp+W]
 mov rsi,[rbp+NEED]
 call .Lfinite
 test eax,eax
 jnz .Lrange
 mov rdi,[rbp+OUT]
 mov rsi,[rbp+W]
 mov rcx,[rbp+MN]
 rep movsq
 mov rdi,[rbp+TAU]
 mov rsi,r14
 mov rcx,[rbp+N]
 rep movsq
 jmp .Lok
.Lreflect_setup:
 mov r12,[rbp+W]
 mov r13,[rbp+QR]
 mov r14,[rbp+TAU]
 mov r15,[rbp+M]
 mov rbx,[rbp+N]
 mov QWORD PTR [rbp+K],0
 mov QWORD PTR [rbp+STEP],1
 cmp QWORD PTR [rbp+TRANS],1
 je .Lreflect_k
 mov rax,rbx
 dec rax
 mov [rbp+K],rax
 mov QWORD PTR [rbp+STEP],-1
.Lreflect_k:
 mov r8,[rbp+K]
 movsd xmm0,[r14+r8*8]
 pxor xmm1,xmm1
 ucomisd xmm0,xmm1
 je .Lreflect_next
 xor r10d,r10d
 cmp QWORD PTR [rbp+MODE],3
 jne .Lcolumns_setup
 /* In reverse thin-Q, column k is still e_k. Its compensated dot with
  * the reflector is exactly 1 for finite inputs. Use +0 - v*tau in the
  * tail to retain the same signed zeros as the general update. */
 mov rax,r8
 imul rax,rbx
 add rax,r8
 lea rdx,[r13+rax*8]
 lea rax,[r12+rax*8]
 movsd xmm1,[rip+.Lone]
 subsd xmm1,xmm0
 movsd [rax],xmm1
 mov rcx,r15
 sub rcx,r8
 dec rcx
 jz .Lthin_column_done
 lea rdi,[rbx*8]
.Lthin_column_tail:
 add rax,rdi
 add rdx,rdi
 movsd xmm2,[rdx]
 mulsd xmm2,xmm0
 pxor xmm1,xmm1
 subsd xmm1,xmm2
 movsd [rax],xmm1
 dec rcx
 jnz .Lthin_column_tail
.Lthin_column_done:
 lea r10,[r8+1]
.Lcolumns_setup:
 /* Independent lanes retain the exact increasing-row Kahan operations.
  * r11 = active output row; r9 = first reflector tail; byte strides in
  * rdi/rsi. Packed tiles never read beyond the remaining logical columns. */
 mov rdi,[rbp+P]
 shl rdi,3
 lea rsi,[rbx*8]
 mov r11,r8
 imul r11,rdi
 add r11,r12
 mov r9,r8
 imul r9,rsi
 lea r9,[r13+r9]
 lea r9,[r9+r8*8]
 add r9,rsi
 cmp rdi,8
 je .Lcolumns_scalar
 mov rax,[rbp+P]
 sub rax,r10
 QR_TILE 8
 QR_TILE 4
 QR_TILE 2
.Lcolumns_scalar:
 /* The packed tiles leave at most one column. Vector APIs enter here directly. */
 cmp r10,[rbp+P]
 jae .Lcolumns_done
 movsd xmm0,[r11+r10*8]
 pxor xmm1,xmm1
 lea rax,[r11+r10*8]
 add rax,rdi
 mov rdx,r9
 mov rcx,r15
 sub rcx,r8
 dec rcx
 jz .Lcolumns_scalar_dot_done
.Lcolumns_scalar_dot:
 movsd xmm2,[rdx]
 mulsd xmm2,[rax]
 subsd xmm2,xmm1
 movapd xmm3,xmm0
 addsd xmm3,xmm2
 movapd xmm1,xmm3
 subsd xmm1,xmm0
 subsd xmm1,xmm2
 movapd xmm0,xmm3
 add rax,rdi
 add rdx,rsi
 dec rcx
 jnz .Lcolumns_scalar_dot
.Lcolumns_scalar_dot_done:
 mulsd xmm0,[r14+r8*8]
 movsd xmm1,[r11+r10*8]
 subsd xmm1,xmm0
 movsd [r11+r10*8],xmm1
 lea rax,[r11+r10*8]
 add rax,rdi
 mov rdx,r9
 mov rcx,r15
 sub rcx,r8
 dec rcx
 jz .Lcolumns_done
.Lcolumns_scalar_update:
 movsd xmm1,[rdx]
 mulsd xmm1,xmm0
 movsd xmm2,[rax]
 subsd xmm2,xmm1
 movsd [rax],xmm2
 add rax,rdi
 add rdx,rsi
 dec rcx
 jnz .Lcolumns_scalar_update
.Lcolumns_done:
 cmp QWORD PTR [rbp+MODE],0
 je .Lfactor_next
.Lreflect_next:
 mov rax,[rbp+STEP]
 add [rbp+K],rax
 mov rax,[rbp+K]
 cmp rax,rbx
 jb .Lreflect_k
 mov rdi,[rbp+W]
 mov rsi,[rbp+NEED]
 call .Lfinite
 test eax,eax
 jnz .Lrange
 cmp QWORD PTR [rbp+MODE],1
 jne .Lcommit_other
 cmp QWORD PTR [rbp+P],1
 jne .Lback_many_setup
 mov r8,rbx
.Lback_k:
 dec r8
 pxor xmm0,xmm0
 pxor xmm1,xmm1
 lea r9,[r8+1]
 mov rdx,r8
 imul rdx,rbx
.Lback_dot:
 cmp r9,rbx
 jae .Lback_dot_done
 lea rax,[rdx+r9]
 movsd xmm2,[r13+rax*8]
 mulsd xmm2,[r12+r9*8]
 subsd xmm2,xmm1
 movapd xmm3,xmm0
 addsd xmm3,xmm2
 movapd xmm1,xmm3
 subsd xmm1,xmm0
 subsd xmm1,xmm2
 movapd xmm0,xmm3
 inc r9
 jmp .Lback_dot
.Lback_dot_done:
 movsd xmm1,[r12+r8*8]
 subsd xmm1,xmm0
 add rdx,r8
 divsd xmm1,[r13+rdx*8]
 movsd [r12+r8*8],xmm1
 test r8,r8
 jnz .Lback_k
 jmp .Lback_check
.Lback_many_setup:
 mov r8,rbx
 mov rdi,[rbp+P]
 shl rdi,3
.Lback_many_k:
 dec r8
 /* r9 points to R[k,k], r11 to solution row k. */
 mov r9,r8
 imul r9,rbx
 add r9,r8
 lea r9,[r13+r9*8]
 mov r11,r8
 imul r11,rdi
 add r11,r12
 xor r10d,r10d
 mov rax,[rbp+P]
 QR_BACK_TILE 8
 QR_BACK_TILE 4
 QR_BACK_TILE 2
 cmp r10,[rbp+P]
 jae .Lback_many_next
 pxor xmm0,xmm0
 pxor xmm1,xmm1
 lea rax,[r11+r10*8]
 add rax,rdi
 lea rdx,[r9+8]
 mov rcx,rbx
 sub rcx,r8
 dec rcx
 jz .Lback_many_tail_head
.Lback_many_tail_dot:
 movsd xmm2,[rdx]
 mulsd xmm2,[rax]
 subsd xmm2,xmm1
 movapd xmm3,xmm0
 addsd xmm3,xmm2
 movapd xmm1,xmm3
 subsd xmm1,xmm0
 subsd xmm1,xmm2
 movapd xmm0,xmm3
 add rax,rdi
 add rdx,8
 dec rcx
 jnz .Lback_many_tail_dot
.Lback_many_tail_head:
 movsd xmm1,[r11+r10*8]
 subsd xmm1,xmm0
 divsd xmm1,[r9]
 movsd [r11+r10*8],xmm1
.Lback_many_next:
 test r8,r8
 jnz .Lback_many_k
.Lback_check:
 mov rdi,r12
 mov rsi,[rbp+RESULT]
 call .Lfinite
 test eax,eax
 jnz .Lrange
.Lcommit_other:
 mov rcx,[rbp+RESULT]
 mov rsi,[rbp+W]
 mov rdi,[rbp+OUT]
 rep movsq
.Lok:
 xor eax,eax
 jmp .Lreturn
.Linvalid:
 mov eax,-1
 jmp .Lreturn
.Lalias:
 mov eax,-2
 jmp .Lreturn
.Lcapacity:
 mov eax,-3
 jmp .Lreturn
.Lnonfinite:
 mov eax,-4
 jmp .Lreturn
.Lsingular:
 mov eax,-5
 jmp .Lreturn
.Lrange:
 mov eax,-6
.Lreturn:
 ldmxcsr [rbp+MX]
 add rsp,520
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbx
 pop rbp
 ret
/* span(rdi pointer,rsi element count,rdx mutable). Advances rbx. */
.Lspan:
 test rdi,rdi
 jz .Lspan_bad
 test dil,7
 jnz .Lspan_bad
 mov rax,0x1fffffffffffffff
 cmp rsi,rax
 ja .Lspan_bad
 shl rsi,3
 add rsi,rdi
 jc .Lspan_bad
 mov [rbx],rdi
 mov [rbx+8],rsi
 mov [rbx+16],rdx
 add rbx,24
 inc QWORD PTR [rbp+NS]
 xor eax,eax
 ret
.Lspan_bad:
 mov eax,-1
 ret
/* finite(rdi,count) -> 0 or 1. Integer bit checks preserve FP state. */
.Lfinite:
 xor eax,eax
 cmp rsi,2
 jb .Lfinite_tail
 movdqa xmm1,XMMWORD PTR [rip+.Lexp]
 cmp rsi,8
 jb .Lfinite_pair
.Lfinite_eight:
 movdqu xmm0,[rdi]
 movdqu xmm2,[rdi+16]
 movdqu xmm3,[rdi+32]
 movdqu xmm4,[rdi+48]
 pand xmm0,xmm1
 pand xmm2,xmm1
 pand xmm3,xmm1
 pand xmm4,xmm1
 pcmpeqd xmm0,xmm1
 pcmpeqd xmm2,xmm1
 pcmpeqd xmm3,xmm1
 pcmpeqd xmm4,xmm1
 orpd xmm0,xmm2
 orpd xmm3,xmm4
 orpd xmm0,xmm3
 pmovmskb edx,xmm0
 test edx,0xf0f0
 jnz .Lfinite_bad
 add rdi,64
 sub rsi,8
 cmp rsi,8
 jae .Lfinite_eight
 cmp rsi,2
 jb .Lfinite_tail
.Lfinite_pair:
 movdqu xmm0,XMMWORD PTR [rdi]
 pand xmm0,xmm1
 pcmpeqd xmm0,xmm1
 pmovmskb edx,xmm0
 test edx,0xf0f0
 jnz .Lfinite_bad
 add rdi,16
 sub rsi,2
 cmp rsi,2
 jae .Lfinite_pair
.Lfinite_tail:
 test rsi,rsi
 jz .Lfinite_return
 mov rdx,[rdi]
 shr rdx,52
 and edx,2047
 cmp edx,2047
 je .Lfinite_bad
.Lfinite_return:
 ret
.Lfinite_bad:
 mov eax,1
 ret
.section .rodata
.balign 16
.Labs: .quad 0x7fffffffffffffff,0x7fffffffffffffff
.Lsign: .quad 0x8000000000000000,0x8000000000000000
.Lexp: .quad 0x7ff0000000000000,0x7ff0000000000000
.Lone: .quad 0x3ff0000000000000
.section .note.GNU-stack,"",@progbits
