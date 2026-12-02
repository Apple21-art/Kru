"""Array/binding study: NumPy matmul(out=) versus this ctypes ABI.
Both include Python/binding dispatch; bare ABI study is benchmark.py.
"""
import os
os.environ['OPENBLAS_NUM_THREADS']='1'
from pathlib import Path
import ctypes as C,time,random,json,statistics as st,hashlib
import numpy as np
from tests.r152.test_matrix import View
R=Path(__file__).resolve().parents[2];lib=C.CDLL(str(R/'build/r152-bench/la.so'));f=lib.kru_la_f64_matmul;f.argtypes=[C.POINTER(View)]*3+[C.c_void_p,C.c_size_t,C.c_uint]
def view(a):
 lo,hi=np.lib.array_utils.byte_bounds(a);return View(lo,(hi-lo)//8,(a.ctypes.data-lo)//8,*a.shape,*(s//8 for s in a.strides))
rng=random.Random(152);raw=[];rows=[]
for m,n,k in [(8,16,8),(31,33,17),(128,128,128),(257,129,193),(256,17,257),(17,256,257)]:
 for layout in ['contiguous','transpose_b','reverse_b','broadcast_b']:
  a=np.arange(m*k,dtype=np.float64).reshape(m,k)%13/8;b0=np.arange(k*n,dtype=np.float64).reshape(k,n)%17/16
  b=b0 if layout=='contiguous' else (b0.T.copy().T if layout=='transpose_b' else (b0[:,::-1] if layout=='reverse_b' else np.broadcast_to(b0[:1],(k,n))))
  c=np.empty((m,n));av,bv,cv=map(view,[a,b,c]);w=C.create_string_buffer(16384);expected=a@b
  def kru():assert f(C.byref(cv),C.byref(av),C.byref(bv),w,16384,1)==0
  def numpy():np.matmul(a,b,out=c)
  methods={'kru_ctypes':kru,'numpy_out':numpy};reps={};samples={x:[] for x in methods}
  for name,fn in methods.items():
   fn();np.testing.assert_allclose(c,expected,rtol=2e-12,atol=2e-12);t=time.perf_counter_ns()
   for _ in range(10):fn()
   reps[name]=max(1,min(10000,int(8e6/((time.perf_counter_ns()-t)/10))))
  for trial in range(9):
   order=list(methods);rng.shuffle(order)
   for name in order:
    t=time.perf_counter_ns()
    for _ in range(reps[name]):methods[name]()
    ns=(time.perf_counter_ns()-t)/reps[name];samples[name].append(ns);raw.append(dict(shape=[m,n,k],layout=layout,trial=trial,method=name,reps=reps[name],ns_per_call=ns))
  rows.append(dict(shape=[m,n,k],layout=layout,median_ns={x:st.median(s) for x,s in samples.items()},input_sha256=hashlib.sha256(a.tobytes()+b.tobytes()).hexdigest(),output_sha256=hashlib.sha256(expected.tobytes()).hexdigest()))
report=dict(scope='24 shape/layout combinations; Python/binding end-to-end, preallocated outputs and workspace, single-thread bundled NumPy OpenBLAS. No whole-NumPy/BLAS/GMP superiority claim. Noncontiguous NumPy BLAS paths may pack internally.',rows=rows,raw=raw)
(R/'evidence/r152/arrays.json').write_text(json.dumps(report,indent=2)+'\n');print('Array layout/binding study complete:',len(rows),'cases')
