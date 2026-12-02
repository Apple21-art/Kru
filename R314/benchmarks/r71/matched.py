#!/usr/bin/env python3
"""Offline development benchmark. GCC/Clang compile *only* a matched C reference."""
from pathlib import Path
import ctypes as C,json,random,statistics,subprocess,time,sys
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r71'))
from development_chain_licm import compile_pair, program, entry
# Importing the differential oracle executes its tests as an extra check.
SRC=ROOT/'benchmarks/r71/matched.c'
BIN=ROOT/'build/r71-matched'
BIN.mkdir(parents=True,exist_ok=True)
engines={}
for variant in ('independent','dependent','dynamic'):
    old,new=compile_pair(program('u64',variant))
    engines[variant]={'R70':entry(old[1],'u64'), 'R71':entry(new[1],'u64')}
for cc in ('gcc','clang'):
    out=BIN/(cc+'.so')
    subprocess.run([cc,'-O2','-fPIC','-shared',str(SRC),'-o',str(out)],check=True)
    library=C.CDLL(str(out))
    for variant in engines:
        fn=getattr(library,'entry_'+variant)
        fn.restype=C.c_uint64;fn.argtypes=[C.c_uint64]
        engines[variant][cc.upper()]=(library,fn)
result={'machine':'local virtualized Linux runtime; repeat on target bare metal',
 'trials':17,'inner_loop_iterations':1800,'calls_per_sample':180,
 'reference_compiler_flags':'-O2 -fPIC -shared', 'units':'ms', 'workloads':{}}
for variant,runners in engines.items():
    times={name:[] for name in runners}
    expected={
        'independent':(63+20+4)*1800,
        'dependent':(63+74+65)*1800,
        'dynamic':sum(63+(63+i)+(63+i-9) for i in range(1800))
    }[variant]
    for label,(_,fn) in runners.items():
        for _ in range(4):assert fn(1800)==expected,(variant,label)
    rnd=random.Random(71)
    for trial in range(17):
        order=list(runners)
        rnd.shuffle(order)
        for label in order:
            fn=runners[label][1]
            start=time.perf_counter_ns();v=0
            for _ in range(180):v^=fn(1800)
            measured=(time.perf_counter_ns()-start)/1e6
            assert v==0
            times[label].append(measured)
    summary={label:round(statistics.median(values),6) for label,values in times.items()}
    result['workloads'][variant]={'medians':summary,'samples':times,'correct_result':expected}
    print(variant,summary,flush=True)
output=ROOT/'docs/verification/r71/matched-gcc-clang.json'
output.parent.mkdir(parents=True,exist_ok=True)
output.write_text(json.dumps(result,indent=2)+'\n')
