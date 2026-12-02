# Kru R195 — real x86-64 register locations, compact spill frame

12 November 2026 · native Linux x86-64 experimental release

## Result

R195 continues from R194 without replacing the frontend, typed Machine
verifier, optimizer, 64-bit buffers or pooling. It adds a native, bounded
GPR allocation and eliminates stack homes for promoted values. Three
independent callee-saved physical GPRs (`RBX`, `R14`, `R15`) can hold selected
colored Machine locations. Ordinary values continue to use the R194
control-flow-aware frame coloring and a compact spill layout.

This code is implemented in x86-64 assembly, and Kru's production
source-to-ELF path still invokes no Python, C compiler, LLVM, host assembler
or system linker. Rebuilding **the compiler binary itself** uses GNU `as`
/ `ld` and the existing pin machinery as development tools.

## Implementation details

`wide195_gpr.S` runs after R194 stack coloring. It counts operand mentions,
adds a cheap 16x hot-loop weighting through a difference sweep over R194
backedge intervals, and selects at most three highest-scoring physical frame
colors with score >=8. Promoted slots remain identified by their original
color but no longer take up stack slots. Remaining slots receive a dense
compact frame index; ABI callee-save homes are placed below the compacted
spill frame, outside parameter homes. Function prologues save only the chosen
GPRs, and each emitted return restores them without touching `RAX`.

The location decision affects all native `RAX`/`RCX` loads, stores, and
third-operand `RDX` loads. Call argument setup, recursion, branches, loops,
I/O and memory operations preserve the chosen registers. The generated code
uses only baseline x86-64 GPR instructions. No runtime memory allocations,
helper ABI or source syntax were introduced by this pass.

## Measured output

A repeated four-argument arithmetic function with 85 repeated additions
compiled to 7,177 bytes under the extracted R194 compiler and 5,193 bytes
under the R195 compiler, a 27.6% size decrease in that exact fixture.
Exit codes and stdout matched. A separate 20-million-iteration loop program
compiled to 846 versus 834 bytes and returned the same status (240). In a
small three-run timing sample, both completed in about 0.04–0.05 seconds;
this is **not evidence of a statistically established runtime speedup**.

## Verification

- 211 targeted R195 assertions and R194 reference comparisons, including
  all three allocated GPRs, recursion, 16-argument calls, call-live loop
  values, bounds traps and zero-copy views.
- R194 lifetime frame test: 71 checks passed.
- R193 large-memory tests and raw typed Machine validation.
- R192 pooled descriptors and R191 zero-copy views.
- R190 buffer bulk I/O and R189 f64/memory regression tests.
- R188 narrow integer and stdin tests.
- R182 optimizer and Machine verifier; R183 growth/CFG; R184 automatic
  fallback; R185 multifunction; R180 wide-source tests.

The R194 reference binary is read directly from its separate archived
release, not rebuilt from the modified R195 source. Individual checks and
results are reproducible using the included scripts. Checks outside this
report's actual executed list are not implied.

## Outstanding blockers

This does not finish Kru. Remaining architectural projects include complete
wide HIR/SSA and phi/block-param lowering; unbounded register allocation
with spills and cross-class constraints; general aggregate, FFI and function
ABIs; explicit ownership/borrow lifetimes and reclamation; complete IEEE
floating-point semantics; general cross-function/source optimizer; debug
symbols; native CPU-feature multiversioning; porting to additional targets;
and full conformance and hardware/QEMU matrix validation. 1 TiB heap mapping
and CPU-model emulation are **not** certified by this release. Signed hash
manifests are not provided; plain SHA-256 manifests establish integrity
against their own included metadata, not provenance.

The optional `tests/r195/qemu_cpu_matrix.sh` reproduces a generated-output
comparison on QEMU `qemu64`, `phenom`, `Nehalem`, `Haswell` and `max` CPU models
when those models are available. It prints an explicit SKIP on this host:
`qemu-x86_64` is not installed. It has **not** been executed on those models
for this release.
