# Kru R307 engineering report

R307 lowers a class of pure, two-term scalar integer recurrences to logarithmic-time x86-64 code. On the recursive Fibonacci benchmark, full-process runtime fell from 4.255 ms in R306 to 0.214 ms in R307, a 19.9× speedup on this host. The resulting executable occupies 528 bytes. The change is in Kru's native assembly compiler and is available through `kru cfg-native` for both Kru source and typed IR32.

## What the compiler recognizes

A unary function must have a base case M·n+B below a constant threshold T, and a recursive step P·F(n−1)+Q·F(n−2). The input and result share one signed or unsigned 32- or 64-bit type. Coefficients, including negative and zero values, are recovered from verified SSA. Reordered calls, copies, equivalent argument expressions and cancellation of linear terms can qualify. A function name has no bearing on the decision.

The emitted function scans the bits of the input and maintains two polynomial coefficients. It has constant stack usage and takes at most 63 update rounds. Runtime parameters arrive and leave through the usual System V integer registers. Pure arithmetic, exact recursive targets and lags, the returned base value and all instructions in both arms are checked before the compiler selects this path. More general cases retain ordinary code generation. The native specification is in compiler/machine/WIDE307.md.

For example, the included u64 smoke program computes F(18,446,744,073,709,551,614) = 7,583,498,772,094,772,805 with F(n)=7n+11 for n<2 and F(n)=3F(n−1)+5F(n−2) otherwise, wrapping modulo 2⁶⁴. The clean rebuild must compile this source and compare all 64 result bits before selecting a new compiler generation.

## Whole-process performance

The eight whole-program cases used 25 measured rounds per dimension with warm files, randomized configuration order, one pinned logical CPU of an AMD EPYC 9V74 and full four-byte output validation. GCC 14.2.0 and Clang 19.1.7 compiled equivalent freestanding C for generic x86-64. The three weighted cases each call the sequence function 65,536 times. Each input from 9 through 16 occurs exactly 8,192 times, with the order depending on the preceding result. The iterative and logarithmic source controls give each compiler an explicitly efficient algorithm. Complete sources, commands, additional optimization levels and raw samples appear in R307-Benchmarks.json.

| Compiler | Median build (ms) | Median execution (ms) | ELF bytes | Compiler peak RSS (KiB) | RSS at first byte read (KiB) |
|---|---|---|---|---|---|
| Kru R307 | 1.804 | 0.214 | 528 | 428 | 16 |
| Kru R306 | 0.864 | 4.255 | 539 | 548 | 16 |
| GCC 14.2 -O3 | 43.598 | 1.380 | 5352 | 17408 | 16 |
| Clang 19.1 -O3 | 56.404 | 2.140 | 4720 | 72276 | 16 |

Small measurements include scheduling, process startup and I/O. Compiler RSS uses one Linux wait4 measurement per configuration. Values represent the maximum for an individual process in the observed compile chain. Runtime RSS is the median of three snapshots before the first input read. Separate instrumentation on this Fibonacci compilation reported 50,848 KiB virtual size and 556 KiB high-water resident memory for the Kru backend.

| Source program | R306 (ms) | R307 (ms) | GCC -O3 (ms) | Clang -O3 (ms) |
|---|---|---|---|---|
| recursive fibonacci | 4.255 | 0.214 | 1.380 | 2.140 |
| tail accumulator | 1.350 | 1.370 | 1.134 | 0.419 |
| loop call | 1.349 | 1.344 | 1.236 | 1.300 |
| affine helper | 0.217 | 0.205 | 0.788 | 0.361 |
| hot affine calls | 0.744 | 0.703 | 36.830 | 14.442 |
| weighted recursive | 99.417 | 0.923 | 46.680 | 89.361 |
| weighted iterative | 0.855 | 0.856 | 0.303 | 0.599 |
| weighted logarithmic | 1.114 | 1.131 | 0.887 | 0.912 |

Source form changes the outcome, particularly for small indices where a simple iterative loop has low overhead. The compact -Oz Fibonacci executables took 348 bytes in GCC and 368 bytes in Clang. The complete recursive weighted workload took 705 bytes in Kru R307 and 696 bytes in R306. The compiler driver itself takes 46,176 bytes. The native backend grew from 172,752 to 180,944 bytes.

## Matched arithmetic, excluding startup

Each tool supplies a callable function with the same ABI. A single GCC-built timed driver calls the exact bytes extracted from the Kru production image or a separately compiled C implementation of the same most-significant-bit-first polynomial algorithm. GCC and Clang use -O3 for generic x86-64. The common caller, separate compilation, hot inputs and Monotonic clock allow a function-level comparison. Each timing region performs 32,768 calls. Before measurement, every result for the 2,048-element input array must match an independent matrix-power oracle. The timed checksum is checked after each batch. The figures are medians across 31 rounds. See R307-Matched-Kernels.json.

| Kernel | Argument distribution | Kru (ns/call) | GCC (ns/call) | Clang (ns/call) |
|---|---|---|---|---|
| fibonacci32 | 0…63 | 4.46 | 6.28 | 5.93 |
| fibonacci32 | full-width unsigned | 48.92 | 89.70 | 51.43 |
| weighted64 | 0…63 | 7.43 | 7.26 | 8.31 |
| weighted64 | full-width unsigned | 139.20 | 204.24 | 208.00 |

| Callable body | Kru (bytes) | GCC (bytes) | Clang (bytes) |
|---|---|---|---|
| fibonacci32 | 78 | 63 | 83 |
| weighted64 | 118 | 154 | 136 |

In the development comparison, replacing every bit branch with conditional moves helped the unit-coefficient recurrence and made general multiply-heavy code slower on the measured weighted case. Strength reduction changed the trade-off. R307 uses conditional moves for the unit case and when both multipliers fit a single shift or LEA from the supported set. Other weights use a branch, with a cheaper multiplication at either site when available. The 32-bit Fibonacci full-width timings against Clang were close and varied between runs. These host measurements give no performance estimate for other CPUs.

## Correctness and release evidence

The focused IR suite ran 159 valid modules and 2,052 complete process executions, decoded 136 selected production bodies, and completed 8,096 ABI calls from GCC- and Clang-compiled code. It checked 46 coefficient combinations for their instruction choices. It verified 40 ordered trap executions and 12 invalid-input rejections, plus 818 byte comparisons covering reports, stack-only code and deliberately declined rewrites.

The source suite compiled 64 programs through both text and typed IR32, compared the resulting executables byte for byte, and checked 464 exact outputs and statuses. Three additional layouts each mixed 42 recursive functions, including effectful ineligible cases, and checked 27 complete executions. Coverage includes all argument widths and signednesses, negative inputs, threshold-adjacent values, full-width extrema, powers of two and their neighbors, both call orders, all six strength-reduced multipliers, and effect/trap controls in every region. Small values also run through the frozen R306 machine code and a recursive oracle.

Five QEMU CPU models compiled the backend inputs and executed the outputs, with 100 byte-identical emulated builds and 220 checked emulated executions in the R307-specific suite. The separate 59-probe platform run recorded 288 observations across the three toolchains. Those include 13 cross-target Clang object-header checks and 24 Kru command/input combinations. The platform evidence contains each outcome and its verification scope.

## Near-capacity regression

A real module containing 38 weighted functions and 804 filler functions would generate 8,388,647 bytes with the new recurrence code, 39 bytes over Kru's 8 MiB ELF cap. R307 reported the retry and emitted the same 8,387,583-byte executable as the frozen R306 compiler. One of three simultaneous publishers succeeded, with a complete byte-identical image. A larger input exceeded the cap under both compilers and published no file. Another fixture with 42 inlined callers forced two successive retries and produced R306's exact 8,386,964-byte executable. The clean-extraction full gate reruns these tests.

The supplementary mixed-source run combines a weighted recurrence, multiargument calls, values kept live across recursive calls, split/unsplit loops, ordered I/O and checked traps. Across 96 source variants it checked 4,032 whole-process executions from seven build configurations against a Python oracle. The reproducible sources and inputs are in the differential evidence archive.

## Remaining work

The rule requires a non-entry function, one integer parameter, three blocks and at most 64 normalized instructions. The guard and recursive offsets must establish strict progress to a base case. General mutual recursion, dynamic coefficients and thresholds, mixed-type recurrence ABIs, floating point, arbitrary CFGs and debug/unwind parity remain outside this rule. More source lowering, additional targets and physical-CPU runs, native self-hosting, and whole-platform performance evidence remain necessary before replacing the mature backend.
