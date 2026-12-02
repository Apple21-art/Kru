# R288 source-derived Machine bridge

`ir32_machine288.S` is an independent native syscall-only program. It reads
canonical typed `KRMIR242` from stdin, validates a bounded *straight-line*
64-bit scalar subset, and writes a complete `KCFG284!` v2 packet to stdout.
Each assignment gets its own full-u32 SSA ID. These packets are then compiled
by the existing native `kru-ssa-machine-r287` emitter.

The bridge does **not** reuse the SSA verifier's graph, recover real source
control flow, or implement general compiler register allocation. The generated
two-edge CFG is synthetic and always selects its source-derived true arm.

Run the native-only stages with `sh build_source.sh SOURCE.kru OUTPUT.elf`.
Output paths must not already exist. A 64-bit little-endian result is printed
on stdout by the generated ELF, not returned as an exit status. The shell is
only a subprocess orchestrator; there is no Python/C/LLVM at compiler runtime.

Use `sh run_regressions.sh` for the host-side Python arithmetic/malformed
packet oracle and `python3 benchmark.py` for the optional benchmark.

Error 64 means invalid/unsupported IR32 with **zero translator output**.
Error 74 means I/O failure. More detailed limits are in the root R288 report.
