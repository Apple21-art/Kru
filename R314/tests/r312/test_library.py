"""Public, full-width independent oracles for byte handling and integer primitives."""
import argparse
from collections import Counter, defaultdict
import itertools
import json
import os
from pathlib import Path
import random
import shutil
import subprocess
import tempfile
import zlib

ROOT=Path(__file__).resolve().parents[2]
CLI=ROOT/'kru'
MASK=(1<<64)-1
MODELS=('qemu64','Conroe','Nehalem','Haswell-noTSX','Opteron_G3,-misalignsse')
MODULES={'ascii':('bytes::ascii',32),'pack':('bytes::packing',32),'crc':('bytes::crc32',32),
         'm32':('math::u32::mean',32),'m64':('math::u64::mean',64),'limb':('math::u64::limb',64)}


def crc32c(data, initial=0):
    # MSB-first reference with the normal polynomial, independent of the
    # reflected shift/mask implementation in the public library.
    def reverse(n,bits):
        return int(f'{n:0{bits}b}'[::-1],2)
    reg=reverse(initial^0xffffffff,32)
    for b in data:
        reg ^= reverse(b,8)<<24
        for _ in range(8):
            reg=((reg<<1)^(0x1edc6f41 if reg>>31 else 0))&0xffffffff
    return reverse(reg,32)^0xffffffff


def cases():
    rng=random.Random(31213)
    groups=defaultdict(list)
    def add(mod,name,args,answer):
        groups[mod].append((name,tuple(args),answer))
    for c in [*range(256),256,257,0x110000,0x80000041,0xffffffff]:
        byte=bytes([c]) if c<256 else None
        for name in ('lower','upper'):
            answer=getattr(byte,name)()[0] if byte else c
            add('ascii',name,[c],answer)
        add('ascii','hex_value',[c],int(chr(c),16) if c<128 and chr(c) in '0123456789abcdefABCDEF' else 16)
    for a in [(0,0,0,0),(255,255,255,255),(0x1234,0xff00,0x1337,0x800000ff),
              *(tuple(255 if i==j else 0 for i in range(4)) for j in range(4)),
              *(tuple(rng.getrandbits(32) for _ in range(4)) for _ in range(100))]:
        b=bytes(v&255 for v in a)
        for order,name in [('little','le32'),('big','be32')]:
            add('pack',name,a,int.from_bytes(b,order))
    assert crc32c(b'123456789')==0xe3069283 and zlib.crc32(b'123456789')==0xcbf43926
    for b in range(256):
        for seed in (0,rng.getrandbits(32)):
            val=b|(rng.getrandbits(24)<<8)
            add('crc','ieee_byte',(seed,val),zlib.crc32(bytes([b]),seed))
            add('crc','castagnoli_byte',(seed,val),crc32c(bytes([b]),seed))
    for bits,key in [(32,'m32'),(64,'m64')]:
        mask=(1<<bits)-1;half=1<<(bits-1)
        vals=[0,1,2,3,127,128,255,half-1,half,half+1,mask-2,mask-1,mask]
        pairs=list(itertools.product(vals,repeat=2))+[(rng.getrandbits(bits),rng.getrandbits(bits)) for _ in range(128)]
        for a,b in pairs:
            add(key,'floor',(a,b),(a+b)//2)
            add(key,'ceil',(a,b),(a+b+1)//2)
            add(key,'midpoint',(a,b),(a+b+(a>b))//2)
    vals=[0,1,2,(1<<31)-1,(1<<32)-1,1<<32,(1<<32)+1,(1<<63)-1,1<<63,MASK-1,MASK]
    for a,b in [*itertools.product(vals,repeat=2),*((rng.getrandbits(64),rng.getrandbits(64)) for _ in range(160))]:
        add('limb','mul_hi',(a,b),(a*b)>>64)
        for c in (0,1,rng.getrandbits(64)):
            add('limb','add_carry',(a,b,c),(a+b+(c&1))>>64)
            add('limb','sub_borrow',(a,b,c),int(a<b+(c&1)))
    return groups


def compile_run(w,source,mode='build',flags=(),guest=None):
    src=w/'case.kru';out=w/'case.elf'
    src.write_text(source)
    p=subprocess.run([CLI,mode,*flags,src,out],capture_output=True,timeout=30)
    assert (p.returncode,p.stdout,p.stderr)==(0,b'',b''),(mode,source[:750],p.stderr)
    data=out.read_bytes()
    def execute(cmd):
        r=subprocess.run(cmd,capture_output=True,timeout=15)
        assert (r.returncode,r.stdout,r.stderr)==(19,b'',b''),(cmd,r,source)
    execute([out])
    if guest:
        for cpu in MODELS:execute([guest,'-cpu',cpu,out])
    out.unlink()
    return data


def streams(w,guest):
    n=0
    # Chunk boundaries cross byte, word and page-size counts. An LCG emits
    # bytes at runtime. Each boundary is compared with an independent oracle.
    for seed,previous in [(0,0),(1,0xffffffff),(0xdeadbeef,0x13579bdf)]:
        source=['use std::bytes::crc32 as c;',
                f'pub fn main(n:i32)->i32{{var x:={seed}u32+cast<u32>(n-1);var i:=0u32;',
                f'var a:={previous}u32;var b:={previous}u32;']
        x=seed;data=bytearray()
        for end in (0,1,7,8,9,255,256,257,4095,4096,4097):
            while len(data)<end:
                x=(x*1664525+1013904223)&0xffffffff
                data.append(x>>24)
            source.extend([f'while i<{end}u32{{x=x*1664525u32+1013904223u32;',
                           'let byte:=x>>24u32;a=c::ieee_byte(a,byte);b=c::castagnoli_byte(b,byte);i+=1u32;}',
                           f'assert_equal(a,{zlib.crc32(data,previous)}u32);assert_equal(b,{crc32c(data,previous)}u32);'])
            n+=2
        source.append('ret 19;}')
        compile_run(w,'\n'.join(source),'unified-build',['--compact'],guest)
    return n


def verify(w,guest):
    counts=Counter()
    for key,rows in cases().items():
        path,bits=MODULES[key]
        for start in range(0,len(rows),10):
            group=rows[start:start+10]
            head=f'use std::{path} as m;\npub fn main(n:i32)->i32{{let d:=cast<u{bits}>(n-1);'
            lines=[]
            for name,args,expected in group:
                fields=[f'({args[0]}u{bits} ^ d)',*(f'{v}u{bits}' for v in args[1:])]
                lines.append(f'assert_equal(m::{name}('+','.join(fields)+f'),{expected}u{bits});')
            src='\n'.join([head,*lines,'ret 19;}'])
            mode='unified-build' if start%20 else 'build'
            flags=['--compact'] if start%30 else []
            data=compile_run(w,src,mode,flags,guest if start==0 else None)
            if start==0:
                # Changing one full-width answer must trap with a diagnostic.
                wrong=group[0][2]^(1<<(bits-1))
                bad=src.replace(f'),{group[0][2]}u{bits});',f'),{wrong}u{bits});',1)
                (w/'bad.kru').write_text(bad);out=w/'bad.elf'
                p=subprocess.run([CLI,'build',w/'bad.kru',out],capture_output=True,timeout=30)
                assert p.returncode==0 and not p.stdout and not p.stderr,p
                p=subprocess.run([out],capture_output=True,timeout=10)
                assert p.returncode==101 and p.stderr and not p.stdout,p
                out.unlink()
                counts['high_bit_mutations_trapped']+=1
                assert compile_run(w,src,'build' if mode=='unified-build' else 'unified-build',flags)==data
            counts[key+'_oracle_results']+=len(group)
            counts['public_source_batches']+=1
    counts['stream_checkpoint_results']=streams(w,guest)
    # A two-limb addition and subtraction chain checks both limbs and carry/borrow.
    rng=random.Random(31234)
    for _ in range(20):
        x,y=[rng.getrandbits(128) for _ in range(2)]
        a,b=x&MASK,y&MASK;hi,hj=x>>64,y>>64
        src=f'''use std::math::u64::limb as l;
pub fn main(n:i32)->i32{{let a:={a}u64^cast<u64>(n-1);let b:={b}u64;
let hi:={hi}u64;let hj:={hj}u64;
let carry:=l::add_carry(a,b,0u64);let borrow:=l::sub_borrow(a,b,0u64);
assert_equal(a+b,{(x+y)&MASK}u64);assert_equal(hi+hj+carry,{((x+y)>>64)&MASK}u64);
assert_equal(l::add_carry(hi,hj,carry),{(x+y)>>128}u64);
assert_equal(a-b,{(x-y)&MASK}u64);assert_equal(hi-hj-borrow,{((x-y)>>64)&MASK}u64);
assert_equal(l::sub_borrow(hi,hj,borrow),{int(x<y)}u64);ret 19;}}'''
        compile_run(w,src)
        counts['chained_128bit_checks']+=6
    return dict(counts)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--qemu',action='store_true')
    args=p.parse_args()
    guest=(os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')) if args.qemu else None
    if args.qemu and not guest:p.error('qemu-x86_64 required')
    with tempfile.TemporaryDirectory(prefix='kru312-libs-') as d:
        print(json.dumps(verify(Path(d),guest),indent=2))
