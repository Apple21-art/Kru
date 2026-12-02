#!/usr/bin/env python3
"""Independent lane-wise Python field semantics vs handwritten assembly."""
import ctypes as C,subprocess as S,tempfile,random,json,sys
from pathlib import Path
R=Path(__file__).resolve().parents[2];U=C.c_uint32;Q=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;r=random.Random(146146);checks=0
with tempfile.TemporaryDirectory() as td:
 d=Path(td);src=d/'test.S';src.write_text((R/'runtime/math52/ntt146.S').read_text().replace('.hidden kru_ntt146_', '# .hidden kru_ntt146_').replace('.hidden kru_ntt147_', '# .hidden kru_ntt147_'))
 obj=d/'test.o';so=d/'test.so';S.run(['as','--64','-o',obj,src],check=True);S.run(['ld','-shared','-o',so,obj],check=True);l=C.CDLL(str(so))
 if not l.kru_ntt146_available():print('SKIP raw AVX2 lane observer: CPU/OS unavailable');sys.exit(0)
 for p,g in [(2130706433,3),(2113929217,5)]:
  root=l.kru_ntt146_roots;root.argtypes=[P,P,Z,P,U,U,U,Q]
  point=l.kru_ntt146_point;point.argtypes=[P,P,Z,U,Q]
  stage=l.kru_ntt147_slice;stage.argtypes=[P,P,Z,Z,Z,P,P,U]
  for trial in range(160):
   h=8<<(trial%7);w=(U*h)();sh=(U*h)();rr=r.randrange(1,p);seed=(U*8)(*[pow(rr,i,p) for i in range(8)]);step=pow(rr,8,p)
   root(w,sh,h,seed,step,(step<<32)//p,p,(1<<64)//p)
   assert all(w[i]==pow(rr,i,p) and sh[i]==(w[i]<<32)//p for i in range(h));checks+=2*h
   a=[r.randrange(p) for _ in range(2*h)];b=[r.randrange(p) for _ in a]
   a[:8]=[0,1,2,p//2,p-3,p-2,p-1,p-1];b[:8]=[p-1,p-1,p-2,p-1,2,p-2,p-1,0]
   aa=(U*len(a))(*a);bb=(U*len(b))(*b);point(aa,bb,len(a),p,(1<<64)//p)
   assert list(aa)==[x*y%p for x,y in zip(a,b)];checks+=len(a)
   for inv in [0,1]:
    aa=(U*len(a))(*a);bb=(U*len(b))(*b);stage(aa,None if inv else bb,h,1,h,w,sh,p)
    expected=([(a[i]+a[i+h]*w[i])%p for i in range(h)]+[(a[i]-a[i+h]*w[i])%p for i in range(h)] if inv else [(a[i]+a[i+h])%p for i in range(h)]+[(a[i]-a[i+h])*w[i]%p for i in range(h)])
    assert list(aa)==expected;(checks:=checks+len(a))
result=dict(lane_checks=checks,scope='bounded field/root/butterfly differential, not formal ISA proof',failures=[])
(R/'evidence/r146/fields.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
