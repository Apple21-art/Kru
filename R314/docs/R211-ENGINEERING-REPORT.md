# Kru R211 — Native Verifier Architecture and Memory Efficiency

**Status:** Source implementation, native binary rebuild, complete inherited
regression chain and fixed-point native bootstrap verified. **Not** Kru 1.0.

**Base:** R210 complete working kit. Production compiler and generated binaries
remain freestanding Linux x86-64, without C, Python, LLVM, libc, or host linker
invocations during Kru source compilation. GNU `as`/`ld`, shell and development
scripts are used only to rebuild/test the compiler itself.

## Implementation

This release replaces a costly compiler analysis bottleneck with a width-adaptive
must-defined solver and an explicit CFG worklist. The old implementation treated
every record as if it needed a 16,384-bit definition map, even for functions
using fewer values. It also scanned all reachable records repeatedly, whether
or not any predecessor facts had changed.

- Actual dense tracked-value count determines the row width in 64-bit words.
  All IN/OUT layout calculations, predecessor set intersections, transfer,
  comparisons and use-site tests are updated consistently.
- The verifier's syscall-backed IN/OUT arena grows by **required bytes**,
  not just record count. Each function repositions its OUT pointer correctly
  even when an earlier, larger function's arena is being reused.
- CFG reachability is a bounded FIFO traversal instead of repeated full passes.
- Definite-assignment uses a bounded FIFO seeded with all reachable records.
  Each changed OUT set schedules only its successors. Queue membership prevents
  duplicate enqueues; transfer is a descending finite-height bitset lattice.
- Both queues and the solver run entirely in the native assembly compiler.
  There are no extra runtime allocations or instruction changes in generated
  programs attributable to R211.

This is a real dataflow architecture change, not a change to the opcode list.
It is **not** full SSA: the source frontend and optimizer are still bounded
and do not construct a unified full-language block-param SSA graph.

## Verification results

| Check | Status |
|---|---|
| R211 focused verifier, 5 sources × 4 modes + debug-section checks | 42 passed |
| R211 differential vs pristine R210 (optional reference) | 122 passed, including 20 byte-identical generated ELFs |
| Deterministic mixed-branch/loop stress (64 programs × 2 modes) | 256 standalone checks; 768 with pristine R210 including 128 byte-identical generated ELFs |
| R210 source scaling and over-capacity rejection | 42 passed |
| R209 deep/mixed ABI tail calls | 96 passed |
| R208 IEEE/fenv | 226 passed |
| R207–R180 inherited compiler, ABI, optimizer, buffer and native suites | Passed |
| Native bootstrap fixed-point and pinned compiler/runtime images | Passed |
| Baseline x86-64 ISA checks | Passed |

Fixtures include 5,300 dependent assignments (above the old R209 function
limit), nested loops and backedges, hundreds of branch joins, a sequence of
functions with different values/CFGs, and optimized/debug/baseline/combined
builds. The reference check compares output bytes and generated executable
bytes, not merely exit codes. The full inherited chain retains all negative
Machine input, bounds and filesystem checks.

## Resource measurements (single Linux test environment)

Five interleaved compilations of the same 5,300-assignment program with
`/usr/bin/time -f '%e,%M'`:

| Compiler | Median elapsed wall time | Peak RSS across trials | Backend executable size |
|---|---:|---:|---:|
| R210 | 0.18 s | 65,408 KiB | 66,256 bytes |
| R211 | 0.04 s | 43,136 KiB | 66,256 bytes |

The timings have substantial run-to-run variation, so **this is not a general
4.5× speedup claim**. The measured peak memory for this specific input falls
by about 34%. The worklist adds roughly 48 KiB to the compiler's static BSS,
and the maximum valid 16,384-value case still needs 2,048-byte rows. There is
no blanket memory reduction at maximum width, and these numbers do not predict
all CFG shapes or CPU generations. The generated optimized ELF for the measured
fixture is byte-identical to R210.

## Modified implementation locations

- `compiler/machine/wide179_verify.S` — adaptive rows, reusable mapping,
  reachability and must-defined FIFO solvers.
- `compiler/machine/WIDE211.md` — algorithm, invariants and limitations.
- `tests/r211/native_worklist_verifier.sh` and
  `tests/r211/branch_fuzz_differential.sh` — correctness and R210 differential
  gates (optional reference).
- `tools/development/rebuild_r211_native.sh` — full native build, regressions,
  and bootstrap.
- `VERSION`, `README.md`, `KIT.json`, `SHA256SUMS` — release metadata.

## What is still necessary for Kru 1.0

R211 is not the entire compiler. In particular, passing all existing suites
cannot certify functionality never implemented. Real acceptance gates still
need to be created and passed for:

1. Unified typed full-language HIR/SSA lowering, block params, irreducible CFG
   handling, verified out-of-SSA and effect/alias-aware optimization.
2. General GPR/XMM allocation with live-range splitting, spills/reloads,
   constraints and ABI-aware call clobber handling, instead of a bounded
   per-function subset of register reuse.
3. An ownership/borrowing specification and real buffer reclamation that is
   safe for aliases, nested zero-copy views, errors, loops and calls.
4. Aggregate SysV ABI classification and foreign linking/FFI semantics for
   arrays, structs, unions, return-in-memory and variadics.
5. Complete IEEE rounding/exception semantics, deterministic math where
   specified, and independently checked edge-case reference oracles.
6. Independent CPU/OS backends and cross-generation emulation/testing. No
   new QEMU evidence is claimed for this release.

Future work should preserve the native freestanding build and fail-closed
validation while introducing these systems behind explicit compatibility
checks, rather than relabeling current partial subsystems as complete.
