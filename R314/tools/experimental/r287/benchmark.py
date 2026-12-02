#!/usr/bin/env python3
"""End-to-end compile latency and output size on local synthetic fixtures."""
import json,statistics,subprocess,time,sys
from pathlib import Path
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here))
from test_four_rhs import fixture
from test_dead_defs import fixture as dead
old=here.parent/'r286/kru-ssa-machine-r286'
new=here/'kru-ssa-machine-r287'
rows=[]
for label,make in [
 ('gpr_4way_256',lambda:fixture(256,1,1,0,5)[0]),
 ('f64_4way_256',lambda:fixture(256,2,1,0,1.5)[0]),
 ('gpr_5way_256',lambda:fixture(256,1,1,1,5)[0]),
 ('f64_5way_256',lambda:fixture(256,2,1,1,1.5)[0]),
 ('gpr_dce_256',lambda:dead(256,1,1,2)[0]),
 ('f64_dce_256',lambda:dead(256,2,1,2)[0]),
]:
 packet=make();row={'fixture':label,'packet_bytes':len(packet)}
 for ver,binpath in [('r286',old),('r287',new)]:
  for _ in range(4):subprocess.run([str(binpath)],input=packet,stdout=subprocess.DEVNULL,check=True,timeout=10)
  times=[]
  for _ in range(30):
   t=time.perf_counter_ns();subprocess.run([str(binpath)],input=packet,stdout=subprocess.DEVNULL,check=True,timeout=10)
   times.append((time.perf_counter_ns()-t)/1e6)
  output=subprocess.run([str(binpath)],input=packet,capture_output=True,check=True,timeout=10).stdout
  row[ver+'_compile_median_ms']=round(statistics.median(times),4)
  row[ver+'_elf_bytes']=len(output)
 rows.append(row)
print(json.dumps({'method':'30 fresh subprocess compilations after four warmups; includes startup; synthetic two-predecessor Machine-SSA; local machine, no runtime speed claim', 'results':rows},indent=2))
