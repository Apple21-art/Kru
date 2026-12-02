# R201 native typed wide-Machine changes

`wide179.S` now integrates `wide201_global_facts.S` and
`wide201_float_conversions.S` into the existing R200 assembly compiler.

The optimization ordering is:

1. Raw Machine structural/type/definite-assignment verification.
2. Jump-chain threading and bounded local constant propagation.
3. Whole-function unique-definition integer fact propagation; proven `BRZ`
   branches can be specialized without widening the wire format.
4. A second jump-chain/local-propagation pass, then safe CSE and dead-value
   pruning.
5. R194–R199 stack/register location allocation and x86-64 native emission.

The unique-definition check includes *all* definitions and treats formal
parameters as non-constant. The analysis accepts only supported integral
scalar tags 1–4 and uses the existing checked evaluator. A 16-sweep bound is
an optimization budget, never an input acceptance condition.

New `KRMAC178`/`KRMTYP78` opcodes 76 and 77 are unary records with zero
right operand and zero immediate. The existing validated type witness is
required. They are both effect-observable in the optimizer and are never
speculatively removed or replaced by integer constants.

Production output is Linux ELF64 x86-64-v1. `float64i64` rounds per MXCSR and
`trunci64` traps status 101 for invalid conversions. This is not full System
V floating-point calling convention support or floating-point environment
control. See `docs/R201-ENGINEERING-REPORT.md` for measured limitations.
