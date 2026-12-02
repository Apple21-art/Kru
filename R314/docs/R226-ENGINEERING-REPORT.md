# Kru R226 — Production SSA Dominance, Provenance and Nonconstant Value Identity

**Development baseline:** the complete uploaded R225 working kit, not a reimplementation.  
**Production implementation:** native x86-64 assembly and Linux syscalls, without LLVM, C, libc, or Python dependencies in production compilation.  
**Status:** R226 changes and focused test suites complete; **full-language source HIR/SSA is still incomplete.**

## Delivered native compiler changes

| Area | Exact change |
|---|---|
| SSA CFG foundation | Adds a demand-mapped 278,528-byte workspace for iterative CFG DFS, reverse postorder, immediate dominators, dominator-tree children, and entry/exit timestamps |
| PHI correctness | Checks SSA definitions on each **incoming predecessor edge**, accepting legitimate loop backedges and rejecting nonexistent dominance relationships |
| Scalar/effect use correctness | Proves the defining node dominates each non-PHI use, with same-record semantics that distinguish PHI block entry from ordinary instruction results |
| Typed provenance | Rechecks SSA nodes against original verified Machine IR opcode, virtual destination, and per-function type tags; validates ABI parameter types, effect roots, PHI scalar types, and graph identities |
| Native optimizer | Uses equality of canonical SSA values through pure typed copies and PHIs with equivalent incoming definitions to optimize six nontrapping integer operations: `EQ64`, `EQ32`, `LT32`, `SUB64`, `SUB32`, `XOR32` |
| Public verification | Adds `kru ssa-check SOURCE|TYPED_IR [--baseline]` and wide `--ssa-check` for a complete native SSA proof without publishing an executable or data artifact |
| Safety testing | New assembler fault-injection tests deliberately forge def-use cycles and source opcode identities; both are rejected before output publication |

These transformations operate only in SSA opt-in modes after graph verification. Ordinary builds retain their existing code-generation path. SSA outputs retain the existing `KRSSA223`/`KRSSA225` binary formats; no wire-format break was introduced.

## Measured code generation

| Fixture | Pristine R225 effect-SSA ELF | R226 effect-SSA ELF | Results |
|---|---:|---:|---|
| Dynamic branch-join equality through copies and PHIs | 581 bytes | 458 bytes | Both return 82 |

That example is **123 bytes smaller (21.2%)**. Additional dynamic-value XOR/subtraction fixtures show checked SSA changes; counterexamples with different values, mutations, or loop-carried disagreements retain behavioral equivalence and unchanged binaries in the tested cases. No universal performance claim is made.

## Compiler resource footprint

| Artifact or section | R225 | R226 | Difference |
|---|---:|---:|---:|
| Stripped wide compiler ELF | 82,640 B | 82,640 B | 0 B (same ELF alignment class) |
| Wide compiler `.text` | 69,961 B | 72,940 B | +2,979 B |
| Wide compiler `.bss` | 20,261,920 B | 20,262,000 B | +80 B |
| Native CLI ELF | 43,360 B | 43,512 B | +152 B |
| Extra demand-mapped SSA verification workspace | 0 B | 278,528 B | Only on SSA requests |

This is memory **address space allocated on demand** for analysis, not necessarily a 272 KiB measured RSS increase or overhead to every compilation. None of it is included in a Kru-generated executable.

## Verification

**New R226 suites:**

- 545 checks: source/typed IR parity, effect SSA determinism, byte-identical R225 outputs for unaffected programs, 15 cross-feature fixtures in two modes, 5,300 assignments, 16 generated branching/looping programs in two modes, CLI no-output proof, and invalid-input rejection.
- 84 checks: dynamic-value SSA identity optimization and six positive/negative fixtures in two modes.
- 24 checks: purposely corrupted same-record definition and forged-opcode native compiler variants, each rejected before output publication.
- **653 new checks total.** These are per-suite check counts, not 653 independently sampled programs.

**Inherited suites passing:** R225 effect SSA (388), R225 effect/PHI fault injection (8), R224 SSA native optimizer (253), R222 typed IR (216), R222 stack probing (24), R221 postoptimization verification (140), R220 compiler integration (52), R219 native file I/O (236), R218 float/syscall integration (423), R217 owned parameters (272), R216 CFG owned returns (280), R215 owned returns (264), R214 lexical cleanup (364), R213 owner revocation (192), R212 allocator (38), R210 large-function scaling (42), R209 tail calls (96), R208 IEEE environment (226), R207 IEEE and native I/O (76), R205 SysV float ABI and DWARF (64), and baseline x86-64 instruction scan. The native fixed-point bootstrap passed. Historical R207/R208/R218/R219 test **version-match strings only** were updated to accept release R226 without changing their functional assertions.

The exhaustive older R223 Python-based reaching-definitions oracle suite exceeded its execution window on an inherited case. This run is **incomplete and is not counted as passed**. R226's new native dominance and provenance proofs are not a substitute for the independent oracle's full reaching-definition check.

Rebuild and run the bounded release gate:

```sh
sh tools/development/rebuild_r226_native.sh
```

## Architecture completion status

- **Implemented here:** native SSA dominance and provenance verification, scalar/effect PHI checks, bounded SSA copy/PHI representative evaluation used in real code generation, and public standalone SSA proof.
- **Still incomplete:** direct source-to-typed-HIR instead of source-to-Machine, semantic ownership/borrow provenance preserved in HIR, general memory SSA and alias analysis, authoritative instruction selection from SSA, general SSA-to-Machine PHI lowering (including edge splitting and cycle-safe parallel copies), SSA-based register allocation for all GPR/XMM values, comprehensive IEEE semantics, aggregate/foreign ABIs, and non-x86 targets.

**Do not describe R226 as a finished HIR/SSA or Kru 1.0 compiler.** The verifier now establishes essential correctness properties for the SSA path, and nonconstant SSA values can influence native code generation, but the backend still emits via Machine IR rather than a complete out-of-SSA lowering pipeline.
