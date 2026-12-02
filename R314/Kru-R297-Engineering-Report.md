# Kru R297 — native counted-loop summaries

R297 implements pure counted-loop summaries directly in Kru's assembly
SSA-to-Machine compiler. Eligible 32/64-bit affine, bitwise and rotate loops
now compile into a direct final-state calculation. No competitor compiler
or runtime is used by Kru's compilation commands.

The requested all-competitor target remains **BLOCKED**. In this finite
16-case experiment, four runtime wins over both GCC -O2 and -O3 satisfy the
chosen uncertainty threshold; one case is a clear loss, and eleven remain
unresolved. Several unresolved cases have medians slower than GCC. Clang has
no executable compiler driver in this environment and was not measured.
GMP, Goose and complete language/library workloads remain unmeasured.
These results do not establish universal superiority.

## Actual compiler change

The pass accepts a signed-i32 counted loop with one constant entry/bound,
unit increment, one accumulator PHI, one header and one body block. It proves
that no nonliteral body result escapes and rejects effects, possible traps,
unknown counts, additional recurrences and unsupported control flow.

- Affine `M*x+A` expression trees use modular affine exponentiation at
  compile time, requiring O(log trip_count) work and constant generated work.
- Bitwise AND/OR/XOR trees become per-bit Boolean maps; idempotent bits and
  parity-dependent toggles reduce to a final AND/XOR calculation.
- Complementary logical shifts of the same SSA input joined by OR or XOR
  become rotations. Repeated/composed rotations reduce their total count
  modulo 32 or 64. Signed arithmetic right shifts are excluded.
- Empty/reversed intervals preserve the initial state. The full signed-i32
  induction span of 4,294,967,295 iterations is supported without increment
  overflow. Materialized comparisons and final counters remain correct.
- Original canonical SSA and conservative physical allocation remain intact.
  RAX/RCX are scratch, existing PHI locations receive the final values and
  the real exit-edge transfers still run. Immediate and identity selection
  keeps the replacement code compact.
- `emit-cfg-loops` exports native `KLOP297!` plans as nonexecutable audit
  data through atomic no-overwrite publication. It does not accept plans as
  trusted input. See `compiler/machine/WIDE297.md` for the complete contract.

`cfg-native` uses this pass in its bounded integer profile. Ordinary `build`
and `unified-build` retain their existing mature/fallback routes. The new
pass is genuine native SSA-to-Machine work, within the stated profile.

## Measured runtime results

AMD EPYC 9V74 host, GCC 14.2.0, 24 warm interleaved rounds per route with
randomized order. Runtime includes process startup and Linux input syscalls.
The compiler scorecard uses compact freestanding GCC ELF, matching no-unwind
and baseline-ISA constraints, both -O2 and -O3. Full-width final values are
checked for the added recurrence kernels. The original four legacy kernels
expose their low-byte process exit result and have independent semantic tests.

Each verdict requires a paired-round bootstrap 95% ratio interval completely
outside a 5% practical-equivalence band, using 2,000 deterministic resamples.
This describes the measured host and sample; there is no multiple-comparison
or cross-host guarantee. Raw samples, CPU times and P95 are published. Tiny
startup-dominated cases are particularly noisy. R296's older point-estimate
verdict totals are not directly comparable with this stronger classification.

| Kernel | R297 ms | R296 ms | Fastest GCC ms | GCC/R297 ratio | Verdict |
| --- | ---: | ---: | ---: | ---: | --- |
| branch | 0.263 | 0.244 | 0.280 | 1.06 | unresolved |
| loop | 0.744 | 0.783 | 0.631 | 0.85 | loss |
| xorshift | 1.231 | 1.226 | 1.244 | 1.01 | unresolved |
| pressure | 1.030 | 1.023 | 0.966 | 0.94 | unresolved |
| affine_add32 | 0.250 | 0.359 | 0.264 | 1.06 | unresolved |
| affine_add64 | 0.261 | 0.398 | 0.271 | 1.04 | unresolved |
| lcg32 | 0.320 | 0.580 | 0.543 | 1.70 | win vs both GCC configs |
| lcg64 | 0.315 | 0.576 | 0.562 | 1.78 | win vs both GCC configs |
| bitmix32 | 0.632 | 0.617 | 0.582 | 0.92 | unresolved |
| bitmix64 | 0.531 | 0.549 | 0.555 | 1.04 | unresolved |
| idempotent_and32 | 0.196 | 0.270 | 0.194 | 0.99 | unresolved |
| idempotent_or64 | 0.246 | 0.357 | 0.247 | 1.00 | unresolved |
| xor_repeated32 | 0.237 | 0.332 | 0.295 | 1.24 | unresolved |
| rotate32 | 0.183 | 0.311 | 0.248 | 1.35 | win vs both GCC configs |
| rotate64 | 0.253 | 0.412 | 0.320 | 1.26 | win vs both GCC configs |
| unpredictable_cfg | 0.681 | 0.681 | 0.620 | 0.91 | unresolved |

The two LCG loops improve about **1.81–1.83× over R296** and **1.70–1.78×
over the faster GCC configuration** in this sample. Rotate32/64 improve
about **1.63–1.70× over R296** and satisfy the measured GCC win threshold.
Their actual text sizes fall from 175 to 146 bytes and 192 to 162 bytes.
The conditional loop still loses to GCC, and neither nonlinear mixing nor
arbitrary body CFGs are summarized. Code density also remains a separate
problem: Kru's .text exceeds GCC's in many cases despite smaller whole ELFs.
GCC .text totals exclude any separate read-only constants; ELF totals include
headers/layout. Both metrics are retained in the scorecard.

## Compilation, memory and space

For the 16 scorecard fixtures, R297 full-command compilation medians are
**0.773–0.953 ms**, versus **21.376–28.199 ms** for the measured GCC commands.
This compares supported inputs, not feature-equivalent complete toolchains.
Cold-cache compilation and other CPU generations remain unmeasured.

A separate 40-round four-fixture benchmark retains stack-only, R296 and
mature native routes. Those four fixtures are not eligible for the new pass;
their generated code is unchanged from R296. Its legacy GCC layout is not
used to establish the primary competitor verdicts above.

Instrumented backend snapshots show **516–548 KiB resident high-water RAM**
and **49,260 KiB virtual address space**, excluding the CLI. The test-only
publication stop can affect layout slightly. The same fixture set reserved
47,876 KiB virtual space in R296; the new bounded symbolic-analysis tables
add approximately 1,384 KiB of virtual reservation. Most pages remain untouched.
This is an explicit footprint trade-off, not a claim of RAM improvement.
GCC's largest-process peaks in the scorecard were 14,080–15,744 KiB; that is
not simultaneous compiler-tree RAM, so complete comparable memory accounting
remains open.

The native backend is **160,464 bytes**, CLI **46,176 bytes**, and selected
seven-executable set **271,680 bytes**. The complete kit additionally includes
sources, libraries, tests and retained historical native generations. The
final archive size and integrity counts are in the clean-extraction audit.

## Executed verification

- **356 new semantic fixtures**, including four huge-trip cases;
  344 accepted plans, 13 explicit rejection fixtures, and
  4,258 loop-specific assertions.
- **356 canonical graphs**, with 95,882 SSA verification/interpreter assertions.
- **704 physical allocation reports**, with 522,787 checks, actual
  spills and up to 14 simultaneously live values. These are repeated
  invariant checks, not that many distinct language features.
- 702 bounded stack-reference executions, 702 frozen R294
  executions and 701 frozen R296 executions; mature native differential
  execution for source fixtures. Huge-trip results use an independent
  modular matrix oracle and execute both new register and stack paths.
- New audit output: 24 simultaneous publishers produce exactly one complete
  winner; existing targets survive, umask is respected and incompatible
  backend flags are rejected.
- Inherited R296 selection, R295 pressure/mutation, R294 publication,
  R293 545-assertion integration and 610-assertion mature parity suites,
  R292/R291/R290/R289/R288 cross-feature suites and 35 historical suites.
- The full suite passed, including all 35 historical compiler suites.
  The external final clean-extraction audit records archive integrity,
  rerun regressions and all seven byte-identical native rebuild hashes.

## How to reproduce

```sh
sh tools/development/rebuild_r297.sh
./kru cfg-native input.kru output.elf
./kru emit-cfg-loops input.kru output.klop
./kru cfg-native input.kru stack-reference.elf --stack-only
sh tools/development/run_r297_checks.sh --full
python3 benchmarks/r297/scorecard.py
python3 benchmarks/r297/compare.py
```

Rebuild creates a complete pinned generation and atomically selects it. Root
outputs use distinct names because compiler publication never overwrites.
Archive extraction must preserve executable modes and Unix symbolic links.
The source patch targets the exact published R296 baseline; generated native
images and integrity inventories are regenerated separately. No unpublished
intermediate R297 generation is shipped.

## Remaining engineering gates

The scalar profile still accepts one zero-argument function, four integer
width/signedness types, at most 1,024 records, 256 source vregs and 256 blocks.
General source-to-SSA lowering across multiple functions and arbitrary CFGs,
call-aware allocation/spilling, ownership and aggregate/FFI ABI parity,
floating-point and debug parity, CPU-adaptive optimization, broad QEMU
compatibility and native self-hosting remain incomplete. The mature backend
must remain until the full replacement satisfies the retirement gate.

The next performance work must attack actual remaining losses: conditional
loop simplification, nonlinear recurrence/code selection and smaller machine
code, with Clang measurements once an executable driver is available. Broad
libraries, architectures, correctness, diagnostics, startup, cold rebuilds,
RAM and output size remain independent acceptance categories. No finite
scorecard proves strict superiority for every possible program or metric.
