# Kru R305 engineering report

R305 fixes a native compilation failure found while scaling the R304 test programs. The first failure in that family was a 254-function source whose entry declared 258 virtual registers. R305 compiles that source and a 514-function version whose entry declares 518. Both source and exported IR32 now produce the same executable. For the larger program, the audit reports a loop summary for each of the 256 stages, and the executable matches independent byte-for-byte results on eight inputs including EOF.

## What changed in the native compiler

The previously fixed 256-slot row layout is now dense. Each SSA table uses the declared register count of the function as its row stride. This covers construction, liveness, PHIs, coalescing, register allocation, edge moves, loop-summary selection and the exported audit tables. Before any cell access, the compiler checks both dimensions and their product. Each matrix still holds at most 65,536 cells. A function can now have 1,024 virtual registers with 64 blocks, or 256 virtual registers with 256 blocks.

The per-function raw input ceiling is 1,024 instructions. A module function can use up to 2,048 normalized instructions after adding its entry, formal definitions and explicit argument records. This second increase matters for call-heavy input. The 514-function program would cross the previous normalized-record ceiling even with enough registers. R304’s inlining budgets and the 8 MiB publication cap still apply.

## Scaling against GCC and Clang

Each generated stage computes 257 steps of modular 32-bit affine arithmetic, using its own constants, and passes the word to the next stage. The checked programs include direct calls, loops, a runtime input and four output bytes. Both reference compilers can inline and optimize the equivalent C. Each cell below is the median warm source-to-static-ELF wall time from seven interleaved trials on one pinned logical CPU. GCC 14.2.0 and Clang 19.1.7 used O3 and the default static linker layout for this experiment.

| Source functions | Entry virtual registers | R304 compile ms | R305 compile ms | GCC compile ms | Clang compile ms | R305 ELF B | GCC ELF B | Clang ELF B |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 4 | 8 | 0.804 | 2.075 | 24.087 | 63.133 | 515 | 4552 | 4696 |
| 18 | 22 | 1.502 | 2.668 | 30.713 | 71.672 | 1061 | 4792 | 5016 |
| 66 | 70 | 4.115 | 4.572 | 52.128 | 107.267 | 2933 | 5544 | 6120 |
| 252 | 256 | 13.822 | 16.253 | 170.643 | 260.184 | 10187 | 8488 | 10760 |
| 254 | 258 | rejected | 15.879 | 167.575 | 270.766 | 10265 | 8520 | 10808 |
| 258 | 262 | rejected | 16.540 | 163.842 | 288.983 | 10421 | 8584 | 10904 |
| 514 | 518 | rejected | 32.275 | 415.187 | 523.965 | 20405 | 12696 | 17544 |

For this largest case, R305’s compile time was 12.9× shorter than GCC’s and 16.2× shorter than Clang’s. Both C compilers emitted smaller files. At 252 functions, where R304 can compile the same source, R305 was slower in this run. The two Kru generations emitted the same ELF bytes on the scaling sizes both accepted.

A separate 25-round benchmark used both default and compact linking and five optimization/link configurations per C compiler. All four R305 executables in that suite are byte-identical to R304. Different timings for those identical images reflect run variation. Each competitor column uses the fastest measured runtime configuration for that particular program.

| End-to-end process runtime | R305 ms | Best GCC ms | Best Clang ms |
| --- | --- | --- | --- |
| Recursive Fibonacci | 4.238 | 1.230 | 2.159 |
| Tail-recursive accumulator | 1.335 | 1.060 | 0.424 |
| 500,000 bit-mixing calls | 1.389 | 1.201 | 1.202 |
| 1,000,000 affine calls | 0.211 | 0.799 | 0.361 |

## Footprint

On the 514-function source, the instrumented R305 backend used 1,152 KiB resident memory immediately before publication and mapped 51,204 KiB of virtual address space. Static ELF file size was 20,405 bytes. The at-first-input memory and timing observations below are for the same checked binaries. Program runtime includes process start, a single input byte, four output bytes and exit. Short runtimes are sensitive to launch and scheduling noise.

| 514-function program | Compile wait4 max RSS KiB | Program RSS at first read KiB | Process runtime ms |
| --- | --- | --- | --- |
| r305 | 1056 | 32 | 0.182 |
| gcc-O3 | 89040 | 24 | 0.252 |
| clang-O3 | 82288 | 28 | 0.215 |

Wait4 reports the maximum for a single process in the build, and the first-read sample measures a program waiting for input. Neither measures simultaneous memory across a large build. On the four small inputs the backend mapped 50,840 KiB in R305 versus 50,048 KiB in R304. The larger record-indexed arrays increased this virtual reservation. The driver and backend executables remain 46,176 and 172,752 bytes respectively.

## Correctness and release evidence

- The R305 capacity suite exercised 31 valid fixtures, 32 diagnosed rejection checks, 194 exact executions, 45 parsed SSA graphs and eight independent loop-summary proofs. It compared 85 separately produced ELF or compiler-report files to frozen R304 byte-for-byte.
- A join with 348 simultaneously observable byte values required both allocators to preserve the surviving values across the branch. Additional fixtures permuted typed virtual-register numbers through slot 1,023 and checked 32/64-bit arithmetic, PHIs and loop summaries.
- Raw and normalized instruction count, declared register count, block count and cell product were tested independently. Rejection tests also cover high invalid register numbers, type mismatches and a high variable undefined on one predecessor.
- Five source sizes were compiled both from source and typed IR32, with 80 additional exact native executions across the register and stack-only paths. The separate performance run validates eight input vectors after each successful build.
- The compiler itself ran on five emulated x86-64 CPU models. All 30 guest compilations matched the host image, and all 70 emitted-program executions matched their byte and status oracles. The targeted publication gate forced 16 post-check races, four aborts, four simultaneous-publisher rounds and four resource failures across code and report outputs.
- The independent source-patch rebuild uses the unmodified published R304 archive. The separate clean-extraction audit records the archive SHA-256, seven rebuilt tool hashes, inherited suites, links and manifests.

## Remaining limits

The 514-function measurement is a generated integer workload on one x86-64 host. The new capacity bounds still exclude larger graph shapes, and R305 does not improve the generated code of the four small control programs. GCC and Clang lead three of those four runtime comparisons. Full language lowering, ownership, aggregate and floating-point ABI parity, optimized debug information, wider targets and self-hosting remain open. The mature backend remains in the kit.

[Scaling samples](R305-Module-Scaling.json) · [Small-program samples](R305-Call-Benchmarks.json) · [Boundary checks](R305-Capacity-Results.json) · [Coverage matrix](R305-Coverage-Matrix.json) · [Rebuild and reproduction commands](R305-README.md)
