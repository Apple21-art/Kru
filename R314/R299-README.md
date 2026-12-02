# Kru R299 — Native Bit Transformation Working Kit

Actual assembly GF(2)-affine loop summarization, independent row-matrix
verification, full-state adversarial tests and direct GCC/Clang comparison.
The complete compiler, sources, historical libraries and tests are included.

```sh
sh tools/development/rebuild_r299.sh
./kru cfg-native input.kru output.elf
./kru emit-cfg-ssa input.kru output.kssa
./kru emit-cfg-alloc input.kru output.kreg
./kru emit-cfg-loops input.kru output.klop
python3 tools/verification/verify_loop_summaries298.py output.kssa output.kreg output.klop
sh tools/development/run_r299_checks.sh --full
```

Full verification requires Python, GNU assembly/link tools and an external
`qemu-x86_64` (or `KRU_QEMU_X86_64`). Quick mode explicitly omits QEMU.
Benchmarking requires external GCC and Clang; set `KRU_BENCH_CLANG` and, for
an isolated reference installation, `KRU_BENCH_CLANG_LD` as needed. These tools
are not invoked by production compiler commands or bundled as Kru backends.

Audit packets are now KLOP297 version 2; the bundled verifier reads v1/v2.
Use fresh output names and preserve Unix executable bits/symlinks on extraction.
Read `compiler/machine/WIDE299.md`, `Kru-R299-Engineering-Report.md`, the
coverage matrix and raw results. Full v1, legacy retirement and the universal
competitor target remain BLOCKED. Ordinary build and explicit unified fallback
routes remain available through the mature full-language compiler.
