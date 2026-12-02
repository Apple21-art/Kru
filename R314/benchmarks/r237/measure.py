#!/usr/bin/env python3
"""Paired executable timings and size against unmodified R236 reference."""
from pathlib import Path
import subprocess,os,statistics,time,json,random,platform,sys
ROOT=Path(__file__).resolve().parents[2]
REF=Path(os.environ.get('R236_BIN',ROOT/'tests/r237_r236-reference'))
NEW=ROOT/'kru-wide180'
OUT=ROOT/'benchmarks/r237'
RUNS=int(os.environ.get('R237_BENCH_RUNS','40'))
WARM=5
CPUS=sorted(os.sched_getaffinity(0)) if hasattr(os,'sched_getaffinity') else []
CPU=CPUS[0] if CPUS else None

def compile(src,exe,compiler):
    p=subprocess.run([str(compiler),str(src),str(exe),'--baseline'],capture_output=True,timeout=30)
    if p.returncode: raise RuntimeError((compiler,src,p.stderr))

def run(exe):
    t=time.perf_counter_ns()
    def pin(): os.sched_setaffinity(0,{CPU})
    p=subprocess.run([str(exe)],capture_output=True,timeout=10,preexec_fn=pin if CPU is not None else None)
    return (time.perf_counter_ns()-t)/1e6,(p.returncode,p.stdout,p.stderr)

def main():
    rng=random.Random(237)
    report={'host':platform.platform(),'machine':platform.machine(),'cpu_affinity':CPU,'warmups':WARM,'samples':RUNS,'workloads':{}}
    for name in ('dual_4m','chain3_4m'):
        src=OUT/(name+'.kru');ref=OUT/(name+'-r236.elf');new=OUT/(name+'-r237.elf')
        compile(src,ref,REF);compile(src,new,NEW)
        samples={'R236':[],'R237':[]}
        for exe in (ref,new):
            for _ in range(WARM):run(exe)
        cases=[('R236',ref),('R237',new)]*RUNS;rng.shuffle(cases)
        results=set()
        for kind,exe in cases:
            duration,result=run(exe)
            samples[kind].append(duration);results.add(result)
        assert len(results)==1,(name,'optimized output differs from previous scalar reference',results)
        med={key:statistics.median(value) for key,value in samples.items()}
        report['workloads'][name]={'sample_ms':samples,'median_ms':med,'speedup':med['R236']/med['R237'],
                                   'bytes':{'R236':ref.stat().st_size,'R237':new.stat().st_size},
                                   'returncode':next(iter(results))[0]}
        print(name,med,'speedup',round(med['R236']/med['R237'],2),'sizes',report['workloads'][name]['bytes'],flush=True)
    (OUT/'timings.json').write_text(json.dumps(report,indent=2)+'\n')
if __name__=='__main__':main()
