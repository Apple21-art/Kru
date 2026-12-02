# R213: revocable owner and zero-copy slice protocol

**Machine opcode 102** `dst:i32 = releasebuf(a:buffer)`; `b=0`, `imm=0`.
Success returns zero, invalid/revoked/view handles trap with exit 101.

Every root and view is a tagged pointer (`descriptor+1`) to a stable
24-byte descriptor in a bump-allocated metadata mmap slab.  The descriptor
layout is `[0..7] data`, `[8..15] length`, `[16..23] root-owner pointer`.
Root descriptor points to itself, views point to the same root.

The data region was allocated by `mmap(length+8)` with the checked length
stored in its old header; its base is `owner.data-8`. `releasebuf` validates
that the operand is a root and is live, calls `munmap(base,length+8)`,
then clears `owner.data` to mark all aliases and views revoked. The owner
metadata stays mapped until process exit to avoid stale address reuse.
Data and view checks validate `owner.data!=0` before touching the data region.
Owners and views both have no per-access allocation.

The metadata slab holds 170 descriptors in 4096 bytes. R12 is the next
descriptor, R13 the address after the last valid descriptor; both are
reserved and callee-saved, initialized by the generated executable. The
remaining 16-byte tail of the page is unused. A new metadata slab requires
one Linux mmap; buffer storage itself uses mmap and munmap natively.

**Limits:** explicit rather than compiler-inferred lifetime management,
no static borrow exclusion, no multithreaded synchronization, metadata
reclaimed at process exit, no general foreign ABI or new CPU backend.

**Proof obligation and tests:** views can outlive their owner's release
without dereferencing unmapped storage: all checked memory operations
trap 101. Tests cover reallocated mmap addresses, nested calls, read/write
I/O, fill/copy, length and indexing in all four build modes.
