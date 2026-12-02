# Demand-loaded native math pack prototype

User steering prioritizes small selective loads and asks for a measured 122 ms
to 2 ms prototype. Existing complex/science work is checkpointed, not discarded.
The comparison must preserve the same full all-67 computation; also measure
small requested subsets separately. Loading precompiled code is amortized work,
not a claim that cold source compilation or numerical kernels are faster.

## Trust and scope

Prototype stores first-party Kru-compiled function stencils plus rel32 fixups.
Producer runs native source/SSA/Machine checks offline. Its SHA-256 catalog root
and exact 64-byte header are pinned in a freestanding native loader. Arbitrary
user roots are not accepted. This authenticates publisher-selected code, not a
sandbox for malicious trusted code. Numeric function IDs are direct lookup keys;
name lookup/index generation is offline. Source-language file mapping primitives
are unfinished, so loader .S is first-party native code, not falsely labeled .kru.

## Little-endian format (version 1)

Header 64 bytes: magic KRUPK162; u32 version=1,count(1..256),leaf_count(power2),
entry_id; u64 dir_offset=64, reserved=0, blocks_offset, file_bytes, arena_budget.
Header is compared against its embedded trusted 64-byte copy. Directory entries
are 64 bytes (`<Q8I24x`): file_offset, block_bytes, code_bytes, code_offset,
reloc_count, ABI_argc, low_return_tag, high_return_tag, flags=0, then zero padding.
Function ID 0 is the shared panic stencil; actual global function f has ID f+1.

Each 16-byte-aligned block: magic KRBK0162, u32 function_id, u32 reserved=0;
reloc_count pairs(u32 displacement_offset_within_code,u32 target_function_id);
code bytes; log2(leaf_count) sibling digests (32 bytes each).
code_offset=16+8*reloc_count; block_bytes=code_offset+code_bytes+32*depth.
Maximum block 65,536 bytes; arena budget <=4 MiB, sum of aligned block lengths.

Leaf hash = SHA256(byte0 || u32 id || exact_directory_entry || block through
code end). Proof bytes excluded from leaf. Internal hash = SHA256(byte1 || left
digest || right digest). Padding leaf = SHA256(byte2 || u32 id). Root pinned in
loader. Directory changes therefore invalidate that function's proof. All range,
length, ABI and relocation bounds checked before execution/publication.

## Loading and output

Use pread into anonymous RW arena, not executable file-backed mmap: bytes being
hashed cannot later change through concurrent writes to the pack. Only selected
directory entries and blocks/proofs are read. Recursively load referenced callees
and panic stub; reserve address before following edges to support recursion.
Patch copied disp32 values after target addresses are known. Local branches stay
relative inside a stencil. Reject overlapping/out-of-bounds fixup slots. All code
stays non-executable until the entire closure validates; then mprotect RX. No RWX.

CLI: loader PACK ID [up to6 decimal u64 arguments] executes selected scalar entry
and writes one 8-byte RAX result. Argument count must match authenticated ABI;
pair/SSE external entry types are outside this scalar prototype. Internal normal
Kru ABI calls remain unchanged. `loader --emit PACK ID` supports 0/1-argument
program entries and writes a freestanding static-PIE ELF to stdout, with a process
entry shim and only the loaded closure. Errors publish no stdout.

## Evidence

Reconstruct all-67 compiled source from existing tests/r161/test_capacity.py.
Instrument a developer-only copy of Machine emitter to export function positions
and fixups, without changing production compiler or using disassembly guesses.
Verify its ELF bytes equal the released backend. Retain hashes and producer cost.
Test same full source result, subset accuracy, dependency recursion, tamper/truncate
and index/proof failures, unused corruption, W^X and observed read ranges.
Benchmark exact same inputs on same host: source compile, trusted precompiled
whole ELF copy, authenticated selective emit, and direct execution. Report warm
page-cache process end-to-end and loader-only costs separately; do not label
warm files as cold storage. True page eviction is not assumed available.
