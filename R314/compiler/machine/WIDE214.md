# R214 native cleanup, owned bindings, and third-operand liveness

The compiler is still the assembly-native freestanding Linux/x86-64-v1 wide backend. R214 adds **source-to-typed-Machine lowering only**, using existing opcode 102 (`releasebuf`) and opcode 5 (`call`) without inventing a second backend or runtime scheduler. No C/Python/LLVM/libc is required for compilation.

## Source syntax

```kru
fn update(a:buffer,n:i32)->i32 {a[0]=n;ret 0;}
fn main()->i32 {
    own data:buffer=buf(32);
    defer update(data,42);
    ret 0;
}
```

- `own name:buffer=buf(...)` or `buf64(...)` binds an immutable owner and inserts a matching release on its lexical scope exit, including all `ret`, `break`, and `continue` paths. Source requires a direct root allocation constructor, not a view, borrowed alias or arbitrary function return. This restriction is intentional because the frontend does not yet prove ownership transfers or borrows.
- `defer releasebuf(expr);` captures the buffer **handle at registration**, so reassignment to a mutable variable cannot redirect the final release.
- `defer func(arg1,...,argN);` (0–16 typed arguments) evaluates/captures arguments **when the statement is reached**, but calls the function at scope exit. The existing call parser, type checker, typed Machine verifier, SysV GPR/XMM/stack argument classifier, recursive function handling and optimizer-effect rules are reused.
- Each scope executes defers in reverse registration order. `own` releases behave as first-class defers in the same LIFO sequence. Nested scopes unwind their own defers before outer ones. `break`/`continue` unwind only blocks exited by the loop transfer.
- Ordinary `ret` expressions are computed before cleanup. A function returning `buffer` while any active cleanup is pending is conservatively rejected; static escape proofs are not yet implemented.
- Dynamic aliases and views still trap 101 if used after their owner has been released. A program can explicitly double-release and trap 101; auto-cleanup is not a static borrow checker. No automatic cleanup is inserted for ordinary `let`/`var` buffers. Defer is statically lowered and cannot be conditioned on runtime state except by placing it within the appropriate lexical source block.

## Native optimizer correctness repair

The Machine opcode family 54, 64–66, and 70–73 encodes a third **virtual register ID** in the 32-bit immediate field. Earlier reservation, R194 live-interval coloring, and R195/R196 scoring counted only destination, `a` and `b`, and therefore could reuse a still-live `x` stack home for `0` in `a[0]=x`. Debug mode kept unique slots and hid the defect. R214 counts this third operand in all four stages, using the same opcode classifier. The fix applies to source programs and independently validated typed Machine packets.

## Verification and limits

Run `sh tests/r214/native_lexical_cleanup.sh` (364 checks in four build configurations) or `sh tools/development/rebuild_r214_native.sh` for the complete inherited native chain and bootstrap. Focused tests include memory-pressure mmap loops, nested defers, type/arity rejection, mutable capture, LIFO output ordering, recursive/mixed-bank ABI calls, and all eight three-input buffer opcodes.

**Not provided:** automated escape/borrow inference, general aggregate/FFI ABI, a unified full-language HIR/SSA pipeline, unrestricted XMM allocation, full IEEE/libm, other CPU/OS targets or independent QEMU validation. Keep this distinction when describing the release.
