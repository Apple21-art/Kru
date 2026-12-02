# Native cyclic call inlining

On the scalar multi-function route the compiler verifies the original caller before inspecting its direct calls. For each reachable call block, a worklist search checks whether a successor path leads back to that same block. Decisions are cached by block for that function. A cycle may have multiple entries. Membership in a cycle does not measure how frequently it runs.

## Selection limits

A candidate is a scalar leaf with at most 24 raw records, one final return and a straight-line body. The permitted instructions cover the two literal forms, copies, integer arithmetic and bitwise operations, signed and unsigned comparisons, checked shifts and byte input/output. Parameters and results use the scalar i32, u32, i64 and u64 tags. The module format supports up to 16 parameters. A branch, nested call, or earlier return leaves the ordinary call in place. The caller can gain at most 64 normalized records, with ceilings of 1,024 normalized records and 256 virtual registers. Each clone consumes a private bank sized to the callee's declared register count.

Each argument moves into its private formal before any instruction in the clone executes. Writing a formal cannot overwrite the caller's argument. The final return becomes a typed copy into the original destination. Branch targets in the caller are rebased to the first instruction of each original call bundle. The compiler rebuilds SSA and verifies the expanded caller before running the usual optimization, allocation and code emission passes. The ordinary per-function pass still checks the callee, including functions whose separately emitted bodies ultimately disappear.

## ELF layout and audit outputs

All function bodies first receive positions in directory order. After the last verified function, the linker omits a non-entry body if at least one call to it was inlined and no remaining call or sibling jump targets it. Originally unreferenced functions retain their bodies. The linker moves retained bytes forward, discards relocation sites in omitted ranges, rebases the other relocation sites and patches direct calls, sibling jumps and shared I/O helper references against the final layout. Internal branches move with their containing function.

The public SSA, allocation and loop reports retain every function directory entry. The ELF can omit the standalone machine code. If accumulated output for the requested mode exceeds 8 MiB after any expansion, the compiler reports the limit on stderr and retries the module once with the original calls. If that output also exceeds the limit, compilation fails before publication. A large SSA report may require this retry even when an ELF for the same input fits with inlining.

## Current boundaries

The pass acts on the Linux x86-64 scalar module route. The broader ownership, aggregate, floating-point, unwind and source-debug requirements remain open for this backend. General multi-block inlining, profile-guided profitability, and interprocedural constant specialization are outside this pass. The historical production paths remain available.
