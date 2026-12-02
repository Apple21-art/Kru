# Independent R163 compiler review

**Result: no Critical or Important issue found in the reviewed changes.** The reviewed production files were not edited. Only this evidence directory and development images under `build/r163-review-compiler/` were written by this review. All results were generated fresh after reconstruction.

Scope: the R163 SSA workspace reset in `compiler/ssa/{function161.S,ssa37.S}`, and the native imported-module byte copier in `compiler/modules163/` plus `tools/modules/resolve.sh`. The immutable `../Kru-R162-Baseline` is the behavior oracle. Final canonical module paths are `compiler/modules163`, and the final path correction was included in the final rerun.

## SSA findings and evidence

The maintained source independently assembles to the exact frozen 45,776-byte stage. The optimized reset clears the core header and exactly N reachability bytes, N predecessor rows, N cache rows, and N canonical records (`function161.S:251`). Validated branches and local node traversal stay below N, while each complete predecessor row retains the synthetic entry bit 511. Each newly allocated PHI row is cleared across all 512 edges before recursion (`ssa37.S:4927`), including edge 511. This placement prevents recursive allocation from exposing stale rows. Alias, dominator, virtual-register, and Machine type grids are initialized by their consumers (`ssa37.S:5069`, `:5136`, and `:5708`); per-function directory slot zero and owner/node destinations are initialized during validation of the extracted single body.

`review_ssa.py` independently builds clean, poisoned, onepass, and poisoned-onepass images. Before every extracted body the poison variant overwrites the entire formerly cleared core with 0xa5 and explicitly sets both `sd_enabled` and `rotate_mode` to 1. It then runs the production reduced reset. All 19 multibody cases produce byte-identical R162 receipts and Machine output. Cases include 16 seeds of 64 bodies with alternating PHIs, conditional joins, unreachable records and 2/3/17/63/127/255/511-node bodies; a loop entering node zero through both a real backedge and synthetic ABI predecessor 511; typed dual-return calls; and rotate/scalar/rotate alternation. Both onepass variants equal independent receipt replay. The mandatory KRHIR062 pair carrier makes a stale rotate mode immaterial to this composition path; the poison and alternation cases verify this behavior.

Three late malformed cases reject with exit 1 and zero stdout after valid preceding bodies: an incompatible second-return tag, argc 17, and undefined late return. Ninety-six independently seeded HIR bit mutations match R162 acceptance and exact output, including zero stdout on rejection. See `ssa-results.json`.

## Module findings and evidence

`review_modules.py` compares the final resolver against immutable R162 Bash over 46 named small/large fixtures and 128 independently generated C-locale whitespace/namespace variants. Covered cases: qualified leaf exports equal to the exact namespace, unqualified names equal to the namespace, nested qualified names, foreign and prefix-spoofed namespaces, imports, self references in code/comments, dot calls and comment dots, NUL bytes before/after the gate, CRLF/control whitespace, empty lines, missing final LF, and Unicode comments. Twenty-two named fixture executions exercise successful direct helper copying and match the oracle bytes exactly. Other direct helper executions return 2 with zero stdout, leaving historical lowering responsible for their semantics. See `module-results.json`.

The helper source independently reproduces the frozen 1,115-byte ELF. The ELF has an RX load segment and RW nonexecutable stack; anonymous scratch is RW. Source admission is completed before the first write. Inputs larger than 16 MiB, or a late self/import/dot/foreign-namespace/NUL trigger, emit zero bytes before exit 2. Missing/symlink/FIFO/directory source paths reject with exit 3. `/dev/full` and a closed stdout pipe both produce exit 3; SIGPIPE does not escape the intended failure status. See `module-io-results.json`.

The resolver gate is bounded at 1,536 C-locale bytes (`resolve.sh:118`): 1,535-byte imported files perform zero helper hashes, while 1,536 and 1,537 perform one. Two selected imports perform one hash total. Root files never select the helper; a large root with a tiny imported file succeeds even when the unused helper is corrupt. An absent helper falls back to identical R162 output. A selected corrupt, symlinked, nonexecutable, or unpinned helper fails closed with exit 3 and no retained output. A separately pinned review fixture writes partial bytes and then exits 3; the resolver removes the entire output and propagates fatal status.

## Reproduction

Run from the candidate root:

```bash
python3 docs/evidence/r163/review-compiler/review_ssa.py
python3 docs/evidence/r163/review-compiler/review_modules.py
python3 docs/evidence/r163/review-compiler/review_module_io.py
```

All three commands completed successfully on the final reviewed production paths. The harnesses write temporary source/object/ELF files only to `build/r163-review-compiler/` and create private filesystem fixtures under the system temporary directory. They do not update production images or pins.

## Frozen identity and limits

| Frozen image | Bytes | SHA-256 |
| --- | ---: | --- |
| `compiler/prebuilt/kru-ssa37.elf` | 45,776 | `dc021131cc42a489de581d2d6884725f30cb55afe08e870522405ce614a26239` |
| `compiler/prebuilt/kru-modules163.elf` | 1,115 | `f4c134b57ebcaf1df55a74c11512e1de6f5692abf8038297863395d0ba67443e` |

`reviewed-identity.json` records the exact final source, resolver, linker script, pin and image identities. Residual limits: this is focused source review and deterministic differential coverage, not an exhaustive proof over all HIR/source packets. It does not measure startup/RSS or validate release packaging; those checks belong to the parent task. Concurrent hostile changes to the compiler installation or imported files during a resolution were not tested; the design intentionally verifies the pinned helper once per resolution. No additional concurrency guarantee is asserted.
