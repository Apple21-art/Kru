# Kru R290 — Native runtime-input source CFG and versioned experimental publication

**Status: tested experimental development kit. Kru v1 is not complete.** This release was developed directly against the R289 working kit. Its mature production compiler, selected R284 release, root launchers, backend pin, R288 and R289 native tools are preserved. The production `kru build` command is unchanged.

## Why this matters

R289 could translate one true source `if` join but required its predicate to be completely determined by constants. R290 demonstrates an actual runtime-dependent branch in native generated x86-64 code, with verified IR32 input provenance and predecessor-specific PHI transfer behavior. The same emitted ELF executes different branches when supplied different bytes on Linux stdin.

## Implementation

- `tools/experimental/r290/ir32_machine290.S`: strict native x86-64 translator of real source-emitted typed IR32. Its accepted dynamic subset is a single `getc()` operation, an optional coalesced i32 copy, a direct signed constant comparison, an optional canonical boolean inversion and exactly one structured forward `if` join. The frontend's comparison opcodes 9 (equality), 12 (signed less-than), and 14 (equality to zero, only when used as a one-time inversion) are validated for the admitted shapes. Existing R289 scalar and PHI arm lowering is retained. Unsupported expressions and unproved I/O/effect order reject with status 64 and zero output.
- `tools/experimental/r290/ssa_machine290.S`: accepts `KCFG284!` version 2 **without changing emitted bytes**, and v3 with a validated runtime input slot, threshold slot, comparison mode and inversion bit. It emits a native syscall to read one byte; widens 0–255, maps EOF to `-1`, retains negative Linux errno on failure; performs the signed comparison and then branches to the verified true or false Machine predecessor block. It uses the existing R282 PHI transfer and R287-based bounded physical RHS register/cache machinery. The generated ELF contains executable code in an RX load segment and a non-executable stack.
- The v3 16-byte header extension is documented in `tools/experimental/r290/README.md` and the v2 input format is preserved. GPR/XMM PHI values remain spill-backed across the join.
- `tools/experimental/r290/rebuild.sh`: one kernel-managed shared writer lock, isolated candidate compilation, runtime true/false/EOF stop-ship smoke tests, v2 byte-identity smoke tests, immutable content-addressed generation directory, and single atomic `CURRENT` generation-pointer rename. `build_source.sh` pins the selected generation once and publishes complete output by a no-overwrite hard link.

## Functional scope

The accepted source is zero-argument, one-function `i64`/`u64` scalar return with at most one forward structured `if` (with or without `else`), a pure scalar entry aside from exactly one `getc()`, and direct comparison of the input or an immutable input copy to a signed `i32` constant. Supported operators are `>`, `<`, `==`, `!=`, `>=`, `<=`. Both arm results use the existing bounded arithmetic/PHI machinery. Existing R289 constant-predicate source programs are unchanged and use the old wire protocol.

**Not supported:** multiple reads, source loops, multiple/nested joins, input-dependent arithmetic before comparison, arbitrary booleans, source calls, buffers/ownership, complete FFI/aggregate ABI, DWARF, native bootstrap, general register allocation, or CPU-adaptive auto-vectorization. The generated ELF prints exactly eight raw little-endian output bytes and exits zero; the mature compiler normally encodes the result in the process exit code. Differential tests normalize those conventions.

## Verification

| Suite | Observed result |
|---|---:|
| R290 randomized real-source runtime differential | 2,372 assertions passed |
| R290 rollback, writer lock and output publication | 8 checks passed |
| Retained R289 source CFG differential | 2,085 assertions passed |
| Retained R289 compact native ELF | 604 assertions passed |
| Retained R288 source translator | 2,477 assertions passed |
| Retained R289 release safety | 10 checks passed |
| **Combined suite assertions/checks** | **7,556 passed** |

R290's source suite includes 85 generated programs across all six predicate forms, comparisons against independent mathematical expectations and the mature compiler for EOF and boundary bytes, 12 one-arm branch cases, malformed Machine v3 header rejections, unsupported effects, and byte-identical v2 packet/ELF comparisons. The mature compiler's 35 historical scripts were not independently rerun because its installed binaries are unchanged.

Additional archive verification and native clean-rebuild results are recorded in `Kru-R290-Verification.json`.

## Performance

See `Kru-R290-Benchmarks.json` for 100-iteration local startup-to-output medians and p95s. The dynamic predicate example generates a **638-byte** executable versus **526 bytes** for the mature `wide-native` output. The extra bytes include input handling, the synthetic two-predecessor CFG and spill-backed PHI transfer. This release targets semantic coverage, **not** a smaller generated ELF or faster runtime. Generated execution speed and peak resident memory have not been established.

## Integrity / retirement decisions

Manifest hashing detects unintended changes within the distributed tree but is **unsigned**: it is not a signature or supply-chain authentication guarantee. The generation publication protocol is atomic for cooperative readers that pin `CURRENT` once and retains the shared writer-lock rule. It does not call `fsync` and is not a complete power-failure durability solution.

**Do not retire the mature backend**. Full source HIR/SSA, general CFGs/loops/calls, lifetime-aware call-safe allocation, full ABI/ownership/debug/FP semantics, auto-vectorization, cross-generation testing and self-hosted bootstrap are still incomplete and require broad differential gates.
