# Kru R203 engineering report — integrated native CPU dispatch and DWARF types

Release date: 2026-11-13. Parent: independently extracted R202 native working
kit. Experimental Linux x86-64 compiler; not the completed generalized Kru
specification.

## Delivered in the actual compiled native toolchain

1. Source and typed Machine support for `popcnt32`, `popcnt64`, `ctz32` and
   `ctz64`. The verifier checks operand and output types and rejects malformed
   records without creating an output image. The dead-value optimizer knows
   these are unary operations.
2. x86-64 machine-code emission with two feature-gated hardware paths:
   POPCNT (CPUID leaf1 ECX[23]) and BMI1 TZCNT (leaf7 EBX[3]). Portable SWAR
   and BSF implementations run when those feature bits are absent. Zero input
   returns operand width for both CTZ operations.
3. The optional `--baseline` compilation mode, supported by the native
   `kru-wide180` executable and forwarded through `./kru wide-build`, omits
   CPUID, POPCNT and TZCNT from emitted code. Options `--baseline --debug`
   or `--debug --baseline` can both be used.
4. Source-position/function DWARF from R202 expanded with ten Machine base
   types, typed return metadata and formal argument DIEs. Argument debug
   names are synthesized `arg_N`, not the user's source parameter names.
5. Rebuilt native compiler, public CLI and native bootstrap pins. Source,
   differential tests, negative typed packet tests and inherited regression
   suites ship inside the archive.

## Verification carried out locally

- R203 focused tests: **49 checks passed**, including 256-round reference
  bit-count stress in both automatic and forced-baseline forms, option
  rejection, raw typed Machine cases, source type errors, DWARF type decoding
  and byte-for-byte R202 compatibility for two legacy source fixtures.
- R202 debug/conversion: 52 checks; independent x87/SSE2 rounding: 2,048
  integer values across 64 Kru executable programs.
- R201 global immutable facts, signed conversions and malformed packets:
  all passed. R200 strength/trap: 532 checks.
- Inherited R199/R198/R197/R196/R195/R194 register/optimization suites;
  R193 large-memory (including optional sparse 5 GiB mapping), R192 pooling,
  R191 views, R190 bulk buffers, R189 f64/buffer, R182 compiler optimizer,
  R184 fallback and R185 multifunction suites: all passed.
- Compiler and public CLI baseline ISA scans passed. The native bootstrap
  gate passed, including regeneration/fixed-point/pinned image checks.
- Source and test rebuild: `sh tools/development/rebuild_r203_native.sh`.

All results are limited to this execution environment. They are not proof
of general language correctness, all input safety, compiler performance or
cross-generation operation. The runtime CPUID probe is once **per function
invocation**; small call-heavy workloads may be slower than baseline code.

## Remaining architectural work — explicitly *not* implemented here

- Unified full-language typed HIR and dominance-correct SSA with phi/block
  parameters, out-of-SSA lowering, a complete CFG verifier and pass ordering.
- Global, unbounded register allocation with live ranges, coalescing,
  rematerialization and full integer/float spill support.
- Provenance and ownership semantics, borrow/reclaim rules, general stack-
  and heap-lifetime management and safe zero-copy descriptor reclamation.
- Aggregate layouts, object return/argument classification, complete
  System V FFI and struct/slice/enum ABI interoperability.
- IEEE-754 semantics throughout the frontend, optimization and backend,
  including rounding controls, exception policy and all casts.
- DWARF variable locations, scope/inline records, robust error recovery,
  OS-independent relocatable objects, more CPU targets, AArch64 and
  optimized source-driven CPU multiversioning beyond these four bit ops.
- Real QEMU or older-CPU execution. QEMU was unavailable in this environment.

The archive is an incremental but *multi-track* verified native release,
not a finished Kru compiler. A SHA-256 integrity manifest demonstrates
local archive consistency; it is not a cryptographically signed release.
