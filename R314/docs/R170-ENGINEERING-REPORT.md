# Kru R170 experimental — bounded source-ABI expansion and on-demand native foundations

Date: 2026-11-12. Base: the user's R169.1 patched Working Kit. This is an **incremental verified development release**. It does NOT claim to fulfill the entire requested language/runtime/numerics roadmap or to beat GMP, FFTW, OpenBLAS, etc. The R167 Competition Atlas supplied by the user informed the capacity and footprint tradeoffs. It was not used as a source of copied kernel code.

## Implemented changes

1. **Source ABI widened from 12 to 16 integer-compatible physical argument slots.** All source argument metadata, signature swaps, nested-call argument storage and physical ABI slot validation were updated consistently. Typed `i32` and `u64` calls with 16 scalar source parameters now compile and execute through **both** native `build` and `fast-build`. Argument 17 rejects with a specific capacity diagnostic. Maximum physical ABI slots remain 16; source structs can consume two slots each. The Machine stage already accepted 16 integer arguments; no wider wire encoding was introduced.
2. **Grammar nesting widened without growing the IR.** Block/loop/if nesting guards and metadata now permit up to 64 active source blocks. Parenthesized expressions and unary recursion allow up to 128 active expression/unary frames (including the outermost expression). Existing virtual-register and per-function record limits are unchanged; deeply nested executable branches may still exceed them. A test covered 63 extra blocks plus the function block, and 120 nested parentheses.
3. **Exact native math substrate.** New, separately pinned `modword170` object: 7 independent u64 arithmetic entrypoints (`mulmod`, `powmod`, `addmod_reduced`, `submod_reduced`, `divrem`, `gcd`, `isqrt`). All are freestanding assembly with explicit error cases. 103,753 deterministic oracle assertions passed. `powmod` is a standalone alternative for API breadth; no claim it is faster than R167's measured tuned path.
4. **Native memory and Linux I/O substrate.** New `core170` object: 5 entrypoints with overlap-safe memory copy, zeroing, comparison, write-all and read-some. Separate ELF function sections make it possible to garbage-collect unused symbols in an external native linker. 60,018 memory and I/O assertions passed, including overlapping regions and syscall use.
5. **Integrated authenticated on-demand runtime objects.** Both new objects are in `runtime/objects.tsv` with pinned image, bundle and native ELF digests, and are reconstructible via `./kru runtime object NAME OUTPUT.o`. The CLI support table and native driver were regenerated. Ordinary source compilation does not link or load these two objects.

## Reproduction and scope

```
./kru version
./kru runtime list
./kru runtime object modword170 /tmp/modword170.o
./kru runtime object core170 /tmp/core170.o
python3 tests/r169_1/regression.py
python3 tests/r170/test_front170.py
python3 tests/r170/test_modword170.py
python3 tests/r170/test_core170.py
./kru verify
```

**Additional qualification boundary:** a broad `./kru test --runtime` run was attempted; it completed the initial numeric41/42/43 checks but exceeded the test window before completing the remaining families. It is **not** a full runtime-suite pass. The 33 inherited R169.1 checks, 228 source cross-path checks, 103,753 new arithmetic assertions, 60,018 memory/I/O checks, 24 multiplication-join controls, 18 inherited diagnostics, selected/unselected stdlib-integrity checks, native bootstrap, all five stage-ledger reproduction checks, and 4,068-file integrity audit completed successfully.

R170 native compiler tests invoke `kru` with `PATH=/nonexistent` and compare executable bytes between fused and explicit paths. Development-only tests and release originators use Python/`as`/`ld`; **normal compiler runtime does not**. SHA-256 pins detect tampering of the shipped objects and compiler images; the entire manifest and CLI remain unsigned and do not attest the publisher's identity. See `docs/R169.1-PATCH-REPORT.md` for inherited fixes and limitations.

## Footprint accounting

The CLI executable increased from **34,992 to 35,488 bytes** (+496 bytes) after adding two authenticated object families and updating the version text. The two new relocatable native ELF objects are approximately **1.5 KiB** and **1.7 KiB** respectively, uncompressed. These are individually materialized on demand rather than built into every source executable. The fused compiler executable remained 89,840 bytes, and the source stage ELF remained 31,152 bytes despite its larger BSS; increased static workspace reservations affect virtual address space, not file bytes. No measured claim is made about hot-path runtime, cold startup, peak RSS, or speed relative to GMP and tuned numerical libraries.

## Exploratory local single-word multiply performance (not a competitive ranking)

The development-only `tests/r170/bench_modword170.c` compares the new `mulmod170` native object with a GCC `-O2` C `unsigned __int128` reference **using the same checked pointer-output call boundary**, on the current sandbox **AMD EPYC 9V74**. The C adapter is not used by production Kru. `tools/development/bench_r170.py` saves rotated paired raw trials, object hash, compiler flags, CPU model, and an A/A same-code control in `evidence/r170/`. Nine alternating paired measurements per regime, 1,638,400 operations per trial, after warmup, yielded these median nanoseconds per call:

| Regime | R170 exact native | C 128-bit peer | Notes |
| --- | ---: | ---: | --- |
| Random full-width odd modulus | 3.476 ns | 3.643 ns | conditional high-word reduction |
| Random full-width even modulus | 3.473 ns | 3.527 ns | no Montgomery restriction |
| Small odd modulus | 5.593 ns | 5.678 ns | usually two hardware divides |
| Modulus 1 | 2.326 ns | 5.265 ns | early exact-zero case |

**Caution:** The A/A control was noisy (one full-even comparison measured 4.761 vs 3.421 ns for identical C code). These are exploratory per-call medians on the local sandbox without CPU pinning, frequency controls, or full R167 matching input/preconversion conditions. They do not justify a claim of beating a peer or replacing the earlier Montgomery/CRT path. Run pinned, repeated A/A tests before selecting the new kernel as a default.

## Remaining hard blockers — NOT fixed

- **254 virtual registers / 511 local IR records.** Widening source parameters does not lift these limits. A versioned SSA/Machine IR, liveness-aware reuse, spill-safe lowering and proof tests are needed; do not wrap byte-sized values.
- **General aggregates, arrays, pointers, strings, byte/small integer and boolean types, first-class floating point, writable data, user allocation, global runtime objects, real source-visible I/O, argc/argv/env, `for` and void-returning `fn`.** Native library object availability is not source-language feature availability.
- **Normal debug ELF, symbol/line sections and import filename source maps; exact fault sites; stack overflow handling and finer runtime traps.** Existing R169.1 error text improvements remain, but a complete debug/source map path is not in place.
- **PIE for the `kru` CLI, signed release provenance, stdout-vs-file pack selection and per-failure pack diagnostics.** The object registry SHA-256 pins are not release signatures.
- **Numerical accuracy and broad algorithm coverage.** No change to exp/tan rounding, QR crossover, convolution planner, BigInt throughput, sparse solvers, AD, or general scientific APIs. R167 peer numbers remain external historical measurements with different hardware/methods; no new benchmark beats are asserted.

## Next minimum-cost foundational patch

Keep source programs and native math/IO as two separate features **until** the compiler gains checked pointer-sized value classes, `load/store`, and a writable data section. Then a source-visible fixed-buffer syscall path can be defined without embedding a giant standard library into a tiny binary. For functions exceeding the virtual-register ceiling, use a versioned wider IR and allocator dataflow checking; temporary source splitting or silent register reuse is not semantics-preserving for loops, joins and aggregate values. Benchmarks should track compile bytes, first-use latency, live RSS and the actual loaded dependency closure, not only ZIP bytes.
