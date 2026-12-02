# R278 — Forward-only read-after-definition SSA-guided emission

This is an **opt-in refinement** of R277's `ssa-dce-native` command, not
full SSA-to-Machine lowering or PHI-copy lowering. No production `build`
behavior changes.

The R277 independent source-register gate retained any otherwise-dead pure
scalar definition whenever the destination was ever read in its function,
**even if the read occurred before that definition**. R278 safely admits
additional removals in functions whose IR32 branch targets only advance to
later record ordinals.

## Native algorithm

1. The existing typed IR32 verifier and R274–R276 multi-result SSA32
   use-def, CFG, PHI, effects and liveness proofs run first.
2. R277's whole-function conservative read scan runs unchanged and initially
   marks its eligible candidates.
3. For each function, scan the entire IR32 control flow and reject the
   refinement if **any** branch target is less than or equal to its branch
   record ordinal. This includes unreachable backedges.
4. For a forward-only function, walk the records backwards. Keep an
   over-approximate bitmap of source-register reads at **strictly later
   record ordinals**, including contiguous CALL arguments, RET/RET_PAIR
   operands and HIGH half-composition.
5. An R277-allowlisted pure scalar definition (IR32 opcodes 2,3,4,11) can
   become newly eligible only if no later record can read its destination.
   Reads by the candidate instruction itself refer to the **previous**
   definition and are added only after checking the candidate.
6. R277's independently traced SSA live-value origins still clear every
   demanded candidate. Trapping, effectful, floating, ownership, calls,
   branches and unrecognized opcodes are never elided.

The forward-only property ensures no record can execute before a preceding
record later in the *same function invocation*; earlier reads cannot observe
later definitions. When there is any backedge, the whole function stays on
R277's original stronger whole-function guard, even when a more precise
future loop analysis might prove a particular scalar dead.

No new persistent arena is required; the existing bounded `used` bitmap is
recycled after the R277 whole-function eligibility pass finishes. Complexity
of the refinement is O(records + operand ranges + slots), with no fixed-point
iteration or CFG edge copying. An additional forward-only scan and a reverse
scan are opt-in costs, not baseline compiler overhead.

## Negative proof boundaries

This change does NOT provide parallel PHI copies, Machine-IR selection,
register allocation/spilling, source-wide operand IDs, new ABI, full
floating-point or ownership semantics, self-hosting or legacy retirement.
The original IR32 verifier and emitter still own final native code generation.

## Run

```sh
sh tools/development/rebuild_r278.sh
./.kru-current/kru ssa-dce-native example.kru out.elf
python3 tests/r278/test_forward_suffix_dce.py
python3 tests/r277/test_ssa_dce.py
python3 tests/r278/test_generation_publisher.py
./kru verify
```

The production compiler and DCE pass use freestanding GNU x86-64 assembly;
Python is used solely for offline testing and artifact integrity checks.
