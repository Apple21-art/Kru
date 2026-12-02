# R297 — native pure counted-loop summaries

`cfg-native` now recognizes a deliberately bounded class of scalar loops in
its actual assembly SSA-to-Machine emitter. The compiler does not invoke an
external compiler, interpreter, Python, C runtime, assembler or linker during
these compilation commands. Host-side rebuilds and tests use their documented
tools. Ordinary `build` and the mature full-language emitter retain their routes.

## Accepted domain

A reachable header branches on signed i32 `counter < bound` to a single body
block or an exit. The body returns directly to the header, has no other entry,
and increments the counter by exactly one. The entry counter and bound must
be compile-time constants. There must be one external preheader, precisely
two retained header PHIs (counter and accumulator), and no nonliteral body
value may escape through another record or outgoing variable map.

The recurrence uses one i32/u32/i64/u64 accumulator, with modular arithmetic
in its declared width. Accepted compositions are:

| Kind | One iteration | Closed result after N iterations |
| --- | --- | --- |
| 1, affine | `M*x + A` | Exponentiated affine transform, computed in O(log N) compiler work |
| 2, bitwise | `(x & K) ^ T` | Constant bits settle after one iteration; toggles follow N's parity |
| 5, rotate | Complementary logical SHL/SHR joined by OR or XOR | One rotate by `(count*N) mod width` |

Affine expression trees may add/subtract accumulator expressions and multiply
by constants. Bitwise AND/OR/XOR expression trees compose Boolean functions
of each corresponding input bit. A shift only participates when paired with
a complementary shift of the identical SSA source; counts must be strictly
between zero and the width. Signed arithmetic right shifts do not qualify.
Rotates may compose with rotates within the body. Arbitrary multiply, data-
dependent shifts, nonlinear bit mixing, extra recurrences and body CFGs are
conservatively rejected. GETC/PUTC, invalid shifts and unrecognized operations
prevent removal. No trapping or effectful operation is speculated or discarded.

The trip count is `max(signed_bound - signed_entry, 0)`, computed in 64 bits;
it can reach 4,294,967,295. The last increment cannot overflow signed i32
because it reaches, but never exceeds, the signed bound. A zero-trip loop
preserves the entry accumulator/counter. A materialized header predicate
becomes zero at exit. These are wrapping Kru integer semantics; this pass
makes no claim about transforming C signed-overflow semantics.

## Emission and allocation

Analysis follows canonical SSA coalescing, literal folding and conservative
register allocation. Canonical SSA, PHI mappings and the allocation audit
remain unchanged. At an accepted header, the emitter loads the accumulator's
existing physical location, applies the summary with RAX/RCX scratch,
stores the final counter and any materialized predicate, and schedules the
real header-to-exit PHI transfers. The original body emits no instructions.
Other predecessors cannot reach that body. Existing register/stack liveness
is retained; the pass introduces no additional persistent registers.
Identity factors, zero additions/toggles and zero rotates omit instructions;
legal 32-bit or sign-extended immediates avoid full-width literal loads.
This is not general loop optimization, SCCP over arbitrary PHIs, a vectorizer,
or full-language lowering.

## Native audit packet

```
./kru emit-cfg-loops input.kru output.klop
./kru cfg-native input.kru output.elf
./kru cfg-native input.kru stack-reference.elf --stack-only
```

`emit-cfg-loops` accepts source or verified IR32 and emits nonexecutable data
using the same atomic, no-overwrite anonymous-inode publisher. Unsupported
but otherwise valid loops yield zero plans. Malformed programs fail normally.
Audit packets are output only, never trusted code-generator inputs.

The little-endian header is magic `KLOP297!`, then four u32 fields: version
(1), canonical record count, block count, accepted plan count. Each plan is
72 bytes:

| Fields | Type | Meaning |
| --- | --- | --- |
| Header, body, exit | 3 u32 | Canonical block IDs |
| Counter, accumulator, comparison | 3 u32 | Coalesced SSA roots |
| Kind, width | 2 u32 | Kind 1/2/5 and width 32/64 |
| Trip count, final counter | 2 u64 | Nonnegative count; counter's raw i32 bits |
| X, Y | 2 u64 | Affine M/A; bitwise K/T; rotate count/zero |
| Reserved | u64 | Zero |

Read alongside `emit-cfg-ssa` (`KSSA294!`) and `emit-cfg-alloc` (`KREG295!`,
version 2). The host tests independently execute canonical SSA, prove
physical interference/slots, compare full-width source oracles, inspect plan
shape/domain/coefficient fields, and execute both native register and stack
paths. Frozen R294/R296 binaries and the mature compiler provide differential
references for bounded loops. Huge-trip cases use a separate modular matrix
oracle; deliberately running billions of baseline iterations is unnecessary.
These are strong regression checks, not a formal correctness proof.

## Limits and competitive gate

The R294 profile still has one zero-argument integer function, at most 1,024
records, 256 source vregs and 256 blocks. Calls, general ownership/aggregate
ABI, floats, debug information, self-hosting and broad CPU/QEMU testing remain
outside this SSA route. The mature backend remains required.

The finite GCC -O2/-O3 scorecard publishes losses and near-ties as well as
wins. Clang and full library/language workloads must be measured separately.
No finite benchmark set establishes superiority on every possible program;
the all-competitor target and legacy retirement gate remain BLOCKED.
