# R203: typed bit operations and runtime x86-64 feature selection

**Scope:** Native Linux x86-64 Machine/source backend. This is not a full
language-wide HIR/SSA, generalized register allocation, ownership or aggregate
ABI implementation.

## Typed Machine records

The existing fixed-width record/packet format is unchanged. Four canonical
unary opcodes are added; operand B and immediate must both be zero.

| Opcode | Source expression | Input tag | Result tag | Semantics |
|---|---|---|---|---|
| 80 | `popcnt32(u32)` | 4 | 1 (`i32`) | Number of set bits, range 0..32 |
| 81 | `popcnt64(u64)` | 3 | 1 (`i32`) | Number of set bits, range 0..64 |
| 82 | `ctz32(u32)` | 4 | 1 (`i32`) | Count low-order zero bits; **32** for zero |
| 83 | `ctz64(u64)` | 3 | 1 (`i32`) | Count low-order zero bits; **64** for zero |

These operations are checked by the source frontend, type/defined-use
validators and optimizer dependency tracking. Both typed Machine packets
and source programs are supported. Incorrect type tags, undefined sources,
nonzero unused fields and malformed options are rejected before publishing
an executable.

## Baseline versus automatic x86-64 dispatch

For the default `kru-wide180 SOURCE OUTPUT` compilation, the backend emits
runtime feature detection only in functions containing live bit-operation
records. Detection occurs **once per function invocation**, not once per
bit operation. The generated function saves `RBX` while executing CPUID,
caches feature bits in a private 8-byte frame location and restores `RBX`.
The function branches to a hardware path if supported; otherwise it uses a
baseline implementation:

- `popcnt32/popcnt64`: CPUID leaf 1 ECX bit 23 (POPCNT), else scalar SWAR.
- `ctz32/ctz64`: CPUID leaf 7 subleaf 0 EBX bit 3 (BMI1), else zero-safe BSF.
- If maximum basic CPUID leaf is less than seven, the BMI1 bit is zero.
- CPU brand/vendor is not used to choose the path.

`--baseline` removes the CPUID dispatch and optional instructions entirely
from the emitted program. It is allowed with `--debug` in either order:

    ./kru wide-build in.kru out.elf --baseline
    ./kru wide-build in.kru out.elf --debug --baseline

This mode uses the common baseline x86-64 ISA; it is not evidence of
execution on an older physical CPU or QEMU emulator.

## Debug information

R203 retains source-line/function DWARF v2 support from R202 and extends the
`--debug` output with `DW_TAG_base_type` entries for the ten native Machine
tags, typed return DIEs and `DW_TAG_formal_parameter` DIEs with generated
`arg_N` names for up to 16 parameters. These are type-level records; debug
variable locations, source parameter-name recovery, lexical scopes and
stack-machine variable tracking remain unimplemented.

## Resource/correctness boundaries

This compiler still relies on bounded 16-bit virtual identifiers and the
older narrower source/typed Machine protocol. Feature dispatch is
function-entry work and may make short functions slower; no general
performance speedup is asserted. The CPU-feature mask is immutable during
one function invocation but recalculated for each invocation. Only Linux
x86-64 is tested, without QEMU cross-generation verification.

## Reproduction

    sh tools/development/rebuild_r203_native.sh
    sh tests/r203/native_cpu_dispatch.sh

The rebuild requires GNU binutils and shell utilities **only for rebuilding
and testing the development kit**. The distributed `kru` and `kru-wide180`
production compilation path does not invoke Python, C, LLVM or an external
assembler.
