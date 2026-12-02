# R298 — proved positive strides and feature-wide verification

The native scalar SSA compiler now summarizes positive constant i32 strides,
extending R297's unit-step counted loops. The accumulator remains one of
`i32`, `u32`, `i64`, `u64`; affine, bitwise and logical-rotate families retain
their existing semantics and one-header/one-body-block restrictions.

For signed entry L, bound H and constant stride K, the pass requires
`1 <= K <= INT32_MAX`. It computes:

- `N = 0` when `L >= H`, otherwise `ceil((H-L)/K)` in 64-bit arithmetic.
- `F = L + N*K`, requiring `F <= INT32_MAX` before removing the loop.
- The accumulator's original modular recurrence raised to N iterations.

A positive trip has `H-L <= 2^32-1`; the division numerator is below 2^33.
The multiply/add also fit 64 bits. Induction is monotone, so a checked final
value proves every increment remains in signed-i32 range. Non-divisible
ranges may finish above H while remaining within the signed domain. Zero-trip
loops retain L and the entry accumulator. Zero, negative, dynamic or wrapping
strides keep the original loop. The counter increment may use either add
operand order. No new persistent register or BSS table is introduced.

`wide298_loop_stride.S` implements the proof in the actual assembly compiler;
`wide297_loops.S` calls it before committing a plan. Other R297 domain and
effect/escape checks remain in force. Ordinary build and full-language native
fallback routes retain their existing behavior.

## Independent host verifier

```
./kru emit-cfg-ssa input.kru output.kssa
./kru emit-cfg-alloc input.kru output.kreg
./kru emit-cfg-loops input.kru output.klop
python3 tools/verification/verify_loop_summaries298.py output.kssa output.kreg output.klop
```

Packet formats remain `KSSA294!`, `KREG295!` version 2 and `KLOP297!` version 1.
The latter's final counter is now the checked F, which need not equal H.
The host verifier derives the stride from SSA rather than trusting an extra
export field. Its stdout includes the derived stride, trip and final counter.
The packet's type/opcode domains, exact lengths, control edges, reachability,
dominance, typed aliases/PHIs, constants and physical liveness/interference
are checked before accepting a proposed summary.

Affine coefficients are recomputed through 2x2 modular matrix powers.
Bitwise maps and rotations use per-bit input-index/flip functions and function
composition, independently of the assembly pass's mask/parity/rotate logic.
An explicit worklist handles deep dependencies at the 1,024-record boundary.
The verifier checks the loop shape, every effect/trap/escape precondition and
final-state equation. It never accepts audit packets as native codegen input.

This validates proposed transformations against the supplied canonical SSA
and allocation. It does not prove source parsing, arbitrary emitted ELF,
inventory completeness, or the entire compiler. Machine-code execution has
its own independent exact-byte and retained-reference tests.

## Test scope

`tests/r298/test_adversarial_loops.py` observes all accumulator and induction
bits, the final materialized predicate, ordered effects and live-input state.
It tests every valid static rotate count in both OR/XOR and operand orders,
all four integer types, coefficient immediate boundaries, signed endpoints,
positive and rejected strides, reversed block layout, spills and huge trips.
Input signatures and original inputs are live together across the loop;
post-loop signature checks validate complete i32 preservation, including EOF.
Independent Python arithmetic/matrices, finite-state cycle detection, canonical
SSA interpretation and frozen R296/R297 executables provide separate controls.
Unit-stride generated ELF parity with frozen R297 is also checked.

`test_contracts_and_proofs.py` adds source nesting/branches/comparisons, dynamic
and decreasing counter controls, non-i32 induction rejection, full-language
fallback controls, exact resource limits, malformed transport, plan corruption
and unsafe proof forgeries. Potentially nonterminating wrapping induction is
compiled and compared byte-for-byte with R297, rather than pretending it has
a finite runtime oracle.

`test_publication_adversarial.py` stops the compiler after its initial check,
then lets a competitor create a file/link/directory. Every CFG/audit mode must
preserve the competitor. Kill-before-commit, different concurrent publishers,
umasks and resource-limited partial writes are also covered. Deliberate
SIGKILL/SIGXFSZ aborts are distinguished from malformed-input compiler crashes.

The coverage matrix records eight applicable testing dimensions and explicit
gaps. Its schema test checks bookkeeping; the semantic suites must still run.
AGENTS.md and TESTING_REQUIREMENTS.md carry the user's standing requirement
forward. Finite tests do not establish correctness for every possible program.

## Remaining gates

The strict route remains a bounded single-function integer profile. Arbitrary
loop CFG optimization, dynamic/decreasing induction, other induction types,
full call/ownership/aggregate/FP/debug parity, CPU/QEMU coverage and native
self-hosting remain incomplete. The mature backend and blocked retirement gate
remain. The four fresh stride benchmarks are a finite experiment; historical
R297 scorecards retain their original labels and do not become R298 claims.
