# Kru R207 — Typed IEEE-754 bit intrinsics and retry-safe buffer I/O

## Wire protocol and ABI compatibility

The existing Linux x86-64 Machine packet is `KRMAC178` followed by its
`KRMTYP78` type trailer. Each instruction remains exactly 12 bytes. R207
introduces **six distinct typed opcodes** without a new packet version or an
incompatible representation. In the table below, `dst`, `a` and `b` refer to
16-bit virtual value IDs in the existing Machine record, and `imm` is the
existing 32-bit immediate.

| Op | Source expression | Type | Input(s) | Required reserved fields |
|---|---|---|---|---|
| 84 | `isnan64(x)` | `i32` boolean | `a:f64` | `b=0`, `imm=0` |
| 85 | `isinf64(x)` | `i32` boolean | `a:f64` | `b=0`, `imm=0` |
| 86 | `isfinite64(x)` | `i32` boolean | `a:f64` | `b=0`, `imm=0` |
| 87 | `signbit64(x)` | `i32` boolean | `a:f64` | `b=0`, `imm=0` |
| 88 | `abs64(x)` | `f64` bitcarrier | `a:f64` | `b=0`, `imm=0` |
| 89 | `copysign64(x,y)` | `f64` bitcarrier | `a:f64`, `b:f64` | `imm=0` |

`f64` continues to be carried as opaque 64-bit bits internally and passed
through XMM0..7 and XMM0 at the SysV boundary as established in R205.
`isnan64` returns one exactly for exponent 2047 and nonzero fraction;
`isinf64` returns one exactly for either sign of infinity; `isfinite64`
returns one for zeros, subnormals and normal finite values; `signbit64`
returns the sign bit including negative zero and all NaN forms. `abs64`
clears only the sign bit; `copysign64(x,y)` copies only the sign bit from
`y` onto the other 63 bits of `x`.

There are no FP comparisons or FP arithmetic instructions inside these
intrinsics. Consequently they do **not** quiet signaling NaNs, lose NaN
payloads, change signed zero, or change MXCSR rounding/exception state.
The generated instructions are baseline x86-64 integer-only. `f64` numeric
arithmetic and conversions retain the behavior and limitations of R206.

## Native optimization integration

After independent structural, type and must-definite-assignment validation,
R182 constant-propagation now propagates bit-reinterpretation opcode 55
through an existing fact epoch and can evaluate R207 84..89 using exact
integer bit operations. Only an `i32` boolean result can be rewritten to a
wire `CONST`: for `f64` results, R207 deliberately retains the valid original
opcode and carries the bits as compiler-only facts. This avoids fabricating
forbidden raw `f64` constants. All branch/backedge/call fact-epoch barriers
remain intact.

R197's basic-block CSE admits opcode 89 as a **noncommutative, total**
binary operation with the existing definition-version checks. R182 DVE
recognizes 84..88 as pure unary values and 89 as a pure binary value,
including their precise virtual value uses. `a` and `b` are each evaluated
once; the optimizer does not assume values are immutable across mutations.

The new source functions compile through the existing native frontend and
Machine path, not an alternate Python/C/LLVM compiler or runtime helper.

## Runtime Linux `-EINTR` behavior

Both original 32-bit count buffer I/O (`readbuf`, `writebuf`) and the 64-bit
buffer I/O (`readbuf64`, `writebuf64`) emit a compact local retry sequence:

```asm
.retry:
    mov eax, SYS_read_or_write
    mov edi, fd
    syscall
    cmp eax, -4     ; -EINTR
    je .retry       ; rel8, displacement -17
```

The 17-byte retry body is statically encoded with a short backwards branch;
no PLT, library, helper call, or extra data is added. Ordinary partial
reads/writes, EOF, and non-EINTR negative error results are returned directly
as before, and the kernel's maximum transfer size remains enforced. The
kernel preserves fd, buffer, and count registers across the syscall (RCX/R11
are not used after it). This does not turn partial transfers into all-or-
nothing operations, nor guarantee eventual progress under repeated signals.

## Tested scope and exclusions

`tests/r207/native_ieee_optimizer_and_eintr.sh` exercises 48 deterministic
full-width bit patterns through parameterized SysV function calls in four
modes, exact sign and NaN payload transformations, raw typed Machine input,
wrong-type / wrong-reserved-field rejection, generated syscall retry branch
inspection, live stdin/stdout, public CLI build and check paths.

Still not implemented by R207: IEEE exception/fenv controls, decimal-to-binary
literal guarantees, general vectorized math, arbitrary aggregates, general
FFI linker/import model, safe owner-aware reclamation of mmap buffers, general
interference graph register allocation, unified full-language HIR/SSA,
non-x86 CPU targets, and QEMU-backed cross-generation execution.
