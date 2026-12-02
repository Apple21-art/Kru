#!/usr/bin/env python3
"""Reproducible paired native compile benchmarks; development only."""
from pathlib import Path
import json,os,statistics,struct,subprocess,tempfile,time
ROOT=Path(__file__).resolve().parents[2]
OLD=ROOT/'tests/r245/r244-reference'
NEW=ROOT/'kru-wide180'
COUNT=50

def measured(command):
    if len(command)==3: Path(command[2]).unlink(missing_ok=True)
    start=time.perf_counter_ns()
    p=subprocess.run(command,cwd=ROOT,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE,timeout=20)
    elapsed=(time.perf_counter_ns()-start)/1e6
    assert p.returncode==0,p.stderr[-300:]
    return elapsed

def main():
    with tempfile.TemporaryDirectory(prefix='kru-r245-bench-') as td:
        d=Path(td)
        tiny=d/'tiny.kru';tiny.write_text('fn main()->i32 {ret 19;}\n')
        large=d/'large.kru';large.write_text('fn f(n:i32)->i32 {var x:i32=n;\n'+'x=x+1;\n'*6000+'ret x;}\nfn main()->i32 {ret f(3);}\n')
        results={}
        for src in (tiny,large):
            cases=[('R244',OLD,src,d/'old.elf'),('R245',NEW,src,d/'new.elf')]
            for _,compiler,path,out in cases:
                measured([str(compiler),str(path),str(out)])
            samples={k:[] for k,*_ in cases}
            for i in range(COUNT):
                for name,compiler,path,out in (cases if i%2==0 else cases[::-1]):
                    samples[name].append(measured([str(compiler),str(path),str(out)]))
            results[src.stem]={'medians_ms':{key:statistics.median(vals) for key,vals in samples.items()},'samples_ms':samples}
        # Inspect a synthetic but structurally legal packet above the legacy limit.
        n=150000;regs=220000
        data=b'KRMIR242'+struct.pack('<II',1,n)+struct.pack('<IIII',0,n,0,0)
        rec=struct.pack('<BBHIIII',1,0,0,0,0,0,0)
        data+=rec*(n-1)+struct.pack('<BBHIIII',6,0,0,0,0,0,0)
        data+=b'KRMTYP42'+struct.pack('<II',1,n)+b'\x01'+bytes(16)+struct.pack('<I',regs)+bytes([1])*regs+b'\x00'
        pkt=d/'big.krir32';pkt.write_bytes(data)
        times=[]
        for _ in range(3):measured([str(NEW),str(pkt),str(d/'no_output'), '--inspect-ir32'])
        for _ in range(COUNT):times.append(measured([str(NEW),str(pkt),str(d/'no_output'), '--inspect-ir32']))
        assert not (d/'no_output').exists()
        results['structural_150k']={'bytes':len(data),'records':n,'register_tags':regs,'median_ms':statistics.median(times),'samples_ms':times}
        target=ROOT/'benchmarks/r245/results.json';target.write_text(json.dumps(results,indent=2)+'\n')
        for key,value in results.items():print(key,value.get('medians_ms',value.get('median_ms')))
if __name__=='__main__':main()
