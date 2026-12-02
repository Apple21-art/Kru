# Kru R291 — Dual-runtime-input source-to-Machine expansion

**Status: verified experimental compiler increment, NOT complete Kru v1.**
The mature compiler (`kru build` / `wide-native`) is retained. No selected
production-generation executable or native backend SHA pin is modified.

## What changed in actual native code

- `tools/experimental/r291/ir32_machine291.S` extends verified source IR32
  lowering from one `getc()` to **two distinct ordered `getc()` effects**, each
  with its own SSA identity. It supports equality and signed relational
  comparisons of those two values (`>`, `<`, `==`, `!=`, `>=`, `<=`) in both
  source operand orders. Copy-propagated immutable `i32` locals work, as do
  inline `getc()` comparisons. Unsupported expressions, a third read,
  unconsumed side effects, and unproved CFGs reject with exit 64 and no output.
- `tools/experimental/r291/ssa_machine291.S` accepts `KCFG284!` version 4,
  emitting two actual Linux `read(0, buffer, 1)` calls before runtime branch
  dispatch, with a separate i32 result slot for each read. It reuses scratch
  only after storing the prior result. EOF maps to `-1`; a successful byte
  read maps to `0..255`. Comparison is signed. The existing PHI transfer,
  per-branch scalar arithmetic, and compact ELF mechanisms remain in use.
- V4 intentionally reuses V3's **56-byte fixed header**. Offsets 40 and 44
  designate first- and second-read slots. Offset 48 is comparison mode:
  `9` equality, `12` second-read < first-read, `13` first-read < second-read.
  Offset 52 is a canonical inversion bit. Typed slot aliasing, redefinitions,
  invalid modes, and malformed lengths are rejected before ELF publication.
  V2/V3 still produce byte-identical packets and executables for accepted
  historical fixtures.
- The opt-in `build_source.sh` and `rebuild.sh` preserve generation pinning,
  the shared kernel writer lock, isolated candidate builds, no-overwrite ELF
  publication, and one generation-pointer switch for both tools.

## Correctness and compatibility evidence

| Test | Actual result |
|---|---:|
| R291 new two-read source/ELF checks | 3,679 passed |
| R291 rebuild/locking/publication safety | 10 passed |
| Retained R290 runtime source tests | 2,372 passed |
| Retained R289 source CFG tests | 2,085 passed |
| Retained R289 compact ELF tests | 604 passed |
| Retained R288 source-to-Machine tests | 2,477 passed |
| Retained R289 release-safety tests | 10 passed |
| **Total regression assertions/checks** | **11,237 passed** |
| Deterministic mutated IR32/KCFG corpus | 3,200 tested, no observed crashes or partial output |

The 3,200 mutations include **3,086 rejected packets** and **114 structurally
accepted mutations**. Acceptance of some mutated-but-valid inputs is not a
claim that every bit mutation must be rejected. The corpus is a targeted
negative test, not a general security proof or memory-safety proof.

The 35 historical production regression scripts were **not rerun** because the
installed production-generation binaries are unchanged. They must run again
for any future proposal to replace the default compiler.

## Measured resource and output size

A two-read conditional executable is **698 bytes**, versus **591 bytes** from
`wide-native` for the same source. An R291 one-read runtime-branch executable
is 638 bytes. The experimental ELF prints a raw little-endian 8-byte integer
and exits zero; the mature compiler returns a process exit status. This is
not identical full ABI behavior.

On the local host, **100 measured warm invocations** of the complete R291
`build_source.sh` dual-read source-to-ELF pipeline had a median of **10.3632 ms**
and p95 **14.5844 ms**. This includes interpreter startup of the shell,
frontend, bridge, emitter, and atomic output publication. These numbers should
not be compared uncritically with prior-tool latencies from different hosts
or measurement scopes. No generated-code runtime speedup is claimed.

## Architectural retirement gates that remain unfulfilled

| Gate | Status |
|---|---|
| Arbitrary source CFGs, nested/sequential branches, loops, full PHIs | Not implemented in R291 Machine path |
| Direct multi-function calls, recursion, ABI-correct argument/return lowering | Not implemented in R291 Machine path |
| Whole-function lifetime/interference GPR/XMM allocation, call-safe spills | Incomplete |
| Ownership/reclamation and complete aggregate/FFI ABI | Incomplete |
| Full floating-point semantics, DWARF | Incomplete |
| Auto-vectorization, unrolling, CPU multiversioning and cross-generation proof | Incomplete |
| Self-hosted native bootstrap and production differential parity | Incomplete |
| Legacy backend retirement | Correctly BLOCKED |

**Kru v1 must not be described as finished.** R291 adds a real, independently
tested source-effect and runtime-branch capability, but it is not a full
language code generator and is not an authorization to retire the legacy
compiler. The existing release manifest is unsigned and does not establish
supply-chain authenticity or full power-failure durability.

## Final clean-extraction proof

The packaged tree was extracted into a separate directory and rebuilt there.
Both new native executables were byte-identical after rebuilding; the complete
11,237-check regression runner and the independent 3,200-mutation corpus
passed, and manifest verification passed both before and after tests. The
archive retains 852 historical symlinks and 93 native pin references.
A reproducible development release is not the same as fully verified v1 parity.
