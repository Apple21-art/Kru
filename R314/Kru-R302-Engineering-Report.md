# Kru R302 — Native Constant Multiplication

R302 adds constant multiplication selection to the actual first-party assembly
compiler's bounded scalar SSA route. The mature full-language compiler remains
necessary. Full v1, native self-hosting, legacy retirement and universal
competitor superiority are blocked.

## Implementation and measured policy

The native selector preserves the exact modular product for i32/u32/i64/u64.
It selects zero, identity, negation, powers of two, LEA for 3/5/9, wide adjacent
powers and negative powers with magnitude at least 256. Other coefficients
keep the existing IMUL path. Register allocation, canonical SSA, loop proofs,
public audit transports and atomic no-overwrite output publication retain
existing behavior. It does not eliminate an operand's earlier effects/traps.

The selector supports all eight persistent registers and RAX spills. RBP/R13
LEA bases receive the required zero displacement. RCX remains scratch. All
selected instructions work at the existing baseline ISA; this change adds no
CPU detection or multiversioning. The development-only decision report is
absent from production and its generated ELF must equal production.

Small adjacent-power coefficients, including 31 and 33, keep IMUL. An
exploratory expansion grew the broad bitmix32 image by four bytes without a
clear measured speedup. Those superseded datasets and an isolated restoration
patch are retained under evidence/r302/preliminary. They are not release
performance evidence. The final wide policy replaces costly constant
materialization; it is not a universal instruction-latency or byte-size claim.
LEA with an RBP/R13 base can itself cost an extra byte.

## Correctness coverage

The new exact-word corpus runs 1,334 programs in 16,008 executions against
independent Python products, a canonical SSA interpreter, frozen R301 and the
new GPR/stack outputs. It checks complete product bytes, live input survival,
comparison results, EOF and effect ordering. It covers every power/adjacent
boundary, signedness, both constant positions, modular negatives, deterministic
random coefficients/seeds, all persistent GPRs and RAX, pressure and spills.

For every program, SSA, allocation and loop packets match frozen R301 exactly
(4,002 packet comparisons). A private decision profile must produce the same
ELF as production (1,334 controls). GNU assembler independently supplies exact
instruction-byte references for 1,437 primary/stack controls, including
RBP/R13 displacement forms and all valid power shifts. All nine selection or
retained-IMUL kinds have explicit coverage assertions.

Source controls require GETC consumption and invalid-shift traps to survive
multiplication by zero. Capacity controls execute 1,024-record multiply chains
and reject 1,025 records without an artifact. Existing malformed transport,
CFG, PHI, allocation, loop, ABI, ownership, floating-point, debugger, mature
compiler, atomic-publication and concurrent-publisher gates remain mandatory.
The coverage matrix distinguishes the changed scalar scope from full-language
features supplied by the mature compiler. Finite tests are not a formal proof
of the whole compiler.

## Emulated compatibility and release validation

The new five-model QEMU matrix passed 640 direct guest-backend/native image
comparisons and 2,560 exact-state executions. Models are restricted qemu64,
Conroe, Nehalem, Haswell-noTSX and Opteron_G3 with misalignsse disabled. Each
model covers all nine kinds, all four integer types and GPR/stack allocation.
This is simulated integer compatibility, not physical cross-generation
performance or whole-language compatibility. Inherited layout, allocation and
matrix QEMU suites also pass.

The full chained regression gate passed all 35 historical suites, the 610
stable byte-parity assertions, the 545 native integration/safety assertions,
R292 cross-feature checks and every R294–R302 scoped gate. The final patch was
dry-run, applied to the exact published R301 archive, then independently
rebuilt: all seven native executables and the selected generation match.
The kit contains reproducible rebuild, full checks, source patch/audit, raw
measurements, per-feature coverage contracts and integrity manifests. Final
clean-extraction results are in the separately published final audit.

## Final measured results

Host: AMD EPYC 9V74; GCC 14.2.0 and Clang 19.1.7, each at O2 generic, O3 generic and O3 host ISA. The broad cohort uses 24 rounds and the coefficient cohort 16, both randomized/interleaved after two warmups. All emitted executables check a complete expected state and must return 19 with empty stdout. Figures are full-command warm wall times, including process startup. Raw child CPU, P95, compile times, image hashes/sizes and largest-process reference compiler RSS are also retained. These small scalar programs do not establish whole-language or whole-library dominance.

| Cohort | Clear wins | Clear losses | Unresolved |
| --- | ---: | ---: | ---: |
| 20 broad cases vs all six competitor configs | 5 | 1 | 14 |
| 22 coefficient cases vs all six competitor configs | 0 | 10 | 12 |
| 22 coefficient cases vs frozen R301 | 11 | 0 | 11 |

A clear win requires the lower bound of the paired-round 95% bootstrap interval to exceed 1.05 against the fastest measured reference configuration; a loss uses the inverse threshold. Intervals use 2,000 deterministic resamples. They are neither corrected for multiple comparisons nor a guarantee across hosts. Unresolved does not mean equal.

All 20 broad Kru images are byte-identical to R301. Their scorecard is a control, and shifts in measured classifications cannot be attributed to R302 code generation. The changed coefficient cohort has 11 clear improvements over R301 and no clear regressions, yet it has no clear win over the measured GCC/Clang configurations. Zero/one and some retained-IMUL recurrences expose work still needed in whole-loop simplification and lowering.

| Coefficient fixture | R301/R302 wall ratio | Paired 95% interval vs R301 | ELF byte delta | Result vs R301 |
| --- | ---: | --- | ---: | --- |
| zero32 | 1.9758× | [1.7937, 2.1991] | -1 | clear improvement |
| one32 | 1.4360× | [1.3227, 1.4973] | -1 | clear improvement |
| negone32 | 1.4058× | [1.2701, 1.6024] | -1 | clear improvement |
| power32 | 1.3823× | [1.1903, 1.6778] | -1 | clear improvement |
| lea32 | 1.3407× | [1.1941, 1.4177] | +0 | clear improvement |
| plus32 | 0.9490× | [0.8956, 1.1201] | +0 | unresolved |
| minus32 | 0.9822× | [0.9073, 1.0762] | +0 | unresolved |
| negpower32 | 1.0686× | [1.0138, 1.1801] | -1 | unresolved |
| declined32 | 1.0366× | [0.9010, 1.1507] | +0 | unresolved |
| zero64 | 1.3941× | [1.2105, 1.6445] | -2 | clear improvement |
| one64 | 1.5188× | [1.3105, 1.7126] | -4 | clear improvement |
| negone64 | 1.2206× | [1.1524, 1.3619] | -1 | clear improvement |
| power64 | 1.2847× | [1.1179, 1.4249] | -1 | clear improvement |
| lea64 | 1.2640× | [1.0872, 1.4647] | +0 | clear improvement |
| plus64 | 1.0161× | [0.8931, 1.1083] | +0 | unresolved |
| minus64 | 1.0157× | [0.9509, 1.0565] | +0 | unresolved |
| negpower64 | 1.1311× | [1.0392, 1.2190] | +0 | unresolved |
| declined64 | 1.0173× | [0.9212, 1.1770] | +0 | unresolved |
| power_wide64 | 1.3835× | [1.2442, 1.4745] | -10 | clear improvement |
| plus_wide64 | 1.1049× | [0.9918, 1.1907] | -4 | unresolved |
| minus_wide64 | 1.1049× | [0.9650, 1.1633] | -4 | unresolved |
| declined_wide64 | 1.0932× | [0.9742, 1.2281] | +0 | unresolved |

A ratio above one favors R302. The seven unchanged coefficient images are controls, including 31, 33 and generic IMUL coefficients; their timing differences are variation. Wide power multiplication reduces its fixture by ten bytes; wide adjacent coefficients by four each. Complete per-competitor losses and sizes remain in both JSON scorecards.

## Time, image size and memory

Broad native compile medians range 0.77693–0.93763 ms; runtime medians range 0.22870–1.03182 ms. These are warm complete commands on this host, not a cold-build latency guarantee.

Coefficient native compile medians range 0.77893–0.90771 ms; runtime medians range 0.31388–0.67072 ms. These are warm complete commands on this host, not a cold-build latency guarantee.

The selected backend is 168,656 bytes on disk (+4,096 from R301), with 160,232 bytes of text (+1,030), 208 bytes of data and 49,225,072 bytes of BSS (+48). The CLI is 46,176 bytes; each of the five PHI/Machine helpers is 13,008 bytes. The BSS is a virtual reservation and is not equivalent to resident RAM.

Across the eight instrumented backend-only fixtures, resident high-water memory is 532–600 KiB, and virtual size is 49,948 KiB. The stop occurs after full code generation and before atomic publication. It excludes the CLI, is not simultaneous total process-tree memory and is not a worst-case bound. Instrumentation may alter image layout.

Compiler SHA-256: `ae1c319c2f2f38c5c642846fc6b14f4213c54f8a79b98bfc701503ac717f23df`. The same native SHA is recorded in both final scorecards and the source-patch audit. Clang/LLVM/GCC/QEMU are external verification references and are not bundled with or invoked by production Kru.

## Remaining engineering work

The scalar SSA route still has a zero-argument single-function integer scope,
1,024 ordinary records, and 256 variables/blocks. Arbitrary functions and CFGs,
call-aware allocation/spilling, ownership and aggregate ABI parity, full FP and
debug parity, portable CPU-adaptive optimization, broad physical CPU testing,
full-language compatibility and native self-hosting remain open. Whole-loop
simplification and general nonlinear recurrence optimization remain important
runtime gaps. Library competition with GMP and Goose has not been measured.
The mature backend must remain until replacement parity is demonstrated.
