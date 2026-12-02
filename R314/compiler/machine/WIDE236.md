# R236 — SSE2 verified byte-expression lowering

This release widens a **restricted post-verification Machine IR subset**:
contiguous, unit-stride byte-buffer elementwise operations with one load and
one store, a signed induction bound and step +1, up to two commutative
`AND32/XOR32/OR32` nodes with i32 loop-invariant masks. No C, LLVM, Python,
or third-party compiler runtime is used in production; development tests use
Python offline.

## Proof obligations

- Single-entry backedge, ordered live records, no alternate interior entries.
- Complete index/descriptor and mask typing validation from the native verifier.
- Every scratch ID has a bounded lifetime, is distinct, and cannot overwrite
  induction, bound, descriptor, or mask IDs.
- The second ALU result is consumed by the actual store; only a **private**
  synthetic store witness is supplied to the existing single-op recognizer.
- The vector prefix only executes for nonnegative starts and at least 32
  iterations, and after full source and destination descriptor extent checks.
- Out-of-range masks and harmful forward overlap go through the original
  scalar loop, retaining source-order faults and partial writes.
- Proofs are budgeted at 64 independent backedges and do not cross overlapping
  loop instruction intervals.

## Implementation

Assembly source: `compiler/machine/wide230_vector.S`. R236 adds a second
broadcast mask in `xmm6`, retains the first in `xmm7`, emits 32 bytes per
iteration using only baseline SSE2, then executes the original scalar tail.
The proof table stores second-mask and two-opcode metadata per accepted loop.
The ten-record pointer array reserves 80 bytes, eliminating a previous
out-of-bounds write into alignment padding.

## Verification

Run `tests/r236_native_byte_maps.py` and
`tests/r236_native_chain_maps.py`; both require literal emitted SIMD opcodes
rather than relying solely on optimized/scalar output equality. Full inherited
release tests are available via `tools/development/rebuild_r236_native.sh`.

## Not supported yet

Arbitrary elementwise DAGs, two-node inline-literal masks, multiple independent
array loads, multiple stores, noncontiguous strides, general alias proofs,
loop-carried recurrences, predication, reductions beyond byte sums,
float/typed numeric SIMD, and target-specific AVX/NEON. This does not establish
full general SSA auto-vectorization or 1.0 readiness.
