# Kru R250 — Wide CFG semantic parity, compiler migration report

**Base:** original R249 working kit. **Production implementation:** freestanding x86-64 GNU assembly, Linux syscalls, native executable emission. **Status:** incremental feature migration; legacy-retirement gate is **BLOCKED**.

## Purpose

The user's goal is a single wide, unified compiler that can replace and **remove** the old backend once feature parity, resource scaling, ABI, ownership, optimizer, debug, and startup/throughput checks pass. Deleting the legacy backend at R249 would break valid source programs. R250 therefore closes an observed semantic gap, adds strict release gating and preserves the working baseline rather than claiming a completed replacement.

## Implemented in R250

1. `compiler/machine/wide246_native_ir32.S`: lazy on-demand reverse predecessor graph used by wide Machine verifier when an IR value is not provably initialized by its entry-prefix bitmap or same-basic-block epoch. It follows every sequential, conditional and unconditional predecessor and requires a definition on *all* paths before entry. The proof uses a visited set for loops and cannot accept uninitialized values from untrusted IR32 input. The extra `mmap` occurs only on the slow join proof path, reserving 13 bytes per total record for branch links, visited flags and work stack. No fixed 16K record table was added.
2. Native x86-64 lowering and typed verification of opcode **12** (signed `i32 < i32`) and opcode **24** (signed `i64 < i64`), returning normalized i32 Boolean. The code emits baseline `cmp` / `setl`, not a host ISA-specific instruction.
3. `tests/r250/test_cfg_wide_parity.py`: optimized SSA/wide-native ELF vs ordinary Kru build for 150 seeded source programs, 25/100/300-join stress functions, two malicious definite-assignment IR32 packets; compares observable exit status and stdout.
4. `tools/development/r250_retirement_gate.py`: a failing-by-design retirement check. It compares independently compiled executables, and refuses to authorize backend deletion while documented full-language features remain absent from wide lowering. The test has **five passing and four blocked** feature groups.
5. Native public CLI version R250, `tools/development/rebuild_r250.sh`, engineering report, reproducible benchmark samples and integrity manifest.

## Verification results

| Suite | Observed result |
|---|---|
| R250 CFG/wide differential | 155 groups pass (150 seeded, three large CFG, two failing malformed inputs) |
| R249 source-to-SSA-wide parity | 67 groups pass |
| R248 recursion / scalar f64 | 144 groups pass |
| R247 wide call graph | 348 groups pass |
| R246 wide arithmetic / loops / 150K records | Pass (500 integer cases, 96 loops, wide records, malformed rejection) |
| R244 large CFG / SSA repair | 43 groups pass |
| R243 widened native | 19 matrix groups pass |
| R242 IR32 / arenas | Pass (221 malformed packet rejections) |
| R236/R237 SIMD differential | 43,829 executions pass |
| R205 SysV ABI/DWARF | 64 checks pass |
| R217 owner/move/cleanup | 272 checks pass |
| R228 memory/buffer view oracle | 2,800 executions pass |

The R250 source parity tests additionally compare 25, 100, and 300 sequential `if/else` joins; all generated native programs returned the same results as the ordinary backend.

## Paired compilation benchmarks

**Host:** Linux x86-64 VM. 30 measured runs per configuration after six warmups, shuffled interleaving. Values include executable generation and compiler/CLI process startup. The R249 SSA-wide compiler rejects the merge and loop cases, so the ordinary R249 build is the working baseline for those two rows. All values are in milliseconds.

| Source | R249 SSA-wide median | R250 SSA-wide median | R249 ordinary `build` median |
|---|---:|---:|---:|
| Tiny | 0.636 | 0.636 | 1.876 |
| Recursion | 0.592 | 0.623 | 1.934 |
| `if/else` merge | Rejected | 0.586 | 1.751 |
| Loop with accumulator | Rejected | 0.589 | 1.755 |

Small changes between already-supported programs are in the noise; this is **new feature coverage**, not an overall runtime-performance claim. An extra 25/100/300-join compilation stress run yielded about 0.01/0.11/0.30 s for SSA-wide versus about 0.00/0.10/0.31 s for ordinary build (single observed runs, not stable benchmark estimates). The new executable did not require a larger CPU ISA than x86-64-v1.

## Legacy retirement gate (current result)

```
PASS    basic i32
PASS    branch value merge
PASS    loop carried update
PASS    recursive call
PASS    typed f64 arithmetic
BLOCKED buffer read/write
BLOCKED owned buffer
BLOCKED libm sqrt
BLOCKED console output
Legacy retirement gate: 5 pass, 4 BLOCKED.
```

Additional untested full-parity requirements include aggregates and external SysV ABI, arbitrary GPR/XMM allocation/spilling, generalized SSA/PHI and ownership semantics, IEEE edge cases, debug/line tables, optimization output quality, cross-generation CPU execution and bootstrap. Passing this small feature gate alone would NOT justify deleting the legacy sources.

## Exact user-facing commands

```sh
sh tools/development/rebuild_r250.sh
./kru ssa-wide-native example.kru example.elf
python3 tests/r250/test_cfg_wide_parity.py
python3 tools/development/r250_retirement_gate.py  # nonzero exit is expected
python3 benchmarks/r250/compare.py --reference-root /path/to/extracted/R249
```

**Do not remove the old compiler yet.** R250 does not support general buffer/ownership/libm/console source constructs through the wide path, and it still inherits narrow SSA graph limits upstream of IR32. There is no hidden legacy fallback inside `ssa-wide-native`; unsupported programs reject safely. `kru build` retains the mature compiler so existing Kru projects keep working.
