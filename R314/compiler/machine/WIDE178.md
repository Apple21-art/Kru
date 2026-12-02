# KRMAC178 — Versioned wide-register Machine IR prototype

**Status:** R178 developmental wire and compiler bridge, not a production Kru
source-language feature. The released source frontend/SSA/native Machine backend
remain byte-identical to R177/R175. No Python executes in normal `kru build`.

This is a real executable path: `wide_machine178.py` validates a wide Machine
program, computes fixed-point definite assignment and CFG liveness, colors
interfering **mutable** value identities into fewer than 254 narrow Machine
register slots with invariant scalar type witnesses, independently validates
that output using the R176 Machine checker, and invokes the existing native
`machine-build` emitter when `--build` is given.

## Little-endian wire format

| Component | Encoding | Notes |
| --- | --- | --- |
| Header | `8s magic="KRMAC178", u32 F, u32 N` | `F=1..256`, `N=1..65535` |
| Directory | `F * {u16 first, u16 length, u32 argc}` | Contiguous record regions, `length=1..511`, main argc 0 or 1, other argc 0..16 |
| Records | `N * {u8 opcode, u16 dst, u16 a, u16 b, u32 imm, u8 reserved=0}` | 12 bytes per record; branch `imm` is global record index |
| Type header | `8s magic="KRMTYP78", u32 F, u32 N` | Must match the exact header counts |
| Type witness, per function | `u8 ret, u8 params[16], u16 R, u8 tags[R], u8 high=0` | R=1..4096 in v1; unused parameter tags must be 0 |

Scalar witness tags are `0` for call-staging scratch and `1=i32`, `2=i64`,
`3=u64`, `4=u32`. The v1 bridge supports scalar INTEGER returns only. Pair,
SSE, memory-class returns, pointers, general aggregates and floating operations
are deliberately refused instead of being silently mislowered.

The 16-bit fields permit wide register identities, but **the v1 bridge caps the
type table at 4,096 slots per function**, and the original 511-record body limit
still applies. This is not a full 65,535-register native backend.

## Accepted operations

The initial, independently checked integer subset comprises:

- scalar constants `1`, `10`, `25`; copy `11` and bounded unary operations
  `52..59`, `61`;
- integer arithmetic, comparisons, bitwise operations and shifts with opcodes
  `2`, `3`, `4`, `9`, `12`, `14..16`, `19..24`, `26..30`, `33`, `34`, `36`;
- scalar `CALL=5`, `RET=6`, `JMP=7`, `BRZ=8`.

Other opcodes fail closed. The native backend remains responsible for typed
instruction legality, overflow/shift traps and ELF emission. The development
bridge never converts unknown floating, pair-return or vector instructions.

For calls, arguments occupy consecutive wide staging IDs. Exactly `argc`
`MOV` records must immediately precede the `CALL`. Stage IDs have tag 0 and
cannot escape the packet; their narrow colors are reserved at the upper end of
the 0..253 register bank. The call result is not allowed to alias staging.
This deliberately conservative reservation can reject some colorable programs.

## Safety and complexity contract

1. Check magic, exact input length, directory partition, all witness tags,
   nonzero reserved bytes, ABI arity and canonical call packet.
2. Build CFG from absolute targets; reject unreachable records in the initial
   implementation, and reject reads not definitely assigned on all paths.
3. Run backward fixed-point liveness. Interference includes all simultaneous
   inputs, live-in cliques, and definitions against live-out sets, including
   loop-carried values and branch joins. A per-register scalar type is fixed
   for the whole function.
4. Color into the existing narrow bank, keeping incoming ABI slots fixed and
   reserving outgoing argument slots. Stop with an explicit capacity error if
   no legal color exists; never truncate an ID.
5. Serialize canonical `KRMAC161`/`KRMTYP62`, run the separate R176 narrow
   semantic/definedness verifier, and publish atomically on success. A second,
   unchanged native stage validates types/ABI while emitting ELF.

Use bitset interference graphs and precomputed use counts to avoid pairwise
Python set-pair expansion; the bridge is nonetheless **development-only**. It
is not a substitute for a native wide-ID allocator, and it does not remove the
source-frontend's byte-sized HIR/SSA register cap.

## Usage

```sh
python3 tools/development/wide_machine178.py input.wmach output.machine
python3 tools/development/wide_machine178.py input.wmach output.elf --build --report /tmp/wide-report.json
python3 tests/r178/wide_registers.py
python3 tests/r178/cli_and_boundaries.py
python3 tests/r178/fuzz_wide.py
```

The independent test builder `tests/r178/wide_registers.py` documents how to
produce valid packets and contains worked call, branch, loop, arithmetic,
and wide-liveness fixtures. Valid 480-register inputs produce runnable native
ELFs, not merely successfully parsed files. See
`docs/R178-ENGINEERING-REPORT.md` for measured results and limitations.
