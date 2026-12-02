# Kru R260 — Demand-Indexed Source Symbols and Lexical Locals

**Date:** November 17, 2026  
**Baseline:** R259 complete native kit  
**Status:** Verified incremental compiler release, **not finished Kru v1**  
**Legacy retirement:** BLOCKED; the mature production `kru build` is retained.

## Implemented in native x86-64 assembly

### 1. Fast large-module function resolution

`compiler/machine/wide260_function_index.S` adds a demand-created open-addressed FNV-1a symbol table to the **existing native source frontend**. It allocates via Linux `mmap` only after 64 function descriptors are present. Before that, the legacy linear lookup remains in use and allocates no additional table. Bucket entries hold the function ordinal + 1 (zero means empty), the table is a power of two with at most 50% occupancy at the configured function capacity, and collisions are resolved by comparing **the full identifier length and every byte**. A `main` declared after helper functions is handled without inserting nonexistent main descriptors during backfill. Exact duplicate names are rejected normally.

The default `tools/development/rebuild_r260.sh` function allowance is now **4096**, up from 512 in R259. This is a default build-profile change, not an increase to the binary wire format's 16-bit function IDs. Custom functions up to 65535 remain provisionable. The public driver is rebuilt from native assembly and updated to R260.

### 2. Fast lexical-local lookups with exact scope and ownership semantics

`compiler/machine/wide260_local_index.S` activates only after a function has 64 simultaneously active local bindings. It reserves a **single `(8192*8 + KRU_MAX_LOCALS*4)`-byte region via `mmap`** (80 KiB at the default 4096-local setting), with bucket heads, per-bucket generation tags and per-local collision-chain links. For smaller functions, native `ws_lookup` retains its existing linear behavior and no local-index region is allocated. Epochs keep later functions independent without clearing thousands of buckets.

The new lookup returns the most recent **exact-name** binding and checks the previous ownership tombstone before accepting a value read. When a lexical block or counted `for` scope exits, the source compiler pops local-index links in strict reverse order *before* shortening `ws_nlocal`. This restores outer shadowed bindings, removes unavailable loop indices and safely reuses local slots. The count-limit check on counted-for temporary locals now follows the configured `KRU_MAX_LOCALS` instead of a hardcoded 4096. Local hashes are masked to the local bucket count independently from function-index configuration; this was tested with the maximum 65535-function assembly profile.

The fault-injection-only assembler option `R260_FAIL_INDEX_ALLOC=1` forces an allocation failure at the new table creation points; tests verify failure without a generated executable. This symbol is **not** set in release builds.

Neither index changes the generated program's machine-code semantics or links a lookup runtime into the output ELF.

## Paired performance evidence

Two real assembly compilers—untouched R259 and R260—were built with the **same** 4096-function resource profile. For each source workload, 35 compilations were performed, discarding five warmups and taking the median of 30 measured runs. These timings include process startup and ELF publication. Expected process exit codes were checked and the generated ELFs were **byte-identical** between versions for every row. See `benchmarks/r260/measure.py` and `benchmarks/r260/results.json`.

| Source stress case | R259 median | R260 median | Measured speedup |
|---|---:|---:|---:|
| 50 trivial functions | 0.345 ms | 0.537 ms | 0.64× |
| 500 trivial functions | 1.178 ms | 0.731 ms | 1.61× |
| 2,000 trivial functions | 8.517 ms | 1.716 ms | 4.96× |
| 4,000 trivial functions | 36.529 ms | 2.907 ms | **12.56×** |
| 32 chained locals | 0.311 ms | 0.363 ms | 0.86× |
| 500 chained locals | 1.158 ms | 0.784 ms | 1.48× |
| 1,000 chained locals | 3.378 ms | 1.073 ms | 3.15× |
| 2,000 chained locals | 7.481 ms | 1.666 ms | 4.49× |
| 3,500 chained locals | 25.180 ms | 2.667 ms | **9.44×** |

**Interpretation:** The two sub-millisecond small-case readings fluctuate enough that they do not establish a general startup regression or speedup. These changes specifically address linear-search scaling for large declarations and lookups. They do not accelerate all Kru sources by 9–13×. `/usr/bin/time` single-run RSS measurements on these two largest stresses were 1,408 KiB before/after for 4,000 functions, and 1,152 KiB before versus 1,280 KiB after for 3,500 locals; small RSS readings vary with the host and do not imply a strict maximum.

**Compiler footprint:** The native `kru-wide180` compiler remains **131,792 bytes**; the updated public `kru` driver is **44,928 bytes**. The extra table memory is demand-allocated inside the compiler, not generated executables. Generated ELF size was byte-identical in the nine paired benchmark cases.

## Correctness evidence

- **159** R260 function-index assertions (`tests/r260/test_symbol_index.py`): threshold boundaries, main declared first or last, 4,096-function default maximum and clean over-limit rejection, deliberate FNV hash collisions, duplicate identifiers, 127-byte name, invalid names, baseline and strict public CLI, deterministic outputs, and explicit strict rejection of nominal struct field syntax.
- **89** R260 local-index assertions (`tests/r260/test_local_index.py`): local capacity/activation boundaries, nested lexical shadow restoration, reuse of local ordinals, multiple-function generations, counted-for loop-local visibility, deliberate local-name hash collisions, malformed-input rejection, and injected allocator failure with no partial executable.
- Real 65,535-function-maximum compiled profile correctly executed a 3,500-local program; an 8,192-local and 65,535-function compiled profile correctly executed a 6,000-local program. These capacity profiles demonstrate coexistence but not unrestricted program size.
- The inherited R259 remap suite **120**, R258 capacity **39**, and R258 independent arithmetic oracle **640** checks pass.
- Inherited R257 CPU **39**, R256 AVX **811**, R255 CPU **1,020**, R254 IEEE **131**, R253 SSA **304**, and R253 mutated IR32 **3,200** packet checks pass. Older R243–R249 suites run during development also pass (large CFG, recursion, allocator, SSA-wide parity).

### Security and failure behavior

The new indexes use full identifier equality; bucket collisions do not alias symbols. Local hash addresses are independently bounded by the local table size, even in the maximum function profile. Legacy scoping and moved-owner checks are preserved. `mmap` failures abort compilation through the existing closed failure path. Invalid test inputs and capacity overruns did not produce partial executables.

These tests do **not** prove the compiler is free of all memory-safety defects or adversarial denial-of-service vectors. The current hashes are deterministic FNV-1a, not cryptographic/hash-flooding-resistant.

## Outstanding architectural blockers: do not retire legacy

The strict wide backend still rejects nominal aggregate field access, including the source sample `struct P {x:i32,y:i32} ...`. The source frontend still caps a single function at 32,767 Machine records, the legacy total packet at 65,535 records and 16-bit IDs; the 32-bit IR32 transport alone does not remove these constraints. Full aggregate-aware HIR/SSA, general register allocation/spilling, complete SysV/FFI aggregate calling conventions, ownership and unwind parity, complete DWARF, automatic general SIMD vectorization, cross-generation QEMU CPU compatibility and self-hosting remain unfinished. Existing SSE2 fallback and CPU-adaptive paths are preserved, not newly extended by this release.

`tools/development/r260_retirement_gate.py` **must return status 1** after its selected positive checks. The production `kru build` is preserved and the strict path does not silently route unsupported source into the mature backend. **R260 is not a Kru v1 release.**

## Rebuild / tests

```sh
sh tools/development/rebuild_r260.sh
python3 tests/r260/test_symbol_index.py
python3 tests/r260/test_local_index.py
python3 tests/r259/test_ssa_remap_profiles.py
python3 tools/development/r260_retirement_gate.py  # expected exit 1

# Resource override example:
sh tools/development/rebuild_r260.sh --functions 8192 --locals 8192
```

Native compiler implementation: GNU x86-64 assembly and Linux syscalls. Python is used only for development tests, benchmarks, reports and packaging.
