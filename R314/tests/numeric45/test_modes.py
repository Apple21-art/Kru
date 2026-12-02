#!/usr/bin/env python3
"""Native SIMD fallback/multicore/quota/oracle and lifetime smoke tests.
NumPy is a development-only independent reference, not a runtime dependency.
"""
import ctypes as C, math, os, random
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
L=C.CDLL(str(ROOT/'build/libkru_numeric45.so'))
class V(C.Structure):
    _fields_=[('data',C.c_void_p),('capacity',C.c_size_t),('rows',C.c_size_t),('cols',C.c_size_t),('rs',C.c_size_t),('cs',C.c_size_t)]
add=L.kru_f64_add_broadcast2_mt;mul=L.kru_f64_mul_broadcast2_mt
for f in (add,mul):f.argtypes=[C.POINTER(V),C.POINTER(V),C.POINTER(V),C.c_uint];f.restype=C.c_int
force=L.kru_numeric42_force;force.argtypes=[C.c_int];force.restype=C.c_int
quota=L.kru_numeric45_quota_cpus;quota.restype=C.c_uint
# v2 quota count is rounded up; if unavailable the library reports 0.
quota_path=Path('/sys/fs/cgroup/cpu.max')
if quota_path.exists():
    record=quota_path.read_text().strip().split()
    if record[0]!='max':
        correct=math.ceil(int(record[0])/int(record[1]))
        assert quota()==min(correct,32),(quota(),record)
    else:assert quota()==0
print('R45 CPU quota',quota(),'affinity',len(os.sched_getaffinity(0)))

def desc(array,rows,cols,rs,cs):
    return V(array.ctypes.data,array.size,rows,cols,rs,cs)
checks=0
rng=random.Random(451909)
try:
    for mode in (0,1,2):
        if force(mode)!=0:
            print('Skipped unsupported SIMD',mode)
            continue
        for _ in range(48):
            rows=rng.randint(1,35);cols=rng.randint(1,73)
            ar=rng.choice((1,rows));ac=rng.choice((1,cols))
            br=rng.choice((1,rows));bc=rng.choice((1,cols))
            # positive stride 0/1/2/3 + both singleton broadcasts
            acstep=rng.randint(0,3) if ac==1 else rng.randint(1,3)
            bcstep=rng.randint(0,3) if bc==1 else rng.randint(1,3)
            arstep=max(ac*acstep,rng.randint(ac*acstep,ac*acstep+3))
            brstep=max(bc*bcstep,rng.randint(bc*bcstep,bc*bcstep+3))
            a=np.arange((ar-1)*arstep+(ac-1)*acstep+1,dtype='f8')/13+.75
            b=np.arange((br-1)*brstep+(bc-1)*bcstep+1,dtype='f8')/17+.33
            da=desc(a,ar,ac,arstep,acstep);db=desc(b,br,bc,brstep,bcstep)
            av=np.asarray([[a[r*arstep+c*acstep] for c in range(ac)] for r in range(ar)])
            bv=np.asarray([[b[r*brstep+c*bcstep] for c in range(bc)] for r in range(br)])
            for fn,expected in ((add,av+bv),(mul,av*bv)):
                out=np.empty((rows,cols),dtype='f8');do=desc(out,rows,cols,cols,1)
                assert fn(C.byref(do),C.byref(da),C.byref(db),0)==0
                assert np.array_equal(out,np.broadcast_to(expected,(rows,cols))),(mode,rows,cols,'oracle')
                checks+=1
        print('R45 SIMD path',mode,'passed')
finally:
    assert force(-1)==0
assert checks>=288
print('R45_MODE_PASS',checks)
