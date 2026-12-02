#!/usr/bin/env python3
"""Selected wrong-code evaluator mutations in isolated subprocesses."""
from pathlib import Path
import subprocess,tempfile,json
ROOT=Path(__file__).resolve().parents[2];source=(ROOT/'runtime/math52/eval145.S').read_text()
mutants=[('point2-high-shift','shr rdx,62','shr rdx,63'),
 ('point2-low-shift','shl rax,2','shl rax,1'),
 ('positive-carry','adc rdx,0','adc rdx,1'),
 ('negative-borrow','sbb rdx,0','sub rdx,0'),
 ('signed-carry','sar rdx,63','shr rdx,63'),
 ('negative-complement','not rax','neg rax'),
 ('negate-initial-carry','stc','clc'),
 ('second-chunk','lea r9,[rdi+rdx*8]','lea r9,[rdi+rdx*4]'),
 ('padding-overrun','mov qword ptr [rcx+8],rdx','mov qword ptr [rcx+16],rdx'),
 ('negative-return','mov eax,1','xor eax,eax')]
probe='''import ctypes as C,sys,random
U=C.c_uint64;P=C.POINTER(U);M=(1<<64)-1;l=C.CDLL(sys.argv[1]);f=l.observe;f.argtypes=[P,C.c_size_t,C.c_size_t,P,C.c_int];f.restype=C.c_int;r=random.Random(145)
for k in (1,2,7,17):
 for missing in (0,1,2):
  n=3*k-missing
  if n<2*k:continue
  for x in (0,(1<<(64*n))-1,((1<<(64*k))-1)<<(64*k),r.getrandbits(64*n)):
   a=(U*n)(*[(x>>(64*i))&M for i in range(n)]);mask=(1<<(64*k))-1;parts=[(x>>(64*k*i))&mask for i in range(3)]
   for point in (-1,1,2):
    out=(U*(k+4))(*([77]*(k+4)));p=C.cast(C.byref(out,8),P);want=parts[0]+point*parts[1]+point*point*parts[2];s=f(a,n,k,p,point)
    assert s==(want<0) and int.from_bytes(C.string_at(p,(k+2)*8),'little')==abs(want)
    assert out[0]==out[-1]==77
'''
rows=[]
with tempfile.TemporaryDirectory() as td:
 d=Path(td);p=d/'probe.py';p.write_text(probe)
 for name,old,new in [('control','','')]+mutants:
  assert old in source
  text=source if name=='control' else source.replace(old,new)
  s=d/(name+'.S');o=s.with_suffix('.o');so=s.with_suffix('.so')
  s.write_text(text+'\n.global observe\n.set observe,kru_eval3_145\n.section .note.GNU-stack,"",@progbits\n')
  subprocess.run(['as','--64','-o',o,s],check=True,capture_output=True);subprocess.run(['ld','-shared','-o',so,o],check=True,capture_output=True)
  r=subprocess.run(['python3',p,so],capture_output=True,timeout=10)
  assert (r.returncode==0)==(name=='control'),(name,r.returncode,r.stderr.decode())
  rows.append(dict(name=name,status='PASS' if name=='control' else 'DETECTED',returncode=r.returncode))
result=dict(mutants=10,killed=10,scope='selected evaluator defects, not the 200-mutant Atlas gate',results=rows);(ROOT/'evidence/r145/mutations.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
