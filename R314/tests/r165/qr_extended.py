#!/usr/bin/env python3
"""R165 shape/tail/range parity, high precision, and exact page-bound checks.

Uses separately linked immutable R164 as a bitwise differential oracle; mpmath
checks the actual compact reflectors independently. No performance is measured.
"""
from baseline import baseline_root

import argparse,ctypes as C,hashlib,json,math,pathlib,subprocess,tempfile
import mpmath as mp
import numpy as np
ROOT=pathlib.Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--object',required=True,type=pathlib.Path);p.add_argument('--baseline',type=pathlib.Path,default=baseline_root(required=('runtime/science164/libkru_science164.o.hex',))/'runtime/science164/libkru_science164.o.hex');p.add_argument('--evidence',type=pathlib.Path);a=p.parse_args()
P=C.POINTER(C.c_double);Z=C.c_size_t
ptr=lambda x:x.ctypes.data_as(P)
def library(path):
 lib=C.CDLL(str(path));d={k:getattr(lib,'kru_sci164_qr_'+k) for k in ['factor','solve','apply','thin_q']}
 d['factor'].argtypes=[P,Z,Z,P,Z,P,Z,P,Z]
 d['solve'].argtypes=[P,P,Z,Z,P,P,Z,P,Z]
 d['apply'].argtypes=[P,P,Z,Z,P,C.c_int,P,Z,P,Z]
 d['thin_q'].argtypes=[P,P,Z,Z,P,Z,P,Z]
 for f in d.values():f.restype=C.c_int
 return d
checks=0;shape_cases=[];precision=[];guard_ops=0;contract_checks=0;abi_checks=0
tiny=float(np.nextafter(0.,1.));maxfloat=float(np.finfo(float).max)
with tempfile.TemporaryDirectory() as temp:
 d=pathlib.Path(temp);libs=[];abi=d/'abi.o'
 subprocess.run(['as','--64','-o',str(abi),str(ROOT/'tests/r164/qr_abi.S')],check=True)
 for label,raw in [('baseline',bytes.fromhex(a.baseline.read_text())),('candidate',a.object.read_bytes())]:
  obj=d/(label+'.o');shared=d/(label+'.so');obj.write_bytes(raw)
  subprocess.run(['ld','-shared','-z','noexecstack','-o',str(shared),str(obj),str(abi)],check=True);libs.append(library(shared))
 observer=C.CDLL(str(d/'candidate.so')).qr_abi_call
 observer.argtypes=[C.c_void_p,C.POINTER(C.c_uint64),C.c_uint,C.c_uint,C.POINTER(C.c_int)];observer.restype=C.c_int
 def call(fun,args,tracked):
  before=[x.tobytes() for x in tracked];rc=fun(*args)
  assert before==[x.tobytes() for x in tracked],'input mutated'
  return rc
 def one(matrix):
  global checks
  matrix=np.ascontiguousarray(matrix);m,n=matrix.shape;outputs=[]
  for lib in libs:
   qr=np.full(m*n+3,71.);tau=np.full(n+3,72.);w=np.full(m*n+n+3,73.)
   rc=call(lib['factor'],[ptr(matrix),m,n,ptr(qr),len(qr),ptr(tau),len(tau),ptr(w),len(w)],[matrix])
   assert np.all(qr[m*n:]==71) and np.all(tau[n:]==72) and np.all(w[m*n+n:]==73)
   if rc<0:assert np.all(qr==71.) and np.all(tau==72.),'factor error output mutation'
   result=[rc,qr.tobytes(),tau.tobytes()]
   if rc==0:
    q=np.full(m*n+3,74.);qw=np.full(m*n+3,75.);b=np.ascontiguousarray(np.linspace(-.625,.875,m))
    r=call(lib['thin_q'],[ptr(qr),ptr(tau),m,n,ptr(q),len(q),ptr(qw),len(qw)],[qr,tau]);result += [r,q.tobytes()]
    assert np.all(q[m*n:]==74) and np.all(qw[m*n:]==75)
    for trans in [0,1]:
     out=np.full(m+3,76.);ww=np.full(m+3,77.)
     r=call(lib['apply'],[ptr(qr),ptr(tau),m,n,ptr(b),trans,ptr(out),len(out),ptr(ww),len(ww)],[qr,tau,b]);result += [r,out.tobytes()]
     assert np.all(out[m:]==76) and np.all(ww[m:]==77)
    out=np.full(n+3,78.);ww=np.full(m+3,79.)
    r=call(lib['solve'],[ptr(qr),ptr(tau),m,n,ptr(b),ptr(out),len(out),ptr(ww),len(ww)],[qr,tau,b]);result += [r,out.tobytes()]
    assert np.all(out[n:]==78) and np.all(ww[m:]==79)
   outputs.append(result)
  assert outputs[0]==outputs[1],('binary64 output/status mismatch',m,n)
  checks+=1
  return rc,qr[:m*n].reshape(m,n),tau[:n]
 rng=np.random.default_rng(165)
 for m,n in [(1,1),(2,2),(8,4),(9,5),(17,9),(31,17),(32,16),(64,32),(65,33),(128,32),(129,65)]:
  for scale in [1.,1e200,1e-200,np.finfo(float).tiny/8,8*tiny]:
   for _ in range(2):
    rc,qr,tau=one(rng.uniform(-1.,1.,(m,n))*scale)
    shape_cases.append({'m':m,'n':n,'scale':scale,'status':rc})
  for mat in [np.zeros((m,n)),np.eye(m,n),-np.eye(m,n),np.ones((m,n)),np.full((m,n),-0.)]:one(mat)
  mat=rng.normal(size=(m,n));mat[:,-1]=0.;one(mat)
 for m,n in [(17,9),(31,17),(65,33)]:
  mat=rng.uniform(-.5,.5,(m,n))*np.logspace(-250,250,n);one(mat)
  mat=np.vander(np.linspace(.8,1.2,m),n);one(mat)
  for column in [0,n//2,n-1]:
   mat=rng.normal(size=(m,n));mat[:,column]=1e308;one(mat)
 # Every vector tail length 1..9 and wider SIMD boundary, including denormals.
 for m in range(1,22):
  for n in range(1,m+1):
   one(rng.uniform(-1.,1.,(m,n)))
 # High precision rank-one reflection products avoid binary64 norm overflow.
 mp.mp.dps=140
 for m,n,scale in [(17,9,1e200),(17,9,1e-200),(17,9,np.finfo(float).tiny/8),(17,9,8*tiny),(31,17,1.),(65,33,1.)]:
  mat=rng.uniform(-.5,.5,(m,n))*scale;rc,qr,tau=one(mat);assert rc==0
  q=mp.matrix(m,n)
  for j in range(n):q[j,j]=1
  for k in reversed(range(n)):
   v=[mp.mpf(1)]+[mp.mpf(float(qr[i,k])) for i in range(k+1,m)];t=mp.mpf(float(tau[k]))
   for j in range(n):
    dot=t*sum(v[i-k]*q[i,j] for i in range(k,m))
    for i in range(k,m):q[i,j]-=v[i-k]*dot
  den=max(abs(mp.mpf(float(x))) for x in mat.flat)
  residual=max(abs(mp.mpf(float(mat[i,j]))-sum(q[i,k]*mp.mpf(float(qr[k,j])) for k in range(j+1))) for i in range(m) for j in range(n))/den
  orth=max(abs(sum(q[i,j]*q[i,k] for i in range(m))-(1 if j==k else 0)) for j in range(n) for k in range(n))
  bound=mp.mpf('2e-13')+8*mp.mpf(tiny)/den
  assert residual<bound and orth<mp.mpf('2e-13'),(m,n,scale,residual,orth)
  precision.append({'m':m,'n':n,'scale':scale,'relative_max_reconstruction':float(residual),'max_orthogonality':float(orth),'residual_bound':float(bound)})
 # Exact logical spans at either page edge. Wider than a page is supported.
 libc=C.CDLL(None);libc.mmap.restype=C.c_void_p;libc.mmap.argtypes=[C.c_void_p,Z,C.c_int,C.c_int,C.c_int,C.c_long];libc.mprotect.argtypes=[C.c_void_p,Z,C.c_int];libc.munmap.argtypes=[C.c_void_p,Z]
 for m,n in [(17,9),(31,17),(65,33)]:
  mat=rng.normal(size=(m,n));rc,qr,tau=one(mat);b=np.linspace(-.2,.9,m)
  for at_end in [False,True]:
   maps=[]
   def guarded(values):
    values=np.asarray(values,dtype=np.float64).reshape(-1);pages=(values.nbytes+4095)//4096;length=(pages+2)*4096
    addr=libc.mmap(None,length,0,0x22,-1,0);assert addr!=C.c_void_p(-1).value
    assert libc.mprotect(addr+4096,pages*4096,3)==0
    start=addr+(pages+1)*4096-values.nbytes if at_end else addr+4096
    array=np.ctypeslib.as_array((C.c_double*len(values)).from_address(start));array[:]=values;maps.append((addr,length));return array
   lib=libs[1];ga=guarded(mat);gqr=guarded(qr);gt=guarded(tau);gb=guarded(b)
   for name in ['factor','solve','apply','thin_q']:
    osize=m*n if name in ['factor','thin_q'] else n if name=='solve' else m
    wsize=m*n+n if name=='factor' else m*n if name=='thin_q' else m
    out=guarded(np.full(osize,81.));work=guarded(np.full(wsize,82.));tout=guarded(np.full(n,83.))
    args={'factor':[ptr(ga),m,n,ptr(out),osize,ptr(tout),n,ptr(work),wsize],
     'solve':[ptr(gqr),ptr(gt),m,n,ptr(gb),ptr(out),osize,ptr(work),wsize],
     'apply':[ptr(gqr),ptr(gt),m,n,ptr(gb),1,ptr(out),osize,ptr(work),wsize],
     'thin_q':[ptr(gqr),ptr(gt),m,n,ptr(out),osize,ptr(work),wsize]}[name]
    assert lib[name](*args)==0,(m,n,at_end,name);guard_ops+=1
    # Short output/workspace capacity rejects before any output mutation.
    capindices={'factor':[4,6,8],'solve':[6,8],'apply':[7,9],'thin_q':[5,7]}[name]
    for ci in capindices:
     bad=args.copy();bad[ci]-=1;before=[out.tobytes(),tout.tobytes()]
     assert lib[name](*bad)==-3 and before==[out.tobytes(),tout.tobytes()];contract_checks+=1
    # Fully aliased mutable/input spans fail with output unchanged.
    oi={'factor':3,'solve':5,'apply':6,'thin_q':4}[name];bad=args.copy();bad[oi]=bad[0];before=gqr.tobytes() if name!='factor' else ga.tobytes()
    assert lib[name](*bad)==-2
    assert before==(gqr.tobytes() if name!='factor' else ga.tobytes());contract_checks+=1
   for addr,length in maps:assert libc.munmap(addr,length)==0
  # All sticky flag combinations through the actual packed factor/thin-Q path,
  # and the vector solve/apply path, with independent register/MXCSR observer.
  out=np.zeros(m*n);tout=np.zeros(n);work=np.zeros(m*n+n)
  calls=[('factor',[ptr(mat),m,n,ptr(out),m*n,ptr(tout),n,ptr(work),m*n+n]),
   ('solve',[ptr(qr),ptr(tau),m,n,ptr(b),ptr(out),n,ptr(work),m]),
   ('apply',[ptr(qr),ptr(tau),m,n,ptr(b),1,ptr(out),m,ptr(work),m]),
   ('apply',[ptr(qr),ptr(tau),m,n,ptr(b),0,ptr(out),m,ptr(work),m]),
   ('thin_q',[ptr(qr),ptr(tau),m,n,ptr(out),m*n,ptr(work),m*n])]
  for name,args in calls:
   raw=[x if isinstance(x,int) else C.cast(x,C.c_void_p).value for x in args]
   aa=(C.c_uint64*10)(*raw)
   for flags in range(64):
    status=C.c_int();mask=observer(C.cast(libs[1][name],C.c_void_p),aa,len(args),0x1f80|flags,C.byref(status))
    assert mask==0 and status.value==0,(m,n,name,flags,mask,status.value)
    abi_checks+=1
 result={'candidate_object_sha256':hashlib.sha256(a.object.read_bytes()).hexdigest(),'baseline_object_sha256':hashlib.sha256(bytes.fromhex(a.baseline.read_text())).hexdigest(),
  'exact_output_status_differential_cases':checks,'exact_parity_scope':'all four exports over these inputs including awkward tails, signed zeros, rank deficiency, subnormals and range errors; a corpus result rather than an all-input proof',
  'shape_scale_cases':shape_cases,'high_precision':precision,'exact_guard_operations':guard_ops,'awkward_capacity_alias_atomicity_checks':contract_checks,'awkward_abi_mxcsr_checks':abi_checks}
 if a.evidence:a.evidence.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps({k:v for k,v in result.items() if k!='shape_scale_cases'},indent=2))
