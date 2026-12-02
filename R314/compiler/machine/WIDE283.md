# Kru R283 — Native two-edge Machine CFG linker

**Experimental execution oracle. Not the default compiler, not general SSA-to-Machine lowering, not Kru v1.**

R283 connects the R280 verified predecessor PHI exporter, R279 parallel-copy
scheduler and R282 machine copy-block generator into a *real executable ELF*
with conditional predecessor dispatch, two distinct Machine PHI edge blocks,
relocated outgoing jumps, and one joined successor. The implementation is
`compiler/machine/tools/phi_cfg_link283.S`, an independently built,
Linux x86-64, syscall-only assembly executable. No C, LLVM, dynamic loader,
Python runtime, heap, or GC is involved in the production tool. Perl and
Python are used by the offline rebuild fixture and regression oracles.

## `KCFG283!` input format

Fixed **32-byte** little-endian header:

| Byte offset | Type | Purpose |
|---:|---|---|
| 0 | 8 bytes | ASCII magic `KCFG283!` |
| 8 | u32 | Version 1 |
| 12 | u32 | 1-based `condition_slot`, read before edge code |
| 16 | u32 | 1-based `observation_slot`, written as 8 bytes to stdout by linked ELF |
| 20 | u32 | `N`, typed spill-layout slot count (2..8194) |
| 24 | u32 | `A`, byte length of true-edge KMCF282 packet |
| 28 | u32 | `B`, byte length of false-edge KMCF282 packet |

Payload: `N` little-endian `u64` initial slot values, then `A` bytes of
R282 `KMCF282!` true-edge output, followed by `B` bytes for the false edge.
Each R282 packet must independently pass protocol, type, slot, full-x86-copy
encoding and trailer verification. The packets must describe different
predecessors of the same function/successor with identical typed layouts and
frame contracts. The last two layout entries are the R282 GPR/XMM scratch
slots; real SSA identities are unique, nonzero and exclude reserved IDs.
The native linker refuses malformed/budget-violating data (exit 64, empty
stdout); I/O errors exit 74. Its input is bounded at 1 MB, with up to 8194
slots, 8192 scheduled moves per packet, and two packets per mini-CFG.
The upstream KSED manifest itself has a total 4096-record budget.

## Generated ELF and exact relocation behavior

Produces a static **ELF64 ET_EXEC** executable, base `0x400000`, text entry
`0x401000`, one read+execute PT_LOAD, and a read+write/non-executable
`PT_GNU_STACK`. No writable-executable segment or dynamic loader. It reserves
an RBP-anchored aligned stack frame and initializes all slots from an embedded
read-only array. A conditional jump on the original condition-slot value
selects true/false edge blocks. Both selected R282 Machine blocks run their
preverified 64-bit copies in the shared spill frame. Each edge's `jmp rel32`
is *actually patched* to reach the common successor. The successor writes the
chosen raw 64-bit observation slot to stdout, then exits with status 0.
The R282 test-only RET trailer remains unreachable after relocation.

The link result's observable output can be tested against an independent
simultaneous-copy model, exercising true/false edge placement, critical-edge
redirection and full-bitness GPR/XMM transport. Initial SSA values are
explicitly supplied by the test packet; the inherited Kru function emitter
is **not** rewritten and does not feed its live definitions into this frame.
This is not a general-purpose ELF linker, a production Machine CFG pass or a
lifetime-aware register allocator. It is a bounded execution contract for
future direct SSA-to-Machine codegen work.

## Reproduction

```sh
sh tools/development/rebuild_r283.sh
python3 tests/r283/test_native_cfg_link.py
python3 tests/r283/test_generation_publisher.py
python3 tests/r283/test_shared_writer_lock.py
python3 tools/development/verify_tree.py
```

To create a genuine SSA-driven fixture, compile with `ssa-edge-native` to
produce KSED, then select **two different predecessor edges of the same
successor** using `kru-phi-machine`. The offline
`tools/development/r283_cfg_fixture.pl` constructs true/false input packets
from the compiler-produced source join, including typed SSA slot layout.

## Remaining v1 gates

The compiler must still construct complete Machine CFG blocks from SSA
instructions, map real SSA definitions and uses to machine locations,
perform ABI-aware GPR/XMM liveness and physical allocation with spills, and
splice PHI blocks into real function branches. Additional aggregate/FFI,
FP, ownership, DWARF, vectorization, CPU multiversioning, native bootstrap
and cross-generation QEMU tests remain unproved. Preserve the mature backend
and retirement gate until demonstrable behavioral replacement parity.
