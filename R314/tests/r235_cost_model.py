#!/usr/bin/env python3
"""R235: generated executable/oracle tests for safe cost-based exclusion.

Python is an OFFLINE verification harness. Production Kru remains native ELF.
"""
from pathlib import Path
import subprocess, tempfile
ROOT = Path(__file__).resolve().parents[1]
WIDE = ROOT / 'kru-wide180'
OLD = ROOT / 'tests/r235/r234-reference'

def comp(src, path, *flags, compiler=WIDE):
    proc = subprocess.run([str(compiler), str(src), str(path), '--ssa-cfg', '--baseline', *flags],
                          timeout=40, capture_output=True)
    assert proc.returncode == 0, (src, flags, proc.stderr.decode(errors='replace'))
    return path

def executed(path, data=b''):
    proc = subprocess.run([str(path)], input=data, capture_output=True, timeout=10)
    return (proc.returncode, proc.stdout, proc.stderr)

def asm(path):
    return subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',
                                    '--start-address=256',str(path)], text=True, timeout=20)

def vector(path):
    s = asm(path)
    return 'punpcklbw' in s and 'psadbw' in s

def source(lim):
    return ('fn main()->i32 {let b:buffer=buf(256);'
            + (f'let n:i32={lim};' if lim is not None else 'let n:i32=getc();')
            + 'for i in 0..n {b[i]=113;}var x:i32=0;'
            + 'for j in 0..n {x+=b[j];}ret x;}')

def pressure_src():
    s='fn main()->i32 {let n:i32=getc();var x:i32=7;'
    s+=''.join(f'var hold{i}:i32=n+{i+1};' for i in range(32))
    for i in range(24):
        s+=f'var j{i}:i32=0;while j{i}<n {{x=(x*5+13)<<4;x=x^j{i};j{i}+=1;}}'
    return s+'ret x'+''.join(f'+hold{i}' for i in range(32))+';}'

def main():
    num=0
    with tempfile.TemporaryDirectory(prefix='kru-r235-') as td:
        t=Path(td)
        for lim in [0,1,2,7,15,16,31,32,33,47,63,127,255,None]:
            src=t/'source.kru';src.write_text(source(lim))
            best=comp(src,t/(f'best-{lim}.elf'))
            ref=comp(src,t/(f'scalar-{lim}.elf'),'--scalar-loops')
            old=comp(src,t/(f'old-{lim}.elf'),compiler=OLD) if OLD.exists() else None
            expect=lim is None or lim>=32
            assert vector(best)==expect, (lim,'vector gate',vector(best),expect)
            if old:
                assert vector(old),(lim,'old vector witness')
                if lim is not None and lim<32:
                    assert best.stat().st_size<old.stat().st_size,(lim,'small loop code size')
            for data in ([b''] if lim is not None else
                         [bytes([n]) for n in (0,1,15,16,31,32,33,63,127,255)]):
                got=executed(best,data)
                assert got==executed(ref,data),(lim,data,'scalar parity')
                if old: assert got==executed(old,data),(lim,data,'R234 parity')
                num+=1
        # Value at the join is not a singleton CONST: do not silently
        # classify a mutable source variable as a statically short bound.
        join=t/'join.kru'
        join.write_text('fn main()->i32 {let b:buffer=buf(256);var n:i32=16;'
                        'if getc()==0 {n=64;}for i in 0..n {b[i]=113;}'
                        'var x:i32=0;for j in 0..n {x+=b[j];}ret x;}')
        jbest=comp(join,t/'join-optimized.elf')
        jscalar=comp(join,t/'join-scalar.elf','--scalar-loops')
        assert vector(jbest), 'join may take 64 iterations, so SIMD is eligible'
        for arg in (0,1,127,255):
            data=bytes((arg,))
            assert executed(jbest,data)==executed(jscalar,data), ('join',arg)
            num+=1
        # Eight-plus recognized loops exercise the lazy one-time bound
        # provenance index, not just the short-function direct scanner.
        large_static=t/'large-static.kru'
        many=('fn main()->i32 {let b:buffer=buf(256);let n:i32=16;'
              +''.join(f'for i{k} in 0..n {{b[i{k}]=113;}}' for k in range(10))
              +'var z:i32=0;for j in 0..n {z+=b[j];}ret z;}')
        large_static.write_text(many)
        lsbest=comp(large_static,t/'large-static-best.elf')
        lsold=comp(large_static,t/'large-static-old.elf',compiler=OLD)
        lsscalar=comp(large_static,t/'large-static-scalar.elf','--scalar-loops')
        assert not vector(lsbest) and vector(lsold)
        assert lsbest.stat().st_size < lsold.stat().st_size
        assert executed(lsbest)==executed(lsold)==executed(lsscalar)
        num+=1
        # Any function-level proof table must reset before a following
        # function with a dynamic bound. No cross-function poisoning.
        mixed=t/'mixed-fn.kru'
        mixed.write_text('fn g(n:i32)->i32 {let b:buffer=buf(256);'
                         +'for i in 0..n {b[i]=113;}var z:i32=0;'
                         +'for j in 0..n {z+=b[j];}ret z;}'
                         +'fn main()->i32 {let b:buffer=buf(64);'
                         +'for q in 0..16 {b[q]=9;}return g(getc());}')
        # `return` is not Kru syntax; use explicit ret to preserve front-end
        # coverage of the language's actual return token.
        mixed.write_text(mixed.read_text().replace('return g(', 'ret g('))
        mopt=comp(mixed,t/'mixed-fn-best.elf')
        mref=comp(mixed,t/'mixed-fn-scalar.elf','--scalar-loops')
        for n in (0,1,31,32,64,127,255):
            data=bytes((n,))
            assert executed(mopt,data)==executed(mref,data),(n,'mixed function')
            num+=1
        high=t/'pressure.kru';high.write_text(pressure_src())
        balanced=comp(high,t/'pressure-balanced.elf')
        aggressive=comp(high,t/'pressure-aggressive.elf','--aggressive-loops')
        scalar=comp(high,t/'pressure-scalar.elf','--scalar-loops')
        old=comp(high,t/'pressure-old.elf',compiler=OLD) if OLD.exists() else None
        assert balanced.stat().st_size<aggressive.stat().st_size
        if old:
            assert balanced.stat().st_size<old.stat().st_size
            old_count=asm(old).count('shl    $0x4,')
            new_count=asm(balanced).count('shl    $0x4,')
            assert 24 < new_count < old_count,(old_count,new_count)
        for n in [0,1,2,5,16,31,63,127,255]:
            data=bytes((n,))
            got=executed(balanced,data)
            assert got==executed(aggressive,data)==executed(scalar,data)
            if old: assert got==executed(old,data)
            num+=1
        # Source-to-typed-Machine replay proves optimizer semantics do not
        # depend on unreproducible frontend metadata.
        src=t/'replay.kru';src.write_text(source(16))
        krmach=t/'replay.krmach'
        subprocess.run([str(ROOT/'kru'),'emit-ssa-machine',str(src),str(krmach)],
                       check=True, timeout=30,capture_output=True)
        srcout=comp(src,t/'source.elf')
        pktout=comp(krmach,t/'packet.elf')
        assert srcout.read_bytes()==pktout.read_bytes(), 'typed Machine replay differs'
        public=t/'public.elf'
        subprocess.run([str(ROOT/'kru'),'wide-build',str(src),str(public),'--baseline'],
                       check=True, timeout=30,capture_output=True)
        assert public.read_bytes()==srcout.read_bytes(), 'pinned public CLI differs'
        print('R235 static-bound and frame-pressure cost gates:',num,
              'input vectors; R234/scalar/aggressive equivalence, short-bound SIMD',
              'exclusion, large/dynamic SIMD retention, native ELF shrinkage,',
              'typed SSA Machine replay and public driver pin PASS')

if __name__=='__main__':main()
