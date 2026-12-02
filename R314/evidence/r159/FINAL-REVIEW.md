# R159 core senior review

Verdict: READY for the reviewed private core change. No Critical, Important, or Minor findings. This is not approval of unfinished documentation, performance claims, packaging, or the separate full-project qualification.

Reviewed immutable R158 against R159 with read-only project access. Retained all reviewer-created files in this sibling directory. Runtime snapshot diff has exactly bz_div.c plus its generated assembly, two image encodings, and the single bigint53 objects.tsv row. include/kru_bigint53.h is byte-identical.

Strengths:

- runtime/bigint53/bz_div.c:60-70 stores qhat*B1 in prod, subtracts it completely, then copies the n+1-word residual to rh before qhat*B0 overwrites prod. rh occupies [n,2n+1), prod [2n+1,4n+1), candidate [4n+1,6n+2); the saved residual and subsequent candidate therefore survive every overwrite. Non-saturated estimates write qh/rh through the child; zero quotient exits before either product is needed.
- bz_div.c:119-127 keeps the second child's input snapshot in the parent scratch prefix of length 3m and starts child work exactly after it. Coalescing storage wholly within the child does not touch this live prefix. The full top-level layout at :207-209 also keeps q/r destinations and normalized inputs outside recursive work.
- bz_div.c:152-167 matches the exact live allocation schedule: W3(m)=6m+2+max(W2(m),mul(m)); W2(n)=3n/2+W3(n/2). Leaf allocation remains 2n+1. Independently obtained W3(32)=259 and W2(64)=355.
- bz_div.c:183-196 preserves eligibility and overflow guards; the new recurrence only reduces an already guarded bound. kru_bigint53.c:159-173 validates span/capacity/alias conditions before writes, and :270-279 preserves the opt-in fast path and original minimum-scratch behavior. math52/toom52.c:480-498 requires product/input/scratch disjointness and accepts the new exact work slice.
- Source-to-pin provenance was reproduced, not inferred: exact originator-generated assembly matched maintained assembly, and its assembled/stripped object matched the pinned 48,064 bytes with SHA256 1c4fc676daef636393b7ef8060c19dbfc981784190117a8082ae03263eddfb4e. Verified packaged R0/R2 decoders separately reconstructed the same object. Global symbol names/types equal R158; no unresolved symbols; object growth is 32 bytes.

Critical: none.

Important: none.

Minor: none.

Independent verification and retained results:

- review.py: strict native-helper probes performed 168 2n/n and 1,008 3n/2n exact Python-divmod comparisons across widths 1 through 256, saturated/non-saturated/zero/maximal quotient families, exact private capacities, output/work canaries, and input immutability. 588 cases place A in the parent scratch prefix adjacent to child work. All passed.
- review.py: 25,524 public native query comparisons against independent finite smooth-width enumeration and allocation recurrence, including gate edges, irregular widths, powers-of-two boundaries and near-SIZE_MAX shapes. All passed. The unchanged multiplication scratch query is used as the callee resource contract, rather than re-proving multiplication scratch.
- tests/r159/test_budget.py: 4/4 tests passed (9.184 seconds in budget.log).
- tests/r159/contracts.py on rebuilt exact pin: 32 guarded divisions, 96 atomic validation errors, 4 overflow queries passed. Same counts passed against strict native-helper build, excluding successful fallback as an explanation. Covers queried, R158 old, and documented minimum reservations, both guard edges, normalization shifts 0/63; exact reservations are 68,552 / 529,624 / 2,219,288 bytes for the three maintained shapes.
- tests/r159/prove.py: eight residual-composition lemmas plus interval and saved-residual non-interference lemmas all UNSAT, Z3 5.3.3. These assume child arithmetic and bounded disjoint spans; not a full algorithm/compiler/ISA proof.
- tests/r159/mutate.py: 6/6 isolated non-equivalent mutants killed by assertion failure (exit 1), excluding compile errors. Includes premature product overwrite, lost residual, alias, and too-small/old-excess query faults.
- reconstruct.py: R0 and R2 equality, baseline/candidate global-symbol equality, and no-import check all passed.

Exact reproduction commands (run from Kru-R159 except absolute reviewer script paths):

```bash
export PATH=/workspace/scratch/cba11bfbf5bc/dev-bin148:$PATH
export LD_LIBRARY_PATH=/workspace/scratch/cba11bfbf5bc/dev-tools148/usr/lib/x86_64-linux-gnu
export PYTHONPATH=/workspace/scratch/cba11bfbf5bc/dev-python154
export PYTHONDONTWRITEBYTECODE=1
taskset -c 1 python3 /workspace/scratch/cba11bfbf5bc/r159-review/review.py
taskset -c 1 python3 /workspace/scratch/cba11bfbf5bc/r159-review/reconstruct.py
taskset -c 1 python3 -m unittest tests.r159.test_budget -v
KRU_BIG159_OBJECT=/workspace/scratch/cba11bfbf5bc/r159-review/origin.o taskset -c 1 python3 tests/r159/contracts.py
KRU_BIG159_OBJECT=/workspace/scratch/cba11bfbf5bc/r159-review/probe.o taskset -c 1 python3 tests/r159/contracts.py
taskset -c 1 python3 tests/r159/prove.py
taskset -c 1 python3 tests/r159/mutate.py
```

Every listed executed command exited 0. Exact build flags, compiler/assembler/linker commands, private input construction, query enumeration, and checks are retained in review.py. Decoder commands and checks are retained in reconstruct.py. Logs are review.log, budget.log, contracts.log, strict-contracts.log, proofs.log and mutations.log; machine-readable independent summaries are result.json and reconstruction.json.

Declined to judge:

- Full/runtime project gates and the separately repaired native-driver version strings/pins. The owner reports the initial VERSION159/native-driver158 mismatch was repaired and full gates are rerunning. Those are outside this frozen core review and must be checked before whole-project completion.
- Unfinished documentation, benchmark conclusions, final archives/fresh extraction, broad speed or RAM/RSS claims, public release qualification and novelty. No performance study was run by this reviewer.
- Exhaustive arithmetic correctness, proof of all ISA instructions or compiler correctness. Bounded executable checks and the explicitly scoped development lemmas provide evidence, not those stronger guarantees.

Parent disposition: the review approves only the frozen core. Full/runtime, revision launcher, benchmark claims and archive/fresh checks are separate gates recorded in direct-verification.json and the external final Qualification packet. No exhaustive ISA/compiler proof, public release or novelty claim is made.
