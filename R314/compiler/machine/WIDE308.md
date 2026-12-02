# Bounded integer loop evaluation

On Linux x86-64, the scalar SSA module backend can specialize a non-entry integer function with one argument. A candidate has at most 64 normalized instructions and 64 virtual registers. Argument and result may have different types among i32, u32, i64 and u64. The pass runs after graph validation and the pre-existing whole-function emitters. Explicit stack-only compilation uses ordinary lowering.

## How it works

The native assembly pass first checks the entire normalized register program against its supported operations. These include integer literals, high literals, copies, modular arithmetic, checked shifts, bitwise operations, integer comparisons, branches and returns. Calls, memory traffic and I/O in this program disqualify it. Any earlier inlining has already been checked by the compiler.

Starting at the verified entry, the evaluator simulates inputs 0 through 31. Each run begins with just the parameter initialized. The evaluator checks slot use, truncates every narrow result, and applies the actual shift bounds and branch conditions. If any simulated execution traps, reads an unavailable value or runs out of fuel, code generation continues through the ordinary backend. Across the completed samples, a backedge must execute and the work must reach 512 instruction visits. Each input has a 2,048-step limit. The module shares a 262,144-step budget, including abandoned evaluations.

The compiler packs complete results as unsigned 1-, 2-, 4- or 8-byte elements according to their observed bit patterns. The normal specialization checks the argument at its declared width with an unsigned comparison. This sends all negative signed inputs and all other out-of-range inputs to the original compiled body. The lookup uses a zero-extended index, a RIP-relative table and volatile ABI registers. Copying a function preserves all internal relative offsets.

## When the ordinary body can be removed

The verifier supplies raw read and write slots and canonical SSA constants. An additional scan requires that the parameter slot is never reassigned after binding and that its sole direct read is an AND with a proven constant K in the interval 0 through 31. The two operand orders are equivalent. A second raw read, an unknown mask, a larger mask or a reassignment prevents the proof. For any integer n, the only observable use of its bits then computes n AND K. Replacing n by n AND K leaves that operation and the entire execution identical. Because every possible masked input completed during evaluation, the generated function masks the argument and returns the table element directly. It retains K+1 entries, including unaddressed positions when the mask is sparse.

Adding tables can increase image size. If a module reaches its output limit after selecting a table, the compiler diagnoses the retry and recompiles without tables before trying the earlier recursion and inlining retries. The file is published once after successful assembly. The new full-suite boundary test exercises the real 8 MiB limit and concurrent publishers.

General non-integer code, loops doing observable I/O, arbitrary call graphs, floating point, debug information and cross-architecture lowering remain separate work.
