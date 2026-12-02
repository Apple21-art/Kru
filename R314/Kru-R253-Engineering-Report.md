# Kru R253 — SSA Identity Memoization, Capacity-Edge Safety and Adversarial Verification

**Release status:** Verified incremental Linux x86-64 native compiler kit. **Not Kru v1** and **not authorized to retire the mature compiler**. The production `kru build` command is unchanged. `kru ssa-wide-native` remains a strict, no-legacy-fallback route through verified SSA, typed IR32 and the direct native ELF emitter.

**Provenance:** Changes were made directly to the R252 native working-kit assembly sources. Rebuilding the compiler uses GNU `as`/`ld`; the compiler and generated executables do not depend on Python, C, LLVM or a VM. Python scripts in this kit are only host-side testing, benchmarking, release packaging and retirement auditing.

## 1. The measured bottleneck — fixed

R252 needed roughly **300 ms** to compile a single source file with 300 consecutive if/else joins. Instrumentation of the actual native assembly pipeline isolated almost the entire cost to `r228_optimize_fn`, specifically repeated calls to `r226_identity_proof` and its recursively traversed `PHI`/typed-copy canonicalization graph. Suppressing the independent constant evaluator did not improve the benchmark, whereas bypassing identity proofs did. The candidate bypass was discarded after diagnosis because it would remove useful optimizations.

### Implemented in native assembly

- `compiler/machine/wide226_ssa_identity.S`: `r226_identity_canon` now performs a guarded lookup of previously proved canonical SSA node IDs during the current function's fold phase. It memoizes the resulting equivalent node ID (or conservatively the original node for a budget-limited proof). **A cached fallback does not fabricate an equivalence**; a proof must still succeed normally before a scalar identity can be folded.
- `compiler/machine/wide228_ssa_opt.S`: activates the memo only for constant/identity folding, clears **only the current function's SSA-ID range**, then disables it before liveness uses the scratch space. There is no permanent per-function heap allocation and no global state carried across functions.
- `compiler/machine/wide228_ssa_cfg.S`: expands the liveness-worklist scratch range from `R223_MAX_NODES` to `R223_MAX_NODES+1` 32-bit slots so the highest legal SSA node ID cannot overlap the following `R229_HOME` table. The adjacent allocation offset and arena size are derived from this updated bound.

SSA node handles are stable across the verified graph. Cached canonical identities are restricted to the fold phase while graph edges are immutable. The cache never substitutes for CFG, type, effect, or definite-assignment verification; the fully lowered packet is still independently verified before native emission. This is not a formal correctness proof, so adversarial differential and capacity-boundary tests remain required.

## 2. Paired speed measurements

`benchmarks/r253/compare.py --r252 /path/to/r252/kru` runs each compiler as a separate subprocess, removes the previous output before each measurement, and measures from startup through successful executable publication. There were six warmups and 30 measured runs for small sources, and six warmups/11 measured runs for joined-CFG stress cases. The table is from this container host; CPU scheduling noise affects sub-millisecond differences.

| Program | R252 median | R253 median | Speedup | Generated ELF |
|---|---:|---:|---:|---:|
| Tiny return | 0.7251 ms | 0.6240 ms | 1.16x | 354 B |
| Recursive helper | 0.6621 ms | 0.6492 ms | 1.02x | 919 B |
| Signed integer division | 0.5831 ms | 0.5887 ms | 0.99x | 492 B |
| Buffer view | 0.6375 ms | 0.5546 ms | 1.15x | 1,099 B |
| POPCNT32 | 0.5762 ms | 0.5367 ms | 1.07x | 421 B |
| 25 branch joins | 11.3613 ms | 1.3419 ms | **8.47x** | 4,576 B |
| 100 branch joins | 96.2621 ms | 1.8981 ms | **50.71x** | 17,326 B |
| 300 branch joins | 299.7035 ms | 2.9195 ms | **102.66x** | 51,326 B |

For **all eight benchmark sources**, the R252 and R253 generated ELF bytes were **exactly identical**, in addition to passing runtime checks. This shows the speedup is from proof-work reuse rather than changed emitted behavior for these samples. The 300-join number is an intentionally adversarial optimization workload; it is not an overall 102x compiler-speed claim. Tiny-case changes are too small to establish a stable speedup.

In a separate GNU `/usr/bin/time -v` measurement of that same 300-join input, both versions peaked at **2,432 KiB resident memory**. The native compiler binary remained **119,504 B**, and the public driver remained **44,952 B**. The cache reuses existing scratch memory; the inclusive capacity-slot change has no measured binary/RSS regression at this scale. The generated ELF for the 300-join program remained **51,326 B**.

## 3. Correctness and adversarial evidence

| Suite | Verified result |
|---|---|
| `tests/r253/test_ssa_identity_cache.py` | **304 checks**, including 268 mature/wide observable comparisons, one independent arithmetic oracle for a legacy-capacity-limited sample, 20 exact SSA->IR32->ELF staged replays, 14 long-CFG cases and one clean resource-bound rejection; categories overlap |
| `tests/r253/test_ir32_mutation_fuzz.py` | **3,200 deterministic packet mutations**: 3,082 clean rejects, 118 successful packet compilations, **0 compiler crashes, 0 timeouts, 0 partial ELF publications** |
| `tests/r252/test_wide_hardening.py` | **1,815** checks passed |
| `tests/r252/test_shared_codegen.py` | **313** checks passed |
| `tests/r251/test_feature_migration.py` | **381** checks passed |
| R250 CFG/wide parity | **155** groups passed |
| R249 strict-SSA native suite | **67** groups passed |
| R248 recursive float suite | **144** groups passed |
| R247 wide call suite | **348** groups passed |
| R242–R246 inherited wide/native suites | Passed, including large CFG, 150K-record raw wide tests, and malformed packet rejection |

The R253 source tests exercise loop-carried PHIs, unrelated mutable values that must **not** merge, repeated redefinitions, multiple functions sharing arena memory, and 3,000-join source compilation. For one long source, the mature compiler reached its original **254-machine-vreg limit**; that case is checked against an independent arithmetic oracle, not counted as a mature-vs-wide parity comparison. Staged replays must match the direct wide build byte for byte.

The 3,200 packet mutations are **not all necessarily invalid**: 118 modified packets legitimately passed verification and produced ELF headers. The test does not execute arbitrarily mutated programs, which could contain infinite loops. It verifies that malformed/unaccepted packets do not publish executables, and that the compiler itself does not crash/hang during handling. This is fuzz testing, not a guarantee of memory safety against all malicious inputs.

## 4. Resource limits and scalability

The worklist indexing fix closes the maximum-node-ID off-by-one boundary. Existing configurable resource profiles were verified with `rebuild_r253.sh` both at the default budget and with 2,048 functions, 8 MiB input, 16 MiB output, 65,535 string bytes, 8,192 locals, and a 32 MiB SSA commit budget. A 501-function chain compiled and executed at the enlarged profile. An invalid `--ssa-kib 999999` profile was rejected before a compiler was published; the default profile was restored for the release.

**Not removed:** the 32,767-record per-source-function lowering limit, the 32,768-vreg scratch limit, 65,535-record intermediate Machine layout, bounded aggregate/ABI and debug metadata, and finite virtual-memory budgets. A 3,800-join source input demonstrably fails cleanly without emitting an executable. Eliminating those limits requires end-to-end widening of old intermediate layouts, register allocation, and associated verifier/provenance formats, not just enlarging constants or silently switching to the legacy code generator.

## 5. Explicitly blocked legacy retirement

`python3 tools/development/r253_retirement_gate.py` presently reports **31 selected source behaviors passing and two valid mature-language behaviors blocked** in strict wide mode:

1. **Floating-point environment query** (`fpgetround`) — mature `kru build` compiles it; the strict wide IR32 emitter rejects the opcode.
2. **Nominal aggregate field access** — mature `kru build` compiles a representative struct construction/field-access program; the strict wide source path rejects it.

Those are explicit examples, **not an exhaustive list of missing features**. Full aggregate and FFI calling conventions, generalized register spilling, complete ownership transfer/cleanup, IEEE-754 state and exceptions, accurate DWARF/parameter locations, CPU feature multiversioning and fallback validation, cross-generation QEMU/physical-hardware verification, generalized optimizations, and native self-bootstrap are **not proven feature-complete on the wide-only path**. QEMU executables were not present in this environment; no CPU model compatibility claims beyond baseline code-selection inspection are made.

`kru build` still calls the mature compiler path. `ssa-wide-native` never hides a legacy fallback. The R253 retirement audit **always exits nonzero**, even if its selected samples eventually pass, until a separately comprehensive parity gate exists. Do not delete the mature compiler from this release.

## 6. Build, tests and reproduction

```sh
# In the extracted release root. Requires Linux x86-64, GNU as/ld.
sh tools/development/rebuild_r253.sh

python3 tests/r253/test_ssa_identity_cache.py
python3 tests/r253/test_ir32_mutation_fuzz.py
python3 tests/r252/test_shared_codegen.py
python3 tests/r252/test_wide_hardening.py

# Deliberate red gate; exit code 1 is expected.
python3 tools/development/r253_retirement_gate.py

./kru ssa-wide-native examples/your_project.kru project.elf
```

The exact benchmark inputs, measured medians, p95s and generated sizes are in `benchmarks/r253/timings.csv`. The full and compact release archives include SHA-256 manifests for clean-extraction integrity verification. Never use a smoke-audit pass or a smaller ZIP as a justification for dropping a functional mature compiler feature.
