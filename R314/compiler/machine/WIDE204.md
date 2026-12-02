# R204 native CPU dispatch and debug metadata

R204 is assembled directly into `kru-wide180`; no C, Python or LLVM component is
invoked by the production compiler or generated executables. The existing
verified 12-byte Machine opcode format is unchanged.

## One CPU detection per *process*, not per function

After dead-code pruning, `r204_scan_features` detects live typed Machine
opcodes 80..83. If any exist and `--baseline` is not requested, `_start`
emits three safe CPUID queries (leaf 1, basic-max, optional leaf 7). The
resulting POPCNT ECX[23] and BMI1 EBX[3] bits are written to two u32 slots in
an independent ELF64 `PT_LOAD` with `p_flags=RW`, `p_filesz=0`, `p_memsz=8`,
and a page-aligned virtual address beyond the RX text segment. Its page is
supplied zero-filled by Linux, using no additional payload bytes or toolchain
runtime library. Generated functions use RIP-relative bit tests against the
read-only-after-initialization cache; the CPU-specific instruction is reached
only if the corresponding bit is set. The baseline path uses the original
portable SWAR/BSF code, including CTZ(0) returning 32 or 64 as appropriate.

There is no CPU probe or extra load segment in `--baseline` builds or in
programs without live feature-gated operations. `--debug` remains compatible.
This feature is Linux-specific at the ELF layout level; it has not been
cross-tested on older CPUs or emulated vendors via QEMU.

## DWARF source parameter names

During source signature scanning, the native frontend copies each formal name
into a per-function/per-argument table before its input buffer is repurposed
for the Machine packet. Identifiers are already validated at <=127 bytes.
`--debug` now serializes those exact names into `DW_TAG_formal_parameter` DIEs.
Raw typed Machine inputs do not contain names and keep `arg_N`. The DWARF
parameters have types but **not** reliable variable locations, so debugger
value inspection is not claimed.

## ABI and safety constraints

The internal scalar ABI still passes f64 in integer-carrier bits rather than
normal System V floating argument registers. R204 does not implement aggregate
ABI classification, FFI, ownership/reclamation, or unified SSA. Optional
feature words reside in writable memory (separate from executable RX text),
not an immutable constant. The RX segment and RW page are separated at a page
boundary with Linux ELF segment alignment preserved.
