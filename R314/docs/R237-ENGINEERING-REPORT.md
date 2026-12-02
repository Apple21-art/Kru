# Kru R237 — Native vectorizer engineering report

**Date:** 2026-11-16  
**Base:** R236 verified native working kit  
**Scope:** Two new *assembly-native* SSE2 byte-map shapes. This is **not** the finished general SSA vectorizer or Kru 1.0.

## Implemented in production backend

Modified `compiler/machine/wide230_vector.S` within the x86-64 native compiler (not a wrapper, Python backend, or LLVM pass).

| Feature | Native implementation | Safety guard |
|---|---|---|
| Three-stage byte expression | All 27 ordered combinations of three `AND32`/`XOR32`/`OR32` operations after one byte load, e.g. `dst[i]=((src[i]^a)&b)\|c` | Exactly 11 live Machine records; verifies each ALU's dataflow, original store, invariant masks, typed scratch IDs, local lifetimes, source/destination capacity, harmful overlap, signed bounds, scalar tail |
| Two-source byte operation | `dst[i]=src1[i] OP src2[i]`, OP in `&`, `^`, `\|` | Exactly 10 live records; verifies both byte loads, same signed unit-stride induction, commutative op and store, both source spans, destination span, and forward-alias direction against **each** source |
| Independent loop scheduling | R231–R236 proof table reused (64 disjoint accepted candidates) | Per-candidate operator/mask/source metadata saved and restored; unsupported/nested/overlapping loops remain scalar |
| CPU compatibility | SSE2 baseline x86-64 instructions; 32 bytes/iteration using two 16-byte vectors | No AVX/AVX2 requirement and no unproven runtime CPU assumption |

The three-stage recognizer constructs a private synthetic STORE *proof witness* to reuse the existing R236 two-node validator. The two-source verifier removes the second LOAD only in its private proof-pointer projection, then reuses the existing one-node checker. Original Machine records are **not mutated**. The second source value is not treated as invariant by the emitter; the new template resolves the second buffer at runtime and loads its bytes into xmm2/xmm3.

All SIMD paths run only when the runtime extent/overlap tests pass. On rejection the original checked scalar loop executes in its original order, preserving fault behavior and partial stores. Distinct views and exact aliases are included in tests. The third bitwise ALU uses xmm5 as its broadcast-mask register; the first two use xmm7/xmm6.

## Verified correctness

| Suite | Result |
|---|---|
| R237 instruction-witnessed three-stage differential | **25,557 matched optimized/scalar executions** (27 op combinations, reversals, aliases, invalid masks/bounds, mixed loops) |
| R237 instruction-witnessed two-load differential | **2,652 matched executions** (three ops, reversed inputs, aliases, i64 get/set, mixed loops) |
| R237 source/typed-Machine/CLI semantic comparison | **2 cases passed**, with explicit scalar packet fallback caveat below |
| R236 one-/two-node differential | 7,892 + 7,728 matched executions |
| R231 source differential | 72 programs / 864 matched executions |
| R232/R233 mixed/capacity differential | 579 + 454 matched executions |
| R230 fill/copy/sum, scalar unroll and native branch checks | Passed |
| R234 mode controls | 1,320 executions passed |
| R235 bounded-cost tests | Passed |
| R229 scaling / strict SSA | Passed through 1,800 loop values |
| R205 mixed f64/SysV ABI and DWARF | 64 checks passed |
| R217 owned native parameter/cleanup | 272 checks passed |
| R220 native/console/IR integration | 52 checks passed |
| R236 allocator compatibility | 16 exact R235 ELF comparisons, 16 observable R219 runtime comparisons passed |
| R228 raw Machine CFG oracle | 2,500 examples matched |
| R228 owned buffer/overlapping-view memory oracle | 2,800 matched |
| R228 native CFG lowering oracle | 768 generated examples, plus 17 loop inputs and 38 inherited pairs passed |
| Baseline x86-64 ISA scan | Passed on native compiler and CLI |
| QEMU cross-generation execution | **Not run**: QEMU is not installed |

The combined standard-release command exceeded the tool's execution window after completing the R230–R236 gates. The R237 and remaining ABI/scaling/ISA tests were completed **independently**. The deep allocator, CFG and memory tests were also completed independently. The timed-out combined invocation is **not** described as a pass.

### SSA export caveat

The direct source-to-ELF path emits R237's new SSE2 sequences. The independent `emit-ssa-machine` packet-export/replay path may lower the same expressions to a **scalar** ELF instead; it is not byte-identical to direct compilation for the new shapes. Both routes and the scalar reference had the same observable return code, stdout, and stderr on the two replay fixtures. The public hash-pinned CLI and Machine packet replay produced identical ELFs. Whole-language SSA-to-vector lowering remains outstanding, and these packet tests do not establish SIMD emission from every frontend route.

## Reproducible performance

Host: AMD EPYC 9V74 virtual CPU. Same pinned CPU, 40 measured executions/compiler, five warmups and shuffled sampling per workload. Medians include process launch; results are workload-specific and exclude compilation time. Both compiler outputs returned the same expected result. Raw per-run samples are in `benchmarks/r237/timings.json` and the test sources/runner are in that folder.

| Generated program | R236 median | R237 median | Speedup | R236 ELF bytes | R237 ELF bytes |
|---|---:|---:|---:|---:|---:|
| Two-source XOR over 4,000,000 bytes | 22.615 ms | 7.444 ms | **3.04×** | 1,761 | 2,119 |
| Three-stage byte map over 4,000,000 bytes | 16.788 ms | 4.702 ms | **3.57×** | 1,416 | 1,782 |

More SIMD code increases the generated ELF sizes on these examples. The compiler binary stays **99,024 bytes** on disk; the native public CLI stays **44,392 bytes**. `.text` is about 89,568 bytes in R237 versus 87,997 bytes in R236; the `.bss` is virtual/zero-filled memory, not part of the on-disk file footprint. One sampled dual-load compilation used **640 KiB peak RSS** with either compiler, too small a sample to establish a general memory limit.

## Build and inspect

```sh
sh tools/development/rebuild_r237_native.sh
R237_DEEP=1 sh tools/development/rebuild_r237_native.sh
python3 tests/r237_native_chain3.py
python3 tests/r237_native_dual_load.py
python3 tests/r237_machine_replay.py
python3 benchmarks/r237/measure.py
python3 tools/development/finalize_r237_manifest.py
sha256sum -c SHA256SUMS
```

The production compiler and generated binaries use neither Python nor LLVM nor a C runtime. GNU `as` and `ld` are used to rebuild the handwritten x86-64 native compiler; Python is restricted to testing, benchmark measurement and release inventory. The package includes the previous unmodified R236 native compiler for paired benchmark reproduction.

## Outstanding: what “general auto-vectorizer” still requires

1. **Canonical typed vector IR** over the full SSA graph, not recognizers restricted to 9/10/11 live Machine records.
2. **Loop dependence and alias graph** (multi-load/multi-store, shifted aliases, loop-carried dependencies, reductions and induction recurrences), with legality proofs independent from code generation.
3. **General lane typing and semantics**: i8/i16/i32/i64, signed/unsigned trap-aware integer operations, f32/f64 IEEE/rounding/exception semantics, vector narrowing/widening, masked tails.
4. **Shape generality**: nested loops, multidimensional arrays, conditional/predicated bodies, loop peeling and non-unit strides.
5. **Target-specific lowering and profitability**: SSE2/SSSE3/SSE4/AVX2/AVX-512 per supported CPU; startup dispatch and instruction-cache/register-pressure-aware cost models. Additional ISA support cannot be asserted without execution on the target.
6. **Uniform frontend/IR replay optimization** so SSA packet export and source builds select the same legal vector forms.

The R237 verifier deliberately rejects other loops instead of speculatively changing behavior. This release is tested incremental compiler work, **not** completion of those outstanding systems.
