# Kru R207 — Native IEEE Bit Semantics, Optimizer Integration and Resilient Buffer I/O

## Executive result

**Implemented and verified changes in the real R206 native assembly compiler.**
This is an incremental working release, not completion of every subsystem in
Kru's roadmap. The compiler remains a freestanding Linux x86-64 toolchain; no
C, Python, LLVM, or userspace garbage collector is used in production source
compilation. Perl/Python/assembler/binutils/shell are used only for offline
development, packaging and verification.

The Pareto principle guiding this release is **reuse existing typed Machine
records and dataflow structures instead of introducing a second optimizer, and
keep runtime changes on the cold/error path**. The changes affect native
source parsing, Machine validation, code emission, optimization, and generated
runtime I/O.

## Implemented changes

### 1. Exact IEEE-754 binary64 operations

Six type-checked builtins: `isnan64`, `isinf64`, `isfinite64`, `signbit64`,
`abs64`, `copysign64`. Source lowering uses opcodes 84..89 in the existing
12-byte `KRMAC178` record, with strict `KRMTYP78` validation of types,
operands, reserved fields and definition flow. Generated code uses only
integer shifts, bitwise operations, compare/setcc and, for classifications,
a 64-bit infinity bit-pattern comparison. Source and Machine inputs are
covered, including invalid raw input rejected before the optimizer runs.

This correctly handles positive/negative zero, normal/subnormal finite
numbers, positive/negative infinity and quiet/signaling NaNs without touching
MXCSR. Bit manipulation preserves payload bits exactly and never requires
an external FP library. This is **not** a complete IEEE math/fenv environment.

### 2. Integrated, bounded native optimization

The existing `wide182_opt` fact-epoch system now understands exact opcode 55
bitcasts, and evaluates the six new operations when their inputs are known.
Boolean outputs may become normal `i32` constant records; floating-point
results retain typed opcodes and propagate facts internally, avoiding
otherwise-invalid raw `f64` constants. Existing invalidation at branch,
call, and loop boundaries is unchanged. Register-use counting and reverse
DVE now recognize the new unary/binary dependencies. Basic-block CSE can
reuse repeated `copysign64` calls only with matching, live operand
**definition versions** and ordered operands.

### 3. Generated EINTR-safe buffer I/O

Compiler-side read/write retries had already been addressed in R206. R207
extends the same failure resilience to **generated Kru programs**: both
legacy and wide count buffer read/write syscalls retry `-EINTR`. Each call
site uses a 17-byte inline syscall-setup/compare/short-branch loop. The loop
adds just the 5-byte compare/jump epilogue to the old source instruction
sequence, without a new runtime dependency or extra hot-path syscalls.
Ordinary partial writes, EOF and other negative errors keep previous
semantics. A real asynchronous injected-signal test was not possible here;
**the retry byte pattern and live normal I/O paths were verified**, not an
actual signal delivery with a custom Linux handler.

### 4. Source compatibility and release completeness

The R205 mixed integer/XMM SysV ABI, R206 scoped DWARF and CFI, and inherited
native buffer/optimizer/CPU fallback features remain intact. The public
`./kru build`, `check`, `help`, and `version` paths use rebuilt native
executables. All shipped non-native libraries and historical regression
resources are retained rather than replaced with a prototype.

## Verification performed

- **76 focused R207 checks passed:** exact bit behavior over 48 input
  patterns in four compiler modes, source-invalid and raw-invalid rejection,
  native CLI build/check, normal buffer I/O, and emitted retry loops.
- All R206 (26) and R205 (64) focused tests and the complete inherited
  R204→R180 native regression chain passed in the full rebuild.
- R202's 2,048-reference-value unsigned conversion tests, R200's 532 native
  checks, the 5 GiB sparse-memory gate, baseline ISA scanner, and native
  bootstrap/fixed-point check remained passing.
- Built and tested binaries from source with GNU `as` and `ld`. Source-only
  feature code is in `compiler/machine/wide207_ieee.S` and native integration
  changes are in the same compiler used by the production CLI.
- Integrity manifest and independent archive extraction must be verified
  as a separate release step; see `SHA256SUMS` and `KIT.json` in the kit.

## Size and scope

The native backend's stripped ELF still occupies **66,256 bytes** (same as
R206's stripped ELF on this toolchain), which is a file-size observation,
not evidence that new machine instructions are free or whole-program speed
increased. Newly compiled programs gain instruction bytes only at sites using
the new IEEE functions or I/O retry mechanism; no separate runtime engine or
math module is linked. No comparative throughput claims are made.

## Files and reproducibility

- `compiler/machine/wide207_ieee.S`: native source intrinsics, bitexact fold
  helpers and emitted instructions.
- `compiler/machine/wide179.S`, `wide179_types.S`, `wide179_verify.S`,
  `wide180_source.S`, `wide182_opt.S`, `wide182_prune.S`, `wide197_cse.S`:
  actual native pipeline integration.
- `compiler/machine/wide190_bufferio.S`, `wide193_large_memory.S`:
  generated syscall retry loops.
- `tests/r207/`: exact oracle source, valid/invalid typed Machine packets,
  I/O test, executable four-mode test gate.
- `tools/development/rebuild_r207_native.sh`: native rebuild and all
  inherited regression suites.
- `tools/development/finalize_r207_manifest.pl`: offline content integrity.
- `compiler/machine/WIDE207.md`, `README.md`, this report, native CLI
  help/version, rebuilt `kru`, `kru-wide180` and pinned native CLI images.

Reproduce from kit root:

```sh
sh tools/development/rebuild_r207_native.sh
sh tests/r207/native_ieee_optimizer_and_eintr.sh
sha256sum -c SHA256SUMS
./kru bootstrap
```

## Not done (and not claimed)

1. One unified, complete source→HIR→SSA→Machine pipeline for the full
   language is still missing; the native wide source frontend is bounded.
2. Unrestricted interference-aware GPR/XMM register allocation, spilling,
   live-range splitting and full coalescing remain incomplete.
3. Ownership/provenance-checked heap and view reclamation remain absent;
   native mmap buffers and slab views are not explicitly freed.
4. Arbitrary SysV aggregates, standard external symbol imports, dynamic
   linking and cross-language FFI are not supported in this path.
5. Full IEEE exceptions, configurable rounding, fenv, deterministic
   transcendentals and all language numeric semantics remain unfinished.
6. Non-x86 code generators, automated feature multiversioning for arbitrary
   CPUs, and QEMU cross-generation validation remain unfinished. The QEMU
   user emulator was unavailable in this runtime, and an attempt to access
   the local package repository timed out.

These are substantial independent milestones. Verification of a bounded
native compiler improvement is not interchangeable with proving those
unimplemented systems complete.
