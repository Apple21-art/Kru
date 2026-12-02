# R162 independent security and correctness review

Verdict: **Ready for the stated publisher-trusted Linux x86-64 prototype scope.**
No reproducible blocking security or correctness defect was found. This is a
bounded implementation review and adversarial test pass, not a formal proof or
an endorsement of arbitrary native code.

The reviewed loader source SHA-256 is
`3aeb15e9b3ddc94f9810be33ba097cb5f93244d7b96cb6aa56c64f1c0df88e80`;
binary SHA-256 is
`a4a0882f61f83a905555fdca13b05404f919303b272b77758fa0bb456cf40f9f`.
Results are bound to these bytes and the catalog root recorded in `results.json`.

## Findings

No High, Medium, or blocking Low finding.

One nonblocking documentation discrepancy was reported to the implementation
owner: `docs/pack162-loader.md`, in its invocation and memory-lifetime sections,
still described the earlier emission layout as retaining proof/relocation
metadata and leaving displacements unchanged. The final implementation compacts
and repatches emitted code. This does not affect executable correctness; that
description should be updated before presenting final documentation.

## Independent evidence

Replay: `python3 evidence/r162/pack-review/replay.py` from repository root.
All fixture binaries and catalogs are generated under a temporary directory;
the replay never modifies the production loader, catalog, pack, or tests.

- Reconstructed all 154 authenticated leaves, every sibling path, and the
  publisher catalog root independently using Python SHA-256.
- Replayed the instrumented emitter against the existing Machine IR and
  confirmed canonical ELF equality. Reversed every pack relocation and recovered
  all 154 canonical stencils byte-for-byte.
- Independently walked dependencies, assigned aligned compact addresses, patched
  code, and compared every emitted code/padding byte for all 130 externally
  eligible zero/one-argument roots. ELF segment sizes and shim destinations also
  matched the independent model.
- Rejected 256 deterministic one-bit mutations across the selected header,
  directory entry, block header, code and proof, always with exit 1 and no stdout.
- Built fresh, separately pinned test catalogs for actual 1,000-call mutual
  recursion; maximum count 256 with a 255-deep active call/dependency chain;
  external ID 255; and a 60,006-byte stencil whose downward compaction overlaps
  its source. Direct execution and emitted execution passed, and the overlapping
  copy preserved every original code byte.
- Independently reran the production regression harness: 12/12 passed.

Full machine-readable results: `results.json`. Regression output:
`regression.log`. Existing implementation-owner malformed authenticated catalog
tests were read, but are not counted as independently designed cases here.

## Critical invariants inspected

- `compiler/pack162/loader.S:48`: opens the descriptor without following a final
  symlink and with NONBLOCK, rejects non-regular files via descriptor-based
  fstat, checks pinned size, and compares the complete pinned header.
- `compiler/pack162/loader.S:217`: directory/block lengths and offsets use
  widened arithmetic before allocation or reading; count, proof depth, code
  offset, total length, budget and ABI/tag restrictions bound the subsequent
  accesses. Selected IDs and referenced IDs are checked before table indexing.
- `compiler/pack162/loader.S:294`: the leaf includes a domain byte, the requested
  ID, the exact private directory entry, and the copied block through code end.
  Proof depth and orientation are derived from pinned data and ID; the final
  digest must equal the embedded root.
- `compiler/pack162/loader.S:351`: sorted nonoverlapping fixup slots must fit
  inside authenticated code and reference an in-range target. Only then is
  the address published as state 1, making cyclic graph reservation safe.
  Execution starts only after recursive loading returns and the full arena is RX.
- `compiler/pack162/loader.S:430`: compaction establishes all target addresses,
  repatches all old code while every fixup table remains intact, then copies
  downward in allocation order. Each compact aligned prefix is no larger than
  its old block prefix, so moves/padding cannot destroy a later source block.
- `compiler/pack162/loader.S:165`: anonymous copied bytes transition RW to RX
  once, after validation and optional compaction. There is no executable
  file-backed mapping or RWX allocation. Later writes to the pack cannot alter
  the authenticated copies. A file mutation during reading must still produce
  the pinned leaf/proof; otherwise authentication fails.
- `tools/development/build_pack162.py:88`: compiler-derived function/patch
  metadata comes from the instrumented emitter, with byte equality against the
  released emitter. Pack fixups are not inferred from disassembly. The producer
  constrains parameters to supported integer-register tags before publishing.

## Limits and claims deliberately not approved

- No sandbox claim: a publisher who signs malicious instructions has authorized
  arbitrary native execution. Authentication is not instruction validation or a
  numerical correctness proof.
- No universal speed claim, GMP/NumPy comparison, or 122 ms to 2 ms result is
  approved by this review. Final benchmark artifacts were not available at the
  time of review. Source compilation, whole-ELF copying, authenticated emission,
  and direct execution must be separately labeled; offline compilation cost is
  amortized, and warm page-cache timings must not be called cold-storage timings.
- Existing all-67 assertions and targeted integer/modular tests pass; exhaustive
  accuracy/domain behavior of all math implementations was not re-proven.
- The SHA implementation was inspected and exercised through independently
  reconstructed catalog authentication, but no fresh full cryptographic
  implementation certification was attempted.
- Source inspection establishes the W^X/syscall path; this review makes no claim
  of independent kernel tracing. Environment ptrace restrictions precluded that
  form of observation; any separately instrumented syscall evidence must identify
  that instrumentation and its relation to the released binary.
- Streaming output can be partial after an output-device error. Structural and
  authentication rejection paths publish no stdout before validation, which is
  the relevant tested fail-closed boundary.
- The emitted ELF preserves relative control flow and the scalar ABI for this
  pack. A general arbitrary ELF splitter, data-segment relocator, or untrusted
  plugin loader is outside the reviewed format and scope.
