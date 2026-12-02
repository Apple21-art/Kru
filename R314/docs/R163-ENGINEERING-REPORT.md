# Kru R163 — footprint and rebuild report

10 November 2026. Private Linux x86-64 build. This pass reduces redundant
compiler work and authenticated-pack storage. It adds no mathematical routine
and makes no new GMP/NumPy kernel-throughput claim.

The saved R161 working kit and published R162 overlay were verified and recovered
before reconstruction. The earlier interrupted R163 files were lost; only fresh
reconstructed tests, reviews and measurements support this report. See RECOVERY.md.

## Results

| Component | R162 | R163 |
|---|---:|---:|
| Authenticated scalar math pack |103,136 B|81,056 B|
| Native pack loader |13,704 B|13,704 B|
| Full all67 direct-run RX arena |92 KiB|48 KiB|
| Native all67 process RSS snapshot |128 KiB|84 KiB|
| Selected abs/isqrt RX arena mapping |92 KiB|4 KiB|
| Selected abs/isqrt arena resident pages |4 KiB|4 KiB|
| All67 emitted ELF |47,984 B|47,984 B, exact same bytes|
| Ordinary all67 source-built ELF |46,775 B|46,775 B, exact same bytes|
| SSA standalone compiler image |45,776 B|45,776 B|
| Fused compiler image |88,800 B|88,800 B|
| Added native module helper |—|1,115 B|
| Equivalent daily-use installed content |3,053,300 B|3,034,506 B|

The pack shrinks 21.4%; equivalent production content shrinks 0.62%. Source/test
and evidence archives can grow: new validation is retained rather than removed
to advertise a smaller library. The daily-use archive is about 690 KB compressed;
its installation retains production compiler modes, imports, all 80 source
modules, all 14 runtime-object exports, numeric41/numeric paths, and bootstrap
repair witnesses. Developer commands/source/tests/history remain in the full
Working Kit. This packaging separation is not an algorithmic memory win.

## Changes and why they help

SSA previously cleared 3,184,523 bytes before every extracted function. It now
clears 144+1185*N+2048*P bytes, where N is that body's record count and P its
allocated PHI rows. Full 512-edge PHI rows initialize before recursion, including
synthetic predecessor 511. Other scratch grids initialize in their consumers.
Reserved BSS and capacities remain unchanged; resident page touches fall. The
SSA text grows 95 bytes inside existing ELF padding. Exact output parity means
this change does not trade generated-code quality for compiler speed.

A conservative first-party native helper copies eligible imported modules after
checking that the historical lowering would change no bytes. Unsupported cases
return an empty-output fallback. A bounded 1536-byte gate leaves small imports
on the existing path, and the helper is hash-checked once when selected. Root
files, aliases, namespace/path guards, module caps and fallback behavior remain.
This avoids Bash work on selected larger modules; it does not make general
source compilation demand-driven or remove all whole-module scans.

Version2 packs share upper Merkle paths across groups of four leaves and cache
only authenticated group commitments. Every selected payload is still copied
privately and hashed; a sibling commitment never verifies code. Verified-root
scratch reuses the future compact-address table, and proof scratch reuses the
future ELF header. Both execution and emission compact all selected code and
unmap tail pages before RW becomes RX. No executable file mapping or RWX is used.
Only the selected static dependency closure is loaded, not just dynamically
executed branches. All67 reads 79,965 requested bytes versus 102,045 before;
pread calls rise 348 versus 309. Singleton abs still requests 425 bytes, with 4
preads versus 3. This storage/I/O tradeoff matters to cold tiny calls.

## Source-build latency

Host: INTEL(R) XEON(R) PLATINUM 8573C; logical CPU0. Values are median milliseconds.

| Case | Cache state | R162 | R162 A/A | R163 | R162/R163 |
|---|---|---:|---:|---:|---:|
| tiny | hot | 3.402 | 3.554 | 3.485 | 0.98x |
| tiny | empty_build_cache | 3.629 | 3.902 | 3.716 | 0.98x |
| tiny | file_eviction_requested | 4.617 | 4.473 | 4.782 | 0.97x |
| tiny_import | hot | 41.137 | 40.053 | 39.261 | 1.05x |
| tiny_import | empty_build_cache | 42.242 | 38.264 | 41.785 | 1.01x |
| tiny_import | file_eviction_requested | 38.484 | 39.819 | 38.522 | 1.00x |
| all67_imports | hot | 220.484 | 221.823 | 188.547 | 1.17x |
| all67_imports | empty_build_cache | 217.959 | 219.646 | 183.159 | 1.19x |
| all67_imports | file_eviction_requested | 211.882 | 217.454 | 182.914 | 1.16x |
| all67_resolved | hot | 80.262 | 79.872 | 60.423 | 1.33x |
| all67_resolved | empty_build_cache | 77.340 | 81.142 | 60.750 | 1.27x |
| all67_resolved | file_eviction_requested | 78.244 | 76.983 | 59.504 | 1.31x |
| 256_functions | hot | 43.120 | 42.062 | 6.996 | 6.16x |
| 256_functions | empty_build_cache | 40.048 | 38.505 | 7.125 | 5.62x |
| 256_functions | file_eviction_requested | 40.326 | 41.127 | 7.524 | 5.36x |

Hot means a new compiler process rebuilding completely with warm files and
bootstrap cache. Empty-build-cache removes build/bootstrap only, with files
potentially warm. Eviction-requested additionally uses unprivileged
POSIX_FADV_DONTNEED on production files and input; this is NOT proof of physical
cold-storage reads. No daemon, output-result cache or incremental compiler was
introduced. The 21 hot and 9 each-other samples are seeded and interleaved. Wall
includes launch and atomic output publication. Every output equals R162 and
executes successfully; program checking and cache preparation are outside timing.
The A/A controls and every raw sample are retained in end-to-end.json.

Small builds are roughly flat and include slower samples. The256-function case
improves about 6.16x hot,5.62x with empty bootstrap cache and5.36x after eviction
advice. The imported all67 source build improves 14.5% hot, but still takes
hundreds of milliseconds here. General source compilation has NOT reached 2 ms;
Bash import lowering remains a major cost. Do not compare these paired numbers
with a different host's earlier122/133ms measurements.

## Compiler resident-memory costs

| Case | R162 maximum process RSS, KiB | R163 maximum process RSS, KiB |
|---|---:|---:|
| tiny | 512 | 512 |
| tiny_import | 2432 | 2432 |
| all67_imports | 4480 | 2432 |
| all67_resolved | 4480 | 1792 |
| 256_functions | 4096 | 1152 |

Five probes use a tiny native fork/exec/wait4 supervisor, excluding Python's
inherited fixture heap. This is max individual child/subchild RSS, not the sum
of concurrent pipeline processes, filesystem cache, or virtual reservation.
Short-process kernel accounting can under-sample. The separate loader numbers
above use paused native instrumented copies and /proc/PID/smaps after actual
execution; they are snapshots, not sampled compiler peaks or zero-overhead timing.

## Authenticated pack startup and emission

| Same work | Cache state | R162 ms | R162 A/A ms | R163 ms |
|---|---|---:|---:|---:|
| abs | hot | 0.266 | 0.262 | 0.267 |
| abs | file_eviction_requested | 0.561 | 0.546 | 0.720 |
| isqrt | hot | 0.276 | 0.272 | 0.267 |
| isqrt | file_eviction_requested | 0.615 | 0.564 | 0.574 |
| all67_run | hot | 2.158 | 2.115 | 1.745 |
| all67_run | file_eviction_requested | 2.783 | 2.759 | 2.302 |
| all67_emit | hot | 1.590 | 1.620 | 1.173 |
| all67_emit | file_eviction_requested | 2.166 | 2.115 | 1.720 |

51 hot/21 eviction-advised seeded samples per case include new-process startup.
Emission also includes file creation, chmod and atomic rename. All emitted
programs and scalar results are identical across formats. Reusing compiled
code is distinct from compiling source or accelerating arithmetic kernels.
The full-pack emission median is below 2 ms in both measured states; p95/tails
remain in pack-costs.json. This is a median result, not a latency guarantee.

Cold abs loading regressed in this window,0.561 ms to0.720 ms; warm tiny calls are
roughly flat. A 51-trial private read-ahead experiment helped that case partly
but lost elsewhere, so it was rejected. Its patch and all data remain in the
evidence directory. No universal same-or-better speed claim is made. Ordinary
compiled calls still execute the same math instructions without per-call proof
verification; these numbers include starting a fresh loader for each selection.

## Verification and remaining limits

The actual maintained full command passed 120 suite groups, no-host-tool checks
and 20 showcases. The new standalone R163 group also passed after the full run
and is now registered for future full runs. Fresh source/SSA/Machine/object/link
ledger reproduction passes for all five stages. The deployment gate verifies
deterministic archives, every manifest byte, bootstrap fixed point, all 14objects,
source/IR/import parity, numeric native paths, all67, no-host direct build,
unfused fallback, missing-image repair and fail-atomic tamper rejection.

Fresh independent reviews found no Critical/Important core issue. Compiler
review poisons all old scratch, tests mixed bodies/typed pair returns/PHI511,
mutations, late atomic failures, namespace/lexical parity, lazy hash thresholds
and partial-write cleanup. Pack review reconstructs 154 leaf proofs,39 shared
groups and 130 complete emitted closures against immutable R162, independently
signs malformed catalogs, tests cycles/high IDs and short reads/EINTR, and
checks copied-before-hash mutation, concurrent truncation, bounds and W^X.
The proof-crossing-a-page regression confirms the extra proof page is released.

All 80 prior stdlib files,12 include files and 116 prior runtime files are byte-identical
to R162. No native arithmetic kernel changed; unchanged full runtime/developer
oracle suites were not all repeated separately. The full suite includes the
current R152–R160 numerical suites, including 1690 real cases/1410 actual builds.
The first full attempt stopped on absent optional cgroup metadata in an old
benchmark; it now records null when unavailable, and the entire full command
was rerun successfully. No quota or cold-storage state was invented.

Fresh extracted archive verification and final archive identities are recorded
in the separate qualification packet, to avoid circularly embedding an archive's
own hash. Tests/reviews are bounded evidence, not a complete ISA or mathematical
proof. The pinned publisher/installed executable remains the trust anchor.

This remains the existing bounded Linux x86-64 scalar source/toolchain and
native-ABI library profile, not complete Revised 6/self-hosting, first-class
source arrays/floats, another ISA, or universal competitor leadership. The
native loader/helper/compiler are first-party assembly; mathematics is Kru.

## Reproduce

```
./kru test --full
bash tests/r163/run.sh
python3 tools/development/rebuild_stages.py
python3 tests/r163/deployment.py
python3 tests/r163/measure.py
python3 tests/pack163/measure.py
```

For R162 comparisons, place the saved R161 working kit plus published R162
overlay in the sibling Kru-R162-Baseline directory. Module controls also include
a self-contained old-resolver fixture. Full SSA comparison needs that immutable
baseline. Math packs, raw samples, independent replay scripts, exact identities
and assumptions are retained in docs/evidence/r163 and docs/pack163-loader.md.
