#!/usr/bin/env python3
"""R71/R72 vs GCC/Clang -O2 on matched three-term unsigned modular loops.
Developer-only reference compilation; GNU/LLVM never used in Kru's bootstrap.
"""
from pathlib import Path
import ctypes as C,json,random,statistics,subprocess,time,sys
ROOT=Path(__file__).resolve().parents[2]
SRC=ROOT/'build/bootstrap/kru-source37.elf'
MACH=ROOT/'build/bootstrap/kru-machine37.elf'
R71=ROOT/'tests/r72/r71-ssa37.elf'
R72=ROOT/'build/bootstrap/kru-ssa37.elf'
SYS=ROOT/'benchmarks/r72/matched.c'
sys.path.insert(0,str(ROOT/'tests/r72'))
# This import also executes the complete differential correctness oracle.
from development_multi_reduction import program,run_stage,native
BIN=ROOT/'build/r72-matched';BIN.mkdir(parents=True,exist_ok=True)
engines={}
for variant in ('independent','dependent','dynamic'):
    hir=run_stage(SRC,program('u64',3,variant).encode(),('--typed',))
    row={}
    for label,stage in [('R71',R71),('R72',R72)]:
        ssa=run_stage(stage,hir);mir=run_stage(stage,ssa);elf=run_stage(MACH,mir)
        row[label]=native(elf,'u64')
    engines[variant]=row
for compiler in ('gcc','clang'):
    out=BIN/(compiler+'.so')
    subprocess.run([compiler,'-O2','-fPIC','-shared',str(SYS),'-o',str(out)],check=True)
    lib=C.CDLL(str(out))
    for variant in engines:
        f=getattr(lib,'entry_'+variant)
        f.restype=C.c_uint64;f.argtypes=[C.c_uint64]
        engines[variant][compiler.upper()]=(lib,f)
report={'target':'Linux x86-64 shared virtualized environment; repeat on target bare metal',
 'type':'uint64_t/u64 modular arithmetic', 'flags':'GCC/Clang -O2 -fPIC -shared',
 'trials':19,'calls_per_trial':100,'loop_bound':4000,'unit':'milliseconds','workloads':{}}
for variant,runners in engines.items():
    n=4000
    p,q,r={'independent':(63,16,4),'dependent':(63,74,65)}.get(variant,(63,0,0))
    expect=(n*(p+q+r)) if variant!='dynamic' else sum(63+(63+i)+(63+i-9) for i in range(n))
    trials={k:[] for k in runners}
    for _,fn in runners.values():
        assert fn(n)==expect,(variant,'reference mismatch')
    rng=random.Random(72)
    for t in range(19):
        labels=list(runners);rng.shuffle(labels)
        for name in labels:
            f=runners[name][1];sink=0;start=time.perf_counter_ns()
            for _ in range(100):sink^=f(n)
            elapsed=(time.perf_counter_ns()-start)/1e6
            assert sink==0
            trials[name].append(elapsed)
    medians={name:round(statistics.median(samples),6) for name,samples in trials.items()}
    report['workloads'][variant]={'medians_ms':medians,'raw_samples_ms':trials,'expected':expect}
    print(variant,medians,flush=True)
path=ROOT/'docs/verification/r72/matched-gcc-clang.json'
path.write_text(json.dumps(report,indent=2)+'\n')
