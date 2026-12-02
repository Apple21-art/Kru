# Kru R300 — Native operand reuse

R300 changes the actual first-party assembly allocator and emitter. Dying inputs
can now share a register or spill home with an instruction's result after their
read phase. Five generated benchmark programs became smaller. The fresh GCC /
Clang runtime scorecard has **4 clear wins, 3 losses and 13 unresolved cases**;
it does not establish a broad runtime improvement over R299.

The baseline is the exact published R299 archive, SHA-256
`e83be2795c000e239d421a5a182e03763042c21c46a5a135e2485a0f62aa8ddd`.
The patch applies to that archive and independently rebuilds all seven final
native images byte-identically. Full-language v1, universal competitor
superiority, self-hosting and legacy retirement remain **BLOCKED**.

## What changed

The scalar allocator formerly touched both operands and destination at
`2*record+2`. R300 reads operands at `2*record+1`, then writes an ordinary
result at `2*record+2`. Block-entry PHIs and live-out boundary positions retain
their existing convention. Conservative CFG liveness/interval hulls, real
predecessor PHI uses, eight persistent GPRs and farthest-end spilling remain.
Expired inputs can release a register or spill home before the result's write.
The allocator prefers an available dying LHS register for suitable ALU records;
it never steals a live LHS register to obtain this preference.

Two-address x86-64 encoding needs explicit handling when the chosen target is a
distinct RHS. Commutative add/multiply/AND/XOR/OR swap logical operands and use
that target directly. Subtraction and shifts preserve the original RHS in RCX
before loading the LHS. Variable shifts use that preserved count and retain
the range check/trap. Same-root operands need no preservation. Comparisons
clear the saved-RHS state, consume inputs, then store their result. Stack
destinations are written only after reads. RCX is outside the persistent bank.

This removes redundant copies without changing canonical SSA, loop selection,
integer semantics, the mature compiler, unified-route provenance or atomic
no-overwrite publication. It does not add arbitrary call-aware allocation,
ownership/aggregate ABI support, XMM allocation, FP/debug parity or broader
source lowering. The changed profile remains one zero-argument integer function,
i32/u32/i64/u64, at most 1,024 ordinary records and 256 variables/blocks.

## Audit format and verification

KREG295 output is now **version 3**, with the same 44-byte header and 20-byte
rows, but phased read/write endpoints. Older readers must reject v3. The
bundled independent verifier reconstructs v1/v2 simultaneous lifetimes and v3
phased lifetimes from canonical SSA and live sets. It checks entry, before,
after and exit interference, exact endpoint hulls, register conflicts and spill
home conflicts. Frozen v1/v2 allocation reports remain accepted. KSSA294 and
KLOP297 formats are unchanged.

Inherited scalar tests that demanded identical ELF bytes now require canonical
SSA parity while retaining independent full-state execution against frozen
compilers. R300 intentionally changes physical allocation, including loops
declined by the summary optimizer. Potentially nonterminating overflow loops
remain unexecuted; independent rejection checks and canonical-SSA parity remain.
The mature compiler's 610-assertion byte-parity gate is unchanged.

The verifier checks allocation proposals; it is not a formal proof of arbitrary
ELF or the whole compiler. Execution, independent mathematical oracles and
native reference comparisons are separate requirements.

## Correctness evidence

| Group | Coverage |
| --- | --- |
| New overlap corpus | 432 varied programs; 5,184 executions; 66,240 exact output bytes |
| Dangerous overlaps | LHS reuse, distinct RHS reuse, subtraction/shift preservation, same-root inputs and immediate following variable comparisons |
| Types and values | Both widths/signedness; all ALU/shift classes; random, high-bit, zero/all-one values; valid and invalid variable counts |
| Observable behavior | Full result words, full-value checks of surviving inputs, EOF, ordered output, trap status and both GPR/stack-only execution |
| Negative controls | 684 invalid-shift executions, 19 rejected version downgrades, 19 rejected forged conflicts |
| Format compatibility | 19 frozen v1 and 19 frozen v2 allocation reports independently verified |
| New emulation checks | 120 compiler byte-parity checks and 480 exact-state executions on five CPU models |
| Retained R299 checks | 578 bit-transformation programs / 6,936 executions; matrix packet corruption and huge-trip tests; 40 additional emulated compiler checks / 160 executions |
| Retained R298 checks | 1,080 adversarial programs / 17,040 executions; malformed inputs, capacity, overflow, effects and publication controls |
| Other gates | Arithmetic/selection, PHI/cyclic CFG, allocation, ABI/ownership/FP/debug, R292 cross-feature and all 35 historical suites |

The overlap corpus uses independent Python integer operations and a canonical
SSA interpreter, then runs both the new compiler and frozen R299, plus the new
stack-only output. It explicitly counts actual overlap witnesses rather than
assuming that a source expression forces a particular physical assignment.
Repeated witness/invariant counts are not distinct program counts. Millions of
interval assertions in raw results do not mean millions of input programs.
Finite tests are evidence, not proof that every possible input works.

The original EOF observation in one new test fixture used PUTC(-1), which
correctly traps. The generator now masks live-input bytes to 255 before PUTC.
The resolved fixture and explanation remain under
`evidence/r300/resolved-fixtures`; EOF stays in the final corpus. This was a
test-oracle correction, not a compiler defect. New failing generated inputs
are retained under `evidence/r300/failures` for investigation.

Emulation invokes the native backend directly under QEMU 10.0.13, avoiding a
guest CLI spawning an unemulated compiler. Models are a restricted qemu64
baseline, Conroe, Nehalem, Haswell-noTSX and Opteron_G3 with unsupported
misalignsse masked. The changed allocator/emitter and retained matrix kernels
need no new CPU feature. This is scalar emulated correctness, not physical
cross-generation performance or full-language compatibility.

The complete gate is run in the working tree and again after clean extraction
and a byte-identical rebuild. Exact final archive hashes, counts, full logs
and the independent source-patch audit are distributed with this release.

## Competitor scorecard

The same 20 full-state fixtures run against GCC 14.2.0 and Clang 19.1.7 at
`-O2` generic x86-64, `-O3` generic x86-64, and `-O3 -march=native` for each.
R299 is a separate same-run baseline. The host is an AMD EPYC 9V74 on Linux.
These are the measured releases; other compiler versions are unmeasured.

Each route has two warmups and 24 randomized interleaved rounds. Reference
programs are freestanding static compact ELF, with no libc, interpreter or
unwind metadata. All programs check their entire expected word state before
returning 19. The signed-shift reference uses idiomatic signed C right shift
on the tested x86-64 target. Raw samples, P95, child CPU time, sizes, source and
executable hashes, flags and compiler versions are in the scorecard JSON.

A clear win requires the lower 95% paired-round bootstrap bound above 1.05
against the fastest of all six competing configurations. A loss requires the
upper bound below 1/1.05; other outcomes remain unresolved. There are 2,000
deterministic resamples, with no multiple-comparison or cross-host guarantee.
Launch overhead and scheduling noise are included in these small-program
measurements. Runtime and code size are assessed separately.

| Program | Fastest reference / R300 runtime | Verdict |
| --- | ---: | --- |
| branch | 0.93x | Unresolved |
| loop | 0.78x | Loss |
| xorshift | 3.71x | Win |
| pressure | 0.97x | Unresolved |
| affine_add32 | 0.86x | Unresolved |
| affine_add64 | 1.03x | Unresolved |
| lcg32 | 0.97x | Unresolved |
| lcg64 | 1.10x | Unresolved |
| bitmix32 | 0.86x | Loss |
| bitmix64 | 0.94x | Unresolved |
| idempotent_and32 | 0.99x | Unresolved |
| idempotent_or64 | 0.94x | Unresolved |
| xor_repeated32 | 1.01x | Unresolved |
| rotate32 | 1.07x | Unresolved |
| rotate64 | 1.12x | Unresolved |
| unpredictable_cfg | 0.88x | Loss |
| xorshift64 | 3.59x | Win |
| xorshift_bias32 | 3.28x | Win |
| sarxor64 | 1.65x | Unresolved |
| masked_mix32 | 2.59x | Win |

All five changed benchmark ELFs shrank; the other 15 are byte-identical to
R299. The three clear losses remain `loop`, `bitmix32` and `unpredictable_cfg`.
`sarxor64` is unresolved in this cohort despite a favorable median ratio: its
lower interval bound is 1.0273, below the declared 1.05 win threshold. Its ELF
is byte-identical to R299. Counting this as a win would violate the stated rule.
The scorecard therefore does not establish a broad runtime gain for R300.

| Changed ELF | R299 bytes | R300 bytes |
| --- | ---: | ---: |
| loop | 421 | 414 |
| pressure | 980 | 931 |
| bitmix32 | 431 | 418 |
| bitmix64 | 459 | 446 |
| unpredictable_cfg | 474 | 459 |

Smaller code and fewer copies are useful compiler improvements; these data
do not establish that every changed program became faster. Unchanged-image
timing differences likewise do not demonstrate code-generation changes.
LTO/PGO, all possible flags, cold caches, other physical CPUs, complete libraries
including GMP/Goose and all-program/all-metric superiority remain unmeasured.
Clang/LLVM and QEMU are external development references, not bundled backends
or dependencies of production compilation.

## Compiler resources and reproducibility

The production CLI is 46,176 bytes and backend 164,560 bytes, the same disk
sizes as R299. Backend text grows by 379 bytes within existing image alignment.
BSS remains 49,207,304 bytes; the new four-byte flag fits existing alignment.
The five PHI/Machine tools remain 13,008 bytes each. No matrix arenas or heap
allocation are added by R300.

Across the 20 fixtures, warm R300 median compilation wall time spans roughly
0.832–0.998 ms. These are complete commands on this host, not full-language or
cold-start guarantees. An instrumented backend paused before publication used
528–584 KiB resident high-water memory on four fixtures, with 49,928 KiB peak
virtual size. This excludes the CLI and is not worst-case or simultaneous
process-tree accounting. Reference RSS is largest-process wait4 memory and
is not presented as a comparable total-tree memory victory.

```sh
sh tools/development/rebuild_r300.sh
./kru cfg-native input.kru output.elf
./kru emit-cfg-ssa input.kru output.kssa
./kru emit-cfg-alloc input.kru output.kreg
./kru emit-cfg-loops input.kru output.klop
python3 tools/verification/verify_loop_summaries298.py output.kssa output.kreg output.klop
KRU_QEMU_X86_64=/path/to/qemu-x86_64 sh tools/development/run_r300_checks.sh --full
KRU_BENCH_CLANG=/path/to/clang python3 benchmarks/r300/scorecard.py
python3 benchmarks/r300/memory.py
```

Use new output names and preserve Unix modes/symlinks on extraction. Full
checks require Python, GNU assembly/link tools and external QEMU. Quick mode
explicitly omits emulation. An isolated Clang reference can supply
`KRU_BENCH_CLANG_LD`. Production commands invoke none of its libraries.
Integrity manifests are unsigned consistency evidence; pin the separately
distributed archive checksum for transfer verification.

The remaining broad work includes arbitrary function/CFG lowering, general
call-aware allocation, ownership/ABI parity, FP/debug parity, adaptive
optimization, broader compatibility and native self-hosting. The mature
compiler remains required until those replacement gates actually pass.
