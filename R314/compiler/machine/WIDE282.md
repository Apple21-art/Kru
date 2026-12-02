# Kru R282 — Native spill-backed PHI Machine edge blocks

**Status:** experimental native machine-block generator. Not integrated with the production function emitter; not complete register allocation or full SSA-to-Machine lowering.

## Dataflow and usage

```sh
sh tools/development/rebuild_r282.sh
./.kru-current/kru ssa-edge-native source.kru output.elf > edges.ksed
./.kru-current/kru-phi-machine 0 < edges.ksed > edge-0.kmcf
python3 tools/development/inspect_r282_machine.py edge-0.kmcf
python3 tests/r282/test_native_phi_machine.py
```

The input is exactly the validated `KSED280!` wire format (v1), and the one CLI argument is the zero-based index of an edge record (0..4095). The new native executable reuses the existing native R279 parallel-copy scheduling algorithm and R280's complete-manifest validation. It selects all moves on the same `(function, predecessor, successor, split-id)` edge. It emits only after validating and scheduling the entire bounded input; malformed input exits 64 with empty stdout. I/O errors exit 74.

### `KMCF282!` output packet (little-endian, v1)

Fixed 48-byte header:

| Offset | Type | Meaning |
|---:|---|---|
| 0 | byte[8] | `KMCF282!` |
| 8 | u32 | protocol version 1 |
| 12 | u32 | function index |
| 16 | u32 | predecessor record ordinal |
| 20 | u32 | successor record ordinal |
| 24 | u32 | synthetic critical split ID from R280 (zero means none) |
| 28 | u32 | block kind: 1 = critical split requested; 2 = virtual edge block |
| 32 | u32 | layout entries (`N`), including two scratch locations |
| 36 | u32 | sequential scheduled moves (`M`) |
| 40 | u32 | required frame bytes, rounded up to 16-byte alignment |
| 44 | u32 | generated x86-64 edge-block byte count (`C`) |

Then `N * { u32 SSA_identity, u32 bank }`, `M * { u32 dst_slot, u32 src_slot, u32 bank }`, and `C` bytes of native x86-64 instructions. Slot indices are **1-based**, `RBP - 8*slot_index` after reserving the declared frame. Scratch layout entries are `{0xfffffffe,1}` and `{0xfffffffd,2}` in that order. Bank 1 is GPR-compatible scalar, bank 2 is f64/XMM-compatible scalar. The machine-copy encoding transports all 64 bits as raw data through a saved general register; it never performs floating-point arithmetic or modifies XMM registers.

Every SSA identity from *all* KSED records of the selected function is assigned a dense, typed slot on first appearance (record order, destination before source). This makes the mapping stable across independent selections of that function's PHI edges. At most 4096 input edge records, 8192 distinct identities and 8192 scheduled moves are supported; overflow fails closed. SSA identities remain full 32-bit keys and are not narrowed to 16 bits.

### Generated machine code and relocation contract

Each Machine edge fragment contains:

```asm
push r11
; for each R279 ordered move
mov  r11, qword ptr [rbp - 8*src_slot]
mov  qword ptr [rbp - 8*dst_slot], r11
pop r11
jmp rel32_placeholder_to_successor
ret  ; test-only path when the placeholder remains zero
```

A slot displacement in [-128, -8] uses the shorter `disp8` encoding; others use `disp32`. The `jmp` is the final 6 bytes: opcode `E9`, four **zero** displacement bytes and a trailing `C3`. Its `rel32` must be patched by the future Machine-CFG linker: relative displacement starts at `code_base + C - 5`. The test-only trailing `ret` permits isolated execution of an unpatched block in the offline semantic oracle. **Do not treat an unpatched block as a production CFG branch**.

The code preserves the original `R11` value using push/pop and does not change flags. The caller must provide a valid `RBP`-anchored stack frame large enough for every declared slot. All PHI values are **conservatively spill-backed** here. There is no lifetime-aware physical allocation; this is a correct fallback representation for edge transfers, not a general-purpose GPR/XMM allocator.

A nonzero split ID and predecessor/successor ordinals specify where a critical-edge transfer needs to be placed. R282 does **not** rewrite the original predecessor's branch target, lay out a successor block, patch the jump relocation, or arrange to define every SSA value in its spill slot. Consequently, the `ssa-edge-native` ELF is still produced by the inherited IR32 emitter. This tool is a real machine-code PHI *fragment* emitter, not a replacement for complete function code generation.

## Verification

`tests/r282/test_native_phi_machine.py` checks the packet and every x86 instruction encoding, then executes emitted fragments in separate executable mappings with isolated stack-frame storage. It compares all non-scratch slots with independent simultaneous-copy semantics, including swaps, disjoint and mixed-bank cycles, full-u32 SSA IDs, 4096-copy stress, and `ssa-edge-native` manifests obtained from real programs. The separate 2,000-case malformed-input corpus observed no native crashes or partial output on invalid packets. The inherited R279 and R280 oracles are also run. All five generation executables are built from native assembly, linked without a dynamic interpreter, and verified through the versioned release publisher. Python is offline test/inspection only.

**Remaining v1 gates:** full Machine CFG reconstruction and actual critical-edge rewriting, SSA definition/use rewriting to the new spill/physical locations, physical GPR/XMM allocation with splitting and spilling, ABI call clobber preservation, aggregate/FP/ownership coverage, DWARF, native bootstrap and cross-generation/QEMU parity. Keep the production backend and legacy retirement gate intact until those capabilities prove parity.
