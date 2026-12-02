#!/usr/bin/env python3
"""DEVELOPMENT TEST ONLY. stdlib/Python is never used to implement Kru runtime.
Compares the actual x86-64 machine-code module to GMP and Python integers.
"""
import ctypes as C,random,sys,time,statistics
p=sys.argv[1] if len(sys.argv)>1 else '/tmp/kru109-lib.so'
lib=C.CDLL(p)
gmp=C.CDLL('libgmp.so.10')
u64=C.c_uint64
limbs=C.POINTER(u64)
lib.kru109_mullo_scratch_limbs.argtypes=[C.c_size_t]
lib.kru109_mullo_scratch_limbs.restype=C.c_size_t
lib.kru109_mullo.argtypes=[limbs,limbs,limbs,C.c_size_t,limbs,C.c_size_t]
lib.kru109_mullo.restype=C.c_int
gmp.__gmpn_mullo_n.argtypes=[limbs,limbs,limbs,C.c_size_t]
gmp.__gmpn_mullo_n.restype=None
rng=random.Random(0x109)
counts=[0]*3
widths=[0,1,2,3,4,7,8,15,16,17,31,32,33,34,47,64,65,96,127,128,129,255,256,257,511,512,513,1023,1024,1025,2047,2048,4095,4096,8191,8192,8193,16384]
if len(sys.argv)>2 and sys.argv[2]=='--quick':widths=[0,1,2,3,4,7,8,31,32,33,34,47,64,65,127,128,129,255,256,257,511,512,513,1024,2048]
for n in widths:
    for variant in range(5 if n<=1024 else 2):
        nn=max(n,1)
        aa=[rng.getrandbits(64) for _ in range(nn)]
        bb=[rng.getrandbits(64) for _ in range(nn)]
        if variant==0:aa=[0]*nn
        if variant==1:aa=[2**64-1]*nn;bb=[2**64-1]*nn
        if variant==2:aa=[0 if i%3 else x for i,x in enumerate(aa)]
        if variant==3:bb=aa
        a=(u64*nn)(*aa);b=(u64*nn)(*bb)
        need=lib.kru109_mullo_scratch_limbs(n)
        if n>32:assert need>0,(n,need)
        out=(u64*(nn+1))();out[nn]=0xfeedface12345678
        scratch=(u64*(need+1))();scratch[need]=0x1234abcdfacefeed
        rc=lib.kru109_mullo(a,b,out,n,scratch,need)
        if rc:raise RuntimeError(f'RETURN n={n} variant={variant} rc={rc} need={need}')
        if n:
            expected=(u64*(2*n))()
            gmp.__gmpn_mullo_n(expected,a,b,n)
            if list(out[:n])!=list(expected[:n]):
                i=next(i for i in range(n) if out[i]!=expected[i])
                raise AssertionError(f'GMP MISMATCH n={n} v={variant} i={i} got={out[i]:016x} want={expected[i]:016x}')
        assert out[nn]==0xfeedface12345678 and scratch[need]==0x1234abcdfacefeed,('CANARY',n,variant)
        counts[0]+=1
        if n:
            out[0]=0xcafebabecafebabe
            assert lib.kru109_mullo(a,b,a,n,scratch,need)==-2,('ALIAS',n)
            assert a[0]==aa[0],('ALIAS MUTATED',n)
            counts[1]+=1
            if need:
                assert lib.kru109_mullo(a,b,out,n,scratch,need-1)==-4,('CAP',n)
                assert out[0]==0xcafebabecafebabe,('CAP MUTATED',n)
                counts[2]+=1
    print('ok',n,'need',lib.kru109_mullo_scratch_limbs(n),flush=True)
# Extra fuzz campaign: exact GMP and bounds on irregular smaller widths.
for trial in range(500):
    n=rng.randrange(1,640)
    a=(u64*n)(*[rng.getrandbits(64) for _ in range(n)])
    b=(u64*n)(*[rng.getrandbits(64) for _ in range(n)])
    need=lib.kru109_mullo_scratch_limbs(n)
    out=(u64*(n+1))();out[n]=0xabcddcba01234567
    space=(u64*(need+1))();space[need]=0x01234567abcddcba
    rc=lib.kru109_mullo(a,b,out,n,space,need)
    want=(u64*(2*n))()
    gmp.__gmpn_mullo_n(want,a,b,n)
    assert rc==0 and list(out[:n])==list(want[:n]) and out[n]==0xabcddcba01234567 and space[need]==0x01234567abcddcba,('FUZZ',trial,n)
# Invalid argument must be detected before dereferencing any memory.
a=(u64*64)();b=(u64*64)();out=(u64*64)();out[0]=0x123456789abcdef0
assert lib.kru109_mullo(None,b,out,1,None,0)==-1
assert out[0]==0x123456789abcdef0
assert lib.kru109_mullo(a,b,out,0,None,0)==0
assert lib.kru109_mullo(a,b,out,0xffffffffffffffff,None,0)==-1
assert lib.kru109_mullo(C.cast(C.c_void_p((1<<64)-8),limbs),b,out,2,None,0)==-1
n=33;need=lib.kru109_mullo_scratch_limbs(n)
assert lib.kru109_mullo(a,b,out,n,a,need)==-2
assert out[0]==0x123456789abcdef0
print('PASS',counts,'+ 500 random GMP oracles, overflow/null/alias checks; machine-code runtime')
