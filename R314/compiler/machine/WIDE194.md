# R194 Machine frame-slot coloring (native x86-64, experimental)

This release adds an actual native assembly stack-frame allocator pass to the
R179/R193 wide backend. This is **not** an SSA implementation or a physical
GPR allocator. The raw KRMAC178/KRMTYP78 format and source API are unchanged.

## Exact algorithm

- The existing verifier, width checker, optimizer and unreachable/dead-record
  pruner run first. Each function reserves a unique temporary slot for each
  referenced 16-bit virtual value ID, as before.
- `r194_color_stack` walks surviving records and computes conservative
  [first, last] source-order mention intervals. It visits destination, two
  base operand fields and explicit call-argument ranges. Every formal starts
  at function entry. Overcounted phantom operands can only reduce savings.
- For every backward edge (`JMP` or `BRZ`), its [target, source] range is
  recorded. Each interval that intersects that range is extended to cover
  its entirety, repeating until no intervals change. This protects values
  needed across a loop backedge, including nested and overlapping loops.
  Forward edges are conservatively covered by intervals in source order.
- Physical 8-byte frame locations are assigned greedily in first-mention
  order. A slot is reused only when its prior inclusive interval ends
  **strictly before** the next interval begins. 16-byte SysV alignment is
  preserved by the existing function prologue. All call and return handling,
  runtime buffer data, error behavior and memory effects remain unchanged.
- The original unique mapping is kept if closure exceeds 16 rounds, if
  edge-count exceeds 4095, or if `edge_count * mapped_ids > 1,000,000`.
  No source program is rejected solely because coloring is too expensive.

The pass is implemented entirely in `wide194_slots.S` and included from
`wide179.S`. It runs in the production assembly-native compiler, not in a
library, a Python postprocessor, or a wrapper script.

## Limits

This is a stack coloring pass, not register allocation to RAX/RCX/RDX or
multiple real CPU registers. The compiler still primarily loads operands
from memory and writes results to memory. It does not provide full SSA,
loop phi insertion, ABI handling for structs/unions/arrays, debug locations,
interprocedural escape analysis, automatic CPU multiversioning, or automatic
ownership-based cleanup.

## Rebuild and verify

`sh tools/development/rebuild_r194_native.sh`

`KRU_R193_REF=/path/to/R193/kru-wide180 sh tests/r194/native_stack_coloring.sh`

The optional reference compares actual exit status, stdout, and a loop
fixture against the previous compiled backend. The standard suite is
standalone and checks expected results without a reference.
