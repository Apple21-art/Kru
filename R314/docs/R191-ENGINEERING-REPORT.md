# Kru R191 — Native zero-copy buffer views and overlap-correct copying

12 November 2026 · Linux x86-64 · Experimental working kit

## Implemented (all production functionality written in x86-64 assembly)

R191 adds **`subbuf(parent: buffer, offset: i32, count: i32) -> buffer`** to native Kru source and typed wide Machine IR (opcode 66). A slice is a *view* of the original allocation, not a copy. Mutable writes through either handle are visible through the other. Slices may be passed to functions, nested, used with `buflen`, `readbuf`, `writebuf`, `fillbuf`, `get`, `set`, and indexing. Slice bounds, byte indexes, and bulk byte counts are checked and invalid operations trap with exit status 101. `subbuf(parent, length, 0)` is a valid zero-byte view. Negative lengths/offsets are rejected by unsigned range checks; subtraction-based length validation cannot overflow.

The native emitted code supports two handle representations under type tag 9:

* Original buffers: the existing direct data pointer with length in the preceding 64-bit header (low pointer bit zero). **No change in allocation representation for programs that never create views.**
* Views: a 16-byte anonymous private `mmap` descriptor storing the underlying data pointer and checked view length; the low pointer bit marks the descriptor. A nested view resolves to the backing data pointer, keeping access bounded. This is a tagged *opaque* handle, not a source-visible unchecked pointer cast.

This preserves the old buffer ABI and avoids copying large data blocks. **Cost:** a view creation makes one `mmap` syscall and typically consumes one mapped page because of OS page granularity; all buffer accesses incur a type-of-handle test and, for views, an extra pointer load. The program contains no garbage collector or buffer release operation, so backing allocations and descriptors currently remain live until exit. This makes borrowed views safe from premature deallocation, but it is **not** a production-grade allocator or ownership/lifetime system. Future work should use a checked pooled descriptor allocator and explicit ownership rules. No claims of universally better memory footprint or throughput are made for this release.

`copybuf(dst, src, n)` now has overlapping-safe **memmove semantics**, including two views into the same allocation. It chooses backward `rep movsb` only when destination overlaps a higher-address part of the source, otherwise forward `rep movsb`; it restores the direction flag after backward copying. It continues to check both source and destination extents first. Copying to the same position and copying zero bytes are valid.

### Integration and compiler correctness

Opcode 66 was added to source parsing, native typed Machine instruction-shape validation, type witnesses, original pre-optimization definite-assignment checks, optimizer dependency tracking, effect handling and ELF emission. Verification precedes optimization. A valid slice result is a distinct buffer-tagged virtual register; the parser returns the new register ID rather than the type tag. Invalid inputs are rejected before executable publication. Ordinary `kru build`, `kru fast-build` and `wide-build` use the rebuilt and pinned native wide backend when needed; the unchanged mature narrow path remains the fast path for already-supported programs.

There is **no Python, C, LLVM, host compiler or dynamic library in the production compilation or generated-program execution path**. Historical development/benchmark scripts from earlier releases remain in the Working Kit and are not runtime dependencies.

### Example

```kru
fn main()->i32 {
  let bytes:buffer=buf(16);
  let filled:i32=fillbuf(bytes,65,16);
  let middle:buffer=subbuf(bytes,4,8);
  middle[0]=66;
  middle[7]=90;
  let written:i32=writebuf(middle,8);
  ret 0;
}
```

This writes `BAAAAAAZ`. The corresponding backing buffer bytes 4 and 11 also change.

## Evidence on the available native host

* `tests/r191/native_slices.sh`: **47** checks, covering nested views, function calls, zero-length slices, a 1 MiB source, binary input including NUL, aliases, out-of-bounds traps and rejected type signatures.
* `tests/r191/slice_matrix.sh`: **210** independently constructed byte-exact overlap cases, including forward/backward/same/zero-length copies and arbitrary valid offsets.
* Inherited suites passed in this run: R190 bulk buffer 36; R190 bulk I/O 267; R189 buffer/f64 176; R188 narrow integer/I/O 88; R185 multi-function 27; R184 automatic fallback 56; R182 optimizer 267; R181 authenticated CPU-dispatch test. Both native/full bootstrap passed.
* The public `build`/`fast-build` paths emitted byte-identical files for the tested new source program.
* Compiler executables: standalone wide backend **37,672 bytes** (R190 **33,576**); native CLI **40,768 bytes** (R190 **40,728**). These are ELF file sizes, not resident or dynamic memory consumption.
* Baseline ISA is x86-64-v1 with SSE2; R191's new code uses `mmap`, integer instructions, and baseline `rep movsb` only. The older optional CPU-dispatched numeric modules are unchanged.
* **QEMU old/new CPU-model matrix is not verified on this host**, because `qemu-x86_64` is unavailable. A script is included at `tests/r191/qemu_slice_matrix.sh` for another Linux host. A static ISA audit is not a substitute for executing on emulated or real CPU models.

The package manifest is an unsigned consistency audit and does not establish publisher authenticity. The tests are substantial but not a formal proof of memory safety for arbitrary malicious inputs. We have not established a speed advantage over libc memmove or mature compilers at equal optimization level.

## Still not finished

Kru is **not a complete general-purpose optimizing compiler**. Outstanding major tasks include unified *wide HIR and SSA* (the regular narrow compiler is still separate), complete source parity and modules, user-defined aggregates and calling conventions, general typed pointers/ownership/deallocation, first-class array/string facilities beyond byte-buffer views, correctly rounded decimal FP literals, the full external FP ABI, scalable register allocation/high-pressure optimization, interprocedural optimization, DWARF/debug symbols and source maps, automatic compiler-generated CPU multiversioning, QEMU compatibility certification, plus broad standard/scientific libraries.

R191 is a verified native-memory architecture improvement, **not a claim that all those systems were completed in one release**.
