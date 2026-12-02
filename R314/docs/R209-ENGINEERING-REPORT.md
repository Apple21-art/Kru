# Kru R209 — Guarded Native Tail Calls and Stack-Safe Recursion

**Release:** R209 experimental working kit (based on R208)  
**Date:** 2026-11-13  
**Target:** Linux x86-64, freestanding assembly-native compiler and generated ELF  
**Status:** Source, compiler binaries, tests, and pinned CLI rebuilt; focused and inherited native suites passed. **The general-purpose Kru compiler is not finished.**

## Executive summary

This release makes a concrete advance on one of Kru's compiler architectural
limitations: eligible direct tail-position calls now compile to native jumps,
not recursive calls with unbounded frame growth. The change is in the real
assembly backend, not a library wrapper, VM, C compiler, or test-only variant.
It builds on R205's GPR/XMM/stack argument classification, R194/R196 frame and
register mapping, and R182/R198/R201 optimization/CFG machinery. It requires
neither a new runtime nor an additional CPU instruction-set level.

### What changed

| Area | R209 implementation |
|---|---|
| Tail-position detection | Verified CALL immediately followed by RET of the same value, matching scalar return ABI |
| ABI register arguments | Independent 6 GPR / 8 XMM registers through existing R205 planner |
| ABI stack arguments | Reuses the current function's incoming slots only when capacity is sufficient |
| Epilogue | Restores callee-saved GPRs and emits LEAVE + direct relative JMP |
| Multi-function tail calls | Includes cross-function tail calls with no stack spills, or with enough incoming overflow slots |
| Debug safety | Disables tail-call lowering under `--debug` to preserve call/unwind frames |
| CFG correctness | Post-pruning 8192-byte target bitmap guards removal of an unreachable RET |
| Compatibility | Original 12-byte Machine record format, original source syntax, no new runtime |
| Safety fallback | Non-tail-position or insufficient-stack calls use unmodified ordinary SysV calls |

The implementation is in `compiler/machine/wide209_tail.S` and the hooked
code generator `compiler/machine/wide179.S`. A full technical rule, including
its ABI and liveness limitations, is in `compiler/machine/WIDE209.md`.

## Real correctness work, including a caught bug

The first small-code optimization elided the RET epilogue after a tail JMP
based on an *obsolete* optimizer target table. A branch targeting that same
RET then jumped to an invalid code offset. A frozen, valid raw Machine packet
caught this defect before release: default process argc returns 77 via the
branch, while an additional argv entry returns 209 through the tail callee.
R208 handled both paths, the initial R209 attempt did not, and the final R209
does in optimized, debug, baseline and combined modes.

Root cause: R182 overlays the target table with its dead-record flags during
pruning. Fix: the final R209 compiler marks all surviving JMP/BRZ targets into
a separate 1-bit-per-record bitmap after all optimization/pruning, then
omits a RET only when it has no alternate live branch predecessor. The new
code never claims a target is absent merely because an earlier scratch phase
has overwritten metadata. The bitmap uses 8192 bytes of BSS, with no linked
runtime cost.

## Measured native ELF size

All figures below are identical fixture source compiled with the original
R208 native wide compiler and rebuilt R209 wide compiler on the same host.
These are **file bytes**, not performance benchmarks.

| Fixture | R208 bytes | R209 bytes | Reduction |
|---|---:|---:|---:|
| Two-integer recursive accumulator (3 parameters) | 618 | 600 | 18 (2.9%) |
| 16-integer-parameter tail recursion | 1353 | 1326 | 27 (2.0%) |
| 16 mixed GPR/XMM tail recursion | 1435 | 1408 | 27 (1.9%) |
| Cross-function 16-argument forwarding | 1327 | 1294 | 33 (2.5%) |
| Small wrapper to 16-argument function (safe fallback) | 838 | 829 | 9 (1.1%) |

The **stripped native backend compiler** remains 66,256 bytes on the same
build toolchain (R208 = 66,256, R209 = 66,256). It gains a small compiler-only
BSS bitmap; no new runtime memory is allocated by generated applications for
tail lowering. Results do not imply proportional execution-time speedups.

## Verification

`sh tools/development/rebuild_r209_native.sh` rebuilt the backend and native
CLI, refreshed their pins, passed **96 targeted R209 checks**, and completed
the full inherited R208..R180 native regression chain plus the R0/R1/R2
fixed-point bootstrap. The native baseline ISA mnemonic scan passed. These
include ABI, DWARF, large-memory sparse 5-GiB tests, typed Machine validation,
optimizer and allocator checks, floating-point bit patterns, and the CPU
baseline gate. A clean extraction must be separately verified before the
release package is finalized.

The focused suite includes 1,000,000-step integer recursion, 1,000,000-step
16-GPR/stack-argument recursion, a 100,000-step mixed GPR/XMM recursion,
positive and negative tail eligibility, native fenv, payload-preserving `f64`
roundtrips, and the raw Machine alternate-branch-target regression. Tests run
in optimized, `--debug`, `--baseline`, and combined modes where appropriate.

Two inherited historical scripts had exact **binary-identity** assertions
against earlier compilers. Because R209 deliberately changes call-to-jump
code generation, the R209 rebuild enables explicit semantic differential
checks instead, comparing old/new return status and stdout. The historical
identity assertions still run unchanged when the R209 compatibility flag is
absent. All other inherited verification remains active.

Reproduce from the extracted release root:

```
sh tests/r209/native_tailcalls.sh
sh tools/development/rebuild_r209_native.sh
sha256sum -c SHA256SUMS
./kru bootstrap
```

`as`, `ld`, `objcopy`, shell utilities and optional offline development code
are verification/rebuild tools. Actual Kru program compilation still uses
the pinned native compiler binary and syscalls, without C, Python or LLVM.

## What this does *not* finish

1. Unified full-language HIR/SSA and complete self-hosting: source language
   support is still split across the older main route and bounded wide-native
   Machine frontend. Tail-call peephole recognition is not general SSA.
2. Fully general GPR/XMM register allocation, live-range splitting and
   unrestricted registers/records. The existing 16-formal scalar limit and
   bounded per-function Machine verifier remain in place.
3. Provably ownership-safe reclamation with zero-copy views; existing buffers
   are mmap-backed and no safe general free/reuse operation is available.
4. Aggregate/union ABI classification and general external FFI linking.
5. Complete IEEE floating-point/fenv, high-performance deterministic math,
   transcendentals and all numerical corner cases.
6. Additional CPU/OS backends and verified cross-generation QEMU execution;
   the release remains Linux x86-64 native and QEMU is not available here.

**Conclusion:** R209 is a substantive, reproducible native backend upgrade and
a correctness-verified advance toward Kru 1.0. It would be inaccurate to
label this release a finished generalized Kru compiler.
