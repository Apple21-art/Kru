# R163 SSA reset audit

The native source change is limited to `compiler/ssa/function161.S` and `compiler/ssa/ssa37.S`. It preserves the reserved workspace and all wire limits. The optimization reduces pages touched and reset traffic for composed R161 bodies; it does not reduce virtual BSS reservations.

## Reset accounting

R162 clears 3,184,491 core bytes plus the 32-byte canonical SSA header for every body: **3,184,523 bytes**.

R163 clears **144 + 1185*N + 2048*P bytes** per body, where `N` is the local HIR node count and `P` is the number of allocated provisional PHIs, including PHIs later simplified away.

| Region | Initialization before first read |
|---|---|
| Core scalar header, 108 bytes | Cleared by `fn161_extract`; includes mode/type pointers, local counts, `np`, `nm`, and `changed` |
| Canonical SSA header, 32 bytes | Cleared by `fn161_extract`; preserves reserved zero fields |
| `sd_enabled`, 4 bytes | Cleared by `fn161_extract`; composed pipeline does not run demand analysis |
| `reachable` | First `N` bytes cleared before CFG |
| `pred` | First `N` complete 64-byte bitsets cleared before CFG; every row retains synthetic predecessor511 |
| `cache` | First `N` complete 256-dword rows cleared before recursive SSA construction |
| `records` | First `N` complete 96-byte records cleared; unreachable records and unused call slots must be zero |
| `fstart`, `fend`, `argc` | `validate` writes the active local function slot before use |
| `owner` | `validate` writes every active node before use |
| `node_dst` | `validate` initializes all 512 entries to255 before validating nodes |
| `pnode`, `pvar` | Every allocated PHI slot written before recursive incoming reads |
| `pval` | All 512 dwords of each allocated PHI row cleared **before recursion**, including slot511 |
| `alias` | `construct` writes all 4096 identity entries |
| `dom`, `domtemp` | `dominators` writes the full dominator grid and resets each working row |
| `vmap` | `lower` writes all 4096 entries to255 |
| `machtypes` | `lower` clears the full 16384-byte grid |
| Lowering scalar and array scratch | Scalar counters/limits initialized by `lower`; array entries are written before reads within their counter bounds |
| Scalar optimizer/CSE/rewrite scratch | Not used by the composed-body call sequence |
| `rotate_mode` | Residual value is bypassed: `validate` always sets `pair_mode=1` for the extracted KRHIR062 body, and all three reads of `rotate_mode` follow a taken pair-mode branch |

PHI-row clearing is gated by `fn161_active`. Legacy SSA37 and R150 keep their one-shot demand-zero allocation behavior, including untouched unused PHI rows.

## Fresh verification

Build command: `python tests/r161/ssa_build.py`. The standalone stage is45,776 bytes, SHA256 `dc021131cc42a489de581d2d6884725f30cb55afe08e870522405ce614a26239`; onepass is41,680 bytes, SHA256 `c5781d9ed51966b0b4f993918c40f9b69d1daaea2e3cdd6600ec518b2a8fc0de`. `size` reports text37,412 bytes versus R16237,317 (+95), with identical BSS6,480,448 bytes.

`python tests/r163/ssa_regression.py` builds private poison and negative variants; no images or pins are replaced. Every core byte is poisoned with0xA5 before each body in the poisoned candidate. Candidate and poisoned candidate preserve exact R162 exit status, stdout and stderr across receipts, replay, legacy packets and420 seeded mutations (56 remain valid). Source integration covers records2820, the67-check math composition, and function255; receipt and Machine bytes match R162, onepass matches replay, and all emitted executables exit0.

Seven negative variants deliberately omit header reset, each of the four array prefixes, all PHI clearing, or just PHI slot511. All seven are detected. Deliberately broken variants may crash; the candidate, baseline and poisoned-candidate wrappers explicitly reject every crash and partial rejection. Slot511 omission is tested with a PHI whose real predecessor set excludes511, so a stale synthetic edge cannot be masked by a subsequent real edge write. A separate entry-loop case checks a real ABI511 PHI.

`python tests/r161/ssa_boundaries.py --onepass build/r161-ssa/ssa37-onepass.elf --evidence docs/evidence/r163/ssa-boundaries.json` passes inclusive256 declarations,511 local records,65535 aggregate records; overflow, late-call, malformed receipt, semantic error and atomic-rejection checks pass.

`python tests/r161/ssa_capacity.py` and `python tests/r161/ssa_semantics.py --onepass build/r161-ssa/ssa37-onepass.elf` pass. The legacy `tests/ssa37/run.sh` suite passes with `SSA37_COMPILER` selecting the private candidate and its initial bootstrap disabled to avoid changing common frozen assets.

`KRU_SSA150_STAGE=/workspace/scratch/b6c22ab17477/work/Kru-R163/build/r161-ssa/ssa37.elf python -m unittest discover -s tests/r150 -p 'test_*.py' -v` passes all10 tests, including120 generated loop/parameter programs,64 source fixtures,400 mutations, local-reference boundary checks and the rejection-harness crash control.

This evidence was generated after reconstruction. It makes no timing claim and imports no pre-restart result.
