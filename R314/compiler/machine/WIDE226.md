# Kru R226 — Native SSA dominance, provenance and value-identity lowering

**Scope:** freestanding Linux x86-64 assembly compiler, based directly on R225. This work makes the existing SSA value/effect graph safer to use for optimization and adds an independently runnable SSA proof mode. It does **not** introduce a direct source-level HIR or a general out-of-SSA backend.

## Newly implemented in the production compiler

- `wide226_ssa_dominance.S`: for each function's existing verified instruction-level CFG, builds reverse postorder, computes immediate dominators by the Cooper–Harvey–Kennedy fixed-point intersection, constructs the dominator tree, and assigns compact entry/exit intervals. This is **linear in CFG/SSA storage** rather than an N-by-N dominance matrix. It validates ordinary SSA operands at their consuming instruction and PHI operands **at the end of the labelled incoming predecessor**; it distinguishes instruction results (defined after the record) from PHIs (defined at block entry).
- The same pass checks that each instruction node's source opcode, virtual destination and scalar type agree with the original typed Machine record. Parameter and effect-root node identities/types are also verified. Previously, native R224/R225 checks validated PHI predecessor sets and effect token classification but not all non-PHI dominance or instruction-origin metadata.
- Every SSA export, `ssa-build`, `ssa-opt-build`, `ssa-effect-opt-build`, and the new SSA-only proof mode passes those checks **before any output file is published**. Ordinary builds need not allocate an SSA workspace.
- `wide226_ssa_identity.S`: a bounded pure-scalar SSA optimizer can prove two operands represent the same value even when their SSA IDs differ through typed COPY chains and PHIs with equivalent incoming values. It folds integer `EQ64`, `EQ32`, `LT32`, `SUB64`, `SUB32` and `XOR32` without needing their runtime values. This runs only in opt-in SSA optimizer build modes, after the graph proof, and does not speculate through effects, floating point or trapped operations. Recursive PHI identities are bounded by depth 16 and visit budget 256; failure to prove equality leaves instructions unchanged.
- Native wide `--ssa-check` and public `./kru ssa-check SOURCE.kru|INPUT.krmach [--baseline]` validate typed input, definite assignment, full SSA graph, PHI input predecessors, effects, and dominance without generating or opening an ELF or SSA file.

## Memory and baseline CPU profile

The CFG/dominator workspace is **278,528 bytes** of demand-mapped scratch, appended to R223's already-on-demand SSA arena. It contains 16,384-entry byte/word arrays for visitation, DFS stacks, RPO rank, immediate dominators, a dominator tree and entry/exit intervals. It never appears in generated code. An SSA workspace is not mapped for ordinary non-SSA builds. No C, LLVM, Python, libc, new CPU instruction set or heap-owning runtime is introduced into the compiler or generated binaries.

Inherited limits still apply: at most 16,383 Machine records per function, 16,384 tracked values, 131,072 SSA nodes and 524,288 edges, 8 MiB SSA serialization output, and x86-64 Linux target support.

## Usage

```sh
./kru ssa-check tests/r226/same_join_dynamic_eq.kru
./kru ssa-check tests/r223/phi_loop.kru --baseline
./kru ssa-effect-opt-build tests/r226/same_join_dynamic_eq.kru /tmp/kru-r226-demo.elf
/tmp/kru-r226-demo.elf
```

## Selected measured improvement

A dynamic-value branch-join fixture with two variables that are provably equivalent through different COPY/PHI paths compiled to a **581-byte R225 ELF** and a **458-byte R226 ELF** in the same SSA effect-opt mode (21.2% smaller), both returning 82. This is an individual test, not a global size or speed claim. Old unaffected fixtures remain byte-identical. The new optimizer is deliberately disabled in ordinary builds.

## Independent regression gates

`tests/r226/native_ssa_semantic_proof.sh` checks source versus typed input, deterministic effects graphs and old binary identity for unaffected programs, output parity, baseline-ISA behavior, malformed inputs, the 5,300-assignment case, and deterministic random branch/loop programs against a **pinned pristine R225 compiler**. `native_ssa_identity_codegen.sh` verifies both real code-size wins and unsafe non-equivalence guards. `native_ssa_fault_injection.sh` assembles deliberately corrupted compilers to prove that self-defining SSA operands and forged opcodes cannot publish output.

```sh
sh tools/development/rebuild_r226_native.sh
```

**Explicitly unfinished:** semantic source-to-HIR before Machine lowering, full SSA-authoritative instructions and memory/ownership provenance, alias analysis, out-of-SSA PHI lowering and critical-edge splitting, general SSA register allocation, aggregate/foreign ABI, full math semantics and non-x86 architectures. An effect-verified optimizer is not a replacement for those systems.
