# Wide218 native x86-64 compiler protocol delta

See `docs/R218-ENGINEERING-REPORT.md` for the complete engineering report and measurements.

- New source `sqrt64(f64)->f64` lowers to existing SSE2 opcode `61` with typed f64 arguments and result; former raw u64 carrier opcode remains valid.
- New raw Machine opcode **103**: `dst:u16` at `+1` (tag `i64` / `2`), `first_stage:u16` at `+3`, `nargs:u16` at `+5` (0 through 6), and `imm:u32` at `+7` (`0` required). Exactly `nargs+1` adjacent `MOV (opcode 11)` values must stage the syscall number and arguments, in typed `i64` registers, immediately ahead of the syscall record. Raw input validation rejects missing/mistyped/wrong-order stages; optimized debug type audit may accept equivalent transformed constant definitions after prior validation. The resulting code emits the Linux x86-64 kernel syscall convention, with raw `-errno` results.
- Opcode 103 is a mandatory optimizer effect barrier. The resulting virtual destination can be unused; this must not delete the syscall.
- `wide182_verify_input` reserves the full staged operand range, and its third-operand handling now calls `r214_has_third_value`.
- Straight-line XMM0 producer reuse uses the *final* `r209_target_bits` map; the generic RAX emitter peephole also uses it. R209 populates this bitmap in debug builds to prevent a real predecessor-skipping defect. The XMM reuse itself is disabled in debug builds.
- `--debug` builds run `r218_post_typecheck` after dead-value marking; the original pre-optimization definite-assignment verifier remains mandatory. No post-prune must-def re-verification claim is made because dead records are sideband markers rather than compacted SSA instructions.
- Program ABI unchanged: freestanding Linux x86-64-v1, SysV internal function calls, SSE2 baseline, no external libc/runtime required. No generic extern C ABI or AArch64 backend is introduced.

Rebuild with `sh tools/development/rebuild_r218_native.sh` and test with `sh tests/r218/native_multitrack.sh`.
