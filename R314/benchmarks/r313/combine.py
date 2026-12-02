"""Time one-shot and reusable IEEE CRC concatenation against the installed zlib."""
import argparse
import ctypes
import ctypes.util
import json
import os
from pathlib import Path
import random
import statistics
import sys
import tempfile
from suite import ROOT, run

sys.path.insert(0,str(ROOT/'tests/r313'))
from test_speed import apply_matrix, powers

N=32768
LENGTH=4096


def measure(w,rounds):
    cpu=max(os.sched_getaffinity(0))
    os.sched_setaffinity(0,{cpu})
    column=powers(0xedb88320)[12]
    answers=[]
    for n in (1,2):
        y=x=n
        for _ in range(N):
            x=(x*1664525+1013904223)&0xffffffff
            y=apply_matrix(column,y)^x
        answers.append(y)
    gcc=os.getenv('KRU_BENCH_GCC','gcc')
    timer=w/'timer'
    run([gcc,'-O2',ROOT/'benchmarks/r310/time_child.c','-o',timer])
    z=ctypes.CDLL(ctypes.util.find_library('z') or 'libz.so.1')
    z.zlibVersion.restype=ctypes.c_char_p
    result={'independent_results':answers,'updates':N,'chunk_bytes':LENGTH,'rounds':rounds,
            'zlib_version':z.zlibVersion().decode(),'gcc':run([gcc,'--version']).decode().splitlines()[0],
            'cpu_number':cpu,'routes':{}}
    for cached in (False,True):
        for kru in (False,True):
            name=('kru' if kru else 'zlib')+('-precomputed' if cached else '-direct')
            exe=w/name
            if kru:
                source=w/'case.kru'
                setup=f'let factor:=c::ieee_factor({LENGTH}u64);' if cached else ''
                expr='c::ieee_apply(y,x,factor)' if cached else f'c::ieee(y,x,{LENGTH}u64)'
                source.write_text('use std::bytes::crc32::combine as c;\npub fn main(n:i32)->i32{var x:=cast<u32>(n);var y:=x;var i:=0u32;'+setup+
                    f'while i<{N}u32{{x=x*1664525u32+1013904223u32;y={expr};i+=1u32;}}'+
                    f'if n==1{{assert_equal(y,{answers[0]}u32);ret 19;}}assert_equal(y,{answers[1]}u32);ret 19;}}')
                cmd=[ROOT/'kru','build','--speed',source,exe]
            else:
                source=w/'case.c'
                setup=f'uLong op=crc32_combine_gen({LENGTH});' if cached else ''
                expr='crc32_combine_op(y,x,op)' if cached else f'crc32_combine(y,x,{LENGTH})'
                source.write_text('#include <zlib.h>\n#include <stdint.h>\nint main(int n,char**v){uint32_t x=n,y=x;'+setup+
                    f'for(unsigned i=0;i<{N};++i){{x=x*1664525u+1013904223u;y={expr};}}'+
                    f'return y==(n==1?{answers[0]}u:{answers[1]}u)?19:101;}}')
                cmd=[gcc,'-O3','-march=x86-64',source,'-lz','-o',exe]
            run(cmd)
            for args in ([],['x']):run([exe,*args],19)
            result['routes'][name]={'samples_ms':[],'source':source.read_text()}
    rng=random.Random(413)
    names=list(result['routes'])
    for _ in range(rounds):
        rng.shuffle(names)
        for name in names:
            row=result['routes'][name]
            row['samples_ms'].append(int(run([timer,w/name],19))/1e6)
    for row in result['routes'].values():row['median_ms']=statistics.median(row['samples_ms'])
    return result


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('output',type=Path)
    ap.add_argument('--rounds',type=int,default=31)
    a=ap.parse_args()
    if a.rounds<1:ap.error('rounds must be positive')
    with tempfile.TemporaryDirectory(prefix='kru313-combine-') as t:
        a.output.write_text(json.dumps(measure(Path(t),a.rounds),indent=2)+'\n')
