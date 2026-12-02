# Revised 6 Codex — R58.8 Native Machine Verification Addendum

This addendum records implemented verification behavior; it does not narrow the normative Revised 6 specification.

1. In the typed `KRMACH60` representation, used function parameters must have scalar tags identical to the tags of the incoming canonical machine virtual registers.
2. For binary integer Machine IR operations, nonzero, independently declared operand tags must agree; no implicit conversions between signed and unsigned or widths are authorized by the machine verifier. Comparison-result and checked-cast-result types are treated separately from operand types.
3. The current SSA-to-Machine lowering stages every call argument as a `MOVE` into a consecutive temporary register immediately before `CALL`. On typed inputs, the native Machine verifier checks this sequence and the source register type of each argument against the callee's formal type signature.
4. Scratch/PHI staging virtual-register tags remain zero, an unknown state rather than a type ID. This addendum does not assert complete type checking for them outside the verified canonical CALL sequence.
5. Version `KRMACH60`, `KRMTYP60` and historical `KRMACH31` remain unchanged. Type mismatches reject before emission. Normal compiler invocation remains first-party native.
6. Future implementation must carry types per value/use throughout every temporary transfer, classify GPR/XMM/aggregate values by target layout, and handle ABI/legalization without permissive staging gaps.
