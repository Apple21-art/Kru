#!/usr/bin/env python3
"""Offline median launch-to-output timings. Not Kru runtime code."""
import json, pathlib, statistics, subprocess, tempfile, time
root=pathlib.Path(__file__).resolve().parents[3]
tool=root/'tools/experimental/r290'
gen=(tool/'CURRENT').read_text().strip()
bin=tool/'generations'/gen
source=root/'tests/r290/runtime_gt.kru'
data={'frontend':[],'bridge':[],'emitter':[],'total':[]}
with tempfile.TemporaryDirectory(prefix='kru-r290-bench-') as tmp:
 for i in range(100):
  ir=pathlib.Path(tmp)/f'{i}.ir32';a=time.perf_counter_ns()
  subprocess.run([str(root/'kru'),'emit-ir32',str(source),str(ir)],check=True,capture_output=True)
  b=time.perf_counter_ns()
  packet=subprocess.run([str(bin/'bridge')],input=ir.read_bytes(),check=True,capture_output=True).stdout
  c=time.perf_counter_ns()
  elf=subprocess.run([str(bin/'emitter')],input=packet,check=True,capture_output=True).stdout
  d=time.perf_counter_ns()
  for k,v in [('frontend',(b-a)/1e6),('bridge',(c-b)/1e6),('emitter',(d-c)/1e6),('total',(d-a)/1e6)]:data[k].append(v)
 mature=pathlib.Path(tmp)/'mature.elf'
 subprocess.run([str(root/'kru'),'wide-native',str(source),str(mature)],check=True,capture_output=True)
 result={'fixture':'runtime_gt.kru','sample_count':100,'metrics_ms':{k:{'median':round(statistics.median(v),4),'p95':round(sorted(v)[94],4)} for k,v in data.items()},'experimental_elf_bytes':len(elf),'mature_elf_bytes':mature.stat().st_size,'notes':'Warm OS cache. Timings include three process starts, subprocess I/O and file creation; runtime execution not included. Distinct program output conventions.'}
 (root/'Kru-R290-Benchmarks.json').write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result,indent=2))
