# Kru R309 engineering report

Kru R309 compiles and runs the original R308 regression through both public build commands. That source imports four standard-library modules and exercises 24 full-width combinatorics assertions. The first preserved assertion that differs only in the upper 32 bits now triggers the expected checked-operation diagnostic and exit 101. A second test with 168 assertions compiles to exactly 511 HIR records and shares a single failure block.

## Two independent capacity failures

R308 counted each temporary produced by an expression as a new virtual register for the entire function. A source with short-lived intermediate results could exhaust the 254-slot representation. The next stage could fail independently. Its original mapping used a new Machine slot for each surviving SSA definition even when an earlier result had reached its last use.

The frontend initially compiles with its original numbering. At a source register or per-function instruction capacity error it can parse the same captured bytes once more. It restores parser state, keeps the CLI-selected HIR format, and uses separate scratch pools for the four scalar integer types. Scratch values are reusable after their enclosing scalar assignment, scalar initializer, assertion or scalar return consumes them. Named bindings, aggregate fields, borrow targets, loop bounds, outgoing argument lanes and pair-return lanes retain their own allocations. In retry mode each assertion branches to one checked failure block per function. Explicit panic and source arithmetic retain their ordinary execution paths. No runtime C, LLVM or subprocess is introduced by the replay.

The Machine lowerer first attempts its original assignment. When that exceeds the limit, the typed fallback scans verified forward edges and resolves the last use of each value. It reuses a slot only after its prior value's last use and only for the same type. Parameter slots are reserved. Call arguments and temporary storage remain outside the pool. A region with backedges, surviving PHIs or two-result ABI operations retains the existing capacity diagnostic when ordinary allocation also fails. The pass checks provisional type-table indices before writing and enforces the serialized register and record limits after reassignment.

A historical stress test caught a compatibility regression in the first candidate. For a 100-branch program, compact replay exposed the 511-record limit where R308 had encountered its register limit and selected the wide compiler. The driver now retains the resolved source descriptor until compilation succeeds. On an otherwise unrecognized normal compiler rejection, it can run the pinned R308-era frontend against that input with private output and diagnostics. Its exact register-capacity failure authorizes the pre-existing wide fallback. Success or any other result preserves the original rejection. Successful current compiles avoid this extra frontend invocation. Eight fixtures with 100 or 300 conditional regions matched R308 ELF bytes across 32 builds and executions, including forced unfused compilation, and matched 16 public checks.

The shipped frontend, fused compiler and standalone SSA stage all build from the included assembly. The release driver pins the three native images and the public source inspection, check, build and run paths select the versioned stages. Each of the 11 executables is listed in the generation manifest. The earlier backend remains available through its established command and compatibility routes.

## Performance and cost

The checksum workload calls a generated unsigned 32-bit arithmetic function 8,192 times. The group count is the number of XOR/add steps in that function. Two argument counts produce independent expected 32-bit outputs. All accepted routes passed both. C uses a separately assembled freestanding startup, a noinline kernel, generic x86-64 code generation and static linking at -O3. The timer includes process launch. The 31 warm rounds were interleaved on logical CPU 8 of an AMD EPYC 9V74 80-Core Processor. GCC was 14.2.0 and Clang was 19.1.7.

| Groups | Compiler | Median build ms | Median runtime ms | Static ELF bytes | Compile peak KiB¹ |
| ---: | --- | ---: | ---: | ---: | ---: |
| 8 | r308 | 2.866 | 1.341 | 1,056 | 512 |
| 8 | r309 | 2.993 | 1.342 | 1,056 | 512 |
| 8 | gcc | 23.173 | 1.375 | 4,560 | 14,592 |
| 8 | clang | 56.483 | 0.637 | 4,576 | 70,392 |
| 64 | r308 | source rejected | — | — | — |
| 64 | r309 | 3.368 | 1.631 | 2,174 | 768 |
| 64 | gcc | 27.767 | 1.632 | 4,960 | 15,104 |
| 64 | clang | 60.860 | 0.721 | 4,960 | 70,656 |
| 92 | r308 | source rejected | — | — | — |
| 92 | r309 | 3.750 | 1.728 | 2,692 | 1,024 |
| 92 | gcc | 30.065 | 0.848 | 5,136 | 15,360 |
| 92 | clang | 62.046 | 0.887 | 5,160 | 70,784 |

¹ Median of three separately instrumented wait4 high-water readings, per process. This measurement does not sum simultaneously resident memory across a compiler process tree. The raw timing samples, C and Kru sources, exact checksums, versions and flags are in R309-Benchmarks.json. At eight groups R308 and R309 emitted byte-identical executables. Short process measurements show scheduling variation. Timings and ELF size change with source, target, compiler flags and linker layout.

The 92-group compile used 1,024 KiB in the final build. An earlier R309 implementation cleared the full 1 MiB output reservation on retry and measured 2,048 KiB on the same workload. The final replay clears the descriptor area, the records actually emitted and the parser state. R309-Preliminary-Reset-Benchmarks.json preserves the developmental measurement. Neither 64 nor 92 groups compiled through the measured R308 public build.

The installed R309 driver is 50,408 bytes. Its selected source, SSA and fused executables occupy 31,160, 46,424 and 93,944 bytes respectively. Its wide compiler remains 180,944 bytes. Retaining the historical images alongside the three new stages increases installed footprint.

## Compact linker controls

A separate 21-round run supplied both C compilers with the compact linker script, section garbage collection and stripped section headers. All routes used the same sources, startup assembly, two successful checksums and logical CPU. GCC produced an 880-byte executable and Clang a 905-byte executable at -Oz for the 92-group workload. Kru produced 2,692 bytes. C reports checksum failures by exit status, and Kru additionally carries the checked-operation diagnostic. R309-Compact-Link-Benchmarks.json contains the flags and individual samples.

| Groups | C compiler | Static ELF bytes | Median build ms | Median runtime ms |
| ---: | --- | ---: | ---: | ---: |
| 8 | gcc-O3 | 325 | 21.081 | 1.382 |
| 8 | gcc-Oz | 300 | 22.137 | 1.395 |
| 8 | clang-O3 | 332 | 56.758 | 0.447 |
| 8 | clang-Oz | 319 | 55.106 | 0.354 |
| 64 | gcc-O3 | 725 | 28.393 | 0.795 |
| 64 | gcc-Oz | 690 | 28.031 | 0.695 |
| 64 | clang-O3 | 722 | 61.328 | 0.786 |
| 64 | clang-Oz | 709 | 62.000 | 0.707 |
| 92 | gcc-O3 | 901 | 30.059 | 0.853 |
| 92 | gcc-Oz | 880 | 29.429 | 0.851 |
| 92 | clang-O3 | 918 | 63.697 | 0.961 |
| 92 | clang-Oz | 905 | 63.348 | 0.826 |

## Verification scope

| Area | Checked behavior |
| --- | --- |
| Source and runtime | 31 valid source fixtures went through ordinary build, unified build, forced unfused build and both public check commands. The three build paths emitted identical bytes for each fixture. 285 host executions checked status and streams. |
| Arithmetic | Sixteen generated programs cover the four signed/unsigned widths with 128 independent full-width results. Dedicated cases exercise mixed type tags, long-lived arguments and up to 96 simultaneous values. |
| Control and ABI | Conditional assertion failures, division traps, nested blocks, borrows, ranges, recursion, packed aggregate returns, stack arguments, two rejected cyclic/merge Machine cases and stage replay. |
| Boundaries | 168 simple assertions fit and 169 reach the HIR limit. A separate program fits HIR but reaches the 511 lowered Machine record limit. The stable wide fallback still accepts a tested source that exceeds narrow named-slot capacity. |
| Publication and pins | Twelve racing builders produced one complete, byte-identical output. An existing output survived another attempt. Three modified native stage images were rejected without publication. |
| Compatibility | 58 frozen frontend inputs matched status, complete stdout and diagnostics. Four frozen fused programs matched complete ELF bytes. Five QEMU x86-64 models built the original fixture byte for byte and ran 15 guest checks. |
| Library callers | The exact combinatorics fixture now works. In larger batches both public commands together built 231 imported test programs with 5,524 full-word numerical checks across 16 public functions in paired namespaces. The package also retains the R308 import inventory and inherited math tests. |

R309-Coverage-Matrix.json records the implemented domains. Tests have finite coverage. The Machine wire format still has 254 available slots and the local HIR and lowered Machine limits remain 511 records per function. General allocation and spilling for arbitrary graphs, wider ABI coverage, full floating-point/debug parity and native self-hosting remain open. The release changes compiler capacity. The compiled 92-group workload still runs faster under GCC and Clang.

## Reproduction

R309-README.md gives the public commands and benchmark invocation. The source patch applies to the published R308 archive with SHA-256 e51d583b2bb118cef169cab39641f92ff9c63a622426d9f672acc5359e233d6d. The source-patch audit compares all 11 rebuilt files against the packaged generation. The separate clean-extraction audit identifies the exact published archive, full regression run, manifest totals and rebuilt hashes.
