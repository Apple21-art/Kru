# Kru R190 — Native bulk memory and console I/O

12 November 2026 · Linux x86-64 · Experimental working kit

## Change scope

R190 extends the **native assembly-only** wide-source compiler and KRMAC178 verifier/emitter. It introduces five source-callable, typed buffer operations, not a C/Python/LLVM library or a second linker. `kru build` and `kru fast-build` retain the existing narrow optimized fast path, with native wide fallback for the unsupported new builtins.

| Source operation | Wide opcode | Contract |
| --- | ---: | --- |
| `buflen(b: buffer) -> i32` | 60 | Capacity in bytes (0 to 1,048,576). Invalid handle traps with exit 101. |
| `readbuf(b: buffer, count: i32) -> i32` | 62 | Single Linux `read` on fd 0 into `b[0..count]`, returns bytes read, zero at EOF, or negative Linux errno; traps if count outside buffer. |
| `writebuf(b: buffer, count: i32) -> i32` | 63 | Single Linux `write` on fd 1 from `b[0..count]`, returns count written or negative Linux errno; partial writes are **reported**, not retried. |
| `fillbuf(b: buffer, value: i32, count: i32) -> i32` | 64 | Fill first count bytes with checked value 0..255; returns count; invalid counts or values trap. |
| `copybuf(dst: buffer, src: buffer, count: i32) -> i32` | 65 | Copy first count bytes; return count. Both capacities checked first. A buffer copied onto itself is supported. |

**Implementation:** `compiler/machine/wide190_bufferio.S`, included by `wide179.S`. `readbuf`/`writebuf` generate Linux syscalls; `fillbuf`/`copybuf` use baseline x86-64 `rep stosb` / `rep movsb` with `cld`. They require no vendor-specific vector ISA and automatically benefit from hardware string-operation microarchitecture on CPUs that accelerate it. This is not a general SIMD multiversioner.

All five operations use the tagged type checker, original-wire shape validation, control-flow definite-assignment verification, and effect-aware optimizer. The verifier runs **before** optimization. Byte values and counts are checked at native runtime. New operations cannot be removed merely because their returned values are unused. The source compiler emits the new opcodes directly to the native wide Machine representation; these do not pass through 8-bit IDs.

A typical binary stdin/stdout program:

```kru
fn main()->i32 {
  let bytes:buffer=buf(4096);
  let n:i32=readbuf(bytes,4096);
  if n<0 {ret 1;}
  let wrote:i32=writebuf(bytes,n);
  if wrote!=n {ret 2;}
  ret 0;
}
```

## Tests performed

- R190 bulk console I/O: 267 assertions, including 256 random binary stream roundtrips of different lengths, NUL/high-bit bytes, EOF, invalid ranges, and invalid source types.
- R190 bulk memory: 36 assertions, including exact byte verification at lengths up to **1 MiB**, self-copy, capacity errors, byte errors, and invalid type signatures.
- Inherited R189: 176 passed; R188: 88; R185 multi-function: 27; R182 native optimizer: 267; R183 source growth: 90 and 700-way join; R184 fallback: 56; R187 source: 36; R186 source: 31; R180 native source: 17; R180 differential: 120; R187 u32: 160.
- R181 native hardware dispatch: passed; R187 string packet: 4 passed; native/full bootstrap: passed; baseline ISA scan: passed for the CLI and wide compiler.
- No memory/leak sanitizer for generated code and no independent formal ABI proof. QEMU CPU-model matrix is provided but **was not run here**, because `qemu-x86_64` is absent. Baseline ISA scanning does not replace cross-generation execution.

The release manifest provides consistency checks but is unsigned. Raw EPYC CPU timing comparisons with peers were **not** performed for these buffer operations. We make no claim to beat `memcpy`, `memmove`, `read`, `write`, or any compiler/stdlib beyond the exact supported contract.

## Still unfinished

**Kru is not finished:** unifying the mature HIR/SSA stack around wide identifiers, full language parity between normal and wide compilation, user-defined aggregates and SysV aggregate ABI, general pointers/slices/ownership, decimal-to-binary64 correctly rounded literals, external FP ABI and more floating-point types, DWARF line info/symbols, general automatic CPU multiversioning, QEMU cross-model certification, arbitrary-size buffers and resource limits, and a comprehensive standard library remain separate engineering projects. These five new operations do not constitute those missing systems.
