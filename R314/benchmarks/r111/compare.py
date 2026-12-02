#!/usr/bin/env python3
"""Development-only R110↔R111 controlled compile/launch comparison.

This script is never used by the Kru compiler or bootstrap. Timing includes
fork/exec and output publication; it is NOT kernel IPC or cache-cold.
"""
import argparse, hashlib, json, os, random, statistics, subprocess, tempfile, time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
P=argparse.ArgumentParser()
P.add_argument('--baseline',type=Path,default=None)
P.add_argument('--trials',type=int,default=9)
P.add_argument('--launches',type=int,default=41)
P.add_argument('--out',type=Path,default=ROOT/'build/r111/compare.json')
a=P.parse_args()
if a.trials<3 or a.launches<3: P.error('at least 3 trials required')
compilers={'R111':ROOT/'kru'}
if a.baseline:compilers['R110']=a.baseline.resolve()
fixtures={'scalar':ROOT/'tests/conformance/fixtures/l0_modular.kru',
          '64-function':ROOT/'tests/conformance/fixtures/l2_function_capacity_64.kru'}
# Workloads run in interleaved randomized order to limit thermal/order bias.
rng=random.Random(111)
results={label:{k:{} for k in fixtures} for label in compilers}
with tempfile.TemporaryDirectory(prefix='kru-r111-bench-') as tmp:
  tmp=Path(tmp)
  for label, exe in compilers.items():
    for name,source in fixtures.items():
      out=tmp/(label+'-'+name+'.elf')
      proc=subprocess.run([str(exe),'fast-build',str(source),str(out)],cwd=ROOT,capture_output=True)
      if proc.returncode:
        results[label][name]={'supported':False,'stderr':proc.stderr.decode(errors='replace')[:250]}
        continue
      assert subprocess.run([str(out)],capture_output=True).returncode==0
      results[label][name]={'supported':True,'bytes':out.stat().st_size,
          'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),
          'compile_samples_ms':[],'launch_samples_ms':[]}
  items=[(label,name) for label in compilers for name in fixtures if results[label][name].get('supported')]
  for i in range(a.trials):
    rng.shuffle(items)
    for label,name in items:
      target=tmp/('measured-'+label+'-'+name+'.elf')
      target.unlink(missing_ok=True)
      start=time.perf_counter_ns()
      proc=subprocess.run([str(compilers[label]),'fast-build',str(fixtures[name]),str(target)],cwd=ROOT,capture_output=True)
      elapsed=(time.perf_counter_ns()-start)/1e6
      if proc.returncode:raise RuntimeError((label,name,proc.stderr))
      results[label][name]['compile_samples_ms'].append(round(elapsed,5))
  for i in range(a.launches):
    rng.shuffle(items)
    for label,name in items:
      target=tmp/(label+'-'+name+'.elf')
      start=time.perf_counter_ns()
      proc=subprocess.run([str(target)],cwd=ROOT,capture_output=True)
      elapsed=(time.perf_counter_ns()-start)/1e6
      if proc.returncode:raise RuntimeError((label,name,proc.stderr))
      results[label][name]['launch_samples_ms'].append(round(elapsed,5))
  for label in compilers:
    for name in fixtures:
      rec=results[label][name]
      if rec.get('supported'):
        rec['compile_median_ms']=round(statistics.median(rec['compile_samples_ms']),4)
        rec['launch_median_ms']=round(statistics.median(rec['launch_samples_ms']),4)
record={'scope':'Linux x86-64 virtual host; process launch, warm filesystem cache; not cold boot or PMU',
        'trial_count':a.trials,'launch_count':a.launches,'compilers':{k:str(v) for k,v in compilers.items()},'results':results}
a.out.parent.mkdir(parents=True,exist_ok=True);a.out.write_text(json.dumps(record,indent=2)+'\n')
for label in results:
 for name,rec in results[label].items():
  if rec.get('supported'):print(label,name,rec['bytes'],'bytes',rec['compile_median_ms'],'ms compile',rec['launch_median_ms'],'ms launch')
  else:print(label,name,'not supported')
print('Output:',a.out)
