"""Diagnostic paired layout variants; no selection headline or CPU replication."""
from pathlib import Path
import subprocess as S,json,csv,statistics as T,random,os,hashlib
R=Path(__file__).resolve().parents[2];D=R/'build/r158';E=R/os.environ.get('KRU_LAYOUT158_EVIDENCE','evidence/r158/layout');E.mkdir(parents=True,exist_ok=True)
cases=[(1,514,513),(2,514,513),(1,4098,4097),(2,4098,4097),(1,66,65),(2,1029,513),(2,5121,4097),(2,32773,16385),(2,65539,32771),(1,8193,1),(0,513,513)]
long=os.environ.get('KRU_LAYOUT158_LONG')=='1'
if long:cases=[(1,514,513),(1,4098,4097),(2,1029,513),(2,32773,16385)]
rows=[];g=random.Random(1588)
for mode,a,b in cases:
 names=['candidate','align','pad48'];g.shuffle(names)
 for name in names:
  p=S.run(['taskset','-c','0',D/'paired-study',D/(name+'.so'),D/'baseline.so',str(mode),str(a),str(b),'5' if long else '3','3','50000000' if long else '5000000'],check=True,capture_output=True)
  f=E/f'{name}-{mode}-{a}-{b}.csv';f.write_bytes(p.stdout);raw=list(csv.DictReader(p.stdout.decode().splitlines()));assert len(raw)==(60 if long else 36)
  med={k:T.median(float(x['per_call_ns']) for x in raw if int(x['implementation'])==k) for k in range(4)}
  row=dict(variant=name,mode=mode,an=a,bn=b,new_old=med[1]/med[0],new_gmp=med[1]/med[2],aa=med[3]/med[1],sha256=hashlib.sha256((D/(name+'.o')).read_bytes()).hexdigest());rows.append(row);print(row,flush=True)
(E/'summary.json').write_text(json.dumps(dict(scope='Diagnostic,5seeds x3trials50ms if LONG else3x3x5ms; randomized variant order; same checked call and full output oracle; no confidence intervals.',rows=rows),indent=2)+'\n')
