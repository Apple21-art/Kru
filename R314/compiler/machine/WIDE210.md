# R210: bounded capacity scaling and demand-mapped must-definite-assignment verifier

## Status and scope

Implemented in the freestanding assembly-native `kru-wide180` compiler; no new
source syntax, Machine packet encoding, runtime library, host compiler or
x86-64 instruction-set requirement. Full-language unification and general
ownership, FFI, and platform portability remain outside this release.

## Contract

| Capacity | Before (R209) | R210 |
|---|---:|---:|
| Records in a single wide Machine function | 4,095 | 16,383 |
| Distinct (dense) typed virtual values admitted per function | 8,192 | 16,384 |
| Source record scratch | 4,095 x 12 bytes | 16,383 x 12 bytes |
| Verifier tracked values per IN/OUT row | 8,192 | 16,384 |
| Reachability and predecessor adjacency rows | 4,096 | 16,384 |
| Sparse predecessor edges per function | 8,192 | 32,766 |
| Native source break/continue patch slots | 4,095 | 16,383 |
| Interval-sort bucket entries | 4,097 | 16,384 |
| Optimizer reachable-record work queue | 4,095 | 16,383 |

The Machine instruction record is still 12 bytes, its virtual register ID
is still a 16-bit integer, and the total module retains the 65,535-record
wire-format limit. Formal function arguments are still at most 16. The
compiler's bounded `MAX_OUTPUT` remains 8 MiB. Inputs that do not satisfy
these and other validation bounds reject rather than overflowing arrays.

## New allocator for analysis matrices

R209 reserved two `4095 x 1024`-byte verifier dataflow matrices in BSS, even
though small functions required only a handful of rows. R210 removes them
from fixed BSS. `v179_reserve_rows` maps two contiguous IN/OUT matrices using
a raw `mmap(2)` syscall, sized to `function_records * 2048 * 2` bytes. Each
row now holds 16,384 bits. The allocation grows only when a later function
requires more rows; it reuses the previous maximum and unmaps the previous
mapping after a successful replacement. Failure to map/unmap rejects the
compile. The operating system reclaims the final arena upon compiler exit.

The verifier initializes only `function_records` rows on each function, while
keeping the original convergence gate for fixed-point must-defined analysis.
There is no dynamic allocation added to generated Kru programs, and no
libc/runtime dependency. A function at the new record bound can require
approximately 64 MiB of verifier row memory plus metadata. This is not a
claim that compilation has bounded low resident memory regardless of input.

## Architectural correction found through stress testing

Initially raising the parser and verifier record bounds produced a SIGSEGV in
`patch_all` when compiling a ~5,700-record function. The overwritten pointer
was `root_call_patch`. A native instruction-level failure trace located a
write beyond `r199_bucket`: R199's stable interval-order counting sort used
the **function instruction count + 1** as its bucket count, but the table had
still been sized to 4,097 entries. This could overwrite the adjacent trap
and root call patch state once the frontend accepted larger functions.

R210 resizes the bucket to 16,384 entries and expands every interacting
record-count table: source CFG fixups, pruning queue, predecessor adjacency,
loop-edge closure tables, debug source lines, and verifier successors.
The R194/R195/R196 stack and GPR selection tables and the R179 must-defined
bitsets are increased together to track 16,384 values. These are capacity
changes, **not** unrestricted register allocation or a new SSA algorithm.

## Reproduction

From the release root:

```
sh tests/r210/native_scaling.sh
sh tools/development/rebuild_r210_native.sh
./kru verify
./kru bootstrap
```

The new test generates real large `.kru` inputs, runs native ELFs in four
build modes, validates a growing multi-function verifier arena, exercises a
large backward control-flow edge, checks both debug sections, and verifies
failure without publishing an ELF beyond capacity. The R184 inherited test's
legacy over-limit sentinel is preserved, with an opt-in R210-specific larger
fixture to reflect the expanded supported source size.

## Current limits

- This is still a **bounded** compiler (16,383 records per function and
  16,384 unique value slots) with a 65,535-record module protocol.
- Linear, per-function fixed-point must-defined analysis is not sparse SSA;
  very large CFGs may be computationally expensive. The existing convergence
  gate is retained and fails closed.
- No general reclaimable buffer ownership, aggregate/extern FFI, fully
  general register allocation, automatic SIMD, or other platform backend.
- CPUID dispatch remains a selective x86-64 optimization; cross-generation
  QEMU tests are not newly claimed for R210.
