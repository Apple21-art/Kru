# R250 native wide-SSA migration: CFG definite assignment

## What changed

The existing R248 source verifier used a function-entry prefix bitmap and a per-basic-block epoch for register initialization. That was safe but rejected valid SSA-lowered joins when an output register was defined independently on both predecessors.

R250 adds a **lazy reverse-CFG must-definition proof** to the assembly-only wide native backend (`compiler/machine/wide246_native_ir32.S`). The fast prefix and local-block checks remain O(1). When those checks fail, the compiler builds predecessor links from validated BRZ/JMP targets and considers all incoming paths, including fallthrough edges. A source is safe only when every reverse path encounters a definition before reaching function entry. A raw IR32 packet receives the same check: the compiler does not trust source provenance. Scratch storage maps 13 bytes per total Machine record only if a join requires proof. An unknown or uninitialized source still fails closed.

Also added opcode 12 (signed i32 less-than) and opcode 24 (signed i64 less-than) to type verification and baseline x86-64 scalar code generation. The returned comparison is an i32 Boolean. Signed and equal-width checks are preserved.

## Usage

```sh
sh tools/development/rebuild_r250.sh
./kru ssa-wide-native example.kru example.elf
python3 tests/r250/test_cfg_wide_parity.py
python3 tools/development/r250_retirement_gate.py  # deliberately nonzero until full parity
```

## Deliberate scope limits

This change is not a complete register allocator, arbitrary-PHI optimizer, external FFI, heap/buffer/ownership lowering or general typed vectorizer. The production `kru build` remains pinned to the older backend; the sole-backend retirement gate is RED. Do not delete old sources or silently substitute the legacy backend in `ssa-wide-native`.
