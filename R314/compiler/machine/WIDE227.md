# R227 native SSA-to-Machine lowering (deliberately restricted)

R226 exported and verified SSA and used it to justify selected Machine rewrites, but
SSA values were not assigned their own Machine virtual registers. R227 introduces
an actual value-version lowering pass in the assembly-native wide compiler.

`kru ssa-lower-build input.kru output.elf`, or the direct
`kru-wide180 input.kru output.elf --ssa-lower`, requests this new mode.
It also accepts the authenticated, typed KRMAC178/KRMTYP78 packet.

The compiler first constructs and verifies the existing value/effect SSA graph,
including typed provenance, CFG dominators and PHI edge correctness. For every
**eligible straight-line scalar function** (without branches, calls, buffers,
unsafe effects, or unreachable instructions), the R227 pass:

1. Performs an entire-function eligibility and capacity preflight before mutation.
2. Maps SSA parameter definitions to their ABI Machine register IDs.
3. Walks the verified SSA graph's ordinary operand edges and materializes each
   instruction version in an independent Machine virtual register. The first
   definition may retain its original register; subsequent definitions of the
   same source register receive new IDs and matching type tags.
4. Rewrites each Machine operand to the register assigned to the **exact SSA
   definition** reaching that use. Effect tokens are not treated as scalar
   operands, and native instruction order is never changed.
5. Independently verifies every rewritten destination, type tag, and operand
   against the already-proven SSA graph *before* running the usual Machine
   optimizer, definite-assignment verifier and native emitter.

The emitted ELF is generated from the rewritten typed Machine stream. This is a
real out-of-SSA value assignment for its declared subset, not a new serialized
SSA format or a sidecar-only analysis.

The eligibility table includes the ordinary typed scalar integer arithmetic,
comparison and bitwise families, scalar copies, and selected typed f64/SSE2
operations. An operation's extra effect dependency remains in SSA; rewriting
never speculates, drops, duplicates, or reorders it.

## Deliberate restrictions

- **No general PHI elimination yet.** Functions with branches, loops, calls,
  ownership, buffers or unsupported effects keep the R226 verified Machine path.
- No critical-edge splitting, cycle-safe parallel-copy resolution, SSA-native
  register allocation, complete typed source HIR, or memory alias SSA.
- Dynamic register-version growth is capped within the verifier/allocator's
  existing per-function 16,384-value ceiling. Capacity failures fall back
  before any Machine instruction is rewritten.
- This is opt-in, and debug output retains the unchanged legacy compiler path.
- The SSA lowering scratch map and tag area are demand-mapped only when the new
  mode is used. None of it enters generated executables.

## Tests

- `sh tests/r227/native_ssa_lowering.sh`: 89 checks including source/typed-IR
  parity, i32/i64/f64 results, large fallback, ownership and PHI fallback,
  negative raw packets, and an assembly fault-injected lowering check.
- `python3 tests/r227/differential_oracle.py`: *development-only* arithmetic
  oracle, 512 checks/128 old-vs-new executable pairs in two CPU modes.
- `sh tools/development/rebuild_r227_native.sh`: native assembly rebuild,
  hash-pinned driver, new tests, inherited SSA suites, baseline ISA and bootstrap.

The production compiler and generated executables require none of Python,
Perl, C, LLVM, libc, dynamic linking, or the development oracle.
