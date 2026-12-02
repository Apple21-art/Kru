# R209 guarded SysV AMD64 tail-call lowering

**Implemented and verified in assembly-native Kru production backend.** This
is an incremental optimization, not a general ownership, FFI, SSA, or register
allocation redesign.

## Rule

A verified CALL is eligible when its immediately following Machine record is
RET of the CALL's destination, the caller and callee have identical scalar
return tags, `--debug` is absent, and the callee's SysV stack-overflow argument
count does not exceed the current function's incoming overflow count. The
last condition is *only a stack-space capacity check*; every outgoing value
is independently classified by the existing R205 ABI routine. All indirect
or unprovable cases remain ordinary calls.

At code generation, stack-passed outgoing values are copied into the caller-
provided incoming slots (`[rbp+16+8*i]`); register arguments are transferred
to RDI/RSI/RDX/RCX/R8/R9 or XMM0–XMM7. These accesses occur before tearing
down the current frame. The compiler then restores callee-saved RBX/R14/R15,
emits `leave`, and emits a rel32 JMP to the callee's entry. Because the
original return address remains in place, the callee returns directly to
the initial caller. A self tail recursion therefore does not accumulate
call frames, even with mixed overflow arguments.

The unused RET epilogue is omitted **only** when no surviving conditional or
unconditional branch points at the RET. This condition is determined from a
post-pruning 8192-byte bitset (one bit per global Machine record, for at most
65,535 records). Earlier R182 branch-target storage is aliased with its
DVE/dead-record array and **must not** be used during code generation. A
separately marked bitmap caught and eliminated an actual invalid-branch
failure before release (raw fixture `tests/r209/raw_tail_target.S`).

The machine packet wire format and source syntax are unchanged. No runtime
helper or CPU feature beyond baseline x86-64 is required. Debug builds keep
normal calls so their DWARF unwind and logical stack traces remain intact.

## Limits and correctness boundaries

- Direct CALL+RET adjacency, not general control-equivalent tail-position
  analysis or proper tail calls under arbitrary source rewrites.
- At most 16 scalar parameters as defined by the inherited wide backend;
  arbitrary records, variadics, aggregate classes, external symbol linking,
  and ABI extension are **not** implemented.
- Calls requiring more outgoing overflow slots than the current function
  received are not tail-lowered; stack storage must never be fabricated below
  the original return address.
- No new optimization occurs in `--debug` mode.
- General SSA, ownership reclamation, and CPU backends beyond Linux x86-64
  remain outstanding.

## Verification

Run from release root:

```
sh tests/r209/native_tailcalls.sh
sh tools/development/rebuild_r209_native.sh
```

The first script verifies 96 focused compile/run/instruction-level checks,
including 1,000,000-step integer recursions, 100,000-step mixed-XMM recursion,
16-argument stack reuse, cross-function calls, overflow-capacity fallback,
non-tail recursion, exact NaN payload bits, live MXCSR state, debug+baseline
modes, and the raw branch-target dual-path regression. The full rebuild gate
then runs all inherited R208..R180 suites, including fixed-point bootstrap.
