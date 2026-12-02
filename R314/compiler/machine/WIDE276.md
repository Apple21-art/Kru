# R276 — Cyclic SSA32 proof contract (opt-in)

Entry point: `./.kru-current/kru ssa-pair-native SOURCE.kru OUTPUT.elf`.
The source compiler and strict IR32 verifier MUST authorize this path first.
The 32-bit SSA proof does not change the source compiler's 16-bit operand-ID
space. The old `ssa-wide-native` command is not switched to this route.

- R274 handles source-proven straight-line pairs; R275 handles forward-only
  acyclic CFGs; R276 handles graphs containing a backward branch.
- A typed join slot with at least two incoming edges receives a stable PHI
  identity. The graph is traversed from entry, with every record executed by
  the **SSA analysis only once**, even when backedges exist.
- Each record owns a permanent SSA definition; single-predecessor blocks
  copy their predecessor's outgoing state. Multi-predecessor blocks obtain
  the preallocated PHI identities; outgoing and incoming rows are separate.
- Backward liveness roots at observable effects/returns and validates every
  incoming edge of each **live** PHI against the final predecessor out-state
  and type. Recursive references terminate using per-SSA-ID live bits.
- The independent typed IR32 verifier remains the authority for definite
  assignment, CALL/CAPTURE_PAIR adjacency, ABI signatures and ownership
  rejection. Dead/uninitialized potential PHIs are *not* treated as valid
  source operands merely because an identity was provisionally reserved.
- Unsupported opcodes, unreachable regions, over-budget functions, and
  invalid live-phi input fail closed. The checked IR32 emitter still emits
  the final executable. No SSA-to-Machine translation or new register
  allocator has been implemented by this milestone.

Limits per function: up to 65,536 records, N×V ≤262,144 map cells, up to
16 incoming edges at one join, 32-bit SSA identity numbers, private mmap
bounded to about 27.32 MiB for the analysis (unmapped after each function).
This is **not** an unbounded general SSA implementation. Native baseline
codegen still works on older x86-64 CPUs. CPU-specific opt-in paths already
available to the mature compiler are unchanged by R276.

`tests/r276/test_native_loop_ssa.py` compares output bytes and execution to
`wide-native` and independently computes expected answers; the remaining
release and inherited tests cover ABI/IR correctness and publication.
