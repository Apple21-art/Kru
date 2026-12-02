# Kru R293 — Native compiler integration and atomic output publication

**Status: verified native integration release; NOT complete Kru v1.** The mature backend is still retained and the retirement gate remains blocked.

## Actual source changes

- **Native `unified-build`** (`compiler/native_driver/commands165.S`, `auto184.S`): when the established compilation stage rejects source, Kru first checks the pinned older wide backend, then retries the same independently pinned compiler in strict `--wide-native` mode. This makes verified nominal two-field returns, pair-calls within loops, recursion, and mixed-width pair fields accessible through one first-party native command. The retry is restricted to normal compiler rejection statuses, not crashes or infrastructure failures. An IR32 fallback success emits an explicit route message. No shell or Python is involved in the production dispatch.
- **Native `unified-check`** can verify the corresponding pair-return programs without publishing output.
- **Atomic no-overwrite ELF publication** (`compiler/native_driver/pipeline165.S`, `auto184.S`): both the ordinary build and native wide-retry routes use `renameat2(..., RENAME_NOREPLACE)`. This closes the check-to-rename race that could previously clobber another writer's output. The policy fails closed if the kernel does not provide that syscall; there is no unsafe rename fallback. This is Linux x86-64, not a claim of other-OS support.
- **R293 seven-executable native release generation** (`tools/development/rebuild_r293.sh`): the backend, CLI and five PHI/Machine tools are built and staged together, with a private SHA pin, stop-ship pair-return execution tests, and a single generation-pointer switch. Existing immutable R274–R284 generations remain present.
- **Tested byte parity**: the stable `build` route's ELF bytes are identical to the retained R284 executable on 122 source fixtures (120 randomized loops, ownership, and floating-point). The native backend image is SHA-256 byte-identical to R292.

**This is certified selection of two mature native compiler paths, not a canonical full-language SSA-to-Machine replacement.** The newer experimental Machine backend still cannot compile arbitrary multi-block, multi-function Kru source.

## Executed tests

| Suite | Result |
|---|---:|
| R293 native integration/ABI/output-safety | **545 assertions passed** |
| R293 stable build byte parity | **610 assertions passed** |
| Historical R242–R271 compiler scripts | **35/35 passed** |
| R292 cross-feature, runtime ABI, native packet mutation, rollback and release suite | **Passed** |
| R291/R290/R289/R288 source and machine experimental suites | **Passed** |
| R271 pair-return SSA | **2,255 checks passed** |
| R276 cyclic SSA/PHI | **1,296 checks passed** |
| R281 64-bit call-result correctness | **2,781 checks passed** |
| R205/R206 mixed SysV/DWARF tests | **90 checks passed** |
| Differential randomized scalar/CFG oracle (supplemental development audit) | **602 programs; no mismatches on accepted builds** |

The tests check actual process exit statuses, side effects, pair-return semantics, 64-bit field handling, malformed-input failure without partial ELF, pre-existing files and symlinks, and a twelve-writer output race. These tests are neither a formal proof of safety nor full language parity.

## Measured command performance (warm, 60 samples per fixture)

| Fixture | R293 native unified median | R292 shell router median | ELF bytes |
|---|---:|---:|---:|
| Pair-return loop | **2.680 ms** | 20.507 ms | 766 |
| Owned buffer return | **2.381 ms** | 15.646 ms | 932 |
| Dual `getc` runtime input | **2.898 ms** | 15.438 ms | 482 |

End-to-end command timings include process startup on the local host. They are not generated-program speed benchmarks and do not prove a faster SSA optimizer. Exact measurements and P95 are in `R293-Benchmark-Results.json`.

## Reproduction

```sh
sh tools/development/rebuild_r293.sh
./kru version
./kru unified-build SOURCE.kru OUTPUT.elf
./kru unified-check SOURCE.kru
python3 tests/r293/test_native_unified.py
python3 tests/r293/test_build_legacy_parity.py
python3 tools/development/verify_tree.py
```

## Still blocked before Kru v1

Canonical full-language HIR/SSA32 and direct arbitrary-CFG Machine lowering; whole-function call-aware GPR/XMM allocation with spills, coalescing and ABI preservation; complete ownership and aggregate/FFI behavior; full IEEE/fenv and DWARF/unwind parity; portable CPU-adaptive vectorization and unrolling; QEMU cross-generation execution; deterministic fully self-hosted bootstrap; comprehensive differential, optimization, startup, memory, and compatibility proof. **Do not remove the mature backend.**
