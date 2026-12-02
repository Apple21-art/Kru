# Kru R272 — Native Adapter and Release Transaction Hardening

**Date:** 2026-11-17  
**Base:** Kru R271 compact/full native compiler working kits  
**Status:** Verified incremental native safety release. **Not Kru v1, not SSA multi-result parity.**

## Executive summary

R272 directly changes the assembly-native source-to-IR32 adapter and its
native build/release process. It does **not** claim to finish the sizable
outstanding architectural backlog. The mature `kru build` remains intact; the
retirement gate exits 1 intentionally.

### 1. Source-origin adapter directory proof

`compiler/machine/wide271_source_adapter.S` now checks the parser-owned
`ws185_first[]` / `ws185_count[]` function directory before installing any
first/end ranges for the IR32 exporter. Each function must have a nonempty
record interval, each start must equal the previous interval's end, additions
must not overflow, cumulative ends cannot exceed the declared record count,
and the final end must equal the total count. Source packet header, type-table,
string trailer and sentinel checks from R271 remain. A separately validated
direct-IR32 packet still has to pass the full native typed/CFG/return verifier
before output publication.

A new assembler-only fault injection suite deliberately corrupts the
function record directory in five ways: gap, overlap, empty interval, overrun,
and incomplete tail. All five generated compilers reject the source without
publishing an executable. The symbols are **not enabled** in release binaries.

### 2. Rebuild safety and SHA-256 pin dependency

`tools/development/rebuild_r272.sh` stages both the native backend and the
public native CLI before publication. A real integration hazard was found:
the public CLI embeds the backend's 32-byte SHA-256 digest **at assembly time**.
Building a new CLI against the old pin makes an otherwise successful rebuild
fail verification at runtime. R272 first builds a candidate backend, computes
its digest, temporarily stages the digest during CLI assembly, restores the
installed pin, and executes candidate scalar and nominal-pair smoke programs.

Seed hex chunks, public CLI hash metadata, and resource-profile metadata are
also prepared before publication. The release builder backs up the installed
binaries and all metadata that it will change, and restores them if an
ordinary publish step fails. Three independent fault injections were run:

| Injection | Expected exit | Verified result |
|---|---:|---|
| Before publication | 77 | Images and metadata unchanged |
| After backend install | 78 | Old backend and CLI restored, metadata unchanged |
| After metadata publication | 79 | Binaries and metadata restored |

**Boundary:** This is tested rollback of ordinary errors. It does not promise
multi-file atomicity against concurrent readers, sudden power loss, or SIGKILL.
The production compiler/runtime remains freestanding assembly/machine code;
Python is used for development tests and packaging only.

### 3. Test evidence (current R272 build)

- **605 assertions** in the new pair-source adapter test, including 64
  separately generated two-field returns compiled under both adaptive and
  forced-baseline policies and 5 separate fault-injection assembler builds.
- **Three staged-rebuild interruption scenarios** passed, byte-for-byte
  comparing installed CLI, backend, binary pin, source seed chunks and metadata.
- **All 35 inherited R242–R271 Python regression scripts passed** in split
  runs. That includes R271's 2,255 pair-source checks, R270's 1,291 raw IR32
  pair-return checks, R255's 1,020 CPU dispatch checks, R256's 811 AVX/buffer
  tests, the multi-capacity SSA/CFG tests, the IEEE cases, the aggregate
  source tests, and R253's 3,200 mutated IR32 packets (**0 observed compiler
  crashes/timeouts in that corpus**).
- The versioned R272 retirement gate executes the R271 and R272 source tests,
  demonstrates a valid native two-field return and the two genuine unsupported
  witnesses, and exits **1**, intentionally blocking legacy removal.

Passing these checks is evidence for the covered behavior, **not** a proof
that every malformed packet, CPU generation, ownership edge case, or complete
Kru program is safe.

### 4. Paired compilation measurement

Untouched R271 binaries were extracted from the original compact R271 ZIP.
R272 binaries were rebuilt from the modified assembly. For each source,
45 measured interleaved runs per compiler followed five warmup pairs. Every
output was recreated from scratch. On this host:

| Program | R271 median | R272 median | ELF bytes | Compatibility |
|---|---:|---:|---:|---|
| Tiny scalar | 0.819 ms | 0.696 ms | 347 | Byte-identical |
| Two-field return | 0.636 ms | 0.653 ms | 437 | Byte-identical |
| Returned struct parameter | 0.670 ms | 0.613 ms | 549 | Byte-identical |
| Conditional two-field return | 0.658 ms | 0.674 ms | 547 | Byte-identical |

Variability and tiny sample sizes prevent a reliable speedup claim. The
native compiler on disk remains **135,888 bytes**. The public R272 CLI is
**44,920 bytes** due to changed version text; no runtime allocation or
simd-dispatch policy changed. These are not general system-RAM or throughput
measurements.

### 5. Still unimplemented and blocked

The main architectural gaps persist:

- Source multi-result value/effect HIR/SSA and aggregate-aware PHI/lowering,
  beyond the existing typed direct-IR32 two-register return ABI.
- Three-or-more-field, nested, ownership-bearing, and memory-result returns;
  full external System V classification, aggregate FFI calling and returns.
- 32-bit source/CFG record IDs to remove the 32,767-record function ceiling,
  plus coherent verifier/arena/instruction-transport conversion.
- General physical-register allocation and spilling, complete owner cleanup
  and unwind parity, and fully verified DWARF/ABI behavior.
- General auto-vectorization and unrolling with correct profitability models;
  real cross-generation QEMU tests including OS XSTATE/AVX conditions.
- Native self-hosting/bootstrap proof and full-language regression parity.

**Do not remove the mature compiler.** The intended end state remains one
native production backend, but R272 does not yet satisfy the retirement gate.

### 6. Rebuild and verification

```sh
sh tools/development/rebuild_r272.sh
python3 tests/r272/test_pair_adapter_contract.py
python3 tests/r272/test_rebuild_transaction.py
python3 tests/r271/test_pair_source.py
python3 tests/r270/test_pair_return_ir32.py
python3 tools/development/r272_retirement_gate.py # intentional exit 1
```

The full and compact archives contain 5,139 and 996 verified SHA-256
manifest entries respectively. Counts and selected test results are recorded
in the packaged `Kru-R272-Verification.json`.
