# Kru R311 engineering report

The native compiler removes 336 bytes of ELF padding from each of four matched checksum builds. On the 92-operation, 8,192-iteration program the executable falls from 1,527 to 1,191 bytes (22.0%). The original 638-byte arithmetic function retains its SHA-256. Direct compact compilation skips the intermediate object conversion and the separate linker process. Explicit native object linking reproduces the entire executable byte for byte.

## Where each byte goes

| Region | File offset | Bytes |
|---|---:|---:|
| ELF and program headers | 0 | 176 |
| Process entry and exit | 176 | 18 |
| Checked-operation trap and message | 194 | 67 |
| Main, including loop and result checks | 261 | 292 |
| Arithmetic function | 553 | 638 |
| **Total** | | **1,191** |

The equivalent compact GCC executable takes 901 bytes and Clang takes 918. Both C controls use a preassembled startup stub and a size-tuned GNU ld script. They return an error status on checksum failure. Kru also includes a diagnostic for trapped arithmetic. The Kru benchmark and the compact C controls each fit their loadable image in one 4 KiB page. The file savings on this example do not reduce its executable page count.

For user-supplied objects, the linker counts the necessary program headers, then honors each section's required alignment. The BSS-only writable segment can describe its entire zero-filled memory without padding the file to that segment's virtual address. An 8,193-byte BSS fixture fell from 4,096 to 326 bytes. A separate fixture with both readonly and writable initialized data stayed at 8,196 bytes because of page placement. The tests checked permissions, zero initialization, independent writes and runtime reads.

## Linker correctness

- GCC 14.2 and Clang 19.1.7 emit mergeable literal sections for ordinary freestanding code. R310 rejected the tested caller/callee combinations. R311 keeps the input bytes at their respective offsets, validates fixed-width elements and full string terminators, and links all four compiler combinations. A separate case covers literal-only assembly inputs for which GNU as emits no symbol table.
- R310 rejected valid PC64 relocations when a signed intermediate overflowed. R311 stores all 64 bits of the PC-relative difference. Forty-two fields across two object orders and three link configurations matched independent integer arithmetic. Fourteen PC32/PLT32 cases checked the signed bounds and the adjacent rejected values.
- The tests recorded 96 native and 40 emulated full-word outputs for the mixed C programs, including a GNU ld reference on the host. Eleven independently assembled layout fixtures ran natively and on five QEMU CPU models. The emulated Machine compiler regenerated the reference compact checksum binary on all five.
- Nine public compilation configurations matched byte for byte. Additional tests covered checked-cast trap diagnostics after library imports, recursive pair-return route reporting, damaged linker pins, malformed inputs, and twelve simultaneous publishers.

## Matched performance measurements

The table shows medians of 31 interleaved, warm, fresh-process samples pinned to one logical CPU of an AMD EPYC 9V74. Runtime includes process startup and exit. Compile time includes executable publication. Peak compile RSS is the median of three wait4 measurements and does not sum simultaneous processes. GCC and Clang use -O3 and baseline x86-64, freestanding static non-PIE output, and the same prebuilt startup and GNU ld script. Kru emits static PIE. Python generated two 32-bit expected results per program. Each executable checked them under different argument counts before timing.

| Operations × iterations | Toolchain | ELF bytes | Compile ms | Runtime ms | Compile RSS KiB |
|---|---|---:|---:|---:|---:|
| 8 × 8192 | Kru R310 | 1,028 | 1.680 | 0.133 | 512 |
| 8 × 8192 | Kru R311 default | 1,028 | 1.583 | 0.132 | 512 |
| 8 × 8192 | Kru R311 compact | 692 | 1.223 | 0.130 | 512 |
| 8 × 8192 | GCC compact | 325 | 23.506 | 0.132 | 14,592 |
| 8 × 8192 | Clang compact | 332 | 58.405 | 0.137 | 70,380 |
| 64 × 8192 | Kru R310 | 1,399 | 2.204 | 0.436 | 768 |
| 64 × 8192 | Kru R311 default | 1,399 | 2.000 | 0.428 | 768 |
| 64 × 8192 | Kru R311 compact | 1,063 | 1.580 | 0.404 | 768 |
| 64 × 8192 | GCC compact | 725 | 28.369 | 0.440 | 15,104 |
| 64 × 8192 | Clang compact | 722 | 67.276 | 0.413 | 70,644 |
| 92 × 8192 | Kru R310 | 1,527 | 2.229 | 0.528 | 1,024 |
| 92 × 8192 | Kru R311 default | 1,527 | 2.101 | 0.540 | 1,024 |
| 92 × 8192 | Kru R311 compact | 1,191 | 1.736 | 0.534 | 1,024 |
| 92 × 8192 | GCC compact | 901 | 28.934 | 0.540 | 15,360 |
| 92 × 8192 | Clang compact | 918 | 61.603 | 0.549 | 70,772 |
| 92 × 131072 | Kru R310 | 1,485 | 2.316 | 7.414 | 1,024 |
| 92 × 131072 | Kru R311 default | 1,485 | 2.279 | 7.503 | 1,024 |
| 92 × 131072 | Kru R311 compact | 1,149 | 1.872 | 7.392 | 1,024 |
| 92 × 131072 | GCC compact | 901 | 31.098 | 7.555 | 15,360 |
| 92 × 131072 | Clang compact | 918 | 64.930 | 7.344 | 70,772 |

Kru compact had the shortest median build time for these four cases. GCC and Clang emitted smaller files in every case. The long-run benchmark put the three compact runtime medians within 3% of one another. These are four variations of one arithmetic workload on one host. The raw samples are in R311-Benchmarks.json.

## Reproduction and outstanding scope

The release includes a source delta against the exact R310 ZIP. Applying it to a fresh extraction and rebuilding reproduced all thirteen selected native executables. The distributed ZIP's separate clean-extraction audit records its hash, a second native rebuild, the complete regression gate and the integrity manifests. Reproduction commands, dependencies, and the release coverage matrix are in R311-README.md.

General SSA-to-Machine lowering, register allocation across arbitrary control flow, full ownership/ABI/debug parity and native self-hosting remain open. The wide backend still handles language features beyond the compact Machine emitter. Shared-library, COMDAT and TLS linking and cross-target performance comparisons are also open. The legacy retirement gate remains blocked.
