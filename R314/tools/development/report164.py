#!/usr/bin/env python3
"""Render measured R164 evidence without suppressing preselected losses."""
from pathlib import Path
import json,hashlib,re
R=Path(__file__).resolve().parents[2];E=R/'docs/evidence/r164'
def read(n):return json.loads((R/n).read_text())
def table(head,rows):return '\n'.join(['| '+' | '.join(head)+' |','|'+'|'.join(['---']*len(head))+'|']+['| '+' | '.join(map(str,row))+' |' for row in rows])+'\n'
n=read('evidence/r164/number/comparison.json');c=read('docs/evidence/r164/complex/benchmark.json');q=read('docs/evidence/r164/qr-performance.json');p=read('docs/evidence/r164/pack-costs.json');b=read('docs/evidence/r164/end-to-end.json');d=read('docs/evidence/r164/deployment.json')
s='''# Kru R164 — mathematics, footprint and measured costs

10 November 2026. Private Linux x86-64 development release.

R164 adds 17 source complex operations, bounded certified prime-factor search,
exact high-half multiplication and four native QR/least-squares operations. It
accelerates existing full-u64 modular arithmetic and repairs compiler failures
exposed by composing real numerical code. The loader removes an extra singleton
proof read without enlarging its executable.

There are substantial improvements over R163 and several selected peer wins.
This release does **not** outperform every competitor. Generated complex kernels,
larger QR cases and imported-source build time still need significant work.
The coverage atlas records missing mathematical domains instead of treating a
list of intended features as an implementation.

## Exact modular arithmetic

Serial native loops, one pinned logical CPU, nine randomized rotations and a
candidate A/A repeat. Same R164 compiler for both R163 and R164 source algorithms;
Python, compilation and input generation are outside the timed region. Values
are median nanoseconds per call. Every preselected workload is retained.

'''
rows=[]
for x in n['rows']:
 m=x['median_ns'];peer=m.get('gmp_mpn',m.get('gmp_mpz_preconverted'));rows.append([x['case'],f"{m['old']:.2f}",f"{m['new']:.2f}",f"{m['aa']:.2f}",f"{peer:.2f}",f"{m['c_uint128']:.2f}" if 'c_uint128' in m else '—',f"{x['old_over_new']:.2f}x"])
s+=table(['Case','R163 source','R164','R164 A/A','GMP peer','C uint128','R163/R164'],rows)
s+='''
Full-width odd/even multiply improves about 11x; full-width odd power improves
about 86x and even power about 30x over R163. Small-modulus and tiny-exponent
power beat the measured preconverted GMP mpz peer. Full-width powering still
loses to GMP; general full-width multiply loses to both native C uint128 and
GMP mpn. These are exact-u64 workloads, not an arbitrary-precision GMP defeat.

The GMP multiply peer uses low-level mpn with two-limb preallocated scratch.
Power uses mpz_powm with converted/preallocated inputs and outputs outside timing;
its internal work allocations and u64 extraction remain inside. Kru includes
modular/Montgomery setup on every call. Modulus-zero sentinel adapters are
explicit on both sides. Longer final batches use 2000 multiply or 100 power
repetitions per input packet. Initial shorter reports remain as pilot evidence
because their A/A variability prompted this one longer measurement.

## Complex arithmetic

Seventeen public operations use the existing pair-register source ABI with two
u64 binary64 bit carriers. Scaled product exponents and Dekker compensation
preserve contributions that naive common scaling can erase. This is a finite
arithmetic profile with explicit NaN and zero-divisor rules, not extended C99
complex-infinity semantics or a claim of first-class float/array syntax.

One million scalar native calls per sample, seven alternating rotations. The
native C11/libm reference uses -O3 -march=native without fast-math; its ordinary
finite input packet has the same bit checksums. These routines have different
edge-case/accuracy contracts. Both use the same native observer loop/ABI bridge;
no Python call or compiler process occurs inside the timed region.

'''
s+=table(['Operation','Kru ns','C11/libm ns','Kru/C11 (lower is better)'],[[op,f"{v['median_ns_per_call']['kru']:.2f}",f"{v['median_ns_per_call']['c11']:.2f}",f"{v['kru_over_c11']:.2f}x"] for op,v in c['operations'].items()])
s+='''
These are clear throughput losses. The next compiler work should reduce call,
spill and loop overhead and provide carefully measured specializations. Accuracy
coverage does not justify describing these scalar kernels as faster.

## Native QR

Four handwritten first-party assembly exports factor, solve full-column-rank
least squares, apply Q/Q-transpose and form thin Q. The object is 3744 bytes,
with 2585 text bytes, 40 read-only data bytes, no static writable storage, imports,
heap or syscalls, and at most 576 bytes of fixed stack. Caller buffers/workspace
are explicit; outputs commit atomically after validation and arithmetic succeed.

The following compares direct native LAPACK/BLAS calls using preallocated work
and matched binary64 shapes. Row-major Kru and prepacked column-major LAPACK
layout contracts differ. Required destructive-input copies are timed; layout
packing and allocation are outside both timings. Kru also times span/alias,
finite/environment checks, workspace copies and atomic commits. One thread,
1000-call batches, seven alternating samples. Values are median microseconds.

'''
s+=table(['Shape','Operation','Kru us','LAPACK us','Kru/LAPACK'],[[f"{v['m']}x{v['n']}",x['operation'],f"{x['native_ns_median']/1000:.3f}",f"{x['lapack_ns_median']/1000:.3f}",f"{x['native_over_lapack']:.2f}x"] for v in q['results'] for x in v['results']])
s+='''
The 8x4 solve and Q-application cases beat this native reference LAPACK; 8x4
factor is essentially level. Thin Q and larger shapes lose substantially. This
host uses liblapack/libblas 3.12.1, not a vendor-tuned MKL/OpenBLAS comparison.
No Eigen, NAG, NumPy-wide, SVD or rank-revealing performance claim follows.

QR is unpivoted, m>=n>0 and real binary64. Solve detects exact zero diagonal,
not numerical rank or conditioning. Compensated updates are not scaled at every
intermediate; valid finite inputs can return the documented range error. Near
minimum subnormal scale, quantization limits relative reconstruction accuracy:
the retained eight-minsubnormal case has about 6.95% reconstruction error despite
orthogonal Q. This limitation remains visible in the reference report.

## Selective loading and executable memory

The format-only control keeps all R163 mathematical stencils exactly unchanged.
Moving shared upper proofs beside an authenticated group anchor restores selected
abs to three reads/425 requested bytes instead of four/425. It does not remove
payload hashing. All directory bytes, including offsets, enter authentication.
Group-cache hits still copy/hash each selected payload. File mutation after copy
cannot alter the private executable bytes. Exact reads handle partial results and
EINTR; truncated inputs fail without SIGBUS. Private RW pages become RX only
after authentication/relocation/compaction; unused tail pages are unmapped.

| Storage/mapping | R163 | R164 format-only | R164 current mathematics |
| --- | ---: | ---: | ---: |
| Pack bytes | 81056 | 81056 | 88816 |
| Loader ELF bytes | 13704 | 13704 | 13704 |
| Stencils | 154 | 154 | 162 |
| Selected abs RX arena | 4096 | 4096 | 4096 |
| All67 RX arena | 49152 | 49152 | 53248 |
| Initial current arena reservation | — | — | 61440 |
| Transient Merkle path maximum | 256 | 256 | 256 |

Current math grows the pack by 7760 bytes; that is recorded rather than hidden.
Initial RW reservation and steady RX mapping are distinct from resident pages.
Repeated same-stencil smaps controls found equal nonstack RSS/arena size versus
R163; the format change has no demonstrated RSS improvement. The pack loads the
static dependency closure, including untaken called-function branches, not only
instructions executed at runtime. Proof traversal is not a strict O(K) promise.

New-process wall medians below include launch. Emit also includes output open,
chmod and atomic rename; executing/verifying the emitted program is outside timing.
Frozen R162/R163/R164 emissions are byte-identical; refreshed R164 emissions are
stable separately. The current math's faster all67 test execution must not be
attributed solely to the format. Values are milliseconds.

'''
look={(x['state'],x['case'],x['profile']):x for x in p['timings']}
s+=table(['State','Case','R163','R163 A/A','R164 format-only','R164 current'],[[state,case]+[f"{look[state,case,label]['median_ms']:.3f}" for label in ['R163','R163_AA','R164_format_only','R164_current_math']] for state in ['hot','file_eviction_requested'] for case in ['abs','isqrt','all67_run','all67_emit']])
s+='''
51 hot and 21 eviction-advised samples per case/profile, randomized interleaving.
POSIX_FADV_DONTNEED is advice, **not guaranteed physical cold storage**. Cold
production isqrt regresses in this sample. Fewer reads did not produce a universal
singleton wall-time win. The measured precompiled paths meet a 2ms median on this
host; that does not establish a 2ms source compiler or universal latency bound.

## Complete source rebuilds and footprint

A fresh process rebuilds every sample, with no incremental/result cache. Hot,
empty build/bootstrap and eviction-advised conditions are explicit. Same-host
R163 baselines are rerun; published prior-host timings are not mixed in.
21 hot and nine samples in each other state, baseline A/A retained. Milliseconds:

'''
look={(x['state'],x['case'],x['profile']):x for x in b['timings']}
s+=table(['State','Case','R163','R163 A/A','R164'],[[state,case]+[f"{look[state,case,label]['ms']['median']:.3f}" for label in ['R163','R163_AA','R164']] for state in ['hot','empty_build_cache','file_eviction_requested'] for case in ['tiny','tiny_import','all67_imports','all67_resolved','256_functions']])
s+='''
The imported all67 program now resolves/compiles larger modular source and gets
slower; the same frozen resolved source remains roughly level. Source imports
still traverse modules. Lazy precompiled loading does not fix that cost, and this
release does not claim the original 122ms-to-2ms source-build target is achieved.
Native wait4 peak individual-child RSS medians are unchanged in the five matched
cases: 512/2432/2432/1792/1152 KiB respectively. These are not a sum of simultaneous
pipeline residents, energy measurements or theoretical memory requirements.

'''
s+=table(['Component','R163','R164'],[['Daily installed production content bytes','3034506',d['content_bytes']],['Daily registered runtime objects','14',15],['Source math modules','80','84'],['SSA image bytes','45776','45776'],['Fused compiler bytes','88800','88824'],['CLI bytes','14736','14736'],['Current daily ZIP bytes','—',d['archive_bytes']]])
s+='''
Daily content grows 58896 bytes (1.94%), including the new provider.kru fixture
for self-contained fresh-install validation (11492 bytes). Both production profiles
retain compiler modes, all mathematical sources/runtime objects, native numeric
paths and R0/R2 repair witnesses. The 708553-byte download is compressed once;
normal compilation never decompresses the ZIP. Source/tests/evidence are kept in
the Working Kit, not installed to advertise an artificial mathematical RAM win.

## Compiler fixes and actual limits

* `mul_hi_u64` has two exact u64 inputs, exact result, zero reserved immediate,
  both liveness uses, CSE/demand/renaming integration and safe fixed-register MUL
  lowering. Constants are not misfolded as low multiplication.
* Pair-return PHI trampolines now finish with two initialized correctly tagged
  results and RET2. Strict backend return verification remains intact.
* Legacy HIR can expand past 511 total Machine records. The writer reserves
  exact descriptors/typed trailer within its existing 32768-byte buffer and
  promotes aggregate output to KRMAC161. Each function remains <=511 records;
  the exact 32768-byte boundary succeeds and the next record rejects atomically.
* Import lowering rewrites complete dotted call prefixes while preserving fields.
  Independent review caught a suffix collision (az.x before z.x(...)); the final
  replacement uses the entire matched call prefix and passes fast/build/object.
* New SSA initially exceeded the 49152-byte R2 image limit at 49872 bytes. Offline
  --rosegment removes a redundant page while retaining separate R/NX, RX and
  RW/NX mappings. Final ELF 45776 bytes, bundle 45840, actual R2 reconstruction
  byte-identical. The limit was not raised to conceal an oversized image.

The language still has explicit local/register/wire bounds. It is not an unlimited
source container/generic/tensor system. Full array QR is native caller-buffer ABI,
not unimplemented source-array syntax presented as complete.

## Verification and review

121 existing suite groups passed as a preserved 116-group prefix and a sequential
five-group tail after an execution interruption, followed by no-host and 20
showcase gates. This is honestly recorded as combined qualification, not a
fictitious uninterrupted command exit. The new R164 group passed separately and
is registered as group 122. The preserved driver hash and final driver hash show
that registration change.

* Extended intrinsic and companion suites execute 2338 native programs; 13 source
  and 43 wire negatives cover typing, shapes, capacities and return behavior.
* Exact number theory: 75413 native oracle checks and five compiled arithmetic/
  certificate mutants rejected. Existing exact composite fallbacks remain; bounded
  rho failure is explicit and its budget does not include fixed primality work.
* Complex: 47566 native arithmetic/norm calls plus 2488 contract/normalization/entry
  checks. Exact/high-precision observers found mul <=1, div <=2 and norm <=2
  component ULP on retained corpora. These are observations, not universal bounds.
* Independent numerical review adds 127198 number and 78656 complex checks, with
  zero retained failures. Independent compiler/pack review includes exact buffer
  boundaries, mutable destination aliases, all proofs, 557 private-catalog loads,
  freshly signed malformed entries and proof-page compaction observations.
* QR: 39 reference matrices, 211 atomic errors, 18 tail checks, eight protected-span
  operations and 1750 register/full-MXCSR observations. Independent review adds 73
  protected-input validation probes, 19 high-precision matrices, seven arithmetic/
  solve probes and 30 signaling-NaN slot probes. No scoped important finding remains.
* Pack: 14 current tests pass plus one explicitly frozen-only identity skip;
  frozen format control passes all 15. There are 61 private catalog cases including
  54 freshly signed rejections, mutation/truncation/partial-read controls and all
  162 current layout/Merkle paths verified independently.
* Deployment: deterministic ZIP, manifests/modes, all 15 object hashes and aliases,
  source/typed/IR paths, both numeric paths, all67 source and pack execute/emit,
  no-host/unfused, repair, and fail-atomic tamper rejection pass.

Fresh extraction evidence and archive identities are delivered in the separate
qualification packet. The Working Kit includes source, tests, reports, frozen
format control and raw samples. Production remains first-party .kru/.S. C/Python,
GMP, SciPy/LAPACK, mpmath, SymPy and binutils are developer observers/originators;
none is a linked mathematical production dependency.

## Reproduction and evidence

```sh
./kru test --full
python3 tests/r164/deployment.py
python3 tools/development/rebuild_stages.py
python3 tests/pack164/identity.py
# Run benchmarks serially with a pinned CPU; preserve all workloads and losses:
python3 tests/r164/number_compare.py --mul-reps 2000 --pow-reps 100
python3 tests/r164/complex_bench.py --iterations 1000000 --repeats 7
python3 tests/r164/qr_benchmark.py --run --iterations 1000 --samples 7
python3 tests/pack164/measure.py
python3 tests/r164/measure_builds.py
```

The number benchmark needs the preserved R163 baseline and private compiler built
by tests/r164/intrinsic_build.py; development Python numerical dependencies and
system GMP/LAPACK/binutils are documented per harness. Other exact source/library
and ABI contracts are linked from KRU.md. Detailed data: evidence/r164/number,
docs/evidence/r164/{complex,review-math,review-pipeline,review-qr}, pack-costs.json,
end-to-end.json, qr-performance.json and benchmark-method.json. The initial shorter
numeric timing reports remain with a pilot suffix. All timings are descriptive,
one-host medians with no confidence interval or energy/hardware-counter claim.

Host: '''+n['metadata']['cpu']+'''; logical CPU 0. Native peers, compiler versions,
library hashes and raw samples accompany each observer. Prior Xeon measurements
remain historical evidence and are not used as this release's same-host baseline.

See [the coverage atlas](R164-MATH-ATLAS.md) for BLAS/LAPACK, NumPy/SciPy, Eigen,
GMP/MPFR/FLINT, FFTW, SymPy, Mathlib, NAG and sparse/tuned-backend gaps and sources.
'''
(R/'docs/R164-ENGINEERING-REPORT.md').write_text(s)
files=sorted(R.glob('stdlib/**/*.kru'));registry=[x.split() for x in (R/'runtime/objects.tsv').read_text().splitlines() if x and not x.startswith('#')]
(E/'inventory.json').write_text(json.dumps(dict(source_modules=len(files),source_bytes=sum(p.stat().st_size for p in files),textual_function_declarations=sum(len(re.findall(r'^fn ',p.read_text(),re.M)) for p in files),declaration_count_includes_helpers_and_compatibility=True,runtime_objects=[x[0] for x in registry]),indent=2)+'\n')
print('Rendered',len(s),'characters')
