"""Paired, batched first-party scalar SHA comparison. Development only."""
from pathlib import Path
import ctypes as C,subprocess as S,tempfile,time,hashlib,random,statistics,json,os,platform,math
R=Path(__file__).resolve().parents[2];E=R/'evidence/r151';rng=random.Random(151)
def build(src,d):
 d.mkdir();S.run(['as','--64','-o',d/'sha.o',src],check=True);S.run(['as','--64','-o',d/'batch.o',R/'tests/r151/batch.S'],check=True);S.run(['ld','-shared','-z','noexecstack','--build-id=none','-o',d/'hash.so',d/'sha.o',d/'batch.o'],check=True)
 lib=C.CDLL(str(d/'hash.so'));f=lib.sha151_batch;f.argtypes=[C.c_void_p,C.c_void_p,C.c_uint64,C.c_uint64,C.c_void_p];f.restype=C.c_uint64;return f
if hasattr(os,'sched_getaffinity'):
 allowed=sorted(os.sched_getaffinity(0));os.sched_setaffinity(0,{allowed[0]})
else:allowed=[]
result=dict(cpu=next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),kernel=platform.release(),affinity=sorted(os.sched_getaffinity(0)) if allowed else 'UNKNOWN',conditions='Shared host, one pinned logical CPU; warm data and code; Python clock around native call batches.5 seeds x5 randomized paired trials. Target batches >=10ms from old-kernel calibration. Not physical cold or hardware-counter measurement.',cases=[])
with tempfile.TemporaryDirectory() as td:
 old=build(R/'tests/r151/sha150.S',Path(td)/'old');new=build(R/'compiler/native_driver/sha256.S',Path(td)/'new');ctx=C.create_string_buffer(112);out=C.create_string_buffer(32)
 for n in [0,1,7,55,56,63,64,65,127,128,129,255,256,1024,4095,4096,16385,65536,262144,1048576]:
  blocks=[];null=[]
  for seed in range(5):
   data=random.Random(151000+seed).randbytes(n);buf=C.create_string_buffer(data);want=hashlib.sha256(data).digest();sample=0;iters=1
   def call(f,count):
    t=time.perf_counter_ns();checksum=f(ctx,buf,n,count,out);elapsed=time.perf_counter_ns()-t;assert out.raw==want and checksum==(int.from_bytes(want[:8],'little')*count)&((1<<64)-1);return elapsed
   while sample<2_000_000:
    sample=call(old,iters)
    if sample<2_000_000:iters*=2
   iters=max(1,math.ceil(iters*10_000_000/sample));call(new,iters);pairs=[]
   for trial in range(5):
    vals={}
    for k in rng.sample(['old','new'],2):vals[k]=call(old if k=='old' else new,iters)
    pairs.append(dict(old_ns=vals['old'],new_ns=vals['new'],iterations=iters))
   # A/A uses the same old entry point twice, randomized arm order.
   aa={}
   for k in rng.sample([0,1],2):aa[k]=call(old,iters)
   null.append(aa[0]/aa[1]);blocks.append(dict(seed=seed,input_sha256=want.hex(),pairs=pairs))
  ratios=[statistics.median(p['new_ns']/p['old_ns'] for p in b['pairs']) for b in blocks];q=random.Random(151+n);boots=sorted(statistics.geometric_mean(q.choices(ratios,k=5)) for _ in range(5000));oldpc=[p['old_ns']/p['iterations'] for b in blocks for p in b['pairs']];newpc=[p['new_ns']/p['iterations'] for b in blocks for p in b['pairs']]
  row=dict(bytes=n,blocks=blocks,paired_geomean_ratio=statistics.geometric_mean(ratios),paired_block_bootstrap_95=[boots[125],boots[4874]],old_median_ns=statistics.median(oldpc),new_median_ns=statistics.median(newpc),null_ratios=null,peak_rss_bytes='UNKNOWN',energy_joules='UNKNOWN',cycles='UNKNOWN');result['cases'].append(row);print(n,round(row['paired_geomean_ratio'],4),row['paired_block_bootstrap_95'],flush=True)
for label,src in [('old',R/'tests/r151/sha150.S'),('new',R/'compiler/native_driver/sha256.S')]:result[label+'_source_sha256']=hashlib.sha256(src.read_bytes()).hexdigest()
(E/'hash-timings.json').write_text(json.dumps(result,indent=2)+'\n')
