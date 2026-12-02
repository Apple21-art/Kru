# R187 native wide Machine extension — source output and checked arithmetic

The compiler is still freestanding Linux x86-64 assembly. No host compiler runs during ordinary Kru compilation. R187 extends the existing `KRMAC178` module rather than adding a Python translation bridge.

**Operations** (12-byte fixed record, native little-endian):

| Opcode | Type | Arguments | Effect |
|---|---|---|---|
| 38 | i32 result / i32 input | `dst=u16, a=source-register, b=0, imm=0` | `putc`: checked 0–255 then Linux write of one byte to fd 1; result is raw syscall return |
| 39 | u32 / u32,u32 | `dst,a,b` | Unsigned 32-bit quotient; zero divisor traps 101 |
| 40 | u32 / u32,u32 | `dst,a,b` | Unsigned 32-bit remainder; zero divisor traps 101 |
| 41 | u32 / u32,u32 | `dst,a,b` | Logical right shift, count 0–31; invalid count traps 101 |
| 42 | i32 result | `dst=u16, a=u16 literal length, b=0, imm=u32 literal offset` | `puts`: a single Linux stdout write for an immutable source literal |

Opcode 42 requires an optional trailing `KRMSTR87` string region after all KRMTYP78 function entries: eight ASCII magic bytes `KRMSTR87`, followed by little-endian `u32 size` and exactly `size` payload bytes. Total payload is bounded at 32,768 bytes per module. A nonempty string reference must satisfy `offset < size` and `offset+length <= size` without integer overflow. Inputs with unrecognized trailing bytes or malformed sizes reject before publication. Input without a trailer stays wire-compatible. The code emitter appends payload bytes after functions inside the R/X PT_LOAD segment and resolves an explicit PC-relative relocation. No writable data segment is needed for these literal writes.

Opcode 42 and 38 are effects: verifier checks them before optimization; constant folding treats them as barriers; dead-value elimination retains them even when the return value is unused. Both are syscalls to stdout only, not a general buffered I/O layer. Linux may return a short write or errno, and `puts` currently does not retry. Callers must not treat the resulting byte count as an all-or-nothing guarantee.

The new `RAX` reload elision is a bounded local emitter peephole: current instruction cannot be a known CFG target or function entry, previous record must be emitted and non-control-flow, and its destination must equal the current operand. The full spill-based backend remains the correctness fallback at joins and for other operands. No new runtime dependency or required CPU ISA above x86-64-v1.

Source `bool` is currently mapped to i32 as a compatibility alias. Comparisons, `true`, `false`, and `!` produce canonical 0/1; other nonzero i32 values remain truthy. This does **not** enforce a distinct boolean semantic type in the IR. Source `puts` accepts immutable literals only, not allocated or mutable string values.
