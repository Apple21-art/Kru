#!/usr/bin/env python3
"""Developer-only paired warm-start A/B smoke; NOT physical cold-start evidence."""
from pathlib import Path
import csv
import hashlib
import os
import platform
import statistics
import subprocess
import tempfile
import time

ROOT=Path(__file__).resolve().parents[2]
OLD=Path('/mnt/data/kru_work/r126_release_repro/Kru-R126-Full')
N=30
FIXTURES=['tests/r126/fixtures/reclaim_i64_pair.kru','tests/r121/fixtures/return_packed.kru']
if not (OLD/'kru').exists():
    raise SystemExit('Missing frozen R126 reference; cannot make paired claims')
measurements=[]
with tempfile.TemporaryDirectory(prefix='r127-paired-') as td:
    td=Path(td)
    for fixture in FIXTURES:
        src=ROOT/fixture
        baseline=None
        for i in range(N):
            for ver,exe in ([('R126',OLD/'kru'),('R127',ROOT/'kru')] if i%2==0 else [('R127',ROOT/'kru'),('R126',OLD/'kru')]):
                # R126 driver's built-in asset lookup is relative to its own base dir.
                output=td/f'{ver}-{i}.elf'
                start=time.perf_counter_ns()
                result=subprocess.run([str(exe),'fast-build',str(src),str(output)],
                                     env={'PATH':'/nonexistent'},capture_output=True,timeout=10)
                t_ns=time.perf_counter_ns()-start
                if result.returncode:raise RuntimeError((ver,fixture,result.stderr.decode()))
                digest=hashlib.sha256(output.read_bytes()).hexdigest()
                if baseline is None:baseline=digest
                if digest!=baseline:raise RuntimeError((fixture,ver,'nonidentical generated binary'))
                measurements.append((fixture,ver,i,t_ns/1e6,digest))
with (ROOT/'evidence/r127/warm_paired.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['fixture','release','iteration','elapsed_ms','generated_sha256']);w.writerows(measurements)
summary=[]
for fixture in FIXTURES:
    a=[r[3] for r in measurements if r[0]==fixture and r[1]=='R126']
    b=[r[3] for r in measurements if r[0]==fixture and r[1]=='R127']
    summary.append((fixture,statistics.median(a),statistics.median(b)))
with (ROOT/'evidence/r127/warm_summary.txt').open('w') as f:
    f.write(f'Host: {platform.platform()} / {platform.processor()}\nPaired warm runs: {N} per release per program, process startup included\nNot physical cold-cache timings. No claim of statistical significance.\n')
    for fi,a,b in summary:f.write(f'{fi}: R126 median {a:.3f} ms; R127 median {b:.3f} ms; ratio {b/a:.4f}x\n')
print((ROOT/'evidence/r127/warm_summary.txt').read_text())
