# Kru R267 — Strict Native Single-Field Nominal Returns

**Status:** rebuilt, tested incremental native backend release. **Not Kru v1. Legacy `kru build` remains the mature production path.** Unsupported constructs in `ssa-wide-native` fail closed; none are silently compiled by the legacy path.

## Implemented directly in native x86-64 assembly

R266 supported scalarized local flat structs and internal by-value struct *parameters* but rejected nominal struct return types in signature scanning. R267 adds `compiler/machine/wide267_scalar_returns.S` and integrates it into the native signature scanner, `ret` statement handling, call-expression guard and aggregate-local initializer.

- A nominal return is accepted **only if the declared struct has exactly one supported scalar field (`i32`, `u32`, `i64`, `u64`, `bool`, or `f64`)**, does not contain ownership-bearing `buffer`, and the function is not `main`. The exact nominal type ID is stored in compiler-only per-function metadata. The actual field uses the **same verified scalar Machine IR CALL/RET ABI** as its scalar type (including `f64`), with no added runtime descriptor or invented external ABI.
- `ret local;` requires an existing local of exactly the declared nominal type. `ret function(args);` can forward an exact-match one-field nominal result, including recursive calls. Scalar-typed `ret local.field;` is **not** accepted as a nominal return.
- `let local := returning_function(args);` receives the scalar result in a fresh SSA/Machine virtual register and reconstructs one nominal local with exact type identity. A later `let copy := local;` retains by-value field semantics.
- A dedicated one-use permission flag blocks nominal-return CALLs in ordinary scalar expressions, scalar parameters, binary operators, and deferred calls. It is cleared during evaluation of the call's arguments, preventing nested nominal-return calls from being misclassified as scalar values.
- An implicitly synthesized zero return is not allowed for nominal results; missing `ret` is rejected. Multi-field/narrow-integer nominal returns and unsupported inline-return constructors continue to reject without producing an ELF.
- The implementation uses GNU assembly for the native compiler and generated x86-64 machine code. No LLVM, C runtime, Python runtime, hidden mature backend fallback, or VM is introduced.

### Architecture and safety limits

This is **a narrow internal Kru-to-Kru ABI**. Single-field aggregates are eligible because their runtime representation is exactly the field's scalar representation. The scheme must **not** be extrapolated to multi-field aggregates, nested structs, owned fields, C/SysV aggregate classification, sret pointers, DWARF aggregate locations, or externally visible FFI. A complete aggregate-aware HIR/SSA and ABI pass remains required.

The prior source frontend still has 16-bit record IDs and the 32,767-per-function record ceiling. There is still no complete general spilling system, self-hosting verification, full ownership/unwinding equivalence, or general loop auto-vectorizer. Existing CPU-adaptive POPCNT/BMI/AVX2/AVX-512 bulk-memory paths and portable fallbacks remain unchanged.

## Evidence

- **New R267 suite:** `tests/r267/test_scalar_nominal_returns.py` — **2,777 assertions**. Covers **140 valid programs** (12 focused, 128 deterministic generated), **19 invalid-source cases**, **256 deterministic source mutations**, strict/adaptive and baseline execution, scalar `i32`, `i64`, `u64`, `bool`, `f64`, recursive forwarding, source vs mature observable behavior where supported, and byte-identical staged SSA → IR32 replay on selected programs.
- **Inherited suites:** 30 historical Python scripts from R242 through R266 were executed successfully, including **R266's 2,334 aggregate-parameter assertions**, R265's 1,673 flat-aggregate assertions, CPU/AVX, SSA capacity, IR32 boundary and verifier tests.
- **Malformed IR32:** R253 deterministic corpus completed: **3,200 packets**, **3,082 rejected**, **118 accepted as structurally valid**, **zero observed compiler crashes or timeouts**. This is a corpus result, not a proof against every possible malformed input.
- **Retirement gate:** `r267_retirement_gate.py` confirms parity for local structs, struct params and one-field returns; confirms mature accepts a valid two-field struct return that strict rejects; then **intentionally exits 1**.

## Footprint and performance

- Native compiler `kru-wide180`: **131,792 bytes** (unchanged from R266).
- Public CLI `kru`: **44,912 bytes**, reflecting updated version text (R266 was 44,904 bytes).
- A **16,384-byte** maximum default BSS reservation is added for the per-function nominal return-kind table (`4 * KRU_MAX_FUNCTIONS`). It is compiler-only and is not emitted in generated executables; BSS reservation does not imply the full range becomes resident RAM.
- Three R266-supported sample workloads (tiny scalar, local flat aggregate, aggregate argument) produced **byte-identical generated ELFs** between R266 and R267. A new one-field return case, previously rejected, compiles and executes with status 7.
- Timing pairs on tiny programs fluctuate with host and filesystem/cache conditions. No general speedup is claimed; this release is about correctly extending the language and guarding the nominal/scalar boundary.

## Rebuilding and validation

```sh
sh tools/development/rebuild_r267.sh
python3 tests/r267/test_scalar_nominal_returns.py
./kru ssa-wide-native program.kru program.elf
./kru ssa-wide-native program.kru portable.elf --baseline
python3 tools/development/r267_retirement_gate.py  # intentionally exits 1
```

The compiler itself is assembly-native. Python is used only for development tests, release generation, and measurements.

## Unresolved retirement criteria

Full multi-field aggregate returns, external ABI layout/classification, nested aggregates, general 32-bit source/CFG migration, general register allocation/spilling, ownership/unwinding, DWARF parity, broad auto-vectorization, cross-generation CPU/QEMU execution, and self-hosting must all be implemented and tested before `kru build` can be replaced. **Do not delete the mature backend because this subset passes.**
