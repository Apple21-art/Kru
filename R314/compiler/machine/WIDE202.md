# R202 native Machine extensions

## Format

KRMAC178/KRMTYP78 record layout and witness format are unchanged. R202 extends
the accepted opcode set with two canonical **unary** conversions:

- 78 `float64u64`: destination tag=10 (f64 bit carrier), operand A tag=3
  (u64), operand B=0 and 32-bit immediate=0.
- 79 `truncu64`: destination tag=3 (u64), operand A tag=10 (f64 bit
  carrier), operand B=0 and 32-bit immediate=0.

Malformed records, wrong types, undefined uses and nonzero unused fields are
rejected before the executable is created. Existing 76/77 conversion
instructions remain stable.

## ABI and precise bounds

`float64u64` uses SSE2 and handles the unsigned top bit explicitly. The
normal environment uses round-to-nearest-even. `truncu64` accepts +0 and -0,
nonnegative finite values less than 2^64, and truncates toward zero; all
other inputs trap with code 101. The returned `u64` is carried in the native
Kru internal 64-bit scalar value slot, not a System V XMM return register.

## Debug metadata

The `--debug` switch is accepted as a third argument *after* the input and
output names (argc=4 for `kru-wide180`; argc=5 for `./kru wide-build`). The
unflagged image stays a sectionless, small static PIE. The debug form adds ELF
section headers and DWARF v2 source line, CU, function records, and symbol
tables. All debug metadata is outside the PT_LOAD file range; its section
header addresses are zero and its file offsets are explicit. This is an
opt-in inspectable debug foundation, not full variable-aware DWARF support.
