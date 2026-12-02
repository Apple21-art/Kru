/* R241: SSA arena resident-commit accounting. Unlike a virtual reservation,
 * these are bytes explicitly made writable on demand. Linux may still page
 * them out; this is NOT a measured process RSS figure. */
.section .text
r241_report_ssa:
 cmp dword ptr [rip+r240_report_flag],0
 je .L241_report_done
 cmp qword ptr [rip+r223_memo_ptr],0
 je .L241_report_done
 lea rsi,[rip+r241_report_head]
 mov edx,r241_report_head_end-r241_report_head
 call ws_diag_write192
 mov eax,[rip+r223_node_count]
 call ws_diag_decimal192
 lea rsi,[rip+r241_report_edges]
 mov edx,r241_report_edges_end-r241_report_edges
 call ws_diag_write192
 mov eax,[rip+r223_edge_count]
 call ws_diag_decimal192
 lea rsi,[rip+r241_report_nodes_bytes]
 mov edx,r241_report_nodes_bytes_end-r241_report_nodes_bytes
 call ws_diag_write192
 mov eax,dword ptr [rip+r241_node_committed]
 call ws_diag_decimal192
 lea rsi,[rip+r241_report_edges_bytes]
 mov edx,r241_report_edges_bytes_end-r241_report_edges_bytes
 call ws_diag_write192
 mov eax,dword ptr [rip+r241_edge_committed]
 call ws_diag_decimal192
 lea rsi,[rip+r241_report_budget]
 mov edx,r241_report_budget_end-r241_report_budget
 call ws_diag_write192
 mov eax,R241_SSA_BUDGET_BYTES
 call ws_diag_decimal192
 lea rsi,[rip+r240_line_end]
 mov edx,r240_line_end_end-r240_line_end
 call ws_diag_write192
.L241_report_done:
 ret
.section .rodata
r241_report_head: .ascii "kru ssa arena: nodes="
r241_report_head_end:
r241_report_edges: .ascii " edges="
r241_report_edges_end:
r241_report_nodes_bytes: .ascii " committed-node-bytes="
r241_report_nodes_bytes_end:
r241_report_edges_bytes: .ascii " committed-edge-bytes="
r241_report_edges_bytes_end:
r241_report_budget: .ascii " budget-bytes="
r241_report_budget_end:
