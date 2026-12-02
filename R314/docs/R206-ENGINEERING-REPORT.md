# Kru R206 — Scoped Local Debugging, Frame Unwinding and Compact SysV Calls

## What this release actually does

R206 is a source-code and executable upgrade **built directly from the uploaded R205 working kit**, not a sketch or external replacement compiler. It modifies the Linux x86-64 assembly-native compiler and retains the full inherited sources, tools, tests and libraries. Compiling Kru source into a native executable still requires no C, Python, LLVM, runtime VM or garbage collector. Development-only test runners and archive/integrity tools may use operating-system utilities and Perl/Python.

The engineering goal was *correctness first*, then Pareto improvements: add debugger fidelity only for `--debug` builds, keep ordinary binaries compact, and reuse existing compiler intermediate data rather than inventing duplicate pipelines.

### 1. Lexical source locals and shadowing in DWARF

- During native frontend parsing, preserve the **original source spelling**, declared virtual value ID, and lexical range for `let`/`var` locals before source is lowered to Machine records.
- Track each declaration's enclosing block, including **shadowed names**, as separate DWARF `DW_TAG_variable` entries under scoped `DW_TAG_lexical_block` DIEs.
- Express materialized variable locations using true `DW_OP_breg6` (RBP-relative offset), not guessed register numbers. Variables that have no trustworthy materialized home do **not** receive a fabricated location entry.
- Maintain stable stack homes under `--debug`: prevent later register/value reuse from silently overwriting data still shown to the debugger. This can increase debug-build stack space, but the normal optimized path keeps its existing promotion behavior.
- Clamp the lexical visibility end of a function-ending scope to the **next function's entry** rather than its first Machine record (which follows the prologue). This prevents cross-function debugger visibility.

The debug-local record store is bounded (8,192 names/records, compact 256 KiB naming arena). This is a **deliberate finite limit**, not an unrestricted implementation.

### 2. Native `.debug_frame` with accurate return-side unwinding

- Generate a **non-allocated** `.debug_frame` section with DWARF v2 Common Information Entry and one Frame Description Entry per generated function.
- Model `push rbp`, frame-pointer setup, saved callee-saved register stores, and **each emitted LEAVE/RET**, including early returns. Before RET, unwinding correctly switches the Canonical Frame Address back to `rsp + 8`, and restores normal rules for subsequent code ranges.
- Keep section contents out of normal non-debug binaries. No linked runtime unwind interpreter is introduced.

`readelf --debug-dump=info` and `readelf --debug-dump=frames` parse the result without warnings in tested fixtures. A full interactive GDB validation and asynchronous/unusual unwind patterns are **not** claimed.

### 3. Smaller, semantically identical outgoing SysV call frames

For the current **at-most-16-parameter** implementation, spilled arguments never require the former wide displacements. Where applicable the native emitter now uses x86-64 short `sub/add rsp, imm8` stack adjustments and `[rsp + disp8]` outgoing argument stores rather than unnecessary `imm32`/`disp32` encodings. The semantic calling convention and register-bank logic added by R205 are preserved.

Measured on a dedicated test containing two calls passing 16 integer arguments, the **generated stripped ELF size** changed as follows:

| Fixture | R205 original | R206 optimized | Delta |
|---|---:|---:|---:|
| `tests/r206/large_call.kru` | 1,444 bytes | 1,372 bytes | **−72 B (−4.99%)** |

This is a fixture-specific code-size reduction, **not** a 5% whole-compiler, whole-library or execution-speed improvement. Both original R205 and R206 return the expected code 93; an early comparison harness incorrectly overwrote the observed exit status, which was identified and corrected.

### 4. Robust interrupted native file I/O

The compiler's direct Linux `read`/`write` loops retry syscall returns of `-EINTR` instead of incorrectly failing when a signal interrupts otherwise valid compilation I/O. The compiler remains native assembly and retains its existing error and partial-output handling.

## Files changed

- `compiler/machine/wide206_debug.S`: assembly implementation of compact source-local tracking, DWARF scoped variable DIEs and frame unwinding.
- `compiler/machine/wide179.S`, `wide180_source.S`, `wide202_debug.S`, `wide205_sysv_float_abi.S`: assembly integration into frontend, code emitter, debug ELF section layout and stable debug value homes.
- `compiler/native_driver/driver75.S`, `commands165.S`: synchronized R206 CLI version/help.
- `tests/r206/`: executable multi-mode test gate and source fixtures.
- `tools/development/rebuild_r206_native.sh`: full native rebuild plus all inherited regression gates.
- `tools/development/finalize_r206_manifest.pl`: reproducible payload hashes and release metadata.
- `kru`, `kru-wide180`, `compiler/machine/wide180.sha256`: rebuilt production binaries and embedded compiler digest.

## Reproducing and testing

From a clean extraction at the kit root (Linux x86-64; GNU `as`, `ld`, `readelf`, `objdump` and normal shell tooling):

```sh
sh tools/development/rebuild_r206_native.sh
sh tests/r206/native_lexical_unwind_and_compact_calls.sh
sha256sum -c SHA256SUMS
```

The rebuild script executes the R206 additions, 64 R205 SysV ABI/DWARF checks, the inherited optimizer, memory, ISA and compiler suites, and the native bootstrap. A separate release verification validates a clean archive extraction and its integrity manifest.

## Explicitly not completed

This remains a **Linux x86-64 assembly-native working compiler**, not an independently validated complete generalized language implementation. Significant gaps inherited from R205 remain: unified full-language HIR/SSA, unrestricted interference-aware register allocation, ownership/provenance-safe reclamation, aggregate and arbitrary external FFI ABIs, complete IEEE-754 semantic controls, complete DWARF register/value location lists, automatic multiversioning for arbitrary CPU families, non-x86 code generation, and actual QEMU cross-generation execution. Reusing a compact encoding is not proof of performance leadership. Those claims require separately verified implementations and differential testing.
