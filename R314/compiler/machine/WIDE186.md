# R186 native wide-source parsing and typed comparison contract

The production compiler (`kru-wide180`, embedded as a hash-pinned binary in the `kru` CLI) is freestanding x86-64 assembly. No Python, C, LLVM, external assembler or linker runs during compilation of Kru programs. Developer build and testing tools are separate.

## Changes

- Decimal literals are scanned with checked unsigned 64-bit multiply/add. A literal outside the supported type or outside `u64` is rejected rather than truncated. `i32` and `i64` support their minimum signed value under a direct unary minus. `u32` accepts the full 0..2^32-1 range.
- The Machine CONST opcode still carries a signed 32-bit immediate. Larger `i64`/`u64` constants are constructed at compile time using the original 64-bit typed shifts and OR operations over nonnegative 16-bit digits. Zero digits avoid needless ORs. The existing optimizer runs automatically after full verification. This adds no new mandatory runtime library.
- Native source now accepts bounded `else if` chains (depth <=64), with ordinary `if`, `else`, nested loops and function calls.
- `!=`, `<=`, and `>=` lower to a typed comparison and a boolean complement. Both operands are evaluated exactly once.
- An additional Machine opcode **37** supplies unsigned `u32` less-than, with matching type verification, emitter, native constant folding, and dead-value handling. Invalid type witnesses are rejected. This avoids interpreting the high bit of a `u32` as a sign bit.

## Explicit limits

The mature `build`/`fast-build` narrow compiler still uses its existing HIR/SSA representation; its precise capacity-triggered fallback activates the wide compiler only for supported wide-source programs. The wide source compiler has 4095 records/function, 65535 total records/module, 256 functions/module, and an 8192-value dataflow verifier bound. The supported type family remains `i32`, `u32`, `i64`, `u64`, and `isize`/`usize`; there is no first-class source `bool`, `u8`, `u16`, `f64`, array/pointer, struct ABI, writable globals, or universal CPU multiversioning yet.

The baseline executable instruction profile targets Linux x86-64 with SSE2; QEMU tests are supplied but were not executed for this release. The shipped native CLI is still not PIE; emitted wide programs are position-independent. Checksums/pins enforce local consistency but are unsigned and are not a publisher-authentication mechanism.

## Regression gate

Run `tests/r186_native_wide_source.sh` after rebuilding the pinned CLI and backend, followed by `tests/r185/native_multifunction.sh`, `tests/r184/automatic_wide_fallback.sh`, `tests/r183/native_source_growth.sh`, `tests/r182/native_optimizer.sh`, `tests/r180/native_source_wide.sh`, `tests/r180/differential_scalar.sh`, `tests/r181/native_check.sh`, and `tests/r180/check_baseline_isa.sh`. The new suite checks full-width signed/unsigned boundaries, 32-bit unsigned ordering, comparison truth tables, `else if`, interprocedural execution and literal overflows.
