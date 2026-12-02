/* R92 independent native checker for KRUGR092 handles.
 * Input = complete graph v2 followed by (value_id:u32,generation:u32,
 * snapshot_fingerprint:u64). Output is ONE byte: 1 valid / 0 stale.
 * Malformed graphs fail closed without output. No runtime dependencies.
 * Validation enforces exact size, capacities, unique definitions,
 * generation consistency, edge referential integrity/use counts, and a
 * non-duplicated checked replacement journal.
 * A graph's hash authenticates its *identity*, not its source or origin.
 */
.text
st_check_handle:
 cmp dword ptr [rip+input_size],80
 jb fail
 lea r15,[rip+input]
 movabs rax,0x323930524755524b
 cmp qword ptr [r15],rax
 jne fail
 cmp dword ptr [r15+8],2
 jne fail
 mov r12d,dword ptr [r15+12]     /* definitions */
 mov r13d,dword ptr [r15+16]     /* use edges */
 mov r14d,dword ptr [r15+36]     /* journal entries */
 test r12d,r12d
 jz fail
 cmp r12d,4096
 ja fail
 cmp r13d,81920
 ja fail
 cmp r14d,4096
 ja fail
 cmp dword ptr [r15+40],1
 jne fail
 cmp dword ptr [r15+52],1
 jne fail
 cmp qword ptr [r15+56],0
 jne fail
 mov eax,1
 test r14d,r14d
 jz .Lr92_generation
 inc eax
.Lr92_generation:
 cmp dword ptr [r15+44],eax
 jne fail
 /* Validate lengths with 64-bit arithmetic even on corrupt unsigned headers. */
 mov eax,r12d
 add rax,r13
 imul rax,12
 add rax,64
 cmp eax,dword ptr [r15+48]
 jne fail
 mov rcx,r14
 shl rcx,4
 add rax,rcx
 cmp eax,dword ptr [r15+32]
 jne fail
 add rax,16
 cmp eax,dword ptr [rip+input_size]
 jne fail
 /* Clear per-value seen table and independent use counters. */
 lea rdi,[rip+sg_valid]
 xor eax,eax
 mov ecx,4096
 rep stosb
 lea rdi,[rip+sg_counts]
 xor eax,eax
 mov ecx,4096
 rep stosd
 /* Verify every definition is unique, indexed, generation-checked. */
 lea rbx,[r15+64]
 xor r9d,r9d
.Lr92_def:
 cmp r9d,r12d
 jae .Lr92_edges
 mov eax,dword ptr [rbx]
 test eax,eax
 jz fail
 cmp eax,4096
 jae fail
 lea rdx,[rip+sg_valid]
 cmp byte ptr [rdx+rax],0
 jne fail
 mov byte ptr [rdx+rax],1
 mov ecx,dword ptr [r15+44]
 cmp dword ptr [rbx+4],ecx
 jne fail
 cmp dword ptr [rbx+8],r13d
 ja fail
 add rbx,12
 inc r9d
 jmp .Lr92_def
.Lr92_edges:
 xor r9d,r9d
.Lr92_edge:
 cmp r9d,r13d
 jae .Lr92_journal
 /* Every edge must resolve to a currently live value. */
 mov eax,dword ptr [rbx+4]
 test eax,eax
 jz fail
 cmp eax,4096
 jae fail
 lea rdx,[rip+sg_valid]
 cmp byte ptr [rdx+rax],1
 jne fail
 lea rdx,[rip+sg_counts]
 inc dword ptr [rdx+rax*4]
 add rbx,12
 inc r9d
 jmp .Lr92_edge
.Lr92_journal:
 xor r9d,r9d
.Lr92_journal_loop:
 cmp r9d,r14d
 jae .Lr92_recheck_counts
 mov eax,dword ptr [rbx]
 test eax,eax
 jz fail
 cmp eax,4096
 jae fail
 lea rdx,[rip+sg_valid]
 cmp byte ptr [rdx+rax],0
 jne fail /* replaced value is a tombstone (also disallows duplicate) */
 mov byte ptr [rdx+rax],2
 mov eax,dword ptr [rbx+4]
 test eax,eax
 jz fail
 cmp eax,4096
 jae fail
 cmp byte ptr [rdx+rax],1
 jne fail
 cmp dword ptr [rbx+8],1
 jne fail
 cmp dword ptr [rbx+12],2
 jne fail
 add rbx,16
 inc r9d
 jmp .Lr92_journal_loop
.Lr92_recheck_counts:
 lea rbx,[r15+64]
 xor r9d,r9d
.Lr92_recheck_loop:
 cmp r9d,r12d
 jae .Lr92_check_query
 mov eax,dword ptr [rbx]
 lea rdx,[rip+sg_counts]
 mov ecx,dword ptr [rdx+rax*4]
 cmp dword ptr [rbx+8],ecx
 jne fail
 add rbx,12
 inc r9d
 jmp .Lr92_recheck_loop
.Lr92_check_query:
 mov eax,dword ptr [r15+32]
 lea rbx,[r15+rax]
 /* Never return valid for a different generation or SSA fingerprint. */
 mov eax,dword ptr [rbx]
 mov ecx,dword ptr [rbx+4]
 mov rdx,qword ptr [rbx+8]
 mov byte ptr [rip+st_check_result],0
 test eax,eax
 jz .Lr92_checked
 cmp eax,4096
 jae .Lr92_checked
 cmp ecx,dword ptr [r15+44]
 jne .Lr92_checked
 cmp rdx,qword ptr [r15+24]
 jne .Lr92_checked
 lea rdx,[rip+sg_valid]
 cmp byte ptr [rdx+rax],1
 jne .Lr92_checked
 mov byte ptr [rip+st_check_result],1
.Lr92_checked:
 ret
