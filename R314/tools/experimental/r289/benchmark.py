#!/usr/bin/env python3
"""Local wall-clock and ELF sizes; startup included. Not a runtime speed claim."""
from pathlib import Path
import subprocess, tempfile, time, statistics, json
ROOT=Path(__file__).resolve().parents[3]
EX=ROOT/'tools/experimental/r289'
KRU=ROOT/'kru'
OLD=ROOT/'tools/experimental/r287/kru-ssa-machine-r287'
NEW=EX/'kru-ssa-machine-r289'
BRIDGE=EX/'kru-ir32-machine-r289'

def run(cmd,raw=None):
 t=time.perf_counter_ns()
 q=subprocess.run([str(p) for p in cmd],input=raw,capture_output=True,timeout=20)
 dt=(time.perf_counter_ns()-t)/1e6
 if q.returncode!=0:raise RuntimeError((cmd,q.returncode,q.stderr[-500:]))
 return q,dt

def bench(cmd,raw=None,n=39):
 samples=[]
 for _ in range(n):
  if len(cmd)>=4 and cmd[1]=='emit-ir32':Path(cmd[3]).unlink(missing_ok=True)
  samples.append(run(cmd,raw)[1])
 return round(statistics.median(samples),4)

def main():
 rows=[]
 with tempfile.TemporaryDirectory() as folder:
  path=Path(folder)
  cases=[('branch-true',ROOT/'tests/r289/branch_true.kru'),
         ('branch-false',ROOT/'tests/r289/branch_false.kru'),
         ('straight64',ROOT/'tests/r288/fixtures/simple64.kru')]
  s=path/'chain.kru';s.write_text('fn main()->i64{var v:i64=1;'+''.join('v=v+1;' for _ in range(45))+'ret v;}')
  cases.append(('45-update-chain',s))
  for label,source in cases:
   ir=path/(label+'.ir');legacy=path/(label+'.legacy')
   run([KRU,'emit-ir32',source,ir]);run([KRU,'wide-native',source,legacy])
   raw=ir.read_bytes();packet=run([BRIDGE],raw)[0].stdout
   old=run([OLD],packet)[0].stdout;compact=run([NEW],packet)[0].stdout
   row={'case':label,'source_bytes':source.stat().st_size,'typed_ir32_bytes':len(raw),
       'machine_packet_bytes':len(packet),'mature_elf_bytes':legacy.stat().st_size,
       'r287_elf_bytes':len(old),'r289_elf_bytes':len(compact),
       'r289_vs_r287_bytes_saved':len(old)-len(compact),
       'frontend_median_ms':bench([KRU,'emit-ir32',source,path/'overwrite.ir'],n=31),
       'bridge_median_ms':bench([BRIDGE],raw),
       'compact_emitter_median_ms':bench([NEW],packet),
       'r287_emitter_median_ms':bench([OLD],packet)}
   rows.append(row)
 print(json.dumps({'measurement':'local warm-process medians incl. launch, 31 frontend and 39 native tool invocations','fixtures':rows},indent=2))

if __name__=='__main__':main()
