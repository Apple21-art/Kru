# R301 — physical loop layout

`wide301_layout.S` computes an entry-preserving permutation of source block
IDs after allocation and summary selection. A bounded candidate has a forward
nonzero successor at header+1, a later zero/exit successor, and an unconditional
latch immediately before that exit pointing back to the header. Entry block
zero and already-summarized headers are excluded. Selected disjoint intervals
are rotated to `body ... latch, header`; unselected blocks retain source order.
Nested intervals are not simultaneously rotated by the same selection step.

This is physical placement only. No SSA, PHI, live interval, loop plan or
semantic edge is rewritten. Preheader edges still reach the header first;
zero trips retain header effects and traps. Multiple-entry/irreducible source
graphs remain semantically valid because all actual edges and copies remain.
The selection policy does not prove natural loops or universal profitability.

To limit extra branch-predictor work, body predicates may use ordinary values
defined outside the selected source interval, or values in the dependency
closure of the header guard. A new PHI or local effect dependency declines
rotation. The closure walk has bounded bitsets, an explicit checked worklist,
and seen bits for ordinary SSA nodes. PHIs are leaves, not recursive backedges.
Summarized and skipped blocks are excluded from this predicate policy. It is a
heuristic about data dependencies, not a semantic-invariance proof for arbitrary
irreducible CFGs. No fixed alignment padding or new ISA is introduced.

All next-block tests use the actual order, ignoring unreachable/summary-skipped
blocks. An empty-copy nonzero edge can branch directly when the zero edge is
physically next. Its condition is inverted (including signed/unsigned fused
flags, Boolean inversion chains, or materialized TEST/JNE), then zero-edge
copies still run before fallthrough. Other cases retain the existing branch
and edge-copy machinery. Global branch fixups use actual block offsets; local
copy-block jumps and matrix RIP-relative tables retain their existing handling.

KSSA294, KREG295 v3 and KLOP297 transport are unchanged. The new tests require
exact frozen-R300 packet equality as well as full-width execution and independent
allocation/loop proofs. A compile-time-only C301_TEST_LAYOUT_REPORT hook reports
the actual permutation in a development backend. Its generated ELF must equal
the production backend's ELF. The hook is absent from production compilation.

The changed profile remains one zero-argument i32/u32/i64/u64 function, at most
1,024 ordinary records and 256 variables/blocks. Calls, ownership/aggregate ABI,
FP/debug and arbitrary full-language lowering remain outside this route.
The mature compiler and unified fallback provenance remain required.

Tests cover full values, signedness, zero/one/many trips, header GETC/PUTC and
traps, backward exits, nested source, multiple-entry cycles, copy-bearing edges,
actual guarded selection/refusal, the ordinary-record cap, all output modes,
and direct backend/output execution under five QEMU CPU models. Finite tests
and audit proposals are not a proof of arbitrary ELF or the entire compiler.
