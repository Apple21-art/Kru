#!/usr/bin/env python3
"""Eight selected isolated wrong-code defects, no production pin/file mutation."""
from pathlib import Path
import subprocess,tempfile,json
ROOT=Path(__file__).resolve().parents[2];text=(ROOT/'runtime/math52/radix144.S').read_text().replace('.hidden kru_radix144','')
mutants=[('negative-high','sub rdx,r8','add rdx,r8'),('carry-extension','adc rdx,-1','adc rdx,0'),('ceil-correction','neg r9','not r9'),('high-borrow','sbb rax,0','sub rax,0'),('predicate','jne .Lradix144_try_b','je .Lradix144_try_b'),('late-scan','jb .Lradix144_scan_a','ja .Lradix144_scan_a'),('high-offset','lea rdi,[r10+r11*8]','lea rdi,[r10+r11*4]'),('other-operand','mov rsi,r9','mov rsi,r8'),('c1-complement','not rax','neg rax'),('bulk-copy','rep movsq','nop')]
probe='''import ctypes as C,sys
U=C.c_uint64;P=C.POINTER(U);MASK=(1<<64)-1;l=C.CDLL(sys.argv[1]);f=l.kru_radix144;f.argtypes=[P,P,P,C.c_size_t];f.restype=C.c_int
for n in (2,3,7,16):
 R=1<<(64*n)
 for c in (1,2,17,MASK):
  for y in (0,1,1<<(64*(n-1)),R-1,123456789112233445566):
   x=R-c;a=(U*n)(*[(x>>(64*i))&MASK for i in range(n)]);b=(U*n)(*[(y>>(64*i))&MASK for i in range(n)]);o=(U*(2*n+8))(*([77]*(2*n+8)))
   assert f(a,b,o,n)==1;want=x*y;assert all(o[i]==((want>>(64*i))&MASK) for i in range(2*n));assert all(o[i]==77 for i in range(2*n,2*n+8))
 a=(U*n)(*([MASK]*n));a[n-1]^=1;b=(U*n)(*([1]*n));o=(U*(2*n))(*([77]*(2*n)));before=bytes(o);assert f(a,b,o,n)==0 and bytes(o)==before
'''
results=[]
with tempfile.TemporaryDirectory() as td:
 d=Path(td);p=d/'probe.py';p.write_text(probe)
 for name,old,new in [('control','','')]+mutants:
  s=d/(name+'.S');o=d/(name+'.o');so=d/(name+'.so');assert old in text;s.write_text(text.replace(old,new) if name!='control' else text)
  subprocess.run(['as','--64','-o',o,s],check=True,capture_output=True);subprocess.run(['ld','-shared','-o',so,o],check=True,capture_output=True);r=subprocess.run(['python3',p,so],capture_output=True,timeout=10);assert (r.returncode==0)==(name=='control'),(name,r.returncode,r.stderr)
  results.append(dict(name=name,result='pass' if name=='control' else 'detected',code=r.returncode))
data=dict(mutants=10,killed=10,scope='selected algorithm/predicate wrong-code defects, not full Atlas mutation gate',results=results);(ROOT/'evidence/r144/mutations.json').write_text(json.dumps(data,indent=2)+'\n');print(json.dumps(data))
