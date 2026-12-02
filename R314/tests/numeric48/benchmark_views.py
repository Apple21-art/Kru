#!/usr/bin/env python3
"""Preallocated, paired benchmark for R45 vs frozen R48 vs NumPy.
A developer-only independent harness; never invoked by Kru native builds.
For deterministic reruns use --tiers 8 128 512 --trials 7.
"""
import argparse, ctypes as C, json, os, platform, random, statistics, time
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--tiers',nargs='+',type=int,default=[8,128,512]);p.add_argument('--trials',type=int,default=7);p.add_argument('--out',default='evidence/r48/benchmark_views.json');args=p.parse_args()
class V(C.Structure):
    _fields_=[('data',C.c_void_p),('capacity',C.c_size_t),('rows',C.c_size_t),('cols',C.c_size_t),('rs',C.c_size_t),('cs',C.c_size_t)]
def v(x):return V(x.ctypes.data,x.size,*x.shape,x.shape[-1],1)
libs={}
for name, file in [('R45',root/'build/libkru_numeric45.so'),('R48',root/'build/libkru_numeric48.so')]:
    assert file.is_file(),f'missing {file}; run numeric45-test and numeric48-test first'
    libs[name]=C.CDLL(str(file))
    for op in ('add','mul'):
        fn=getattr(libs[name],f'kru_f64_{op}_broadcast2_mt');fn.argtypes=[C.POINTER(V)]*3+[C.c_uint];fn.restype=C.c_int
results=[]
for mib in args.tiers:
    rows=1024
    cols=mib*1024*1024//8//rows
    assert cols>0 and cols%4==0
    a=((np.arange(rows*cols,dtype=np.float64)%257)/1024).reshape(rows,cols)
    out=np.empty_like(a)
    cases={
        'row':np.arange(cols,dtype=np.float64).reshape(1,cols)/1024,
        'column':np.arange(rows,dtype=np.float64).reshape(rows,1)/256,
        'scalar':np.array([[1.25]],dtype=np.float64)}
    for case,b in cases.items():
        vo,va,vb=v(out),v(a),v(b)
        for op in ('add','mul'):
            ref=np.add if op=='add' else np.multiply
            actions={
                'R45_1T':lambda lib=libs['R45'],op=op:getattr(lib,f'kru_f64_{op}_broadcast2_mt')(C.byref(vo),C.byref(va),C.byref(vb),1),
                'R48_1T':lambda lib=libs['R48'],op=op:getattr(lib,f'kru_f64_{op}_broadcast2_mt')(C.byref(vo),C.byref(va),C.byref(vb),1),
                'R48_auto':lambda lib=libs['R48'],op=op:getattr(lib,f'kru_f64_{op}_broadcast2_mt')(C.byref(vo),C.byref(va),C.byref(vb),0),
                'NumPy':lambda ref=ref:ref(a,b,out=out)}
            for action in actions.values():action()
            observations={name:[] for name in actions}
            for i in range(args.trials):
                names=list(actions)
                random.Random(4800+mib*17+i).shuffle(names)
                for name in names:
                    t=time.perf_counter_ns();status=actions[name]();dt=(time.perf_counter_ns()-t)/1e6
                    assert name=='NumPy' or status==0,(mib,case,op,name,status)
                    observations[name].append(dt)
            actions['R48_auto']()
            assert np.array_equal(out,ref(a,b)),('incorrect',mib,case,op)
            row={'output_mib':mib,'rows':rows,'cols':cols,'layout':case,'operation':op,
                 'medians_ms':{k:statistics.median(times) for k,times in observations.items()},
                 'samples_ms':observations}
            results.append(row)
            print(mib,case,op,{k:round(val,3) for k,val in row['medians_ms'].items()},flush=True)
path=root/args.out;path.parent.mkdir(parents=True,exist_ok=True)
meta={'benchmark':'preallocated in-memory 2D f64 broadcast, checked outputs','host':platform.platform(),
      'machine':platform.machine(),'numpy':np.__version__,'affinity_cpus':len(os.sched_getaffinity(0)),
      'cpu_max':Path('/sys/fs/cgroup/cpu.max').read_text().strip() if Path('/sys/fs/cgroup/cpu.max').exists() else None,
      'trials':args.trials,'note':'R45 fixed one thread; R48 auto uses runtime quota/affinity; NumPy ufuncs use default single-threaded elementwise execution'}
path.write_text(json.dumps({'metadata':meta,'results':results},indent=2))
print('Saved',path,flush=True)
