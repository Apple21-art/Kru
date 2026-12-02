# Kru R261 — Seeded Native Symbol Hashing and Capacity-Isolated Lexical Indexing

**Date:** November 17, 2026  
**Baseline:** R260 full native working release  
**Status:** Tested incremental hardening release; **not finished Kru v1**  
**Legacy retirement:** Intentionally blocked.

## Implementation in the native assembly compiler

The actual freestanding x86-64 compiler's `compiler/machine/wide260_function_index.S` now contains `ws261_seed_init` and a full-width native symbol hash, used both for function-signature indexing and for lexical-local indexing. The native compiler still uses Linux syscalls only; no C, LLVM, Python, dynamic linker, or external runtime is introduced in the compiler or generated ELF. Python remains development-only.

### 1. Per-process unpredictable hash seed where supported

The demand-created symbol maps lazily request eight bytes from the Linux `getrandom(2)` syscall (x86-64 syscall 318) upon first activation. Partial reads are completed in a short loop. If `getrandom` is unavailable or denied, the compiler falls back without crashing, mixing a monotonic clock query and ASLR-varying addresses. The fallback maintains functionality on older/limited kernels but **is not cryptographically secure**. This seeded hash mitigates precomputed bucket flooding compared with the deterministic FNV32 index used by R260. It does **not** prove collision-flood resistance against every possible adaptive adversary.

Hashing uses 64-bit FNV-1a with a salted initial state and a 64-bit avalanche, using baseline integer operations only. Full-length byte equality remains mandatory for name resolution; hash equality never establishes symbol identity. Symbol index storage remains demand-mapped and untouched for modules below the original activation thresholds.

### 2. Independent function/local bucket counts

R260's shared `ws260_hash` returned a value **already masked** by `R260_INDEX_SLOTS`, the function-table bucket count. `ws260_local_index.S` then masked this shortened value again for its own 8192 buckets. On builds with only 256 available functions, it could therefore use merely 512 out of 8192 lexical buckets. This created avoidable hash-chain length and contradicted the intended independence of those capacity profiles.

R261's `ws260_hash` returns an unmasked 64-bit value. Callers apply their own independent mask: function lookups/insertions use `R260_INDEX_SLOTS - 1` and local operations use `R260_LOCAL_BUCKETS - 1`. The 256-function / 4096-local profile is now covered by real assembly and generated executable tests. No larger local map or extra workspace is required.

### 3. Portability and footprint

No SSE, AVX, BMI, POPCNT, or other optional instruction is required by the new hash. The clock/ASLR fallback intentionally avoids relying on the availability of a timestamp-counter instruction in restricted environments. The native compiler's on-disk size remains **131,792 bytes** in the default profile, and the public CLI is **44,920 bytes**. The new seed and hash buckets are compiler-private; compiled program behavior and layout are not randomized.

## Correctness and malicious-input testing

`tests/r261/test_hash_hardening.py` passes **125 assertions** across three native variants (default random seed, forced fallback, and fixed test-only seed) and a 256-function custom-profile native build. It exercises:

- R260-era FNV32 bucket-collision floods that disperse across R261's seeded table.
- Deliberate genuine collisions under a fixed known R261 seed, verifying exact-name resolution for function and lexical locals.
- The 63/64-function and 63/64-local allocation thresholds, including 1500-local sources on the 256-function profile.
- Identical output ELF hashes for different process seeds and hash-test configurations.
- Clean compiler rejection without executable publication for duplicate names, undefined lexical locals, and still-unsupported nominal aggregates.

Inherited source and allocator suites passed against the updated compiler, including R260 function-symbol (159) and lexical-local (89), R259 SSA remap (120), R258 capacity (39) and arithmetic oracles (640), R257 CPU probes (39), R256 AVX bulk/CPU-state (811), R255 CPU adaptivity (1020), R254 IEEE (131), R253 SSA cache (304), R253 deterministic mutated IR32 packets (3200; no observed crash/timeout), R252 hardening and code-sharing (1815+313), R251 source/malformed packets (381), R250 CFG groups (155), and selected inherited R242–R249 wide/SSA/ABI suites.

These suites are regression evidence, not a proof of total compiler memory safety.

## Measured compilation and footprint

Side-by-side, untouched R260 from the user's previous release and R261 were run against identical source files on the same host. Both were 4096-function capacity builds. Five warmups and 25 measured runs were used for each case; each result includes compiler process startup and executable publication. Executables were independently run and their SHA-256 hashes compared. Full measurements: `benchmarks/r261/results.json`.

| Source case | R260 median | R261 median | Ratio R260/R261 |
|---|---:|---:|---:|
| 2 functions | 0.617 ms | 0.566 ms | 1.09x |
| 63 functions | 0.470 ms | 0.551 ms | 0.85x |
| 64 functions | 0.549 ms | 0.438 ms | 1.25x |
| 1,000 functions | 1.072 ms | 1.016 ms | 1.06x |
| 4,000 functions | 3.175 ms | 2.823 ms | 1.12x |
| 63 locals | 0.362 ms | 0.335 ms | 1.08x |
| 64 locals | 0.421 ms | 0.438 ms | 0.96x |
| 1,000 locals | 1.157 ms | 1.127 ms | 1.03x |
| 3,500 locals | 2.873 ms | 2.759 ms | 1.04x |
| 160 FNV32-colliding functions | 0.718 ms | 0.508 ms | 1.41x |

All ten generated executable files were byte-for-byte identical across versions. The targeted FNV collision workload benefits; minor variations for ordinary programs do **not** establish universal performance gains or regressions on sub-millisecond tests. As with previous releases, a dedicated profiler and multi-host benchmark campaign is necessary to make broad CPU-specific claims.

## Remaining engineering blockers

The previous 32,767 Machine-records-per-function source ceiling is not safely removable by adjusting one constant. Record identity is also encoded in several 16-bit CFG successor/pred and dominance tables, SSA record-node mappings, and original source-to-Machine lowering. A new versioned wide source/HIR transport and audited 32-bit metadata are needed. The native IR32 parser already supports much larger packets, but that does **not** imply the source frontend can generate them. Strict aggregate field construction/access still rejects before wide IR. Full aggregate-aware HIR/SSA, spill-capable general allocation, complete SysV aggregate/FFI ABI and ownership/unwinding, full DWARF, general loop vectorization, CPU cross-generation emulation and self-hosting have not attained parity.

`tools/development/r261_retirement_gate.py` returns **1 on success** of its selected positive checks because retirement is **not authorized**. `kru build` stays on the mature backend, `ssa-wide-native` does not silently fall back, and no old production feature has been deleted.

## Rebuild / checks

```sh
sh tools/development/rebuild_r261.sh
python3 tests/r261/test_hash_hardening.py
python3 tests/r260/test_symbol_index.py
python3 tests/r260/test_local_index.py
python3 tools/development/r261_retirement_gate.py  # expected exit status 1
```

Build-test-only options `R261_FORCE_ENTROPY_FALLBACK` and `R261_TEST_HASH_SEED` are never set in production release builds.
