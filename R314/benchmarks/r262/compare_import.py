#!/usr/bin/env python3
"""Pair original R261 against current R262 (native compatibility import)."""
from pathlib import Path
import hashlib, json, statistics, subprocess, tempfile, time
ROOT=Path(__file__).resolve().parents[2]
OLD=ROOT/'benchmarks/r262/r261_reference.elf'
NEW=ROOT/'kru-wide180'

def timed(compiler,inp,out):
    out.unlink(missing_ok=True)
    start=time.perf_counter_ns()
    p=subprocess.run([str(compiler),str(inp),str(out)],input=b'',capture_output=True,timeout=15)
    delta=(time.perf_counter_ns()-start)/1e6
    if p.returncode or not out.exists():raise RuntimeError((compiler,p.stderr[-400:]))
    return delta,hashlib.sha256(out.read_bytes()).hexdigest()

def main():
    cases={}
    with tempfile.TemporaryDirectory(prefix='kru-r262-bench-') as t:
        d=Path(t)
        for n in [1,128,1000]:
            src=d/f'{n}.kru';ir=d/f'{n}.krir32'
            src.write_text('fn main()->i32 {ret helper0();}\n'+
                ''.join(f'fn helper{i}()->i32 {{ret {i%100};}}\n' for i in range(n)))
            q=subprocess.run([str(NEW),str(src),str(ir),'--emit-ir32'],input=b'',capture_output=True,timeout=30)
            if q.returncode:raise RuntimeError(q.stderr[-300:])
            measurements={v:{'samples_ms':[],'sha256':None} for v in ('R261','R262')}
            for _ in range(5):
                timed(OLD,ir,d/f'{n}-warm-r261.elf')
                timed(NEW,ir,d/f'{n}-warm-r262.elf')
            # Interleave AB/BA pairs to reduce temporal host-load bias.
            for trial in range(40):
                order=[('R261',OLD),('R262',NEW)]
                if trial%2:order.reverse()
                for version,compiler in order:
                    out=d/f'{n}-{version}.elf'
                    duration,digest=timed(compiler,ir,out)
                    measurements[version]['samples_ms'].append(duration)
                    measurements[version]['sha256']=digest
            for version in ('R261','R262'):
                measurements[version]['median_ms']=statistics.median(measurements[version].pop('samples_ms'))
            assert measurements['R261']['sha256']==measurements['R262']['sha256'],n
            cases[str(n)]=measurements
            print(n,'functions',round(measurements['R261']['median_ms'],3),'->',round(measurements['R262']['median_ms'],3),'ms',flush=True)
        (ROOT/'benchmarks/r262/results.json').write_text(json.dumps(cases,indent=2)+'\n')

if __name__=='__main__':main()
