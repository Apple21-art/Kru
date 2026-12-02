# Kru R292 — Integrated compiler development kit

R292 connects the restricted SSA Machine path to the **normal process ABI** and
introduces an explicitly routed full-language compatibility driver. This is
not a completed replacement backend.

- `sh tools/experimental/r292/rebuild.sh` — build new *native assembly* bridge
  and emitter as one immutable, build-locked generation.
- `sh tools/experimental/r292/build_source.sh SOURCE.kru OUTPUT.elf` — strict
  experimental Machine compilation: no fallback and no output on error.
- `sh tools/experimental/r292/unified_build.sh SOURCE.kru OUTPUT.elf --auto` —
  opt-in transparent compatibility route across the mature native `build` and
  `wide-native` entrypoints; the selected backend is always printed.
- `--require-default`, `--require-wide` and `--require-machine` — enforce one
  backend, fail closed if it cannot compile a source.
- `sh tools/experimental/r292/run_regressions.sh` — integrated semantic,
  malformed-input, historical SSA/ABI/DWARF and release-integrity tests.
- `python3 tests/r292/benchmark_full_paths.py` — optional noisy local timing
  and process-tree RSS measurement; regenerates benchmark data and therefore
  is not part of the sealed post-test verification pass.

See `Kru-R292-Engineering-Report.md` for the exact tested scope, source-level
compiler support gaps, performance and **blocked** v1 legacy retirement gate.
