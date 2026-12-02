# Kru R234 — Balanced native code growth and independent loop controls

**Release date:** 2026-11-16  
**Base:** R233 native working kit, directly modified and rebuilt from assembly sources.  
**Status:** Verified native x86-64 compiler improvement. **Not Kru 1.0.**

## Scope and motivation

R233 could clone up to 32 eligible scalar loop bodies without considering the
aggregate executable bytes those clones added. That was useful for a narrow set
of arithmetic benchmarks, but increased output size and sometimes produced
negative runtime returns. R234 adds **actual post-emission machine-byte cost
limits**, safely skips expensive candidates rather than preventing later
optimization, and exposes native CLI controls for performance/cost comparisons.

**R234 balanced (default) policy:**

- A proved scalar candidate must still pass the inherited `36`-record and
  `384`-byte safety bounds, as well as overlap/latch/CFG/fixup checks.
- Balanced mode additionally limits the **copied byte length** of each clone
  to **256 bytes** and the **cumulative copied bytes per function** to **3,072**.
  The 32-successful-clone scheduling cap is retained. The final emitted jump
  of the copy is not included in the 3,072-byte accounting.
- The cost is determined at the original latch, after the body has been
  generated; this is actual x86-64 instruction bytes, not an IR-size guess.
  The byte counter is reset at the beginning of every function.
- If a safe candidate is above the budget or local emission cannot fit,
  its original latch emits the normal scalar jump and the selection cursor
  advances, preserving the opportunity to optimize later independent loops.
  Effect/trap order, original branch fixups and scalar tails are retained.
- SIMD continues to select up to 64 proven independent byte-buffer loops;
  the R233 vector proof table is unchanged. No new SIMD instructions, AVX
  requirement, alias assumptions or unchecked memory access was introduced.

**Explicit controls in both native direct backend and pinned public driver:**

| Flag | SSE2 byte loop transforms | Scalar-loop cloning | Meaning |
|---|---|---|---|
| *(default)* | Enabled | Balanced limit | Bounded code growth |
| `--aggressive-loops` | Enabled | R233-style 32-clone limit | Preserve throughput-first policy (384-byte inherited safety bound) |
| `--no-unroll` | Enabled | Disabled | Isolate SIMD advantage |
| `--no-vector` | Disabled | Balanced limit | Isolate scalar unrolling |
| `--scalar-loops` | Disabled | Disabled | Original scalar-loop reference |

The independent flags do not disable unrelated branch lowering, SSA
verification, constant lowering or other scalar peepholes. The option parser
rejects duplicate and misspelled flags. The native driver passes supported
flags to the hash-pinned native backend; it does not invoke Python, LLVM, C,
or a secondary compiler. The compiler emits standalone freestanding Linux ELF.
The host's `as`/`ld` rebuild step and Python test harness are development tools,
not dependencies of normal compiler operation.

## Files changed

- `compiler/machine/wide230_unroll.S`: actual generated-clone byte checks,
  cumulative budget accounting and safe rejected-candidate rescan; aggressive
  opt-out and SIMD-preserving unroll opt-out.
- `compiler/machine/wide230_vector.S`: reset per-function clone-byte counter,
  and a vector-only opt-out with unchanged scalar-unroller scheduling.
- `compiler/machine/wide179.S`: strict native argument recognition for
  `--aggressive-loops`, `--no-unroll`, and `--no-vector`, with independent flags.
- `compiler/native_driver/commands165.S` and `driver75.S`: help and version
  text. The driver executable remains independently hash-pinned to the rebuilt
  wide compiler.
- `tests/r234_code_budget.py`, `tests/r234_modes.py`: new native executable
  differential tests; older tests adapted to accept R234's explicit bounded
  policy without weakening their R233 expectations.
- `benchmarks/r234/measure.py` and `results.json`: source-generated, paired
  host benchmark workloads, metadata and full sorted wall-time samples.
- New `tools/development/rebuild_r234_native.sh`, this document and README.

## Paired generated-program timings

CPU in this test environment: **AMD EPYC 9V74 virtual CPU**. Pinning: CPU 0
using `taskset`. Measurements are **process wall times including program
startup**; 30 measurements and five warmups per configuration, interleaved in
alternating order. Four modes compile the same Kru source with different loop
controls. The R233 compiler is the unmodified binary from the original R233
kit. Outputs (`return code, stdout, stderr`) must match before timing.

| Workload | R233 median | R234 balanced | R234 aggressive | R234 scalar | R233/generated aggressive ELF bytes | Balanced ELF bytes |
|---|---:|---:|---:|---:|---:|---:|
| 40 scalar arithmetic loops × 32,768 iterations | 3.4262 ms | **3.4142 ms** | 3.4740 ms | 3.8349 ms | 9,263 | **8,555** |
| One long arithmetic-body loop × 1,000,000 iterations | **7.0870 ms** | 7.1799 ms | 7.2587 ms | 8.3395 ms | 1,032 | **706** |
| SSE2 fill and byte sum over 1,048,589 bytes | 1.1543 ms | 1.1844 ms | **1.1135 ms** | 5.0360 ms | 1,263 | 1,263 |

The 40-loop workload saves **708 bytes (7.64%)** against R233's generated
ELF with essentially unchanged measured throughput. The large-body example
saves **326 bytes (31.59%)**, with a modest observed slowdown against R233
(about 1.3% in these runs). The SIMD path remains functionally unchanged.
Differences of a few percent are noisy at these timescales and are not proof
of persistent speed differences. A separate 40-loop dynamic-input oracle
saves **854 generated ELF bytes**, reflecting a different source shape.

**Important:** R233 and R234 `--aggressive-loops` generate **byte-for-byte
identical ELF output** on all three measured workloads, even where measured
wall times differ. This validates opt-out fidelity and illustrates measurement
noise. R234 is **not claimed universally faster**, nor does this constitute a
profile-guided, generalized SSA profitability model.

Full sample values and exact workload generators are saved in
`benchmarks/r234/results.json` and `benchmarks/r234/measure.py`.

## Compiler footprint

| Item | R233 | R234 | Delta |
|---|---:|---:|---:|
| Native wide backend ELF on disk | 94,928 B | 94,928 B | 0 B |
| Public native CLI ELF on disk | 44,096 B | 44,288 B | +192 B |
| Combined on-disk executables | 139,024 B | 139,216 B | +192 B |
| Wide backend `.text` | 85,051 B | 85,364 B | +313 B |
| Wide backend `.bss` section | 20,884,960 B | 20,884,960 B | unchanged (alignment) |

`.bss` is a virtual, zero-initialized reservation, **not 20 MiB measured RSS**.
No all-program memory-use or cross-platform latency claim is made by this
release; actual resident memory depends on the workload and kernel.

## Verification

**Native production rebuild passed** `sh tools/development/rebuild_r234_native.sh`,
which rebuilds with GNU assembler and linker, rebuilds the public CLI, and
checks the pinned backend SHA-256 and baseline x86-64 ISA. Targeted tests:

- R234 code-growth suite: **120 generated ELF executions** over 40 input
  vectors with balanced/aggressive/scalar modes; oversized candidate followed
  by an independent smaller candidate, aggregate budget, mixed SIMD, bounds
  and return parity, public-driver and typed Machine replay parity.
- R234 independent-mode suite: **1,320 generated ELF executions** over 264
  input vectors across five modes; verifies `--no-unroll` keeps vectorization
  and `--no-vector` keeps unrolling, including bounds/traps, public-driver pin,
  and typed Machine replay identity.
- Inherited R231 **864** optimized-versus-scalar executions (72 programs),
  R232 **579** paired executions, R233 candidate-cap **454** paired executions,
  and R233 literal SIMD **164** paired executions all passed.
- R230 fill/copy/sum vector tests, scalar unrolling, direct branches,
  baseline ISA and pin tamper-detection, and R229 SSA scaling up to 1,800
  source values passed.
- Independently rerun on R234: **2,500** raw Machine CFG interpreter/reference
  comparisons, **2,800** overlapping-buffer and owner/view executions, and
  **768** generated CFG-lowering results plus typed IR/rejection gates passed.

This is broad regression coverage, **not a proof that all Kru programs are
correct**. The full historical R220 allocator differential campaign, QEMU
cross-generation matrix, and Windows/ARM/macOS portability were **not rerun**.
This backend still targets Linux x86-64 and is not a general auto-vectorizer.

## Reproduce

```sh
# From the extracted kit; rebuild first if you edit assembly sources.
sh tools/development/rebuild_r234_native.sh
python3 tests/r234_code_budget.py
python3 tests/r234_modes.py
python3 tests/r228/raw_cfg_oracle.py
python3 tests/r228/memory_oracle.py
python3 tests/r228/native_ssa_cfg.py
sha256sum -c SHA256SUMS

# Same source, all optimization policies:
./kru wide-build input.kru balanced.elf --baseline
./kru wide-build input.kru aggressive.elf --aggressive-loops
./kru wide-build input.kru simd-only.elf --no-unroll
./kru wide-build input.kru unroll-only.elf --no-vector
./kru wide-build input.kru scalar.elf --scalar-loops

# Optional independent R233 reference binary, no runtime dependencies:
python3 benchmarks/r234/measure.py --old /path/to/R233/kru-wide180
```

## Next engineering work

This release fixes a concrete compiler cost-control problem; it does **not**
finish the language or solve general optimization. Next priorities are a
cost-based SSA loop optimizer that understands trip counts and static dynamic
bounds, instruction-cache pressure, alias/escape proofs, real register pressure
and spill costs, and profile-guided or target-specific tuning. These need a
unified full-language HIR/SSA path, reliable mixed-type and aggregate/FFI ABI,
complete ownership semantics and diagnostics, and comprehensive target
compatibility tests before calling Kru 1.0 production-ready.
