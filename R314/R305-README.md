# Kru R305 native SSA working kit

Kru R305 accepts more compiler-generated temporaries and call arguments within the scalar SSA path. The 514-function test source from the module-scaling experiment now builds directly. This release uses Kru’s own Linux x86-64 assembly frontend, optimizer and code generator.

Extract the ZIP with Unix permissions and symbolic links intact. Use a fresh filename for each output.

```sh
./kru cfg-native tests/r304/inline_smoke.kru example.elf
./example.elf
echo "$?"   # expected 19
sh tools/development/rebuild_r305.sh
sh tools/development/run_r305_checks.sh --full
python3 benchmarks/r305/scaling.py . /tmp/kru-r305-scaling.json --rounds 7
python3 benchmarks/r305/calls.py --output /tmp/kru-r305-calls.json --rounds 25
```

The full verification uses GNU binutils, Perl, Python, GCC, Clang and QEMU x86-64 user mode. The comparative benchmarks require GNU ld with support for compact executables and Linux procfs access to a child process. Set KRU_BENCH_CLANG, KRU_BENCH_GCC, KRU_BENCH_CLANG_LD and KRU_QEMU_X86_64 for nonstandard toolchain paths. When using a private Clang installation for the scaling benchmark, expose its libraries through LD_LIBRARY_PATH.

Read [the engineering report](Kru-R305-Engineering-Report.md), [the storage contract](compiler/machine/WIDE305.md) and [the coverage matrix](R305-Coverage-Matrix.json).
