# Kru R188 — narrow integer and native input milestone

12 November 2026 · Linux x86-64 · Experimental working kit

## What was shipped

This iteration implements distinct native source and typed-Machine support
for `u8`, `u16`, `i8`, and `i16`; 8/16-bit sign/zero extension on assignment,
mutable update, call boundaries and results; narrow-width shifts and signed
division-overflow guards; literal bounds; and source `getc()` with Linux
syscall-only stdin reads. Every compiler change is handwritten assembly.
Existing ordinary `build`/`fast-build` still use the legacy optimized path
when successful and automatically retry the pinned native wide compiler on
supported new-language diagnostics. The release pin/seed chunks and native
CLI have been regenerated.

This is a functional generalization, not the completed general-purpose
compiler. In particular, four new integer types do **not** imply first-class
source pointers, arrays, writable memory, full aggregate ABIs, f64 source,
whole-program ISA multiversioning or unified full-language wide SSA.

## Contracts and correctness

- Distinct scalar type tags 5/6/7/8; formal parameters may occupy all 16 ABI
  argument positions; all narrow results are normalized with baseline x86-64
  sign/zero extension instructions.
- Unsigned and signed typed comparisons use the appropriate 32-bit comparison
  without confusing values such as `u8(255)` and `i8(-1)`.
- Narrow additions, subtractions and multiplication wrap to width; shift
  counts outside 0..width-1 trap with status 101; signed minimum divided by
  -1 traps with status 101 (including remainder).
- Typed constant folding does not assume the host 32/64-bit result is the
  narrow result. Unused pure calculations remain eligible for safe pruning.
- Source `getc()` is effectful even if unused; it returns the byte 0..255,
  -1 on EOF, or negative syscall error. It reads stdin one byte at a time.
- No Python/C/LLVM or external compiler is used when compiling `.kru`.
  GNU `as` and `ld` were only used offline to originate and verify the
  release's first-party native executables.

## Verification evidence

- `tests/r188/native_narrow_types.sh` passes 88 tests including 60 shell-oracle
  arithmetic executions, four type families, 16 arguments, high-bit values,
  optimizer effects, binary stdin echo, EOF, a 300-update loop exercising
  wide-register lowering, and negative cases.
- Inherited R182 automatic native optimizer suite passed 267 checks; R185
  multi-function 27 checks; R186 source 31 checks; R187 source 36 checks;
  R184 transactional fallback 56 assertions; R181 CPU-dispatch suite passed.
- Native bootstrap and pin checking passed after reassembly. Refer to the
  release's `SHA256SUMS` and native pin files for binary identities.
- No QEMU old-CPU matrix was run here; compatibility remains a baseline ISA
  design target rather than cross-generation certification. The opt-in
  `tests/r188/qemu_narrow_matrix.sh` explicitly returned SKIP=77.

## Performance and footprint

Both R187 and R188 stripped `kru-wide180` binaries are 29,480 bytes; the
public CLI decreased from 40,448 to 40,440 bytes. New narrow operations
bear the normalization work; i32-only source keeps the old optimized path.
One i32-only source produced a byte-identical 709-byte executable under
R187 and R188. In a local, 24-trial warm-cache, rotating-pair `fast-build`
measurement, the R187 median was 3,716.5 microseconds and R188 was 3,926
microseconds. That difference is not a reproducible general latency claim.
No independent throughput win over GCC/Clang is claimed; competitor work
requires matched semantic contracts, raw timings and CPU-model validation.

## Outstanding architectural work

Unified full-language wide HIR/SSA; safe source memory and arrays; structs
and general SysV aggregate passing; source binary64; section/symbol/line
metadata; per-function optimization and code caches; actual compiler-generated
CPU specialization/dispatch; incremental compilation; cross-CPU/QEMU tests;
comprehensive historical/numeric acceptance suite. These remain **open**.
