"""Retain every shape, loss and A/A control; block intervals are descriptive."""
from pathlib import Path
import csv
import ctypes as C
import json
import math
import os
import statistics as T

R = Path(__file__).resolve().parents[3]
E = R / os.environ.get('KRU_BIG160_EVIDENCE', 'evidence/r160/bigint/study')
m = json.loads((E / 'study-manifest.json').read_text())
assert m.get('finish'), 'study incomplete'
lib = C.CDLL(str(R / 'build/r160/bigint/candidate.so'))
query = lib.kru_big53_fast_div_scratch_limbs
query.argtypes = [C.c_size_t, C.c_size_t]
query.restype = C.c_size_t
rows = []


def interval(values):
    avg = T.mean(values)
    half = 2.7764451051977987 * T.stdev(values) / math.sqrt(len(values))
    return math.exp(avg), [math.exp(avg - half), math.exp(avg + half)]


for mode, an, bn, shift in m['cases']:
    raw = list(csv.DictReader((E / f'study-{mode}-{an}-{bn}-s{shift}.csv').open()))
    assert {(int(x['seed']), int(x['trial']), int(x['implementation'])) for x in raw} == {
        (s, t, k) for s in range(m['seeds']) for t in range(m['trials']) for k in range(4)}

    def pair(n, d, metric='per_call_ns'):
        blocks = []
        for seed in range(m['seeds']):
            sample = {(int(x['trial']), int(x['implementation'])): float(x[metric])
                      for x in raw if int(x['seed']) == seed}
            blocks.append(T.mean(math.log(sample[t, n] / sample[t, d]) for t in range(m['trials'])))
        return interval(blocks)

    old, oc = pair(1, 0)
    gmp, gc = pair(1, 2)
    aa, ac = pair(3, 1)
    cpu, cc = pair(1, 0, 'thread_per_call_ns')
    rows.append(dict(mode=mode, an=an, bn=bn, normalization_shift=shift,
                     recursive=(mode == 2 and query(an, bn) != 0),
                     median_ns={k: T.median(float(x['per_call_ns']) for x in raw
                                           if int(x['implementation']) == k) for k in range(4)},
                     scratch_bytes={k: int(next(x['scratch_bytes'] for x in raw
                                                if x['implementation'] == str(k))) for k in [0, 1]},
                     new_old=old, new_old_ci95=oc, new_gmp=gmp, new_gmp_ci95=gc,
                     aa=aa, aa_ci95=ac, cpu_new_old=cpu, cpu_new_old_ci95=cc))


def family(values):
    return dict(cases=len(values),
                geomean_new_old=math.exp(T.mean(math.log(x['new_old']) for x in values)),
                geomean_new_gmp=math.exp(T.mean(math.log(x['new_gmp']) for x in values)),
                separated_wins=sum(x['new_old_ci95'][1] < 1 for x in values),
                separated_losses=sum(x['new_old_ci95'][0] > 1 for x in values),
                worst_new_old=max(x['new_old'] for x in values),
                aa_geomean=math.exp(T.mean(math.log(x['aa']) for x in values)),
                aa_separated=sum(x['aa_ci95'][0] > 1 or x['aa_ci95'][1] < 1 for x in values))


groups = dict(all=rows, division=[x for x in rows if x['mode'] > 0],
              recursive=[x for x in rows if x['recursive']],
              minimum=[x for x in rows if x['mode'] == 1 and x['bn'] > 1],
              expanded=[x for x in rows if x['mode'] == 2 and x['bn'] > 1],
              word=[x for x in rows if x['mode'] > 0 and x['bn'] == 1],
              multiplication=[x for x in rows if x['mode'] == 0])
large = json.loads((R / 'benchmarks/r159/large-cases.json').read_text())
holdout = json.loads((R / 'benchmarks/r159/holdout-cases.json').read_text())
groups['inherited_large_quotient'] = [x for x in rows if [x['mode'], x['an'], x['bn'], x['normalization_shift']] in large]
groups['irregular_holdout'] = [x for x in rows if [x['mode'], x['an'], x['bn'], x['normalization_shift']] in holdout]
result = dict(measured_cases=len(rows), families={k: family(v) for k, v in groups.items()}, rows=rows,
              method='Five seeds x three rotated trials; Student-t95% on five seed mean paired log blocks, df4. Approximate independent normal block means; no multiplicity correction, family CI or physical replication. All losses and A/A retained.')
(E / 'study-analysis.json').write_text(json.dumps(result, indent=2) + '\n')
print(json.dumps(result['families'], indent=2))
