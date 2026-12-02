"""Measure the shipped strict compiler on the quotient and forced-spill fixtures."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import random
import statistics
import sys
import tempfile
from suite import ROOT,run

sys.path.insert(0,str(ROOT/'tests/r313'))
from test_division import CLI,streaming,chunks


def measure(w,rounds):
    cpu=max(os.sched_getaffinity(0));os.sched_setaffinity(0,{cpu})
    gcc=os.getenv('KRU_BENCH_GCC','gcc')
    timer=w/'timer';meter=w/'meter'
    run([gcc,'-O2',ROOT/'benchmarks/r310/time_child.c','-o',timer])
    run([gcc,'-O2',ROOT/'benchmarks/r296/measure_child.c','-o',meter])
    inputs={'requested_source':ROOT/'tests/r313/u64_div.kru','spill_ir':w/'pressure.ir'}
    inputs['spill_ir'].write_bytes(streaming(1,True))
    import struct
    rows={};cmds={}
    for case,src in inputs.items():
        for mode,flags in [('register',[]),('stack_only',['--stack-only'])]:
            key=case+'_'+mode
            out=w/'program';audit=w/'alloc'
            cmd=[CLI,'cfg-native',src,out,*flags];cmds[key]=cmd
            run(cmd)
            seed=struct.pack('>16Q',14,2,*range(2,16)) if case=='spill_ir' else b''
            value=7
            for i in range(2,16):value^=i
            expected=struct.pack('<Q',value) if seed else b''
            assert run([out],19,input=seed)==expected
            run([CLI,'emit-cfg-alloc',src,audit,*flags])
            stats=[]
            for argc,ret,buf in chunks(audit.read_bytes(),3):
                _,_,_,_,homes,assigned,spilled,frame,_,_=struct.unpack_from('<8s9I',buf)
                stats.append({'argc':argc,'stack_homes':homes,'register_assignments':assigned,
                              'spilled_intervals':spilled,'local_frame_bytes':frame})
            rows[key]={'bytes':out.stat().st_size,'image_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),
                       'input_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'function_allocation':stats,'build_ms':[],'peak_kib':[]}
            out.unlink();audit.unlink()
            for _ in range(7):
                rows[key]['peak_kib'].append(int(run([meter,*cmd])));out.unlink()
    order=list(cmds);rng=random.Random(35313)
    for _ in range(rounds):
        rng.shuffle(order)
        for key in order:
            rows[key]['build_ms'].append(int(run([timer,*cmds[key]]))/1e6);out.unlink()
    for r in rows.values():
        r['median_build_ms']=statistics.median(r['build_ms'])
        r['median_peak_kib']=statistics.median(r['peak_kib'])
    return {'logical_cpu':cpu,'compiler':run([CLI,'--version']).decode().strip(),'rounds':rounds,'measurements':rows}


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('output',type=Path);ap.add_argument('--rounds',type=int,default=31);a=ap.parse_args()
    if a.rounds<1:ap.error('rounds must be positive')
    with tempfile.TemporaryDirectory(prefix='kru313-division-bench-') as d:
        a.output.write_text(json.dumps(measure(Path(d),a.rounds),indent=2)+'\n')
