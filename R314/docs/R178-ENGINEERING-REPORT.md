# Kru R178 — First executable wide-register Machine bridge

**Date:** 12 November 2026  
**Status:** verified versioned experimental Machine representation with native
ELF output; existing production compiler unchanged

## Motivation and implementation

R177 independently checked actual x86-64 physical spill, register and call
transfers. The remaining source compiler stores a register identity in one byte
in several incompatible places: frontend/HIR, typed SSA witnesses and Machine
IR. Increasing `254` in only one place would silently break the protocol.

R178 introduces **`KRMAC178`/`KRMTYP78`**, a separate, typed wide Machine
record format with 16-bit virtual identifiers, and a bounded translator that
lowers it through the existing first-party `KRMAC161` native backend. This is
the first executable component of a future wider register representation.
It is not simply another verifier: the translator rewrites wide registers into
legal narrow Machine records and can produce a real runnable x86-64 ELF.

Implemented in `tools/development/wide_machine178.py`:

- strict 12-byte versioned records, explicit per-function type arrays, exact
  witness and directory lengths, and no ignored reserved payload bytes;
- definite assignment across CFG joins and backedges, backward fixed-point
  liveness, type-partitioned interference coloring, and conflict rechecking;
- preservation of entry SysV scalar parameter placement and a reserved
  canonical argument-staging interval for scalar calls through 16 arguments;
- independent R176 Machine validation after translation and native
  `./kru machine-build` validation/emission on the ELF path;
- error-specific failures with no partial narrow publication; an opt-in JSON
  diagnostic summary of wide IDs, actual live pressure, reuse and records.

The coloring algorithm works with mutable register identities, not only
single-definition SSA. It uses bitset conflict edges instead of an O(n²)
Python set-pair loop. The strategy is deliberately conservative: failure to
color within the old bank is a clear error, never silent ID truncation.

## New numerical results (sandbox CPU, not user's Ryzen)

Evidence is archived in `docs/evidence/r178/`.

| Gate | Observed |
|---|---:|
| Separate wide Machine execution fixtures | **105** |
| Independently expected/narrow-oracle and real native comparisons | **210** |
| Most distinct wide register identities within one function | **480** |
| Maximum representable typed witness index actually exercised | **4,000** |
| Peak simultaneously live values accepted | **254** (additional boundary test) |
| Peak 255 simultaneously live values | **rejected with explicit capacity diagnostic** |
| Scalar call arity | **16 arguments**, native execution checked |
| Deliberately invalid structural/semantic inputs caught by the main test | **7/7** |
| Additional wire/CLI rejection cases | **5/5** |
| Seeded mutation cases | **800** (679 rejected, 121 revalidated) |
| `--build` directly emits runnable ELF | passed |
| Deterministic narrow output for identical input | passed |
| Invalid packet preserves existing output | passed |

A 480-identity fixture uses **one narrow color** because the values' live
ranges do not overlap. Its encoded wide stream is **6,613 bytes** and the
canonical translated narrow Machine stream is **4,162 bytes**. This is a wire
and intermediate representation size comparison, **not** the executable size
or a general source-code compression ratio.

The translator on that same case took a warm-process Python median of
**4.061 ms across 25 conversions** in one sandbox measurement; min/max were
3.987/5.390 ms. It excludes Python startup and native Machine ELF emission.
This is **not** a Kru production build-speed result. No R177 production
compiler or native image changed, so this work adds no time or bytes to
ordinary `build`/`fast-build`.

All numerical and ABI execution fixtures were checked by the independently
implemented R176 Machine semantics and by actual Linux process exit codes.
Selected 220-live, 16-argument, and branch cases also passed the independent
R177 physical-code checker. The 64-bit fixture uses the existing explicit
scalar tag and native comparator rules.

## Inherited gates

On the R178 working tree:

- R176 Machine oracle suite: passed.
- R177 physical transfer suite: **267** real Machine programs verified.
- R175 optimizer/replay: **2,560** checks passed.
- R174 optimizer: **965** checks passed.
- R173 source range-loop suite: passed.
- R161 native backend-capacity suite: **28/28** passed using released stages.
- Native bootstrap and all five independently assembled compiler-stage
  identity checks: passed, matching unchanged pinned binaries.

The full historical test inventory is **not** claimed to have run.

## Deployment boundary: important

This release is not yet first-party wide-ID source compilation. The versioned
bridge currently runs as an **optional Python development tool**. The
production `./kru` executable, fused compiler and native stages remain
byte-identical to R177, and still accept the old byte-sized source HIR/SSA.
Therefore a `.kru` source function requiring more than the previous virtual
register capacity can still fail. No claim is made that `kru build` now has
4,096 source virtual registers or an unlimited optimizer.

The bridge supports **at most 4,096 type-table slots** per function and
**511 Machine records per function**. Register IDs are 16-bit in the wire,
but only those in range 0..4095 can appear in this v1 implementation. Scalar
INTEGER returns, supported integer instructions and canonical MOV-staged
scalar calls work. Pair returns, aggregates, pointers, memory SSA, full f64,
SSE, debugging symbols and all unsupported opcodes reject. The Machine
emitter's capacity still bounds simultaneous live values and code generation.

Greedy coloring is not a minimal-color proof: a rejected, high-pressure
register graph may be colorable with a stronger allocator. The translator
conservatively reserves outgoing argument slots throughout a function. Dead
code is rejected instead of being incorrectly translated with missing facts.

## Next build-worthy steps

1. Migrate the frontend's typed HIR wire to a versioned 16-bit value identity
   with instruction-local type/provenance records, while retaining the existing
   entry and ABI semantics. Add a native no-Python wide-to-narrow bridge for
   simple cases and a cap-aware fallback for genuinely high pressure.
2. Widen true Machine physical allocation inputs, not merely virtual IDs,
   and run R176/R177 transfer checking on joins, moves, two-register returns,
   spills, 16-argument calls and active traps.
3. Add memory objects, typed address loads/stores, alias/effect metadata and
   a real source-to-runtime call/IO mechanism. Only then introduce global
   memory optimizations and aggregate ABI legalization.
4. Keep source cold/warm latency, compiler file bytes, executable size, peak
   RSS, code speed and optional module bytes **separately measured** on matched
   single-core benchmarks. Require reproducible correctness before optimizing.

Full wire specification: `compiler/machine/WIDE178.md`.
