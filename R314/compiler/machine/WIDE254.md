# R254: strict wide-native IEEE migration and retirement gate

The `ssa-wide-native` source-only command lowers verified SSA to typed IR32,
validates the resulting record graph, and emits a standalone Linux x86-64 ELF.
It NEVER falls back to `kru build`. The mature `kru build` path remains the
production compatibility reference while full-language parity is incomplete.

New native IR32 opcodes:

| Opcode | Semantics | Result |
|---|---|---|
| 55 | `f64bits(u64)` / `bits64(f64)` exact bit reinterpretation | f64 / u64 |
| 76 | `float64i64(i64)` signed 64-bit to binary64 via SSE2 | f64 |
| 77 | `trunci64(f64)` checked truncation; invalid -> exit(101) | i64 |
| 78 | `float64u64(u64)` high-bit split, R202 jammed-half algorithm | f64 |
| 79 | `truncu64(f64)` checked truncation; invalid -> exit(101) | u64 |
| 90 / 91 | `nextup64` / `nextdown64` bitwise IEEE successor | f64 |
| 92 | `totalorder64` bitwise totalOrder key comparison | i32 |
| 93 / 94 / 95 | isnormal / issubnormal / iszero | i32 |
| 98 / 99 | MXCSR get/set RC (0..3); invalid setter -> exit(101) | i32 |
| 100 / 101 | MXCSR get/clear sticky flags (bits 0..5) | i32 |

Every new opcode has exact destination/source tag and zero-reserved-field
checks and is recognized by the full-CFG definite-assignment predecessor
proof. All new emitted instructions work on baseline Linux x86-64 SSE2; no
AVX, BMI or POPCNT dependency. On source failure, no executable is published.

`fpgetround`, `fpsetround`, `fpflags`, and `fpclearflags` are effectful and
preserve unrelated MXCSR fields. Checked FP conversions share a cold
exit(101) thunk already used by R252's checked integer operations. Raw bit
reinterpretation preserves NaN payloads and negative zero exactly. `nextup`
and `nextdown` are pure bit transforms, not exception-raising `nextafter`.

`float64u64` retains the R202 jammed-half rounding behavior, which is
specified for the default round-to-nearest-even environment. Full directed
rounding correctness for every conversion, exception masks/traps and x87
state are not established. This is not a cross-platform software FP runtime.

Diagnostics differ for invalid conversions: mature native executables return
101 without stderr while strict IR32 uses a shared cold error message.
Parity testing matches exit status on traps but does not hide this
observable difference when deciding whether retirement is authorized.

This release does NOT support the full source grammar through HIR/SSA:
nominal aggregate construction/field access rejects in the strict source
bridge. General register spilling, aggregate SysV FFI, ownership equivalence,
DWARF parameter and unwind parity, comprehensive floating-point semantics,
CPU multiversioning/fallback QEMU execution and self-hosting are also unproven.
The retirement gate deliberately exits 1 regardless of smoke-suite success.

Rebuild: `sh tools/development/rebuild_r254.sh` (GNU as/ld)
Test: `python3 tests/r254/test_ieee_migration.py`
Gate: `python3 tools/development/r254_retirement_gate.py` (RED expected)
