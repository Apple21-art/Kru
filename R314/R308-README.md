# Kru R308 native loop working kit

Use the first-party scalar SSA compiler on x86-64 Linux. The example exercises an unsigned 64-bit input with its top bit set. It exits with status 19 on success.

```sh
./kru cfg-native tests/r308/masked.kru example.elf
./example.elf
echo "$?"
sh tools/development/rebuild_r308.sh
sh tools/development/run_r308_checks.sh --full
```

Extract with Unix modes and symlinks intact. Choose fresh output filenames. The full tests use Python 3, GNU binutils, Perl, GCC, Clang and QEMU x86-64 user mode. The optional specialist benchmark also uses GMP development headers and libraries. KRU_BENCH_GCC, KRU_BENCH_CLANG, KRU_BENCH_CLANG_LD, LD_LIBRARY_PATH and KRU_QEMU_X86_64 select private installations. The current feature, proof and limits are described in compiler/machine/WIDE308.md. Measurements and the tested compiler versions are in Kru-R308-Engineering-Report.md.

## Standard-library imports

Ordinary `kru build` and `kru unified-build` now resolve installed standard modules using the generation's native resolver and physical library directory. Both are selected together by the existing generation pointer. The library inventory covers the 85 source modules in the kit.

```sh
./kru build tests/r308/imports.kru import-example.elf
./import-example.elf
python3 tests/r308/test_import_inventory.py
```

Both combinatorics namespaces export `fibonacci(n:u64)`, which returns zero above 93, and the new `fibonacci_wrapping(n:u64)`, which returns the low 64 bits at any unsigned 64-bit index. The u32 and u64 bit-length functions return zero for a zero argument. The library benchmark compares the same public operations against pre-R308 source, C and GMP using an independently extracted R307 kit.

```sh
python3 benchmarks/r308/library.py --baseline-kit /path/to/extracted-R307 --rounds 25 --output lib-timings.json
```
