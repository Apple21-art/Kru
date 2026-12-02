# Kru R205 engineering report — native SysV scalar ABI and DWARF formal locations

**Parent:** independently extracted R204 archive. **Status:** tested Linux
x86-64 native compiler upgrade; **not** a finished general-purpose compiler.

## Architecture delivered

### 1. System V AMD64 scalar call boundaries

The compiler's typed Machine function signatures now classify parameters into
**two independent register banks**: integer/buffer/pointer/narrow scalar tags
use `RDI, RSI, RDX, RCX, R8, R9`; tag `f64` uses `XMM0..XMM7`. Values that
exhaust their corresponding bank are assigned 8-byte caller-stack slots **in
source argument order**. The outgoing stack is rounded to a 16-byte aligned
call-site allocation. This applies to direct calls, forward declarations,
recursion, and up to 16 signature arguments, including mixed integer/float
layouts.

`f64` results are now returned in `XMM0` and converted back to Kru's internal
64-bit IEEE-754 value carrier at call boundaries; other scalar results remain
in `RAX`. For non-floating functions, the emitted instruction sequences and
ordinary integer return convention are preserved. No SSE instruction beyond
baseline x86-64 SSE2 is required; no C runtime, LLVM or native linker is
invoked during production compilation.

**Important boundary:** this is a true SysV-style **scalar calling convention
for Kru-generated functions**, not a complete FFI implementation. The output
is a freestanding Linux PIE, not a linkable object/library; the compiler has
no ELF external-symbol relocations, no C varargs, no vector types, no
aggregate splitting, and no cross-architecture ABI classification. `buffer`
remains an opaque pointer-like handle, not a C-compatible ownership model.

### 2. DWARF2 parameter locations

`--debug` now emits `DW_AT_location` on function formal parameters with a
`DW_FORM_block1` expression `DW_OP_breg6(RBP) + SLEB displacement`. Real
source formal names and parameter types remain intact; raw Machine packets
still use synthetic names. This works with GPR/XMM/stack arguments: on entry
each is copied into its own frame slot, and its displacement is recorded per
function and parameter after final spill-slot compaction.

To avoid stale debugger locations, **debug mode deliberately retains unique
Machine value frame slots** rather than coloring and recycling them. It also
prevents argument register promotion. Debug builds therefore may have larger
stack frames and somewhat slower code; optimized non-debug builds retain the
R194–R199 allocator. Locations refer to the function body **after its
prologue**; full instruction-range location lists, lexical locals, inline
frames, and unwinding CFI are not yet implemented.

### 3. Production/native source files

- `compiler/machine/wide205_sysv_float_abi.S`: argument class planning,
  XMM/GPR/stack ingress/egress, and debugger formal displacement mapping.
- `compiler/machine/wide179.S`: function calling and return integration.
- `compiler/machine/wide194_slots.S`, `wide195_gpr.S`: stable debug frames.
- `compiler/machine/wide202_debug.S`: standard DWARF location expressions.
- `tests/r205/sysv_float_and_dwarf_locations.sh`: ABI/type/stack/recursion/
  NaN/DWARF/BMI baseline regression gates and varied argument configurations.
- `tools/development/rebuild_r205_native.sh`: native rebuild plus full
  inherited and new tests.

## Verification performed

`sh tools/development/rebuild_r205_native.sh` regenerates the native compiler
from GNU `as`/`ld` in a **development-only rebuild step**, updates the native
SHA-256 pin and public CLI, then runs the R205 tests and the inherited R204
through R180 native tests and Kru bootstrap. Production compilation only
executes the native binaries.

The R205 suite passed **64 checks** across normal, debug, baseline and
combined build modes, interleaved register/stack formals, all 16 f64 return
positions, recursive mixed-type calls, signed-zero and NaN bit-pattern
roundtrips, invalid argument-type rejection, and emitted DWARF locations.
The inherited full native suite including the R202 independent x87/SSE2
rounding comparisons and the R193 5-GiB sparse mapping passed.

A single historical assertion in `tests/r203/native_cpu_dispatch.sh` required
**byte-identical** output to R202 for a program with floating-function calls.
That assertion is no longer valid because this release intentionally changes
the floating call ABI. With `KRU_ABI_SYSV=1` (set by the R205 rebuild script),
that particular assertion checks its unchanged semantic exit status instead.
The separate integer-only binary identity check is still enforced. The
historical test's previous mode is preserved when the environment flag is
unset.

## Not implemented or verified

This release does **not** implement full-language unified HIR/SSA, general
register allocation/spilling across arbitrary live ranges, ownership-aware
buffer reclamation, general aggregate/classified FFI ABI, full IEEE-754
language semantics, DWARF lexical variable ranges, actual shared-library
linking, AArch64, or portable cross-generation QEMU testing. Files are
SHA-256 integrity checked but not authenticated with a signature. These
systems remain independent substantial engineering requirements.
