#!/usr/bin/env python3
"""Paired loop throughput and ELF footprint for selective R255 CPU dispatch.
Not part of the compiler runtime. Uses the same generated source/host for pairs.
"""
import csv,statistics,time,subprocess,tempfile,random
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
OUT=ROOT/'benchmarks/r255/adaptive_vs_baseline.csv'

def call(*argv):
    p=subprocess.run([str(x) for x in argv],input=b'',capture_output=True,timeout=20)
    if p.returncode<0:raise RuntimeError((argv,p.returncode,p.stderr))
    return p

def compile(d,name,src):
    f=d/(name+'.kru');f.write_text(src)
    out={}
    for mode,tail in [('adaptive',[]),('baseline',['--baseline'])]:
        target=d/(name+'-'+mode+'.elf')
        p=call(KRU,'ssa-wide-native',f,target,*tail)
        if p.returncode:raise RuntimeError((name,mode,p.stderr))
        out[mode]=target
    return out

def samples(binaries,reps=5,warmup=1):
    seq=['adaptive','baseline']*(reps+warmup)
    rng=random.Random(255)
    measures={k:[] for k in binaries}
    for n in range(reps+warmup):
        pair=['adaptive','baseline']
        rng.shuffle(pair)
        results=[]
        for mode in pair:
            start=time.perf_counter_ns()
            p=call(binaries[mode])
            elapsed=(time.perf_counter_ns()-start)/1e6
            results.append((mode,p.returncode,p.stdout,p.stderr,elapsed))
        a,b=results
        assert (a[1],a[2],a[3])==(b[1],b[2],b[3]),(a,b)
        if n>=warmup:
            for mode,_,__,___,elapsed in results:measures[mode].append(elapsed)
    return [round(statistics.median(measures[k]),3) for k in ('adaptive','baseline')]

def main():
    rows=[]
    with tempfile.TemporaryDirectory(prefix='kru-r255-benchmark-') as tmp:
        d=Path(tmp)
        for bits in (32,64):
            typ=f'u{bits}'
            for op in ('popcnt','ctz','clz'):
                src=f'''fn main()->i32 {{var x:{typ}=1;var acc:i32=0;
for i in 0..50000000 {{let y:i32={op}{bits}(x);acc=acc+y;x=x+1;}}
ret acc;}}
'''
                name=f'{op}{bits}-50m'
                executables=compile(d,name,src)
                fast,base=samples(executables)
                row={'workload':name,'adaptive_ms':fast,'baseline_ms':base,
                     'speed_ratio_baseline_over_adaptive':round(base/fast,3),
                     'adaptive_elf_bytes':executables['adaptive'].stat().st_size,
                     'baseline_elf_bytes':executables['baseline'].stat().st_size}
                rows.append(row)
                print(row,flush=True)
        for name,src in [('tiny','fn main()->i32 {ret 19;}\n'),('three-bits','fn main()->i32 {let x:u64=123456;let a:i32=popcnt64(x);let b:i32=ctz64(x);let c:i32=clz64(x);ret a+b+c;}\n')]:
            executables=compile(d,name,src)
            row={'workload':name,'adaptive_ms':None,'baseline_ms':None,
                 'speed_ratio_baseline_over_adaptive':None,
                 'adaptive_elf_bytes':executables['adaptive'].stat().st_size,
                 'baseline_elf_bytes':executables['baseline'].stat().st_size}
            rows.append(row);print(row,flush=True)
    with OUT.open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)

if __name__=='__main__':main()
