# Kru Codex Revised 6 — R58.13 signed compile-time integer addendum

**Status:** incremental tested implementation for four existing integer scalar types; does not supersede the normative Codex outside this subset.

A top-level `const NAME: i32 := comptime { expression }` or `const NAME: i64 := comptime { expression }` evaluates the initializer under checked signed 64-bit arithmetic and rejects a final value outside the declared type. Negated literals include signed minima, provided the magnitude is directly negated. Signed `/` and `%` truncate toward zero, reject divisor zero and the signed 64-bit minimum divided by `-1`. Signed right shifts are arithmetic. Signed left shifts reject negative operands, shifted-out bits and sign overflow; counts must be less than 64. Constant references are type-checked to prevent silent signed/unsigned reinterpretation.

Unsigned constant declarations and untyped layout/comptime contexts continue to evaluate nonnegative integers with checked unsigned arithmetic. All compile-time expressions remain pure, finite, and subject to the source-stage depth and scalar/type limits. No runtime storage, pointer or aggregate semantics are introduced by this addendum.

See `R58_13_ENGINEERING_REPORT.md`, `R58_13_LANGUAGE_GUIDE.md` and `tests/r58_13/run.sh` for implemented boundaries and executable evidence.
