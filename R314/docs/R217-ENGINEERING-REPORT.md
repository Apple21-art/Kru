# Kru R217 — Explicit Owned Parameters and Native Callee Reclamation

**Date:** 13 November 2026  
**Base:** Kru R216, complete native working kit  
**Status:** Implemented and tested native architectural advance; **not completed Kru 1.0**.

## Architectural change

R216 could move an owner between same-scope locals and return an owning
buffer from a function, but a callee could not explicitly assume a caller's
cleanup responsibility. R217 adds a *source-level* owning formal parameter:

```kru
fn consume(own bytes:buffer)->i32 {
  ret bytes[0];                  // scope exit releases the mapped root
}
fn main()->i32 {
  own bytes:buffer=buf64(1024);
  bytes[0]=75;
  ret consume(moveown(bytes));   // caller transfers, cannot use bytes again
}
```

The production compiler is still assembly and Linux syscalls; compiled ELFs
need no C runtime, Python runtime, LLVM, garbage collector, or dynamic loader.
The actual generated function ABI remains the existing x86-64 System V scalar
buffer-handle convention. Ownership metadata is erased after frontend
lowering; existing typed Machine IR opcodes and emitted object format do not
change.

### Signature scanning

- `wide185_module.S` discovers optional `own` before each source parameter
  name, including forward-declared functions.
- Only `buffer` formals may be annotated `own`; annotated integers, floats,
  and other types fail compilation.
- One byte per possible parameter (256 functions × 16 formals) records the
  ownership contract. Unused parameter positions remain zero.

### Call-site transfer

- Calls to an owned parameter require the explicit syntactic argument
  `moveown(live_owner)`; passing a bare alias or ordinary borrowed value is
  rejected, even when its type is `buffer`.
- Reuses R216's source-local move check to reject borrowed/moved roots,
  duplicate consumption, and unsafe cross-scope conditional transfers.
- On successful parsing, the source owner name is tombstoned, the source's
  pending cleanup is suppressed, and the original native buffer-handle value
  is staged for the regular ABI-compliant CALL.
- Non-owning parameters retain their existing `buffer` borrowing behavior,
  and `moveown` cannot be passed to a borrowed formal.
- Mixed integer/f64/owner calls still use independent GPR and XMM banks and
  correctly ordered stack arguments, even with 16 source parameters.

### Callee acquisition and cleanup

- After the compiler enters a function's outermost lexical scope,
  `ws217_register_formals` schedules a release for each owned formal, tied to
  its argument virtual register. The normal R214 LIFO unwinding runs on
  `ret`, lexical exit, `break`, and `continue` as applicable.
- An owned formal can be forwarded with `moveown` to a further consuming
  function, locally transferred to another `own` binding, or returned through
  `->own buffer` with `ret moveown(parameter)` from the function's root scope.
- Deferred calls can acquire an owner at registration, holding the buffer
  until the deferred call executes on scope exit.
- The R213 revocation token is still the runtime defense against stale
  aliases and double release, trapping with exit code 101.

### Deliberate safety restrictions

- Only a named live `own` local is movable. An owned function parameter may
  move from the *outermost* function body; unsafe nested conditional moves
  remain prohibited. This is not general path-sensitive ownership inference.
- There is no static proof of every possible alias, dynamic escape, or effect
  of arbitrary user code; the revocation-aware runtime continues to check.
- There are still no general owned aggregate fields, mutable borrow checker,
  general C FFI objects, or transfer across unknown foreign calls.
- LLVM/C/Python are not part of production compilation, but GNU `as`/`ld`
  and ordinary shell tests are used to develop and rebuild this release.

## Validation carried out

| Gate | Result |
|---|---|
| New transfer/reject suite | **272 checks passed** across optimized, debug, baseline, combined |
| Deterministic mixed-call arity suite | **384 checks passed**, covering 1–16 arguments, both owner positions, mixed `i32`/`f64` |
| Deep owned-parameter recursion | **30,000 calls**, expected status in all four modes |
| Memory-limited repeated owner transfer | 40 × 8 MiB allocations under a 64 MiB process-memory limit |
| Unchanged-source differential against R216 | **20 generated ELF pairs byte-identical** |
| Inherited R216–R180 suite | **Passed**, including ABI, ownership, DWARF, optimizer, allocator and large-memory tests |
| Fixed-point native bootstrap | **Passed** |
| Generated CLI `kru build` | **Passed** with new owning-parameter syntax |
| Baseline-ISA scan | **Passed** (`kru`, `kru-wide180`) |

There are **656 new focused checks** (272 + 384), not 656
independent formal proofs. The deterministic test suite and fixtures are
present in `tests/r217/` so the checks can be reproduced without inventing
random expected outputs during a release audit.

### Measured footprint

| ELF measurement | R216 | R217 | Difference |
|---|---:|---:|---:|
| Stripped native compiler file size | 70,352 B | 70,352 B | 0 B |
| `.text` from `size` | 61,667 B | 62,007 B | +340 B |
| Static `.bss` reservation | 19,991,360 B | 19,995,472 B | +4,112 B |

The BSS delta is **virtual reservation**, not a measured process RSS change.
The file size being unchanged is due to ELF alignment, not zero new code.
These measurements are for the compiler binary; individual generated ELFs
will vary with their source. No universal compile-time/runtime speedup is
claimed.

## Still incomplete

R217 does **not** deliver a unified full-language typed HIR → SSA pipeline,
unrestricted GPR/XMM register allocator, complete path-sensitive ownership
and escape analysis, general aggregate or externally linked FFI ABI,
complete IEEE-754/libm implementation, ARM or other non-x86 backends, or
verified QEMU cross-generation execution. Declaring those subsystems
finished would be false.

## Reproduce

From the release root:

```sh
sh tests/r217/native_owned_parameters.sh
sh tests/r217/native_arity_differential.sh
sh tools/development/rebuild_r217_native.sh
./kru bootstrap
sha256sum -c SHA256SUMS
```

`rebuild_r217_native.sh` assembles the production backend, refreshes its
pinned digest and native driver, and runs the full inherited test chain.
