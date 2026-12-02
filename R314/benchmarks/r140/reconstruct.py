#!/usr/bin/env python3
"""Runtime object publication latency and footprint, warm/absent cache.
Cold means absent software artifacts; OS/hardware caches are not dropped.
"""
from pathlib import Path
import argparse,importlib.util,json,random,shutil,subprocess,tempfile,time,hashlib
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('stats',ROOT/'benchmarks/r139/rotates.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
spec=importlib.util.spec_from_file_location('startup',ROOT/'benchmarks/startup.py');cold=importlib.util.module_from_spec(spec);spec.loader.exec_module(cold)
ap=argparse.ArgumentParser();ap.add_argument('--baseline-root',type=Path,required=True);ap.add_argument('--trials',type=int,default=15);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r140/reconstruction.json');a=ap.parse_args();rng=random.Random(140140);roots={'R139':a.baseline_root.resolve(),'R140':ROOT};rows={}
with tempfile.TemporaryDirectory(prefix='kru-r140-reconstruct-') as td:
 d=Path(td)
 def run(root,family,out):
  t=time.perf_counter_ns();p=subprocess.run([root/'kru','runtime','object',family,out],capture_output=True,timeout=30);ms=(time.perf_counter_ns()-t)/1e6;assert p.returncode==0,(p.returncode,p.stderr);return ms
 for family in ('math52','bigint53'):
  data={k:dict(warm=[],absent_cache=[]) for k in roots};identity={}
  for k,r in roots.items():run(r,family,d/k)
  for i in range(a.trials):
   order=list(roots);rng.shuffle(order)
   for k in order:
    out=d/k;data[k]['warm'].append(run(roots[k],family,out));identity[k]=dict(bytes=out.stat().st_size,sha256=hashlib.sha256(out.read_bytes()).hexdigest())
  for i in range(9):
   order=list(roots);rng.shuffle(order)
   for k in order:
    target=d/f'cold-{family}-{k}-{i}';cold.copy_production(roots[k],target);data[k]['absent_cache'].append(run(target,family,d/k));shutil.rmtree(target)
  rows[family]=dict(samples={k:{mode:m.stats(v) for mode,v in x.items()} for k,x in data.items()},objects=identity)
result=dict(trials=a.trials,cold_trials=9,profiles=rows,method='randomized interleaved fresh CLI processes;warm caches initialized;absent-cache production copies prepared outside timer;R0/R2 object reconstruction and atomic publication included;no physical cache drop;shared host;95% within-run median intervals, not portable startup guarantees')
a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps({k:{v:{w:q['median_ms'] for w,q in x.items()} for v,x in r['samples'].items()} for k,r in rows.items()}))
