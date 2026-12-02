"""Forced-ISA diagnostics on actual host,not timings of virtual CPU models.
Use --core CORE2/HASWELL/SKYLAKEX to select a real OpenBLAS kernel family.
"""
import os,sys
os.environ['OPENBLAS_NUM_THREADS']='1'
core=sys.argv[1] if len(sys.argv)>1 else 'SKYLAKEX';os.environ['OPENBLAS_CORETYPE']=core
from pathlib import Path
import ctypes as C,subprocess as S,random,statistics as st,time,json,math,hashlib,platform
from tests.r152.test_matrix import View
R=Path(__file__).resolve().parents[2];D=R/'build/r153-bench';D.mkdir(parents=True,exist_ok=True)
def run(c):S.run(list(map(str,c)),check=True,capture_output=True)
libs={}
for name,src,cap in [('r152',R/'tests/r153/baselines/r152.S',None),('sse2',R/'runtime/linalg152/linalg152.S',0),('avx2',R/'runtime/linalg152/linalg152.S',1),('avx512',R/'runtime/linalg152/linalg152.S',2)]:
 run(['as','--64',*(['--defsym',f'LA153_MAX_ISA={cap}'] if cap is not None else []),'-o',D/f'{name}.o',src]);run(['ld','-shared','-z','noexecstack','--build-id=none','-o',D/f'{name}.so',D/f'{name}.o']);libs[name]=C.CDLL(str(D/f'{name}.so'))
run(['gcc','-O3','-shared','-fPIC','-o',D/'batch.so',R/'tests/r152/bench.c']);h=C.CDLL(str(D/'batch.so'));vp=C.POINTER(View)
h.batch.argtypes=[C.c_void_p,vp,vp,vp,C.c_void_p,C.c_size_t,C.c_uint,C.c_uint64];h.batch.restype=C.c_uint64;h.batch_blas.argtypes=[C.c_void_p,vp,vp,vp,C.c_uint64];h.batch_blas.restype=C.c_uint64
# Locate developer NumPy's actual bundled BLAS without importing NumPy,so the
# requested core is fixed before initialization. No site-package path is shipped.
import importlib.util
if os.environ.get('KRU_BLAS153_LIBRARY'):path=Path(os.environ['KRU_BLAS153_LIBRARY'])
else:
 spec=importlib.util.find_spec('numpy');path=next((Path(spec.origin).parent.parent/'numpy.libs').glob('*openblas*.so'))
ob=C.CDLL(str(path))
def symbol(name):return getattr(ob,'scipy_'+name+'64_') if hasattr(ob,'scipy_'+name+'64_') else getattr(ob,name)
symbol('openblas_set_num_threads')(1)
for n in ['config','corename']:symbol('openblas_get_'+n).restype=C.c_char_p
fn=symbol('cblas_dgemm');rng=random.Random(153);raw=[];rows=[]
cases=[(1,1,1),(2,3,5),(8,16,8),(16,16,16),(31,33,17),(64,64,64),(127,129,65),(128,128,128),(257,129,193),(256,256,256),(512,512,512),(768,768,768),(1024,16,128),(16,1024,128),(256,17,257),(17,256,257)]
for shape in cases:
 m,n,k=shape;methods=['r152_scalar','r152_auto','sse2','avx2','avx512','aa','openblas'];samples={x:[] for x in methods}
 for seed in range(5):
  gen=random.Random(seed+153);a=(C.c_double*(m*k))(*(gen.randrange(-8,9)/8 for _ in range(m*k)));b=(C.c_double*(k*n))(*(gen.randrange(-8,9)/8 for _ in range(k*n)));c=(C.c_double*(m*n))();av=View(C.addressof(a),len(a),0,m,k,k,1);bv=View(C.addressof(b),len(b),0,k,n,n,1);cv=View(C.addressof(c),len(c),0,m,n,n,1);w=C.create_string_buffer(16384)
  def invoke(name,reps):
   if name=='openblas':return h.batch_blas(fn,C.byref(cv),C.byref(av),C.byref(bv),reps)
   lib='r152' if name.startswith('r152') else ('avx512' if name=='aa' else name)
   return h.batch(libs[lib].kru_la_f64_matmul,C.byref(cv),C.byref(av),C.byref(bv),w,16384,2 if name=='r152_scalar' else 1,reps)
  invoke('openblas',1);expect=bytes(c);reps={}
  for name in methods:
   t=invoke(name,1);assert t>0;assert bytes(c)==expect,(shape,name,'full-output mismatch')
   r=max(1,min(100000,int(8e6/t)));t=invoke(name,r);reps[name]=max(1,min(100000,int(r*8e6/max(t,1))))
  for trial in range(5):
   order=methods.copy();rng.shuffle(order)
   for name in order:
    ns=invoke(name,reps[name])/reps[name];samples[name].append(ns);raw.append(dict(shape=shape,seed=seed,trial=trial,method=name,reps=reps[name],ns=ns))
 med={x:st.median(y) for x,y in samples.items()};row=dict(shape=shape,median_ns=med,sse2_vs_old_scalar=med['sse2']/med['r152_scalar'],avx2_vs_blas=med['avx2']/med['openblas'],sse2_vs_blas=med['sse2']/med['openblas'],avx512_vs_blas=med['avx512']/med['openblas'],avx512_vs_r152=med['avx512']/med['r152_auto']);rows.append(row);print(core,shape,{x:round(v,3) for x,v in row.items() if x not in ['shape','median_ns']},flush=True)
report=dict(host=platform.platform(),cpu=next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),affinity=sorted(os.sched_getaffinity(0)),core_requested=core,core_selected=symbol('openblas_get_corename')().decode(),openblas_config=symbol('openblas_get_config')().decode(),threads=1,semantics='rank2alpha1beta0; exact dyadic-fraction inputs; all output bytes compared before timing. No first-class Kru source arrays.',scope='Same physical EPYC host,forced ISA/kernel families; not physical Core2/Haswell/Skylake timing.5seedsx5randomizedtrials,target8msnativebatches,CLOCK_MONOTONIC_RAW.',blas_path=str(path),blas_sha256=hashlib.sha256(path.read_bytes()).hexdigest(),source_sha256=hashlib.sha256((R/'runtime/linalg152/linalg152.S').read_bytes()).hexdigest(),rows=rows,raw=raw)
(R/f'evidence/r153/measure-{core}.json').write_text(json.dumps(report,indent=2)+'\n')
