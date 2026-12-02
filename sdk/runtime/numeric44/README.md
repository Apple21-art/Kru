# R44 — checked numerical array spans and 2D broadcasting

R44 extends the existing **R42 + R43** first-party x86-64 Linux kernel object. The
normal Kru compiler (`.kru` -> HIR -> SSA -> Machine IR) is **not changed**; the
numerical object is an experimental SysV native ABI, not new Kru syntax.

## Use

```sh
./kru native-bootstrap
./kru numeric44-object build/libkru_numeric44.o
./kru numeric44-test
```

`numeric44-object` reconstructs a fixed relocatable ELF from R0 and R2
machine-byte images; both must have identical bytes and match an exact SHA-256.
It uses **no C, GNU assembler, linker, LLVM, Python or NumPy** at execution.
`numeric44-test` is optional and *does* use the host assembler/linker, GCC and
Python/NumPy as independent oracles.

The native ABI declarations are in `include/kru_numeric44.h` (which includes
R43/R42). Previous R41–R43 binaries and API calls are retained unmodified.

## What changed from R43.1

- All six 1-D multicore APIs now check pointer+length overflow and scalar
  result-pointer wrap before kernel invocation or worker creation.
- Elementwise output ranges that partially overlap either input are rejected
  with `-1`, preserving all data. Exact `out==a` and `out==b` aliases remain
  supported. The two read-only inputs may overlap each other.
- Two new 2-D f64 entrypoints:
  `kru_f64_add_broadcast2_mt(out,a,b,threads)` and
  `kru_f64_mul_broadcast2_mt(...)`, using `KruF64View2` descriptors.
  Contiguous same-shape cases use existing automatically dispatched R44
  multicore SIMD; singleton broadcasts and other positive strides use the
  R42-derived checked scalar 2-D traversal. Input shape either equals output
  along each dimension or is singleton. Output is dense C-order.
- The new view APIs reject output overlap with a source view unless it is
  **exactly dense** and equal to the full destination view. Conservative
  interval checks can reject sparse views that technically do not share
  accessed elements; this is preferable to silent alias corruption.
- No new global allocators, thread pools, or data copies. Worker stack
  resources remain joined and unmapped on every completed call.

**Limits:** 2D views have nonnegative strides only, and memory capacity is a
caller-declared promise: these routines cannot prove that a given pointer
references accessible pages. Overlap is rejected, **not** automatically
copied as NumPy ufuncs can do. Strided/broadcast fallback is single-threaded.
Floating reductions can differ by a few low bits due to summation order.
There is no full dtype promotion, sparse/tensor/BLAS implementation, complete
ownership model, memory SSA, general machine ABI, or ordinary `.kru` array
integration. Compiler IR has the historical 255-record ceiling. This is not
NumPy parity or universal C-speed parity.

## Developer reconstruction and tests

Only to regenerate frozen images in a development checkout:

```sh
as --64 -o build/numeric42_dev.o runtime/numeric42/kru_numeric42.S
as --64 -o build/parallel44.o runtime/numeric44/kru_numeric44_parallel.S
ld -r -o build/libkru_numeric44.o build/numeric42_dev.o build/parallel44.o
python3 runtime/numeric44/development_images.py build/libkru_numeric44.o
```

The R44 view assembly is generated once from the audited R42 view validator by
`add_views_development.py` and then checked into the actual native assembly
ledger. Normal release rebuilding **never** runs that script.

`tests/numeric44/test_alias.py` checks pointer math, alias error atomicity,
large elements, reductions, and repeated rejection paths. The independent
NumPy test `test_views.py` covers dense/strided/singleton 2D arrays, in-place
aliases, malformed descriptors and out-of-bounds arithmetic.

`numeric44-test` runs the inherited NumPy numerical oracle, the repeated
worker stack leak test, the R42 single-thread oracles, and the R41 stream
oracles. `tests/numeric44/bench_guard.py` runs a **paired same-machine** R43
versus R44 in-memory comparison on preallocated arrays. Run it separately
only after `numeric44-test` has generated the two development .so files.
Shared cloud VMs can show large timing noise and misleading >2x speedups.
