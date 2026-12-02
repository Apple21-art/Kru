#!/usr/bin/env python3
"""Offline R284 native packet-to-ELF process benchmark; not program runtime."""
from pathlib import Path
import json,struct,subprocess,sys,time,statistics
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests'/'r284'))
from test_native_ssa_machine import make_rows,edgepacket,parse,blob
TOOL=ROOT/'.kru-current/kru-ssa-machine'

def timed(packet,runs):
 for _ in range(10):
  p=subprocess.run((TOOL,),input=packet,capture_output=True)
  assert p.returncode==0
 durations=[]
 for _ in range(runs):
  start=time.perf_counter_ns()
  p=subprocess.run((TOOL,),input=packet,capture_output=True)
  durations.append((time.perf_counter_ns()-start)/1e6)
  assert p.returncode==0 and p.stdout[:4]==b'\x7fELF'
 return {'runs':runs,'input_bytes':len(packet),'elf_bytes':len(p.stdout),
         'process_end_to_end_median_ms':round(statistics.median(durations),4),
         'min_ms':round(min(durations),4),'max_ms':round(max(durations),4)}

a,b,ids,layout=make_rows()
vals=[0]*len(layout);vals[ids[201]-1]=1;vals[ids[202]-1]=9
small=blob(a,b,vals,ids[201],ids[100],[(2,ids[200],ids[201],ids[202])],[(7,ids[203],ids[201],ids[202])])
stress=[]
for pred,prefix in ((10,10000),(11,20000)):
 for j in range(256):stress.append((9,pred,30,0,50000+j,prefix+j,1))
 for dest,src in ((90001,31000),(90002,31001)):
  stress.append((9,pred,30,0,dest,src,1))
sa=edgepacket(stress,0);sb=edgepacket(stress,258)
sid={v:j+1 for j,(v,_) in enumerate(parse(sa)['layout'])}
sv=[0]*len(parse(sa)['layout']);sv[sid[31000]-1]=1;sv[sid[31001]-1]=7
true_ops=[];false_ops=[]
for j in range(256):
 true_ops.append((2,sid[10000+j],sid[31001] if j==0 else sid[10000+j-1],sid[31000]))
 false_ops.append((4,sid[20000+j],sid[31001] if j==0 else sid[20000+j-1],sid[31000]))
big=blob(sa,sb,sv,sid[31000],sid[50255],true_ops,false_ops)
result={'scope':'native tool process startup + packet verification + codegen + ELF stdout serialization, not source compilation or program runtime',
 'small_one_op_per_branch':timed(small,100),'maximum_256_ops_per_branch':timed(big,50)}
(ROOT/'Kru-R284-Benchmark-Results.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
