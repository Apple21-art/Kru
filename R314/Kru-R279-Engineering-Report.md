# Kru R279 — Native PHI edge parallel-copy foundation

**Release date:** 2026-11-18  
**Release status:** Bounded native compiler-adjacent development; **Kru v1 is unfinished**.

## Result and scope

I continued from the R278 kit. R279 adds a standalone, freestanding Linux
x86-64 assembly executable, `kru-phi-copies`, installed in the same immutable
versioned generation as the existing native Kru backend and CLI.

This component transforms a validated set of **simultaneous** PHI edge copies
into a sequentially executable schedule, with correctly handled dependency
cycles, multiple readers, distinct GPR/XMM banks, and full 32-bit storage
location identities. It reserves a bank-specific scratch location when a
cycle cannot otherwise be ordered.

**Important limitation:** The R276 SSA verifier still does not export live PHI
edges into Machine IR. The new component is independently exercised with
binary machine-location copy plans; the compiler's production `build`,
`ssa-pair-native`, and `ssa-dce-native` commands do not call it. It does not
represent a complete SSA-to-Machine pipeline or register allocator. The
compiler backend binary remains **byte-identical to R278**, while the
version string, release tooling, and immutable generation contents have been
updated.

## Native implementation

- `compiler/machine/tools/phi_copies279.S`: Linux syscall-only ELF,
  assembled with GNU `as` and linked with GNU `ld`, with no dynamic loader,
  C, LLVM, Python runtime, heap, or VM.
- `compiler/machine/WIDE279.md`: versioned binary plan contract, limits,
  scratch conventions, and integration boundaries.
- `tools/development/rebuild_r279.sh`: builds all three executables under
  a single writer lock, gates the new scheduler using a canonical swap and a
  malformed packet, stages exact generation SHA-256 hashes, and publishes a
  single generation pointer using same-filesystem rename.
- `tools/development/verify_tree.py`: verifies the third executable's digest
  when R279 is selected; keeps root launchers and the original backend pin
  locked to their established requirements.
- `tests/r279/test_phi_copies.py`: independent randomized semantic oracle,
  containing 4,096-copy cycles/chains, 2,048 disjoint typed swaps, mixed-bank
  schedules, duplicate readers, no-op/self copies, 32-bit IDs and malformed
  packet rejection.
- `tests/r279/test_generation_publisher.py`: switching, rollback injection,
  historical-reader isolation, contention, and versioned-helper smoke tests.

The scheduler has a capped 4,096-record input and 8,192-record output.
The executable is approximately 13 KiB on disk with 331,872 bytes of BSS.
Validation uses two fixed 8,192-entry open-addressed class maps; generation
uses reverse-use lists and a ready queue, with one bank-local scratch
location per cycle. Normal scheduling is expected O(N), subject to hash
probe costs, with no dynamic allocation and bounded resource usage.

## Verification

| Test | Result |
|---|---:|
| Independent native PHI-copy oracle | **187,135 assertions passed** |
| R278 forward CFG DCE regression | **747 checks passed** |
| R277 DCE differential | **3,108 checks passed** |
| R276 loop CFG/SSA differential | **1,296 checks passed** |
| Inherited R242–R271 historical regression | **35/35 scripts passed** |
| R279 generation/rollback regression | **36 checks passed** |
| Rebuild scripts under shared lock | **88/88 rejected contention** |
| R278 backend comparison | **Byte-identical** |

**Clean-extraction verification:** the packaged kit was extracted in a separate directory, its manifest and symlink inventories were audited, its compiler/CLI/PHI scheduler were rebuilt, and the new scheduler plus R277/R278 retained differentials passed again.

The old R275 test that *requires* loops to be rejected is intentionally not
counted: its negative expectation was superseded when R276 implemented loop
proofs. The current R276 tests validate correct acceptance and execution.

## Performance evidence

The local harness measures total process startup, pipe I/O, and scheduling,
not isolated in-process compiler passes. Forty repetitions per case, median:

| Synthetic plan | Initial native draft | Indexed final scheduler | Ratio |
|---|---:|---:|---:|
| One 4,096-copy cycle | 36.2027 ms | 0.5197 ms | 69.66× |
| 4,096-copy chain | 34.2213 ms | 0.5174 ms | 66.14× |
| 2,048 disjoint mixed-bank swaps | 54.5810 ms | 0.5082 ms | 107.40× |

These comparisons are between two R279 scheduler implementations, *not*
between versions of Kru's compiler or output executables. They show better
scheduler algorithmic scaling, not faster Kru-generated code. See
`Kru-R279-Benchmark-Results.json` for raw medians and test metadata.

## Release integrity

The compiler/CLI/backend pair and the extra PHI scheduler are installed into
one content-addressed generation. Publication first checks native compiler
smoke tests and PHI-copy fixtures. The old native backend digest remains
untouched until and after selection; older generations remain accessible.
One-time migration from historical root files is offline-only. File hashes
and symlink inventories are local unsigned consistency checks, not signed
provenance, fsync-based power-loss guarantees, or independent supply-chain
authentication.

## Next implementation gates

1. Export proven PHI uses for each predecessor edge from R276 SSA32.
2. Introduce typed Machine virtual locations, critical-edge splitting, and
   parallel edge-copy lists in the actual backend.
3. Register allocation, spills, scratch reservation, and correct calls/ABI.
4. Lower the SSA value graph directly to Machine IR and ELF without relying
   on the old IR32 emission path; differential-test generated code.
5. Run ownership, FP, DWARF, CPU dispatch, bootstrap, and QEMU parity gates
   before changing default production `build` or retiring the mature backend.

**Kru v1 is not finished. Legacy retirement remains blocked.**

## Rebuild and test

```sh
sh tools/development/rebuild_r279.sh
./.kru-current/kru-phi-copies < tests/r279/fixtures/swap.in > /tmp/r279-swap.out
cmp /tmp/r279-swap.out tests/r279/fixtures/swap.out
python3 tests/r279/test_phi_copies.py
python3 tests/r279/test_generation_publisher.py
python3 tests/r273/test_cross_generation_lock.py
./kru verify
```
