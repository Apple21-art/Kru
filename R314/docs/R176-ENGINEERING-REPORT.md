# Kru R176 — independent Machine semantics gate

**Date:** 12 November 2026  
**Status:** Development verification infrastructure; unchanged R175 production compiler.  
**Platform:** Linux x86-64, native syscall-only Kru build path.

## Why this release exists

R175 repaired canonical SSA replay and extended bounded integer folding. Before changing
byte-sized value identities or adding global speculative optimizations, Kru needs an
independent way to catch cases where an apparently valid Machine program computes a
*different answer* after native register assignment, spilling, call setup or control-flow
moves. R176 adds that gate without changing a single production compiler image.

**This is not an independent proof of every physical register/spill transfer.** It is a
separate virtual-machine semantic oracle and definite-assignment/liveness analyzer,
checked against actual native ELF executions. An error that is dead, unreachable or
happens to produce the same observable result can escape the comparison. It does not
establish correctness for unsupported opcodes or untested inputs.

## New development-only components

- `tools/development/verify_machine176.py` — separate bounded decoder and verifier for
  the legacy `KRMACH31`, typed `KRMACH60/62`, and multi-function `KRMAC161` formats.
  Validates function bounds, branch targets, CFG reachability, paths to definitions,
  call arity, callee identity, immediately staged typed call operands, and computes
  a fixed-point liveness/peak-pressure metric. Its interpreter covers a defined subset
  of signed/unsigned 32/64-bit scalar arithmetic, comparisons, MOV, branches, calls
  and returns. Unsupported opcodes explicitly fail evaluation rather than guessing.
  Unwitnessed temporary register tags remain legal where the native wire allows them.
- `tests/r176/semantic_oracle.py` — programmatically builds independent Machine packets,
  interprets the same packets, emits ELFs with the unchanged native backend and executes
  the resulting Linux binaries. Covers spills under up to **220 simultaneously live
  virtual registers**, a 16-parameter call, conditional branch diamonds, loop back
  edges, and randomly generated integer arithmetic, including high-bit-sensitive
  64-bit operands. Tests both signed and unsigned 64-bit comparisons and full-width
  addition, subtraction and multiplication.
- `tests/r176/source_differential.py` — tests `.kru` source through `typed-machine`,
  `machine-build`, `build` and `fast-build`, comparing all executable bytes and results
  against the separate interpreter and independently expected answers.

No compiler source, object, ELF image, runtime pack, hash pin or on-disk IR protocol
changed. The added test tools run only when requested by a developer. The shipped
`./kru version` still identifies R175 because that native executable is identical.

## Verification actually performed

| Gate | Result |
|---|---|
| Independently generated, native-executed Machine programs | 790 passed |
| Independent Machine oracle/native comparisons | 1,580 passed |
| Rejected deliberate mutations | 5/5 |
| Peak live virtual registers exercised | 220 |
| Largest Machine function tested | 440 records |
| `.kru` programs cross-checked across 4 compile paths | 88 passed |
| Source-path identity/result comparisons | 352 passed |
| Inherited R175 replay and wide-fold assertions | 2,560 passed |
| Inherited R174 optimizer assertions | 965 passed |
| Inherited R173 range-loop checks | 86 passed |
| Inherited R171 compiler arithmetic suite | 22 compiler checks and 165,017 arithmetic assertions passed |
| Native bootstrap | passed |

The five mutations test a missing edge/join value, a branch that bypasses the required
copy, incorrect call arity, incorrect staged call destination, and a changed native
return-immediate instruction. The last test checks that a native-output mutation is
observable to the differential oracle. These mutations are **examples**, not a proof
of complete invalid-packet detection.

The verifier deliberately refuses to evaluate unimplemented instruction forms,
including dual GPR/XMM returns, SSE2 bit-carrier floating operations, division/traps,
and `CONST_HIGH32` reconstruction. Those require separately specified evaluation
semantics before they may be admitted to the oracle. The static checks are likewise
an additional development gate, not a replacement for production `machine37`
validation. There is no instruction-address-level physical transfer trace yet.

## Footprint and performance boundaries

The production CLI `kru`, SSA stage, fused compiler and Machine emitter are
**byte-identical to R175**. Consequently this release makes **no new claim** about
native compiler speed, generated program speed or binary size. Developer-only Python
source, tests and JSON results increase the Working Kit archive; normal `.kru` builds
do not import, load or execute them. The new tests require Python only for development;
production source builds continue to use first-party pinned native stages.

Evidence files: `docs/evidence/r176/machine-differential.json` and
`docs/evidence/r176/source-differential.json`.

Reproduce using:

```bash
python3 tests/r176/semantic_oracle.py
python3 tests/r176/source_differential.py
python3 tools/development/verify_machine176.py /path/to/example.mach --evaluate
./kru verify
./kru native-bootstrap
```

## Unfinished compiler work

The 254-register ID ceiling and 511-record-per-function limit still exist. No new
source-level pointers, arrays, I/O, bool, narrow integers, floating types, general
struct call/return ABI, debug information, PIE, or large-library features were added.
SSA-to-native semantic tests are not a substitute for a symbolic check of *every*
physical allocation transfer; such a checker still needs native location traces and
independently checked move/spill/reload effects, including call-clobber behavior.

**Next implementation target:** instrument the development Machine emitter with
per-edge physical-location traces, check those against expected virtual identities,
then stage a versioned 16-bit-or-wider value-ID representation behind a clean
compatibility gate. Do not widen byte-sized indexes in-place. Preserve reproducible
ELF output between traced/untraced modes and reproduce register-pressure cases with
and without inlining before raising capacities.

This release remains unsigned. Local hashes and pinned artifacts authenticate against
existing trusted pins only, not a trusted external publisher identity.
