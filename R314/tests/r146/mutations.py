#!/usr/bin/env python3
"""200 selected reversible arithmetic mutants; pinned files never modified.
This is deliberately scoped, not the Atlas's broad emitter/allocator fault model.
"""
from pathlib import Path
import subprocess as S,tempfile,json,sys
R=Path(__file__).resolve().parents[2];source=(R/'runtime/math52/ntt146.S').read_text()
mut=[]
needle='FWD "vpshufd ymm1,ymm0,0xb1",0xaa,0,0'
for perm in range(160):mut.append(('fwd-permutation-%d'%perm,needle,needle.replace('0xb1',hex(perm))))
for shift in range(1,22):
 if shift!=32:mut.append(('lane-high-shift-%d'%shift,'vpsrlq \\t0, \\t0, 32','vpsrlq \\t0, \\t0, %d'%shift))
for shift in range(1,20):mut.append(('crt-bit-shift-%d'%shift,'shr r8,cl','shr r8,%d'%shift))
assert len(mut)==200
probe='''import ctypes as C,sys,random
U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;l=C.CDLL(sys.argv[1]);q=l.kru_mp52_speed_scratch_limbs;q.argtypes=[Z,Z];q.restype=Z;f=l.kru_mp52_mul_speed;f.argtypes=[P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int;r=random.Random(146)
for an,bn in [(1024,1024),(1025,1025),(2731,2049)]:
 a=(U*an).from_buffer_copy(r.randbytes(an*8));b=(U*bn).from_buffer_copy(r.randbytes(bn*8));s=(U*(q(an,bn)+2))();o=(U*(an+bn+2))();s[0]=s[-1]=123;o[0]=o[-1]=456;op=C.cast(C.byref(o,8),P);sp=C.cast(C.byref(s,8),P)
 assert f(a,an,b,bn,op,an+bn,sp,q(an,bn))==0
 assert int.from_bytes(C.string_at(op,(an+bn)*8),'little')==int.from_bytes(bytes(a),'little')*int.from_bytes(bytes(b),'little')
 assert s[0]==s[-1]==123 and o[0]==o[-1]==456
'''
rows=[]
with tempfile.TemporaryDirectory() as td:
 d=Path(td);asm=(R/'build/r146/bigint53-candidate.S').read_text().replace('.include "runtime/math52/ntt146.S"','')
 ctrl=d/'controller.S';ctrl.write_text(asm);co=d/'controller.o';S.run(['as','--64','-I',R,'-o',co,ctrl],check=True,capture_output=True)
 pp=d/'probe.py';pp.write_text(probe)
 for name,old,new in [('control','','')]+mut:
  assert old in source
  text=source if name=='control' else source.replace(old,new,1)
  src=d/'mutant.S';obj=d/'mutant.o';so=d/'mutant.so';src.write_text(text)
  S.run(['as','--64','-o',obj,src],check=True,capture_output=True);S.run(['ld','-shared','-o',so,co,obj],check=True,capture_output=True)
  p=S.run(['python3',pp,so],capture_output=True,timeout=5)
  status='PASS' if name=='control' and p.returncode==0 else 'DETECTED' if name!='control' and p.returncode!=0 else 'SURVIVED'
  rows.append(dict(name=name,status=status,returncode=p.returncode))
  assert name!='control' or p.returncode==0,p.stderr.decode()
result=dict(mutants=len(mut),killed=sum(x['status']=='DETECTED' for x in rows),scope='160 final-codelet permutations, 21 unsigned-product high shifts, 19 CRT carry shifts; selected numerical faults only',results=rows)
(R/'evidence/r146/mutations.json').write_text(json.dumps(result,indent=2)+'\n');print(result['killed'],'/',len(mut),'detected')
assert result['killed']==len(mut),[x for x in rows if x['status']=='SURVIVED']
