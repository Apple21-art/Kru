# R166 Montgomery mutation lowering diagnostic

The failing source and a matched sign-restored control are
`build/mont-budget-simple.kru` and `build/mont-budget-simple-control.kru`.
Each contains 14 straight-line calls to the same small function. Use
`./kru typed-ssa SOURCE OUTPUT` followed by `./kru ssa-machine OUTPUT MACHINE`,
or call `./kru fast-build SOURCE EXECUTABLE`. Both sources produce HIR and SSA.
Only the control produces Machine IR and a fast-build executable.

The actual rejection is `low_temp_check` in `compiler/ssa/ssa37.S`, where
the Machine virtual-register requirement must be at most 254. A diagnostic
copy of the SSA stage prints the computed requirement just before the
comparison. For the original flat source, optimized `pow` has 288 HIR
records and seven CALL records. Its Machine requirement is 257, consisting
of 253 allocated virtual-register slots and four scratch slots. Restoring
the sign yields 281 HIR records, eight calls and 254 required slots, with
250 allocated and four scratch. The smaller fixture needs 258 slots when
the sign is removed and 246 slots when it is restored.

Both simple fixtures initially have 14 CALLs and 88 records in `work`.
The shorter mutated callee admits eleven clones, leaving three calls and
297 records. The longer control admits nine clones, leaving five calls and
277 records. Inliner preflight checks source HIR register space and record
capacity. Lowering allocates Machine virtual registers for SSA definitions,
PHIs and edge/call scratch independently. With only the `inline_cfg` call
disabled in a scratch copy of the stage, the original mutated HIR serializes
and its SSA lowers successfully with the unmodified release driver. These
results isolate an optimizer-induced capacity rejection. A compiling
arithmetic mutation is needed to exercise the numeric oracle.
