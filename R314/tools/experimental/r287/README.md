# Kru R287: four-way native RHS allocation and exact pure-scalar dead-definition elimination

The optional `kru-ssa-machine-r287` is a standalone **native assembly**
executable, built with `as --64` and `ld` (no C, LLVM or Python at runtime).
It accepts the **unchanged** bounded `KCFG284!` v2 typed two-predecessor
Machine-SSA packet on standard input and writes an executable x86-64 ELF to
standard output. Invalid packets exit 64 without output.

* Integer RHS sources are assigned to RCX/RDX/R8/R9; scalar binary64
  RHS sources to XMM1/XMM2/XMM3/XMM4. A reverse next-use pass yields a
  bounded farthest-next-use eviction policy (maximum 4 candidates).
* Pure SSA definitions not transitively reachable from either the observable
  output or the active PHI edge's source values are omitted. The entire
  packet is still validated **before** any DCE or output generation.
* Previous last-use store-elision remains in place. Existing PHI machine
  blocks and critical-edge linkage are preserved, with conservative
  spill-backed values at CFG boundaries. No unproved register residency
  crosses branches or calls.
* Only the existing pure scalar instruction set is optimized. No calls,
  traps, volatile access, FFI, ownership effects, general loops, or arbitrary
  function CFGs are supported by this experimental emitter.
* Machine output uses SSE2 for scalar f64 and baseline x86-64 instructions
  for integer ALU, retaining older CPU compatibility without depending on
  AVX or any enhanced ISA.

The installed production `kru build` compiler, current versioned generation,
backend pins and legacy retirement gate are unchanged. R287 does not claim
full source-SSA-to-Machine lowering, call-aware regalloc, or Kru v1 parity.

From the extracted kit root:

```sh
sh tools/experimental/r287/run_regressions.sh
```

The emitted ELF contains a test-specific fixed two-predecessor CFG with
preinitialized values, typed SSA arithmetic, PHI machine transfers and
an eight-byte observed result. For packet format, see
`compiler/machine/WIDE284.md`.
