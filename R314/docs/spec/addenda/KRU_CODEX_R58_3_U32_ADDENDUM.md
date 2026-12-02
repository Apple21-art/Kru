# Revised 6 Codex implementation addendum — R58.3 native u32

This describes the **implemented bounded native subset** and does not supersede Revised 6's broader normative semantics.

- `u32` is an unsigned four-byte scalar; full source range `0..2^32-1`, zero-extended in the current GPR machine representation.
- Literal suffix `u32` is case-sensitive and selects full unsigned 32-bit range validation. Negative `u32` literals are invalid.
- `+ - *` wrap modulo `2^32`; bitwise operations and `<<` retain the low 32 bits. `>>` is logical. Shift count must lie in `[0, 31]`. Invalid dynamic shifts, divide/remainder by zero, and dynamic out-of-range casts trap at status 101.
- `u32` comparisons are unsigned; signed and unsigned integer operations cannot be mixed implicitly. `cast<T>(expr)` checks range for each pair among currently supported `i32`, `u32`, `i64`, `u64`.
- Optimizers must preserve checked runtime exceptions even when the computed value is otherwise dead. The native machine emitter now treats checked divide/remainder/shift as effectful for this purpose.
- HIR 38 → Machine IR 37 is the current dedicated checked logical-shift-right-u32 lowering. This is **not** the general typed IR architecture of the full Codex.

**Open architecture requirements:** versioned typed HIR and SSA with wider IDs; canonical type IDs, PHI and call typing, type layouts, memory SSA, ownership proofs, floats and extended numeric families, object ABI, arrays/slices/structs/generics, portability, GPU, and proof of sustained throughput/performance. Not implemented by this addendum.
