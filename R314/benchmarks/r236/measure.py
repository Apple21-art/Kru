#!/usr/bin/env python3
"""Paired R235/R236 native executable benchmark; no external services needed."""
from pathlib import Path
import json, random, statistics, subprocess, tempfile, time
ROOT=Path(__file__).resolve().parents[2]
SRC=ROOT/'benchmarks/r236/chain_4m.kru'
COMPILERS={'R235':ROOT/'tests/r236/r235-reference','R236':ROOT/'kru-wide180'}

def run(path):
    t0=time.perf_counter_ns()
    p=subprocess.run([str(path)],capture_output=True,timeout=5)
    assert (p.returncode,p.stdout,p.stderr)==(42,b'',b''),path
    return (time.perf_counter_ns()-t0)/1e6

def main():
    samples={rev:[] for rev in COMPILERS}
    with tempfile.TemporaryDirectory(prefix='r236-paired-') as temp:
        outputs={rev:Path(temp)/(rev+'.elf') for rev in COMPILERS}
        for rev,compiler in COMPILERS.items():
            subprocess.run([str(compiler),str(SRC),str(outputs[rev]),'--baseline'],check=True,timeout=20)
        for i in range(5):
            for path in outputs.values():run(path)
        for i in range(40):
            order=list(outputs.items());random.Random(i+2360).shuffle(order)
            for rev,path in order:samples[rev].append(run(path))
        medians={rev:statistics.median(vals) for rev,vals in samples.items()}
        result={'median_ms':medians,'speedup':medians['R235']/medians['R236'],
                'warmups':5,'runs':40,'generated_bytes':{rev:path.stat().st_size for rev,path in outputs.items()},
                'includes_process_launch':True,'CPU_pinned':False,'all_ms':samples}
        print(json.dumps(result,indent=2))
if __name__=='__main__':main()
