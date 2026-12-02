# Kru R214 — Deterministic Owner Cleanup, Deferred Native Calls, and Buffer-Liveness Repair

**Date:** 13 November 2026  
**Base:** R213 native compiler working kit (verified)  
**Status:** Implemented, assembly-native rebuild, 364 focused checks and full inherited regressions passed. **Not a completed Kru 1.0.**

## Engineering goals

Kru should get as much correct functionality per instruction and byte as possible. The best next investment was to reuse R213's safe revocation, R205's native SysV calls, and R211's verifier, rather than create a redundant garbage collector, a second call convention or an out-of-band runtime. R214 makes ownership cleanup usable in real control flow and repairs an actual, independently reproduced optimized-build defect found while testing that implementation.

## A. Lexical memory ownership and cleanup

- **`defer releasebuf(owner);`**: captures the handle at registration and emits a typed, effectful Machine release at the proper lexical scope boundaries. It handles ordinary exits, early `ret`, nested `if` branches and `while`/`for` `break` and `continue`. LIFO is the specified order. The source translator snapshots defer-stack counts on block entry and loop entry; exits replay only the active entries. An earlier early-exit path does not run a defer declared later in the block.
- **`own name:buffer=buf(...)` / `buf64(...)`**: an immutable owned binding with auto-inserted scoped release. The parser currently accepts only a direct allocation constructor; it rejects views, arbitrary buffer references, and missing/nonbuffer type annotations to avoid pretending that static ownership transfers are already proven.
- **`defer user_function(args...);`**: 0–16 typed parameters, including mixed GPR/XMM and stack overflow arguments. The ordinary native frontend parses, types and stages the arguments **at registration**, including nested calls. At each exit it creates new adjacent typed argument-register moves and the existing Machine `CALL` instruction. The normal optimizer, call-effect barriers, verifier, and SysV ABI emitter do the rest. Deferred returns are discarded, as with effectful cleanup routines.
- **No production runtime expansion:** This is deterministic static lowering into existing Machine ops 5 and 102. Generated code performs ordinary native calls/releases; no tracing GC, interpreter, scheduler, libstdc++ or dynamic runtime is needed.

**Safety caveats:** R213's 24-byte descriptor tombstones still remain allocated until exit to prevent ABA. A revocable view does not own its backing memory; use after release remains a checked trap 101 rather than an inferred borrow error. Deferring a view or the same owner twice can trap. Returning a `buffer` with active defers is conservatively disallowed, not fully proven safe or unsafe by a borrow checker. There is no automatic lifetime inference for ordinary bindings or cross-function escape analysis.

## B. Pre-existing optimizer bug reproduced and fixed

Testing `defer` with user-defined cleanup surfaced a genuine R213 defect, which can also be reproduced **without** `defer`:

```kru
fn set(a:buffer,x:i32)->i32 {a[0]=x;ret 0;}
fn main()->i32 {let a:buffer=buf(8);let z:i32=set(a,4);ret a[0];}
```

- R213 optimized exit: **0 (wrong)**. R213 debug exit: **4 (correct)**.
- R214 optimized and debug exit: **4 (correct)**.

R194's live-interval builder read only the two 16-bit operand slots of a Machine instruction, but some buffer opcodes use the 32-bit immediate to carry a third virtual register ID. Thus the formal `x` and index constant `0` could be colored to the same stack home; the constant overwrote `x` immediately before the checked indexed store. The fix accounts for this operand in reservation, lifetime coloring, and both scoring stages, using one common classifier for opcodes **54, 64–66, 70–73**. This avoids the false savings of unsafe aliasing while retaining frame reuse for values whose closed intervals genuinely do not overlap.

The new `buffer_third_liveness.kru` regression exercises all eight affected native buffer operations via real function calls, with optimized/debug/baseline/combined compilation. The pre-existing focused optimizer and allocator suites also pass.

## Verification

- **364 new focused assertions** in `tests/r214/native_lexical_cleanup.sh`, run in four compiler modes. They cover `own`, explicit defers, 0–16 parameter native calls, mixed integer/float overflow arguments, nested call arguments, mutable captured values, LIFO output (`BA`), loop exits, invalid declarations, deliberate revocation traps, and the complete eight-opcode third-value family.
- Several stress programs create and release a repeatedly allocated **8 MiB** buffer under a **64 MiB process address-space limit**. They pass even when release is deferred through an early return or a user cleanup function. These exercises demonstrate the behavior of those fixtures, not a universal leak-freedom theorem.
- The complete inherited **R213–R180** native regression chain passed, including buffer views, revocation and ABA checks, ABI/XMM and tail calls, debugger locations/unwind records, allocator and optimizer suites, 5 GiB sparse-memory test, baseline CPU instruction scan, and native fixed-point bootstrap.
- The compiled **native wide backend remains 70,352 bytes** (stripped linked file, same as R213). This does not imply zero compile-time or BSS cost; the additional compiler-side defer bookkeeping occupies a small amount of BSS.
- On one source-equivalent example, `own` emitted **813 bytes** and explicit `let` plus `defer releasebuf` emitted **817 bytes**; both returned 76. This four-byte difference is a fixture result, not a universal optimization claim.

## Open Kru 1.0 blockers

1. Full-language typed HIR with complete SSA and side-effect/alias semantics, plus lowerings for every supported source feature.
2. General, fully verified GPR/XMM register allocation including splitting, rematerialization, frame scheduling and advanced calling conventions.
3. Static borrow/escape/move analysis with safe automatic memory lifetime inference and reclaimable descriptor metadata.
4. Full aggregate layout/classification, external object and C ABI/FFI interoperability.
5. Complete floating-point semantics and deterministic broad libm.
6. Other ISA/OS backends and independent emulator/hardware cross-generation testing.

R214 does not claim any of those large architectural systems are finished. Its new source syntax and the stack-slot liveness repair are real, tested changes to the native compiler.
