# Kru R308 engineering report

R308 adds compile-time evaluation of small, pure integer loops in the first-party x86-64 backend, restores standard-library imports in versioned installations, and improves the integer math library. The fastest measured case for the new pass was a weighted recurrence with inputs inside the lookup range. The same recurrence on larger inputs exposed a persistent code-generation gap against both comparison compilers.

## Native compiler

Use `./kru cfg-native input.kru output.elf` to exercise the SSA optimization. The evaluator accepts verified, non-entry functions with one integer argument, up to 64 normalized instructions and 64 virtual registers. Input and return types can independently be i32, u32, i64 or u64. It scans all instructions for unsupported operations and observable effects. It then evaluates inputs 0 through 31 with the source operation widths and shift rules. Acceptance requires a taken backedge, at least 512 total instruction visits, completion within 2,048 steps per input, and available module fuel. A failed evaluation leaves the ordinary function available. The entire module has 262,144 steps, including failed attempts.

The generated code checks the argument at its declared width before reading a table. Signed negative arguments and values above 31 execute the ordinary body. The packer picks the smallest of four widths that holds every result bit pattern. A separate proof covers all inputs when the only direct read of an unmodified parameter is an AND with a known mask K below 32. That case emits the mask and a K+1 entry table and removes the loop, including for noncontiguous masks. The optimizer retries without tables when necessary to fit the 8 MiB ELF limit. See `compiler/machine/WIDE308.md` for the proof and operating limits.

## Public imports and numerical libraries

R307's native resolver rejected the symbolic link to its own installed standard-library directory. R308's atomic generation contains a physical snapshot of all 85 source modules and its own native resolver. The driver pins the resolver executable and the resolver checks module contents against its embedded inventory. The two public build commands can now compile a program using ordinary `use std::…` imports from the packaged installation. The check also exercises three independently modified installations and requires rejection before output publication.

Both `math::disc160::comb` and `math::discrete160::combinatorics` provide an accelerated `fibonacci(n:u64)`. It returns the exact value through 93 and the documented zero sentinel from 94 onward. The new `fibonacci_wrapping(n:u64)` uses binary doubling to compute the low 64 bits for the full unsigned index range. Both bit-length modules use the native leading-zero operation and explicitly handle zero. A missing return in the long-form number module and a malformed statement in its primes module also prevented imports. Regressions now cover square roots, square detection and primality through that namespace.

For an R307 library timing, the harness invoked R307's own pinned resolver on its physical installation root and passed the expanded source to R307's public compiler. R308 compiled the import directly. This workaround affects the baseline build workflow. The library table measures the resulting programs at runtime.

## Compiler timing and footprint

Warm whole-program elapsed medians, 25 rounds per route, one pinned logical CPU on an AMD EPYC 9V74. Process launch is included. The weighted input profiles use 65,536 calls each. All compared executables passed the workload's expected output checks. GCC was 14.2.0 and Clang was 19.1.7. The raw file also covers size-optimized and compact-linked variants. These medians come from one host and short runs include scheduling noise. The recursive control, for instance, has identical image hashes in R307 and R308 despite different measured medians.

| Program | R307 ms | R308 ms | GCC -O3 ms | Clang -O3 ms |
| --- | --- | --- | --- | --- |
| weighted iterative | 0.971 | 0.362 | 0.395 | 0.612 |
| weighted mixed | 1.793 | 1.130 | 1.487 | 1.013 |
| weighted misses | 3.665 | 3.626 | 2.528 | 2.454 |
| weighted masked | 1.509 | 0.345 | 1.089 | 0.842 |
| weighted logarithmic | 1.183 | 0.370 | 0.928 | 1.075 |
| weighted recursive | 0.894 | 1.885 | 46.046 | 89.992 |
| tail accumulator | 1.394 | 1.395 | 1.148 | 0.430 |

For the weighted in-range program, the following comparison uses the same binaries and source as the first row above. The full scorecard gives linker flags and alternative compact layouts, which matter to executable size.

| Route | Build ms | ELF bytes | Compile peak KiB¹ |
| --- | --- | --- | --- |
| r307 | 1.021 | 679 | 556 |
| kru | 1.246 | 829 | 548 |
| gcc-O3 | 30.104 | 4752 | 15744 |
| clang-O3 | 71.036 | 5256 | 72596 |

¹ The wait4 figure is a process high-water mark. Concurrent memory across the compiler process tree is outside its scope.

The native wide compiler is 180,944 bytes on disk in both releases. Its text grew by 1,416 bytes, read-only data by 251 and zero-initialized storage by 792. The R308 driver is 46,208 bytes, its SSA wrapper is 13,008 and its native import resolver is 23,688. Each physical standard-library snapshot has 115,183 bytes of module source. Filesystem allocation depends on the host.

## Isolated calls and specialist controls

Median nanoseconds per call, 31 rounds of 32,768 calls, one common foreign caller, process startup outside the timer. The harness validates 2,048 full-width input/output pairs before timing in each process. All C implementations use the same argument and return contract. The lookup variants give GCC and Clang the same table as Kru. GMP 6.3.0 reuses a single result object for exact Fibonacci in its tested 0–93 domain. The weighted kernel uses modular arithmetic.

| Kernel | Inputs | R307 | R308 | GCC loop | Clang loop | GCC lookup | Clang lookup | GMP |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| weighted64 | hits [0, 31] | 13.363 | 1.358 | 7.888 | 6.044 | 1.359 | 1.359 | — |
| weighted64 | mixed [16, 47] | 25.299 | 18.458 | 15.456 | 12.102 | 12.229 | 8.307 | — |
| weighted64 | misses [32, 93] | 54.462 | 54.127 | 35.277 | 30.633 | 36.529 | 28.984 | — |
| fibonacci64 | hits [0, 31] | 12.003 | 1.359 | 7.495 | 5.686 | 1.360 | 1.359 | 5.125 |
| fibonacci64 | mixed [16, 47] | 28.108 | 13.979 | 16.240 | 7.628 | 11.413 | 5.598 | 5.608 |
| fibonacci64 | misses [32, 93] | 68.319 | 32.874 | 27.533 | 12.508 | 29.803 | 14.086 | 5.962 |

The three lookup implementations are effectively tied around 1.36 ns on in-range inputs. With all inputs outside the range, Kru's weighted loop still costs about 54 ns per call. This is a measurable target for the generic lowering path.

## Public library benchmark

Each checksum program performs 131,072 calls. Values are warm whole-process medians over 25 runs, including startup. The C Fibonacci control gets a complete 94-entry table. GMP uses `mpz_fib_ui` with a reused result. The standalone benchmark and raw samples include the deterministic inputs, reference code and checksums.

| Public operation workload | R307 ms | R308 ms | GCC ms | Clang ms | GMP ms |
| --- | --- | --- | --- | --- | --- |
| fib_small | 2.241 | 1.814 | 2.036 | 2.105 | 2.473 |
| fib_large | 7.877 | 3.343 | 2.420 | 2.396 | 2.751 |
| fib_domain | 5.933 | 4.785 | 2.606 | 2.679 | 2.940 |
| bitlen64 | 2.474 | 1.260 | 2.042 | 2.042 | — |

R308 improves every measured public operation against R307 here. On the larger exact Fibonacci inputs, GCC, Clang and GMP all remain faster. Multiprecision throughput outside this finite Fibonacci domain was not measured.

## Scaling

Typed IR32 to ELF, 11 warm builds per route. Peak memory comes from three separately instrumented builds. The fixed evaluation budget caps the number of tables at 54 for this family of loops.

| Candidates | Selected | R307 ms | R308 ms | R307 / R308 ELF bytes | R307 / R308 peak KiB¹ |
| --- | --- | --- | --- | --- | --- |
| 1 | 1 | 0.698 | 1.817 | 1950 / 2100 | 256 / 420 |
| 16 | 16 | 1.236 | 2.495 | 3420 / 5820 | 256 / 420 |
| 64 | 54 | 3.540 | 4.168 | 8124 / 16224 | 256 / 420 |
| 256 | 54 | 12.070 | 12.382 | 26940 / 35040 | 256 / 548 |
| 1024 | 54 | 42.631 | 42.962 | 102204 / 110304 | 768 / 1024 |

## Correctness and compatibility evidence

| Area | Executed verification |
| --- | --- |
| Typed backend and ABI | 94 valid modules, 4,512 whole-program runs, 2,084 independently checked packed entries, 24 complete-domain functions and 16 invalid input rejections. 23,468 calls from GCC/Clang callers checked result bits and calling-convention behavior, including unspecified upper bits for narrow arguments. |
| Reproducibility and CPU models | 376 frozen stack-code or report comparisons. Five QEMU x86-64 CPU models produced 20 guest-build byte matches and completed 80 guest executions. |
| Source and branches | 48 mixed-type source programs matched IR32 output byte for byte, with 576 executions. A separate deterministic generator exercised 64 branching programs in 7,680 exact-output executions. |
| Size and concurrency | The 36-loop, 804-filler test would reach 8,392,480 bytes. Retrying produced the exact 8,387,080-byte R307 image. Three simultaneous publishers produced exactly one complete winner. Both over-cap controls rejected. With 120 eligible candidates, 54 received tables and 66 retained general code. |
| Library | All 85 modules imported, compiled and ran a small program. Separately, 681 varied input words gave 5,448 checked full-width numerical results across 171 source batches and two namespaces. Primality checks cover 0–4,095 against trial division and nine additional cases, including pseudoprimes and a 61-bit prime independently certified by Lucas–Lehmer. |
| Source patch | Applying the distributed patch to the verified R307 archive rebuilt all eight R308 native images byte for byte. The standalone clean-extraction audit records the full inherited regression gate for the published archive. |

The platform inventory tracks 406 engineering obligations across 28 areas. Its 59 executable probe names produced 288 observations. GCC and Clang passed 251 reference workflow checks, and Clang emitted 13 additional objects with the expected target headers. Kru passed 14 of 24 command/fixture combinations and rejected ten without publishing output. These include deliberately invalid programs. The catalog and fixtures are in `R308-Platform-Evidence.zip`.

General SSA lowering for arbitrary source functions, ownership and aggregate ABI parity, full floating-point and debugger coverage, CPU-adaptive optimization, additional targets and native self-hosting remain open. The mature backend is still required.

## Reproduce

Run from the extracted directory on x86-64 Linux with the dependencies listed in `R308-README.md`. The bench scripts accept explicit tool paths and produce raw JSON. The complete suite includes emulation and the real ELF size boundary.

```sh
sh tools/development/rebuild_r308.sh
sh tools/development/run_r308_checks.sh --full
./kru build tests/r308/imports.kru imports.elf
./kru cfg-native tests/r308/masked.kru masked.elf
```

The raw timing files are `R308-Benchmarks.json`, `R308-Hot-Kernels.json`, `R308-Library-Benchmarks.json` and `R308-Scaling.json`. The coverage matrix records feature boundaries. The verification JSON records the targeted test counts and the hashes of the measured files.
