# Kru R230 native vectorizer and unroller

The native wide backend automatically widens eligible sums, fills and forward copies over byte buffers. It also unrolls eligible scalar integer loops and emits tighter integer shifts and comparison branches. The compiler, proofs and native emitter remain x86-64 assembly. The pass works from the verified post-optimization Machine stream, including when replaying a typed Machine packet.

## Generated-program performance

Paired runs used the same Linux host and one virtual CPU of its Intel Xeon Platinum 8573C. Times run from launch to exit. Each median and p95 uses 40 retained warm samples per compiler across five alternating batches. Output values matched. Buffer timings include allocation, initial fill where needed, cleanup and process overhead. The byte workloads each process 4 MiB plus 13 bytes and exercise the scalar tail.

| Workload | R229 p50 ms | R230 p50 ms | R229 p95 ms | R230 p95 ms | Peak process RSS | ELF bytes R229 → R230 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Byte sum | 8.935 | 1.541 | 9.729 | 1.820 | 4 MiB | 1,052 → 1,249 |
| Byte fill | 9.420 | 1.136 | 9.797 | 1.375 | 4 MiB | 1,152 → 1,328 |
| Byte copy | 14.730 | 2.460 | 15.450 | 3.647 | 8 MiB | 1,648 → 1,888 |
| Arithmetic kernel, five million iterations | 41.961 | 38.612 | 43.169 | 40.281 | 512 KiB | 821 → 981 |

The byte fixtures completed 5.8×, 8.3× and 6.0× as quickly, respectively. The arithmetic fixture took 8.0% less time and returned the same exit status of 44. Peak process RSS matched between releases on all four fixtures. The larger ELFs include a vector prefix plus scalar code, or a second copy of the scalar loop.

## Start-to-finish compiler performance

| Build | R229 p50 ms | R230 p50 ms | R229 p95 ms | R230 p95 ms | Peak RSS for both, KiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Constant, direct wide | 0.241 | 0.236 | 0.315 | 0.312 | 512 |
| Constant, public `wide-build` | 0.378 | 0.371 | 0.486 | 0.454 | 512 |
| Constant, public `build` | 1.343 | 1.327 | 1.507 | 1.527 | 512 |
| Loop rotation, direct wide | 0.478 | 0.419 | 0.893 | 0.673 | 640 |
| Six-argument Linux syscall, direct wide | 0.392 | 0.412 | 0.526 | 0.593 | 640 |
| Mixed ABI with owned buffers, direct wide | 0.569 | 0.585 | 0.777 | 0.858 | 768 |
| 5,300 assignments, direct wide | 5.367 | 5.110 | 6.232 | 5.811 | 2,432 |
| 180 loop locals, direct wide | 2.073 | 2.148 | 2.666 | 2.878 | 2,304 |
| 750 loop locals, direct wide | 8.746 | 8.886 | 12.930 | 13.835 | 2,944 |
| 1,800 loop locals, direct wide | 25.992 | 26.852 | 32.148 | 30.212 | 4,096 |
| 1,800 loop locals, strict SSA | 25.457 | 25.892 | 26.313 | 26.759 | 3,968 |

Compilation includes process launch, reading, verification, assembly-native ELF emission and publication to the filesystem page cache. Compile medians were mixed. The paired 1,800-local direct case was 3.3% slower at the median and 6.0% faster at p95. Strict SSA still compiled the fixture. The Xeon samples do not establish performance on a Ryzen 9 9950X or under cold-storage conditions.

## How it works

- **SIMD.** Selection reuses the allocator's backedge list and the final branch-target map. The pass accepts a bounded single-entry loop with a signed i32 or i64 induction value, a strictly increasing unit step, invariant bounds and descriptors, and temporary definitions that stay inside the loop. Sum uses modular i32 accumulation. Checked fills require an invariant byte. Copies test the actual backing addresses and use scalar order if a higher destination overlaps the source. Equal or lower destinations preserve forward copy order.
- **Safety.** The emitted prefix runs only for at least 32 iterations with a nonnegative start and a checked extent. It resolves revocable buffer descriptors via the existing checks. Bounds or byte-value failures fall through to the original scalar loop. The scalar tail retains per-access checks and handles remainders. The vector loop uses two 16-byte SSE2 operations per step and two independent accumulators for sums.
- **Unrolling.** The scalar pass inspects up to eight existing backedges and chooses at most one eligible innermost loop per function. It emits one additional body copy under record-count, code-size and relocation caps. Each iteration retains its own exit checks. The clone rebases internal branches and retains external and trap targets. Side-effecting and floating-point instructions stay on the existing path.
- **Scalar peepholes.** A locally proven, legal shift count becomes an immediate. A dead-to-other-users literal write can disappear. Consecutive comparison and branch records can reuse the integer flags where every path enters through that comparison.
- **Scope.** The SIMD recognizer covers sums, fills and copies with the verified shapes above. Other loop shapes, general floating-point reductions, SIMD across arbitrary straight-line statements, and wider AVX vector targets are outside this release. Debug and explicit legacy modes retain their code generation. Public narrow builds gain these passes when they take the wide route. Use `wide-build` to select the wide compiler immediately.

The Atlas informed the emphasis on typed lowering and measurements. LLVM's vectorizer documentation was used as a design reference for reductions, runtime alias versioning and scalar epilogues. Kru uses its own assembly implementation. [LLVM auto-vectorization documentation](https://llvm.org/docs/Vectorizers.html)

## Verification and reproduction

The native tests cover bounds, exact and odd-sized tails, unaligned slices, i64 induction, overlapping aliases in both directions, wraparound, revoked owners, zero trips, strict/source and Machine replay parity, raw alternate control-flow entries, relocated traps and nested loop unrolling. The inherited native ownership, ABI, SSA corruption and bootstrap gates are run by the same rebuild script. The R222 and R223 historical byte-parity tests use the scalar option for imported packets so they compare the same optimization mode.

```sh
sha256sum -c SHA256SUMS
sh tools/development/rebuild_r230_native.sh
```

`--baseline` keeps baseline x86-64 instructions, including SSE2. To disable the R230 transformations, pass `--scalar-loops` to `wide-build` or `ssa-cfg-build`.

```sh
bench_dir=$(mktemp -d)
cp -R "$KRU_R230_ROOT/benchmarks/r230/." "$bench_dir/"
cc -O2 -Wall -Wextra -Werror -o "$bench_dir/runner" "$bench_dir/runner.c"
KRU_R229_ROOT="$KRU_R229_ROOT" KRU_R230_ROOT="$KRU_R230_ROOT" python3 "$bench_dir/compare.py"
```

Set the two root variables to the extracted working kits. The benchmark chooses an allowed logical CPU by default. Set `KRU_BENCH_CPU` to select another. Raw elapsed and CPU time, RSS, page faults and exit statuses are recorded in `benchmarks/r230/results.json`.

## Compiler footprint

| Component | R229 bytes | R230 bytes |
| --- | ---: | ---: |
| Driver | 44,072 | 44,096 |
| Wide backend | 90,832 | 94,928 |
| Total | 134,904 | 139,024 |

The backend adds 144 bytes of zero-initialized virtual storage and reuses existing CFG data. The wide driver and backend together occupy 135.77 KiB on disk.

| R230 binary | SHA-256 |
| --- | --- |
| `kru` | `62a373f2b7c72fbca3f52284f36943c7d26aeaa01e7ea21e383ed1c7ce63df11` |
| `kru-wide180` | `0870d5379598a4c72a86255ade34e79e19110a1fda823c637be5757fb9c4185f` |
