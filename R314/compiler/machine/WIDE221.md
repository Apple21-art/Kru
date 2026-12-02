# R221 — live optimized-CFG verification and ELF publication safety

R221 extends the R220 freestanding assembly compiler without changing its generated-program ABI or instruction baseline.

- `wide179_verify.S` has a second may-not-be-undefined CFG dataflow mode: records eliminated by DVE are identity/fallthrough edges, not reaching definitions; living uses are checked again after all optimizer passes.
- `wide182_verify.S` creates a new slot-allocation epoch before the postoptimizer analysis; no old value-map stamps can yield undersized bitsets.
- `wide179.S` invokes both the production type/shape audit and the new must-definition proof before opening the output file. Invalid optimized output is rejected.
- Output ELF publication uses non-executable 0600 staging, caller-umask-preserving executable permission grant after a successful complete write, checked fchmod and close, and existing exclusive-create/no-follow fail-closed rules.
- `R221_VERIFY_NEGATIVE_TEST` is development-only assembler fault injection, tested by `tests/r221/native_integration.sh`. The native compiler itself has no Python, C, LLVM or libc dependency.

Limitations and measured overhead are recorded in `docs/R221-ENGINEERING-REPORT.md`. The whole language is not complete Kru 1.0.
