# Kru v0.4.0-alpha.0 — R314

The previous public release was a snapshot from October. Since then, I've been working on the native side of Kru, not just adding syntax. R314 is the revision I'm releasing this time around.

The old public version still relied on a C compiler to build the compiler itself, even though it could directly emit machine code for supported programs. The current kit has a native assembly frontend, a strict CFG/SSA-to-x86-64 backend, a mature direct IR32 path, native ELF emission and a much larger standard library. The portable build is usable without installing another compiler for ordinary Kru compilation.

## What changed in R314 itself (from R313)

- Fixed-size scalar arrays: 1–16 `i32`, `u32`, `i64` or `u64` elements. Construction, inferred literals, copying, value parameters, `.len`, mutation and checked runtime indexing.
- Out-of-bounds indexing exits 101 with a diagnostic; stores check the index before evaluating the right-hand side. A limited proof in the strict emitter removes checks only when the index is demonstrably in range.
- Newlines can terminate completed statements in the wide frontend. Semicolons remain required for same-line statements and within array types.
- `std::bytes::adler32`: byte-wise updates and checksum combination with unsigned 64-bit chunk lengths. The resolver lists 93 public modules.
- Repaired the historical seed/image `native-bootstrap` command. It verifies reconstructed native images against the installed driver, not full source self-hosting.

## What was tested

The original R314 release audit reports 13 reproduced native executables, 35 historical suites, 610 stable-compiler assertions and 545 native integration assertions. Array tests cover 64 type/length shapes and 1,088 runtime selections on each of four compiler routes. The portable package imported and ran all 93 public modules. Across 2,150 compatibility comparisons against R313, all 1,138 previously successful artifacts were reproduced byte for byte, 1,009 retained rejection status and three became successful. These are the supplied release audit results, not a claim that all possible programs work.

## A note on speed

One specific array workload on an Intel Xeon Platinum 8573C, medians of 21 shuffled rounds including process startup:

| Compiler | Compile (ms) | Run (ms) | Compile peak (KiB) | ELF bytes |
|---|---:|---:|---:|---:|
| cfg-native | 0.837 | 5.571 | 424 | 907 |
| stack-only | 0.735 | 5.688 | 424 | 1,519 |
| wide-native | 0.601 | 5.624 | 260 | 2,293 |
| GCC 14.2 -O3 | 29.994 | 0.690 | 15,488 | 498 |
| Clang 19.1 -O3 | 63.335 | 0.628 | 72,488 | 432 |

Kru has the advantage in compile time and measured compiler memory in this test. GCC and Clang have the advantage in execution time and executable size. R314 was also slightly slower than R313 in three paired compile workloads. I still have work to do on runtime indexing and code generation.

## What isn't finished

The full stage4 and stage5 compiler fixtures still reject. Ten stage4 array functions work, but this isn't full native self-hosting. Nested arrays, array returns, slices in this array feature, array references, reference iteration, packed runtime addressing and general aggregate ABI parity remain open. The historical compiler retirement gate remains blocked. This is not a production compiler or a guarantee of memory safety.

## Downloads

- `Kru-R314-Portable-Linux-x86_64.tar.gz` — the smaller compiler distribution for using Kru.
- `Kru-R314-Full-Working-Kit.zip` — compiler development sources, historical generations and full regression tools. Extract with symbolic links and executable permissions preserved on Linux.
- `Kru-R314-Engineering-Report.md` — detailed engineering results.
- `R314-Verification-and-Benchmarks.zip` — underlying verification evidence.
- `R314-Release-SHA256.txt` — SHA-256 checksums for the four original release artifacts.

The public version number follows the previous alpha release series; the internal compiler revision stays R314.
