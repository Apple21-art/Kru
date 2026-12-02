# Kru R294 — native scalar CFG SSA

This release adds direct source -> typed scalar SSA -> x86-64 Machine
emission for one zero-argument integer function, including nested branches,
loops, early returns, critical edges and irreducible CFGs. It is a genuine
SSA emitter, with no mature-codegen fallback in the new command.

```
sh tools/development/rebuild_r294.sh
./kru cfg-native input.kru output.elf
./kru emit-cfg-ssa input.kru output.kssa
sh tools/development/run_r294_checks.sh --full
```

Read `Kru-R294-Engineering-Report.md` for measured comparisons, tests and
outstanding gates. `compiler/machine/WIDE294.md` specifies the supported
profile and graph format. `R294-Benchmark-Results.json` includes workloads,
compiler/runtime timings, executable sizes and measured backend memory.

The supported SSA profile is capped at 1,024 records / 256 vregs / 256
blocks. It does not implement multi-function calls, general register
allocation, ownership, aggregate/FFI, floating-point/debug parity,
CPU-adaptive SIMD, QEMU coverage or self-hosting. The mature compiler is
retained. **Kru v1 and legacy retirement remain blocked.**

The source archive's root `kru` and `kru-wide180` symlinks select an immutable
R294 generation. ZIP extractors must preserve Unix symlinks and executable
bits; use a Linux extraction tool. Native output publication requires an
`O_TMPFILE`-supporting filesystem and fails closed otherwise.
