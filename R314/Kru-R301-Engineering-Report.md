# Kru R301 — Native physical loop layout

R301 changes the first-party assembly CFG emitter's physical block order and
conditional-edge selection. The conditional-counter benchmark runs **1.2352x
faster than frozen R300** in the same cohort, with a paired 95% interval of
**1.1393–1.3601x**. Its gap to the fastest measured GCC/Clang configuration is
now unresolved within uncertainty. The full 20-case scorecard has **5 clear
wins, 3 losses and 12 unresolved cases**. Full v1, self-hosting, legacy
retirement and universal competitor superiority remain **BLOCKED**.

The exact baseline is the published R300 ZIP, SHA-256
`96afbb892f7831b571166b1c5b3253eed80c0eb1c7edbfaa1d71b830e2fb361a`.
The source patch applies to that archive and rebuilds all seven final native
executables byte-identically. The complete native compiler, assembly sources,
historical libraries, independent tests and raw measurements are included.
Clang/LLVM and QEMU remain external development references, absent from the
production compilation path and compiler kit.

## Implementation and bounds

After allocation and loop-summary selection, `wide301_layout.S` builds a bounded
entry-preserving permutation of basic-block IDs. A selected interval has a
header whose nonzero successor is header+1, a later zero/exit successor, and
an unconditional latch immediately before that exit pointing back to the
header. Entry block zero and summarized headers are excluded. Selected disjoint
intervals become `body ... latch, header`. Other blocks keep their source order.

The preheader still branches to the header first. A body can then fall through
to its condition, allowing one conditional backedge rather than a forward exit
branch plus an unconditional back jump per iteration. No operation is moved
across a semantic edge, speculated or removed. Header effects and traps still
occur before a zero-trip exit. Multiple-entry graphs remain valid because
actual control-flow edges and PHI transfers are preserved; the heuristic does
not require a semantic proof that every selected interval is a natural loop.

Conditional emission can invert the branch when the zero edge is physically
next and the nonzero edge needs no physical copies. It branches directly to
that nonzero target, then executes zero-edge copies before fallthrough. Signed
and unsigned fused flags, Boolean inversion and materialized TEST/JNE paths
retain their meanings. Other cases use the established edge-copy blocks.
Global fixups use actual block offsets; local copy-block branches and matrix
RIP-relative tables retain their existing handling.

A conservative profitability policy restricts extra body predicates to ordinary
definitions outside the selected source interval or the header guard's
dependency closure. New PHI/effect dependencies decline rotation. An explicit
checked worklist, ordinary-node seen bits and PHI leaves bound this walk.
This is a heuristic about data dependencies, not a universal speed guarantee
or an invariance proof for arbitrary irreducible graphs. The accumulator-based
conditional benchmark retains byte-identical R300 code. Fixed alignment padding
was not adopted; no new ISA feature is required.

Canonical SSA, allocation, PHI scheduling and loop-plan decisions are unchanged.
KSSA294, KREG295 version 3 and KLOP297 retain their formats and contents. The
existing live-set interference proof remains applicable: physical placement
does not change which values coexist along a semantic CFG path.

The changed route still accepts one zero-argument i32/u32/i64/u64 function,
up to 1,024 ordinary records and 256 source variables/blocks. This does not
complete arbitrary functions/CFG lowering, call-aware allocation, ownership or
aggregate ABI parity, FP/debug parity or native self-hosting. The mature compiler,
ordinary build and explicit unified fallback provenance remain required.

## Correctness and release verification

| Group | Result |
| --- | --- |
| New layout corpus | 233 programs; 2,796 executions; 43,332 exact observed bytes |
| Actual placement checks | 233 entry-preserving permutations; 109 rotated headers; 233 instrumented/production ELF equality controls |
| Frozen audit parity | 699 SSA, allocation and loop-audit packets byte-identical to R300 |
| Effects and traps | 40 header-I/O programs; 40 header-trap programs, including zero trips |
| CFG variety | 100 backward-exit programs; 12 multiple-entry cycles; four nested source compositions |
| Policy controls | 20 guard-derived rotation controls; 40 accumulator-dependent decline controls |
| Capacity | A 1,024-record deep guard dependency chain; 1,025 records rejected in every output mode |
| New emulation | 480 direct-backend byte-parity checks; 1,920 exact-state executions; five CPU models |
| Retained R300 | 432 operand-overlap programs / 5,184 executions; 120 additional emulated compiler checks / 480 executions |
| Retained R299/R298 | Bit transformations, matrix corruption/huge-trip checks, 1,080 adversarial loop programs and independent proof checks |
| Mature compiler | 610 byte-parity assertions; R293 545 integration/safety assertions; ABI/ownership/FP/debug and R292 cross-feature gates |
| Historical suites | 35/35 passed |

The new tests combine independent Python word/control-flow oracles, the canonical
SSA interpreter, frozen R300 executables and native stack-only output. Every
result/counter bit, ordered effect bytes, trap status and complete executable
outcome are checked. They exercise both widths/signedness, zero/one/many trips,
different comparison forms, PHI/copy edges, nested loops and runtime EOF.
Compiler stdout remains empty in production; the test-only report is checked
separately. Invalid oversized profile input produces neither a report nor ELF.

A development-only `C301_TEST_LAYOUT_REPORT` hook exposes the actual permutation
without entering the production binary. Its generated ELF must match production
byte-for-byte. The hook is not a public audit format or executable input route.
Failures are retained under `evidence/r301/failures`. Millions of repeated
allocation assertions are not millions of distinct input programs. Finite tests
and proposal verifiers do not prove arbitrary ELF or the whole compiler.

The emulation suite invokes the backend directly under QEMU 10.0.13, avoiding
a guest CLI spawning an unemulated child. Both guest compilation bytes and the
resulting executables are checked under a restricted qemu64 baseline, Conroe,
Nehalem, Haswell-noTSX and Opteron_G3 with unsupported misalignsse masked.
It covers the changed scalar path, effects/traps and retained operand/matrix
kernels. It is not physical CPU performance, other architectures or complete
language compatibility.

The working-tree full gate passed. Final packaging additionally performs a
clean extraction, integrity audit, seven-image byte-identical rebuild and full
gate. Exact archive hashes, final results and complete logs are in the external
final audit. Source-patch application/rebuild is a separate clean-baseline check.

## Fresh competitor measurements

The host is an AMD EPYC 9V74 on Linux. References are GCC 14.2.0 and Clang 19.1.7,
each at -O2 generic x86-64, -O3 generic x86-64, and -O3 -march=native. R300 is an
additional same-run baseline. These are the measured compiler releases; newer
or other versions are unmeasured.

Each of the 20 full-state fixtures has two warmups and 24 randomized interleaved
rounds per route. References are freestanding compact static ELF with no libc,
interpreter or unwind metadata. Complete expected word state is validated before
returning 19. The signed-shift C reference uses idiomatic signed right shift on
the tested x86-64 target. Raw wall times, child CPU, P95, sizes, source/image
hashes, flags and scoped RSS are retained in `R301-Competitor-Scorecard.json`.

A clear runtime win requires the lower 95% paired-round bootstrap bound above
1.05 against the fastest of all six competitor configurations. A loss requires
the upper bound below 1/1.05; other outcomes remain unresolved. The procedure
uses 2,000 deterministic resamples, with no multiple-comparison or cross-host
guarantee. R300 comparisons use the same procedure with that single baseline.
Process launch and scheduling noise are included.

| Program | Fastest reference / R301 runtime | Verdict |
| --- | ---: | --- |
| branch | 1.03x | Unresolved |
| loop | 0.96x | Unresolved |
| xorshift | 3.66x | Win |
| pressure | 0.96x | Unresolved |
| affine_add32 | 0.98x | Unresolved |
| affine_add64 | 0.97x | Unresolved |
| lcg32 | 1.02x | Unresolved |
| lcg64 | 0.83x | Unresolved |
| bitmix32 | 0.89x | Loss |
| bitmix64 | 0.91x | Unresolved |
| idempotent_and32 | 0.83x | Loss |
| idempotent_or64 | 0.87x | Unresolved |
| xor_repeated32 | 0.96x | Unresolved |
| rotate32 | 0.92x | Unresolved |
| rotate64 | 1.05x | Unresolved |
| unpredictable_cfg | 0.87x | Loss |
| xorshift64 | 3.99x | Win |
| xorshift_bias32 | 3.92x | Win |
| sarxor64 | 2.01x | Win |
| masked_mix32 | 2.78x | Win |

The conditional-counter case changed from 0.80077 ms median under R300 to
0.64831 ms under R301. Its fastest-competitor/R301 median ratio is 0.9583,
so this is near parity within the declared uncertainty, not a compiler-wide win.
The four changed benchmark images have unchanged file sizes. The other 16,
including the accumulator-dependent conditional, are byte-identical to R300.

The measured losses are `bitmix32`, `idempotent_and32` and `unpredictable_cfg`.
The latter two have unchanged R300/R301 code. The five clear competitor wins
also use unchanged R300 images; they remain useful existing optimizations,
not five new runtime improvements caused by layout. Changes in classification
between cohorts are not automatically code-generation changes.

The pressure and bitmix64 medians were respectively 1.04861/1.10341 ms and
0.60442/0.66131 ms for R300/R301. Their paired intervals still include parity;
the slower medians are retained and do not support a universal profitability
claim. All 20 sizes and outcomes are published, including losses and unresolved
cases. LTO/PGO, all flags, cold caches, full library competition including
GMP/Goose and physical cross-generation performance remain unmeasured.

## Time, space and memory

The selected CLI remains 46,176 bytes and backend 164,560 bytes on disk.
Backend text grows by 940 bytes within existing alignment. BSS grows by
17,720 bytes to 49,225,024 bytes for bounded order/closure/worklist storage.
No heap allocation, matrix expansion or runtime dependency is added. Each
of the five PHI/Machine tools remains 13,008 bytes.

Warm median compilation spans about 0.799–0.969 ms across these small fixtures;
this is not a cold-start or full-language throughput guarantee. An instrumented
backend paused before publication used 528–592 KiB resident high-water memory
on four fixtures, with 49,944 KiB peak virtual size. It excludes the CLI and is
neither worst-case nor simultaneous total-process-tree accounting. Reference
RSS is largest-process wait4 memory, not a comparable total-tree victory.
The raw scopes and values are retained in `R301-Native-Memory.json`.

```sh
sh tools/development/rebuild_r301.sh
./kru cfg-native input.kru output.elf
./kru emit-cfg-ssa input.kru output.kssa
./kru emit-cfg-alloc input.kru output.kreg
./kru emit-cfg-loops input.kru output.klop
python3 tools/verification/verify_loop_summaries298.py output.kssa output.kreg output.klop
KRU_QEMU_X86_64=/path/to/qemu-x86_64 sh tools/development/run_r301_checks.sh --full
KRU_BENCH_CLANG=/path/to/clang python3 benchmarks/r301/scorecard.py
python3 benchmarks/r301/memory.py
```

Use fresh output paths and preserve Unix modes/symlinks when extracting. Full
checks require Python, GNU assembly/link tools and external QEMU; quick mode
explicitly omits emulation. An isolated Clang installation can supply
`KRU_BENCH_CLANG_LD`. External reference packages were restored from the same
pinned Debian snapshot and their driver/package hashes verified. No reference
compiler libraries are bundled with or invoked by production compilation.
Integrity manifests are unsigned consistency evidence; pin the separate archive
checksum for transfer verification.

The remaining broad requirements include arbitrary function/CFG lowering,
general allocation/ABI/ownership parity, FP/debug parity, adaptive optimization,
broader compatibility and native self-hosting. The mature backend cannot be
retired before those replacement gates actually pass.
