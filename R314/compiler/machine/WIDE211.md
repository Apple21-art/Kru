# R211 — Worklist verifier and width-adaptive must-defined analysis

**Implemented in the freestanding assembly-native `kru-wide180` compiler.**
R211 changes compiler-side verification only, not the typed Machine wire format,
source syntax, executable ABI, emitted code, or baseline CPU requirement.

## Before and after

The R210 gate reserved 2,048 bytes per IN and OUT row regardless of a function's
actual tracked-value count, and repeatedly scanned every reachable record until
all OUT sets converged. It also scanned the whole function in repeated passes
for reachable-control-flow discovery. This was safe under R210 limits but costly
for large functions with few simultaneous value IDs or sparse CFG changes.

R211 implements three coupled changes in `wide179_verify.S`:

1. The dense raw-value count is already created by `wide182_verify_input`
   **before** this gate. The row width is now `8 * max(1,ceil(slot_count/64))`
   bytes. For 64 tracked values it is 8 bytes, rather than 2,048; for 16,384
   it remains 2,048. All row offsets, IN/OUT bitset intersections, transfers,
   comparisons, and assignment reads use that same width.
2. The `mmap` high-water arena uses required **bytes**, not record count. The
   layout can change from function to function; on every entry the OUT base is
   recalculated from the current function length and row width. Only if the
   requested total exceeds the current mapping is the old arena unmapped and
   a new one allocated. The existing kernel error path rejects on failure.
3. A bounded FIFO runs two passes: exact reachability over two outgoing edges
   per record, then a must-defined worklist. The latter initially processes
   every reachable record to initialize all IN locations, but thereafter
   **only successors of an actually changed OUT set** are enqueued. This uses
   a unique-in-queue bitmap and a queue whose capacity is the record bound.
   It is a monotone must-analysis starting from TOP, not an SSA algorithm.

### Invariants

- A full typed Machine packet is still validated before optimization, even
  if later passes prune or fold the value. The analysis respects path joins,
  backedges, self loops, shadowed branch variables, and formal parameters.
- `v179_queue_push` rejects invalid indices; 65,535 marks no edge. Enqueue
  uniqueness prevents the queue from exceeding the function's record count.
- The bitset remains 64-bit word-aligned; unused high bits are TOP and cannot
  turn an undefined actual value into a defined value.
- The solver's transfer function changes an OUT set only by removing facts
  (plus the destination fact), so re-queueing successors eventually reaches
  the must-defined fixed point without the old full-scan round limit.
- The allocator and emitted ELF are unchanged. No compiler analysis state is
  published to generated programs, and no C/Python/LLVM runtime is used.

## Verification

`sh tools/development/rebuild_r211_native.sh`

`KRU_R210_REF=/path/to/pristine/R210/kru-wide180 sh tests/r211/native_worklist_verifier.sh`

The primary focused suite runs 42 checks. With the optional R210 reference,
its 122 checks also compare exit status, stdout and **generated ELF bytes** on
five fixtures in four modes. `tests/r211/branch_fuzz_differential.sh` adds
256 standalone checks or 768 with the reference, including 128 deterministic
reference-identical ELFs across 64 branch/loop programs in two build modes. The complete R210-to-R180 suites and native
bootstrap are run by the full rebuild script. See `docs/R211-ENGINEERING-REPORT.md`
for benchmarks and limitations.

## Not addressed

This pass does **not** implement general HIR/SSA, block parameters, unrestricted
register allocation/spilling, ownership-safe buffer freeing, aggregate/external
SysV FFI, all IEEE-754 semantics, deterministic math libraries, or non-x86 CPU
backends. The 16,383-record and 16,384-value bounds remain hard limits.
