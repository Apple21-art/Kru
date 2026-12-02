#!/usr/bin/env python3
"""Offline performance reference. Same pointers, no allocation in timed calls."""
import ctypes as C
import json, os, subprocess, tempfile, statistics, time, random, pathlib
import numpy as np
R=pathlib.Path(__file__).resolve().parents[2]
lib=C.CDLL(str(R/'build/libkru_numeric41.so'))
P=C.c_void_p; U=C.c_size_t
for op in ['add','mul']:
    getattr(lib,'kru_f64_'+op).argtypes=[P,P,P,U]
lib.kru_f64_axpy.argtypes=[P,P,P,U,C.c_double]
lib.kru_f64_sum.argtypes=[P,U];lib.kru_f64_sum.restype=C.c_double
lib.kru_f64_dot.argtypes=[P,P,U];lib.kru_f64_dot.restype=C.c_double
src='''#include <stdint.h>
#include <stddef.h>
void ref_add(double*r,const double*a,const double*b,size_t n){for(size_t i=0;i<n;i++)r[i]=a[i]+b[i];}
void ref_mul(double*r,const double*a,const double*b,size_t n){for(size_t i=0;i<n;i++)r[i]=a[i]*b[i];}
void ref_axpy(double*r,const double*a,const double*b,size_t n,double scale){for(size_t i=0;i<n;i++)r[i]=scale*a[i]+b[i];}
double ref_sum(const double*a,size_t n){double x=0;for(size_t i=0;i<n;i++)x+=a[i];return x;}
double ref_dot(const double*a,const double*b,size_t n){double x=0;for(size_t i=0;i<n;i++)x+=a[i]*b[i];return x;}
'''
with tempfile.TemporaryDirectory() as td:
    pathlib.Path(td,'ref.c').write_text(src)
    subprocess.run(['gcc','-O3','-fPIC','-shared','-march=x86-64','-ffp-contract=off','-o',td+'/ref.so',td+'/ref.c'],check=True)
    ref=C.CDLL(td+'/ref.so')
    for op in ['add','mul']:
        getattr(ref,'ref_'+op).argtypes=[P,P,P,U]
    ref.ref_axpy.argtypes=[P,P,P,U,C.c_double]
    ref.ref_sum.argtypes=[P,U];ref.ref_sum.restype=C.c_double
    ref.ref_dot.argtypes=[P,P,U];ref.ref_dot.restype=C.c_double
    rng=np.random.default_rng(41)
    # ~192 MiB of actual numerical storage at maximum size
    n=int(os.environ.get('N','8388608'))
    a=rng.random(n,dtype=np.float64); b=rng.random(n,dtype=np.float64);out=np.empty_like(a)
    pa=P(a.ctypes.data);pb=P(b.ctypes.data);po=P(out.ctypes.data)
    tasks={
      'add':{
          'kru_sse2':lambda:lib.kru_f64_add(po,pa,pb,n),
          'gcc_o3':lambda:ref.ref_add(po,pa,pb,n),
          'numpy':lambda:np.add(a,b,out=out)},
      'mul':{
          'kru_sse2':lambda:lib.kru_f64_mul(po,pa,pb,n),
          'gcc_o3':lambda:ref.ref_mul(po,pa,pb,n),
          'numpy':lambda:np.multiply(a,b,out=out)},
      'axpy':{
          'kru_sse2':lambda:lib.kru_f64_axpy(po,pa,pb,n,1.25),
          'gcc_o3':lambda:ref.ref_axpy(po,pa,pb,n,1.25),
          'numpy_two_pass':lambda:(np.multiply(a,1.25,out=out),np.add(out,b,out=out))},
      'sum':{'kru_sse2':lambda:lib.kru_f64_sum(pa,n),'gcc_o3':lambda:ref.ref_sum(pa,n),'numpy':lambda:np.sum(a)},
      'dot':{'kru_sse2':lambda:lib.kru_f64_dot(pa,pb,n),'gcc_o3':lambda:ref.ref_dot(pa,pb,n),'numpy':lambda:np.dot(a,b)},
    }
    trials=int(os.environ.get('TRIALS','7'))
    results={}
    rr=random.Random(41)
    for task,methods in tasks.items():
        # Verify computed output/value against NumPy oracle, not just timing.
        for name,fn in methods.items():
            val=fn()
            if task=='add':expect=a+b
            elif task=='mul':expect=a*b
            elif task=='axpy':expect=1.25*a+b
            elif task=='sum':expect=np.sum(a)
            else:expect=np.dot(a,b)
            if task in ('sum','dot'):
                assert np.isclose(val,expect,rtol=1e-10,atol=1e-6),(task,name,val,expect)
            else:assert np.array_equal(out,expect),(task,name)
        times={name:[] for name in methods}
        for _ in range(trials):
            names=list(methods);rr.shuffle(names)
            for name in names:
                fn=methods[name];fn();start=time.perf_counter_ns();fn();ms=(time.perf_counter_ns()-start)/1e6
                times[name].append(ms)
        results[task]={k:round(statistics.median(v),3) for k,v in times.items()}
    payload={'n_elements':n,'buffer_bytes_each':n*8,'three_buffer_bytes':n*24,'trials':trials,'cpu':pathlib.Path('/proc/cpuinfo').read_text().split('model name\t: ')[1].splitlines()[0] if 'model name\t: ' in pathlib.Path('/proc/cpuinfo').read_text() else 'unknown','timing_ms':results,'note':'C gcc -O3 -march=x86-64 -ffp-contract=off; NumPy preallocated outputs; NumPy sum/dot have different reduction order; sampled system load affects medians.'}
    print(json.dumps(payload,indent=2))
    (R/'evidence/r41').mkdir(exist_ok=True,parents=True)
    (R/'evidence/r41/numeric_benchmark.json').write_text(json.dumps(payload,indent=2)+'\n')
