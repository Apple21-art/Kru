#!/usr/bin/env python3
"""Paired in-process, full-width, same-source R63/R64 tail-call benchmark.
Host Python is used only as a *developer* measurement tool, not to compile Kru.
"""
import argparse
import ctypes
import json
import mmap
import random
import statistics
import struct
import subprocess
import tempfile
import time
from pathlib import Path

HERE=Path(__file__).resolve().parents[1]
SOURCE='''fn down(n:i64)->i64 { if n==0i64 {ret 42i64} ret down(n-1i64) }
pub fn main(n:i64)->i64 {ret down(n)}'''

def build(root,path):
    src=path/'tail.kru';mach=path/'tail.kmach'
    src.write_text(SOURCE)
    subprocess.run([root/'kru','typed-machine',src,mach],check=True,capture_output=True)
    native=subprocess.run([root/'build/bootstrap/kru-machine37.elf'],input=mach.read_bytes(),check=True,capture_output=True).stdout
    entry=0x209+struct.unpack_from('<i',native,0x205)[0]
    buf=mmap.mmap(-1,len(native),prot=7)
    buf.write(native)
    fn=ctypes.CFUNCTYPE(ctypes.c_uint64,ctypes.c_uint64)(ctypes.addressof(ctypes.c_char.from_buffer(buf))+entry)
    return native,buf,fn

p=argparse.ArgumentParser()
p.add_argument('--baseline-root',type=Path,required=True,help='Unmodified R63 project root')
p.add_argument('--trials',type=int,default=17)
p.add_argument('--depth',type=int,default=40000)
p.add_argument('--json',type=Path,default=HERE/'build/r64-tail-benchmark.json')
a=p.parse_args()
assert a.trials>=5 and 0<a.depth<=55000
with tempfile.TemporaryDirectory(prefix='kru-tail-pair-') as tmp:
    path=Path(tmp)
    old,oldbuf,oldfn=build(a.baseline_root,path)
    new,newbuf,newfn=build(HERE,path)
    fn={'R63':oldfn,'R64':newfn}
    for name,f in fn.items():
        for n in (0,1,10,500,a.depth):
            assert f(n)==42,(name,n,f(n))
    timings={name:[] for name in fn}
    rand=random.Random(64)
    for _ in range(a.trials):
        order=['R63','R64'];rand.shuffle(order)
        for name in order:
            start=time.perf_counter_ns()
            assert fn[name](a.depth)==42
            timings[name].append((time.perf_counter_ns()-start)/1e6)
    med={name:statistics.median(vals) for name,vals in timings.items()}
    report={'workload':'tail-recursive i64 countdown to zero',
        'depth':a.depth,'trials':a.trials,'warmup':[0,1,10,500,a.depth],
        'measurement':'in-process Python perf_counter_ns includes ctypes call, not process startup',
        'environment':'same machine and same source, interleaved paired order',
        'times_ms':timings,'median_ms':med,
        'speedup_R63_over_R64':med['R63']/med['R64'],
        'compiler_runtime_dependencies':'normal Kru build uses no host C/LLVM/assembler; Python used for this independent developer oracle'}
    a.json.parent.mkdir(exist_ok=True,parents=True)
    a.json.write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps({'median_ms':med,'speedup':report['speedup_R63_over_R64'],'trials':a.trials,'depth':a.depth},indent=2))
    del oldfn,newfn,fn
    oldbuf.close();newbuf.close()
