#!/usr/bin/env python3
"""Paired end-to-end R241/R242 compilation times and sampled peak RSS.
Python is benchmark infrastructure, not part of the native compiler.
"""
from pathlib import Path
import json, os, random, statistics, subprocess, tempfile, time, platform
ROOT=Path(__file__).resolve().parents[2]
NEW=ROOT/'kru-wide180'
OLD=ROOT/'tests/r242/r241-reference'
OUT=ROOT/'benchmarks/r242/results.json'

def run(*a):
    return subprocess.run(list(map(str,a)),cwd=ROOT,capture_output=True,timeout=35)

def many(n):
    return 'fn main()->i32 {ret f%d(2);}\n'%(n-1)+''.join('fn f%d(x:i32)->i32 {ret x+%d;}\n'%(i,i%5+1) for i in range(n))

def main():
    aff=os.sched_getaffinity(0) if hasattr(os,'sched_getaffinity') else None
    cpu=min(aff) if aff else None
    if cpu is not None:
        try:os.sched_setaffinity(0,{cpu})
        except OSError:cpu=None
    specimens={'tiny':'fn main()->i32 {ret 17;}\n',
               '1500-assign':'fn main()->i32 {var x:i32=0;\n'+'x=x+1;\n'*1500+'ret x;}\n',
               '5300-assign':'fn main()->i32 {var x:i32=0;\n'+'x=x+1;\n'*5300+'ret x;}\n',
               '501-functions':many(500)}
    rng=random.Random(242)
    report={'environment':{'arch':platform.machine(),'cpu_affinity':cpu,'sample_count':40,'warmup_count':4,'measurement':'compiler process launch + code generation + file close, no generated executable execution'},'cases':{}}
    with tempfile.TemporaryDirectory(prefix='kru-r242-bench-') as td:
        tmp=Path(td)
        for name,source in specimens.items():
            src=tmp/(name+'.kru');src.write_text(source)
            samples={'R241':[],'R242':[]}
            variants=[('R241',OLD),('R242',NEW)]
            for j in range(4):
                for k,binary in variants:
                    dest=tmp/f'{name}.{k}.warm.elf'; dest.unlink(missing_ok=True)
                    r=run(binary,src,dest)
                    if r.returncode:raise RuntimeError((name,k,r.stderr[-1000:]))
            for i in range(40):
                order=variants.copy();rng.shuffle(order)
                for key,binary in order:
                    dest=tmp/f'{name}.{key}.{i}.elf'
                    begin=time.perf_counter_ns()
                    r=run(binary,src,dest)
                    end=time.perf_counter_ns()
                    if r.returncode:raise RuntimeError((name,key,i,r.stderr[-1000:]))
                    samples[key].append((end-begin)/1e6)
                    dest.unlink()
            row={'source_bytes':len(source.encode()),'samples_ms':samples}
            row['median_ms']={k:round(statistics.median(v),4) for k,v in samples.items()}
            row['min_ms']={k:round(min(v),4) for k,v in samples.items()}
            row['max_ms']={k:round(max(v),4) for k,v in samples.items()}
            for k,binary in variants:
                dest=tmp/f'{name}.{k}.rss.elf'
                log=tmp/f'{name}.{k}.rss.log'
                q=run('/usr/bin/time','-f','%M','-o',log,binary,src,dest)
                if q.returncode:raise RuntimeError((name,k,q.stderr[-1000:]))
                row.setdefault('sample_peak_rss_kib',{})[k]=int(log.read_text().strip())
                row.setdefault('generated_elf_bytes',{})[k]=dest.stat().st_size
            report['cases'][name]=row
            print(name, row['median_ms'], 'RSS KiB:',row['sample_peak_rss_kib'], 'ELF:',row['generated_elf_bytes'],flush=True)
    OUT.write_text(json.dumps(report,indent=2)+'\n')
    print('Wrote',OUT)
if __name__=='__main__':main()
