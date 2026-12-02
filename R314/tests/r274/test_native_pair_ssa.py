#!/usr/bin/env python3
"""R274 opt-in native SSA32 straight-line pair proof/regression.

Tests compiler-generated ELFs, effect ordering, source-only provenance and
fail-closed CFG cases. Python is test harness only, not part of Kru runtime.
"""
from pathlib import Path
import subprocess, tempfile, random
ROOT=Path(__file__).resolve().parents[2]
CLI=ROOT/'kru'; count=0

def verify(condition, note):
    global count
    if not condition: raise AssertionError(note)
    count+=1

def invoke(*args):
    return subprocess.run([str(a) for a in args],cwd=ROOT,capture_output=True,timeout=20)

def case(d,name,source,expected,output=b''):
    src=d/f'{name}.kru'; out=d/f'{name}.elf'
    src.write_text(source)
    for flags in ((),('--baseline',)):
        out.unlink(missing_ok=True)
        result=invoke(CLI,'ssa-pair-native',src,out,*flags)
        verify(result.returncode==0,(name,'compile',result.returncode,result.stderr.decode(errors='replace')[-300:]))
        verify(out.is_file(),(name,'missing ELF'))
        run=invoke(out)
        verify(run.returncode==expected,(name,'runtime',run.returncode,expected))
        verify(run.stdout==output,(name,'output',run.stdout,output))
    # Existing direct IR32 backend must agree on this valid source.
    wide=d/f'{name}.wide.elf'; direct=invoke(CLI,'wide-native',src,wide)
    verify(direct.returncode==0,(name,'wide-native rejected',direct.stderr[-200:]))
    verify(wide.read_bytes()==out.read_bytes(),(name,'different ELF emission'))

def reject(d,name,source):
    src=d/f'{name}.kru'; out=d/f'{name}.elf'
    src.write_text(source)
    out.unlink(missing_ok=True)
    result=invoke(CLI,'ssa-pair-native',src,out)
    verify(result.returncode != 0,(name,'unsafe source accepted'))
    verify(not out.exists(),(name,'partial ELF artifact'))
    verify(result.returncode>=0,(name,'compiler crashed',result.returncode))

def main():
    with tempfile.TemporaryDirectory(prefix='kru-r274-') as td:
        d=Path(td)
        cases=[
           ('basic','struct P{x:i32,y:i32}\nfn f(n:i32)->P{ret P{x:n+1,y:n+2};}\nfn main()->i32{let p:=f(7);ret p.x+p.y;}',17,b''),
           ('direct_second','struct P{x:i32,y:i32}\nfn f()->P{ret P{x:100,y:23};}\nfn main()->i32{ret f().y;}',23,b''),
           ('forward','struct P{x:i32,y:i32}\nfn f()->P{ret P{x:10,y:11};}\nfn g()->P{ret f();}\nfn main()->i32{let p:=g();ret p.x+p.y;}',21,b''),
           ('mutate_copy','struct P{x:i32,y:i32}\nfn f()->P{var p:=P{x:3,y:4};p.x=8;ret p;}\nfn main()->i32{let p:=f();let q:=p;ret q.x+q.y;}',12,b''),
           ('f64_first','struct P{x:f64,y:i32}\nfn f()->P{ret P{x:float64(12),y:9};}\nfn main()->i32{let p:=f();ret p.y;}',9,b''),
           ('f64_second','struct P{x:i32,y:f64}\nfn f()->P{ret P{x:3,y:float64(4)};}\nfn main()->i32{let p:=f();ret p.x+(p.y==float64(4));}',4,b''),
           ('u64_highbit','struct P{x:u64,y:i32}\nfn f()->P{ret P{x:18446744073709551615,y:33};}\nfn main()->i32{let p:=f();ret p.y;}',33,b''),
           ('two_nominals','struct P{x:i32,y:i32}\nstruct Q{a:i32,b:i32}\nfn f()->P{ret P{x:6,y:4};}\nfn g()->Q{ret Q{a:7,b:8};}\nfn main()->i32{let p:=f();let q:=g();ret p.x+p.y+q.a+q.b;}',25,b''),
           ('nested_call','struct P{x:i32,y:i32}\nfn plus(n:i32)->i32{ret n+1;}\nfn f()->P{ret P{y:plus(5),x:plus(2)};}\nfn main()->i32{let p:=f();ret p.x+p.y;}',9,b''),
           ('side_effect','struct P{x:i32,y:i32}\nfn a()->i32{putc(65);ret 5;}\nfn b()->i32{putc(66);ret 7;}\nfn f()->P{ret P{y:a(),x:b()};}\nfn main()->i32{let p:=f();ret p.x+p.y;}',12,b'AB'),
           ('pair_param','struct P{x:i32,y:i32}\nfn make()->P{ret P{x:4,y:5};}\nfn add(p:P)->i32{ret p.x+p.y;}\nfn main()->i32{ret add(make());}',9,b''),
        ]
        for name,src,want,output in cases: case(d,name,src,want,output)
        for n in range(50):
            a,b=n*3%127, n*7%127
            src=(f'struct P{{x:i32,y:i32}}\nfn f(n:i32)->P{{ret P{{y:n+{b},x:n+{a}}};}}\n'
                 f'fn main()->i32{{let p:=f(1);ret p.x+p.y;}}')
            case(d,f'random-{n}',src,(2+a+b)%256)
        rejects={
           'no_pair':'fn main()->i32{ret 14;}',
           'branch_join':'struct P{x:i32,y:i32}\nfn f(n:i32)->P{if(n>0){ret P{x:1,y:2};}ret P{x:3,y:5};}\nfn main()->i32{let p:=f(-1);ret p.x+p.y;}',
           'recursive':'struct P{x:i32,y:i32}\nfn f(n:i32)->P{if(n==0){ret P{x:1,y:2};}ret f(n-1);}\nfn main()->i32{ret f(4).x;}',
           'three':'struct P{x:i32,y:i32,z:i32}\nfn f()->P{ret P{x:1,y:2,z:3};}\nfn main()->i32{ret 0;}',
           'owner':'struct P{x:buffer,y:i32}\nfn f()->P{ret P{x:buf(10),y:1};}\nfn main()->i32{ret 0;}',
           'syscall':'struct P{x:i32,y:i32}\nfn f()->P{let s:i64=linux_syscall(39);ret P{x:3,y:4};}\nfn main()->i32{ret f().x;}',
           'bad_field':'struct P{x:i32,y:i32}\nfn f()->P{ret P{x:3,y:4};}\nfn main()->i32{ret f().z;}',
        }
        for name,src in rejects.items():reject(d,name,src)
        src=d/'source.kru';src.write_text('fn main()->i32{ret 7;}'); packet=d/'raw.krir32';out=d/'raw.elf'
        result=invoke(CLI,'emit-ir32',src,packet)
        verify(result.returncode==0,('create IR32',result.stderr[-300:]))
        result=invoke(CLI,'ssa-pair-native',packet,out)
        verify(result.returncode!=0 and not out.exists(),'raw IR32 bypassed source provenance')
        # Historical strict SSA must not accidentally invoke this limited pass.
        src.write_text(cases[0][1])
        result=invoke(CLI,'ssa-wide-native',src,out)
        verify(result.returncode!=0 and not out.exists(),'old SSA pipeline silently bypassed')
    print('R274 native 32-bit multi-value SSA proof:',count,'checks passed')
if __name__=='__main__':main()
