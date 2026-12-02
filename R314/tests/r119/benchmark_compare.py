#!/usr/bin/env python3
"""Independent external QA only; NOT a Kru implementation dependency.
Compare fresh-process compile latency and executable parity against R118.
"""
from pathlib import Path
import argparse, csv, hashlib, random, statistics, subprocess, tempfile, time
p=argparse.ArgumentParser()
p.add_argument('--baseline', type=Path,required=True,help='extracted R118 project root')
p.add_argument('--trials', type=int,default=28)
p.add_argument('--out',type=Path,default=Path('r119-build-measurements.csv'))
a=p.parse_args()
root=Path(__file__).resolve().parents[2]
sources=list(sorted((root/'benchmarks/r119/sources').glob('*.kru')))
assert sources and a.trials>=3
files=[]
with tempfile.TemporaryDirectory(prefix='kru-r119-diff-') as folder:
    folder=Path(folder)
    for s in sources:
        fingerprints={}
        for version,path in [('R118',a.baseline),('R119',root)]:
            destination=folder/(version+'-'+s.stem)
            subprocess.run([str(path/'kru'),'fast-build',str(s),str(destination)],cwd=path,check=True,capture_output=True)
            fingerprints[version]=hashlib.sha256(destination.read_bytes()).hexdigest()
        if fingerprints['R118']!=fingerprints['R119']:
            raise SystemExit('Output mismatch: '+s.name)
        for i in range(a.trials):
            order=['R118','R119'];random.Random(119*i+len(s.name)).shuffle(order)
            for version in order:
                path=a.baseline if version=='R118' else root
                before=time.perf_counter_ns()
                subprocess.run([str(path/'kru'),'fast-build',str(s),str(folder/(version+'-'+s.stem))],cwd=path,check=True,capture_output=True)
                elapsed=(time.perf_counter_ns()-before)*1e-6
                files.append((s.name,version,i,round(elapsed,6)))
a.out.parent.mkdir(exist_ok=True,parents=True)
with a.out.open('w',newline='') as f:
    writer=csv.writer(f);writer.writerow(('fixture','version','trial','build_ms'));writer.writerows(files)
for s in sources:
    a118=statistics.median(t for f,v,i,t in files if f==s.name and v=='R118')
    a119=statistics.median(t for f,v,i,t in files if f==s.name and v=='R119')
    print(f'{s.name}: R118 {a118:.3f} ms; R119 {a119:.3f} ms; {(a118/a119):.2f}x')
