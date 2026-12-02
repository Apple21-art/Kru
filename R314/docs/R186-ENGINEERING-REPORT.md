# Kru R186 — Wide-source numerical correctness and scalar-language coverage

**12 November 2026 · Linux x86-64 · Experimental compiler milestone**

This release modifies the **assembly-native production wide compiler** rather than adding a Python bridge or a development-only wrapper. It is an incremental improvement, **not** a completed unified generalized compiler.

## Implemented

1. **Full-width integer literal support.** The prior source scanner rejected decimal literals beyond 2,147,483,647, even in `u32`/`i64`/`u64` source. The R186 parser performs checked 64-bit decimal scanning, verifies target ranges, handles signed minima under direct unary minus, and synthesizes larger constants using typed 16-bit chunks over existing Machine IR operations. No new loader, syscall, runtime allocation or external dependency is introduced. `u64` covers up to 18,446,744,073,709,551,615.
2. **Relational and chained conditional syntax.** The wide frontend accepts `!=`, `<=`, `>=` and `else if`, including branches in loops and calls. Compound comparisons are implemented with existing typed comparisons and an i32 boolean complement, ensuring each operand is evaluated only once. Chain depth is bounded and rejected on overflow.
3. **Unsigned 32-bit ordering.** New native Machine opcode 37 is verified and emitted for `u32` `<`; the frontend also derives `>`, `<=` and `>=`. It has a separate native constant-folding rule using unsigned semantics and is removable as a pure computation when dead. Invalid type witnesses do not silently pass.
4. **Existing paths preserved.** Ordinary `build` and `fast-build` still prefer the narrow compiler and retry wide only on its known value-capacity error. The new logic is in the hash-pinned native-wide binary. ABI, module directory, and existing Machine opcode encodings are preserved.

## Correctness lessons

Early candidate tests caught an accidentally mis-stacked unary-minus context and inverted `<=`/`>=` operand selection. They were fixed **before** the compiled release. The testing gate specifically includes `10 + (-1)`, signed limits, unsigned high-bit comparisons, and truth tables for ordered/equal operands.

## Evidence and limitations

Run `tests/r186_native_wide_source.sh` for 31 new native-source and rejection checks. The R185 27 targeted checks, R184 56 automatic fallback checks, R183 90 + 700-break-edge cases, R182 267 optimization/trap checks, R180 17 native source checks and 120 differential source cases, R181 dispatch tests, and baseline ISA mnemonic scan have also been exercised in this development environment. Numeric correctness is established only for the included cases, not all possible inputs. Verification of `u32` comparisons is part of the R186 check suite.

The native backend is assembled with GNU `as`/`ld` to originate the release but compiles source to ELF without using them. QEMU was unavailable and no old/new CPU-model emulation has been claimed. No general speed improvement is claimed; the native compiler file size and selected output sizes are reported separately in the release notes where measured.

**Unfinished:** a single wide typed HIR/SSA optimization pipeline for the *full* language; aggregate ABIs and nested structs; source pointers/arrays/bool/floats/memory and I/O; automatic general SIMD vectorization and multiversioning; debug symbols, PIE CLI and cross-generation QEMU execution. The existing optimizer and optional native runtime modules are not substitutes for source-language support.
