# Kru R277 — Experimental SSA-guided Machine emission

**Date:** 2026-11-18 · **Status:** Tested incremental native compiler change; **not Kru v1**.

## Scope and implementation

Starting from the complete R276 working tree, R277 adds a distinct opt-in
command: `kru ssa-dce-native SOURCE.kru OUTPUT.elf`. It is the first
limited bridge from the new SSA32 liveness graph to *actual emitted machine
code*: a candidate pure scalar Machine instruction may be omitted if the
program does not demand its result. It is **not** a replacement emitter, a
PHI-elimination algorithm, general register allocation, or a complete
SSA-to-Machine lowering implementation.

The compiler and CLI are x86-64 GNU assembly, built into independent native
executables, with Linux syscalls and no LLVM, C, Python or VM in production
compilation. Python scripts are offline tests, reports and integrity auditors.

### Changed production source

- `compiler/machine/wide277_ssa_dce.S`: bounded `mmap` mask, whole-function
  use bitmap, independently checked opt-in eligibility, SSA-live origin
  cross-check, global record-indexed emission mask.
- `compiler/machine/wide274_pair_ssa.S`, `wide275_cfg_ssa.S`,
  `wide276_loop_ssa.S`: transfer proven demand sets before their private
  SSA arenas are released.
- `compiler/machine/wide246_native_ir32.S`: after recording code offset for
  each IR32 record, omit only flagged non-effectful instructions. Final code
  and fixup handling otherwise remain the established IR32 emitter.
- `compiler/machine/wide179.S` and
  `compiler/native_driver/commands165.S`, `driver75.S`: new command and
  source-only option `--ssa-dce` with no effect on the default build path.
- `tools/development/rebuild_r277.sh`: strict full-generation staging,
  release lock and atomic pointer selection, plus an optimizer smoke test
  whose runtime result and output-size saving must both be checked.

### Correctness boundary and development defect

The initial SSA-only DCE attempt **miscompiled** an acyclic join (`7` became
`5`): the SSA proof path was insufficient by itself to decide a source
register's last useful assignment. R277 now requires two independent gates:

1. The SSA value for the producing record is unreachable from any demanded
   return/effect root after typed value/PHI liveness analysis.
2. A conservative whole-function scan proves the destination virtual
   register is *never read at all* in that function. It includes contiguous
   CALL arguments and both return fields, and treats all plausible operands
   as uses (including some immediates, which only inhibit optimization).

Only IR32 opcodes **2, 3, 4, and 11** are considered pure and removable.
Division, shifts, floating point, calls, ownership, I/O, branches, and
potentially trapping operations cannot be removed by the new pass.
An unused division by zero was separately tested and retained its status-101
runtime trap. The first unsafe prototype is not included in the release.
This cautious approach protects semantics but leaves substantial potential
redundancy in generated code; it is a staging point for a real Machine backend.

## Measured verification

| Suite | Result |
|---|---|
| R277 optimization differential, including inherited straight/DAG/loop cases and trap checks | **3,108 checks passed** |
| R276 cyclic SSA retained suite | 1,296 checks passed |
| R276 DAG suite | 710 checks passed |
| R275 straight-line suite | 628 checks passed |
| Inherited R242–R271 scripts | **35/35 passed** |
| Publication, rollback and migrated-launcher checks | **34 passed** |
| Shared writer-lock contention across rebuilt historical entrypoints | **86/86 protected** |
| R277 optimization fixtures emitting strictly smaller executable | 81 in the 3,108-check test harness |

The 35-script inherited sweep was executed against the new R277 selected
compiler generation. It includes ISA feature selection, aggregates, ABI
behavior, wide IR32 and malformed-packet regressions. Tests do not establish
formal verification or every CPU combination.

### Compilation latency and ELF size

48 randomized warm process invocations per mode/fixture, including startup,
process creation and ELF output, on one Linux x86-64 host:

| Fixture | R276-style SSA proof median | R277 DCE median | ELF bytes: proof → DCE |
|---|---:|---:|---:|
| Dead arithmetic in a loop | 0.9440 ms | 0.9090 ms | 686 → 676 |
| Pair-return call in a loop | 0.8473 ms | 0.8781 ms | 1,130 → 1,130 |
| Acyclic join | 0.7746 ms | 0.7955 ms | 605 → 605 |

The source-register gate deliberately reduces savings compared with the
rejected unsafe prototype. These are noisy startup-dominated timings, not
claims of globally better compiler speed or generated-runtime performance.
See `Kru-R277-Benchmark-Results.json` for minimum and p95 samples.

## Release integrity and remaining limits

The R277 builder keeps the installed SHA pin untouched, uses a cooperative
kernel file lock for all 86 historical rebuild entrypoints, verifies the
staged CLI/backend pair and switches the selected immutable generation via
a single atomic same-filesystem symlink rename. It does not claim that the
one-time root launcher migration, runtime source/library reads or power-loss
durability are transactionally atomic. Manifest hashes are **unsigned**.

`ssa-dce-native` adds a bounded private `mmap` reservation of
`2 * records + total source slots` bytes, capped at 32 MiB and touched only
on demand. The R276 SSA function proof retains its separate bounded memory.

**Not implemented:** new direct SSA->Machine IR lowering with parallel PHI
copies, virtual-to-physical register allocation and spills, source-wide
32-bit operand IDs, full aggregate/FFI ABI, ownership and IEEE completion,
DWARF parity, vectorization cost modeling, QEMU cross-generation validation
and self-hosted bootstrap. The inherited mature compiler is preserved,
production `build` does not use the new optimizer, and legacy retirement
remains correctly blocked.

## Rebuild and test

```sh
sh tools/development/rebuild_r277.sh
./.kru-current/kru ssa-pair-native sample.kru baseline.elf
./.kru-current/kru ssa-dce-native sample.kru optimized.elf
python3 tests/r277/test_ssa_dce.py
python3 tests/r277/test_generation_publisher.py
python3 tests/r273/test_cross_generation_lock.py
./kru verify
```

## Final clean-extraction verification

A full distributable candidate was freshly extracted, its **5,206 regular
file hashes**, **251 symlink targets** and **93 native pin/inventory
references** audited, and its native backend and CLI rebuilt successfully
from the extracted assembly sources without replacing the installed SHA pin.
The selected R277 generation was reproducible, and the extracted binary
passed the 3,108-case opt-in DCE differential suite again.
The sealed final archive was regenerated after adding this verification record
and reaudited. These are local, **unsigned** consistency checks, not an
independent software supply-chain signature.
