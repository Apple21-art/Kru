# Kru R278 — Forward-CFG SSA-guided dead definition emission

**Release date:** 2026-11-18  
**Status:** Bounded, tested opt-in compiler improvement; **Kru v1 unfinished**.

## Scope

R278 continues directly from R277. The `ssa-dce-native` native assembly path
now removes additional dead pure scalar definitions when all apparent source
register reads are **before** those definitions and the enclosing function
has **no backward control-flow edges**. R277's stricter whole-function
independent-use check is retained for every function with a backedge.

This addresses a real inefficiency in R277's double-gated DCE implementation
without removing the SSA correctness gate or changing the production backend.
It is not a new complete SSA-to-Machine backend and does not yet implement
parallel PHI-copy insertion, virtual register allocation or spilling.

## Native implementation

Changed production source:

- `compiler/machine/wide277_ssa_dce.S`: `r278_forward_suffix_eligibility`
  scans branch targets to enforce strictly forward-only CFGs, then visits
  records backwards while maintaining a conservative later-read bitmap.
  The previous R277 use scan and SSA live-origin veto remain intact.
- `compiler/native_driver/driver75.S`: native CLI reports R278.
- `tools/development/rebuild_r278.sh`: isolated private backend-pin include,
  locking, generation staging, atomic pointer selection, and both inherited
  SSA smoke tests and an additional forward-only dead-definition smoke test.

New offline test/documentation files:

- `tests/r278/test_forward_suffix_dce.py`: randomized expected-result and
  differential tests, including forward joins, nested joins, early reads,
  live writes, I/O and cyclic fallback.
- `tests/r278/test_generation_publisher.py`: independent generation/rollback
  tests for the R278 rebuild entrypoint.
- `compiler/machine/WIDE278.md`: precise algorithm and proof boundary.

Algorithmic details:

1. Before any elision, typed IR32 verification and source-owned SSA32
   verification/liveness are mandatory.
2. The pass accepts only four already allowlisted pure scalar opcodes
   (2, 3, 4, 11). Observable effects/traps are preserved.
3. The independent virtual-register gate over-approximates uses, including
   instruction operands, call argument banks, and paired return operands.
4. Forward-only CFGs permit a reverse read-after-definition scan without
   fixed-point loop analysis; any backedge disables this refinement for that
   entire function. The old R277 eligibility is retained.
5. The SSA live-origin pass clears all demanded definitions before the
   unchanged native IR32 code generator sees the output mask.

There is **no new persistent memory arena**: the existing source-use bitmap
is recycled, within R277's 32 MiB maximum opt-in allocation. The native
algorithm remains bounded and does not use C, Python, LLVM or a VM at runtime.

## Verification

| Suite | Observed result |
|---|---:|
| New R278 forward-only source differential | **747 checks passed**, 100 sources had smaller output |
| Retained R277 DCE/source differential | **3,108 checks passed** |
| Historical R242–R271 regression scripts | **35/35 passed** |
| Publication/rollback/migration regression | **34 checks passed** |
| Cooperative lock contention across all rebuild entrypoints | **87/87 protected** |
| Full IR32 malformed corpus (inherited historical script) | **3,200 tested**; no observed crash/timeout |

The tests are bounded differential evidence, **not** formal compiler
verification. All 35 inherited scripts were executed against R278's selected
versioned compiler generation. The R277 and R278 source tests were executed
against the newly built native compiler, including branch-join cases that
caught miscompilation in the original R277 development process.

## Concrete output changes and timing

With identical inputs and the same host, ELF sizes were:

| Fixture | R277 DCE | R278 DCE | Savings |
|---|---:|---:|---:|
| Early read, subsequently dead write | 564 bytes | **554 bytes** | 10 bytes |
| Forward conditional join with dead write | 649 bytes | **639 bytes** | 10 bytes |
| Loop backedge fallback | 667 bytes | **667 bytes** | 0 bytes |

70 randomized warm compilations per mode and fixture were recorded in
`Kru-R278-Benchmark-Results.json`. The median R277 vs R278 compile latencies
were 0.6151 vs 0.5973 ms for early-read dead writes, 0.5829 vs 0.6087 ms for
forward joins, and 0.5736 vs 0.5529 ms for loop fallback. These are short,
startup-dominated, noisy local measurements. They **do not** demonstrate
faster generated runtime or a general compiler speedup.

## Release integrity and safety boundary

R278 continues versioned native compiler/CLI pairs with a privately staged
SHA-256 backend pin. A cooperative `flock` protects all historical entrypoints;
a same-filesystem symlink rename selects one complete release generation.
The one-time transition to root symlinks must still occur offline; there is
no claim of power-loss durable atomic publication or signed provenance.
`./kru verify` checks the selected generation binaries, source pins, full
manifest and symlink inventory.

**Still outstanding for Kru v1:** actual SSA-to-Machine lowering with PHI
parallel copies and cycle-breaking, general register allocation and spills,
wide source operand IDs, aggregate/external ABI parity, ownership and
reclamation, complete IEEE/fenv semantics, DWARF parity, costed
vectorization/unrolling, CPU multiversioning and self-hosted bootstrap.
The old backend remains installed. The production `build` command is not
switched and the legacy retirement gate remains blocked.

## Rebuild

```sh
sh tools/development/rebuild_r278.sh
./.kru-current/kru ssa-pair-native sample.kru baseline.elf
./.kru-current/kru ssa-dce-native sample.kru optimized.elf
python3 tests/r278/test_forward_suffix_dce.py
python3 tests/r277/test_ssa_dce.py
python3 tests/r278/test_generation_publisher.py
python3 tests/r273/test_cross_generation_lock.py
./kru verify
```
