#!/usr/bin/env python3
"""Reproducible paired end-to-end compiler time / generated ELF comparison."""
from pathlib import Path
import os,sys,random,time,tempfile,subprocess,json,statistics,struct
ROOT=Path(__file__).resolve().parents[2]
OLD=Path(os.environ.get('KRU_R269_REFERENCE', '/mnt/data/r270_r269_reference'))
NEW=ROOT/'kru-wide180'

def rec(op,d=0,a=0,b=0,imm=0):
    return struct.pack('<BBHIIII',op,0,0,d,a,b,imm)

def packet(oplist,tags):
    n=len(oplist)
    return (b'KRMIR242'+struct.pack('<II',1,n)+struct.pack('<IIII',0,n,0,0)
            +b''.join(oplist)+b'KRMTYP42'+struct.pack('<II',1,n)
            +b'\x01'+b'\0'*16+struct.pack('<I',len(tags))+bytes(tags)+b'\0')

def main():
    if not OLD.exists():raise SystemExit('Set KRU_R269_REFERENCE to untouched R269 native compiler')
    inputs={
      'tiny':packet([rec(1,0,imm=19),rec(6,0)],[1]),
      'straight-80k':packet([rec(1,0,imm=3),rec(1,1,imm=1)]+[rec(2,0,0,1)]*80000+[rec(6,0)],[1,1]),
    }
    results={}
    rng=random.Random(270)
    with tempfile.TemporaryDirectory(prefix='kru-r270-paired-') as td:
        d=Path(td)
        for name,data in inputs.items():
            source=d/'source.ir32';source.write_bytes(data)
            exe=d/'build.elf'
            timings={'R269':[],'R270':[]};reference=None
            for warmup in range(6):
                for comp in (OLD,NEW):
                    exe.unlink(missing_ok=True)
                    q=subprocess.run([str(comp),str(source),str(exe),'--wide-native'],
                        capture_output=True,timeout=20)
                    if q.returncode:raise RuntimeError((name,comp,q.stderr[-220:]))
            schedule=['R269','R270']*30;rng.shuffle(schedule)
            for ver in schedule:
                comp=OLD if ver=='R269' else NEW
                exe.unlink(missing_ok=True)
                start=time.perf_counter_ns()
                q=subprocess.run([str(comp),str(source),str(exe),'--wide-native'],capture_output=True,timeout=20)
                delta=(time.perf_counter_ns()-start)/1_000_000
                if q.returncode:raise RuntimeError((name,ver,q.stderr[-220:]))
                binary=exe.read_bytes()
                if reference is None:reference=binary
                if binary!=reference:raise RuntimeError((name,'ELF mismatch'))
                timings[ver].append(delta)
            results[name]={'R269_ms_median':round(statistics.median(timings['R269']),4),
                          'R270_ms_median':round(statistics.median(timings['R270']),4),
                          'ELF_bytes':len(reference),'byte_identical':True,
                          'n_each':len(timings['R269'])}
    target=ROOT/'benchmarks/r270/paired.json'
    target.write_text(json.dumps(results,indent=2)+'\n')
    print(json.dumps(results,indent=2))
if __name__=='__main__':main()
