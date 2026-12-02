#!/usr/bin/env python3
"""Paired R230->R231 CLI and generated native ELF measurements.

Requires --old pointing to the unmodified R230 wide executable (not a checksum
from a previous build). Samples use the same CPU, fixtures and ELF launches.
The optional --output path emits the raw samples and environment metadata.
"""
import argparse
import json
import os
from pathlib import Path
import platform
import statistics
import subprocess
import tempfile
import time

root = Path(__file__).resolve().parents[2]
fixtures = [root / 'benchmarks/r231' / n for n in
            ('three_byte_loops.kru','dual_scalar_loops.kru')]

def percentile(xs,q):
    values=sorted(xs)
    return values[max(0,min(len(values)-1,int((len(values)-1)*q+0.5)))]

def launch(command):
    t=time.perf_counter_ns()
    result=subprocess.run(command,stdout=subprocess.PIPE,stderr=subprocess.PIPE, timeout=30)
    return ((time.perf_counter_ns()-t)/1e6, result.returncode, result.stdout, result.stderr)

def paired(old,new,n,warmup,source):
    with tempfile.TemporaryDirectory() as d:
        paths=[Path(d)/'r230.elf',Path(d)/'r231.elf']
        build={}
        for compiler,path in zip((old,new),paths):
            elapsed=[]
            for _ in range(max(3,warmup)):
                path.unlink(missing_ok=True)  # compiler publishes with O_EXCL
                sample=launch([compiler,source,path,'--ssa-cfg'])
                assert sample[1]==0, (compiler,sample)
            for _ in range(n):
                path.unlink(missing_ok=True)
                sample=launch([compiler,source,path,'--ssa-cfg'])
                assert sample[1]==0, (compiler,sample)
                elapsed.append(sample[0])
            build[str(compiler)]={'samples_ms':elapsed,'elf_bytes':path.stat().st_size}
        run={str(path):[] for path in paths}
        for _ in range(warmup):
            for path in paths: launch([path])
        for i in range(n):
            for path in paths if i%2==0 else reversed(paths):
                sample=launch([path])
                # Arbitrary exit values are normal: only equality is asserted.
                run[str(path)].append(sample)
        for a,b in zip(run[str(paths[0])],run[str(paths[1])]):
            assert a[1:]==b[1:], (a,b)
        elapsed=[[r[0] for r in run[str(path)]] for path in paths]
        return dict(workload=source.name,
                    r230_compile_ms=build[str(old)]['samples_ms'],
                    r231_compile_ms=build[str(new)]['samples_ms'],
                    r230_run_ms=elapsed[0],r231_run_ms=elapsed[1],
                    r230_elf_bytes=paths[0].stat().st_size,
                    r231_elf_bytes=paths[1].stat().st_size,
                    exit_code=run[str(paths[0])][0][1])

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--old',required=True,type=Path)
    p.add_argument('--new',type=Path,default=root/'kru-wide180')
    p.add_argument('--samples',type=int,default=30)
    p.add_argument('--warmup',type=int,default=5)
    p.add_argument('--output',type=Path)
    args=p.parse_args()
    old,new=args.old.resolve(),args.new.resolve()
    assert args.samples>=3 and args.warmup>=0
    orig_affinity=None
    if hasattr(os,'sched_getaffinity'):
        orig_affinity=os.sched_getaffinity(0)
        os.sched_setaffinity(0,{min(orig_affinity)})
    try:
        results=[paired(old,new,args.samples,args.warmup,src) for src in fixtures]
    finally:
        if orig_affinity is not None: os.sched_setaffinity(0,orig_affinity)
    metadata=dict(platform=platform.platform(),machine=platform.machine(),
                  cpu_name=next((line.split(':',1)[1].strip() for line in
                                 Path('/proc/cpuinfo').read_text().splitlines()
                                 if line.lower().startswith('model name')),None),
                  old_binary=str(old),new_binary=str(new),samples=args.samples,
                  warmup=args.warmup,results=results)
    for row in results:
        print(row['workload'])
        for prefix in ('compile','run'):
            a,b=(row[f'r230_{prefix}_ms'],row[f'r231_{prefix}_ms'])
            print(f'  {prefix} p50 R230={statistics.median(a):.3f}ms '
                  f'R231={statistics.median(b):.3f}ms '
                  f'ratio={statistics.median(a)/statistics.median(b):.2f}x; '
                  f'p95={percentile(a,.95):.3f}/{percentile(b,.95):.3f}ms')
        print('  ELF bytes',row['r230_elf_bytes'],row['r231_elf_bytes'],
              'exit',row['exit_code'])
    if args.output:
        args.output.write_text(json.dumps(metadata,indent=2)+'\n')

if __name__=='__main__':main()
