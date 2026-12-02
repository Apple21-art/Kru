# Kru R213 — Native Revocable Buffer Ownership

**Date:** 2026-11-13  
**Base:** Verified Kru R212 assembly-native compiler kit  
**Status:** Implemented, native rebuild/recursive bootstrap and full inherited regression chain passed. Not Kru 1.0.

## Architectural defect addressed

R212 buffers were raw mmap data pointers and R191/R192 zero-copy views carried data pointers with an extent but no ownership token. Adding a naive `freebuf`/`munmap` syscall would leave dangling pointers behind in copies, nested views and parameters, resulting in use-after-free. It would also allow an ABA fault when a new mmap reuses an old address. The compiler had no automatic borrow analysis to rule those cases out.

## Native implementation

- `releasebuf(owner:buffer)->i32` is a new typed source builtin and Machine opcode **102**. Successful release returns **0**. Releasing a view, an already-released owner or a null handle traps with status **101**. Invalid source or Machine types and reserved operand fields are rejected before writing an executable.
- Buffers from both `buf` and `buf64` are now **tagged, immutable owner descriptors**. Each descriptor records data address, checked length and a pointer to itself. A view records its bounded data address, length and pointer to that root owner. Nesting propagates the same owner token. Alias copies and interprocedural buffer arguments preserve the handle.
- The owner descriptor remains allocated after release as a **revocation tombstone**. The underlying mmap allocation is released using raw Linux `munmap` syscall 11; the root pointer is then set to zero. All indexed reads/writes, length operations, slices, bulk fill/copy, and read/write buffer I/O check the owner before data access and trap **101** on revocation, including through nested views. Tombstones prevent stale handles from silently becoming valid when mmap recycles virtual addresses.
- The metadata uses **24 bytes per created owner/view**. A 4 KiB slab safely holds **170 descriptors (4080 bytes)**; the remaining 16 bytes avoid page overflow. The slab stays live until process exit by design. No garbage collector, heap manager, libc, C, LLVM, helper runtime, dynamic linker or new CPU extensions are used. Both native compiler and generated programs remain baseline x86-64.
- Compiler integration crosses source parsing, source typing, typed Machine IR validation, definite-assignment operand uses, side-effect and epoch barriers, pruning, code emission, pinned native driver and CLI help. Release is not constant-foldable, speculatable, or removable even when its numeric result is unused.

**Important semantic detail:** `releasebuf` is an **explicit, revoking release**, not implicit reference counting. It does not wait for existing views to disappear; they are invalidated and their next access traps. It requires a known owner, not a view. The metadata slab persists to support revocation, so this is not zero-overhead metadata or a complete ownership/borrow checker. Applications still need to release buffers explicitly.

## Verification

- **192 focused R213 checks**: all four normal/debug/baseline combinations, valid owner flows, nested views, all 14 stale-view API access modes, double release, illegal view releases, aliases, a 512-cycle mmap-address-reuse stress case, and typed raw Machine IR positive/negative protocol gates.
- **Complete inherited R212–R180 regression chain passed**, including native source/typed Machine verifier, optimizer/CSE/CFG, ABI/XMM calls, DWARF, tail recursion, register allocation, large memory (5 GiB sparse), baseline CPU scan and fixed-point native bootstrap. See release log or reproduce using `sh tools/development/rebuild_r213_native.sh`.
- Raw Machine IR opcode 102 has strict `i32` destination, `buffer` source and no additional operand or immediate; malformed packets are rejected without producing an ELF.
- Existing R191 views and R193 64-bit bulk buffer tests still pass.

## Explicit measured trade-off

The common, pre-existing buffer/view/fill fixture `r213_compare_common.kru` returned **32** on both R212 and R213. Its default generated executable increased from **1,142 bytes to 1,373 bytes (+231 bytes)** because it now contains descriptor allocation and revocation checks. This feature prioritizes safe reclaimability over minimizing code size of tiny buffer-heavy executables. Do not infer a universal speedup or size reduction.

## Missing systems — R213 is not a completed Kru 1.0

1. Unified full-language typed HIR and complete SSA with precise alias/effect semantics for all source forms.
2. Unrestricted, verified GPR/XMM allocation, splitting/rematerialization and spill scheduling.
3. A static owner/borrow checker, deterministic automatic lifetime insertion, and fully reclaimed metadata. R213 provides **explicit** reclamation with dynamic revocation only.
4. General aggregate/FFI ABI classification, symbol resolution and object/link interoperability.
5. Full IEEE floating-point semantics, exception handling and deterministic portable libm.
6. Additional ISA/OS backends and independent QEMU cross-generation execution; QEMU is unavailable in this environment.

No CPU backend/FFI/full SSA completion is claimed without executable implementation and independent verification.

## Changed paths

- `compiler/machine/wide213_ownership.S` — source builtin, typed opcode lowering, slab allocator, checked munmap
- `compiler/machine/wide189_memory.S`, `wide193_large_memory.S`, `wide191_slice.S` — root and view descriptors with checked resolves
- `compiler/machine/wide180_source.S`, `wide179.S`, `wide179_types.S`, `wide179_verify.S`, `wide182_opt.S`, `wide182_prune.S` — parser/validator/effect integration
- `compiler/native_driver/driver75.S`, `commands165.S` — current CLI version and help
- `tests/r213/native_buffer_ownership.sh`, `raw_release_packet.S`, `source_cli.kru` — executable regression
- `tools/development/rebuild_r213_native.sh` — full inherited native regression gate
- `compiler/machine/WIDE213.md`, `README.md`, `VERSION`, `KIT.json`, `SHA256SUMS` — protocol and release metadata
