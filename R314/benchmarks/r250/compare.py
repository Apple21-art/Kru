from pathlib import Path
import random,time,subprocess,tempfile,statistics,json,argparse
parser=argparse.ArgumentParser()
parser.add_argument('--reference-root',type=Path,required=True,help='Extracted R249 kit directory')
args=parser.parse_args()
C=Path(__file__).resolve().parents[2]/'kru'
P=args.reference_root/'kru'
S={
 'simple':'fn main()->i32 {ret 19;}\n',
 'recursive':'fn f(n:i32)->i32 {if n==0 {ret 0;} ret 1+f(n-1);} fn main()->i32 {ret f(8);}\n',
 'branch':'fn main()->i32 {var x:i32=2; if x==2 {x=9;} else {x=15;} ret x;}\n',
 'loop':'fn main()->i32 {var s:i32=0; for i in 0..50 {s=s+i;} ret s;}\n',
}
rng=random.Random(250)
res={}
with tempfile.TemporaryDirectory(prefix='kru-bench-') as tmp:
 d=Path(tmp)
 for name,source in S.items():
  src=d/(name+'.kru');src.write_text(source)
  options=[('R249 ssa-wide',P,'ssa-wide-native'),('R250 ssa-wide',C,'ssa-wide-native'),('R249 build',P,'build')]
  if name in ('branch','loop'):options=options[1:]
  out={key:[] for key,*_ in options}
  for repeat in range(36):
   opts=options.copy();rng.shuffle(opts)
   for key,kru,mode in opts:
    dest=d/(name+'-'+key.replace(' ','_')+'.elf');dest.unlink(missing_ok=True)
    st=time.perf_counter_ns()
    r=subprocess.run([kru,mode,src,dest],capture_output=True,timeout=20)
    ns=time.perf_counter_ns()-st
    if r.returncode!=0:raise Exception(name,key,r.stderr)
    if repeat>=6:out[key].append(ns/1e6)
  res[name]={key: {'median_ms':round(statistics.median(v),4),'p95_ms':round(sorted(v)[int(.95*(len(v)-1))],4)} for key,v in out.items()}
print(json.dumps(res,indent=2))
Path('r250-benchmark-results.json').write_text(json.dumps(res,indent=2)+'\n')
