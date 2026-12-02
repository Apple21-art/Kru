# R294 scalar CFG SSA path

`kru cfg-native SOURCE.kru|PACKET.krir32 OUTPUT.elf` reuses the native
source parser, constructs pruned typed SSA with independent identities for
all definitions, and emits x86-64 directly from that SSA. Unsupported input
fails. There is no mature-emitter fallback in this command.

`kru emit-cfg-ssa SOURCE.kru|PACKET.krir32 OUTPUT.kssa` exports the same
verified graph before copy/PHI coalescing, as nonexecutable data.

## Supported profile

One zero-argument function; i32/u32/i64/u64; integer constants, copy,
add/subtract/multiply, bitwise operations, checked shifts, equality and
signed/unsigned less-than, getc/putc, return, conditional/unconditional
control transfer. Reachable forward edges, backedges, early returns,
critical edges, and irreducible regions are supported. Entry has no
incoming edges. All records, including unreachable ones, are shape/type
checked. Unreachable blocks are omitted from SSA use checks and codegen.

Limits are 1,024 records, 256 virtual registers, and 256 basic blocks.
These are checked limits, not full language parity. Calls, parameters,
recursion, aggregates, buffers/ownership, f64/fenv, general syscalls,
FFI, DWARF/unwind, SIMD and multiversioning are unsupported in this path.

## SSA and Machine lowering

Basic blocks come from branch targets and terminators. A monotone backwards
liveness fixed point allocates PHIs only for live-in variables. Each source
definition has its own identity. Per-block renaming resolves all ordinary
uses and the outgoing value of every variable. Every reachable PHI input
must be defined on its predecessor edge with the correct type. Undefined
entry live-ins and missing incoming definitions reject the entire input.

Copy coalescing and trivial-PHI elimination run to a fixed point. Physical
stack homes are compacted independently of SSA IDs. Remaining PHIs use
edge-specific two-phase parallel copies: all sources are snapshotted before
any destination is overwritten. RAX/RCX perform scalar calculations;
representative SSA values otherwise have stack homes. This is not a general
physical register allocator, spill-cost model, or optimized full compiler.

## KSSA294 version 1

All integers little endian, without implicit padding:

| Field | Bytes |
|---|---:|
| Magic `KSSA294!` | 8 |
| version (=1), N records, V vregs, B blocks, S maximum SSA ID, return tag, PHI count, reachable edge count | 8 u32 |
| B block entries `{first, end_exclusive, nonzero_or_fallthrough, zero, reachable}` | B * 20 |
| N SSA records `{opcode, definition, use_A, use_B, immediate}` | N * 20 |
| PHI IDs, B rows of V u32 | B * V * 4 |
| Outgoing IDs, B rows of V u32 | B * V * 4 |
| Original variable type tags | V |
| SSA type tags (ID 0 is sentinel) | S + 1 |

Block successor `0xffffffff` means none. SSA ID zero means no value.
Definitions reserve record-index+1 identities; PHIs follow N. Dead block
records retain opcodes and definition IDs but have unresolved zero uses;
the directory's reachable flag controls semantic interpretation. RET's
value is use_A. The export precedes copy/PHI coalescing; it is a checked
analysis format, not a public input format for another emitter yet.

## Publication contract

The R294 path creates an anonymous `O_TMPFILE` in the output parent, writes
all bytes, applies final permissions honoring umask, then commits through
no-overwrite `linkat`. No target name exists until commit; existing regular
files, directories and dangling symlinks cannot be replaced. If needed,
`/proc/self/fd/FD` with `AT_SYMLINK_FOLLOW` links the compiler's own anonymous
inode without requiring `AT_EMPTY_PATH` privilege. Filesystems lacking
`O_TMPFILE` fail closed. No power-loss durability claim is made.

The inherited mature commands keep their existing behavior. The R294
publisher is used only by `cfg-native` and `emit-cfg-ssa`.

## Reproduction

```
sh tools/development/rebuild_r294.sh
./kru cfg-native tests/r294/cfg_loop.kru /tmp/kru-r294-example.elf
/tmp/kru-r294-example.elf  # exits 10, writes no stdout
./kru emit-cfg-ssa tests/r294/cfg_loop.kru /tmp/kru-r294-example.kssa
sh tools/development/run_r294_checks.sh --full
python3 benchmarks/r294/compare.py
```

Tests use an independent Python dominator verifier and SSA interpreter,
manual/Python source oracles, native execution, and mature native output.
Python/GCC/host shells are development tools only; production compilation
and generated programs remain first-party freestanding assembly/syscalls.
