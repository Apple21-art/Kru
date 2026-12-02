#!/usr/bin/env python3
"""R271: true two-scalar nominal source returns in the direct wide-native path.

IMPORTANT: SSA-HIR source mode is intentionally still unsupported. Source
parser emits typed 16-bit IDs, a bounded adapter serializes direct IR32, and
independent wide-native validation must approve every artifact. No legacy call.
"""
from pathlib import Path
import subprocess, tempfile, random
ROOT=Path(__file__).resolve().parents[2]
CLI=ROOT/'kru'
N=0

def check(test, note):
    global N
    if not test:raise AssertionError(note)
    N+=1

def compile_(source, dest, mode='wide-native', extra=()):
    dest.unlink(missing_ok=True)
    p=subprocess.run([str(CLI),mode,str(source),str(dest),*extra],cwd=ROOT,
                     input=b'',capture_output=True,timeout=12)
    check(p.returncode>=0,('compiler crash',mode,p.returncode,p.stderr[-300:]))
    check((p.returncode==0)==dest.is_file(),('partial/missing executable',mode,p.returncode,p.stderr[-300:]))
    return p

def valid(tmp,name,program,want,mature=False,stdout=b''):
    src=tmp/'test.kru';out=tmp/'out.elf';src.write_text(program+'\n')
    ref=None
    for options in ((),('--baseline',)):
        r=compile_(src,out,extra=options)
        check(r.returncode==0,('rejected valid',name,r.stderr[-300:]))
        proc=subprocess.run([str(out)],cwd=tmp,input=b'',capture_output=True,timeout=6)
        check(proc.returncode==want,('incorrect output',name,proc.returncode,want))
        check(proc.stdout==stdout,('unexpected output',name,proc.stdout,stdout))
        if ref is None:ref=out.read_bytes()
        else:check(out.read_bytes()==ref,('ISA selection changed scalar-only ELF',name))
    # Strict SSA multi-results are not implemented, so do not claim parity.
    p=compile_(src,out,mode='ssa-wide-native')
    check(p.returncode!=0,('unsupported SSA path accepted',name))
    if mature:
        r=compile_(src,out,mode='build')
        check(r.returncode==0,('mature rejects valid parity witness',name,r.stderr[-300:]))
        run=subprocess.run([str(out)],cwd=tmp,input=b'',capture_output=True,timeout=6)
        check(run.returncode==want and run.stdout==stdout,('mature disagreement',name,run.returncode,want,run.stdout,stdout))

def invalid(tmp,name,program):
    src=tmp/'bad.kru';out=tmp/'bad.elf';src.write_text(program+'\n')
    for options in ((),('--baseline',)):
        r=compile_(src,out,extra=options)
        check(r.returncode!=0,('invalid accepted',name,options))

def main():
    rng=random.Random(271)
    with tempfile.TemporaryDirectory(prefix='kru-r271-') as t:
        tmp=Path(t)
        for n in range(65):
            x=rng.randrange(0,50);y=rng.randrange(0,50)
            prog=(f'struct Point{{x:i32,y:i32}}\nfn make()->Point{{let p:=Point{{y:{y},x:{x}}};ret p;}}\n'
                  'fn main()->i32{let p:=make();ret p.x+p.y;}')
            valid(tmp,f'pair_{n}',prog,x+y,mature=True)
        for n in range(25):
            x=rng.randrange(1,20);y=rng.randrange(1,20)
            prog=(f'struct Point{{x:i32,y:i32}}\nfn make()->Point{{ret Point{{x:{x},y:{y}}};}}\n'
                   'fn main()->i32{ret make().y;}')
            valid(tmp,f'direct_{n}',prog,y)
        cases={
            'forward':('struct P{x:i32,y:i32}\nfn f()->P{ret P{x:10,y:11};}\nfn g()->P{ret f();}\nfn main()->i32{let p:=g();ret p.x+p.y;}',21),
            'recursive':('struct P{x:i32,y:i32}\nfn f(n:i32)->P{if(n==0){ret P{x:11,y:13};}ret f(n-1);}\nfn main()->i32{let p:=f(4);ret p.x+p.y;}',24),
            'mixed_f64':('struct P{x:i32,y:f64}\nfn f()->P{ret P{x:3,y:float64(4)};}\nfn main()->i32{let p:=f();if(p.y==float64(4)){ret p.x+7;}ret 0;}',10),
            'mixed_i64':('struct P{x:i32,y:i64}\nfn f()->P{let p:=P{x:5,y:9223372036854775807};ret p;}\nfn main()->i32{let p:=f();if(p.y>0){ret p.x+11;}ret 0;}',16),
            'nested_call':('struct P{x:i32,y:i32}\nfn plus(n:i32)->i32{ret n+1;}\nfn f()->P{ret P{y:plus(5),x:plus(2)};}\nfn main()->i32{let p:=f();ret p.x+p.y;}',9),
            'pass_value':('struct P{x:i32,y:i32}\nfn make()->P{ret P{x:4,y:5};}\nfn add(p:P)->i32{ret p.x+p.y;}\nfn main()->i32{ret add(make());}',9),
            'mutate_copy':('struct P{x:i32,y:i32}\nfn f()->P{var p:=P{x:3,y:4};p.x=8;ret p;}\nfn main()->i32{let p:=f();let q:=p;ret q.x+q.y;}',12),
        }
        for name,(p,want) in cases.items():valid(tmp,name,p,want)
        more={
          'f64_first':('struct P{x:f64,y:i32}\nfn f()->P{ret P{x:float64(12),y:9};}\nfn main()->i32{let p:=f();if(p.x>float64(11)){ret p.y;}ret 0;}',9,b''),
          'u64_highbit':('struct P{x:u64,y:i32}\nfn f()->P{ret P{x:18446744073709551615,y:33};}\nfn main()->i32{let p:=f();if(p.x>0){ret p.y;}ret 0;}',33,b''),
          'conditional':('struct P{x:i32,y:i32}\nfn f(n:i32)->P{if(n>0){ret P{x:1,y:2};}ret P{x:3,y:5};}\nfn main()->i32{let p:=f(-1);ret p.x+p.y;}',8,b''),
          'multiple_nominals':('struct P{x:i32,y:i32}\nstruct Q{a:i32,b:i32}\nfn f()->P{ret P{x:6,y:4};}\nfn g()->Q{ret Q{a:7,b:8};}\nfn main()->i32{let p:=f();let q:=g();ret p.x+p.y+q.a+q.b;}',25,b''),
          'side_effect_order':('struct P{x:i32,y:i32}\nfn a()->i32{putc(65);ret 5;}\nfn b()->i32{putc(66);ret 7;}\nfn f()->P{ret P{y:a(),x:b()};}\nfn main()->i32{let p:=f();ret p.x+p.y;}',12,b'AB'),
        }
        for name,(p,want,stdout) in more.items():valid(tmp,name,p,want,stdout=stdout)
        negatives={
          'wrong_nominal':'struct P{x:i32,y:i32}\nstruct Q{x:i32,y:i32}\nfn f()->P{let q:=Q{x:3,y:4};ret q;}\nfn main()->i32{ret 0;}',
          'incomplete':'struct P{x:i32,y:i32}\nfn f()->P{ret P{x:3};}\nfn main()->i32{ret 0;}',
          'duplicate':'struct P{x:i32,y:i32}\nfn f()->P{ret P{x:3,x:4};}\nfn main()->i32{ret 0;}',
          'wrong_tag':'struct P{x:i32,y:f64}\nfn f()->P{ret P{x:3,y:4};}\nfn main()->i32{ret 0;}',
          'three_fields':'struct P{x:i32,y:i32,z:i32}\nfn f()->P{ret P{x:1,y:2,z:3};}\nfn main()->i32{ret 0;}',
          'narrow_return':'struct P{x:i8,y:i32}\nfn f()->P{ret P{x:1,y:2};}\nfn main()->i32{ret 0;}',
          'broken_call':'struct P{x:i32,y:i32}\nfn f()->P{ret P{x:1,y:2};}\nfn main()->i32{let p:=f(3);ret p.x;}',
          'bad_field':'struct P{x:i32,y:i32}\nfn f()->P{ret P{x:1,y:2};}\nfn main()->i32{ret f().z;}',
          'missing_return':'struct P{x:i32,y:i32}\nfn f()->P{let p:=P{x:1,y:2};}\nfn main()->i32{ret 0;}',
        }
        for name,program in negatives.items():invalid(tmp,name,program)
        # Deterministically mutate valid source; any accidental legal variant
        # may succeed, but a signal or partial artifact is forbidden.
        source=('struct P{x:i32,y:i32}\nfn f()->P{ret P{x:3,y:5};}\n'
                'fn main()->i32{let p:=f();ret p.x+p.y;}').encode()
        for i in range(256):
            data=bytearray(source)
            for _ in range(1+i%3):data[rng.randrange(len(data))]=rng.randrange(1,127)
            f=tmp/'mutation.kru';o=tmp/'mutation.elf';f.write_bytes(data)
            p=compile_(f,o)
            if p.returncode==0:
                run=subprocess.run([str(o)],cwd=tmp,input=b'',capture_output=True,timeout=3)
                check(run.returncode>=0,('accepted mutation runtime crash',i,run.returncode))
    print('R271 native wide-source pair return:',N,'checks passed')

if __name__=='__main__':main()
