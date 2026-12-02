#!/usr/bin/env python3
"""DEVELOPMENT BENCH ONLY: loaded object code is original machine code.
All libraries receive same inputs; timings include ctypes call overhead.
"""
import ctypes as C,random,time,statistics,sys,platform,json,os
N=[int(x) for x in sys.argv[1:]] or [32,64,128,256,512,1024,2048,4096,8192,16384]
libs={k:C.CDLL(v) for k,v in [('R108','/tmp/kru108-lib.so'),('R109','/tmp/kru109-lib.so'),('GMP','libgmp.so.10')]}
U=C.c_uint64; P=C.POINTER(U)
for k in ('R108','R109'):
    fn=libs[k].__getattr__(f'kru{108 if k=="R108" else 109}_mullo')
    fn.argtypes=[P,P,P,C.c_size_t,P,C.c_size_t];fn.restype=C.c_int
    sn=libs[k].__getattr__(f'kru{108 if k=="R108" else 109}_mullo_scratch_limbs')
    sn.argtypes=[C.c_size_t];sn.restype=C.c_size_t
libs['GMP'].__gmpn_mullo_n.argtypes=[P,P,P,C.c_size_t]
rng=random.Random(109)
results=[]
for n in N:
    a=(U*n)(*[rng.getrandbits(64) for i in range(n)])
    b=(U*n)(*[rng.getrandbits(64) for i in range(n)])
    objects={}
    for k in ('R108','R109'):
        cap=libs[k].__getattr__(f'kru{108 if k=="R108" else 109}_mullo_scratch_limbs')(n)
        out=(U*n)();scratch=(U*max(1,cap))()
        fn=libs[k].__getattr__(f'kru{108 if k=="R108" else 109}_mullo')
        def make(fn=fn,a=a,b=b,out=out,n=n,scratch=scratch,cap=cap):
            def f():
                if fn(a,b,out,n,scratch,cap): raise RuntimeError('native call failed')
            return f
        objects[k]=(make(),out,cap)
    out=(U*n)()
    def g():libs['GMP'].__gmpn_mullo_n(out,a,b,n)
    objects['GMP']=(g,out,0)
    for k in objects:objects[k][0]()
    assert list(objects['R109'][1])==list(objects['R108'][1])==list(objects['GMP'][1])
    # 7 rounds, cyclic interleaving in a rotated order, batch enough for short runs.
    loops=100 if n<=64 else (30 if n<=512 else (10 if n<=2048 else (3 if n<=8192 else 2)))
    times={k:[] for k in objects}
    order=['R108','R109','GMP']
    for t in range(7):
        for k in order[t%3:]+order[:t%3]:
            st=time.perf_counter_ns()
            for _ in range(loops):objects[k][0]()
            times[k].append((time.perf_counter_ns()-st)/loops)
    med={k:round(statistics.median(v),1) for k,v in times.items()}
    res={'n':n,'ns':med,'scratch_limbs':{k:objects[k][2] for k in ['R108','R109']}}
    results.append(res)
    print(n,med,'native/GMP',round(med['R109']/med['GMP'],2),'native/R108',round(med['R109']/med['R108'],2),flush=True)
with open('tests/r109/paired-results.json','w') as f: json.dump({'host':platform.platform(),'machine':platform.machine(),'measurements':results,'method':'7 interleaved batches, medians; ctypes overhead included'},f,indent=2)
