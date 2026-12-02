# Kru R271 — Bounded Two-Field Native Source Returns

**Release date:** 2026-11-17  
**Status:** Native feature migration verified for `wide-native`; **not** finished Kru v1. The legacy `kru build` remains intact. The retirement gate intentionally exits 1.

## 1. What R271 actually implements

R270 already had a checked direct-IR32 internal ABI (`RET_PAIR` opcode 110 and `CAPTURE_PAIR` opcode 111), with two raw scalar return values in RAX and RDX. R271 now connects normal Kru source parsing to that backend **in `wide-native` mode** for an exact subset: flat nominal structs with **exactly two supported scalar fields**.

Supported source forms in the new path include returning an existing struct local, direct struct constructor returns, forwarding through another function (including recursive calls), initializing a local from a two-field-returning function, reading either field of a returned value, and passing a two-field returned value into a compatible nominal parameter. Constructor fields are evaluated exactly once in written source order and returned in declaration order. The compiler preserves exact nominal identity rather than coercing a struct into a scalar. Inherited flat aggregate features, old scalar function calls, and type/ownership checks remain present.

The native parser emits checked, source-origin 12-byte records with explicit `RET_PAIR` and adjacent `CAPTURE_PAIR`. A new **native assembly adapter** performs bounded conversion of the compiler-generated KRMAC178 packet into a canonical typed `KRMIR242`/`KRMTYP42` packet, checking record and type-table bounds, string trailers, and computed output requirements before emission. The independent R270 **IR32 verifier** then checks operand types, result signatures, definite assignment, capture adjacency, branch targets, and ownership restrictions before machine code is emitted and before an ELF can be published. No C, LLVM, VM, Python runtime, or legacy-codegen fallback participates in the generated program.

**Important limitation:** This opt-in source route is `./kru wide-native`, not `ssa-wide-native`. The latter still rejects two-field returns because its separate HIR/SSA representation does not yet transport multiple results. This release does *not* claim that the SSA migration is complete. The direct IR32 verifier is not a substitute for completing source SSA.

## 2. Calling convention and type safety

- The first scalar return's bits occupy RAX; the second's bits occupy RDX. Both are captured after **one** native function call.
- The paired registers are the internal Kru ABI, **not** the external System V aggregate classification; there is no FFI guarantee.
- Two independent scalar virtual values are copied into fresh per-instance struct field values. Reassigning a copy does not mutate its source.
- Both value operands must be defined on all incoming paths, and returned values must match the declared field types.
- The parser rejects omitted, duplicate, unknown, wrong-typed fields, mismatched nominal identities, and unsupported three-or-more-field returns. `buffer`/owned aggregate-result transfer remains explicitly out of scope.
- The adapter is callable only for internally compiled source, in `wide-native` mode, not as an untrusted KRMAC input conversion shortcut.

This release supports x86-64 baseline compatibility for the return transport itself. Existing optional CPU-adaptive POPCNT/BMI, ERMS, AVX2, and AVX-512 bulk-memory paths and `--baseline` selection remain unchanged. The feature does not rely on APX. During development, a forward `.equ` multiplication was corrected to a baseline immediate multiply, preventing accidental APX-form encoding in the new source path.

## 3. Test evidence

- **2,255 new R271 assertions passed**: 65 randomized two-field local return programs, 25 generated direct constructor/returned-field programs, recursive and nested source cases, mixed f64/i64/u64 fields, conditional returns, two nominal types in one module, source-order side-effect witness (`AB`), 9 deliberately invalid classes, baseline builds, and 256 deterministically mutated source cases.
- **34 inherited R242–R270 Python scripts passed**, including **R270's 1,291 direct pair-IR32 assertions** and the **R253 3,200-packet malformed IR32 corpus** with no observed compiler crashes or timeouts. One R261 negative test now uses a three-field result because the old two-field return witness is newly supported in `wide-native`.
- Previous scalar and one-field programs produce **byte-identical ELFs** between untouched R270 and R271 in paired comparisons. Selected comparison builds produce the same observed exit codes.
- The new two-field witness was rejected by untouched R270 `--wide-native` and executed successfully by R271, returning 7. The sample's executable size is **437 bytes**.
- The R271 retirement gate verifies that `wide-native` succeeds, `ssa-wide-native` continues rejecting the same two-field source form, and three-field returns still reject. The gate returns status 1 by design.

## 4. Measured resource and speed behavior

Paired end-to-end compilation, interleaved across two compiler builds (40 measurements per version; including process startup and ELF generation). Measurements are noisy, so no general speedup is claimed.

| Existing source | Untouched R270 median | R271 median | Output |
|---|---:|---:|---|
| Tiny scalar | 0.643 ms | 0.615 ms | Byte-identical 371 B ELF |
| Scalar branch | 0.559 ms | 0.557 ms | Byte-identical 457 B ELF |
| One-field nominal return | 0.648 ms | 0.654 ms | Byte-identical 436 B ELF |

The default native compiler binary is **135,888 bytes** and the public CLI is **44,928 bytes**, unchanged from the linked-size allocation step in R270. This does **not** mean the new source assembly contains zero additional instructions; it means the executable remains within the same linked 4 KiB allocation/page-size bracket. The new two-field result uses no heap-allocated tuple. No system-wide RAM or throughput claim is warranted from these small compilation measurements.

## 5. Known limitations; no legacy retirement

Remaining architectural work still includes **multi-result HIR/SSA**, >2-field or memory-return aggregates, complete external System V FFI ABI and layout classification, 32-bit source/CFG records beyond 32,767, general physical-register allocation and spilling, complete ownership cleanup/unwinding, DWARF parity, general automatic vectorization and loop unrolling, cross-generation CPU testing (including actual QEMU/OS feature-state checks), and native bootstrapping/self-hosting. R271 does **not** close those issues. The mature compiler remains the production path for full language coverage, and the strict source SSA backend is still intentionally incomplete.

## 6. Rebuild and verify

```sh
sh tools/development/rebuild_r271.sh
python3 tests/r271/test_pair_source.py
python3 tests/r270/test_pair_return_ir32.py
python3 tools/development/r271_retirement_gate.py  # deliberate status 1
./kru wide-native program.kru program.elf
./kru wide-native program.kru baseline.elf --baseline
```

The source changes are in `compiler/machine/wide185_module.S`, `wide267_scalar_returns.S`, `wide268_nominal_composition.S`, `wide179.S`, and new `wide271_aggregate_pair_source.S` and `wide271_source_adapter.S`. ABI details are in `compiler/machine/WIDE271.md`.
