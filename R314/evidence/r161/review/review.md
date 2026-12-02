# Independent R161 capacity review

**Verdict: Ready. No remaining implementation findings.**

The review compared the R161 candidate with the preserved R159 directory
containing verified R160 code. Implementation files were read only. The only
candidate writes made by this reviewer are these explicitly requested review
outputs under `evidence/r161/review/`; generated compilers and fixtures were
confined to `/tmp`. No subagents were used.

## Scope and conclusions

Read the capacity specification, implementation plan, SSA format documentation,
and every change in the following production paths:

- `compiler/frontend/source37.S`: function/signature storage, record scratch
  offsets, main permutation, local/global append guards and HIR selection.
- `compiler/ssa/ssa37.S` and `compiler/ssa/function161.S`: complete core reset,
  global declaration validation, local parameter/value identities, global call
  signatures and callee IDs, branch rebasing, digest replay and output bounds.
- `compiler/machine/machine37.S`: every converted table reference, allocation
  arithmetic and failure checks, fixed-size local allocator, global relocations,
  output reservations, validation and legacy format limits.
- `compiler/object/elf-object34.S`, `compiler/link/elf-link37.S`: coherent
  object/packet/image/memory bounds and the retained range/relocation checks.
- `compiler/fused/driver.S`, `compiler/native_driver/driver75.S`,
  `tools/modules/resolve.sh`, `tools/cli/pipeline.sh` and
  `tools/cli/kru-legacy.sh`: syscall forwarding, module capacity and object guards.
- The final `tests/r161/run.sh`, `cli_capacity.py`, `test_capacity.py`, and
  `tools/development/freeze161.py`: released-stage selection, concrete boundary
  fixtures, export/replay routes and development-only image origination.

No demonstrable state leakage, global/local identity collision, callee-255
failure, signature bypass, cross-function branch acceptance, allocation overflow,
output reservation failure, or semantic-failure partial stdout was found. The
large SSA route retains the documented per-function and wire limits; these are
intentional checked limits, not regressions.

## Resolved finding

**Low severity — `tests/r161/run.sh:10`: backend qualification report silently
omitted.** The runner originally passed `--output`, while
`tests/r161/backend_capacity.py:418` only accepted `--report` and ignored unknown
arguments through `parse_known_args`. Reproduction with
`--released --output /tmp/r161-review-ignored-output.json` passed all 28 backend
tests but did not create that file. The integrator changed the runner to
`--released --report evidence/r161/backend_released.json`. The final file was
read again and the corrected argument is asserted by the replay script.
This affected evidence refresh, not compiler behavior. The finding is resolved.

## Independent qualification

`qualification.json` records the fresh replay results and exact SHA-256 values
of the reviewed implementation files and released images. The replay verifies
that those files remain unchanged during its run.

| Check | Observed result |
| --- | --- |
| Paired KRHIR161/KRHIR062 mutations | 2,000 packets / 4,000 native invocations; 435 accepted by both, 1,565 rejected by both; no crashes or rejection stdout |
| Main declared last; 256 functions; 12 mixed scalar arguments to callee 255 | Executed exit 0; standalone, independently assembled fused, and released fused ELF bytes identical |
| Main declared last; 256 functions; mixed i32/u64 pair returns through branches and forwarding to callee 255 | Executed exit 0; all three ELF paths byte-identical |
| Actual all-67 math source fixture | 153 functions / 5,844 HIR records; executed exit 0; all three ELF paths byte-identical |
| Simultaneous global wire bounds | F=256 and HIR/Machine N=65,535; 128 tiny parameter-return bodies follow the large bodies; emitted ELF executed exit 42 |
| Exact source wire bound | 132 functions / 65,535 HIR records accepted and executed; adding one loop produced the expected 65,535-capacity diagnostic with zero stdout |

The custom main-last fixtures and combined F/N wire fixture are defined directly
in the review replay. The all-67 source fixture is generated from the maintained
integration test, then resolved in `/tmp`; the reviewer independently compares
and executes its compiler paths. Python and binutils are development test tools
here, not runtime dependencies of the produced Kru programs.

Earlier read-only qualification in this review also passed:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 tests/r161/ssa_capacity.py
PYTHONDONTWRITEBYTECODE=1 python3 tests/r161/ssa_semantics.py \
  --onepass build/r161-ssa/ssa37-onepass.elf
PYTHONDONTWRITEBYTECODE=1 python3 tests/r161/ssa_boundaries.py \
  --onepass build/r161-ssa/ssa37-onepass.elf \
  --evidence /tmp/r161-review-ssa-boundaries.json
PYTHONDONTWRITEBYTECODE=1 python3 tests/r161/backend_capacity.py \
  --report /tmp/r161-review-backend.json
PYTHONDONTWRITEBYTECODE=1 python3 tests/r161/backend_capacity.py \
  --released --output /tmp/r161-review-ignored-output.json
```

The initial candidate backend suite had 27 passing cases. The final released
suite had 28 passing cases, including the added small object/link byte check.
The final command above intentionally reproduces the resolved argument bug.
SSA boundary results included F=256, callee 255, N=65,535, local 511, local/global
lowering expansion rejection, 192 rejected receipt mutations and 192 HIR
mutations with no crashes or partial rejection output. Direct one-pass output
matched receipt replay at the tested boundaries. SHA-256 replay receipts remain
documented identity checks rather than authentication or proof of program intent.

Replay the fresh independent checks without changing implementation files:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 evidence/r161/review/replay_review.py \
  --report /tmp/r161-independent-review.json
```

The checked-in `qualification.json` was produced by the same command with its
report destination set to `evidence/r161/review/qualification.json`.

## Declined-to-judge items

- The final archive, inventory, complete maintained regression run and all five
  individual stage-originator reproduction claims belong to the integrator's
  final qualification. This reviewer inspected `freeze161.py` but did not run
  the mutating originator. The independent fused compiler was assembled from
  the reviewed production sources entirely in `/tmp`.
- Backend release prose was still being completed by the integrator at review
  handoff. The missing draft was not treated as a compiler defect.
- This is capacity and integration review, not a new exhaustive numerical
  accuracy assessment, formal equivalence proof, cryptographic authenticity
  claim, power-loss durability assessment or proof over every legal IR packet.
  The evidence supports the concrete bounds, paths and adversarial cases above.

**Ready:** the sole observed harness issue is resolved and the fresh independent
replay passes against the final released images.
