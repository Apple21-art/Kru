# R270 — verified native two-value internal returns

**Scope:** Direct KRMIR242 / KRMTYP42 IR32 to native x86-64 only. Not source-level nominal aggregate returns and not SysV C FFI. Two scalar results use `RAX` (the existing result) and `RDX` (a second, independently typed result). This is one dynamic call, **never** a cloned/replayed call. The ordinary native x86-64 baseline works without optional CPU extensions.

## Opcode contract (20-byte IR32 records)

Records have `opcode:u8, depth:u8, reserved:u16, dst:u32, src:u32, extra:u32, imm:u32`.

| Op | Label | `dst` | `src` | `extra` | `imm` |
|---|---|---|---|---|---|
| 110 | `RET_PAIR` | register for first result | register for second result | must be zero | must be zero |
| 111 | `CAPTURE_PAIR` | destination register for second result | must be zero | must be zero | must be zero |

The existing `CALL` (5) writes its primary result to `dst` as before. Calls to pair-result functions **must** have exactly one immediately following `CAPTURE_PAIR`, and ordinary calls **must not**. The verifier prohibits branch targets at the capture instruction. `RET_PAIR` terminates a control-flow path exactly like `RET` (6). It must be the final instruction of a pair-result function; ordinary `RET` cannot be mixed with `RET_PAIR` in the same function. Process entrypoint (`main`/function 0) must use a scalar return.

Each function's second return tag is inferred in a bounded signature preflight from its verified type tags, and all `RET_PAIR` sites in that function must agree. This happens **before** call verification, allowing calls to functions defined later and recursion. It is not a new persistent untrusted header field. The preflight scans a second time **only when a packet actually contains opcode 110**; ordinary packets retain the existing path. Every return operand must be definitely initialized along all predecessor paths. `CAPTURE_PAIR` creates an ordinary typed virtual-register definition, including at CFG joins. The second result destination must be distinct from the first.

Supported return slot types follow the strict IR32 scalar tags: `i32`, `i64`, `u64`, `u32`, and `f64`. Ownership-bearing `buffer` handles (tag 9) are deliberately **rejected** in either result slot until owner-transfer and unwind semantics can be verified; there is no hidden aggregate ownership ABI.

## What this does *not* do

- It does not make `fn make()->Point{x,y}` compile in normal Kru source. The old frontend still serializes 12-byte records containing 16-bit IDs and has a 32,767-record ceiling. A complete source feature requires a matching nominal multi-result representation throughout HIR/SSA and source-to-IR32 lowering.
- It does not implement arbitrary-width multi-field returns, nested aggregates, external SysV register/stack classification, general register allocation, ownership cleanup/unwinding, or DWARF argument locations.
- `inspect-ir32` is a **structural** diagnostic, not an authorization to execute a packet. `wide-native` performs the independent semantic verifier before ELF emission. Default narrow legacy import is unchanged and rejects unsupported pair opcodes rather than narrowing them.

## Tests

`python3 tests/r270/test_pair_return_ir32.py` exercises independent arithmetic oracles, recursion, mixed return types, forced baseline execution, uninitialized/malformed IR and deterministic mutations. The existing `tests/r242`–`tests/r269` remain part of the regression gate. Run: `./kru wide-native payload.ir32 output.elf` or the raw compiler with `--wide-native`; never invoke the default legacy import as if it supported the new contract.
