#!/usr/bin/env python3
"""R231 vs R232 paired benchmark; actual generated ELF executions.
Example: python3 benchmarks/r232/compare.py --old /path/R231/kru-wide180 --new ./kru-wide180
"""
import argparse
import json
from pathlib import Path
import statistics
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
KERNEL = ROOT/'benchmarks/r232/mixed_large.kru'


def percentile(values, percent):
    ordered = sorted(values)
    return ordered[min(len(ordered)-1, int((len(ordered)-1)*percent/100))]


def run_one(command, input_data=b''):
    begin = time.perf_counter_ns()
    done = subprocess.run(command, input=input_data, capture_output=True, timeout=20)
    return (time.perf_counter_ns()-begin)/1e6, (done.returncode, done.stdout, done.stderr)


def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--old', required=True, type=Path)
    ap.add_argument('--new', required=True, type=Path)
    ap.add_argument('--kernel', type=Path, default=KERNEL)
    ap.add_argument('--samples', type=int, default=40)
    ap.add_argument('--warmup', type=int, default=5)
    ap.add_argument('--output', type=Path)
    args=ap.parse_args()
    data={'kernel':str(args.kernel), 'description':'Paired generated-program runtime including process launch', 'samples':args.samples,'warmup':args.warmup}
    with tempfile.TemporaryDirectory(prefix='kru-r232-bench-') as d:
        temp=Path(d)
        compiled={}
        for name,path in (('R231',args.old.resolve()),('R232',args.new.resolve())):
            image=temp/(name+'.elf')
            result=subprocess.run([path,args.kernel.resolve(),image,'--ssa-cfg','--baseline'], capture_output=True, timeout=20)
            assert result.returncode==0, (name,result.stdout,result.stderr)
            compiled[name]=image
        data['elf_bytes']={k:v.stat().st_size for k,v in compiled.items()}
        timings={k:[] for k in compiled}
        exit_values=set()
        for i in range(args.warmup+args.samples):
            # Alternate execution order to reduce temporal bias.
            order=list(compiled) if i%2 else list(reversed(list(compiled)))
            for name in order:
                ms,res=run_one([compiled[name]])
                exit_values.add(res)
                if i>=args.warmup: timings[name].append(round(ms,6))
        assert len(exit_values)==1, ('results disagree',exit_values)
        data['generated_output']={'return_code':next(iter(exit_values))[0]}
        data['timings_ms']={k:{'median':round(statistics.median(v),4),'p95':round(percentile(v,95),4),'samples':v} for k,v in timings.items()}
        data['ratio_med_R231_over_R232']=round(data['timings_ms']['R231']['median']/data['timings_ms']['R232']['median'],3)
    report=json.dumps(data,indent=2)+'\n'
    if args.output: args.output.write_text(report)
    print(report)

if __name__=='__main__':main()
