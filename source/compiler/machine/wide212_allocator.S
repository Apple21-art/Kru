/* R212/R220: native, gain-budgeted (up to 32768 values) priority allocation.
 * Max heap orders by descending use weight. R194's conservative closed
 * intervals remain authoritative. One compact 4-KiB occupancy bitmap per
 * allocated GPR detects interference in time proportional to interval span,
 * without rescanning every assigned virtual value. A streak of 96 failed
 * promotions ends allocation early to avoid wasting compile time when all
 * candidate registers are saturated. All eligible values enter the heap.
 * The original spill policy, ABI, and per-function fallback remain intact.
 */
.section .text
/* EDI = zero-based reg, ESI = first inclusive ordinal, EDX = last.
 * Test returns EAX=1 if the interval overlaps any occupant; otherwise 0.
 * Scanning bytes with REPE SCASB makes the empty fast path inexpensive. */
/* Convert the R194 global record ordinals to a function-local occupancy
 * interval. Entry arguments may start at zero, while instruction mentions
 * are stored as absolute (record index + 1). This matters with many functions.
 * ES(I)=first, EDX=last, RBX=function index; CF set on invalid metadata. */
r212_interval_local:
    cmp esi,edx
    ja .L212_interval_invalid
    lea rcx,[rip+first_rec]
    mov ecx,[rcx+rbx*4]
    test esi,esi
    jz .L212_arg_first
    sub esi,ecx
    jc .L212_interval_invalid
.L212_arg_first:
    sub edx,ecx
    jc .L212_interval_invalid
    cmp edx,32767
    ja .L212_interval_invalid
    clc
    ret
.L212_interval_invalid:
    stc
    ret
/* R220: five 2 KiB physical-register occupancy bitmaps, one bit per
 * instruction position. This is lossless relative to R212's byte map,
 * including intervals that straddle 64-bit words and the 32,767 boundary.
 * Preserve R8/R9 for the seed walker and R10/R11 for the register chooser. */
r212_occupancy_test:
    push r8
    push r9
    mov eax,edi
    shl eax,12                     /* 4096 bytes per physical register */
    lea rdi,[rip+r212_busy]
    add rdi,rax
    mov eax,esi
    shr eax,6                     /* current 64-bit word */
    mov r8,-1
    mov ecx,esi
    and ecx,63
    shl r8,cl                     /* suppress bits before first */
.L220_occ_test_next:
    mov r9,r8
    mov ecx,edx
    shr ecx,6
    cmp eax,ecx
    jne .L220_occ_test_word
    mov r9,-1
    mov ecx,edx
    not ecx
    and ecx,63                    /* 63 - (last % 64) */
    shr r9,cl                     /* suppress bits after last */
    and r9,r8
.L220_occ_test_word:
    test qword ptr [rdi+rax*8],r9
    jne .L220_occ_conflict
    mov ecx,edx
    shr ecx,6
    cmp eax,ecx
    jae .L220_occ_free
    inc eax
    mov r8,-1
    jmp .L220_occ_test_next
.L220_occ_conflict:
    mov eax,1
    jmp .L220_occ_test_done
.L220_occ_free:
    xor eax,eax
.L220_occ_test_done:
    pop r9
    pop r8
    ret
r212_occupancy_mark:
    push r8
    push r9
    mov eax,edi
    shl eax,12
    lea rdi,[rip+r212_busy]
    add rdi,rax
    mov eax,esi
    shr eax,6
    mov r8,-1
    mov ecx,esi
    and ecx,63
    shl r8,cl
.L220_occ_mark_next:
    mov r9,r8
    mov ecx,edx
    shr ecx,6
    cmp eax,ecx
    jne .L220_occ_mark_word
    mov r9,-1
    mov ecx,edx
    not ecx
    and ecx,63
    shr r9,cl
    and r9,r8
.L220_occ_mark_word:
    or qword ptr [rdi+rax*8],r9
    mov ecx,edx
    shr ecx,6
    cmp eax,ecx
    jae .L220_occ_mark_done
    inc eax
    mov r8,-1
    jmp .L220_occ_mark_next
.L220_occ_mark_done:
    pop r9
    pop r8
    ret
r212_occupancy_init:
    lea rdi,[rip+r212_busy]
    mov ecx,5*4096
    xor eax,eax
    rep stosb
    xor r8d,r8d
.L212_seed:
    cmp r8d,[rip+r196_dense_count]
    jae .L212_seed_done
    lea rsi,[rip+r194_slot_ids]
    movzx edi,word ptr [rsi+r8*2]
    lea rsi,[rip+r196_value_reg]
    movzx edi,byte ptr [rsi+rdi]
    test edi,edi
    jz .L212_seed_next
    dec edi
    lea rsi,[rip+r194_first]
    mov esi,[rsi+r8*4]
    lea rdx,[rip+r194_last]
    mov edx,[rdx+r8*4]
    call r212_interval_local
    jc .L212_seed_next
    call r212_occupancy_mark
.L212_seed_next:
    inc r8d
    jmp .L212_seed
.L212_seed_done:
    ret
/* Heap contains only unpromoted dense values with >=8 weighted uses.
 * O(N) heapify, O(log N) per extraction, no arbitrary 96-candidate gate.
 * Ties are stable toward smaller dense indices. */
r212_heap_build:
    mov dword ptr [rip+r212_heap_count],0
    xor ecx,ecx
.L212_build_scan:
    cmp ecx,[rip+r196_dense_count]
    jae .L212_build_heapify
    lea rsi,[rip+r196_scores]
    cmp dword ptr [rsi+rcx*4],8
    jb .L212_build_next
    mov eax,[rip+r212_heap_count]
    lea rsi,[rip+r212_heap_nodes]
    mov [rsi+rax*4],ecx
    inc dword ptr [rip+r212_heap_count]
.L212_build_next:
    inc ecx
    jmp .L212_build_scan
.L212_build_heapify:
    mov edi,[rip+r212_heap_count]
    shr edi,1
    jz .L212_build_done
.L212_heapify_loop:
    dec edi
    push rdi
    call r212_heap_sift_down
    pop rdi
    test edi,edi
    jne .L212_heapify_loop
.L212_build_done:
    ret
/* EDI=index of a heap node. Caller-saved registers clobbered only.
 * Choose higher score; on a tie prefer the smaller dense ID. */
r212_heap_sift_down:
    lea rsi,[rip+r212_heap_nodes]
    mov r8d,[rsi+rdi*4]             /* saved current node's dense ID */
.L212_down:
    lea ecx,[rdi*2+1]             /* left child */
    cmp ecx,[rip+r212_heap_count]
    jae .L212_down_done
    mov r9d,ecx
    lea edx,[ecx+1]               /* right child */
    cmp edx,[rip+r212_heap_count]
    jae .L212_child_chosen
    mov eax,[rsi+rcx*4]            /* left dense */
    mov r10d,[rsi+rdx*4]           /* right dense */
    lea r11,[rip+r196_scores]
    mov eax,[r11+rax*4]
    cmp eax,[r11+r10*4]
    ja .L212_child_chosen
    jb .L212_choose_right
    cmp dword ptr [rsi+rcx*4],r10d
    jb .L212_child_chosen
.L212_choose_right:
    mov r9d,edx
.L212_child_chosen:
    mov r10d,[rsi+r9*4]
    lea r11,[rip+r196_scores]
    mov eax,[r11+r10*4]
    cmp eax,[r11+r8*4]
    jb .L212_down_done
    ja .L212_down_move
    cmp r10d,r8d
    jae .L212_down_done
.L212_down_move:
    mov [rsi+rdi*4],r10d
    mov edi,r9d
    jmp .L212_down
.L212_down_done:
    mov [rsi+rdi*4],r8d
    ret
/* Pop best scored value; EAX=-1 when drained. Preserve R10/R11 (used by
 * the register-selection loop); the sift helper may clobber them. */
r212_heap_pop:
    cmp dword ptr [rip+r212_heap_count],0
    je .L212_pop_empty
    lea rsi,[rip+r212_heap_nodes]
    mov eax,[rsi]
    dec dword ptr [rip+r212_heap_count]
    jz .L212_pop_done
    push rax
    push r10
    push r11
    mov ecx,[rip+r212_heap_count]
    mov edx,[rsi+rcx*4]
    mov [rsi],edx
    xor edi,edi
    call r212_heap_sift_down
    pop r11
    pop r10
    pop rax
.L212_pop_done:
    ret
.L212_pop_empty:
    mov eax,-1
    ret
