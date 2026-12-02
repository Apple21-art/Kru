# Kru R307 native recursion working kit

The first-party scalar SSA backend recognizes a pure class of two-call recurrences and evaluates them in logarithmic time. This includes Fibonacci, weighted variants, negative coefficients, and shifted base cases. R307 accepts typed IR32 and source through the existing `cfg-native` command on Linux x86-64.

Extract the ZIP with Unix modes and symlinks intact. The example computes a weighted recurrence at index 18,446,744,073,709,551,614. It checks the full 64-bit result and exits with status 19.

```sh
./kru cfg-native tests/r307/recurrence.kru recurrence.elf
./recurrence.elf
echo "$?"
sh tools/development/rebuild_r307.sh
sh tools/development/run_r307_checks.sh --full
python3 benchmarks/r307/kernel.py --output /tmp/r307-kernels.json --rounds 31
python3 benchmarks/r307/recursion.py --output /tmp/r307-benchmarks.json --rounds 25
```

Use a fresh pathname for compiler outputs. The full suite uses GCC, Clang, Python 3, Perl, GNU binutils and QEMU x86-64 user mode. Benchmarks use Linux procfs and GNU ld with compact executable support. KRU_BENCH_CLANG, KRU_BENCH_GCC, LD_LIBRARY_PATH, KRU_BENCH_CLANG_LD and KRU_QEMU_X86_64 select private toolchains as needed.

The [lowering rules](compiler/machine/WIDE307.md) state the acceptance conditions. The [coverage matrix](R307-Coverage-Matrix.json) identifies the tests. The [engineering report](Kru-R307-Engineering-Report.md) compares code generation and resources on this host.
