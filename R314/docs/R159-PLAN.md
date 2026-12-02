# R159 product-buffer reuse implementation plan

Goal: extend R158's division resource frontier by removing a second product
buffer whose value is dead before the first product buffer becomes live.
Private inline continuation, isolated from immutable R158; owner delegates choices.
Spec: Atlas resource/evidence contract and include/kru_bigint53.h.

Approaches: change leaf thresholds (execution/ISA tradeoff), stream normalization
(broader lifetime rewrite), or coalesce the two mutually exclusive product values.
Selected: the bounded lifetime change; no algorithm/threshold/ISA-policy changes.
Tech: maintained development C originator to pinned native ledger, Python exact
integer oracle, Z3 development lemmas, two decoders, real native ABI execution.
Normal reconstruction remains first-party pinned bytes without host compiler.

In bz_3n, saturated qhat uses aux for qhat*B1. Its subtraction is completed and
rh saved before qhat*B0 is computed into prod. Reuse prod for both, retain rh and
candidate separately. W3(m)=6m+2+max(W2(m),mul_scratch(m)); R158 W3=8m+2+max.
With R158's caller layout, W2(n)=9n/2+2+max(W2(n/2),mul_scratch(n/2)).
Leaf W2(n)=2n+1 is unchanged. Independent literal64-limb witness: W3(32)=259,
W2(64)=96+259=355 scratch words, versus R158419 / R157611.

Review focus: saturated quotient uses saved rh before product overwrite;
non-saturated/zero-quotient paths; nested parent-work input slices; exact public
query capacities and overflow; old/minimum reservations and error atomicity.

Tasks, all inline; one fresh read-only final reviewer:
- [x] Run immutable baseline focused tests, add literal355/259-word witnesses,
      watch capacity failures before production changes.
- [x] Coalesce product storage and exact query recurrence together. Verify exact
      guarded outputs, recursive widths, strict public API, native ABI and mutants.
- [x] Freeze native object/decoder identity and benchmark same addresses against
      R158/GMP, plus fixed workspace frontier. Record every loss and A/A control.
- [x] Actual full/runtime project commands and independent read-only core review.

Final deterministic archives, fresh extraction gates and private delivery are
recorded in the separate final Qualification packet outside the frozen tree.
This plan does not pre-claim those external results.

No Git checkout: isolated snapshots are the revision record. Full suite runs after
one production change; focused tests run before/after it. No unmeasured RAM/RSS,
universal CPU win, GMP superiority or research novelty claims.
