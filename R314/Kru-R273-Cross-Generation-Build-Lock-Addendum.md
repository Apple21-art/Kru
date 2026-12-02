# Kru R273 — Cross-generation rebuild-lock addendum

**Baseline:** verified R273 source archive (2026-11-17). This is a maintenance
addendum, not a new compiler version or a completed Kru v1 compiler.

## Issue

The R273 release added a kernel-managed `flock` on `.kru-build.lock`, but
historical `tools/development/rebuild_r192_native.sh` through
`rebuild_r272.sh` could still be invoked independently. Those scripts publish
to the same working-tree executables and metadata, and some older versions
briefly or persistently write `compiler/machine/wide180.sha256`. Thus R273's
lock alone did not serialize a concurrent rebuild invoked via a historical
entrypoint.

## Change

All **81** existing historical `rebuild_r*.sh` entrypoints now take the
**same** exclusive, nonblocking `.kru-build.lock` before any build work.
The file descriptor remains open for the entire shell and its children,
including native CLI assembly and post-build tests. A competing rebuild
exits with **status 75**, printing the same message as R273's entrypoint.
R273's existing isolated assembler inputs, staging, rollback and lock remain
unchanged. The native compiler, native CLI and source pin are byte-identical
to the R273 baseline.

## Tests executed

- SHA256 verification of the uploaded R273 manifest before edits: passed.
- `tests/r273/test_cross_generation_lock.py`: 82/82 rebuild scripts reject
  a competing kernel lock with status 75, pass `sh -n`, and preserve compiler,
  CLI, and pin digests.
- `tests/r273/test_rebuild_transaction.py`: four fault injections and existing
  same-generation contention test passed.
- `tests/r272/test_pair_adapter_contract.py`: 605 checks passed.
- `tests/r271/test_pair_source.py`: 2,255 checks passed.
- `tests/r270/test_pair_return_ir32.py`: 1,291 checks passed.
- `tests/r249/test_ssa_wide_native.py`: 67 parity groups passed.
- Normal `rebuild_r273.sh` was executed successfully and reproduced exact
  existing R273 compiler, CLI and installed pin SHA-256 digests.

This is a targeted regression subset, **not a rerun of every R273 historical
regression or all 3,200 malformed packets**. The integrity manifest for this
modified kit has been refreshed separately.

## Known limitations

- The lock is advisory and only protects cooperating `rebuild_r*.sh` scripts;
  direct invocations of other build/publish utilities, external file writes,
  and a process ignoring the lock can still race.
- Historical builders, when run alone, may still use their old, unsafe
  installed-pin update sequence. They are preserved for reproducibility,
  not reclassified as safe modern publishers. For new work, use the R273
  publisher only.
- Installed backend and CLI still cannot be atomically published as one
  multi-file filesystem transaction; an independent concurrent reader or
  abrupt power loss may see a mixed pair.
- No compiler codegen, frontend, SSA, ABI, register allocation, ownership,
  DWARF, auto-vectorization or native self-hosting improvements were made.
  In particular, `ssa-wide-native` still does not accept two-field returns.
- The mature compiler **must not be retired** on this evidence.

## Multi-result SSA implementation contract for a future release

The current binary IR32 pair ABI does not turn the old single-definition
HIR/SSA graph into a multi-value graph. The correct next change needs:

1. **Typed, 32-bit result identities:** a producer may define more than one
   distinct SSA value. A CALL returning a pair produces two distinct typed
   value IDs (not one value with two mutable register aliases). A `RET_PAIR`
   uses two independently verified SSA operands.
2. **Value-based PHIs:** at a join, each returned field gets its own incoming
   edge-indexed PHI; loop backedges, branching calls, and nested forwarding
   must be proven with dominance and complete predecessor coverage.
3. **Liveness and effects:** both results remain independently live while the
   call itself remains an effect root. Dropping an unused field cannot
   accidentally erase the call. Ownership-bearing aggregates cannot be
   accepted until per-result transfer/cleanup rules are proven.
4. **Lowering and ABI:** SSA-to-Machine assigns independent virtual registers
   to each result, properly stages and preserves the internal RAX/RDX return
   convention, and checks call clobbers before emission. The independent
   direct IR32 verifier remains mandatory.
5. **Representation migration:** source/Machine 12-byte records still contain
   16-bit register/operand/CFG indices. Merely widening the wire-format IR32
   records does not lift the source graph limit. A versioned, fail-closed
   source record representation is needed before advertising 32-bit scale.

**Retirement gate remains BLOCKED.** Regression coverage must include
conditional/loop-carried pair PHIs; unused-first and unused-second results;
recursion; nested forwarding; f64/integer pairs; call effects; hostile branch
targets into capture records; divergent return types; resource bounds; and
native executable output parity for every supported legacy program.
