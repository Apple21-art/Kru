# Kru R161 engineering report

Private developer build, 8 November 2026. R161 is based on the verified R160
working kit; the original R160 archives remain immutable.

R161 removes the 511-record **program** composition limit by analyzing one
function at a time. It also lifts the function/module barriers needed to combine
the existing source mathematics. The 67 public R160 real/exact APIs now compile,
execute and link together in one 153-function native program.

## Implemented changes

| Component | Result |
| --- | --- |
| Source frontend | 256 functions; 65,535 global HIR records; checked 511 records per function; large units emit KRHIR161. |
| Resolver | 256 resolved modules, including root; byte/source/name constraints retained. |
| SSA | Reused local IDs and workspace; separate global signatures and callee IDs; complete state reset between bodies; checked branch rebasing. |
| Standalone SSA/FNIR export | KRFN0161 exact-HIR witness plus per-body canonical SSA digests; independently reconstructed and checked on replay. This is a replay receipt, not serialized SSA-node claims or a proof. |
| Machine backend | KRMAC161; checked linear global tables/patches and one shared output; global callees through 255; existing local allocator reused. |
| Native object/link and CLI | 32 MiB objects, eight objects per packet, 64 MiB initialized image and 128 MiB memory image; matching CLI guards. |
| Fused compiler | Forwards mmap(9) for large-program storage; existing handoff buffers and reconstruction budgets retained. |

Source parameters remain at 12, qualified names at 32 bytes, and resolved source
at 16 MiB. Each HIR and lowered Machine body remains at most 511 records, with
separate source/lowered vreg bounds of 254. A HIR body that fits can still exceed
the lowerer's Machine expansion/vreg capacity. Old wire formats retain their
original limits; small-source paths preserve their previous behavior.

The pair-capable local carrier conservatively omits the old scalar-only global
rewrite/inlining/CSE family. This supports composition at an explicit optimization
cost. No unbounded compiler or global-optimization equivalence is claimed.

## Executed composition

| Actual source unit | Functions | HIR records | Machine records | Direct ELF |
| --- | ---: | ---: | ---: | ---: |
| Chained arithmetic | 53 | 2,820 | 2,766 | 4,600 B |
| All 67 public real/exact APIs | 153 | 5,844 | 6,032 | 46,775 B |
| Chain through callee 255 | 256 | 2,307 | 2,050 | 4,525 B |
| Exact source wire boundary | 132 | 65,535 | Independently checked by backend | Executed exit 0 |

The all-67 fixture checks every public operation's numerical result, then
executes through fused, unfused, native-linked, file-flow and replay paths.
The linked object is 46,824 bytes, exceeding the old 16 KiB linker input cap.
Adding a loop to the exact-bound source rejects atomically. Independent IR
fixtures accept simultaneous F=256/N=65,535 and reject oversized local/global
Machine expansion without partial stdout.

The verified R160 red controls fail independently at 511 global records,
12 resolved modules, and 64 functions. All three source fixtures pass R161.

## Footprint and measured costs

Measurements used AMD EPYC 9V74 80-Core Processor, one pinned logical CPU and five rotated samples.
Wall time includes process startup and GNU time; A/A controls expose launch
noise. RSS is the maximum process value reported by GNU time, not a sum of
simultaneously resident pipeline stages. These are descriptive costs, not
confidence-qualified compiler speedups or numerical competitor benchmarks.

| Source case | Median wall time | Reported process peak RSS | Executable |
| --- | ---: | ---: | ---: |
| small | 3.112 ms | 512 KiB | 1,120 B |
| real | 21.956 ms | 2,432 KiB | 1,974 B |
| records2820 | 7.640 ms | 3,712 KiB | 4,600 B |
| math67 | 122.284 ms | 4,480 KiB | 46,775 B |

All 19 original showcases produce byte-identical direct executables to verified
R160. All 201 files under stdlib/runtime/include are unchanged. R161 does not
change mathematical algorithms, domains, numerical error contracts or BigInt.

| Compiler image | R160 | R161 | Change |
| --- | ---: | ---: | ---: |
| kru | 14,712 B | 14,720 B | +8 B |
| compiler/prebuilt/kru-source37.elf | 26,336 B | 30,528 B | +4,192 B |
| compiler/prebuilt/kru-ssa37.elf | 45,776 B | 45,776 B | +0 B |
| compiler/prebuilt/kru-machine37.elf | 37,584 B | 37,584 B | +0 B |
| compiler/prebuilt/kru-elf-object34.elf | 13,784 B | 13,864 B | +80 B |
| compiler/prebuilt/kru-elf-link37.elf | 13,584 B | 13,752 B | +168 B |
| compiler/prebuilt/kru-fused74.elf | 84,608 B | 88,800 B | +4,192 B |
| compiler/prebuilt/kru-image-only141.elf | 13,816 B | 13,816 B | +0 B |

SSA and Machine images stay at 45,776 and 37,584 bytes. The fused image grows
4,192 bytes to 88,800, remaining within the existing two 48 KiB reconstruction
chunks. Local SSA grids do not grow with total records. Machine global storage
is linear; its maximum table mapping is 7,867,936 bytes, and its maximum output
reservation is 16,909,056 bytes. Reservations are not resident-memory claims.

The backend's separate five-sample fixtures measured about 56 ms for 65,535
sparse records (3,968 KiB native peak RSS), and about 56 ms for 64,899 dense
checked-division records (9,728 KiB). Dense output is 2,138,904 bytes. Its native
fork/exec/wait4 launcher excludes Python's fixture RSS. Raw samples and controls
remain in compilation-costs.json and backend_measurements.json.

## Validation completed

- Full maintained suite: **120 groups PASS**, cold no-host reconstruction and
  **20 native showcases**.
- Runtime maintained suite: **22 groups PASS**.
- R161 released backend: **28 tests PASS**, including exact object/count/image/
  memory boundaries, late invalid objects and checked allocation failure.
- Exact source 65,535 bound, 256 functions/callee 255, 256-module resolver limit,
  large object/link paths, IR exports/replay and output-file preservation pass.
- SSA boundaries, alternating loop PHIs, late parameters, mixed signed tags,
  pair returns, cross-function branches, digest damage and lowering overflow pass.
  192 damaged receipts reject; another 192 HIR mutations do not crash or publish
  partial rejection output. Native one-pass/receipt parity is retained separately.
- Independent review: **Ready; no remaining implementation findings**. Fresh
  replay covers 2,000 paired legacy/new mutations, main declared last, 12 mixed
  arguments and pair returns at callee 255, all-67 composition, simultaneous
  global maxima, and exact source-bound rejection.
- All five assembly ledgers reproduce their published stage bytes exactly.
  Existing CPU compatibility tests execute 70 fused compile/run pairs and
  130 further showcase runs under ten emulated profiles; this is not physical
  hardware performance coverage.

The review caught an ignored --output argument that prevented one evidence JSON
from refreshing. The runner now uses --report, and its parser rejects unknown
arguments. Historical source capacity tests were updated to reject function 257
and oversized single bodies; 512-record multi-function source is now accepted.
Legacy IR overflow/malformed contracts remain enforced. The initial fixture
failures and all final group logs are retained under evidence/r161/.

## Limits and next prerequisites

Ordinary source floats, spans/arrays and safe native-library calls remain
unfinished. The complete science160 object now fits the byte limit but has
SHF_MERGE constants and an allocated GNU property note outside the native
linker's section profile. A retained probe rejects it without replacing output;
its complete native ABI demonstrations still use GNU ld. Increased capacity
alone does not imply safe source scientific-array integration.

The broader domain map remains in Kru-Math-Atlas-R161.md. R160's measured
integer-sqrt gains and scientific wins/losses retain their original scope; they
are not new R161 results. No universal GMP/NumPy/LAPACK/Eigen/NAG victory,
Mathlib-equivalent proof coverage, self-hosting, second ISA, all-domain correct
rounding, 1 TiB execution or Kru-Forge algorithm novelty is claimed.

## Reproduce

```sh
./kru fast-build examples/showcase/20_library_composition.kru ./math
./math
bash tests/r161/run.sh
./kru test --full
./kru test --runtime
python3 tools/development/rebuild_stages.py
python3 evidence/r161/review/replay_review.py --report /tmp/r161-review.json
python3 tests/r161/measure_compilation.py --baseline-root /verified/R160 --time /usr/bin/time
```

Normal compiler operation needs Linux x86-64 and the existing import resolver's
Bash/coreutils. The full/runtime suites and image origination use separately
listed developer dependencies; those packages are excluded from delivery.
Archive CRC/SHA verification, executable modes, and cold extraction commands
are recorded in the separate R161 Qualification packet to avoid circular
archive hashes. The full numerical suites run on the identical maintained
source/images before packaging; fresh extraction reruns reconstruction, ledger
reproduction, no-host checks, showcases and the R161 capacity oracle.
