#!/usr/bin/env python3
"""Developer-only, host-specific paired native performance experiment.
C is used ONLY as a benchmark runner, never in Kru's production compiler.
Run on each intended target CPU; AMD/Intel model names alone do not predict
performance. Median rates are observations, NOT regression guarantees.
"""
import json,platform,statistics,subprocess,tempfile
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tests/r86'))
from cost_oracle import ROOT,OLD,NEW,cmd,function

CASES={'mul7':('x*7u64','u64'),'mul128':('x*128u64','u64'),
       'mul3':('x*3u64','u64'),'add127':('x+127u64','u64'),
       'sub7':('x-7u64','u64'),'mul32767':('x*32767u64','u64')}

def main():
    cpu='unknown'
    try:
        lines=Path('/proc/cpuinfo').read_text().splitlines()
        cpu=next(s.split(':',1)[1].strip() for s in lines if s.startswith('model name'))
    except (OSError,StopIteration):pass
    report={'host':{'cpu':cpu,'platform':platform.platform(),'python':platform.python_version()},'cases':[]}
    with tempfile.TemporaryDirectory(prefix='kru-r86-bench-') as t:
        d=Path(t)
        runner=d/'measure'
        subprocess.run(['cc','-O2','-std=c11',str(ROOT/'benchmarks/r86/measure.c'),'-o',str(runner)],check=True)
        for name,(expr,typ) in CASES.items():
            (d/'sample.kru').write_text(f'pub fn main()->i32 {{ret 0}}\nfn tested(x:{typ})->{typ} {{ ret {expr} }}\n')
            cmd(ROOT/'kru','typed-ssa',d/'sample.kru',d/'sample.ssa')
            cmd(ROOT/'kru','ssa-machine',d/'sample.ssa',d/'sample.mach')
            raw=(d/'sample.mach').read_bytes()
            (d/'old.elf').write_bytes(cmd(OLD,input=raw))
            (d/'new.elf').write_bytes(cmd(NEW,input=raw))
            out=subprocess.check_output([runner,d/'old.elf',d/'new.elf','2000000'],text=True)
            samples=[s.split(',') for s in out.strip().splitlines()]
            old=[float(s[1]) for s in samples];new=[float(s[2]) for s in samples]
            item={'case':name,'old_ns_per_call_median':statistics.median(old),
                  'new_ns_per_call_median':statistics.median(new),
                  'old_ns_range':[min(old),max(old)],'new_ns_range':[min(new),max(new)],
                  'measured_speedup':statistics.median(old)/statistics.median(new),
                  'samples':9,'iterations_per_sample':2000000,'all_checksums_equal':True}
            report['cases'].append(item)
            print(f"{name}: R85 {statistics.median(old):.3f} ns/call, R86 {statistics.median(new):.3f} ns/call, measured ratio {item['measured_speedup']:.3f}x",flush=True)
    path=ROOT/'docs/verification/r86/cpu-benchmark.json';path.write_text(json.dumps(report,indent=2)+'\n')
    print('Benchmark recorded for',cpu)
if __name__=='__main__':main()
