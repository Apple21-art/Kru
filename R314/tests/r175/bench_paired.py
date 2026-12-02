#!/usr/bin/env python3
"""Development-only warm, randomized, paired R174 vs R175 compile timing.

The raw JSON contains every timing, compile/run outcome, binary hash and size.
Not a CPU performance win claim; A/A noise and host identity are recorded.
"""
import argparse
from pathlib import Path
import hashlib
import json
import os
import platform
import random
import statistics
import subprocess
import tempfile
import time
ROOT=Path(__file__).resolve().parents[2]
CASES={
    'constant-branch':'fn main()->i32 {if 3<4 {ret 2;} ret 3;}',
    'wide-arithmetic':'fn main()->i32 {let a:i64=10i64;let b:i64=20i64;ret cast<i32>(a+b);}',
    'dynamic-loop':'fn main(x:i32)->i32 {var s:=0;for i in 0..40 {s+=i+x;}ret s&255;}',
}
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--baseline',type=Path,required=True)
    ap.add_argument('--pairs',type=int,default=40)
    args=ap.parse_args()
    old=(args.baseline/'kru').resolve();new=ROOT/'kru'
    assert old.is_file() and new.is_file()
    out=ROOT/'docs/evidence/r175';out.mkdir(parents=True,exist_ok=True)
    env={**os.environ,'PATH':'/nonexistent'}
    rng=random.Random(0x17555)
    report={'baseline':str(args.baseline.name),'candidate':'R175','target':platform.platform(),
            'cpu':next((s.split(':',1)[1].strip() for s in Path('/proc/cpuinfo').read_text().splitlines()
                         if s.startswith('model name')), 'unknown'),
            'threads':1,'warm_cache':True,'paired_trials':args.pairs,'data':{},'same_binary_control':[]}
    with tempfile.TemporaryDirectory(prefix='r175-bench-') as temp:
        p=Path(temp);src=p/'case.kru';exe=p/'out'
        def build(binary,cmd):
            t0=time.perf_counter_ns()
            r=subprocess.run([str(binary),cmd,str(src),str(exe)],env=env,capture_output=True,timeout=10)
            elapsed=time.perf_counter_ns()-t0
            assert r.returncode==0,(binary,cmd,r.stderr)
            emitted=exe.read_bytes()
            status=subprocess.run([str(exe)],env=env,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE,timeout=10).returncode
            return {'ns':elapsed,'bytes':len(emitted),'sha256':hashlib.sha256(emitted).hexdigest(),'status':status}
        for key,source in CASES.items():
            src.write_text(source)
            blocks={}
            for cmd in ('build','fast-build'):
                build(old,cmd);build(new,cmd)
                pairs=[]
                for i in range(args.pairs):
                    binaries=[('old',old),('new',new)]
                    rng.shuffle(binaries)
                    record={}
                    for label,exe_binary in binaries:
                        record[label]=build(exe_binary,cmd)
                    assert record['old']['status']==record['new']['status']
                    pairs.append(record)
                old_med=statistics.median(x['old']['ns'] for x in pairs)
                new_med=statistics.median(x['new']['ns'] for x in pairs)
                blocks[cmd]={'old_median_ns':old_med,'new_median_ns':new_med,
                    'median_paired_ratio':statistics.median(x['new']['ns']/x['old']['ns'] for x in pairs),
                    'pairs':pairs}
            report['data'][key]=blocks
        src.write_text(CASES['dynamic-loop'])
        for i in range(args.pairs):
            first=build(new,'fast-build');second=build(new,'fast-build')
            assert first['sha256']==second['sha256']
            report['same_binary_control'].append(second['ns']/first['ns'])
    destination=out/'build-paired.json'
    destination.write_text(json.dumps(report,indent=2)+'\n')
    for name,rows in report['data'].items():
        for cmd,v in rows.items():
            x=v['pairs'][0]
            print(f'{name:16} {cmd:11} ratio {v["median_paired_ratio"]:.3f} old {x["old"]["bytes"]} new {x["new"]["bytes"]} bytes')
    print('A/A paired median',round(statistics.median(report['same_binary_control']),3),'raw',destination)
if __name__=='__main__':main()
