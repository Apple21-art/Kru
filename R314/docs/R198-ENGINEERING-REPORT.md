# Kru R198 — combined compiler optimization release

12 November 2026 · Linux x86-64 native compiler working kit

## Implementation overview

This release changes **four independent parts of the same verified native
compiler**, rather than delivering isolated optimizer releases:

1. **CFG:** `compiler/machine/wide198_cfg.S` threads chains of unconditional
   jumps after verification and before typed constant propagation.
2. **CSE:** `compiler/machine/wide197_cse.S` uses a four-way, 1024-set cache
   with version-validated entries and round-robin replacement, maintaining
   the original 4096-entry capacity.
3. **Integer algebra:** `compiler/machine/wide182_opt.S` simplifies known-zero
   and same-operand 32/64-bit bitwise operations and an unsigned comparison.
4. **Code generation:** `compiler/machine/wide179.S` uses smaller baseline
   x86-64 encodings for zero and selected positive 64-bit constants.

All four components run in the native compiler. The raw Machine verifier,
CPU-register allocation, stack coloring, tested 64-bit buffer operations,
zero-copy views and I/O support from earlier releases remain in place.

## Differential measurements

The following compare the same fixtures compiled by the untouched R197
binary and by R198. Both executables returned the same results.

| Fixture | R197 generated ELF | R198 generated ELF | Difference |
| --- | ---: | ---: | ---: |
| `ret 0` | 328 B | 325 B | -0.9% |
| dynamic i32 bitwise identities | 701 B | 630 B | -10.1% |
| dynamic i64 bitwise identities | 787 B | 690 B | -12.3% |
| colliding dynamic CSE entries | 681 B | 674 B | -1.0% |
| raw typed Machine 3-hop jump chain | 349 B | 339 B | -2.9% |

These are **code-size fixtures**, not broad performance benchmarks or
claims of runtime-speed improvements. Larger source programs may see no
change. The CSE cache remains block-local, as before.

## Verification

- R198 mixed source/raw typed-Machine differential suite: 185 checks against
  an untouched R197 binary, including 84 deterministic generated programs,
  input validation and stdout/exit-code equivalence.
- Full inherited native suite: R197/R196/R195/R194 allocation and optimizer
  tests; R193 large-memory including 5 GiB sparse mapping; R192/R191 native
  buffer views; R190 bulk buffers; R189 floating-point; R182 optimization;
  R184 fallback; R185 multi-function; typed-Machine malformed packet gate.
- Native bootstrap, CLI version and baseline x86-64 instruction mnemonic
  checks passed. The mnemonic scan is not a formal whole-program ISA proof.
- Integrity verification and fresh extraction are release packaging gates.

## What is not finished

R198 does **not** deliver unified full-language typed HIR/SSA, unrestricted
register allocation, general aggregate/FFI ABI, explicit ownership and
reclamation, complete IEEE-754 semantics, DWARF, interprocedural/global
optimizer, production CPU multiversioning, ARM backend, or proven QEMU
cross-generation portability. The preexisting compact Machine record format
and bounded analysis limits remain. The library catalog is inherited, not
newly revalidated feature-by-feature in this update.

Archive checksums provide integrity against accidental change, not
cryptographic provenance or a signed source release.
