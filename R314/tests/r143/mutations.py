#!/usr/bin/env python3
"""Seven non-equivalent isolated assembly defects must be detected before use.
No release file/pin is modified. Tests return a rejection, mismatch or child fault.
"""
from pathlib import Path
import json,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
rect=(ROOT/'runtime/math52/rect143.S').read_text();base=(ROOT/'runtime/math52/native_base140.S').read_text().split('.include "runtime/math52/rect143.S"')[0]
mutations=[('carry','adc rdx,0','adc rdx,1','base'),('final-limb','mov qword ptr [r10+r15*8],rsi','mov qword ptr [r10+r15*8],rax','rect'),('alias','jb .Lrect143_alias','ja .Lrect143_alias','rect'),('zero','jz .Lrect143_zero','jnz .Lrect143_zero','rect'),('capacity','jb .Lrect143_capacity','ja .Lrect143_capacity','rect'),('row-stride','add r10,8','add r10,16','rect'),('callee-save','pop rbx','add rsp,8','rect')]
probe='''import ctypes as C,sys
U=C.c_uint64;P=C.POINTER(U);l=C.CDLL(sys.argv[1]);f=l.test_rect143_abi;f.argtypes=[P,C.c_size_t,P,C.c_size_t,P,C.c_size_t];f.restype=C.c_int
assert f(None,0,None,3,None,0)==0
for n,m in [(1,1),(1,4),(2,4),(3,7),(7,3),(5,5)]:
 a=(U*n)(*([2**64-1]*n));b=(U*m)(*([2**64-1]*m));o=(U*(n+m+16))(*([77]*(n+m+16)))
 assert f(a,n,b,m,o,n+m)==0
 want=((1<<(64*n))-1)*((1<<(64*m))-1)
 assert all(o[i]==((want>>(64*i))&((1<<64)-1)) for i in range(n+m))
 assert all(o[i]==77 for i in range(n+m,n+m+16))
raw=l.kru_mp52_mul_rect;raw.argtypes=f.argtypes;raw.restype=C.c_int
a=(U*32)(*([7]*32));b=(U*32)(*([9]*32));before=bytes(a)
assert raw(a,3,b,4,a,8)==-2 and bytes(a)==before
out=(U*8)(*([33]*8));before=bytes(out);assert raw(a,3,b,4,out,6)==-4 and bytes(out)==before
'''
results=[]
with tempfile.TemporaryDirectory() as td:
 d=Path(td);p=d/'probe.py';p.write_text(probe)
 for name,old,new,which in [('control','','','')]+mutations:
  a,b=base,rect
  if which=='base':assert old in a;a=a.replace(old,new)
  elif which=='rect':assert old in b;b=b.replace(old,new)
  src=d/(name+'.S');obj=d/(name+'.o');abi=d/'abi.o';so=d/(name+'.so');src.write_text(a+'\n'+b+'\n.section .note.GNU-stack,"",@progbits\n')
  subprocess.run(['as','--64','-o',obj,src],check=True,capture_output=True);subprocess.run(['as','--64','-o',abi,ROOT/'tests/r143/abi.S'],check=True,capture_output=True);subprocess.run(['ld','-shared','-o',so,obj,abi],check=True,capture_output=True)
  q=subprocess.run(['python3',p,so],capture_output=True,timeout=10);assert (q.returncode==0)==(name=='control'),(name,q.returncode,q.stderr)
  results.append(dict(mutant=name,returncode=q.returncode,status='control-pass' if name=='control' else 'detected'))
data=dict(non_equivalent_mutants=7,killed=7,results=results,scope='seven selected defects, not comprehensive mutation coverage');(ROOT/'evidence/r143/mutations.json').write_text(json.dumps(data,indent=2)+'\n');print(json.dumps(data))
