# Kru R251 — Native wide backend feature migration

**Release status:** Verified incremental native migration. Legacy-retirement
gate **RED**. The stable `kru build` command continues to use the mature
compiler; the opt-in `ssa-wide-native` command exercises the developing
unified SSA -> IR32 -> x86-64 ELF route without a legacy fallback.

## Executive summary

R250 proved CFG definite assignment, branch joins, and signed `<` in the
wide backend. R251 extends the actual assembly-native compiler with
`puts`, `putc`, `getc`, `sqrt64`, buffer allocation and byte operations,
checked buffer length and zero-copy views, owned release, and signed 32-/64-bit
division/remainder. The new features produce independent freestanding Linux
ELFs and are checked at the untrusted typed IR32 boundary. These are
functional migrations, **not** a complete language/ABI transition.

## Implementation details

| Area | R251 implementation | Boundary/behavior |
|---|---|---|
| Console I/O | Native `write` and `read` generation for `puts`, `putc`, `getc` | Strict validated `KRMSTR87` literal trailer and byte-range checks |
| f64 math | SSE2 `sqrtsd` | Typed f64 values; not an IEEE edge-case certification |
| Buffer allocation | Linux `mmap` byte storage and demand-allocated descriptor slabs | Checked descriptor provenance, length, bounds and requested byte values |
| Views | `subbuf` without copying | Nested offsets checked; views stay linked to their original owner |
| Ownership | Root-owner release and revocation | Alias/view access after release and double release trap with status 101 |
| Signed integer arithmetic | i32/i64 signed division and remainder | Zero divisor and MIN/-1 overflow trap 101 |
| CFG verification | Extended definition recognition | Preserve fail-closed must-definition analysis |

Changed assembly: `compiler/machine/wide246_native_ir32.S` and
`compiler/machine/wide179.S`. New assembly module:
`compiler/machine/wide251_buffer_snippets.S`. New tests, scripts and docs:
`tests/r251/test_feature_migration.py`,
`tools/development/r251_retirement_gate.py`,
`tools/development/rebuild_r251.sh`,
`compiler/machine/WIDE251.md`, `benchmarks/r251/compare.py`.
Old negative tests were corrected to use still-unsupported integer shifts,
because continuing to expect buffer views to fail would be a stale assertion.
No old backend sources were removed.

## Tests executed

| Gate / suite | Actual outcome |
|---|---|
| R251 targeted source differential | 285 cases passed |
| R251 runtime-trap cases | 18 passed |
| R251 malicious IR32 rejections | 78 rejected; 100 deterministic trailer mutations were also probed |
| R250 CFG regression | 155 groups passed |
| R249 SSA-wide source parity | 67 groups passed |
| R248 recursion and floating-point | 144 groups passed |
| R247 multi-function and malformed packet | 348 groups passed |
| R246 wide integer/codegen boundaries | All selected tests passed, including 150,001 records |
| R242 IR32 staging/export/import | Passed |
| R243 large-record capacity and DWARF smoke | 19 groups passed |
| R244 large-CFG and allocator | 43 CFG groups and 16 allocator pairs passed |
| R251 retirement feature audit | **13 passing / 1 blocked**; exits nonzero |

Test categories are not necessarily disjoint; they are **not** a count of
all language behaviors. Some inherited suites exercise the original backend.

## Compilation timings

Harness: `python3 benchmarks/r251/compare.py --r250-baseline /path/to/r250/kru`.
Each supported combination is executed 6 warmups + 30 measured subprocess
compilations in shuffled order. Wall clock includes process startup and ELF
writing. Raw sample aggregates and p95 values are in
`benchmarks/r251/timings.json`. On the measured host, tiny/recursive/branch
and loop SSA-wide compiles were generally around 0.5–0.9 ms. Scheduling noise
is material at this scale: **there is no demonstrated performance regression
or speedup from these numbers alone**. Examples newly supported by R251 were
rejected by R250's SSA-wide path.

Caveat: the copy of the R250 public `kru` driver relocated into the benchmark
baseline directory could not read its pinned compiler image for SHA-256
verification. We therefore exclude old `R250 regular build` measurements
rather than misrepresenting driver installation failures as source-language
rejections. R250 wide opt-in measurements were available through that driver.
The original R250 release's own benchmark values are supplied separately by
its historical report and are not blended into this controlled run.

## Limits / required next engineering work

The selected R251 feature audit compares 14 cases. **Integer shift remains a
concrete supported-language feature the new path rejects.** Wider functionality
still has not received a complete wide-only parity matrix: aggregates and
external SysV calling conventions, full buffer API and move/borrow semantics,
a general spilling register allocator, float/IEEE corner semantics, complete
DWARF and debugger fidelity, vectorization/unrolling correctness, x86-64
microarchitecture and QEMU matrix, and self-hosted compiler bootstrap.
The typed source SSA stage also retains legacy narrow-record restrictions
independent of wide IR32's ability to handle over 150K records.

Decision: preserve the mature backend and its `kru build` interface. The
R251 retirement gate intentionally returns 1 until there is independent
wide-only verification of **all** required behavior. A passing sample audit
or a smaller ZIP is never permission to delete mature functionality.

## Build and verify

```sh
sh tools/development/rebuild_r251.sh
./kru version
python3 tests/r251/test_feature_migration.py
python3 tests/r250/test_cfg_wide_parity.py
python3 tests/r249/test_ssa_wide_native.py
python3 tests/r248/test_recursive_float.py
python3 tests/r247/test_wide_calls.py
python3 tests/r246/test_wide_native.py
python3 tests/r242/test_ir32_arenas.py
python3 tests/r243/test_wide_native.py
python3 tests/r244/test_wide_cfg.py
python3 tests/r244/test_allocator_parity.py
python3 tools/development/r251_retirement_gate.py  # expected exit 1
sha256sum -c SHA256SUMS
```

**Platform:** Linux x86-64; compiled compiler and executables use native
assembly, baseline SSE2 and system calls. No C, LLVM or Python runtime in
generated production code. Python is the off-path testing/packaging harness.
No validated resident-memory profile or full QEMU portability sweep is
claimed.
