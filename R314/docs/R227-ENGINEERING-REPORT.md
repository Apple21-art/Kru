# Kru R227 — Executable SSA-to-Machine scalar lowering

**Baseline:** unmodified complete R226 assembly-native compiler working kit.
**Status:** verified new native lowering path on a restricted scalar CFG subset;
**the complete source-level HIR/SSA architecture is not finished.**

## Concrete implementation

R226 generated a verified SSA value/effect graph and used it for limited,
proven Machine IR optimizations. The existing emitter still operated on the
original mutable virtual-register identities. R227 introduces `--ssa-lower`
and the public `kru ssa-lower-build` command. This mode constructs and proves
SSA first and then **rewrites actual Machine instructions and typed registers
from the graph's specific reaching definitions** before calling the existing
optimizer and ELF emitter.

On eligible straight-line scalar functions, every successive SSA definition
is assigned a unique Machine virtual register. The ABI entry parameters keep
their original register positions, while new versions receive typed register
IDs. Instructions refer to the newly allocated registers for each incoming
SSA operand. Effects keep their instruction order; sequencing tokens are
never interpreted as user-value registers.

A second, independent native consistency check compares *every rewritten
register and type tag* against the proven SSA nodes. The regular post-pass
Machine type/definite-assignment verification also runs before an ELF is
published. A deliberately corrupted SSA-to-Machine mapping is caught and
rejected with no output file.

This implements actual value lowering, not just graph export. It is
**not general out-of-SSA**: branch joins, PHIs, loops, calls, ownership,
complex side effects, critical-edge splitting and parallel-copy scheduling
still use the previous R226 Machine representation. Source frontend still
emits Machine IR before the SSA graph is constructed. No source-level typed
HIR exists in this pipeline yet.

## Output and footprint

| Item | R226 | R227 | Difference |
|---|---:|---:|---:|
| Stripped wide compiler ELF | 82,640 B | 86,736 B | +4,096 B |
| Wide `.text` | 72,940 B | 74,277 B | +1,337 B |
| Wide `.bss` | 20,262,000 B | 20,262,032 B | +32 B |
| Pure mutable integer test ELF | 353 B | 319 B | −34 B (−9.63%) |

The last measurement is **one fixture**, not a global speedup or size claim.
The deterministic randomized arithmetic suite found no reduction on its 128
comparison pairs; all produced matching observable results. The extra SSA
lowering map/tag arena reserves about 5.6 MiB of *virtual address space* on
request; it is demand mapped and is not part of the generated executable or
an ordinary Kru build. Actual peak RSS gains are not established.

## Verification performed

- R227 focused suite: **89 checks** including i32/i64/f64 execution, raw
  typed IR parity, public driver, large function, PHI/ownership fallback,
  invalid input rejection and assembler fault injection.
- Development-only independent integer oracle: **512 checks** over **128
  R226/R227 executable pairs**, testing optimized and baseline CPU modes.
- Inherited SSA suites: R226 provenance/dominance (545), identity (84),
  corruption rejection (24); R225 effects (388), effect corruption (8);
  R224 native SSA codegen (253); R222 typed IR (216), stack probes (24).
- Additional inherited tests passed separately: R221 (140), R220 (52, 480),
  R219 (236), R218 (423), R217 (272), R216 (280), R215 (264), R214 (364),
  R213 (192), R212 (38), R210 (42), R209 (96), R208 (226), R207 (76),
  R205 (64), R202 (52), R201 (35), R200 (532), R198 (91), R190 (267, 36).
- Historical R220 allocator comparison was run with documented
  `KRU_R222_STACK_PROBES=1` because R222 intentionally adds stack probes.
  R202 reference testing used documented `KRU_TAILCALL_ABI=1` because R209
  intentionally changes tail-call encodings. Functional assertions remained.
- x86-64 baseline instruction scans passed; native fixed-point bootstrap
  passed with the rebuilt, SHA-pinned CLI and compiler.

No claim is made about the incomplete legacy R223 slow external oracle or an
exhaustive run of every historical test in the repository. The release gate
runs all the listed R227 and inherited SSA suites and bootstrap from source.

## Completion criteria still open

1. Source syntax lowering first to a **typed HIR**, with source scopes,
   ownership/borrow provenance, explicit memory effects and precise types.
2. General CFG-aware SSA to Machine, including PHIs, critical-edge splitting,
   cycle-safe parallel copies and loop backedges, without legacy fallbacks.
3. Alias-correct memory SSA and complete interprocedural ownership analysis.
4. SSA-native register allocation and spill placement for GPR/XMM values.
5. Exhaustive source-language differential tests and independent semantic
   oracles over all supported features.

R227 is a tested, executable step across the SSA-to-Machine boundary. It is
**not** a completed full-language HIR/SSA compiler or a Kru 1.0 release.
