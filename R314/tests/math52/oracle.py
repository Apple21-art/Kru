#!/usr/bin/env python3
"""Independent exact-integer, alias and resource-boundary tests for R52 native API."""
import ctypes as C, random, sys, os
lib=C.CDLL(sys.argv[1]); U=C.c_uint64
lib.kru_mp52_scratch_limbs.argtypes=[C.c_size_t];lib.kru_mp52_scratch_limbs.restype=C.c_size_t
lib.kru_mp52_mul.argtypes=[C.POINTER(U),C.POINTER(U),C.POINTER(U),C.c_size_t,C.POINTER(U),C.c_size_t]
lib.kru_mp52_mul.restype=C.c_int
rng=random.Random(0x525252)
cases=0
for n in [0,1,2,3,4,7,15,16,17,31,32,33,63,64,65,99,127,255,511,512,666,777,999,1000,1021,1022,1023,1024,1025,1026,1027,1028,1100,1535,1536,1537,1999,2047,2048,2049,4095,4096,4097,8191,8192,8193]:
    num = 20 if n<300 else 6 if n<1100 else 3
    if n>=4096:num=1
    for r in range(num):
        if r==0:a=(1<<(64*n))-1 if n else 0;b=a
        elif r==1:a=(1<<(64*n-1)) if n else 0;b=3
        elif r==2:a=1 if n else 0;b=(1<<(64*n))-1 if n else 0
        else:a=rng.getrandbits(64*n);b=rng.getrandbits(64*n)
        aa=(U*max(n,1))();bb=(U*max(n,1))()
        for i in range(n):aa[i]=(a>>(64*i))&((1<<64)-1);bb[i]=(b>>(64*i))&((1<<64)-1)
        out=(U*(2*max(n,1)+2))();out[2*n]=0x123456789abcdef0
        need=lib.kru_mp52_scratch_limbs(n)
        ws=(U*max(need,1))()
        rc=lib.kru_mp52_mul(aa,bb,out,n,ws,need)
        assert rc==0,(n,r,'rc',rc)
        want=a*b
        for i in range(2*n):
            got=int(out[i]); expect=(want>>(64*i))&((1<<64)-1)
            assert got==expect,(n,r,i,got,expect)
        assert out[2*n]==0x123456789abcdef0
        cases+=1
        if need:
            out[0]=0xaabbaabb
            assert lib.kru_mp52_mul(aa,bb,out,n,ws,need-1)==-4 and out[0]==0xaabbaabb
            assert lib.kru_mp52_mul(aa,bb,out,n,aa,need)==-2 and out[0]==0xaabbaabb
            assert lib.kru_mp52_mul(aa,bb,aa,n,ws,need)==-2
            cases+=3
        elif n:
            assert lib.kru_mp52_mul(aa,bb,aa,n,ws,need)==-2
            cases+=1
print('R52 exact full-width oracle PASS:',cases,'cases')
