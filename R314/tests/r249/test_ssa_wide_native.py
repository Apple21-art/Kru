#!/usr/bin/env python3
"""R249 real source/HIR/verified SSA/CFG -> IR32 -> wide native parity.
Python is a host-side test oracle, not part of the Kru compiler or runtime.
"""
from pathlib import Path
import random, subprocess, tempfile, hashlib

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
NATIVE=ROOT/'kru-wide180'

def call(*argv, timeout=30):
    return subprocess.run([str(a) for a in argv], cwd=ROOT,
                          capture_output=True, timeout=timeout)

def checked(argv, label):
    cp=call(*argv)
    assert cp.returncode==0,(label,cp.returncode,cp.stderr.decode(errors='replace'))

def run(path, expected):
    cp=call(path)
    assert cp.returncode==(expected&255),(path,cp.returncode,expected)

def compare(d,name,source,expected,staged=True):
    src=d/f'{name}.kru'; direct=d/f'{name}.ssa.elf'
    src.write_text(source)
    checked((KRU,'ssa-wide-native',src,direct),name+' direct')
    run(direct,expected)
    # Exactly the same binary as explicit verified SSA lowering, IR32 transport,
    # and native codegen; no semantic bridge with a different optimization set.
    if staged:
        sm=d/f'{name}.machine'; ir=d/f'{name}.krir32'; replay=d/f'{name}.replay.elf'
        checked((KRU,'emit-ssa-machine',src,sm),name+' SSA-lower')
        checked((KRU,'emit-ir32',sm,ir),name+' IR32')
        checked((KRU,'wide-native',ir,replay),name+' wide replay')
        run(replay,expected)
        assert direct.read_bytes()==replay.read_bytes(),name+' source/replay mismatch'
    return direct

def main():
    rng=random.Random(249_249)
    count=0
    with tempfile.TemporaryDirectory(prefix='kru-r249-') as tmp:
        d=Path(tmp)
        for idx in range(48):
            a,b,c=[rng.randint(1,44) for _ in range(3)]
            op=rng.choice(['+','^','&','|','-'])
            x=rng.randint(0,50)
            expected={'+' : lambda v,w:v+w,'^':lambda v,w:v^w,
                      '&':lambda v,w:v&w,'|':lambda v,w:v|w,
                      '-':lambda v,w:v-w}[op](x+a,b)
            src=(f'fn helper(n:i32)->i32 {{ret (n+{a}){op}{b};}}\n'
                 f'fn main()->i32 {{ret helper({x});}}\n')
            compare(d,f'arith-{idx}',src,expected)
            count+=1
        for n in (0,1,2,3,7,31,64,255,999):
            src=('fn count(n:i32)->i32 {if n==0 {ret 0;} ret 1+count(n-1);}\n'
                 f'fn main()->i32 {{ret count({n});}}\n')
            compare(d,f'recurse-{n}',src,n)
            count+=1
        for n in (1,3,7,29):
            src=('fn double(x:f64)->f64 {ret x * float64(2);}\n'
                 f'fn main()->i32 {{ret double(float64({n}))==float64({2*n});}}\n')
            compare(d,f'float-{n}',src,1)
            count+=1
        # Several hundred functions exercise the wide backend and shared
        # HIR/SSA bridge in the same compilation; not just a one-function test.
        funcs=['fn main()->i32 {ret f0(37); }']
        for i in range(500):
            e=f'f{i+1}(a)' if i<499 else 'a'
            funcs.append(f'fn f{i}(a:i32)->i32 {{ret {e};}}')
        compare(d,'chain501','\n'.join(funcs)+'\n',37)
        count+=1
        # Rejected cases leave no partial executable. In particular, a caller
        # must not use this mode as an IR32 packet validation bypass.
        # R254 supports fenv; raw Linux syscall remains unsupported in strict IR32.
        src=d/'unsupported.kru'; src.write_text('fn main()->i32 {let p:i64=linux_syscall(39);ret 0;}\n')
        packet=d/'packet.krir32';checked((KRU,'emit-ir32',src,packet),'IR32 fixture')
        for name,inp in [('unsupported',src),('packet',packet)]:
            out=d/f'{name}.elf';out.unlink(missing_ok=True)
            p=call(KRU,'ssa-wide-native',inp,out)
            assert p.returncode!=0 and not out.exists(),(name,p.stderr)
        # Raw Machine/HIR input are forbidden for provenance rather than
        # silently claiming they passed source ownership checks.
        valid=d/'raw-source.kru';valid.write_text('fn main()->i32 {ret 7;}\n')
        raw=d/'raw.krmach'; hir=d/'raw.krhir'
        checked((KRU,'emit-ir',valid,raw),'raw fixture')
        checked((KRU,'emit-hir',valid,hir),'HIR fixture')
        for name,inp in [('raw',raw),('hir',hir)]:
            out=d/f'{name}.elf';out.unlink(missing_ok=True)
            p=call(KRU,'ssa-wide-native',inp,out)
            assert p.returncode!=0 and not out.exists(),(name,p.stderr)
        count+=4
        # Existing fast path remains byte-identical when invoked either from
        # the driver or from the native compiler directly.
        old_src=d/'fast.kru';old_src.write_text('fn main()->i32 {ret 41;}\n')
        pub=d/'fast-public.elf';raw_elf=d/'fast-direct.elf'
        checked((KRU,'wide-native',old_src,pub),'public fast')
        checked((NATIVE,old_src,raw_elf,'--wide-native'),'direct fast')
        assert pub.read_bytes()==raw_elf.read_bytes()
        run(pub,41)
        count+=1
    print(f'R249 SSA/WIDE SOURCE PARITY PASS: {count} groups')
if __name__=='__main__':main()
