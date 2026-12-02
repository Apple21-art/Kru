#!/usr/bin/env python3
"""Paired generated-ELF bulk transfer measurements; includes process startup."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess,statistics,csv,os,sys
ROOT=Path(__file__).resolve().parents[2];KRU=ROOT/'kru'
OUT=ROOT/'benchmarks/r256/bulk_timings.csv'
def run(cmd,**kw):return subprocess.run(list(map(str,cmd)),cwd=ROOT,check=True,capture_output=True,input=b'',**kw)
def one(d,kind,extent,rep,mode):
    if kind=='fill':
        stmts=f'own b:buffer=buf({extent});'+''.join(f'let f{i}:i32=fillbuf(b,{(i*31)%256},{extent});' for i in range(rep))
    else:
        stmts=f'own a:buffer=buf({extent});own b:buffer=buf({extent});'+f'let init:i32=fillbuf(a,42,{extent});'+''.join(f'let c{i}:i32=copybuf(b,a,{extent});' for i in range(rep))
    src=d/(f'{kind}.{extent}.{rep}.kru');src.write_text('fn main()->i32 {'+stmts+'ret 0;}')
    elf=d/(f'{kind}.{extent}.{rep}.{mode}.elf')
    cmd=[KRU,'ssa-wide-native',src,elf]
    if mode=='baseline':cmd.append('--baseline')
    run(cmd)
    return elf

def bench():
    rows=[]
    with TemporaryDirectory(prefix='kru-r256-bench-') as temp:
        d=Path(temp)
        for kind,extent,rep in [('fill',256*1024,80),('copy',256*1024,80),('fill',2*1024*1024,80),('copy',2*1024*1024,80),('fill',4*1024*1024,24),('copy',4*1024*1024,24)]:
            results={}
            for mode in ('adaptive','baseline'):
                elf=one(d,kind,extent,rep,mode)
                runs=[]
                for warm in range(8):
                    import time
                    start=time.perf_counter_ns();run([elf]);ms=(time.perf_counter_ns()-start)/1e6
                    if warm>=2:runs.append(ms)
                results[mode]=(statistics.median(runs),elf.stat().st_size)
            rows.append(dict(kind=kind,bytes=extent,repetitions=rep,adaptive_ms=round(results['adaptive'][0],4),baseline_ms=round(results['baseline'][0],4),speedup=round(results['baseline'][0]/results['adaptive'][0],3),adaptive_elf=results['adaptive'][1],baseline_elf=results['baseline'][1]))
            print(rows[-1])
    with OUT.open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
if __name__=='__main__':bench()
