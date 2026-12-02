# R188: native narrow integer types and effectful source stdin

All production code below is handwritten x86-64 assembly. `KRMAC178` and
`KRMTYP78` retain their existing 16-bit register IDs and 12-byte instruction
records. The type-tag domain expands as follows:

| Tag | Source type | Storage at native Machine boundary |
|---:|---|---|
| 1 | i32, source `bool` alias | low 32 bits, zero-extended in GPRs |
| 2 | i64 | 64 bits |
| 3 | u64 | 64 bits |
| 4 | u32 | low 32 bits, zero-extended |
| 5 | u8 | 8-bit zero extension |
| 6 | u16 | 16-bit zero extension |
| 7 | i8 | 8-bit sign extension |
| 8 | i16 | 16-bit sign extension |

The compiler normalizes every narrow destination after actual machine
arithmetic and on entry for every typed formal parameter, regardless of
whether it arrived in a register or on the stack. All narrow arithmetic
wraps modulo 2^width; signed interpretation is two's-complement. Both
source literal bounds and typed-Machine constants are checked. Equality,
signed/unsigned ordering, division and remainder use the compatible
existing 32-bit opcodes. Shift guards use the **declared narrow width**,
not x86's implicit masked 32-bit shift count. Signed MIN / -1 traps on
both quotient and remainder. No new integer arithmetic opcode family was
required; simple x86 `movzx`/`movsx` emission supplies width semantics.

Native constant propagation intentionally treats destination tags 5..8 as
unknown (not an opportunity for unsound 32/64-bit folding); its independent
pruning pass still handles pure unused operations while preserving traps.
The old compiler remains preferred for code it already supports. New source
features trigger the existing verified, transactional wide fallback path.

## Effectful input operation

Opcode 43 has type i32 result and requires `a = b = imm = 0`. It performs
`read(0, stack_byte, 1)` using the Linux x86-64 syscall ABI. Result is
0..255 on a successful read, -1 for EOF, or a negative Linux errno value
on a failed read. It does not retry `EINTR`. The verifier rejects nonzero
reserved fields and marks the result definitely assigned. The optimizer
retains the opcode even when its destination is unused and invalidates its
constant knowledge across the read. No global memory or libc is required.

The source syntax is `getc()` in an i32 expression, so this can be used
with existing `putc(i32)` and `while`:

```kru
fn main()->i32 {
    var c:=getc();
    while c>=0 {
        putc(c);
        c=getc();
    }
    ret 0;
}
```

## Remaining boundaries

The native-wide source frontend remains a restricted language subset; it is
not a completed unified wide HIR/SSA compiler. There is no general source
array, pointer, writable global, general aggregate ABI, first-class f64,
dynamic string, debug symbol/line map or general compiler-generated ISA
multiversioning. ISA scanning is not cross-CPU execution certification.
EOF and Linux EPERM can both surface as -1, so source code requiring
precise error classification needs a richer I/O API.
