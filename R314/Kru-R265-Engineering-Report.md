# Kru R265 — Flat Nominal Aggregates in the Strict HIR/SSA Path

**Date:** 2026-11-17  
**Base:** R264 native assembly working kit  
**Status:** Tested incremental compiler release. **Not Kru v1; legacy backend preserved.**

## Implemented in the actual compiler

R264 rejected nominal `struct` definitions in the strict native source/HIR
frontend even for simple scalar field accesses. R265 implements a first
bounded subset in `compiler/machine/wide265_aggregates.S` and integrates it
into `wide185_module.S` (signature scanning), `wide180_source.S` (declarations,
field reads/assignments and local scopes), and `wide179.S` (assembly inclusion).
No C, LLVM, Python runtime or source-text rewrite participates in compilation.

Accepted constructs in the **strict** `ssa-wide-native` path:

- `struct`/`pub struct` declarations with 1–16 scalar fields, among up to 64
  nominal struct types in a compilation; exact field-name validation;
- complete, independently typed `Type{field:expr,...}` local constructors,
  regardless of field declaration/initializer order;
- `let` and `var` local bindings, field reads in scalar expressions,
  scalar field `=`, `+=`, `-=`, independent value copies (`let q:=p`), and
  lexical shadowing;
- scalar field types already supported by the native compiler, including
  i8/i16/i32/i64, u8/u16/u32/u64, bool's existing i32 representation and f64;
- top-level `pub fn` spelling with the existing function semantics.

The frontend **scalar-replaces** supported local aggregates. Each constructed
field receives a freshly typed virtual register and an explicit copy record;
value copies allocate new field registers. Mutable assignments update the
corresponding field register. These records continue through the existing typed
HIR/SSA verifier, optimizer, IR32 transport and native emitter. The struct
description and per-local field map are compiler-only BSS scratch; the generated
program carries no new heap metadata or runtime aggregate descriptor.

Unsupported cases reject **before executable publication**, including unnamed
or duplicate fields, partial initialization, using an aggregate as a scalar,
owner/buffer fields, nested nominal aggregates, and passing/returning nominal
aggregates by value. In particular, **this is not full aggregate ABI support**.
The existing 32,767-record source CFG limit remains; direct IR32 can already
represent larger record streams.

The exact-name matching and per-local type markers prevent hash collisions and
scope reuse from making a stale field visible. The per-type metadata is capped,
with no unchecked field index. All field register IDs still go through the
existing native register allocator and typed validation; this release makes no
claim of general SSA spilling parity.

## Correctness evidence

`tests/r265/test_flat_aggregates.py` passes **1,673 assertions**:

- **138** behavior comparisons against `kru build`, each with an independent
  expected return value and (where relevant) stdout check;
- **one** standalone-block shadowing case checked against its independent
  expected output; the mature frontend rejects that specific source spelling;
- **17** negative programs that fail closed with no ELF, including duplicate
  nominal/field names, unknown members, owner and nested types, and the
  16-field/64-type capacity boundaries;
- **256** deterministic source mutations, checking for no compiler signals,
  timeouts or partial executable publication.

Additional manual source comparisons cover `i64`, `u64`, `f64`, bool and six
scalar fields. The sixteen-field test initializes fields in reverse order.

The R260 and R261 regression suites previously required a simple local `struct`
to fail compilation. Those expectations were updated **only** to use a
mature-supported, still-unsupported by-value aggregate parameter. Their original
symbol indexing, collision, and invalid-input checks remain intact.

**Inherited R242–R264 suites:** tested separately against the current release.
The full R253 mutation test remains a finite 3,200-input corpus, not proof that
arbitrary malicious inputs are harmless.

## Performance and footprint

Native compiler executable: **131,792 bytes**, unchanged from R264. Public
CLI binary after rebuild: **44,904 bytes**. New aggregate bookkeeping reserves
BSS address space for type and local mappings; it is not included in generated
ELFs, and unused memory pages need not be resident. No claim of a universal
memory saving follows from this work.

Interleaved R264/R265 end-to-end compilation medians (20 timed runs after five
warmup pairs, identical sources):

| Non-aggregate workload | R264 | R265 | Generated ELF |
|---|---:|---:|---|
| Tiny source | 0.586 ms | 0.602 ms | Byte-identical |
| 3,000 locals | 2.411 ms | 2.510 ms | Byte-identical |
| 1,800 helper functions | 3.728 ms | 3.814 ms | Byte-identical |

R265 is slightly slower in this sample. Timing noise and host scheduling mean
this is **not** evidence of a universal regression; it certainly does not
support a claim of speed improvement. A cheap fast path skips the aggregate
constructor probe when no struct definitions exist.

## Retirement gate

`python3 tools/development/r265_retirement_gate.py` must **return exit 1**.
It confirms the mature and strict backends both compile a local flat `Point`
whose `x+y` evaluates to 7. It also independently confirms the mature backend
compiles and runs a `sum(p:Point)` by-value parameter while the strict backend
rejects it without publishing an ELF.

Other blocking requirements include aggregate/FFI calling conventions, full
32-bit source/CFG migration, general spilling, ownership cleanup and unwinding,
DWARF parity, broader auto-vectorization, cross-generation QEMU validation and
native self-hosting. **Do not delete `kru build` or its mature backend.**

## Rebuild and test

```sh
sh tools/development/rebuild_r265.sh
python3 tests/r265/test_flat_aggregates.py
./kru ssa-wide-native project.kru project.elf
python3 tools/development/r265_retirement_gate.py  # must return 1
```

R265 is a genuinely new source-to-SSA language feature. It is a meaningful
step toward a single backend, **not** comprehensive full-language or ABI parity.
