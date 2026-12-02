#!/usr/bin/env python3
"""Paired R260/R261 source-level benchmark with output hashes and exit oracles.
Use --reference PATH for exact untouched R260 compiler binary.
"""
from pathlib import Path
import argparse, hashlib, json, statistics, subprocess, tempfile, time, sys
HERE=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(HERE/'tests'/'r261'))
from test_hash_hardening import collisions, fnv32, chain_fns, locals_src

p=argparse.ArgumentParser()
p.add_argument('--reference',required=True,type=Path)
p.add_argument('--current',type=Path,default=HERE/'kru-wide180')
p.add_argument('--measured',type=int,default=25)
p.add_argument('--warmup',type=int,default=5)
p.add_argument('--out',type=Path,default=HERE/'benchmarks'/'r261'/'results.json')
a=p.parse_args()
older=a.reference.resolve();newer=a.current.resolve()
assert older.is_file() and newer.is_file()

fns=lambda n:'fn main()->i32 {ret unit'+str(n-1)+'();}\n'+''.join(f'fn unit{i}()->i32 {{ret {i%101};}}\n' for i in range(n))
locals_chain=lambda n:'fn main()->i32 {\nlet v0:i32=0;\n'+''.join(f'let v{i}:i32=v{i-1}+1;\n' for i in range(1,n))+f'ret v{n-1};\n}}\n'
legacy_names=collisions(lambda x:fnv32(x,8191),160,'legacy_fn_')
cases=[
 ('2 functions',fns(2),1),
 ('63 functions',fns(63),62),
 ('64 functions',fns(64),63),
 ('1,000 functions',fns(1000),999%101),
 ('4,000 functions',fns(4000),3999%101),
 ('63 locals',locals_chain(63),62),
 ('64 locals',locals_chain(64),63),
 ('1,000 locals',locals_chain(1000),999%256),
 ('3,500 locals',locals_chain(3500),3499%256),
 ('160 colliding FNV32 functions',chain_fns(legacy_names),91),
]
results={}
with tempfile.TemporaryDirectory(prefix='kru-r261-bench-') as td:
    d=Path(td)
    for name,code,expected in cases:
        src=d/'source.kru';src.write_text(code)
        out=d/'out.elf'
        hashes={};times={};sizes={}
        for key,compiler in (('r260',older),('r261',newer)):
            samples=[]
            for i in range(a.warmup+a.measured):
                out.unlink(missing_ok=True)
                st=time.perf_counter_ns()
                q=subprocess.run([compiler,src,out,'--wide-native'],input=b'',capture_output=True,timeout=25)
                us=(time.perf_counter_ns()-st)/1000
                assert q.returncode==0 and out.exists(),(name,key,'compile',q.stderr[-250:])
                if i==0:
                    r=subprocess.run([out],input=b'',capture_output=True,timeout=25)
                    assert r.returncode==expected%256,(name,key,'run',r.returncode,expected)
                    hashes[key]=hashlib.sha256(out.read_bytes()).hexdigest()
                    sizes[key]=out.stat().st_size
                if i>=a.warmup:samples.append(us)
            times[key]=statistics.median(samples)
        assert hashes['r260']==hashes['r261'],(name,'ELF changed',hashes)
        results[name]={'r260_ms':round(times['r260']/1000,4),
                       'r261_ms':round(times['r261']/1000,4),
                       'speedup':round(times['r260']/times['r261'],3),
                       'same_elf':True,'elf_bytes':sizes['r260']}
        print(name,results[name],flush=True)
a.out.parent.mkdir(parents=True,exist_ok=True)
a.out.write_text(json.dumps({'reference':str(older),'current':str(newer),
                             'warmup':a.warmup,'measured':a.measured,'cases':results},indent=2)+'\n')
