#!/usr/bin/env python3
"""Paired startup/build and resident-memory measurements, no cache-drop claims."""
from pathlib import Path
import argparse,hashlib,importlib.util,json,os,platform,random,shutil,statistics,subprocess,tempfile,time
from rotates import stats
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('startup',ROOT/'benchmarks/startup.py');ref=importlib.util.module_from_spec(spec);spec.loader.exec_module(ref)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--baseline-root',type=Path,required=True);ap.add_argument('--trials',type=int,default=15);ap.add_argument('--cold-trials',type=int,default=9);ap.add_argument('--time-tool',type=Path,required=True);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r139/resources.json');a=ap.parse_args();rng=random.Random(139139);roots={'R138':a.baseline_root.resolve(),'R139':ROOT};result={'trials':a.trials,'absent_artifact_trials':a.cold_trials,'host':{'platform':platform.platform(),'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name'))},'versions':{cc:subprocess.check_output([cc,'--version'],text=True).splitlines()[0] for cc in ('gcc','clang')},'cases':{}}
 def run(cmd,**kw):
  start=time.perf_counter_ns();p=subprocess.run(cmd,capture_output=True,timeout=30,**kw);assert p.returncode==0,(cmd,p.returncode,p.stderr);return (time.perf_counter_ns()-start)/1e6,p
 def usage(cmd,out,**kw):
  _,p=run([a.time_tool,'-f','%M %R %F','-o',out,*cmd],**kw);rss,minor,major=map(int,out.read_text().strip().split());return dict(max_rss_kib=rss,minor_faults=minor,major_faults=major)
 with tempfile.TemporaryDirectory(prefix='kru-r139-resources-') as td:
  d=Path(td);sources,_=ref.sources();
  for workload in ('trivial','scalar'):
   src=d/(workload+'.kru');src.write_text(sources[workload+'.kru']);c=d/(workload+'.c');c.write_text(sources[workload+'.c']);cmds={};bins={}
   for label,root in roots.items():
    bins[label]=d/(workload+label);cmds[label]=[root/'kru','fast-build',src,bins[label]]
   for cc in ('gcc','clang'):
    label=cc+'-O2';bins[label]=d/(workload+cc);cmds[label]=[cc,*ref.C_FLAGS,*ref.FREESTANDING_FLAGS,c,'-o',bins[label]]
   for label,cmd in cmds.items():run(cmd);run([bins[label]]);run([bins[label],'seed'])
   times={k:[] for k in cmds};usages={k:[] for k in cmds}
   for i in range(a.trials):
    order=list(cmds);rng.shuffle(order)
    for k in order:
     elapsed,_=run(cmds[k]);times[k].append(elapsed)
   for i in range(5):
    order=list(cmds);rng.shuffle(order)
    for k in order:usages[k].append(usage(cmds[k],d/'usage.txt'))
   cold={k:[] for k in roots}
   for i in range(a.cold_trials):
    order=list(roots);rng.shuffle(order)
    for k in order:
     dst=d/f'cold-{workload}-{i}-{k}';ref.copy_production(roots[k],dst);out=d/'cold.elf';elapsed,_=run([dst/'kru','fast-build',src,out]);run([out]);run([out,'seed']);cold[k].append(elapsed);shutil.rmtree(dst)
   result['cases'][workload]={'warm_build_ms':{k:stats(v) for k,v in times.items()},'absent_artifact_build_ms':{k:stats(v) for k,v in cold.items()},'compiler_usage_samples':usages,'output_bytes':{k:p.stat().st_size for k,p in bins.items()},'output_sha256':{k:hashlib.sha256(p.read_bytes()).hexdigest() for k,p in bins.items()}}
   if workload=='trivial':
    samples={k:[] for k in bins}
    for i in range(a.trials):
     order=list(bins);rng.shuffle(order)
     for k in order:
      start=time.perf_counter_ns()
      for j in range(20):run([bins[k]]+(['seed'] if j%2 else []))
      samples[k].append((time.perf_counter_ns()-start)/1e6/20)
    result['process_startup_ms']={k:stats(v) for k,v in samples.items()}
  # Direct SSA isolates graph storage/iteration from launch/CLI build overhead.
  body='var y:=x;var z:=x^7u64;var j:=0;'+''.join(f'if (y&1u64)==0u64{{y+=z;z^={v+3}u64}}else{{y^=z;z+={v+5}u64}}' for v in range(10))+'while j<3{y=y*3u64+z;j+=1}ret y^z'
  src=('pub fn main()->i32{ret 0}fn calc(x:u64)->u64{'+body+'}').encode();_,p=run([ROOT/'compiler/prebuilt/kru-source37.elf','--typed'],input=src);wire=p.stdout
  samples={k:[] for k in roots};usages={k:[] for k in roots};outputs={}
  for i in range(a.trials):
   order=list(roots);rng.shuffle(order)
   for k in order:
    t,p=run([roots[k]/'compiler/prebuilt/kru-ssa37.elf'],input=wire);samples[k].append(t);outputs[k]=p.stdout
  assert outputs['R138']==outputs['R139'],'graph-only canonical SSA differed'
  for i in range(a.trials):
   for k in roots:usages[k].append(usage([roots[k]/'compiler/prebuilt/kru-ssa37.elf'],d/'usage.txt',input=wire))
  result['direct_ssa']={'elapsed_ms':{k:stats(v) for k,v in samples.items()},'usage_samples':usages,'source':src.decode(),'canonical_sha256':hashlib.sha256(outputs['R139']).hexdigest()}
 result['method']='15 paired randomized/interleaved fresh-process samples; compiler caches warmed before warm builds;9 fresh production copies per absent-artifact case, copy/removal excluded, compilation includes pinned reconstruction; no OS/CPU cache drops, so not physical cold cache. Runtime startup is20 alternating argc1/2 processes per sample including Python/OS launch overhead. GNU time separate memory/fault samples include child pipeline peak, not aggregate process RAM. Zero KiB reports are kernel measurement granularity, not zero memory. Complete output/checks run outside build timer. Shared-host intervals within-run only.'
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps({k:v for k,v in result.items() if k not in ('cases','direct_ssa')},indent=2))
 for name,v in result['cases'].items():print(name,{k:round(t['median_ms'],3) for k,t in v['warm_build_ms'].items()},{k:round(t['median_ms'],3) for k,t in v['absent_artifact_build_ms'].items()})
 print('direct SSA',{k:round(v['median_ms'],3) for k,v in result['direct_ssa']['elapsed_ms'].items()})
if __name__=='__main__':main()
