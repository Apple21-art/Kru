# Kru R210 — Expanded Native Source Capacity and Demand-Mapped Verifier

**Status:** Built from the actual R209 native compiler kit; verified release
candidate. **Not** a finished generalized programming language compiler.

**Target:** Linux x86-64 freestanding native toolchain; the production compiler
is handwritten x86-64 assembly and produces ELF64 directly. C, Python,
LLVM, libc, and a host assembler or linker are not invoked to compile user
Kru programs. Assembly/link tools and scripting can be used to rebuild,
audit, and package the release.

## Architecture implemented

R210 fixes a concrete inconsistency in Kru's wide-native pipeline. R209's
serialized Machine format already held up to 65,535 records in a module, but
individual functions, the native source scratch buffer, CFG scratch tables,
interval-sort buckets and definite-assignment verifier were capped at 4,095
records. R210 raises that *function* bound to 16,383 and the independent
per-function tracked-value limit from 8,192 to 16,384. The actual generator,
source parser, sparse predecessor lists, DVE queue, interval allocator, GPR
candidate selection, and DWARF source-line tracking are resized consistently.

The biggest memory change replaces a monolithic 8 MiB `.bss` reservation for
the verifier's IN/OUT sets with mmap-backed matrices allocated on demand. The
native verifier uses two 2,048-byte rows per record for 16,384-bit must-defined
sets, grows only for a larger function, reuses that high-water allocation for
subsequent functions, and munmaps its superseded arena. No allocation code or
tracking metadata is added to the user's generated executable.

This replaces oversized *compiler scratch*, rather than changing Kru's
external ABI or promising a garbage collector. A large compilation can still
consume significant resident memory; record and value limits are explicit.

## Failure found and repaired

A stress test exceeding the former 4,095-record ceiling caused the first
expanded compiler to segfault near ELF relocation patching. The failure was
traced to R199's stable interval ordering: the bucket table still allocated
only 4,097 `u32` entries although it indexed by the full function record
count. Larger functions wrote beyond it, corrupting the adjacent `root_call_patch`
pointer. The table is now 16,384 entries. Repeated compilation tests of
functions with 5,300 consecutive assignments complete correctly in all four
build modes; a 5,500-assignment input exceeds the new source-record ceiling
and is rejected without producing a partial ELF.

## Measured results

| Check | Result |
|---|---|
| R210 focused checks | 42 passed |
| R209 tail-call suite | 96 passed |
| R208 and all other inherited R207–R180 native regression suites | Passed |
| Native bootstrap | R0/R1/R2 fixed point and image pins passed |
| 5,300-assignment source, optimized/debug/baseline/combined | All compile and return 180 (5300 mod 256) |
| 1,900-assignment source (beyond old record limit) | Compiles and returns 108 in all four modes |
| Multi-function verifier arena growth | Compiles and returns 152 in all four modes |
| Large backward-edge CFG | Compiles and returns 170 in all four modes |
| 5,500-assignment source | Rejected in all four modes, no ELF published |
| Native backend stripped executable | 66,256 bytes (same as R209) |
| Native backend static `.bss` | 27,166,944 bytes R209 → 19,704,064 bytes R210 |
| BSS reduction | 7,462,880 bytes (7.12 MiB, 27.5%) |
| Peak RSS for the 5,300-assignment fixture, this Linux environment | ~65 MiB (input dependent) |

The BSS reduction is virtual/static allocation, **not** a blanket claim of
lower RSS for all programs. `mmap` and page-fault behavior depends on input
size, runtime execution, and kernel. These tests certify the specified cases,
not all 16,383-record CFG shapes. Existing R209 scalar generated binaries
were also checked for byte-identical output on a small fixture.

All new generated ELF functions retain the same native calling convention,
source syntax and typed Machine record format. The only R184 test change is a
version-gated larger negative fixture. The original legacy 4,100-operation
failure assertion remains available when its R210 flag is not set.

## Source locations

- `compiler/machine/wide179_verify.S`: sized-on-demand verifier IN/OUT
  analysis arenas and 16,384-value bitsets
- `compiler/machine/wide179.S`: native function record bound, physical
  value/frame tables, wider interval-sort buckets
- `compiler/machine/wide180_source.S`: larger source record and branch patch
  storage
- `compiler/machine/wide183_for.S`, `wide182_prune.S`, `wide194_slots.S`:
  loop/CFG worklist and allocation limits
- `compiler/machine/wide202_debug.S`: expanded debug record-line storage
- `tests/r210/native_scaling.sh`: native executable stress and negative cases
- `tools/development/rebuild_r210_native.sh`: complete regression chain and
  native driver/bootstrap rebuild
- `compiler/machine/WIDE210.md`: specific protocol and implementation contract

## Still unfinished

**Kru is not yet 1.0.** R210 does not implement unified full-language HIR/SSA,
unrestricted GPR/XMM allocation and splitting, ownership-safe buffer
reclamation with zero-copy views, complete aggregate/foreign SysV ABI,
full IEEE-754/fenv and deterministic transcendentals, or additional CPU/OS
backends. QEMU cross-generation execution was not newly verified. The compiler
continues to distinguish wide-build from the inherited older `build` path.

The correct engineering claim is an actual native architecture and capacity
upgrade, not completion of all long-term compiler requirements.
