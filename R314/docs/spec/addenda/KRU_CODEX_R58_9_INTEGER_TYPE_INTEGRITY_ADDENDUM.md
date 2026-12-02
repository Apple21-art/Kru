# R58.9 Codex addendum — integer machine type integrity

This engineering addendum describes implemented behavior. It does not supersede the Revised 6 Codex.

## Machine verification rule

For typed Machine IR, each scalar binary operation with two known operand IDs must enforce compatible operand type IDs. If the operation is type-preserving and the result has a known type, it must also agree with the source type. Width-specific signed/unsigned instructions must not be reinterpreted across signedness or bit width merely by editing an opcode. Comparisons may use different input and result type IDs. The intentional constant-zero checked-cast panic sequence is recognized only in its exact, terminal, self-contained shape.

The `KRMACH60`/`KRMTYP60` wire format is unchanged. Legacy `KRMACH31` compatibility is unchanged. Unknown shared scratch-register tags remain a limitation requiring a redesigned Machine IR with a type identity attached to **every** use and definition.

## Conformance status

Verified: four malformed-wire cases newly rejected by the native machine backend; mixed integer source and the native bootstrap preserved. Not yet delivered: generalized type/layout system, float GPR/XMM allocation, aggregates, ownership, memory SSA, or complete Codex parity.
