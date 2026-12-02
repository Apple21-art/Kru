"""R151 versus R150 named compiler paths, paired process timings."""
from pathlib import Path
import subprocess as S,tempfile,time,random,json,statistics,hashlib,platform,os
R=Path(__file__).resolve().parents[2];B=R.parent/'Kru-R150';rng=random.Random(151);rows=[]
if hasattr(os,'sched_getaffinity'):os.sched_setaffinity(0,{min(os.sched_getaffinity(0))})
def run(cmd,data=None):
 t=time.perf_counter_ns();p=S.run(cmd,input=data,capture_output=True);elapsed=time.perf_counter_ns()-t;assert p.returncode==0,(cmd,p.stderr);return elapsed,p.stdout
with tempfile.TemporaryDirectory() as td:
 d=Path(td);out=d/'out';stage=R/'compiler/prebuilt/kru-ssa37.elf';old=B/'compiler/prebuilt/kru-ssa37.elf'
 for source in ['tests/conformance/fixtures/l0_modular.kru','examples/showcase/04_control_flow.kru','tests/conformance/fixtures/l2_function_capacity_64.kru']:
  src=R/source;run([R/'kru','typed-hir',src,d/'p.hir']);hir=(d/'p.hir').read_bytes();run([R/'kru','typed-ssa',src,d/'p.ssa']);ssa=(d/'p.ssa').read_bytes();run([R/'kru','typed-fnir',src,d/'p.fn']);packet=(d/'p.fn').read_bytes()
  for name,ca,ba,data in [('fast-build',[R/'kru','fast-build',src,out],[B/'kru','fast-build',src,out],None),('local-to-machine',[stage],[old],packet),('hir-to-local',[stage,'--function-ir'],[old,'--function-ir'],hir),('legacy-to-machine',[stage],[old],ssa),('null-legacy',[old],[old],ssa)]:
   def invoke(cmd):
    elapsed=0;binary=None
    for _ in range(7):
     out.unlink(missing_ok=True);t,b=run(cmd,data);elapsed+=t;current=out.read_bytes() if name=='fast-build' else b
     if binary is not None:assert current==binary
     binary=current
    return elapsed,binary
   for _ in range(3):invoke(ca);invoke(ba)
   pairs=[]
   for i in range(35):
    vals={};bins={}
    for k in rng.sample([0,1],2):vals[k],bins[k]=invoke(ca if k==0 else ba)
    assert bins[0]==bins[1];pairs.append([vals[0],vals[1]])
   ratios=[a/b for a,b in pairs];boot=random.Random(151);blocks=[statistics.median(ratios[i:i+5]) for i in range(0,35,5)];dist=sorted(statistics.median(boot.choices(blocks,k=7)) for _ in range(5000));rows.append(dict(case=source,source_sha256=hashlib.sha256(src.read_bytes()).hexdigest(),path=name,raw_ns=pairs,n=35,batch_invocations=7,candidate_median_ns=statistics.median(a/7 for a,b in pairs),baseline_median_ns=statistics.median(b/7 for a,b in pairs),paired_median_ratio=statistics.median(blocks),paired_bootstrap_95=[dist[125],dist[4874]],output_sha256=hashlib.sha256(bins[0]).hexdigest(),cold_class='process-new,software-artifacts-warm,OS-cache-uncontrolled',peak_rss_bytes='UNKNOWN',energy_joules='UNKNOWN',cycles='UNKNOWN'));print(name,source,rows[-1]['paired_median_ratio'],rows[-1]['paired_bootstrap_95'],flush=True)
report=dict(cpu=next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),kernel=platform.release(),conditions='Shared host, pinned logical CPU;35 randomized pairs of7 complete invocations/path/workload with3warmup batches; raw batch ns sums include Python process launch/wait.35pairs split into7contiguous blocks of5 for bootstrap; warm software artifacts, no hardware-cold claim. Separate A/A controls.',affinity=sorted(os.sched_getaffinity(0)),rows=rows,identities={label:{p:hashlib.sha256((root/p).read_bytes()).hexdigest() for p in ['kru','compiler/prebuilt/kru-ssa37.elf','compiler/prebuilt/kru-fused74.elf']} for label,root in [('R150',B),('R151',R)]})
(R/'evidence/r151/compile-timings.json').write_text(json.dumps(report,indent=2)+'\n')
