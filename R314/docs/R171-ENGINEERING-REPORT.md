# Kru R171 experimental — safe bounded inlining and exact wide/prime primitives

**Date:** 2026-11-12. **Base:** R170 experimental Working Kit. This is a tested
incremental update, **not** a completed new language or comprehensive scientific
library. The R167 Competition Atlas informs the choices: preserve the small
syscall-only compiler, keep optional libraries out of ordinary builds, prefer
exact shared primitives to duplicated arithmetic, and account for tradeoffs.

## 1. Compiler: optimizer-induced Machine-register exhaustion

**Reproduced baseline:** `fn f(x:i32)` with three arithmetic intermediate
bindings called repeatedly in `main`. R170 compiles and executes 22 calls,
but rejects 26 and greater with:

`ssa37: compiler capacity: maximum 254 Machine virtual registers per function during SSA lowering`

The function uses legitimate source constructs well below the frontend's
per-function record cap. The **compiler's greedy CFG inliner**, not the
original program, creates the additional pressure. A later SSA pass requires
private Machine-register identifiers for SSA definitions, PHIs, call staging
and edge copies. The old inliner checked only available HIR IDs/records.

**R171 change:** the inliner now checks the *calling function's* total record
count after expansion before committing a clone. The conservative threshold is
190 HIR records to leave room for lowering temporaries. If the candidate
exceeds it, Kru retains the original ordinary call. This adds no runtime
allocation, extra pass or new IR format. Nested and joined calls still undergo
normal SSA, Machine and native execution verification.

| Repeated calls | R170 fast-build | R171 build and fast-build | R171 exit code |
|---:|---|---|---:|
| 1 | Pass | Pass, byte-identical to R170 | 17 |
| 5 | Pass | Pass, byte-identical to R170 | 85 |
| 10 | Pass | Pass | 170 |
| 14 | Pass | Pass | 238 |
| 22 | Pass | Pass | 118 |
| 26 | Capacity failure | Pass | 186 |
| 30 | Capacity failure | Pass | 254 |
| 34 | Capacity failure | Pass | 66 |
| 42 | Capacity failure | Pass | 202 |
| 50 | Capacity failure | Pass | 82 |
| 60 | Capacity failure | Still capacity failure | — |

**Tradeoff:** this conservative guard reduces inlining even for some R170-valid
smaller functions. The `n=22` executable shrank from 1,513 to 1,306 bytes, but
retained calls may cost runtime cycles. R171 does **not** claim a runtime
speedup for that case. Improvements in acceptance must not be confused with
throughput. The test `n=60` still demonstrates the true 254-vreg architectural
limit. The 511 per-function record and 16-source-parameter caps are unchanged.
Removing them requires new versioned identity widths and scratch-safe lowering,
not integer wraparound or unsafe byte-register recycling.

## 2. Two more compact, optional exact integer functions

Added **to the existing, separately authenticated `modword170` native object**,
not into the always-loaded source compiler:

* `int kru_u64_mulwide171(u64 a,u64 b,u64 *lo,u64 *hi)`: exact two-limb
  128-bit product, checked pointer ranges, nonoverlapping outputs, and
  no writes on detected invalid arguments.
* `u64 kru_u64_isprime171(u64 n)`: deterministic Miller–Rabin for the complete
  unsigned 64-bit domain using the seven Sinclair bases. It reuses the
  existing exact `powmod170` and `mulmod170` routines, including their
  full-width high-word DIV safeguard. A base divisible by n is skipped,
  rather than misreporting a prime as composite. A fast initial 2/3/5/7
  trial removes common composites before modular powers.

`modword170.o` grew **1,448 → 2,352 bytes (+904 bytes)**. R171 still has no
runtime C library dependency. The object is delivered via
`./kru runtime object modword170 path.o`, pinned by a freshly originated
release registry and verified by `kru verify`. This is *object-level* library
breadth, not new language-level syntax, and the functions are variable-time;
**do not use them for secret-sensitive cryptography**.

The R171 test executes 45,000 random exact 128-bit wide products, 120,001
primality results against an exact sieve and boundary/pseudoprime checks,
plus bad-pointer atomicity checks. A separate local development check compared
7,499 random/near-u64 primality results with SymPy 1.14.0 and agreed on all.
The predecessor R170 test exercises the original seven APIs on 103,753
numerical/ABI assertions. No competitive speed claim for prime testing or
whole-number arithmetic is made here.

**Mathematical origin:** Forišek and Jančina, “Fast Primality Testing for
Integers That Fit into a Machine Word” (2015), Theorem 3:
https://ceur-ws.org/Vol-1326/020-Forisek.pdf . Code is independent assembly
and shares only the published deterministic witness set, not peer source.

## 3. Reproduction / integrity / footprint

```sh
python3 tests/r171/regression.py
python3 tests/r169_1/regression.py
python3 tests/r170/test_front170.py
python3 tests/r170/test_modword170.py
python3 tests/r170/test_core170.py
./kru native-bootstrap
python3 tools/development/rebuild_stages.py
./kru verify
```

The production `build`, `fast-build`, and authenticated object reconstruction
checks run with `PATH=/nonexistent`. Development scripts use the system
assembler/linker only to originate and independently check exact pinned native
images; they are never invoked by a normal Kru build. The release manifest
hashes its contents but remains **unsigned** and cannot authenticate the
publisher. The CLI and its base native compiler are still not PIE.

The native driver remains **35,488 bytes**; the fused compiler stage remains
**89,840 bytes**. The optional object is 2,352 bytes, and does not expand
source-generated programs that do not use it. No full cold-cache, RSS, high
contention, cross-CPU, or competitive runtime-speed benchmark was conducted.
In particular, EPYC results from earlier releases must not be presented as
Ryzen 9 9950X measurements.

## 4. Remaining blockers — explicitly unresolved

* **Architectural capacity**: 254 Machine vregs and 511 IR records per
  function; source HIR remains byte register coded. A versioned wider IR and
  independent allocator value-flow checker remain the foundation for a genuine
  scalable compiler.
* **Language substrate**: `u8/i8/u16/i16`, distinct first-class `bool` and
  binary64, arrays, pointers, load/store, writable static data, strings,
  source-visible IO, globals, user allocation and general struct ABI are
  not added in R171. Wider nested structs do not magically cross function ABIs.
* **Runtime/tooling**: proper ELF symbols/DWARF/filename maps, fine-grained
  traps and guarded recursion, PIE, signed supply-chain attestation and
  detailed pack diagnostics are still absent.
* **Numeric breadth**: no new QR planner, arbitrary-size FFT, GEMM retuning,
  sparse/AD/optimization or accurate-tail exp/tan implementation. Native
  `mulwide` and `isprime` support building that breadth; they do not substitute
  for it.

**Next technical gate**: introduce a 16-bit-or-wider versioned Machine value
ID with a separately checkable allocation transfer trace, retaining the old
byte-formats as a deliberately fast compact profile. Do not silently change
old ABI witness layouts or force every small build through a large compiler.
