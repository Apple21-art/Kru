# Kru R254 — IEEE-wide Migration, Strict IR Verification and Retirement Blocking

**Status:** Native Linux x86-64 assembly compiler working release. **Not complete Kru v1. The mature compiler is not retired.** No LLVM, C compiler, Python VM, JIT or GC is used to compile Kru or execute generated programs. GNU `as` and `ld` build the compiler. Host Python is used solely for development tests, comparisons, packaging and audit.

## Implementation

R254 continues from the actual R253 kit, without replacing the verified SSA pipeline, disabling its proofs or switching to the mature emitter. Changes in `compiler/machine/wide246_native_ir32.S` add 15 native IR32 opcodes: `55`, `76`–`79`, `90`–`95`, `98`–`101`. These cover both directions of raw f64/u64 bit reinterpretation, 64-bit signed and unsigned float conversions, IEEE bitwise nextUp/nextDown, total-order and classification predicates, and SSE2 MXCSR state access/updates.

* **Verifier:** Exact source/destination types and unused-field zero requirements are checked before any code emission. The dataflow predecessor proof recognizes all 15 new destination-generating operations, avoiding valid join rejection without relaxing the all-path initialization requirement. Source compilation remains SSA/IR32 mediated.
* **Stateful floating-point environment:** MXCSR get/set RC and get/clear flags use native `stmxcsr`/`ldmxcsr`, preserve unrelated bits and restore the stack. Bad rounding selectors return status 101.
* **Conversion safety:** `trunci64` recognizes the sole valid `INT64_MIN` sentinel and rejects NaN, infinity and all other out-of-range values. `truncu64` rejects negative nonzero, NaN, infinity and values >= 2^64. `-0.0` converts to zero. Conversion traps reuse the existing cold status-101 thunk rather than duplicating error code at each site.
* **Bit preservation:** `f64bits` and `bits64` operate on exactly the original 64 bits, including negative zero and signaling/quiet NaN payloads. `nextup64`/`nextdown64` preserve NaN bit patterns. The totalOrder key uses an unsigned monotonic mapping and does not rely on host FP comparisons.
* **CPU compatibility:** New code uses baseline x86-64/SSE2 instructions. There is no AVX, BMI, POPCNT or runtime C-library dependency in newly emitted instructions.

The 64-bit unsigned-to-double conversion inherits the mature R202 jammed-half algorithm, whose fully specified behavior is round-to-nearest-even. Complete all-rounding-mode equivalence is not established. The experimental FP environment does not model x87 controls, exception unmasking, or arbitrary software rounding. The wide backend's shared trap message differs from mature's silent invalid-conversion exit; this remains observable parity work, not a silently accepted mismatch.

## R254-specific tests

`python3 tests/r254/test_ieee_migration.py` passed **86 real source-level differential execution cases** and **45 malformed typed-IR32 rejection checks**. The differential corpus contains the eight inherited R208 IEEE cases, totalOrder CSE, R208 MXCSR flag/rounding test, R218 sqrt-rounding test, four valid and four invalid rounding-mode selectors, i64 round trips and fractional/trap boundaries, u64 high-bit conversions, maximum unsigned rounding, valid unsigned truncation and out-of-range/NaN traps. Every selected program is compiled with `kru build` and `kru ssa-wide-native`; successful executions compare return codes, stdout and stderr. Invalid conversion traps assert status 101 (the known diagnostic mismatch is explicitly excluded). Selected programs additionally require byte-identical direct SSA and explicit `emit-ssa-machine`→`emit-ir32`→`wide-native` ELF output.

Malformed mutations cover all 15 migrated opcodes, modifying destination IDs, unused right operands or immediates. All 45 were rejected without publishing output executables. This is deterministic regression evidence, not a guarantee that every possible malformed packet or runtime input is safe.

### Inherited suites run against R254

| Suite | Result |
|---|---|
| R253 SSA identity cache | 304 passed |
| R253 IR32 packet mutations | 3,200 examined: 3,082 rejected; 118 valid accepted; zero observed compiler crashes/timeouts |
| R252 hardening | 1,815 checks passed |
| R252 outlined bit-count/CFG | 313 checks passed |
| R251 migration | 381 checks passed |
| R250 CFG/SSA parity | 155 passed |
| R249 SSA wide integration | 67 passed |
| R248 recursive float/ABI smoke | 144 passed |
| R247 large calls and malformed IR | 348 passed |
| R242–R246 IR32, large CFG and native 150K-record tests | Passed; see individual suite logs and scripts |

Two inherited negative tests previously expected `fpgetround` to be unsupported. They now use a real unsupported operation, `linux_syscall(39)`, preserving their fail-closed purpose rather than counting new functionality as failure.

## Paired compiler timing (this container host)

Whole compiler process measured from process startup to successful executable publication. Each case: five warmups then 21 measured runs per version. The R253 compiler is the unmodified R253 release; medians are in `benchmarks/r254/timings.csv`.

| Program | R253 median | R254 median | Generated ELF |
|---|---:|---:|---:|
| Tiny | 0.9031 ms | 0.6695 ms | 354 B, byte-identical |
| Recursive | 0.8243 ms | 0.6833 ms | 919 B, byte-identical |
| 100 joins | 1.8993 ms | 1.7276 ms | 17,326 B, byte-identical |
| 300 joins | 2.9634 ms | 3.0422 ms | 51,326 B, byte-identical |

These small timing differences are sensitive to scheduling and measurement noise. R254 claims **no statistically established general compile-speed improvement** over R253. The large SSA folding regression fixed in R253 remains fixed and generated bytes were identical across all four established programs. The native compiler grew from 119,504 B (R253) to 123,600 B (R254) while adding new operations. The first-party CLI is 44,928 B. No new permanent heap cache was added for IEEE lowering; the 4KiB compiler size step is a deliberate functionality/footprint trade-off.

## Retirement gate

`python3 tools/development/r254_retirement_gate.py` reports **44 selected source behaviors passed, one blocked, zero invalid samples**. The explicit blocked sample is nominal `struct` construction/field access: mature `kru build` compiles it, but the strict source HIR/SSA parser currently fails before IR32 emission.

**The gate always exits 1.** Passing a handful of programs is not a proof of feature completeness. Full HIR/SSA source grammar, wider record/virtual IDs end-to-end, general allocation/spilling and actual ABI/FFI, full ownership/memory/lifetime parity, comprehensive IEEE behavior, DWARF/unwind semantics, CPU multiversion/fallback tests and native bootstrap remain unresolved or insufficiently verified. QEMU cross-generation execution was unavailable on this host. The production `kru build` entry point therefore still uses the preserved mature backend; `ssa-wide-native` remains independently strict.

The old backend **must not be deleted** until a comprehensive, reproducible source-feature, ABI, optimizer, ownership, debugger, CPU and bootstrap readiness gate passes. This work should be continued in subsequent architectural migrations; it is not defensible to declare full compiler completion on R254 evidence.

## Reproduce

```sh
sh tools/development/rebuild_r254.sh
python3 tests/r254/test_ieee_migration.py
python3 tests/r253/test_ssa_identity_cache.py
python3 tests/r253/test_ir32_mutation_fuzz.py
python3 tests/r252/test_wide_hardening.py
python3 tests/r252/test_shared_codegen.py
python3 tools/development/r254_retirement_gate.py  # RED deliberately
./kru ssa-wide-native your_program.kru your_program.elf
```
