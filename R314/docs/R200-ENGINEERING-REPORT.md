# Kru R200 — integrated native integer optimization and safety

12 November 2026 · experimental Linux x86-64 compiler working kit

## What actually changed

1. The typed native optimizer marks power-of-two unsigned divisors using
   existing versioned, per-block constant facts, preserving mutation/CFG
   invalidation.
2. The x86-64 emitter lowers u32/u64 division into logical shifts, and
   remainder into bounded masks or shifts, with no DIV/IDIV on verified
   power-of-two paths.
3. A statically known zero divisor emits a jump to the shared status-101
   trap; nonconstant denominators retain their original runtime zero guard.
4. Native algebraic identity recognition now also handles 32-bit addition
   and subtraction by zero, preserving widths.
5. New independent-source differential tests cover u32/u64 arithmetic,
   64-bit high-bit denominators, mutable value invalidation, branches,
   loop backedges, call boundaries, and checked error exits.

The optimizing compiler and packaged public CLI are compiled from assembly.
The raw verified Machine protocol and all earlier native memory/buffer APIs
remain compatible. No new CPU instructions beyond x86-64-v1 were added.

## What was not implemented

Kru is not a unified wide HIR/SSA compiler yet. There is no full
interprocedural optimizer, general aggregate FFI, ownership/reclamation,
DWARF, target-aware multiversioning, ARM backend, or completed platform
qualification. QEMU cross-generation execution is not verified here.

Use `sh tools/development/rebuild_r200_native.sh` and
`sh tests/r200/native_strength_and_safety.sh` for reproduction. Full results
must be supplied by the actual running test suite, not assumed from this doc.

The ZIP SHA256SUMS is an unsigned integrity record and is not proof of a
publisher identity.
