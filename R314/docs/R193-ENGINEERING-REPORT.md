# Kru R193 — native 64-bit buffer extents, overlap-safe bulk operations, and legacy signed bounds

12 November 2026 · Linux x86-64 · Experimental working kit

## Executive summary

R193 is built directly from the R192 native compiler. It adds nine typed 64-bit buffer operations **in handwritten x86-64 assembly and the existing native IR**, including a checked 64-bit allocator, length/indexing/slicing, full-count fill/copy, and native stdin/stdout. Legacy i32 buffers can grow beyond the former 1 MiB ceiling, without converting negative 32-bit offsets to a 4 GiB-plus valid address. The R192 descriptor slab allocator remains used; views do not copy backing data. No production compiler operation requires Python, C, LLVM, an interpreter, or GNU `as`/`ld`.

## New API and implementation

`buf64(i64)->buffer`, `buflen64(buffer)->i64`, `get64(buffer,i64)->i32`, `set64(buffer,i64,i32)->i32`, `subbuf64(buffer,i64,i64)->buffer`, `fillbuf64(buffer,i32,i64)->i64`, `copybuf64(buffer,buffer,i64)->i64`, `readbuf64(buffer,i64)->i64`, `writebuf64(buffer,i64)->i64`.

The source-level 64-bit API is implemented in `compiler/machine/wide193_large_memory.S`, with routing in `wide180_source.S`, type and shape checks in `wide179_types.S`/`wide179.S`, definite-assignment tracking in `wide179_verify.S` and `wide182_verify.S`, and effect-aware dependency handling in `wide182_opt.S` and `wide182_prune.S`. This changes the actual compiler and machine-code emitter; it is not a wrapper library.

Memory header extents remain full 64-bit. The native mmap request rejects negative/overflowing sizes, then performs a single RW anonymous mapping. The kernel and cgroups can reject allocations. Indexing, slicing and bulk operations compare nonnegative unsigned extents before touching memory. `copybuf64` chooses the correct direction for overlapping aliases and restores the direction flag; `fillbuf64` uses `rep stosb`. Legacy `get`, `set`, indexing, `subbuf`, `fillbuf`, `copybuf`, `readbuf` and `writebuf` check negative i32 counts even on large backing buffers. Legacy `buflen` traps for lengths exceeding `INT32_MAX`, instead of truncating them.

Linux has a maximum single read/write request size of `0x7ffff000`. The new 64-bit I/O operations cap the one syscall and report the actual result; they do not silently perform multiple syscalls. A large request is not guaranteed to transfer all requested bytes.

## Verification in this container

| Check | Observed result |
|---|---|
| R193 new large-buffer regression, including the optional 5 GiB mapping path | 75 checks passed |
| R193 independent raw Machine positive/negative type and shape gates | 3 passed |
| R192 pooled descriptor tests | 11 passed |
| R192 native source diagnostics | 3 passed |
| R191 zero-copy views | 47 passed |
| R191 independent overlap matrix | 210 passed |
| R190 bulk operations | 36 passed |
| R190 I/O | 267 passed |
| R189 buffers and floating operations | 176 passed |
| R188 narrow integer / input | 88 passed |
| R185 multi-function/fallback | 27 passed |
| R184 automatic fallback | 56 passed |
| R182 optimizer/CFG/trap/full-width arithmetic | 267 final suite checks passed |
| Public CLI `build`, `fast-build`, `check` for a 5 GiB R193 source | passed; build outputs returned the expected byte |
| Native bootstrap and pins | passed |
| Static x86-64 baseline ISA mnemonic scan, compiler + CLI | passed |

The 5 GiB test maps an anonymous region and touches only a tiny number of pages, including its final byte. It **does not** allocate or stream 5 GiB of physical data. An independent handwritten x86-64 `mmap` probe with a ~64 GiB mapping returned Linux `ENOMEM=12` in this environment, and R193 similarly trapped at that size. Consequently **1 TiB of addressable buffer memory was not verified** here, even though the 64-bit extent and offset paths are implemented. This constraint is environmental, but the full 64-bit path is not proof of robust TB-scale processing, which requires chunking, pressure-aware fallbacks, ownership and streaming. A failed mapping is reported as trap 101.

QEMU cross-generation CPU execution is **not verified** because `qemu-x86_64` is absent. `tests/r193/qemu_native_large_buffers.sh` is provided for a separate system with QEMU installed. Static ISA scans are useful but do not replace executing on CPUs from different generations.

## Reproduction

```sh
sh tools/development/rebuild_r193_native.sh
R193_BIGMAP=1 sh tests/r193/native_large_memory.sh
sh tests/r193/raw_typed_gate.sh
sh tests/r191/slice_matrix.sh
sh tests/r182/native_optimizer.sh
sh tests/r184/automatic_wide_fallback.sh
./kru bootstrap
```

Development rebuilds use GNU `as`, GNU `ld`, and Perl only for producing binary SHA-256 pin bytes. This is separate from compilation of user programs, which uses the pinned freestanding native backend. The package manifest is an unsigned consistency mechanism, not authenticity proof.

## Remaining obstacles to a completed compiler

R193 does **not** implement a unified wide HIR/SSA, production-grade register allocation, general aggregate/pointer/FFI ABIs, memory ownership and reclamation, robust TB-scale streaming, complete floating-point semantics, generalized automatic optimizer and cross-target ISA multiversioning, debug symbols/line maps, or complete standard/scientific libraries. An x86-64-v1/Linux backend is not automatic support for Windows, ARM, or arbitrary foreign CPU ABIs. Do not label R193 a finished, portable, universally optimized compiler.
