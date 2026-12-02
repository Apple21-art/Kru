# R182 assembly-native optimizer for the wide Machine backend

The `kru-wide180` executable retains that pathname for public-CLI compatibility,
but the bytes are rebuilt from `wide179.S` + `wide179_verify.S` +
`wide179_types.S` + `wide180_source.S` + `wide182_verify.S` +
`wide182_opt.S` + `wide182_prune.S`. All code in the production path is
handwritten x86-64 assembly; there is no Python/C/LLVM or host assembler/linker
invocation when compiling source with `./kru wide-build`.

## Automatic pipeline

1. Parse either `KRMAC178` typed wide-Machine input or the documented R180
   scalar `.kru` subset. Keep the 16-bit register IDs untouched.
2. Validate the entire original typed packet, including dataflow. The
   `wide182_verify_input` pass explicitly reserves *every* original register
   identity before running the independent R179 must-definite-assignment check.
   It rejects an invalid input even if later passes would delete its bad uses.
3. `wide182_optimize` tracks 64-bit known facts in basic-block epochs. It
   resets facts at every incoming edge, branch, call and return. It folds
   defined 32/64-bit integer operations, comparisons, valid checked shifts,
   safe integer division/remainder and rotations. It preserves 32-bit
   zero-extension and 64-bit immediate restrictions.
4. Constant branches become unconditional jumps without changing record IDs.
   `wide182_prune` walks the *actual* post-specialization CFG and marks
   unreachable records. A backwards use-count pass removes only unobserved,
   trap-free calculations. Checked divide/shift, calls and floating-point
   operations are never removed merely because the return value is unused.
5. Codegen reserves dense stack locations only for surviving instructions,
   leaves absolute record/relocation identities stable, and emits a static PIE
   with an RX code segment and an NX stack.

The compiler uses overlapping, sequentially reused scratch tables. This
reduces total added BSS compared with disjoint per-pass allocations, without
placing any optimizer memory in emitted executables. The compiler does still
have a fixed-width capacity bound on records (511 per function); wide IDs do
not remove that separate limit.

## Safety and scope

- `gen_shift_check` was corrected to **emit** the `JAE trap101` branch rather
  than returning before it. For `count >= width`, native shifts now trap
  instead of silently allowing the CPU's masked shift count.
- Signed division folds only if the divisor is nonzero and the operands are
  not `INT_MIN / -1`. Zero divisors and overflow retain checked runtime traps.
- No FP arithmetic is folded: MXCSR, rounding environment and trap behavior
  are observable. The R181 CPU-adaptive library remains a separate optional
  native object, not an automatic source-level SIMD multiversioner.
- This is a typed wide-*Machine* optimizer plus the R180 wide-source subset.
  The older, complete `build` and `fast-build` commands keep their existing
  typed-HIR/SSA optimizer and their existing byte-ID source limits. There is
  still no general automatic target-clone and runtime-ISA-dispatch generation
  for arbitrary Kru functions.

## Verification and reproduction

Run `./tests/r182/native_optimizer.sh` (267 focused checks including 240
oracle-backed generated source cases, invalid IR, 255 dynamic live values,
full-width arithmetic, and traps), `./tests/r180/native_source_wide.sh` and
`./tests/r180/differential_scalar.sh`. Run `./tests/r181/native_check.sh` for
optional adaptive kernels and `./tests/r180/check_baseline_isa.sh` for the
conservative baseline ISA scan.

Release evidence: `docs/evidence/r182/`. The optional paired timing harness
requires the actual pinned R181 `kru-wide180` binary as its first argument.
`docs/R182-ENGINEERING-REPORT.md` records supported scope, ABI, footprint,
raw result interpretation and limitations.
