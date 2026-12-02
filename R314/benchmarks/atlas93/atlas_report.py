#!/usr/bin/env python3
"""Non-promoting Codex/Atlas v1+v2 evidence map for current measured R93 artifacts."""
import collections,csv,hashlib,json,pathlib,statistics as S
ROOT=pathlib.Path(__file__).resolve().parents[2]
E=ROOT/'docs/verification/r93'
INV=ROOT/'requirements/KRU_1_0_REQUIREMENTS.tsv'
SPEC=ROOT/'docs/spec/KRU_CODEX_REVISED_6.txt'
ATLAS1=ROOT/'docs/references/Kru Codex R6 Review, Proposed Additions and Source Atlas.md'

def load(p):return json.loads(p.read_text())
def fmt(x):return f'{x:.2f}'
inv=list(csv.DictReader(INV.open(),delimiter='\t'))
assert len(inv)==303 and len(set(x['id'] for x in inv))==303
sc=load(E/'scalar-full/results.json');foot=load(E/'footprint.json');st=load(E/'stream.json');conf=load(E/'conformance.json')
rows=[];supported=0
for name,n in sc['iterations'].items():
    ms={m:S.median(r['seconds'] for r in sc['runtime'] if r['workload']==name and r['implementation']==m)*1000 for m in ('kru','gcc','clang')}
    builds={m:S.median(r['seconds'] for r in sc['builds'] if r['workload']==name and r['implementation']==m)*1000 for m in ('kru','gcc','clang')}
    rows.append((name,n,ms,builds))
assert len(rows)==6
cases=[r for r in foot['cases'] if r['compiler']=='R93'];assert len(cases)==13
assert len([r for r in foot['cases'] if r['compiler']=='R92'])==13
assert all(foot['cases'][i]['binary_sha256']==foot['cases'][i+1]['binary_sha256'] for i in range(0,26,2))
checks=collections.Counter(x['result'] for x in conf['cases'])
assert checks['PASS_WITNESS']==17 and checks['GAP_CONFIRMED_NOT_CONFORMANT']==4
counts=collections.Counter(x['priority'] for x in inv)
assert dict(counts)=={'BLOCKER':131,'SHOULD':116,'NICE':25,'DEFER':31}
assert all(x['status'] in ('NOT_ASSESSED',) for x in inv),'R93 must not silently promote requirements'

source_sha={name:hashlib.sha256(p.read_bytes()).hexdigest() for name,p in [('codex_r6',SPEC),('atlas_v1',ATLAS1),('requirements_tsv',INV)]}
raw={
  'codex_requirements':dict(counts),
  'requirements_fully_verified':0,
  'conformance_results':dict(checks),
  'benchmark_domains':{
    'scalar_source_integer':'MEASURED (six programs; three seeds; sampled native process-wall)',
    'showcase_13_compile_footprint':'MEASURED (all 13; matched R92 binaries)',
    'standalone_native_numeric_stream':'MEASURED (32 MiB per input, four matched paths, full SHA)',
    'native_numeric_kernel_abi':'SEPARATE SUBSYSTEM (not evidence of source-level floats, vectors or BigInt)',
    'generic_traits_floats_aggregates_refs_strings':'UNSUPPORTED / CONFIRMED GAPS',
    'gpu_wasm_i586_aarch64':'UNTESTED / UNSUPPORTED TARGETS',
    '1_tib_stream_24h_soak_100k_programs':'NOT RUN (Codex Ch115 long-haul gates)',
  },
  'review_basis_sha256':source_sha,
  'part2_note':'Atlas v2 is provided in this conversation, not embedded in R92 docs/references; map below uses the supplied Part 2 headings without claiming that it is a repository source file.',
  'host':sc['environment'],
  'scope':'R93 is a development benchmark/evidence release. No compiler semantics or native compiler stage changed.'
}
(E/'coverage.json').write_text(json.dumps(raw,indent=2)+'\n')

lines=['# Kru R93 — Atlas v1 + Part 2 / Revised 6 evidence report','',
       '**Status:** Benchmark and verification infrastructure, **not** a new SSA optimizer. Compiler-stage binaries remain R92. The original atlas v1 is checked into `docs/references`; the v2 expansion was supplied in the Oct 27 conversation. This document explicitly maps both without mislabeling their provenance.',
       '',f"Codex SHA-256 `{source_sha['codex_r6']}` · Atlas v1 SHA-256 `{source_sha['atlas_v1']}`.",
       '', '## Full Codex Chapter 115 evidence boundary','',
       f"- **{sum(counts.values())} requirements:** {counts['BLOCKER']} BLOCKER, {counts['SHOULD']} SHOULD, {counts['NICE']} NICE, {counts['DEFER']} DEFER; **0 assessed VERIFIED**. Witnesses do not promote requirement statuses.",
       f"- **{checks['PASS_WITNESS']} implementation witnesses**, **{checks['GAP_CONFIRMED_NOT_CONFORMANT']} explicit gaps** (runtime aggregates, references/arenas, traits, strings).",
       '- Native GCC and Clang references are **development benchmark oracles only**; all `.kru` compilation uses pinned native first-party stages.',
       '- The performance trials are 9 interleaved process-wall trials with two warmups and three compiler build trials per workload. No affinity isolation/frequency control was available; there is a shared 4-CPU quota.',
       '- Python independently computes and validates the full 32-bit outputs for three seeds. The full-size timed run skips Python runtime measurements after correctness validation, to avoid unrelated slow interpreter trials.',
       '', '## Matched scalar native process-wall, full workload sizes', '',
       '| Case | Iterations | Kru ms | GCC -O2 ms | Clang -O2 ms | Kru / faster C baseline |',
       '|---|---:|---:|---:|---:|---:|']
for name,n,ms,builds in rows:
 lines.append(f"| {name} | {n:,} | {fmt(ms['kru'])} | {fmt(ms['gcc'])} | {fmt(ms['clang'])} | {fmt(ms['kru']/min(ms['gcc'],ms['clang']))}× |")
lines+=['', '**Interpretation:** mixed results, not blanket parity. Clang has a large LCG advantage; other kernels are closer and/or favor Kru on this virtual CPU. Absolute times are only a few milliseconds and include process startup. These are not evidence about rich data structures, floats, real games, or general real-world superiority.',
         '', '## Build, footprint and reproducibility', '',
         f"- {len(cases)} showcase `.kru` programs built and executed with R93; each result was **byte-identical** to R92 on the same source.",
         f"- Median showcase build wall time across cases: **{fmt(S.median(x['build_wall_ms']['median'] for x in cases))} ms**; slowest case median **{fmt(max(x['build_wall_ms']['median'] for x in cases))} ms**.",
         f"- Median measured peak compiler RSS: **{fmt(S.median(x['build_peak_rss_kib']['median'] for x in cases))} KiB**; largest case median **{fmt(max(x['build_peak_rss_kib']['median'] for x in cases))} KiB** (GNU time process RSS).",
         f"- Executable sizes among showcases: **{min(x['binary_size_bytes'] for x in cases):,}–{max(x['binary_size_bytes'] for x in cases):,} bytes**; measurement does not include data/resources for an actual application.",
         '- The resource gate is explicitly **showcase-only**, not a memory guarantee for arbitrary scripts or future targets.',
         '', '## Streaming i32-add (native numeric41, not source-level arrays)', '',
         f"- {st['total_input_bytes']/(1<<20):g} MiB input + {st['output_bytes']/(1<<20):g} MiB output; every timed path matched independently computed full-output SHA-256 `{st['correct_full_output_sha256']}`.",
         '', '| Implementation | Median wall ms | Median process peak RSS KiB |', '|---|---:|---:|']
for name,metrics in st['implementations'].items():
 lines.append(f"| {name} | {fmt(metrics['median_wall_ms'])} | {metrics['median_peak_rss_kib']:g} |")
# Additional runtime-only numeric kernels are independently measured and do not
# imply source-level arrays/float/low-precision or general BigInt semantics.
extra=[]
for fn in ('numeric41.json','numeric43.json','numeric49.json','bigint-vs-gmp.csv'):
 if (E/fn).exists():extra.append(fn)
lines+=['', '**Interpretation:** Direct native Kru is competitive with direct C on this specific stream. Kru’s public command adds substantial wrapper/integrity/atomic-publication overhead, which is the next actionable target. These are not identical I/O interfaces: the bare Kru native kernel writes to redirected stdout, while C writes its own output descriptor; both are unbuffered. RSS does not include the kernel page cache. The suite does not meet the 1 TiB streaming gate.',
        '', '## Additional standalone native numeric ABI benchmarks', '',
        '- Supplementary raw evidence: ' + ', '.join('`'+x+'`' for x in extra) + '.',
        '- `numeric41.json` compares 1,048,576-element f64 add/mul/axpy/sum/dot on preallocated arrays with GCC `-O3` and NumPy. Reduction orders and threading may differ.',
        '- `numeric43.json` compares requested worker counts 1/2/3/5/auto on six kernels, at 1,048,576 elements. Small fast reductions can **lose** performance when parallelized.',
        '- `numeric49.json` measures 16 f16/bf16/FP8 conversion pairs over source sizes from 64 KiB to 64 MiB. IEEE/format corner-case correctness is tested in the separate native runtime suite.',
        '- `bigint-vs-gmp.csv` uses 9/5 paired division trials over four sizes, checking every quotient/remainder against GMP. Kru gets roughly **25× slower** at 1,048,576 dividend bits on this host; the BigInt backend is a major research gap.',
        '- The native runtime **11-suite test** and compiler **63-suite test** are independent of these throughput results; neither establishes 1.0 source-level API availability.',
        '', '## Atlas-to-Codex implementation/testing map', '',
        '| Atlas v1 source area | Atlas v2 step / theme | Codex chapter / gate | R93 evidence | Status |',
        '|---|---|---|---|---|',
        '| Testing & evidence Tier 6 | Step 1 visible results | Ch 115 differential & matched C | Six scalar programs, independent full-width oracle, raw trials | Partial |',
        '| Compiler & bootstrap Tier 2 | Step 0 trust chain | Ch 115 bootstrap | Inherited pinned stages and `./kru test --full`; stage source byte identity tracked earlier | Partial |',
        '| Conformance & spec Tier 2/6 | Step 2 traceability | Appendix R | All 303 requirements retained; 17 witnesses/4 gaps | Partial |',
        '| SSA algorithms Tier 4 | Step 4/5 SSA+allocation | Ch 111–112 | R90–R92 graph/CSE tests, stage pinned; no general growable IR yet | Partial |',
        '| ABI/ELF Tier 5 | Step 6 SysV ABI | Ch 115, D5/D6 | Scalar L2 fixtures only, not complete abi-cafe struct/interoperability | Partial |',
        '| Memory/concurrency/security Tier 7 | Step 7/8 aggregates & arenas | Vol III, VII | Confirmed runtime aggregate and region-reference gaps | Blocked |',
        '| Numerics Tier 8 | Cross-cutting math50–52/numeric41–49 | Vol VI, Ch 115 | Standalone native streaming benchmark; optional numeric runtime suites | Partial |',
        '| Float/SIMD Tier 8 | Cross-cutting A5–A7 | Ch 9, 50, 112 | Standalone native object interface, NOT source-type or math semantic parity | Partial |',
        '| Traits/operator math Tier 8 | Step 9 generics/traits | Ch 32–36 | Confirmed trait fixture gap | Blocked |',
        '| Stdlib/HTTP Tier 9 | Step 10 network app | Ch 116 | Small scalar stdlib showcase, no native HTTP demonstrator | Blocked |',
        '| GPU/WASM/Kru-X Tier 9 | Kru-X cross-cutting | Vol VIII | No target or performance evidence | Not assessed |',
        '', '## Ranked work derived from measured gaps and the atlas','',
        '1. **Public numeric stream fast path:** avoid repeating heavy compatibility-layer work while preserving integrity checks and atomic outputs. Rebench public CLI against a C atomic baseline with full checksum.',
        '2. **LCG optimization gap:** compare Clang code generation, dependence-chain strength reduction and loops (Atlas v2 Step 4 scalar evolution, Step 5 machine-level cost). First establish steady-state/IPC before rewriting.',
        '3. **Real source-language memory semantics:** L3 runtime arrays, L4 regions, and memory-effect SSA, so standalone library achievements become usable in `.kru` source.',
        '4. **Growable SSA + verifier:** relieve fixed record/value limits, add safe transaction proofs and memory-effect handling.',
        '5. **Evidence expansion:** matrix multiply/float/memory bandwidth, multicore, big integers/FP8 and 1 GiB/1 TiB streaming; full 100k fuzz/correctness stress, 24h soak, old/new CPU targets and power measurements.',
        '', '## Reproduction', '',
        '```bash',
        'python3 benchmarks/run.py --scale 1.0 --native-timing-only --trials 9 --warmups 2 --build-trials 3 --output /tmp/kru-r93-scalar',
        'python3 benchmarks/atlas93/footprint.py --trials 5 --run-trials 5 --baseline-root /path/to/R92 --output /tmp/kru-r93-footprint.json',
        'python3 benchmarks/atlas93/stream_compare.py --mib 32 --trials 7 --warmups 2 --output /tmp/kru-r93-stream.json',
        'python3 tests/conformance/run.py --strict-gaps --json /tmp/kru-r93-conformance.json',
        'python3 benchmarks/atlas93/atlas_report.py',
        '```','',
        'All numeric C and Python files in these commands are verification/reference tools and are not used in the normal Kru native build.','']
(E/'ATLAS-R93-REPORT.md').write_text('\n'.join(lines))
print('coverage generated',len(inv),'requirements; scalar',len(rows),'showcase',len(cases),'stream',len(st['implementations']))
