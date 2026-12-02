#!/usr/bin/env python3
"""Development-only randomized paired warm-cache R173/R174 build comparison.

Provide an extracted R173 kit via --baseline. Pin source/binaries and run this
on the same machine/core budget; no external numerical library is required.
"""
import argparse,hashlib,json,os,platform,random,statistics,subprocess,tempfile,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
RNG=random.Random(0x174B1D)
SOURCE={
 'plain_dynamic': 'fn f(x:i32)->i32 {var acc:=x;for i in 0..10 {acc+=i+x;}ret acc;}fn main(argc:i32)->i32 {ret f(argc);}',
 'constant_folding': 'fn main()->i32 {let a:=17;let b:=13;let c:=a*b;let d:=c+61;let e:=(d^123)&255;if e>120 {ret e-67;}ret e+14;}',
 'mixed_call': 'fn f(x:i32)->i32 {let a:=17;let b:=13;let c:=a*b;ret x+c;}fn main()->i32 {var s:=0;'+('s+=f(1);'*12)+'ret s;}',
}

def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def median(x):return statistics.median(x)

def main():
 ap=argparse.ArgumentParser()
 ap.add_argument('--baseline',type=Path,required=True,help='R173 extracted root (containing kru)')
 ap.add_argument('--trials',type=int,default=85)
 ap.add_argument('--output',type=Path,default=ROOT/'docs/evidence/r174/build-paired.json')
 args=ap.parse_args()
 ref=args.baseline/'kru';cur=ROOT/'kru'
 assert ref.exists() and cur.exists()
 assert args.trials>=10
 env={**os.environ,'PATH':'/nonexistent'}
 with tempfile.TemporaryDirectory(prefix='kru-r174-bench-') as td:
  d=Path(td)
  summary={}
  for name,code in SOURCE.items():
   src=d/(name+'.kru');src.write_text(code)
   runs={}
   for cmd in ('build','fast-build'):
    # Each pair includes both toolchains with randomized running order.
    pairs=[]
    for trial in range(args.trials):
     order=[('baseline',ref),('candidate',cur)]
     RNG.shuffle(order)
     pair={}
     for key,tool in order:
      outfile=d/(key+'-'+cmd+'-'+name)
      a=time.perf_counter_ns()
      p=subprocess.run([tool,cmd,src,outfile],capture_output=True,env=env,timeout=10)
      b=time.perf_counter_ns()
      assert p.returncode==0,(name,cmd,key,p.stderr)
      exe=subprocess.run([outfile],capture_output=True,timeout=3)
      pair[key]={'elapsed_ns':b-a,'bytes':outfile.stat().st_size,'return_code':exe.returncode,
                'sha256':digest(outfile)}
     assert pair['baseline']['return_code']==pair['candidate']['return_code'],pair
     pairs.append(pair)
    ratios=[p['candidate']['elapsed_ns']/p['baseline']['elapsed_ns'] for p in pairs]
    runs[cmd]={
     'baseline_median_ms':median([p['baseline']['elapsed_ns'] for p in pairs])/1e6,
     'candidate_median_ms':median([p['candidate']['elapsed_ns'] for p in pairs])/1e6,
     'median_paired_ratio':median(ratios),
     'baseline_output_bytes':pairs[0]['baseline']['bytes'],
     'candidate_output_bytes':pairs[0]['candidate']['bytes'],
     'baseline_output_sha256':pairs[0]['baseline']['sha256'],
     'candidate_output_sha256':pairs[0]['candidate']['sha256'],
     'return_code':pairs[0]['baseline']['return_code'],
     'pairs':pairs,
    }
   summary[name]={'source':code,'source_sha256':hashlib.sha256(code.encode()).hexdigest(),'commands':runs}
  # A/A on the original compiler to estimate baseline measurement noise.
  aa=[]
  src=d/'plain_dynamic.kru'
  for _ in range(args.trials):
   sides=['A','B'];RNG.shuffle(sides)
   pair={}
   for side in sides:
    a=time.perf_counter_ns()
    p=subprocess.run([ref,'fast-build',src,d/('AA-'+side)],env=env,capture_output=True,timeout=10)
    b=time.perf_counter_ns()
    assert p.returncode==0,p.stderr
    pair[side]=b-a
   aa.append(pair)
  cpu='unknown'
  for ln in Path('/proc/cpuinfo').read_text().splitlines():
   if ln.startswith('model name'):
    cpu=ln.split(':',1)[1].strip();break
  data={
   'scope':'warm-cache launch-plus-build subprocess time; not generated-code speed',
   'target':'Linux x86-64', 'host_cpu':cpu,'kernel':platform.release(),
   'trials_per_workload_and_command':args.trials,'one_threaded_compiler':True,
   'baseline_version':(args.baseline/'VERSION').read_text().strip(),
   'candidate_version':(ROOT/'VERSION').read_text().strip(),
   'baseline_cli_sha256':digest(ref),'candidate_cli_sha256':digest(cur),
   'method':'randomized paired serial trials; each generated ELF executed and compared',
   'aa_median_ratio':median([p['B']/p['A'] for p in aa]),
   'aa_pairs':aa, 'results':summary,
  }
  args.output.parent.mkdir(parents=True,exist_ok=True)
  args.output.write_text(json.dumps(data,indent=2)+'\n')
  for name,v in summary.items():
   for cmd,w in v['commands'].items():
    print(name,cmd,'R173 %.3fms'%w['baseline_median_ms'],'R174 %.3fms'%w['candidate_median_ms'],
          'paired %.3fx'%w['median_paired_ratio'],'ELF %d -> %d'%(w['baseline_output_bytes'],w['candidate_output_bytes']))
  print('A/A paired median %.3fx'%data['aa_median_ratio'],'results',args.output)

if __name__=='__main__':main()
