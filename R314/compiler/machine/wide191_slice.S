/* R192 zero-copy bounds-checked byte-buffer views with slab allocation.
 * Existing handles have low bit clear, data directly at handle and length
 * in the preceding word. View handles are slab descriptors tagged with bit 0:
 *   [handle-1] = backing data pointer, [handle+7] = view length.
 * Per-thread r12=next descriptor, r13=end; a 4096-byte mmap holds 256 views.
 * No freeing is exposed, so a view cannot outlive its backing allocation.
 * New slices are opt-in; ordinary buffer access keeps the original format.
 * All generated instructions are baseline x86-64. */
.section .text
/* Input RAX: typed buffer handle. Output RAX: actual data, R9: capacity.
 * Emit-time helper, NOT a helper called at generated-program runtime. */
gen_buf_resolve191:
    BYTE 0x48; BYTE 0x85; BYTE 0xc0          /* test rax,rax */
    BYTE 0x0f; BYTE 0x84
    mov eax,-1
    call record_fixup                         /* reject null */
    BYTE 0xa8; BYTE 0x01                     /* test al,1 */
    BYTE 0x74; BYTE 33                      /* jz legacy direct pointer */
    BYTE 0x4c; BYTE 0x8b; BYTE 0x50; BYTE 15 /* mov r10,[rax+15] owner */
    BYTE 0x4d; BYTE 0x85; BYTE 0xd2          /* test r10,r10 */
    BYTE 0x0f; BYTE 0x84
    mov eax,-1
    call record_fixup
    BYTE 0x49; BYTE 0x83; BYTE 0x3a; BYTE 0 /* cmp qword [r10],0 (revoked?) */
    BYTE 0x0f; BYTE 0x84
    mov eax,-1
    call record_fixup
    BYTE 0x4c; BYTE 0x8b; BYTE 0x48; BYTE 7 /* mov r9,[rax+7] length */
    BYTE 0x48; BYTE 0x8b; BYTE 0x40; BYTE 255 /* mov rax,[rax-1] data */
    BYTE 0xeb; BYTE 7                        /* jmp done */
    BYTE 0x4c; BYTE 0x8b; BYTE 0x48; BYTE 248 /* legacy: mov r9,[rax-8] */
    BYTE 0x45; BYTE 0x31; BYTE 0xd2           /* xor r10d,r10d */
    ret
/* Input RCX: second buffer handle. Output RCX:data, R9:capacity.
 * Both helpers validate the shared owner before dereferencing a view.
 */
gen_buf_resolve_rcx191:
    BYTE 0x48; BYTE 0x85; BYTE 0xc9
    BYTE 0x0f; BYTE 0x84
    mov eax,-1
    call record_fixup
    BYTE 0xf6; BYTE 0xc1; BYTE 0x01
    BYTE 0x74; BYTE 33
    BYTE 0x4c; BYTE 0x8b; BYTE 0x51; BYTE 15 /* mov r10,[rcx+15] owner */
    BYTE 0x4d; BYTE 0x85; BYTE 0xd2
    BYTE 0x0f; BYTE 0x84
    mov eax,-1
    call record_fixup
    BYTE 0x49; BYTE 0x83; BYTE 0x3a; BYTE 0
    BYTE 0x0f; BYTE 0x84
    mov eax,-1
    call record_fixup
    BYTE 0x4c; BYTE 0x8b; BYTE 0x49; BYTE 7
    BYTE 0x48; BYTE 0x8b; BYTE 0x49; BYTE 255
    BYTE 0xeb; BYTE 7
    BYTE 0x4c; BYTE 0x8b; BYTE 0x49; BYTE 248
    BYTE 0x45; BYTE 0x31; BYTE 0xd2
    ret
/* opcode 66: dest buffer, a parent buffer, b i32 offset, imm low16 i32 len.
 * Verify offset<=parent.length and len<=parent.length-offset without overflow.
 * Descriptor is from a bump-allocated slab; mmap only on slab exhaustion.
 * r12/r13 are reserved across all emitted calls and Linux syscalls. */
gen_bufslice191:
    call emit_load_a_peep
    movzx edi,word ptr [r14+5]
    call emit_load_rcx
    movzx edi,word ptr [r14+7]
    call emit_load_rdx189
    /* Legacy i32 offset and length must stay nonnegative even when the
     * backing buffer is large enough to contain their zero-extended bits. */
    BYTE 0x81; BYTE 0xf9; BYTE 0xff; BYTE 0xff; BYTE 0xff; BYTE 0x7f
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    BYTE 0x81; BYTE 0xfa; BYTE 0xff; BYTE 0xff; BYTE 0xff; BYTE 0x7f
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
gen_bufslice191_core:
    call gen_buf_resolve191
    BYTE 0x4c; BYTE 0x39; BYTE 0xc9          /* cmp rcx,r9 */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    BYTE 0x49; BYTE 0x29; BYTE 0xc9          /* sub r9,rcx */
    BYTE 0x4c; BYTE 0x39; BYTE 0xca          /* cmp rdx,r9 */
    BYTE 0x0f; BYTE 0x87
    mov eax,-1
    call record_fixup
    BYTE 0x4c; BYTE 0x8d; BYTE 0x04; BYTE 0x08 /* lea r8,[rax+rcx] */
    /* 24-byte descriptor: [data,length,owner].  Root metadata lives
     * until process exit, but releasing a root immediately unmaps its data.
     * The owner token is propagated through nested views and calls.
     */
    BYTE 0x41; BYTE 0x50                      /* push r8 (slice data) */
    BYTE 0x52                                 /* push rdx (slice length) */
    BYTE 0x41; BYTE 0x52                      /* push r10 (root descriptor) */
    call gen_buf_desc213
    BYTE 0x41; BYTE 0x5a                      /* pop r10 */
    BYTE 0x5a                                 /* pop rdx */
    BYTE 0x41; BYTE 0x58                      /* pop r8 */
    BYTE 0x4c; BYTE 0x89; BYTE 0x00          /* mov [rax],r8 */
    BYTE 0x48; BYTE 0x89; BYTE 0x50; BYTE 8  /* mov [rax+8],rdx */
    BYTE 0x4c; BYTE 0x89; BYTE 0x50; BYTE 16 /* mov [rax+16],r10 */
    BYTE 0x48; BYTE 0x83; BYTE 0xc0; BYTE 1  /* tag view */
    jmp gen_store
