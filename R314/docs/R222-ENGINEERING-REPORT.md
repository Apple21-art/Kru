# Kru R222 — Engineering report

**Release:** R222 working kit, 13 November 2026. Baseline: R221 independently verified native compiler archive. **Not Kru 1.0.**

## Goal and architectural payoff

Avoid accumulating unrelated builtins without addressing compiler boundaries. This release is a coordinated native compiler/driver integration with two separate concrete changes:

1. **Typed IR interchange and a unified wide verifier entrypoint.** The existing typed binary Machine IR becomes an actual artifact via the production assembler-free compiler. Source IR can be exported once, verified independently, recompiled, and compared byte-for-byte with direct compilation. Public `kru emit-ir` and `kru wide-check` invoke the pinned native compiler, avoiding the legacy narrower frontend for these commands.
2. **Large-frame stack probing.** The existing machine emitter now guards each 4 KiB of frame growth using idempotent `or qword ptr [rsp],0`, preserving the complete SysV integer and XMM argument banks and original short-frame encodings. This mitigates stack-guard jumping by large, register-pressure-heavy functions.

The core compiler and CLI remain handwritten x86-64 assembly using direct Linux syscalls. `as` and `ld` are used **only to rebuild the compiler from source**, not to compile Kru programs. Python is used only by independent test scripts, report/packaging generation, and benchmark harnesses, not by the compiler.

## Code changes

- `compiler/machine/wide179.S`: `--emit-ir` and `--check` modes, separate validation and publication exits, IR copy after raw typing/definite-assignment checks, check-only path after optimized CFG proof, safe data-mode permissions, and page-stride stack frame emission.
- `compiler/native_driver/commands165.S`: new pinned `emit-ir` and `wide-check` commands, existing `wide-build` retained.
- `compiler/native_driver/driver75.S`: version update, native pinned driver rebuilt.
- `tests/r222/`: new portable shell-based regression suites plus one high-pressure source fixture; all new functionality passes optimized and baseline/combined build modes as appropriate.
- `tools/development/rebuild_r222_native.sh`: full source rebuild, focused suites, complete inherited tests, fixed-point native bootstrap.

## Verification evidence

| Gate | Evidence |
|---|---|
| Typed IR interchange | 216 new focused checks passed (`tests/r222/native_ir_pipeline.sh`) |
| Stack probes | 24 focused checks passed (`tests/r222/native_stack_probes.sh`) |
| Existing compiler behavior | Full inherited R221–R180 chain passed after R222 changes |
| ABI/correctness | Existing SysV mixed register/stack argument, recursion, buffer owner, IEEE, optimizer, DWARF, large-memory and CPU baseline suites passed |
| Native bootstrap | Fixed-point bootstrap passed |
| Determinism | Same optimized source compiled through typed IR and directly generates byte-identical ELF on the tested fixtures |
| Failure semantics | Invalid source/IR and contradictory options rejected; `--check` creates no file; `--emit-ir` never grants execute mode |

A historical R220 allocator byte-for-byte regression required a version-specific exception: page-probed large frames deliberately have different bytes. The test now requires an actual emitted probe on every difference and still checks matching exit statuses and stdout. For small functions, including existing floating-point and ABI fixtures, the original output remains unchanged in the measured sample.

## Size and performance trade-offs

- R221 stripped wide compiler: **74,448 bytes**; R222 stripped wide compiler: **74,448 bytes**. This reports file size; executable `.text` changes while ELF alignment absorbs that change.
- R221 native CLI: **42,472 bytes**; R222 native CLI: **42,720 bytes**.
- Large frames emit 12 bytes per full 4-KiB probe (7-byte subtraction plus 5-byte page touch), plus the existing remainder allocation if needed. Generated small functions do not grow from this feature.
- These additions do not imply a universal performance improvement. IR export/check require additional serialization and/or verifier work if used in a build pipeline; the user explicitly opts into them.

## Incomplete Kru 1.0 requirements

R222 **does not** introduce a unified HIR/SSA frontend, general value splitting and unrestricted XMM allocation, a static borrow/provenance checker, arbitrary aggregate/extern C ABI, comprehensive correctly rounded libm, AArch64 or other CPU backends, or an independent QEMU architecture matrix. The separate KRU 1.0 requirements and R221 completion gates remain open.

**Risk assessment:** The new IR boundary uses the same legacy wire protocol; all loaded IR is untrusted and revalidated. Source-line DWARF metadata is not preserved through the exported IR format. Stack probes assume the supported Linux/x86-64 page size and are not a substitute for platform-specific unwind or sanitizers.
