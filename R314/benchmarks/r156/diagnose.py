from pathlib import Path
import subprocess as S,csv,statistics as T,json
R=Path(__file__).resolve().parents[2];D=R/'build/r156';E=R/'evidence/r156';rows=[]
for a,b in [(261,129),(1029,513),(2053,1025),(4101,2049),(8197,4097),(16389,8193),(32773,16385),(642,513),(1282,1025),(3072,2049),(5121,4097),(8207,1025)]:
 p=S.run(['taskset','-c','0',D/'paired',D/'candidate.so',D/'baseline.so','2',str(a),str(b),'3','3','5000000'],capture_output=True,check=True);out=E/f'diagnostic-{a}-{b}.csv';out.write_bytes(p.stdout);out.with_suffix('.log').write_bytes(p.stderr);raw=list(csv.DictReader(p.stdout.decode().splitlines()));med={k:T.median(float(x['per_call_ns']) for x in raw if int(x['implementation'])==k) for k in range(4)};row=dict(a=a,b=b,new_old=med[1]/med[0],new_gmp=med[1]/med[2],aa=med[3]/med[1]);rows.append(row);print(row,flush=True)
(E/'diagnostic.json').write_text(json.dumps(dict(scope='Three-seed diagnostic;confirmation study follows.',rows=rows),indent=2)+'\n')
