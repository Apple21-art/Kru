# Kru R235 — bounded native optimizer profitability

R235 builds directly on R234 without changing the Machine wire protocol,
source syntax, runtime ABI, CPU baseline, or the typed/effect SSA verifier.

## Static bound policy

An SSE2 fill/sum/copy prefix has an entry guard that rejects negative starts
and executes only when at least 32 elements remain. R235 identifies a *unique*
Machine `CONST i32` definition of the loop's scalar bound in the range 0..31.
The `bound` must not be an ABI formal or have another defining record anywhere
in its function. In that case the prefix is provably unreachable and the
original scalar loop is emitted directly. This is a safe no-optimization
choice, not speculative elimination of runtime effects. Dynamic, reassigned,
PHI/CFG-joined, 32-and-larger and unrecognized bounds preserve the R234 path.

For fewer than eight Machine backedges, the proof scans the current function
only for candidate bounds. For eight or more backedges, the compiler lazily builds a
single 65536-entry, tri-state index once, so each candidate can query its
bound in constant time. The table is 64 KiB zero-initialized virtual storage.
The index is initialized only after an otherwise proven SIMD candidate
appears. It resides in native `.bss` and is not a runtime dependency of
generated programs. The entry is scoped to the current function, cleared between large
functions, and protected by the existing native record-count/type checks.

## Spill-frame-informed unrolling

R235 retains R234's 256-byte per-clone bound, 32 accepted clone cap and
per-function actual emitted-byte accounting. Its default total clone budget
now depends conservatively on the already committed native spill frame:

| Spill frame slots (allocated after GPR assignment) | Clone byte budget |
|---|---:|
| 0–15 | 3072 |
| 16–63 | 1536 |
| 64+ | 768 |

These are heuristics, not calibrated CPU costs, nor a per-loop interference
model. Failed candidates still advance to later independent loops without
rewriting the original latch; `--aggressive-loops` bypasses these new scalar
budgets, retaining the R233 clone policy. Existing `--scalar-loops`,
`--no-vector`, and `--no-unroll` remain available. SSE2 always uses the
baseline x86-64 ISA. No AVX/AVX2 or vendor-specific instruction was added.

## Limitations

This is not a full SSA-driven auto-vectorizer, profile-guided optimizer,
complete register allocator for all types, complete FFI ABI, language-wide
ownership proof, or QEMU cross-generation qualification. See the engineering
report for verification scope and unfinished work.
