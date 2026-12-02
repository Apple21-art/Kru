# Kru R187 — source I/O, short-circuit logic, u32 completeness and emission improvements

12 November 2026 · Linux x86-64 · Experimental, incomplete generalized compiler

## Implemented and production behavior

- Native source `putc(i32);` writes a single byte via Linux syscall. Values outside 0–255 trap with exit status 101. Opcode 38 is effectful and cannot be dead-code-eliminated.
- Native source `puts("literal");` writes an immutable payload stored **once** in the generated executable. `KRMSTR87` trailer and opcode 42 are independently bounds-checked and encoded via native RIP-relative relocation. Empty literal is a no-op. This is not a general string or memory API and partial writes are not retried.
- Source `bool` uses the i32 ABI as an alias (not a distinct Machine type), with canonical `true`/`false`, unary `!`, and short-circuit `&&`/`||`. Skipped checked operations do not trap.
- Added signedness-correct unsigned 32-bit quotient/remainder and checked logical right shift (Machine opcodes 39–41), including verified source lowering and safe native folding of known nontrapping cases.
- The native driver can try the wide frontend for narrow-stage capacity, undefined identifier, unknown type, or generic syntax errors. Retries happen only after narrow failure; successful narrow builds are untouched. Failed retries suppress their own stderr and preserve the original diagnostic, output atomicity and symlink defenses.
- A conservative native emitter peephole reuses the previously defined RAX value only in proven straight-line immediate-consumer cases; otherwise it emits the original stack reload.

## Measured code bytes (local environment, not cross-CPU performance proof)

| Fixture | R186 ELF | R187 ELF | Execution |
|---|---:|---:|---|
| 300 dynamically repeated additions in a loop | 7,363 B | 5,256 B | Both returned 132 |
| 12 stdout bytes via one static `puts` vs twelve `putc` | n/a | 365 B versus 1,138 B | Both printed `Hello, Kru!` plus newline |

Compilation speed and general runtime-speed dominance were not established. The native wide compiler binary and CLI hashes are pinned in their released manifests. Generated outputs remain position-independent, with an RX PT_LOAD and non-executable stack. Source compilation does not depend on a Python/C/LLVM runtime or toolchain.

## Verification gates

- New R187 source/I/O/boolean/trap/fallback and raw literal-Machine mutation suites.
- 160 independently computed deterministic unsigned-32-bit arithmetic executions (POSIX shell integer oracle).
- Inherited R180 source differential suite (120), R181 dispatch suite, R182 optimizer and trap suite, R183 wide source/CFG gate, R184 automatic fallback, R185 multi-function, R186 source boundary and baseline x86-64 ISA scan.
- Native bootstrap and checksum/native pin audit, with fresh ZIP extraction validation.
- QEMU model script included but **not executed**: qemu-user could not be installed in this environment (package refresh timed out). Static ISA scans do not replace actual CPU emulation.

## Remaining architecture

Full common wide HIR/SSA across all `.kru` features; arrays/pointers and safe source memory; aggregate ABIs and nested struct pass/return; first-class float syntax and semantics; runtime dynamic strings; debugger symbols/line maps; incremental function-level compilation; automatic target-specific multiversioning with tuned backends; real QEMU emulation and old Intel/AMD model certification; full long-running historical/numerical acceptance suites. General-performance superiority over GMP, OpenBLAS, FFTW, or mature optimizing compilers is **not established**.

R187 is a tested incremental compiler release, not the completed general-purpose architecture.
