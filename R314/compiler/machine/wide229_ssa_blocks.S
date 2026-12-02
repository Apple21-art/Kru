/* R229 reaching definitions. Renaming within a block uses a stamped
 * direct map. Each block's last definition is indexed once per value;
 * inherited versions are memoized only at block entry. PHIs still carry
 * concrete predecessor record numbers for verification and lowering. */
.section .text

/* EDI: record, ESI: tracked value. Return the block's local start. */
r229_block_start:
 lea r10,[rip+v229_block_of]
 movzx edi,word ptr [r10+rdi*2]
 lea r10,[rip+v229_block_start]
 movzx edi,word ptr [r10+rdi*2]
 ret

/* EDI: block start, ESI: tracked value. Wide key bits 17..31 hold the
 * block-local record, bit 32 is the exit namespace, and low 17 bits hold
 * the tracked register or the internal memory token 65536. */
r229_exit_key:
 shl rdi,17
 or edi,esi
 bts rdi,32                 /* exit namespace cannot alias record>=16384 */
 ret

/* Look up an existing exit definition without inserting an empty entry.
 * RDI: wide exit key, epoch added here. Clobbers rdx/r10/r11/rax,
 * preserves esi. The 12-byte memo entry is unchanged in total size. */
r229_find_exit:
 mov edx,[rip+r223_epoch]
 shl rdx,33
 or rdi,rdx
 mov rax,rdi
 shr rax,32
 xor eax,edi
 imul eax,eax,0x9e3779b1
 shr eax,R258_HASH_SHIFT
 mov r11,[rip+r223_memo_ptr]
.L229_exit_probe:
 lea r10d,[rax+rax*2]
 lea r10,[r11+r10*4]
 cmp qword ptr [r10],rdi
 je .L229_have_exit
 mov rdx,[r10]
 shr rdx,33
 cmp edx,[rip+r223_epoch]
 jne .L229_no_exit
 inc eax
 and eax,R223_HASH_SIZE-1
 jmp .L229_exit_probe
.L229_have_exit:
 mov eax,[r10+8]
 ret
.L229_no_exit:
 xor eax,eax
 ret

/* r13d local record, r14 pointer. EDI=0 indexes exit definitions during
 * the first scan, EDI=1 records in-block definitions during renaming. */
r229_record_defs:
 push rbp
 push r15
 mov ebp,edi
 lea r10,[rip+r223_record_node]
 mov r15d,[r10+r13*4]
 movzx eax,byte ptr [r14]
 sub eax,6
 cmp eax,2
 jbe .L229_record_effect
 movzx esi,word ptr [r14+1]
 call r229_save_def
.L229_record_effect:
 movzx eax,byte ptr [r14]
 call r225_is_effectful
 test eax,eax
 jz .L229_record_memory
 mov esi,65535
 call r229_save_def
.L229_record_memory:
 movzx eax,byte ptr [r14]
 call r228_memory_kind
 cmp eax,2
 jne .L229_record_done
 mov esi,R228_MEMORY_REG
 call r229_save_def
.L229_record_done:
 pop r15
 pop rbp
 ret

r229_save_def:
 mov edi,r13d
 call r229_block_start
 test ebp,ebp
 jnz .L229_save_local
 /* No predecessor exit is queried in a single block without a backedge. */
 cmp dword ptr [rip+v229_block_count],1
 jne .L229_save_exit
 cmp word ptr [rip+v179_pred_head],65535
 je .L229_save_done
.L229_save_exit:
 call r229_exit_key
 call r223_lookup
 mov [rdx+8],r15d
 ret
.L229_save_local:
 mov eax,[rip+r223_fn_first]
 lea eax,[rax+rdi+1]
 lea r10,[rip+r229_stamp]
 mov [r10+rsi*2],ax
 lea r10,[rip+r229_value]
 mov [r10+rsi*4],r15d
.L229_save_done:
 ret

.section .bss
.p2align 3
r229_stamp: .skip 65537*2
r229_value: .skip 65537*4
