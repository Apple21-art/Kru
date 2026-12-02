#!/usr/bin/env python3
"""Development-only oracle for the native numerical dispatcher.

This tool uses Python ONLY for testing. Normal Kru numeric execution is pinned
first-party machine code and does not invoke Python, GCC, Bash, or a linker.
"""
import argparse
import hashlib
import os
from pathlib import Path
import random
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
BASE = Path(__file__).resolve().parent

def invoke(root, cmd, *, env=None):
    start = time.perf_counter_ns()
    p = subprocess.run([str(root/'kru'), *cmd], capture_output=True, timeout=60, env=env)
    elapsed = (time.perf_counter_ns()-start)/1e6
    return p, elapsed

def verify_baseline(d, root, baseline):
    successes = 0
    for size in (0, 4, 4096, 65536, 1048576):
        r = random.Random(941010 + size)
        (d/'a').write_bytes(r.randbytes(size))
        (d/'b').write_bytes(r.randbytes(size))
        for family in ('numeric41', 'numeric'):
            for op in ('i32-add','i32-sum','f64-add','f64-mul','f64-dot','f64-sum'):
                args = [family,op,str(d/'a')]
                if op in ('i32-add','f64-add','f64-mul','f64-dot'):
                    args.append(str(d/'b'))
                bcmd = args+[str(d/'baseline.out')]
                ncmd = args+[str(d/'native.out')]
                if baseline:
                    b, _ = invoke(baseline, bcmd)
                    b_bytes = (d/'baseline.out').read_bytes() if b.returncode == 0 else None
                else:
                    # The same pinned numerical runtime, called directly with stdout.
                    # This validates launcher semantics without needing an older archive.
                    runtime = root/'runtime/prebuilt'/('kru-numeric41.elf' if family == 'numeric41' else 'kru-numeric42.elf')
                    b = subprocess.run([str(runtime),*args[1:]],capture_output=True,timeout=60)
                    b_bytes = b.stdout if b.returncode == 0 else None
                n, _ = invoke(root, ncmd)
                assert b.returncode == n.returncode, (size,family,op,b.returncode,n.returncode,n.stderr)
                if b.returncode == 0:
                    actual = (d/'native.out').read_bytes()
                    assert b_bytes == actual, (size,family,op)
                    if op == 'i32-add':
                        import struct
                        aa=(d/'a').read_bytes();bb=(d/'b').read_bytes()
                        oracle=b''.join(struct.pack('<I',(x[0]+y[0])&0xffffffff) for x,y in zip(struct.iter_unpack('<I',aa),struct.iter_unpack('<I',bb)))
                        assert oracle == actual,(size,family,op,'independent i32 oracle')
                    if op == 'i32-sum':
                        import struct
                        aa=(d/'a').read_bytes()
                        oracle=struct.pack('<I',sum(x[0] for x in struct.iter_unpack('<I',aa))&0xffffffff)
                        assert oracle == actual,(size,family,op,'independent sum oracle')
                successes += 1
    return successes

def reject_bad(root,d):
    bad = d/'bad'
    bad.write_bytes(b'\x03'*7)
    a = d/'a'; b=d/'b'
    a.write_bytes(b'\x02'*4096); b.write_bytes(b'\x09'*4096)
    target=d/'safe-output'; target.write_bytes(b'DO-NOT-REPLACE')
    baseline_hash=hashlib.sha256(target.read_bytes()).digest()
    scenarios=[['numeric41','i32-add',str(a),str(b),str(target),'extra'],
               ['numeric41','not-a-real-op',str(a),str(target)],
               ['numeric','i32-sum',str(d/'missing'),str(target)],
               ['numeric','i32-add',str(a),str(d/'missing'),str(target)],
               ['numeric','i32-add',str(a),str(b),str(d)],
               ['numeric41','i32-add',str(bad),str(b),str(target)]]
    symlink=d/'aliased';symlink.symlink_to(a)
    scenarios.extend([['numeric','i32-sum',str(symlink),str(target)],
                      ['numeric41','i32-sum',str(a),str(symlink)]])
    for args in scenarios:
        p,_=invoke(root,args)
        assert p.returncode!=0, (args,p.returncode,p.stderr)
        assert hashlib.sha256(target.read_bytes()).digest()==baseline_hash, args
    assert not list(d.glob('.kru-tmp-*')), 'temporary output leaked on error'
    return len(scenarios)

def tamper(root,d):
    # Pin integrity both native machine image and R0/R2 rebuild source evidence.
    files=[root/'runtime/prebuilt/kru-numeric41.elf',
           root/'runtime/numeric41/kru_numeric41_cli.bundle.hex',
           root/'runtime/numeric41/kru_numeric41_cli.elf.hex',
           root/'runtime/prebuilt/kru-numeric42.elf',
           root/'runtime/numeric42/kru_numeric42_cli.bundle.hex',
           root/'runtime/numeric42/kru_numeric42_cli.elf.hex']
    checks = 0
    a=d/'a';a.write_bytes(b'\x01'*1024)
    for f in files:
        original=f.read_bytes()
        try:
            data=bytearray(original)
            i=min(len(data)//2,64)
            data[i]^=1
            f.write_bytes(data)
            p,_=invoke(root,['numeric41' if '41' in str(f) else 'numeric', 'i32-sum',str(a),str(d/'tampered.out')])
            assert p.returncode==78,(f,p.returncode,p.stderr)
            assert not (d/'tampered.out').exists(),f
        finally:
            f.write_bytes(original)
        checks+=1
    return checks

def benchmark(root,baseline,d,trials):
    rows={}
    r=random.Random(930010)
    for size in (4096,1<<20,16<<20):
        (d/'a').write_bytes(r.randbytes(size))
        for family in ('numeric41','numeric'):
            runs={'R93':[],'R94':[]}
            command=['i32-sum',str(d/'a')]
            # Paired interleaving suppresses systematic warm-cache order bias.
            for i in range(trials+2):
                order=('R93','R94') if i%2==0 else ('R94','R93')
                for label in order:
                    args=[family,*command,str(d/f'{label}.{family}.output')]
                    if label == 'R93' and baseline is None:
                        binary=root/'runtime/prebuilt'/('kru-numeric41.elf' if family=='numeric41' else 'kru-numeric42.elf')
                        start=time.perf_counter_ns()
                        p=subprocess.run([str(binary),*args[1:-1]],stdout=subprocess.DEVNULL,stderr=subprocess.PIPE,timeout=60)
                        elapsed=(time.perf_counter_ns()-start)/1e6
                    else:
                        p,elapsed=invoke(baseline if label=='R93' else root,args)
                    assert p.returncode==0,(size,label,family,p.stderr)
                    if i>=2:runs[label].append(elapsed)
            med0=statistics.median(runs['R93']);med1=statistics.median(runs['R94'])
            rows[f'{family}:{size}']={'R93_ms':round(med0,4),'R94_ms':round(med1,4),'speedup':round(med0/med1,2),
                                       'R93_trials_ms':runs['R93'],'R94_trials_ms':runs['R94']}
    return rows

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--baseline',type=Path,help='optional previous R93 release for matched public command timing; omitted = direct native pinned runtime oracle')
    p.add_argument('--trials',type=int,default=9)
    p.add_argument('--no-tamper',action='store_true')
    p.add_argument('--output',type=Path)
    args=p.parse_args()
    assert args.trials>=3
    with tempfile.TemporaryDirectory(prefix='kru-r94-oracle-') as td:
        d=Path(td)
        matches=verify_baseline(d,ROOT,args.baseline)
        rejects=reject_bad(ROOT,d)
        tampered=0 if args.no_tamper else tamper(ROOT,d)
        measurements=benchmark(ROOT,args.baseline,d,args.trials)
        result={'source':'Kru R94 native dispatcher vs '+('pinned R93' if args.baseline else 'direct pinned numerical runtime'),
                'oracle_cases':matches,'invalid_inputs_rejected':rejects,'tamper_rejections':tampered,
                'timing':measurements,'host':os.uname().nodename,'baseline_root':str(args.baseline) if args.baseline else None,
                'measurement_note':'Per-process time includes native launcher, SHA-256 pin verification, native streaming and atomic output; OS page caches warm, shared host, no CPU pinning. For i32-sum output is 4 bytes, measuring command overhead on inputs of various sizes.'}
    if args.output:
        args.output.parent.mkdir(parents=True,exist_ok=True)
        import json
        args.output.write_text(json.dumps(result,indent=2)+'\n')
    print('R94 PASS:',matches,'baseline-parity cases;',rejects,'invalid inputs rejected;',tampered,'pin-tamper rejections')
    for key,rs in measurements.items():print(key,f'{"R93" if args.baseline else "direct native"} {rs["R93_ms"]:.3f} ms; R94 {rs["R94_ms"]:.3f} ms; {rs["speedup"]}x')
if __name__=='__main__':main()
