#!/usr/bin/env python3
"""Independent numerical regressions for internal exp and public hyperbolics.
Calls actual compiled Kru functions, including review-discovered hard values.
"""
from pathlib import Path
import ctypes as C,json,math,mmap,random,struct,subprocess as S,tempfile,unittest
R=Path(__file__).resolve().parents[2]
def bits(x):return struct.unpack('<Q',struct.pack('<d',x))[0]
def value(x):return struct.unpack('<d',struct.pack('<Q',x))[0]
class Accuracy(unittest.TestCase):
 def test_exact_biased_exponent_conversion(self):
  with tempfile.TemporaryDirectory() as td:
   d=Path(td);p=d/'convert.kru';out=d/'convert.elf'
   p.write_text('pub fn main(e:i64)->u64{ret f64_sub_bits(4841369599423283200u64 | cast<u64>(e+2048i64),4841369599423285248u64)}\n')
   S.run([R/'kru','fast-build',p,out],check=True,capture_output=True)
   blob=out.read_bytes();off=0x209+struct.unpack_from('<i',blob,0x205)[0]
   mem=mmap.mmap(-1,len(blob),prot=7);mem.write(blob)
   fn=C.CFUNCTYPE(C.c_uint64,C.c_int64)(C.addressof(C.c_char.from_buffer(mem))+off)
   for e in range(-1074,1024):self.assertEqual(fn(e),bits(float(e)),e)
   mem.close()
 def test_compact_and_hyperbolic_review_regressions(self):
  rng=random.Random(160655)
  xs=[-655.132735507933,-605.0480446923318,-710.,710.,-1e-12,1e-12]+[rng.uniform(-710,710) for _ in range(20000)]
  observed={}
  with tempfile.TemporaryDirectory() as td:
   d=Path(td)
   for module,name,tol,ref in [('hyperbolic','sinh',4e-13,math.sinh),('hyperbolic','cosh',4e-13,math.cosh),('hyperbolic','tanh',4e-13,math.tanh),('compact','exp',3e-13,math.exp)]:
    p=d/'case.kru';out=d/'case.elf';p.write_text(f'use std::math::real160::{module} as op;\npub fn main(x:u64)->u64{{ret op::{name}(x)}}\n')
    q=S.run([R/'kru','fast-build',p,out],capture_output=True)
    self.assertEqual(q.returncode,0,q.stderr.decode())
    blob=out.read_bytes();off=0x209+struct.unpack_from('<i',blob,0x205)[0]
    mem=mmap.mmap(-1,len(blob),prot=7);mem.write(blob);fn=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+off)
    worst=0.
    for x in xs:
     if name=='exp' and x>709.7:continue
     expected=ref(x);got=value(fn(bits(x)))
     err=abs((got-expected)/expected) if expected else abs(got)
     worst=max(worst,err)
     self.assertLessEqual(err,tol,(name,x,got,expected,err,tol))
    observed[name]=dict(cases=len(xs),maximum_relative_error=worst,tolerance=tol,elf_bytes=len(blob))
    mem.close()
  p=R/'evidence/r160/real';p.mkdir(parents=True,exist_ok=True)
  (p/'compact-accuracy.json').write_text(json.dumps(dict(status='PASS',observed=observed,note='Observed error on deterministic cases; not a proof of a uniform bound.'),indent=2)+'\n')
if __name__=='__main__':unittest.main()
