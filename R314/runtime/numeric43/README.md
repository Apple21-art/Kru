# R43 experimental multicore numeric backend

**Scope.** This extends R42's first-party native SIMD kernels, owned buffers,
and CPU detection. It is an ELF64 relocatable object usable by SysV x86-64
callers on Linux, **not yet an array feature accessible from normal `.kru`
source**, and not a complete `NumPy` implementation. The existing Kru default
HIR → SSA → Machine IR compiler is unchanged.

## Use and ABI

```bash
./kru native-bootstrap
./kru numeric43-object build/libkru_numeric43.o
./kru numeric43-test     # optional host development tools + NumPy needed
```

The normal `numeric43-object` command uses the pinned R0/R2 machine-byte
bootstraps and never invokes GCC, Clang, LLVM, make, an assembler, a linker,
Python, or NumPy. `include/kru_numeric43.h` describes the experimental ABI.
`kru_f64_add_mt`, `kru_f64_mul_mt`, `kru_i32_add_mt`, `kru_f64_sum_mt`,
`kru_f64_dot_mt` and `kru_i32_sum_mt` are exported. Their `threads` argument
is a requested upper bound, `0` means automatic. Automatic execution uses the
actual `sched_getaffinity` mask and caps worker count to 32, with at least
262,144 elements per selected thread; smaller arrays remain serial. This is a
simple capacity heuristic, **not machine autotuning**. Unavailable clone/mmap
resources transparently fall back to serial work. Linux handles placement;
no explicit NUMA/affinity pinning is present. SSE2 still runs on baseline
x86-64; AVX2/AVX-512 only execute after the inherited CPUID/XCR0 checks.

Each worker gets a dedicated 64 KiB mapping slot holding its task metadata and
private stack. `clone` creates threads with shared address space and file
descriptors, while `CLONE_PARENT_SETTID` and `CLONE_CHILD_CLEARTID` plus Linux
futex provide a join that waits for kernel thread exit **before unmapping the
stack**. This makes the workers safe to use in a CPU-bound, synchronous call,
provided callers uphold array-lifetime and no-race contracts. Direct `clone`
threads never call libc, `malloc`, unwind machinery, or language-managed TLS.
Concurrent independent calls are tested. The global R42 forced-ISA setting
must not be mutated while kernels are running. The tested kernel never leaves
one of its private threads alive after returning successfully.

Floating-point summation and dot product may produce different low bits from
single-thread execution due to summation order; `i32` reductions retain
modulo-2^32 semantics. Exact aliased elementwise output is allowed; partial
overlap is forbidden. Ownership across caller buffers remains the caller's
responsibility. There is no promise of zero-copy NumPy arrays in `.kru`.

## Native development and reproducibility

`runtime/numeric43/kru_numeric43_parallel.S` is the hand-authored Linux syscall
ABI source for the multicore extension. For independent comparison only, the
development ledger builds the existing R42 object with `as`, builds the
parallel extension with `as`, and combines them with `ld -r`. Because GNU ld
records intermediate object basenames in local symbol strings, canonical
names **must** be `numeric42_dev.o` and `parallel43.o` to reproduce the frozen
object byte-for-byte with the release binutils. On other binutils versions,
ELF layout and symbol/file metadata can differ even if machine code is identical.
The optional `numeric43-test` now compares link-relevant allocatable section
bytes, symbols, and relocations independent of ELF file ordering, and also
runs mutation tests that must be rejected. The native pinned-image verification
is still exact byte-for-byte and SHA-256; the portability comparator is NOT a
replacement for it. A stand-alone fixed-buffer 2,000-call worker leak test
samples mappings and task counts after preallocating all arrays, avoiding
NumPy's unrelated allocator and thread-pool mapping activity.
The immutable R0/R2 object images and checked hashes
reside alongside this README. No assembler or linker runs in ordinary Kru
build/bootstrap/numeric43-object paths.

## Measured constraints

`evidence/r43/parallel_benchmark.json` captures 9 randomized interleaved
trials at 8,388,608 elements per input, comparing native multithreaded
execution to the R42 single-threaded path in the same process. This host
exposes 5 logical CPUs. Some kernels gain approximately 2–2.6x, while dot
product gains much less; memory bandwidth, scheduler overhead, and cache
behavior impose real limits. It does **not** show parity with tuned
multithreaded C libraries, predictable NUMA saturation, or full Kru source
language parity.

`tests/numeric43/test_parallel.py` verifies six operations across input sizes,
forced ISA modes, thread counts, in-place aliasing, concurrent callers, and
repeated map/join cycles. It checks `/proc/self/task` after calls and native
worker map cleanup. Python's own thread-pool stack/cache mappings are
separately accounted for. `numeric43-test` also runs all R42 numerical
regressions. See `R43_ENGINEERING_REPORT.md`.
