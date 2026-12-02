# Kru R224 — Verified native SSA-guided codegen

**Release classification:** native-source compiler upgrade, *not* completed
Kru 1.0 or a fully unified HIR/SSA compiler.

## Engineering changes

1. `compiler/machine/wide224_ssa_codegen.S` implements a bounded,
   type-preserving SSA constant evaluator across CFG PHIs, safe scalar Machine
   rewrites and a native verifier for each PHI's incoming predecessor set.
2. `wide182_verify.S` invokes these passes after the original typed
   Machine-IR definite-assignment analysis and SSA construction, but before
   original CFG/optimizer/emitter passes, only in `--ssa-opt` mode.
3. `wide179.S` recognizes the new mutually exclusive `--ssa-opt` argument;
   `compiler/native_driver/commands165.S` exposes `kru ssa-opt-build` and
   keeps the original commands behaviorally compatible.
4. The predecessor stamp checker **reuses** R223's linear-definition table,
   instead of allocating 64 KiB more static BSS. There are finite graph visit
   and recursion limits; uncertain values are left unoptimized.
5. Independent tests include an untouched R223 reference executable, PHI
   mutation rejection, source-vs-typed-IR parity, baseline mode, constrained
   resource testing, and randomized program execution against R223.

The optimizer does not speculate through ownership operations, syscalls,
trapping integer operations, calls, floating-point math, MXCSR, or buffer I/O.
Debug mode is not part of `--ssa-opt`; the existing `--debug` compiler remains
unchanged. SSA effects are not modeled as memory SSA or an explicit token chain.

## Measured code size (selected fixtures, compiled ELF bytes)

| Fixture | R223 | R224 (`--ssa-opt`) | Observed change |
| --- | ---: | ---: | ---: |
| Equal-value branch join | 527 | 453 | -74 (-14.0%) |
| Nested equal-value joins | 709 | 609 | -100 (-14.1%) |
| PHI-dependent arithmetic | 549 | 453 | -96 (-17.5%) |
| PHI-dependent comparison / branch | 571 | 458 | -113 (-19.8%) |
| Side effects and owned buffer | 1,130 | 1,082 | -48 (-4.2%) |
| Different branch values | 527 | 527 | no change |
| Loop-carried value | 617 | 617 | no change |

The result is **specific to these fixtures**. It is not a benchmark claim
about universal runtime speed, compile time, optimizer effectiveness or
full-language coverage.

## Verified regression evidence

- **253 focused R224 checks** (source/typed IR exact-output matching, executable
  exit status and stdout/stderr, baseline CPU mode, output protection,
  negative source/IR rejection, mixed ABI and ownership, 5,300 assignments).
- **512 generated differential checks**, 64 deterministic randomized programs
  compiled and executed in two CPU modes against the untouched R223 reference.
- **3 fault-injection assertions** prove a native build with a forged PHI
  predecessor fails before ELF publication.
- R223 typed SSA exporter/oracle suite passed **315 checks**; R222 IR and
  stack-probe suites passed **216** and **24** checks respectively.
- Inherited R221 through R180 suites were run in separate groups and passed,
  including ownership, ABI/DWARF, IEEE/rounding, optimizer/register allocation,
  5 GiB sparse-memory, baseline x86-64 and native fixed-point bootstrap.
- The separate **R223 generated-CFG stress suite timed out** in this
  environment. Its completion is **not** claimed. The prior 315-check R223
  SSA suite and new 512-check differential suite both completed.

## Footprint and correctness boundary

The stripped wide compiler ELF remains **78,544 bytes** (same as R223); its
`.text` grows by 2,038 bytes and static `.bss` by only 48 bytes. The native
CLI grows from 42,952 to 43,064 bytes. The compiler does not call Python,
LLVM, C, libc, or a hosted toolchain when compiling Kru programs; test
oracles and one-time release rebuild use development tools only.

**R224 delivers real SSA-derived changes to emitted native code.** However,
the source frontend still lowers directly to typed Machine IR, the exported
SSA lacks explicit effect/memory tokens and remains non-authoritative for
most operations, and the backend does not perform general PHI elimination,
SSA-native register allocation, or optimized lowering of all typed operations.
Aggregate/C FFI, general static borrowing, complete math and other CPU
backends also remain separate incomplete Kru 1.0 requirements.

### Next architectural completion gates (not marked complete)

- A semantically typed, ownership/effect-aware HIR generated directly from
  source *before* Machine IR, covering all currently accepted syntax.
- A fully typed CFG/block-parameter SSA, with verified dominance and explicit
  memory/ownership effects, not merely a value graph over mutable IR.
- Correct PHI elimination and SSA-to-Machine lowering on all CFG shapes,
  including critical edges, exceptions/traps, calls, loops and mixed GPR/XMM ABI.
- Make this authoritative for all standard optimized builds only after
  broad semantic differential tests and independent optimization correctness
  audits pass, with strict rollback/fail-closed behavior.
