# Kru R313 engineering report

## Strict runtime division

The supplied source fixture originally failed in R307 and R312 with status 2 on `cfg-native`. Each mature wide build returned the correct full-width answer and exited 19. R313 accepts the original source and its IR32 encoding through the strict native path, in register and stack-only modes. The source produces opcode 35 with a u64 result and two u64 operands.

The verifier checks operand existence, dominance, reserved fields and all three type tags. The emitter loads both operands before writing the destination, branches on a zero denominator, clears EDX and emits `div rcx`. RAX, RCX and RDX are outside the allocator's persistent register set. The first division site in each function supplies the cold diagnostic. Later sites in that function share it. A zero divisor still executes the trap when the result is dead. Constant folding bypasses division. Signed division and remainder remain outside this strict addition.

Two public strict executables each returned the full eight-byte results for 1,734 independently generated operand pairs. The stream included zero numerators, maximum-width inputs, high-bit divisors and nearby power-of-two values. A second 16-argument program kept unrelated values alive across a quotient and calls on both sides. Each mode returned the expected words for 217 inputs. Across five QEMU CPU models the two programs and allocation modes completed 20 further stream runs. Ordered-I/O, dead-result and loop fixtures contributed 27 executions across mature and strict paths. Malformed or unsupported programs were rejected in 27 route/input combinations with no output publication.

| Supplied fixture | Median compile ms | Peak compiler KiB | ELF bytes | Main local frame bytes | Divide local frame bytes |
|---|---:|---:|---:|---:|---:|
| register | 1.882 | 556 | 367 | 16 | 0 |
| stack only | 0.812 | 556 | 437 | 32 | 32 |

Compile times include process launch, compilation and publication to a new filename. Values are medians of 31 warm-cache builds. Peak RSS uses seven process-tree high-water readings from wait4. ELF sizes are complete files. Allocator frame sizes exclude saved registers and return addresses. The pressure fixture's operator additionally incurred ten spilled intervals with physical registers enabled. The raw measurements include every function.

## Stage4 and stage5

The archived v4 host compiler was rebuilt from source. Its supplied native stage4 and stage5 fixtures matched their generated-C references, including both file side effects checked for stage5. Its original fixture runner reported 18 passes and six expected failures for stage5 arrays, core, errors, mod, mod_main and strings. The same two main fixture files failed on the assembly compiler in R312 and R313 strict mode with status 2. R313 unified build returned 1 for both. Exact filenames, input hashes, exit codes, stdout, stderr and publication results are in R313-Stage4-Stage5.json. These results do not establish self-hosting.

## Machine frames and byte library

The opt-in `--speed` profile avoids unnecessary staging of nonleaf arguments. It assigns the available callee-saved registers directly and reserves local memory for actual spills. Short RBP displacements and stack-adjustment encodings apply when the signed immediate fits. Its tests exercised 408 ABI cases and 38 pressure cases, including deliberately incorrect high result bits. All four binary64 arithmetic instructions executed with memory operands during the spill tests. The compiled 16-argument callee reserved 128 → 0 local bytes with only the last input live, 144 → 16 with the first six live and 144 → 96 with all live. These are local reservations for one callee.

The ASCII module uses unsigned range checks. The byte CRC module computes eight feedback bits algebraically, using ordinary multiplication for shifted fields known to be disjoint. The new combination module joins finalized CRCs for independent chunks, with optional reusable length factors. Its tests checked 122 actual splits, 380 length boundaries, 380 generated factors and 1,140 applications. 187 IEEE cases also agreed with the installed zlib routine. The larger length checks used an independent bit-matrix oracle and did not allocate huge buffers.

## Competitor measurements

The public fixtures ran on one logical CPU of a INTEL(R) XEON(R) PLATINUM 8573C. The GCC 14.2 and Clang 19.1 benchmarks used generic x86-64 at -O3, a common hand-written startup, and a size-tuned GNU linker script. Each program executed 131,072 iterations. Two runtime seeds passed full-width checks before timing. The following medians cover 31 interleaved fresh processes with warm filesystem caches.

| Workload | Route | Build ms | Run ms | ELF bytes | Peak build KiB |
|---|---|---:|---:|---:|---:|
| ascii hex | R312 | 2.098 | 1.802 | 1279 | 640 |
| ascii hex | R313-compact | 2.081 | 0.861 | 1049 | 640 |
| ascii hex | R313-speed | 2.088 | 0.871 | 1019 | 640 |
| ascii hex | gcc-baseline | 32.359 | 0.489 | 365 | 15104 |
| ascii hex | clang-baseline | 69.550 | 0.498 | 322 | 70288 |
| ascii hex | gcc-range | 31.579 | 0.494 | 385 | 15104 |
| ascii hex | clang-range | 71.405 | 0.452 | 313 | 70244 |
| crc32 ieee | R312 | 2.085 | 2.531 | 1037 | 512 |
| crc32 ieee | R313-compact | 2.233 | 1.082 | 1103 | 640 |
| crc32 ieee | R313-speed | 2.150 | 1.093 | 1074 | 640 |
| crc32 ieee | gcc-baseline | 32.079 | 1.980 | 407 | 15232 |
| crc32 ieee | clang-baseline | 76.172 | 0.981 | 448 | 71912 |
| crc32 ieee | gcc-packed | 31.157 | 1.096 | 346 | 15104 |
| crc32 ieee | clang-packed | 72.130 | 0.887 | 368 | 70568 |
| crc32 ieee | gcc-table | 30.358 | 0.665 | 1376 | 14976 |
| crc32 ieee | clang-table | 71.253 | 0.588 | 1376 | 70896 |
| unsigned midpoint | R312 | 1.842 | 1.188 | 875 | 512 |
| unsigned midpoint | R313-compact | 1.997 | 1.186 | 875 | 512 |
| unsigned midpoint | R313-speed | 1.930 | 1.141 | 854 | 512 |
| unsigned midpoint | gcc-baseline | 36.800 | 0.810 | 332 | 14848 |
| unsigned midpoint | clang-baseline | 71.239 | 0.800 | 355 | 70020 |
| multiply high | R312 | 2.002 | 0.943 | 1218 | 640 |
| multiply high | R313-compact | 1.931 | 0.914 | 1218 | 640 |
| multiply high | R313-speed | 2.103 | 0.936 | 1119 | 640 |
| multiply high | gcc-baseline | 35.080 | 0.373 | 307 | 14720 |
| multiply high | clang-baseline | 71.302 | 0.337 | 307 | 70328 |

The table-based C CRC includes its 256-entry table in the reported file size. The Kru byte-at-a-time CRC uses baseline integer instructions. Peak RSS is the Linux wait4 high-water measurement and does not sum concurrently resident memory. Machine, load and toolchain differences can affect all timings.

One additional benchmark joined 32,768 independently supplied IEEE chunk checksums with a fixed 4,096-byte suffix length. Kru used its public compiler. The C driver called the installed zlib 1.3.1 shared library through GCC. The times include process startup. zlib was faster in both modes.

| Operation | Kru ms | zlib ms |
|---|---:|---:|
| direct | 54.383 | 3.464 |
| precomputed | 11.144 | 2.778 |

The remaining work includes historical source-language support, full SSA backend parity, self-hosting, and runtime improvements for high-half multiplication and CRC combination. The mature backend remains required. The external clean-extraction audit records the release ZIP hash, reproducible rebuild and inherited regression results.
