# Kru R271 Internal Native Source Return Contract

The public `wide-native` compiler remains an assembly-native Linux x86-64
compiler. R271 adds a source-only, bounded route for nominal structs with
**exactly two** scalar fields. The normal `ssa-wide-native` source route is
unchanged and intentionally rejects these forms until multi-result HIR/SSA
is implemented. The legacy production `build` compiler is retained.

## Lowering and verification

1. Native source parser resolves a nominal type (max 64 types, max 16 scalar
   fields per type) and detects a two-scalar return signature, not a guessed
   scalar coercion.
2. Local, constructor, and forwarding returns emit verified source-origin
   `RET_PAIR` (110) with distinct typed scalar virtual operands. A paired
   source-origin function call emits exactly one `CALL` followed immediately
   by `CAPTURE_PAIR` (111). Returned field values are copied to fresh slots,
   preserving nominal value semantics and independent ownership-free fields.
3. The source-origin 16-bit Machine record stream is transformed into the
   versioned 32-bit `KRMIR242`/`KRMTYP42` packet. The adapter is only reachable
   after native source parsing, only in `wide-native`, and checks packet
   headers, type-table bounds, optional string trailers, and record-count
   budgets before output. It is NOT a public untrusted KRMAC bypass.
4. R270's independent direct IR32 verifier checks exact return types,
   return-site agreement, definite assignment, paired call/capture
   adjacency, branch-target exclusion, and buffer ownership exclusion.
   It alone authorizes code emission. Invalid programs never publish ELFs.
5. x86-64 native returns use RAX and RDX for raw typed scalar bits under
   Kru's **internal ABI only**. This is not the external SysV aggregate ABI.

## Explicitly not implemented

General source SSA multi-value graph, 3+ scalar field returns, arbitrary
aggregate layouts, external SysV aggregate classification, sret memory
results, FFI, ownership-bearing fields or unwind transfer, general spilling,
32-bit source/CFG records, generalized SIMD, or native self-hosting. The
retirement gate remains blocked even after the selected wide-native witness
passes. CPU-adaptive and baseline paths stay supported.

## Tests

`python3 tests/r271/test_pair_source.py` checks deterministic source
oracles, nominal type rejections, baseline CPU mode, nested calls, recursive
returns, and malformed-source mutations. `python3
 tools/development/r271_retirement_gate.py` asserts the strict SSA gap.
