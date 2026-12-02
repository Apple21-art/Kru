# Revised 6 Codex — R58.7 Native Machine-Type Addendum

**Scope: implemented scalar bridge only.** This addendum records a working architectural extension. It does not reduce the normative obligations of the Revised 6 Codex.

1. Version `KRMACH60` preserves the `KRMACH31` eight-byte function descriptor and instruction layout, and appends `KRMTYP60` after the last instruction.
2. `KRMTYP60`: u32 function count, u32 record count, then per-function 273-byte blocks consisting of a return-type ID, 16 ABI parameter-type IDs, and 256 machine virtual-register type IDs.
3. Type-ID values 1=`i32`, 2=`i64`, 3=`u64`, 4=`u32`; zero in the vreg table means unknown/staging, never a native data type. Function result type IDs and used parameters must be 1..4. Unused ABI parameter entries must be zero.
4. Native Machine verification rejects malformed/wrong-sized metadata, illegal type IDs, incompatible scalar opcode widths, and mismatched nonzero result tags at calls and returns, with the established checked-cast trap and unreachable synthetic epilogue encoded as narrow exceptions.
5. Historical `KRMACH31` inputs remain legal and preserve byte-exact instruction semantics. The normal typed compilation path uses `KRMACH60` without calling a nonnative substitute compiler.
6. This machine witness is **not** yet full provenance, borrow/alias checking, guaranteed tagged staging temporaries, class-based XMM allocation, arbitrary scalar IDs or general aggregate ABI lowering.

The next normative implementation work is canonical type IDs for every machine operand and temporary, legal widening/narrowing opcodes, register-class-aware allocation, SysV scalar/aggregate classification, and type-safe memory operations. All original language Codex requirements remain in force.
