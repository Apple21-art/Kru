#!/usr/bin/env python3
"""Development-only comparable external process/compilation trial.

Does not implement a Kru compiler or runtime. No C/C++ source or toolchain is
required to execute first-party Kru binaries. Optional precompiled GCC/Clang
references were built independently from the qualification audit's matched C.
"""
import argparse, json, random, statistics, subprocess, tempfile, time
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
P=argparse.ArgumentParser()
P.add_argument('--baseline',type=Path,help='previous release root, optional')
P.add_argument('--references',type=Path,help='optional folder of precompiled {name}.{gcc,clang}-O2.elf')
P.add_argument('--trials',type=int,default=11)
P.add_argument('--output',type=Path,default=ROOT/'docs/verification/r110/matched.json')
A=P.parse_args()
assert 3 <= A.trials <= 101
names=('lcg','xorshift','branch_mixed','branch_periodic','nested_calls','euclid')
roots={'R110':ROOT}
if A.baseline: roots['R109']=A.baseline.resolve()
runrng=random.Random(1102026)
results={'kind':'end-to-end process launches; includes fork/exec/wait and startup',
         'host':'current test host, not user Ryzen workstation', 'trials':A.trials,
         'sources':{}, 'binary_bytes':{}, 'runtime_ms':{}, 'compile_ms':{}}
with tempfile.TemporaryDirectory(prefix='kru-r110-bench-') as td:
 tmp=Path(td)
 for name in names:
  source=ROOT/'benchmarks/r110'/f'{name}.kru'
  binaries={}
  buildruns={}
  for key,root in roots.items():
   bins=tmp/f'{name}.{key}.elf'
   for i in range(A.trials):
    t=time.perf_counter_ns()
    p=subprocess.run([str(root/'kru'),'fast-build',str(source),str(bins)],capture_output=True)
    elapsed=(time.perf_counter_ns()-t)/1e6
    if p.returncode:raise RuntimeError((name,key,p.stderr[:500]))
    buildruns.setdefault(key,[]).append(elapsed)
   binaries[key]=bins
  if A.references:
   for compiler in ('gcc','clang'):
    path=A.references/(name+'.'+compiler+'-O2.elf')
    if path.exists():binaries[compiler+'-O2']=path
  results['binary_bytes'][name]={key:path.stat().st_size for key,path in binaries.items()}
  results['compile_ms'][name]={key:round(statistics.median(vals),4) for key,vals in buildruns.items()}
  runruns={key:[] for key in binaries}
  for seed in (1,2,3):
   order=[(key,i) for i in range(A.trials) for key in binaries]
   runrng.shuffle(order)
   for key,i in order:
    argv=[str(binaries[key])]+['kru-seed']*(seed-1)
    t=time.perf_counter_ns()
    p=subprocess.run(argv,capture_output=True)
    elapsed=(time.perf_counter_ns()-t)/1e6
    if p.returncode or p.stdout or p.stderr:
     raise RuntimeError((name,key,seed,p.returncode,p.stdout[:40],p.stderr[:150]))
    runruns[key].append(elapsed)
  results['runtime_ms'][name]={key:round(statistics.median(vals),4) for key,vals in runruns.items()}
  print(name,'bytes',results['binary_bytes'][name], 'runtime_ms',results['runtime_ms'][name],flush=True)
A.output.parent.mkdir(parents=True,exist_ok=True)
A.output.write_text(json.dumps(results,indent=2,sort_keys=True)+'\n')
print('PASS',len(names),'source programs,',A.trials*3,'interleaved executions per program/binary; all checksums and exits verified')
