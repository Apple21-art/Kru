# Kru R304 native loop-call inlining

The Linux x86-64 `cfg-native` command builds eligible calls inside loops directly into their caller. The compiler can then apply its existing optimizations to operations on both sides of the former call. An affine helper called a million times is one measured example. The kit includes the first-party compiler binaries, assembly source, working release generations and test inputs.

Extract the ZIP on Linux using a tool that preserves Unix modes and symbolic links. Use fresh output names.

```sh
./kru cfg-native tests/r304/inline_smoke.kru inline.elf
./inline.elf
echo "$?"   # expected 19
./kru emit-cfg-ssa tests/r304/inline_smoke.kru inline.ssa
./kru cfg-native tests/r304/inline_smoke.kru inline-stack.elf --stack-only
sh tools/development/rebuild_r304.sh
sh tools/development/run_r304_checks.sh --full
python3 benchmarks/r304/calls.py --rounds 25 --output /tmp/kru-r304.json
```

Production compilation uses Kru assembly. Full verification also requires Linux x86-64, GNU binutils, Python 3, GCC, Clang, QEMU x86-64 user mode and the shell utilities used by the historical tests. Use `KRU_BENCH_CLANG`, `KRU_BENCH_CLANG_LD`, `KRU_BENCH_GCC` and `KRU_QEMU_X86_64` for nonstandard installations. The benchmark records compiled program memory at the first blocking input read. This measurement needs access to the child process through Linux procfs. A recent GNU linker with support for `-z nosectionheader` is required to reproduce the compact reference executables.

Read [the engineering report](Kru-R304-Engineering-Report.md), [backend details](compiler/machine/WIDE304.md), [coverage matrix](R304-Coverage-Matrix.json) and [four-workload benchmark samples](R304-Inline-Benchmarks.json).
