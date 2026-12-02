#!/usr/bin/env python3
"""Measure native complex entrypoints and check exact R165 result bits."""
from pathlib import Path
import argparse
import ctypes as C
import importlib.util
import json
import math
import os
import random
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'tests/r165'))
from complex_support import NativeComplex, PAIR_OPS, U, bits, value

spec = importlib.util.spec_from_file_location('reference', ROOT/'tests/r164/complex_bench.py')
reference = importlib.util.module_from_spec(spec)
spec.loader.exec_module(reference)
FLAGS = ['-O3', '-march=native', '-fno-fast-math', '-ffp-contract=off']
ORDINARY = tuple(map(bits, (1.234567890123, 2.345678901234, 3.456789012345, -4.567890123456)))
CANCELLING = tuple(map(bits, (1.0000000000000002, 1., 1., 1.0000000000000002)))
WIDE = tuple(map(bits, (1e280, 1e-275, 1e-265, -1e270)))


def corpus():
    rng = random.Random(0x166C0DE)
    def raw(exp):
        return (rng.randrange(2)<<63) | (exp<<52) | rng.getrandbits(52)
    edges = (0, 1, 894, 895, 896, 897, 1022, 1023, 1150, 1151, 1152, 1153, 2046, 2047)
    yield ORDINARY
    yield CANCELLING
    yield WIDE
    for _ in range(16000):
        yield tuple(raw(rng.randrange(896,1152)) for _ in range(4))
    for _ in range(3000):
        yield tuple(raw(rng.choice(edges)) for _ in range(4))
    for _ in range(1000):
        a,b = raw(rng.randrange(896,1152)),raw(rng.randrange(896,1152))
        yield a,b,b,a
        yield a,b,b^1,a
    for _ in range(1000):
        a,b = raw(rng.randrange(896,1152)),raw(rng.randrange(896,1152))
        yield a,b,a,b


def measure(kernels, invoke, iterations, repeats):
    timings = {name:[] for name in kernels}
    for address in kernels.values():
        invoke(address, 1)
    for repeat in range(repeats):
        names = list(kernels)
        names = names[repeat%len(names):] + names[:repeat%len(names)]
        if (repeat//len(names))%2:
            names.reverse()
        for name in names:
            start = time.perf_counter_ns()
            invoke(kernels[name], iterations)
            timings[name].append((time.perf_counter_ns()-start)/iterations)
    return {'samples_ns':timings,'median_ns':{name:statistics.median(xs) for name,xs in timings.items()}}


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--baseline', type=Path, default=ROOT.parent/'Kru-R165')
    p.add_argument('--iterations', type=int, default=250000)
    p.add_argument('--repeats', type=int, default=7)
    p.add_argument('--gate', action='store_true')
    p.add_argument('--correctness-only', action='store_true')
    p.add_argument('--output', type=Path, default=ROOT/'docs/evidence/r166/complex/comparison.json')
    a = p.parse_args()
    assert a.baseline.resolve()!=ROOT and a.iterations>0 and a.repeats>0
    report={'cpu':next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),
            'affinity':sorted(os.sched_getaffinity(0)),'reference_flags':FLAGS,'operations':{},
            'iterations':a.iterations,'repeats':a.repeats}
    cases=list(corpus())
    with tempfile.TemporaryDirectory(prefix='kru-complex166-') as td:
        src, so=Path(td)/'peer.c',Path(td)/'peer.so'
        src.write_text(reference.REFERENCE)
        subprocess.run(['cc',*FLAGS,'-shared','-fPIC',src,'-lm','-o',so],check=True)
        lib=C.CDLL(str(so))
        if not a.correctness_only:
            bridge=Path(td)/'batch.so'
            subprocess.run(['cc','-shared','-fPIC',ROOT/'tests/r166/complex_batch.S','-o',bridge],check=True)
            observer=C.CDLL(str(bridge))
            batch=observer.complex166_batch
            batch.argtypes=[C.c_void_p,C.POINTER(U),U]
            batch.restype=U
            batch_inputs=(U*1024)(*(part for row in cases[3:259] for part in row))
        for op in ('mul','div','norm'):
            with NativeComplex(op) as new, NativeComplex(op,root=a.baseline) as old:
                worst_ulp=0
                for values in cases:
                    got,want=new.raw(*values),old.raw(*values)
                    if op in PAIR_OPS:
                        assert got==want,(op,tuple(map(hex,values)),got,want)
                    else:
                        x,y=map(value,values[:2])
                        if not (math.isfinite(x) and math.isfinite(y)):
                            assert got==0x7ff8000000000000,(op,values,got)
                            continue
                        expected=math.hypot(x,y)
                        assert math.isinf(value(got))==math.isinf(expected),(op,values,got,expected)
                        ulp=abs(got-bits(expected))
                        assert ulp<=2,(op,values,got,expected,ulp)
                        worst_ulp=max(worst_ulp,ulp)
                row={'cases':len(cases),'elf_bytes':{'r165':len(old.blob),'r166':len(new.blob)}}
                if op in PAIR_OPS:
                    row['exact_r165_cases']=len(cases)
                else:
                    row['worst_observed_hypot_ulp']=worst_ulp
                if not a.correctness_only:
                    addresses={'r165':old.kernel_address,'r165_aa':old.kernel_address,
                               'r166':new.kernel_address,'c11':C.cast(getattr(lib,'ref_'+op),C.c_void_p).value}
                    for name,values in [('ordinary',ORDINARY),('cancellation',CANCELLING),('wide',WIDE)]:
                        for fn in (new,old):
                            inputs,output=(U*4)(*values),(U*2)()
                            fn.call(fn.kernel_address,inputs,output)
                            assert (tuple(output) if op in PAIR_OPS else output[0])==fn.raw(*values)
                        inputs,output=(U*4)(*values),(U*2)()
                        row[name]=measure(addresses,lambda addr,n:new.bench(addr,inputs,n,output),a.iterations,a.repeats)
                    rounds=max(1,a.iterations//256)
                    stream=measure(addresses,lambda addr,n:batch(addr,batch_inputs,n),rounds,a.repeats)
                    stream['median_ns']={name:ns/256 for name,ns in stream['median_ns'].items()}
                    stream['samples_ns']={name:[ns/256 for ns in values] for name,values in stream['samples_ns'].items()}
                    row['varied_bounded']=stream
                report['operations'][op]=row
    a.output.parent.mkdir(parents=True,exist_ok=True)
    a.output.write_text(json.dumps(report,indent=2)+'\n')
    for op,row in report['operations'].items():
        print(op,row['cases'],row.get('worst_observed_hypot_ulp','bit-identical'),row.get('ordinary',{}).get('median_ns'))
    if a.gate:
        for op,row in report['operations'].items():
            m=row['ordinary']['median_ns']
            budget=.4 if op=='norm' else .8
            assert m['r166'] < budget*min(m['r165'],m['r165_aa']), (op,'ordinary latency budget',m)


if __name__=='__main__':
    main()
