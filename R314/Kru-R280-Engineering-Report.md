# Kru R280 — SSA-to-Machine PHI edge extraction and native scheduling bridge

**2026-11-18 | Experimental native development, not Kru v1**

## Main result

R280 connects the native R275/R276 multi-result SSA32 verifier to R279's native parallel-copy scheduler for the first time. The new opt-in `ssa-edge-native` command exports real, predecessor-specific PHI source and destination SSA identities, including backedges and critical-edge markers, after the compiler's independent IR32 and SSA proofs. The new first-party `kru-phi-edge-lower` program selects one real CFG edge and schedules the simultaneous copies in native x86-64 assembly. No C, LLVM, Python, VM or GC is involved in either production executable.

This is a **planning path**, not a physical-register allocator or a full direct SSA-to-Machine backend. The mature IR32 emitter still generates the ELF; no PHI transfers are inserted into the executable yet. Every `ssa-edge-native` output ELF remains byte-identical to the mature `wide-native` output on accepted fixtures. Other user-visible compile modes remain unchanged.

## Integrated design

1. Source IR32 is checked for types, function signatures, definite assignment, paired call/capture adjacency and supported operations.
2. R275 DAG or R276 loop SSA32 produces per-record independently numbered definitions, PHIs, predecessor lists and typed outgoing state.
3. R280 extracts each verified SSA PHI's incoming edge, outputting records `(fn, pred, succ, split, dst, src, bank)` with real 32-bit SSA IDs. It marks critical edges that would require physical split blocks.
4. R280's native PHI edge lowerer selects an edge from `KSED280!` and reuses the R279 native reverse-dependency scheduler for swaps, fanout and copy cycles. Output is `KPMV279!` ordered location transfers.
5. **Still outstanding:** physical register allocation, spill-slot frame layout, actual critical-edge creation in Machine CFG, insertion of these moves into the emitted instruction stream, interference/liveness updates, call-clobber and ABI tests.

`compiler/machine/WIDE280.md` specifies the byte formats and strict boundaries. R280's export is capped at 4,096 PHI edge copies for an entire invocation, with the inherited 16-predecessor limit per join; exceeding the cap rejects compilation rather than truncating identities. The R279 standalone copy scheduler remains bit-for-bit unchanged.

## Test evidence

| Test | Result |
|---|---:|
| Independent R280 source-PHI → native scheduler oracle | 17,470 assertions passed |
| Source fixtures in that test | 60 distinct correct-result integer programs, plus one isolated known-defect FP fixture |
| Stress input | 4,096-copy 32-bit identity cycle, passed |
| Inherited R242–R271 regression scripts | 35/35 passed |
| R276 cyclic SSA differential | 1,296 passed |
| R277 SSA DCE differential | 3,108 passed |
| R278 forward SSA DCE differential | 747 passed |
| R279 native parallel-copy suite | 187,135 assertions passed |
| R280 release generation/rollback | 37 assertions passed |
| Shared writer lock, all rebuild entrypoints | 89 protected |
| R279 standalone scheduler binary | SHA-256 byte-identical |

**Independent clean-extraction audit:** 5,259 regular-file hashes, 478 symbolic links and 93 native pin/inventory references verified. All four native executables rebuilt successfully from extracted sources, the 17,470-check R280 integration oracle passed again, and the archive passed ZIP integrity testing.

Release integrity still uses unsigned SHA-256 manifests and symlink inventories; this is local consistency, not independently signed provenance or power-loss/fsync durability. The versioned publisher still selects a complete generation with one same-filesystem pointer rename and preserves old pinned readers. Root migration remains offline-only.

## Known pre-existing correctness defect (unresolved)

I independently tested this program class: a local `f64` initialized to 4 and reassigned to 8 under `if n>0`, then returned as part of a two-field struct. The return comparison should produce a final exit status of **8**, but both the R279 inherited `wide-native` emission and R280's `ssa-edge-native` give **7**. The new exporter correctly labels the f64 PHI as XMM bank 2, but does not repair the emitted code. The test records this as a known baseline failure, **not a passing floating-point case**. This bug must be fixed before full FP-semantic/ABI parity or retiring the mature backend can be claimed.

## Performance scope

Measured median end-to-end child process latency on this host, 60 runs per command, compiled ELF output included:

| Fixture | R276/R279 `ssa-pair-native` | R280 `ssa-edge-native` | Native edge scheduler |
|---|---:|---:|---:|
| Critical join | 0.804 ms | 0.740 ms | 0.263 ms |
| Loop PHI | 0.691 ms | 0.700 ms | 0.242 ms |

These values are noisy whole-process measurements and **do not demonstrate faster Kru-generated code**. The new scheduler measures an additional process rather than integrated in-compiler lowering. Full machine-code performance, allocation quality, peak RSS and cross-generation QEMU parity have not been established.

## Usage

```sh
sh tools/development/rebuild_r280.sh
./.kru-current/kru ssa-edge-native example.kru example.elf > edges.ksed
./.kru-current/kru-phi-edge-lower 0 < edges.ksed > first-edge.kpmv
python3 tests/r280/test_ssa_edge_pipeline.py  # offline test only
./kru verify
```

## Next hard gates

- Use live SSA ranges, type banks and call positions to allocate *real* GPR/XMM physical registers plus spill slots and reserved scratch.
- Rewrite Machine CFG to split critical edges and lower PHIs, with parallel-copy scheduling inserted on exactly the predecessor edge and updated branch relocations.
- Differential-test ELF runtime semantics (including float joins and call-heavy loops), ABI preservation, ownership/error effects, debug locations, generated-code speed/size and multi-CPU/QEMU dispatch.
- Only after replacement parity and reproducible bootstrap should production `build` move away from the inherited emitter; do **not** remove it beforehand.

**Legacy retirement: blocked. Kru v1: incomplete.**
