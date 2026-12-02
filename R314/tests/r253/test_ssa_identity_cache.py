#!/usr/bin/env python3
"""R253 SSA value-identity cache: native differential and fail-closed tests.

The compiler/executables use freestanding assembly; Python is test-only.
Check observable outputs independently against the preserved mature compiler.
"""
from pathlib import Path
import random, subprocess, tempfile, statistics, time, sys
ROOT = Path(__file__).resolve().parents[2]
KRU = ROOT / 'kru'
COUNTS = {}

def call(*args, timeout=12):
    return subprocess.run([str(x) for x in args], cwd=ROOT, input=b'', capture_output=True, timeout=timeout)

def compare(d, name, src, staged=False, expected=None):
    f=d/(name+'.kru'); f.write_text(src)
    a=d/(name+'.mature.elf'); b=d/(name+'.wide.elf')
    m=call(KRU,'build',f,a)
    w=call(KRU,'ssa-wide-native',f,b)
    assert w.returncode==0 and b.exists(), (name,'wide compile',w.stderr[-300:])
    y=call(b)
    if m.returncode==0:
        x=call(a)
        assert (x.returncode,x.stdout,x.stderr)==(y.returncode,y.stdout,y.stderr), (name,src,x,y)
        COUNTS['mature/wide observable parity']+=1
    else:
        # The mature compiler has a 254-vreg lowering limit, already
        # exceeded by ~30 joins; compare with an independent arithmetic
        # oracle instead of falsely claiming mature differential parity.
        assert expected is not None and b'capacity' in m.stderr, (name,m.stderr[-300:])
        assert (y.returncode,y.stdout,y.stderr)==(expected&255,b'',b''), (name,y,expected)
        COUNTS['capacity-independent arithmetic oracle']+=1
    if staged:
        s=d/(name+'.ssa.machine');i=d/(name+'.ir32');r=d/(name+'.replay.elf')
        for argv in ((KRU,'emit-ssa-machine',f,s),(KRU,'emit-ir32',s,i),(KRU,'wide-native',i,r)):
            z=call(*argv);assert z.returncode==0,(name,'staged',z.stderr[-300:])
        assert b.read_bytes()==r.read_bytes(),(name,'SSA->IR32 replay non-determinism')
        COUNTS['exact staged replay']+=1
    return b

def many_joins(k,n=3):
    return ('fn f(n:i32)->i32 {var x:i32=0;\n'+
            ''.join(f'if n < {i} {{x=x+1;}} else {{x=x+2;}}\n' for i in range(k))+
            f'ret x;}}\nfn main()->i32 {{ret f({n});}}\n')

def run():
    rng=random.Random(253_001)
    for x in ('mature/wide observable parity','capacity-independent arithmetic oracle','exact staged replay','safe failures','large joined CFGs'):
        COUNTS[x]=0
    with tempfile.TemporaryDirectory(prefix='kru-r253-ssa-') as t:
        d=Path(t)
        # Large, increasingly deep value webs. The 300-join regression
        # formerly took around 300ms because each identity proof retraversed
        # predecessors. It is not a permissive verifier bypass.
        for k in (1,2,4,8,15,30,50,100,200,300,500,1000,2000,3000):
            compare(d,f'joins-{k}',many_joins(k),staged=(k in (1,30,300,1000)),
                    expected=sum(1 if 3<i else 2 for i in range(k)))
            COUNTS['large joined CFGs']+=1
        # PHI inputs are different SSA versions of the SAME mutable home;
        # identity proof must not incorrectly identify unrelated source IDs.
        for idx in range(140):
            n=rng.randint(-20,35)
            a,b,c,d1=[rng.randrange(0,100) for _ in range(4)]
            src=f'''fn f(n:i32)->i32 {{
var x:i32={a};var y:i32={b};
if n < {c} {{x=x+{d1}; y=y+x;}} else {{y=y+{c};x=x+y;}}
if n < {d1} {{ x=x^y; }} else {{ y=y^x; }}
ret x-y;
}}
fn main()->i32 {{ret f({n});}}
'''
            compare(d,f'four-phi-{idx}',src,staged=idx<6)
        # Loop-carried identity, redefinition and copy cycles.
        for idx in range(90):
            n=rng.randint(0,150);bound=rng.randint(0,150)
            a=rng.randint(1,15);b=rng.randint(1,15)
            src=f'''fn f(n:i32,t:i32)->i32 {{
var x:i32=0;var y:i32=7;
for i in 0..n {{
if i < t {{x=x+{a};y=y^x;}} else {{x=x+{b};y=y+x;}}
}}
ret x^y;
}}
fn main()->i32 {{ret f({n},{bound});}}
'''
            compare(d,f'loop-phi-{idx}',src,staged=idx<5)
        # Multiple unrelated functions share the same arena, not SSA values.
        for idx in range(25):
            k=rng.randrange(5,25)
            src=('fn f(n:i32)->i32 {var x:i32=1;\n'+
                 ''.join(f'if n < {i} {{x=x+{i+1};}} else {{x=x-{i+1};}}\n' for i in range(k))+
                 'ret x;}\nfn g(n:i32)->i32 {var y:i32=3;\n'+
                 ''.join(f'if n < {i} {{y=y^{i+1};}} else {{y=y+{i+1};}}\n' for i in range(k))+
                 f'ret y;}}\nfn main()->i32 {{ret f({rng.randint(0,15)})+g({rng.randint(0,15)});}}\n')
            compare(d,f'functions-{idx}',src,staged=idx<5)
        # The source bridge retains its hard 32767-record compatibility limit.
        # Reject (never produce a partial executable or silently use legacy).
        source=d/'too-many-joins.kru';source.write_text(many_joins(3800))
        target=d/'too-many-joins.elf';p=call(KRU,'ssa-wide-native',source,target,timeout=20)
        assert p.returncode!=0 and not target.exists() and p.returncode>=0, p.stderr[-500:]
        COUNTS['safe failures']+=1
        # Warmups and repeated sample timing. Do not set brittle hard real-time
        # limits in a correctness suite: separate benchmarks compare versions.
        f=d/'bench.kru';f.write_text(many_joins(300))
        ms=[];result=None
        for z in range(9):
            target=d/'bench.elf';target.unlink(missing_ok=True)
            before=time.perf_counter_ns()
            p=call(KRU,'ssa-wide-native',f,target)
            elapsed=(time.perf_counter_ns()-before)/1e6
            assert p.returncode==0 and target.exists(),p.stderr
            if result is None:result=target.read_bytes()
            else:assert target.read_bytes()==result,'non-deterministic emitted ELF'
            if z>=2:ms.append(elapsed)
        print('R253 300-join median compile: %.3f ms (n=%d); output %d B' %
              (statistics.median(ms),len(ms),len(result)))
    print('R253 SSA CACHE PASS',COUNTS,'total',sum(COUNTS.values()))

if __name__=='__main__':run()
