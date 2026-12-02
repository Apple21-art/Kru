#!/usr/bin/env python3
"""Optional paired R65/R66 native loop benchmark; no host tools in Kru builds."""
from pathlib import Path
import hashlib,json,random,statistics,struct,subprocess,tempfile,time,platform
ROOT=Path(__file__).resolve().parents[1]
BASELINE=ROOT/'tests/r66/fixtures/r65-ssa37.elf.hex'
MACHINE=ROOT/'build/bootstrap/kru-machine37.elf'
R66=ROOT/'build/bootstrap/kru-ssa37.elf'
assert BASELINE.exists()
old=bytes.fromhex(BASELINE.read_text())

def run(cmd,inp=None):
    p=subprocess.run([str(x) for x in cmd],input=inp,capture_output=True,timeout=30)
    if p.returncode:raise RuntimeError((cmd,p.returncode,p.stderr[:300]))
    return p.stdout

results=[]
with tempfile.TemporaryDirectory(prefix='kru-ssa-bench-') as td:
    wd=Path(td);baseline=wd/'r65.elf';baseline.write_bytes(old);baseline.chmod(0o755)
    for workload,n in [('non_tail_add',2000000),('non_tail_add',10000000),('non_tail_mul',2000000)]:
        if workload=='non_tail_add':
            leaf='fn hot(a:i64,b:i64)->i64 { ret a+b }'
            step='x=hot(x,1i64);'
            expected=n
        else:
            leaf='fn hot(a:i64,b:i64)->i64 { ret a*b }'
            step='x=hot(x,1i64);'
            expected=1
        src=f'''{leaf}
pub fn main()->i32 {{
 var i:=0i64; var x:={'0i64' if workload=='non_tail_add' else '1i64'};
 while i < {n}i64 {{ {step} i=i+1i64; }}
 assert_equal(x,{expected}i64)
 ret 0
}}
'''
        (wd/'test.kru').write_text(src)
        run([ROOT/'kru','typed-hir',wd/'test.kru',wd/'input.hir'])
        hir=(wd/'input.hir').read_bytes()
        artifacts=[]
        for label,ssa in [('R65',baseline),('R66',R66)]:
            stream=run([ssa],hir)
            mach=run([ssa],stream)
            exe=run([MACHINE],mach)
            p=wd/(label+'.elf');p.write_bytes(exe);p.chmod(0o755)
            run([p]);artifacts.append((label,p,exe))
        rng=random.Random(0x661EAF+n)
        samples={k:[] for k,_,_ in artifacts}
        for rep in range(17):
            order=artifacts[:];rng.shuffle(order)
            for label,p,_ in order:
                start=time.perf_counter_ns();run([p]);samples[label].append((time.perf_counter_ns()-start)/1e6)
        a=statistics.median(samples['R65']);b=statistics.median(samples['R66'])
        row={'workload':workload,'iterations':n,'median_ms':{'R65':a,'R66':b},'speedup':a/b,'samples_ms':samples,
             'elf_bytes':{label:len(buf) for label,_,buf in artifacts},'sha256':{label:hashlib.sha256(buf).hexdigest() for label,_,buf in artifacts}}
        results.append(row)
        print(f'{workload} {n:,} iterations R65={a:.3f} ms R66={b:.3f} ms speedup={a/b:.2f}x',flush=True)
report={'environment':{'platform':platform.platform(),'machine':platform.machine()},'method':'17 interleaved process invocations per compiled freestanding executable, one warmup each, full-width assert on result. Process launch included; developer toolchain only.','results':results}
p=ROOT/'docs/verification/r66/paired-inlining.json';p.parent.mkdir(parents=True,exist_ok=True)
p.write_text(json.dumps(report,indent=2)+'\n')
