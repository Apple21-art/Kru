# R280 — Verified SSA32 PHI predecessor-edge export and native scheduling

**Status:** experimental native Machine-lowering bridge; it does **not** yet rewrite a compiled function's Machine IR or emitted ELF. The production `build`, existing `ssa-pair-native`, and `ssa-dce-native` paths are unchanged.

## Native commands

```sh
./.kru-current/kru ssa-edge-native source.kru output.elf > edges.ksed
./.kru-current/kru-phi-edge-lower 0 < edges.ksed > edge-0.kpmv
```

`ssa-edge-native` compiles the same ELF as `ssa-pair-native`, requiring the existing typed IR32 and SSA pair-return proof. **Only after ELF publication succeeds**, it prints a bounded binary SSA edge manifest to stdout. A failed parse/proof/ELF-publication produces no manifest. A failed stdout write can still leave an already-published ELF; the two outputs do not form one atomic transaction.

The native `kru-phi-edge-lower` accepts one argument: the zero-based **record index** (decimal, 0–4095) in that manifest. It selects every copy on the same `(function, predecessor, successor, critical-split ID)` edge, validates the entire packet, and uses the same assembly-native indexed parallel-copy scheduler as R279. The resulting `KPMV279!` is ordered, with any necessary GPR/XMM cycle-breaking scratch moves. The canonical standalone `kru-phi-copies` remains byte-identical to R279.

`kru-phi-edge-lower` and `kru-phi-copies` are **native syscall-only x86-64 executables**. Python is used only by offline tests, not by the compiler or lowering tools. SIMD instructions used in the helper require only baseline x86-64 SSE2, not AVX/AVX-512.

## `KSED280!` manifest contract

- Header (16 bytes): ASCII magic `KSED280!` (8 bytes), little-endian `u32 version = 1`, `u32 count`.
- Each 28-byte record contains, in order: `u32 function_index`, `u32 predecessor_record_ordinal`, `u32 successor_record_ordinal`, `u32 critical_split_id`, `u32 destination_SSA_identity`, `u32 source_SSA_identity`, `u32 register_bank`.
- Bank 1 is a GPR-compatible scalar, bank 2 is a scalar f64 (XMM). Each SSA identity is **32-bit**, never narrowed to a 16-bit source ID.
- Split ID 0 means no critical edge. Nonzero means a conditional two-successor predecessor enters a multi-predecessor join; it is a unique per-function virtual edge label formed from `successor_local_ordinal*16 + incoming_edge_index + 1`.
- Source and destination are distinct SSA identities; zero and inconsistent tags are rejected. The manifest is not a physical register map. A selected edge's PHIs are simultaneous; its scheduled moves retain that meaning.
- DAG PHIs have every incoming edge checked independently by R275, so all verified DAG PHI edges are exported even when dead. Cyclic R276 PHIs are exported only if live and their inputs have passed the demand-driven backedge/type verification.
- Record count is capped at **4,096 for the entire invocation**, each join is capped at 16 incoming edges, and the inherited analysis budget remains in force. Overflow fails the compile closed. At most 8,192 sequential R279 scheduler moves may be emitted per selected edge.

A *critical split ID is a request to the future Machine CFG lowerer*, **not** a physical edge block inserted into the generated executable yet. An SSA ID can be treated as a unique virtual spill location for validating parallel copies; no actual frame layout, physical-register mapping or interference proof is implemented by R280. Real PHI copy insertion, critical-edge rewriting, physical register allocation with spilling, call-clobber handling and direct SSA-to-Machine code emission remain open.

## Correctness and preserved behavior

- Native PHI edge schedules are compared with the independent R279 scheduler, simulated against simultaneous-copy semantics, and differential-checked against unchanged `wide-native` ELF output.
- Tests cover acyclic and cyclic CFGs, nested loops, paired calls, one-arm critical edges, self/cycle copy handling, 4,096 32-bit identity copies, invalid packet rejection, reproducible manifests and no partial stdout for failed ELF publication.
- Retained historical native compiler regressions and publisher rollback/locking checks continue to pass. Clean extraction/rebuild and SHA-256/symlink consistency are separately audited.
- **Known baseline defect, not fixed:** an `f64` variable reassigned within a conditional branch can produce an incorrect value in `wide-native` and `ssa-edge-native`. A fixture returns 7 instead of its expected 8. These equal outputs do not establish semantic correctness; the defect blocks general FP parity/legacy retirement.

R280 is a real producer-to-scheduler integration, but **Kru v1 is not finished** and the legacy retirement gate remains blocked.
