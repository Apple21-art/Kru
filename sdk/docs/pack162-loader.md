# Native demand-pack loader prototype

`compiler/pack162/loader.S` is first-party freestanding Linux x86-64 assembly.
It uses the existing first-party scalar SHA-256 implementation through an
assembly include. The build embeds the producer's exact 64-byte header and
32-byte Merkle root from `compiler/pack162/catalog.inc`; neither can be supplied
by an invocation. The wire format is specified in
`docs/superpowers/specs/2026-11-09-demand-pack.md`.

Build from the repository root after generating the catalog:

```sh
as --64 -o build/pack162-loader/loader.o compiler/pack162/loader.S
ld -o build/pack162-loader/loader.elf build/pack162-loader/loader.o
```

## Invocation and ABI

```text
loader PACK ID [ARG0 ... ARG5]
loader --emit PACK ID
```

IDs and arguments are unsigned decimal u64 values. Empty strings, signs,
nondecimal characters, arithmetic overflow, extra arguments, and a count that
differs from the authenticated entry arity are rejected. Leading zeroes are
accepted. ID 0 is reserved for the panic stencil and cannot be an external root.

Direct execution accepts entries with zero through six register arguments,
low return tags 1=i32, 2=i64, 3=u64, or 4=u32, and high return tag zero. It writes
exactly eight bytes containing the actual native RAX register in little-endian
order. It does not normalize or sign-extend a narrow return; upper bits have the
value produced by the compiled native code. The all-67 main returns eight zero
bytes. Parameters use the SysV INTEGER registers RDI, RSI, RDX, RCX, R8, and R9.
Parameter type information is absent from v1 directory entries: the trusted
producer must only publish externally callable APIs compatible with these
register arguments. Internal functions may have up to sixteen declared
arguments, low tags 1 through 6, and high tags zero through 6. Tags 5 and 6 are
f32 and f64; internal compiled call conventions remain unchanged. Panic has
arity zero and both return tags zero.

Emit accepts zero or one declared argument. Its output is an ET_DYN static PIE
ELF with one RX load segment, a nonexecutable RW GNU stack declaration, no
interpreter, and a Linux process-entry shim. The shim passes process argc in
RDI, calls the selected entry, and exits with EAX. A 512-byte prefix precedes
only the selected closure's code, aligned to sixteen bytes per function. The
selected entry's compacted offset determines the shim's call displacement.
The all-67 program emits 47,984 bytes, including that prefix.

## Authentication and memory lifetime

The loader opens the pack read-only with CLOEXEC, NOFOLLOW, and NONBLOCK, requires a
regular file through fstat, checks its exact pinned size, reads its header, and
compares all 64 bytes with the pinned header. It also validates catalog format
invariants. Its sole allocation is one private anonymous RW arena, with the
pinned budget rounded up to a page. The unrounded budget cannot exceed 4 MiB.
NONBLOCK lets it promptly reject a FIFO before attempting any file reads.

Each selected function causes one directory-entry read and one complete block
read, including its proof. `pread` retries EINTR and short reads, and rejects
EOF or other errors. The block is copied into the private arena before hashing.
The exact directory entry remains in its recursive stack frame; recursive
loading cannot replace another function's metadata. SHA scratch is shared only
after the current proof finishes. Changes to the pack cannot modify already
copied bytes. Unreferenced directory entries and blocks are never read. Panic
is loaded only when an explicit fixup references it.

All directory and block bounds, alignment, magic, reserved fields, ABI tags,
padding, and exact lengths are checked. A leaf authenticates its ID, exact
directory entry, block header, fixup table, and code bytes. Its complete Merkle
path must reach the embedded root. Fixup slots must be sorted, nonoverlapping,
fully inside code, and target a valid ID. Only after authentication and all
fixup checks does a function receive a reserved code address. Recursion may
refer to such a reserved address; ordinary calls, tail calls, and panic edges
all receive the same checked rel32 patch. The state changes to complete after
its dependencies and patches finish. No loaded code executes during loading.

Direct execution keeps code at copied block base plus authenticated code
offset. Its metadata and proof bytes remain with their blocks for the process
lifetime. Emit first compacts the authenticated closure in the same RW arena:
it reserves all compact code addresses, repatches all interfunction rel32 slots
in the old code while every fixup table remains intact, then moves code forward
in original block allocation order. Each destination lies at or below its old
source; copying with forward memmove semantics cannot overwrite a future source
block. Alignment padding is zeroed. Local branches retain their relative
displacements. Fixup metadata and proofs are excluded from the emitted file.
Bounded arrays of at most 256 entries retain allocation order, old block/code
addresses, code lengths, fixup counts, and new code addresses.

After the complete selected closure validates and any emit compaction finishes,
the descriptor closes and one mprotect changes the whole arena from RW to RX.
No mapping is RWX and pack files are never mapped executable. No loaded code
executes before this transition.

Validation errors exit with status 1, write a fixed diagnostic to stderr, and
publish no stdout. Output begins only after the closure, entry ABI, and RX
transition have succeeded. An output-device error can, as with any streaming
write, occur after some output has already been delivered. A trusted compiled
panic retains its native diagnostic and exit behavior.

Authentication identifies publisher-selected native code. It does not sandbox
trusted code or prove its numerical correctness. Loading a pack amortizes
offline compilation and emission; it is not cold source compilation.

## Local checks

Loader-specific retained evidence is under `evidence/r162/loader/`. The retained
fixture in `evidence/r162/loader/fixture.py` exercises scalar execution, u64
argument overflow rejection, arity rejection, address reservation for a cycle,
and running an emitted ELF. The shipped catalog has also been exercised with
the full all-67 main, abs, and sqrt. A second fixture suite builds separate
private loaders with deliberately malformed, freshly signed catalogs and checks
21 fixup, bounds, reserved-field, and ABI rejection cases. Executing compact
fixtures cover self-recursion, sibling calls, a tail call, an overlapping
downward move, and passing Linux argc to a one-argument entry. The fixture
sources are retained alongside their results. Syscall tracing was unavailable because
this environment forbids PTRACE_TRACEME; these checks make no observed read-range
or mprotect trace claim. End-to-end regression coverage and timing
comparisons belong to the separate producer/test/benchmark harness; no speed
claim follows from the loader checks alone.
