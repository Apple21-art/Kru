# R228 native wide HIR and SSA formats

The wide parser resolves names, types, lexical cleanup and explicit owner
moves into a typed control-flow HIR. Direct calls and Linux syscalls take
explicit typed value IDs in HIR. Defer snapshots preserve the value observed
when the defer was registered. The SSA builder reads the HIR operands
directly. Machine lowering creates ABI staging only after SSA verification.

## Commands

```sh
./kru emit-hir input.kru output.krhir
./kru emit-hir-ssa input.krhir output.krssa
./kru emit-ssa-machine input.krhir output.krmach
./kru ssa-cfg-build input.krhir output.elf
./kru wide-build output.krmach replay.elf
```

The SSA commands also accept source and legacy typed Machine packets.
Append `--baseline` to select the baseline CPU profile. IR exports are
non-executable data and respect the existing exclusive output policy. The
`--legacy` flag on `wide-build` selects the previous source backend.
The existing `emit-ir`, `emit-ssa`, and `emit-ssa-effects` commands retain
their historical wire formats.

## KRHIR228

The little-endian header starts with eight bytes of magic, a u32 function
count, and a u32 record count. The existing eight-byte function directory,
12-byte control-flow records and KRMTYP78 type tables follow. Branch
destinations remain module-wide record ordinals. Typed virtual value IDs
remain local to each function.

An explicit argument trailer follows the type tables. It contains the
eight-byte magic KRHARG28, a u32 argument value count, and that many u16
virtual value IDs. In opcode 5, the first input field still identifies the
callee, the second input field indexes the argument table, and the 32-bit
immediate holds the argument count. In opcode 103, the first input field
indexes the argument table and the second holds the syscall argument count
excluding the syscall number. The first table entry for that instruction
is the syscall number. The KRHOWN28 trailer follows the argument table. It contains its eight-byte
magic, the u32 function count, and three bytes per function. Each entry
contains a u16 owned-parameter mask and a u8 owned-return flag. Every
owned parameter or result must have the buffer tag. The final byte of
each HIR record stores lexical depth in the range 0–64. The optional
KRMSTR87 literal trailer comes last.

The native reader validates function/record bounds, argument slice bounds,
types, and definite assignment. Ownership and lexical scope are checked
during source parsing and materialized as explicit cleanup. The serialized HIR carries these operations and typed values. Source
locations and ownership proofs remain in the frontend. The reader checks
contract shape and types. It relies on the source frontend for the
original ownership proof.

## KRSSA228

This inspection format uses version 3 and the same fixed header, directory,
20-byte node and eight-byte edge layouts as KRSSA225. Node kinds 1–4 remain
parameter, instruction, value/effect PHI, and sequencing root. Kind 5 is the
live-on-entry memory root and kind 6 is a memory PHI. Memory roots and PHIs
carry the wire register sentinel 65535 and type zero. The internal memory
lookup has a separate key and does not reserve a user virtual register.

Edge labels are operand ordinals or predecessor record ordinals. The special
instruction-use labels 0xfffffffe and 0xfffffffd denote sequencing and memory
versions, respectively. PHI predecessor label 0xffffffff denotes the
synthetic ABI-entry edge when raw IR jumps back to its first record. Actual
incoming predecessors keep their existing record ordinals.

Reads consume the reaching memory version. Buffer stores, allocation,
release, potentially mutating calls and raw syscalls advance it. The memory
chain uses a single conservative alias partition, so overlapping slices
and their parent cannot be treated as independent. A separate effect chain
preserves traps, I/O, and FP environment ordering. Memory versions are not
machine registers.

## SSA lowering

Pure scalar folds and SSA mark-and-sweep run after graph verification. The
lowerer allocates a typed virtual register per surviving SSA definition.
Every PHI is lowered to copies on its specific incoming edge. Taken
critical edges branch through stubs. A parallel-copy scheduler emits
acyclic moves first and uses a typed temporary to preserve cycles. The
Machine packet then passes the existing typed shape, ABI staging and
definite-assignment verifiers before optimization and ELF generation.

The R228 path inherits the existing 16,383-record per-function Machine
limit, 65,535 module records, 16,384 tracked values, 131,072 graph nodes,
524,288 graph edges and 131,072 memo slots. Source builds can hit a limit
during graph construction or PHI expansion. The automatic source path
retries from the in-memory source on a deterministic capacity failure.
Explicit SSA commands report the capacity failure before publication.
