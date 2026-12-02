# R58 Codex implementation addendum — native scalar 64-bit semantics

**Status: bounded implemented subset of Revised 6; original Codex remains normative.** This document describes changes to the current implementation, **not** a declaration of full-language conformance.

### Implemented type spelling

`i32`, `i64`, and `u64` are accepted function parameter, return, and optional local binding annotations. In this revision, one function is monomorphic in one of these three types. The function's unannotated `let` / `var` initializer and integer literals inherit that width. Cross-type source calls and mismatched annotations are errors; implicit narrowing/promotion is never silently performed.

### Signed and unsigned arithmetic

`i64`: modular add/sub/multiply; truncated-toward-zero signed divide and remainder; full-width bitwise operations; arithmetic right shift; signed relational compare and equality. `u64`: modular add/sub/multiply; unsigned divide and remainder; full-width bitwise operations; logical right shift; unsigned relational compare and equality. Both reject zero denominators and shift counts outside `[0, 63]` with a native code-101 panic. The signed `-2^63 / -1` and remainder analog also panic.

### Integer literals

Token digits with optional validated single `_` separators are accepted in decimal/hex/octal/binary, with a full 64-bit carry-checking scanner. The i64 low endpoint is admitted only in negated literal form. u64 negative literals are prohibited. A wide literal is encoded through bounded signed low and upper halves and a 64-bit add in the current fixed-width instruction format.

### Canonical intermediate representation

Existing `KRHIR037` / `KRSSA037` and `KRMACH31` prefixes remain to preserve the actual native pipeline. New HIR scalar codes are `2=add64`, `3=sub64`, `9=eq64`, `24=constant upper32 << 32`, `25=mul64`, `26=slt64`, `27=and64`, `28=xor64`, `29=or64`, `30=shl64`, `31=sar64`, `32=sdiv64`, `33=srem64`, `34=ult64`, `35=shr64`, `36=udiv64`, `37=urem64`. An HIR high-half constant has exactly zero source register bytes. SSA validates the operands and dominance and remaps expanded operators to the native Machine vocabulary. i32 multiplication continues to use its existing 32-bit normalization; `i64`/`u64` multiply skips that normalization.

Machine opcode additions are `24=slt64`, `25=constant upper32 << 32`, `26=and64`, `27=xor64`, `28=or64`, `29=shl64`, `30=sar64`, `31=sdiv64`, `32=srem64`, `33=ult64`, `34=shr64`, `35=udiv64`, `36=urem64`. Existing machine add/sub/mul/eq opcodes 2/3/4/9 are reused. New constant and binary instructions participate in CFG liveness and definite-assembly checks; upper-half literals have no phantom input dependencies.

### Remaining generalization requirements

A true Codex-wide type system requires per-value typed HIR and SSA nodes with a canonical type table, value/pointer provenance, expanded register and instruction index widths, machine legalizer and target ABIs, integer conversion rules, floating-point register classes and NaN semantics, aggregate layout, memory SSA and aliasing, full generics/traits, lifetime and ownership validation, BigInt/BigFloat integration, vector/tensor lowering, and native library linking. R58 **does not** claim these are finished.

### Source capacity

R58 raises the frontend to **16 source functions** from R57's 12; arguments remain limited to 12 per function and 255 total HIR records. This limit is still too small for a general compiler toolchain.
