#!/usr/bin/env python3
"""Developer-only paired process-to-file compiler latency with output parity.
Not part of the production Kru build; all times include process startup,
verification, compiler codegen, file operations and final publication.
"""
from pathlib import Path
import json, random, statistics, subprocess, tempfile, time, platform
ROOT=Path(__file__).resolve().parents[2]
TESTS=[
 ('scalar','tests/conformance/fixtures/l0_modular.kru'),
 ('control','examples/showcase/04_control_flow.kru'),
 ('calls','examples/showcase/08_function_composition.kru'),
 ('nested','examples/showcase/02_recursion.kru'),
]
MODES=['fast-build','build','object']
REPS=15
rnd=random.Random(7501)
res={'environment':{'platform':platform.platform(),'machine':platform.machine(),'processor':platform.processor()},'warmup':2,'trials':REPS,'results':{},'note':'Matched source/output, fully qualified executable path, same checkout and pinned compiler stage. Four samples per mode. Lower is better.'}
with tempfile.TemporaryDirectory(prefix='kru-r75-') as d:
 out=Path(d)
 for mode in MODES:
  for name,source in TESTS:
   cmds={
     'native':[str(ROOT/'kru'),mode, str(ROOT/source),str(out/'native')],
     'legacy':[str(ROOT/'tools/cli/kru-legacy.sh'),mode,str(ROOT/source),str(out/'legacy')],
   }
   # Prime kernel pagecache and assert exact binary parity.
   for label,cmd in cmds.items():
    for _ in range(2):
     p=subprocess.run(cmd,cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
     if p.returncode:raise RuntimeError((label,mode,name,p.stderr.decode(errors='replace')[-300:]))
   a=(out/'native').read_bytes();b=(out/'legacy').read_bytes()
   if a!=b:raise RuntimeError(f'Binary parity mismatch: {mode} {name}')
   seq=[label for _ in range(REPS) for label in cmds]
   rnd.shuffle(seq)
   obs={label:[] for label in cmds}
   for label in seq:
    start=time.perf_counter_ns()
    p=subprocess.run(cmds[label],cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
    elapsed=(time.perf_counter_ns()-start)/1e6
    if p.returncode:raise RuntimeError((mode,name,label,p.returncode,p.stderr.decode(errors='replace')[-300:]))
    obs[label].append(elapsed)
   res['results'][f'{mode}:{name}']={'native':obs['native'],'legacy':obs['legacy'],'median_native_ms':statistics.median(obs['native']),'median_legacy_ms':statistics.median(obs['legacy']),'speedup':statistics.median(obs['legacy'])/statistics.median(obs['native']),'same_output_bytes':True,'output_bytes':len(a)}
   print(f'{mode:<11} {name:<8} native={statistics.median(obs["native"]):.3f}ms legacy={statistics.median(obs["legacy"]):.3f}ms ratio={res["results"][f"{mode}:{name}"]["speedup"]:.2f}x',flush=True)
 path=ROOT/'benchmarks/results/r75/native-vs-legacy.json'
 path.parent.mkdir(parents=True,exist_ok=True)
 path.write_text(json.dumps(res,indent=2)+'\n')
 print('saved:',path)
