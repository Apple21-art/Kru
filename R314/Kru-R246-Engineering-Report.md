# Kru R246 Engineering Report — Executable 32-bit Machine IR, Verified Subset

**Date:** 16 November 2026  
**Starting artifact:** Kru R245 Native Working Kit  
**Production compiler:** freestanding GNU x86-64 assembly, Linux syscalls only  
**Status:** verified incremental release. **Not complete wide full-language codegen or Kru 1.0.**

## Executive result

R245 could inspect IR32 packets with hundreds of thousands of Machine records
but could not **lower** them. R246 now has a completely native lowering path
for a strictly validated integer subset. Programs with **1,000,001 Machine
records and 1,000,005 declared virtual-register slots** have been compiled
into runnable Linux ELF files under an explicit expanded resource profile.
The million-record witness was a dependent arithmetic chain, not a metadata
inspection or a program full of instructions eliminated as dead.

This does *not* mean the legacy 16-bit backend has been fully migrated.
Programs outside the R246 wide subset still use the R245 legacy compiler,
which retains its 32,767-record-per-function / 65,535-total-record wire
constraints. Unsupported wide packets are rejected rather than truncated.

## Implementation

| Area | Actual change |
|---|---|
| Native IR32 emitter | `compiler/machine/wide246_native_ir32.S`, native integer codegen direct from 20-byte records |
| Values | Full u32 IDs, i32/i64 type checking, compile-time must-defined bitmap, demand-mapped target register store |
| Arithmetic | Constant, copy, add, sub, mul, 32/64-bit AND/XOR/OR, i64 upper constant |
| Control flow | u32 target branch and jump relocations, forward/backward execution, conservative preheader initialization guarantee |
| Public CLI | `kru wide-native`; `kru wide-build` auto-route for over-65,535-record packets |
| Safety | Strict preflight, bounded output, reserved-field checks, type consistency, packet-length checks, atomic-after-validation output publishing |
| Rebuild | `tools/development/rebuild_r246.sh`, explicit source/output and other inherited budgets, pinned CLI SHA-256 |
| Tests | `tests/r246/test_wide_native.py`; inherited R245 structural tests updated for now-supported valid packets |

The new executable makes a single `mmap` for its virtual-register storage,
allocating physical pages only when used. The compiler maps its temporary
must-defined and branch-relocation tables on demand. The new path has no
libc/LLVM/C/Python dependency at execution or compilation time.

### Correctness and safety boundary

The strict native path permits one zero-argument main function returning i32
or i64, with supported scalar integer record opcodes. Every read before the
first branch must be preceded by a definition. After a branch is encountered,
any subsequent read must refer to a slot **already initialized in the
unconditional preheader**. This conservative restriction permits in-place
loop counters and accumulators while refusing arbitrary SSA/PHI graphs it
cannot yet prove. The final record must be a return. Branch targets must be
valid u32 record indices. It has no general wide call/FFI, float or vector
lowering. Full instruction details: `compiler/machine/WIDE246.md`.

## Measured performance and resources

Single Linux AMD EPYC 9V74 virtual-CPU environment. No CPU-specific vector
instructions were emitted by the R246 wide subset. All compile times below
include launching the compiler and writing the executable.

| Measured operation | Observation |
|---|---:|
| R245 tiny native source compile, median of 50 | 0.542 ms |
| R246 tiny native source compile, median of 50 | 0.492 ms |
| R246 100,000-dependent-addition IR32 compile, median of 50 | 3.616 ms |
| R246 100K compiled executable size | 2,400,317 bytes |
| R246 100K sampled peak compiler RSS | 4,864 KiB |
| R246 1,000,001-record IR32 input size | 21,000,095 bytes |
| R246 1M compiled executable size | 24,000,317 bytes |
| R246 1M compile time (one run; input=32 MiB, output=32 MiB) | 0.144 seconds |
| R246 1M sampled peak compiler RSS | 48,768 KiB |
| R246 1M native execution wall time (one run, including `/usr/bin/time`) | 0.020 seconds |
| R246 1M sampled peak execution RSS | 31,232 KiB |
| Native compiler on-disk size, R245 → R246 | 103,120 → 107,216 bytes |
| Public native CLI, R245 → R246 | 44,632 → 44,768 bytes |

Tiny compile differences can be scheduling noise, not a proven general
speedup. R245 **cannot** run the 100K native IR32 chain; there is no runtime
speedup comparison to R245 for it. For 1M, these are one-shot measurements,
not medians. Million-record build used the explicit expanded profile, then
restored the default **4 MiB input / 8 MiB output** profile. The 1M test
was executed against the expanded built compiler, not the shipped small-budget
binary.

These generated ELF sizes reflect a deliberate simple scalar implementation:
there is not yet wide dead-code elimination, frame coalescing, vectorization,
or a general allocator. It would be wrong to claim these larger binaries are
optimal.

## Verification completed

- 500 deterministic randomized i32/i64 expression executions, including
  true u32 register IDs over 70K and arithmetic overflow.
- 96 randomized native integer-loop executions, both widths.
- 65,537-, 70,001-, 100,001-, and 150,001-record executable programs.
- A separate 100,000-step **dependent** integer computation.
- Backward loops and forward conditional branches at indices greater than 65K.
- 18 malformed/unsupported packets rejected with no executable published.
- R245 wide structural inspection: 150K records, up to 220K declared register
  tags, 23 targeted malformed structures, 128 bit-flip cases.
- R244 wide CFG: 43 groups; allocator compatibility: 16 byte parity + 16
  runtime parity comparisons.
- R243 native record scaling: 19 groups; R242 IR32 import/export round trips,
  metadata checks and 229 malformed/mutation checks.
- R236/R237 SIMD: 7,892 + 7,728 + 25,557 + 2,652 = **43,829**
  optimized-versus-scalar comparisons.
- R205 SysV f64 ABI: 64 checks; R228 CFG: 768 generated comparisons;
  R228 ownership/view memory oracle: 2,800 executions.

Clean-extraction archive checks and manifest counts are recorded in the
release packaging output and should not be inferred from source-test counts.

## Remaining blockers — not completed by R246

1. **Full-wide verifier, optimizer and allocator:** no general u32 SSA/PHI,
   effect ordering, general spilled GPR/XMM allocation or full typed HIR
   lowering in the wide path; legacy backend retains 16-bit internal limits.
2. **Full-language source scalability:** raw IR32 scales, but Kru's source
   frontend still imposes independent limits and does not emit 1M-record
   `KRMIR242` from normal Kru source.
3. **ABI and effects:** no wide native function calls, recursion, aggregates,
   FFI, ownership, memory or float opcodes, debug info or dynamic linking
   on this new path. Existing narrower implementations remain available.
4. **Performance:** no general typed SLP, FMV, cache-aware non-temporal
   stores, prefetching, FMA, or holistic profitability model here.
5. **Platforms:** only Linux x86-64; no ARM64, GPU, graphics/audio/networking
   completeness, crypto completion, Kru self-hosting or 186-generation bootstrap.

**Next work** must migrate the main typed HIR/SSA and backend consumers to
u32 identities, then merge the narrow/full-language and wide/subset paths
behind one verifier/allocator, followed by FMV and performance benchmarks.
