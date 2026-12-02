# Kru 1.0 — architectural completion gates (as of R221)

**Status:** open requirements. This is a release-quality definition of “finish everything,” not a claim that any of these gates is complete. The inherited `requirements/KRU_1_0_REQUIREMENTS.tsv` has additional spec and ecosystem requirements beyond these six architecture groups.

| Gate | Required production implementation | Evidence required before closing |
|---|---|---|
| Full-language frontend and HIR/SSA | One grammar/typed AST, resolved names and types, monomorphized HIR, dominance-correct SSA including block parameters/phi at joins and loop backedges; no split narrow/wide semantic behavior | Syntax/type conformance fixtures, differential old/new subset, SSA verifier, irreducible/exceptional CFG cases, fuzz and reducer reproductions |
| Register allocation and machine lowering | Unrestricted GPR/XMM value count with explicit spill/reload, fixed constraints, callee-save ABI, reentrancy, stack alignment and unwind descriptions | ABI torture matrix (integer, FP, mixed, aggregate), high-pressure spills/calls, differential disassembly/execution, benchmarks on multiple CPUs |
| Ownership, borrowing and reclamation | Static escape/provenance/alias rules for borrowed and moved values, stable revocable heap ownership, cleanup on every exit, dynamic fallback only where required | Compile-fail safety cases, long-running allocation cycles, cancellation/early exits, nested views, sanitizer equivalents and OS-level leak accounting |
| Aggregate ABI and external FFI | SysV classification for structs/unions/arrays/slices/enums, external symbol/library resolution and C interoperability; variadics only if formally specified | C/C++ sidecar ABI witness suite (test-only), small/large aggregates, stack spills, independent library calls, symbol/relocation validation |
| IEEE/Math | Fully specified NaN/signaling, infinities, subnormals, flags/rounding and specified transcendental accuracy; correct conversions for all widths | Exhaustive smaller-format/reference-based boundary sets, independent high-precision reference oracle, directed rounding, hardware variation |
| Portability | Explicit backend-agnostic MIR contracts, x86-64 feature fallback and at least one fully separate target such as AArch64, plus reproducible cross-builds | QEMU/emulator matrix and physical hardware CI, endian/ABI conformance, packaging per target, baseline ISA disassembly |

## Cross-cutting release standards

Every gate additionally requires: negative tests rejecting malformed input *before output publication*; deterministic exit/error behavior; reproducible clean extraction and rebuild; no undocumented execution dependency; measured hot/cold compile time, generated-code size, peak RSS and steady-state performance; structured source-level diagnostics; and independent reviewers for security-critical language semantics.

**Important:** R221's live-CFG proof is valuable but does not turn its mutable Machine IR into full SSA. The test suite does not establish unrestricted memory safety, ABI conformance for arbitrary aggregates, portability, or comprehensive mathematical correctness. Separate acceptance evidence is required for those claims.
