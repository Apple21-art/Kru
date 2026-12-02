"""One current guide; derive measured claims from the completed frozen experiment."""
from pathlib import Path
import json
R=Path(__file__).resolve().parents[2];E=R/'evidence/r159'
a=json.loads((E/'final/study-analysis.json').read_text());m=json.loads((E/'final/study-manifest.json').read_text());b=json.loads((E/'budget-analysis.json').read_text());v=json.loads((E/'direct-verification.json').read_text());d=json.loads((E/'decoder.json').read_text())
assert a['complete'] and len(v)==139 and all(x['returncode']==0 for x in v)
labels=[('division_all','All division'),('multi_minimum','Minimum workspace'),('multi_expanded','Expanded workspace'),('large_quotient_validation','Inherited large quotients'),('irregular_holdout','Irregular holdouts'),('word_division','Word control'),('multiplication','Multiplication control')]
table='\n'.join('|'+label+'|'+str(a['families'][key]['cases'])+'|'+f"{a['families'][key]['geomean_new_old']:.4f}"+'|'+f"{a['families'][key]['geomean_new_gmp']:.4f}"+'|' for key,label in labels)
budget='\n'.join(f"|{r['an']}/{r['bn']}|{r['budget_bytes']//1024}|{r['recursive_fits'][0]}/{r['recursive_fits'][1]}|{1/r['new_old']:.2f}×|{r['ci95'][0]:.3f}–{r['ci95'][1]:.3f}|" for r in b['rows'])
worst=max(r['new_old'] for r in a['rows'] if r['mode']>0);loss=sum(r['new_old_ci95'][0]>1 for r in a['rows'] if r['mode']>0);aa=sum(r['aa_ci95'][0]>1 or r['aa_ci95'][1]<1 for r in a['rows'])
s=f'''# Kru R159 — working guide

Private developer iteration · 7 November 2026. One current result, navigation map
and reproduction guide. RXXX builds remain private. No public experimental
release or Kru-Forge novelty claim.

## What changed

The recursive division estimate and correction used separate full product buffers.
Their values are needed at different times: the saturated estimate computes
qhat*B1, saves its residual into rh, and finishes reading that product. Only then
does qhat*B0 become live. Both products now occupy the same2n-word storage.
The remainder and candidate remain separate. No arithmetic operation, leaf32,
recursive split, eligibility threshold, normalization, quotient-width rule,
public validation or scalar/ADX policy was changed.

| Dividend/divisor limbs | R158 fast scratch | R159 fast scratch | Saved |
| --- | ---: | ---: | ---: |
|1029/513|76,984B|68,552B|8,432B|
|5121/4097|598,984B|529,624B|69,360B|
|32773/16385|2,497,544B|2,219,288B|278,256B|

These are actual queried caller-workspace requirements, tested with exact-sized
protected-page buffers. The established smaller minimum workspace still computes
the same division and may select a slower algorithm. This is not process peak RSS.
Relative to R157's preserved3,332,312B query, the last shape now needs about a
third less fast scratch; that is byte accounting, not chained timing evidence.

The tradeoff is explicit: the native object grows48,032→48,064B (+32B), while
.text grows41,496→41,528B. There are8B writable data,0B BSS, no imports and the same
16 visible ABI symbols. The48KiB object budget has1,088B remaining. CLI/image-only
sizes stay14,712/13,816B with only revision-label bytes changed. Standalone Math52
21,072B and matrix8,560B are unchanged, as are all five compiler-stage pins and
12of13 runtime registry rows. Installed total,RSS,energy and startup are UNKNOWN.

## Measured speed

Completed266-case native-library matrix on {m['cpu']}, GMP{m['gmp_version']}.
The same258 inherited shapes and8 declared irregular holdouts were retained.
Ratios below are R159/R158 and R159/GMP; lower is better. Descriptive family
geomeans have no family confidence interval. These are checked native library
calls versus GMP mpn's valid-input API, not Kru-source compiler or NumPy results.

| Family | Cases | R159/R158 time | R159/GMP time |
| --- | ---: | ---: | ---: |
{table}

All losses are retained. {loss} division shapes have unadjusted per-shape intervals
above1 versus R158; the worst ratio is {worst:.3f}. {aa}of266 A/A intervals exclude1.
Small differences need those null controls and the raw data. GMP remains the
stronger broad baseline; no universal or all-CPU speed victory is claimed.
Matrix/NumPy and source compiler algorithms were not modified.

A separate study gives both versions exactly the same public scratch allowance
and identical input/output/work addresses. True below means the recursive path
fits; False means the established minimum-workspace fallback is selected.
Speedup is old/new time; the interval is for new/old time.

| Dividend/divisor limbs | Scratch KiB | Recursion fits R158/R159 | Speedup | New/old95% interval |
| --- | ---: | --- | ---: | --- |
{budget}

Twelve prespecified case/budgets include both-fit and neither-fit controls. Five
input blocks xthree rotated single-call trials; ctypes overhead is included and
Python exact divmod is outside timing. It compares caller scratch only, not GMP
under a matched RAM ceiling, total process RAM, stack, or startup. Raw/A-A rows
are retained even when intervals overlap. A capacity crossover is useful under
that capacity and does not imply unrestricted throughput superiority.

## Safety and reasoning

Work layout in bz_3n is qhat[n],rh[n+1],prod[2n],candidate[2n+1], then child work.
The first product is consumed before rh is saved; the second multiplication may
therefore overwrite prod without touching rh. The non-saturated path never
constructs the first product. Zero-quotient early return remains unchanged.
Nested bz_2n calls retain their3m-word input snapshot strictly before child work.

W3(m)=6m+2+max(W2(m),multiply_scratch(m)). R158's destination-based schedule needs
W2(n)=3(n/2)+W3(n/2)=9n/2+2+max(...). LeafW2=2n+1 is unchanged. A literal64-limb
private division now fits355scratch words (96+194+65), versus R158419/R157611.
A literal saturated32-limb estimate fits259words; its dedicated test protects
the product/remainder ordering. Query and actual layout are updated together.
Overflow/address checks and old larger/minimum reservations remain legal.

This is ordinary exact liveness scheduling, not an original multiplication or
division family. Private helper failures may leave intermediate destinations;
public argument-validation errors preserve buffers, and production fallback
resets outputs. Linux x86-64 SysV only. uint64 little-endian limbs; live mapped
typed spans supplied by the caller. Inputs may alias each other; q/r/work must
be disjoint from each other and inputs. Odd/unequal/leading-zero lengths remain
supported. This unsafe ABI cannot authenticate pointer ownership. Arithmetic
is variable-time, not a constant-time cryptographic API.

Compact quotient capacity is max(1,trim(a)-trim(b)+1) with documented scratch-free
early exits. Legacy quotient>=an, remainder>=bn, minimum scratchan+bn+1. A zero
optional fast query normally selects minimum scratch, not zero scratch.

## Evidence and limits

The literal355-word witness failed before the production edit with CAPACITY,
then passed with exact quotient/remainder and canaries. Four maintained methods
include648 generated recursive/saturated cases, literal branch cases and public
query budgets. Native and strict-no-fallback variants each pass3,768 exact
divisions,264 expanded calls,24 atomic errors,78 query checks and80 trimmed
inputs. Each also passes32 protected-page calls,96 atomic validation failures
and4 overflow queries. Six isolated compiled mutants are killed (four arithmetic/
lifetime faults,two resource faults). Syntax failures do not count.

Ten Z3 lemmas are UNSAT for residual composition, scratch intervals and saved
remainder non-interference. They assume exact child arithmetic and bounded
caller spans; this is not a full division/ISA/compiler proof. GNU/LLVM decode
agreement covers {d['matching_instruction_boundaries']:,} boundaries and {d['text_bytes']:,} text bytes;
it checks encodings separately from arithmetic and ABI.

The independent read-only core review found no remaining Critical/Important/Minor
issue. It separately passed1,176 strict native private divisions (588 nested-input
cases),25,524 query comparisons and R0/R2 byte-identical reconstruction. These
are bounded checks, not additional100k source programs. Retained harnesses, exact commands and
limitations are in evidence/r159/FINAL-REVIEW.md and review/. Whole-project
qualification is separate: actual ./kru test --full passes118 groups and runtime
passes21, including no-host-tool and17 showcase integration. All five compiler
ledgers reproduce byte-for-byte. Initial version-label CLI failure is retained
with its repaired fresh-extraction test. A second run caught an old private
null-input fixture assuming the former scratch bound. Its independently derived
insufficient capacity was corrected, and the older mutant runner now requires
a clean control. Failure logs and focused repairs are retained; production
arithmetic bytes did not change for either fixture repair.

Both delivery archives get CRC/SHA manifest checks. Fresh working-kit checks
repeat new numerics,native ABI/arithmetic,no-host/showcases and five-ledger
reproduction; they do not repeat all unchanged frontend tests. Every retained
working file is compared with the verified source tree. The complete archive
keeps historical reports/raw data; the working kit keeps all maintained source,
headers and tests with this single current guide.

## Measurement method

Five input/layout seeds xfive paired rotated trials, two calibration rounds,
20ms target batches, CPU0, CLOCK_MONOTONIC_RAW plus thread-CPU clocks. All full
products or quotient/remainder buffers are checked against GMP after every
batch. Allocations/setup occur outside the timed library calls.

Old/new/A-A share output/remainder/work addresses within each seed with five
cacheline offsets. They use the same maximum calibrated batch count; GMP's
batch calibrates separately. Each Kru version receives its own queried capacity,
with common backing allocation sized to the maximum, so this is not a peak-RSS
measurement. Student-t95% on5seed mean paired-log-ratio blocks,df4, assumes
approximately normal independent block means; no multiplicity adjustment,
familyCI or physical replication. A/A results remain visible. Full regression
and independent execution checks precede timing. Earlier release measurements
are historical and never pooled. QEMU checks test ISA compatibility, not speed
on physical alternative CPUs. No measured i586, ARM, energy or cold-start gain.

## Next private investigations (not implemented)

- The normalized worker selects reciprocal estimates only for qn>=32. The
  observed17-limb recursive leaves therefore use hardware division per digit.
  Their divisors all share the normalized top word; one reciprocal carried from
  the outer call may amortize setup across the tree. Prove that high-word
  invariant and measure context-passing overhead; preserve the public crossover.
- Construct normalized dividend chunks directly from input, removing the full
  anorm[na+pad+1] copy. Prove shift0/1/31/63, padding and highest-carry boundaries;
  restore explicit size/index-overflow guards that the old allocation implied.
- Choose recursive depth from available scratch so intermediate budgets can use
  a shallow recursive tree instead of whole-input schoolbook fallback. A query
  must remain a truthful guaranteed bound, not a promise based on favorable data.

These are hypotheses requiring a new isolated iteration, exact native/independent
oracles and the complete matched shape matrix. None is an R159 performance claim
or an original-research publication.

## Source map and reproduction

| Purpose | Location |
| --- | --- |
| Changed layout and exact query | runtime/bigint53/bz_div.c |
| Public ABI and development originator | include/kru_bigint53.h; runtime/bigint53/kru_bigint53.c |
| Native ledger and pinned images | runtime/bigint53/kru_bigint53.S; libkru_bigint53.o.hex; libkru_bigint53.bundle.hex |
| Existing scalar/ADX arithmetic | runtime/bigint53/submul148.S; submul157.S; div155.S |
| Literal tests,guards,proofs,mutants | tests/r159/ |
| Native and fixed-capacity benchmarks | benchmarks/r159/ |
| Current verification and raw data | evidence/r159/; final/; review/ |
| Freeze/verify/package | tools/development/freeze_runtime159.py; verify159.py; fresh159.py; package159.py |
| Compiler source/SSA/machine | compiler/frontend/source37.S; compiler/ssa/ssa37.S; compiler/machine/machine37.S |
| Requirements and showcases | requirements/; docs/spec/; tests/conformance/; examples/showcase/ |

```sh
./kru fast-build examples/showcase/01_mixed_integers.kru ./demo
./kru runtime object bigint53 ./bigint.o
./kru test --full
./kru test --runtime
python3 tools/development/rebuild_stages.py
python3 tools/development/check_runtime140.py
```

Normal reconstruction uses first-party pinned machine code. C originators,GCC,
as/strip,Python/Z3,GMP,LLVM,NumPy and QEMU are development tools, not added runtime
requirements. Developer byte reproduction uses GCC13.3/binutils2.42 plus test
packages; see benchmarks/r159/README.md for replay in a new evidence directory.

The native linker's16,384B input-object cap excludes these complete BigInt
objects; full-object ABI tests use GNUld. Native BigInt is not a Kru-source type.
Source ceilings remain511global core records,254vregs/function,64functions and
12parameters. General runtime source aggregates,refs/arenas,traits/generics,
strings and first-class floats remain gaps. No new Codex BLOCKER is VERIFIED.
303requirements/131BLOCKERs,100k distinct programs,1TiB streaming,self-hosted fixed
point,DDC,real i586 and a second ISA remain unfinished separate obligations.
'''
(R/'KRU.md').write_text(s);print('guide bytes',len(s.encode()))
