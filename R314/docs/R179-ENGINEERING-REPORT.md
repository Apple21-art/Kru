# Kru R179 — True assembly-native wide Machine backend

12 November 2026 · Linux x86-64 · Experimental release

## Release scope

R178's optional *Python* wide-to-narrow bridge was **not** the requested
native implementation. R179 introduces a new standalone, handwritten x86-64
assembly compiler that consumes `KRMAC178` 16-bit virtual register IDs and
emits native executable bytes directly. `./kru wide-build` dispatches to the
new executable and verifies its binary hash first. **No Python or other
language runtime participates in compilation.**

The new backend uses dense typed stack slots rather than R178's re-coloring to
an 8-bit bank. That permits more than 254 simultaneously live values. It is a
correctness-first lowering strategy, not yet a competitive optimized allocator.
It also includes a native CFG definite-assignment verifier, scalar type
witness checks, canonical call staging checks and checked arithmetic traps.
The emitted ELF is PIE with an RX code segment and NX stack.

## Focused release evidence

All fixtures below were assembled from first-party `.S` byte descriptions.
They were compiled via the **actual native** `kru wide-build` command, executed
on Linux, and checked against their predetermined process exit codes.

| Test | Result |
| --- | --- |
| 255 simultaneous live values | executable exit 128 |
| Sixteen scalar parameters | executable exit 136 |
| Backward branch / loop | executable exit 190 |
| Assigned-on-both-branches join | executable exit 9 |
| Unassigned-on-one-branch join | rejected, compiler exit 2 |
| Highest 16-bit register ID (65,534) | executable exit 123 |
| Binary64 SSE2 bit-carrier operations | executable exit 2 |
| Full-range unsigned division | executable exit 255 |
| Signed division overflow | executable trap status 101 |
| Division by zero | executable trap status 101 |
| Invalid type/opcode packet | rejected, compiler exit 2 |
| Normal `.kru` build versus fast-build | identical native output, exit 7 |
| Native bootstrap and full bootstrap | passed after CLI pin refresh |

The 255-live fixture emits a 9,212-byte ELF. The 65,534-index fixture emits a
322-byte ELF, demonstrating dense stack allocation. The stand-alone native
wide backend is 13,024 bytes; the public CLI is 35,808 bytes. Sizes describe
specific shipped binaries and fixtures, **not** an established performance
advantage. Native execution was checked; no broad throughput benchmark was
conducted. Full historical test inventory was **not** rerun.

## Limits and honest distinction

**R179 is not full, end-to-end wide-register support for `.kru` source.** Its
native `wide-build` frontend takes already-serialized wide Machine IR. The
original source/HIR, SSA and optimizing stages still use 8-bit virtual IDs and
retain the old source-function limit. These stages require a coordinated
versioned format migration before source programs can exploit 16-bit value IDs.
General aggregate ABI, memory SSA, first-class source pointers/arrays/f64 and
optimized wide physical-register allocation are also not delivered.

Other bounds: 256 functions, 511 records per function, 65,535 total records,
65,535 register witness slots per function, at most 16 scalar call arguments,
4 MiB input, up to 8 MiB output, supported scalar opcodes only. Malformed
records and unsupported paths fail closed. The backend's stack-first strategy
can increase code size, stack use and generated runtime. No speed/size win over
mature optimized compilers is asserted.

## Minimal-cost native follow-on

1. Migrate typed source HIR and SSA ID fields to the exact same 16-bit value
   space with explicit version tags, and preserve byte-ID stage playback for
   legacy images only. Eliminate a double conversion path.
2. Extend the existing SSA optimizer's def-use and phi handling to wide IDs,
   then lower directly to native `KRMAC178` with independent differential and
   physical-transfer validation.
3. Replace stack-first emission with a compact hybrid allocator, keeping a
   guaranteed spill path and a fast bounded path for small functions.
4. Keep ELF bytes, build latency, peak memory, runtime, correctness and archive
   footprint as separate metrics. Optimize broad workloads only after legal
   source-to-native wide support is reproducible.

The authoritative interface description is `compiler/machine/WIDE179.md`.
Source and assembly-based fixtures are in `compiler/machine/` and
`tests/r179/`. The SHA256 manifest provides corruption detection, not
publisher authentication.
