# Kru R297 — Native Loop Summary Working Kit

Continue from R296 with actual assembly SSA-to-Machine loop summarization.
The package includes native executables, source, historical libraries and
regressions, independent semantic/location audits and competitor measurements.

```sh
sh tools/development/rebuild_r297.sh
./kru cfg-native input.kru output.elf
./kru emit-cfg-loops input.kru output.klop
./kru unified-build input.kru output.elf
sh tools/development/run_r297_checks.sh --full
```

Use distinct output paths: publication never overwrites an existing entry.
`cfg-native` is the bounded experimental single-function integer SSA route.
`unified-build` retains explicit native full-language fallback selection.
Ordinary `build` remains available through the mature compiler.

See `compiler/machine/WIDE297.md`, `Kru-R297-Engineering-Report.md`,
`R297-Competitor-Scorecard.json`, and `R297-Benchmark-Results.json`.

The universal competitor target and full-language v1/legacy retirement gate
remain BLOCKED. The reports identify measured gains, losses and unmeasured
requirements explicitly. This release does not claim completion of v1.
