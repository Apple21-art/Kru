# Kru R208 — IEEE-754 Bit Semantics, Live MXCSR Environment and Native CLZ

**Release:** R208 experimental — complete working-kit upgrade from R207  
**Architecture:** Linux x86-64, assembly-native production compiler and generated ELF  
**Date:** 2026-11-13  
**Implementation status:** All changes listed under *Implemented* are real compiler changes, assembled, executed and regression-tested. **The general-purpose compiler is not finished.**

## Executive summary

I modified the actual assembly-native Kru R207 compiler rather than creating
an alternative C/Python/LLVM backend. R208 adds 12 typed Machine operations
(90..101) and their source syntax, validates them before optimization, emits
baseline CPU instructions, and incorporates exact pure-value folding and
side-effect rules. It also extends the existing definition-versioned native
CSE pass for exact IEEE and integer bit operations. The inherited tests and
fixed-point bootstrap remain passing.

The priority was *Pareto efficiency*: preserve the 12-byte Machine wire, reuse
the old type checker/CFG/optimizer/record emitter, emit direct baseline
instructions, avoid linked runtime helpers, and touch MXCSR only when an
explicit floating-environment operation is called. No new resident runtime,
userspace allocator, GC, dynamic linker or VM was introduced.

## Implemented subsystems

| Subsystem | R208 actual implementation |
|---|---|
| Exact IEEE binary64 stepping | `nextup64`, `nextdown64`, with all zero/infinity/NaN edge cases handled as bits |
| Exact IEEE total order | `totalorder64`, bitwise unsigned order key handling signed zero, signed infinities and sNaN/qNaN payloads |
| Exact classification | `isnormal64`, `issubnormal64`, `iszero64` |
| Systems integer primitives | `clz32`, `clz64`; defined zero behavior (32 or 64); baseline `BSR` |
| FP rounding control | `fpgetround()` and `fpsetround(i32)`, only RC[14:13] of MXCSR modified; illegal mode traps 101 |
| FP exception flags | `fpflags()` and `fpclearflags()`, exposing and clearing only six MXCSR sticky flags |
| Machine verifier | Canonical fields, exact operand/result tags, structural validation, must-definite-assignment |
| Optimizer | Exact native bitwise constant propagation, safe per-basic-block definition-version CSE, correct liveness/pruning, effect epoch barriers for fenv |
| Native driver | Version/help updated, source and pinned native ELF rebuilt |
| Independent testing | New source, typed-raw, negative, executable, debug, baseline and CLI tests |

The 12 new Machine instructions preserve KRMAC178 / KRMTYP78 with 16-bit
virtual registers and 12-byte records. Source operations are compiled through
the normal native source parser, not through an interpreter. See
`compiler/machine/WIDE208.md` for exact per-opcode formats and semantics.

### Floating-point numerical guarantees and limits

`nextup64` and `nextdown64` preserve the bits of every NaN rather than
quieting signaling NaNs; they treat both signs of zero correctly and step
between adjacent representable values, including to/from infinity. They do
not intentionally raise underflow/inexact flags, unlike a full `nextafter`
implementation. `totalorder64` uses a bitwise key that orders negative NaNs,
negative numbers, -0, +0, positive numbers, and positive NaNs without relying
on unordered hardware FP comparisons. Strict type checking rejects malformed
raw packets and accidental integer operands to f64 operators.

The MXCSR API is **real observable state**, not compile-time emulation. The
rounding-mode gate was demonstrated using `2^53 + 1`: rounding toward
positive infinity gives `2^53 + 2`, nearest-even gives `2^53`. After
an SSE2 division by positive zero, `fpflags()` observes a sticky flag and
`fpclearflags()` clears it. The same tests run under optimized/debug/baseline
mode. All MXCSR writes preserve unrelated exception masks, denormal modes and
FP-control state. These operations do **not** implement the entire x87/SSE2
floating environment or all IEEE exception-mode features.

### Optimizer correctness

The bit operators are total, deterministic pure functions of their bitcarrier
inputs. Their exact evaluation occurs **after** full Machine validation.
The optimizer only rewrites `i32` outcomes to wire constants; it keeps typed
`f64` records intact and propagates exact bit values as facts, because a raw
`f64 CONST` is forbidden in the existing format. DVE recognizes unary and
binary uses. The native basic-block CSE cache verifies original virtual-ID
*definition versions* and operand order, preventing stale or commutatively
incorrect reuse. In contrast, `fpgetround`, `fpsetround`, `fpflags` and
`fpclearflags` are effectful and never CSE/DVE-eliminated or folded across a
fact epoch. The new runtime environment is still global to its thread;
no new concurrency or ownership model is asserted.

## Verification evidence

Full release-build output is reproducible with
`sh tools/development/rebuild_r208_native.sh`.

- **226** targeted R208 assertions passed across optimized, debug,
  baseline, and combined modes, including 80 independent 64-bit IEEE vectors
  with six checks each via live f64 calls, 66 integer CLZ vectors, and a
  duplicate total-order CSE fixture.
- Five valid and eight invalid typed raw Machine packets were checked.
  Malformed type, imm/reserved field, and undefined-use packets are rejected
  without publishing an output executable.
- Invalid source operand types, arities and illegal rounding modes are
  rejected or trapped; invalid runtime selector exits with code **101**.
- Generated instruction streams were inspected with `objdump`: `BSR`,
  `STMXCSR`, `LDMXCSR`, `ADDSD`, and `DIVSD` appear where intended, and no
  post-baseline `LZCNT` or vector instruction is needed for `clz`.
- All inherited R207/R206/R205 suites and the R204..R180 regression chain
  passed, including native optimizer/pressure, large-memory (5 GiB sparse),
  mixed SysV FP calls, debug unwinding, native runtime I/O, baseline ISA
  checking, 2,048 unsigned float reference values, and R0/R1/R2 fixed-point
  bootstrap.
- The stripped native wide compiler is **66,256 bytes**, the same as R207
  under the same linker/toolchain. Two old R207 fixtures produced **byte-
  identical** optimized ELFs on R207 and R208 (`ieee_bit_patterns.kru` and
  `buffer_eintr.kru`). This proves lack of regression in those two compiled
  outputs, **not** a universal speedup or smaller output in every program.
- Integrity-manifest generation and independent clean-extraction/verification
  are release-packaging steps and must be performed separately; the release
  ZIP includes `SHA256SUMS` and `KIT.json` for this purpose.

Offline development test generators for the fixed source and raw Machine
fixtures are included only for auditability; neither production compilation
nor the shell regression gate calls Python or C.

## Reproduction from the extracted release root

```sh
sh tools/development/rebuild_r208_native.sh
sh tests/r208/native_ieee_fenv_clz.sh
sha256sum -c SHA256SUMS
./kru bootstrap
```

`as` and `ld` are tools used in the developer rebuild, not by production
Kru `build`. The compiler and generated programs remain Linux x86-64
native assembly/machine code with no C/Python/LLVM compilation dependency.

## Main edited files

- `compiler/machine/wide208_ieee_bits.S`: source parser helpers, pure bit
  evaluators, x86-64 emission and live MXCSR operations.
- `compiler/machine/wide180_source.S`: exact source dispatch for all new names.
- `compiler/machine/wide179.S`: typed structural validator, opcode dispatch,
  output generator integration.
- `compiler/machine/wide179_types.S`: per-instruction signatures.
- `compiler/machine/wide179_verify.S`: must-defined operand tracking.
- `compiler/machine/wide182_opt.S`: native bit folding and fenv effect gates.
- `compiler/machine/wide182_prune.S`: correct use graph/dead-value behavior.
- `compiler/machine/wide197_cse.S`: versioned CSE for 90..97, excluding fenv.
- `compiler/native_driver/{driver75.S,commands165.S}`: native version/help.
- `tests/r208/*`: 226-check shell suite, source vectors, typed Machine corpus.
- `tools/development/rebuild_r208_native.sh`: release rebuild/regression gate.
- `compiler/machine/WIDE208.md` and this engineering report.

## What remains unfinished (not claimed)

1. **Complete unified full-language HIR/SSA:** source still relies on bounded
   direct native Machine lowering, not one comprehensive self-hosted frontend.
2. **Unrestricted register allocation:** current allocator/record limits,
   complete GPR/XMM interference/coalescing, live-range splitting and
   unrestricted spilling remain architectural work.
3. **Ownership-safe reclamation:** the mmap buffer/view model does not have a
   proven alias-safe deallocation or lifetime-enforcement system.
4. **Arbitrary aggregate and external FFI ABI:** no general SysV record
   classification, dynamic symbol resolution, or cross-language importing.
5. **Full IEEE/fenv and high-performance math:** trap-mask controls,
   explicit exception raising, cross-architecture deterministic math,
   transcendentals, decimal literal correctness and all floating numerical
   corner cases are not complete. New MXCSR operations are x86-specific.
6. **CPU portability:** no ARM64/i586 code generator here; QEMU emulation is
   not installed in this environment, so cross-generation emulation remains
   unverified. The x86-64-v1 baseline disassembly scanner passes.

The meaningful outcome is one larger, reproducible assembly-native upgrade,
with clear correctness boundaries and without silently declaring unbuilt
subsystems complete. That is consistent with correctness-first engineering,
not a replacement for completing the remaining architecture.
