# Kru R243 — Expanded Native Machine IR Lowering

**Date:** November 16, 2026  
**Base:** R242 native compiler working kit  
**Target:** Linux x86-64, freestanding native assembly compiler  
**Status:** Tested incremental backend migration. **Not** complete 32-bit internal IR or Kru 1.0.

## Executive summary

R243 removes the original 16,383-record ceiling from the **actual Machine verifier and native lowering path**, increasing it to **32,767 records per function** while retaining the legacy **65,535-record total-packet** and **16-bit virtual-register** limits. This is different from merely exporting a wide packet: native programs that failed in R242 now compile and execute in R243. It is not yet unbounded or fully 32-bit internal lowering.

The compiler also expands the related verifier CFG arrays, SSA record indexes, allocator occupancy tables, stack-slot coloring segment tree, debug line tables and dominator scratch. Source record staging commits 64-KiB blocks as needed. The SSA memory budget charges a conservative high-water bound for the active dominator pages, so the inherited 2-MiB strict-budget profile remains useful despite the larger virtual reservation.

## Implemented changes

| Path | Change |
|---|---|
| Source Machine record staging | 32,767 records maximum, reserved virtual memory and demand-committed 64-KiB blocks |
| Legacy Machine IR verifier | CFG successors, predecessors, reachability queues and per-block maps enlarged together; 16-bit predecessor sentinel is preserved within the 32,767-record proof |
| SSA graph/dominance | Larger per-record node map, doubled dominator scratch layout and 32,768-record mapped scratch; existing wide SSA graph node IDs preserved |
| SSA-to-Machine | Larger record/typed-value working maps for straight-line widening; **large multi-block PHI/copy lowering is still not wide-safe** |
| Register allocation | Dense 32,768-value metadata, 32,768-position occupancy bitmaps; 32,768-leaf segment tree with a complete 65,536-node backing array |
| Debugging and ownership | Enlarged per-record debug line, break/continue, owner-return CFG and worklist storage |
| Source default behavior | For functions with >16,383 records and branch instructions, use the independently checked legacy CFG backend through the existing exact-source retry; no partial ELF is published |
| IR32 replay | Imported `KRMIR242` packets with high record counts can be verified, narrowed, compiled and executed when every field fits the remaining 16-bit contract |
| Resources | The compiler remains the same on-disk size as R242; mapped and BSS ranges are only backed as touched |

### Critical correctness fixes found during implementation

1. The original 2-KiB definite-assignment scratch bitmap was too small when tracked values exceeded 16,384. The first widened 16,803-record build crashed in CFG analysis. The fixed 4-KiB scratch and full-size physical-register occupancy eliminated this failure.
2. The original stack-slot segment tree had 16,384 leaves/32,768 nodes. Simply increasing the leaf index to 32,768 without doubling the backing array silently changed code generation on older inputs. R243 now allocates 65,536 nodes; byte-exact R241/R242 legacy packet parity was restored on tested cases.
3. Large source CFGs exposed an incomplete SSA PHI/copy lowering path. Default source builds now hand these functions to the verified legacy CFG pass rather than generating invalid SSA-Machine packets.
4. The source-only SSA retry was initially misapplied to imported IR32 packets, causing avoidable capacity errors. R243 separates direct packet replay from source retry and rechecks the imported legacy packet.
5. Doubling the dominator scratch initially made the former 2-MiB SSA budget reject even small programs. The high-water page-charge policy restores the inherited strict-budget regression result, while retaining the larger virtual capacity.

## Boundary and execution evidence

| Test | Machine records | Result |
|---|---:|---|
| 5,300 arithmetic assignments | 15,903 | Passed (pre-R243 baseline) |
| 5,600 arithmetic assignments | 16,803 | Passed; R242 rejected this case |
| 6,000 arithmetic assignments | 18,003 | Passed |
| 8,000 arithmetic assignments | 24,003 | Passed |
| 10,000 arithmetic assignments | 30,003 | Passed |
| 10,921 arithmetic assignments | 32,766 | Passed near per-function limit |
| 10,922 arithmetic assignments | >32,767 | Explicit limit error naming `main`, no incomplete ELF |
| 6,000 assignments followed by if/else | 18,013 | Passed through verified large-CFG fallback |
| 6,000 assignments followed by loop | 18,016 | Passed through verified large-CFG fallback |
| Two independent live helper functions plus main | **65,528 total** (32,762 records per helper) | Passed, 546,486-byte generated ELF, correct run |

The two-helper test is important: the helpers accept dynamic arguments, preventing the trivial constant-folding of the entire arithmetic sequence. Its ELF contains substantial generated native instructions, unlike a `main` that folds a constant arithmetic recurrence down to a 319-byte ELF.

### Resource samples

| Test | Observed compile wall time | Peak RSS | Output ELF size |
|---|---:|---:|---:|
| 10,000 constant-source arithmetic assignments | ~0.01–0.02 s | ~6 MiB | 319 bytes (constant-folded) |
| 10,921 constant-source arithmetic assignments | ~0.02 s | ~6.5 MiB | 319 bytes (constant-folded) |
| Two 10,920-assignment dynamic helper functions plus main | ~0.04 s | ~9.5 MiB | 546,486 bytes |

These samples were taken with `/usr/bin/time` in the test environment, **not** a representative project workload or a formal worst-case resource guarantee.

### Paired compilation benchmark

On the AMD EPYC 9V74 virtual CPU, with 5 warmups and 40 timed compiler launches per configuration (all samples in `benchmarks/r243/results.json`):

| Workload | R242 median | R243 median |
|---|---:|---:|
| Tiny source | 0.771 ms | 0.768 ms |
| 5,300 constant assignments | 8.647 ms | 8.252 ms |
| 6,000 constant assignments | Cannot compile | 9.874 ms |
| 10,000 constant assignments | Cannot compile | 16.106 ms |

The tiny and 5,300-case differences are not reliable evidence of a systematic compilation-speed improvement. These are compile-latency benchmarks only; they do not claim runtime speedups over R242, GCC or Clang.

## Verification completed

- New `tests/r243/test_wide_native.py`: **19 groups passed** covering large straight-line, branching, loop and helper programs, IR32 export/import and execution, debugger builds, near-capacity edges, malformed packet rejection, byte-exact small-input legacy output parity and pinned public CLI use.
- Retained `tests/r242/test_ir32_arenas.py`, updated for R243 record bounds: **passed**, including malformed input campaign (221 correctly rejected malformed packets, 8 randomized changes remained valid), canonical export and byte-identical legacy replay on the inherited cases.
- `tests/r241_ssa_arena.py`: **passed**, including strict 2-MiB memory budget and raw/SSA packet parity.
- SIMD differential suites R236/R237: **43,829 optimized-versus-scalar executions passed** (7,892 + 7,728 + 25,557 + 2,652).
- Raw Machine CFG oracle: **2,500 matched**.
- Memory/ownership oracle: **2,800 matched**.
- Generated CFG lowering: **768 comparisons passed**; generated CFG SSA: **96 checks passed**.
- SysV f64/debug formal ABI: **64 checks passed**.
- Buffer ownership: **192 checks passed**; owned parameters: **272 checks passed**.
- R238 function-capacity and R239 resource-budget profiles: passed independently.

Passing these tests does not constitute a formal proof. No ARM64 or QEMU cross-generation execution was performed in this release.

## Limits still requiring architectural work

**R243 is not the complete requested wide backend.** All of the following remain true:

1. **Per-function Machine record count is still capped at 32,767.** The old `KRMAC178` packet totals cannot exceed 65,535 records, and its records still encode virtual value IDs in 16 bits. Reaching hundreds of thousands or millions of records needs a new internal format, not merely larger arrays.
2. General native **SSA-CFG PHI/copy rewriting above 16,383 records** is not complete. Source compilation uses an explicit, correct legacy fallback for large multi-block functions; an explicit `--ssa-cfg` request can still reject them.
3. The remaining static verifier, debug and allocator tables must move to typed dynamically growing 32-bit node/record/register arenas. Full HIR/SSA unification and general auto-vectorization remain unfinished.
4. Large constants in test programs were often folded away; these benchmarks do not establish general application execution speed versus GCC, Clang or LLVM.
5. SysV aggregate/FFI ABI, full IEEE/libm, FMV, ARM64, GPU, crypto and self-hosting milestones are outside R243.

The next key boundary is to replace **internal** `KRMAC178` 12-byte records with a native wide record format, widen every verifier and relocation consumer to 32-bit IDs, and make the allocator/SSA proof tables grow under a developer-selected memory budget. That is a major coordinated redesign.

## Rebuild and reproduce

```sh
sh tools/development/rebuild_r243.sh --functions 512 --ssa-kib 16384
python3 tests/r243/test_wide_native.py
python3 tests/r242/test_ir32_arenas.py
python3 tests/r241_ssa_arena.py
python3 benchmarks/r243/measure.py
./kru version
./kru build some_program.kru some_program.elf
./kru emit-ir32 some_program.kru some_program.krir32
./kru wide-build some_program.krir32 replay.elf
```

The finished kit contains source assembly, pinned compiler and CLI executables, previous release baseline compiler for differential tests, test programs, benchmark samples, libraries, documentation and SHA-256 manifest.
