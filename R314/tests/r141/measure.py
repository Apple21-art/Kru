#!/usr/bin/env python3
"""Development-only paired process-launch audit; never normal compilation.
31 alternating pairs/condition; advisory eviction is NOT a cold-cache guarantee.
"""
import argparse, hashlib, json, os, platform, random, statistics, subprocess, sys, tempfile, time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools/development'))
from slim_release import create
from resource_audit import run_wait4,elf_load_segments

def median_ci(v):
 rng=random.Random(141);n=len(v)
 boot=sorted(statistics.median(rng.choices(v,k=n)) for _ in range(5000))
 return [boot[125],boot[4874]]

def evict(root,fixture):
 for p in [fixture,*[p for p in root.rglob('*') if p.is_file()]]:
  with p.open('rb') as f: os.posix_fadvise(f.fileno(),0,0,os.POSIX_FADV_DONTNEED)

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--baseline',type=Path,required=True);a=ap.parse_args()
 result={'host':{'kernel':platform.release(),'machine':platform.machine(),'cpu':next((l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),'unknown'),'cpus':os.cpu_count()},'trials_per_condition':31,'notes':['Timing includes Python subprocess launch/wait, fork/exec, SHA verification and atomic output publication; no fsync durability guarantee.','Advisory eviction uses POSIX_FADV_DONTNEED, not global drop_caches; clean-file page eviction is not guaranteed.','GNU time RSS measures process tree maximum, not simultaneous aggregate RAM. Linux may report zero RSS for tiny programs; zero is not literal zero RAM.','Paired percentile bootstrap CI for median time ratio (5000 resamples, fixed seed141); workload and shared host scope only.'],'profiles':{},'measurements':{},'traces':{}}
 with tempfile.TemporaryDirectory(prefix='kru-r141-measure-') as td:
  t=Path(td); fixture=ROOT/'tests/conformance/fixtures/l0_modular.kru'
  new=t/'new';m=create('image-linked',new,None,None)
  old=a.baseline.resolve()
  for name,root in [('old',old),('new',new)]:
   result['profiles'][name]={'core_bytes':sum(p.stat().st_size for p in root.rglob('*') if p.is_file() and p.name not in ('README.txt','MANIFEST.json')),'cli_bytes':(root/'kru').stat().st_size,'cli_segments':elf_load_segments(root/'kru')}
  for condition in ('warm','eviction-advised'):
   for mode in ('fast-build','object','build'):
    rows=[]
    for i in range(31):
     row={}
     order=[('old',old),('new',new)] if i%2==0 else [('new',new),('old',old)]
     for name,root in order:
      if condition=='eviction-advised':evict(root,fixture)
      out=t/(name+'-'+mode)
      start=time.perf_counter_ns()
      p=subprocess.run([root/'kru',mode,fixture,out],stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
      elapsed=(time.perf_counter_ns()-start)/1e6
      assert p.returncode==0,p.stderr
      row[name]={'ms':elapsed,'sha256':hashlib.sha256(out.read_bytes()).hexdigest()}
     assert row['old']['sha256']==row['new']['sha256']
     rows.append(row)
    ratio=[r['new']['ms']/r['old']['ms'] for r in rows]
    delta=[r['new']['ms']-r['old']['ms'] for r in rows]
    result['measurements'][condition+'/'+mode]={'old_median_ms':statistics.median(r['old']['ms'] for r in rows),'new_median_ms':statistics.median(r['new']['ms'] for r in rows),'paired_median_ratio':statistics.median(ratio),'paired_ratio_ci95':median_ci(ratio),'paired_delta_median_ms':statistics.median(delta),'no_regression_gate':statistics.median(delta)<=0.1,'raw':rows}
  for name,root in [('old',old),('new',new)]:
   result['profiles'][name]['rusage']={mode:[run_wait4([str(root/'kru'),mode,str(fixture),str(t/(name+'rss'))]) for _ in range(7)] for mode in ('fast-build','build')}
  # Trace actual dispatch; development observer is not part of compilation.
  for mode in ('fast-build','object','build'):
   trace=t/(mode+'.trace')
   observed=subprocess.run(['strace','-f','-qq','-e','trace=execve,openat,read','-o',trace,new/'kru',mode,fixture,t/'trace-out'],stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
   if observed.returncode and b'Operation not permitted' not in observed.stderr:
    raise RuntimeError(observed.stderr.decode())
   if observed.returncode:
    result['traces'][mode]={'status':'UNAVAILABLE','diagnostic':observed.stderr.decode(),'reason':'sandbox denies ptrace; no observed exec-count claim'}
    continue
   text=trace.read_text();executions=[l for l in text.splitlines() if 'execve(' in l]
   assert len(executions)==(2 if mode=='fast-build' else 3 if mode=='object' else 4),executions
   assert not any(x in text for x in ('/bin/bash','.bundle.hex','python','/gcc','/clang')),text
   result['traces'][mode]={'execve':executions,'reads':sum('read(' in l for l in text.splitlines()),'bundle_opens':0}
   (ROOT/'evidence/r141'/('image-'+mode+'.strace')).write_text(text)
 assert result['profiles']['old']['core_bytes']-result['profiles']['new']['core_bytes']>=200*1024
 assert all(m['no_regression_gate'] for m in result['measurements'].values())
 out=ROOT/'evidence/r141/measurement.json';out.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps({k:{q:v for q,v in m.items() if q!='raw'} for k,m in result['measurements'].items()},indent=2))
if __name__=='__main__':main()
