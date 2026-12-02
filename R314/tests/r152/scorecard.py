"""Seed-block paired ratio intervals; reports all shapes and A/A controls."""
from pathlib import Path
import json,math,random,statistics as st
R=Path(__file__).resolve().parents[2];x=json.loads((R/'evidence/r152/benchmark.json').read_text());rng=random.Random(152)
def interval(blocks):
 # With only3 blocks, naive percentile bootstrap is overconfident.
 # Student-t on independent seed-block log means,df2; assumption stated.
 mean=st.mean(blocks);delta=4.302652729911275*st.stdev(blocks)/math.sqrt(len(blocks));return [math.exp(mean-delta),math.exp(mean+delta)]
rows=[]
for case in x['rows']:
 shape=case['shape'];rat=[];aa=[]
 for seed in range(3):
  ratios=[];control=[]
  for trial in range(5):
   d={r['method']:r['ns_per_call'] for r in x['raw'] if r['shape']==shape and r['seed']==seed and r['trial']==trial};ratios.append(math.log(d['fast']/d['openblas']));control.append(math.log(d['fast_aa']/d['fast']))
  rat.append(st.mean(ratios));aa.append(st.mean(control))
 rows.append(dict(shape=shape,median_ratio=case['kru_openblas'],paired_geomean=math.exp(st.mean(rat)),interval95=interval(rat),aa_interval95=interval(aa),native_fast_median_ns=case['median_ns']['fast'],openblas_median_ns=case['median_ns']['openblas']))
report=dict(method='Paired log ratios,3 seed blocks x5 randomized timed trials;Student-t log-ratio intervals,df2,assuming independent approximately normal seed-block means. Single pinned shared EPYC host, illustrative bounded study, not independent performance replication. Three blocks give limited uncertainty resolution; percentile bootstrap was rejected after4/16 A/A failures. No multiplicity-corrected universal win claim.',rows=rows,lower_medians=sum(r['median_ratio']<1 for r in rows),intervals_below_one=sum(r['interval95'][1]<1 for r in rows),aa_intervals_crossing_one=sum(r['aa_interval95'][0]<=1<=r['aa_interval95'][1] for r in rows),geometric_median_ratio=math.exp(st.mean(math.log(r['median_ratio']) for r in rows)))
(R/'evidence/r152/scorecard.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
