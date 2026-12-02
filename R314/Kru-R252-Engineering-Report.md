# Kru R252 — Strict Wide-Native Hardening, Branch Proofs and Compact Code

**Status:** working incremental native release; the mature backend is preserved.
**Retirement gate:** deliberately RED despite 31/31 selected behavioral samples passing.
**Build:** Linux x86-64 baseline native assembler with direct ELF emission; no LLVM/C/Python at compiler or executable runtime.

## 1. Concrete changes in the source

The modifications are in `compiler/machine/wide246_native_ir32.S`, `compiler/machine/wide251_buffer_snippets.S`, and the first-party native driver. This release continues the R251 SSA -> typed IR32 -> x86-64 path, not a parallel replacement compiler.

| Component | R252 change | Safety/correctness rationale |
|---|---|---|
| Typed scalar arithmetic | Added signed/unsigned 32-/64-bit value tags to the same-width ALU validation and lowering, including unsigned `<`, `u32/u64` division and remainder | Exact source/destination width checks and full-width arithmetic; cannot accidentally treat `u32` as signed `i32` |
| Checked shifts | Signed arithmetic versus unsigned logical right shifts; left shifts, all with explicit count bounds | Negative counts and counts >= width trap with status 101, rather than silently using the low 5/6 x86 count bits |
| Rotations | Added 32-/64-bit ROL/ROR with intentional wrapping of counts | Distinct from checked shift rules, with strict operand/reserved-field checks |
| Bit counts | Baseline-ISA SWAR POPCNT and guarded BSF/BSR CTZ/CLZ for `u32/u64`; zero returns the full bit width | Avoids requiring POPCNT, BMI, AVX or other newer extensions; handles the zero-input undefined behavior of BSF/BSR explicitly |
| Checked integer diagnostics | Single optional cold error routine copied once per checked-integer executable | No SIGFPE on zero divide or signed MIN/-1; complete diagnostic on stderr and exit 101 instead of duplicating full error code for every operation |
| CFG must-definition verification | The predecessor checker recognizes every new unary bit-count definition, including PHI-lowered branch paths | Fixes a real false rejection of initialized values at if/else merges without accepting missing definitions |
| Optional bit-count outlining | At >=3 static uses for each large SWAR POPCNT, or >=6 for each shorter CTZ/CLZ, emit one relocation-free helper and 5-byte calls | Eliminates duplicated code when worthwhile. Single/rare uses are kept inline to avoid call overhead and small-program size regressions |
| CFG proof bookkeeping | Four-byte visit epochs; one-time allocation of predecessor structures only on hard joins | Avoids clearing the entire visited graph on every proof; 32-bit stamp wrap explicitly resets the table |

All untrusted IR32 operands, reserved fields, register types and CFG/initialization constraints are checked before executable publication. Invalid packets are rejected and do not create a new executable. This is not an assertion that arbitrary malicious inputs have been exhaustively proved safe.

### Reproduced CFG defect

A valid IR packet with `popcnt32` defining the same destination on both branch paths was rejected at the join before the fix. The corrected verifier accepts it and separately rejects the almost-identical packet with a missing definition on one path. The `tests/r252/test_shared_codegen.py` suite covers all six new unary bit-count opcodes in both forms.

## 2. Verified regression evidence

| Suite | Completed result |
|---|---:|
| `tests/r252/test_wide_hardening.py` | 1,815 counted assertions |
| `tests/r252/test_shared_codegen.py` | 313 counted checks |
| R251 targeted feature suite | 381 passed |
| R250 CFG parity | 155 passed |
| R249 SSA/native parity | 67 passed |
| R248 recursion/floating point | 144 passed |
| R247 native call and IR packet suite | 348 passed |
| R246 native tests, including 150,001 records | Passed |
| R244 large CFG and allocator parity | 43 CFG groups; 16 allocator pairs passed |
| R243 capacity/debug/parity | 19 groups passed |
| R242 IR32 arenas and round trips | Passed |
| R252 source retirement smoke audit | 31/31 passed; **retirement remains blocked** |

The 1,815 targeted counts include 614 source-level differential runs (status, stdout and stderr), 40 byte-identical staged IR replays, 269 valid raw-IR semantic cases, 34 malformed raw packets, and 400 deterministic mutated-packet executions. Some categories overlap and are not 1,815 distinct programs. The additional outlining suite covers 144 combinations of function, count and data value, valid branch-merge proofs, fail-closed missing definitions, and a size-regression criterion. Python is used only for tests, benchmarking, and packaging.

The earlier suites include preserved legacy-path tests; they are **not** blanket evidence of full sole-wide-backend language parity or full CPU compatibility.

## 3. Measurements and footprint

Benchmark harness: `benchmarks/r252/compare.py --r251 <r251-kit>/kru`, 6 warmups and 30 measured per supported mode, subprocess wall-time inclusive of startup and ELF creation. The table is the actual paired result on this host. Short workloads suffer scheduling noise; do not interpret sub-0.1-ms differences as real wins.

| Source | R251 wide median | R252 wide median | R252 executable |
|---|---:|---:|---:|
| Tiny return | 0.7331 ms | 0.6851 ms | 354 B |
| Recursive helper | 0.7129 ms | 0.7121 ms | 919 B |
| if/else merge | 0.6127 ms | 0.6215 ms | 401 B |
| Signed division | 0.5605 ms | 0.5587 ms | 492 B |
| Unsigned u64 division | Unsupported | 0.5734 ms | 482 B |
| Checked shift | Unsupported | 0.6125 ms | 475 B |
| `popcnt64` | Unsupported | 0.6008 ms | 477 B |

For a representative *ten live, dependent* `popcnt32` sequence encoded directly as typed IR32, the **R252 pre-outlining** generated executable occupied **1,277 bytes**; selective outlining emits **874 bytes** for identical results, saving **403 bytes (31.6%)**. R251 cannot compile the bit-count program via wide-native, so this is a before/after R252 experiment, not a comparison against R251. A single occurrence remains inlined and unchanged in size. The outlining uses normal RIP-relative calls and returns with no dynamic relocations or external libraries.

**Compiler binary footprint:** native wide compiler 115,408 B in R251 versus 119,504 B in R252 (+4,096 B, 3.5%); public CLI 44,944 B versus 44,952 B (+8 B). Added language coverage and optimization logic cost code size in the compiler itself. The default resource profile reserves virtual address space for 512 functions, 4 MiB input, 8 MiB output, 4,096 locals, 32 KiB string literals and 16 MiB SSA staging. Zero-filled `.bss` reserve is **not** the same as physically resident RAM. Automatic growth of every bounded data structure has not been implemented.

**300-join bottleneck attribution:** seven measured samples gave ~298.86 ms for `ssa-wide-native` versus ~293.17 ms for `emit-ssa-machine`, ~0.95 ms for IR32 serialization and ~0.81 ms for native IR32 lowering. This bottleneck sits primarily in the source/SSA stages. The wide emitter optimizations do not solve it. Actual figures and p95s are stored in `benchmarks/r252/timings.csv`.

## 4. Known remaining weaknesses and scope boundaries

- **Still bounded:** configure higher supported capacities with `rebuild_r252.sh`, but the default compiler does not dynamically grow all source/SSA/metadata resources. Some native ABI, compiler debug and vreg maxima remain architectural limits.
- **Not full v1 parity:** complete aggregate/FFI ABI, generalized register spilling, all buffer I/O/view semantics, ownership across function boundaries, IEEE floating point corner cases, DWARF, CPU multiversioning, cross-CPU/QEMU execution, optimizer equivalence and native self-bootstrap are not proved on the sole wide path.
- **Performance:** the source SSA 300-join stress test is ~300 ms and is an active performance problem; generated-function runtime throughput has not been comprehensively benchmarked across CPUs.
- **Portability:** executable format uses Linux syscalls and x86-64 instructions. No ARM, Windows or macOS support is implied. Baseline ISA was selected by inspection, not exhaustively measured under QEMU/old Intel/AMD hardware.
- **Adversarial assurance:** 400 mutated packets, malformed field checks and a small differential sample are strong regression evidence, but neither memory safety nor freedom from all edge cases is formally established.

`kru build` remains on the mature backend. `ssa-wide-native` is strict (no hidden legacy fallback). **Retirement requires comprehensive feature parity, ABI, ownership, debug, optimization, bootstrap and CPU regression gates, not just the 31/31 smoke suite.**

## 5. Build and reproduce

```sh
sh tools/development/rebuild_r252.sh
python3 tests/r252/test_wide_hardening.py
python3 tests/r252/test_shared_codegen.py
python3 tests/r251/test_feature_migration.py
python3 tools/development/r252_retirement_gate.py # expected exit 1, even if all 31 samples pass
./kru ssa-wide-native examples/your_project.kru your_project.elf
```

The last command is illustrative; use the path to an existing Kru source file. Compilation/execution are genuinely native assembly/machine code. Host-side Python scripts are not part of generated programs.
