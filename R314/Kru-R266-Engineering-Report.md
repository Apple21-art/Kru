# Kru R266 — Internal Flat Aggregate Parameters

**Release status:** incremental, rebuilt and tested. **Not Kru v1.** The mature compiler remains the production `kru build` implementation; strict wide-native mode does not silently fall back to it.

## Implemented in assembly

R265 scalar-replaced locally constructed flat nominal structs, but function signatures containing `p:Point` were rejected. R266 adds `compiler/machine/wide266_aggregate_params.S` and integrates it into the source signature scanner, formal binding, and expression-call staging.

1. A recognized flat nominal parameter is expanded into its independently typed scalar fields at signature scan time, with an explicit 16-*flattened*-argument per-function limit. The existing `KRMAC178`/IR32 scalar argument transport is used; no new unverifiable aggregate wire format is introduced.
2. Each formal field receives its own typed Machine virtual register. The callee binds these fields under a single exact-named immutable local of the required nominal type, using the R265 field map. The frontend still rejects unsupported bare aggregate scalar reads.
3. A caller can pass an existing local of the same nominal type by value, including forwarding a formal parameter to another function. Arguments are evaluated before consecutive typed MOV records and a CALL; the existing scalar argument verifier and Machine IR pipeline remain in use.
4. The argument collector rejects wrong nominal types (even if fields match), scalar/aggregate mismatches, missing or excess arguments, aggregate-owner parameters, and flattening beyond 16 scalar arguments. Unsupported constructs fail before executable publication.
5. Struct names conflicting with built-in scalar type names (`i8`, `u8`, `i16`, `u16`, `i32`, `u32`, `i64`, `u64`, `bool`, `f64`, `buffer`, `isize`, `usize`) are now rejected at declaration. This removes an ambiguous name-resolution edge case.

The implementation is GNU x86-64 assembly, not a C/LLVM/Python runtime or a textual source rewrite. `--baseline` remains available, and the existing CPU-adaptive code paths are unaffected.

## Deliberate boundaries

- **Internal Kru-to-Kru calling convention only.** The compiler scalarizes nominal arguments into scalar slots; it does not claim to match the external System V aggregate classification ABI or support FFI aggregate imports/exports.
- A struct argument must currently be an existing matching nominal local, not an inline `Point{x:...,y:...}` temporary or an arbitrary aggregate expression.
- Nominal aggregate **returns remain unsupported** in the strict path. A valid `make()->Point` witness works in the mature compiler and is explicitly rejected by the strict compiler.
- Struct nesting, ownership-bearing fields, wide source/CFG record migration, general register spilling, ownership/unwinding parity, aggregate DWARF location descriptions, automatic loop vectorization, QEMU cross-generation testing, and native self-hosting remain outstanding.

## Tests completed

- `tests/r266/test_aggregate_parameters.py`: **2,334 assertions**: 111 valid program cases with independent exit/stdout oracles; 16 invalid source classes in both adaptive and forced-baseline compilation; 256 deterministic source mutations; selected byte-identical staged SSA → IR32 → ELF replay; source-to-source mature differential where supported.
- Direct smoke tests for `sum(p:Point)`, mixed scalar/struct parameters, nested forwarding, `f64` + integer fields, and the exact 16-flattened-slot boundary.
- `tests/r265/test_flat_aggregates.py`: **1,673 assertions**; prior negative witness updated to valid-but-unsupported aggregate returns.
- `tests/r260/test_symbol_index.py`: **159 assertions** and `tests/r261/test_hash_hardening.py`: **125 assertions**, each with a still-unsupported return witness rather than the now-supported struct-parameter witness.
- Inherited CPU feature dispatch (R255), AVX bulk memory (R256), IEEE modes and NaNs (R254), SSA and IR32 control-flow, 3,200 malformed IR packet corpus (R253), large IR record and arena checks, ownership-related migration tests, and allocator parity have also been rerun successfully. Four early archived tests initially had executable-permission errors in the extracted reference binaries; they passed after restoring their archive executable flags. The larger all-suites command reached its time limit, so suite completion is based on the separately finished runs, not a falsely claimed uninterrupted batch.
- `tools/development/r266_retirement_gate.py` checks local struct parity, internal by-value struct parameter parity, and mature-only struct return behavior. It **intentionally exits 1**.

## Performance and footprint

Default rebuilt native compiler: **131,792 bytes**. Rebuilt public CLI: **44,904 bytes**, unchanged from R265. R266 adds a reserved `4 * 16 * KRU_MAX_FUNCTIONS` bytes of BSS for per-flattened-argument nominal markers (262,144 bytes at the default 4,096 functions). Unused pages need not be committed. This is not a guaranteed reduction in peak RAM.

Paired interleaved medians of 30 measured executions after three warmup pairs, including process startup, output publication and a separate exit-result check (same host, no CPU pinning):

| Source | R265 | R266 | Notes |
|---|---:|---:|---|
| Tiny scalar | 0.575 ms | 0.607 ms | Both return 7 |
| 200 scalar locals | 0.617 ms | 0.578 ms | Both return 7 |
| Local flat `Point` | 0.485 ms | 0.498 ms | Both return 7 |
| Struct parameter | Rejected | 0.407 ms | R266 returns 7 |

The differences among already-supported tiny workloads are noisy and not grounds for a universal speedup or regression claim. This release primarily expands correct language coverage.

## Retirement policy

Do not remove the mature backend or redirect unsupported features into hidden fallbacks. The strict replacement is still missing multiple important capabilities, so the R266 gate exits failure. Build with `sh tools/development/rebuild_r266.sh`, test with `python3 tests/r266/test_aggregate_parameters.py`, and compile with `./kru ssa-wide-native source.kru executable.elf`.
