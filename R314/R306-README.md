# Kru R306 native compiler working kit

R306 emits short integer returns for complete functions that compute a verified fixed-trip affine recurrence. The scalar allocator scans the instruction positions present in each function. The direct native command is `cfg-native`.

Extract the ZIP preserving Unix modes and symbolic links. Each compiler output needs a fresh pathname. This example reads the letter A and exits with status 212.

```sh
./kru cfg-native tests/r306/affine_leaf.kru leaf.elf
printf A | ./leaf.elf
echo "$?"
sh tools/development/rebuild_r306.sh
sh tools/development/run_r306_checks.sh --full
python3 benchmarks/r306/scaling.py --output /tmp/r306-scale.json --rounds 9
python3 benchmarks/r306/calls.py --output /tmp/r306-calls.json --rounds 21
```

The complete gate needs Linux x86-64, Python 3, GNU binutils, Perl, GCC, Clang and x86-64 user-mode QEMU. The benchmarks use procfs and GNU ld with compact ELF support. For toolchains installed outside PATH, set KRU_BENCH_CLANG, KRU_BENCH_CLANG_LD, LD_LIBRARY_PATH and KRU_QEMU_X86_64 as appropriate.

The native rules and limits are in [WIDE306.md](compiler/machine/WIDE306.md). The [coverage matrix](R306-Coverage-Matrix.json) maps them to tests. The [engineering report](Kru-R306-Engineering-Report.md) summarizes the measurements and open requirements.
