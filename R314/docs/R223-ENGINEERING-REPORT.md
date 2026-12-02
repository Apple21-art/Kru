# Kru R223 — Native SSA Graph Integration: Engineering Report

**Scope:** implementation and test of a typed SSA value graph directly inside the freestanding assembly-native wide compiler. This release resumes from R222 and does not substitute a separate Python/C frontend or a proposal for an executable compiler change.

## Changes delivered

| Area | Actual change |
| --- | --- |
| Verified SSA | `compiler/machine/wide223_ssa.S`: typed instruction and parameter definitions, lazy reaching-definition resolution, merge phi nodes and loop-carried phi cycles |
| CFG correctness | Predecessor labels for every phi, including de-duplication of identical taken/fallthrough edges |
| Full wide-source coverage | Constructs already accepted by the R222 wide frontend reach SSA from the same verified typed Machine IR, including native function calls, float ABI, ownership lowerings, syscalls, buffers and loops |
| New native modes | `--emit-ssa` serializes `KRSSA223`, `--ssa-verify` gates ordinary ELF compilation with SSA graph construction |
| Public driver | `kru emit-ssa`, `kru ssa-build`, updated help and native compiler hash pin |
| Safety | Demand-mapped SSA workspace only when requested, saved syscall-clobbered registers, bounded node/edge/memo storage, fail-closed output and nonexecutable SSA artifacts |
| Validation | Native R223 tests plus independent development-only reaching-definition graph oracle and regressions against untouched R222 |

The graph exporter is native assembly. Its independent test oracle is Python but is never used for production Kru compilation. There is **no optimizer or code emitter consuming the serialized SSA format** in R223; the existing typed Machine IR backend remains responsible for ELF emission.

## Tests run on the provided kit

- **315 R223 integration checks passed** and **166 further SSA-graph checks plus 144 generated-CFG checks passed**, including typed IR roundtrips, symbolic reaching-definition validation through conditional branches and loop backedges, source/IR deterministic serialization, invalid input rejection, file publication safety, 5,300-assignment compilation, and `ssa-build` parity.
- Unchanged-source executable comparisons against the untouched R222 compiler pass on the measured parity fixtures. The 24-case generated CFG differential passed **144 checks** including 24 byte-identical ELF comparisons. A later all-fixture reference run exceeded the execution window on the large-frame oracle fixture; do not count that interrupted run as a completed reference matrix.
- Inherited groups passed individually (the native suites were run in batches, not in a single uninterrupted script): R222 typed IR **216** and stack probes **24**; R221 **140**; R220 multi-architecture integration **52**; R219 **236**; R218 **423**; R217 ownership **272**; R216 **280**; R215 **264**; R214 **364**; R213 **192**; R212 priority allocation **38**; R211 verifier **42**; R210 scaling **42**; R209 tail calls **96**; R208 IEEE **226**; R207 **76**; R206 DWARF **26**; R205 SysV ABI **64**; baseline x86-64 instruction scans passed.
- `./kru bootstrap` passed the native fixed-point proof and pinned image checks.
- The monolithic all-in-one regression script exceeded its execution window; the affected allocator differential passed **480 checks and 96 byte-identical comparisons** when rerun independently. Every named inherited group, including the 5 GiB sparse-memory test and native bootstrap, passed in separate batches. This is evidence of suite-by-suite compatibility, not a claim that one uninterrupted whole-chain run completed.

## Footprint and limitations

`KRSSA223` has a deterministic, documented binary format. A 5,300-assignment program generates a graph in the hundreds-of-KiB range while retaining correct ELF execution. SSA graph analysis has bounded storage, and the new compiler BSS workspace is reserved only in the compiler process, not in compiled Kru executables.

The SSA representation is a **value graph over verified, already-lowered Machine IR**, not a unified, typed source-language HIR. Effect ordering remains in the original instruction records; there is no general memory SSA. `ssa-build` validates the graph but emits machine code through the original Machine IR pipeline, not from serialized SSA. It is therefore not full SSA-driven codegen, unrestricted optimization or a completed Kru 1.0 release.

## Outstanding architecture

1. Source AST → semantically typed and ownership-aware high-level IR covering all Kru constructs.
2. First-class SSA CFG/block parameters (or phi elimination), explicit memory/effect tokens and dominance proof.
3. Optimizations on that SSA representation and verified lowering back to Machine IR with baseline native parity.
4. General register allocation and complete ABI/FFI/multi-target backend work.

**Release classification:** R223 complete as a native, tested SSA foundation. Full-language HIR/SSA lowering and Kru 1.0 remain unfinished.
