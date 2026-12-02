# KRMAC178 -> native R179 wide Machine emitter

**Implementation:** `compiler/machine/wide179.S` (includes `wide179_verify.S` and
`wide179_types.S`). A freestanding x86-64 Linux executable, built from assembly,
using syscalls; no Python, interpreter, C, LLVM, external machine backend or
assembler/linker is invoked on the **compilation path**.

## Interface

`./kru wide-build input.wmach output.elf`

The Kru CLI verifies the stand-alone backend's SHA-256 pin before launching it.
The output must not already exist. The compiler returns success for a valid ELF,
code 2 for malformed/unsupported input, and a nonzero I/O status for write/read
problems. It publishes only after structural/type/control-flow verification.

The versioned input format is the `KRMAC178` + `KRMTYP78` little-endian format
specified in `WIDE178.md`, except the R179 native backend can index up to
**65,535 type slots** within each function, rather than the R178 Python bridge's
4,096-slot limit. IDs are unsigned 16-bit; the largest valid register ID in a
65,535-slot type table is **65,534**. The binary record count is at most 65,535;
per-function record count remains 1–511, function count 1–256, scalar arguments
at most 16. Input size is at most 4 MiB; generated output buffer at most 8 MiB.

All supported scalar values use an invariant per-register type witness:
`1=i32`, `2=i64`, `3=u64`, `4=u32`, `0=call-staging scratch`. Unsupported
operations and type mismatches are rejected. The operations implemented include
scalar moves/constants, 32-/64-bit arithmetic and comparisons, checked
signed/unsigned division, shifts/rotates, bitwise operations, selected SSE2
binary64 **bit-carrier** operations, control flow, scalar function calls, and
returns. Pair/aggregate returns and general memory instructions are **not**
supported here. Floating point is carried as u64 bits, not a first-class
`f64` source type.

## Native lowering

For each function the native backend identifies used wide register IDs and
assigns **dense, typed stack slots**. It can therefore compile programs with
more than 254 simultaneously live values; it does not re-color IDs into the old
8-bit bank. Register ID 65,534 does not require a 65,535-entry stack frame.
It emits direct x86-64 calls, branch fixups, correct SysV argument placement,
and guarded checked operations. The generated ELF is static `ET_DYN` (PIE),
with one read/execute code segment and an explicitly non-executable stack.

The verifier uses native, iterative control-flow definite-assignment analysis,
checks type witnesses and function call packet staging, rejects values missing
at joins, and rejects unknown opcodes. It does not attempt to prove arbitrary
third-party Machine IR transformations correct. Stack-first codegen prioritizes
correctness and small compiler implementation; it is not a competitive optimized
physical-register allocator and may generate slower/larger code than R175.

## Boundaries that still matter

`kru build`/`fast-build` still use the existing native *byte-ID* source-HIR,
SSA and optimized Machine stages. The **entire `.kru` source compiler has not
been widened**. R179 provides a true native, 16-bit wide *Machine-IR backend*,
not general source-level wide-register support. A source program that exceeds
the earlier frontend/SSA limit may still fail. Changing only a limit constant
would corrupt that older serialized protocol. Native source-level integration
requires coordinated 16-bit HIR, SSA, optimizer and witness migration.

`tools/development/wide_machine178.py` is retained only as historical R178
research material. `wide-build` does not import or invoke it, and the R179
backend does not translate to `KRMAC161`/the narrow compiler.

Development originates the native backend using GNU `as`/`ld`/`strip` once.
Those tools are not required when running `kru wide-build` on a supported Linux
x86-64 host. Source release integrity uses SHA-256 and is not a signed supply
chain attestation.
