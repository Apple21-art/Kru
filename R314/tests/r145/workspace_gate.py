#!/usr/bin/env python3
"""Public workspace capacity improvement; no RSS claim."""
from pathlib import Path
import argparse,ctypes as C,json,subprocess,tempfile
p=argparse.ArgumentParser();p.add_argument('--baseline-root',type=Path,required=True);p.add_argument('--candidate-root',type=Path,required=True);p.add_argument('--output',type=Path,required=True);a=p.parse_args()
rows=[]
with tempfile.TemporaryDirectory() as td:
 for family in ('math52','bigint53'):
  libs=[]
  for i,root in enumerate((a.baseline_root,a.candidate_root)):
   obj=Path(td)/f'{family}-{i}.o';so=obj.with_suffix('.so')
   subprocess.run([root.resolve()/'kru',family+'-object',obj],cwd=root,check=True,capture_output=True)
   subprocess.run(['ld','-shared','-o',so,obj],check=True)
   l=C.CDLL(str(so));l.kru_mp52_scratch_limbs.argtypes=[C.c_size_t];l.kru_mp52_scratch_limbs.restype=C.c_size_t;libs.append(l)
  for n in (512,513,777,1024,2048,4095,4096,4097,8191,8192,16384,65536):
   before,after=[l.kru_mp52_scratch_limbs(n) for l in libs]
   rows.append(dict(family=family,n=n,baseline_limbs=before,candidate_limbs=after,ratio=after/before))
a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(rows,indent=2)+'\n')
bad=[r for r in rows if r['ratio']>.70]
assert not bad, ('30% workspace improvement not met',bad)
print('PASS: all 24 public query cases reserve at least 30% fewer scratch limbs')
