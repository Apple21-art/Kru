#!/usr/bin/env python3
"""Paired pre/post R257 single-use and repeated byte kernel measurements."""
from pathlib import Path
import subprocess, statistics, tempfile, time, argparse, csv
ROOT=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--reference',type=Path,required=True);p.add_argument('--output',type=Path,default=ROOT/'benchmarks/r257/measurements.csv');a=p.parse_args()
K=[a.reference/'kru',ROOT/'kru']
values=[1,2,4,8,16,24,32]
rows=[]
with tempfile.TemporaryDirectory(prefix='kru-r257-bench-') as t:
    d=Path(t)
    for n in values:
        source='fn main()->i32 {own b:buffer=buf(64);'
        for i in range(n):source+=f'set(b,{i},{(i*3+17)%256});'
        for i in range(n):source+=f'let v{i}:i32=get(b,{i});putc(v{i});'
        source+='ret 0;}\n'
        src=d/f'{n}.kru';src.write_text(source)
        for label,k in zip(('R256','R257'),K):
            elf=d/f'{n}-{label}.elf'
            cmd=[str(k),'ssa-wide-native',str(src),str(elf)]
            workdir = a.reference if label=='R256' else ROOT
            # Frontend accepts short source but high # of statements can slow.
            runs=[]
            for j in range(13):
                elf.unlink(missing_ok=True)
                start=time.perf_counter_ns();proc=subprocess.run(cmd,cwd=workdir,stdin=subprocess.DEVNULL,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=12);end=time.perf_counter_ns()
                assert proc.returncode==0,(label,n,proc.stderr)
                if j>=3:runs.append((end-start)/1e6)
            x=subprocess.run([str(elf)],stdin=subprocess.DEVNULL,capture_output=True,timeout=3)
            expected=bytes((i*3+17)%256 for i in range(n))
            assert x.returncode==0 and x.stdout==expected,(label,n,x)
            rows.append(dict(version=label,ops_each=n,elf_bytes=elf.stat().st_size,compile_median_ms=round(statistics.median(runs),3)))
with a.output.open('w',newline='') as f:
    w=csv.DictWriter(f,fieldnames=rows[0].keys());w.writeheader();w.writerows(rows)
for r in rows:print(r)
