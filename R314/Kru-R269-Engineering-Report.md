# Kru R269 — Checked Inline Nominal Constructor Arguments

**Date:** 2026-11-17  
**Status:** Tested incremental assembly-native release; **not a complete Kru v1**. The strict wide backend retains no deliberate hidden fallback to the mature compiler. Legacy retirement remains blocked.

## Implementation

R268 supported passing an existing local `Point` by value to another Kru function, but rejected `sum(Point{x:3,y:4})` in its strict source path. R269 adds `compiler/machine/wide269_aggregate_literals.S` and routes an unresolved aggregate argument identifier into it from `wide266_aggregate_params.S`. The code is GNU x86-64 assembly with no C/LLVM/Python in the compiler.

The constructor handler:

1. Resolves the constructor name against the **exact expected nominal parameter type**; other type names reject.
2. Checks a 1–16-field flat aggregate and the overall 16-slot flattened internal call limit *before* creating any result staging.
3. Parses fields in their written order, checking exact names, repeated-field bits, declared scalar tags, and complete coverage.
4. Evaluates each field expression **once** and retains its typed virtual ID in a stack-local staging array indexed by its declared field ordinal.
5. Copies the staged IDs into the outer call's argument slots in **declaration order**, independently validating flattened signature head/continuation slots and each scalar tag.
6. Preserves expected expression type and outer call metadata across nested function/constructor calls. The assembled Machine-IR call, SSA/IR32 transport and executable CPU selection remain the established verified paths.

The implementation does not introduce global process state in generated programs. It only uses compiler-stack temporaries and existing bounded type metadata. Invalid constructions fail without partial executable publication.

**Example:**

```kru
struct Point { x: i32, y: i32 }
fn add(p: Point) -> i32 { ret p.x + p.y; }
fn main() -> i32 { ret add(Point{y: 4, x: 3}); }
```

This returns 7 in `ssa-wide-native`, `--baseline`, staged SSA→IR32 replay, and the updated release's normal `build`. The unmodified R268 strict build rejected this source. The unmodified R268 `build` also rejected the direct-literal witness, while the rebuilt R269 `build` accepts it; this is **not** evidence of complete legacy-vs-wide parity, and the new source form is tested independently against expected behavior. Ordinary mature-supported local-struct cases still compile unchanged.

## Correctness verification

- **R269 targeted test suite:** 1,472 checks; new cases include reverse-order and 16-field constructors, multiple by-value parameters, nested constructor/ordinary calls, mixed `f64` and integer fields, booleans, side-effect-once behavior, 90 randomized arithmetic oracles, invalid-source rejection, baseline CPU compatibility, staged IR32 byte equality, and 256 deterministic source mutations without observed compiler signals or partial ELF publication.
- **All 32 inherited Python test scripts in `tests/r242` through `tests/r268`:** passed in this development build. These cover the earlier IR32/large-CFG path, SSA capacity and remapping, CPU/AVX adaptation, IEEE scalar behavior, old aggregate operations, resource checks, and a dedicated 3,200-packet IR32 mutation corpus (zero observed crashes/timeouts). Test counts overlap historical suites and do not establish exhaustive safety.
- **Existing supported-source codegen:** R268 and R269 produce byte-identical ELFs on six paired samples (scalar, local aggregate, aggregate parameter, one-field return, nominal composition, and loop). Runtime exit codes match.
- **Retirement gate:** first verifies six existing mature/strict agreement witnesses, confirms the new constructor operation independently, and deliberately exits 1 because two-field aggregate results are still accepted by mature but rejected by strict.

## Footprint and timing

| Metric | R268 | R269 | Notes |
|---|---:|---:|---|
| Native compiler binary | 131,792 B | 135,888 B | One 4 KiB linked-page increase |
| Public CLI binary | 44,912 B | 44,920 B | Version string updated |
| Example ELF, scalar | 347 B | 347 B | Byte-identical |
| Example ELF, by-value aggregate argument | 439 B | 439 B | Byte-identical |

Benchmarks in `benchmarks/r269/paired.json` include 5 warmups and 25 paired/interleaved end-to-end runs per compiler. Medians across the six preexisting example programs range from 1.20–1.40 ms in this environment, with small mixed differences. **No general compile-time speed improvement is claimed.** New functionality adds one page to the native compiler image; generated code for preexisting programs remains unchanged on measured examples.

## Still blocking v1 and legacy retirement

- **Multi-field aggregate returns and aggregate-valued expressions:** require a real multi-value or indirect-result transport through HIR, SSA, Machine IR and native calls. Do not replay calls to synthesize missing fields.
- **External SysV aggregate ABI:** integer/SSE classification, register pairs, memory returns, layout/alignment and FFI interoperability are not established.
- **32-bit source and CFG migration:** source Machine records still encode 16-bit register and function IDs with a 32,767-record-per-function frontend ceiling, despite larger direct IR32 capacity.
- General spilling and multi-class register allocation, complete owner cleanup/unwind semantics, DWARF/debugger parity, generalized auto-vectorization, QEMU CPU-generation validation and native self-hosting remain incomplete or unverified.

The strict backend continues rejecting unsupported operations rather than routing them to the mature implementation. **Do not remove the legacy backend or declare Kru v1 complete.**

## Commands

```sh
sh tools/development/rebuild_r269.sh
python3 tests/r269/test_aggregate_literal_args.py
python3 tools/development/r269_retirement_gate.py  # exits 1, intentionally
./kru ssa-wide-native program.kru program.elf
./kru ssa-wide-native program.kru baseline.elf --baseline
```
