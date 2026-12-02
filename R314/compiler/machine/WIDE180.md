# R180 native wide source frontend

`compiler/machine/wide180_source.S` is included by `wide179.S` and assembled into `kru-wide180`. `./kru wide-build input.kru output.elf` reads source directly and emits an ELF through the native 16-bit register pipeline. `./kru wide-build input.wmach output.elf` continues to accept the R179 machine packet.

**No Python, C, LLVM, shell, external assembler or linker runs during either compilation mode.** GNU `as`/`ld` are used once to originate a release binary. The public CLI checks its SHA-256 pin before `execve`.

Supported source subset and full known limitations are in `docs/R180-ENGINEERING-REPORT.md`. This source parser bypasses the previous SSA optimizer. It is deliberately strict: unsupported constructs fail instead of silently lowering with the wrong ABI. The 255-live-value test demonstrates end-to-end source-native 16-bit identifiers. Normal `kru build` remains on the R175 optimizing narrow frontend, so this is not yet complete source-wide migration.

To run executable fixtures, use `tests/r180/native_source_wide.sh` and `tests/r180/differential_scalar.sh`. With QEMU installed, use `tests/r180/qemu_cpu_matrix.sh` to test the early AMD/Intel CPU model matrix.
