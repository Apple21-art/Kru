#!/usr/bin/env python3
"""Paired native generated-program timings; Python is benchmark-only.

Source builds happen through the freestanding assembly compiler, never Python.
Provide --old PATH for reproducible R233 comparison outside the kit.
"""
from pathlib import Path
import argparse
import json
import os
import statistics
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]


def programs():
    many='fn main()->i32 {let n:i32=32768;var x:i32=7;\n'
    for i in range(40):
        many+=f'var i{i}:i32=0;while i{i}<n {{x=(x*5+13)<<4;x=x^i{i};i{i}+=1;}}\n'
    many+='ret x;}\n'
    wide=('fn main()->i32 {let n:i32=1000000;var x:i32=7;var i:i32=0;'
          'while i<n {'+'x=(x*5+13)<<4;'*4+'i+=1;}ret x;}')
    simd=('fn main()->i32 {let a:buffer=buf(1048589);let n:i32=1048589;'
          'for i in 0..n {a[i]=113;}var s:i32=0;'
          'for j in 0..n {s+=a[j];}ret s;}')
    return {'40_scalar_loops':many,'large_scalar_body':wide,'simd_fill_and_sum':simd}


def compile_src(compiler, src, out, flags):
    p=subprocess.run([str(compiler),str(src),str(out),'--ssa-cfg','--baseline',*flags],
                     capture_output=True,timeout=20)
    if p.returncode: raise RuntimeError((compiler,src,flags,p.stderr))


def measure(exe, runs, warmups, cpu=None):
    command=[str(exe)]
    if cpu is not None:
        command=['taskset','-c',str(cpu),str(exe)]
    times=[]
    for j in range(warmups+runs):
        start=time.perf_counter_ns()
        p=subprocess.run(command,timeout=20,capture_output=True)
        elapsed=(time.perf_counter_ns()-start)/1_000_000
        if j>=warmups: times.append(elapsed)
        yield (p.returncode,p.stdout,p.stderr), (None if j<warmups else elapsed)


def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--old',type=Path,help='R233 wide compiler path (optional)')
    ap.add_argument('--runs',type=int,default=30)
    ap.add_argument('--warmups',type=int,default=5)
    ap.add_argument('--output',type=Path,default=ROOT/'benchmarks/r234/results.json')
    args=ap.parse_args()
    cpu=sorted(os.sched_getaffinity(0))[0] if shutil_which('taskset') else None
    outputs={}
    with tempfile.TemporaryDirectory(prefix='kru-r234-bench-') as td:
        t=Path(td)
        for name,src_code in programs().items():
            src=t/(name+'.kru');src.write_text(src_code)
            bins={}
            for mode,cc,flags in [
                ('R234_balanced',ROOT/'kru-wide180',()),
                ('R234_aggressive',ROOT/'kru-wide180',('--aggressive-loops',)),
                ('R234_scalar',ROOT/'kru-wide180',('--scalar-loops',)),
                ('R233',args.old,())]:
                if cc is None:continue
                exe=t/(name+'-'+mode+'.elf')
                compile_src(cc,src,exe,flags)
                bins[mode]=exe
            reference=None
            for mode,exe in bins.items():
                result=subprocess.run([str(exe)],capture_output=True,timeout=20)
                observed=(result.returncode,result.stdout,result.stderr)
                if reference is None:reference=observed
                assert observed==reference,(name,mode,observed,reference)
            if 'R233' in bins:
                assert bins['R233'].read_bytes()==bins['R234_aggressive'].read_bytes(), \
                       (name,'R233 binary exact parity')
            # Interleave per-sample timings rather than collecting separate
            # batches. This reduces (but does not remove) host noise.
            stamps={k:[] for k in bins}
            for n in range(args.warmups+args.runs):
                order=list(bins)
                if n&1:order.reverse()
                for mode in order:
                    exe=bins[mode]
                    cmd=['taskset','-c',str(cpu),str(exe)] if cpu is not None else [str(exe)]
                    start=time.perf_counter_ns()
                    p=subprocess.run(cmd,capture_output=True,timeout=20)
                    dt=(time.perf_counter_ns()-start)/1e6
                    assert (p.returncode,p.stdout,p.stderr)==reference
                    if n>=args.warmups:stamps[mode].append(dt)
            stats={}
            for mode,values in stamps.items():
                values.sort()
                stats[mode]={
                    'median_ms':round(statistics.median(values),4),
                    'p95_ms':round(values[min(len(values)-1,int(.95*len(values)))],4),
                    'generated_elf_bytes':bins[mode].stat().st_size,
                    'samples_ms':[round(x,5) for x in values]}
            outputs[name]=stats
            print(name,[(m, data['median_ms'],data['generated_elf_bytes']) for m,data in stats.items()])
        args.output.parent.mkdir(parents=True,exist_ok=True)
        args.output.write_text(json.dumps({
            'cpu_affinity':cpu,'runs':args.runs,'warmups':args.warmups,
            'clock':'perf_counter_ns host process wall time, includes startup',
            'host':'AMD EPYC 9V74 virtual environment',
            'workloads':outputs},indent=2)+'\n')


def shutil_which(x):
    import shutil
    return shutil.which(x)

if __name__=='__main__':main()
