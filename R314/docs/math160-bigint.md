# R160 BigInt reciprocal reuse experiment — rejected

The reciprocal reuse candidate is **not included in the runtime**. Its exact
arithmetic checks passed, but the completed paired matrix did not establish a
useful throughput improvement for the added code and stack. R159 production C,
assembly, pinned images, public header and BigInt registry row are unchanged.
The candidate and baseline source are retained in `benchmarks/r160/bigint/`.

## Hypothesis and invariant

R159's normalized worker computes a reciprocal only for quotient widths at least
32. Smooth recursive divisions commonly reach 17-limb leaves, which otherwise
use hardware division for each estimated digit. The candidate computes a
reciprocal lazily at the first outer recursive chunk and passes it through the
private recursive calls and normalized worker. The public schoolbook crossover
remains 32 digits. No leaf threshold, workspace query, padding, normalization,
submul scalar/ADX selection or public validation rule changes.

The high divisor word is invariant by induction on the recursive call graph.
A `2n/n` call splits into `3m/2m` calls with `m=n/2` and the same divisor pointer;
the divisor endpoint is therefore unchanged. A `3m/2m` estimate recurses on the
upper `m` divisor limbs, starting at `B+m`, whose last index is
`m+(m-1)=2m-1`, the parent's last index. The saturated estimate makes no recursive
division. Both sequential calls in `2n/n` retain this property, as do all outer
chunks sharing `bnorm`. Low padding leaves the high endpoint unchanged, and
normalization gives that endpoint a set high bit before recursion starts.

For radix `D=2^64` and normalized high word `d`, the supplied reciprocal is
`floor((D^2-1)/d)-D`. Because `D/2 <= d <= D-1`, it lies in `[1,D-1]`; zero can
represent an absent reciprocal without losing a valid value. The existing
Moller/Granlund estimate and correction arithmetic is unchanged. These are
call-graph and integer arguments, not a full C, compiler or ISA proof.

## Result and footprint

The observer uses the complete inherited R159 matrix: 266 fixed shapes, including
all 258 inherited shapes and eight irregular holdouts. Five input/layout seeds,
three rotated paired trials per seed, two calibration rounds and 5ms target
batches ran on CPU0. Other task work was assigned CPUs1–8. Calls use the same
input/output/remainder/work addresses within each seed and five cacheline
offsets; old/new/A-A use the same maximum calibrated batch count. GMP calibrates
separately. All full outputs are compared with GMP after every batch.

Host: Intel Xeon Platinum 8573C; GCC13.3; GMP6.3.0; Linux x86-64;
one thread. This compares the checked native Kru ABI with GMP's valid-input
`mpn` API. It does not measure Kru-source compiler algorithms.

Ratios are candidate/R159 and candidate/GMP elapsed time; lower is better.
Family geomeans are descriptive and have no family confidence interval.

| Family | Cases | Candidate/R159 | Candidate/GMP |
| --- | ---: | ---: | ---: |
| All division | 186 | 1.00189 | 1.65548 |
| Actual recursive division | 59 | 1.00387 | 2.15802 |
| Minimum workspace | 53 | 1.00572 | 1.71058 |
| Expanded workspace | 95 | 1.00145 | 1.86771 |
| Inherited large quotients | 16 | 0.98855 | 2.39454 |
| Irregular holdouts | 8 | 0.99889 | 2.67749 |
| Word control | 38 | 0.99766 | 1.16983 |
| Multiplication control | 80 | 0.99975 | 1.43249 |

Of the 59 recursive shapes, two per-shape 95% intervals lie below one and none
above one. The worst recursive ratio is 1.27090, interval 0.99584–1.62193.
Across all 266 shapes there are four intervals below one and four above one;
seven A/A intervals exclude one. The 53 recursive shapes with leaves below 32
have geomean 1.00422; their thread-CPU ratio is 1.00439. This does not isolate a
convincing benefit hidden by the unchanged 32-limb leaves. Every loss, individual
interval and A/A row remains in `evidence/r160/bigint/study/study-analysis.json`.

Per-shape intervals are Student-t95% on five seed mean paired log-ratio blocks,
df4, assuming approximately independent normal block means. There is no multiple
comparison correction or physical CPU replication. Small apparent changes must
be read alongside the null controls. GMP remains faster on the broad measured
families; no universal performance claim follows from this experiment.

The stripped native object grows 48,064→48,128B (+64B), and `.text` grows
41,528→41,592B. Writable data remain 8B, BSS0B, imports0 and visible ABI symbols16.
GCC stack-usage reports `bz_2n`112→128B, `bz_3n`176→176B,
`normalized155`144→144B and the public implementation464→448B. The extra
recursive argument increases a frame on every recursive level. These are
compiler frame reports, not a measured process stack/RSS bound. Public scratch
requirements are unchanged. The small positive footprint and lack of clear
throughput gain justify rejection, rather than a new runtime complexity cost.

## Arithmetic and resource checks

The two instruction-count regression witnesses were run before the edit:
exact 1029/513 public fast division used 517 hardware `wide_div` calls, and a
17-limb private leaf used17. Both tests failed the intended one-setup assertion.
The candidate passes both with one hardware division. Instrumentation exists
only in the development probe, and exact quotient/remainder checks precede each
instruction-count assertion. Retained red/green logs record the result.

Five candidate test methods also check 24 actual native recursive paths with
normalization0/1/31/63, every observed leaf endpoint, the unchanged public31/32
digit crossover, and198 exact native saturated private estimates through n544.
The old leaf/resource tests pass five methods, including648 generated recursive
and saturated cases. Native and strict-no-fallback objects each pass3,768 exact
Python divisions,264 expanded-workspace calls,24 atomic errors,78 dispatch
queries and80 trimmed inputs. Each passes32 protected-page divisions,96 atomic
validation errors and4 overflow queries. Additional actual-object SysV wrappers
each pass48 guarded divisions through32773/16385 limbs with shifts0/1/31/63,
checking callee saves, direction flag, stack arguments and Python exact results.

Six inherited real compiled arithmetic/lifetime/resource mutants were killed
while the candidate occupied the production source paths; compilation errors
were excluded. The retained candidate probes and native/public oracles are the
reproducible R160 checks. No new production mutation obligation arises from the
rejected experiment. Full-project qualification is performed by the integrator.

## Reproduction

The build helper originates the **retained rejected candidate**, not production,
without changing assembly ledgers, images or registry. The baseline rebuild
matches the immutable R159 pinned object's SHA256
`1c4fc676daef636393b7ef8060c19dbfc981784190117a8082ae03263eddfb4e`.
The measured candidate SHA256 is
`7cb844f0dcf1db487251440f54b96e234d5d0050bcd22cc378b2fc7fbcb4cf16`.

```sh
python3 benchmarks/r160/bigint/build.py
python3 tests/r160/bigint_reciprocal.py -v
python3 tests/r148/oracle.py build/r160/bigint/candidate.so --division-only
python3 tests/r148/oracle.py build/r160/bigint/strict.so --division-only
KRU_BIG159_OBJECT=build/r160/bigint/candidate.o python3 tests/r159/contracts.py
KRU_BIG159_OBJECT=build/r160/bigint/strict.o python3 tests/r159/contracts.py
python3 tests/r160/bigint_abi.py build/r160/bigint/candidate.o
python3 tests/r160/bigint_abi.py build/r160/bigint/strict.o
KRU_BIG160_EVIDENCE=evidence/r160/bigint/replay python3 benchmarks/r160/bigint/study.py
KRU_BIG160_EVIDENCE=evidence/r160/bigint/replay python3 benchmarks/r160/bigint/analyze.py
```

Use an unused evidence directory for timings; manifest-matched completed rows
can resume. The native candidate, strict candidate and baseline use identical
origination flags. The proof of restored production bytes is in
`evidence/r160/bigint/production-unchanged.json`, compared directly with the
uploaded immutable working-kit ZIP. No BigInt freeze or registry update is needed.
