#!/usr/bin/env python3
"""Independent exact-integer oracle for freestanding SysV limb machine code.
Uses Python integers ONLY as development-time reference, never Kru build.
"""
import ctypes as C
import random
import sys

u64=C.c_uint64
P=C.POINTER(u64)
lib=C.CDLL(sys.argv[1])
lib.kru_mp50_add.argtypes=[P,P,P,C.c_size_t]
lib.kru_mp50_sub.argtypes=[P,P,P,C.c_size_t]
lib.kru_mp50_mul.argtypes=[P,P,P,C.c_size_t]
lib.kru_mp50_div_word.argtypes=[P,P,C.c_size_t,u64,P]
for f in (lib.kru_mp50_add,lib.kru_mp50_sub,lib.kru_mp50_mul,lib.kru_mp50_div_word):
    f.restype=C.c_int

def limbs(x,n):
    return (u64*n)(*((x>>(64*i))&((1<<64)-1) for i in range(n)))
def val(a):
    return sum(int(x)<<(64*i) for i,x in enumerate(a))

rng=random.Random(0xBADC0DE)
count=0
for n,tries in [(0,1),(1,2500),(2,1200),(4,1200),(8,600),(16,300),(64,100),(256,20),(1024,4)]:
    for k in range(tries):
        bits=64*n
        mask=(1<<bits)-1 if bits else 0
        candidates=[0,1,mask,mask-1 if n else 0,1<<(bits-1) if n else 0]
        x=rng.getrandbits(bits) if rng.randrange(4) else rng.choice(candidates)
        y=rng.getrandbits(bits) if rng.randrange(4) else rng.choice(candidates)
        a=limbs(x,n);b=limbs(y,n)
        dest=(u64*max(n,1))(*([0xDEADBEEF]*max(n,1)))
        r=lib.kru_mp50_add(a,b,dest,n)
        assert r==(x+y>>bits) and val(dest[:n])==((x+y)&mask),('add',n,k)
        r=lib.kru_mp50_sub(a,b,dest,n)
        assert r==int(x<y) and val(dest[:n])==((x-y)&mask),('sub',n,k)
        product=(u64*max(n*2,1))()
        assert lib.kru_mp50_mul(a,b,product,n)==0 and val(product[:n*2])==x*y,('mul',n,k)
        d=rng.choice([1,2,10,(1<<64)-1,rng.randrange(1,1<<64)])
        q=(u64*max(n,1))()
        rem=u64(999)
        assert lib.kru_mp50_div_word(a,q,n,d,C.byref(rem))==0
        assert val(q[:n])==x//d and (rem.value==x%d if n else rem.value==999),('div',n,k)
        count+=4
    print(f'{n} limbs passed, {tries} trials',flush=True)
# Negative/fault injection: outputs unchanged; no writing into bad pointers.
n=4
a=limbs(123456789,n);b=limbs(1234567,n)
out=(u64*n)(*([0xCAFE]*n))
assert lib.kru_mp50_add(a,b,out,n)==0
assert lib.kru_mp50_add(out,b,out,n)==-2
assert lib.kru_mp50_sub(a,out,out,n)==-2
assert lib.kru_mp50_mul(out,b,out,n)==-2
assert lib.kru_mp50_add(None,b,out,n)==-1
assert lib.kru_mp50_add(a,b,out,1<<63)==-1
assert lib.kru_mp50_mul(a,b,out,1<<63)==-1
r=u64(17)
assert lib.kru_mp50_div_word(a,out,n,0,C.byref(r))==-3
assert r.value==17
assert lib.kru_mp50_div_word(a,out,n,1,C.cast(out,P))==-2
assert r.value==17
assert lib.kru_mp50_div_word(out,out,n,3,C.byref(r))==-2
assert lib.kru_mp50_add(None,None,None,0)==0
assert lib.kru_mp50_sub(None,None,None,0)==0
assert lib.kru_mp50_mul(None,None,None,0)==0
print('PASS',count,'oracle operations + pointer/overlap/divzero preflight checks')
