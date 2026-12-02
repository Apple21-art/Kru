#!/usr/bin/env python3
"""Independent SciPy LAPACK/reference checks for handwritten native QR."""
import ctypes as C, json, pathlib, subprocess, sys
import numpy as np
import mpmath as mp
from scipy.linalg import lapack
ROOT=pathlib.Path(__file__).resolve().parents[2]
LIB=pathlib.Path(sys.argv[1]) if len(sys.argv)>1 else ROOT/'tests/r164/.qr164.so'
P=C.POINTER(C.c_double); Z=C.c_size_t
lib=C.CDLL(str(LIB))
f=lib.kru_sci164_qr_factor; f.argtypes=[P,Z,Z,P,Z,P,Z,P,Z]; f.restype=C.c_int
s=lib.kru_sci164_qr_solve;s.argtypes=[P,P,Z,Z,P,P,Z,P,Z];s.restype=C.c_int
ap=lib.kru_sci164_qr_apply;ap.argtypes=[P,P,Z,Z,P,C.c_int,P,Z,P,Z];ap.restype=C.c_int
qf=lib.kru_sci164_qr_thin_q;qf.argtypes=[P,P,Z,Z,P,Z,P,Z];qf.restype=C.c_int
ptr=lambda a:a.ctypes.data_as(P)
lapack_q_errors=[];lapack_apply_errors=[];high_precision=[];range_cases=[]
def factor(a):
 a=np.asarray(a,dtype=np.float64,order='C');m,n=a.shape;q=np.full(m*n+3,77.);t=np.full(n+3,88.);w=np.zeros(m*n+n+3)
 rc=f(ptr(a),m,n,ptr(q),len(q),ptr(t),len(t),ptr(w),len(w));assert rc==0,(rc,a)
 assert np.all(q[m*n:]==77) and np.all(t[n:]==88)
 return q[:m*n].reshape(m,n),t[:n]
def run(a,solve=True):
 a=np.asarray(a,dtype=np.float64,order='C');m,n=a.shape;qr,t=factor(a);q=np.full(m*n+3,55.);w=np.zeros(m*n+3)
 assert qf(ptr(qr),ptr(t),m,n,ptr(q),len(q),ptr(w),len(w))==0
 assert np.all(q[m*n:]==55);q=q[:m*n].reshape(m,n);r=np.triu(qr[:n])
 scale=max(float(np.max(np.abs(a))),np.finfo(float).tiny)
 residual=np.linalg.norm(a/scale-q@(r/scale));orth=np.linalg.norm(q.T@q-np.eye(n))
 assert residual<2e-13*max(m,n),(residual,a,qr,t,q)
 assert orth<2e-13*max(m,n),(orth,a,qr,t,q)
 # Independent LAPACK kernels evaluate this exact compact reflector form.
 lq,_,info=lapack.dorgqr(np.array(qr,order='F'),t)
 assert info==0
 le=float(np.linalg.norm(q-lq));lapack_q_errors.append(le)
 assert le<2e-12*max(m,n),le
 b=np.ascontiguousarray(np.linspace(-.7,1.3,m));out=np.full(m+2,99.);ww=np.zeros(m+2)
 assert ap(ptr(qr),ptr(t),m,n,ptr(b),1,ptr(out),len(out),ptr(ww),len(ww))==0
 assert np.linalg.norm(out[:n]-q.T@b)<2e-12*max(m,n)
 for trans in [0,1]:
  expected,_,info=lapack.dormqr(b'L',b'T' if trans else b'N',np.array(qr,order='F'),t,np.array(b[:,None],order='F'),max(1,32*m))
  assert info==0
  assert ap(ptr(qr),ptr(t),m,n,ptr(b),trans,ptr(out),len(out),ptr(ww),len(ww))==0
  le=float(np.linalg.norm(out[:m]-expected[:,0]));lapack_apply_errors.append(le)
  assert le<2e-12*max(m,n),le
 assert ap(ptr(qr),ptr(t),m,n,ptr(b),1,ptr(out),len(out),ptr(ww),len(ww))==0
 qt=out[:m].copy();assert ap(ptr(qr),ptr(t),m,n,ptr(qt),0,ptr(out),len(out),ptr(ww),len(ww))==0
 assert np.linalg.norm(out[:m]-b)<2e-12*max(m,n);assert np.all(out[m:]==99)
 if solve:
  x=np.full(n+2,66.);rc=s(ptr(qr),ptr(t),m,n,ptr(b),ptr(x),len(x),ptr(ww),len(ww));assert rc==0,rc
  ref=lapack.dgels(np.array(a,order='F'),np.array(b,order='F'))[1][:n]
  assert np.linalg.norm(a@x[:n]-a@ref)<1e-10*max(1.,np.linalg.norm(b)),(a,x,ref)
  assert np.all(x[n:]==66)
 return residual,orth
rng=np.random.default_rng(164);cases=[]
for m,n in [(1,1),(2,1),(2,2),(5,3),(31,7),(64,32),(33,33)]:
 for _ in range(3):cases.append(run(rng.normal(size=(m,n))))
for a in [np.zeros((4,3)),np.eye(4,3),np.array([[1.,2.],[2.,4.],[3.,6.]])]:cases.append(run(a,False))
zeros=np.array([[-0.,0.],[0.,-0.],[0.,0.]])
zqr,zt=factor(zeros)
assert np.signbit(zqr[0,0]) and np.signbit(zqr[1,1]) and np.all(zt==0.)
for scale in [1e200,-1e200,1e-200,-1e-200,np.finfo(float).tiny/8,8*np.nextafter(0.,1.)]:
 a=np.array([[1.,.2],[.5,1.],[-.3,.4],[.7,-.2]])*scale;cases.append(run(a,False))
for exponent in [4,8,12]:
 a=rng.normal(size=(20,5));u,_,v=np.linalg.svd(a,full_matrices=False);a=(u*np.logspace(0,-exponent,5))@v;cases.append(run(a,False))
# Structured cases cover zero leading segments, signed zeros, exact deficiency,
# cancellation, tall aspect ratios, scalar reflectors and mixed column scales.
for a in [np.diag([-0.,0.,1.]),np.array([[0.,1.],[0.,2.],[0.,3.]]),
          np.array([[1.,0.,2.],[0.,0.,0.],[0.,0.,0.],[0.,0.,0.]]),
          np.vander(np.linspace(.9,1.1,12),5),rng.normal(size=(129,3)),
          rng.normal(size=(8,4))*np.array([1e200,1e-200,1e100,1e-100])]:
 cases.append(run(a,False))
# High precision evaluates the stored binary64 reflectors, without first
# converting extreme input to an overflowing binary64 norm or product.
mp.mp.dps=110
for scale in [1e200,1e-200,np.finfo(float).tiny/8,8*np.nextafter(0.,1.)]:
 a=np.array([[1.,.2],[.5,1.],[-.3,.4],[.7,-.2]])*scale
 qr,t=factor(a);m,n=a.shape
 H=mp.eye(m)
 for k in range(n):
  v=mp.matrix([0 if i<k else 1 if i==k else mp.mpf(float(qr[i,k])) for i in range(m)])
  H=H*(mp.eye(m)-mp.mpf(float(t[k]))*v*v.T)
 A=mp.matrix([[mp.mpf(float(a[i,j])) for j in range(n)] for i in range(m)])
 R=mp.matrix([[mp.mpf(float(qr[i,j])) if i<=j else 0 for j in range(n)] for i in range(n)])
 Q=H[:,:n];den=max(abs(x) for x in A)
 residual=max(abs(x) for x in A-Q*R)/den
 orth=max(abs(x) for x in Q.T*Q-mp.eye(n))
 # Subnormal output R has unavoidable absolute quantization; permit 8 ulps
 # relative to this input scale, in addition to ordinary rounding error.
 bound=mp.mpf('1e-13')+8*mp.mpf(float(np.nextafter(0.,1.)))/den
 assert residual<bound and orth<mp.mpf('1e-13'),(scale,residual,orth)
 high_precision.append({'scale':scale,'relative_max_reconstruction':float(residual),'max_orthogonality':float(orth),'reconstruction_bound':float(bound)})
# Conservative arithmetic range status is documented even where a finite
# mathematical QR exists: intermediate reflector updates need not be scaled.
for a in [np.array([[1.7e308],[1.7e308]]),np.array([[1e308,1e308],[1e308,1e308]])]:
 m,n=a.shape;qq=np.full(m*n,77.);tt=np.full(n,88.);ww=np.zeros(m*n+n)
 rc=f(ptr(a),m,n,ptr(qq),len(qq),ptr(tt),len(tt),ptr(ww),len(ww))
 assert rc==-6 and np.all(qq==77.) and np.all(tt==88.)
 range_cases.append({'shape':[m,n],'status':rc})
# Control: a direct sum-of-squares norm overflows on valid finite input.
with np.errstate(over='ignore'):assert np.isinf(np.sqrt(np.sum(np.array([1e200,1e200])**2)))
print(json.dumps({'cases':len(cases),'max_scaled_residual':max(x[0] for x in cases),'max_orthogonality':max(x[1] for x in cases),'max_lapack_thin_q_difference':max(lapack_q_errors),'max_lapack_apply_difference':max(lapack_apply_errors),'high_precision_extremes':high_precision,'documented_range_cases':range_cases,'naive_norm_control':'overflow; scaled native QR passed'}))
