# R279 — Bounded native PHI edge parallel-copy scheduler

**Scope:** a new *standalone* x86-64 assembly component for future Machine IR
lowering. The production `build`, `ssa-pair-native`, and `ssa-dce-native`
paths remain unchanged, and the backend machine image is byte-identical to
R278. This component is not yet called from the compiler's SSA graph.

## Invocation

```
./.kru-current/kru-phi-copies <copies.kphi279 >ordered.kpmv279
```

Input and output are little-endian binary formats. Both have 16-byte headers:

| Offset | Size | Input | Output |
|--|--:|--|--|
| 0 | 8 | `KPHI279!` | `KPMV279!` |
| 8 | 4 | Version = 1 | Version = 1 |
| 12 | 4 | Parallel copy count | Sequential instruction count |

Each 12-byte record contains `u32 destination`, `u32 source`, `u32 bank`.
`bank=1` selects GPR storage, `bank=2` XMM storage. These are **storage
location IDs**, not SSA identities or compiler source-level register IDs.
Storage location IDs remain 32-bit and are never narrowed to 16 bits.

The copy semantics are simultaneous: every destination must receive its
source's value from the state *before* this edge's copies execute. The
scheduler outputs a deterministic ordered sequence preserving that meaning.
Self-copies are omitted. Multiple copies may read one source, but destination
locations must be unique; any reference to the same location must use the
same bank. Duplicate destinations, cross-bank aliases, invalid banks, bad
packet lengths and unsupported versions are rejected before producing output.

For a cycle, the scheduler emits a scratch save followed by the minimal
required dependency-breaking moves. Scratch location `0xfffffffe` is reserved
for GPR and `0xfffffffd` for XMM. Neither scratch ID may appear in input.
Both are conceptual locations: the next compiler integration must reserve
actual hardware registers or spill slots before emitting machine instructions.

## Bounded architecture

- Maximum of 4,096 input copy records; at most 8,192 emitted records.
- A single, statically allocated, approximately 325 KiB BSS workspace; no
  allocation, interpreter, C, Python, or libc in the production component.
- Two 8,192-entry fixed-size, open-addressed destination/source class maps.
- A reverse-use adjacency list and a ready queue avoid repeated full scans;
  normal scheduling has expected linear complexity in the input count.
- The no-ready case breaks a copy cycle with one typed temporary. An
  unconsumed temporary cannot be overwritten by another cycle.
- Linux syscalls read input and write output; EINTR is retried.
- Format failure exits 64 with empty stdout; I/O failure exits 74.
- No output is written until the packet and copy schedule have passed checks.

All code is position-independent, statically linked against no runtime
libraries, and has a non-executable stack. Offline Python is used **only for
independent testing**, not for the compiler or scheduler executable.

## Current integration gap

The R276 SSA32 verifier's PHIs are proof identities and the R278 optimizer
passes only a conservative elision mask to IR32 emission. R279 does **not**
extract actual predecessor-specific physical storage assignments from PHIs.
Before the scheduler can be used in production, Kru must implement:

1. SSA value -> Machine virtual register / spill-slot mapping.
2. Per-predecessor PHI edge move extraction, with critical-edge splitting.
3. A stable Machine instruction contract for bank-aware copies and scratch.
4. Register allocation/spilling that cannot alias reserved scratch locations.
5. Differential native codegen/ABI and debug-location regression testing.

This is a concrete native foundation for PHI elimination, **not direct
SSA-to-Machine emission, physical register allocation, or Kru v1**.
