# Kru R175 — canonical-SSA correctness and compact 64-bit optimization

**Date:** 12 November 2026  
**Target:** Linux x86-64, syscall-only first-party compilation  
**Baseline:** R174 experimental Working Kit

## Release scope

This is a narrowly scoped compiler correctness/optimization release. R175 **does
not** complete the broader compiler redesign (wide IDs, aggregates, first-class
memory, floating types, DWARF or PIE), and it does not claim generalized
performance superiority over competing compilers.

### 1. Repair the production SSA replay invariant

A valid R174 program such as

```kru
fn main()->i32 { if 3<4 {ret 2;} ret 3; }
```

compiled and executed correctly through `build`, but `typed-ssa` followed by
`ssa-machine` failed with `ssa37: SSA replay differs from the canonical
reconstruction`. R174 had already constructed a reachable/predecessor CFG for
the R82 must-facts pass, then subsequently specialized a conditional edge. Its
final SSA construction reused the **old** reachable bitmap and predecessor
bitset. Replaying the serialized, optimized HIR with fresh state found the
correct reachability and serialized a different SSA body.

**Fix:** `cfg` now clears its 512-byte reachability map and 32,768-byte
predecessor bitset before every build. It recomputes both from the currently
validated HIR. This changes neither the wire format nor the correctness rules:
the final SSA must agree byte-for-byte with a clean reconstruction. This also
removes unreachable instructions from native lowering where stale flags had
previously retained them. The same reset is exercised for R161 function units.

### 2. Safe, typed, narrow-constant subset of 64-bit folding

The existing R174 basic-block fact scan gained support for:

- `i64` / `u64` addition and subtraction with exact, representable results;
- 64-bit equality on both widths;
- signed `i64` less-than and unsigned `u64` less-than.

This uses a separate **256-byte full-width-provenance map** in zero-initialized
memory. The existing 32-bit value table alone cannot prove a full-width value
following a 32-bit overflow or a zero-extension/sign-extension boundary.

A source 32-bit immediate is a 64-bit constant fact only under its exact
sign-extension semantics. A same-tag MOV propagates this proof. A 32-bit
operation can propagate it only when replaced by a nonnegative immediate whose
64-bit materialization agrees exactly. Unproved and high-bit-sensitive cases
continue through the original operations. Wide addition/subtraction never
materializes a result outside `[0, 2^31-1]`, and all unsupported operations
kill the destination's full-width proof. The pass does not speculate across
blocks, calls or joins, and does not remove trapping computations.

This is deliberately a **small proof-carrying optimization**, not full SCCP,
range analysis or arbitrary-precision constant evaluation. The existing
`i32`/`u32` folds and trap semantics remain unchanged.

### Binary footprint and generated output

| Artifact | R174 | R175 |
|---|---:|---:|
| Standalone SSA compiler ELF | 45,776 B | 45,776 B |
| Fused compiler ELF | 93,944 B | 93,944 B |
| Native CLI ELF | 35,720 B | 35,720 B |
| New extra BSS fact storage | — | 256 B |
| Constant-branch test executable | 618 B | 610 B |
| `i64` addition-and-cast test executable | 770 B | 693 B |
| Dynamic-loop test executable | 678 B | 678 B |

The SSA stage's executable **instructions** have grown even though its ELF file
length has not. Do not interpret equal file sizes as zero instruction growth.
R175 does not add runtime library dependencies or change public wire formats.

### Paired build measurements

The development script `tests/r175/bench_paired.py` uses 40 warm-cache pairs
per case and command, randomized old/new order, one process at a time,
independent emitted-ELF and execution checks, and an A/A timing control. Its
observed paired median R175/R174 ratios on the sandbox EPYC CPU were:

| Workload | `build` | `fast-build` |
|---|---:|---:|
| Constant branch | 1.003× | 1.028× |
| Small 64-bit arithmetic | 1.006× | 0.999× |
| Unchanged dynamic loop | 1.000× | 1.003× |

The same-binary A/A control was 1.026×. The ratios are close enough to
measurement noise that no general build-time gain or loss is claimed. This was
**not** run on the owner's Ryzen 9 9950X. Full paired raw timings and hashes
are in `docs/evidence/r175/build-paired.json`.

### Regression checks actually run

- `tests/r175/wide_fold_replay.py`: **2,560** checks, including both compiled
  build paths, byte-identity, executed integer oracles, typed SSA canonical
  replay, and independently rebuilt Machine-derived native ELF on each case.
  It includes 64-bit boundary values, 32-bit wraparound affecting later casts,
  mutable loops, source function reordering and unsigned high-word values.
- `tests/r174/optimization.py`: **965** optimizer checks.
- `tests/r169/mul_else_join.py`: **24** execution controls; zero rejections.
- `tests/r169/source_diagnostics.py`: **18/18** precise source diagnostics.
- `tests/r170/test_front170.py`: **228** source/ELF checks.
- `tests/r171/regression.py`: **22** compiler checks plus **165,017**
  independent arithmetic assertions and an authenticated object check.
- `tests/r172/test_front172.py`: **37** source/ELF checks.
- `tests/r173/test_for173.py`: **86** range-for checks;
  `tests/r173/fuzz_for173.py`: **360** differential runs.
- Native runtime regression suites retained **103,753** exact modular
  arithmetic checks, **60,018** memory/I/O checks and **131,544** bounded
  memory/ABI/narrow-integer assertions.
- `tests/r161/ssa_capacity.py`: 80-function/560-record composition,
  canonical replay and bad-input checks; `tests/r161/backend_capacity.py`:
  **28** late-function, 65,535-record and other capacity tests.
- Standard-library tamper/rejection checks passed.
- `./kru native-bootstrap` passed; all five compiler stage ledgers independently
  rebuilt to their exact pins using the development-only assembler.

The complete historical test inventory has **not** been executed. Tests are
empirical evidence for these fixtures, not a formal proof of all behavior.

### Integrity and limitations

Native image hashes are refreshed and the release has SHA-256 checksums.
Unsigned SHA-256 manifests provide consistency and tamper detection relative to
trusted pins, **not** publisher authentication. Normal source builds do not
invoke host GNU tools; they run the pinned syscall-only native toolchain.

**Remaining major compiler requirements:** versioned 16-bit-or-wider stable
value IDs; independently verified allocator transfers; lowering for arbitrary
aggregates and SysV memory classes; native source pointers/arrays, I/O and
static data; `u8`/`bool` and first-class floats; effect/memory/provenance SSA;
source filename and line tables with DWARF; PIE policy; and scalable modular
library APIs. The 254-register / 511-record bounds still apply. Capacity and
architecture expansion need a separate representation migration, not another
constant-folding rule.

**Next gate:** implement a sideband SSA-to-Machine value transfer verifier with
mutation tests (missing PHI edge move, invalid spill reload, call-clobbered
live value) before widening IDs or enabling speculative global optimization.
