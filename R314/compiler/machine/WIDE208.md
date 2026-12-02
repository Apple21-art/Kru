# Kru R208 — IEEE-754 successor, totalOrder, MXCSR environment and CLZ

**Status:** implemented in the genuine native wide backend; verified by source,
raw Machine, debug, baseline, optimizer, SysV call and inherited bootstrap gates.
No source language virtual machine, JIT, C, LLVM or libc is linked into native
programs. This is not a complete IEEE-754 software library or a fully general
compiler backend.

## Canonical KRMAC178 + KRMTYP78 opcodes

All operations retain the original 12-byte record format, the existing exact
type tags (`i32=1`, `u32=4`, `u64=3`, `f64=10`), and prior typed must-define
verification. `reserved=0` means the unmentioned `b` 16-bit field and 32-bit
`imm` must both be zero, with no ignored hidden operand. `a` and `b` are 16-bit
virtual register IDs. `main` continues to return `i32`.

| Op | Kru source | Inputs | Output | Notes |
|---|---|---|---|---|
| 90 | `nextup64(x)` | `a:f64`, reserved=0 | `f64` | Next representable toward +infinity |
| 91 | `nextdown64(x)` | `a:f64`, reserved=0 | `f64` | Next representable toward -infinity |
| 92 | `totalorder64(x,y)` | `a:f64, b:f64, imm=0` | `i32` | Exact IEEE totalOrder predicate, including NaNs |
| 93 | `isnormal64(x)` | `a:f64`, reserved=0 | `i32` | Normal finite values only |
| 94 | `issubnormal64(x)` | `a:f64`, reserved=0 | `i32` | Subnormal nonzero values only |
| 95 | `iszero64(x)` | `a:f64`, reserved=0 | `i32` | Both zero signs |
| 96 | `clz32(x)` | `a:u32`, reserved=0 | `i32` | Zero input produces 32 |
| 97 | `clz64(x)` | `a:u64`, reserved=0 | `i32` | Zero input produces 64 |
| 98 | `fpgetround()` | `a=b=imm=0` | `i32` | Reads MXCSR RC[14:13] |
| 99 | `fpsetround(mode)` | `a:i32`, reserved=0 | `i32` | Valid mode 0..3, returns old mode |
| 100 | `fpflags()` | `a=b=imm=0` | `i32` | Reads MXCSR sticky exception bits 0..5 |
| 101 | `fpclearflags()` | `a=b=imm=0` | `i32` | Returns and clears sticky bits 0..5 |

## Exact binary64 semantics

`nextup64(-0)` and `nextup64(+0)` return bit pattern `0x0000000000000001`;
`nextdown64(-0)` and `nextdown64(+0)` return `0x8000000000000001`.
`nextup64(+inf)` and `nextdown64(-inf)` remain unchanged. Every signaling or
quiet NaN is preserved, including its payload/signaling bit and sign. Adjacent
finite bit patterns step in the specified direction, including subnormal/normal
boundaries and the finite/infinity boundary. These operators deliberately do
not assert the IEEE underflow or inexact fenv flags; they are exact **bitwise**
nextUp/nextDown operations and not `nextafter` or a softfloat implementation.

`totalorder64` first maps a value's binary64 bits to a monotonic unsigned key:
for negative sign, invert all bits; for nonnegative sign, set the top bit.
Unsigned `key(x) <= key(y)` returns one. Consequently negative zero precedes
positive zero, negative NaNs precede negative infinity, positive NaNs follow
positive infinity, and NaN signaling/payload ordering is deterministic. It is
not an unordered FP compare and cannot quiet signaling NaNs.

`isnormal64` recognizes exponent 1..2046; `issubnormal64` recognizes exponent
zero, fraction nonzero; `iszero64` recognizes exponent/fraction zero. Each
returns a canonical zero or one, without FP arithmetic or changed exceptions.
The native optimizer can fold these exact bits after typed and definite-
assignment verification; it never fabricates a raw `f64 CONST`, which the wire
protocol forbids. Integer constant folding for CLZ computes the full correct
32-/64-bit leading-zero count, including zero. R182 pruning tracks unary and
binary use edges and can eliminate unused *pure* results. R197's definition-versioned CSE safely reuses these exact pure operators
(including ordered `totalorder64`) within one basic block, without
commutatively reordering operands. It never reuses stateful MXCSR operations.

## MXCSR floating-point environment

`fpgetround()` returns the active SSE2 MXCSR rounding mode: 0 nearest-even,
1 toward -infinity, 2 toward +infinity, 3 toward zero. `fpsetround(i32)` traps
with program status **101** for an invalid mode; otherwise it replaces only
MXCSR RC[14:13] and returns the prior mode. The six sticky bits in `fpflags()`
are, from bit 0: invalid operation, denormal operand, divide by zero, overflow,
underflow, precision. `fpclearflags()` returns the prior sticky mask, writes
zero to those six bits, and preserves the remaining MXCSR control bits,
including exception masks, flush-to-zero and denormal modes. All operations
are native `stmxcsr`/`ldmxcsr` emitted instructions; the stack scratch is
restored before further Kru code. These operations are **observable effects**
so fact propagation does not fold through them and DVE never discards them.

The exception API does **not** implement complete `fenv.h` semantics:
exception trap-mask programming, raising exceptions intentionally, x87 control
word synchronization, thread-local language APIs, and deterministic software
arithmetic with arbitrary rounding modes are separate work. Rounding controls
are currently for generated SSE2 scalar arithmetic; no claim is made about a
cross-platform floating environment.

## Verification contract

`tests/r208/native_ieee_fenv_clz.sh`: 226 assertions over four compiler modes,
80 full-width IEEE patterns (six checks per pattern, through live SysV f64
functions), 66 CLZ reference values, native halfway-rounding behavior,
exception flag production/clearing, explicit invalid-mode trapping, five valid
and eight malformed Machine packets, rejected source argument types and
arity, baseline disassembly, CLI build/check/version/help and nondebug DWARF
absence. All test input and raw packets are frozen as independent fixtures;
optional offline oracle generators are included for audit/recreation and
are **not** invoked by compilation or by the shell test gate.

The inherited R207..R180 suites and native bootstrap must pass before a
versioned artifact is declared verified. QEMU cross-generation execution has
not been verified. Do not treat this release as complete HIR/SSA, universal
allocator, safe memory reclamation, aggregate SysV FFI or non-x86 support.
