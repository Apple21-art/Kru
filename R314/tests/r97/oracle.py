#!/usr/bin/env python3
"""Independent arbitrary-precision oracle for R97 compact quotient, old ABI,
borrow chains, and explicit scratch. Development only; not runtime dependency.
"""
import ctypes as C, json, random, sys
from pathlib import Path
lib=C.CDLL(sys.argv[1])
U=C.c_uint64; Z=C.c_size_t; P=C.POINTER(U); MASK=(1<<64)-1
fn=lib.kru_big53_udivrem_compact
fn.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];fn.restype=C.c_int
old=lib.kru_big53_udivrem
old.argtypes=fn.argtypes;old.restype=C.c_int
scratch=lib.kru_big53_fast_div_scratch_limbs
scratch.argtypes=[Z,Z];scratch.restype=Z
rng=random.Random(0x9753b119)
def arr(x,n):return (U*max(n,1))(*(x>>(64*i)&MASK for i in range(n)))
def val(a,n):return sum(int(a[i])<<(64*i) for i in range(n))
count=0
for index in range(2400):
 n=rng.choice([1,2,3,4,7,8,9,15,16,17,31,32,33,64,65,128,256,512])
 m=rng.choice([1,max(1,n//2),n,n+1])
 a=rng.getrandbits(64*n)
 b=rng.getrandbits(64*m) or 1
 family=index%8
 if family in (0,1,2,3):
  m=n
  b=rng.getrandbits(64*m-1)|(1<<(64*m-1))
  if family==1:a=b +rng.randrange(0,100)
  if family==2:a=b-1
  if family==3:a=b
 if family==4:
  b=1<<(64*(m-1)+rng.randrange(64))
 if family==5 and m>1:
  b=(rng.getrandbits(64*(m//2))|1)<<(64*(m-m//2))
 if family==6:
  a=rng.choice([0,1,(1<<(64*n))-1])
 qneed=max(1,max(0,(a.bit_length()+63)//64 - (b.bit_length()+63)//64)+1)
 # Use declared limb lengths in the ABI, with zero-leading limbs possible.
 na=max(n,(a.bit_length()+63)//64)
 nb=max(m,(b.bit_length()+63)//64)
 qn=max(1, (a.bit_length()+63)//64-(b.bit_length()+63)//64+1)
 if a<b:qn=1
 aa=arr(a,na);bb=arr(b,nb)
 q=arr(0,qn);r=arr(0,nb)
 sc=max(na+nb+1,scratch(na,nb))
 work=arr(0,sc)
 rc=fn(aa,na,bb,nb,q,qn,r,nb,work,sc)
 exp=divmod(a,b)
 if (rc,val(q,qn),val(r,nb))!=(0,*exp):
  raise AssertionError((index,family,n,m,na,nb,qn,rc,val(q,qn)==exp[0],val(r,nb)==exp[1]))
 count+=1
 if index%5==0 and (a.bit_length()+63)//64 == (b.bit_length()+63)//64 and b & (1 << (64*((b.bit_length()+63)//64)-1)):
  q0=arr(0,1);r0=arr(0,nb)
  rc0=fn(aa,na,bb,nb,q0,1,r0,nb,None,0)
  assert (rc0,val(q0,1),val(r0,nb))==(0,*exp)
  count+=1
 # Legacy remains valid, including full zeroing of excess quotient capacity.
 if index%7==0:
  q2=arr(0,na);r2=arr(0,nb)
  rc=old(aa,na,bb,nb,q2,na,r2,nb,work,sc)
  assert (rc,val(q2,na),val(r2,nb))==(0,*exp)
  count+=1
# Explicit borrow-chain / all-equal tests with huge operands.
for n in [1,2,16,128,1024,4096,8192]:
 for k in range(12):
  b=(1<<(64*n-1)) | rng.getrandbits(64*n-1)
  if k==0:a=b
  elif k==1:a=b-1
  elif k==2:a=b+1
  elif k==3:a=(1<<(64*n))-1
  elif k==4:a=(1<<(64*n-1))
  else:a=rng.getrandbits(64*n-1)|(1<<(64*n-1))
  aa=arr(a,n);bb=arr(b,n);q=arr(0,1);r=arr(0,n);s=arr(0,2*n+1)
  rc=fn(aa,n,bb,n,q,1,r,n,s,2*n+1)
  assert (rc,val(q,1),val(r,n))==(0,*divmod(a,b)),(n,k,rc)
  count+=1
# Error transaction and undersized quotient buffer.
a=arr((1<<255)+123,4);b=arr((1<<127)+3,2)
q=arr(0xfeed,1);r=arr(0xabcd,2);s=arr(0,7)
assert fn(a,4,b,2,q,1,r,2,s,7)==-4
assert q[0]==0xfeed and r[0]==0xabcd
count+=1
b0=arr(0,2)
assert fn(a,4,b0,2,q,1,r,2,s,7)==-3
assert q[0]==0xfeed and r[0]==0xabcd
count+=1
print(json.dumps({'status':'PASS','full_width_cases':count,'independent_reference':'Python exact integers','compact_quotient':True}))
