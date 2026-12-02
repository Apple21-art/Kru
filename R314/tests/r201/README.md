# R201 acceptance suite

`global_immutable_differential.sh` compares generated ELF execution and
standard output/error byte-for-byte against bundled pristine R200 on valid
source programs. It intentionally includes CFG joins, nested branches, loop
backedges, mutation, traps and effectful buffers/float use. An immutable
constant across a CFG join must never be mistaken for a mutable PHI.

`native_float_conversion.sh` independently verifies signed i64/f64 native
roundtrips, precision boundaries, truncation and checked status 101.

`raw_float_gate.sh` validates the typed Machine wire directly, including
five forms of malformed opcode/tag/operand records and the valid case. A bad
packet must be rejected without publishing an ELF.

`fixture_global_constants.kru` is the fixed code-size reproduction case.
No test requires a C, Python or LLVM production compiler.
