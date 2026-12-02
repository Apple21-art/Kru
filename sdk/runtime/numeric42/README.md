# Kru R42 — x86-64 CPU-adaptive numerical runtime

**Status:** experimental first-party native runtime, not general `.kru` arrays.
The normal Kru compiler remains the single R37 HIR → SSA → Machine IR path; it
still does not expose typed numerical arrays or call these kernels from source.

## Machine utilization

Linux x86-64 SSE2 baseline works across Intel and AMD. `kru_numeric42_detect`
uses CPUID and OS-enabled XCR0 state to expose max available mode:
`0` = SSE2, `1` = AVX2, `2` = AVX-512F/DQ. It does not assume that the widest
vector width is fastest. On machines advertising AVX-512, auto-dispatch
currently selects **AVX2 for elementwise** i32 add and f64 add/mul/AXPY and
**AVX-512 for reductions**. On AVX2-only machines AVX2 is used everywhere;
otherwise SSE2 is the safe fallback. This is a development-tested heuristic,
not a universally optimal autotuner. The mode can be forced to 0/1/2 for
benchmarking with `kru_numeric42_force(mode)`, or reset with `-1`.

Operations: i32 wrapping add/sum; f64 add/mul/AXPY/sum/dot; checked 2-D
broadcast/strided f64 add inherited from R41. AXPY deliberately avoids FMA
to maintain separate multiply-and-add rounding. Reductions may differ in
last bits between SSE2/AVX2/AVX-512 because floating-point addition is not
associative. The R41 alignment bug for `addpd`/`mulpd` memory operands in
SSE2 AXPY and dot is corrected here: valid unaligned contiguous buffers
no longer fault for that reason. Caller is responsible for valid writable
capacity and no partial input/output overlap.

## Ownership and leak diagnostics

Prefer `KruOwnedBuffer` with `kru_owned_buffer_open` and
`kru_owned_buffer_close` (see `include/kru_numeric42.h`). This API records
an allocation's original mapping size in a two-word, caller-owned descriptor,
so release cannot accidentally use a different length. Success resets its
fields; double-close and reopening a live descriptor are rejected.
`kru_owned_live_allocations` and `kru_owned_live_bytes` expose atomic counts
of **managed mappings only** for verification and leak diagnostics. The legacy
raw mmap API still accepts caller-provided lengths and is not instrumented.
Destruction is **explicit** (no garbage collector), descriptors must not be
copied/forged/shared unsafely, and a process exiting releases its mappings.

## Commands and reproducibility

```
./kru native-bootstrap
./kru numeric f64-add a.bin b.bin out.bin
./kru numeric f64-dot a.bin b.bin scalar.bin
./kru numeric-object build/libkru_numeric42.o
./kru numeric-test
```

`./kru numeric` uses the R42 CPU-dispatched syscall-only 3 MiB streaming
executable; it processes arbitrarily long raw binary files in 1 MiB chunks,
subject to filesystem and Linux process limits, and atomically publishes
successful output. Its memory use does not grow with file length. The
runtime reconstruction of numeric object and CLI uses pinned R0/R2 literal
machine byte images, **not** GCC, assemblers, linkers, Python, NumPy or LLVM.
Tools `as`, `ld`, Python and NumPy are only needed for optional reproducibility
checks, assembly ledger development and independent test oracles.

`kru_numeric42_force()` changes a process-global setting and is not safe to
race with workers. Currently no automatic multithreading, NUMA strategy,
thread affinity, instruction autotuning, GPU execution or compilation of SIMD
Kru-language source exists. CPU-vector performance may be memory-bandwidth
bound; adding more arithmetic lanes does not create more memory bandwidth.

## Verification

`./kru numeric-test` compares each supported ISA to NumPy, checks forced and
cold dispatch, positive-stride broadcasts, in-place and unaligned vectors,
file chunk boundaries and error paths, repeated mmap/munmap lifetimes, and
object/CLI byte reconstruction. Independent oracles use host tools in the
**test harness only**. The `tests/unified37/no_host_tools.sh` test verifies
ordinary compilation and R42 numerical commands with dev tools blocked.
See `R42_ENGINEERING_REPORT.md` for measured limitations and results.
