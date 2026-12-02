# Kru R181 — CPU-adaptive runtime with safe old-CPU fallback

12 November 2026 · Linux x86-64 · Optional feature-dispatched assembly runtime

## Implemented

R181 implements a vendor-neutral x86-64 runtime CPUID/XGETBV gate and a
feature-dispatched bytewise-XOR operation and a wrapping `u64` reduction in `runtime/core181/core181.S`.
The baseline scalar/SSE2 code works on x86-64-v1. AVX2 is only reachable when
CPUID AVX, OSXSAVE, AVX2 and XCR0's XMM/YMM bits agree. AVX-512F additionally
requires OS-managed ZMM/opmask and the respective CPUID bit. A failed gate
falls back to the next safe ISA rather than executing unsupported opcodes.
The feature cache is atomic, four bytes, and requires no initialization syscall
or heap allocation. Callers can restrict the allowed tiers without bypassing
hardware/OS checks. Short operands and SSE2-only calls use inexpensive paths.

The new native object is optional, is reconstructed by Kru's existing SHA-256
pinned native object loader, and never enters ordinary source builds. Its
size is **2,672 bytes**; it has four independently callable SysV functions.
The rebuilt CLI registers the object but does not link it into generated code.

## Verified

The assembly-native harness tests 19 sizes × 6 allowed-feature masks = 114
XOR buffer-case combinations, plus 16 reduction lengths × 6 masks = 96
wrapping-sum cases (210 total matrix cases), and verifies the chosen tier is supported by both
CPU/OS and the allowed mask. Each test fills unaligned source/destination
buffers with deterministic values, calls the native kernel, then compares
all output bytes against an independently computed scalar formula. Special
cases cover zero length and NULL, pointer overflow, rejected partial overlaps,
and exact aliasing (`dst == src`). The reduction tests exercise wrapping
arithmetic, empty inputs, null and overflow rejection, and output/source aliasing. Tests run without libc, C, LLVM, Python,
or a dynamic runtime. The full core181 source is assembled using `as` in
development; normal Kru runtime object reconstruction uses only its pinned
machine-code image.

The SHA-256 reconstruction check verifies `kru runtime object core181` produces
exactly the independently assembled object. Regression evidence for the
inherited normal build paths, native bootstrap, and fresh extraction is
recorded separately in release testing; it is not implied by this test.

## Not established

**No QEMU CPU-model emulation was successfully run in the author's
execution environment.** The emulator is not installed; the attempted package
installation timed out. `tests/r181/qemu_dispatch.sh` is runnable where QEMU
is installed and fails if an actual model fails. Its mere presence is not
emulation evidence. This also does not independently certify every historical
numeric module, every hardware generation, unusual virtual machine, or
non-Linux environment.

The dispatch thresholds are initial heuristics. Faster on a newer CPU is not
universally guaranteed: microarchitecture, downclocking, cache, shape, and
memory traffic influence crossover. R181 provides caller policy knobs so
benchmarked code may disable a slower tier. Per-CPU measured tables and
adaptive per-kernel autotuning are future work; this module supplies a small
robust building block, not a universal performance oracle.

**Not yet implemented:** whole-program tiered compilation, automatic vector
loop lowering, source-native calls into core181, complete wide optimizing
SSA migration, ARM support, or comprehensive cross-CPU QEMU certification.
The historical R178 Python bridge remains in archived development files but
is not used for R181 dispatch, compiled code, or runtime-object reconstruction.

## Reading references

Intel SDM Vol. 1 (AVX detection) and Intel Optimization Reference Manual
(document 248966) describe CPUID.OSXSAVE, XGETBV(XCR0), YMM state and AVX
capability gating. The R181 mechanism explicitly checks those conditions.
For AVX-512F, the necessary additional XCR0 state is bits 5–7. Algorithms
and code are original first-party assembly, not copied vendor kernels.
