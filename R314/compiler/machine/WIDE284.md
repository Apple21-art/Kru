# Kru R284 — Experimental typed SSA Machine-block instructions

**Status:** native x86-64 syscall-only executable-CFG development tool, not the default compiler or a complete SSA-to-Machine replacement.

R283 proved that two predecessor-specific verified PHI blocks could be linked into an executable CFG. R284 introduces **real typed scalar SSA definitions and use instructions** before those transfers. The opt-in `kru-ssa-machine` accepts a bounded explicit Machine-SSA packet, validates all input before emitting an ELF, inserts integer or SSE2 `f64` instructions on each branch, executes the already verified R282 PHI code and patches both branches to the common successor. The R281 compiler/CLI and inherited `kru-phi-cfg-link` remain independently available.

## `KCFG284!` v2 input

40-byte little-endian header:

| Offset | Type | Meaning |
|---:|---|---|
| 0 | bytes[8] | `KCFG284!` |
| 8 | u32 | Version = 2 |
| 12 | u32 | Pre-branch condition slot (1-based) |
| 16 | u32 | Successor observation slot (1-based) |
| 20 | u32 | Number of typed SSA spill-layout slots, including R282 scratch |
| 24 | u32 | Full true-edge R282 packet byte count |
| 28 | u32 | Full false-edge R282 packet byte count |
| 32 | u32 | True-predecessor SSA scalar operation count (0..256) |
| 36 | u32 | False-predecessor SSA scalar operation count (0..256) |

Payload: `slot_count` raw little-endian `u64` initialization values; `true_count` 16-byte scalar operation records; `false_count` 16-byte operation records; complete `KMCF282!` true-edge packet; complete `KMCF282!` false-edge packet.

Each 16-byte operation is **four u32 values**: opcode, destination slot, left source slot, right source slot. All locations are 1-based indices into the *verified and unique SSA32-ID layout* carried by both original `KMCF282!` packets. The slots are not 16-bit IR IDs or encoded hardware registers. All scalar result IDs must have a single definition; they cannot redefine the pre-branch condition or an R282 PHI destination. Sources created by an operation are usable only once defined on the currently selected predecessor, and PHI sources are independently rechecked against that branch's defined values. Cross-branch data leakage, type-bank mismatches, duplicate destinations, use-before-definition, invalid source/destination slot, malformed packet and budget overflow fail with exit 64 and **no ELF bytes**.

| Opcode | Typed operation | Machine operation |
|---:|---|---|
| 1 | Bit-preserving scalar copy | RAX load/store (either register bank's 64-bit raw bits) |
| 2 | 64-bit integer add | `add` |
| 3 | 64-bit integer subtract | `sub` |
| 4 | 64-bit integer XOR | `xor` |
| 5 | 64-bit integer AND | `and` |
| 6 | 64-bit integer OR | `or` |
| 7 | 64-bit integer low multiply | `imul` modulo 2^64 |
| 8 | `f64` addition | `addsd` |
| 9 | `f64` subtraction | `subsd` |
| 10 | `f64` multiplication | `mulsd` |
| 11 | `f64` division | `divsd` |

Opcode 1 requires `rhs=0`; all other opcodes require typed, nonzero operands. Integer operations require bank 1, SSE2 `f64` arithmetic requires bank 2. Floating-point source copies are raw-bit preserving; no `f32`, aggregates, memory ownership operations, general calls, exceptions or vector types are implemented in this tool. It targets the baseline SSE2 of x86-64; this is not AVX-only or adaptive production codegen.

## Machine blocks and register assignment

Both predecessor blocks are emitted as executable machine code **before** their R282 edge-specific copy blocks. Control-flow selection occurs before either block. Every SSA definition is committed to an 8-byte RBP-relative spill slot, so values survive swaps, branches and independently verified PHI transfers. Integer operations use RAX/RCX; floating-point arithmetic uses XMM0/XMM1. Consecutive operations reuse the immediately preceding scalar result in RAX or XMM0 when the next operation's left source is exactly that SSA definition and register bank matches. Each branch starts with a fresh cache identity. No result is assumed live in a register across the successor or calls.

This is a **correct bounded local physical register strategy with explicit spills**, not the required general lifetime/interference-based allocator. It does not yet map all live SSA values to allocatable GPR/XMM registers, resolve call-clobber interference, or remove spills for full programs. PHI packet input still comes from the existing `ssa-edge-native` proof; **the scalar instruction records are explicit machine input** and are **not yet exported from Kru source SSA**. Thus this is genuine executable Machine instruction lowering, but not a source-to-whole-function backend. No claim of feature/semantic parity or v1 readiness is implied.

The generated ELF is a syscall-only static ET_EXEC with an RX load segment and a non-executable stack. It prints the raw 64-bit observation slot and exits 0. The native tool requires no C, Python or LLVM runtime. Python and Perl are used only by offline fixtures, tests and the release build.

## Rebuild, execute and verify

```sh
sh tools/development/rebuild_r284.sh
python3 tests/r284/test_native_ssa_machine.py
python3 tests/r284/test_generation_publisher.py
python3 tests/r284/test_shared_writer_lock.py
python3 tools/development/verify_tree.py
```

`tools/development/r284_ssa_fixture.pl` converts the existing source-derived R283 CFG fixture into a v2 packet that computes both PHI sources with native instructions (`100+11=111` and `111*2=222`) **before** R282 PHI transfers. This fixture is built and executed for both branches as a *stop-ship gate* before each R284 generation publication.

**Still blocking the real replacement:** export complete SSA op/effect streams directly from Kru's typed frontend, lower arbitrary Machine basic blocks and calls, implement interference- and ABI-aware general register allocation/spilling, protect ownership semantics and floating-point ABI, verify DWARF and CPU dispatch, achieve bootstrap and QEMU parity, and only then consider retiring the mature IR32 production emitter.
