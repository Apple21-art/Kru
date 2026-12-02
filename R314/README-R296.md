# Kru R296 — native scalar optimization

Typed constant folding/rematerialization, direct allocated-destination ALU
selection, immediate operands/shifts, predicate fusion and better physical
copies/branch layout extend the verified scalar SSA path.

```
sh tools/development/rebuild_r296.sh
./kru cfg-native input.kru output.elf
./kru cfg-native input.kru reference.elf --stack-only
./kru emit-cfg-alloc input.kru output.kreg
sh tools/development/run_r296_checks.sh --full
python3 benchmarks/r296/scorecard.py
```

Read `Kru-R296-Engineering-Report.md` and `R296-Competitor-Scorecard.json`.
**The target of beating GCC and Clang across all supported work remains
BLOCKED.** The finite scorecard includes losses and unmeasured Clang results.
A passed compiler regression suite is not a performance-domination claim.

The new path is still one zero-argument integer function within checked
resource limits. Full-language v1, calls/ABI/ownership/FP/debug parity and
self-hosting remain open. The mature compiler is retained. The allocation
audit export is now version 2; see `compiler/machine/WIDE296.md`.

ZIP extraction must preserve Unix symlinks and executable bits. Native
publication requires an O_TMPFILE-supporting filesystem and fails closed.
