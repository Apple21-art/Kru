# Kru R237 — verified two-source and three-stage SSE2 lowering

The native backend in `compiler/machine/wide230_vector.S` extends the R236
loop-pattern verifier with two distinct shapes, selected only after the typed
Machine and local-interval analyses. All emitted instructions are baseline
x86-64/SSE2; no assembler or C runtime is needed at application launch.

## Triple-stage maps

Recognizes exact 11-live-record Machine loops, with two intermediate value
checks. The third stage is normalized to a private STORE witness so the
existing R236 two-stage checker verifies induction, indices, store, extent
proof, and the other ALU inputs. The third ALU must consume ALU2 and be used
by the actual STORE. Masks are loop-invariant i32, in [0,255] on the SIMD
path; every scratch output is checked for local lifetime and non-aliasing.
Vector prefix uses xmm7/xmm6/xmm5 masks and two 16-byte registers.

## Dual-load maps

Recognizes exact 10-live-record Machine loops with two independent byte
loads and one commutative `AND32`, `XOR32`, or `OR32` node. LOAD2 and its
virtual ID are checked separately; the remaining nine records are projected
through the existing one-node verifier. The additional value is **not**
invariant: the new path loads from a second runtime buffer descriptor, with
its own capacity check. A dedicated native SSE2 template consumes xmm0/xmm1
from source1 and xmm2/xmm3 from source2. It independently rejects harmful
forward overlaps against **both** sources across the entire logical span.

## Safe fallbacks and limitations

Any rejected proof, invalid extent, negative start, insufficient trip count,
unsafe alias direction, or unsupported operation keeps the original scalar
loop. The compiler optimizes at most 64 disjoint candidates, within the
inherited bounded proof table. This is a still-conservative vectorizer; it
can reject loops that a general dependence solver could legally transform.

`--scalar-loops` is the differential oracle; `--no-vector` disables vector
transforms separately from scalar unrolling. No target-specific AVX opcode
will be emitted on the baseline profile.

Tests: `tests/r237_native_chain3.py`, `tests/r237_native_dual_load.py`
with runtime and instruction-level witnesses.

## SSA packet export caveat

The current source-to-ELF path recognizes the new three-stage and dual-load
shapes. Exporting a source file with `emit-ssa-machine` and replaying the
serialized Machine packet can produce a different, scalar ELF for these two
shapes. The packet and direct source programs were checked for identical
observable results, and the pinned public CLI reproduces the packet output.
This is **not** a byte-identical replay parity claim; vectorization across
all SSA export/lowering routes is still unfinished.
