"""All16 shapes,paired seed-block log ratios; final current NumPy backend."""
from pathlib import Path
import json,statistics as st,math
R=Path(__file__).resolve().parents[2];x=json.loads((R/'evidence/r153/measure-SKYLAKEX.json').read_text());rows=[]
def estimate(values):
 mean=st.mean(values);delta=2.7764451051977987*st.stdev(values)/math.sqrt(5);return dict(paired_geomean=math.exp(mean),interval95=[math.exp(mean-delta),math.exp(mean+delta)])
for case in x['rows']:
 shape=case['shape'];record=dict(shape=shape,median_ns=case['median_ns'])
 for key,a,b in [('sse2_old','sse2','r152_scalar'),('avx_blas','avx2','openblas'),('default_blas','avx512','openblas'),('default_r152','avx512','r152_auto'),('aa','aa','avx512')]:
  blocks=[]
  for seed in range(5):
   v=[]
   for trial in range(5):
    d={r['method']:r['ns'] for r in x['raw'] if r['shape']==shape and r['seed']==seed and r['trial']==trial};assert d[a]>0 and d[b]>0;v.append(math.log(d[a]/d[b]))
   blocks.append(st.mean(v))
  record[key]=dict(median_ratio=case['median_ns'][a]/case['median_ns'][b],**estimate(blocks))
 rows.append(record)
summary={}
for key in ['sse2_old','avx_blas','default_blas','default_r152','aa']:
 summary[key]=dict(geometric_median_ratio=math.exp(st.mean(math.log(r[key]['median_ratio']) for r in rows)),lower_medians=sum(r[key]['median_ratio']<1 for r in rows),intervals_below_one=sum(r[key]['interval95'][1]<1 for r in rows),intervals_above_one=sum(r[key]['interval95'][0]>1 for r in rows))
report=dict(method='5independent input seeds x5 randomized trials,8ms target native batches. Studentt95% intervals on5seed-block mean log ratios,df4,assuming approximately normal independent block means. No multiplicity correction or independent physical-host replication.',scope='One physical EPYC host. ForcedSSE2/AVX/FMA/AVX512 ratios do not imply physical Core2/Haswell/etc timing. BaselineNumPy actual installed SkylakeXcore,one requested thread.',rows=rows,summary=summary)
(R/'evidence/r153/scorecard.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(summary,indent=2))
