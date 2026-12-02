# Kru R228 native wide HIR and SSA

R228 builds on the R227 kit, which was based on the attached R226 compiler.
The normal wide source build now runs the typed HIR, SSA, and CFG lowering
path. The compiler and code generator remain freestanding Linux x86-64
assembly. GNU assembler and linker rebuild the compiler. The installed
compiler emits ELF directly.

## Implemented

| Stage | Behavior |
| --- | --- |
| Source to HIR | Resolves typed values and lexical cleanup. Preserves lexical depth and owned signatures in KRHIR228. Calls and syscalls carry explicit argument lists before any ABI staging. |
| HIR to SSA | Builds versioned values, PHIs, sequencing dependencies and whole-memory versions. Verifies dominance and incoming edge coverage, including raw IR branches to the first instruction. |
| SSA optimization | Folds proven integer identities and constants. Removes dead pure values before Machine optimization while preserving sequencing roots, observable effects and traps. |
| SSA to Machine | Assigns distinct typed virtual registers to surviving SSA values, lowers PHIs on incoming edges, splits taken critical edges, schedules parallel copies with typed cycle temporaries, and inserts verified ABI staging. |
| Publication | Revalidates the lowered Machine packet and verifies the final live CFG before ELF publication. |

MemorySSA tracks buffer reads, stores, allocation, release, overlapping
views, and conservative call/syscall clobbers. The native verifier checks
producer kind, use cardinality, dominance and incoming PHI coverage.
The constructor selects the reaching clobber. Buffer reads remain ordered
through the sequencing graph because they can trap.

`build` and `fast-build` use the new path when they dispatch to the wide
source compiler. `wide-build` uses it for source by default. The narrow
pipeline, debug compilation and legacy wire commands preserve their
existing contracts. Ordinary wide source builds retry the prior backend
when SSA construction or lowering hits a deterministic capacity limit.
The retry uses the same source bytes, including for FIFO input. Explicit
SSA commands report capacity failures before publication.

## Build and inspect

```sh
./kru build tests/r228/loop_rotate.kru rotate.elf
./kru emit-hir tests/r228/loop_rotate.kru rotate.krhir
./kru emit-hir-ssa rotate.krhir rotate.krssa
./kru emit-ssa-machine rotate.krhir rotate.krmach
./kru ssa-cfg-build rotate.krhir rotate-ssa.elf
sh tools/development/rebuild_r228_native.sh
```

## Verification

- 768 independently modeled results from 64 generated source CFG programs
  on host and baseline CPU profiles, 17 inputs through the loop-rotation
  fixture and 38 inherited executable comparisons.
- 2,500 generated raw Machine CFGs, including graphs with arbitrary
  cross-edges, compared against an independent interpreter and R226.
- The memory differential compared 2,800 executions involving owned
  buffers, overlapping views, branches, loops and calls against R226.
- Structural cases exercise HIR replay, explicit operands, memory PHIs,
  typed staging, sparse raw vreg 65534, critical edges, a synthetic entry
  predecessor, malformed input, output preservation and a 750-local retry.
- Fault injection covers corrupt lowered branch targets, invalid memory
  tokens and a parallel-copy cycle with fanout.
- Inherited SSA, IR, ownership, allocator, stack-probe, ISA and bootstrap
  gates are included in the rebuild command. The historical R180 raw
  fixture test and R184 expectation about unified-build also fail on the
  pristine R227 kit and are outside that passing set.

## Measured footprint

| Measure | R227 | R228 |
| --- | ---: | ---: |
| Stripped wide compiler | 86,736 B | 90,832 B |
| Native driver | 43,704 B | 44,064 B |
| Dynamic equality fixture ELF | 581 B | 466 B |
| Loop rotation fixture ELF | 640 B | 715 B |
| Six-argument Linux syscall fixture ELF | 695 B | 695 B |

Thirty warm samples per compiler and fixture, alternated after two warmups,
gave median direct compiler times of 0.484/0.799 ms for the rotation fixture,
0.583/0.714 ms for the equality fixture and 0.546/0.889 ms for the syscall
fixture (R227/R228). These are local measurements on three small programs.
The lowering arena maps 5,672,960 bytes of virtual address space on demand.
Peak compiler RSS was not isolated by this run.

## Remaining architecture work

The wide source dialect now has an executable HIR-to-SSA-to-Machine path.
The wide and narrow frontends still have separate source coverage. The
serialized HIR records lexical depth and owned signatures, while proof of
ownership and cleanup remains part of source parsing. Interprocedural
borrow and escape analysis, alias partitioning, SSA-native GPR/XMM
allocation, and function-streaming IR with larger resource bounds remain
open. Kru 1.0 language and platform conformance remain outside this release.

The Research Atlas guided bounded working storage, independent semantic
oracles, and separate resource measurements. The implementation also drew
on these references.

- [Braun et al., Simple and Efficient Construction of Static Single Assignment Form](https://publikationen.bibliothek.kit.edu/1000038481)
- [Boissinot et al., Revisiting Out-of-SSA Translation](https://bernsteinbear.com/assets/img/boissinot-out-ssa.pdf)
- [LLVM MemorySSA design](https://llvm.org/docs/MemorySSA.html)
