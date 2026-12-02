from pathlib import Path
import sys,ctypes as C,json,os
import numpy as np
import scipy.linalg as sla
R=Path(__file__).resolve().parents[3];sys.path.insert(0,str(R));from tests.r160 import test_science as t
os.sched_setaffinity(0,{1});t.LIB=C.CDLL(str(R/'build/r160-native/science160.so'))
for name,args in t.ARGS.items():f=getattr(t.LIB,'kru_sci160_'+name);f.argtypes=args;f.restype=C.c_int
rng=np.random.default_rng(20261108);rows=[];fail=[]
for kind in ['hilbert','conditioned','scaled']:
 for n in [2,3,6,10,16]:
  for i in range(4):
   if kind=='hilbert':a=t.arr(sla.hilbert(n));a=a+np.eye(n)*[0,1e-14,1e-10,1e-6][i]
   elif kind=='conditioned':
    q,_=np.linalg.qr(rng.normal(size=(n,n)));v,_=np.linalg.qr(rng.normal(size=(n,n)));a=t.arr(q@np.diag(np.geomspace(1,10.**(-3*(i+1)),n))@v.T)
   else:a=t.arr(rng.normal(size=(n,n))+np.eye(n)*n)*[1e-250,1e-100,1e100,1e250][i]
   b=t.arr(a@rng.normal(size=n));lu=np.full(n*n,91.);p=np.full(n,91,dtype=np.uintp);w=np.zeros(n*n+n);x=np.full(n,91.);ws=np.zeros(n)
   f=t.f('lu',t.ptr(a),n,t.ptr(lu),n*n,t.iptr(p),n,t.ptr(w),len(w));s=t.f('lu_solve',t.ptr(lu),t.iptr(p),n,t.ptr(b),t.ptr(x),n,t.ptr(ws),n) if f==0 else None
   back=None
   if s==0:
    scale=np.max(np.abs(a));aa=a/scale;bb=b/scale;back=np.linalg.norm(aa@x-bb,np.inf)/(np.linalg.norm(aa,np.inf)*np.linalg.norm(x,np.inf)+np.linalg.norm(bb,np.inf))
    if back>1e-14:fail.append(dict(kind=kind,n=n,i=i,backward_error=back))
   elif f not in (-5,-6) and s not in (-5,-6):fail.append(dict(kind=kind,n=n,i=i,status=[f,s]))
   rows.append(dict(kind=kind,n=n,variant=i,factor_status=f,solve_status=s,normalized_backward_error=back))
# Reject overflowing address/count and full-capacity aliases before touching memory.
a=t.arr([1.,2.,3.,4.]);o=t.arr([999.,999.,999.,999.]);before=o.copy();null=C.cast(C.c_void_p(0xfffffffffffffff8),t.P)
checks=[]
for name,args in [('sum',[null,2,t.ptr(o),4]),('norm2',[t.ptr(a),2**63,t.ptr(o),4]),('dot',[t.ptr(a),t.ptr(a),1,t.ptr(a[1:]),3]),('moments',[t.ptr(a),4,t.ptr(o),2**63]),('axpy',[1.,t.ptr(a),t.ptr(a),1,t.ptr(o),4,t.ptr(o[2:]),2])]:
 # dot's a[1:] output is disjoint from the n=1 input and therefore valid;
 # a full output tail covering input is tested separately below.
 if name=='dot':continue
 status=t.f(name,*args);checks.append(dict(name=name,status=status));assert status<0 and np.array_equal(o,before)
status=t.f('sum',t.ptr(a[2:]),1,t.ptr(a),4);checks.append(dict(name='sum-full-tail-alias',status=status));assert status==-2
report=dict(cases=rows,span_checks=checks,failures=fail,limits='Backward-error checks do not promise forward accuracy for ill-conditioned matrices; no performance claims. Pinned existing science160.so tested.')
(R/'evidence/r160/review/native-review.json').write_text(json.dumps(report,indent=2)+'\n');print('native review',len(rows),'matrix solves;',len(checks),'span probes;',len(fail),'failures')
