# R58.2 execution addendum — Revised 6 literal semantics

This document describes a **partial implementation** of Chapter 5 numeric
literal rules in the existing freestanding source compiler. It is not a
replacement for the normative Revised 6 Codex.

- **Implemented in native compilation:** adjacent `i32`, `i64`, and `u64`
  integer suffixes, all supported integer radix forms and underscore rules;
  signed and unsigned scalar range checks; bounded unsuffixed promotion
  `i32 → i64` inside inferred local initializers.
- **Explicit context wins:** signed/unsigned tokens must fit their annotated
  type; typed suffix mismatches are errors; no implicit cast, truncation,
  reinterpretation, or type-dependent value wrap occurs at the source boundary.
- **Still required by Revised 6:** remaining integer widths, further
  `i64 → i128` default promotion, canonical compile-time K1xxx diagnostics,
  complete constant expressions, float suffixes and conversions, generalized
  typed HIR/SSA/Machine IR, and complete Codex semantic verification.

This implementation preserves the user's concise `ret`, `fn`, and `mut`
shorthand design principles. It does not change the grammar's named keywords.
