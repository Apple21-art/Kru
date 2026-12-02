# R161 function-local SSA composition

Large typed programs use one bounded SSA workspace for each function in turn.
Global function declarations and call identities remain separate from local SSA
value identities. The legacy HIR, SSA and R150 paths retain their formats and
small-program behavior.

The production implementation is first-party x86-64 assembly in
`compiler/ssa/ssa37.S` and `compiler/ssa/function161.S`. It uses the existing
native SHA-256 implementation for standalone receipts. Normal compilation does
not invoke Python, a C/LLVM compiler, a host assembler or a host linker.

## Input and declarations

`KRHIR161` has the typed pair-capable HIR layout:

| Field | Representation |
| --- | --- |
| Header | `KRHIR161`, u32 function count F, u32 record count N |
| Directory | F records `(u16 first, u16 count, u32 ABI parameter count)` |
| Instructions | N existing eight-byte HIR records |
| Types | `KRHTYP62`, u32 F, u32 N, F low-return tags, F×256 vreg tags, F high-return tags |

The exact byte size is `32 + 266F + 8N`. Functions partition the complete record
sequence in order, with no empty or overlapping body. Global counts are bounded
to F≤256 and N≤65,535; each function has at most 511 HIR records. ABI parameters
remain bounded to 16, while the source parser's separate limit is 12. Main is
global function zero and accepts at most one ABI parameter.

The stage validates the complete directory and scalar declaration maps before
processing bodies. Each function then becomes local function zero in a temporary
`KRHIR062` witness. Its parameter/return tags and complete vreg type map are
copied from its global declaration. Only branch 7/8 targets are rebased, after
checking their original global targets lie inside that function. Scalar
immediates and global u8 callee identities remain unchanged.

Call argument counts, argument types and both return types are checked against
the global declaration table. Each callee's actual body also validates its own
declared returns. Forward calls, recursion and callee 255 do not consume local SSA
parameter identities.

## Analysis and reset

Each body runs the existing `validate`, `validate_typed`, `cfg`, `construct`,
`simplify`, `dominators`, `verify` and `verify_typed_phis` procedures. The local
carrier uses the existing pair-capable path, which conservatively omits the
scalar-only rewrite/inlining/CSE family. This is a code-generation cost of the
new large-program path; it is not a claim that global optimization is preserved.

The core's complete mutable state is cleared before every body, including
reachability, predecessors, cached reads, instruction claims, PHI allocations,
incoming edges, aliases, lowering counts, type pointers and optimizer flags.
Reserved canonical SSA header bytes are cleared too. Global HIR/signature
pointers, the outer iteration state and assembled output are outside that reset.

Local instruction IDs remain 1..511, parameter IDs begin at 1024, PHI IDs begin
at 2048, and predecessor 511 denotes synthetic ABI entry. The existing 512-bit CFG
and dominator rows,512×256 cached reads, and 1024×512 PHI-edge array are reused;
none grows with total program records. The stage retains the complete bounded
HIR input and output buffers, so this is function-local analysis, not a general
streaming optimizer.

## Canonical replay receipt

Standalone HIR input produces a compact receipt:

| Offset | Field |
| --- | --- |
|0| eight-byte `KRFN0161` |
|8| u32 version1 |
|12| u32 F |
|16| u32 N |
|20| u32 HIR byte size |
|24| u32 total receipt byte size |
|28| u32 reserved zero |
|32| F consecutive 32-byte SHA-256 digests |
|32+32F| exact original `KRHIR161` witness |

For each function, the producer serializes its independently constructed local
canonical typed SSA and hashes those bytes. The digest includes the local HIR
witness, instruction claims, surviving PHIs and allocated-value type table.
The receipt size is `32 + 32F + hir_bytes`; it does **not** serialize every SSA
node, operand or PHI claim. R150's tagged local-value export remains a separate
legacy format with its original limits.

Receipt input validates the envelope, reconstructs and semantically validates
every body, reserializes its local canonical SSA, and compares its digest.
SHA-256 supplies an identity/corruption check, not authentication or a proof of
program intent. A legal altered HIR program with newly computed matching
receipts can be accepted; invalid control flow, undefined reads and type-invalid
programs still reject during native reconstruction.

The fused one-pass compiler constructs, validates and lowers the same local SSA
directly. It does not serialize or hash receipts. Tests compare its complete
Machine output with standalone receipt replay byte for byte.

## Machine assembly and remaining capacities

Receipt replay and fused compilation assemble one `KRMAC161` program. Its
directory/record/`KRMTYP62` layout matches the existing typed Machine62 shape.
Local branch targets are rebased by each body's global first Machine record;
global callee IDs remain unchanged. Low/high return types, ABI parameter types
and all local Machine vreg tags are assembled into the global type witness.

Global Machine records remain bounded to 65,535 and each lowered body to 511.
PHI copies and staged call arguments can make Machine output larger than HIR,
so a valid receipt can still fail lowering at either capacity boundary. Every
such failure is checked before publishing output. Existing byte-sized vregs,
SSA allocation and local serialization bounds remain; the change removes the
511-record **program composition** limit, not every compiler limit.

All complete receipts and Machine programs fit within the checked 1 MiB output
buffer under these wire bounds. No output is written until the final function
has passed all applicable checks. The command wrapper remains responsible for
atomic file replacement; no new power-loss durability guarantee is implied.

## Verification

`python3 tests/r161/ssa_build.py` builds only private development candidates.
It also reproduces the fused builder's special SSA BSS section placement.
Production images/pins are frozen separately by release integration.

Run:

```sh
python3 tests/r161/ssa_build.py
python3 tests/r161/ssa_capacity.py
python3 tests/r161/ssa_semantics.py --onepass build/r161-ssa/ssa37-onepass.elf
python3 tests/r161/ssa_boundaries.py --onepass build/r161-ssa/ssa37-onepass.elf
SSA37_COMPILER="$PWD/build/r161-ssa/ssa37.elf" bash tests/ssa37/run.sh
KRU_SSA150_STAGE="$PWD/build/r161-ssa/ssa37.elf" python3 -m unittest discover -s tests/r150 -p 'test_*.py' -v
```

Checks cover the original rejection, 560 records/80 functions, an independent
canonical-body SHA-256 oracle, alternating loop PHIs and simple bodies, late
three-parameter calls, callee 255, mixed signed dual returns, same-function
branches, late undefined/type/hash failures and one-pass/replay byte equality.
Inclusive 65,535-record/511-per-function boundaries pass; local/global Machine
expansion overflow and 384 deterministic packet mutations are checked for crashes
and partial publication. Receipt mutations must all reject; some HIR mutations
remain legal programs and are reported as such.

The existing native SSA37 suite and all 10 R150 tests also pass against the
candidate, including 120 generated loops, 64 source fixtures and 400 damaged R150
packets. `evidence/r161/ssa_boundaries.json` records the candidate hash and exact
boundary/mutation counts. Full compiler/source/object/math qualification is
reported separately by integration.
