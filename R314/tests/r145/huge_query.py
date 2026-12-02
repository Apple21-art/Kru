#!/usr/bin/env python3
"""Workspace bytes must be representable before pointer checks or reads."""
from pathlib import Path
import ctypes as C,json,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;M=(1<<64)-1;checks=0
with tempfile.TemporaryDirectory() as td:
 for family in ('math52','bigint53'):
  obj=Path(td)/(family+'.o');so=obj.with_suffix('.so');subprocess.run([ROOT/'kru',family+'-object',obj],check=True,capture_output=True);subprocess.run(['ld','-shared','-o',so,obj],check=True)
  l=C.CDLL(str(so));q=l.kru_mp52_scratch_limbs;q.argtypes=[Z];q.restype=Z
  f=l.kru_mp52_mul;f.argtypes=[P,P,P,Z,P,Z];f.restype=C.c_int
  a=(U*8)(*range(8));b=(U*8)(*range(8));o=(U*16)(*([77]*16));scratch=(U*8)();before=bytes(o)
  for n in (1<<59,(1<<60)-17,(1<<60)-16,(1<<60)-1,1<<60,M):
   need=q(n)
   assert need==0,(family,n,'unrepresentable workspace accepted',need,(need*8)&M)
   # The huge-count rejection must precede all dereferences. These allocations
   # deliberately do NOT back the enormous declared input/output spans.
   assert f(a,b,o,n,scratch,M)==-1 and bytes(o)==before
   checks+=1
result=dict(huge_count_fail_closed_checks=checks,failures=[]);(ROOT/'evidence/r145/huge-query.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
