# Kru R212 — Native Priority Register Allocation Engineering Report

**Date:** 2026-11-13  
**Base:** Verified complete R211 working archive  
**Status:** Native implementation, full inherited test chain, bootstrap and new differential checks passed. **Not** a finished Kru 1.0 compiler.

## Problem found in R211

The native wide Machine backend performed physically constrained, value-level
register reuse, but its R196 selection had two bottlenecks:

1. It examined at most **96** additional candidate values per function,
   no matter how large the verified function became after R210 raised its
   capacity to 16,383 Machine records and 16,384 tracked values.
2. Each winner selection rescanned the entire dense value score array, and
   each interference check rescanned every assigned virtual value. This is
   redundant, especially after R211 replaced the verifier's full-graph
   repeated scans with worklists.

Increasing the old 96 limit alone would raise worst-case compile time
quadratically without solving either search problem.

## Implemented native architecture

The production assembly compiler now uses:

- A bounded max heap of **up to 16,384** dense candidates, populated with
  unpromoted values whose measured use weight meets the existing threshold.
  Bottom-up construction takes O(N); each removal takes O(log N). Ties favor
  lower dense value IDs for determinism.
- Five independent occupancy maps covering the supported physical GPR bank
  (RBX, R14, R15 and conditionally R10, R11). Each interval test checks its
  actual occupied record positions without scanning all other dense values.
- A seed pass that accounts for all R195-preserved color assignments, so the
  new selection cannot overwrite an already-reserved live register.
- Function-local interval normalization. R194 stores global record ordinals,
  but each register occupancy map is indexed by a function-local ordinal.
  Parameters with entry-ordinal zero and functions after long earlier
  functions are handled separately. Invalid intervals fail to ordinary
  frame allocation rather than being indexed out of bounds.
- A **gain-aware saturation budget**: after 96 consecutive *unsuccessful*
  candidates, stop the search. A successful promotion resets the counter.
  This removes the artificial 96-*total*-candidate gate but prevents a large
  low-return search tail when every register is already live.

Existing R194 conservative backward-edge lifetime closure, optional R199
leaf-only caller-saved selection, SysV call preservation, R206 DWARF debug
homes, tail calls, and stack spills are preserved. This is a bounded heuristic
allocator, **not** unrestricted graph coloring, interval splitting, XMM
register allocation or a verified all-language SSA pipeline.

No compiler plugins, Python runtime, C compiler, LLVM, libc, garbage collector,
linker invocation, or dynamic linker are used for production `kru-wide180`
compilation. Developers use assembler/linker, shell, awk and optional Python
only for rebuilding and verifying the kit.

## Verification evidence

| Test suite | Result |
|---|---|
| New `tests/r212/native_priority_allocator.sh` | 38 standalone / **87** with pristine R211 reference |
| New `tests/r212/native_highpressure_differential.sh` | 128 standalone / **320** with pristine R211 reference |
| R211 deterministic branch/loop stress | 256 checks |
| R211 native adaptive verifier + R210 scaling | 42 + 42 checks |
| R209 tail-call ABI, 1-million-deep recursion | 96 checks |
| R208 floating-point, MXCSR and bit semantics | 226 checks |
| Full native R207–R180 regression chain, including large-memory test | Passed |
| Baseline x86-64 instruction scan | Passed |
| Native fixed-point bootstrap | Passed |

The release's focused tests compile optimized/debug and baseline/standard
variants, run their ELF executables, compare exit statuses and stdout to
independently compiled results from pristine R211 (when the reference is
specified), verify a concrete optimized code-size improvement, inspect invalid
source/type rejection, and require a bounds trap to exit with status 101.
Thirty-two additional seeded functions test >96 hot candidate values,
branch joins, inter-function instruction-offset normalization and baseline
mode. Their output must match R211; generated executables are **not** required
to be byte-identical because the allocator intentionally changes register
placement. The inherited native bootstrap remains fixed-point.

## Measured results (one machine, development run)

For a source fixture with 180 independent mutable variables and 12 updates per
variable, followed by a conditional accumulation:

| | Pristine R211 | New R212 |
|---|---:|---:|
| Optimized ELF bytes | 144,435 | 142,055 |
| Baseline-mode ELF bytes | 144,435 | 142,055 |
| Debug ELF bytes | 309,472 | 309,472 |
| Program exit code | 188 | 188 |

The size reduction for this fixture is **2,380 bytes (1.65%)**. It is not a
universal 1.65% size or speed improvement. A separate 620-variable program
produced identically sized binaries (67,355 bytes); the saturation budget
avoided expensive continued probing with no payoff. Repeated wall timings
fluctuated considerably with page cache warming, so no global compile-time or
runtime speedup is claimed. The stripped compiler image remains **66,256
bytes**; the new occupancy and heap tables add about **144 KiB of zero-filled
static process storage** that is not written into that executable image.

## Modified or added files

- `compiler/machine/wide196_global_gpr.S` — priority selection and score budget
- `compiler/machine/wide212_allocator.S` — max heap, seed occupancy,
  non-overlapping lifetime queries and marking, function-local normalization
- `compiler/machine/wide179.S` — native tables and assembler include
- `compiler/machine/WIDE212.md` — protocol, safety rules, limits
- `tests/r212/native_priority_allocator.sh` — focused native regression
- `tests/r212/native_highpressure_differential.sh` — 32 seeded high-pressure sources
- `tools/development/rebuild_r212_native.sh` — full native rebuild/regression gate
- `README.md`, `VERSION`, `KIT.json`, `SHA256SUMS` — release metadata

## Completion status — not Kru 1.0

R212 remains a native experimental compiler kit. Still unfinished:

1. A **unified** complete typed source → HIR → SSA → Machine path with block
   parameters/phi lowering, precise effects, alias analysis and verified
   optimizations for all supported language forms.
2. General register allocation across GPRs and XMMs with true live-set
   interference, call clobbers, register constraints, spills, reloads,
   rematerialization and live-range splitting.
3. An ownership and borrowing specification with safe reclamation of mmap
   buffers and zero-copy views across aliases, function calls and traps.
4. Full aggregate/foreign ABI and an import/link model, including SysV class
   assignment, return-in-memory, variadics, and object-level interoperability.
5. End-to-end IEEE exception and rounding semantics and deterministic math
   reference validation.
6. Production backends for additional CPU/OS combinations, and independent
   QEMU cross-generation execution tests. No QEMU result is claimed.

**Safety gate:** correct programs must remain correct and unsafe optimization
must fail closed. Tests for new features are not substitutes for the missing
architectural systems; this release makes no claim that they are implemented.
