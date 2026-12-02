# Kru R299 — Native bit transformations, measured against GCC and Clang

R299 adds an actual assembly-native optimization: supported counted loops can
become a powered GF(2)-affine word transformation. The final 20-program scorecard
contains **5 clear runtime wins against all six measured GCC/Clang configurations,
3 losses and 12 unresolved results**. This is progress toward the competitor
target. Full-language v1, universal superiority and legacy retirement remain
**BLOCKED**.

The baseline is the published R298 archive, SHA-256
`d2f8527d4e73a37f43017fe6f3adcca8cf47701d69bc6193f6042e2a676d89b4`.
The kit includes first-party compiler assembly, complete native executables,
historical libraries, tools, tests, raw benchmark samples and integrity manifests.
Clang/LLVM and QEMU are external development references, absent from the kit and
from Kru's production compilation paths.

## Native implementation

`compiler/machine/wide299_gf2.S` represents a word recurrence as `A*x XOR c`,
with binary matrix columns. Repeated squaring computes the transformation for
the exact verified trip count. This handles xorshift compositions, affine XOR
constants, literal masks, valid logical/arithmetic shifts and provably disjoint
OR recombinations. Arithmetic shifts replicate the actual 32-bit or 64-bit sign
bit. OR support includes both variable columns and affine bias bits.

Existing integer-affine, per-bit Boolean and rotation selectors retain priority.
The new fallback shares R298's counted-loop proof: constant signed-i32 entry,
bound and positive stride; safe final increment; one accumulator; a verified
header/body shape; no escaping body values, effects or unproved traps. All four
integer accumulator types are supported. The scalar source profile still admits
one zero-argument i32/u32/i64/u64 function, at most 1,024 ordinary records,
256 source variables and 256 blocks. Calls, ownership, aggregate ABI, FP and
arbitrary CFG lowering are not added to this profile.

The powered map reduces to existing constant/identity, diagonal-mask or rotation
forms when possible. A remaining general matrix requires at least 128 trips and
`trip_count * (body_operations + 3) >= 16 * word_width + 64`. This is a tested
profitability heuristic, not a guarantee for every CPU, input or code-size goal.
All 76 declined loops in the new corpus retained their R298 ELF bytes.

General matrices use a fixed-width baseline x86-64 kernel with inline read-only
columns, RIP-relative addressing and no BMI/POPCNT/AVX requirement. It visits
each input bit and column in order with masks. This kernel structure is not a
claim of cryptographic constant-time behavior for an entire executable. It
preserves persistent allocated registers and the R12 frame base, writes the
final accumulator/counter/predicate, and executes real exit-edge PHI transfers.
The stack-only path uses the same transformation and existing homes.

Nonlinear variable AND/OR, overlapping nonconstant OR support, unsupported
arithmetic, dynamic or invalid shifts, outside dependencies and effects refuse
the optimization. They keep the working compilation path when that path accepts
the program. The mature compiler, ordinary `build`, explicit unified fallback
provenance and atomic no-overwrite publication remain in use.

## Independent verification and audit compatibility

`emit-cfg-loops` emits `KLOP297!` version **2**. The 24-byte header and 72-byte
base records remain; new kind 3 references an ordered appendix of 32 or 64
little-endian u64 columns and carries the affine bias. Width-32 columns have
zero upper halves. Counts, offsets, ordering, reserved fields, overlaps, lengths
and trailing bytes are checked. Legacy compact kinds retain their meaning.

The bundled `verify_loop_summaries298.py` retains its caller-compatible filename
and reads versions 1 and 2. It derives **row** matrices and affine parity from
typed SSA, independently of native **column** composition, then checks powers,
guards, allocation and the general-matrix budget. Huge-trip execution uses a
separate augmented-row mathematical oracle. Neither path proves arbitrary
frontend/ELF correctness; execution, full-state output and table-placement checks
remain necessary. The verifier also does not prove that every optimizable loop
was selected. A version-1-only external reader must reject version 2.

These packets are audit outputs, never code-generator input. The tests enforce
that distinction across all four public audit/compile commands. KSSA294 version
1 and KREG295 version 2 are unchanged.

## Correctness results

The working-tree full gate passed. The final archive is additionally extracted
into an empty directory, verified, rebuilt and subjected to the full gate; its
exact archive hash and result are in the separately distributed final audit.
The source patch was separately applied to a clean R298 extraction and rebuilt
all seven final native executables byte-identically.

| Test group | Evidence |
| --- | --- |
| New bit transformations | 578 varied programs; 6,936 executions; 159,240 exact output bytes |
| Selection coverage | 285 matrix plans, 217 compact plans, 76 declined loops; 294 backward exit layouts |
| Allocation interactions | 578 reports; 273,206 checked register assignments; 10,388 spilled intervals; up to 37 live values |
| Packet integrity | All 7,680 single-bit mutations of full 32/64-bit packets rejected; 14 layout mutations rejected |
| Additional boundaries | Six huge-trip programs; mixed-width/nested source compositions; ordinary-record cap and cap-plus-one |
| Matrix publication | All four output modes; 16 after-check races, four aborts, four distinct-publisher rounds, four resource failures, 20 path cases |
| Emulated CPU checks | 40 backend byte-parity checks; 160 exact-state executions; 4,640 oracle bytes across five CPU models |
| Retained R298 corpus | 1,080 programs; 17,040 executions, including positive-stride overflow guards and full-state oracles |
| Retained optimizer suites | R297 356 loop cases; R296 772 selection cases; CFG/allocation mutation suites passed |
| Stable/mature integration | 610 byte-parity assertions; R293 545 integration/safety assertions; R292 cross-feature regressions passed |
| Historical compiler suites | 35/35 passed |

Repeated interval-interference assertions are recorded separately in raw JSON;
millions of those checks are not millions of distinct program fixtures.
Concurrency polling can change assertion counts between otherwise successful
runs; the scenario counts above are stable. Finite tests are evidence, not proof
that every possible program works.

New tests inspect every accumulator/counter bit, final predicates, ordered
effects, input/EOF signatures, traps, alternate layouts, full-width signedness,
all valid shift counts, affine constants, thresholds and refusal boundaries.
They cover maximum symbolic arenas, matrix-table RX placement, nonexecutable
stack, legacy-v1 controls and compilation with an empty external-tool PATH.
Failing generated cases are preserved under `evidence/r299/failures`; the final
successful corpus leaves no failing cases there. Standing testing requirements
remain in `AGENTS.md` and `TESTING_REQUIREMENTS.md`.

QEMU 10.0.13 ran the backend directly under a restricted qemu64 baseline,
Conroe, Nehalem, Haswell-noTSX and Opteron_G3 with unsupported misalignsse masked.
Compilation outputs matched host-native bytes; generated programs then ran
under the same model. This avoids a guest CLI spawning an unemulated native
backend. It covers the changed integer backend/kernel, not the whole language,
physical CPU performance or non-x86 targets. No QEMU feature warnings remained
in the final run.

## GCC and Clang measurements

The host was Linux x86-64 on an AMD EPYC 9V74. References were **GCC 14.2.0**
and **Clang 19.1.7**, each at `-O2` generic x86-64, `-O3` generic x86-64 and
`-O3 -march=native`. Both use freestanding compact static ELF programs without
libc or unwind metadata; all compared executables have no dynamic interpreter.
These are the measured versions, not a claim to cover every compiler release.

Each of 20 programs had two warmups and 24 randomized interleaved rounds per
route, with R298 retained as an additional reference. Programs validate their
entire expected word state and return 19 only on success. Sources, source/image
hashes, wall-clock samples, child CPU time, P95, code sizes and scoped compiler
RSS are retained in `R299-Competitor-Scorecard.json` and its generating scripts.

A win requires the lower 95% paired-round bootstrap bound to exceed 1.05 for
the fastest measured competing configuration. A loss requires the upper bound
below 1/1.05; other outcomes remain unresolved. Bootstrap uses 2,000 deterministic
resamples. These intervals have no multiple-comparison or cross-host guarantee.
Sub-millisecond process timings are noisy and include launch overhead.

| Program | Kru runtime ms | Fastest reference ms | Reference / Kru | Verdict |
| --- | ---: | ---: | ---: | --- |
| branch | 0.377 | 0.326 | 0.86x | Unresolved |
| loop | 0.766 | 0.570 | 0.74x | Loss |
| xorshift | 0.351 | 1.261 | 3.59x | Win |
| pressure | 1.081 | 1.030 | 0.95x | Unresolved |
| affine_add32 | 0.318 | 0.311 | 0.98x | Unresolved |
| affine_add64 | 0.380 | 0.308 | 0.81x | Unresolved |
| lcg32 | 0.340 | 0.312 | 0.92x | Unresolved |
| lcg64 | 0.323 | 0.314 | 0.97x | Unresolved |
| bitmix32 | 0.632 | 0.559 | 0.88x | Loss |
| bitmix64 | 0.683 | 0.613 | 0.90x | Unresolved |
| idempotent_and32 | 0.326 | 0.305 | 0.94x | Unresolved |
| idempotent_or64 | 0.287 | 0.295 | 1.03x | Unresolved |
| xor_repeated32 | 0.329 | 0.308 | 0.94x | Unresolved |
| rotate32 | 0.263 | 0.246 | 0.94x | Unresolved |
| rotate64 | 0.352 | 0.286 | 0.81x | Unresolved |
| unpredictable_cfg | 0.739 | 0.649 | 0.88x | Loss |
| xorshift64 | 0.330 | 1.199 | 3.63x | Win |
| xorshift_bias32 | 0.352 | 1.350 | 3.83x | Win |
| sarxor64 | 0.306 | 0.594 | 1.94x | Win |
| masked_mix32 | 0.362 | 0.920 | 2.55x | Win |

Ratios above one favor Kru; they compare medians of complete executable runtime,
including startup and full-state checking. They do not isolate kernel cycles.
The five changed programs all won against the measured competitors; 15 unchanged
programs have byte-identical R298/R299 ELFs, so timing variation on those programs
does not establish a code-generation improvement or regression.

The three measured runtime losses are `loop`, `bitmix32` and `unpredictable_cfg`.
They remain visible targets for further work. The new optimization is not a
general vectorizer, arbitrary loop optimizer or a substitute for register
allocation/CFG/ABI completion. GMP, Goose, LTO/PGO, broad libraries, every flag
combination, cold caches and physical CPU generations are unmeasured here.

The preliminary SAR reference emulated arithmetic shift with unsigned
operations. The final reference instead uses idiomatic signed C right shift on
the measured x86-64 target, giving GCC/Clang their direct SAR representation,
with exact full-state validation. The preliminary dataset is retained under
`evidence/r299/benchmarks` for transparency and is superseded by the final
scorecard. The final SAR win is about 1.94x, not the larger preliminary result.

## Time, space and memory trade-offs

Across these 20 small programs, R299 median compilation wall time ranged from
0.839 to 0.976 ms. The corresponding GCC ranges were roughly 21.4–32.7 ms and
Clang 57.4–69.8 ms. These are warm complete commands on this host and these
fixtures; they are not full-language throughput or cold-start guarantees.

The production CLI is 46,176 bytes and the selected backend 164,560 bytes;
each of the five PHI/Machine helpers is 13,008 bytes. The R298 backend was
160,464 bytes: **4,096 bytes disk growth**, with 2,680 additional text bytes.
The bounded matrix arenas add **680,096 BSS bytes**, mostly demand-zero virtual
address space rather than archive payload. This is a real space trade-off.

An instrumented backend paused immediately before publication used 528–584 KiB
resident high-water memory on four fixtures, with 49,928 KiB peak virtual size.
The test-only stop can slightly change image layout. This excludes the CLI and
is neither simultaneous process-tree accounting nor a worst-case RAM proof.
Competitor RSS comes from the largest individual process reported by wait4,
so it is deliberately not presented as a comparable total-tree memory victory.
Raw scopes and values are in `R299-Native-Memory.json` and the scorecard.

A general matrix adds 256/512 table bytes for a 32/64-bit word. The 32-bit
xorshift ELF grew from 448 to 720 bytes and the 64-bit one from 467 to 992;
their fastest reference ELFs were smaller. Conversely, the new masked 32-bit
fixture reduces to a compact form and shrank from 443 to 412 bytes. Native
text sizes include inline tables; reference `.text` may omit separate constants.
Runtime gains and code-size costs are reported as separate metrics.

## Reproduce and assess the remaining work

```sh
sh tools/development/rebuild_r299.sh
./kru cfg-native input.kru output.elf
./kru emit-cfg-ssa input.kru output.kssa
./kru emit-cfg-alloc input.kru output.kreg
./kru emit-cfg-loops input.kru output.klop
python3 tools/verification/verify_loop_summaries298.py output.kssa output.kreg output.klop
KRU_QEMU_X86_64=/path/to/qemu-x86_64 sh tools/development/run_r299_checks.sh --full
KRU_BENCH_CLANG=/path/to/clang python3 benchmarks/r299/scorecard.py
python3 benchmarks/r299/memory.py
```

Use new output names. Extraction must preserve Unix symlinks and executable
modes. Full checks need Python, GNU assembler/linker and external QEMU; quick
mode explicitly omits QEMU. An isolated Clang reference can set
`KRU_BENCH_CLANG_LD` for its shared libraries. Production compilation uses none
of those competing compiler libraries. `R299-Reference-Toolchain.json` records
reference package and executable hashes.

The next broad work remains source-to-SSA-to-Machine lowering for arbitrary
functions/CFGs, a general allocator with spilling, ownership and ABI parity,
FP/debug parity, adaptive optimization, broader compatibility and native
self-hosting. The mature backend cannot be retired before those gates pass.
The coverage matrix explicitly records implemented bounds and uncovered
dimensions. Local integrity manifests are unsigned consistency evidence;
pin the separately distributed archive digest when transferring the kit.
