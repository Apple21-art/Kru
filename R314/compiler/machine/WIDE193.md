# Wide Machine R193 — native 64-bit byte buffers (experimental)

R193 extends `KRMAC178` + `KRMTYP78` without changing the 12-byte Machine record format or the type-tag domain. The public wide backend is still `kru-wide180` to retain the existing pinned command interface. This is a native assembly implementation, not a C/LLVM or Python implementation.

| Opcode | Source built-in | Destination tag | Operand tags `a`, `b`, `imm[15:0]` |
|---:|---|---:|---|
| 67 | `buf64(len)` | 9 buffer | 2 i64, absent, absent |
| 68 | `buflen64(buf)` | 2 i64 | 9 buffer, absent, absent |
| 69 | `get64(buf,index)` | 1 i32 | 9 buffer, 2 i64, absent |
| 70 | `set64(buf,index,byte)` | 1 i32 | 9 buffer, 2 i64, 1 i32 |
| 71 | `subbuf64(buf,offset,count)` | 9 buffer | 9 buffer, 2 i64, 2 i64 |
| 72 | `fillbuf64(buf,byte,count)` | 2 i64 | 9 buffer, 1 i32, 2 i64 |
| 73 | `copybuf64(dst,src,count)` | 2 i64 | 9 buffer, 9 buffer, 2 i64 |
| 74 | `readbuf64(buf,count)` | 2 i64 | 9 buffer, 2 i64, absent |
| 75 | `writebuf64(buf,count)` | 2 i64 | 9 buffer, 2 i64, absent |

The unused `b`/`imm` of unary ops and high 16 bits of three-operand opcodes must be zero. Untyped/ill-formed original Machine input is rejected before optimization and no output is published. The 16-bit `imm` stores the register ID of the third operand; it is **not** a literal byte length.

## Semantics

* `buf64` accepts a signed i64 length between zero and `INT64_MAX-8`. The compiler requests one anonymous private RW mapping of `len+8`, storing the full u64 length in the eight-byte header and returning an opaque tag-9 handle. The mapping can still fail depending on Linux overcommit, resource limits, virtual address space, and hardware. A failed mapping traps with exit status 101.
* `buf64` does **not** touch every page; sparse virtual address reservation is not proof that all requested bytes are physically available. No huge-page or NUMA policy is promised.
* `get64` and `set64` require `0 <= index < length`. `set64` requires a byte value in `[0,255]` and returns an i32 zero. `buflen64` returns an i64 nonnegative length (no truncation).
* `subbuf64` requires a nonnegative offset and count, `offset <= parent length`, `count <= parent length-offset`. It uses the existing 16-byte pooled R192 view descriptor, with shared backing bytes, no copying, and a distinct checked length. Nested views work. There is no deallocation, reference counting, thread runtime, or ownership checker yet.
* `fillbuf64` requires byte in `[0,255]` and `0 <= count <= dst.length`; returns the full i64 count. `copybuf64` requires `0 <= count <= min(dst.length,src.length)` and follows `memmove` overlap direction. Both use baseline `rep` instructions; they may take a long time or be killed by the OS on enormous extents.
* `readbuf64` and `writebuf64` validate nonnegative `count <= buf.length`, cap the **single** syscall transfer size to Linux's `MAX_RW_COUNT=0x7ffff000`, and return the actual signed count or `-errno`. They do not retry or loop to satisfy the requested count. This avoids implicit multi-gigabyte I/O in one operation while retaining explicit partial-transfer semantics.
* The original i32 `buf(len)` now permits up to `INT32_MAX` (previously capped at 1 MiB), subject to mmap failures. Legacy i32 indexing and bulk counts explicitly trap on negative values, **even if** the backing buffer is bigger than 4 GiB; they cannot be mistaken for large unsigned indices. Legacy `buflen(buffer)` traps rather than truncating when the full length exceeds `INT32_MAX`. Prefer the 64-bit API for large buffers.
* All trap paths exit 101. No arbitrary pointer casts or external host runtime are added. Runtime code is baseline x86-64 v1 plus Linux syscalls.

## Example

```kru
fn main()->i32 {
    let data:buffer=buf64(5368709120);
    let tail:buffer=subbuf64(data,5368709110,10);
    let written:i32=set64(tail,9,65);
    if get64(data,5368709119)!=65 {ret 1;}
    if buflen64(tail)!=10 {ret 2;}
    ret 0;
}
```

`5368709120` bytes is 5 GiB. This uses sparse virtual memory: only the mapped header and last page are touched. Never rely on it succeeding in every environment. Prefer small examples and request a large mapping only with a sound resource strategy.

## Hard limits that remain

The wide frontend/IR is still bounded by 4 MiB compiler input, 4,095 records per function, 65,535 virtual registers per function, and other existing limits. This is **not** a general ownership/borrow checker, 64-bit collection indexing for source arrays, a complete aggregate ABI, scalable register allocator, full floating-point implementation, automatic multiversioning, mature debug information, or a unified HIR/SSA optimizer. No QEMU model was executed here. This is a targeted, verified backend capability, not a completed compiler.
