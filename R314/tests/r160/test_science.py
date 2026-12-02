#!/usr/bin/env python3
"""R160 first-party science ABI; independent NumPy/SciPy numerical oracles.

Default: compile the maintained developer C originator. Pass --library to test
the reconstructed frozen native object through the identical ABI.
"""
import argparse
import ctypes as C
import json
import math
from pathlib import Path
import subprocess
import tempfile
import unittest

import numpy as np
import scipy.linalg as sla
import scipy.sparse as sparse

ROOT = Path(__file__).resolve().parents[2]
P = C.POINTER(C.c_double)
Z = C.c_size_t
Q = C.POINTER(Z)
I = C.c_int
ARGS = {
    'lu': [P,Z,P,Z,Q,Z,P,Z],
    'lu_solve': [P,Q,Z,P,P,Z,P,Z],
    'cholesky': [P,Z,P,Z,P,Z],
    'cholesky_solve': [P,Z,P,P,Z,P,Z],
    'triangular_solve': [P,Z,P,I,I,I,P,Z,P,Z],
    'tridiagonal_solve': [P,P,P,Z,P,P,Z,P,Z],
    'csr_matvec': [Q,Q,P,Z,Z,Z,P,P,Z,P,Z],
    'csr_tmatvec': [Q,Q,P,Z,Z,Z,P,P,Z,P,Z],
    'fft_twiddles': [Z,P,Z],
    'fft': [P,Z,P,Z,I,P,Z],
    'convolve': [P,Z,P,Z,P,Z,P,Z],
    'sum': [P,Z,P,Z],
    'dot': [P,P,Z,P,Z],
    'norm2': [P,Z,P,Z],
    'moments': [P,Z,P,Z],
    'covariance': [P,P,Z,P,Z],
    'moments_merge': [P,Z,P,Z,P,Z],
    'covariance_merge': [P,Z,P,Z,P,Z],
    'axpy': [C.c_double,P,P,Z,P,Z,P,Z],
    'gemv': [P,Z,Z,P,P,Z,P,Z],
    'gemm': [P,P,Z,Z,Z,P,Z,P,Z],
}
LIB = None
RNG = np.random.default_rng(1605328)


def ptr(a):
    if a is None:
        return None
    return np.asarray(a).ctypes.data_as(P)


def iptr(a):
    return np.asarray(a).ctypes.data_as(Q)


def arr(a):
    return np.ascontiguousarray(a, dtype=np.float64)


def idx(a):
    return np.ascontiguousarray(a, dtype=np.uintp)


class Guard:
    def __init__(self, n, extra=0, integer=False):
        self.n = n
        self.cap = n + extra
        self.integer = integer
        self.raw = np.full(self.cap + 2, 0x4fe123456789abcd,
                           dtype=np.uintp if integer else np.uint64)
        self.a = self.raw[1:-1] if integer else self.raw[1:-1].view(np.float64)
        self.before = self.raw.copy()

    def p(self):
        return iptr(self.a) if self.integer else ptr(self.a)

    def clean(self, tc, untouched=False):
        tc.assertEqual(self.raw[0], self.before[0])
        tc.assertEqual(self.raw[-1], self.before[-1])
        np.testing.assert_array_equal(self.raw[1+self.n:-1], self.before[1+self.n:-1])
        if untouched:
            np.testing.assert_array_equal(self.raw, self.before)


def f(name, *args):
    return getattr(LIB, 'kru_sci160_' + name)(*args)


class Science(unittest.TestCase):
    def close(self, actual, expected, rtol=2e-12, atol=2e-13):
        np.testing.assert_allclose(actual, expected, rtol=rtol, atol=atol)

    def test_lu_factor_solve(self):
        for n in [1,2,3,7,16,33]:
            for _ in range(4):
                a = arr(RNG.normal(size=(n,n)) + np.eye(n)*0.2)
                b = arr(RNG.normal(size=n))
                lu, piv, w = Guard(n*n,3), Guard(n,2,True), Guard(n*n+n)
                self.assertEqual(f('lu',ptr(a),n,lu.p(),lu.cap,piv.p(),piv.cap,w.p(),w.cap),0)
                pa = a.copy()
                for i, j in enumerate(piv.a[:n]):
                    pa[[i,int(j)]] = pa[[int(j),i]]
                z = lu.a[:n*n].reshape(n,n)
                self.close((np.tril(z,-1)+np.eye(n))@np.triu(z),pa)
                out, work = Guard(n,2), Guard(n)
                self.assertEqual(f('lu_solve',lu.p(),piv.p(),n,ptr(b),out.p(),out.cap,work.p(),work.cap),0)
                self.close(a@out.a[:n],b,rtol=2e-11)
                self.close(out.a[:n],np.linalg.solve(a,b),rtol=2e-10)
                for g in [lu,piv,w,out,work]: g.clean(self)

    def test_cholesky_factor_solve(self):
        for n in [1,2,5,16,31]:
            m = arr(RNG.normal(size=(n,n)))
            a = arr(m@m.T + np.eye(n)*0.5)
            b = arr(RNG.normal(size=n))
            l, w, out, sw = Guard(n*n,1), Guard(n*n), Guard(n,1), Guard(n)
            self.assertEqual(f('cholesky',ptr(a),n,l.p(),l.cap,w.p(),w.cap),0)
            self.close(l.a[:n*n].reshape(n,n),np.linalg.cholesky(a))
            self.assertEqual(f('cholesky_solve',l.p(),n,ptr(b),out.p(),out.cap,sw.p(),sw.cap),0)
            self.close(a@out.a[:n],b,rtol=2e-11)
            for g in [l,w,out,sw]: g.clean(self)

    def test_triangular_and_tridiagonal(self):
        for n in [1,2,9,32]:
            a = arr(RNG.normal(size=(n,n)))
            a[np.diag_indices(n)] += np.sign(np.diag(a))*2
            b = arr(RNG.normal(size=n))
            for upper in [0,1]:
                for trans in [0,1]:
                    for unit in [0,1]:
                        out,w = Guard(n,2),Guard(n)
                        self.assertEqual(f('triangular_solve',ptr(a),n,ptr(b),upper,trans,unit,out.p(),out.cap,w.p(),w.cap),0)
                        ref = sla.solve_triangular(a,b,lower=not upper,trans=trans,unit_diagonal=unit)
                        self.close(out.a[:n],ref,rtol=3e-11)
                        out.clean(self); w.clean(self)
            dl, d, du = arr(RNG.normal(size=n-1)), arr(4+RNG.random(n)), arr(RNG.normal(size=n-1))
            out,w = Guard(n,1),Guard(2*n)
            self.assertEqual(f('tridiagonal_solve',ptr(dl),ptr(d),ptr(du),n,ptr(b),out.p(),out.cap,w.p(),w.cap),0)
            mat=np.diag(d)+np.diag(dl,-1)+np.diag(du,1)
            self.close(out.a[:n],np.linalg.solve(mat,b))
            out.clean(self);w.clean(self)

    def test_sparse(self):
        for rows,cols in [(1,1),(3,8),(8,3),(31,27)]:
            a=sparse.random(rows,cols,density=.3,random_state=160,format='csr')
            rp,ci,v=idx(a.indptr),idx(a.indices),arr(a.data)
            for trans in [False,True]:
                x=arr(RNG.normal(size=rows if trans else cols))
                count=cols if trans else rows
                out,w=Guard(count,2),Guard(2*cols if trans else rows)
                self.assertEqual(f('csr_tmatvec' if trans else 'csr_matvec',iptr(rp),iptr(ci),ptr(v),rows,cols,len(v),ptr(x),out.p(),out.cap,w.p(),w.cap),0)
                self.close(out.a[:count],a.T@x if trans else a@x)
                out.clean(self);w.clean(self)
        # Unsorted, repeated indices and an empty row remain legal.
        rp,ci,v,x=idx([0,3,3]),idx([1,0,1]),arr([2,3,-1]),arr([4,5])
        out,w=Guard(2),Guard(2)
        self.assertEqual(f('csr_matvec',iptr(rp),iptr(ci),ptr(v),2,2,3,ptr(x),out.p(),2,w.p(),2),0)
        self.close(out.a,[17,0])

    def test_fft_twiddles_transform(self):
        for n in [1,2,4,8,32,256,1024,4096]:
            tw=Guard(0 if n==1 else n,2)
            self.assertEqual(f('fft_twiddles',n,tw.p(),tw.cap),0)
            if n>1:
                z=tw.a[:n].view(np.complex128)
                self.close(z,np.exp(-2j*np.pi*np.arange(n//2)/n),rtol=8e-16,atol=8e-16)
            data=arr(RNG.normal(size=2*n))
            original=data.view(np.complex128).copy()
            work=Guard(2*n)
            self.assertEqual(f('fft',ptr(data),n,tw.p(),tw.cap,0,work.p(),work.cap),0)
            self.close(data.view(np.complex128),np.fft.fft(original),rtol=3e-12,atol=4e-12)
            self.assertEqual(f('fft',ptr(data),n,tw.p(),tw.cap,1,work.p(),work.cap),0)
            self.close(data.view(np.complex128),original,rtol=2e-12,atol=2e-12)
            work.clean(self);tw.clean(self)

    def test_convolution_dense_blas(self):
        for an,bn in [(1,1),(2,7),(17,9),(67,32)]:
            a,b=arr(RNG.normal(size=an)),arr(RNG.normal(size=bn))
            out,w=Guard(an+bn-1,2),Guard(an+bn-1)
            self.assertEqual(f('convolve',ptr(a),an,ptr(b),bn,out.p(),out.cap,w.p(),w.cap),0)
            self.close(out.a[:out.n],np.convolve(a,b))
            out.clean(self);w.clean(self)
        for m,k,n in [(1,1,1),(3,5,7),(19,8,23)]:
            a,b=arr(RNG.normal(size=(m,k))),arr(RNG.normal(size=(k,n)))
            x,y=arr(RNG.normal(size=k)),arr(RNG.normal(size=k))
            out,w=Guard(k,2),Guard(k)
            self.assertEqual(f('axpy',1.25,ptr(x),ptr(y),k,out.p(),out.cap,w.p(),w.cap),0)
            self.close(out.a[:k],1.25*x+y);out.clean(self);w.clean(self)
            out,w=Guard(m,1),Guard(m)
            self.assertEqual(f('gemv',ptr(a),m,k,ptr(x),out.p(),out.cap,w.p(),w.cap),0)
            self.close(out.a[:m],a@x);out.clean(self);w.clean(self)
            out,w=Guard(m*n,2),Guard(m*n)
            self.assertEqual(f('gemm',ptr(a),ptr(b),m,k,n,out.p(),out.cap,w.p(),w.cap),0)
            self.close(out.a[:m*n].reshape(m,n),a@b);out.clean(self);w.clean(self)

    def test_stable_reductions(self):
        for n in [0,1,2,31,1024]:
            x,y=arr(RNG.normal(size=n)),arr(RNG.normal(size=n))
            for name,inputs,reference in [
                ('sum',[ptr(x),n],math.fsum(x)),
                ('dot',[ptr(x),ptr(y),n],math.fsum(float(a)*float(b) for a,b in zip(x,y))),
                ('norm2',[ptr(x),n],math.hypot(*x))]:
                out=Guard(1,2)
                self.assertEqual(f(name,*inputs,out.p(),out.cap),0)
                self.close(out.a[0],reference,rtol=5e-15,atol=5e-15);out.clean(self)
            if not n: continue
            mo,co=Guard(4,1),Guard(5,1)
            self.assertEqual(f('moments',ptr(x),n,mo.p(),mo.cap),0)
            self.close(mo.a[:4],[np.mean(x),np.sum((x-np.mean(x))**2),np.min(x),np.max(x)])
            self.assertEqual(f('covariance',ptr(x),ptr(y),n,co.p(),co.cap),0)
            self.close(co.a[:5],[np.mean(x),np.mean(y),np.sum((x-x.mean())**2),np.sum((x-x.mean())*(y-y.mean())),np.sum((y-y.mean())**2)])
            mo.clean(self);co.clean(self)
        # Compensated cancellation, subnormal norm and overflow-safe norm.
        x=arr([1e16,1,-1e16,2]);out=Guard(1)
        self.assertEqual(f('sum',ptr(x),4,out.p(),1),0);self.assertEqual(out.a[0],3)
        for values in [[1e300,1e300],[1e-310,2e-310],[5e-324,0]]:
            x=arr(values)
            self.assertEqual(f('norm2',ptr(x),len(x),out.p(),1),0)
            self.assertEqual(out.a[0],math.hypot(*values))
        # Translation stability assessed against long-double centered oracle.
        x=arr(1e9+RNG.normal(size=10000)*1e-3);y=arr(-3e8+2*(x-1e9)+RNG.normal(size=10000)*1e-4)
        mo,co=Guard(4),Guard(5)
        self.assertEqual(f('moments',ptr(x),len(x),mo.p(),4),0)
        self.assertEqual(f('covariance',ptr(x),ptr(y),len(x),co.p(),5),0)
        xx=x.astype(np.longdouble);yy=y.astype(np.longdouble)
        self.close(mo.a[1],float(np.sum((xx-xx.mean())**2)),rtol=3e-7,atol=1e-10)
        self.close(co.a[3],float(np.sum((xx-xx.mean())*(yy-yy.mean()))),rtol=3e-7,atol=1e-10)

    def test_streaming_merge(self):
        for split in [1,7,50,99]:
            x,y=arr(RNG.normal(size=100)),arr(RNG.normal(size=100))
            for name,width,inputs in [('moments',4,[x]),('covariance',5,[x,y])]:
                a,b,whole,out=Guard(width),Guard(width),Guard(width),Guard(width,1)
                self.assertEqual(f(name,*[ptr(v[:split]) for v in inputs],split,a.p(),width),0)
                self.assertEqual(f(name,*[ptr(v[split:]) for v in inputs],100-split,b.p(),width),0)
                self.assertEqual(f(name,*[ptr(v) for v in inputs],100,whole.p(),width),0)
                self.assertEqual(f(name+'_merge',a.p(),split,b.p(),100-split,out.p(),out.cap),0)
                self.close(out.a[:width],whole.a);out.clean(self)

    def test_errors_are_atomic(self):
        a,b=arr([[1.,2.],[2.,4.]]),arr([1.,2.])
        out,piv,w=Guard(4,2),Guard(2,1,True),Guard(6)
        self.assertEqual(f('lu',ptr(a),2,out.p(),out.cap,piv.p(),piv.cap,w.p(),w.cap),-5)
        out.clean(self,True);piv.clean(self,True);w.clean(self)
        self.assertEqual(f('cholesky',ptr(a),2,out.p(),out.cap,w.p(),w.cap),-5);out.clean(self,True)
        a=arr([[2.,1.],[0.,2.]])
        self.assertEqual(f('cholesky',ptr(a),2,out.p(),out.cap,w.p(),w.cap),-1);out.clean(self,True)
        a=arr([[2.,0.],[0.,3.]])
        self.assertEqual(f('lu',ptr(a),2,out.p(),3,piv.p(),piv.cap,w.p(),6),-3);out.clean(self,True);piv.clean(self,True)
        self.assertEqual(f('lu',ptr(a),2,ptr(a),4,piv.p(),2,w.p(),6),-2)
        self.assertEqual(f('lu',ptr(a),2,out.p(),4,piv.p(),2,out.p(),6),-2)
        self.assertEqual(f('lu',None,2,out.p(),4,piv.p(),2,w.p(),6),-1)
        self.assertEqual(f('lu',ptr(a),2**63,out.p(),4,piv.p(),2,w.p(),6),-1)
        misaligned=C.cast(C.c_void_p(a.ctypes.data+1),P)
        self.assertEqual(f('lu',misaligned,2,out.p(),4,piv.p(),2,w.p(),6),-1)
        wrapped=C.cast(C.c_void_p(2**64-8),P)
        self.assertEqual(f('lu',wrapped,2,out.p(),4,piv.p(),2,w.p(),6),-1)
        for bad in [float('nan'),float('inf'),-float('inf')]:
            broken=arr([1,bad]);o=Guard(1)
            for name,inputs in [('sum',[ptr(broken),2]),('dot',[ptr(broken),ptr(b),2]),('norm2',[ptr(broken),2])]:
                self.assertEqual(f(name,*inputs,o.p(),1),-4);o.clean(self,True)
        huge=arr([1e308,1e308]);o=Guard(1)
        self.assertEqual(f('sum',ptr(huge),2,o.p(),1),-6);o.clean(self,True)
        self.assertEqual(f('dot',ptr(huge),ptr(huge),2,o.p(),1),-6);o.clean(self,True)
        self.assertEqual(f('norm2',ptr(huge),2,o.p(),1),0)
        bad=arr([float('nan'),0,0,1]);o=Guard(4);w=Guard(6);piv=Guard(2,integer=True)
        self.assertEqual(f('lu',ptr(bad),2,o.p(),4,piv.p(),2,w.p(),6),-4);o.clean(self,True);piv.clean(self,True)
        singular=arr([[0.,1.],[0.,1.]]);o=Guard(2);w=Guard(4)
        self.assertEqual(f('triangular_solve',ptr(singular),2,ptr(b),1,0,0,o.p(),2,w.p(),4),-5);o.clean(self,True)
        self.assertEqual(f('triangular_solve',ptr(a),2,ptr(b),2,0,0,o.p(),2,w.p(),4),-1)
        d=arr([0,1]);off=arr([1])
        self.assertEqual(f('tridiagonal_solve',ptr(off),ptr(d),ptr(off),2,ptr(b),o.p(),2,w.p(),4),-5);o.clean(self,True)
        rp,ci,v=idx([0,1,1]),idx([2]),arr([1])
        self.assertEqual(f('csr_matvec',iptr(rp),iptr(ci),ptr(v),2,2,1,ptr(b),o.p(),2,w.p(),4),-1);o.clean(self,True)
        ci[0]=0;rp[1]=2
        self.assertEqual(f('csr_matvec',iptr(rp),iptr(ci),ptr(v),2,2,1,ptr(b),o.p(),2,w.p(),4),-1);o.clean(self,True)
        data=arr([1,2,3,4]);snap=data.copy();tw=arr([1,0])
        self.assertEqual(f('fft',ptr(data),3,ptr(tw),2,0,w.p(),4),-1);np.testing.assert_array_equal(data,snap)
        self.assertEqual(f('fft',ptr(data),2,ptr(tw),2,0,w.p(),3),-3);np.testing.assert_array_equal(data,snap)
        self.assertEqual(f('fft',ptr(data),2,ptr(tw),2,0,ptr(data),4),-2);np.testing.assert_array_equal(data,snap)
        data[0]=np.inf;snap=data.copy()
        self.assertEqual(f('fft',ptr(data),2,ptr(tw),2,0,w.p(),4),-4);np.testing.assert_array_equal(data,snap)
        self.assertEqual(f('fft_twiddles',3,o.p(),2),-1);o.clean(self,True)
        self.assertEqual(f('moments',None,0,o.p(),2),-1);o.clean(self,True)
        # Full declared capacities, rather than only used output prefixes, alias-check.
        storage=arr(np.arange(10.));p=ptr(storage)
        self.assertEqual(f('sum',ptr(storage[2:4]),2,p,5),-2)
        for name in ['moments_merge','covariance_merge']:
            bad=arr([0,-1,-1,-1,-1]);o=Guard(5)
            self.assertEqual(f(name,ptr(bad),1,ptr(bad),2,o.p(),5),-1);o.clean(self,True)

    def contract_case(self,name):
        """Fresh exact-capacity valid call plus metadata for hostile variants."""
        a,b,x,y=arr([[3.,1.],[1.,2.]]),arr([2.,3.]),arr([1.,2.]),arr([3.,4.])
        lu=arr([[3.,1.],[1/3,5/3]]);l=arr([[2.,0.],[1.,2.]])
        pv=idx([0,1]);rp=idx([0,2,3]);ci=idx([0,1,1]);v=arr([3,1,2])
        o,w,p=Guard(4),Guard(8),Guard(2,integer=True)
        # fields: arguments, input pointers, output pointers, required capacity
        # arguments, workspace pointer, first mutable floating input.
        if name=='lu':
            return [ptr(a),2,o.p(),4,p.p(),2,w.p(),6],[(0,a)],[(2,o),(4,p)],[(3,4),(5,2),(7,6)],6,a
        if name=='lu_solve':
            return [ptr(lu),iptr(pv),2,ptr(b),o.p(),2,w.p(),2],[(0,lu),(1,pv),(3,b)],[(4,o)],[(5,2),(7,2)],6,lu
        if name=='cholesky':
            return [ptr(a),2,o.p(),4,w.p(),4],[(0,a)],[(2,o)],[(3,4),(5,4)],4,a
        if name=='cholesky_solve':
            return [ptr(l),2,ptr(b),o.p(),2,w.p(),2],[(0,l),(2,b)],[(3,o)],[(4,2),(6,2)],5,l
        if name=='triangular_solve':
            return [ptr(a),2,ptr(b),1,0,0,o.p(),2,w.p(),2],[(0,a),(2,b)],[(6,o)],[(7,2),(9,2)],8,a
        if name=='tridiagonal_solve':
            off=arr([1]);d=arr([3,3])
            return [ptr(off),ptr(d),ptr(off),2,ptr(b),o.p(),2,w.p(),4],[(0,off),(1,d),(2,off),(4,b)],[(5,o)],[(6,2),(8,4)],7,d
        if name in ['csr_matvec','csr_tmatvec']:
            wn=4 if name=='csr_tmatvec' else 2
            return [iptr(rp),iptr(ci),ptr(v),2,2,3,ptr(x),o.p(),2,w.p(),wn],[(0,rp),(1,ci),(2,v),(6,x)],[(7,o)],[(8,2),(10,wn)],9,v
        if name=='fft_twiddles':
            return [4,o.p(),4],[],[(1,o)],[(2,4)],None,None
        if name=='fft':
            tw=arr([1.,0.])
            return [ptr(a),2,ptr(tw),2,0,w.p(),4],[(2,tw)],[(0,a)],[(3,2),(6,4)],5,a
        if name=='convolve':
            return [ptr(x),2,ptr(y),2,o.p(),3,w.p(),3],[(0,x),(2,y)],[(4,o)],[(5,3),(7,3)],6,x
        if name in ['sum','norm2','moments']:
            on=4 if name=='moments' else 1
            return [ptr(x),2,o.p(),on],[(0,x)],[(2,o)],[(3,on)],None,x
        if name in ['dot','covariance']:
            on=5 if name=='covariance' else 1;o=Guard(on)
            return [ptr(x),ptr(y),2,o.p(),on],[(0,x),(1,y)],[(3,o)],[(4,on)],None,x
        if name in ['moments_merge','covariance_merge']:
            covariance=name=='covariance_merge';on=5 if covariance else 4
            a=arr([1,2,2,1,2] if covariance else [1,2,0,2])
            b=arr([2,3,2,1,2] if covariance else [2,2,1,3]);o=Guard(on)
            return [ptr(a),3,ptr(b),3,o.p(),on],[(0,a),(2,b)],[(4,o)],[(5,on)],None,a
        if name=='axpy':
            return [2.,ptr(x),ptr(y),2,o.p(),2,w.p(),2],[(1,x),(2,y)],[(4,o)],[(5,2),(7,2)],6,x
        if name=='gemv':
            return [ptr(a),2,2,ptr(x),o.p(),2,w.p(),2],[(0,a),(3,x)],[(4,o)],[(5,2),(7,2)],6,a
        if name=='gemm':
            return [ptr(a),ptr(a),2,2,2,o.p(),4,w.p(),4],[(0,a),(1,a)],[(5,o)],[(6,4),(8,4)],7,a
        raise AssertionError(name)

    def snapshots(self,outputs):
        return [(obj.raw.copy() if isinstance(obj,Guard) else obj.copy()) for _,obj in outputs]

    def unchanged(self,outputs,before):
        for (_,obj),snap in zip(outputs,before):
            np.testing.assert_array_equal(obj.raw if isinstance(obj,Guard) else obj,snap)

    def test_all_export_contracts(self):
        for name in ARGS:
            with self.subTest(name=name):
                args,inputs,outputs,caps,wi,first=self.contract_case(name)
                self.assertEqual(f(name,*args),0)
                for ci,need in caps:
                    args,inputs,outputs,_,wi,first=self.contract_case(name)
                    before=self.snapshots(outputs);args[ci]=need-1
                    self.assertEqual(f(name,*args),-3,(name,'capacity',ci))
                    self.unchanged(outputs,before)
                # No output or scratch may intersect ANY read-only input.
                for op,_ in outputs:
                    for ip,input_obj in inputs:
                        args,_,outputs,_,wi,first=self.contract_case(name)
                        before=self.snapshots(outputs);args[op]=C.cast(args[ip],ARGS[name][op])
                        self.assertEqual(f(name,*args),-2,(name,'output/input',op,ip))
                        self.unchanged(outputs,before)
                if wi is not None:
                    for op,output_obj in outputs:
                        args,_,outputs,_,wi,first=self.contract_case(name)
                        before=self.snapshots(outputs);args[wi]=C.cast(args[op],P)
                        self.assertEqual(f(name,*args),-2,(name,'work/output'))
                        self.unchanged(outputs,before)
                    for ip,input_obj in inputs:
                        args,_,outputs,_,wi,first=self.contract_case(name)
                        before=self.snapshots(outputs);args[wi]=C.cast(args[ip],P)
                        self.assertEqual(f(name,*args),-2,(name,'work/input'))
                        self.unchanged(outputs,before)
                # Each nonempty input rejects NULL, each floating algorithm
                # rejects NaN before writing any user-visible output.
                for ip,_ in inputs:
                    args,_,outputs,_,wi,first=self.contract_case(name)
                    before=self.snapshots(outputs);args[ip]=None
                    self.assertEqual(f(name,*args),-1,(name,'null',ip))
                    self.unchanged(outputs,before)
                if first is not None:
                    args,_,outputs,_,wi,first=self.contract_case(name)
                    before=self.snapshots(outputs);first.flat[-1]=np.nan
                    # FFT data is in/out: snapshot its deliberately bad input.
                    if name=='fft':before=self.snapshots(outputs)
                    self.assertEqual(f(name,*args),-4,(name,'nan'))
                    self.unchanged(outputs,before)

    def test_range_and_tiny_solver_atomicity(self):
        for name in ['lu','cholesky','lu_solve','cholesky_solve','triangular_solve',
                     'tridiagonal_solve','csr_matvec','csr_tmatvec','fft','convolve',
                     'moments','covariance','moments_merge','covariance_merge','axpy','gemv','gemm']:
            args,inputs,outputs,caps,wi,first=self.contract_case(name)
            before=self.snapshots(outputs)
            # Finite arithmetic ranges chosen to overflow the active operation.
            if name in ['lu','cholesky']:
                first[:]=[[1e308,1e308],[1e308,-1e308]]
            elif name in ['lu_solve','cholesky_solve','triangular_solve']:
                first[:]=np.diag([1e-320,1e-320])
            elif name=='tridiagonal_solve':first[:]=1e-320
            elif name in ['moments','covariance']:
                first[:]=[1e308,-1e308]
            elif name in ['moments_merge','covariance_merge']:
                first[0]=-1e308;args[2][0]=1e308
                if name=='moments_merge':first[2]=-1e308;args[2][3]=1e308
            elif name=='fft':
                first[:]=1e308;before=self.snapshots(outputs)
            else:first[:]=1e308
            self.assertEqual(f(name,*args),-6,(name,'arithmetic overflow'))
            self.unchanged(outputs,before)
        # Tiny finite pivots are legal; no arbitrary epsilon labels them singular.
        a=arr([[1e-300,0],[0,2e-300]]);b=arr([1e-300,4e-300])
        out,p,w=Guard(4),Guard(2,integer=True),Guard(6)
        self.assertEqual(f('lu',ptr(a),2,out.p(),4,p.p(),2,w.p(),6),0)
        x,sw=Guard(2),Guard(2)
        self.assertEqual(f('lu_solve',out.p(),p.p(),2,ptr(b),x.p(),2,sw.p(),2),0)
        self.close(x.a,[1,2])
        self.assertEqual(f('cholesky',ptr(a),2,out.p(),4,w.p(),6),0)
        self.assertEqual(f('cholesky_solve',out.p(),2,ptr(b),x.p(),2,sw.p(),2),0)
        self.close(x.a,[1,2])

    def test_degenerate_and_sparse_zero(self):
        o=Guard(5);w=Guard(8);p=Guard(2,integer=True);a=arr(np.eye(2));b=arr([1,2])
        calls=[('lu',[ptr(a),0,o.p(),5,p.p(),2,w.p(),8]),
               ('lu_solve',[ptr(a),p.p(),0,ptr(b),o.p(),5,w.p(),8]),
               ('cholesky',[ptr(a),0,o.p(),5,w.p(),8]),
               ('cholesky_solve',[ptr(a),0,ptr(b),o.p(),5,w.p(),8]),
               ('triangular_solve',[ptr(a),0,ptr(b),0,0,0,o.p(),5,w.p(),8]),
               ('tridiagonal_solve',[None,ptr(b),None,0,ptr(b),o.p(),5,w.p(),8]),
               ('gemv',[ptr(a),0,2,ptr(b),o.p(),5,w.p(),8]),
               ('gemm',[ptr(a),ptr(a),2,0,2,o.p(),5,w.p(),8]),
               ('convolve',[ptr(b),0,ptr(b),2,o.p(),5,w.p(),8]),
               ('fft',[ptr(a),0,None,0,0,w.p(),8]),
               ('fft_twiddles',[0,o.p(),5])]
        for name,args in calls:
            self.assertEqual(f(name,*args),-1,name);o.clean(self,True)
        self.assertEqual(f('axpy',2,None,None,0,None,0,None,0),0)
        self.assertEqual(f('fft_twiddles',1,None,0),0)
        for name,args in [('sum',[None,0]),('dot',[None,None,0]),('norm2',[None,0])]:
            out=Guard(1)
            self.assertEqual(f(name,*args,out.p(),1),0);self.assertEqual(out.a[0],0)
        rp=idx([0,0,0]);x=arr([1,2,3])
        for name,xn,on,wn in [('csr_matvec',3,2,2),('csr_tmatvec',2,3,6)]:
            out,work=Guard(on,1),Guard(wn)
            self.assertEqual(f(name,iptr(rp),None,None,2,3,0,ptr(x),out.p(),out.cap,work.p(),wn),0)
            self.close(out.a[:on],np.zeros(on));out.clean(self);work.clean(self)
        pv=idx([1,0]);out=Guard(2)
        self.assertEqual(f('lu_solve',ptr(a),iptr(pv),2,ptr(b),out.p(),2,w.p(),8),-1);out.clean(self,True)
        state=arr([0,0,0,0]);merged=Guard(4)
        self.assertEqual(f('moments_merge',ptr(state),2**53,ptr(state),1,merged.p(),4),-1);merged.clean(self,True)

    def test_conditioned_and_ill_conditioned_residuals(self):
        for n in [3,5,8]:
            # Hilbert is ill-conditioned: assess a scaled backward residual,
            # not an unjustified tight forward solution error.
            a=arr(sla.hilbert(n));b=arr(np.ones(n));lu,p,w=Guard(n*n),Guard(n,integer=True),Guard(n*n+n)
            self.assertEqual(f('lu',ptr(a),n,lu.p(),lu.cap,p.p(),n,w.p(),w.cap),0)
            x,sw=Guard(n),Guard(n)
            self.assertEqual(f('lu_solve',lu.p(),p.p(),n,ptr(b),x.p(),n,sw.p(),n),0)
            residual=np.linalg.norm(a@x.a-b,np.inf)/(np.linalg.norm(a,np.inf)*np.linalg.norm(x.a,np.inf)+np.linalg.norm(b,np.inf))
            self.assertLess(residual,2e-15)
        for exponent in [-400,-100,0,100,400]:
            x=arr(np.ldexp(RNG.normal(size=129),exponent))
            y=arr(np.ldexp(RNG.normal(size=129),exponent))
            o=Guard(5)
            self.assertEqual(f('covariance',ptr(x),ptr(y),129,o.p(),5),0)
            xx=x.astype(np.longdouble);yy=y.astype(np.longdouble)
            reference=arr([xx.mean(),yy.mean(),np.sum((xx-xx.mean())**2),np.sum((xx-xx.mean())*(yy-yy.mean())),np.sum((yy-yy.mean())**2)])
            self.close(o.a,reference,rtol=3e-13,atol=0)


def load_library(path=None):
    if path is None:
        build=Path(tempfile.mkdtemp(prefix='kru-science160-'))
        path=build/'science160.so'
        subprocess.run(['gcc','-O2','-std=c11','-fPIC','-shared','-ffreestanding',
                        '-fno-builtin','-ffp-contract=off','-mno-avx','-mno-fma',
                        '-fno-stack-protector','-Wl,--no-undefined',
                        str(ROOT/'runtime/science160/kru_science160.c'),'-o',str(path)],check=True)
    lib=C.CDLL(str(path))
    for name,arguments in ARGS.items():
        func=getattr(lib,'kru_sci160_'+name);func.argtypes=arguments;func.restype=I
    return lib


if __name__ == '__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--library')
    options,remaining=parser.parse_known_args()
    LIB=load_library(options.library)
    unittest.main(argv=[__file__]+remaining)
