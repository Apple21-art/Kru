# Atlas v1/v2 benchmark lab

This directory contains **developer-only** measurement programs, not components of Kru's canonical native compilation pipeline.

- `stream_i32_reference.c`: C reference with the same modular i32 arithmetic and either direct or atomic file output.
- `stream_compare.py`: six paths: native numeric41 direct/public, numeric42 public, C direct/atomic, optional R92 public, fixed full-output oracle SHA-256, interleaved process timings, GNU time child RSS and optional frozen R92 public CLI.
- `footprint.py`: all 13 `.kru` showcases, compile/run timings, executable bytes, native RSS and optional exact R92 comparison.
- `atlas_report.py`: reads recorded JSON and the 303-row Codex TSV to produce a non-promoting Atlas Part 1/Part 2 matrix. The user supplied Part 2 in the conversation; only Part 1 is checked into `docs/references`.

A quick smoke test is `bash tests/r93/run.sh`. Longer measurements and caveats are documented in `docs/R93-ATLAS-BENCHMARKING.md`.
