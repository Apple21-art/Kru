# R163 compact demand-pack loader

The first-party Linux x86-64 runtime is `compiler/pack163/loader.S`, linked as
`runtime/pack163/loader.elf`. It includes the existing first-party scalar
SHA-256 implementation. It invokes no compiler, Python, C runtime, LLVM, or
external hashing command. Python and GNU as/ld originate the pack and loader
offline through `tools/development/build_pack163.py` and
`tools/development/build_loader163.py`. The producer instruments the actual
released Kru emitter to obtain code and relocation positions, then requires
its entire emitted ELF to match the uninstrumented released backend exactly.
The numerical source, machine code, local branches, and numerical algorithms
are unchanged from R162.

## Wire format and trust

The loader embeds an exact 64-byte header and a 32-byte Merkle root in
`compiler/pack163/catalog.inc`. Neither trust value can come from argv or the
input pack. All integers are little-endian. The header has format `<8s4I5Q`:

| Byte | Field | Value or requirement |
|---:|---|---|
| 0 | Magic | `KRUPK163` |
| 8 | Version | 2 |
| 12 | Function count | 1 through 256 |
| 16 | Merkle leaf count | Power of two, at least function count, at most 256 |
| 20 | Catalog root ID | Below function count; not an authentication override |
| 24 | Directory offset | 64 |
| 32 | Shared proof table offset | Exactly 64 + 64 × function count |
| 40 | First payload offset | Exactly shared offset + group count × upper depth × 32 |
| 48 | File bytes | Exact fstat size |
| 56 | Permanent arena budget | Positive and at most 4 MiB |

A group contains four consecutive function IDs. Group count is ceil(function
count / 4), bottom depth is min(Merkle depth, 2), and upper depth is the
remaining depth. Every group stores its upper sibling path once in the shared
proof table, in increasing level order. Groups containing only absent padding
leaves have no table entry. A depth-one pack has one bottom sibling per block
and no shared upper path. A depth-zero catalog cannot expose its reserved
panic ID as an external entry.

Each 64-byte directory entry has format `<Q8I24x`: file offset, full block
bytes, code bytes, code offset, relocation count, argument count, low return
tag, high return tag, and zero flags. Its trailing 24 bytes must be zero.
Blocks begin at 16-byte aligned file offsets at or after the first payload
position, have positive length at most 65,536 bytes, and fit entirely inside
the exact pinned file. Each block contains `KRBK0163`, its u32 ID, zero u32
reserved, sorted `(u32 code offset, u32 target ID)` relocation pairs, code,
and exactly bottom-depth 32-byte siblings. The code offset must equal
16 + 8 × relocation count; code length must be positive; the complete block
length must match those fields plus the bottom proof. Overflow and invalid
bounds fail closed before copying or hashing.

Leaf authentication is SHA256(0 || u32 ID || exact directory entry || block
through code end). Padding leaves use SHA256(2 || u32 ID). Interior nodes use
SHA256(1 || left || right). Thus the exact entry, ABI tags, relocation table,
and native code are authenticated together. The entire header is independently
pinned. Modifying an unused directory entry or payload does not cause it to be
loaded; modifying a selected payload or either part of its proof rejects.

## Invocation and ABI

```
loader.elf PACK ID [ARG0 ... ARG5]
loader.elf --emit PACK ID
```

IDs and arguments are unsigned decimal u64. Empty strings, signs, nondecimal
characters, overflow, invalid IDs, and wrong argument counts reject. ID zero
is the panic stencil and cannot be an external root. Direct execution supports
zero through six SysV INTEGER-register arguments, low return tags 1=i32,
2=i64, 3=u64, or 4=u32, and high tag zero. It writes exactly eight bytes of
actual native RAX. It does not normalize upper bits of narrower returns.
The trusted producer must publish externally selected parameters compatible
with these registers; parameter type information is not in the directory.
Internal stencils permit at most sixteen arguments, low tags 1 through 6 and
high tags zero through 6. Panic must have zero arity and zero return tags.

Emit accepts zero or one declared argument. It produces a static PIE ELF with
one RX load segment, a nonexecutable GNU stack, no interpreter, and a 512-byte
prefix. Its entry shim passes Linux argc in RDI, calls the selected function,
and exits with EAX. All 130 eligible emitted ELFs are byte-identical to the
corresponding R162 output. The all-67 assertion program is 47,984 bytes.

## Copying, verification, and bounded storage

The loader opens the file read-only with CLOEXEC, NOFOLLOW, and NONBLOCK,
requires a regular file, checks its exact size, then reads and compares all
header bytes. It never maps the untrusted file. `pread` retries EINTR and short
reads, and rejects EOF and other errors. Concurrent truncation therefore fails
through ordinary read handling instead of exposing an untrusted file mapping
to SIGBUS. Native fault injection verifies rejection during a deliberately
short payload read and verifies that later mutation of on-disk code does not
alter the private bytes already copied for hashing and execution.

Every selected leaf is copied into a private anonymous RW arena before hashing.
The permanent budget counts only each authenticated block header, relocations,
and code rounded to 16 bytes. The allocation adds at most 64 proof scratch
bytes, then rounds to a page. A block's bottom proof may occupy the unused tail
of the arena, including bytes intended for a later block. Hashing and proof
validation finish before recursion can overwrite that scratch. Each directory
entry remains in its own bounded recursive stack frame.

The first verified leaf in a group computes its bottom root, reads the shared
upper path, and requires it to reach the embedded root before marking that
group root valid. Later leaves still copy and hash their own complete payload
and exact entry and compute their bottom path, then compare that result with
the cached verified group root. A cached commitment never marks another
payload verified. The cache is at most 64 × 32 = 2,048 bytes and overlays the
future compact-address table; these lifetimes do not overlap. Up to 64 valid
bytes and 192 shared proof bytes overlay the future 512-byte emitted ELF
header buffer, also with disjoint lifetimes. SHA scratch is reused only after
the current leaf proof finishes.

All relocations are checked before publishing a reserved code address. Slots
must be increasing, nonoverlapping four-byte ranges inside code, and targets
must be below the authenticated count. A published state-one address permits
cycles; state two means dependencies and patches are complete. At most 256
entries are tracked. No code executes during loading.

## Unconditional compaction and W^X

Both run and emit compact every successfully authenticated closure. There is
no small-closure shortcut. Three passes reserve all final code addresses,
repatch all old code while every relocation table is intact, then move code
in original allocation order. Destinations cannot exceed their old sources,
so forward memmove semantics preserve future sources even for an overlapping
60 KB move. Local relative branches are unchanged. Alignment padding is zero.

The loader unmaps every full page above the page-rounded compact code size,
closes the pack descriptor, and changes only the retained arena from RW to RX
with one mprotect. No mapping is RWX. A proof crossing a page boundary must be
trimmed even if permanent precompact payload use is below 4 KiB; a retained
fixture verifies a 4,080-byte payload allocation plus a proof spilling into
page two finishes with exactly one mapped and resident 4 KiB code page.

The shipped pack is 81,056 bytes versus R162's 103,136. Its permanent budget
is 53,792 bytes plus 64 scratch, for an initial 56 KiB mapping. After loading
all 154 stencils, compact code occupies 48 KiB of mapped and resident pages,
versus 92 KiB in R162 direct execution. Abs and isqrt retain 4 KiB mappings.
Fresh native self-smaps observations are retained in
`docs/evidence/r163/pack-memory.json`; whole-process RSS varies with executable
mapping details and is distinguished from the anonymous code arena there.

The extra upper-path pread for a scalar leaf and unconditional compaction and
munmap add work; this format does not promise lower scalar latency. Small
absolute regressions are possible. Performance conclusions require the
separate serial benchmark evidence, not pack size or an I/O-count inference.

Validation errors exit one, print a fixed stderr diagnostic, and produce no
stdout. Output starts only after complete validation, ABI checks, compaction,
trimming and the RX transition. An output-device error may occur after partial
streaming output. Authentication authorizes publisher-selected native code;
it does not sandbox that trusted code or establish numerical correctness.

## Replay

```
python3 tools/development/build_pack163.py
python3 tools/development/build_loader163.py
python3 tests/pack163/test_pack.py
python3 tests/pack163/fixtures.py
python3 tests/pack163/audit_io.py
python3 tests/pack163/lifetime.py
python3 tests/pack163/memory.py
```

Retained evidence is `docs/evidence/r163/pack-*.json` plus the producer and
identity subdirectories. Test origination uses Python and GNU as/ld; the
executed loader and synthetic fixtures are first-party freestanding native
assembly. I/O evidence uses a developer syscall wrapper that performs the
actual native syscall and compares ordinary-loader results and ELF bytes;
it is not a strace trace. Memory evidence uses native assembly copies paused
with SIGSTOP after successful execution, with parent reads of Linux smaps.
