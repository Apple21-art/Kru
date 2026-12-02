#!/usr/bin/env python3
"""R95 native ABI differential oracle: same baseline compiler flags, large and small inputs.
This is a development-time reference test, never part of Kru production compilation.
"""
import ctypes as C
import hashlib
import json
from pathlib import Path
import random
import statistics as S
import sys
import time

ROOT=Path(__file__).resolve().parents[2]
BASE=ROOT/'build/r95/r94-baseline.so'
NEW=ROOT/'build/r95/bigint53.so'
U=C.c_uint64
P=C.POINTER(U)
Z=C.c_size_t
I=C.c_int
MASK=(1<<64)-1
L={}
for tag, p in [('r94',BASE),('r95',NEW)]:
 d=C.CDLL(str(p))
 d.kru_big53_udivrem.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z]
 d.kru_big53_udivrem.restype=I
 d.kru_big53_parse.argtypes=[C.c_char_p,Z,P,Z,C.POINTER(I),P,Z]
 d.kru_big53_parse.restype=I
 L[tag]=d

def arr(x,n):
 return (U*max(n,1))(*(x>>(i*64)&MASK for i in range(n)))

def number(p,n):
 return sum(int(p[i]) << (64*i) for i in range(n))

def divide(tag,a,b,an,bn):
 aa=arr(a,an);bb=arr(b,bn)
 q=arr(0xdeb,an);r=arr(0xabcd,bn);s=arr(0,an+bn+1)
 t=time.perf_counter_ns()
 status=L[tag].kru_big53_udivrem(aa,an,bb,bn,q,an,r,bn,s,an+bn+1)
 elapsed=time.perf_counter_ns()-t
 return (status,number(q,an),number(r,bn)),elapsed

def parse(tag,decimal,cap):
 data=decimal.encode('ascii');out=arr(0xdeadbeef,cap);scratch=arr(0,cap);sign=I(999)
 t=time.perf_counter_ns()
 status=L[tag].kru_big53_parse(data,len(data),out,cap,C.byref(sign),scratch,cap)
 elapsed=time.perf_counter_ns()-t
 return (status,number(out,cap),sign.value),elapsed

rng=random.Random(0xB195)
cases=0
for i in range(390):
 an=rng.randrange(1,130)
 bn=rng.randrange(1,an+1)
 a=rng.getrandbits(64*an)
 k=rng.randrange(64*bn)
 b=(1<<k) if i%2==0 else (rng.getrandbits(64*bn) or 1)
 # Test high-zero limbs and all bit offsets, including shift 0 and 63.
 ref=divmod(a,b)
 for tag in L:
  result,_=divide(tag,a,b,an,bn)
  assert result==(0,*ref),('division',tag,i,an,bn,k)
 cases+=1
for dec in ['0','-0','+0','1','-1','18446744073709551615','18446744073709551616','9'*100,'2_345_678','10'*550,'0'*1000]:
 cap=max(1, (len(dec)*4+63)//64)
 results=[]
 for tag in L:
  res,_=parse(tag,dec,cap)
  assert res[0]==0,(tag,dec,res[0]);results.append(res)
 assert results[0]==results[1]
 cases+=1
for size in [1,2,19,20,38,57,255,1023,8192,20000]:
 raw=''.join(str(rng.randrange(10)) for _ in range(size)).lstrip('0') or '0'
 dec=('+' if size%2==0 else '-')+raw
 cap=(len(dec)*4+63)//64+1
 res=[]
 for tag in L:
  value,_=parse(tag,dec,cap)
  assert value[0]==0,(tag,size,value[0]);res.append(value)
 assert res[0]==res[1],('parse mismatch',size)
 cases+=1
for bad in ['', '-', '7_','_7','7__8','3 4','3.1']:
 for tag in L:
  value,_=parse(tag,bad,4)
  assert value[0]!=0 and value[1]==0xdeadbeef and value[2]==999,(tag,bad,value)
 cases+=1

out={'correctness_cases':cases,'division':{},'decimal_parse':{},'baseline_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'new_sha256':hashlib.sha256(NEW.read_bytes()).hexdigest()}
# Paired and reversed order: exclude construction of operands and Python oracle from timing.
for an,bn in [(1024,512),(4096,2048),(8192,4096)]:
 a=rng.getrandbits(64*an) | (1 << (64*an-1))
 b=1 << (64*bn-3)
 assert b.bit_length() <= bn*64
 expected=divmod(a,b)
 samples={k:[] for k in L}
 for t in range(9):
  for tag in (('r94','r95') if t%2 else ('r95','r94')):
   result,nano=divide(tag,a,b,an,bn)
   assert result==(0,*expected)
   samples[tag].append(nano/1e6)
 out['division'][f'{an*64}/{bn*64}-bit-power2']={k:round(S.median(v),5) for k,v in samples.items()}
# Arbitrary random divisors retain the general normalized Knuth path.
# Record whether the power-of-two preflight itself introduces a regression.
for an,bn in [(1024,512),(4096,2048),(8192,4096)]:
 a=rng.getrandbits(64*an) | (1 << (64*an-1))
 b=rng.getrandbits(64*bn) | (1 << (64*bn-1))
 expected=divmod(a,b)
 samples={k:[] for k in L}
 for t in range(7):
  for tag in (('r94','r95') if t%2 else ('r95','r94')):
   result,nano=divide(tag,a,b,an,bn)
   assert result==(0,*expected)
   samples[tag].append(nano/1e6)
 out['division'][f'{an*64}/{bn*64}-bit-random']={k:round(S.median(v),5) for k,v in samples.items()}
for digits in [1024,8192,20000]:
 dec='9'*digits
 cap=(digits*4+63)//64+1
 samples={k:[] for k in L}
 first=None
 for t in range(9):
  for tag in (('r94','r95') if t%2 else ('r95','r94')):
   result,nano=parse(tag,dec,cap)
   assert result[0]==0
   if first is None:first=result
   assert result==first
   samples[tag].append(nano/1e6)
 out['decimal_parse'][f'{digits}-digits']={k:round(S.median(v),5) for k,v in samples.items()}
folder=ROOT/'docs/verification/r95'
folder.mkdir(parents=True,exist_ok=True)
(folder/'bigint.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
