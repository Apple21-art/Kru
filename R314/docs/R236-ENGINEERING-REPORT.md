# Kru R236 — Verified native byte-expression SIMD expansion

**Release date:** 2026-11-16  
**Base:** Kru R235 native working kit  
**Status:** Built and standard-release-tested; not a finished general SSA auto-vectorizer or Kru 1.0.

## Scope and architectural changes

The R235 native vectorizer already recognized guarded byte fills, copies, and
sums. R236 adds verified *post-typed-Machine* recognition of one-byte-load,
one-byte-store expression loops, with one or two `AND32`, `XOR32`, or `OR32`
operations and loop-invariant i32 mask values. In the two-ALU case, the backend
checks the extra ALU and its dataflow, then supplies a synthetic private store
witness to the existing one-ALU recognizer. No source Machine record changes.
The emitted program uses two independent SSE2 mask broadcasts (`xmm7` and
`xmm6`), vectorizing 32 bytes per full iteration and running the ordinary
checked scalar tail afterward. The direct byte-map recognizer supports
runtime and in-range inline-literal masks; the two-ALU path currently needs
two loop-invariant runtime mask values (inline-literal chains are not handled).

The ten-live-record scanner had allocated space for only nine pointers.
`r230_vec_records` now reserves **80 bytes**. A ten-entry scan can no longer
write past the declared buffer into the alignment padding before the next
object.

### Proof/fallback contract

- Verified signed induction, +1 stride, 9/10 live records, single-entry
  backedge, no alternate entries, no escaping scratch results.
- For two-node DAGs, confirm the actual store reads the second ALU output,
  both operands have the right types, and the second mask is invariant.
- Before SIMD: check nonnegative start, at least 32 iterations, both source
  and destination descriptors, full extent, byte-range masks and harmful
  overlap direction. Rejected cases use source-order scalar code.
- Byte-wise bitwise ops cannot overflow their byte result when masks are
  within 0..255, so no per-lane saturating/trapping arithmetic is needed.
- Native baseline SSE2 only; no AVX requirement. The existing capacity is
  still 64 independent recognized loop candidates per function.
- i64-indexed `get64`/`set64` expression loops have a verified SIMD case;
  i64 direct bracket indexing is not supported by this source parser.

Source: `compiler/machine/wide230_vector.S`. Tests:
`tests/r236_native_byte_maps.py` and `tests/r236_native_chain_maps.py`.

## Correctness and validation

| Check | Result |
|---|---|
| R236 one-node SIMD instruction plus scalar differential | 7,892 matched |
| R236 two-node SIMD instruction plus scalar differential | 7,728 matched |
| Older R230–R235 native release suites | Passed |
| Typed SSA scaling and SysV f64 ABI | Passed |
| Native owned-parameter move/cleanup test | 272 checks passed |
| Raw Machine CFG oracle | 2,500 examples passed |
| Ownership/overlapping-buffer oracle | 2,800 cases passed |
| Generated CFG-lowering oracle | 768 generated examples passed |
| R235 exact output comparison on arithmetic-only allocator stress | 16 ELF pairs identical |
| R219 observable runtime parity for same allocator stress | 16 pairs matched |
| Native baseline ISA disassembly check | Passed |
| Multi-generation QEMU execution | **Not run** (QEMU absent) |

**Inherited test caveat:** The R220 allocator differential script demands
byte-identical ELF output against R219 except for a stack-page probe. It did
not complete successfully under R236: case `22/debug` reports an unexplained
ELF difference. Recompiling that exact fixture with the original R235 binary
produces an **identical executable to R236**, while both differ from R219.
This is therefore an inherited mismatch in that script's strict byte-output
contract, not evidence that R236 newly changed this debug output. The separate
`tests/r236_allocator_compat.py` checks exact R235 output and R219 observable
runtime parity instead. The original strict R220 test is left intact.
No uncompleted test is represented as passed. The combined
`R236_DEEP=1` release invocation exceeded this environment's execution
window after finishing the allocator compatibility and raw CFG oracle;
the memory and CFG-lowering oracles listed above were completed independently.

## Reproducible performance

Program: `benchmarks/r236/chain_4m.kru`, a checked 4,000,000-byte XOR+AND
map with separate buffers; 40 measured generated-program executions and five
warmups, shuffled order. Host: AMD EPYC 9V74. Medians **include process launch**.

| | R235 | R236 |
|---|---:|---:|
| Median wall time | 15.181 ms | 3.009 ms |
| Generated executable bytes | 1,380 | 1,706 |
| Compiler executable bytes | 94,928 | 99,024 |
| Compiler text bytes | 87,352 | 89,750 |

**Specific map throughput speedup: 5.04×.** This is one favorable workload,
not a generalized speedup claim. Generated ELF size is about 24% larger
because it includes the guarded SSE2 prefix. In three runs compiling this
small benchmark, `/usr/bin/time` reported 640 KiB peak compiler RSS for both
R235 and R236; this does not establish a general memory high-water mark.
The compiler's `.bss` grows by 1,616 bytes in this release.

Raw timing samples and the measurement script are in `benchmarks/r236/`.

## Rebuild and verification

```
sh tools/development/rebuild_r236_native.sh
R236_DEEP=1 sh tools/development/rebuild_r236_native.sh
python3 benchmarks/r236/measure.py
```

The production compiler is handwritten x86-64 assembly, assembled/linked with
GNU binutils; Python appears only in offline test/benchmark tools. The CLI
runs an integrity-pinned backend. Output examples remain standalone ELF
executables and require no C, LLVM, Python, GC or VM.

## Outstanding design work

This is not general SSA auto-vectorization: arbitrary expression DAGs, multiple
memory loads, alias and dependence graphs, mixed-width vector IR, integer
trapping arithmetic, floating-point lane semantics, predication, loop-carried
recurrences, non-unit strides, nested or irregular CFGs, and target-specific
multiversioning remain unsupported. The compiler's general register allocator,
full-language SSA coverage, ownership architecture, and ABI support also remain
broader ongoing goals. They are not claimed as completed in R236.
