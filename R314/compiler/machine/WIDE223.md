# R223 — Native typed SSA value graph and opt-in SSA-proven builds

R223 is the first wide-source SSA value graph integrated into Kru's **production, freestanding x86-64 assembly-native compiler**. Its input is the already verified `KRMAC178`/`KRMTYP78` typed Machine IR produced from ordinary Kru source or read from a file. It is **not** a finished high-level semantic HIR or an SSA-lowering backend.

## Commands

```sh
./kru emit-ir example.kru example.krmach
./kru emit-ssa example.kru example.krssa
./kru emit-ssa example.krmach example-from-ir.krssa
./kru ssa-build example.kru example.elf

./kru-wide180 example.kru example.krssa --emit-ssa
./kru-wide180 example.kru example.elf --ssa-verify
./kru-wide180 example.kru example.elf --ssa-verify --baseline
```

`--emit-ssa` serializes the *verified, pre-optimizer* value graph. `--ssa-verify` constructs that same graph as an extra check before continuing to R222's original optimizer, register allocation, stack probing and ELF emitter. The original backend—not a graph-to-Machine-IR lowerer—still generates code, with byte-identical outputs on the regression fixtures. `--debug` is deliberately incompatible with these experimental new mode flags. The original `--check` and `--emit-ir` modes are unchanged.

A successful SSA export publishes a **nonexecutable** output file (`0644 & ~umask`) using the existing exclusive/no-symlink, close-checked publisher. Bad source, malformed typed Machine IR, incompatible options and resource exhaustion reject before publishing an output. Files are not overwritten.

## Construction algorithm

1. The production source frontend and typed Machine IR validator run as in R222. The R211 CFG worklist establishes reachability and every exact, reachable predecessor edge, and the must-definition verifier establishes that reads are defined on all executable paths.
2. A synthetic SSA definition is created for each incoming ABI argument and a distinct typed instruction node is created for each reachable Machine IR instruction. Control-flow-only nodes retain their opcode and original global record location but have destination register `65535` (none).
3. Operand uses are resolved to their reaching SSA definitions with sparse, version-stamped `(function-local record, virtual-register)` memoization. Reassignments are distinct definitions even when the original mutable virtual register number is reused.
4. A multi-predecessor join creates a typed phi node **before** following incoming edges. This supports cycles and loop-carried values. A provisional one-predecessor phi is also allowed when recursive resolution finds an in-progress query. Duplicate predecessor edges, where a conditional jump's taken target equals its fallthrough target, are coalesced.
5. Each phi edge records the **global predecessor instruction index** and the source SSA value. Each instruction-use edge records the original operand ordinal (including up to 16 call arguments, the syscall number and six kernel arguments, and the third operand of buffer operations). Edges are written in a deterministic order.
6. All SSA value references are range-checked during serialization; the independent development oracle additionally checks edge typing, predecessor sets, instruction operands, and symbolic reaching-definition sets through loops and joins.

SSA nodes and edges are not used for native register allocation or optimization in this release. Side effects are represented by ordered instruction nodes and source record references, **not** by a full memory SSA or effect-token discipline. Machine IR contains already-lowered ownership operations; R223 does not recreate high-level ownership HIR. Unreachable instruction records are omitted from the value graph.

## Binary `KRSSA223` format (little-endian)

Header (32 bytes):

| Offset | Type | Meaning |
| --- | --- | --- |
| 0 | 8 bytes | ASCII `KRSSA223` |
| 8 | u32 | version = 1 |
| 12 | u32 | function count |
| 16 | u32 | SSA node count, nodes numbered 1 through N |
| 20 | u32 | total edge count |
| 24 | u32 | function-directory offset = 32 |
| 28 | u32 | node-table offset = 32 + 16 × function count |

Each 16-byte function directory entry: `u32 original first record`, `u32 record count`, `u32 first SSA node ID`, `u32 SSA node count`. Functions' node ranges are contiguous and ordered by source function index.

Each 20-byte SSA node: `u8 kind`, `u8 opcode`, `u8 original scalar type tag`, `u8 reserved=0`, `u16 virtual-register ID`, `u16 function index`, `u32 global original record index`, `u32 first flattened edge index`, `u32 edge count`. Kinds: `1` = ABI parameter; `2` = reachable instruction; `3` = phi. Parameters have record `0xffffffff`, opcode 0, and no edges. Phi nodes have opcode 0. A control-flow-only instruction has virtual register `0xffff`, and its original record is retained for CFG reconstruction.

Each 8-byte edge: `u32 operand ordinal or global predecessor record (for phi)`, `u32 source SSA node ID (1-based)`. The edge table immediately follows the node table. Every node has one contiguous edge interval in this table. Exact length is `32 + 16F + 20N + 8E`; no trailing payload is currently present. Re-emit the original source/typed Machine IR separately if instruction immediates or literal contents are required.

## Resource and portability limits

Kru's preexisting limits still apply: up to 256 functions, 65,535 Machine records globally, 16,383 records per function, 16,384 tracked values, 16 arguments and a 4 MiB Machine IR input buffer. The SSA builder additionally caps nodes at **131,072**, edges at **524,288**, and sparse entry-value memo keys at **131,071 per function**. The graph must fit the 8 MiB output buffer. These bounds fail closed; they do not describe unrestricted SSA capacity. SSA workspaces are held in compiler BSS and are not copied into generated programs.

The exporter and compiled programs remain Linux x86-64 only, baseline SSE2, with no production dependency on Python, C, LLVM or libc. The independent `tests/r223/ssa_oracle.py` test uses Python but is **never executed by the compiler or CLI**.

## Verification

```sh
sh tests/r223/native_typed_ssa.sh
sh tools/development/rebuild_r223_native.sh
```

The focused suite checks typed/source SSA identity, deterministic output, all reachable operand edges, independent loop/phi reaching definitions, ownership and mixed SysV calls, floating-point and Linux I/O programs, safe publication, invalid inputs, exact R222 code-generation parity and a 5,300-assignment stress case. Reference comparison is against a separate untouched R222 binary.

## Still open for a unified full-language SSA compiler

A typed semantic AST/HIR, first-class control-flow block parameters and memory/effect SSA, ownership provenance in the HIR, optimization *on* the SSA graph, robust out-of-SSA lowering to Machine IR, generalized aggregate/foreign ABIs, unrestricted GPR/XMM allocation, full IEEE/libm semantics, and non-x86 backends. R223 is a tested foundation for that work, not a claim those systems exist.
