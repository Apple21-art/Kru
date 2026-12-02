#!/usr/bin/env python3
"""Pairwise independent generated-executable timing; scripts are not production compiler dependencies."""
from pathlib import Path
import argparse, json, statistics, subprocess, tempfile, time
ROOT=Path(__file__).resolve().parents[2]

def run(exe):
    t=time.perf_counter_ns()
    p=subprocess.run([str(exe)],capture_output=True,timeout=15)
    return (time.perf_counter_ns()-t)/1e6,(p.returncode,p.stdout,p.stderr)

def profile(kernel, old, new, warmup, samples):
    with tempfile.TemporaryDirectory() as d:
        b={}
        for tag,compiler in [('R232',old),('R233',new)]:
            image=Path(d)/(tag+'.elf')
            p=subprocess.run([str(compiler),str(kernel),str(image),'--ssa-cfg','--baseline'],
                            capture_output=True,timeout=20)
            if p.returncode: raise RuntimeError((tag,p.stderr,p.stdout))
            b[tag]=image
        times={'R232':[],'R233':[]}
        for idx in range(warmup+samples):
            outs=[]
            for tag in (('R232','R233') if idx%2 else ('R233','R232')):
                ms,result=run(b[tag]);outs.append(result)
                if idx>=warmup:times[tag].append(round(ms,5))
            assert outs[0]==outs[1],(kernel,idx,outs)
        result={'kernel':kernel.name,'generated_bytes':{tag:path.stat().st_size for tag,path in b.items()},
                'samples':samples,'warmup':warmup,
                'timings_ms':{tag:{'median':round(statistics.median(vals),4),
                               'p95':round(sorted(vals)[int(.95*(len(vals)-1))],4),
                               'all':vals} for tag,vals in times.items()}}
        result['median_speed_ratio_R232_over_R233']=round(result['timings_ms']['R232']['median']/result['timings_ms']['R233']['median'],3)
        return result

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--old',type=Path,required=True)
    ap.add_argument('--new',type=Path,default=ROOT/'kru-wide180')
    ap.add_argument('--warmup',type=int,default=5)
    ap.add_argument('--samples',type=int,default=40)
    ap.add_argument('--output',type=Path,default=ROOT/'benchmarks/r233/results.json')
    args=ap.parse_args()
    results=[profile(k.resolve(),args.old.resolve(),args.new.resolve(),args.warmup,args.samples)
             for k in [ROOT/'benchmarks/r233'/f for f in ('over_cap_byte_loops.kru','under_cap_byte_loops.kru','over_cap_scalar_loops.kru')]]
    args.output.write_text(json.dumps({'method':'alternated paired wall time incl process startup, virtual host','tests':results},indent=2)+'\n')
    for r in results:
        print(r['kernel'],r['generated_bytes'], {tag:v['median'] for tag,v in r['timings_ms'].items()},'ratio',r['median_speed_ratio_R232_over_R233'])

if __name__=='__main__':main()
