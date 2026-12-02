/* R298: prove a positive constant signed-i32 induction stride.
 * Input RAX=raw constant, existing trip=max(bound-entry,0), final=bound
 * (or entry for zero trips). Return EAX=1 only if the final increment
 * stays in signed-i32 range. Wrapped or nonpositive induction falls back
 * to the original loop. No speculative runtime execution is introduced.
 */
.section .text
c298_prove_stride:
    mov r8,rax
    test r8,r8
    jz 4f
    cmp r8,2147483647
    ja 4f
    mov rax,[rip+c297_trip]
    test rax,rax
    jz 3f
    movsxd r9,dword ptr [rip+c297_final_i]
    sub r9,rax /* exact signed entry = bound - positive difference */
    lea rax,[rax+r8-1]
    xor edx,edx
    div r8 /* ceil((bound-entry)/stride), numerator < 2^33 */
    mov rcx,rax
    imul rcx,r8
    add r9,rcx
    cmp r9,2147483647
    jg 4f /* original loop can wrap: do not summarize it */
    mov [rip+c297_trip],rax
    mov r9d,r9d
    mov [rip+c297_final_i],r9
3:  mov eax,1
    ret
4:  xor eax,eax
    ret
