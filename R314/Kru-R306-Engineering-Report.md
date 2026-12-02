# Kru R306 engineering report

The 514-function program now takes 6,325 bytes on disk, a reduction of 14,080 bytes (69.0%) from R305. Each of its 256 eligible stages saves 55 bytes. The native backend can emit one multiply, one add and a return for the representative stage. Its 32-bit sample is 12 bytes, including the return. The second change bounds the register and spill allocation scans by the actual normalized instruction count.

## 514-function module

The source contains 256 helpers, 256 stages, an output function and main. A byte read at runtime seeds the entire stage chain. Each stage performs 257 modular updates in the input program. All eight input cases, including EOF, must produce the independently calculated four bytes in order and exit with status 19. The source generator uses corresponding C unsigned arithmetic for the wrapping Kru computation. Kru source is 31,882 bytes and C source is 34,061 bytes. All eight compiler configurations produced correct outputs at every measured size.

| Compiler and link configuration | Median build, ms | ELF bytes | Peak compiler RSS, KiB¹ | RSS at first read, KiB² |
|---|---|---|---|---|
| r305 | 32.50 | 20,405 | 1,056 | 32 |
| r306 | 23.09 | 6,325 | 1,060 | 20 |
| gcc-O3 | 431.90 | 12,696 | 89,052 | 24 |
| clang-O3 | 526.96 | 17,544 | 80,572 | 28 |
| gcc-O3-compact | 428.05 | 8,476 | 89,048 | 24 |
| clang-O3-compact | 565.82 | 13,300 | 81,860 | 32 |
| gcc-Oz-compact | 400.99 | 5,244 | 86,640 | 20 |
| clang-Oz-compact | 416.91 | 6,043 | 79,308 | 20 |

¹ One Linux wait4 sample per route. Maximum RSS attributed to the compiler process and its waited-for descendants uses maximum-process accounting. Simultaneously resident pages across the whole process tree require a different measurement.

² Median of three smaps_rollup readings taken while blocked on the first input byte. Resident memory can rise as execution proceeds. In a separate instrumented run the R306 backend reported 51,204 KiB virtual size and a high-water resident set of 1,188 KiB. The native driver occupies 46,176 bytes and the backend 172,752 bytes on disk in both R305 and R306.

| Source functions | R305 build, ms | R306 build, ms | R305 ELF, bytes | R306 ELF, bytes |
|---|---|---|---|---|
| 4 | 0.90 | 1.94 | 515 | 460 |
| 18 | 1.93 | 2.55 | 1,061 | 621 |
| 66 | 5.07 | 4.99 | 2,933 | 1,173 |
| 252 | 16.20 | 12.42 | 10,187 | 3,312 |
| 514 | 32.50 | 23.09 | 20,405 | 6,325 |

Tiny builds show a regression in these medians. Both larger runs show lower build time. The default -O3 and the compact -O3 configurations produced larger files than Kru at 514 functions. With size optimization and the compact linker script, GCC produced 5,244 bytes and Clang produced 6,043 bytes. Compact configurations use function and data sections, garbage collection, a custom linker script, and stripped section headers. Reproduction commands and all samples are in R306-Module-Scaling.json.

## Runtime across five call workloads

| Whole program | R305, ms | R306, ms | GCC -O3, ms | Clang -O3, ms |
|---|---|---|---|---|
| recursive_fibonacci | 4.442 | 4.424 | 1.506 | 2.308 |
| tail_accumulator | 1.372 | 1.375 | 1.150 | 0.443 |
| loop_call | 1.647 | 1.500 | 1.290 | 1.418 |
| affine_helper | 0.231 | 0.211 | 0.862 | 0.429 |
| hot_affine_calls | 0.881 | 0.715 | 38.028 | 14.421 |

Each figure is a median of 21 full process executions on an AMD EPYC 9V74. Variations below a millisecond can include a substantial scheduling and launch component. The 250,000-call workload feeds each result through XOR with its iteration number before the next invocation. The inner helper has 257 multiply/add steps. Kru's prior loop summary already accounts for much of its advantage over GCC and Clang on this workload. The R306-specific comparison is 0.715 ms versus R305's 0.881 ms; images are 498 and 553 bytes respectively. GCC and Clang both beat R306 on recursive Fibonacci, tail accumulation and loop_call under -O3. The complete results include -O2, -O3, -Os, compact -Oz and compact -O3. The historical mature route's exclusions are recorded in the JSON.

The scale benchmark used nine measured rounds, one pinned CPU, randomized compiler order and warm filesystem state. The host reference versions were GCC 14.2.0 and Clang 19.1.7. All comparisons use static Linux x86-64 executables. These measurements omit cold-cache, native-to-this-CPU tuning, PGO, cross-host distributions and multi-file incremental builds.

## Correctness and platform evidence

The targeted suite covers 159 distinct valid modules and 954 complete host executions. It decodes 144 production function bodies, checks 1,024 external ABI calls, and compares 810 reports or images byte for byte to R305. A further 28 comparisons exercise allocator limits, 348 live values and spills. Twenty negative checks require a diagnostic and an absent output. The QEMU suite compares 60 emulated builds to native compiler output and checks 180 executions on five emulated CPUs. The publication test runs all four output modes, with competing writers, a killed process, umasks and a forced short write.

The independent reference is an explicit Python recurrence over the full integer width. Additional checks use R305 machine code, GCC and Clang callers that set nonvolatile registers, direct disassembly of the exact bytes in the production image, and equivalent C workloads. The full clean-extraction verification is distributed as a separate JSON and transcript. The source patch applies to the published R305 ZIP and its clean rebuild matches the seven release executables.

The platform inventory tracks 406 engineering obligations across 28 areas. The fresh run produced 288 observations covering 59 named probes. There were 251 successful reference-toolchain workflows, 13 Clang cross-target object-header checks, 14 successful Kru command/input combinations and 10 Kru rejections without an output artifact. Some rejections were deliberately invalid programs. Target object headers do not establish executable behavior on the target. See the supplied platform evidence for probe definitions, recorded outcomes and remaining coverage.

## Scope

This release changes the direct scalar CFG command on Linux x86-64. The new return rule requires a verified single affine recurrence, a known input origin and a return of the exact accumulator. The native allocator uses proportional scan bounds for both allocation modes. General source lowering, full register allocation across other type classes, aggregate and foreign ABIs, ownership, floating point, debug/unwind locations, CPU multiversioning, physical target coverage and native self-hosting remain open. The legacy retirement gate remains blocked.
