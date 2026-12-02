"""Generate one current guide from frozen evidence; no historical timing pooling."""
from pathlib import Path
import json
R=Path(__file__).resolve().parents[2];E=R/'evidence/r158';a=json.loads((E/'final/study-analysis.json').read_text());m=json.loads((E/'final/study-manifest.json').read_text());b=json.loads((E/'budget-analysis.json').read_text());v=json.loads((E/'direct-verification.json').read_text());assert len(v)==137 and all(x['returncode']==0 for x in v)
labels=[('multi_minimum','Minimum workspace'),('multi_expanded','Expanded workspace'),('large_quotient_validation','Inherited large quotients'),('irregular_holdout','New irregular holdouts'),('division_all','All division'),('word_division','Word control'),('multiplication','Multiplication control')]
table='\n'.join('|'+label+'|'+str(a['families'][key]['cases'])+'|'+f"{a['families'][key]['geomean_new_old']:.3f}"+'|'+f"{a['families'][key]['geomean_new_gmp']:.3f}"+'|' for key,label in labels)
budget='\n'.join(f"|{r['an']}/{r['bn']}|{r['budget_bytes']//1024}|{r['recursive_fits'][0]}/{r['recursive_fits'][1]}|{r['new_old']:.4f}|" for r in b['rows'])
worst=max(r['new_old'] for r in a['rows'] if r['mode']>0)
loss=[r for r in a['rows'] if r['mode']>0 and r['new_old_ci95'][0]>1];aa=sum(r['aa_ci95'][0]>1 or r['aa_ci95'][1]<1 for r in a['rows'])
s=f'''# Kru R158 — working guide

Private developer iteration · 7 November 2026. Current result, source map and
reproduction in one document. RXXX builds remain private; no public experimental
release or Kru-Forge novelty claim.

## The change

Recursive division now constructs high quotient digits directly in their final
half of the quotient buffer and its intermediate remainder in the remainder
buffer. After that child returns, its temporary workspace is dead. We snapshot
A0 and the intermediate remainder into reused scratch, then construct the low
quotient and final remainder directly. Four temporary output arrays and their
copy-out disappear. Arithmetic, recursive splits, leaf32, normalization,
quotient-width pruning, public validation and scalar/ADX dispatch stay fixed.

| Large division | R157 scratch | R158 scratch |
| --- | ---: | ---: |
|1029/513 limbs|102,280B|76,984B|
|5121/4097 limbs|807,064B|598,984B|
|32773/16385 limbs|3,332,312B|2,497,544B|

These are actual queried caller-workspace requirements, checked with exact-size
protected-page buffers. They are not process peak RSS. Instrumented readable C
on seven shapes shows unchanged multiplication/recursion/leaf counts, about20%
fewer copied BZ limbs and about25% less scratch. These counts are not hardware
traffic or cycles. The native object shrinks48608→48032B; .text42056→41496B.
Writable data8B/BSS0 and all16 visible ABI symbols stay unchanged. No imports.
The48KiB object budget has1120B remaining. CLI sizes stay14712B/13816B image-only;
standalone math52 stays21072B, matrix8560B. Five compiler stage pins and12of13
runtime registry rows are byte-identical. Total installed/RSS/energy are UNKNOWN.

## Timings and their scope

Full fixed matrix266cases on {m['cpu']}. Paired geometric time ratios below are
R158/R157 and R158/GMP6.3; lower is better. Family means are descriptive, without
family confidence intervals. These are native ABI library calls, not source
compiler/GCC/Clang or NumPy comparisons.

| Family | Cases | R158/R157 | R158/GMP |
| --- | ---: | ---: | ---: |
{table}

All losses remain: {len(loss)} division cases have unadjusted per-shape intervals
above one versus R157; the worst observed division ratio is {worst:.3f}. {aa} of266 A/A intervals exclude one. Consult raw rows and
A/A controls before interpreting small changes. GMP still wins broad families;
there is no general speed or all-CPU victory claim. Matrix/NumPy code is unchanged.

A separate resource-frontier study gives BOTH versions the same provided public
scratch limit and the same input/output/work addresses. Five input blocks,
three rotated single-call trials; ctypes overhead included. Python exact divmod
is outside timing. True means the recursive algorithm fits the provided budget;
False selects the established minimum-workspace fallback. This is not a GMP
memory-budget comparison, nor a bound on total process RAM or stack.

| Dividend/divisor limbs | Scratch KiB | Recursion fits old/new | New/old time |
| --- | ---: | --- | ---: |
{budget}

The resource-frontier rows are a declared constrained-workspace family, not a
universal throughput claim. Four both-fit/neither-fit controls are included.
Their seed-block intervals and A/A observations are in budget-analysis.json.

## Why the memory schedule is valid

For a recursive width n=2m, the first child writes exactly m high quotient words
to q+m and n intermediate remainder words to r. q, r, inputs and work are disjoint
by the established caller layout. Before the second child can overwrite r, its
entire live value is copied into the3m-word A0:r snapshot. The second child's
scratch starts strictly after that snapshot. The first child's work no longer
has a live value. Final q/r copies are unnecessary.

W3(m)=8m+2+max(W2(m),multiply_scratch(m)). The first child needs W3(m); the second
needs3m+W3(m). Thus W2(n)=11n/2+2+max(...), down from17n/2+2+max(...). LeafW2=2n+1
is unchanged. Query and implementation change together; old larger reservations
remain legal. Public minimum-workspace behavior and eligibility thresholds stay
fixed. Private helpers can leave intermediate destinations on internal failure;
public validation remains atomic and production fallback resets outputs.

This is established destination-based construction and lifetime scheduling, not
a new division family. Useful primary context: GMP's divide-and-conquer account
https://gmplib.org/manual/Divide-and-Conquer-Division and Goose's in-place/scoped
storage design https://aardappel.github.io/goose/ . No C/TinyCC production path
is imported from Goose.

## Contract and evidence

Current target: Linux x86-64 SysV. Little-endian uint64 limbs, caller-owned live
mapped typed buffers, checked size/span limits. Odd, unequal and leading-zero
lengths remain supported. Inputs may overlap each other; quotient/remainder/work
must be mutually disjoint and disjoint from inputs. Invalid calls preserve
outputs. This unsafe native ABI cannot authenticate pointer ownership. Arithmetic
is variable-time, not a constant-time cryptographic API.

Legacy division requires quotient>=an, remainder>=bn and an+bn+1 scratch limbs.
Compact quotient capacity is max(1,trim(a)-trim(b)+1), with specified scratch-free
early exits. Zero optional fast query usually selects minimum scratch, not zero
scratch. Address/size guards and the old query eligibility policy are unchanged.

A test first rejected419 scratch words for a64-limb private division (old611),
then passed with full exact quotient/remainder and canaries. Three maintained
unit methods cover the literal budget, recursive halves and exact public queries.
Native and strict-no-fallback oracles each pass3768 exact divisions,264expanded
calls,24atomic errors and80trimmed inputs. Native contracts add32guarded divisions,
96atomic validation failures and4overflow-query cases, including exact new query,
old larger and minimum reservations and both guard edges. Six isolated compiled
mutants (four destination/lifetime faults,two resource-query faults) are killed;
compiler errors do not count. Nine Z3 lemmas are UNSAT for block composition and
abstract word-interval separation. They assume child semantics/disjoint regions;
this is not a whole x86/ABI proof.

A fresh read-only reviewer found no remaining Critical/Important/Minor issue and
reported2832 guarded private cases, recursive live-region assertions, UBSan,
112native ABI-guarded calls and5870unbounded-reference query comparisons. Custom
review harnesses were ephemeral: these are reported review scope, not additional
maintained100k-program fixtures. Retained contracts.py and r155/guards.py were
independently rerun. Whole-text GNU/LLVM decoding agrees on10739boundaries and
41496bytes; decode agreement is a separate check, not semantic proof.

The actual project commands passed117full groups and20runtime groups; full
includes no-host-tool and17-showcase integration. All five compiler ledgers
reproduce exactly. Fresh-archive verification is separately recorded and runs
new numerical, native ABI/arithmetic, no-host/showcase and ledger gates. It does
not repeat the entire unchanged frontend suite. All retained working files are
compared byte-for-byte with the verified source tree.

## Measuring and reproducing

Final study: all258 inherited shapes plus8 predeclared irregular holdouts. The16
inherited large-quotient cases and8holdouts run first, not cherry-picked after
measurement. Five input/layout seeds xfive paired rotated trials, two calibration
rounds,20ms target batches,CPU0,CLOCK_MONOTONIC_RAW plus thread-CPU observations.
All full output buffers are compared with GMP after every batch. Buffers are
preallocated. GMP mpn assumes valid input; Kru retains checked native validation.

Old/new/A-A share output,remainder and scratch addresses within each seed, with
five seed-dependent cacheline offsets, and equal batch counts. Each call receives
its own declared scratch capacity; backing storage covers the maximum. GMP
calibrates its batch separately. This avoids attributing buffer-placement bias
to code changes. A/A controls still expose shared-host variation. Intervals use
Student-t95% on five seed mean paired-log-ratio blocks (df4), approximate normal
independent block means, no multiplicity adjustment or physical replication.

Interrupted earlier AMD and Intel windows used separate buffers and are retained
as incomplete historical data. They are never pooled with final results. Narrow
alignment/padding pilots were inconclusive and are not integrated. Older release
timings are not retroactively relabeled. No cold/startup, energy or physical
other-CPU speed gain is asserted. Focused checks on other cores overlapped some
measurements; full regression began afterward. See manifests for identities.

| Purpose | Paths |
| --- | --- |
| Changed schedule and query | runtime/bigint53/bz_div.c |
| Public ABI / readable originator | include/kru_bigint53.h; runtime/bigint53/kru_bigint53.c |
| Native assembly and pins | runtime/bigint53/kru_bigint53.S; libkru_bigint53.o.hex; libkru_bigint53.bundle.hex |
| Existing scalar/ADX arithmetic | submul148.S; submul157.S; div155.S in runtime/bigint53/ |
| New tests / proof / guards | tests/r158/ |
| Native study / resource frontier | benchmarks/r158/; evidence/r158/final/; evidence/r158/budget-* |
| Current review / trace / resources | evidence/r158/FINAL-REVIEW.md; *trace.json; footprint.json |
| Freeze / verify / package | tools/development/freeze_runtime158.py; verify158.py; fresh158.py; package158.py |
| Compiler frontend/SSA/machine | compiler/frontend/source37.S; compiler/ssa/ssa37.S; compiler/machine/machine37.S |
| Requirements / fixtures | requirements/; docs/spec/; tests/conformance/; examples/showcase/ |

```sh
./kru fast-build examples/showcase/01_mixed_integers.kru ./demo
./kru runtime object bigint53 ./bigint.o
./kru test --full
./kru test --runtime
python3 tools/development/rebuild_stages.py
python3 tools/development/check_runtime140.py
```

Normal reconstruction uses first-party pinned machine code. C originators,GCC,
as/strip,Python/Z3,GMP,LLVM,NumPy and QEMU are development tools,not new production
dependencies. Developer qualification requires GCC13.3-compatible output and
binutils2.42 plus the documented test packages. Benchmark replay is in
benchmarks/r158/README.md; use a new evidence directory.

The existing native linker's16384B input-object ceiling excludes both complete
R157 and R158 BigInt objects; full-object ABI tests use GNUld. Standalone helper
native-link tests are narrower. Native BigInt availability is not a new Kru
source type. Source limits remain511global core records,254vregs/function,
64functions,12parameters. General source runtime aggregates,refs/arenas,generics/traits,
strings and first-class floats remain gaps. No new Codex BLOCKER is VERIFIED.
303requirements/131BLOCKERs,100k distinct programs,1TiB streaming,self-hosted fixed
point,DDC,real i586 and a second ISA remain separate unfinished obligations.
'''
(R/'KRU.md').write_text(s);print('guide bytes',len(s.encode()))
