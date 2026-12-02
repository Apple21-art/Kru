# R286 experimental next-use-aware dual RHS register allocation

The native-assembly `kru-ssa-machine-r286` accepts the unchanged `KCFG284!`
v2 packet, emits a standalone ELF on stdout, and rejects invalid packets with
status 64 without writing partial ELF bytes. It is opt-in and does not modify
the versioned production compiler (`kru build` remains the R284 path).

## Bounded allocation contract

- Integer ALU results use RAX; two immutable integer RHS values may be kept in
  RCX/RDX. `f64` results use XMM0 and RHS values XMM1/XMM2 (baseline SSE2).
- Each predecessor block is analyzed independently; caches are cleared at the
  branch boundary, so no unproved cross-edge residency is assumed.
- One backward pass computes the next RHS use of each SSA value; at every RHS
  miss the cached value with the farthest next use is evicted. Unused values
  are evicted first. This is an exact next-use policy for this two-register
  subset, not a general graph-coloring register allocator.
- Compact 16-bit next-use *instruction positions* are sufficient for 256 ops
  per branch; SSA identity and typed location IDs remain full 32-bit values.
- PHI sources and successor-observed results retain stable spill slots;
  no call ABI, general CFG, ownership, or source-language lowering is claimed.
- Tool is assembled with `as --64` and linked with `ld` into a native ELF.
  There is no C, LLVM, Python or garbage collector in the compiler runtime.

## Rebuild and validate

From extracted kit root:

```sh
sh tools/experimental/r286/run_regressions.sh
```

The validation script rebuilds the R286 assembly executable, runs the R284
Machine-SSA regression, two R285 execution regressions against R286, the R286
independent oracle, then the selected-generation file/hash audit. Python is
used only to run tests, not by the native compiler.

Optional local latency measurement:

```sh
python3 tools/experimental/r286/benchmark_dual_rhs.py
```

Check `Kru-R286-Engineering-Report.md` for actual results and remaining gates.
