# Kru R302 — Native Constant Multiplication Working Kit

First-party assembly constant-multiply selection with exact word semantics,
independent instruction-encoding checks, complete compiler/source/history and
raw broad/coefficient benchmark cohorts.

```sh
sh tools/development/rebuild_r302.sh
./kru cfg-native input.kru output.elf
sh tools/development/run_r302_checks.sh --full
python3 benchmarks/r302/scorecard.py
python3 benchmarks/r302/feature_scorecard.py
```

Full checks require Python, GNU as/ld/objcopy and external qemu-x86_64 (or
KRU_QEMU_X86_64). Quick mode explicitly omits emulation. Benchmarks additionally
require external GCC/Clang; KRU_BENCH_CLANG and KRU_BENCH_CLANG_LD can select an
isolated reference installation. Neither compiler is used by production Kru.

Use fresh output names and preserve Unix modes/symlinks on extraction. Public
SSA, allocation and loop audit formats/contents retain R301 behavior. Read
compiler/machine/WIDE302.md, the engineering report and coverage matrix for the
explicit coefficient/cost policy and unsupported dimensions. Full v1,
self-hosting, legacy retirement and universal competitor superiority remain
BLOCKED; the mature full-language compiler remains required.
