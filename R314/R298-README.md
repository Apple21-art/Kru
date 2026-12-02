# Kru R298 — Native Correctness Working Kit

Native positive-stride loop summaries, independent transformation verification,
full-bit adversarial execution, publication race tests and explicit coverage.
The kit includes the complete native toolchain, assembly sources, historical
libraries and regression suites.

```sh
sh tools/development/rebuild_r298.sh
./kru cfg-native input.kru output.elf
./kru emit-cfg-ssa input.kru output.kssa
./kru emit-cfg-alloc input.kru output.kreg
./kru emit-cfg-loops input.kru output.klop
python3 tools/verification/verify_loop_summaries298.py output.kssa output.kreg output.klop
sh tools/development/run_r298_checks.sh --full
```

Use fresh output names: publication never replaces an existing entry.
`cfg-native` is the bounded experimental integer SSA route. Use ordinary
`build` or `unified-build` for their documented mature/full-language routes;
unified fallback selection remains explicit. Extract preserving Unix symlinks
and executable modes. Unsupported anonymous-inode filesystems fail closed.

Read `Kru-R298-Engineering-Report.md`, `compiler/machine/WIDE298.md`,
`R298-Coverage-Matrix.json` and `TESTING_REQUIREMENTS.md`. A finite tested
profile is not full-language parity or proof of every program. Full v1,
legacy retirement and universal competitor goals remain BLOCKED.
