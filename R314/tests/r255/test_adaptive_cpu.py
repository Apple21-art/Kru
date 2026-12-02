#!/usr/bin/env python3
"""R255 executable CPU dispatch regression against portable and mature paths.

Host Python creates test programs and patches *test copies* of generated ELFs
so that a feature-rich host can exercise the missing-CPU branches.  Kru's
compiler, generated executables, and dispatch implementation are all native
x86-64 assembly; no Python is required at runtime.
"""
from pathlib import Path
from tempfile import TemporaryDirectory
from collections import Counter
import random, subprocess, sys

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
CPUID=b'\x0f\xa2'
FLAGS={1:b'\x41\x83\xc8\x01',2:b'\x41\x83\xc8\x02',4:b'\x41\x83\xc8\x04'}
counts=Counter()

def cmd(*args,timeout=10):
    return subprocess.run([str(x) for x in args],cwd=ROOT,input=b'',capture_output=True,timeout=timeout)

def run(path):
    p=cmd(path,timeout=4)
    assert p.returncode >= 0,(path,p.returncode,p.stderr)
    return p.returncode,p.stdout,p.stderr

def compile_source(d,source,name):
    src=d/(name+'.kru');src.write_text(source)
    adaptive=d/(name+'.adaptive.elf')
    baseline=d/(name+'.baseline.elf')
    mature=d/(name+'.mature.elf')
    for arguments in ((KRU,'ssa-wide-native',src,adaptive),
                      (KRU,'ssa-wide-native',src,baseline,'--baseline'),
                      (KRU,'build',src,mature)):
        p=cmd(*arguments)
        assert p.returncode==0,(name,arguments,p.returncode,p.stderr[-350:])
    return adaptive,baseline,mature

def mask_variant(d,origin,name,disable,present=7):
    raw=bytearray(origin.read_bytes())
    assert CPUID in raw,(name,'CPU detection unexpectedly omitted')
    for bit,signature in FLAGS.items():
        assert raw.count(signature)==int(bool(present&bit)),(name,bit,'wrong probe count',raw.count(signature))
        if disable&bit and present&bit:
            raw[raw.index(signature):raw.index(signature)+4]=b'\x90'*4
    dest=d/(name+'.masked.elf');dest.write_bytes(raw);dest.chmod(0o755)
    return dest

def smoke(d):
    # No CPU-dispatch stub is permitted without live bit-count instructions.
    adaptive,baseline,mature=compile_source(d,'fn main()->i32 {ret 19;}\n','no-feature')
    assert adaptive.read_bytes()==baseline.read_bytes(),'unused CPU dispatch increased binary size'
    assert CPUID not in adaptive.read_bytes(),'unexpected CPUID in scalar-only binary'
    assert run(adaptive)==run(baseline)==run(mature)==(19,b'',b'')
    counts['no-feature byte-equivalence']+=1

    rng=random.Random(0x255a66)
    for bits in (32,64):
        t='u32' if bits==32 else 'u64'
        mask=(1<<bits)-1
        values=[0,1,2,3,7,8,255,256,mask,mask-1,1<<(bits-1),(1<<(bits-1))+1]
        values += [rng.getrandbits(bits) for _ in range(30)]
        for op in ('popcnt','ctz','clz'):
            for i,value in enumerate(values):
                name=f'{op}-{bits}-{i}'
                source=f'fn main()->i32 {{var x:{t}={value};var n:i32={op}{bits}(x);ret n;}}\n'
                adaptive,baseline,mature=compile_source(d,source,name)
                expected=(value.bit_count() if op=='popcnt' else
                          (bits if value==0 else (value&-value).bit_length()-1)
                          if op=='ctz' else bits-value.bit_length())
                want=(expected&255,b'',b'')
                assert run(adaptive)==run(baseline)==run(mature)==want,(name,'differential mismatch')
                counts['source differential adaptive/baseline/mature']+=1
                # Test missing feature bits in the *adaptive executable*.
                # Some CPUs do not support the instructions this host has.
                # Applying the masks tests that the portable branch works.
                bit={'popcnt':1,'ctz':2,'clz':4}[op]
                patched=mask_variant(d,adaptive,name,7,present=bit)
                assert run(patched)==want,(name,'runtime missing-feature mismatch')
                counts['simulated minimum-CPU runtime']+=1
                # Also test the partial ISA feature combinations individually.
                for bit in (1,2,4):
                    patched=mask_variant(d,adaptive,name+f'-mask{bit}',bit,present={'popcnt':1,'ctz':2,'clz':4}[op])
                    assert run(patched)==want,(name,bit,'partial ISA mismatch')
                    if bit=={'popcnt':1,'ctz':2,'clz':4}[op]:
                        counts['individual CPUID feature missing']+=1
                # `--baseline` must not introduce optional instructions at all.
                assert CPUID not in baseline.read_bytes(),(name,'CPUID in baseline')
                counts['baseline no-CPUID']+=1
    # Cover multiple feature families together and deep activation frames.
    multi='''fn work(x:u64)->i32 {let a:i32=popcnt64(x);let b:i32=ctz64(x);let c:i32=clz64(x);ret a+b+c;}
fn main()->i32 {let x:u64=9223372036854775810;let a:i32=work(x);let b:i32=work(0);ret a+b;}
'''
    a,b,m=compile_source(d,multi,'multi-fn')
    ref=run(m)
    assert run(a)==run(b)==ref
    for absent in (1,2,4,3,5,6,7):
        assert run(mask_variant(d,a,f'multi-fn-mask{absent}',absent))==ref
        counts['mixed CPU-feature families']+=1
    counts['multi-function and zero corner']+=1
    recursive='''fn sum(n:i32,x:u64)->i32 {if n==0 {ret 0;}let k:i32=popcnt64(x);ret k+sum(n-1,x+1);}
fn main()->i32 {ret sum(20,9223372036854775808);}
'''
    a,b,m=compile_source(d,recursive,'recursive-count')
    ref=run(m)
    assert run(a)==run(b)==ref==run(mask_variant(d,a,'recursive-count',7,present=1))
    counts['recursive activation CPU cache']+=1
    withbuffer='''fn main()->i32 {own p:buffer=buf(8);set(p,0,17);let x:u64=255;let n:i32=popcnt64(x);let z:i32=get(p,0);ret z+n;}
'''
    a,b,m=compile_source(d,withbuffer,'buffer-and-count')
    ref=run(m)
    assert run(a)==run(b)==ref==run(mask_variant(d,a,'buffer-and-count',7,present=1))
    counts['buffer descriptor and CPUID coexistence']+=1
    # Invalid flag must fail closed rather than being silently ignored.
    p=cmd(KRU,'ssa-wide-native',d/'no-feature.kru',d/'bad-option.elf','--not-an-isa')
    assert p.returncode!=0 and not (d/'bad-option.elf').exists()
    counts['unknown option fails closed']+=1

if __name__=='__main__':
    with TemporaryDirectory(prefix='kru-r255-cpu-') as temp:
        smoke(Path(temp))
    print('R255 ADAPTIVE CPU PASS',dict(counts),'total',sum(counts.values()))
