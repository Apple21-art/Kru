# Kru R233 — Native loop optimization engineering report

**Built:** November 16, 2026. **Base:** the user's R232 native working kit. **Status:** rebuilt, tested, and packaged as a concrete compiler upgrade. This is not a completed Kru 1.0 or a whole-language vectorizing compiler.

## Engineering changes

1. **Graceful SIMD scheduling beyond 64 backedges.** `compiler/machine/wide230_vector.S` no longer rejects the entire function when the allocator reports 65+ loop backedges. It considers subsequent backedges and records at most 64 successful, independent vector proofs. The original scalar implementation remains for all unselected and incompatible loops, and overlaps are still excluded. The accepted-candidate count is checked *before* inserting a new table row, preventing overflow.
2. **Graceful scalar unrolling beyond 32 backedges.** `compiler/machine/wide230_unroll.S` scans the complete loop-edge list instead of rejecting entire large functions. It tracks **successful emitted clones**, stopping at 32; all original cross-latch checks still examine the complete edge list to avoid unsafe nesting/overlap. Persistent counters reset per function, not per process.
3. **Byte-buffer literal-fill SIMD.** The existing typed Machine pattern recognized `let v:i32=113; for i in 0..n {a[i]=v;}` but missed `for i in 0..n {a[i]=113;}` because the latter inserts a live `CONST` record inside the loop. The R233 recognizer handles this eight-live-record shape: it proves the literal fits an unsigned byte (0–255), proves the temporary's lifetime ends inside the loop, verifies that the byte store consumes the literal, and verifies the same single-entry recurrence/step/tail constraints as the original fill recognizer. The emitted SSE2 prefix initializes `ESI` with a literal, rather than reading a value slot that the scalar loop has not initialized. The existing checked scalar loop still executes for short, invalid-span, or tail iterations. Invalid byte literals retain scalar checking and status 101; there is no vector prefix for out-of-range values.
4. **Compact native proof table.** Proof rows held eight 32-bit values but occupied 64 bytes each. R233 stores them in exactly 32 bytes, reducing the fixed table from 4,096 to 2,048 bytes without changing the 64-accepted-loop capacity. All lookups and cross-optimizer overlap checks use the new stride.

No source-to-native code generation was delegated to Python, C, LLVM, or a VM. The compiler and its public launcher are rebuilt from assembly ELF sources with GNU `as` / `ld`; Python and GNU `objdump` are used in offline regression and timing harnesses only.

## Independent runtime comparison against R232

Paired generated-program wall time, **including process startup**, on this host's **AMD EPYC 9V74 virtual CPU**. Each compiler generated its own ELF from the same source; 40 measured samples + 5 warmups, alternated execution order; return code/stdout/stderr must match. Sources, harness and individual samples are in `benchmarks/r233/`. These results are **not** universal compiler throughput claims or results from the user's desktop CPU.

| Workload | R232 median | R233 median | R232 p95 | R233 p95 | Median R232/R233 | Generated ELF bytes |
|---|---:|---:|---:|---:|---:|---:|
| 81 inline-literal byte fills over 524,301 bytes, then a sum | 81.076 ms | 19.047 ms | 94.616 ms | 21.579 ms | **4.26x** | 15,612 → 26,556 |
| 19 inline-literal fills over 524,301 bytes, then a sum | 19.209 ms | 0.681 ms | 21.524 ms | 0.890 ms | **28.21x** | 4,408 → 7,657 |
| 81 independent scalar arithmetic loops × 32,768 iterations | 5.383 ms | 5.198 ms | 5.961 ms | 5.850 ms | **1.04x** | 11,375 → 15,407 |

The 19-loop result is principally **new literal recognition**. The 81-loop result combines inline-literal recognition with **partial 64-loop selection**; the remaining loops still execute scalar. The scalar benefit is modest and could vary by host; unrolling grows generated code. No profitability heuristic or general loop vectorizer is claimed.

The compile-time median for the 81-loop fill source was **1.871 ms R232 vs 1.900 ms R233** (25 measured runs + 5 warmups; process startup included). Both native compiler processes showed **2,304 KiB maximum RSS** in one GNU `/usr/bin/time` measurement of this source; these are environment-dependent readings, not global maxima.

## Compiler footprint

| Property | R232 | R233 | Difference |
|---|---:|---:|---:|
| Native backend ELF file | 94,928 B | 94,928 B | 0 |
| Public native driver ELF | 44,096 B | 44,096 B | 0 |
| Combined executable files | 139,024 B | 139,024 B | 0 |
| Backend `.text` | 84,823 B | 85,051 B | +228 B |
| Backend `.bss` virtual zero-fill | 20,887,000 B | 20,884,960 B | −2,040 B |

`.bss` is virtual zero-filled storage, **not resident RAM**. The apparently large inherited virtual reservation cannot be treated as actual process memory usage. The exact on-disk sizes remain unchanged because of ELF section/page layout.

## Verification evidence

- **New R233 candidate budget:** 454 optimized-versus-`--scalar-loops` executions. Tests include 1/63/64/65/81/100 inline buffer-loop counts, eligibility appearing past 72 rejected loops, 1/32/33/48/80 scalar-loop counts, scalar loops after 40 rejected loops, multiple functions and state reset, trap parity, public-driver ELF identity and typed Machine replay.
- **New R233 literal fill:** 164 optimized-versus-scalar executions across inline values −1, 0, 1, 13, 127, 254, 255, 256, 257, 512 and 2,147,483,647; zero/short/exact-vector/tail/end/out-of-bounds lengths and three consecutive different fills. Out-of-range literal values do not vectorize. Also checks pinned public driver and typed Machine replay identity.
- **R232 inherited differential:** 579 paired executions for mixed SIMD/scalar scheduling.
- **R231 inherited differential:** 864 paired executions over 72 deterministic generated programs.
- **R230 inherited regression:** SIMD fill/copy/sum, forward overlap, i64 reduction bounds/descriptor invalidation, native unroller/traps and direct branch lowering passed.
- **R228 independently rerun:** 2,500 raw Machine CFG programs matched the interpreter and reference, 2,800 owned-buffer/overlapping-view executions matched the reference, and CFG lowering reported 768 independent generated-program results, typed IR and rejection gates.
- **Rebuild gate:** native assembly build, baseline ISA scan, inherited source/packet tests, 1,800-value SSA scaling and tamper-detecting pinned native CLI all passed.

The full R220 allocator campaign and QEMU cross-generation CPU matrix were **not rerun** for R233; do not interpret either as validated by this release. The additional R233 inline literal tests cover i32-indexed byte fills; no independent source-level i64 inline-literal fill matrix was completed.

## Reproduce

```sh
# In the extracted R233 working kit:
sh tools/development/rebuild_r233_native.sh
./kru wide-build benchmarks/r233/under_cap_byte_loops.kru /tmp/literal-r233.elf --baseline
./kru wide-build benchmarks/r233/under_cap_byte_loops.kru /tmp/literal-scalar.elf --scalar-loops
python3 tests/r233_native_capacity.py
python3 tests/r233_native_literals.py
sha256sum -c SHA256SUMS

# Provide the separate original R232 compiler when comparing:
python3 benchmarks/r233/compare.py --old /path/to/R232/kru-wide180 --new ./kru-wide180
```

`--scalar-loops` is a reference/fallback mode, not a disable-all-optimization switch. The narrow native SIMD recognizer still handles only verified byte-buffer patterns (specific fills/copies/reductions), not arbitrary array arithmetic or a full SLP/loop auto-vectorizer.

## Priority for the next major release

A credible compiler **1.0** will require a unified, fully covered language-to-HIR/SSA path, robust alias/ownership and escape semantics, general register allocation and spill/resource-pressure controls, aggregate/FFI ABI parity, precise numerical semantics, stable diagnostics, realistic multiversioned code generation, and broader CPU/OS validation. The immediate next optimizer need is an evidence-driven **profitability model** that can decline code-size-expensive scalar cloning and support general SSA loop vectorization. No claim of parity with LLVM/Clang, GCC, GMP or NumPy is made here.
