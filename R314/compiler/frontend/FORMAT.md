# R135 unsigned rotates

Typed HIR/SSA and Machine opcodes `48=ROTL32`, `49=ROTR32`, `50=ROTL64`, `51=ROTR64` have the existing binary record `{opcode,dst,a,b,u32 reserved_zero}`. Both operands and destination require exact `u32` tag4 for 48/49 or `u64` tag3 for 50/51. Counts wrap modulo32/64. Machine rotates require `KRMACH62`/`KRMTYP62`; missing, unknown, signed or mismatched tags reject. No record-layout change or float/integer reinterpretation is involved. Older stage images reject these unknown opcodes. See `docs/R135-ENGINEERING-REPORT.md`.

# Native frontend and HIR

`source37.S` is the auditable freestanding Linux x86-64 implementation ledger. The released executable is reconstructed from `source37.bundle.hex` (R2) or `source37.elf.hex` (R0); normal compilation never assembles this file. Input is source on stdin, complete HIR is stdout, diagnostics are stderr. Invalid source produces no HIR.

The default production stream is **`KRHIR059`**, retaining the mutable control-flow core and appending **`KRHTYP59`** scalar witnesses. `./kru typed-hir SOURCE OUT` exposes it. `./kru source-hir SOURCE OUT` exposes the compatibility `KRHIR037` core. Both are frontend views of the same maintained compiler.

The core has eight-byte magic, little-endian u32 function count F, u32 record count N, F eight-byte descriptors, then N eight-byte instruction records. A descriptor contains u16 first record, u16 record count, u8 parameter count and three reserved zero bytes. A record has byte opcode/destination/source-A/source-B and a little-endian 32-bit immediate. Main is function zero. Jumps refer to absolute record indexes within the same function. Wide values use additional opcodes/records; all consumers must validate the typed witness, opcode and width together.

The typed trailer length is `16 + 257*F` bytes. Scalar tags describe i32/u32/i64/u64 source identities; this is a bounded scalar witness format, not generalized aggregate or memory typing. Exact serialization and accepted opcodes are implemented in `source37.S`, independently checked in `../ssa/ssa37.S`, and covered by `tests/r58_6` through `tests/r58_9`.

Limits: 16 MiB source, 64 functions, 511 core records, byte-sized virtual registers, 12 source parameters/function. Source semantics, imports, compile-time layouts and assertions are described in [the current language guide](../../docs/LANGUAGE.md). Runtime aggregate values, pointers, float variables and full Codex parity are unfinished.

R110 uses native frontend line/column diagnostics identifying the specific limits
(64 functions, 12 parameters/function, 254 virtual registers/function, 511 HIR
instructions total) instead of silently treating those cases as malformed syntax.
The limits themselves have not changed.

## R112 bounded local value/reference semantics

The native source frontend now scalar-replaces **immutable named struct literals
with `i32`-only named fields** into fresh SSA registers. Each field initializer
is evaluated as a runtime scalar and snapshotted into a distinct virtual
register: mutating a source variable after construction does not change the
struct field. Constructor fields may be supplied in any order. Duplicate,
missing, unknown, or unsupported-typed fields are compile errors. Only
`let p := Named { ... }` with subsequent `p.field` reads is supported in this
slice; aggregate-by-value return/parameters, copy construction, mutation,
address-taking and general memory layout/ABI lowering remain unsupported.

`let r := ref scalar` / `r@` creates an immutable lexical local borrow of a
scalar register. While a borrow binding remains in scope, assignments through
the owner are rejected; the borrow cannot be rebound, passed to functions,
returned, copied as a reference, or applied to aggregates. The compiler may
erase this nonescaping reference because dereference resolves to the owner's
SSA register; **no general runtime pointer representation** has been added.
The Codex's full regions, mutable references and reference ABI semantics are
not implemented. These are genuine bounded semantic witnesses rather than
claims of L3/L4 conformance.

## R113 mixed-width and mutable local aggregate fields

Immutable and mutable named-struct locals may contain materializable
`i32`, `u32`, `i64` and `u64` fields. Each field is a separately typed SSA
register with independent snapshot semantics; the payload is not a packed
memory address. `var p := P { ... }` supports assignments to individual
`p.field` registers, including the existing scalar compound operators.
`let r := ref p.field` creates a lexical, nonescaping immutable borrow of
that field register; writes through `p.field` are forbidden while that borrow
is live. Unsupported field types still reject, and aggregate/reference ABI,
whole-value copies, nested values and general pointer provenance remain open.

## R114 local value copies (bounded)

The freestanding frontend allows `let copy := original`, `let copy: T := original`, and `var destination: T := original` for a local named struct `T` whose fields are materializable i32/u32/i64/u64 values. Mutable whole-struct `destination = source` copies every field into existing SSA field registers after checking compatible declared types and active immutable borrows. Each new binding receives fresh field vregs and is independent of its source. No ABI aggregate parameters/returns, nested aggregates, or pointers are supported by these operations.

## R115 bounded one-field aggregate returns

A named, already declared struct containing exactly one `i32/u32/i64/u64` field may be the return type of a Kru function. This one-field INTEGER-class return is serialized as its scalar SSA register/ABI result with additional **frontend nominal return metadata**, not as an escaped memory pointer. `ret local_wrapper` or `ret matching_wrapper_call(...)` is checked nominally. Calls returning wrappers are only accepted as direct whole-value initializers; scalar operations and implicit unwrapping are rejected. General two-eightbyte/memory-class ABI returns are not implemented.

## R116 nominal single-field call composition

The native frontend accepts an expression producing a named one-field integer
wrapper as an argument to an exact-nominal wrapper parameter: `consume(make())`
and further nesting. It also accepts explicit field projection `make().field`
where `field` is the only declared integer field of the returned type. This
projects the ABI scalar from the return vreg; it does not create a pointer,
reference, aggregate temporary, or implicit wrapper-to-scalar conversion.
General multi-field arguments and returns, true reference ABI, strings and
traits remain unsupported. The implementation is in `source37.S`.

## R117 constrained two-eightbyte aggregate arguments

Functions may accept local named structs with exactly two `i64`/`u64` fields
(in any signedness combination). Each field occupies its own 64-bit INTEGER
SysV ABI register; signatures reject a two-register aggregate whose first
field would occupy physical argument slot 5 (the sixth register) or later,
so that no aggregate is silently split between registers and stack. Scalar
parameters following such an aggregate can use the existing stack-argument
path. Source-parameter count and physical argument count are separate, and
the typed IR carries one scalar register tag per physical slot. Only bound
local aggregate values can supply these parameters; constructor expressions
and nested multi-field return values remain unsupported. No general memory
representation, SSE aggregate class, MEMORY class or aggregate return exists.

## R121 packed one-eightbyte aggregate returns

A nominal struct with exactly two `i32`/`u32` fields (any signedness combination)
now also has a native by-value **return** ABI. The caller receives its packed
INTEGER eightbyte in RAX, and the frontend unpacks the low and high 32 bits
into independently typed SSA values. `let p := make()`, exact-nominal
forwarding `ret make()`, `make().field`, and `take(make())` work without
implicitly converting the struct to a scalar. Negative tests reject nominal
mismatches, an implicit integer conversion, invalid field access, and
unsupported two-`i64/u64` returns. The normal compiler still uses pinned
first-party x86-64 ELF images, not a C compiler/assembler.

This is deliberately **not** general SysV aggregate return classification:
INTEGER+INTEGER returns in RAX/RDX, SSE and mixed classes, hidden sret,
reference parameters, generic traits, runtime UTF-8 strings and actual
address-taken memory layouts remain missing. Typed IR still transports an
integer scalar with nominal metadata in the frontend rather than a general
`Layout`/`ABISlot` record. This R121 patch doesn't remove capacity limits.

## R125 mixed-width INTEGER aggregate arguments

Native source function parameters and by-value bound-local call arguments
now also accept two-field nominal structs where one member is `i32`/`u32`
and the other `i64`/`u64`, in either field order. The 32/64 combination
occupies two SysV INTEGER eightbytes, whereas 32/32 stays packed into one.
Signature and call lowering select this distinction using both field widths,
not the first field alone. ABI sidecars preserve each physical slot type.
The general two-register aggregate return path remains unsupported.

## R126 GPR-hole claimant after a spilled two-eightbyte pair

A two-field nominal INTEGER aggregate which does not fit in the sole
remaining sixth SysV argument register is stack-passed whole. If followed
immediately by a scalar parameter, R126 assigns that later scalar to the
still-free sixth GPR while preserving the two aggregate eightbytes on the
stack, and allows further scalars on the stack. The source parameter-to-ABI
slot map is therefore deliberately nonmonotonic. `KRHIR059` is unchanged,
including one type witness per independently typed physical input slot.
A later aggregate as the hole claimant, complete `sret` / RAX+RDX source
returns, and SSE and MEMORY class lowering remain unsupported.

## R127 — pending GPR reclamation for single-eightbyte aggregates

If five INTEGER argument registers are occupied and a two-eightbyte INTEGER
aggregate cannot fit in R9, the compiler stacks the entire aggregate and
retains R9 for a later single-eightbyte argument. R127 extends this previously
scalar-only reclamation to exact-nominal one-field structs and packed 2x32
integer structs; another two-eightbyte aggregate remains wholly on the stack
until a fitting claimant arrives. Packing is explicit and typed as `u64` for
the physical argument. No wire-format extension or hidden aggregate pointer is
introduced. This does **not** add aggregate source returns via RAX/RDX.

## R128 — typed dual-GPR source return format

For functions returning a named two-field `i64`/`u64` struct, source builds
use `KRHIR062` with `KRHTYP62`. The typed trailer contains the existing
return tags and F×256 per-register type bytes, plus F additional high-return
scalar tags. Its length is `16 + 258*F` bytes. HIR opcodes `40` (`RET2`),
`41` (`CALL2`) and `42` (`HIGHRESULT`) preserve the two independent source
values; `HIGHRESULT` must immediately follow its producing `CALL2`. The
corresponding canonical SSA is `KRSSA062`; Machine IR already accepts
`KRMACH62`/`KRMTYP62`. See `docs/R128-SOURCE-TWO-GPR-RETURNS.md`.

The previous R121 section describes the earlier release, not the current
R128 return-feature boundary. Mixed 32/64-bit returns, SSE and sret remain
unsupported. Existing size and source-count limits are unchanged.

## R129: two independently typed INTEGER return eightbytes

The frontend accepts nominal two-field `i32/u32/i64/u64` struct returns when
each field occupies a distinct INTEGER eightbyte. It serializes exact low
and high type tags in `KRHTYP62`, with `RET2`/`CALL2` plus an independently
defined typed high-result SSA value. Two 32-bit fields are packed into a
single integer eightbyte and retain `KRHIR059` scalar return records.


## R133 source-level binary64 bit intrinsics

R133 adds four built-in source-level `u64`-bit binary64 intrinsics `f64_add_bits`, `f64_sub_bits`, `f64_mul_bits`, and `f64_div_bits`. They accept exactly two explicitly typed `u64` expressions and return an opaque `u64` result. Source HIR opcodes 44..47 preserve their floating-point meaning; the parser reserves these identifiers and rejects name collisions. This does not add source `f64` types or literals.

R166 adds the reserved identifier `f64_sqrt_bits`. It accepts one `u64`
bit-pattern expression and returns the binary64 square-root bits as `u64`.
Typed HIR opcode 61 encodes `{61,destination,source,source,0}`. Both
registers must have scalar tag 3 (`u64`). The runtime instruction follows
the caller's MXCSR, including its rounding and denormal modes.
