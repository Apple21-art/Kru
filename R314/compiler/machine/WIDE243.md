# Kru R243 — Expanded, verified native Machine lowering

**Status:** verified compatibility upgrade, not a complete 32-bit internal backend or Kru 1.0.

R243 expands the actual freestanding x86-64 assembly compiler's legacy
Machine IR per-function lowering range from **16,383 to 32,767 records**.
The old `KRMAC178` transport still uses 16-bit record positions and virtual
register identifiers, and all functions together still have a **65,535-record**
legacy packet ceiling. The separate `KRMIR242` transport uses 32-bit fields
but is checked and narrowed before invoking this backend.

## Implementation

- Source record staging now reserves enough virtual space for 32,767 records,
  committing 64-KiB blocks on demand.
- Verifier CFG reachability, predecessor lists, queues, branch targets,
  raw/pruned instruction worklists, debug records, SSA record-to-node maps,
  dominance scratch, and SSA-to-Machine data structures were widened together.
- Dense scalar allocation supports up to 32,768 tracked values. Its occupancy
  bitmaps cover 32,768 instruction positions, and its segment tree has 32,768
  leaves plus 32,768 internal nodes (the two regions must stay consistent).
- The SSA dominator data have twice the old virtual capacity; strict memory
  budget accounting conservatively charges page-backed high-water usage of
  the active nine dominator arrays instead of all reserved virtual memory.
- On source programs with >16,383 records containing branches, the default
  source compiler **safely retries through the existing verified legacy CFG
  lowering**. This avoids unsafe wide SSA PHI/copy rewrites. A request for
  `--ssa-cfg` explicitly remains unsupported for such functions and fails
  without publishing a bad executable.
- Imported IR32 packets with branch/loop records use the checked legacy
  verifier and code generator, not the source-only SSA retry machinery.

## Supported tests

`python3 tests/r243/test_wide_native.py` covers straight-line functions from
15,903 to 32,766 records, large branches and loops, debug builds, IR32
export/import and execution, exact resource failures and legacy
compatibility. See `benchmarks/r243/results.json` for raw compiler timings.

A separate workload with two 32,762-record helper functions and `main`
compiled as **65,528 total Machine records**, producing over 500 KiB of
actual generated machine code and executing correctly. This is not evidence
of 32-bit internal value IDs; it fits the old 16-bit packet field range.

## Deliberate limitations

1. **32,767 records per function** and **65,535 total records per packet**
   remain hard format limits. Source local and virtual value counts also have
   independent 16-bit ceilings.
2. General SSA-CFG PHI/copy lowering above 16,383 records is not completed;
   large source CFGs use the verified legacy backend.
3. The broader fixed source string/local budgets, typed HIR/SSA unification,
   full ABI, multi-ISA vectorization, ARM64/GPU, library completeness and
   self-hosting are outside this upgrade.
4. The compiler remains Linux-x86-64, with GNU `as`/`ld` required only for
   building the compiler itself. Generated programs are freestanding ELF.

### Reproduction

```sh
sh tools/development/rebuild_r243.sh
python3 tests/r243/test_wide_native.py
python3 tests/r242/test_ir32_arenas.py
python3 tests/r241_ssa_arena.py
python3 benchmarks/r243/measure.py
./kru build example.kru example.elf
```
