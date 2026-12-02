# Kru R192 — Pooled native buffer descriptors and source diagnostics

12 November 2026 · Experimental working kit · Linux x86-64

## Scope: two implemented features, not a finished general-purpose compiler

R192 is built **directly on the R191 native memory implementation**. Existing zero-copy `subbuf`, checked indexing, nested aliasing, bulk I/O, and overlapping-safe `copybuf` are retained. No production compilation step invokes Python, C, LLVM, a host compiler, or an interpreter. The working kit still contains earlier development and test scripts, but the `kru` and `kru-wide180` executables are freestanding native binaries.

### 1. Native 16-byte view descriptor slabs

In R191 every 16-byte view descriptor required its own anonymous private `mmap`, typically consuming an entire page. R192 reserves `r12`/`r13` in generated Kru programs for a bump pointer and an exclusive slab-end pointer. `_start` initializes both to zero. The first `subbuf` allocates a **single 4096-byte slab** with `mmap` and installs the bounds-checked 16-byte descriptor. The next 255 `subbuf` calls reuse that slab without syscalls; at exhaustion, the next call maps another page. A view's low-bit tag, backing data pointer, and length are unchanged. Buffers and views are still fully checked before descriptor allocation, and on mmap failure execution traps with exit status 101. The generated program uses only x86-64-v1 integer instructions, Linux syscalls and baseline addressing.

The existing single-allocation buffer representation is unchanged. Non-view programs do not allocate descriptor slabs. A view-heavy program now has one descriptor mapping per **256 views**, instead of one per view. The allocator does not reclaim descriptors, deallocate source buffers, reference-count aliases, or supply a production ownership/lifetime system; retained descriptors remain live until process exit.

**ABI limitation:** these are compiler-reserved nonvolatile general-purpose registers, and the current generated-program subset does not expose native threads or arbitrary foreign calls. This is not proof of ABI safety with an arbitrary FFI or newly created threads that inherit register state; the design will need an explicit per-thread runtime context or a stable ABI before those features are added.

### 2. Source error location, in assembly

Source rejection through the native wide parser now reports the **1-based line and column near the parse cursor**, e.g. `kru-wide180: invalid or unsupported source near line 3, column 22`. It emits decimal numbers with hand-written syscall-only x86-64 assembly. Raw Machine packet errors retain the old generic validation message; no executable is published after failure. This is **not** a semantic diagnostic overhaul: type/category-specific errors and truly exact token spans are still open.

## Verification performed in this environment

| Verification | Result |
| --- | ---: |
| R192 descriptor slab boundaries (0, 1, 255, 256, 257, 511, 512, 513, 8193, 20000 views), nested aliases, multi-function use | 11 passed |
| R192 parser error location checks | 3 passed |
| R191 native zero-copy views | 47 passed |
| R191 independent overlapping-copy byte matrix | 210 passed |
| R190 native buffer bulk operations | 36 passed |
| R190 native buffer I/O | 267 passed |
| R189 native buffer and f64 | 176 passed |
| R188 narrow integers and I/O | 88 passed |
| R185 multi-function compiler/fallback | 27 passed |
| R184 public CLI automatic fallback | 56 passed |
| R182 optimizer, Machine CFG, full-width arithmetic | 267 passed |
| Native CLI bootstrap | passed |
| x86-64 baseline ISA mnemonic scan, CLI + wide backend | passed |

A separate 8,193-view process run, using the same source compiled by the original R191 wide backend and R192, produced **32,768 KiB versus 128 KiB peak RSS** under `/usr/bin/time -f '%M'` on this host. These are process-level peak measurements, not precise per-view allocator consumption or statistically significant cross-machine performance benchmarks. The descriptor optimization targets memory overhead and syscall frequency rather than claiming universal execution-speed superiority.

QEMU old/modern CPU-model execution **was not verified**, because `qemu-x86_64` is not installed on the available host. Static baseline ISA auditing does not substitute for those runtime tests.

## Reproduce (developer build uses GNU as/ld, not production dependencies)

From the kit root:

```sh
as --64 -I . -o /tmp/kru192-wide.o compiler/machine/wide179.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o /tmp/kru192-wide /tmp/kru192-wide.o
KRU_WIDE_BIN=/tmp/kru192-wide sh tests/r192/native_descriptor_pool.sh
KRU_WIDE_BIN=/tmp/kru192-wide sh tests/r192/native_diagnostics.sh
KRU_WIDE_BIN=/tmp/kru192-wide sh tests/r191/native_slices.sh
KRU_WIDE_BIN=/tmp/kru192-wide sh tests/r191/slice_matrix.sh
./kru bootstrap
```

`kru` embeds a SHA-256 pin for the `kru-wide180` compiler; both are rebuilt and their local pins updated in this release. Manifest hashes are unsigned consistency checks, **not publisher authentication**. Verify any downloaded archive against a digest from a trusted channel if authenticity is required.

## What remains unfinished

A unified wide HIR/SSA pipeline and full language parity; general aggregates and external ABIs; ownership, lifetime tracking, deallocation and alias-safe FFI; first-class typed pointers and scalable buffers beyond the existing 1 MiB `buf` guard; complete FP syntax/semantics and rounding; scalable register allocation and pressure handling; richer diagnostics; general optimization passes, interprocedural optimization and automatic source-to-ISA multiversioning; mature debugging information; full standard/scientific libraries; and a tested QEMU/real-CPU compatibility matrix. R192 intentionally **does not claim these are finished**.
