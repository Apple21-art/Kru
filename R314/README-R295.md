# Kru R295 — native register allocation

The scalar SSA code generator now uses CFG-aware GPR allocation, real spills,
reused spill slots and scheduled physical PHI copies. It remains a strict
single-function integer profile, with no fallback in `cfg-native`.

```
sh tools/development/rebuild_r295.sh
./kru cfg-native input.kru output.elf
./kru cfg-native input.kru stack-reference.elf --stack-only
./kru emit-cfg-alloc input.kru allocation.kreg
sh tools/development/run_r295_checks.sh --full
```

See `Kru-R295-Engineering-Report.md` for measured gains and open v1 gates;
`compiler/machine/WIDE295.md` specifies allocation and the audit format.
`benchmarks/r295/compare.py` compares the current path, stack-only mode,
retained R294, mature wide compiler and a freestanding GCC -O2 reference.

Full-language SSA, calls/recursion, call-aware GPR/XMM ABI handling,
ownership/aggregate/FFI, floating-point/debug parity, CPU adaptation,
QEMU cross-generation validation and self-hosting remain open. **Keep the
mature backend; Kru v1 and legacy retirement remain blocked.**

ZIP extraction must preserve Unix symlinks and executable bits. Publication
requires an O_TMPFILE-supporting filesystem; use a Linux extraction tool.
