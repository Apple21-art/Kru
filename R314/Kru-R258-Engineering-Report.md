# Kru R258 — Configurable SSA Graph Capacity and Native Backend Regression Hardening

**Date:** November 17, 2026  
**Base:** R257 full native working kit  
**Status:** Verified incremental release, **not** final language/ABI parity  
**Legacy retirement:** **BLOCKED**; keep the mature `kru build` path.

## 1. Native implementation

R258 modifies the actual GNU x86-64 assembly compiler (`compiler/machine/wide223_ssa.S` and `wide229_ssa_blocks.S`) to provision SSA graph capacity from a rebuild-time resource profile. The earlier sizes were fixed at 131,072 SSA nodes, 524,288 edges and a 131,072-entry reaching-definition memo table. The new `tools/development/rebuild_r258.sh` accepts `--ssa-nodes` and `--ssa-edges` with validated options:

| Profile | SSA node upper bound | SSA edge upper bound | Suggested SSA commit ceiling |
|---|---:|---:|---:|
| Standard/default | 131,072 | 524,288 | 16,384 KiB |
| Expanded (example) | 262,144 | 1,048,576 | 32,768 KiB |
| Large (example) | 524,288 | 2,097,152 | 65,536 KiB |

Node-capacity choices: 131072, 262144, 524288. Edge-capacity choices: 524288, 1048576, 2097152. Combinations are individually bounded but need not match the examples. `KRU_SSA_BUDGET_KIB` remains a separately enforced, strict commit ceiling. Graph node and edge mappings reserve VA without immediately committing every page; 64 KiB blocks use `mprotect` on demand. **The memo/hash mapping has an address-space and accounting cost that grows with selected node capacity.**

### Critical regression fixed while expanding capacity

The reaching-definition memo table has *two independent lookup paths*. The initial configurable implementation updated `r223_lookup` while leaving `r229_find_exit` with the old `shr eax,15` hash shift. This made valid branch joins fail at 262,144 nodes even though standard-profile builds passed. Both paths now use the same assembler-validated capacity-dependent shift:

| Table size | Hash shift |
|---:|---:|
| 131,072 | 15 |
| 262,144 | 14 |
| 524,288 | 13 |

The existing epoch and collision probes are retained. Invalid table sizes are rejected during assembly so no unbounded initial bucket or non-power-of-two probing table can be used.

No C compiler, LLVM, GC, Python runtime, VM, JIT, or new generated-ELF dependency was added. `--baseline` and existing runtime CPUID/XGETBV/ERMS selection remain intact. Python appears only in the tests and release packaging.

## 2. What this does **not** lift

This does **not** grant an unrestricted IR or source frontend. The mature source stage has a separate record budget; the strict SSA→typed-IR lowering still has its **32,767 local-record per-function limit**, and other intermediate tables have additional caps. A multi-function source stress with hundreds of mutations per function failed at the earlier source-stage record limit before reaching the enlarged graph budget. This is a real outstanding limitation, **not** proof that the larger configured graph budgets can be exhausted by ordinary source programs. R258 establishes safe configurability and verifies multiple compiled profiles; it does not claim that the full theoretical capacity is attainable end to end.

Nominal structs, aggregate field access, complete SysV aggregate/FFI ABIs, ownership in the replacement path, general register interference/spilling, full DWARF/unwind parity, QEMU cross-CPU validation, general SSA loop auto-vectorization, self-hosted bootstrap, and exhaustive ISA profitability tuning remain unfinished.

## 3. New tests

`tests/r258/test_capacity_profiles.py` — **39 checks**, building three real freestanding native compiler variants from source assembly in temporary locations. It validates executable return codes for scalar, branch, loop, function call, and 700-mutation sources; byte-identical ELF output across configurations; byte-identical exported SSA graphs; stable native compiler file size; and assembly-time rejection of six invalid budget values.

`tests/r258/test_arithmetic_oracles.py` — **640 native execution checks** from 320 deterministic test cases spanning signed and unsigned 32/64-bit operations, boundary values, arithmetic wrapping, shifts, comparisons, quotient, remainder and bitwise operators. An independent Python oracle computes the expected value for tests only; **both** mature and strict native executables must return 97, or the test fails. The runtime and compiler remain assembly-native.

**New test total:** 679 executed checks (39 + 640).

Inherited R242–R257 suites rerun on the default R258 build:

- R242 native IR32 arenas/canonical round-trip, source capacity, malformed packets — passed.
- R243 large-record wide native, debug and replay matrix — 19 groups passed.
- R244 allocator compatibility and large CFG boundary tests — passed (43 CFG groups).
- R248 recursive FP and tail-call tests — 144 groups passed.
- R249 SSA/WIDE source parity — 67 groups passed.
- R253 SSA cache — 304 checks passed; IR32 mutation corpus — **3,200 packets, 3,082 rejected / 118 valid, zero observed crashes or timeouts**.
- R254 IEEE migration — 86 source differential and 45 malformed-IR checks passed.
- R255 CPU adaptivity — 1,020 checks passed.
- R256 AVX2/AVX-512 bulk memory — 811 checks passed.
- R257 ERMS/OS gating and shared checked byte access — 39 checks passed.

These executions substantiate compatibility in the **tested configurations**; they cannot prove the absence of all bugs or full language-feature parity.

## 4. Size and performance findings

The native compiler file is **131,792 bytes** in each tested SSA capacity configuration, including the default. The public R258 CLI is **44,944 bytes**. For the selected capacity-profile programs, the generated ELFs are byte-identical across all three configurations. No new runtime dispatch or generated-code footprint cost was introduced by SSA graph configurability. This release is an upper-bound/memory-provisioning improvement, **not** a demonstrated compile-speed improvement.

In the rerun of inherited R253 tests, the 300-branch stress case measured a median **2.895 ms** over seven runs; the generated ELF is **51,326 bytes**. This is a current-host observation, not a broad before/after R257 comparison. Peak RSS and actual exhaustion of enlarged node/edge budgets were not separately proven in this release.

## 5. Reproduce

```sh
# Default, minimal conventional profile
sh tools/development/rebuild_r258.sh

# Larger graph budget, same native assembly-only compiler pipeline
sh tools/development/rebuild_r258.sh \
  --ssa-nodes 262144 --ssa-edges 1048576 --ssa-kib 32768

python3 tests/r258/test_capacity_profiles.py
python3 tests/r258/test_arithmetic_oracles.py
python3 tests/r253/test_ir32_mutation_fuzz.py
python3 tools/development/r258_retirement_gate.py   # EXPECTED status 1
```

The production `kru build` compiler remains preserved. The retirement gate deliberately returns **1**, even if the selected checks pass, because full replacement parity has not been established.
