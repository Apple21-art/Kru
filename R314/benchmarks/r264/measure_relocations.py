#!/usr/bin/env python3
"""R263 vs R264 IR32 relocation-state benchmark (development-only Python).

Paired, alternated runs of *identical* fully-typed IR32 input.  No JIT, C,
LLVM or Python runtime participates in Kru compilation/generated executables.
"""
import json
import os
import statistics
import struct
import subprocess
import tempfile
import time
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
NEW=ROOT/'kru-wide180'
BASE=Path(os.environ.get('KRU_R263_REFERENCE','')) if os.environ.get('KRU_R263_REFERENCE') else None
if not BASE or not BASE.is_file():
    raise SystemExit('Set KRU_R263_REFERENCE to the original untouched R263 compiler')

def rec(op,d=0,a=0,b=0,imm=0):
    return struct.pack('<BBHIIII',op,0,0,d,a,b,imm)

def packet(n):
    ops=rec(1,0,imm=0)+rec(1,1,imm=1)+(rec(2,0,0,1)*n)+rec(6,0)
    count=n+3
    return (b'KRMIR242'+struct.pack('<II',1,count)+struct.pack('<IIII',0,count,0,0)
            +ops+b'KRMTYP42'+struct.pack('<II',1,count)+bytes([1])+bytes(16)
            +struct.pack('<I',2)+bytes([1,1,0]))

def compile_once(compiler,src,out):
    out.unlink(missing_ok=True)
    start=time.perf_counter_ns()
    p=subprocess.run([str(compiler),str(src),str(out),'--wide-native'],
                     capture_output=True,input=b'',timeout=30)
    dt=(time.perf_counter_ns()-start)/1e6
    if p.returncode or not out.exists():
        raise RuntimeError(f'{compiler} failed: {p.returncode}: {p.stderr[-300:]}')
    return dt

with tempfile.TemporaryDirectory(prefix='kru-r264-measure-') as td:
    d=Path(td);src=d/'bench.krir32';src.write_bytes(packet(140000))
    a=d/'base.elf';b=d/'new.elf';samples={'r263':[],'r264':[]}
    # Both orderings appear equally often; warmup runs are excluded.
    for i in range(35):
        pair=[('r263',BASE,a),('r264',NEW,b)]
        if i%2:pair.reverse()
        for name,compiler,out in pair:
            ms=compile_once(compiler,src,out)
            if i>=5:samples[name].append(ms)
    old=a.read_bytes();new=b.read_bytes()
    if old!=new:
        raise AssertionError('Paired ELF bytes differ!')
    runtime=subprocess.run([str(b)],capture_output=True,input=b'',timeout=10)
    if (runtime.returncode,runtime.stdout,runtime.stderr)!=(140000&255,b'',b''):
        raise AssertionError('Independent executable result mismatch')
    result={'record_count':140003,'input_bytes':src.stat().st_size,
            'generated_elf_bytes':len(new),'elf_byte_identical':True,
            'runs_per_compiler':30,'warmups':5,
            'median_ms':{name:round(statistics.median(x),4) for name,x in samples.items()},
            'p10_ms':{name:round(sorted(x)[2],4) for name,x in samples.items()},
            'p90_ms':{name:round(sorted(x)[26],4) for name,x in samples.items()}}
    print(json.dumps(result,indent=2))
