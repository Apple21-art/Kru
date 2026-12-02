# Kru core181: conservative CPU dispatch (native x86-64)

This optional module provides **real machine-code runtime specialization**, not
an offline compiler bridge. All its implementations and its dispatcher are
freestanding x86-64 assembly; they have no C, Python, LLVM, libc, heap, and no
new dependency in Kru's normal compiler or generated scalar executables.

## Public System V AMD64 ABI

- `u32 kru_cpu_features181(void)` returns bits 1=SSE2, 2=AVX2, 4=AVX-512F. AVX
  is advertised only if the **OS** enables XMM and YMM state through XCR0;
  AVX-512 additionally requires opmask and ZMM state. All CPUID checks are
  vendor-neutral. The probe is cached via a single atomic 32-bit value.
- `u32 kru_xor_path181(u64 byte_count, u32 allowed_mask)` returns 0 scalar,
  1 SSE2, 2 AVX2, or 3 AVX-512F. `allowed_mask` intersects actual usable
  features, **never adds** capabilities. It chooses a scalar path below 32
  bytes, SSE2 at 32+, AVX2 at 256+, and AVX-512 at 16,384+ when permitted.
- `i64 kru_xor_bytes181(u8 *dst, const u8 *src, u64 n, u32 allowed_mask)`
  performs `dst[i] ^= src[i]`; 0 on success, -22 on invalid pointer/span or
  partially overlapping buffers. `src == dst` is legal and zeroes the buffer.
  `n == 0` accepts null pointers. Invalid inputs leave outputs unmodified.
- `i64 kru_sum_u64_181(const u64 *src, u64 count, u64 *out, u32 allowed_mask)`
  computes the 64-bit wrapping sum, using 128/256/512-bit SIMD lanes where
  permitted. The result is written only on success. Zero elements accept a
  null source; count overflow, null output, and pointer wrap are rejected.
  Output may alias the source because the store comes after the complete read.
  The caller must supply valid mapped buffer memory; pointer-range arithmetic
  is validated, but this API cannot validate arbitrary unmapped addresses.

Use mask `7` for automatic dispatch, `3` to avoid AVX-512, `1` for SSE2-or-scalar,
`0` to force scalar. Disallowed features are never executed, including after
CPUID caching. SSE2 is guaranteed by the x86-64 baseline. Short operations and
baseline-only calls bypass the full feature-dispatch helper.

## Included kernels and boundaries

The module is **2,672 ELF-object bytes** with four public routines in independently linkable code
sections, a four-byte initialized-once cache, and optional tier-specific
instructions. AMD, Intel, or a virtual CPU advertising the same usable features
follow the same rules. There are no vendor-specific bypasses.

`kru runtime object core181 output.o` materializes the authenticated exact
object on demand. This does not make the routines directly callable from
ordinary `.kru` source: a native-call ABI and the end-to-end wide optimizing
compiler migration remain separate unfinished work. The library image is
intentionally not loaded into `kru build` or `fast-build` by default.

## Safety and performance caveats

- x86-64 baseline does not mean 32-bit x86, ARM, or non-Linux compatibility.
- AVX capability requires both CPUID and OS XSAVE/XCR0 support; checking only
  the CPUID AVX2/AVX-512 bit is unsafe. Virtual CPU feature masks may differ.
- The atomic cache assumes the OS presents a stable, process-wide feature set
  across eligible CPUs. Hypervisors must not migrate to an incompatible
  feature set while exposing the old ISA to the guest.
- AVX-512 does **not always win** on Intel or AMD: size, frequency transitions,
  memory bandwidth, alignment, and workload determine the best crossover. The
  chosen thresholds are conservative **heuristics**, not measured universal
  optima. The `allowed_mask` lets a caller choose a lower tier after profiling.
- This is a working per-kernel dispatch foundation, **not a complete
  CPU-specialization policy for Kru's whole stdlib, compiler, or numeric suite**.

Run `tests/r181/native_check.sh` for the assembly-only native integration tests,
then `tests/r181/qemu_dispatch.sh` for the old/new virtual-CPU matrix when
QEMU user-mode is actually installed. QEMU tests are not counted as passed
when the emulator is missing. See `docs/R181-ENGINEERING-REPORT.md`.
