# R257 — independent ERMS probing and checked-byte helper outlining

## Correct ISA activation

In R256, ERMS detection occurred only after success through XSAVE, OSXSAVE,
AVX and XGETBV checks. This conflated a baseline scalar CPUID.7 enhancement
with optional vector state. R257 queries CPUID.7 independently, immediately
sets the ERMS feature flag when present, then tests whether AVX2/AVX-512F
could safely be enabled. If the OS does not enable AVX state or a CPU lacks
AVX, the scalar ERMS path stays available. XGETBV is still never executed
without OSXSAVE and supporting CPU bits. CPUID leaf 7 is queried once; EBX
is cached across the subsequent CPUID.1 query. All fragment branches remain
relative; no patching of executable code occurs at runtime.

## Size-sensitive, not size-at-any-cost

The strict IR32 emitter counts validated byte-get (opcode 53) and byte-set
(opcode 54) sites. For at least two sites, it can emit a checked getter/setter
once and use rel32 CALLs, without duplicating bounds and root revocation
checks. Entry jumps skip helper bodies. Sparse sites remain inline.

The initial naive outlined implementation measurably slowed a five-million
iteration loop by ~10% on the test VM. R257 therefore disables checked-byte
outlining for compiled programs containing any backward CFG edge or an explicit
source-level function call. This is conservative and not an optimal
interprocedural cost model, but avoids the demonstrated hot-loop regression.
Compiler output on that stress case is byte-for-byte identical to R256.

## Verified evidence and remaining blockers

- 13 independently mocked CPUID / OS-state profiles including ERMS without AVX.
- Direct adaptive/baseline/mature/staged-IR32 differential runs.
- Invalid byte index, stale-root and invalid view traps.
- Malformed typed IR32 packet rejection with no executable publication.
- Inherited R242–R256 suites, including large IR32 graphs and mutation corpus.
- 32 static get+set pairs: generated ELF 11,517 B -> 6,977 B (39.4% less).

No complete nominal aggregate lowering, SysV ABI/FFI parity, general register
allocation/spilling, complete ownership, DWARF parity, native bootstrap or
cross-generation emulation proof is established. Legacy removal stays blocked.
