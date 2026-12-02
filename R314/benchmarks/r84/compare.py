#!/usr/bin/env python3
"""R83/R84 native strength-reduction paired runtime benchmark (development only).

Uses an independently compiled C repeat harness to avoid Python call overhead.
No C compiler enters the Kru production/native-bootstrap toolchain.
"""
import argparse
import ctypes as C
import hashlib
import json
from pathlib import Path
import platform
import random
import statistics
import subprocess
import sys
import tempfile
import time

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r84'))
from arena_oracle import function_source,load,OLD,NEW
sys.path.insert(0,str(ROOT/'tests/r82'))
from cfg_oracle import stage
FRONT=ROOT/'compiler/prebuilt/kru-source37.elf'
MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'


def interval(samples, rng):
    data=sorted(statistics.median(rng.choices(samples,k=len(samples))) for _ in range(1000))
    return [data[24],data[974]]


def main():
    p=argparse.ArgumentParser();p.add_argument('--trials',type=int,default=21);args=p.parse_args()
    if args.trials<10:raise SystemExit('at least 10 trials')
    rng=random.Random(84412)
    result={'revision':'R84','baseline':'R83','host':platform.platform(),
      'cpu':next((line.split(':',1)[1].strip() for line in Path('/proc/cpuinfo').read_text().splitlines() if line.startswith('model name')), 'unknown'),
      'trials':args.trials,'warmups':2,'randomized_interleaved_order':True,
      'metric':'native nanoseconds/call including indirect-call C harness',
      'caution':'shared-host scheduling, call overhead, execution-layout noise; no universal speed claim',
      'sha256':{'R83':hashlib.sha256(OLD.read_bytes()).hexdigest(), 'R84':hashlib.sha256(NEW.read_bytes()).hexdigest()},'results':[]}
    with tempfile.TemporaryDirectory(prefix='kru-r84-bench-') as d:
        d=Path(d)
        harness=d/'native.c'
        harness.write_text('#include <stdint.h>\ntypedef uint64_t(*F)(int32_t,uint64_t);\nuint64_t run(F f,int32_t c,uint64_t x,uint64_t n){uint64_t sum=0;for(uint64_t i=0;i<n;i++)sum+=f(c,x+i);return sum;}\n')
        subprocess.run(['cc','-O2','-shared','-fPIC',str(harness),'-o',str(d/'native.so')],check=True)
        lib=C.CDLL(str(d/'native.so'))
        fun=lib.run;fun.restype=C.c_uint64;fun.argtypes=[C.c_void_p,C.c_int32,C.c_uint64,C.c_uint64]
        for shape in ('literal','two','after_branch','loop'):
            src,_,_=function_source('u64',shape)
            typed=stage(FRONT,src.encode(),'--typed')
            images={}
            for key,stage_image in [('R83',OLD),('R84',NEW)]:
                first=stage(stage_image,typed,*(['--experimental-growth'] if key=='R84' else []))
                images[key]=stage(MACHINE,stage(stage_image,first))
            mapping={key:load(value,'u64') for key,value in images.items()}
            c,x,n=9,41,1048576
            sum_x=n*x+n*(n-1)//2
            expected={'literal':3*sum_x,'two':9*sum_x,'after_branch':3*sum_x+n,'loop':27*sum_x}[shape] & ((1<<64)-1)
            samples={key:[] for key in mapping}
            for trial in range(args.trials+2):
                order=list(mapping);rng.shuffle(order)
                for key in order:
                    begin=time.perf_counter_ns()
                    checksum=fun(mapping[key][1],c,x,n)
                    elapsed=time.perf_counter_ns()-begin
                    assert checksum==expected,(shape,key,checksum,expected)
                    if trial>=2:samples[key].append(elapsed/n)
            ratios=[b/a for a,b in zip(samples['R83'],samples['R84'])]
            row={'shape':shape,'samples_ns_per_call':samples,'calls_per_trial':n,
                 'elf_bytes':{key:len(value) for key,value in images.items()},
                 'median_ns_per_call':{key:statistics.median(values) for key,values in samples.items()},
                 'paired_R84_over_R83_median':statistics.median(ratios),
                 'paired_ratio_median_bootstrap_95pct':interval(ratios,rng)}
            result['results'].append(row)
            print('PASS',shape,'R83',round(row['median_ns_per_call']['R83'],3),'ns','R84',round(row['median_ns_per_call']['R84'],3),'ns','paired',round(row['paired_R84_over_R83_median'],3),flush=True)
    path=ROOT/'docs/verification/r84/benchmark.json';path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(result,indent=2)+'\n')
    print('Wrote',path)

if __name__=='__main__':main()
