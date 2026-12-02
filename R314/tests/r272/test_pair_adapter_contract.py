#!/usr/bin/env python3
"""R272: validate parser directory partition proof and independent IR32 ABI.

The fault-injected backend is assembly built; test-only symbols are never set
in the production release. This is NOT a general source SSA parity test.
"""
from pathlib import Path
import hashlib, subprocess, tempfile, random, sys
ROOT=Path(__file__).resolve().parents[2]
BACKEND=ROOT/'kru-wide180'
CLI=ROOT/'kru'
SOURCE='''struct P{x:i32,y:i32}
fn f(n:i32)->P{ret P{x:n+1,y:n+2};}
fn main()->i32{let p:=f(7);ret p.x+p.y;}
'''
COUNT=0
def chk(pred,message):
    global COUNT
    if not pred:raise AssertionError(message)
    COUNT+=1

def run(*args,cwd=ROOT,timeout=30):
    return subprocess.run([str(x) for x in args],cwd=cwd,input=b'',capture_output=True,timeout=timeout)

def source_test(td, code, want):
    src=td/'test.kru';src.write_text(code)
    for policy in ((),('--baseline',)):
        out=td/'out.elf';out.unlink(missing_ok=True)
        p=run(CLI,'wide-native',src,out,*policy)
        chk(p.returncode==0,(p.stderr[-300:],code))
        chk(out.is_file(),'missing output')
        result=run(out)
        chk(result.returncode==want,(code,want,result.returncode))
        chk(result.returncode>=0,'runtime died by signal')
    out=td/'strict.elf';out.unlink(missing_ok=True)
    p=run(CLI,'ssa-wide-native',src,out)
    chk(p.returncode!=0 and not out.exists(),'SSA pipeline incorrectly treated as complete')


def main():
    with tempfile.TemporaryDirectory(prefix='kru-r272-adapter-') as d:
        td=Path(d)
        source_test(td,SOURCE,17)
        rnd=random.Random(272)
        # Multi-function, mixed names, and reversed constructor order; protect
        # contiguous partition checks from false rejects after code generation.
        for n in range(64):
            a=rnd.randrange(0,100); b=rnd.randrange(0,100)
            src=(f'struct P{{x:i32,y:i32}}\nfn maker(n:i32)->P{{ret P{{y:n+{b},x:n+{a}}};}}\n'
                f'fn main()->i32{{let p:=maker(1);ret p.x+p.y;}}')
            source_test(td,src,(2+a+b)%256)
        # The direct backend is invoked independently, without the CLI pin,
        # so the deliberate corruption is exercised in *native assembly*.
        for name in ('GAP','OVERLAP','EMPTY','OVERRUN','TAIL'):
            obj=td/f'{name}.o';native=td/f'{name}.elf';out=td/f'{name}-out.elf'
            cmd=['as','--64','--defsym',f'R272_TEST_DIRECTORY_{name}=1','-I',str(ROOT),
                 '-o',str(obj),str(ROOT/'compiler/machine/wide179.S')]
            p=run(*cmd);chk(p.returncode==0,('assembly',name,p.stderr[-600:]))
            p=run('ld','-s','-pie','--no-dynamic-linker','--build-id=none',
                  '-z','noexecstack','-o',native,obj)
            chk(p.returncode==0,('link',name,p.stderr[-600:]))
            original=td/'input.kru';original.write_text(SOURCE)
            p=run(native,original,out,'--wide-native')
            chk(p.returncode!=0,('corrupted directory accepted',name))
            chk(not out.exists(),('partial ELF published',name))
        # The production source-SSA gate remains an intentionally failing
        # source-level feature-retirement witness, not a test failure.
        print('R272 verified pair-source adapter:',COUNT,'checks passed')
if __name__=='__main__':main()
