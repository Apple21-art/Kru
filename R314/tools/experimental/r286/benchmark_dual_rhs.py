#!/usr/bin/env python3
"""Reproducible local, end-to-end CLI compilation latency (not runtime speed)."""
import json,statistics,time,subprocess
from pathlib import Path
from test_dual_rhs import fixture,OLD,NEW
DATA=[]
for name,bank,pattern in [('gpr_alternating',1,0),('xmm_alternating',2,0),('gpr_three_way',1,1),('gpr_hot_cold',1,2),('xmm_three_way',2,1)]:
 packet,_=fixture(256,bank,1,pattern,5 if bank==1 else 1.5)
 row={'name':name,'ops_per_branch':256,'source_packet_bytes':len(packet)}
 for key,binpath in [('r285',OLD),('r286',NEW)]:
  for i in range(6):subprocess.run([str(binpath)],input=packet,stdout=subprocess.DEVNULL,check=True,timeout=10)
  durations=[]
  for i in range(48):
   start=time.perf_counter_ns()
   subprocess.run([str(binpath)],input=packet,stdout=subprocess.DEVNULL,check=True,timeout=10)
   durations.append((time.perf_counter_ns()-start)/1e6)
  row[key+'_median_ms']=round(statistics.median(durations),4)
  result=subprocess.run([str(binpath)],input=packet,capture_output=True,check=True,timeout=10)
  row[key+'_elf_bytes']=len(result.stdout)
 DATA.append(row)
print(json.dumps({'benchmark':'R286 bounded SSA Machine emitter, process startup and ELF output','units':'milliseconds or bytes, lower is better','method':'48 end-to-end executions after 6 warmups; local host; no generated-program runtime benchmark','results':DATA},indent=2))
