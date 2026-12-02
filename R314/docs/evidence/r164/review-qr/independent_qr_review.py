#!/usr/bin/env python3
"""Independent, focused review of R164's pinned native QR object.

Does not import the author's harness. Fault-sensitive validation probes execute
in children with inaccessible inputs. Numerical checks construct reflectors in
mpmath directly, rather than calling SciPy/LAPACK or comparing QR conventions.
"""
import ctypes as C
import hashlib
import json
import os
from pathlib import Path
import resource
import signal
import subprocess
import tempfile

import mpmath as mp
import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
PIN = '79eaafaaaec2ad4813b3be4b89b08b6d87eed6498de6acb9e0ba1f62b457f4f6'
P, Z = C.POINTER(C.c_double), C.c_size_t
MAX = (1 << 64) - 1
LIMIT = MAX // 8
pointer = lambda a: a.ctypes.data_as(P)
address = lambda n: C.cast(C.c_void_p(n), P)
report = {'pinned_object_sha256': PIN, 'validation_probes': [],
          'numeric_probes': [], 'atomic_arithmetic_probes': [],
          'nonfinite_logical_slot_probes': 0}


def check(condition, detail):
    if not condition:
        raise AssertionError(detail)


def isolated(label, thunk, expected_signal=None):
    rd, wr = os.pipe()
    pid = os.fork()
    if pid == 0:
        os.close(rd)
        resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
        try:
            thunk()
        except BaseException as exc:
            os.write(wr, repr(exc).encode()[:3000])
            os._exit(1)
        os._exit(0)
    os.close(wr)
    _, status = os.waitpid(pid, 0)
    detail = os.read(rd, 4000).decode()
    os.close(rd)
    if expected_signal is None:
        check(os.WIFEXITED(status) and os.WEXITSTATUS(status) == 0,
              (label, 'unexpected child failure', status, detail))
    else:
        check(os.WIFSIGNALED(status) and os.WTERMSIG(status) == expected_signal,
              (label, 'negative control did not fault', status, detail))


def main(shared):
    lib = C.CDLL(str(shared))
    fn = {name: getattr(lib, 'kru_sci164_qr_' + name)
          for name in ['factor', 'solve', 'apply', 'thin_q']}
    fn['factor'].argtypes = [P,Z,Z,P,Z,P,Z,P,Z]
    fn['solve'].argtypes = [P,P,Z,Z,P,P,Z,P,Z]
    fn['apply'].argtypes = [P,P,Z,Z,P,C.c_int,P,Z,P,Z]
    fn['thin_q'].argtypes = [P,P,Z,Z,P,Z,P,Z]
    for f in fn.values(): f.restype = C.c_int

    # Fresh inaccessible mapping, rather than an arbitrary pointer that might
    # happen to be readable. Any premature input access must fault.
    libc = C.CDLL(None)
    libc.mmap.argtypes = [C.c_void_p,Z,C.c_int,C.c_int,C.c_int,C.c_long]
    libc.mmap.restype = C.c_void_p
    libc.munmap.argtypes = [C.c_void_p,Z]
    guard = libc.mmap(None, 4096, 0, 0x22, -1, 0)
    check(guard != C.c_void_p(-1).value, 'mmap')
    isolated('PROT_NONE negative control',
             lambda: C.c_uint64.from_address(guard).value,
             signal.SIGSEGV)
    out = np.full(64, 91.25)
    tauout = np.full(64, -92.5)
    work = np.full(64, 93.75)
    arrays = [out, tauout, work]
    gp = address(guard)
    base = {
        'factor': [gp,5,3,pointer(out),15,pointer(tauout),3,pointer(work),18],
        'solve': [gp,gp,5,3,gp,pointer(out),3,pointer(work),5],
        'apply': [gp,gp,5,3,gp,0,pointer(out),5,pointer(work),5],
        'thin_q': [gp,gp,5,3,pointer(out),15,pointer(work),15]}
    meta = {
        'factor': {'dims': (1,2), 'caps': [4,6,8], 'ptrs': [0,3,5,7]},
        'solve': {'dims': (2,3), 'caps': [6,8], 'ptrs': [0,1,4,5,7]},
        'apply': {'dims': (2,3), 'caps': [7,9], 'ptrs': [0,1,4,6,8]},
        'thin_q': {'dims': (2,3), 'caps': [5,7], 'ptrs': [0,1,4,6]}}

    def error(name, args, expected, tracked=arrays, fork=False, label=''):
        before = [x.tobytes() for x in tracked]
        def run():
            rc = fn[name](*args)
            check(rc == expected, (name, label, rc, expected))
            check([x.tobytes() for x in tracked] == before,
                  (name, label, 'input/output changed'))
        if fork: isolated(name + ': ' + label, run)
        else: run()

    # Product-overflow and addition-overflow are deliberately separate. The
    # addition cases have a representable product; the ordinary byte-bound
    # cases have representable multiplication AND addition.
    dimensions = [
        ('multiplication-overflow',1<<63,2,-1),
        ('addition-overflow-n1',MAX,1,-1),
        ('addition-overflow-n2',(1<<63)-1,2,-1),
        ('byte-bound-extra-tau-n1',LIMIT,1,-1),
        ('byte-bound-extra-tau-n3',(LIMIT-3)//3+1,3,-1),
        ('largest-valid-common-count-n1',LIMIT-1,1,-3),
        ('largest-valid-common-count-n3',(LIMIT-3)//3,3,-3)]
    for name, args in base.items():
        for label,m,n,expected in dimensions:
            z=args.copy();mi,ni=meta[name]['dims'];z[mi]=m;z[ni]=n
            error(name,z,expected,fork=True,label=label)
            report['validation_probes'].append([name,label,expected])
        # Every capacity, including the very last argument, must fail before
        # even the first protected input is scanned.
        for ci in meta[name]['caps']:
            for count in [LIMIT,LIMIT+1,MAX]:
                z=args.copy();z[ci]=count
                label=f'capacity-{ci}-{count}'
                error(name,z,-1,fork=True,label=label)
                report['validation_probes'].append([name,label,-1])
        # Aligned addresses that make end = pointer + bytes wrap. Test EVERY
        # span role, including read-only tau and b, with inaccessible peers.
        for pi in meta[name]['ptrs']:
            z=args.copy();z[pi]=address(MAX-7)
            label=f'end-wrap-pointer-{pi}'
            error(name,z,-1,fork=True,label=label)
            report['validation_probes'].append([name,label,-1])
    check(libc.munmap(C.c_void_p(guard),4096)==0,'munmap')

    mp.mp.dps = 180
    tiny = float(np.nextafter(0.,1.))
    maxfloat = float(np.finfo(float).max)
    seeds = [
        ('positive-beta-difference-overflow',[[1.2e308],[8e307]]),
        ('negative-beta-difference-overflow',[[-1.2e308],[8e307]]),
        ('negative-tail-extreme',[[1.2e308],[-8e307]]),
        ('mixed-column-extremes',[[1.2e308,1e-250],[8e307,-2e-250],[0.,3e-250]]),
        ('maximum-scalar',[[maxfloat]]),
        ('negative-maximum-scalar',[[-maxfloat]]),
        ('minimum-subnormal-scalar',[[tiny]]),
        ('negative-minimum-subnormal-scalar',[[-tiny]]),
        ('zero-head-minimum-subnormal',[[0.],[tiny]]),
        ('negative-zero-head',[[-0.],[1.]]),
        ('all-negative-zero',[[-0.],[-0.]]),
        ('cancellation-columns',[[1.,1.],[1.,-1.],[1.,1.],[-1.,1.],[2.,-2.]]),
        ('last-column-zero',[[3.,0.,0.],[-4.,2.,0.],[0.,-2.,0.],[1.,3.,0.]])]
    rng=np.random.default_rng(0x51524649)
    for exponent in [-1000,-600,-50,0,450,900]:
        seeds.append((f'power-of-two-{exponent}',np.ldexp(rng.uniform(-1.,1.,(7,4)),exponent)))

    def exact_matrix(a):
        return mp.matrix([[mp.mpf(float(x)) for x in row] for row in a])

    for label, values in seeds:
        a=np.array(values,dtype=np.float64,order='C');m,n=a.shape
        qr=np.full(m*n+2,21.);tau=np.full(n+2,22.);w=np.full(m*n+n+2,23.)
        original=a.tobytes()
        rc=fn['factor'](pointer(a),m,n,pointer(qr),len(qr),pointer(tau),len(tau),pointer(w),len(w))
        check(rc==0,(label,'factor',rc))
        check(original==a.tobytes(),(label,'input changed'))
        check(np.all(qr[m*n:]==21.) and np.all(tau[n:]==22.) and np.all(w[m*n+n:]==23.),(label,'tail'))
        compact=qr[:m*n].reshape(m,n)
        qfull=mp.eye(m)
        for k in range(n):
            v=mp.matrix([0 if i<k else 1 if i==k else mp.mpf(float(compact[i,k])) for i in range(m)])
            qfull=qfull*(mp.eye(m)-mp.mpf(float(tau[k]))*v*v.T)
        thin=qfull[:,:n]
        r=mp.matrix([[mp.mpf(float(compact[i,j])) if i<=j else 0 for j in range(n)] for i in range(n)])
        aa=exact_matrix(a);scale=max([abs(x) for x in aa]+[mp.mpf(1e-300)])
        abs_error=max(abs(x) for x in aa-thin*r)
        relative=abs_error/scale
        bound=mp.mpf('5e-13')+8*mp.mpf(tiny)/scale
        check(relative<bound,(label,'reconstruction',str(relative),str(bound)))
        orth=max(abs(x) for x in thin.T*thin-mp.eye(n))
        check(orth<mp.mpf('5e-13'),(label,'orthogonality',str(orth)))
        q=np.full(m*n+2,31.);qw=np.full(m*n+2,32.)
        check(fn['thin_q'](pointer(qr),pointer(tau),m,n,pointer(q),len(q),pointer(qw),len(qw))==0,(label,'thin_q'))
        qerr=max(abs(mp.mpf(float(q[i*n+j]))-thin[i,j]) for i in range(m) for j in range(n))
        check(qerr<mp.mpf('5e-13'),(label,'thin Q difference',str(qerr)))
        check(np.all(q[m*n:]==31.) and np.all(qw[m*n:]==32.),(label,'thin Q tail'))
        b=np.linspace(-.625,.875,m);out=np.full(m+2,41.);aw=np.full(m+2,42.)
        berr=mp.mpf(0)
        for trans in [0,1]:
            ref=(qfull.T if trans else qfull)*mp.matrix([mp.mpf(float(x)) for x in b])
            check(fn['apply'](pointer(qr),pointer(tau),m,n,pointer(b),trans,pointer(out),len(out),pointer(aw),len(aw))==0,(label,'apply'))
            err=max(abs(mp.mpf(float(out[i]))-ref[i]) for i in range(m))
            berr=max(berr,err)
            check(err<mp.mpf('2e-12'),(label,'apply difference',str(err)))
            check(np.all(out[m:]==41.) and np.all(aw[m:]==42.),(label,'apply tail'))
        report['numeric_probes'].append({'case':label,'shape':[m,n],
            'relative_reconstruction':float(relative),'orthogonality':float(orth),
            'thin_q_absolute_difference':float(qerr),'apply_absolute_difference':float(berr)})

    # Arithmetic failures at distinct algorithm stages must not partially
    # commit either factor output, a full vector, or a solved prefix.
    a=np.array([[1.,0.],[0.,maxfloat],[0.,maxfloat]])
    qr=np.full(6,51.);tau=np.full(2,52.);w=np.full(8,53.)
    error('factor',[pointer(a),3,2,pointer(qr),6,pointer(tau),2,pointer(w),8],-6,
          tracked=[a,qr,tau],label='second-column-norm-overflow')
    report['atomic_arithmetic_probes'].append(['factor','second-column-norm-overflow',-6])
    a=np.array([[1.,maxfloat],[1.,maxfloat],[1.,maxfloat]])
    error('factor',[pointer(a),3,2,pointer(qr),6,pointer(tau),2,pointer(w),8],-6,
          tracked=[a,qr,tau],label='trailing-dot-overflow')
    report['atomic_arithmetic_probes'].append(['factor','trailing-dot-overflow',-6])
    # Valid scalar compact QR: H = -1. An unscaled update overflows on MAX.
    sqr=np.array([-1.]);st=np.array([2.]);b=np.array([maxfloat])
    o=np.full(3,61.);ww=np.full(3,62.)
    for trans in [0,1]:
        error('apply',[pointer(sqr),pointer(st),1,1,pointer(b),trans,pointer(o),3,pointer(ww),3],-6,
              tracked=[sqr,st,b,o],label=f'scalar-reflector-{trans}')
        report['atomic_arithmetic_probes'].append(['apply',f'scalar-reflector-{trans}',-6])
    error('solve',[pointer(sqr),pointer(st),1,1,pointer(b),pointer(o),3,pointer(ww),3],-6,
          tracked=[sqr,st,b,o],label='reflector-overflow-before-backsolve')
    report['atomic_arithmetic_probes'].append(['solve','reflector-overflow-before-backsolve',-6])
    sqr[0]=-tiny;b[0]=1.
    error('solve',[pointer(sqr),pointer(st),1,1,pointer(b),pointer(o),3,pointer(ww),3],-6,
          tracked=[sqr,st,b,o],label='nonzero-diagonal-division-overflow')
    report['atomic_arithmetic_probes'].append(['solve','nonzero-diagonal-division-overflow',-6])
    b[0]=tiny
    check(fn['solve'](pointer(sqr),pointer(st),1,1,pointer(b),pointer(o),3,pointer(ww),3)==0,
          'tiny nonzero diagonal rejected')
    check(o[0]==1. and np.all(o[1:]==61.),'tiny nonzero solve result/tail')
    report['atomic_arithmetic_probes'].append(['solve','nonzero-subnormal-diagonal-success',0])

    # Scan every logical input slot, even mathematically unused upper storage,
    # tau=0 reflector tails, and b entries past the solved prefix. Use a signaling
    # NaN bit pattern to check preservation of payloads as well as values.
    qr=np.array([[1.,2.],[0.,3.],[0.,0.]]);tau=np.zeros(2);b=np.array([1.,2.,3.])
    out=np.full(9,71.);work=np.full(12,72.)
    calls={
        'solve':[pointer(qr),pointer(tau),3,2,pointer(b),pointer(out),9,pointer(work),12],
        'apply':[pointer(qr),pointer(tau),3,2,pointer(b),0,pointer(out),9,pointer(work),12],
        'thin_q':[pointer(qr),pointer(tau),3,2,pointer(out),9,pointer(work),12]}
    for name,args in calls.items():
        for target in [qr,tau]+([] if name=='thin_q' else [b]):
            bits=target.view(np.uint64).reshape(-1)
            for index in range(bits.size):
                saved=int(bits[index]);bits[index]=0x7ff0000000000042
                error(name,args,-4,tracked=[qr,tau,b,out],label=f'all-input-slot-{index}')
                bits[index]=saved
                report['nonfinite_logical_slot_probes']+=1


raw=bytes.fromhex((ROOT/'runtime/science164/libkru_science164.o.hex').read_text())
check(hashlib.sha256(raw).hexdigest()==PIN,'wrong pinned object')
report['assembly_sha256']=hashlib.sha256((ROOT/'runtime/science164/kru_science164.S').read_bytes()).hexdigest()
report['header_sha256']=hashlib.sha256((ROOT/'include/kru_science164.h').read_bytes()).hexdigest()
with tempfile.TemporaryDirectory(prefix='independent-',dir=HERE) as tmp:
    obj=Path(tmp)/'qr.o';shared=Path(tmp)/'qr.so';obj.write_bytes(raw)
    subprocess.run(['ld','-shared','-z','noexecstack','-o',str(shared),str(obj)],check=True)
    main(shared)
report['summary']={'validation_probes':len(report['validation_probes']),
                   'numeric_matrices':len(report['numeric_probes']),
                   'atomic_arithmetic_probes':len(report['atomic_arithmetic_probes']),
                   'nonfinite_logical_slot_probes':report['nonfinite_logical_slot_probes'],
                   'guard_negative_controls':1,'unresolved_findings':[]}
(HERE/'results.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report['summary'],indent=2))
