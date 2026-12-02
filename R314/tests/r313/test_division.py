"""Test strict u64 quotient lowering through the public source and IR32 entry points."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import random
import shutil
import struct
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r303'))
from test_calls import Packet,module,chunks
from test_speed import allocator

CLI=ROOT/'kru'
MASK=(1<<64)-1
PANIC=b'kru: invalid integer operation\n'


def run(args,stdin=b''):
    return subprocess.run(args,input=stdin,capture_output=True,timeout=30)


def must(args,status=0,stdin=b'',stdout=b'',stderr=b''):
    p=run(args,stdin)
    assert (p.returncode,p.stdout,p.stderr)==(status,stdout,stderr),(args,p.returncode,p.stdout[:64],p.stderr[:200])
    return p


def read_word():
    # Decode eight arbitrary input bytes into a u64 through explicitly typed
    # SSA branches. This avoids making a narrowing/conversion part of the test.
    p=Packet()
    word=p.const(0,3);i=p.const(0);eight=p.const(8);one=p.const(1);shift=p.const(8,3)
    p.label('head')
    c=p.emit(12,p.var(),i,eight);p.jump('done',c)
    p.emit(29,word,word,shift)
    byte=p.emit(43,p.var())
    for j in range(8):
        bit=p.emit(19,p.var(),byte,p.const(1<<j))
        p.jump(str(j),bit)
        p.emit(28,word,word,p.const(1<<j,3))
        p.label(str(j))
    p.emit(2,i,i,one);p.jump('head');p.label('done');p.emit(6,word)
    return p


def streaming(count,pressure=False):
    p=Packet()
    arg=[p.var(3) for _ in range(16 if pressure else 2)]
    i=p.const(0);end=p.const(count);one=p.const(1)
    p.label('head')
    c=p.emit(12,p.var(),i,end);p.jump('done',c)
    for v in arg:p.emit(5,v,1,0,0)
    q=p.emit(5,p.var(3),2,arg[0],len(arg))
    p.bytes(q)
    p.emit(2,i,i,one);p.jump('head');p.label('done');p.emit(6,p.const(19))
    kernel=Packet()
    for _ in arg:kernel.var(3)
    if pressure:
        # Force both calls surrounding DIV to survive inlining via a branch.
        # All sixteen inputs remain live through the first call. A low-word
        # exit status could miss corruption of any of the checked upper bits.
        n=kernel.emit(5,kernel.var(3),3,0,1)
        a=kernel.emit(35,kernel.var(3),n,1)
        kernel.emit(5,a,3,a,1)
        for j in range(2,16):kernel.emit(27,a,a,j)
    else:a=kernel.emit(35,kernel.var(3),0,1)
    kernel.emit(6,a)
    functions=[(p,0,1),(read_word(),0,3),(kernel,len(arg),3)]
    if pressure:
        identity=Packet();v=identity.var(3)
        cond=identity.emit(33,identity.var(),v,identity.const(1,3))
        identity.jump('nonzero',cond);identity.emit(6,v);identity.label('nonzero');identity.emit(6,v)
        functions.append((identity,1,3))
    return module(functions)


def operands():
    corners=[0,1,2,3,7,8,31,32,63,64,255,256,(1<<32)-1,1<<32,(1<<63)-1,1<<63,(1<<63)+1,MASK-1,MASK]
    pairs={(a,b) for a in corners for b in corners if b}
    rng=random.Random(31335)
    for i in range(1300):
        a=rng.getrandbits(64);b=rng.getrandbits(i%64+1) or 1
        pairs.add((a,b))
        if i<100:pairs.add((b,b))
    return sorted(pairs)


def stream_cases(w,guest,counts):
    pairs=operands()
    for pressure in (False,True):
        rng=random.Random(31317)
        cases=pairs[::8] if pressure else pairs
        stdin=bytearray();want=bytearray()
        for a,b in cases:
            rest=[rng.getrandbits(64) for _ in range(14)] if pressure else []
            result=a//b
            for v in rest:result^=v
            stdin.extend(struct.pack('>'+('Q'*(2+len(rest))),a,b,*rest))
            want.extend(struct.pack('<Q',result))
        src=w/'stream.ir';src.write_bytes(streaming(len(cases),pressure))
        for flags in ([],['--stack-only']):
            elf=w/'stream';must([CLI,'cfg-native',src,elf,*flags])
            image=elf.read_bytes()
            assert b'\x31\xd2\x48\xf7\xf1' in image
            must([elf],19,stdin,want)
            if guest:
                for cpu in allocator.MODELS:
                    must([guest,'-cpu',cpu,elf],19,stdin,want)
                    counts['guest_stream_runs']+=1
            elf.unlink()
            if pressure:
                report=w/'alloc';must([CLI,'emit-cfg-alloc',src,report,*flags])
                kernel=chunks(report.read_bytes(),3)[2][2]
                slots,budget,homes,assigned,spilled,frame=struct.unpack_from('<6I',kernel,12)
                assert spilled and frame and (assigned>0)==(not flags)
                counts['pressure_allocations_verified']+=1
                report.unlink()
        counts['pressure_full_word_pairs' if pressure else 'distinct_oracle_pairs']=len(cases)


def effect_cases(w,counts):
    sources=[
        ('dead','fn f(a:u64,b:u64)->i32{let unused:u64=a/b;ret 9;}fn main()->i32{putc(65);let x:i32=f(7,0);putc(66);ret x;}',101,b'A'),
        ('dead_success','fn f(a:u64,b:u64)->i32{let u:u64=a/b;ret 19;}fn main()->i32{putc(65);let x:i32=f(7,2);putc(66);ret x;}',19,b'AB'),
        ('dead_in_counted_loop','fn f(a:u64,b:u64)->i32{var n:i32=0;for i in 0..7{let q:u64=a/b;n=n+1;}ret n;}fn main()->i32{putc(65);let x:i32=f(7,0);putc(66);ret x;}',101,b'A'),
        ('direct','fn main()->i32{putc(65);let x:u64=7;let y:u64=0;let unused:u64=x/y;putc(66);ret 19;}',101,b'A'),
        ('earlier','fn f(a:u64,b:u64)->u64{let q:u64=a/b;putc(67);ret q/b;}fn main()->i32{putc(65);if f(7,0)==3{ret 9;}ret 19;}',101,b'A'),
        ('later','fn f(a:u64,b:u64,c:u64)->u64{let q:u64=a/b;putc(67);ret q/c;}fn main()->i32{putc(65);if f(7,1,0)==3{ret 9;}ret 19;}',101,b'AC'),
        ('branch','fn f(a:u64,b:u64)->u64{if b==0{ret 17;}ret a/b;}fn main()->i32{putc(65);if f(7,0)==17{putc(66);ret 19;}ret 7;}',19,b'AB'),
        ('loop','fn f(a:u64,b:u64)->u64{var q:u64=a;for i in 0..4{q=q/b;}ret q;}fn main()->i32{if f(18446744073709551615,3)==227737581156908044{ret 19;}ret 7;}',19,b''),
        ('loop_dead','fn f(a:u64,b:u64)->i32{var x:i32=0;for i in 0..3{putc(65);let q:u64=a/b;x=x+1;}ret x;}fn main()->i32{ret f(7,0);}',101,b'A')]
    assert MASK//81==227737581156908044
    for name,source,status,output in sources:
        src=w/(name+'.kru');src.write_text(source+'\n')
        for cmd,flags in [('wide-native',[]),('cfg-native',[]),('cfg-native',['--stack-only'])]:
            elf=w/'effect';must([CLI,cmd,src,elf,*flags])
            must([elf],status,stdout=output,stderr=PANIC if status==101 else b'')
            elf.unlink();counts['effect_and_loop_runs']+=1


def rejects(w,counts):
    def packet(tags,defined,op=35,imm=0):
        p=Packet()
        for t in tags:p.var(t)
        for i in defined:p.const(i+1,tags[i],i)
        p.emit(op,2,0,1,imm);p.emit(6,p.const(19))
        return p.finish()
    for raw in [packet(t,[0,1]) for t in ([3,3,2],[3,2,3],[4,4,4],[2,2,2],[1,1,1])]+[
        packet([3,3,3],[0]),packet([3,3,3],[1]),packet([3,3,3],[0,1],imm=1),
        packet([3,3,3],[0,1],op=36)]:
        src=w/'invalid.ir';src.write_bytes(raw)
        for cmd,flags in [('cfg-native',[]),('cfg-native',['--stack-only']),('emit-cfg-ssa',[])]:
            out=w/'invalid.elf'
            p=run([CLI,cmd,src,out,*flags])
            assert p.returncode==2 and p.stderr and not p.stdout and not out.exists()
            counts['invalid_rejections']+=1


def verify(w,guest):
    counts=Counter();source=ROOT/'tests/r313/u64_div.kru'
    raw=w/'supplied.ir';must([CLI,'emit-ir32',source,raw])
    f,n=struct.unpack_from('<II',raw.read_bytes(),8)
    rec=list(struct.iter_unpack('<5I',raw.read_bytes()[16+16*f:16+16*f+20*n]))
    assert [r for r in rec if r[0]==35]==[(35,2,0,1,0)]
    for flags in ([],['--stack-only']):
        images=[]
        for src in (raw,source):
            out=w/'original';must([CLI,'cfg-native',src,out,*flags]);must([out],19)
            images.append(out.read_bytes())
            p=run([CLI,'cfg-native',src,out,*flags])
            assert p.returncode>0 and out.read_bytes()==images[-1]
            out.unlink()
        assert images[0]==images[1]
    stream_cases(w,guest,counts);effect_cases(w,counts);rejects(w,counts)
    return dict(counts)


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--qemu',action='store_true');a=ap.parse_args()
    guest=(os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')) if a.qemu else None
    if a.qemu and not guest:ap.error('qemu-x86_64 required')
    with tempfile.TemporaryDirectory(prefix='kru313-division-') as tmp:
        print(json.dumps(verify(Path(tmp),guest),indent=2))
