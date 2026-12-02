# Kru R301 — Native Loop Layout Working Kit

First-party assembly block permutation and conditional-edge inversion for the
bounded integer SSA compiler. Full source, native executables, historical
libraries, tests, independent oracles and raw benchmark results are included.

```sh
sh tools/development/rebuild_r301.sh
./kru cfg-native input.kru output.elf
sh tools/development/run_r301_checks.sh --full
python3 benchmarks/r301/scorecard.py
```

Full tests require external qemu-x86_64 (or KRU_QEMU_X86_64), Python and GNU
assembly/link tools. Quick mode explicitly omits emulation. Benchmarks require
external GCC/Clang; KRU_BENCH_CLANG and KRU_BENCH_CLANG_LD can select an isolated
reference installation. These tools are not production compiler dependencies.

KSSA294, KREG295 v3 and KLOP297 formats/contents are unchanged from R300.
Only physical emission changes; no loop body/header operations are speculated
or removed by this pass. Keep fresh output paths and preserve Unix modes and
symlinks on extraction. Read compiler/machine/WIDE301.md, the engineering report
and coverage matrix for exact scope and remaining gaps. Full v1, self-hosting,
legacy retirement and universal competitor superiority remain BLOCKED.
