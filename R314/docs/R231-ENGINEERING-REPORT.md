# Kru R231 — multi-loop native optimization and verification

**Status:** Working, assembly-native x86-64 compiler upgrade built on the
user-supplied R230 working kit. **Not** a complete Kru 1.0 language or a
general-purpose vectorizing compiler. The R228 HIR/SSA/Machine pipeline,
allocator, existing runtime, ownership checks and R230 SSE2 patterns are
retained.

## Changes implemented in assembly

1. **Independent SIMD loop scheduling.** R230 rejected the entire function
   unless its allocator found exactly one backedge. R231 iterates up to 16
   backedges, independently applies the existing loop-invariance, liveness,
   descriptor, alias and bounds proofs, and records successful nonoverlapping
   candidates in a fixed-size native table. No heap allocation or external
   optimizer is required. The current candidate is activated just before its
   original header, and the next is activated after the current scalar-tail
   latch has been emitted and relocated. Unsupported, overlapping and nested
   candidates preserve the original scalar path.
2. **Multiple scalar-loop unrolls.** The original native unroller chose at most
   one candidate per function. R231 resumes its bounded latch search after
   committing each clone, preserving the compilation ordinal, end ordinal,
   output cursor and the other codegen registers. Cloned inner-loop control
   flow continues to use the original relocation checks. The R230 bounds
   remain: at most seven inspected backedges, at most 36 records and 384 bytes
   per clone, only the existing integer-opcode whitelist.
3. **Independent RSS accounting.** The inherited R229 scaling test used
   `RUSAGE_CHILDREN` from the Python test process, which reports the parent's
   pre-exec memory footprint on certain instrumented Python hosts. Direct
   measurements showed the native compiler at 2,432 KiB for the original
   straight-line fixture, while the old harness reported around 95 MiB. The
   repaired test uses GNU `/usr/bin/time` to measure the compiled process's
   peak RSS, keeping the original 24 MiB limit intact. This change is to the
   *test*, not the compiler.

## Compatibility and correctness

- Freestanding Linux ELF output, direct assembly codegen, no C/Python/LLVM
  dependency at runtime. Existing `--baseline` emits x86-64 SSE2, which is
  baseline ISA; AVX/AVX-512 are not required.
- `--scalar-loops` bypasses SIMD and scalar unrolling. Debug and legacy modes
  retain their existing codegen contracts. Typed Machine packet replay and
  the pinned native CLI driver produce identical ELF bytes to direct source
  compilation for the three-loop regression fixture.
- Three loops in one function (byte fill, forward copy, byte sum) have native
  SSE2 instruction witnesses and agree with scalar mode at zero, subvector,
  full-vector and trailing sizes, including exact and exceeded bounds.
- Two separate scalar arithmetic loops each unroll once; 88 combinations of
  runtime loop bounds agree with scalar mode.
- 72 deterministically generated multi-loop programs passed 864 paired
  optimized-versus-scalar executions. Inherited raw CFG and memory oracles
  covered 2,500 and 2,800 runs. The R213–R230 native ownership, ABI, CFG,
  SSA, ISA, allocator, driver, SHA, stack probe and bootstrap checks passed.

These checks give evidence for the *tested* shapes. They do not prove equivalence
for all Kru programs, and compiler capacity limits still apply.

## Paired generated-program measurements

An AMD EPYC 9V74 virtual CPU on the same Linux host was used for both compilers. Forty
retained warm runs with five warmups per binary; output and exit status were
compared in every pair. The median and p95 include process launch and return.
The byte test executes **three** loops in one function over 4,194,317 bytes,
including allocation and final cleanup. R230's one-backedge limit forces the
scalar path for this fixture; R231 emits SSE2 in all three loops. The integer
fixture runs 5,000,000 combined iterations across two loops. Data is in
`benchmarks/r231/results.json` and can be reproduced with `compare.py`.

| Workload | R230 median | R231 median | R230 p95 | R231 p95 | Generated ELF R230 → R231 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Three byte loops (fill, copy, sum) | 29.636 ms | 11.092 ms | 34.128 ms | 13.415 ms | 1,521 → 1,969 B |
| Two scalar integer loops | 11.168 ms | 10.925 ms | 15.936 ms | 17.516 ms | 782 → 910 B |

The byte-loop median is **2.67× faster** in this workload and the arithmetic
median is **1.02× faster**. The latter also has a noisier/slower p95. The
results demonstrate only these particular workloads and this CPU; they do not
establish global speedups or performance on the Ryzen 9 9950X, older Intel/AMD
processors, or very cold storage. There is no invented AVX support.

Compile-time p50 on the same 40-sample loop was 1.682→0.937 ms for the
three-loop fixture and 0.513→0.501 ms for the integer fixture, but compilation
is sub-millisecond to low-millisecond work; OS scheduler noise and file
publication account for a large portion. The results do **not** justify a
claim of general faster compilation. The sample benchmark explicitly deletes
its destination before the next compilation, preserving the compiler's
existing exclusive-create output contract.

## Compiler footprint

| Component | R230 | R231 |
| --- | ---: | ---: |
| `kru` driver on disk | 44,096 B | 44,096 B |
| `kru-wide180` backend on disk | 94,928 B | 94,928 B |
| Combined stripped binary footprint | 139,024 B | 139,024 B |
| Backend `.text` section | 84,275 B | 84,787 B |
| Backend zero-initialized `.bss` | 20,882,864 B | 20,883,928 B |

The backend's `.text` increases 512 bytes and `.bss` increases 1,064 virtual
bytes, mostly for the 16-row proof table. File size remains unchanged due to
existing ELF section and segment layout. `.bss` reserves address space but is
not all resident RAM. The RSS test's 5,300-assignment compiler run uses about
2.4 MiB peak resident memory on the validation host.

## How to build, run and verify

```sh
sh tools/development/rebuild_r231_native.sh
./kru wide-build benchmarks/r231/three_byte_loops.kru triple.elf --baseline
./kru wide-build benchmarks/r231/three_byte_loops.kru triple-scalar.elf --scalar-loops
./triple.elf
sha256sum -c SHA256SUMS
```

The generated test program intentionally returns 196 as its exit status; the
result is not a command error. To repeat the paired numbers, first extract the
**original** `kru-wide180` from the R230 kit and run:

```sh
python3 benchmarks/r231/compare.py \
  --old /path/to/original-R230/kru-wide180 \
  --new ./kru-wide180 --samples 40 --warmup 5 \
  --output benchmarks/r231/my-results.json
```

The kit includes source, exact pinned hashes, development oracles, benchmarks,
all inherited releases and the new assembly sources. GNU binutils, Python 3
(for offline tests) and GNU time (for RSS test) are used for development.
The native compiler does **not** invoke an assembler or Python on a regular
Kru compilation.

## Still missing for a general Kru 1.0

The R228 architectural gaps are *not* closed by this release: separate narrow
and wide language coverage; ownership semantics not yet unified under
interprocedural SSA borrow/escape analysis; no general alias-partitioned
MemorySSA optimizer; no full scalar+SIMD SSA-native register allocator;
non-general vectorizer (no reductions over arbitrary arrays or floating-point
loops); no dynamic CPU multiversioning beyond inherited CPU-feature paths;
fixed resource/IR size limits; no AArch64 backend. Formal all-program
correctness, full standard library stabilization and broadly sampled
cross-generation runtime performance remain outstanding. R231 is an
incremental, tested engineering release rather than a version-1.0 claim.
