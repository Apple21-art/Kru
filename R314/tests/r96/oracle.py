#!/usr/bin/env python3
"""R96 optional development test: independent Python divmod with explicit scratch.
Production Kru builds never call Python or C.
"""
import ctypes as C
from pathlib import Path
import json, random, statistics, time
ROOT=Path(__file__).resolve().parents[2]
O=ROOT/'build/r96'
U=C.c_uint64; Z=C.c_size_t; P=C.POINTER(U); MASK=(1<<64)-1
libs={}
for name,file in [('r95','r95-pinned.so'),('r96','libkru_bigint53.so')]:
 lib=C.CDLL(str(O/file));fn=lib.kru_big53_udivrem
 fn.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];fn.restype=C.c_int
 libs[name]=fn

def make(x,n):return (U*max(n,1))(*(x>>(64*i)&MASK for i in range(n)))
def val(x,n):return sum(int(x[i])<<(64*i) for i in range(n))
def execute(name,a,b,an,bn):
 aa=make(a,an);bb=make(b,bn);q=make(0,an);r=make(0,bn);s=make(0,an+bn+1)
 t=time.perf_counter_ns()
 rc=libs[name](aa,an,bb,bn,q,an,r,bn,s,an+bn+1)
 ns=time.perf_counter_ns()-t
 return rc,val(q,an),val(r,bn),ns

rng=random.Random(0x9620)
counts={'random':0,'zero_limb_divisors':0,'sparse_quotients':0,'unit_quotients':0,'edge':0}
for idx in range(1700):
 an=rng.randrange(1,90)
 bn=rng.randrange(1,an+1)
 typ=idx%5
 a=rng.getrandbits(64*an)
 b=rng.getrandbits(64*bn) or 1
 if typ==1 and bn>1:
  k=rng.randrange(1,bn)
  b=(rng.getrandbits(64*(bn-k))|1)<<(64*k)
  counts['zero_limb_divisors']+=1
 elif typ==2:
  b=((1<<(64*(bn-1)))|rng.getrandbits(64*(bn-1)))
  a=b*rng.randrange(0,5)+rng.randrange(0,b)
  an=max(an,(a.bit_length()+63)//64)
  counts['sparse_quotients']+=1
 elif typ==3:
  b=max(b,1);a=b +rng.randrange(0,b)
  an=max(an,(a.bit_length()+63)//64)
  counts['unit_quotients']+=1
 elif typ==4:
  a=rng.choice([0,1,(1<<(64*an))-1]);b=rng.choice([1,(1<<(64*bn))-1,1<<(64*(bn-1))])
  counts['edge']+=1
 else:counts['random']+=1
 expected=divmod(a,b)
 for name in libs:
  result=execute(name,a,b,an,bn)
  assert result[:3]==(0,*expected),(name,idx,typ,an,bn,result[:3],expected)

# Every quotient digit zero/one boundary around very large divisors, and a
# dividend with large zero runs (avoid accidental early returns from trim).
for an,bn in [(128,64),(512,256),(1024,512)]:
 for shiftlimb in [0,1,bn//4,bn//2,bn-1]:
  if shiftlimb>=bn:continue
  b=(rng.getrandbits(64*(bn-shiftlimb))|1)<<(64*shiftlimb)
  a=rng.getrandbits(64*an)
  expected=divmod(a,b)
  for name in libs:
   result=execute(name,a,b,an,bn)
   assert result[:3]==(0,*expected),(name,an,bn,shiftlimb)
  counts['zero_limb_divisors']+=1

# Check output preservation on errors (zero divisor, insufficient capacity).
for name,fn in libs.items():
 a=make(123,2);b=make(0,2);q=make(0xabcd,2);r=make(0x1234,2);s=make(0,5)
 assert fn(a,2,b,2,q,2,r,2,s,5)==-3 and val(q,2)==0xabcd and val(r,2)==0x1234
 assert fn(a,2,b,2,q,1,r,2,s,5)==-4 and val(q,2)==0xabcd and val(r,2)==0x1234

# Warm CPU cache, paired reverse-order medians, work and output identity.
results={}
for label,an,bn,kind in [
 ('random_65536',1024,512,'random'),
 ('random_262144',4096,2048,'random'),
 ('zero_prefix_65536',1024,512,'zero'),
 ('zero_prefix_262144',4096,2048,'zero'),
 ('sparse_quotient_262144',4096,2048,'sparse')]:
 a=rng.getrandbits(64*an)|(1<<(64*an-1))
 b=rng.getrandbits(64*bn)|(1<<(64*bn-1))
 if kind=='zero':
  k=bn//2
  b=(rng.getrandbits(64*(bn-k))|1)<<(64*k)
 if kind=='sparse':
  a=b*3 +rng.randrange(0,b)
 expected=divmod(a,b)
 samples={k:[] for k in libs}
 for i in range(9):
  for name in (('r95','r96') if i%2 else ('r96','r95')):
   out=execute(name,a,b,an,bn)
   assert out[:3]==(0,*expected),(label,name)
   samples[name].append(out[3]/1e6)
 results[label]={name:round(statistics.median(v),5) for name,v in samples.items()}
print(json.dumps({'cases':sum(counts.values()),'by_family':counts,'median_ms':results},indent=2))
(ROOT/'build/r96/oracle.json').write_text(json.dumps({'cases':sum(counts.values()),'by_family':counts,'median_ms':results},indent=2)+'\n')
