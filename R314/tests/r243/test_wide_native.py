#!/usr/bin/env python3
"""R243 native 32K-record lowering and safe large-CFG handoff regression.
Python is only a test orchestrator; production compilation is freestanding x86-64 assembly.
"""
from pathlib import Path
import subprocess,tempfile,struct,os,sys
ROOT=Path(__file__).resolve().parents[2]
BACK=ROOT/'kru-wide180'
CLI=ROOT/'kru'
REF=ROOT/'tests/r242/r241-reference'

def run(*args, timeout=40):
    return subprocess.run([str(s) for s in args],capture_output=True,cwd=ROOT,timeout=timeout)

def ok(r,label):
    assert r.returncode==0,(label,r.returncode,r.stdout[-1000:],r.stderr[-2500:])

def expect(exe,code, label):
    r=run(exe,timeout=10)
    assert r.returncode==code%256,(label,r.returncode,code%256,r.stderr[-500:])

def generate(n,kind='straight'):
    prefix='fn main()->i32 {var x:i32=0;\n'
    body='x=x+1;\n'*n
    tail={
        'straight':'ret x;}\n',
        'branch':'if x>100 {x=x+7;} else {x=x-3;} ret x;}\n',
        'loop':'for j in 0..3 {x=x+2;} ret x;}\n',
    }[kind]
    expected={'straight':n,'branch':n+7 if n>100 else n-3,'loop':n+6}[kind]
    return prefix+body+tail,expected

def check_packet(path):
    raw=path.read_bytes()
    assert raw[:8]==b'KRMIR242'
    fn,total=struct.unpack_from('<II',raw,8)
    assert fn>=1 and total>=1
    first=0
    for i in range(fn):
        start,n,argc,reserved=struct.unpack_from('<IIII',raw,16+i*16)
        assert start==first and n>0 and n<=32767 and argc<=16 and reserved==0
        first+=n
    assert first==total
    assert raw[16+fn*16+total*20:16+fn*16+total*20+8]==b'KRMTYP42'
    return total

def main():
    with tempfile.TemporaryDirectory(prefix='kru-r243-') as temp:
        d=Path(temp)
        tests=0
        cases=[(5300,'straight'),(5600,'straight'),(6000,'straight'),(8000,'straight'),(10000,'straight'),(10921,'straight'),(5600,'branch'),(6000,'branch'),(5600,'loop'),(6000,'loop')]
        for n,kind in cases:
            source,expected=generate(n,kind)
            src=d/f'{kind}{n}.kru';src.write_text(source)
            native=d/f'{kind}{n}.elf'
            ok(run(BACK,src,native,'--resource-report'),f'compile {kind} {n}')
            expect(native,expected,f'native {kind} {n}')
            ir=d/f'{kind}{n}.krir32'
            ok(run(BACK,src,ir,'--emit-ir32'),f'IR32 export {kind} {n}')
            total=check_packet(ir)
            assert total>16383 or n==5300
            replay=d/f'{kind}{n}.replay.elf'
            ok(run(BACK,ir,replay),f'IR32 replay {kind} {n}')
            expect(replay,expected,f'IR32 replay {kind} {n}')
            # Direct release builds and independently replayed IR may choose
            # different optimization routes, but observable behavior must agree.
            tests+=1
            print('PASS',kind,n,'records',total,'ELF',native.stat().st_size,'bytes',flush=True)
        # Multiple genuinely live helpers exercise high *global* record IDs.
        # Unlike constant x=0, formal arguments prevent whole-function folding;
        # both helpers generate real x86 machine code.
        n=10920
        both=('fn f(n:i32)->i32 {var x:i32=n;\n'+'x=x+1;\n'*n+'ret x;}\n'
              +'fn g(n:i32)->i32 {var y:i32=n;\n'+'y=y+1;\n'*n+'ret y;}\n'
              +'fn main()->i32 {ret g(f(3));}\n')
        src=d/'two-large-functions.kru';src.write_text(both)
        exe=d/'two-large-functions.elf'
        r=run(BACK,src,exe,'--resource-report')
        ok(r,'two high-index helpers')
        assert b'records=65528' in r.stderr,r.stderr[-1200:]
        assert exe.stat().st_size>500_000,'too little machine code; stress unexpectedly folded'
        expect(exe,2*n+3,'two large functions')
        tests+=1
        print('PASS 65,528 total records, two live helper functions, >500 KiB ELF',flush=True)
        # Exact boundary and safe, named failure
        source,_=generate(10922)
        src=d/'over.kru';src.write_text(source)
        output=d/'over.elf'
        r=run(BACK,src,output,timeout=15)
        assert r.returncode!=0 and b'limit=32767' in r.stderr and b'function main' in r.stderr and not output.exists(),(r.returncode,r.stderr[-1000:])
        print('PASS strict record budget, diagnostic and no incomplete publication',flush=True)
        tests+=1
        # Debug paths must not return to the former 16K line-map arrays.
        for kind in ('straight','branch'):
            src=d/f'{kind}6000.kru'
            dbg=d/f'{kind}-debug.elf'
            ok(run(BACK,src,dbg,'--debug'),kind+' debug compile')
            expect(dbg,6000+(7 if kind=='branch' else 0),kind+' debug run')
            tests+=1
        print('PASS large native DWARF/debug builds',flush=True)
        # Public native CLI routes must use the updated pinned backend.
        src=d/'straight6000.kru'
        packet=d/'public.krir32';exe=d/'public.elf'
        ok(run(CLI,'emit-ir32',src,packet),'public export')
        ok(run(CLI,'wide-build',packet,exe),'public replay')
        assert check_packet(packet)>16383
        expect(exe,6000,'public replay')
        tests+=1
        print('PASS pinned public CLI with >16K records',flush=True)
        # No silently truncated 32-bit record counts or invalid directory entries.
        malformed=bytearray(packet.read_bytes())
        struct.pack_into('<I',malformed,20,65536)
        bad=d/'bad.krir32';bad.write_bytes(malformed)
        broken=d/'should-not-exist.elf'
        r=run(BACK,bad,broken)
        assert r.returncode!=0 and not broken.exists(),(r.returncode,r.stderr)
        tests+=1
        # Older programs should remain byte identical to the R241 baseline.
        for name,srcdata in [('tiny','fn main()->i32 {ret 29;}\n'),('old-heavy',generate(5300)[0]),('small-branch',generate(40,'branch')[0])]:
            src=d/(name+'.kru');src.write_text(srcdata)
            new=d/(name+'.new.elf');old=d/(name+'.old.elf')
            ok(run(BACK,src,new),name+' new')
            ok(run(REF,src,old),name+' old')
            assert new.read_bytes()==old.read_bytes(),name+' ELF changed'
            tests+=1
        print('PASS byte-identical baseline codegen on small/legacy input',flush=True)
        print(f'ALL PASS: {tests} matrix groups, with IR32 replay, execution, debug, capacity, compatibility',flush=True)
if __name__=='__main__':main()
