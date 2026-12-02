#!/usr/bin/env python3
"""R256 AVX2/AVX-512 bulk-buffer oracle / portable fallback regression.
No Python dependency in the Kru compiler or emitted executables.
"""
from pathlib import Path
import random, subprocess, tempfile, struct, sys
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
OR={8:b'\x41\x83\xc8\x08',16:b'\x41\x83\xc8\x10',32:b'\x41\x83\xc8\x20'}
XGETBV=b'\x0f\x01\xd0'
counts={}
def tick(key):counts[key]=counts.get(key,0)+1
def cmd(*arg,timeout=15):
    return subprocess.run([str(x) for x in arg],cwd=ROOT,input=b'',capture_output=True,timeout=timeout)
def probe(src,mode,name,folder):
    p=folder/(name+'.'+mode+'.elf')
    if mode=='adaptive':args=[KRU,'ssa-wide-native',src,p]
    elif mode=='baseline':args=[KRU,'ssa-wide-native',src,p,'--baseline']
    elif mode=='mature':args=[KRU,'build',src,p]
    elif mode=='staged':args=[KRU,'wide-native',folder/(name+'.ir32'),p]
    else:raise ValueError(mode)
    x=cmd(*args);assert x.returncode==0,(name,mode,x.returncode,x.stderr[-1500:])
    return p
def execute(p):
    x=cmd(p,timeout=5)
    assert x.returncode>=0,(p,x.returncode,x.stderr[-500:])
    return x.returncode,x.stdout

def get_bytes(var,indices):
    return ''.join(f'let v{k}:i32=get({var},{i});putc(v{k});' for k,i in enumerate(indices))

def check(d,name,source,expected,fail=False,mask=False):
    src=d/(name+'.kru');src.write_text(source)
    a=probe(src,'adaptive',name,d);b=probe(src,'baseline',name,d);m=probe(src,'mature',name,d)
    got=execute(a);assert got==expected,(name,'adaptive',got,expected)
    assert execute(b)==got,(name,'baseline',execute(b),got)
    assert execute(m)==got,(name,'mature',execute(m),got)
    assert XGETBV not in b.read_bytes(),(name,'baseline unexpectedly contains xgetbv')
    if not fail:
        pkt=d/(name+'.ir32')
        p=cmd(KRU,'emit-ir32',src,pkt)
        assert p.returncode==0,(name,'staging',p.stderr[-500:])
        staged=probe(src,'staged',name,d)
        assert execute(staged)==got,(name,'staged replay')
        tick('source-baseline-mature-staged differential')
    else:tick('runtime trap parity')
    if mask:
        raw=a.read_bytes()
        assert raw.count(XGETBV)==1,(name,'AVX OS gate missing or duplicated')
        for bit,signature in OR.items():
            assert raw.count(signature)==1,(name,'missing CPU path',bit,raw.count(signature))
        for maskbits in (8,16,24,32,40,48,56):
            mutated=bytearray(raw)
            for bit,signature in OR.items():
                if maskbits&bit:
                    i=mutated.index(signature);mutated[i:i+4]=b'\x90'*4
            f=d/(name+f'.mask{maskbits}.elf');f.write_bytes(mutated);f.chmod(0o755)
            assert execute(f)==got,(name,'feature masking',maskbits,execute(f),got)
            tick('independent AVX feature mask')
        mutated=bytearray(raw)
        pos=mutated.index(XGETBV);mutated[pos:pos+3]=b'\x31\xc0\x90'  # XCR0 lacks YMM
        f=d/(name+'.xcr0off.elf');f.write_bytes(mutated);f.chmod(0o755)
        assert execute(f)==got,(name,'OS has not enabled YMM state')
        tick('XCR0 OS-state off')

def sample(n):
    if n==0:return []
    return sorted(set(i for i in [0,1,2,15,16,17,31,32,33,63,64,65,127,128,129,255,256,257,511,512,513,n//2,n-3,n-2,n-1] if 0<=i<n))

def main():
    rng=random.Random(0x256)
    with tempfile.TemporaryDirectory(prefix='kru-r256-') as temporary:
        d=Path(temporary)
        for n in [0,1,2,7,15,16,31,32,33,63,64,65,95,127,128,129,255,256,257,319,511,512,513,575,639,1023,1024,1025,4096,8191]:
            for count in set([0,n,n//2]):
                byte=rng.randrange(256)
                indices=sample(n)
                code=f'fn main()->i32 {{own b:buffer=buf({n});let fill:i32=fillbuf(b,{byte},{count});'+get_bytes('b',indices)+'ret fill;}'
                check(d,f'fill-{n}-{count}',code,(count%256,bytes(byte if i<count else 0 for i in indices)),mask=n in [0,1,31,32,63,64,255,256,511,512,513,1024] and count==n)
        for n in [0,1,2,31,32,63,64,65,127,255,256,257,511,512,513,1024,1025,4096]:
            for count in set([0,n,n//2]):
                indices=sample(n)
                code=f'fn main()->i32 {{own s:buffer=buf({n});own d:buffer=buf({n});let a:i32=fillbuf(s,91,{n});let b:i32=fillbuf(d,37,{n});let c:i32=copybuf(d,s,{count});'+get_bytes('d',indices)+'ret c;}'
                check(d,f'copy-{n}-{count}',code,(count%256,bytes(91 if i<count else 37 for i in indices)),mask=n in [0,31,32,64,255,256,511,512,513,1024] and count==n)
        for n,src,dst,count in [
            (16,0,1,15),(16,1,0,15),(64,0,1,63),(65,1,0,64),(256,0,1,255),
            (512,0,32,480),(513,1,0,512),(1024,0,128,896),(1024,128,0,896),
            (1536,7,513,1023),(1536,513,7,1023),(4096,0,1,4095),(4096,1,0,4095),
            (4096,0,512,3584),(4096,512,0,3584),(8192,100,17,7800),
        ]:
            original=bytearray([78]*n)
            points=sorted(set([0,1,src,src+1,dst,dst+1,n//2,n-2,n-1]))
            pre=''
            for k,i in enumerate(points):
                value=(i*29+73)%256
                pre+=f'set(b,{i},{value});';original[i]=value
            expected=bytearray(original)
            expected[dst:dst+count]=expected[src:src+count]
            indices=sample(n)+points
            indices=sorted(set(indices))
            code=(f'fn main()->i32 {{own b:buffer=buf({n});let init:i32=fillbuf(b,78,{n});'+pre+
                  f'let sourceview:buffer=subbuf(b,{src},{n-src});let destview:buffer=subbuf(b,{dst},{n-dst});'+
                  f'let c:i32=copybuf(destview,sourceview,{count});'+get_bytes('b',indices)+'ret c;}')
            check(d,f'overlap-{n}-{src}-{dst}-{count}',code,(count%256,bytes(expected[i] for i in indices)),mask=True)
        # Trap before any unsafe memory operation, return 101, no stdout.
        bad=[
           ('fill-oob','own b:buffer=buf(10);let c:i32=fillbuf(b,42,11);'),
           ('fill-badbyte','own b:buffer=buf(10);let c:i32=fillbuf(b,256,10);'),
           ('fill-negbyte','own b:buffer=buf(10);let c:i32=fillbuf(b,0-1,10);'),
           ('fill-negcount','own b:buffer=buf(10);let c:i32=fillbuf(b,42,0-1);'),
           ('copy-oob','own a:buffer=buf(10);own b:buffer=buf(10);let c:i32=copybuf(a,b,11);'),
           ('copy-neg','own a:buffer=buf(10);own b:buffer=buf(10);let c:i32=copybuf(a,b,0-1);'),
           ('view-overrun','own a:buffer=buf(100);let v:buffer=subbuf(a,50,50);let c:i32=fillbuf(v,22,51);'),
           ('copy-shortsrc','own a:buffer=buf(100);own b:buffer=buf(50);let c:i32=copybuf(a,b,51);'),
           ('fill-revoked-view','own a:buffer=buf(100);let v:buffer=subbuf(a,5,50);let k:i32=releasebuf(a);let c:i32=fillbuf(v,4,20);'),
           ('copy-revoked-view','own a:buffer=buf(100);own b:buffer=buf(100);let v:buffer=subbuf(a,5,50);let k:i32=releasebuf(a);let c:i32=copybuf(b,v,20);'),
        ]
        for name,part in bad:
            check(d,name,f'fn main()->i32 {{{part}ret 0;}}',(101,b''),fail=True,mask=True)
        # Mutate verified IR packets. Must reject malformed src tags without executable publication.
        source='fn main()->i32 {own b:buffer=buf(30);let x:i32=fillbuf(b,9,30);ret x;}'
        src=d/'malformed-source.kru';src.write_text(source)
        packet=d/'orig.ir32';assert cmd(KRU,'emit-ir32',src,packet).returncode==0
        raw=packet.read_bytes();fn,n=struct.unpack_from('<II',raw,8);start=16+fn*16
        records=[list(struct.unpack_from('<BBHIIII',raw,start+i*20)) for i in range(n)]
        idx=next(i for i,r in enumerate(records) if r[0]==64)
        for j,mutation in enumerate([('opcode',0,255),('dst',4,0xffffffff),('src',8,0xffffffff),('src2',12,0xffffffff),('count',16,0xffffffff),('flags',1,3),('depth',2,13)]):
            r=bytearray(raw)
            field,offset,value=mutation
            if offset==1:struct.pack_into('<B',r,start+idx*20+offset,value)
            elif offset==2:struct.pack_into('<H',r,start+idx*20+offset,value)
            else:struct.pack_into('<I' if offset else '<B',r,start+idx*20+offset,value)
            f=d/f'broken-{j}.ir32';out=d/f'broken-{j}.elf';f.write_bytes(r)
            p=cmd(KRU,'wide-native',f,out)
            assert p.returncode!=0 and not out.exists(),('malformed packet produced executable',j,p.returncode)
            tick('malformed-IR rejection')
        # Deterministic byte mutation across header/records/tag trailer, with
        # proper output publication checks. Valid mutations may be accepted.
        rng=random.Random(0x256f00d)
        for j in range(256):
            mutated=bytearray(raw)
            for _ in range(1+rng.randrange(3)):
                at=rng.randrange(len(mutated))
                mutated[at]^=1<<rng.randrange(8)
            f=d/f'fault-{j}.ir32';out=d/f'fault-{j}.elf'
            f.write_bytes(mutated)
            try:p=cmd(KRU,'wide-native',f,out,timeout=2)
            except subprocess.TimeoutExpired:raise AssertionError(('mutated IR timeout',j))
            assert p.returncode>=0,('mutated IR compiler crash',j,p.returncode)
            assert (p.returncode==0)==out.exists(),('partial publication',j,p.returncode)
            tick('deterministic packet mutation without crash/partial ELF')
        print('R256 BULK CPU/SAFETY PASS',counts,'total',sum(counts.values()))
if __name__=='__main__':main()
