# R200: Typed native unsigned strength reduction and checked zero lowering

This is an integrated addition to the R182 constant-dataflow, R199 integer
emitter and regression infrastructure, not a new external implementation.

**IR operations**: 39 (u32 division), 40 (u32 remainder), 35 (u64 division),
36 (u64 remainder). The original typed Machine record layout stays unchanged.

The optimizer recognizes an exact, nonzero power-of-two denominator only
when its per-virtual-value fact is valid in the current basic-block epoch.
Facts are killed on mutation, calls, branches and loop entries by the
already-verified R182 dataflow. Markers are sideband, indexed by global
Machine-record ID, never persisted in generated executables. A proven zero
is marked separately for unconditional status-101 trapping.

Native lowering:

- u32 quotient: `shr eax, imm8`
- u64 quotient: `shr rax, imm8`
- u32 remainder (bit count 1–31): `and eax, imm8/imm32`
- u64 remainder (bit count 1–31): `and eax, imm8/imm32`, clearing high bits
- u64 remainder (bit count 32): `mov eax,eax` to retain exactly 32 low bits
- u64 remainder (bit count 33–63): `shl rax,k; shr rax,k`
- modulus 1: `xor eax,eax`; quotient by 1: no arithmetic instruction
- zero divisor proven: `jmp` to the existing trap-101 exit
- all other unsigned divisors: original checked native `div` instruction
- all signed divisors: unchanged checked `idiv` with overflow protection

The exact x86-64 baseline ISA is used without BMI or newer target extensions.
No C, LLVM, Python or external assembler is required to **compile programs**
with the distributed native `kru`/`kru-wide180` binaries. GNU `as`/`ld` are
still used for development-time recompilation of the compiler.

Limits: this pass does not implement whole-function range analysis,
branch-merge SCCP, signed reciprocal multiplication, full HIR/SSA unification,
vectorization, ownership or new CPU backends. Build/test with
`sh tools/development/rebuild_r200_native.sh`.
