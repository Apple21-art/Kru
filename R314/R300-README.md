# Kru R300 — Native Operand Reuse Working Kit

First-party assembly read/write phase allocation and safe destructive-operand
reuse; complete compiler, source, historical libraries, tests and measurements.

```sh
sh tools/development/rebuild_r300.sh
./kru cfg-native input.kru output.elf
sh tools/development/run_r300_checks.sh --full
python3 benchmarks/r300/scorecard.py
```

Full checks require external qemu-x86_64 (or KRU_QEMU_X86_64), Python and GNU
assembly/link tools. Benchmarks need external GCC and Clang. Neither competitor
is bundled with or invoked by production compilation. KREG295 audit output is
now v3; the bundled verifier accepts v1/v2/v3. KSSA294 and KLOP297 are unchanged.
Use new output paths and preserve Unix modes/symlinks when extracting.

Read compiler/machine/WIDE300.md, Kru-R300-Engineering-Report.md and the coverage
matrix for exact bounds. Full v1 and legacy retirement remain BLOCKED.
