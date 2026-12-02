# Kru R303 native scalar calls

Extract the working kit with Unix modes and symbolic links preserved. On Linux x86-64 the bundled compiler runs directly. The example below compiles a recursive Kru program through typed SSA and exits with status 55.

```sh
./kru cfg-native tests/r303/recursive.kru fib.elf
./fib.elf
echo "$?"
```

Use a fresh filename for each output. The compiler rejects an existing destination.

```sh
./kru emit-cfg-ssa tests/r303/recursive.kru fib.kssa
./kru emit-cfg-alloc tests/r303/recursive.kru fib.kreg
./kru cfg-native tests/r303/recursive.kru fib-stack.elf --stack-only
sh tools/development/rebuild_r303.sh
sh tools/development/run_r303_checks.sh --full
python3 benchmarks/r303/calls.py --output /tmp/kru-call-scorecard.json
```

Production compilation uses Kru's own assembly. Development checks use Python, GNU binutils, GCC, Clang and, for full compatibility checks, qemu-x86_64. Set KRU_BENCH_CLANG, KRU_BENCH_CLANG_LD, KRU_BENCH_GCC or KRU_QEMU_X86_64 when an external tool has a nonstandard path.

The direct SSA command accepts scalar integer functions, ordinary calls and recursion on Linux x86-64. The mature compiler remains available for broader language support. See [the engineering report](Kru-R303-Engineering-Report.md), [native format details](compiler/machine/WIDE303.md) and [raw benchmark samples](R303-Call-Benchmarks.json).
