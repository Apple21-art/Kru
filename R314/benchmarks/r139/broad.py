#!/usr/bin/env python3
"""Established six kernels, unchanged Kru inputs; randomized process-level trial."""
from pathlib import Path
import argparse,hashlib,importlib.util,json,os,platform,random,re,statistics,subprocess,tempfile,time
from rotates import stats
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('reference',ROOT/'benchmarks/run.py');ref=importlib.util.module_from_spec(spec);spec.loader.exec_module(ref)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--baseline-root',type=Path,required=True);ap.add_argument('--trials',type=int,default=15);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r139/broad_benchmarks.json');a=ap.parse_args();assert a.trials>=5
 rng=random.Random(136);cases={};versions={cc:subprocess.check_output([cc,'--version'],text=True).splitlines()[0] for cc in ('gcc','clang')}
 with tempfile.TemporaryDirectory(prefix='kru-r139-broad-') as td:
  d=Path(td)
  for name in ref.KERNELS:
   src=ROOT/'benchmarks/r110'/f'{name}.kru';text=src.read_text();n=int(re.search(r'while i < (\d+)',text)[1]);expected={int(s):int(v) for s,v in re.findall(r'if seed == (\d+)u32 \{ assert_equal\(result, (\d+)u32\)',text)}
   generated,c,_=ref.sources(name,n,expected);assert generated==text
   cfile=d/(name+'.c');cfile.write_text(c);bins={};compile_samples={k:[] for k in ('R138','R139')};roots={'R138':a.baseline_root,'R139':ROOT}
   for k,root in roots.items():
    bins[k]=d/(name+'-'+k);subprocess.run([root/'kru','fast-build',src,bins[k]],check=True,capture_output=True)
   for cc in ('gcc','clang'):
    for opt in ('-O0','-O2','-O3'):
     k=cc+opt;bins[k]=d/(name+'-'+k);subprocess.run([cc,opt,cfile,'-o',bins[k]],check=True,capture_output=True)
   samples={k:[] for k in bins}
   for k,path in bins.items():subprocess.run([path],capture_output=True,check=True)
   for seed in (1,2,3):
    for trial in range(a.trials):
     order=list(bins);rng.shuffle(order)
     for k in order:
      start=time.perf_counter_ns();p=subprocess.run([bins[k]]+['seed']*(seed-1),capture_output=True,timeout=10);elapsed=(time.perf_counter_ns()-start)/1e6
      assert p.returncode==0 and not p.stdout and not p.stderr,(name,k,seed,p.returncode,p.stderr);samples[k].append(elapsed)
   for trial in range(a.trials):
    order=list(roots);rng.shuffle(order)
    for k in order:
     start=time.perf_counter_ns();subprocess.run([roots[k]/'kru','fast-build',src,d/'compile.elf'],check=True,capture_output=True);compile_samples[k].append((time.perf_counter_ns()-start)/1e6)
   cases[name]={'runtime':{k:stats(v) for k,v in samples.items()},'compile':{k:stats(v) for k,v in compile_samples.items()},'elf_bytes':{k:v.stat().st_size for k,v in bins.items()},'sha256':{k:hashlib.sha256(v.read_bytes()).hexdigest() for k,v in bins.items()},'iterations':n,'seeds':[1,2,3],'expected':expected,'source':str(src.relative_to(ROOT)),'reference_c':c}
   print(name,{k:round(statistics.median(v),3) for k,v in samples.items()},flush=True)
 result={'trials_per_seed':a.trials,'samples_per_binary':a.trials*3,'compiler_versions':versions,'host':{'platform':platform.platform(),'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),'affinity':sorted(os.sched_getaffinity(0))},'cases':cases,'method':'randomized interleaved fresh process calls, one warmup; full-width internal assertions for 3 seeds; runtime includes launch/startup; warm file cache; bootstrap median intervals within this shared-host run only; no perf claims near noise floor'}
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
if __name__=='__main__':main()
