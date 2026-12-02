# Native function-local SSA boundary, private R150

`./kru typed-fnir source.kru output.fn150` emits typed function-local SSA.
`./kru fnir-machine input.fn150 output.machine` independently verifies and lowers it.
`./kru fnir-build input.fn150 output.elf` produces the direct executable.
These full-kit diagnostic/export commands use the existing shell wrapper and
checksum-pinned first-party native stages; Python is a development oracle only.
The smaller image-only profiles expose their existing compile commands, not these exports.

The standalone SSA stage accepts `--function-ir` with typed HIR, canonical typed
SSA, or this format on stdin. Without the flag it automatically recognizes local
SSA and produces the existing Machine IR. Its legacy input/output paths remain
supported. The default fused compiler excludes this code and is byte-identical
to R149.1. Source semantics and generated code are unchanged.

## Wire v1

Little-endian fields. The 72-byte header contains the 8-byte magic `KRFN0150`,
eight u32 fields `(version=1, function_count, node_count, phi_count, hir_bytes,
total_bytes, canonical_ssa_bytes, reserved=0)`, and a 32-byte SHA-256 of the
restored canonical SSA. This digest is an identity/corruption check, not artifact
authentication or a replacement for semantic validation.

Each function has a 16-byte directory entry `(first_legacy_node, node_count,
parameter_count, surviving_phi_count)`. Entries partition all instruction records
in source order. Each surviving PHI has an 8-byte compatibility entry
`(function_index, legacy_phi_identity)`, in original serialization order.
The remaining bytes are the typed legacy SSA carrier with local executable refs.
The header, directory, compatibility entries and carrier must agree exactly.

A nonzero value reference is a tagged u32:

| High nibble | Low 28 bits | Meaning |
| --- | --- | --- |
| 1 | instruction index + 1 | Instruction within the owning function |
| 2 | parameter index + 1 | Parameter within that function |
| 3 | surviving PHI ordinal + 1 | PHI within that function, original serialization order |

Zero is absent. Unknown tags, zero payloads and out-of-range payloads are invalid.
A control target uses tag 1; its instruction index is zero-based before tagging.
A PHI predecessor of `0xffffffff` denotes the synthetic function-entry edge.
Callee declaration indices, scalar immediates, source vregs, and type tags retain
their existing meanings; they are not value references. Reachable instruction
ordinals are function-local zero-based indices; unreachable zero records stay zero.
CALL/CALL2 arguments are transformed, but their callee declaration IDs are not.

The consumer bounds-checks the complete envelope and function/PHI maps, restores
the canonical carrier, checks its digest, and runs the existing independent
HIR-to-SSA reconstruction/CFG/type/dominance verifier before emitting Machine IR.
Even a matching digest cannot authorize a changed SSA claim: a dedicated regression
changes a legal same-function operand, recomputes the digest, and requires rejection.
No output bytes are published on a rejected input. The wrapper writes to a private
output-directory temporary and renames only after all native stages succeed.
No new fsync/power-loss durability guarantee is implied.

## Deliberate compatibility cost

This is a native format boundary, not a streaming optimizer. The whole HIR witness,
legacy PHI allocation tokens, fixed buffers, 511-record ceiling, 254 source-vreg
ceiling and 64-function bound remain. The stage ABI allows 16 parameter slots;
the source parser's existing 12-parameter rule is unchanged. It adds no first-class
BigInt, float, array, allocator or native-library call language features.

The standalone SSA ELF grows from 41,680 to 45,776 bytes, below its existing 49,152
byte bootstrap-image budget. The fused image stays 84,608 bytes. The local envelope
adds `72 + 16*function_count + 8*phi_count` bytes. Conversion/hash work and private
maps add time/storage; they are measured as costs, not described as speed or RAM
improvements. Larger-scale per-function optimization and lifted limits are later work.

## Development verification

`bash tests/r150/run.sh` exercises native/reference equality, legacy-stage Machine
parity, typed HIR and SSA producers, native CLI executable parity/error atomicity,
120 generated loops, 64 source fixtures, 400 deterministic damaged packets,
tag boundaries and digest-valid semantic corruption. A deliberate SIGSEGV stub
checks that malformed-input tests require status 1 and cannot pass on a crash. The old native stage is frozen
as a test-only hex ledger with a checked SHA-256. The first-party production path
does not reconstruct or invoke that test oracle.
