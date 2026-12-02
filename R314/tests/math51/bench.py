#!/usr/bin/env python3
"""Paired R50 vs R51 vs GMP limb multiplication, preallocated arrays, full output validated."""
import ctypes as c,random,statistics,time,sys,json,os
L=c.c_uint64; P=c.POINTER(L); S=c.c_size_t
old=c.CDLL(sys.argv[1]); new=c.CDLL(sys.argv[2]);gmp=c.CDLL('libgmp.so.10')
old.kru_mp50_mul.argtypes=[P,P,P,S];old.kru_mp50_mul.restype=c.c_int
new.kru_mp51_mul.argtypes=[P,P,P,S,P,S];new.kru_mp51_mul.restype=c.c_int
new.kru_mp51_scratch_limbs.argtypes=[S];new.kru_mp51_scratch_limbs.restype=S
gmp.__gmpn_mul_n.argtypes=[P,P,P,S];gmp.__gmpn_mul_n.restype=None
rng=random.Random(51)
rows=[]
for n in [4,16,32,33,64,128,256,512,1024,2048,4096]:
 a=(L*n)(*(rng.getrandbits(64) for _ in range(n)))
 b=(L*n)(*(rng.getrandbits(64) for _ in range(n)))
 o1=(L*(n*2))();o2=(L*(n*2))();o3=(L*(n*2))()
 sn=int(new.kru_mp51_scratch_limbs(n)); scratch=(L*max(sn,1))()
 fs=[('r50',lambda:old.kru_mp50_mul(a,b,o1,n)),('r51',lambda:new.kru_mp51_mul(a,b,o2,n,scratch,sn)),('gmp',lambda:gmp.__gmpn_mul_n(o3,a,b,n))]
 for _,fn in fs:fn()
 assert bytes(o1)==bytes(o2)==bytes(o3),(n,'mismatch')
 samples={z:[] for z,_ in fs}
 loops=100 if n<=64 else 30 if n<=512 else 8 if n<=2048 else 4
 for k in range(11):
  order=fs[:];rng.shuffle(order)
  for z,fn in order:
   t=time.perf_counter_ns()
   for _ in range(loops):fn()
   elapsed=(time.perf_counter_ns()-t)/loops
   samples[z].append(elapsed)
 md={k:round(statistics.median(v)) for k,v in samples.items()}
 row={'limbs':n,'bits':64*n,'median_ns':md,'r50_over_r51':round(md['r50']/md['r51'],2),'r51_over_gmp':round(md['r51']/md['gmp'],2)}
 rows.append(row)
 print(row,flush=True)
 if n>=4096: assert bytes(o1)==bytes(o2)==bytes(o3)
if len(sys.argv)>3:
 with open(sys.argv[3],'w') as f:json.dump(rows,f,indent=2)
