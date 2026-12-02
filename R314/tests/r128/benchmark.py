#!/usr/bin/env python3
"""Optional development-only warm paired baseline comparison; no compiler dependency."""
from pathlib import Path
import argparse, csv, hashlib, platform, statistics, subprocess, tempfile, time
ROOT=Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser();parser.add_argument('--baseline',type=Path,required=True)
parser.add_argument('--runs',type=int,default=25);args=parser.parse_args()
OLD=args.baseline
assert (OLD/'kru').is_file()
FIXTURES=['tests/r127/fixtures/single_wrapper_hole.kru','tests/r121/fixtures/return_packed.kru']
DATA=[]
with tempfile.TemporaryDirectory(prefix='r128-warm-') as td:
    td=Path(td)
    for fi in FIXTURES:
        s=ROOT/fi
        hashes=set()
        for i in range(args.runs):
            order=['R127','R128'] if i%2==0 else ['R128','R127']
            for release in order:
                tool=(OLD if release=='R127' else ROOT)/'kru'
                output=td/f'{release}-{i}.elf'
                start=time.perf_counter_ns()
                p=subprocess.run([str(tool),'fast-build',str(s),str(output)],env={'PATH':'/nonexistent'},capture_output=True,timeout=15)
                ms=(time.perf_counter_ns()-start)/1e6
                if p.returncode: raise RuntimeError((release,fi,p.stderr.decode()))
                h=hashlib.sha256(output.read_bytes()).hexdigest();hashes.add(h)
                DATA.append((fi,release,i,ms,h))
        if len(hashes)!=1: raise RuntimeError(('binary regression',fi,hashes))
ev=ROOT/'evidence/r128';ev.mkdir(exist_ok=True)
with (ev/'warm_paired.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['fixture','release','iteration','elapsed_ms','output_sha256']);w.writerows(DATA)
with (ev/'warm_summary.txt').open('w') as f:
    f.write('Paired warmed-process invocation samples; kernel file cache not dropped. NOT cold startup evidence.\n')
    f.write(f'Host: {platform.platform()} / {platform.processor()}\n')
    f.write(f'Runs per version per fixture: {args.runs}\n')
    for fi in FIXTURES:
        old=[r[3] for r in DATA if r[0]==fi and r[1]=='R127']
        new=[r[3] for r in DATA if r[0]==fi and r[1]=='R128']
        f.write(f'{fi}: R127 median {statistics.median(old):.4f} ms; R128 median {statistics.median(new):.4f} ms; median ratio {statistics.median(new)/statistics.median(old):.4f}; generated binaries byte-identical\n')
print((ev/'warm_summary.txt').read_text())
