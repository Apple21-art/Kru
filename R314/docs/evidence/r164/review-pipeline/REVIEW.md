# Independent R164 compiler and demand-pack review

Disposition: no unresolved Critical or Important finding in the reviewed final compiler/pack sources. One Important importer regression was reported to the owner, corrected, and retested. This is a scoped engineering review, not a blanket safety claim about Kru or competitors.

## Finding found and closed

**Important — a later namespace call corrupted an earlier struct field whose identifier ended with the same path.** The first owner fix used `codepart=${codepart/"$dotted_path"/"$dotted_replacement"}` at the then-current `tools/modules/resolve.sh:218`. Bash replaced the first textual occurrence of `z.x`, including the suffix inside the valid field `az.x`, even though the regex had matched the later call `z.x(2u64)`.

Reproduction:

```kru
use pair as z;
fn main()->i32{let az:=z.make(2u64,9u64);assert_equal(az.x,z.x(2u64));ret 0}
```

The module defines `struct P{x:u64,y:u64}`, `make`, and `x`. Resolution initially produced `assert_equal(az::x,pair::x(2u64))`. The owner now replaces the entire matched call prefix, including whitespace and `(` (`tools/modules/resolve.sh:215-219`). Independent retesting preserves `az.x`, rewrites the namespace call correctly, and passes `fast-build`, `build`, and `object`. Generated reproduction files are under `build/review-pipeline/importer`.

## Compiler review and independent verification

- The source parser admits opcode 60 only with two exact `u64` inputs and a `u64` result (`compiler/frontend/source37.S:1397`). HIR shape validation checks both operand IDs, reserved immediate, and typed mode; typed validation checks all three identities (`compiler/ssa/ssa37.S:533`, `:979`). The new operation participates in operand renaming, pure demand classification, pruning, and CSE equality without reusing low-product integer folding.
- Machine validation requires the typed 62/161 family, zero immediate, exact `u64` identities for destination and both operands, and generic definite assignment (`compiler/machine/machine37.S:376`, `:720`, `:928`). Generic liveness consumes both operands. Both physical register banks exclude RAX, RCX, and RDX; argument staging precedes body emission (`:5307`). The emitter loads both operands before writing an aliased destination (`:1787`).
- The pair PHI terminal witness uses two new, initialized vregs after the existing definition/staging ranges, assigns the declared low/high scalar tags, and emits RET2 without retagging parameters (`compiler/ssa/ssa37.S:6186`). The added two-register range is rejected unless both registers fit below 254.
- The aggregate writer reserves function descriptors plus the largest promoted typed trailer before allowing record emission (`compiler/ssa/ssa37.S:5724`). Every record is checked before writing (`:5604`), every function remains bounded to 511 records (`:6251`), and promoted output includes the required high-return tag tail (`:6275`).

`review_checks.py` independently assembled the source, SSA, and Machine ledgers and compared all three byte-for-byte to final pinned executables. It then ran:

1. 96 native executions of 24 independently generated bigint-oracle programs, covering ordinary SSA, demand, CSE, and effect/prune paths. Each execution checks both branch outcomes, repeated high products, and downstream dependencies.
2. 72 hand-built mutable Machine programs covering `dst == left`, `dst == right`, and independent destination, with exact 64-bit comparison gates.
3. Hand-built legacy KRHIR059 boundary cases: a function of exactly 511 Machine records compiles and executes; 512 rejects with no output. Aggregate output of exactly 32768 bytes / 1836 Machine records compiles and executes; the next record rejects with no output. These tests force call-argument staging instead of relying on the standard library's existing 605-record example.
4. The final SSA pin independently materializes through the actual R2 executable from its 45840-byte binary bundle and equals the 45776-byte pinned ELF (SHA256 `0ecf7c5f9aba2f0f661960e85dd8ea150b879a07832aa7e9eef8e8c7935c551a`). Its PT_LOAD segments are RX, R/NX, and RW/NX on disjoint page-rounded address ranges; GNU_STACK is RW/NX. The independent source/SSA/Machine reconstruction uses the final linker options, including `--rosegment` for SSA.

## Demand-pack review and independent verification

Reviewed `compiler/pack164/loader.S` and `tools/development/build_pack164.py`, including the frozen R163 format control. The independent Merkle verifier does not import the producer or existing pack test helpers. It reconstructs all leaf hashes from exact directory bytes and private payload bytes, recursively recomputes the tree root, verifies every physical bottom/upper proof path, and compares all normalized R163 stencil bytes.

The frozen control has 154 stencils, 256 padded leaves, depth 8, maximum transient proof path 256 bytes, and exactly 81056 pack bytes. All 154 proofs and normalized frozen R163 payload identities pass; the provider ELF is identical to the immutable baseline.

Bounds and lifetime arguments checked in source:

- Directory entry bytes are private stack copies and all 64 bytes, including flags and upper pointer, enter the leaf hash (`loader.S:238`, `:380`). Block ranges check lower bound, alignment, length, carry, and upper bound before copying (`:245`). Code/relocation lengths are recomputed in 64-bit arithmetic before permanent reservation.
- Upper pointers intentionally identify byte strings and may be unaligned. Addition carry and file bounds are checked. Anchor pointers must end at the exact block tail; ordinary pointers must be disjoint from the full own block (`:293`). Flags are exactly zero or bit 1, and reserved fields are zero.
- Each load reserves only its permanent payload. The arena includes an additional `32 * depth <= 256` bytes for its current transient proof. Proof consumption and root verification complete before recursive loads can reuse that space. Relocation tables and executable bytes remain in permanent private payload storage.
- A group commitment is marked valid only after proof verification against the trusted root (`:485`). On a cache hit, the current payload and bottom proof are still copied, hashed, and compared with that commitment (`:423`). The cached anchor can omit upper bytes only after full structural entry validation.
- State/address publication occurs after authentication and relocation validation. Recursive reservation cycles therefore reference authenticated payloads. Compaction first computes addresses, then patches all old code while every relocation table remains intact, then moves code downward in original allocation order (`:575`). Full metadata/scratch pages are unconditionally unmapped before RX for both execution and emission (`:175`).

`pack_checks.py` constructs its own complete signed test packs and catalogs, independent of the production originator and existing fixture helpers. It verifies:

- 557 native selected-function loads across 2, 3, 5, 6, 7, 15, 17, 255, and 256 entries, exercising partial groups, different anchor positions, and valid unaligned proof offsets.
- 13 freshly signed malformed directory cases: anchor tail offsets both directions; proof overlap at the first or last owned byte; pointers below payload space; 64-bit addition overflow; invalid flags; relocation-count/code-offset inconsistency; zero code; unaligned payload; payload range overflow. All reject with no stdout.
- Exact 65536-byte full block accepted, 65537-byte block rejected.
- Native `/proc/PID/maps` observations after mprotect for run and emit of a 256-leaf fixture with 4080 permanent bytes and a 256-byte transient path. The initial size calculation requires 8192 bytes; after compaction both paths retain exactly one 4096-byte anonymous RX arena and no RWX mapping. Emission produces a 4576-byte ELF which executes successfully.

Reports pin the reviewed production source hashes. The main runtime provider may subsequently be regenerated for the updated mathematics; frozen-format identity results apply to `build/evidence/pack164-format-control`. No timing or blanket competitor-safety conclusion is made.

## Reproduce

```sh
python3 docs/evidence/r164/review-pipeline/review_checks.py
python3 docs/evidence/r164/review-pipeline/pack_checks.py
```

Evidence: `results.json`, `pack-results.json`. Only review harnesses/reports were added under this directory. Generated code and binaries are under `build/review-pipeline`; production files were not edited by this reviewer.
