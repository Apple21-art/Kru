# R302 — constant multiplication selection

`wide302_const_mul.S` selects baseline x86-64 instructions for a nonfolded
word multiply with a proven constant operand. R296's commuting places the
constant on the RHS. The allocated target already holds the other operand.
Both i32/u32 and i64/u64 use their exact modulo-2^width product semantics.

| Kind | Coefficient | Generated operation |
| --- | --- | --- |
| 0 | Other coefficients | Existing IMUL path, including wide materialization |
| 1 | Zero | XOR r32,r32, yielding a complete word64 zero too |
| 2 | One | Word32 self-MOV normalization; no word64 arithmetic instruction |
| 3 | All-one word / -1 | Width-correct NEG |
| 4 | A power of two | ADD for doubling, otherwise SHL by the valid bit index |
| 5 | 3, 5, 9 | LEA using base plus scaled index, without a memory read |
| 6/7 | Word64 2^k+1 or 2^k-1, coefficient > 0xffffffff | Preserve original target in RCX; SHL and ADD/SUB |
| 8 | Negative power, magnitude at least 256 | SHL then NEG |

Priority follows this table. A word's high-bit-only coefficient is a positive
power representation before its signed-negative alias is considered. Width32
constants are masked before classification. Every selected shift count is
strictly below the actual word width. RBP/R13 LEA bases get a required zero
displacement; all REX/ModRM/SIB fields use the actual destination register.
RAX handles spills, and RCX remains nonpersistent scratch. The source can be
live or dead and the literal can appear on either side of the source multiply.

Small adjacent-power coefficients retain compact IMUL. An exploratory broader
expansion did not establish a broad bitmix32 speedup and grew that fixture by
four bytes. Wide adjacent coefficients instead replace full MOVABS constant
materialization. Negative powers below magnitude 256 also retain IMUL, apart
from the -1 special case. This is an explicit cost policy, not a universal
latency or code-size guarantee; LEA's zero displacement can itself cost a byte.

No SSA, live intervals, CFG edges, summary decisions or public audit transports
are rewritten. A zero multiply still executes all preceding operand-producing
effects and traps. Multiply flags were not a predicate-fusion contract; later
comparisons/TESTs produce their own flags. Ordinary build, mature/unified
fallback provenance and output publication retain their existing behavior.

The independent host tests enumerate coefficient families, compute products
with Python integers, interpret canonical SSA and execute frozen R301 plus
new GPR/stack outputs. Every accepted multiply target is compared byte-for-byte
with GNU assembler output. A development-only C302_TEST_PLAN_REPORT reports
the selected source record, type, target, kind, coefficient, shift and output
offset; its ELF must match production. No host pointer is emitted in that
report, and the reporting code is absent from production.

Tests exercise all persistent GPRs and RAX, RBP/R13 displacement forms, every
power boundary, signedness, wraparound, random constants, live inputs, EOF,
effects/traps, deep 1024-record multiply chains and 1025-record rejection.
Five QEMU models directly compile and execute all nine selected/retained kinds.
Audit formats KSSA294, KREG295 v3 and KLOP297 are unchanged.

The scope remains one zero-argument scalar integer function, 1024 ordinary
records and 256 variables/blocks. It is not arbitrary coefficient addition-chain
synthesis, whole-loop algebraic simplification, call-aware allocation,
ownership/aggregate/FP/debug parity or full-language self-hosting. Native
self-hosting, full v1 and legacy retirement remain blocked.
