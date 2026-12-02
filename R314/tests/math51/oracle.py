#!/usr/bin/env python3
"""R51 entire-width correctness/alias/scratch contract oracle; test-only Python."""
import ctypes as c,random,sys,time
L=c.c_uint64;P=c.POINTER(L);S=c.c_size_t
lib=c.CDLL(sys.argv[1]); f=lib.kru_mp51_mul;f.argtypes=[P,P,P,S,P,S];f.restype=c.c_int
s=lib.kru_mp51_scratch_limbs;s.argtypes=[S];s.restype=S
mask=(1<<64)-1
r=random.Random(0x51510)
def enc(n,x):return (L*n)(*((x>>(64*i))&mask for i in range(n)))
def dec(x):return sum(int(v)<<(64*i) for i,v in enumerate(x))
count=0
sizes=[0,1,2,3,4,8,16,31,32,33,34,35,47,48,49,63,64,65,66,95,96,97,127,128,129,255,256,257,511,512,513,1023,1024,1025,2047]
for n in sizes:
    cases= max(3,min(180,12000//max(n,1)))
    for k in range(cases):
        v=(1<<(64*n))-1 if n else 0
        x,y=((r.getrandbits(n*64),r.getrandbits(n*64)) if k%5 else (r.choice([0,1 if n else 0,v,max(0,v-1)]),r.choice([0,1 if n else 0,v,max(0,v-1)])))
        a=enc(n,x);b=enc(n,y); out=(L*max(1,2*n))(*([0xDEADBEEFDEADBEEF]*max(1,2*n)))
        required=int(s(n));scratch=(L*max(1,required))()
        rc=f(a,b,out,n,scratch,required)
        assert rc==0,(n,k,rc)
        assert dec(out[:2*n])==x*y,(n,k,'wrong multiplication')
        count+=1
    print('PASS',n,'limbs',cases,'cases',flush=True)
# Scratch error cannot mutate destination / scratch
n=128; a=enc(n,1234);b=enc(n,9876);out=(L*(2*n))(*([33]*(2*n)));needed=s(n);temp=(L*needed)(*([77]*needed))
assert f(a,b,out,n,temp,needed-1)==-4
assert all(v==33 for v in out) and all(v==77 for v in temp)
assert f(a,b,out,n,None,needed)==-1
assert f(out,b,out,n,temp,needed)==-2
assert f(a,b,out,n,out,needed)==-2
assert all(v==33 for v in out)
assert f(None,None,None,0,None,0)==0
assert f(None,b,out,1,None,0)==-1
assert f(a,b,out,n,None,0)==-4
# Check canaries at boundaries
for n in (31,32,33,65,127,257):
  a=enc(n,(1<<(64*n))-1);b=enc(n,(1<<(64*n))-1);required=s(n);tmp=(L*max(1,required))();o=(L*(2*n+2))(*([0xDEADDEAD]* (2*n+2)))
  assert f(a,b,c.cast(c.byref(o,8),P),n,tmp,required)==0
  assert o[0]==0xDEADDEAD and o[2*n+1]==0xDEADDEAD
  assert dec(o[1:1+2*n])==((1<<(64*n))-1)**2
print('R51 PASS',count,'full-width exact products; preflight and canaries verified')
