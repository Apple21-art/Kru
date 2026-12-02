# R183 assembly-native wide source and verification

`compiler/machine/wide179.S` includes `wide180_source.S`,
`wide183_ops.S`, `wide183_for.S`, the native verifier, and the inherited
R182 typed optimizer/pruner. `kru wide-build input.kru output.elf` uses that
entirely native, hash-pinned compiler. No Python, C, LLVM, assembler or linker
runs in the source compilation path.

## Resource and structural contract

- `KRMAC178` header and 16-bit register identifiers unchanged.
- 4,095 records per function; 65,535 records per module; 256 functions in
  Machine input; source parser remains a single scalar main.
- Each function has at most 8,192 **mapped** dense value slots. The code
  rejects additional slots before writing into the fixed-point bitmaps.
- Definite-assignment dataflow: 1,024 bytes per active row, initialized
  separately in IN and OUT buffers, with 128 qwords per meet and transfer.
- Sparse incoming CFG edges: 4,096 u16 predecessor-list heads and up to
  8,192 u16 edge nodes. No per-block 512-predecessor ceiling.
- All source declarations copy initial values into distinct register IDs;
  nested lexical declarations can shadow outer names without sharing storage.
- `for` bounds are evaluated and snapshotted before the loop; `continue`
  jumps to the increment tail. Integer division, remainder and shift keep
  their native checked trap behavior.
- Zero runtime dependencies added to compiled programs.

Run `tests/r183/native_source_growth.sh`, `tests/r182/native_optimizer.sh`,
`tests/r180/native_source_wide.sh`, `tests/r180/differential_scalar.sh`, and
`tests/r181/native_check.sh`. QEMU matrix: `tests/r180/qemu_cpu_matrix.sh` on
a host where `qemu-x86_64` is installed. See `docs/R183-ENGINEERING-REPORT.md`.
