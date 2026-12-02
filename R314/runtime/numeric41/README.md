# R41 numerical CPU foundation (experimental)

This is a **first-party native numerical kernel library and streaming file tool**.
It is NOT yet a `.kru` `ndarray`, not part of the typed HIR/SSA semantics, and
not Kru 1.0. The source compiler still has only `i32` and a 255-record ceiling.
Nothing here silently invokes Python, NumPy, GCC, `as`, `ld`, LLVM or C to
compile ordinary `.kru` source.

The operation design borrows **homogeneous element types, contiguous storage,
2-D strided views, singleton-axis broadcasting, ufunc-style elementwise
operations and reductions** from NumPy. It avoids Python runtime dispatch in
the actual kernels. The future `.kru` frontend must implement typed owner
and borrowed-view types, bounds/provenance and memory SSA before directly
exposing these functions safely.

## Native streaming command

All input/output files hold **raw little-endian, 1-D, no-header** elements.
Metadata is out of band; this format is deliberately not `.npy` nor a full
`.kru` tensor file. Outputs are atomically replaced on success, and unchanged
if the native command rejects an input. All I/O syscalls are retried for
partial reads and writes and EINTR. Inputs cannot be symlinks. Operations:

```
./kru numeric f64-add a.bin b.bin result.bin  # elementwise addition
./kru numeric f64-mul a.bin b.bin result.bin  # elementwise multiplication
./kru numeric f64-dot a.bin b.bin dot.bin     # scalar f64 result (8 bytes)
./kru numeric f64-sum a.bin sum.bin           # scalar f64 result (8 bytes)
./kru numeric i32-add a.bin b.bin result.bin  # wrapping i32 addition
./kru numeric i32-sum a.bin sum.bin           # wrapping i32 result (4 bytes)
```

The streaming executable uses a **3 MiB fixed buffer** for two 1 MiB inputs
and one 1 MiB output. Data files can exceed source file limits and are
processed incrementally. No allocation proportional to dataset length occurs
in the executable. Invalid byte alignment, unequal operand sizes, invalid
file paths or I/O errors cause rejection. Floating point uses SSE2 binary64
rounding and can differ in final few bits from NumPy's and BLAS's reduction
order. No GPU, multithreading, SIMD CPU dispatch or FMA is claimed.

## Low-level kernel object

```
./kru numeric-object build/libkru_numeric41.o
```

Produces an ELF64 `ET_REL` object exporting the symbols in
`include/kru_numeric41.h`; it is reconstructed and compared through BOTH
pinned native R0/R2 machine-byte tools, byte-identical to the offline
assembler ledger. It can be linked by external SysV ELF64 toolchains as a
runtime library. The existing `./kru link37` currently cannot resolve these
exports from ordinary `.kru` source, which lacks extern declarations.

`kru_f64_add_broadcast2(dst,a,b)` checks 2-D dimensions, destination
contiguity, overflow and extent bounds before writing any output, then
provides a packed SSE2 fast path for dense matching shapes and a general
scalar positive-stride broadcasting path. Views contain data/capacity/
rows/cols/row_stride/col_stride (six 64-bit words). Strides are measured in
**elements**. The function trusts that the caller really owns accessible
storage at the supplied pointer and capacity; it does NOT provide memory
safety against arbitrary forged descriptors. Negative strides are not yet
implemented. Input slices of different shapes may share backing data.

`kru_buffer_alloc(bytes)` and `kru_buffer_release(ptr, bytes)` use direct
Linux `mmap`/`munmap`, allowing large caller-owned buffers with page-lazy
physical memory usage; no hidden malloc runtime.

## Verification and development policy

- `./kru numeric-test`: first-party bootstrapping plus Python/NumPy **offline
  test** harness (not a runtime dependency).
- `python3 tests/numeric41/bench_numeric.py`: benchmarks native kernels
  against GCC `-O3` reference code and NumPy on the same preallocated
  arrays. **Not representative of compilation speed or all C workloads.**
- `runtime/numeric41/development_images.py` and `as`/`ld` are for development
  packaging of checked-in machine bytes only. Never part of `./kru build`,
  `./kru native-bootstrap`, `./kru numeric`, or `./kru numeric-object`.

The R41 kernel interface is experimental. The production requirements still
include general typed arrays/slices, ownership/alias analysis, memory SSA,
larger IR graphs, true SIMD autovectorization, multi-axis broadcasting,
negative-stride safe views, matmul and multidimensional reductions, dtype
promotion, ufunc fusion, larger ABI support and genuine self-hosting.
