"""Exercise capacity-only CFG lowering and the exact PHI parallel transfer scheduler."""
import argparse
from collections import Counter
import itertools
import json
import os
from pathlib import Path
import random
import shutil
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
OLD,=(ROOT/'.kru-releases').glob('r311-*/kru-ssa')
MODELS=('qemu64','Conroe','Nehalem','Haswell-noTSX','Opteron_G3,-misalignsse')
MASK=(1<<32)-1


def run(args,data=None,env=None):
    return subprocess.run(args,input=data,capture_output=True,timeout=30,env=env)


def must(cmd,env=None):
    r=run(cmd,env=env)
    assert (r.returncode,r.stdout,r.stderr)==(0,b'',b''),(cmd,r)


def schedule(w):
    src=w/'harness.S'
    src.write_text('.include "compiler/ssa/ssa37.S"\n.include "tests/r312/edge_harness.S"\n')
    obj=w/'harness.o';exe=w/'harness'
    must(['as','--64','--defsym','KRU_R309_CAPACITY=1','--defsym','KRU_R312_SPARSE=1','-I',ROOT,'-o',obj,src])
    must(['ld','-e','r312_test_edges','-o',exe,obj])
    rng=random.Random(31285)
    jobs=[]
    for n in range(1,7):
        for perm in itertools.permutations(range(n)):jobs.append(list(enumerate(perm)))
    for n in (8,15,63,64,127,128,192,240):
        for _ in range(8):
            targets=rng.sample(range(254),n)
            jobs.append([(d,rng.choice(targets)) for d in targets])
    old=[rng.getrandbits(64) for _ in range(255)]
    longest=0;cyclic=0
    for pairs in jobs:
        pairs=[(d,s) for d,s in pairs if d!=s]
        data=bytes([len(pairs),*(x for pair in pairs for x in pair)])
        r=run([exe],data)
        assert r.returncode==0 and not r.stderr
        state=old.copy();want=old.copy()
        for d,s in pairs:want[d]=old[s]
        count=0
        for op,d,s,b,v in struct.iter_unpack('<4BI',r.stdout):
            assert op==11 and b==v==0 and max(d,s)<=254
            state[d]=state[s];count+=1
        assert state[:254]==want[:254] and len(pairs)<=count<=len(pairs)*2
        longest=max(longest,count);cyclic+=count>len(pairs)
    return {'simultaneous_move_sets':len(jobs),'sets_requiring_cycle_scratch':cyclic,'maximum_emitted_moves':longest}


def make(nsteps,shape):
    rng=random.Random(nsteps+3127)
    vals=[rng.randrange(1,128) for _ in range(nsteps)]
    pre='fn calculate(n:u32)->u32{var a:=n;var b:=n+99u32;var c:=n+777u32;var x:=n;'
    pre+=''.join(f'x=(x+{k}u32)*3u32;\n' for k in vals)
    if shape=='nested':
        body='var i:=0u32;while i<n{var j:=0u32;while j<i{let t:=a;a=b;b=c;c=t^x;j+=1u32;}i+=1u32;}'
    elif shape=='diamond':
        body='if (n&1u32)==0u32{a=x^b;b=c+x;}else{b=x^c;a=b+7u32;}if n>3u32{c=a^b;}'
    else:
        body='var i:=0u32;while i<n{if (i&1u32)==0u32{let t:=a;a=b;b=t;}else{let t:=b;b=c;c=t;}i+=1u32;}'
    prefix=pre+body+'ret ((a*3u32+b)*5u32+c)^x;}\n'
    checks=[]
    for n in range(1,9):
        a=n;b=n+99;c=n+777;x=n
        for k in vals:x=((x+k)*3)&MASK
        if shape=='nested':
            for i in range(n):
                for _ in range(i):a,b,c=b,c,a^x
        elif shape=='diamond':
            if n%2==0:a,b=x^b,(c+x)&MASK
            else:b=x^c;a=(b+7)&MASK
            if n>3:c=a^b
        else:
            for i in range(n):
                if i%2==0:a,b=b,a
                else:b,c=c,b
        value=(((a*3+b)*5+c)&MASK)^x
        checks.append(f'if n=={n}{{assert_equal(v,{value}u32);ret 19;}}')
    return prefix+'pub fn main(n:i32)->i32{let v:=calculate(cast<u32>(n));'+''.join(checks)+'ret 97;}'


def mixed(w):
    # Long u32 prefix forces slot reuse. A u64 rotation crosses a loop
    # backedge and a conditional checked narrowing must still trap.
    chunks=['fn mixed(n:i32)->u64{var x:=cast<u32>(n);']
    for i in range(68):
        chunks.append(f'x=(x+{i+1}u32)*3u32;')
    chunks.append('var a:=18364758544493064720u64;var b:=9223372036854775809u64;var i:=0i32;')
    chunks.append('while i<n{let t:=a;a=b;b=t^cast<u64>(x);i+=1;}')
    chunks.append('if n==6{ret cast<u64>(cast<u32>(a));}ret a^(b+cast<u64>(x));}')
    want=[]
    for n in range(1,7):
        x=n
        for i in range(68):x=((x+i+1)*3)&MASK
        a=18364758544493064720;b=9223372036854775809
        for _ in range(n):a,b=b,a^x
        want.append(a^((b+x)&((1<<64)-1)))
    chunks.append('pub fn main(n:i32)->i32{let x:=mixed(n);')
    for n,val in enumerate(want[:5],1):
        chunks.append(f'if n=={n}{{assert_equal(x,{val}u64);ret 19;}}')
    chunks.append('ret 97;}')
    src=w/'mixed.kru';src.write_text('\n'.join(chunks))
    ir=w/'mixed.ssa';must([KRU,'typed-ssa',src,ir])
    old=run([OLD],ir.read_bytes())
    assert old.returncode>0 and b'254 Machine' in old.stderr
    for mode,env in [('build',None),('unified-build',dict(os.environ,KRU_FUSED='0'))]:
        exe=w/('mixed-'+mode)
        must([KRU,mode,'--compact',src,exe],env)
        if mode=='build':base=exe.read_bytes()
        else:assert exe.read_bytes()==base
        for n in range(1,7):
            r=run([exe,*(['x']*(n-1))])
            assert (r.returncode,r.stdout,r.stderr)==((101,b'',b'kru: invalid integer operation\n') if n==6 else (19,b'',b'')),(n,r)
    return {'mixed_width_valid_results':10,'checked_narrowing_traps':2}


def check(w,guest):
    counts=Counter()
    for shape in ('diamond','swaps','nested'):
        for nsteps in (65,70,75):
            sub=w/(shape+str(nsteps));sub.mkdir();src=sub/'case.kru';src.write_text(make(nsteps,shape))
            ssa=sub/'ir';must([KRU,'typed-ssa',src,ssa])
            old=run([OLD],ssa.read_bytes())
            assert old.returncode>0 and b'254 Machine' in old.stderr and not old.stdout,(shape,nsteps,old)
            for name,env in [('build',None),('unified-build',dict(os.environ,KRU_FUSED='0'))]:
                out=sub/name;must([KRU,name,src,out],env)
                if name=='build':ref=out.read_bytes()
                else:assert out.read_bytes()==ref
                for n in range(1,9):
                    r=run([out,*(['x']*(n-1))])
                    assert (r.returncode,r.stdout,r.stderr)==(19,b'',b''),(shape,nsteps,n,r)
                    counts['cfg_full_width_executions']+=1
                if guest and name=='build' and nsteps==70:
                    for cpu in MODELS:
                        for n in (1,8):
                            r=run([guest,'-cpu',cpu,out,*(['x']*(n-1))])
                            assert (r.returncode,r.stdout,r.stderr)==(19,b'',b'')
                            counts['cfg_guest_full_width_executions']+=1
            counts['r311_rejections_now_lowered']+=1
    return dict(counts,**schedule(w),**mixed(w))


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--qemu',action='store_true')
    a=p.parse_args()
    guest=(os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')) if a.qemu else None
    if a.qemu and not guest:p.error('qemu-x86_64 required')
    with tempfile.TemporaryDirectory(prefix='kru312-cfg-') as d:
        print(json.dumps(check(Path(d),guest),indent=2))
