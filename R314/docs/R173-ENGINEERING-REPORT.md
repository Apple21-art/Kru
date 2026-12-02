# Kru R173 Experimental — Source Range-For

**Date:** 2026-11-12  
**Target:** Linux x86-64 SysV, freestanding compiler stages  
**Base:** R172 Experimental Working Kit

## Status

This is a **verified incremental** compiler release, not the completion of
Kru's language/runtime/science roadmap. The main change is a real source-level
range-for that reaches the existing verified SSA and native ELF backend.
R172 native memory and I/O objects remain optional and are **not** newly
callable from `.kru` source.

## Implemented contract

Syntax: `for NAME in START..END { BODY }`

- START and END are each evaluated **once**, left to right, before the NAME
  binding exists. END is captured as a distinct SSA snapshot, including when
  it references a mutable outer local.
- Both bounds must have the **same** scalar type: `i32`, `u32`, `i64`, `u64`.
  Implicit cross-width conversions are rejected. Signedness follows the
  existing typed comparison opcode.
- The body sees NAME as a **lexically scoped immutable** integer binding.
  Rebinding or modifying it in source is rejected. A shadowed outer name is
  restored after the loop; the index is inaccessible outside its body.
- Iteration counts upward by one while index < END (exclusive). Empty and
  descending-by-input ranges execute zero times. There is no custom step,
  inclusive `..=`, reverse direction, or iterator protocol in R173.
- `continue` jumps to the increment, then the condition. `break` jumps to
  the end of its innermost loop. Nested `while`/`loop`/`for` use distinct
  loop tags. A full-width signed/unsigned index cannot overflow from a valid
  exclusive range, because END itself is representable in the same type.
- No new instruction opcode, allocation policy, standard-library dependency,
  linker section, or system call has been added. Loop lowering reuses scalar
  `MOVE`, `CONST`, `LESS`, `ADD`, `BRZ`, and `JUMP` records already verified by
  downstream stages. Existing 254-vreg and 511-record limits apply normally.

**Examples:**

```kru
fn sum(n:i32)->i32 {
    var total:=0;
    for i in 0..n { total+=i; }
    ret total;
}
fn main()->i32 { ret sum(5); }
```

The semantic tests also cover one-time evaluation of mutable outer variables,
type-context restoration, negative starts, nested `break`/`continue`, and
lexical shadowing. The implementation does not silently rewrite `for` to an
unrolled sequence, so it does not multiply code size by the iteration count.

## Verification

Run from the extracted archive root:

```
python3 tests/r173/test_for173.py
python3 tests/r173/fuzz_for173.py
python3 tests/r172/test_front172.py
python3 tests/r171/regression.py
python3 tests/r170/test_front170.py
python3 tests/r170/test_modword170.py
python3 tests/r170/test_core170.py
python3 tests/r172/test_core172.py
python3 tests/r169_1/regression.py
python3 tests/r169/source_diagnostics.py
python3 tests/r169/mul_else_join.py
python3 tests/r169/stdlib_integrity.py
./kru native-bootstrap
python3 tools/development/rebuild_stages.py
./kru verify
```

Tests executed in the build environment:

- **86** R173 paired source/ELF checks: 24 positive programs built and executed
  through both entry paths (also compare ELF bytes), and 7 rejection fixtures
  checked through both paths.
- **360** deterministic randomized differential executions: 180 varied signed
  integer ranges run in `build` and `fast-build`, compared with Python loop
  semantics including `continue`, `break`, and mutated endpoint variables.
- Inherited frontend/executable: 37 R172, 21 R171, 228 R170, 33 R169.1;
  18 precise diagnostic controls; 24 multiply/branch controls.
- Inherited independent arithmetic and buffer tests: R171 **165,017**,
  R170 math **103,753**, R170 memory/I/O **60,018**, and R172 core **131,544**
  assertions. These test the retained optional native modules, not new R173
  source APIs.
- Inherited standard-library mutation/integrity tests pass.
- Native bootstrap verifies R0/R1/R2 and pinned executables. All five compiler
  stage sources reproduce their released stage images byte-for-byte.

These are focused regression results. They do not establish that every
historical integration suite, arbitrary source program, or performance
workload has been exhaustively tested.

## Footprint and build latency

| Release artifact | R172 | R173 | Delta |
|---|---:|---:|---:|
| Native `kru` CLI | 35,720 B | 35,720 B | 0 B |
| Fused compiler image | 89,840 B | 89,848 B | +8 B |
| Standalone source frontend ELF | 31,152 B | 31,160 B | +8 B |

The source ledger grows by about 4.7 KiB of assembly text. ELF file sizes are
not proportional to source line counts because of segment alignment and
native stripping. Runtime compiled-code cost is workload-specific; a simple
`for` summation output was 666 bytes, versus 652 bytes for the corresponding
manually written `while` build on the original R172 compiler. This is not a
matched throughput comparison and cannot imply speed gains.

Warm-cache launch-plus-build timings for the **same** original `while` program,
110 trials per release and command, randomized command order on the sandbox's
AMD EPYC 9V74 (not the user's Ryzen 9 9950X):

| Command | R172 median | R173 median | Ratio R173 / R172 |
|---|---:|---:|---:|
| `build` | 3.5549 ms | 3.5970 ms | 1.012× |
| `fast-build` | 2.5025 ms | 2.5132 ms | 1.004× |

Raw individual timings, host and source are in
`docs/evidence/r173/build-paired.json`. Differences of this magnitude can be
ordinary scheduling noise; no equivalent-clock/A-A control or cold-cache/RSS
study was performed, and no performance win is claimed.

## Integrity and release boundaries

The Working Kit's `SHA256SUMS` and per-object pins are local integrity checks,
**not** cryptographic publisher authentication: there is no signed release
manifest. This update uses the native bootstrap process to regenerate stages
and their recovery witness bytes, and development-only `as`/`ld` to originate
pinned images. User-facing `kru build` and `fast-build` require no host
assembler, linker, compiler, C runtime, Python, or shell.

## Unresolved work

The actual **254 virtual-register ceiling**, **511 records per function**,
3+ field and nested struct call/return ABI, source-level arrays/pointers and
writable static data, source-callable I/O and `argv`/`env`, first-class
`bool`/small integers/floats, debug ELF symbols/DWARF/PIE, traceable trap
sites, authenticated publisher signatures, wider math and numerical solver
catalog, and cold/warm incremental cache architecture are still open.

Priority remains a versioned wider register/SSA representation with
independent def/use and transfer verification, followed by a source memory/
pointer model and native ABI bridge. R173 improves actual source expressiveness
without pretending to have completed those architectural migrations.
