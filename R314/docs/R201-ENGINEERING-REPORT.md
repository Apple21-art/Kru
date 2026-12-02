# Kru R201 — whole-function immutable facts and native i64/f64 conversions

12 November 2026 · Linux x86-64 experimental working kit, directly based on R200.

## Release scope

This release is a *combined* frontend, verified-Machine-IR, optimization,
code-generation, and test update. It does **not** complete the whole Kru
language, unified HIR/SSA, ABI, runtime ownership, DWARF, cross-architecture
backends, or CPU multiversioning.

### A. Whole-function immutable-value propagation

New `compiler/machine/wide201_global_facts.S` counts definitions for **all
16-bit virtual IDs** per function and excludes formal arguments and values
with multiple definitions. The existing independent R179 definite-assignment
verifier has already established that every reachable use is defined along
*every* CFG predecessor path. Therefore an ID with exactly one definition must
have that definition on every reachable path to a use. The new pass uses this
property to propagate exact integral constants across branch joins, loop
backedges, and function-local control-flow barriers.

The analysis computes conservative values on a bounded 16-sweep fixed point.
It only evaluates integer operations accepted by the preexisting exact native
constant evaluator. Its checked-operation evaluator declines to fold a divide
by zero, signed divide overflow, or invalid shift. On uncertain values or
budget exhaustion it simply leaves code unoptimized. Unknown effects, calls,
loads/stores, buffer operations, and all floating-point operations are not
folded or removed by this new pass. Dataflow joins and mutable definitions
cannot invent constant facts. Known conditions on verified `BRZ` records are
rewritten to unconditional CFG edges; the existing jump-threading, local
optimizer, and dead-code pruning then run again. It does **not** create PHI
nodes or arbitrary SSA versions.

The key proof obligation is *unique definition + verified must-definition*,
not just textual register assignment order. This matters for loops and joins.

### B. Native typed SSE2 conversions

New `compiler/machine/wide201_float_conversions.S` provides:

| Opcode | Source spelling | Input / result | Semantics |
|---|---|---|---|
| 76 | `float64i64(x)` | `i64` → `f64` | Signed 64-bit integer to binary64 using SSE2 `CVTSI2SD`, honoring MXCSR rounding mode |
| 77 | `trunci64(x)` | `f64` → `i64` | Truncate toward zero with SSE2 `CVTTSD2SI`; reject NaN, infinities and out-of-range with status 101 |

The second conversion discriminates a legitimate `INT64_MIN` result from the
same SSE2 sentinel returned for invalid conversions by comparing the original
binary64 operand with *exactly* -2^63 and checking the unordered flag. This
keeps the compiler's existing trap status and avoids silently accepting invalid
float-to-integer values.

Both instructions are recognized and checked in the native source parser,
Machine opcode-structure validator, tag checker, must-definition verifier,
dependency scanner, and emitter. The machine record layout is unchanged.
The internal Kru ABI still carries f64 bits in a GPR; this is **not** the
external System V C floating-point ABI. MXCSR exceptions are inherited;
custom unmasked floating-point exception environments are not qualified.
The frontend still does not parse general decimal binary64 literals.

### C. Independent tests and integration

Reproduce from a fresh extraction:

```sh
sh tools/development/rebuild_r201_native.sh
sh tests/r201/global_immutable_differential.sh
sh tests/r201/native_float_conversion.sh
sh tests/r201/raw_float_gate.sh
./kru --version
./kru bootstrap
```

The release contains an unmodified R200 reference executable under
`tests/r201/r200-wide-reference` for differential tests. Direct new-suite
results: **194** immutable/CFG differential checks, **35** conversion tests
(including NaN, infinities, signed boundary, and roundtrips), **6** raw
Machine verifier/rejection tests = **235 newly added checks**. A full native
R201 rebuild also passed inherited R200 (532), R199, R198, R197, R196,
R195, R194, R193 (including sparse 5 GiB mapping), R192, R191, R190,
R189, R182, R184, R185, baseline x86-64 ISA scans, and native bootstrap.

A reproducible branch/constant fixture in
`tests/r201/fixture_global_constants.kru` produced **671-byte R200** versus
**547-byte R201** executables, both writing `A` and exiting 93: an 18.5%
code-size reduction in *this specific fixture*. This is **not** an average
runtime improvement or universal 18.5% size reduction. The native wide
compiler itself grew from **49,872** to **53,968** bytes, so this release
increases compiler footprint to implement the added capabilities.

The source-format compiler remains freestanding assembly/ELF, with no C,
Python, or LLVM dependency in its production compile path. GNU `as`/`ld`,
Perl and system utilities are development/release tooling only.

## Remaining full-language blockers

- Unified **full-language** typed HIR/SSA and real PHI/block parameters; this
  pass analyzes immutable virtual IDs only and does not make all source values
  SSA.
- General global register allocation including arbitrary spilling, fixed
  constraints, coalescing, splitting, and across-call strategy.
- General pointers, aggregates and arrays, external ABI classification,
  linker/FFI coverage, thread-safe ownership and safe reclamation.
- Complete IEEE/fenv conversions and all numeric classes, vectorization,
  alias/effect analysis, and interprocedural optimization.
- DWARF line/symbol information, debugger integration, reproducible multi-OS
  builds, automated CPU-feature multiversioning and ARM targets.
- QEMU CPU-generation execution coverage and multi-platform certification:
  QEMU was not available in this environment.

Those are substantial, independently testable engineering projects, not
features included by implication in R201. Integrity hashes in the archive
are unsigned checksums, not an authorship signature.
