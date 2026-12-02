#!/usr/bin/env python3
"""Fixed-shape paired descriptive timings, all losses and A/A retained.

CPU affinity is supplied by the invoking taskset. Cholesky uses direct C ABI
batches against SciPy's actual LAPACK, with matched checked wrappers. FFT is
explicitly Python end-to-end against numpy.fft; it is not a kernel comparison.
"""
import argparse
import contextlib
import ctypes as C
import io
import json
import os
from pathlib import Path
import platform
import statistics
import subprocess
import tempfile
import time

import numpy as np
import scipy
import scipy.linalg
import threadpoolctl
import test_science as t

ROOT=t.ROOT

def elapsed(fn,repetitions):
    start=time.perf_counter_ns();fn(repetitions);return time.perf_counter_ns()-start

def calibrate(fn):
    repetitions=1
    while True:
        duration=elapsed(fn,repetitions)
        if duration>=5_000_000:return repetitions
        repetitions=max(repetitions+1,min(repetitions*8,int(repetitions*5_000_000/max(duration,1))))

def measured_pair(a,b,repetitions_a,repetitions_b,reverse):
    if reverse:
        tb=elapsed(b,repetitions_b)/repetitions_b;ta=elapsed(a,repetitions_a)/repetitions_a
    else:
        ta=elapsed(a,repetitions_a)/repetitions_a;tb=elapsed(b,repetitions_b)/repetitions_b
    return ta,tb

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--output',required=True);opts=parser.parse_args()
    output=Path(opts.output);output.mkdir(parents=True,exist_ok=True)
    pools=threadpoolctl.threadpool_info()
    scipy_blas=next(p['filepath'] for p in pools if '/scipy.libs/' in p['filepath'])
    with tempfile.TemporaryDirectory(prefix='science160-bench-') as td:
        td=Path(td);obj=td/'science160.o';shared=td/'science160-bench.so'
        obj.write_bytes(bytes.fromhex((ROOT/'runtime/science160/libkru_science160.o.hex').read_text()))
        subprocess.run(['gcc','-O2','-std=c11','-fPIC','-shared','-ffp-contract=off',
                        '-mno-avx','-mno-fma','-fno-builtin',str(ROOT/'tests/r160/science_bench_peer.c'),
                        str(obj),scipy_blas,'-Wl,-rpath,'+str(Path(scipy_blas).parent),
                        '-o',str(shared)],check=True)
        lib=t.load_library(shared);t.LIB=lib
        chol=lib.science_bench_cholesky_batch
        chol.argtypes=[C.c_int,t.P,t.Z,t.P,t.P,t.Z];chol.restype=C.c_int
        raw=[]
        with threadpoolctl.threadpool_limits(limits=1):
            for seed in [16001,16002,16003]:
                rng=np.random.default_rng(seed)
                for n in [4,16,64,128]:
                    m=t.arr(rng.normal(size=(n,n)));a=t.arr(m@m.T+np.eye(n))
                    out=t.arr(np.zeros((n,n)));work=t.arr(np.zeros((n,n)))
                    def batch(peer,reps):
                        status=chol(peer,t.ptr(a),n,t.ptr(out),t.ptr(work),reps)
                        if status:raise AssertionError(status)
                    batch(0,1);np.testing.assert_allclose(out,np.linalg.cholesky(a),rtol=2e-12,atol=2e-12)
                    batch(1,1);np.testing.assert_allclose(out,np.linalg.cholesky(a),rtol=2e-12,atol=2e-12)
                    native=lambda reps:batch(0,reps)
                    peer=lambda reps:batch(1,reps)
                    rn,rp=calibrate(native),calibrate(peer)
                    for trial in range(3):
                        a_ns,b_ns=measured_pair(native,peer,rn,rp,(seed+trial)%2)
                        raw.append(dict(workload='cholesky_checked_direct_abi',size=n,seed=seed,trial=trial,
                                        native_repetitions=rn,peer_repetitions=rp,native_ns=a_ns,peer_ns=b_ns,
                                        native_over_peer=a_ns/b_ns))
                        aa,ab=measured_pair(native,native,rn,rn,(seed+trial)%2)
                        raw.append(dict(workload='cholesky_native_AA',size=n,seed=seed,trial=trial,
                                        native_repetitions=rn,peer_repetitions=rn,native_ns=aa,peer_ns=ab,
                                        native_over_peer=aa/ab))
                for n in [16,256,4096]:
                    original=t.arr(rng.normal(size=2*n));data=original.copy();work=t.arr(np.zeros(2*n))
                    tw=t.arr(np.zeros(n));assert t.f('fft_twiddles',n,t.ptr(tw),n)==0
                    numpy_out=np.zeros(n,dtype=np.complex128)
                    # Pointers are prepared once; each measured invocation still
                    # includes a Python/ctypes boundary and native status check.
                    dp,tp,wp=t.ptr(data),t.ptr(tw),t.ptr(work)
                    def native(reps):
                        for _ in range(reps):
                            np.copyto(data,original)
                            status=t.f('fft',dp,n,tp,n,0,wp,2*n)
                            if status:raise AssertionError(status)
                    def peer(reps):
                        for _ in range(reps):np.fft.fft(original.view(np.complex128),out=numpy_out)
                    native(1);peer(1)
                    np.testing.assert_allclose(data.view(np.complex128),numpy_out,rtol=3e-12,atol=4e-12)
                    rn,rp=calibrate(native),calibrate(peer)
                    for trial in range(3):
                        a_ns,b_ns=measured_pair(native,peer,rn,rp,(seed+trial)%2)
                        raw.append(dict(workload='fft_python_end_to_end',size=n,seed=seed,trial=trial,
                                        native_repetitions=rn,peer_repetitions=rp,native_ns=a_ns,peer_ns=b_ns,
                                        native_over_peer=a_ns/b_ns))
                        aa,ab=measured_pair(native,native,rn,rn,(seed+trial)%2)
                        raw.append(dict(workload='fft_native_AA',size=n,seed=seed,trial=trial,
                                        native_repetitions=rn,peer_repetitions=rn,native_ns=aa,peer_ns=ab,
                                        native_over_peer=aa/ab))
        buf=io.StringIO()
        with contextlib.redirect_stdout(buf):np.show_config()
        metadata=dict(date_utc=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime()),
                      platform=platform.platform(),python=platform.python_version(),numpy=np.__version__,
                      scipy=scipy.__version__,affinity=sorted(os.sched_getaffinity(0)),threads=1,
                      cpu=next((s.split(':',1)[1].strip() for s in Path('/proc/cpuinfo').read_text().splitlines() if s.startswith('model name')),'unknown'),
                      threadpools=pools,numpy_config=buf.getvalue(),seeds=[16001,16002,16003],trials=3,
                      calibration_target_ms=5,native_object=json.loads((ROOT/'runtime/science160/manifest.json').read_text()),
                      cholesky='Direct C ABI batched calls. Both check spans, alias, finite/symmetry, copy to workspace, zero upper and commit. SciPy OpenBLAS LAPACK scipy_dpotrf_ called with U; identical row-major result. Compiler-originated peer wrapper; production object used for Kru.',
                      fft='Python end-to-end only. Native includes numpy.copyto reset, ctypes call, status, internal validation/copy/commit. NumPy uses pocketfft with preallocated out; no matching finite checks. Twiddle generation excluded. No FFT kernel-speed claim.')
        summary=[]
        for workload,size in sorted({(r['workload'],r['size']) for r in raw}):
            records=[r for r in raw if r['workload']==workload and r['size']==size]
            summary.append(dict(workload=workload,size=size,observations=len(records),
                                median_native_ns=statistics.median(r['native_ns'] for r in records),
                                median_peer_ns=statistics.median(r['peer_ns'] for r in records),
                                median_native_over_peer=statistics.median(r['native_over_peer'] for r in records),
                                min_ratio=min(r['native_over_peer'] for r in records),
                                max_ratio=max(r['native_over_peer'] for r in records)))
        (output/'benchmark-raw.json').write_text(json.dumps(raw,indent=2)+'\n')
        (output/'benchmark-metadata.json').write_text(json.dumps(metadata,indent=2)+'\n')
        (output/'benchmark-summary.json').write_text(json.dumps(summary,indent=2)+'\n')
        for s in summary:print(json.dumps(s))

if __name__=='__main__':main()
