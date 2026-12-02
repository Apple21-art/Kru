#!/usr/bin/env python3
"""Development only: matched bare ABI, single-thread actual NumPy OpenBLAS.
Full raw timings; all losses retained. No source compiler or whole NumPy claim.
"""
import os
os.environ['OPENBLAS_NUM_THREADS']='1'
import ctypes as C,sys,json,subprocess as S,random,statistics as st,hashlib,platform,time
from pathlib import Path
import numpy as np
from tests.r152.test_matrix import View
R=Path(__file__).resolve().parents[2];D=R/'build/r152-bench';D.mkdir(parents=True,exist_ok=True)
def run(c):S.run(list(map(str,c)),check=True,capture_output=True)
run(['as','--64','-o',D/'la.o',R/'runtime/linalg152/linalg152.S']);run(['ld','-shared','-z','noexecstack','--build-id=none','-o',D/'la.so',D/'la.o'])
for cc in ['gcc','clang']:
 run([cc,'-O3','-march=native','-ffp-contract=off','-shared','-fPIC','-o',D/f'{cc}.so',R/'tests/r152/bench.c'])
la=C.CDLL(str(D/'la.so'));gcc=C.CDLL(str(D/'gcc.so'));clang=C.CDLL(str(D/'clang.so'));vp=C.POINTER(View)
gcc.batch.argtypes=[C.c_void_p,vp,vp,vp,C.c_void_p,C.c_size_t,C.c_uint,C.c_uint64];gcc.batch.restype=C.c_uint64
gcc.batch_blas.argtypes=[C.c_void_p,vp,vp,vp,C.c_uint64];gcc.batch_blas.restype=C.c_uint64
libpath=next((Path(np.__file__).parent.parent/'numpy.libs').glob('*openblas*.so'));ob=C.CDLL(str(libpath))
for name in ['config','corename']:
 f=getattr(ob,'scipy_openblas_get_'+name+'64_');f.restype=C.c_char_p
ob.scipy_openblas_set_num_threads64_(1)
ob.scipy_openblas_get_num_threads64_.restype=C.c_int
fn=ob.scipy_cblas_dgemm64_
def view(a):return View(a.ctypes.data,a.size,0,*a.shape,*(s//8 for s in a.strides))
cases=[(1,1,1),(2,3,5),(8,16,8),(16,16,16),(31,33,17),(64,64,64),(127,129,65),(128,128,128),(257,129,193),(256,256,256),(512,512,512),(768,768,768),(1024,16,128),(16,1024,128),(256,17,257),(17,256,257)]
rows=[];raw=[];rng=random.Random(152)
for case in cases:
 m,n,k=case;methods=['ordered','fast','direct','gcc','clang','openblas','fast_aa'];samples={x:[] for x in methods};ratios={x:[] for x in methods}
 for seed in range(3):
  gen=np.random.default_rng(seed+152);a=gen.uniform(-1,1,(m,k));b=gen.uniform(-1,1,(k,n));c=np.empty((m,n));av,bv,cv=map(view,[a,b,c]);w=C.create_string_buffer(16384);expect=a@b
  def invoke(method,reps):
   if method=='openblas':return gcc.batch_blas(fn,C.byref(cv),C.byref(av),C.byref(bv),reps)
   f=la.kru_la_f64_matmul if method in ['ordered','fast','direct','fast_aa'] else getattr(gcc if method=='gcc' else clang,'reference')
   return gcc.batch(f,C.byref(cv),C.byref(av),C.byref(bv),None if method=='direct' else w,0 if method=='direct' else 16384,0 if method in ['ordered','gcc','clang'] else 1,reps)
  reps={}
  for x in methods:
   t=invoke(x,1);assert t>0;np.testing.assert_allclose(c,expect,rtol=2e-12,atol=2e-12)
   r=max(1,min(100000,round(8e6/max(t,1))));t=invoke(x,r);reps[x]=max(1,min(100000,round(r*8e6/max(t,1))))
  for trial in range(5):
   order=methods.copy();rng.shuffle(order);block={}
   for x in order:
    ns=invoke(x,reps[x])/reps[x];samples[x].append(ns);block[x]=ns;raw.append(dict(shape=case,seed=seed,trial=trial,method=x,reps=reps[x],ns_per_call=ns))
   for x in methods:ratios[x].append(block[x]/block['openblas'])
 med={x:st.median(samples[x]) for x in methods};row=dict(shape=case,median_ns=med,kru_openblas=med['fast']/med['openblas'],aa_ratio=med['fast_aa']/med['fast']);rows.append(row);print(json.dumps(row),flush=True)
meta=dict(host=platform.platform(),cpu=next((x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),'UNKNOWN'),numpy=np.__version__,openblas=ob.scipy_openblas_get_config64_().decode(),core=ob.scipy_openblas_get_corename64_().decode(),threads=ob.scipy_openblas_get_num_threads64_(),affinity=sorted(os.sched_getaffinity(0)),gcc=S.check_output(['gcc','--version'],text=True).splitlines()[0],clang=S.check_output(['clang','--version'],text=True).splitlines()[0],flags='-O3 -march=native -ffp-contract=off',source_sha256=hashlib.sha256((R/'runtime/linalg152/linalg152.S').read_bytes()).hexdigest(),timer='CLOCK_MONOTONIC_RAW inside C batch',samples_per_method=15,target_batch_ns=8000000,semantic_scope='alpha1/beta0 rectangular contiguous binary64. Kru FMA permitted; BLAS may reassociate. Ordered separate results checked separately. GCC/Clang are native C runtime references, not Kru source-compiler comparisons.',unmeasured=dict(cycles='UNKNOWN',energy='UNKNOWN',peak_rss='UNKNOWN',cache_misses='UNKNOWN'))
(R/'evidence/r152/benchmark.json').write_text(json.dumps(dict(metadata=meta,rows=rows,raw=raw),indent=2)+'\n')
