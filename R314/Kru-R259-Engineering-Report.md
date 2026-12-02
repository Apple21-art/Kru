# Kru R259 — SSA Remap Capacity and Correspondence Audit Hardening

**Date:** November 17, 2026  
**Baseline:** Kru R258 native working kit  
**Status:** Verified incremental native compiler update; **NOT complete language parity**.  
**Legacy retirement:** **BLOCKED**. The mature `kru build` remains intact.

## Finding and fix

R258 introduced selectable SSA graph profiles of 131,072, 262,144 and 524,288 nodes. However, the older strict SSA-definition-to-Machine-register rewrite (`compiler/machine/wide227_ssa_lower.S`, `--ssa-lower`) still reserved a **fixed 524,292-byte** node-ID map, sufficient for only `0..131072`. Higher SSA node IDs in expanded profiles could overwrite the adjacent first-definition bitmap and tag workspace, potentially causing silent corruption or an invalid compilation.

R259 replaces that fixed allocation with `(R223_MAX_NODES+1)*4` bytes, deriving both the reservation and the metadata table offsets from the **same build-time capacity constant**. The rest of its memory allocation remains as before. R259 also tightens the independent post-lowering verifier: it checks each recorded SSA node handle against the current verified node count before dereferencing either the node or the remapped register table. These changes modify **native GNU x86-64 assembly**, not an external rewriting frontend. The `R259_LAYOUT_PROBE` and `R259_BAD_NODE_TEST` assembler-only test hooks are disabled in release builds.

| Profile | SSA nodes (maximum) | Remap bytes | Temporary remap + scratch reservation |
|---|---:|---:|---:|
| Standard | 131,072 | 524,292 | 5,836,800 bytes |
| Expanded | 262,144 | 1,048,580 | 6,361,088 bytes |
| Large | 524,288 | 2,097,156 | 7,409,664 bytes |

**Memory note:** These are virtual address reservations, not measurements of resident memory. Physical memory depends on touched pages and workload. The remap workspace is only mapped when `--ssa-lower` uses it. The standard build does not increase its reserved size relative to R258, and no new runtime code is linked into generated ELFs.

## Verification

`tests/r259/test_ssa_remap_profiles.py`: **120 passing checks**. Three different real assembly compiler builds; layout probes run during native compilation; six programs through regular and forced-baseline `--ssa-lower` per profile (36 compiled/executed cases); exact generated-ELF and exit-status identity across profiles; invalid source rejection without publishing an executable; and malicious SSA node-handle fault injection in each profile. The injected fault returns ordinary compiler error status 2 and creates no ELF (rather than crashing).

Inherited suites rerun with R259 native compiler:

- R227 SSA-def/use-to-Machine lowering — **89 checks passed**.
- R242 native IR32 arenas and clean failure boundaries — passed.
- R243 native wide, high-record count and debugging — **19 groups passed**.
- R244 allocator parity and CFG limits — **43 CFG groups plus allocator pairs passed**.
- R248 recursive FP — **144 groups passed**.
- R249 source SSA/wide parity — **67 groups passed**.
- R253 SSA identity-cache — **304 checks passed**; malformed IR32 mutation corpus — **3,200 packets** (3,082 rejected, 118 accepted as valid, zero observed crashes/timeouts).
- R254 IEEE strict backend — **86 source differential cases and 45 malicious packet rejects passed**.
- R255 CPU adaptivity — **1,020 checks passed**.
- R256 bulk AVX2/AVX-512 safety — **811 checks passed**.
- R257 CPU probe and checked-access outlining — **39 checks passed**.
- R258 SSA-capacity tests — **39 checks passed**; independent arithmetic oracle — **640 native runs passed**.

## Footprint and performance

The default `kru-wide180` native compiler is **131,792 bytes**, the same as R258. The standard profile's remap reservation is unchanged. Executable outputs from five paired R258/R259 `--ssa-lower` samples are **byte-identical**. Median end-to-end compile times (40 measurements per build after five warmups) stayed approximately **0.57–0.72 ms** on the test host and varied in both directions; no general speedup is claimed. The exact measured results are in `benchmarks/r259/measurements.json`.

The change fixes a safety/capacity issue for expanded graph profiles; it does not remove the source frontend record cap or the strict per-function SSA record limit. Not all of the expanded maximum graph capacities are reachable from ordinary source programs because those other constraints remain.

## Rebuild and reproduce

```sh
sh tools/development/rebuild_r259.sh
python3 tests/r259/test_ssa_remap_profiles.py
python3 tests/r258/test_capacity_profiles.py
python3 tests/r258/test_arithmetic_oracles.py
sh tests/r227/native_ssa_lowering.sh
python3 tools/development/r259_retirement_gate.py  # expected failure; parity incomplete
```

For a large SSA graph build:

```sh
sh tools/development/rebuild_r259.sh --ssa-nodes 524288 --ssa-edges 2097152 --ssa-kib 65536
```

The retirement gate deliberately returns failure. Complete nominal aggregates, general register allocation/spilling, aggregate/FFI ABI parity, ownership and unwinding, comprehensive debugger parity, CPU-generation emulation, and self-hosted bootstrap remain unfinished. The new backend must not silently fall back to the mature compiler in strict modes.
