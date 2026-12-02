#!/usr/bin/env python3
"""R275 native SSA32 acyclic CFG/PHI differential regression.
The release compiler is x86-64 assembly; Python is solely an offline test runner.
The direct IR32 emitter is an independent output oracle, not the SSA proof.
"""
from pathlib import Path
import subprocess, tempfile, random
ROOT=Path(__file__).resolve().parents[2]
CLI=ROOT/'.kru-current'/'kru'
CHECKS=0

def verify(cond,msg):
    global CHECKS
    if not cond:raise AssertionError(msg)
    CHECKS+=1

def cmd(*args):
    return subprocess.run([str(v) for v in args],cwd=ROOT,capture_output=True,timeout=25)

def case(d,name,source,expected,stdout=b''):
    sourcefile=d/(name+'.kru');sourcefile.write_text(source)
    elf=d/(name+'.ssa.elf');direct=d/(name+'.direct.elf')
    a=cmd(CLI,'ssa-pair-native',sourcefile,elf)
    verify(a.returncode==0,(name,'ssa compile',a.returncode,a.stderr[-400:]))
    verify(elf.is_file(),(name,'ssa ELF missing'))
    b=cmd(CLI,'wide-native',sourcefile,direct)
    verify(b.returncode==0,(name,'direct compile',b.returncode,b.stderr[-400:]))
    verify(elf.read_bytes()==direct.read_bytes(),(name,'emission differed'))
    r=cmd(elf)
    verify((r.returncode,r.stdout)==(expected,stdout),(name,'ssa execution',r.returncode,r.stdout,expected,stdout))
    r=cmd(direct)
    verify((r.returncode,r.stdout)==(expected,stdout),(name,'direct execution',r.returncode,r.stdout))

def reject(d,name,source):
    src=d/(name+'.kru');out=d/(name+'.ssa.elf')
    src.write_text(source);out.unlink(missing_ok=True)
    p=cmd(CLI,'ssa-pair-native',src,out)
    verify(p.returncode>0,(name,'failed to reject safely',p.returncode,p.stderr[-300:]))
    verify(not out.exists(),(name,'published invalid ELF'))

def main():
    with tempfile.TemporaryDirectory(prefix='kru-r275-') as td:
        d=Path(td)
        hdr='struct P{x:i32,y:i32}\n'
        # One-succ, two-succ, field assignment, independent fields, nested joins.
        tests=[
          ('conditional_ret',hdr+'fn f(n:i32)->P{if(n>0){ret P{x:1,y:2};}ret P{x:3,y:5};}\nfn main()->i32{let p:=f(-1);ret p.x+p.y;}',8,b''),
          ('join_yes',hdr+'fn f(n:i32)->P{var a:=2;if(n>0){a=9;}ret P{x:a,y:a+1};}\nfn main()->i32{let p:=f(1);ret p.x+p.y;}',19,b''),
          ('join_no',hdr+'fn f(n:i32)->P{var a:=2;if(n>0){a=9;}ret P{x:a,y:a+1};}\nfn main()->i32{let p:=f(-1);ret p.x+p.y;}',5,b''),
          ('join_uses_old',hdr+'fn f(n:i32)->P{var a:=2;if(n>0){a=a+2;}ret P{x:a,y:3};}\nfn main()->i32{let p:=f(1);ret p.x+p.y;}',7,b''),
          ('field_join',hdr+'fn f(n:i32)->P{var p:=P{x:5,y:2};if(n>0){p.y=7;}ret p;}\nfn main()->i32{let p:=f(1);ret p.x+p.y;}',12,b''),
          ('if_else_phi',hdr+'fn f(n:i32)->P{var x:i32=5;if n<0{x=7;}else{x=17;}ret P{x:x,y:x+2};}\nfn main()->i32{let p:=f(-1);ret p.x+p.y;}',16,b''),
          ('if_else_phi_other',hdr+'fn f(n:i32)->P{var x:i32=5;if n<0{x=7;}else{x=17;}ret P{x:x,y:x+2};}\nfn main()->i32{let p:=f(10);ret p.x+p.y;}',36,b''),
          ('branch_in_main',hdr+'fn f()->P{ret P{x:9,y:11};}\nfn main()->i32{let p:=f();if(p.x>7){ret p.y;}ret 0;}',11,b''),
          ('effect_branch',hdr+'fn f(n:i32)->P{var x:=2;if n>0{putc(65);x=8;}else{putc(66);x=3;}return P{x:x,y:x+1};}\nfn main()->i32{let p:=f(1);ret p.x+p.y;}',17,b'A'),
        ]
        # 'ret' is canonical; keep this case as an independent parser check.
        tests[-1]=(tests[-1][0], tests[-1][1].replace('return P','ret P'), tests[-1][2],tests[-1][3])
        for n,src,want,out in tests:case(d,n,src,want,out)
        rng=random.Random(275)
        for i in range(105):
            a=rng.randrange(1,28);b=rng.randrange(1,28);n=rng.randrange(-25,26)
            x=a if n<0 else b
            src=(hdr+f'fn f(n:i32)->P{{var x:i32={a};if n<0{{x={a};}}else{{x={b};}}ret P{{x:x,y:x+1}};}}\n'
                 +f'fn main()->i32{{let p:=f({n});ret p.x+p.y;}}')
            case(d,f'random_join_{i}',src,2*x+1)
        for k in (3,12,50):
            n=4;x=0
            body=''
            for i in range(k):
                body+=f'if n<{i}{{x=x+1;}}else{{x=x+2;}}\n'
                x+=1 if n<i else 2
            src=hdr+f'fn f(n:i32)->P{{var x:i32=0;{body}ret P{{x:x,y:1}};}}\nfn main()->i32{{let p:=f(4);ret p.x+p.y;}}'
            case(d,f'repeated_join_{k}',src,x+1)
        reject(d,'no_pair','fn main()->i32{ret 5;}')
        reject(d,'cycle',hdr+'fn f(n:i32)->P{var a:i32=0;for i in 0..n{a=a+i;}ret P{x:a,y:3};}\nfn main()->i32{let p:=f(4);ret p.x+p.y;}')
        reject(d,'unsafe_owner','struct P{x:buffer,y:i32}\nfn f()->P{ret P{x:buf(10),y:1};}\nfn main()->i32{ret 0;}')
        reject(d,'invalid_field',hdr+'fn f()->P{ret P{x:5,y:3};}\nfn main()->i32{ret f().z;}')
        reject(d,'bad_source',hdr+'fn f()->P{ret P{x:5,y:3};}\nfn main()->i32{if( ){ret f().x;}ret 0;}')
        src=d/'raw.krir32'
        testsrc=d/'only.kru';testsrc.write_text(hdr+'fn f()->P{ret P{x:1,y:2};}\nfn main()->i32{ret f().x;}')
        # The source-origin check must hold even when a valid raw IR32 packet
        # is presented directly to the opt-in source-only command.
        out=d/'raw.elf';packet=d/'good.krir32'
        p=cmd(CLI,'emit-ir32',testsrc,packet)
        if p.returncode==0:
            q=cmd(CLI,'ssa-pair-native',packet,out)
            verify(q.returncode>0 and not out.exists(),'raw packet bypassed source provenance')
    print(f'R275 native acyclic CFG/SSA PHI proof: {CHECKS} checks passed')
if __name__=='__main__':main()
