#!/usr/bin/env python3
"""Actual native bit-for-bit R164 differential and exact helper regressions.

Development observers only. KRU_COMPLEX165_MACHINE selects an unfrozen backend;
otherwise the release CLI is used. No qualification timings are run here.
"""
from baseline import baseline_root

import argparse,ctypes as C,json,math,random,struct,sys
from fractions import Fraction as F
from pathlib import Path
from complex_support import NativeComplex,bits,value,ROOT
sys.path.insert(0,str(ROOT/'tests/r164'))
from complex_accuracy import corpus
BASELINE=baseline_root()

def main():
 p=argparse.ArgumentParser();p.add_argument('--output',type=Path,default=ROOT/'docs/evidence/r165/complex/regression.json');p.add_argument('--quick',action='store_true');p.add_argument('--native-roots',action='store_true',help='check norm and abs against hypot within 2 ULP for the hardware-root implementation');a=p.parse_args()
 rows=corpus();rows=rows[::37] if a.quick else rows
 report={'baseline':str(BASELINE),'corpus_pairs':len(rows),'operations':{},'helper_checks':{},'failures':[],'timings':'none'}
 for op in ['add','sub','scale','mul','div','square','reciprocal','norm','abs','abs2']:
  count=0
  with NativeComplex(op) as new,NativeComplex(op,root=BASELINE) as old:
   for x,y,group in rows:
    inputs=tuple(map(bits,[x.real,x.imag,y.real,y.imag]));got=new.raw(*inputs);want=old.raw(*inputs)
    if a.native_roots and op in ('norm','abs'):
     expected=math.hypot(x.real,x.imag)
     equal=math.isinf(value(got))==math.isinf(expected) and abs(got-bits(expected))<=2
    else:
     equal=got==want
    if not equal:report['failures'].append([op,group,[hex(v) for v in inputs],got,want])
    count+=1
  report['operations'][op]=count
  print(op,count,'within 2 hypot ULP' if a.native_roots and op in ('norm','abs') else 'bit-identical',not report['failures'],flush=True)
 rng=random.Random(165165)
 with NativeComplex('prod') as fn:
  normalized=[0,1<<63]
  for top in [0,1,2,(1<<25)-2,(1<<25)-1]:
   for low in [0,1,(1<<26)-1,1<<26,(1<<26)+1,(1<<27)-1]:
    normalized.extend([(1023<<52)|(top<<27)|low,(1<<63)|(1023<<52)|(top<<27)|low])
  pairs=[(x,y) for x in normalized for y in normalized]
  pairs.extend(((1023<<52)|rng.getrandbits(52)|(rng.randrange(2)<<63),(1023<<52)|rng.getrandbits(52)|(rng.randrange(2)<<63)) for _ in range(200 if a.quick else 20000))
  for x,y in pairs:
   hi,lo=fn.raw(x,0,y)
   assert F(value(hi))+F(value(lo))==F(value(x))*F(value(y)),('prod exact',hex(x),hex(y),hex(hi),hex(lo))
  report['helper_checks']['exact_two_product']=len(pairs)
 with NativeComplex('prepare') as fn:
  patterns=[0,1<<63,0x7fefffffffffffff,0xffefffffffffffff]
  for n in range(52):
   for x in {1<<n,(1<<(n+1))-1,(1<<n)+1}:patterns.extend([x,x|(1<<63)])
  patterns += [rng.randrange(0x7ff0000000000000)|(rng.randrange(2)<<63) for _ in range(100 if a.quick else 10000)]
  for raw in patterns:
   m,e=math.frexp(value(raw));unit=bits(m*2) if m else raw;exponent=e-1 if m else 0
   assert fn.raw(raw)==(unit,exponent&((1<<64)-1)),('prepare exact',hex(raw),fn.raw(raw),(unit,exponent))
  report['helper_checks']['exact_prepare']=len(patterns)
 with NativeComplex('scalbn') as new,NativeComplex('scalbn',root=BASELINE) as old:
  patterns=[0,1<<63,1,(1<<52)-1,1<<52,(1<<52)+1,0x7fefffffffffffff,0x7ff0000000000000,0x7ff0000000000001]
  patterns += [rng.randrange(0x7ff0000000000000)|(rng.randrange(2)<<63) for _ in range(50 if a.quick else 1000)]
  ns=[-(1<<63),-4097,-2048,-1075,-1023,-1022,-969,-54,-53,-1,0,1,53,969,1022,1023,2047,4097,(1<<63)-1]
  count=0
  for raw in patterns:
   exponent=((raw&0x7fffffffffffffff)>>52)-1023
   for n in ns+[-1022-exponent,-1023-exponent,1023-exponent,1024-exponent]:
    got=new.raw(raw,0,n&((1<<64)-1));want=old.raw(raw,0,n&((1<<64)-1))
    assert got==want,('scalbn',hex(raw),n,hex(got),hex(want))
    count+=1
  report['helper_checks']['scalbn_baseline_bits']=count
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(report,indent=2)+'\n')
 assert not report['failures'],report['failures'][:3]
 print(json.dumps(report))
if __name__=='__main__':main()
