/* R179 native typed wide scalar verifier. No external runtime or library. */
.section .text
wide179_check_types:
 lea rsi,[rip+tagptr]
 mov rsi,[rsi+rbx*8]
 movzx r10d,byte ptr [r14]
 cmp r10d,7
 je .type_ok
 cmp r10d,8
 je .type_branch
 cmp r10d,6
 je .type_return
 cmp r10d,5
 je .type_call
 movzx eax,word ptr [r14+1]
 movzx ecx,byte ptr [rsi+rax] /* destination tag */
 test ecx,ecx
 jne .type_dst_nonzero
 cmp r10d,11
 jne fail_bad
.type_dst_nonzero:
 cmp r10d,1
 je .type_const188
 cmp r10d,25
 je .type_const_upper
 cmp r10d,10
 je .type_bool_result
 cmp r10d,38
 je .type_putc
 cmp r10d,42
 je .type_puts
 cmp r10d,43
 je .type_getc188
 cmp r10d,52
 je .type_buf_new189
 cmp r10d,53
 je .type_buf_get189
 cmp r10d,54
 je .type_buf_set189
 cmp r10d,60
 je .type_buflen190
 cmp r10d,62
 je .type_bufio190
 cmp r10d,63
 je .type_bufio190
 cmp r10d,64
 je .type_buffill190
 cmp r10d,65
 je .type_bufcopy190
 cmp r10d,66
 je .type_bufslice191
 cmp r10d,67
 je .type_buf_new193
 cmp r10d,68
 je .type_buflen193
 cmp r10d,69
 je .type_buf_get193
 cmp r10d,70
 je .type_buf_set193
 cmp r10d,71
 je .type_bufslice193
 cmp r10d,72
 je .type_buffill193
 cmp r10d,73
 je .type_bufcopy193
 cmp r10d,74
 je .type_bufio193
 cmp r10d,75
 je .type_bufio193
 cmp r10d,76
 je .type_fp_from_i64201
 cmp r10d,77
 je .type_fp_to_i64201
 cmp r10d,78
 je .type_fp_from_u64202
 cmp r10d,79
 je .type_fp_to_u64202
 cmp r10d,80
 je .type_popcnt32_203
 cmp r10d,81
 je .type_popcnt64_203
 cmp r10d,82
 je .type_popcnt32_203
 cmp r10d,83
 je .type_popcnt64_203
 cmp r10d,84
 jb .type_ieee_old207
 cmp r10d,87
 jbe .type_ieee_bool207
.type_ieee_old207:
 cmp r10d,88
 je .type_ieee_f64_207
 cmp r10d,89
 je .type_ieee_pair207
 cmp r10d,90
 je .type_ieee_f64_207
 cmp r10d,91
 je .type_ieee_f64_207
 cmp r10d,92
 je .type_ieee_total208
 cmp r10d,93
 je .type_ieee_bool207
 cmp r10d,94
 je .type_ieee_bool207
 cmp r10d,95
 je .type_ieee_bool207
 cmp r10d,96
 je .type_clz32_208
 cmp r10d,97
 je .type_clz64_208
 cmp r10d,98
 je .type_fpenv_read208
 cmp r10d,99
 je .type_fpenv_write208
 cmp r10d,100
 je .type_fpenv_read208
 cmp r10d,101
 je .type_fpenv_read208
 cmp r10d,102
 je .type_buf_release213
 cmp r10d,103
 je .type_syscall218
 cmp r10d,104
 je .type_bufiofd219
 cmp r10d,105
 je .type_bufiofd219
 cmp r10d,55
 je .type_fp_cast189
 cmp r10d,56
 je .type_fp_from_i32189
 cmp r10d,57
 je .type_fp_cmp189
 cmp r10d,58
 je .type_fp_cmp189
 cmp r10d,59
 je .type_fp_cmp189
 movzx eax,word ptr [r14+3]
 movzx edx,byte ptr [rsi+rax] /* left tag */
 test edx,edx
 je fail_bad
 cmp r10d,11
 je .type_copy
 cmp r10d,61
 je .type_sqrt
 movzx eax,word ptr [r14+5]
 movzx edi,byte ptr [rsi+rax] /* right tag */
 test edi,edi
 je fail_bad
 cmp edx,edi
 jne fail_bad
 cmp r10d,9
 je .type_compare
 cmp r10d,14
 je .type_compare32
 cmp r10d,12
 je .type_compare_signed32
 cmp r10d,24
 je .type_compare_signed64
 cmp r10d,33
 je .type_compare_unsigned64
 cmp r10d,37
 je .type_compare_unsigned32
 cmp ecx,edx
 jne fail_bad
 cmp r10d,39
 jb .type_other
 cmp r10d,41
 jbe .type_need_u32
.type_other:
 cmp r10d,44
 jb .type_int
 cmp r10d,47
 jbe .type_need_u64
 cmp r10d,48
 jb fail_bad
 cmp r10d,49
 jbe .type_need_u32
 cmp r10d,51
 jbe .type_need_u64
 jmp fail_bad
.type_int:
 cmp r10d,17
 jb .type_generic_or32
 cmp r10d,18
 jbe .type_need_i32
 cmp r10d,19
 jb fail_bad
 cmp r10d,23
 jbe .type_32
 cmp r10d,26
 jb .type_need_i64 /* opcode24 */
 cmp r10d,28
 jbe .type_64
 cmp r10d,29
 je .type_64
 cmp r10d,30
 je .type_need_i64
 cmp r10d,31
 je .type_need_i64
 cmp r10d,32
 je .type_need_i64
 cmp r10d,34
 je .type_need_u64
 cmp r10d,35
 je .type_need_u64
 cmp r10d,36
 je .type_need_u64
 jmp fail_bad
.type_generic_or32:
 /* Generic scalar ops 2..4; rotate-like ops 15..16 are 32-bit only. */
 cmp r10d,15
 je .type_32
 cmp r10d,16
 je .type_32
 cmp ecx,8
 ja fail_bad
 jmp .type_ok
.type_32:
 cmp ecx,1
 je .type_ok
 cmp ecx,4
 je .type_ok
 cmp ecx,5
 je .type_ok
 cmp ecx,6
 je .type_ok
 cmp ecx,7
 je .type_ok
 cmp ecx,8
 je .type_ok
 jmp fail_bad
.type_64:
 cmp ecx,2
 je .type_ok
 cmp ecx,3
 je .type_ok
 jmp fail_bad
.type_need_i32:
 cmp ecx,1
 je .type_ok
 cmp ecx,7
 je .type_ok
 cmp ecx,8
 jne fail_bad
 jmp .type_ok
.type_need_u32:
 cmp ecx,4
 je .type_ok
 cmp ecx,5
 je .type_ok
 cmp ecx,6
 jne fail_bad
 jmp .type_ok
.type_need_i64:
 cmp ecx,2
 jne fail_bad
 jmp .type_ok
.type_need_u64:
 cmp ecx,3
 je .type_ok
 cmp r10d,44
 jb fail_bad
 cmp r10d,47
 ja fail_bad
 cmp ecx,10
 jne fail_bad
 jmp .type_ok
/* Opcode42 takes checked literal indices rather than virtual inputs. */
.type_puts:
 cmp ecx,1
 jne fail_bad
 jmp .type_ok
.type_getc188:
 cmp ecx,1
 jne fail_bad
 cmp word ptr [r14+3],0
 jne fail_bad
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp .type_ok
/* Opcode38 is intentionally effectful and is a unary i32 operation.
 * Reject noncanonical b/imm rather than silently ignoring malformed IR. */
.type_putc:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 movzx edx,byte ptr [rsi+rax]
 cmp edx,1
 jne fail_bad
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp .type_ok
.type_const_upper:
 cmp ecx,2
 je .type_ok
 cmp ecx,3
 je .type_ok
 jmp fail_bad
.type_bool_result:
 cmp ecx,1
 je .type_ok
 cmp ecx,4
 je .type_ok
 jmp fail_bad
.type_compare:
 /* Equality result is an i32 or u32 bool. */
 cmp ecx,1
 je .type_ok
 cmp ecx,4
 je .type_ok
 jmp fail_bad
.type_compare32:
 cmp edx,1
 je .type_compare
 cmp edx,4
 je .type_compare
 cmp edx,5
 je .type_compare
 cmp edx,6
 je .type_compare
 cmp edx,7
 je .type_compare
 cmp edx,8
 je .type_compare
 jmp fail_bad
.type_compare_signed32:
 cmp edx,1
 je .type_compare
 cmp edx,7
 je .type_compare
 cmp edx,8
 jne fail_bad
 jmp .type_compare
.type_compare_signed64:
 cmp edx,2
 jne fail_bad
 jmp .type_compare
.type_compare_unsigned64:
 cmp edx,3
 jne fail_bad
 jmp .type_compare
.type_compare_unsigned32:
 cmp edx,4
 je .type_compare
 cmp edx,5
 je .type_compare
 cmp edx,6
 jne fail_bad
 jmp .type_compare

/* The typed wire cannot smuggle an out-of-range narrow literal that would
 * silently truncate at code emission. Source negatives use a normal SUB. */
.type_const188:
 cmp ecx,9
 je fail_bad       /* buffer handles cannot be forged by constants */
 cmp ecx,10
 je fail_bad       /* f64 values are constructed by an exact cast */
 cmp ecx,5
 je .const_u8
 cmp ecx,6
 je .const_u16
 cmp ecx,7
 je .const_i8
 cmp ecx,8
 je .const_i16
 jmp .type_ok
.type_buf_new189:
 cmp ecx,9
 jne fail_bad
 movzx eax,word ptr [r14+3]
 movzx edx,byte ptr [rsi+rax]
 cmp edx,1
 jne fail_bad
 jmp .type_ok
.type_buf_get189:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 jmp .type_ok
.type_buf_set189:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 movzx eax,word ptr [r14+7]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 jmp .type_ok
.type_buflen190:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 jmp .type_ok
.type_bufio190:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 jmp .type_ok
.type_buffill190:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 movzx eax,word ptr [r14+7]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 jmp .type_ok
.type_bufslice191:
 cmp ecx,9
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 movzx eax,word ptr [r14+7]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 jmp .type_ok
.type_bufcopy190:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+7]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 jmp .type_ok
/* New 64-bit extent ABI: handles retain tag 9 and signed i64 extents tag 2. */
.type_buf_new193:
 cmp ecx,9
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 jmp .type_ok
.type_buflen193:
 cmp ecx,2
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 jmp .type_ok
.type_buf_get193:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 jmp .type_ok
.type_buf_set193:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 movzx eax,word ptr [r14+7]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 jmp .type_ok
.type_bufslice193:
 cmp ecx,9
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 movzx eax,word ptr [r14+7]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 jmp .type_ok
.type_buffill193:
 cmp ecx,2
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 movzx eax,word ptr [r14+7]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 jmp .type_ok
.type_bufcopy193:
 cmp ecx,2
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+7]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 jmp .type_ok
.type_bufio193:
 cmp ecx,2
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 jmp .type_ok
.type_bufiofd219:
 /* dst:i64, a:buffer, b:i64 descriptor, imm low16:i64 extent.
  * No integer coercion to buffer and no hidden operand. */
 cmp ecx,2
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 movzx eax,word ptr [r14+7]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 jmp .type_ok
/* R207 IEEE bit operations: canonical typed operands and no hidden inputs. */
.type_ieee_bool207:
 cmp ecx,1
 jne fail_bad
 jmp .type_ieee_operand207
.type_ieee_f64_207:
 cmp ecx,10
 jne fail_bad
.type_ieee_operand207:
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],10
 jne fail_bad
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp .type_ok
.type_ieee_pair207:
 cmp ecx,10
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],10
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],10
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp .type_ok
/* R208 canonical unary widths and totalOrder64 two-argument semantics. */
.type_ieee_total208:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],10
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],10
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp .type_ok
.type_clz32_208:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],4
 jne fail_bad
 jmp .type_clz_reserved208
.type_clz64_208:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],3
 jne fail_bad
.type_clz_reserved208:
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp .type_ok
/* R208 MXCSR side effects use canonical zero-argument or i32-argument
 * typed Machine records. Never classify these instructions as pure. */
.type_buf_release213:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],9  /* input must be buffer */
 jne fail_bad
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp .type_ok
.type_fpenv_read208:
 cmp ecx,1
 jne fail_bad
 cmp word ptr [r14+3],0
 jne fail_bad
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp .type_ok
.type_fpenv_write208:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 cmp word ptr [r14+5],0
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp .type_ok
/* R201 typed conversions: source f64 uses opaque GPR bitcarrier. */
.type_popcnt32_203:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],4
 jne fail_bad
 jmp .type_ok
.type_popcnt64_203:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],3
 jne fail_bad
 jmp .type_ok
.type_fp_from_i64201:
 cmp ecx,10
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],2
 jne fail_bad
 jmp .type_ok
.type_fp_to_i64201:
 cmp ecx,2
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],10
 jne fail_bad
 jmp .type_ok
.type_fp_from_u64202:
 cmp ecx,10
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],3
 jne fail_bad
 jmp .type_ok
.type_fp_to_u64202:
 cmp ecx,3
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],10
 jne fail_bad
 jmp .type_ok
.type_fp_cast189:
 cmp ecx,10
 je .type_fp_cast_from_u64
 cmp ecx,3
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],10
 jne fail_bad
 jmp .type_ok
.type_fp_cast_from_u64:
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],3
 jne fail_bad
 jmp .type_ok
.type_fp_from_i32189:
 cmp ecx,10
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],1
 jne fail_bad
 jmp .type_ok
.type_fp_cmp189:
 cmp ecx,1
 jne fail_bad
 movzx eax,word ptr [r14+3]
 cmp byte ptr [rsi+rax],10
 jne fail_bad
 movzx eax,word ptr [r14+5]
 cmp byte ptr [rsi+rax],10
 jne fail_bad
 jmp .type_ok
.const_u8:
 cmp dword ptr [r14+7],255
 ja fail_bad
 jmp .type_ok
.const_u16:
 cmp dword ptr [r14+7],65535
 ja fail_bad
 jmp .type_ok
.const_i8:
 mov eax,[r14+7]
 add eax,128
 /* +128 is the magnitude of -128 during unary negation. */
 cmp eax,256
 ja fail_bad
 jmp .type_ok
.const_i16:
 mov eax,[r14+7]
 add eax,32768
 /* +32768 is the magnitude of -32768 during unary negation. */
 cmp eax,65536
 ja fail_bad
 jmp .type_ok
.type_sqrt:
 cmp ecx,edx
 jne fail_bad
 cmp ecx,3                  /* legacy raw bit-carrier */
 je .L218_sqrt_tag_ok
 cmp ecx,10                 /* R218 first-class IEEE f64 */
 jne fail_bad
.L218_sqrt_tag_ok:
 mov ax,word ptr [r14+3]
 cmp ax,word ptr [r14+5]
 jne fail_bad
 cmp dword ptr [r14+7],0
 jne fail_bad
 jmp .type_ok
.type_copy:
 test ecx,ecx
 je .type_ok
 cmp ecx,edx
 jne fail_bad
 jmp .type_ok
.type_branch:
 movzx eax,word ptr [r14+3]
 movzx eax,byte ptr [rsi+rax]
 test eax,eax
 je fail_bad
 jmp .type_ok
.type_return:
 movzx eax,word ptr [r14+1]
 movzx eax,byte ptr [rsi+rax]
 lea rdx,[rip+ret_tag]
 movzx edx,byte ptr [rdx+rbx]
 cmp eax,edx
 jne fail_bad
 jmp .type_ok
/* Typed Linux syscall: strict staging, no buffer-handle/pointer coercion. */
.type_syscall218:
 cmp ecx,2
 jne fail_bad
 cmp dword ptr [rip+r228_hir],0
 je .L228_machine_sys_types
 push r9
 jmp r228_hir_sys_types
.L228_machine_sys_types:
 movzx r11d,word ptr [r14+5]
 cmp r11d,6
 ja fail_bad
 inc r11d
 cmp dword ptr [rip+r218_postcheck_active],0
 jne .L218_sys_post
 mov eax,r8d
 sub eax,r11d
 jc fail_bad
 lea rdx,[rip+first_rec]
 cmp eax,[rdx+rbx*4]
 jb fail_bad
 xor edi,edi
.L218_check_stage:
 cmp edi,r11d
 jae .type_ok
 mov eax,r8d
 sub eax,r11d
 add eax,edi
 push rdi
 call rec_address
 pop rdi
 cmp byte ptr [rax],11
 jne fail_bad
 movzx edx,word ptr [r14+3]
 add edx,edi
 movzx ecx,word ptr [rax+1]
 cmp edx,ecx
 jne fail_bad
 movzx edx,word ptr [rax+3]
 lea rsi,[rip+tagptr]
 mov rsi,[rsi+rbx*8]
 cmp byte ptr [rsi+rdx],2
 jne fail_bad
 inc edi
 jmp .L218_check_stage
.L218_sys_post:
    xor edi,edi
.L218_sys_post_loop:
    cmp edi,r11d
    jae .type_ok
    movzx eax,word ptr [r14+3]
    add eax,edi
    lea rsi,[rip+tagptr]
    mov rsi,[rsi+rbx*8]
    cmp byte ptr [rsi+rax],2
    jne fail_bad
    inc edi
    jmp .L218_sys_post_loop
.type_call:
 /* callee ID is [a], not caller's virtual register ID. */
 movzx eax,word ptr [r14+3]
 lea rdx,[rip+ret_tag]
 movzx ecx,byte ptr [rdx+rax]
 movzx edx,word ptr [r14+1]
 movzx edx,byte ptr [rsi+rdx]
 cmp ecx,edx
 jne fail_bad
 movzx eax,word ptr [r14+3]
 lea rdx,[rip+tagptr]
 mov rdx,[rdx+rax*8]
 mov [rip+v179_callcallee_tags],rdx
 mov eax,[r14+7]
 mov [rip+v179_callargc],eax
 cmp dword ptr [rip+r228_hir],0
 je .L228_machine_call_types
 push r9
 jmp r228_hir_call_types
.L228_machine_call_types:
 mov ecx,r8d
 lea rdx,[rip+first_rec]
 sub ecx,[rdx+rbx*4]
 cmp ecx,eax
 jb fail_bad
 xor r11d,r11d
.type_stage_loop:
 cmp r11d,[rip+v179_callargc]
 jae .type_ok
 cmp dword ptr [rip+r218_postcheck_active],0
 jne .L218_post_call_arg
 mov eax,r8d
 sub eax,[rip+v179_callargc]
 add eax,r11d
 call rec_address
 cmp byte ptr [rax],11
 jne fail_bad
 movzx ecx,word ptr [rax+1]
 movzx edx,word ptr [r14+5]
 add edx,r11d
 cmp ecx,edx
 jne fail_bad
 /* Source of each staged MOV must have callee formal's exact tag. */
.L218_call_arg_tag:
 movzx ecx,word ptr [rax+3]
 lea rsi,[rip+tagptr]
 mov rsi,[rsi+rbx*8]
 movzx ecx,byte ptr [rsi+rcx]
.L218_call_arg_compare:
 mov rdx,[rip+v179_callcallee_tags]
 movzx edx,byte ptr [rdx+r11]
 cmp ecx,edx
 jne fail_bad
 inc r11d
 jmp .type_stage_loop
.L218_post_call_arg:
 movzx ecx,word ptr [r14+5]
 add ecx,r11d
 lea rsi,[rip+tagptr]
 mov rsi,[rsi+rbx*8]
 movzx ecx,byte ptr [rsi+rcx]
 jmp .L218_call_arg_compare
.type_ok:
 ret
.section .bss
v179_callargc: .skip 4
v179_callcallee_tags: .skip 8
