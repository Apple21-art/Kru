# R164 selective native mathematics pack

`runtime/pack164/loader.elf` is a freestanding first-party Linux x86-64 loader.
It opens a regular pack without following symlinks, authenticates only the
selected transitive closure, resolves native relative calls, compacts its copied
code, drops unused pages, changes the anonymous arena from RW to RX, then runs
or emits a standalone ELF. The runtime requires no Python, C library, LLVM, VM
or GC. Python and GNU binutils are offline origination and verification tools.

```
runtime/pack164/loader.elf runtime/pack164/math164.kpack math::real160::bits::abs 13838435755002691584
runtime/pack164/loader.elf --emit runtime/pack164/math164.kpack main > program
```

R169 accepts stable public names from `FUNCTIONS.tsv`, plus `main`. The TSV
lists all 76 public math exports. The other stencils are dependencies or
provider checks. For a numeric selector, pass `CATALOG-ID:ID` with the exact
64-character root from the pack's `CATALOG-ID` file. Bare numeric IDs and roots
from another catalog fail before the loader reads any pack bytes. Run mode
accepts decimal unsigned 64-bit arguments and returns the exact native RAX as
eight little-endian bytes. Emit mode supports scalar integer-class results and
zero or one argument. Its argument is Linux `argc`. Provider `main` runs the
assertion-bearing program exercising all 76 public mathematics calls.

## Version 3 anchor layout

The fixed 64-byte `KRUPK164` header has version 3, entry count, power-of-two leaf
count, provider main ID, directory offset/end, first payload offset, file size
and permanent payload budget. Directory end equals first payload: there is no
front shared-proof table. Counts are bounded by 256, each copied full block by
65,536 bytes and the permanent arena budget by 4 MiB.

Each 64-byte directory entry contains:

| Byte offset | Type | Meaning |
| --- | --- | --- |
| 0 | u64 | Aligned file block offset |
| 8 | u32 | Full block length including present proofs |
| 12 | u32 | Code byte count |
| 16 | u32 | Code offset, exactly `16 + 8 * relocation_count` |
| 20 | u32 | Relocation count |
| 24 | u32 | Argument count |
| 28, 32 | u32 each | Low/high result ABI tags |
| 36 | u32 | Exactly 0, or bit 1 for an anchor |
| 40 | u64 | Byte offset of this group's upper path |
| 48, 56 | u64 each | Zero reserved fields |

Groups contain four IDs. Every member carries its bottom two Merkle siblings
(or fewer for a shallow tree). One anchor per producer group also carries the
remaining siblings immediately after its bottom proof. An anchor's upper path
must end exactly at its full block end, with no internal padding. Its upper path
offset may be unaligned because code lengths are arbitrary. The loader reads
byte strings into private anonymous memory; these offsets never become native
file-backed code pointers. Ordinary members point outside their own full block
to their group's anchor upper path. Pointer additions are checked for overflow,
directory overlap and file bounds before any selected block read.

The leaf is `SHA256(0 || u32(id) || exact_entry || payload)`, where payload is
the `KRBK0164` header, sorted nonoverlapping relocation records and code. Empty
leaves use domain byte 2; interior nodes use domain byte 1 and ordered children.
Thus the flags and upper pointer are authenticated along with the code. Proof
bytes are siblings used to reconstruct the trust root compiled into the loader.
They are not inert trailing bytes. A copied uncached anchor authenticates its
entire upper path against that pinned root.

A verified group commitment caches only the digest after the bottom path. Every
later member is still privately copied and hashes its exact entry, payload and
bottom siblings, and must equal that verified group digest. A valid bit is set
only after comparison with the pinned root. A cached anchor may omit its upper
bytes, while all of its full-size, flag, pointer and tail checks still apply.

The transient proof path is at most 256 bytes. Each load reserves aligned
payload space only; copying its proof into the following transient area is safe
because hashing completes before recursive children reserve their own payloads.
Every relocation is validated before its function address is published. The
three-state table permits authenticated reservation cycles and rejects invalid
fixups. Compaction assigns every destination first, repatches from intact
relocation tables, then moves code downward in allocation order. Run and emit
both compact and trim before the sole RW-to-RX transition; no mapping is RWX.

## Independent format control and production

`build/evidence/pack164-format-control/` preserves the frozen R163 stencils in
V3 format before compiling current R164 mathematics. Its provider ELF and all
130 eligible emitted ELFs equal the immutable R163 baseline byte for byte. The
independent oracle verifies all 154 normalized stencils, all leaf paths, exact
anchor tails, padding, bounds, group pointers and the complete file hash without
importing the producer. This separates format comparisons from math changes.

| Frozen same-stencil control | Value |
| --- | ---: |
| Pack bytes | 81,056 |
| Permanent payload budget | 53,792 |
| Maximum proof scratch | 256 |
| Initial anonymous mapping | 57,344 |
| Final scalar RX mapping | 4,096 |
| Final all-67 RX mapping | 49,152 |
| Scalar `abs` preads, R162 / R163 / R164 | 3 / 4 / 3 |
| Scalar `abs` requested bytes, each version | 425 |

The native syscall instrumentation executes each recorded syscall and compares
its normal result and emitted bytes with the production loader. The format
control's all-67 closure requests 79,965 bytes in 336 preads, matching R163's
byte volume; 27 anchors omit their cached upper read. Repeated interleaved
native `/proc/PID/smaps` observations separate initial-stack ASLR page variation
from stable nonstack RSS and the compact RX arena. These are resource
observations, not latency claims; serial matched launch benchmarks are recorded
separately with their warm/advised-eviction policy and A/A noise controls.

Production generation explicitly compiles the current source through the
current pinned native source/SSA/machine stages. The released current-math pack
contains 162 stencils in 88,816 bytes, with a 60,144-byte permanent budget and
61,440-byte initial mapping; all-67 uses 160 of those stencils. These larger
figures include the new mathematics and are separate from the unchanged-code
format comparison above. Two clean producer runs reproduce the pack, catalog
and provider ELF byte for byte, with compiler/source hashes recorded in
`pack-production.json`. An instrumented copy of the
actual machine emitter exports relocation positions; its emitted ELF must
match the production emitter exactly before a pack is written.

```
python3 tools/development/build_pack164.py --compile
python3 tools/development/build_loader164.py
python3 tests/pack164/test_pack.py
python3 tests/pack164/fixtures.py
python3 tests/pack164/lifetime.py
python3 tests/pack164/audit_io.py
python3 tests/pack164/memory.py
python3 tests/pack164/identity.py
python3 tests/pack164/identity.py --current-layout-only --pack-dir runtime/pack164 --out docs/evidence/r164/pack-current-layout.json
```

`identity.py` defaults to the preserved format control, while runtime regression,
lifetime and I/O tests default to the current production pack. The repeated
RSS comparison intentionally uses the preserved same-stencil control. Private catalog
fixtures are generated independently of the producer and have their own pinned
header/root, so malformed structural entries are tested with freshly valid
Merkle commitments. Cases cover flags, reserved fields, bounds and overflow,
self-aliasing proof pointers, exact anchor tails, cached malformed anchors,
relocation bounds/order/overlap, all-256 reservation cycles, recursion/tail calls,
and proof scratch crossing a page boundary. Native fault injection covers
on-disk code and upper-proof changes after copying, truncation during a partial
read, one interrupted read and seven-byte successful partial reads throughout.
An upper-path control rejects uncached corruption and succeeds when the same
upper bytes change only after the group has been verified and cached.

Evidence is in `docs/evidence/r164/pack-*.json` and `pack-identity/identity.json`.
No blanket numerical, cold-storage or formal-proof claim follows from the
format checks or one-host measurements.
