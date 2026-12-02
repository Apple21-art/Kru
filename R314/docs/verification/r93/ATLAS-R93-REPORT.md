# Kru R93 — Atlas v1 + Part 2 / Revised 6 evidence report

**Status:** Benchmark and verification infrastructure, **not** a new SSA optimizer. Compiler-stage binaries remain R92. The original atlas v1 is checked into `docs/references`; the v2 expansion was supplied in the Oct 27 conversation. This document explicitly maps both without mislabeling their provenance.

Codex SHA-256 `c072c8d7c83f4dae1e50600196ef406ad8697c4021a897a60b34f663b2c0be99` · Atlas v1 SHA-256 `15b03a69fb44266593520c5cc165c66d4afd951d4f55b0de8e2b9b733afd46e9`.

## Full Codex Chapter 115 evidence boundary

- **303 requirements:** 131 BLOCKER, 116 SHOULD, 25 NICE, 31 DEFER; **0 assessed VERIFIED**. Witnesses do not promote requirement statuses.
- **17 implementation witnesses**, **4 explicit gaps** (runtime aggregates, references/arenas, traits, strings).
- Native GCC and Clang references are **development benchmark oracles only**; all `.kru` compilation uses pinned native first-party stages.
- The performance trials are 9 interleaved process-wall trials with two warmups and three compiler build trials per workload. No affinity isolation/frequency control was available; there is a shared 4-CPU quota.
- Python independently computes and validates the full 32-bit outputs for three seeds. The full-size timed run skips Python runtime measurements after correctness validation, to avoid unrelated slow interpreter trials.

## Matched scalar native process-wall, full workload sizes

| Case | Iterations | Kru ms | GCC -O2 ms | Clang -O2 ms | Kru / faster C baseline |
|---|---:|---:|---:|---:|---:|
| lcg | 2,000,000 | 4.01 | 4.49 | 1.18 | 3.39× |
| xorshift | 2,000,000 | 5.54 | 5.94 | 6.18 | 0.93× |
| branch_mixed | 2,000,000 | 5.89 | 6.12 | 5.28 | 1.12× |
| branch_periodic | 2,000,000 | 5.08 | 4.65 | 5.69 | 1.09× |
| nested_calls | 1,000,000 | 2.93 | 3.80 | 3.56 | 0.82× |
| euclid | 200,000 | 8.00 | 8.24 | 7.53 | 1.06× |

**Interpretation:** mixed results, not blanket parity. Clang has a large LCG advantage; other kernels are closer and/or favor Kru on this virtual CPU. Absolute times are only a few milliseconds and include process startup. These are not evidence about rich data structures, floats, real games, or general real-world superiority.

## Build, footprint and reproducibility

- 13 showcase `.kru` programs built and executed with R93; each result was **byte-identical** to R92 on the same source.
- Median showcase build wall time across cases: **7.44 ms**; slowest case median **50.01 ms**.
- Median measured peak compiler RSS: **512.00 KiB**; largest case median **2432.00 KiB** (GNU time process RSS).
- Executable sizes among showcases: **850–3,632 bytes**; measurement does not include data/resources for an actual application.
- The resource gate is explicitly **showcase-only**, not a memory guarantee for arbitrary scripts or future targets.

## Streaming i32-add (native numeric41, not source-level arrays)

- 64 MiB input + 32 MiB output; every timed path matched independently computed full-output SHA-256 `695ebf06e31645144fce11bc143059436ebe9f7e6100cf8b37d1210644d1722d`.

| Implementation | Median wall ms | Median process peak RSS KiB |
|---|---:|---:|
| kru_public_atomic | 46.02 | 3072 |
| kru_native_direct | 11.82 | 3072 |
| kru_numeric42_public | 44.72 | 3072 |
| gcc_O2_direct | 14.83 | 3456 |
| gcc_O2_atomic | 15.36 | 3584 |
| kru_R92_public_atomic | 44.82 | 3072 |

**Interpretation:** Direct native Kru is competitive with direct C on this specific stream. Kru’s public command adds substantial wrapper/integrity/atomic-publication overhead, which is the next actionable target. These are not identical I/O interfaces: the bare Kru native kernel writes to redirected stdout, while C writes its own output descriptor; both are unbuffered. RSS does not include the kernel page cache. The suite does not meet the 1 TiB streaming gate.

## Additional standalone native numeric ABI benchmarks

- Supplementary raw evidence: .
- `numeric41.json` compares 1,048,576-element f64 add/mul/axpy/sum/dot on preallocated arrays with GCC `-O3` and NumPy. Reduction orders and threading may differ.
- `numeric43.json` compares requested worker counts 1/2/3/5/auto on six kernels, at 1,048,576 elements. Small fast reductions can **lose** performance when parallelized.
- `numeric49.json` measures 16 f16/bf16/FP8 conversion pairs over source sizes from 64 KiB to 64 MiB. IEEE/format corner-case correctness is tested in the separate native runtime suite.
- `bigint-vs-gmp.csv` uses 9/5 paired division trials over four sizes, checking every quotient/remainder against GMP. Kru gets roughly **25× slower** at 1,048,576 dividend bits on this host; the BigInt backend is a major research gap.
- The native runtime **11-suite test** and compiler **63-suite test** are independent of these throughput results; neither establishes 1.0 source-level API availability.

## Atlas-to-Codex implementation/testing map

| Atlas v1 source area | Atlas v2 step / theme | Codex chapter / gate | R93 evidence | Status |
|---|---|---|---|---|
| Testing & evidence Tier 6 | Step 1 visible results | Ch 115 differential & matched C | Six scalar programs, independent full-width oracle, raw trials | Partial |
| Compiler & bootstrap Tier 2 | Step 0 trust chain | Ch 115 bootstrap | Inherited pinned stages and `./kru test --full`; stage source byte identity tracked earlier | Partial |
| Conformance & spec Tier 2/6 | Step 2 traceability | Appendix R | All 303 requirements retained; 17 witnesses/4 gaps | Partial |
| SSA algorithms Tier 4 | Step 4/5 SSA+allocation | Ch 111–112 | R90–R92 graph/CSE tests, stage pinned; no general growable IR yet | Partial |
| ABI/ELF Tier 5 | Step 6 SysV ABI | Ch 115, D5/D6 | Scalar L2 fixtures only, not complete abi-cafe struct/interoperability | Partial |
| Memory/concurrency/security Tier 7 | Step 7/8 aggregates & arenas | Vol III, VII | Confirmed runtime aggregate and region-reference gaps | Blocked |
| Numerics Tier 8 | Cross-cutting math50–52/numeric41–49 | Vol VI, Ch 115 | Standalone native streaming benchmark; optional numeric runtime suites | Partial |
| Float/SIMD Tier 8 | Cross-cutting A5–A7 | Ch 9, 50, 112 | Standalone native object interface, NOT source-type or math semantic parity | Partial |
| Traits/operator math Tier 8 | Step 9 generics/traits | Ch 32–36 | Confirmed trait fixture gap | Blocked |
| Stdlib/HTTP Tier 9 | Step 10 network app | Ch 116 | Small scalar stdlib showcase, no native HTTP demonstrator | Blocked |
| GPU/WASM/Kru-X Tier 9 | Kru-X cross-cutting | Vol VIII | No target or performance evidence | Not assessed |

## Ranked work derived from measured gaps and the atlas

1. **Public numeric stream fast path:** avoid repeating heavy compatibility-layer work while preserving integrity checks and atomic outputs. Rebench public CLI against a C atomic baseline with full checksum.
2. **LCG optimization gap:** compare Clang code generation, dependence-chain strength reduction and loops (Atlas v2 Step 4 scalar evolution, Step 5 machine-level cost). First establish steady-state/IPC before rewriting.
3. **Real source-language memory semantics:** L3 runtime arrays, L4 regions, and memory-effect SSA, so standalone library achievements become usable in `.kru` source.
4. **Growable SSA + verifier:** relieve fixed record/value limits, add safe transaction proofs and memory-effect handling.
5. **Evidence expansion:** matrix multiply/float/memory bandwidth, multicore, big integers/FP8 and 1 GiB/1 TiB streaming; full 100k fuzz/correctness stress, 24h soak, old/new CPU targets and power measurements.

## Reproduction

```bash
python3 benchmarks/run.py --scale 1.0 --native-timing-only --trials 9 --warmups 2 --build-trials 3 --output /tmp/kru-r93-scalar
python3 benchmarks/atlas93/footprint.py --trials 5 --run-trials 5 --baseline-root /path/to/R92 --output /tmp/kru-r93-footprint.json
python3 benchmarks/atlas93/stream_compare.py --mib 32 --trials 7 --warmups 2 --output /tmp/kru-r93-stream.json
python3 tests/conformance/run.py --strict-gaps --json /tmp/kru-r93-conformance.json
python3 benchmarks/atlas93/atlas_report.py
```

All numeric C and Python files in these commands are verification/reference tools and are not used in the normal Kru native build.
