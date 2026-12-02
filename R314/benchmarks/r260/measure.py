#!/usr/bin/env python3
"""Paired end-to-end compile latency and generated binary parity, R259/R260.
Use a R259 compiler compiled with the SAME --functions 4096 resource profile.
Python measures but is never in the Kru production compiler or runtime.
"""
from pathlib import Path
import tempfile,subprocess,statistics,time,hashlib,json,sys
ROOT=Path(__file__).resolve().parents[2]
if len(sys.argv)!=2:
    raise SystemExit('Usage: python3 benchmarks/r260/measure.py /path/to/r259-4096')
OLD=Path(sys.argv[1]).resolve();NEW=ROOT/'kru-wide180'
assert OLD.exists() and NEW.exists()
MEASURES=[]
for domain,n in [('functions',50),('functions',500),('functions',2000),('functions',4000),
                 ('locals',32),('locals',500),('locals',1000),('locals',2000),('locals',3500)]:
    if domain=='functions':
        source=''.join(f'fn unit{i}()->i32 {{ret {i%100};}}\n' for i in range(n))
        source+=f'fn main()->i32 {{ret unit{n-1}();}}\n'
        expect=(n-1)%100
    else:
        source='fn main()->i32 {let v0:i32=0;\n'
        source+=''.join(f'let v{i}:i32=v{i-1}+1;\n' for i in range(1,n))
        source+=f'ret v{n-1};}}\n';expect=(n-1)%256
    with tempfile.TemporaryDirectory() as td:
        src=Path(td)/'source.kru';src.write_text(source)
        measurements=[]; hashes=[];elfsizes=[]
        for exe in (OLD,NEW):
            times=[];dst=Path(td)/'product.elf'
            for i in range(35):
                dst.unlink(missing_ok=True)
                start=time.perf_counter_ns()
                p=subprocess.run([exe,src,dst,'--wide-native'],capture_output=True,timeout=40)
                end=time.perf_counter_ns()
                if p.returncode or not dst.exists():
                    raise AssertionError((domain,n,exe,p.returncode,p.stderr[-250:]))
                if i>=5:times.append((end-start)/1e6)
            run=subprocess.run([dst],capture_output=True,timeout=15)
            assert run.returncode==expect and not run.stdout and not run.stderr,(domain,n,run.returncode,expect)
            measurements.append(statistics.median(times))
            hashes.append(hashlib.sha256(dst.read_bytes()).hexdigest());elfsizes.append(dst.stat().st_size)
        assert hashes[0]==hashes[1],(domain,n,'non-identical generated ELF')
        result=dict(domain=domain,count=n,reference_median_ms=round(measurements[0],4),
                    new_median_ms=round(measurements[1],4),speedup=round(measurements[0]/measurements[1],3),
                    elf_bytes=elfsizes[0],byte_identical=True,exit_status=expect)
        MEASURES.append(result)
        print(f'{domain:10s} {n:4d}: {measurements[0]:.3f} -> {measurements[1]:.3f} ms; '
              f'{measurements[0]/measurements[1]:.2f}x; identical {elfsizes[0]}-byte ELF',flush=True)
(ROOT/'benchmarks/r260/results.json').write_text(json.dumps(MEASURES,indent=2)+'\n')
