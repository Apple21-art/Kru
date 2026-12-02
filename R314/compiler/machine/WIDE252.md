# R252 strict wide-native backend invariants

The R251/R252 path compiles typed IR32 directly into freestanding x86-64 Linux
ELFs. The `ssa-wide-native` CLI enters via the native source/SSA path and never
uses the historical emitter as a fallback. Ordinary `kru build` is intentionally
left alone until full language and ABI parity are demonstrated.

- Signed `i32`/`i64` and unsigned `u32`/`u64` have distinct strict tags even
  where common native ALU instructions can represent both widths.
- Arithmetic right shifts are only for signed tags; unsigned right shifts
  are logical. Shift counts must be < 32 or < 64, respectively, and are
  validated at runtime (negative signed counts are also invalid).
- ROL/ROR count masking is intentional. Unsigned division checks zero;
  signed division also checks MIN/-1. Checked failures go to the single
  cold diagnostic thunk, status 101.
- POPCNT has a baseline scalar SWAR implementation; CTZ and CLZ use guarded
  BSF/BSR so zero returns the source width. No POPCNT/BMI flags are required.
- At 3+ uses of a SWAR helper or 6+ uses of a short zero-count helper, emit
  one relocation-free helper and short rel32 calls. An initial jump skips
  helper bodies at program entry; all single-use code remains inline.
- The predecessor proof's definition set must be updated whenever a new
  opcode that writes a destination register is accepted. Failure to do this
  causes valid SSA-lowered joins to be rejected; making the proof permissive
  instead could allow uninitialized reads.
- IR32 fields and `KRMSTR87` trailers must be validated completely before
  reading beyond their bounds or creating a produced ELF. Reject malformed
  inputs without output publication.

Maintain the explicit RED retirement gate until wide-only ABI, ownership,
resource scaling, DWARF, full FP semantics, QEMU, and bootstrap are verified.
