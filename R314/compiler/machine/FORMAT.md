# R135 unsigned rotates

Typed HIR/SSA and Machine opcodes `48=ROTL32`, `49=ROTR32`, `50=ROTL64`, `51=ROTR64` have the existing binary record `{opcode,dst,a,b,u32 reserved_zero}`. Both operands and destination require exact `u32` tag4 for 48/49 or `u64` tag3 for 50/51. Counts wrap modulo32/64. Machine rotates require `KRMACH62`/`KRMTYP62`; missing, unknown, signed or mismatched tags reject. No record-layout change or float/integer reinterpretation is involved. Older stage images reject these unknown opcodes. See `docs/R135-ENGINEERING-REPORT.md`.

# R86 portable codegen cost guard

The first-party emitter now minimizes the number of runtime instructions
for a bounded set of typed modular constant-ALU operations and chooses
shorter encoding forms when sign extension exactly preserves values. It does
not claim optimal code for arbitrary programs or any particular Intel/AMD
microarchitecture. See `docs/R86-PORTABLE-CODEGEN-COSTS.md`.

# R60 current machine lowering

The wire formats are unchanged. The general allocator now selects a five-register caller-saved bank (RDI/R8/R9/R10/R11) for a function with no CALL records, retaining the previous callee-saved bank for every function containing a CALL. Low-byte tests of color zero explicitly select DIL with REX. Spill-free leaves with at most four parameters and no STACKALIGN instruction omit RBP frames and transfer incoming arguments without stack staging. Terminal one-call forwarding can use a direct tail jump with no stack adjustment; first incoming arguments stay in RDI until the first computation requires an accumulator. See README.md and tests/r60 for current behavior. Earlier format evolution notes below remain provenance, not separate pipelines.

# R58.7 type-bearing Machine IR

`KRMACH60` uses the unchanged `KRMACH31` instruction core (8-byte header + u32 F/N + F*8 function descriptors + N*8 records) followed by `KRMTYP60`, u32 F, u32 N, then F blocks of 273 bytes: return scalar ID, 16 ABI parameter tags, and 256 virtual-register scalar tags. Scalar IDs: 1=i32,2=i64,3=u64,4=u32; register tag 0 means scratch/unknown. Exact length and scalar opcode widths are checked before native code generation. `KRMACH31` remains accepted unchanged. See `R58_7_ENGINEERING_REPORT.md` for the limited verification scope.

> **R58.5:** accepts up to 511 total machine records, still byte-sized virtual registers and 64 functions. Earlier 255-record statements are historical.

> **R58.4:** machine backend supports 32 function descriptors/addresses (but still only 255 records).

# R58.3 native u32 machine extension

See `R58_3_ENGINEERING_REPORT.md` for the implemented HIR38/Machine37 checked `u32` logical right shift, unsigned-zero-extension scalar semantics, bootstrap pin update, regression tests and still-bounded legacy IR. Earlier text below is historical.

# R58 extension

Machine opcode additions 24..36 are documented in `KRU_CODEX_R58_NATIVE_INTEGER_ADDENDUM.md`. This is true 64-bit integer arithmetic, including checked divide/remainder/shifts and correct constant-half liveness. The original table below documents the pre-R58 part of the protocol.

# Machine R37 wire and resource contract

Input remains `KRMACH31`, little-endian:

| Offset | Field |
| --- | --- |
| 0 | Eight bytes `KRMACH31` |
| 8 | u32 function count, 1..32 (R58.4) |
| 12 | u32 instruction count, 1..255 |
| 16 | Eight bytes per function |
| after functions | Eight bytes per instruction |

Each function is `{u16 first, u16 count, u8 argc, u8[3] reserved_zero}`.
Bodies must be contiguous, nonoverlapping, nonempty, cover all instructions,
and end in RET. Function zero takes zero or one argument; other functions take
0..16. A call must supply exactly the callee's declared count.

Each instruction is `{u8 opcode, u8 dst, u8 a, u8 b, u32 immediate}`.
Virtual registers used by an operation must be 0..254. A call's arguments are a
contiguous range beginning at virtual register `b`, with `immediate` elements;
that range must stay below 255. `a` is the callee index for CALL.

| Opcode | Meaning |
| --- | --- |
| 1 | `dst = sign_extend_i32(immediate)` |
| 2, 3, 4 | `dst = a+b`, `a-b`, `a*b` modulo 2^64 |
| 5 | `dst = call function[a](vreg[b .. b+immediate])` |
| 6 | Return virtual register `dst` |
| 7 | Jump to absolute instruction index `immediate` |
| 8 | Jump to `immediate` if virtual register `a` is zero; otherwise fall through |
| 9 | `dst = (a == b)` using all 64 bits |
| 10 | `dst = rsp & 15` at the instruction |
| 11 | `dst = a` |
| 12 | `dst = signed_i32(a) < signed_i32(b)` |
| 14 | `dst = low_i32(a) == low_i32(b)` |
| 15, 16 | Add/subtract modulo 2^32 and zero-extend the result to 64 bits |
| 17, 18 | Signed i32 division/remainder; zero and signed MIN/-1 panic |
| 19, 20, 21 | i32 AND/XOR/OR, zero-extended to 64 bits |
| 22, 23 | i32 left shift/arithmetic right shift; count outside [0,32) panics |

Comparison results are 0 or 1. Branch targets must remain inside the containing
function. Reachable operand reads require definite assignment on every path.
Unreachable records still undergo structural validation. Unused instruction
fields are not uniformly required to be zero by the inherited validator.

The stage reads stdin and writes a complete ELF64 static-PIE executable to
stdout only after validation, allocation, emission, and relocation succeed.
It returns 0 on success or 2 on rejection. It does not publish files itself;
the CLI is responsible for atomic output publication and permissions.
Generated process entry passes Linux argc as main's first integer argument and
exits using the low byte of the returned value.

Input is bounded to 8192 bytes, functions to 32, instructions to 255, call
arguments to 16, and generated ELF output to 16384 bytes. Emission checks room
before each function prologue (512-byte allowance) and instruction (256-byte
allowance), as well as the final size. Those conservative checks can reject a
near-capacity program even if its exact final bytes would fit. Generated frames
reserve 2048 bytes for slots plus eight bytes per live-used physical color
(at most 40 bytes) and eight bytes of call alignment padding when the number
of saved colors is odd. No dynamic allocation is used by the compiler.

R38: The native backend has a single shared panic stub before the emitted
functions. A checked integer fault writes `kru: invalid integer operation`
followed by newline to stderr and exits 101, rather than triggering SIGFPE.
Invalid shift counts (including negative signed values) use the same stub.
Spilled virtuals with disjoint interference may reuse the same frame slot;
all parameter staging locations remain distinct. Stack frames shrink to the
slots actually needed (rounded up to 16 bytes), instead of fixed 2048 bytes.
The five callee-saved GPR colors and no-splitting policy otherwise remain.

## R58.8 typed operand and call-site verification

`KRMACH60` keeps the **unchanged** R58.7 machine core and `KRMTYP60` sidecar. Before emission, the native machine verifier additionally compares each used formal-parameter tag with its canonical incoming vreg tag; compares nonzero type tags for binary scalar instruction operands; and, for typed `CALL`, verifies the canonical immediately preceding argument `MOVE`s, including every source's tag against the callee parameter tag. The preexisting narrowed checked-cast and unreachable-epilogue cases remain supported. Untyped `KRMACH31` is backward compatible; zero-tag reused PHI/call staging remains a known structural limitation.

## R58.9 typed arithmetic integrity

The native `KRMACH60` verifier additionally checks compatible nonzero binary operand and arithmetic-result tags, type-specific signed/unsigned opcodes, and exact checked-cast trap shape. Signed/unsigned comparison input types are validated even when their result has a distinct boolean type. Four malformed typed programs accepted in R58.8 are rejected in R58.9. Format bytes are unchanged; reused scratch vregs remain only partially typed. See `R58_9_ENGINEERING_REPORT.md`.

## R124: independently typed two-register integer returns

The new **`KRMACH62`** header uses the same function descriptors and 8-byte
records as `KRMACH60`. Its trailer is **`KRMTYP62`**, the same F/N counts,
`F` contiguous original 273-byte witnesses (one primary result tag, sixteen
ABI param tags, 256 vreg tags), followed by `F` extra bytes containing the
secondary SysV INTEGER result tag per function. Exact byte length:
`16 + 8*F + 8*N + 16 + 273*F + F`.

Secondary result class zero means scalar `RET`/`CALL`; class 2=i64 or 3=u64
requires the function to terminate uniformly with `RET2`, whose low and high
operands match independently typed `RAX` and `RDX` results. Both result tags
must be 2/3 for the two-register shape. `CALL2` checks both destination tags
against the callee's declared result classes and verifies the canonical
staged MOV argument inputs against the callee's typed ABI formals. Missing,
unknown or different result tags, malformed trailer bytes and ABI conflicts
fail closed before ELF publication. Older `KRMACH60` / `KRMTYP60` retains its
scalar-only meaning and **rejects** `CALL2`/`RET2`. Untyped `KRMACH31` remains
compatible. This addition does not establish source-language aggregate
return typing, SSE class, MEMORY class, cross-compiler object linking or sret.

## R129: mixed-width INTEGER return tags

`KRMACH62`/`KRMTYP62` now allow the low and high results of `CALL2`/`RET2`
to independently use scalar tags 1=i32, 2=i64, 3=u64, or 4=u32, provided
both eightbytes are INTEGER-class. The verifier still rejects zero/unknown
return types, a callee/caller mismatch, forged metadata, and malformed
arg staging. A two-field 32/32-bit struct occupies *one* INTEGER eightbyte
and follows the older packed `CALL`/`RET` path, not the two-GPR protocol.

## R130: mixed INTEGER/SSE native return bridge (backend only)

The existing `KRMACH62` / `KRMTYP62` typed format adds two *physical ABI*
operation codes. Records use the same byte layouts as their existing GPR/GPR
counterparts:

| Opcode | Meaning | ABI |
|---|---|---|
| `40` (`RET2SSE`) | Return `dst` and `a` | `RAX`, `XMM0` |
| `41` (`CALL2SSE`) | Call function `a`, stage arguments from `b`, store at `dst` and `dst+1` | `RAX`, `XMM0` |

`KRMTYP62` remains required and is validated before emission. The second
result's scalar tag must be `3` (`u64`) as an **opaque 64-bit SSE payload**;
this is *not* a floating type tag. The first result keeps scalar tags 1–4.
The callee's return opcode must match the caller's selected ABI class. The
legacy `KRMACH31` and `KRMACH60` streams reject these opcodes. The machine
backend does not provide SSE arithmetic or source-level f64 yet. Outgoing
argument classification remains GPR/stack only. No hidden ABI conversion or
host toolchain is introduced.

## R131: XMM0/XMM1 opaque return pair

The `KRMACH62`/`KRMTYP62` wire format is unchanged. Opcode 42 (`RET2XMM`) returns two `u64` *bit carriers* through XMM0/XMM1; opcode 43 (`CALL2XMM`) calls only a matching opcode-42 callee and defines adjacent typed virtual destinations. Both declared return tags must equal `3`; wrong tags, wrong call classes, missing definitions or malformed records fail closed. The source language has **no** `f32`/`f64` type checking or arithmetic yet.

## R132 binary64 Machine IR arithmetic (backend only)

Typed `KRMACH62` records use `{op:u8,dst:u8,src_a:u8,src_b:u8,imm:u32}`. New operations: `44 = F64_ADD_BITS`, `45 = F64_SUB_BITS`, `46 = F64_MUL_BITS`, `47 = F64_DIV_BITS`. The three registers must have known `KRMTYP62` scalar type tag `3` (`u64` as a bit carrier). Untyped or older-format streams reject them. x86-64 SSE2 `ADDSD/SUBSD/MULSD/DIVSD` operates on the bitcast operands and stores the exact result bits back into the assigned GPR value location. The math is floating-point, not modular integer math, but the `.kru` frontend has not yet exposed `f64`. No explicit MXCSR setup, exception flags, casts or binary32 implementation is implied by these four opcodes.


## R133 source-level binary64 bit intrinsics

R133 source-level `f64_{add,sub,mul,div}_bits` now reaches existing Machine IR opcodes 44..47 through the first-party frontend and canonical SSA. Values are raw `u64` binary64 bit patterns. No first-class `f64` source type, native XMM register allocator, float literal, or SSE argument ABI is asserted.

R166 adds `61 = F64_SQRT_BITS` to the pair-capable typed Machine carrier
(`KRMACH62` or `KRMAC161` with `KRMTYP62`). The record is
`{61,destination,source,source,0}` and requires exact tag 3 (`u64`) for
its source and destination. The x86-64 backend uses SSE2 `SQRTSD` and
retains the operation when its result is dead because the instruction can
set MXCSR status bits or raise an unmasked exception. MXCSR control bits
are inherited from the caller.
