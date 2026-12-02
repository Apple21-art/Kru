# Kru R215 — Native Cross-Function Ownership Transfer

**Base:** R214 · **Date:** 13 November 2026 · **Status:** native implementation and focused tests verified; Kru 1.0 still incomplete.

## Problem solved

R214 added `own`, lexical release, and `defer`, but owned values could not leave the creating function: returning a `buffer` while any defer was pending was rejected. R215 adds an explicit, minimal source-level ownership contract to the existing freestanding x86-64 frontend, while retaining R213's revocation descriptor semantics and R214's cleanup lowering.

```kru
fn make(n:i32)->own buffer {
  own bytes:buffer=buf(n);
  bytes[0]=73;
  ret moveown(bytes);
}
fn main()->i32 {
  own bytes:buffer=make(1024);
  ret bytes[0];
}
```

The result is returned through the **existing SysV scalar buffer-handle ABI**; the frontend's `own` metadata is erased during Machine IR lowering. No GC, C, Python, LLVM, libc, dynamic linker or generated runtime scheduler was added. The outer scope releases the returned buffer deterministically on every exit.

## Compiler changes

* Scan `->own buffer` function signatures and store an ownership bit in a previously unused four-byte slot of the function signature record (offset +20). The normal typed ABI remains `buffer` (tag 9). `main` and nonbuffer returns cannot use this qualifier.
* Verify **every explicit owned return uses `ret moveown(name);`** and that `name` resolves to a lexical `own` binding. Plain returns, borrowed parameters, and non-`own` locals are rejected. The currently supported total-return proof conservatively requires the final top-level statement to be a direct `ret moveown(...)`; earlier nested return paths are supported, but some safe all-branch-return programs are still rejected.
* Track the precise defer entry for each `own` local in a packed **16-bit per-local table**. Shadowed locals are isolated, and recycled lexical slots are cleared. A transferring return omits only that owner's cleanup; every other deferred operation is emitted in LIFO order.
* Allow a new `own` binding to initialize from a direct `buf`, `buf64`, **or a call to a statically declared `->own buffer` function** (including forward declarations). Calls to ordinary buffer-return functions and borrowed expressions remain rejected. No general source-level `moveown` expression is admitted outside an owned-return statement.
* Emit an effectful native `buflen64` validation **after executing the remaining cleanup** and before returning an owned value. This reuses the existing revocation-aware owner resolver: if any deferred operation revoked the transferred buffer, the function traps with process exit status **101** rather than returning a stale root. It is deliberately not a complete static proof of effects in arbitrary called cleanup functions.
* Keep existing typed Machine IR layout, verifier, register allocator, DWARF structures, tail-call policy and SysV calling conventions unchanged.

## Verification

* **264 focused checks** across optimized, debug, baseline and combined modes: owned functions, forward-owned calls, return-path branches, loop transfers, nested shadowing, zero-byte buffers, 30 x 8 MiB allocations under a 64 MiB virtual-memory limit, deliberate revocation and invalid-source rejection.
* **250 generated mixed buffer programs** were compiled and executed in both optimized and debug modes; outputs and exit codes matched. A separate **300-program integer branch/loop generator** also matched optimized and debug results. These development stress scripts were not required by the production compiler.
* **20 unchanged-R214 fixture/mode combinations** produced byte-for-byte identical generated ELF files under the R214 and R215 native compilers.
* The entire inherited R214-to-R180 regression suite was exercised in successive groups, including native fixed-point bootstrap, SysV f64 ABI, DWARF, optimizer and allocator regressions, a 5 GiB sparse-memory case, and baseline x86-64 instruction scanning. The R184 capacity test requires `KRU_WIDE_CAPACITY_R210=1`, as already set in the release rebuild script. The all-in-one run was split because of runner execution limits; all individual groups passed.
* **Native compiler ELF file size: 70,352 bytes** (same as R214). Static BSS reservation increased **8,208 bytes** to house packed owner provenance tracking and tiny bookkeeping. This is virtual reservation, not a measured increase of 8 KiB RSS in every compilation.

## Known limitations — not Kru 1.0

* This is a **restricted, explicit owned-return protocol**, not a complete borrow checker, interprocedural alias/escape proof, or automatic move inference. Manual aliasing and unsafe cleanup can still cause checked runtime traps rather than compile-time errors.
* Ownership transfer through parameters, fields, aggregates, general expressions or external FFI is not supported. There is no general ownership-aware aggregate ABI. `own` initialization accepts only constructors and statically owned-returning calls.
* Full-language typed HIR/SSA, unrestricted GPR/XMM allocation, safe descriptor reclamation, complete IEEE/libm semantics, foreign object/ABI integration and other ISA/OS backends remain outstanding. There is no verified QEMU cross-generation run in this release.
* Status `101` is the runtime safety trap, not a recoverable exception mechanism.

## Reproduce

`sh tools/development/rebuild_r215_native.sh` builds the native backend and CLI using development GNU `as`/`ld`, runs the focused test, inherited suites and pinned native bootstrap. The **production** compiler and bootstrap execution remain syscall-only native executables without invoking C, Python, LLVM or GNU compiler tools. Focused tests alone: `sh tests/r215/native_owned_contract.sh`.
