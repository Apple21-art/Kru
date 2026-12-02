# Kru R314 engineering report

R314 adds checked fixed-size scalar arrays to the native assembly frontend, the strict CFG-to-x86-64 backend and the mature direct IR32 compiler. It also adds the Adler-32 streaming and checksum-combination functions to the pinned standard library. The release is based on the published R313 ZIP with SHA-256 `17be3be7dab58f6727b83866242ac484523d7e9ea34b830739573ea7d6a8e177`.

## What now runs

Ten historical stage4 function definitions, copied byte for byte, run under the current strict and mature compilers. They cover construction, length, zero-fill, inferred arrays, element mutation, passing an array by value, a runtime-indexed while loop, expression elements and a counted loop. The test entry point checks each answer. R313 rejects the same excerpt. Both complete historical fixtures and the comparison script ship with R314.

The complete stage4 signature scan advanced from line 74, column 13 (array parameter) to line 307, column 7 (the `str` return type). The scanner reads signatures before validating all bodies. Independent execution of the ten selected functions is the evidence for their coverage. Stage5 still stops at line 137, column 1 (`unsafe fn`). Neither whole fixture produced an executable.

## Language and code generation

- Arrays contain 1–16 native i32, u32, i64 or u64 elements. They can be declared, inferred, copied, passed by value, and indexed or updated. Typed literals permit zero-filled tails. A callee receives one physical scalar argument per element, with a ceiling of 16 total per call.
- The native frontend now accepts a newline between completed statements, including one inside a skipped comment. Same-line statements require semicolons. Newlines cannot replace the semicolon inside an array type.
- Decimal literal indexing resolves at compile time. Runtime i32 indexing emits typed IR32 opcode 112 and an unsigned x86 bounds comparison. Negative values and indices beyond the last element report `kru: array index out of bounds` and exit 101. A store checks the index before evaluating its RHS. Compound assignments evaluate the index once. Plain runtime stores skip loading the old element.
- Strict native code shares one cold bounds diagnostic per function. Mature IR32 shares one per executable. Local and parameter copies use Kru's existing flattened aggregate representation. A lexical collision that previously parsed the historical local `buf` as a buffer constructor is fixed for field and index accesses.
- The namespaced library module `std::bytes::adler32` accepts individual bytes and combines independently computed chunk checksums for any u64 right length. All 93 modules are listed in the R314 resolver inventory.

## Correctness measurements

| Check | Observed result |
|---|---|
| Fixed-array type and length coverage | 64 shapes, all four scalar types at each length 1–16 |
| Value coverage | 1,088 runtime selections checked bit by bit on each of four compiler routes |
| Interactions | 25 programs, 100 executions covering calls, alias independence, recursion, ordered effects, spills in separate tests, and trap behavior |
| Register pressure | 32 full-width XOR checks across physical register and stack-only policies, with spill allocation confirmed |
| Invalid inputs | 132 source rejections, 28 wire rejections, fresh outputs absent |
| Direct emission | 6 source-versus-IR byte-identical ELF comparisons across static and dynamic forms |
| Concurrency | 24 publishers across two contended outputs, one winner each |
| Guest execution | 80 array executions and 20 library batches across five QEMU CPU models |
| Adler-32 | 240 byte updates, 60 real chunk splits and 193 large-length checks, including 2⁶⁴−1. Python zlib, native zlib combine64 in its signed length domain, and exact integer sums served as independent oracles. |

The four routes in the array census are strict CFG register allocation, strict stack-only, wide-native, and unified-build. They share frontend code. Python generated and checked the output bits independently. Full regression logs and the clean-extraction audit accompany the packaged kit.

## Competitor measurements

One core of an INTEL(R) XEON(R) PLATINUM 8573C ran 500,000 deterministic four-element array updates per process. All executables read the same input and emitted the same two-byte answer for five input seeds. The C implementations use freestanding static baseline x86-64 and a small preassembled entry point. GCC 14.2 and Clang 19.1 ran at -O3. Times below are medians over 21 shuffled rounds including process startup. The raw benchmark includes individual samples, flags and source.

| Compiler | Compile ms | Run ms | Compile peak KiB | ELF bytes |
|---|---:|---:|---:|---:|
| cfg-native | 0.837 | 5.571 | 424 | 907 |
| stack-only | 0.735 | 5.688 | 424 | 1,519 |
| wide-native | 0.601 | 5.624 | 260 | 2,293 |
| gcc | 29.994 | 0.690 | 15,488 | 498 |
| clang | 63.335 | 0.628 | 72,488 | 432 |

Strict native used a 48-byte local frame with allocation and 112 bytes in stack-only mode. Local frames exclude call mechanics and process startup. Kru compiled this fixture faster with lower measured peak RSS. GCC and Clang produced faster, smaller executables. Runtime indexing still selects among individual scalar locations with comparisons. Efficient packed addressing and general range analysis remain open. The benchmark covers this single workload on this host.

## Research applied to runtime indexing

GCC documents value-range propagation as a way to remove bounds checks. R314 implements a smaller proof in the strict native emitter. A checked i32 index is safe if its constant value is below the length in unsigned order, or if its SSA definition is a bitwise AND with an unsigned constant mask below that length. A copy can reuse its source proof. Merged inputs, sign-bit masks, masks equal to the length and arithmetic with an unknown result retain a check. This pass follows validation. Thirty execution and emitted-code checks exercise accepted and rejected proofs across both strict allocation policies and the mature reference. [GCC optimization options](https://gcc.gnu.org/onlinedocs/gcc-14.1.0/gcc/Optimize-Options.html)

The strict benchmark image shrank from 997 to 907 bytes. Both versions still select among individual scalar slots. LLVM's GEP separates address calculation from memory access, and QBE exposes aligned stack allocation plus typed loads and stores. Those representations offer a concrete alternative for larger dynamically indexed arrays. R314 does not yet implement packed addressing. The two research references describe design alternatives and do not supply performance measurements for Kru. [LLVM GEP](https://llvm.org/docs/GetElementPtr.html) · [QBE intermediate language](https://c9x.me/compile/doc/il.html)

## Native bootstrap command repaired

The R313 full kit and portable SDK rejected `native-bootstrap` with status 78. Each R314 generation now owns a real cache directory and its own encoded driver input. The native seed checks reconstruct R0, build R1, verify the R2 fixed point, regenerate the selected compiler/runtime images and compare the reconstructed CLI with the running executable. A fresh cache regenerated 11 executable images. Removing a cached image and running the check again restored identical bytes. The native verifier rejected a modified seed chunk, a deliberately repinned but incorrect driver, and a missing seed chunk. The final comparison to the running executable remains active. This verifies the historical image-based bootstrap. Compiling the full compiler from Kru source remains open.

## Release verification

`sh tools/development/rebuild_r314.sh` reconstructs and verifies 13 native images. `sh tools/development/run_r314_checks.sh --full` runs the new tests, the R313 division suite and the inherited historical gates. `tools/development/check_r314_patch.py` independently applies the text delta to the exact R313 release and compares all regenerated executables. The distributed audit records the observed outcome for the final ZIP.

Array returns, nested arrays, slices, array references, reference iteration, cross-language aggregate ABI parity and native self-hosting remain open. The historical compiler retirement gate remains blocked.

## Final distribution audit

The full ZIP contains 6,938 verified file hashes and 6,274 verified links. The clean rebuild reproduced all 13 native executables and the same generation identifier. The full regression gate passed, including 35 historical suites, 610 stable-compiler assertions and 545 native integration assertions. A separate application of the source patch to the published R313 ZIP reproduced the same 13 executables.

The portable distribution is 1,372,161 bytes compressed. It contains the selected compiler, its companions, source library, original native runtime objects, math packs, public headers and examples. Its 307 file checksums were verified before and after a relocated smoke test. Each of the 93 public modules imported, compiled and ran there. All 20 showcase entry points produced the same ELF, stdout, stderr and exit status under the original R313 portable package and the R314 package.

Five public compile or emit commands were run on all 430 R313 test, example and benchmark source files (2,150 comparisons). R314 reproduced all 1,138 old successful artifacts byte for byte. 1,009 comparisons retained the same rejection status. Three newly successful operations came from the newline-terminated Point aggregate fixture, which returned 42 through strict, mature and unified builds.

Three shared workloads were timed over 60 paired compilations per release, with alternating order. Median R313/R314 times in ms were 2.002/2.044 for crc library, 0.663/0.675 for runtime u64 division, 0.652/0.676 for direct recursion. R314 was slightly slower on all three in this run.
