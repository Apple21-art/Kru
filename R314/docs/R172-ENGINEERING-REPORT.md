# Kru R172 Experimental — Engineering Report

**Date:** 2026-11-12 · **Target:** Linux x86-64 SysV · **Base:** R171 Experimental

## Scope and truth-in-advertising

R172 is an independently tested **incremental** release. It does **not** fully
implement the broad language/compiler/numerical roadmap. The performance rule
is to ship a small core and **pin optional capabilities as individually
linkable objects**, rather than expanding a general-purpose compiler or adding
large always-on runtimes. This report distinguishes actual `.kru` source
features from native-only APIs.

## Native frontend changes

1. Omitted return annotation: `fn f(...) { ... }` means an implicit `i32`
   result; falling through a reachable exit compiles `ret 0`. An explicit
   `->i32` still requires a return along every reachable path. An omitted
   annotation does not create a `void`/unit type. Calls use the same integer
   ABI as an explicit `i32` return, with no new IR opcode or record format.
   Function-order rewriting (moving `main` to slot 0) also permutes this
   metadata, verified with the helper declared both before and after main.
2. `isize`/`usize`: accepted in local annotations, scalar parameters and
   results, and named scalar struct fields as synonyms for native `i64` and
   `u64`. Width and calling convention are exactly 64 bits on this target.
   They are **aliases**, not nominally separate types; no special pointer
   provenance or opaque memory permission is inferred.

Both `build` and `fast-build` emit byte-identical executables on the new
fixtures, with `PATH=/nonexistent` (no external toolchain at compile time).
The explicit-return diagnostics remain intact.

## Optional native `core172` (25 functions)

- Page-backed RW `mmap`, checked `munmap`, `mprotect` with explicit W^X
  rejection. Existing executable pages are not automatically made writable.
- Three-word arena (`base, capacity, used`) with alignment checked as a
  power-of-two between 1 and 4096, no per-allocation syscalls, validated
  bounds, explicit reset and unmap-on-drop. Reset does not erase contents;
  arenas are caller-owned and not thread-safe.
- Bounded slice formation and `u8`, `i8`, `i16`, `u16`, `u32`, `u64` little-endian
  load/store APIs. Signed/unsigned load results have the documented full-width
  ABI carrier; narrow writes reject overflow. The byte, 16-bit, 32-bit and
  64-bit interfaces operate on caller-owned buffer spans.
- Linux `openat` relative to CWD, `close`, position-controlled `pread`,
  partial-write-accounting `pwrite_all` and monotonic nanosecond timestamps.
  EINTR retries are used for I/O except `close`, where retrying can close an
  unrelated reused file descriptor. Nonblocking EAGAIN is returned.

This object has no malloc, libc or process startup dependency, and all symbols
are in separate `.text.<symbol>` sections so a native linker with `--gc-sections`
can discard unused routines. Module is **6,056 bytes**, including ELF symbols,
relocations and section headers, not 6,056 extra bytes in every executable.
`runtime/objects.tsv` supplies the pinned object identity and R0/R2 archive.

**Important security boundaries:** A pointer span checked for arithmetic
validity is not proof that pages are mapped or accessible. I/O can partially
commit despite later failure; the `pwrite_all` API reports committed bytes.
The arena does not track individual lifetimes. The release's SHA256SUMS is
unsigned; it is a local consistency check, not publisher authentication.

## Reproduction and tests

Run from extracted kit root:

```
python3 tests/r172/test_front172.py
python3 tests/r172/test_core172.py
python3 tests/r171/regression.py
python3 tests/r170/test_front170.py
python3 tests/r170/test_modword170.py
python3 tests/r170/test_core170.py
python3 tests/r169_1/regression.py
python3 tests/r169/source_diagnostics.py
python3 tests/r169/mul_else_join.py
python3 tests/r169/stdlib_integrity.py
./kru native-bootstrap
python3 tools/development/rebuild_stages.py
./kru runtime object core172 /tmp/core172.o
cmp /tmp/core172.o runtime/core172/core172.o
./kru verify
```

The R172 suites passed **37 paired source/ELF checks** and **131,544**
independent native ABI, range, arena, file, endianness and clock checks. The
R171 suite passed 21 source/ELF plus 165,017 arithmetic assertions, and the
inherited R170/R169.1 checks passed. Exact SHA-256 object reconstruction and
all five independent compiler stage ledgers also passed. These tests run on
this sandbox's Linux CPU; no broad commercial/competitive performance claim is
made. A previous broad inherited runtime suite was not exhaustively rerun.

The compact fused compiler remains **89,840 bytes**. The native CLI is
**35,720 bytes** (+232 over R171), mainly for a new pinned registry entry.
The native frontend stage is **31,152 bytes**. Startup/build performance has
not been benchmarked under matched cold and warm conditions.

## Still missing — no misleading completion claim

| Previously requested item | R172 status |
|---|---|
|---|
| Full removal of 254 Machine-register and 511-record caps | **Open.** 8-bit vreg identities and type witnesses require versioned widening or verified live-range reuse, plus allocation tests. |
| General 3+ field aggregate parameters/returns, nested structs | **Open.** Native buffer functions do not change SysV aggregate classification, sret lowering or pointer provenance. |
| Writable data in `.kru` executables; source-level heap/array/pointer models | **Open.** Writable anonymous memory exists only via the optional native ABI. |
| Source-level read/write, argv/env, string literals and static data | **Open.** Native file APIs exist but cannot be called from `.kru` source yet. |
| First-class scalar `bool`, `i8`, `u8`, `i16`, `u16`, `f32`, `f64` | **Open** in the source typechecker; only native range-checked narrow operations and `usize`/`isize` aliases are added. |
| `for` loops, true unit-return functions, runtime arrays | **Open.** Omitted result annotations are shorthand for `i32`, not unit. |
| ELF symbols/line tables/DWARF/PIE output and runtime trap sites | **Open.** |
| Rank-aware QR, arbitrary-length FFT, sparse solvers, AD, symbolic/numeric breadth at native and source levels | **Open or partial inherited coverage**; no new science solvers claimed. |
| Publisher authentication and signed manifests | **Open**; independent digest or signed release provenance is required. |

## Next engineering gate

A genuine compiler upgrade needs a **versioned 16/32-bit value-ID carrier**
with a validating parser, def/use and PHI edge maps, independent transfer-flow
checker, and a memory/pointer type system whose side effects and lifetime rules
are explicit. Then add native symbol binding, data/rodata relocation and
SysV aggregate by-value/sret conformance tests. Only after correctness gates
should source-level vectors, strings, math libraries, and debug line mappings
be enabled. This is incompatible with pretending the R171 register guard is
an unbounded allocator. An optional runtime is valuable but is not an ABI fix.
