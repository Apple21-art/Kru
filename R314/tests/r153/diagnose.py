import os,sys,ctypes as C,faulthandler
faulthandler.enable();os.environ['OPENBLAS_CORETYPE']='HASWELL';os.environ['OPENBLAS_NUM_THREADS']='1'
from pathlib import Path
from tests.r152.test_matrix import View
R=Path(__file__).resolve().parents[2];D=R/'build/r153-crash';h=C.CDLL(str(D/'batch.so'));vp=C.POINTER(View);h.batch.argtypes=[C.c_void_p,vp,vp,vp,C.c_void_p,C.c_size_t,C.c_uint,C.c_uint64];h.batch.restype=C.c_uint64;h.batch_blas.argtypes=[C.c_void_p,vp,vp,vp,C.c_uint64];h.batch_blas.restype=C.c_uint64
name=sys.argv[1];n=int(sys.argv[2]);a=(C.c_double*(n*n))();b=(C.c_double*(n*n))();c=(C.c_double*(n*n))();v=lambda x:View(C.addressof(x),len(x),0,n,n,n,1);av,bv,cv=map(v,[a,b,c]);w=C.create_string_buffer(16384)
if name=='openblas':
 import importlib.util
 spec=importlib.util.find_spec('numpy');p=next((Path(spec.origin).parent.parent/'numpy.libs').glob('*openblas*.so'));ob=C.CDLL(str(p));ob.scipy_openblas_set_num_threads64_(1);f=ob.scipy_cblas_dgemm64_;call=lambda:h.batch_blas(f,C.byref(cv),C.byref(av),C.byref(bv),1)
else:
 ob=C.CDLL(str(D/('r152.so' if name.startswith('r152') else name+'.so')));f=ob.kru_la_f64_matmul;call=lambda:h.batch(f,C.byref(cv),C.byref(av),C.byref(bv),w,16384,2 if name=='r152_scalar' else 1,1)
for t in range(5):print(name,n,t,call(),flush=True)
