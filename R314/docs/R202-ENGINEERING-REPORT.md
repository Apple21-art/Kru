# Kru R202 — Integrated native debugging and unsigned numeric conversions

13 November 2026 · Linux x86-64 experimental native compiler kit. Based on an
unmodified R201 release, not a redesign or replacement of the compiler.

## Implemented in the actual assembly-native compiler

### 1. Opt-in symbol and DWARF debug information

`./kru wide-build INPUT.kru OUTPUT.elf --debug` (or directly
`./kru-wide180 INPUT.kru OUTPUT.elf --debug`) now creates an ELF64 file with:

- `.text` and `.rodata` ELF section headers corresponding to the emitted code.
- `.strtab` and `.symtab` with `_start` and source function names (or ordinal
  `fn_N` names for raw typed Machine input).
- DWARF v2 `.debug_line` with per-generated-record source line observations.
- DWARF v2 `.debug_info` / `.debug_abbrev` with compile-unit and subprogram DIEs
  and addresses. A correct function-start line row is emitted so debugger
  lookups do not inherit the previous function's final line.

`readelf -s`, `readelf --debug-dump=info`, `readelf
--debug-dump=decodedline`, and `addr2line -f -e ...` were verified on
multi-function programs. R202 attaches metadata **after** instruction emission
and relocations. Non-debug builds remain metadata-free with the same generated
ELF bytes in differential fixtures. Debug sections are not in the executable
`PT_LOAD`, so debug information is never loaded or executed as instructions.
The debug flag is deliberately explicit so builds remain small and don't
inadvertently distribute source paths.

Scope limits: line mappings are approximate statement-emission points, not a
perfect mapping of every instruction after optimization. There is no DWARF
variable-location tracking, type DIE graph, unwind/CFI, inlining metadata,
C ABI debug interoperability, or comprehensive debugger qualification.

### 2. Native checked u64 / binary64 conversion

Two typed Machine instructions and their source operations were added:

| Opcode | Kru syntax | Types | Semantics |
|---|---|---|---|
| 78 | `float64u64(x)` | `u64 -> f64` | Baseline SSE2; unsigned high bit handled by half-width sticky-bit conversion; tests cover default MXCSR round-to-nearest-even |
| 79 | `truncu64(x)` | `f64 -> u64` | Truncation toward zero; traps with exit 101 for negative inputs other than -0, NaNs, infinities, or values >= 2^64 |

Both instructions are accepted only with correct operand and result tags.
The source frontend, opcode-shape verifier, type verifier, definite-assignment
verifier, optimizer-use accounting, and native x86-64 emitter were updated.
The previously missing unary accounting for 76/77 in the R182 pruning pass was
also corrected. This is the **internal** Kru bit-carrying calling convention,
not the external System V floating-point ABI. No AVX, C, LLVM, or Python is
needed for production compilation.

Rounding behavior is qualified for ordinary Linux x86-64 default RN-even MXCSR;
other floating-point control modes and complete IEEE/fenv semantics are not
certified. The conversion rejects all strictly negative finite inputs,
including -0.5 (even though truncation would mathematically produce zero).

### 3. Independent verification

`sh tools/development/rebuild_r202_native.sh` runs a new cross-subsystem suite,
a deterministic x87-vs-SSE2 u64/f64 reference test and the inherited R201 and
earlier native release gates.

- 52 new focused checks for conversion boundaries, type rejection, named
  symbols, source location resolution, raw packet rejection, and R201
  codegen-byte compatibility.
- 2,048 deterministic pseudo-random u64 values: all native Kru SSE2 conversions
  matched an independent 80-bit x87 assembler reference after rounding to
  binary64; 64 separately compiled Kru test programs passed.
- R201 immutable optimizer (194), signed i64/f64 (35), and typed raw IR (6)
  tests passed.
- R200 (532), R199 (109), R198 (91), R197 (130), R196 (164),
  R195 (107), R194 (71), R193 including 5 GiB (75), R192, R191, R190, R189,
  R182 optimizer, R184 fallback, R185 function coverage and native bootstrap
  passed. Baseline ISA mnemonic checks passed for both public binaries.

This release is a tested improvement, **not the entire finished Kru compiler**.

## Architectural blockers still open

- Unified, full-language typed HIR/SSA with PHI/block parameters and dominance
  reconstruction. The older narrow HIR/SSA and wide typed Machine remain
  separate and have distinct coverage and limits.
- General global register allocation: arbitrary live intervals, fixed-register
  constraints, spill/split/reload/coalescing strategy across all calls and
  aggregate/memory results.
- Ownership system, escaping-borrow analysis, deterministic reclamation and
  buffer-view lifetime enforcement. Existing mmap-backed buffers and pooled
  views do not have a safe release operation.
- General aggregate layout/classification, stable public FFI ABI, interoperable
  arguments/returns and external-symbol linkage.
- Full floating-point and integer conversion matrix, decimal literals,
  exception environment, IEEE strict/fast profiles, vectorization.
- DWARF variables/types/CFI, reliable source-level stepping with optimizer
  passes, compiler-produced crash reports and unwind infrastructure.
- Automatic source-level CPU multiversioning, universal x86 vendor/generation
  testing via QEMU, other operating systems and ARM backends.

No run here demonstrated a finished generalized compiler or cross-generation
QEMU certification; those would be misleading claims.
