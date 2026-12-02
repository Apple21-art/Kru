"""Warm, pinned public-build benchmark with verified complete numerical results."""
import argparse
from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import random
import re
import statistics
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'benchmarks/r309'))
import capacity

def require(args, *, status=0):
    result, duration=capacity.run(args)
    assert result.returncode==status,(args,result)
    return result,duration

def disassemble(path, *options):
    text=subprocess.check_output(['objdump','-D','--no-show-raw-insn','-b','binary','-m','i386:x86-64','-Mintel',*options,path],text=True)
    return [(int(m[1],16),m[2].strip()) for m in re.finditer(r'^\s*([a-f0-9]+):\s+([^\n]+)',text,re.M)]

def instructions(path, compiler, c_file, flags, wd):
    if compiler is None:
        rows=disassemble(path,'--start-address=512')
        calls=[int(op.split()[-1],16) for _,op in rows if op.startswith('call ')]
        if len(calls)==1:
            return {'standalone_leaf':False,'note':'No separate call into work in this program.'}
        assert len(calls)==2
        rows=rows[next(i for i,(address,_) in enumerate(rows) if address==calls[-1]):]
        rows=rows[:next(i for i,(_,s) in enumerate(rows) if s=='ret')+1]
    else:
        obj=wd/'kernel.o';raw=wd/'kernel.text'
        require([compiler,*flags[:6],'-c',c_file,'-o',obj])
        nm=subprocess.check_output(['nm','-S',obj],text=True)
        m=re.search(r'^([0-9a-f]+) ([0-9a-f]+) t work$',nm,re.M);assert m,nm
        start,size=[int(x,16) for x in m.groups()]
        require(['objcopy','-O','binary','--only-section=.text',obj,raw])
        assert raw.read_bytes()[start:start+size] in path.read_bytes()
        rows=disassemble(raw,f'--start-address={start}',f'--stop-address={start+size}')
    asm=[s for _,s in rows]
    return {'total':len(asm),'mnemonics':dict(Counter(s.split()[0] for s in asm)),
            'immediate_xors':sum(s.startswith('xor ') and ',0x' in s for s in asm),'assembly':asm}

def benchmark(wd, rounds):
    cpu=max(os.sched_getaffinity(0));os.sched_setaffinity(0,{cpu})
    old,=sorted((ROOT/'.kru-releases').glob('r309-*/kru'))
    gcc=os.getenv('KRU_BENCH_GCC','gcc');clang=os.getenv('KRU_BENCH_CLANG','clang')
    seed=json.loads((ROOT/'R309-Benchmarks.json').read_text());flags=seed['c_flags']
    (wd/'crt.S').write_text(seed['startup_assembly']);stub=wd/'crt.o'
    require(['as','--64','-o',stub,wd/'crt.S'])
    meter=wd/'meter';require([gcc,'-O2',ROOT/'benchmarks/r296/measure_child.c','-o',meter])
    timer=wd/'clock';require([gcc,'-O2','-Wall','-Wextra','-Werror',ROOT/'benchmarks/r310/time_child.c','-o',timer])
    def timed(argv, status, expected_stderr=b''):
        r,_=require([timer,*argv],status=status)
        assert r.stdout.strip().isdigit() and r.stderr==expected_stderr,(argv,r)
        return int(r.stdout)/1e6
    policy=ROOT/'benchmarks/r303/compact.ld'
    compact=['-ffunction-sections','-fdata-sections','-Wl,--gc-sections,-z,nosectionheader',f'-Wl,-T,{policy}']
    compilers={'r309':old,'r310':ROOT/'kru','gcc':gcc,'clang':clang,'gcc-compact':gcc,'clang-compact':clang}
    report={'clock':'CLOCK_MONOTONIC around posix_spawnp and blocking waitpid in a native measurement process','rounds':rounds,'logical_cpu':cpu,'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),
            'versions':{n:require([cc,'--version'])[0].stdout.decode().splitlines()[0] for n,cc in compilers.items()},
            'c_flags':flags,'extra_compact_flags':compact,'compact_script':policy.read_text(),'startup':seed['startup_assembly'],'cases':{}}
    rng=random.Random(31019)
    for size,repetitions in ((8,8192),(64,8192),(92,8192),(92,131072)):
        capacity.ITERATIONS=repetitions
        source,c_source,expected=capacity.make(size)
        ks=wd/'bench.kru';cs=wd/'bench.c';ks.write_text(source);cs.write_text(c_source)
        routes={};cmds={}
        for name,cc in compilers.items():
            dest=wd/name
            argv=[cc,'build',ks,dest] if name.startswith('r') else [cc,*flags,*(compact if name.endswith('compact') else []),cs,stub,'-o',dest]
            cmds[name]=argv
            first,_=require(argv)
            for args in ([],['x']):
                r,_=require([dest,*args],status=19);assert not r.stdout and not r.stderr
            row={'compile_diagnostics':first.stderr.decode(),'elf_bytes':dest.stat().st_size,'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),
                 'compile_ms':[],'runtime_ms':[],'compile_peak_kib':[],
                 'kernel':instructions(dest,None if name.startswith('r') else cc,cs,flags,wd)}
            dest.unlink()
            for _ in range(3):
                r,_=require([meter,*argv]);row['compile_peak_kib'].append(int(r.stdout));dest.unlink()
            routes[name]=row
        order=list(compilers)
        for _ in range(rounds):
            rng.shuffle(order)
            for name in order:
                dest=wd/name;row=routes[name]
                ct=timed(cmds[name],0,row['compile_diagnostics'].encode());rt=timed([dest],19)
                assert hashlib.sha256(dest.read_bytes()).hexdigest()==row['sha256']
                row['compile_ms'].append(ct);row['runtime_ms'].append(rt);dest.unlink()
        for row in routes.values():
            for field in ('compile_ms','runtime_ms','compile_peak_kib'):
                row['median_'+field]=statistics.median(row[field])
        report['cases'][f'{size}x{repetitions}']={'kru':source,'c':c_source,'expected_u32':expected,'routes':routes}
    return report

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('output',type=Path);parser.add_argument('--rounds',type=int,default=31)
    args=parser.parse_args()
    if args.rounds<1:parser.error('rounds must be positive')
    with tempfile.TemporaryDirectory(prefix='kru310-bench-') as w:
        args.output.write_text(json.dumps(benchmark(Path(w),args.rounds),indent=2)+'\n')
