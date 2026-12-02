# Kru R304 engineering report

Kru’s first-party Linux x86-64 scalar compiler now inlines small, straight-line helper functions called inside reachable cycles. This exposes operations across the call boundary to SSA optimization. On the affine workload, the optimizer replaces a million dependent calls with a single multiply and add on the runtime seed. The original xorshift-style workload keeps its loop and loses the separate helper body.

## End-to-end runtime

Each entry is the median of 25 timed executions after two warm-ups. Each compiler ran on the same pinned logical CPU. The executable reads a runtime input byte, writes all four result bytes and exits with status 19. Time includes process launch, syscalls and exit. The C references have matching freestanding entry and I/O semantics, and both compilers can inline or transform the recurrence. Each competitor column gives its fastest measured configuration for that workload.

| Workload | R303 ms | R304 ms | GCC 14.2 ms | Clang 19.1.7 ms |
| --- | --- | --- | --- | --- |
| Recursive Fibonacci | 4.255 | 4.172 | 1.356 | 2.138 |
| Tail-recursive accumulator | 1.446 | 1.524 | 1.093 | 0.425 |
| 500,000 bit-mixing calls | 1.366 | 1.366 | 1.208 | 1.212 |
| 1,000,000 affine calls | 1.523 | 0.221 | 0.853 | 0.356 |

The affine loop’s exported optimization record has trip count 1,000,000, final induction value 1,000,000, multiplier 1,625,540,609 and addend 460,915,264 modulo 2³². R303 exports zero summaries for the same source. The end-to-end speedup against R303 was 6.89× in this run and 7.20× in a separate 25-round run. The compiler still checks each callee even if it subsequently omits the standalone function body.

Both recursive workload executables have the same SHA-256 under R303 and R304. Runtime differences on those two controls reflect measurement variation. The bit-mixing loop emits 26 fewer bytes and requires the full sequence of dependent computations. The reference compilers still lead that workload and both recursion workloads.

## Compilation time, resident memory and binary size

The compile timer starts before the driver is launched and stops when the static ELF is available. Rows below give the best warm compile median for each C compiler. Runtime winners may use different flags. The smallest ELF column for each C compiler uses all tested link configurations, including the compact linker script.

| Workload | R303 compile ms | R304 compile ms | GCC compile ms | Clang compile ms | R303 ELF B | R304 ELF B | Smallest GCC ELF B | Smallest Clang ELF B |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Recursive Fibonacci | 0.782 | 0.803 | 23.742 | 56.521 | 539 | 539 | 348 | 368 |
| Tail-recursive accumulator | 0.804 | 0.812 | 22.058 | 58.226 | 523 | 523 | 312 | 348 |
| 500,000 bit-mixing calls | 0.809 | 0.898 | 22.629 | 56.341 | 536 | 510 | 328 | 360 |
| 1,000,000 affine calls | 0.813 | 0.878 | 22.041 | 57.321 | 498 | 476 | 304 | 336 |

The R304 driver is 46,176 bytes and the native backend is 172,752 bytes. The backend grew by 4,096 bytes from R303. These sizes exclude historical generations, libraries and test tools in the development kit.

| Workload | R304 backend RSS at publication KiB | R304 backend virtual size KiB | R304 program RSS at first input KiB | Fastest GCC program RSS KiB | Fastest Clang program RSS KiB |
| --- | --- | --- | --- | --- | --- |
| Recursive Fibonacci | 528 | 50048 | 16 | 20 | 16 |
| Tail-recursive accumulator | 524 | 50048 | 16 | 16 | 16 |
| 500,000 bit-mixing calls | 536 | 50048 | 16 | 16 | 16 |
| 1,000,000 affine calls | 540 | 50048 | 16 | 16 | 16 |

Compiler RSS is an instrumented backend snapshot immediately before publication. Program RSS is the median of three Linux smaps_rollup observations while each emitted ELF is stopped waiting for its first input byte. Each sampled binary is rebuilt, matched by SHA-256 to the timed image and checked for correct output after sampling. The raw data includes virtual size, PSS, private pages, and per-process compile wait4 RSS. These observations do not measure whole-build concurrent peak memory, cold-cache latency or longer-running application memory.

## Correctness and release checks

The two R304 host suites contain 205 valid fixtures and compare 758 executions each for the normal allocator, the stack-only allocator and frozen R303. The tests inspect 410 SSA graphs, match 410 instrumented machine-code images byte-for-byte to production, and disassemble 14 call or jump target checks. They exercise all call arities from zero through sixteen, mixed signed and unsigned 32/64-bit values, formal mutation, aliasing, spills, exact shift traps, ordered byte I/O, irreducible loops and the limits on clone size and growth. Invalid callee records and an undefined argument to an unused formal must be diagnosed without producing a file.

A 25-caller stress case would exceed the 8 MiB audit limit after inlining. R304 diagnoses the retry, then reproduces the original 8,358,530-byte SSA module byte-for-byte. At 26 callers both versions reject the audit output, and the ELF builds still succeed. The publication suite also forces a competing writer to create a file or symlink between the initial check and commit. It checks all four output modes, including aborts and short writes.

On five emulated x86-64 CPU models the backend itself compiles the fixtures and the emulator runs the resulting programs. All 50 guest builds match host machine code, and all 160 executions meet their expected status and output. The source patch was also applied to the published R303 ZIP and reproduced all seven R304 native binaries. The separate clean-extraction audit covers the complete distributed ZIP and inherited suites.

## Scope of the comparison

This release exercises one-module scalar integer code on one Linux x86-64 host. Each C compiler was tested with five flag and link configurations, using equivalent source and a baseline x86-64 ISA. Whole applications, physical CPU generations, cross-module inlining, external language conformance, cold builds, ownership and aggregate/FP ABI parity, optimized debugging, CPU dispatch and native self-hosting remain open. The legacy compiler remains available.

GCC also provides heuristics for inlining across scopes and supports indirect inlining where the callee becomes known. LLVM ThinLTO supports importing functions across modules. Those capabilities are separate open work for Kru. [GCC optimization options](https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html) · [Clang ThinLTO](https://clang.llvm.org/docs/ThinLTO.html)

## Reproduction

```sh
sh tools/development/rebuild_r304.sh
sh tools/development/run_r304_checks.sh --full
python3 benchmarks/r304/calls.py --rounds 25 --output /tmp/r304.json
```

The working kit includes the compiler, assembly, tests, reference C source, commands, raw per-round timings, image hashes, memory samples and independent patch-rebuild evidence. [Benchmark samples](R304-Inline-Benchmarks.json) · [Independent repeat](R304-Repeat-Benchmarks.json) · [Coverage matrix](R304-Coverage-Matrix.json) · [Backend details](compiler/machine/WIDE304.md)
