# R295 — CFG-aware GPR allocation and physical PHI copies

The R294 scalar SSA path now allocates persistent physical registers and
spills. Source parsing, typed SSA construction and `KSSA294!` export are
unchanged. This is allocation for the declared single-function integer
profile; calls, XMM values, aggregate/ownership/FFI and debug/unwind remain
outside this path.

```
./kru cfg-native input.kru output.elf
./kru cfg-native input.kru stack-reference.elf --stack-only
./kru emit-cfg-alloc input.kru output.kreg
./kru emit-cfg-alloc input.kru stack-reference.kreg --stack-only
./kru emit-cfg-ssa input.kru output.kssa
```

## Allocation

After copy/trivial-PHI coalescing, representative SSA IDs receive separate
dense allocation IDs. A backwards fixed point computes exact CFG live-ins:
successor live-ins are combined with the incoming operands of each retained
PHI on this specific predecessor edge. PHI definitions kill only their own
unaliased identities. Coalesced copies and unreachable blocks do not execute.

The allocator constructs conservative interval hulls across linear block
order from ordinary uses/definitions, block live-ins/live-outs and PHI
entry definitions. It processes start-position buckets, expires intervals
whose ends precede the current start, and uses eight physical GPRs. When
all are busy, the farthest-ending interval is evicted if the new one ends
sooner; otherwise the new interval spills. Locations apply to whole
intervals before any code is emitted. There is no partial-interval split
or hidden runtime spill manager.

Chosen persistent GPRs are RBX, RBP, R8, R9, R10, R13, R14 and R15. RAX/RCX
are calculation scratch; R12 is the stack base. GETC/PUTC use RDI/RSI/RDX
and Linux SYSCALL clobbers RAX/RCX/R11. The persistent bank survives these
supported effects. This is **not** a call-aware SysV callee/caller-save
implementation: source calls are still rejected by this path.

Spill intervals reuse physical stack slots through start/release buckets.
A slot is released only at end+1. This avoids an interference matrix and
quadratic spill-slot search. Conservative hulls may still spill values that
a more precise allocator could keep in registers.

## Physical PHI scheduling

Each actual predecessor edge forms copies between allocated locations.
Identical-location copies vanish. Source-use counts identify a destination
that is no longer needed as a source; that copy emits directly. A cycle
saves an old destination into one dedicated stack slot and redirects its
pending uses, then scheduling resumes. Register/stack mixtures and fan-out
are supported. There is no blanket snapshot of every PHI source.

The frame is `align16((spill_slot_count + 2) * 8)`: slot zero is byte-I/O
scratch and one additional slot breaks copy cycles. This reduces the three
small benchmark frames to 16 bytes and the pressure fixture to 96 bytes.

## KREG295 version 1

Little-endian integers, no implicit padding. This is an audit export, not
an accepted input format.

| Field | Layout |
|---|---|
| Magic | 8 bytes: `KREG295!` |
| Header | 9 u32: version (=1), maximum SSA ID S, GPR budget, spill slot count, register interval count, spilled interval count, frame bytes, block count, record count |
| Entries | S+1 records, indexed by immutable SSA ID |
| Entry | 5 u32: resolved root SSA ID, x86 physical register number or 255, stack home or zero, interval start or `0xffffffff`, interval end |

Physical register numbers are 3/5/8/9/10/13/14/15. Alias/nonparticipating IDs
have no own location and no interval. Resolving the root gives their value's
location. Spilled interval count may exceed stack slot count because slots
are reused. Position `2*record+2` is an ordinary instruction; block boundary
position is `2*first+1` or `2*end_exclusive+1`.

`--stack-only` runs the same verified graph/interval/copy pipeline with a
zero-register budget. It is a differential reference and has spill-slot
reuse and physical PHI scheduling; it is not byte-identical to R294.

## Verification and limits

The independent Python verifier rebuilds alias constraints, CFG liveness,
PHI edge uses and interference from canonical SSA, without using the native
live sets. It checks all live register conflicts, conservative interval
bounds and every reused spill slot. Execution additionally compares the
register emitter, stack-only emitter, retained immutable R294 binary,
mature wide compiler and manual/Python expectations where applicable.

Limits remain one zero-argument function, integer scalar operations,
1,024 records, 256 source vregs and 256 blocks; entry has no predecessors.
This release does not implement calls/recursion, XMM/float/fenv, ownership,
aggregate/FFI, debug/unwind, CPU multiversioning or native self-hosting.
The mature compiler remains required and is retained.

Output publication retains R294's anonymous `O_TMPFILE` + no-overwrite
`linkat` commit and final permissions. Unsupported filesystems fail closed.
