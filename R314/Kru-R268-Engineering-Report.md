# Kru R268 — Strict Native Nominal Composition

**Date:** 2026-11-17  
**Status:** tested incremental compiler release. **Not Kru v1.** Mature `kru build` preserved, strict SSA-wide mode has no hidden mature fallback.

## Implemented in native GNU x86-64 assembly

1. **Nominal results as nominal by-value arguments:** `take(make(5))` now works when `make` returns a one-field nominal type and `take` expects the exact same nominal type. `ws268_collect_nominal_result` validates the callee's declared nominal type, grants the scoped one-use call permission, stores the resulting typed scalar virtual ID in the caller's staged argument array, and returns the single flattened argument count. Multiple such arguments and nested recursive calls are supported. This uses R266's existing checked internal scalarized call ABI; it is **not** an external aggregate ABI.
2. **Direct returns of a one-field struct literal:** `ret P{x:expr};` is type-checked against the exact nominal return declaration. The code validates the field spelling and scalar expression type, then uses the existing scalar Machine IR return opcode and cleanup path. Constructors of different nominal types and wrong/missing fields are rejected.
3. **Immediate field projection:** `make(5).x` allows the returned nominal to be consumed only through its declared field name. A bare `make()` in a scalar expression, a wrong field, and a nominal value passed to an incompatible parameter still fail closed.

Files changed: `compiler/machine/wide266_aggregate_params.S`, `wide267_scalar_returns.S`, `wide180_source.S`, `wide179.S`. Added `wide268_nominal_composition.S`, `tests/r268/test_nominal_composition.py`, `tools/development/rebuild_r268.sh`, and `tools/development/r268_retirement_gate.py`. Updated the public native driver's version, resource metadata, and documentation. The production compiler remains assembly only; Python is test and packaging tooling.

## Verification

- **R268 direct composition suite:** 2,735 assertions, including 140 valid source programs (10 focused, 130 deterministic generated), 11 invalid-source classes, and 256 deterministic source mutations. Checks mature vs strict observable results where supported, portable baseline mode, staged SSA→IR32 exact ELF replay on selected programs, runtime exit codes/stdout, compiler crash status, and no partially published executable on rejection.
- **Inherited R267/R266/R265 aggregate suites:** 2,777 / 2,334 / 1,673 assertions respectively, all passed. The historical R267 test whose negative witness rejected a direct inline return was changed to a different invalid witness (mismatched nominal), matching the legitimately expanded feature set.
- **Older inherited tests:** R242–R259 suites through the SSA remap profiles were observed to pass. Separate R261–R267 suites passed. The long combined run reached its execution time limit during R260; the two expensive R260 index scripts were not counted as freshly completed R268 results.
- **Malformed IR32 corpus:** R253 mutation suite processed 3,200 packets: 3,082 rejected, 118 valid accepted; zero observed crashes or timeouts. This is not exhaustive proof of safety.
- **Retirement gate:** three previously supported aggregate examples and three new composition examples match mature output `7`; the mature compiler accepts a two-field nominal return that the strict backend rejects. The gate deliberately returns exit status 1.

### Existing-code compatibility and benchmarks

Five R267-supported sample programs (scalar, two-field local struct, by-value struct parameter, one-field return, and one-field return forwarding) produced **byte-identical generated ELFs** under R267 and R268. For 25 measured runs following five warmups, individual compile medians in milliseconds (R267 → R268) were scalar 1.050→0.920, flat 0.681→0.693, by-value 0.698→0.785, one-field return 0.677→0.714, forwarding 0.711→0.696. These small differences are noisy; **no general speedup is claimed**. Compiler executable size was 131,792 bytes at default budgets after rebuilding; the extra source logic fits within the existing linked page footprint.

## Known architectural blockers

- **Multi-field / nested nominal returns:** require an explicit multi-value or sret ABI, HIR/SSA aggregate value transport and ownership-aware cleanup. R268 rejects them rather than dropping fields or replaying a call for each field.
- **External SysV aggregate ABI and FFI:** integer/SSE classification, register-pair vs memory returns, alignment, mixed float/integer fields, variadic interfaces, unwind/debug metadata, and ABI compliance are not established.
- **Old source limits:** 16-bit source value IDs, 32,767-record-per-function ceiling and older CFG/def-use formats still exist despite larger direct IR32 capabilities.
- **General GPR/XMM register allocation, spilling, ownership and unwinding, DWARF parity, cross-generation QEMU tests, general auto-vectorization, full self-hosting** remain unfinished or insufficiently verified.

Do **not** remove or silently fall back to the mature compiler. A valid single-field optimization is not proof of complete language or ABI parity.

## Commands

```sh
sh tools/development/rebuild_r268.sh
python3 tests/r268/test_nominal_composition.py
python3 tests/r267/test_scalar_nominal_returns.py
python3 tools/development/r268_retirement_gate.py  # must return 1
./kru ssa-wide-native program.kru program.elf
./kru ssa-wide-native program.kru portable.elf --baseline
```
