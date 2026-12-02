# Kru R185 — assembly-native multi-function wide source

**12 November 2026 · Linux x86-64 baseline · experimental, verified scope**

## What changed

R184 had a native wide Machine backend with 16-bit register identifiers and a transparent register-capacity fallback, but its alternate source frontend accepted only a single zero-argument `main`. This prevented the fallback from handling realistic programs containing a large helper function even though `KRMAC178` already represented multiple functions and scalar calls.

R185 implements `compiler/machine/wide185_module.S` and wires it to `wide180_source.S` and the existing native `wide179.S` backend. The native source compiler now scans all function signatures, assigns `main` Machine ordinal zero irrespective of declaration order, and compiles up to 256 source functions with 0–16 typed scalar parameters each. Calls may target later functions, earlier functions, or the current function. Mutual recursion, loops inside functions, and nested calls all use the existing native ABI. The compiler verifies argument number, parameter type, result type, variable initialization and Machine call staging. Missing or duplicate `main`, duplicate functions, unknown callees, invalid arity and incompatible argument types are rejected.

The source parser evaluates call arguments in their source order, then emits *consecutive*, typed MOV staging records before each Machine CALL. Nested calls save their in-flight argument IDs in the compiler's native stack frame. This implements the existing Machine checker contract instead of weakening it. Every source function uses a fresh 16-bit value-ID namespace. Emitted inter-function branch and fall-through offsets are checked/rebased into the module record directory, with separate type witnesses per function. The original IR formats `KRMAC178`/`KRMTYP78` are unchanged.

The compiler reuses the already reserved 8-MiB output buffer as temporary compilation storage and copies the complete verified source module into the 4-MiB input buffer before native code generation. No extra output data section, runtime library, host compiler or translation process is required. Additional metadata has bounded BSS storage. The accepted `usize`/`isize` source aliases map to target-sized `u64`/`i64` on Linux x86-64; this does not implement pointers or change the ABI.

In `build`, `fast-build`, `run`, `fast-run`, and `check`, R184's native CLI still prefers the mature narrow SSA optimizer. **Only** its exact 254-register capacity failure retries the hash-pinned wide compiler. A wide failure does not replace existing output; successfully compiled narrow programs retain their previous compiler behavior. `wide-build` directly selects the native wide source compiler. GNU `as` and `ld` are release-originating development tools; compilation of user programs uses pinned native assembly/machine-code executables and Linux syscalls, with no Python, C, LLVM, external assembler or external linker.

## Demonstrated compiler behavior

- Typed forward calls; helper functions before or after `main`; 16-argument sum; nested calls; two-way recursion; Fibonacci recursion; calls inside loops.
- A dynamic 320-operation helper called from `main` builds through ordinary `fast-build`, returns the expected Linux status (199), and passes `check`. This was an unsupported R184 fallback case.
- 256 functions (one `main` plus 255 helpers) compile and execute; a 257-function input is rejected. Prior R183 per-function/total-record limits remain enforced.
- The original R184 failed-fallback test now uses a still-unsupported `else if` wide-source construct after a genuine narrow capacity error, and verifies retained output and original diagnostics. Previously unsupported multi-function fallback is now a success test.
- Existing outputs are preserved when source parsing fails, and a changed wide backend is rejected by the CLI SHA-256 pin.

## Verification run on the release tree

| Gate | Result |
|---|---|
| `tests/r185/native_multifunction.sh` | 27 targeted checks passed |
| `tests/r184/automatic_wide_fallback.sh` | 56 assertions passed (updated for R185) |
| `tests/r183/native_source_growth.sh` | 90 dynamic/CFG checks and 700-edge stress passed |
| `tests/r182/native_optimizer.sh` | 267 optimizer, trap and wide-Machine checks passed |
| `tests/r180/differential_scalar.sh` | 120 original-vs-wide differential comparisons passed |
| `tests/r180/native_source_wide.sh` | 17 source and wide-Machine checks passed |
| `tests/r181/native_check.sh` | Assembly-native dispatch and integrity tests passed |
| `tests/r180/check_baseline_isa.sh` | Compiler CLI and wide backend mnemonic gate passed |
| `./kru bootstrap` and `./kru native-bootstrap` | Passed after updating native pins |
| `tests/r185/qemu_multifunction.sh` | **Not run:** QEMU unavailable here, exits 77/skips |

These are independent test groups with overlapping fixtures. They are not a formal proof or the entire historical suite. QEMU CPU-model compatibility remains unverified; the checked target is Linux x86-64-v1 with SSE2, not 32-bit x86, Windows or ARM.

## Footprint

For the shipped stripped ELF files, the standalone wide compiler remains **25,384 bytes**, the same on-disk ELF file size as R184; its `.text` section increases from **16,969** to **18,620** bytes and its reserved `.bss` from **23,527,280** to **23,603,088** bytes (+75,808 bytes reserved, not necessarily resident). The native driver ELF increases from **40,288 to 40,312 bytes**, mainly for revised help/version text and the new wide compiler pin. The new functions generate ordinary position-independent RX-code/NX-stack Linux executables through the existing backend; they are not linked into unrelated narrow outputs.

No end-to-end performance superiority is claimed. The fallback still incurs the cost of the failed narrow attempt; a stack-first wide backend can be slower than the narrow register allocator. Source multi-function compile-time and runtime measurements against tuned peers, QEMU model executions and the complete historical runtime inventory are not part of this release gate.

## Remaining unsolved work

R185 is **not** yet a complete unified compiler. The mature narrow typed HIR/SSA pipeline still uses byte-sized IDs; wide compilation is an automatic fallback for a strict supported subset. Cross-function inlining and interprocedural SSA passes are not introduced here. General aggregates, nested structures, first-class narrow integers/bool/f64 in source, arrays, pointers, writable globals, source-level memory/I/O, source-level SIMD, automatic CPU-feature multiversioning, DWARF/debug symbols, and wide-source `else if` remain unfinished. The backend still enforces 4,095 records/function, 65,535 records/module, 256 functions/module, and 8,192 tracked dense slots/function. The compiler binary itself is not PIE; the generated programs use position-independent code.

Next architectural gate: unify the wide typed frontend/HIR/SSA instead of relying on the fallback, then implement cross-function optimization on that verified representation. Preserve the complete pre-optimization validation and independent physical-transfer checks throughout the migration.
