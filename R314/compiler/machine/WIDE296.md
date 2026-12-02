# R296 — typed scalar optimization and native selection

This upgrades the R294/R295 single-function integer SSA path. Production
compilation remains first-party freestanding assembly; no GCC, Clang, LLVM,
Python, C runtime or assembler is invoked by `kru cfg-native`.

## Optimizations

- A typed fixed point folds literal-backed pure SSA arithmetic, bitwise,
  comparisons and valid shifts. Integer results wrap in their declared
  32/64-bit width. Invalid shift counts remain trapping operations even if
  their result is unused. GETC/PUTC never fold or reorder.
- Known constants rematerialize at use instead of consuming persistent GPRs
  or spill slots. The selector uses legal sign-extended imm8/imm32 forms,
  falling back to full-width literals when an x86 immediate cannot represent
  the value exactly. Valid known shift counts use immediate shifts with no
  runtime check; variable counts retain strict range checks.
- Integer ALU results target their allocated GPR directly. Spilled inputs can
  use memory operands. Commutative literal operands move into the immediate
  position. Signed/unsigned comparisons reverse their condition when swapping
  a literal LHS; comparison-only operands need not be copied through RAX.
- Sole-use same-block compare/BRZ pairs become CMP/Jcc without a temporary
  boolean. EQ(predicate,0/1) chains can invert/preserve that predicate when
  the intervening records emit no instructions. Global root use counts
  include incoming PHI edge operands, preventing unsafe fusion.
- Physical PHI transfers use direct GPR/GPR, GPR/stack, stack/GPR and
  rematerialized-constant moves. Cycles retain a dedicated temporary slot.
- Unconditional transfers to the next emitted block fall through. A false
  edge with no physical copies branches directly to its final block.
  Critical edges requiring copies retain explicit edge-specific code.
  Known branch conditions select their edge without runtime comparison.

Canonical SSA remains unchanged and independently interpretable. This is not
SCCP over arbitrary PHIs, loop algebra, rotation recognition, vectorization,
full-language lowering, or an optimal instruction selector.

## Allocation export version 2

`emit-cfg-alloc` still writes `KREG295!` with the same nine-u32 header and
five-u32 entry layout, but the version is now **2**. Read the canonical
`KSSA294!` graph alongside it. See WIDE295.md for the common layout.

| Entry location field | Meaning |
|---|---|
| 3, 5, 8, 9, 10, 13, 14, 15 | Allocated x86 GPR |
| 253 | Branch-only predicate node, not materialized; independently prove its compare/boolean-chain/BRZ use |
| 254 | Rematerialized pure constant; derive its value from canonical typed SSA |
| 255 | Stack-spilled, aliased or nonparticipating; inspect home/root fields |

Classes 253/254 have home zero, start `0xffffffff`, end zero. Alias IDs
retain their root mapping and do not get their own location. This audit
format is not an accepted code-generator input. Version-1 readers must
reject version 2 rather than silently interpreting its new location classes.

The independent verifier derives constant values and branch-only predicate
eligibility separately, then rebuilds CFG liveness, intervals, register
interference and spill-slot conflicts for materialized values.

## Verification and remaining limits

`tests/r296/test_scalar_selection.py` checks full-width arithmetic,
left/right immediates, sign-extension boundaries, all six source comparisons,
known/variable shifts and preserved traps, reused booleans and a BRZ leader
with another predecessor. It compares actual R296, stack-only, retained
R295, retained R294 and mature native routes with independent expectations.
The R295 pressure/rotation/mutation and R294 publication suites remain active.

Limits remain one zero-argument function, i32/u32/i64/u64, 1,024 records,
256 source vregs, 256 blocks and no incoming entry edges. Calls, aggregates,
ownership, float/fenv, FFI, DWARF/unwind, automatic CPU specialization,
QEMU coverage and native self-hosting remain open. The mature backend stays.
A pre-existing literal-left unsigned comparison inference gap remains: use
an explicitly typed constant. Both retained R295 and R296 reject the same
untyped reproducer; this is not fixed by the new instruction selector.

## Competitor target

`benchmarks/r296/scorecard.py` publishes every case against GCC -O2 and -O3,
including loop algebra and rotate cases the compiler currently loses. GCC
receives compact ELF layout and matching no-unwind flags. It reports actual
text bytes in addition to whole ELF size. Clang was unavailable. Unmeasured
language/library categories, CPU generations and unresolved near-ties keep
the all-competitor target BLOCKED. Semantic test success does not open it.
