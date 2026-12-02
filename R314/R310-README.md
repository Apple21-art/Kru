# Kru R310

R310 adds integer accumulator code generation to the public Linux x86-64 compiler. The assembly emitter tracks the original argument, literal definitions and the current arithmetic result throughout eligible single-argument leaves. Checked casts during frontend capacity replay share a verified failure block. This keeps the return type from overwriting a reusable arithmetic slot. The same integer emitter runs in the fused and standalone Machine stages.

```sh
./kru build tests/r310/integer_mix.kru checksum.elf
./checksum.elf
echo "$?"
./kru unified-check tests/r310/integer_mix.kru
sh tools/development/rebuild_r310.sh
sh tools/development/run_r310_checks.sh --full
python3 benchmarks/r310/compare.py /tmp/kru-r310-benchmark.json
```

The sample returns 19 on success. Give the compiler a new output name for each build. The full test suite uses Python 3, GNU binutils, Perl, GCC and x86-64 QEMU user mode. The comparative benchmark also uses Clang. The private-tool environment variables from R309 still work. Extract the ZIP with a tool that preserves Linux symlinks and executable modes.

See Kru-R310-Engineering-Report.md for measured speed and size. R310-Benchmarks.json contains all individual rounds, complete generated sources, reference outputs and kernel disassembly. The supported Machine domain is defined in R310-Coverage-Matrix.json and compiler/machine/accumulator310.S. Current v1 work still includes allocation and spilling across general control-flow graphs.
