# Kru R312 engineering report

R312 improves compilation across scalar workloads and adds sixteen public operations in six Kru standard-library modules. Existing programs in the byte-parity corpus retain their generated machine code. Programs that previously exhausted the SSA register numbering can now compile through the first-party Machine path in the supported scalar cases.

## Compiler changes

The native allocator previously scanned all virtual-register indices to find copy partners and graph neighbors. It now visits occupied bits in ascending order and constructs interference rows using the x86-64 baseline SSE2 instructions. The selected colors, spill assignments, ABI choices and generated ELF bytes matched R311 across the comparison corpus. Measured Machine-stage times appear below.

A library regression exposed an independent SSA limitation. The streaming program keeps two checksums live through a sequence of loops. R311 assigned distinct Machine register numbers to too many SSA definitions. R312 pins all values that cross a block, all live PHIs, PHI input values and parameters. Block-local scalar values can reuse a typed slot when the previous lifetime has ended. Edge transfers are emitted directly when their destinations are safe to overwrite. One temporary breaks a cycle. This also reduces the number of emitted transfer records.

Nine generated functions with diamonds, nested loops and swaps reproduced the R311 refusal. All nine passed their full-word checks with R312 on both public routes. A tenth, mixed-width fixture exercised checked narrowing on a live 64-bit loop value. Independently, the actual assembly scheduler processed 937 simultaneous move sets, including 926 requiring scratch space. The largest test emitted 244 moves. The code comparing each final register against simultaneous assignment is included.

The Machine-stage harness checked 1,344 full 64-bit results against an interpreter. It compared 192 images for sparse and dense loop programs in two ELF layouts, 72 more typed CFG images, and 60 high-pressure or deliberately mismatched-result cases. Five QEMU CPU models each rebuilt and ran representative packets. Finite validation leaves general whole-function live-range splitting, paired-result capacity recovery and full ownership/ABI/debug parity open.

## Standard library

The public modules cover ASCII case conversion and hex decoding, little- and big-endian packing, IEEE and Castagnoli streaming checksums, full-domain u32/u64 means, and 64-bit limb arithmetic. The library API and contracts are in R312-README.md.

The public compiler built and executed 581 batches with 5,770 scalar oracle checks. Streaming tests compared 66 full checksum results with zlib and an independent polynomial implementation. A further 120 checks exercised chained 128-bit arithmetic. Six mutations flipped the high bit of a correct expected value and each triggered a runtime diagnostic. The test set includes deterministic random inputs, all byte values, integer extrema, arbitrary previous CRC states and QEMU runs. The CRC reference check values also agree with the CRC catalogue. [CRC catalogue](https://reveng.sourceforge.io/crc-catalogue/all.htm)

## Measurements

Each run used one logical CPU on the AMD EPYC 9V74 80-Core Processor. Times are medians of 31 warm interleaved fresh-process samples. Every program ran 131,072 iterations. Two input seeds produced independently checked full-width answers before measurements. Runtime includes process startup and exit. Compilers used their public build paths. C references used GCC and Clang with -O3, a baseline x86-64 target, a preassembled startup object, and the same size-tuned GNU ld script. The multiply-high C reference used unsigned __int128. RSS is the median of three peak child measurements, not a sum over processes. All sources, flags and samples are in R312-Benchmarks.json.

| Workload | Compiler | ELF bytes | Compile ms | Run ms | Compile peak KiB |
|---|---|---:|---:|---:|---:|
| ascii hex | R311, flat source | 1,279 | 1.517 | 1.045 | 640 |
| ascii hex | R312, flat source | 1,279 | 1.102 | 1.043 | 640 |
| ascii hex | R312, public import | 1,279 | 1.362 | 1.031 | 640 |
| ascii hex | GCC 14.2 | 365 | 20.587 | 0.354 | 15,104 |
| ascii hex | Clang 19.1.7 | 322 | 51.047 | 0.329 | 70,280 |
| crc32 ieee | R311, flat source | 1,037 | 1.385 | 1.462 | 512 |
| crc32 ieee | R312, flat source | 1,037 | 1.047 | 1.401 | 512 |
| crc32 ieee | R312, public import | 1,037 | 1.293 | 1.435 | 512 |
| crc32 ieee | GCC 14.2 | 407 | 22.413 | 1.422 | 15,232 |
| crc32 ieee | Clang 19.1.7 | 448 | 55.277 | 0.720 | 71,904 |
| unsigned midpoint | R311, flat source | 875 | 1.530 | 0.795 | 512 |
| unsigned midpoint | R312, flat source | 875 | 1.066 | 0.804 | 512 |
| unsigned midpoint | R312, public import | 875 | 1.276 | 0.829 | 512 |
| unsigned midpoint | GCC 14.2 | 332 | 24.601 | 0.548 | 14,848 |
| unsigned midpoint | Clang 19.1.7 | 355 | 54.923 | 0.510 | 70,012 |
| multiply high | R311, flat source | 1,218 | 1.580 | 0.590 | 640 |
| multiply high | R312, flat source | 1,218 | 1.158 | 0.578 | 640 |
| multiply high | R312, public import | 1,218 | 1.394 | 0.590 | 640 |
| multiply high | GCC 14.2 | 307 | 24.127 | 0.283 | 14,720 |
| multiply high | Clang 19.1.7 | 307 | 54.254 | 0.279 | 70,320 |

The flat-source control gave R311 and R312 the same library implementation. The R312 import row includes resolution and digest verification. All three Kru configurations produced the same executable in each workload. The observed change for these programs is compile time. R312's imported versions compiled faster than the C controls in all four workloads. Both C toolchains emitted smaller files, and Clang executed all four faster. These programs run byte-at-a-time CRC updates and scalar high-half multiplication. The report does not measure bulk zlib throughput, arbitrary precision libraries, application build throughput, or other architectures.

| Machine input | R311 ms | R312 ms | Identical ELF bytes |
|---|---:|---:|---:|
| low pressure | 0.814 | 0.632 | 851 |
| cross word | 0.898 | 0.643 | 3,080 |
| high pressure | 4.159 | 3.578 | 9,555 |
| branch loop | 0.702 | 0.610 | 1,429 |

The Machine timing includes process startup, a common executable I/O wrapper, verification, allocation, emission and exit. It does not isolate allocator CPU time. Filesystem caches were warm. Runtime rankings and small differences depend on the workload and host.

## Release verification

The source patch was applied to the exact R311 archive. All thirteen selected native executables rebuilt byte-for-byte. The external clean-extraction audit covers the distributed ZIP, its integrity records, a separate native rebuild and the inherited full regression suite. The public compiler still enforces its 254 usable slots and 511 lowered records per function for this path. The wider language replacement and legacy retirement gates remain blocked.
