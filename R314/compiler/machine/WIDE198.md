# Kru R198 — combined native optimization and code generation

**Status:** tested, experimental Linux x86-64 wide Machine compiler. This is
not a unified general-purpose Kru HIR/SSA implementation.

## Pipeline and independent tracks

The **existing raw Machine verifier** runs first, before any transformation:

```text
KRMAC178 + KRMTYP78
  -> validate types + definite assignment + CFG
  -> R198 jump-only CFG threading
  -> R182 block-local integer constant propagation and identities
  -> R198 four-way expression cache (extension of R197 CSE)
  -> R182 reachability + dead-value pruning
  -> R194 lifetime-colored frame slots
  -> R195/R196 physical GPR selection
  -> R198 compact integer constant emitter + other x86-64 emission
  -> standalone ELF64 Linux binary
```

### 1. Control-flow simplification

`wide198_cfg.S` rewrites **only** branch/jump target indices that lead through
pure unconditional-jump records. It follows at most 64 links per target, and
leaves cycles or overlong chains alone. It does not cross calls, returns,
conditional branches, or side effects. It runs before R182 establishes
branch-entry barriers so dataflow facts are recomputed from the rewritten CFG.
The existing verifier has already checked the input jump targets.

### 2. Four-way CSE expression cache

`wide197_cse.S` now uses **1024 sets x four ways = 4096 expression entries**,
retaining the existing total table capacity with improved collision tolerance.
Exact operand identities, last-definition versions, operation codes, and
unchanged cached-result versions are still required. A new per-set, one-byte
round-robin victim cursor is used only if all four ways contain current-epoch
entries. Any mismatch or invalid cached value merely loses an optimization.
All existing trap, memory and effect exclusions remain.

### 3. Typed integer simplifications

`wide182_opt.S` additionally folds `x & 0`, `x | 0`, `x ^ 0`, `x & x`,
`x | x` and unsigned `x < x` for the existing checked, integer scalar
opcodes. The transformations use proven block-local zero facts; source
variables are not evaluated speculatively, and no I/O, memory, FP, or
potentially trapping operations are erased.

### 4. x86-64 constant encodings

`wide179.S` emits `xor eax,eax` for zero constants (2 bytes), uses the
32-bit `mov eax,imm32` (5 bytes, implicit zero extension) for applicable
nonnegative 64-bit immediate values, and keeps the sign-extending encoding
for negative immediate values. No AVX, BMI or newer CPU instruction is needed.

## Reproduce

```sh
sh tools/development/rebuild_r198_native.sh
# Optional differential test against the original R197 binary:
KRU_R197_REF=/path/to/R197/kru-wide180 sh tests/r198/multi_pass_native.sh
```

The compiler binary itself uses freestanding machine code and Linux syscalls.
GNU `as`/`ld`, shell, Perl, `awk` and `objcopy` are **development/testing tools
only**, not part of production Kru source compilation. This pass does not
implement cross-function global value numbering, SSA block arguments, a full
lifetime ownership system, arbitrary aggregate ABI, DWARF, ISA multiversioning,
ARM, or independent QEMU cross-generation certification.
