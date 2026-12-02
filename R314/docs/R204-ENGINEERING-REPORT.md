# Kru R204 engineering report — process CPU cache and source-accurate DWARF names

**Status:** verified integrated Linux x86-64 assembly-native working-kit update,
not a completed generalized compiler. Parent: independent R203 release.

## Actual code changes

- Added `wide204_cpu_cache.S`: live-feature scan, startup CPUID, two unique
  RIP-rel fixup targets, ELF64 anonymous RW feature segment. R203's
  per-function CPUID emitter is removed; all bit operations retain baseline
  fallbacks. The runtime-feature program now has *three* statically decoded
  CPUID instructions in `_start`, versus *six* across two feature-bearing
  functions in the R203 reference fixture; importantly, R204 executes the
  startup probes once regardless of recursion or calls.
- Added `wide204_debugnames.S`: captures source formal spelling during first
  signature scan, before source text is overwritten, and exposes original
  names and typed arguments in the DWARF v2 DIE graph. Raw typed packets keep
  synthesized argument names.
- Modified native executable ELF writer: a zero-file-size RW PT_LOAD at the
  first virtual page after RX text, no writable executable mapping and no
  4096-byte pad inserted in the output. Debug metadata remains non-loadable.
- Updated public CLI version, native image pin and source build scripts,
  integrated test harness and documentation.

## Measured fixture, code bytes (not runtime-speed claims)

Fixture: `tests/r204/cpu_memory_debug.kru`, which exercises recursion, nested
buffer views, 64-bit indexing, and both feature-gated operations.

| Output | Independent R203 | R204 | Exit status |
|---|---:|---:|---:|
| Linux ELF without debug | 2,318 bytes | 2,257 bytes | 99 |
| Linux ELF with DWARF | 3,848 bytes | 3,816 bytes | 99 |

The anonymous feature page consumes a runtime virtual mapping and demand-zero
memory even though its `p_filesz=0`; no claim of zero runtime memory cost.

## Testing and reproducibility

Run `sh tools/development/rebuild_r204_native.sh`, then
`sh tests/r204/native_integrated.sh` to test native source compilation,
process-wide feature dispatch and forced baseline, RW/RX load permissions,
DWARF names, recursion, and nested buffer safety. The complete rebuild script
also runs all inherited R203..R180 optimizer, large-memory, floating-point,
raw Machine, baseline ISA, and native bootstrap gates.

The manifest is SHA-256 integrity evidence of a locally generated archive, not
cryptographic identity authentication or a signed release. QEMU cross-CPU
execution and non-Linux loading are **not** verified.

## Scope still outstanding

1. Unified full-language typed HIR/SSA and dominance-correct phi/block
   parameters, out-of-SSA lowering, and CFG-wide pass management.
2. General global physical-register allocation and robust integer/floating
   spill, coalescing and rematerialization.
3. Provenance and explicitly checked buffer ownership/reclamation, including
   safe borrowed view lifetimes and reclamation without dangling aliases.
4. Aggregate layout and all System V argument/return/FFI conventions.
5. Comprehensive floating-point rules and optimization, including rounding,
   exceptions, NaNs, and ABI-compatible float calling.
6. DWARF variable locations and lexical scope ranges, more CPU feature
   families, AArch64 and other backends, and real QEMU compatibility evidence.

These are still substantial, unimplemented subsystems; the R204 release does
not claim to finish them.
