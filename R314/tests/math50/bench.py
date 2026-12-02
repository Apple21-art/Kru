#!/usr/bin/env python3
"""Development benchmark, NOT a Kru runtime dependency.
Compares same-size limb operations to system GMP if installed; paired calls
and repeated inner loops to amortize Python FFI startup for small inputs.
"""
import ctypes as C, random, time, json, statistics, os, sys
L=C.CDLL(sys.argv[1]);G=C.CDLL('libgmp.so.10')
u=C.c_uint64; P=C.POINTER(u)
for name in ('add','sub','mul'):
    f=getattr(L,'kru_mp50_'+name);f.argtypes=[P,P,P,C.c_size_t];f.restype=C.c_int
for name in ('add_n','sub_n','mul_n'):
    f=getattr(G,'__gmpn_'+name);f.argtypes=[P,P,P,C.c_size_t]
    f.restype=u if name!='mul_n' else None
rng=random.Random(0x5050)
rows=[]
for n in [4,16,64,256,1024]:
    a=(u*n)(*(rng.getrandbits(64) for i in range(n)))
    b=(u*n)(*(rng.getrandbits(64) for i in range(n)))
    dst=(u*(2*n))(); ref=(u*(2*n))()
    reps=5000 if n<=16 else (1000 if n<=64 else (100 if n<=256 else 10))
    funcs={'add':(L.kru_mp50_add,G.__gmpn_add_n), 'sub':(L.kru_mp50_sub,G.__gmpn_sub_n), 'mul':(L.kru_mp50_mul,G.__gmpn_mul_n)}
    for op,(kf,gf) in funcs.items():
        kf(a,b,dst,n);gf(ref,a,b,n) # GMP output-first
        sz=2*n if op=='mul' else n
        assert list(dst[:sz])==list(ref[:sz]),(op,n,'GMP mismatch')
        timings=[[],[]]
        for trial in range(9):
            for choice in ((trial % 2), (1-trial%2)):
                start=time.perf_counter_ns()
                if choice == 0:
                    for _ in range(reps): kf(a,b,dst,n)
                else:
                    for _ in range(reps): gf(ref,a,b,n)
                timings[choice].append((time.perf_counter_ns()-start)/reps)
        m=[round(statistics.median(t),2) for t in timings]
        rows.append(dict(limbs=n,bits=n*64,operation=op,kru_ns=m[0],gmp_ns=m[1],ratio=round(m[0]/m[1],2),reps=reps))
        print(n,op,'Kru',m[0],'ns GMP',m[1],'ns ratio',round(m[0]/m[1],2),flush=True)
with open(sys.argv[2],'w') as f:json.dump({'method':'interleaved 9 pairs, median ns per ctypes call incl FFI cost, system GMP comparison','data':rows},f,indent=2)
