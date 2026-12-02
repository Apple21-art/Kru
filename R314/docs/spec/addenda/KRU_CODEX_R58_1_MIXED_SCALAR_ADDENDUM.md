# Kru Revised 6 — R58.1 implementation addendum

The normative Revised 6 Codex is **not** replaced or narrowed by this addendum. R58.1 implements a subset of its existing integer type and `cast<T>()` rules in the default native compiler path.

- Ordinary source functions may now use i32, i64 and u64 independently for each parameter, their return type and their local values. Parameters are checked positionally, and locals/returns/assignments retain their declared or inferred type.
- Implicit arithmetic conversions across these types remain forbidden. Explicit `cast<T>(expr)` is range checked for the three integrated integer types. Invalid dynamic casts use the native checked-operation panic protocol, status 101.
- Integrated integer-width operations remain modulo their widths, as in R58. Equality/relations must have matching operand types; `&&` and `||` accept integer truthiness normalized to 0 or 1.
- Type metadata currently lives in the freestanding frontend's per-register map, **not in a new versioned serialized SSA IR**. This is a working integration step, not completed typed SSA, ownership, aggregates, floats or full Codex functionality.
- Full constant-expression diagnostics and the canonical multi-type `K1xxx` taxonomy remain a compliance gap; the existing frontend emits location-bearing unsupported/invalid syntax diagnostics.

Implementation evidence: `R58_1_ENGINEERING_REPORT.md`, `R58_1_LANGUAGE_GUIDE.md`, `tests/r58_1/run.sh`.
