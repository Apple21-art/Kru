# R225: Effect-aware typed SSA (native, freestanding)

**Status:** tested opt-in extension of R223/R224 typed Machine SSA, **not** a
source-level HIR or general SSA-to-Machine lowerer.

## Usage

```sh
./kru emit-ssa-effects sample.kru sample.krssa
./kru emit-ssa-effects sample.krmach sample.krssa
./kru ssa-effect-opt-build sample.kru sample.elf
./kru-wide180 sample.kru sample.krssa --ssa-effects
./kru-wide180 sample.kru sample.elf --ssa-effect-opt --baseline
```

Legacy `emit-ssa` and `ssa-opt-build` remain separate, byte-compatible modes.
Debug mode and the protocol-only export modes are intentionally mutually
exclusive with `--ssa-effect-opt`.

## Representation and semantics

`KRSSA225`, version `2`, inherits the 32-byte header, 16-byte function
directories, 20-byte nodes and 8-byte edges from `KRSSA223` version 1.
Differences:

- **Kind 4:** one synthetic effect root per function, with `vreg=65535`,
  `type=0`, `record=0xffffffff`, no operands. It is not a user register.
- **Kind 3, vreg 65535:** an effect PHI at a CFG join. Each labelled input
  identifies the predecessor's final sequencing token. Loop backedges may
  refer to the PHI recursively, just like value SSA.
- **Kind 2:** a potentially effectful operation has one extra operand edge,
  `ordinal=0xfffffffe`, pointing to its incoming effect token. Normal source
  operands retain their original ordinals. The instruction itself is the
  outgoing sequencing token. This avoids one extra allocation per operation.
- The native builder always validates original Machine types and definite
  assignment **before** constructing the effect graph. The independent
  predecessor verifier checks effect and scalar PHI edges against the actual
  CFG, including joins and loops.

The conservative classifier treats everything as an effect unless it is on
this explicit, proven-pure Machine opcode allowlist:
`1, 2, 3, 4, 9, 11, 12, 14, 15, 16, 19, 20, 21, 25`.
This deliberately serializes calls, allocations, ownership operations,
loads/stores, bounds checks, syscalls, I/O, floating-point environment and
possibly trapping operations. It also serializes control transfers; that is
more conservative than necessary but avoids silently dropping an observable
operation. No instructions are reordered on the basis of this token in R225.

A dedicated native SSA validator (`wide225_effect_ssa.S`) requires exactly one
such token input for every effectful instruction, checks token source identity
and same-function constraints, and requires a distinct effect root per function.
R224's PHI checker has been extended to accept effect PHIs from typed
instructions **without** confusing the sequencing token with the instruction's
scalar return type. The independent test oracle reconstructs the reachable CFG,
walks backward to the nearest observable predecessors and checks that every
sequencing edge/PHI has the exact expected effect frontier.

`ssa-effect-opt-build` runs those checks **before** the R224 bounded,
nontrapping scalar PHI-constant propagation pass, then uses the established
Machine IR optimizer, register allocation and ELF emitter. It is a genuinely
SSA-verified path to generated native code, but **not** general SSA lowering.
Codegen keeps the legacy path for all unsupported constructs. Normal builds
pay no effect-SSA analysis cost; the arena is mapped on demand.

## Verification

```sh
sh tests/r225/native_effect_ssa.sh
sh tests/r225/native_effect_fault_injection.sh
sh tests/r224/native_ssa_codegen.sh
sh tests/r223/native_typed_ssa.sh
sh tools/development/rebuild_r225_native.sh
```

Development tests use Python for the **independent oracle only**. Production
Kru parsing, SSA construction, validation, optimization and ELF emission are
implemented directly in native assembly and Linux syscalls, without Python,
LLVM, C or a dynamically linked language runtime.

## Explicit limits

R225 is **not** an authoritative semantic HIR, nor complete memory SSA,
ownership/provenance SSA, cross-function alias analysis, dominance-aware SSA
scheduler, full PHI elimination, or general SSA-register allocation. The
frontend still lowers source directly to typed Machine IR. Version 2 retains
R223 node, edge, function, and input/output size ceilings. Effect edges are
conservative sequencing facts and do not prove aliases disjoint. Cross-target
or x86 CPU-generation execution has not been verified with QEMU in this work.
