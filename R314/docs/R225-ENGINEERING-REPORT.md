# Kru R225 — Effect-aware native SSA engineering report

**Release type:** real freestanding assembly-native compiler development.
**Completion claim:** R225 effect SSA and opt-in codegen path complete;
**Kru 1.0 / full-language HIR/SSA are not complete.**

## Delivered changes

1. `wide223_ssa.S` represents conservative sequencing/effect dependencies as
   synthetic SSA roots, effect PHIs and one sequencing operand per effectful
   instruction, including branches, calls, owned-buffer lifetimes, syscalls
   and native file I/O. Loop-carried tokens use the existing sparse CFG/PHI
   construction rather than an additional control-flow representation.
2. `wide224_ssa_codegen.S` handles the distinct scalar-vs-effect PHI typing
   rule. In effect-aware optimization mode, scalar branch conditions are
   retrieved past the reserved effect edge, preserving the restricted R224
   constant propagation without treating the effect token as an integer.
3. `wide225_effect_ssa.S` adds a native verifier for effect dependencies,
   root identity, same-function references, and effectful opcode coverage.
   It is invoked after R223 CFG building and before publication or codegen.
4. `wide179.S` exposes `--ssa-effects` (non-executable `KRSSA225` version 2
   export) and `--ssa-effect-opt` (verified SSA-guided native ELF).
   `commands165.S` exposes public `kru emit-ssa-effects` and
   `kru ssa-effect-opt-build`, with native compiler hash pinning maintained.
5. `tests/r225` includes independent effect-frontier dataflow validation,
   differential behavior tests against pristine R224, typed-source parity,
   file-permission and invalid-input checks, a large straight-line stress
   fixture, and native assembler-level fault injection.

## Evidence from this release

- **388 focused checks** in `tests/r225/native_effect_ssa.sh` across two CPU
  modes, 12 cross-feature source fixtures, typed IR/SSA parity, stable old
  SSA/ELF outputs, native behavior, large functions and invalid protocols.
- **8 fail-closed corruption checks** across forged PHI and forged effect
  dependencies in `tests/r225/native_effect_fault_injection.sh`.
- R224 legacy SSA-guided native codegen suite: **253 checks passed**.
- R223 typed SSA/PHI graph suite: **315 checks passed**, plus its 96-check
  generated CFG suite.
- R222 typed IR / stack probing suites: **216 / 24 checks passed**.
- Inherited R221–R180 suites passed in grouped runs, including ownership,
  ABI/DWARF, allocator, IEEE-754, 5 GiB sparse-memory and baseline ISA tests.
  Historical R203 and R184 scripts require their documented newer-release
  environment compatibility flags; both passed with those flags. See the
  test scripts for the exact behavior gates.
- Native fixed-point bootstrap passed.

## Footprint (against pristine R224)

| Artifact | R224 | R225 | Observed change |
|---|---:|---:|---|
| Wide compiler ELF | 78,544 B | 82,640 B | +4 KiB file-alignment page |
| Native CLI ELF | 43,064 B | 43,360 B | +296 B |
| Wide compiler `.text` | 68,733 B | 69,961 B | +1,228 B |
| Wide compiler `.bss` | 20,261,904 B | 20,261,920 B | +16 B |

The effective stack/RSS or runtime-speed effect is **not** claimed to be the
same as the file-size change. The SSA analysis arena remains demand-mapped
and unneeded by ordinary builds; output SSA version 2 naturally contains
additional edges.

## Architectural status and next closure criteria

**Implemented here:** conservative per-function ordering SSA, effect PHIs,
explicit token dependency verification, optional SSA-checked codegen,
serialization, and tests.

**Not implemented:** direct source-to-typed-HIR, ownership/borrow semantic HIR
before Machine lowering, general memory SSA, alias analysis, arbitrary SSA
rewrites with memory ordering proofs, out-of-SSA critical-edge splitting,
register allocation using SSA as the authoritative input, or general
SSA-to-Machine lowering of all supported Kru features. It would be incorrect
to label this a full unified HIR/SSA compiler or a finished Kru 1.0.

The next useful gate is to construct a typed and ownership-aware source HIR,
make every block-parameter and effect dependency authoritative to the
optimizer, then implement and prove an SSA-to-Machine lowering on critical
edges, loops, calls, and ownership/traps before changing the standard build.
