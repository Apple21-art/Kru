# Kru R309 native compiler working kit

R309 recovers source and Machine register capacity in the public Linux x86-64 compiler. The included imported program had failed in both R308 public build commands.

```sh
./kru build tests/r309/original.kru original.elf
./original.elf
echo "$?"
./kru unified-check tests/r309/original.kru
sh tools/development/rebuild_r309.sh
sh tools/development/run_r309_checks.sh --full
```

The example exits with 19 when all 24 numerical assertions pass. Use a fresh output name and extract with executable modes and symbolic links preserved. The full gate uses Python 3, GNU binutils, Perl, GCC, Clang and x86-64 QEMU user mode. KRU_BENCH_CLANG, KRU_BENCH_CLANG_LD, LD_LIBRARY_PATH and KRU_QEMU_X86_64 can select private installations. Read Kru-R309-Engineering-Report.md for measured costs, test coverage and remaining limits.

```sh
python3 benchmarks/r309/capacity.py --baseline /path/to/extracted-R308 --output timings.json
```
