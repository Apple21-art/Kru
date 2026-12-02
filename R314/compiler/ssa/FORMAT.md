# Native CFG and scalar SSA

The `ssa37` executable is a freestanding stdin/stdout stage reconstructed through R0/R2 from the adjacent literal images. It consumes frontend HIR to construct and verify SSA; on a second invocation it validates SSA and lowers PHI edges and call staging into Machine IR. Output is published only after checks finish.

Production format flow:

| Input | Output |
| --- | --- |
| `KRHIR059` plus scalar witnesses | `KRSSA059` plus canonical `KRTYP059` instruction, parameter and PHI type metadata |
| `KRSSA059` | `KRMACH60` plus `KRMTYP60` scalar tags |
| Compatibility `KRHIR037` | Compatibility `KRSSA058` |
| Compatibility `KRSSA058` | Compatibility `KRMACH31` |

All core counts are bounded: 64 functions, 511 instructions, 254 virtual registers/function. SSA instruction IDs are 1..511, parameter IDs are 1024..1535, PHIs begin at 2048, and synthetic predecessor 511 represents the entry boundary. Older `KRSSA037` streams must be regenerated; they are not reinterpreted under the new ID partition. Lowering can expand the machine record count and reject a source that fits the frontend budget.

The stage enforces function-local CFG structure, reachability, dominance/dataflow, initialized reads, PHI edge identities and scalar type compatibility. PHI/call scratch registers still use tag zero in the bounded machine format. There is no general memory SSA, pointer provenance model or XMM/aggregate type legalization.

`ssa37.S` is the exact protocol implementation. Maintained serialization and malformed-input regressions are in `tests/ssa37`, `tests/unified37`, and `tests/r58_5` through `tests/r58_9`. Normal source builds always pass through this stage, with no historical source-to-machine fallback.

## R66 native scalar leaf-call elimination

Before CFG and SSA construction, the typed HIR is conservatively rewritten
to replace direct calls to trivially pure scalar leaf functions with equivalent
constant, copy, or binary operations. The eight-byte record format does not
change and the typed SSA verifier still runs. Multi-block inlining, arbitrary
function bodies and recursion are not inlined. See `docs/R66_BACKEND.md`.

## R67 copy-chain value aliases

A second conservative typed HIR pass tracks pure same-typed MOV aliases in
small straight-line callees and can replace the CALL with one expression or
MOV. Trapping operations must contribute to the returned value. The pass
does not grow HIR or clone CFG nodes; see `docs/R67_BACKEND.md`.

## R68 typed-HIR CFG cloning

Bounded pure scalar functions with multiple computations and forward-control
edges may be cloned at call sites with fresh caller-register identities and
return-to-continuation edges. The stage rebuilds and verifies SSA after HIR
cloning, rather than performing SSA-to-SSA cloning. The canonical SSA input
mode verifies but does not re-optimize embedded HIR, preventing a later stage
from invalidating the SSA it was asked to lower. Internal backedges, nested
calls, parameter writes, casts, capacity pressure, and unsupported types keep
the normal ABI call path. See `docs/R68_BACKEND.md`.

## R72 multi-term modular counted-loop folding

After the R71 LICM pass, a new bounded typed-HIR pass recognizes canonical
zero-initialized two- or three-term modular accumulations. It reuses record
slots to calculate a guarded `(term0 + term1 [+ term2]) * count` and bypass
the loop. Alternate control flow, counter-dependent values and observable
effects are rejected. Existing SSA/Machine serialization formats are unchanged.
See `docs/R72_BACKEND.md`.

## R77 exact counted index sums

After the R72 multi-term loop reduction, an additional guarded typed-HIR pass
recognizes canonical `sum += index; index += 1` loops starting at zero and
using a same-width, immutable formal as the bound. It preserves the original
exit guard and folds the sum with `(n >> 1) * ((n - 1) | 1)` modulo the scalar
width, rejecting all unsupported control-flow or type shapes. The SSA verifier
runs normally. See `docs/R77-SCALAR-EVOLUTION.md` and `tests/r77/`.

## R78 — typed modular affine recurrence bricks

Two native HIR passes (`fold_affine_polynomial`, `fold_affine_short`) recognize
proved canonical unit-stride recurrence families with typed invariant formals.
Add/MUL operand order is normalized by register identity and every emitted
operation is type-checked by existing SSA and Machine IR verifiers. Signed
negative/zero trip paths retain the original guard. Other forms fall back
unchanged. This is not unrestricted SSA expression DAG normalization; see
`docs/R78-AFFINE-BRICKS.md` and `tests/r78/`.

## R82 CFG-wide must-facts

Before the R79 modular identity pass, a bounded forward dataflow analysis reads typed HIR and computes per-instruction zero/one/initialized-unknown/possibly-uninitialized input states. It joins every syntactic predecessor, seeds synthetic ABI entry, and only publishes facts after a fixed point. A 1024-round budget falls back to the R79 local pass without rewriting from partial facts. Checked casts and unsupported producers are conservative; producer instructions remain. No wire records, virtual registers, edges, tags or serialization layouts change. Canonical SSA replay does not optimize again. See `docs/R82-CFG-INTEGER-FACTS.md`.

## R84 — checked typed-HIR insertion arena

`rewrite_arena_three` (opt-in via native SSA stage `--experimental-growth`) is the first client of `rw_insert_checked`, a transactional one-record insertion kernel. It stages a full indexed HIR record stream, remaps original branches and function descriptors, shifts the typed witness sidecar, allocates a fresh typed vreg and rebuilds canonical SSA through the existing verifiers. The initial rule expands a provable modular `x*3` into two additions, with a dominance/bypass guard. The maximum HIR remains 511 records, and this is **not** a general SSA-native mutable def-use graph. See `docs/R84-REWRITE-ARENA.md` and `tests/r84/`.

## R85 — checked typed-HIR deletion/reclamation

`rw_delete_checked` complements R84's insertion with a staged shrink, including
exact branch-target remapping, function-descriptor reconstruction, and typed
witness relocation. An exhaustive, conservative same-function operand-read
check permits only demonstrably unused CONST/CONST64/MOV producers. The
optional `--experimental-prune` native SSA stage flag performs dead producer
pruning, and `--experimental-mutate` runs prune → R84 growth → prune, reclaiming
space before insertion and removing dead literal factors afterward. Default
production builds and `--experimental-growth` remain unchanged. The 511/254
wire bounds, canonical PHI SSA and optimizer proof obligations remain.
See `docs/R85-REWRITE-PRUNING.md`.

## R88 — conservative effect-aware producer removal

The native `--experimental-effects` stage option runs transactional dead-
producer pruning for a whitelist of pure, nontrapping scalar operations. It
never drops shifts, division, remainder, calls, or unknown effects, and always
revalidates canonical SSA. Production builds are unchanged. This analysis
uses whole-function syntactic reads, **not** stable definition IDs or memory
SSA; see `docs/R88-EFFECT-AWARE-DCE.md`.

## R89 — SSA-demand lowering

The standalone stage accepts `--experimental-ssa-demand` on validated
canonical SSA input only. A 4096-entry fixed-point backwards demand graph
marks reachable instruction definitions, PHIs and parameters required by
effect roots. Safe, unreferenced integer producers are omitted during Machine
IR construction, as are dead PHI copies. The original SSA stream stays
canonical and default compilation is unaffected. It is **not** persistent
stable-ID SSA nor memory SSA. See `docs/R89-SSA-DEMAND.md`.

## R90 — native SSA def-use graph export (snapshot-scoped)

The optional `--experimental-ssa-graph` flag on canonical `KRSSA059` input
emits `KRUGR090` v1 instead of Machine IR. This binary index contains every
reachable SSA value definition (instruction, parameter, surviving PHI), its
exact canonical use count, and every operand use site, including PHI predecessor
slots. It is rebuilt only **after** the existing native SSA/type/CFG verifiers
accept the canonical input. A 64-bit FNV-1a fingerprint of the entire canonical
SSA stream ties an index to one snapshot. Generation fields are set to 1;
**persistent generation-checked handles across edits are not implemented**.

Header: 8-byte `KRUGR090`, LE u32 version=1, LE u32 value_count,
LE u32 edge_count, LE u32 allocated_phi_count, LE u64 SSA FNV-1a,
LE u32 total bytes, LE u32 reserved=0 (40 bytes total). Then `value_count`
12-byte records `(u32 id, u32 snapshot_generation, u32 use_count)`, followed
by `edge_count` 12-byte `(u32 user_site, u32 value_id, u32 operand_slot)`.
Instruction sites are 1-based indices; PHI sites are their canonical IDs.
For PHI edges, `operand_slot = 0x10000 + predecessor_index` (511 is the
synthetic entry). No host allocations, C runtime or new wire format is required
on the regular compiler path. Max exported file = 1 MiB, with fail-closed
capacity checks. See `docs/R90-SSA-USE-GRAPH.md` and `tests/r90/`.

## R91 — transactional SSA CSE (opt-in)

`--experimental-ssa-cse` accepts only canonical, verified `KRSSA059` input.
It stages proof-constrained equivalent-value aliases on instruction result
IDs, checks dominance and result types, then reruns SSA verification before
SSA-demand Machine IR lowering. The SSA and Machine IR wire formats are
unchanged. The R90 `KRUGR090` export is unchanged and remains snapshot-scoped.
The mutation exists only within one compiler invocation, not as a persistent
handle/def-use graph format. See `docs/R91-SSA-TRANSACTIONAL-CSE.md`.

## R92 — versioned transactional SSA graphs

`--experimental-ssa-txn-graph` emits `KRUGR092` after the verified R91 CSE alias transaction, with generation-tagged definition records and a bounded replacement journal. `--experimental-ssa-check-handle` verifies a complete graph and a 16-byte `(value_id, generation, snapshot_hash)` query; no host runtime participates. See `docs/R92-TRANSACTIONAL-SSA-GRAPH.md`. The original 511-record HIR and SSA wire bounds remain.

## R110 — production demand-driven lowering and typed CSE

The existing R89 demanded-value and R91 dominance-verified common-expression
analyses now run by default on **canonical typed `KRSSA059` replay**. HIR-to-SSA
construction and legacy `KRSSA058` replay retain their previous behavior. The
`--experimental-ssa-demand`/`--experimental-ssa-cse` flags are accepted for
compatibility but do not separately enable the passes in typed replay. All
canonical SSA and type/CFG validation occurs before the lowerer is allowed to
remove a proven nontrapping producer. Existing bounds and limited integer-only
IR continue to apply. See `docs/R110_ENGINEERING_REPORT.md`.

## R128 dual-return SSA path

`KRHIR062` + `KRHTYP62` input, introduced in R128, supports two independently
typed return vregs and dual-result calls. `RET2` uses two typed SSA values;
`CALL2` plus immediately adjacent `HIGHRESULT` introduces a second typed SSA
definition under the caller's type contract. Canonical `KRSSA062` retains and
revalidates both definitions, call and return signatures, and dominance before
Machine IR lowering to `KRMACH62` with `KRMTYP62`. The existing scalar
`KRHIR059`/`KRSSA059` path remains available. This is NOT a general aggregate
SSA representation or an SSE/MEMORY-class ABI implementation.


## R133 source-level binary64 bit intrinsics

R133 validates HIR opcodes 44..47 as exact-`u64` bit carriers, preserves two SSA uses/dominance, and lowers to `KRMACH62`/`KRMTYP62` with zero high-return tags when no two-register aggregate is present. Integer-only algebra and CSE passes are bypassed for programs with these floating-point operations. Source `f64` scalar types, FP ABI, optimizer proofs and MXCSR setup remain deferred.

R166 square root uses typed opcode 61 with the same floating-point
validation and lowering path. HIR must repeat its one source register in
both source slots and set the immediate to zero. The source and destination
require tag 3 (`u64`). SSA retains the source use and validates its
dominance before lowering to Machine opcode 61.


## R138 unary bit operations in the fixed record carrier

Typed HIR and typed Machine opcodes52..59 are pure unary operations:

| Opcodes | Operations | Exact argument/result |
| --- | --- | --- |
|52/53|popcount32/64|u32/u64 respectively|
|54/55|clz32/64|u32/u64 respectively|
|56/57|ctz32/64|u32/u64 respectively|
|58/59|bswap32/64|u32/u64 respectively|

The eight-byte carrier is `(opcode,destination,source,source,immediate=0)`.
Both source fields MUST contain the same ID; this uses the established binary
SSA def/use and serialization plumbing without adding a second semantic input.
Every destination/source tag must be exact and nonzero. Untyped HIR, legacy
Machine31/60 contracts, nonidentical source IDs and nonzero immediates reject.
Machine output uses KRMACH62/KRMTYP62 and zero second-return tags for scalar
functions. Normal definition, dominance and ABI checks remain mandatory.

Counts on zero are32/64. Count primitive results match their input width;
standard-library u64 count functions retain their older u32 result through
explicit checked casts. No optional CPU feature, runtime allocation or
comptime-call evaluator extension is implied.

## R139 internal predecessor storage
Wire contracts do not change. Internally,512 predecessor rows each hold512 bits (64 bytes), with synthetic ABI entry511. The native shared next_pred iterator visits set bits in ascending order, returning512 if none. Global must-fact propagation, recursive SSA reads, PHI incoming construction and dominators all consume this representation. This preserves canonical edge ordering while reducing the table from262144 to32768 bytes.

## R174 — local exact constant propagation and conditional-edge folding

Normal typed HIR compilation runs `r174_fold_local` after R79 and before R76.
One bounded per-register fact table (256 values) is reset at every function,
CFG entry, branch target, call, and control fallthrough. Known 32-bit values
are copied only across identical type tags (never checked casts); safe
modular ADD/SUB/AND/XOR/OR, exact small nonnegative multiplication, and i32
EQ/LT are rewritten in-place to CONST. Signed comparison uses the exact i32
order. A BRZ with a provably known condition becomes a JUMP to the selected
successor, without discarding earlier computations or changing source order.

The 32-bit CONST instruction sign-extends to 64 bits, while some arithmetic
producers zero-extend; therefore rewrites with the sign bit set are withheld
and the source producer remains executable. Full-width product opcode 4 is
only folded if both values and their exact product are nonnegative and fit in
signed 31-bit magnitude. This preserves full-width intermediate observations
and cast semantics. No trapping shift/div/rem, calls, floats or unchecked
cross-block facts are optimized. The pass has no wire-format or vreg growth;
normal canonical SSA and Machine verification still runs. See R174 report.

## R175 — recomputed CFG and full-word-safe local scalar folding

Production `cfg` now resets its reachable and predecessor maps on **every**
call: R82 must-fact analysis calls it before R174/R175 branch rewriting, and
canonical SSA construction calls it again afterward. This makes typed SSA
replay byte-identical to reconstruction from the serialized optimized HIR.
The previous R174 stale-edge mismatch is a reproducible regression case.

R175's local constant table records a separate 256-byte proof flag for exactly
sign-extended 64-bit scalar values. Only such facts may enter the 64-bit
ADD/SUB/EQ/signed-LT/unsigned-LT rules; materialized arithmetic results are
restricted to nonnegative signed31, preventing changed immediate encoding.
Other operations retain the original instructions and checked trap behavior.
See `docs/R175-ENGINEERING-REPORT.md` and `tests/r175/`.
