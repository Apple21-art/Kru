from pathlib import Path
import subprocess as S,csv,json,hashlib,ctypes as C,statistics as st,sys
R=Path(__file__).resolve().parents[2];D=R/'build/r155';E=R/'evidence/r155';rows=[];candidate=sys.argv[1] if len(sys.argv)>1 else "baseline"
shapes=[(3,1),(17,1),(129,1),(1025,1),(8193,1),(1025,2),(1025,7),(1025,31),(1025,65),(1025,129),(4099,513),(8195,1025),(1027,513),(32773,16385)]
for mode in (1,2):
 for a,b in shapes:
  p=S.run(['taskset','-c','0',D/'paired',D/(candidate+'.so'),D/'baseline.so',str(mode),str(a),str(b),'1','1','2000000'],check=True,capture_output=True,text=True);name=f'{candidate}-{mode}-{a}-{b}';(E/(name+'.csv')).write_text(p.stdout);(E/(name+'.log')).write_text(p.stderr);v=list(csv.DictReader(p.stdout.splitlines()));t={int(x['implementation']):float(x['per_call_ns']) for x in v};row=dict(mode=mode,shape=[a,b],ratio=t[1]/t[2],native_ns=t[1],gmp_ns=t[2],scratch_bytes=next(x['scratch_bytes'] for x in v if x['implementation']=='1'));rows.append(row);print(row,flush=True)
(E/(candidate+'-loss-map.json')).write_text(json.dumps(dict(scope='Single seed/trial diagnostic only;not a performance-win claim. Exact outputs checked. Strong paired trials follow.',object_sha256=hashlib.sha256((D/(candidate+'.o')).read_bytes()).hexdigest(),rows=rows),indent=2)+'\n')
