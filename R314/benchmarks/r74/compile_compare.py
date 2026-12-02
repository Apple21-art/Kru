#!/usr/bin/env python3
"""Development-only reproducible subprocess timing for R74 fused native compiler.

Normal builds never call Python. Compare identical Kru sources, pinned
standalone fallback versus fused, and preserve ALL individual trial times.
"""
import argparse
import json
import os
from pathlib import Path
import random
import statistics
import subprocess
import tempfile
import time
import hashlib

ROOT = Path(__file__).resolve().parents[2]
SOURCES = [
    'examples/showcase/01_mixed_integers.kru',
    'examples/showcase/04_control_flow.kru',
    'examples/showcase/07_signed_constants.kru',
    'examples/showcase/06_local_library/main.kru',
]


def run(cmd, env, output):
    t0 = time.perf_counter_ns()
    cp = subprocess.run(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, cwd=ROOT)
    wall = (time.perf_counter_ns() - t0) / 1e6
    if cp.returncode != 0:
        raise RuntimeError(f'build failed {cmd}: {cp.stderr.decode(errors="replace")}')
    b = Path(output).read_bytes()
    return wall, hashlib.sha256(b).hexdigest()


def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--trials',type=int,default=13)
    ap.add_argument('--out',default='benchmarks/results/r74/compile-compare.json')
    args=ap.parse_args()
    assert 1<=args.trials<=1000
    rng=random.Random(74027)
    raw=[]
    with tempfile.TemporaryDirectory(prefix='kru-r74-bench-') as td:
        out=Path(td)/'compiled'
        variants=[('R73 standalone','fast-build',{'KRU_FUSED':'0'}),
                  ('R74 fused','fast-build',{'KRU_FUSED':'1'}),
                  ('R73 linked','build',{'KRU_FUSED':'0'}),
                  ('R74 linked','build',{'KRU_FUSED':'1'})]
        # Warm page cache and bootstrap artifacts before individual measurements.
        for src in SOURCES:
            for label,mode,extra in variants:
                env={**os.environ,**extra}
                run([str(ROOT/'kru'),mode,str(ROOT/src),str(out)],env,out)
        for t in range(args.trials):
            jobs=[(src,v) for src in SOURCES for v in variants]
            rng.shuffle(jobs)
            for src,(label,mode,extra) in jobs:
                env={**os.environ,**extra}
                millis,digest=run([str(ROOT/'kru'),mode,str(ROOT/src),str(out)],env,out)
                raw.append(dict(trial=t,source=src,compiler=label,mode=mode,wall_ms=round(millis,6),output_sha256=digest))
    groups={}
    for rec in raw:
        groups.setdefault((rec['source'],rec['compiler']),[]).append(rec['wall_ms'])
    summary={k[0]+' | '+k[1]:dict(median_ms=round(statistics.median(v),4),min_ms=round(min(v),4),max_ms=round(max(v),4)) for k,v in groups.items()}
    # Also compute a median across the per-workload medians for each variant.
    overall={}
    for label in [x[0] for x in variants]:
        vals=[statistics.median(groups[src,label]) for src in SOURCES]
        overall[label]=round(statistics.median(vals),4)
    # Exact source/command paired images must agree; no timing result can bypass correctness.
    for src in SOURCES:
        for typ in ('fast-build','build'):
            subset=[r for r in raw if r['source']==src and r['mode']==typ]
            if len({r['output_sha256'] for r in subset})!=1:
                raise AssertionError('byte image parity failed: '+src+' '+typ)
    payload=dict(trials=args.trials,platform=os.uname().sysname+' '+os.uname().machine,
       cpu_model=next((x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),None),
       comparison='warm wall-time CLI process spawn+hashes+full executable write',
       caveat='Shared VM scheduler and filesystem cache variation; cold recovery measured separately; no large-project guarantee.',
       overall_median_of_per_workload_medians_ms=overall,per_workload=summary,raw=raw)
    output=ROOT/args.out
    output.parent.mkdir(parents=True,exist_ok=True)
    output.write_text(json.dumps(payload,indent=2)+'\n')
    for k,v in overall.items():print(f'{k}: {v:.4f} ms')
    print('All direct and linked output images byte-identical to preserved R73 stages')

if __name__=='__main__':main()
