"""Exercise compact frame encodings, native public routes and CRC concatenation."""
import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import ctypes
import ctypes.util
import json
import mmap
import os
from pathlib import Path
import random
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r312'))
import test_allocator as allocator
from test_library import crc32c
CLI=ROOT/'kru'
MACHINE=ROOT/'.kru-current/kru-machine'
OLD,=(ROOT/'.kru-releases').glob('r312-*/kru')
MASK=(1<<64)-1


def call(cmd, data=None, **kw):
    return subprocess.run(cmd,input=data,capture_output=True,timeout=20,**kw)


def ok(cmd, status=0, data=None, **kw):
    r=call(cmd,data,**kw)
    assert (r.returncode,r.stderr)==(status,b''),(cmd,r.returncode,r.stderr)
    return r.stdout


def pack(funcs):
    records=[]
    descriptors=[]
    for argc,body in funcs:
        descriptors.append(struct.pack('<HHB3x',len(records),len(body),argc))
        records.extend(body)
    return (b'KRMACH31'+struct.pack('<II',len(funcs),len(records))+b''.join(descriptors)+
            b''.join(struct.pack('<4BI',*r) for r in records))


def word(dst,scratch,value):
    return [(25,dst,0,0,((value+(1<<31))>>32)&0xffffffff),
            (1,scratch,0,0,value&0xffffffff),(2,dst,dst,scratch,0)]


def abi_case(n,live,seed,wrong):
    rng=random.Random(seed)
    vals=[rng.getrandbits(64) for _ in range(n)]
    entry=[]
    for i,x in enumerate(vals):entry.extend(word(i,90,x))
    # The nested call must preserve all still-live input values.
    body=[(5,71,2,0,0),(1,77,0,0,33)]
    answer=17
    for i in live:
        body.extend([(4,71,71,77,0),(27,71,71,i,0)])
        answer=((answer*33)^vals[i])&MASK
    body.append((6,71,0,0,0))
    entry.append((5,91,1,0,n))
    entry.extend(word(92,93,answer^((1<<47) if wrong else 0)))
    entry.extend([(9,94,91,92,0),(6,94,0,0,0)])
    return pack([(0,entry),(n,body),(0,[(1,0,0,0,17),(6,0,0,0,0)])])


def native(w,guest,counts):
    out=w/'elf'
    def verify(packet,want,model_cpus=()):
        small=ok([MACHINE,'--compact'],data=packet)
        fast=ok([MACHINE,'--speed'],data=packet)
        assert len(fast)<=len(small)
        for image in (small,fast):
            out.write_bytes(image)
            out.chmod(0o755)
            assert ok([out],want)==b''
        for cpu in model_cpus:
            assert ok([guest,'-cpu',cpu,MACHINE,'--speed'],data=packet)==fast
            assert ok([guest,'-cpu',cpu,out],want)==b''
            counts['guest_rebuild_and_run']+=1
        return fast,small
    for n in range(17):
        patterns=[[],list(range(n)),list(reversed(range(n))),list(range(0,n,2))]
        patterns += [[i] for i in range(n)]
        for index,live in enumerate(patterns):
            for wrong in (False,True):
                fast,small=verify(abi_case(n,live,n*100+index,wrong),int(not wrong),
                                  allocator.MODELS if guest and index==1 and n in (6,7,16) and not wrong else ())
                counts['argument_cases']+=1
                if n and live:assert len(fast)<len(small)
        if n==16:
            assembly=ok(['objdump','-D','-b','binary','-m','i386:x86-64','-Mintel','--start-address=176',out]).decode()
            assert '[rbp+0x58]' in assembly
    for n in (4,5,6,15,16,17,18,20,21,22,31,32,63,64,65,127,128,192,240):
        body=allocator.pressure(n)
        x=0x82a420194a9567c1
        expected=allocator.model.reference(body,x)
        for mutated in (False,True):
            p=allocator.fullword_packet(body,x,expected^(0x100000000 if mutated else 0))
            fast,small=verify(p,int(not mutated),allocator.MODELS if guest and n==240 and not mutated else ())
            counts['spill_cases']+=1
            if n==240:
                # Check actual instruction boundaries, both sides of disp8's limit.
                dis=ok(['objdump','-D','-b','binary','-m','i386:x86-64','-Mintel','--start-address=176',out]).decode()
                for line in dis.splitlines():
                    if '[rbp-0x80]' in line:assert ' 80 ' in line.replace('\t',' ') and 'ff ff ff' not in line
                    if '[rbp-0x88]' in line:assert '78 ff ff ff' in line
                assert '[rbp-0x80]' in dis and '[rbp-0x88]' in dis
    for i in range(36):
        rec,size=allocator.model.make(i)
        rec=allocator.remap(rec,size,i)
        x=random.Random(i).getrandbits(64)
        expected=allocator.model.reference(rec,x)
        packet=allocator.model.encode(rec,255)
        fast=ok([MACHINE,'--speed'],data=packet)
        out.write_bytes(fast)
        seeds=[x,0,1,1<<63,MASK]
        result=ok([sys.executable,__file__,'--execute',out,json.dumps(seeds)])
        assert json.loads(result)==[allocator.model.reference(rec,v) for v in seeds]
        counts['modeled_full_width_results']+=len(seeds)
        counts['modeled_loops']+=1
    for flag in ('--spee','--speedx','--speed=1','--SPEED',''):
        r=call([MACHINE,flag],abi_case(0,[],1,False))
        assert r.returncode>0 and not r.stdout
        counts['invalid_options']+=1
    for p in [b'',b'KRMACH31',pack([(0,[(7,0,0,0,65535)])]),abi_case(16,[],1,False)[:-1]]:
        r=call([MACHINE,'--speed'],p)
        ref=call([MACHINE,'--compact'],p)
        assert (r.returncode,r.stdout,r.stderr)==(ref.returncode,b'',ref.stderr) and r.returncode>0
        counts['malformed_packets']+=1


def apply_matrix(columns,v):
    r=0
    for i,col in enumerate(columns):
        if (v>>i)&1:r^=col
    return r


def powers(poly):
    def shift_byte(v):
        for _ in range(8):
            v=(v>>1)^(poly if v&1 else 0)
        return v
    mats=[[shift_byte(1<<i) for i in range(32)]]
    for _ in range(63):
        last=mats[-1]
        mats.append([apply_matrix(last,x) for x in last])
    return mats


def advance(mats,left,n):
    for i in range(n.bit_length()):
        if (n>>i)&1:left=apply_matrix(mats[i],left)
    return left


def combination(w,guest,counts):
    rng=random.Random(0xc313)
    z=ctypes.CDLL(ctypes.util.find_library('z') or 'libz.so.1')
    combine=z.crc32_combine64
    combine.argtypes=[ctypes.c_ulong,ctypes.c_ulong,ctypes.c_int64]
    combine.restype=ctypes.c_ulong
    for name,poly,oracle in [('ieee',0xedb88320,zlib.crc32),('castagnoli',0x82f63b78,crc32c)]:
        matrices=powers(poly)
        rows=[]
        for size in [0,1,2,7,8,9,31,32,33,255,256,257,1024,4097]:
            data=rng.randbytes(size)
            whole=oracle(data)
            for cut in sorted({0,1 if size else 0,size//2,max(0,size-1),size}):
                left,right=oracle(data[:cut]),oracle(data[cut:])
                n=size-cut
                assert (advance(matrices,left,n)^right)==whole
                rows.append((left,right,n,whole))
                counts['real_split_checks']+=1
        lengths=sorted({1,2,3,MASK,*[v for i in range(64) for v in ((1<<i)-1,1<<i,(1<<i)+1)]})
        for n in lengths:
            left,right=rng.getrandbits(32),rng.getrandbits(32) if n else 0
            answer=advance(matrices,left,n)^right
            if name=='ieee' and n<(1<<63):
                assert combine(left,right,n)==answer
                counts['zlib_combine64_differentials']+=1
            rows.append((left,right,n,answer))
            counts['length_boundary_checks']+=1
        rows.append((0x80000001,0xabcdef01,0,0x80000001))
        for start in range(0,len(rows),8):
            src=w/'combo.kru';out=w/'combo'
            src.write_text('use std::bytes::crc32::combine as c;\npub fn main(n:i32)->i32{let d:=cast<u32>(n-1);\n'+
                ''.join(f'assert_equal(c::{name}({l}u32^d,{r}u32,{n}u64),{v}u32);\n' for l,r,n,v in rows[start:start+8])+'ret 19;}\n')
            ok([CLI,'build','--speed',src,out])
            ok([out],19)
            if guest and (start==0 or start+8>=len(rows)):
                for cpu in allocator.MODELS:
                    ok([guest,'-cpu',cpu,out],19)
                    counts['guest_crc_batches']+=1
            out.unlink()
        for base in range(0,len(lengths),5):
            lines=[]
            for idx,n in enumerate(lengths[base:base+5]):
                expected_factor=advance(matrices,1<<31,n)
                lines.append(f'let f{idx}:=c::{name}_factor({n}u64);assert_equal(f{idx},{expected_factor}u32);')
                for _ in range(3):
                    left=rng.getrandbits(32)
                    right=rng.getrandbits(32) if n else 0
                    want=advance(matrices,left,n)^right
                    lines.append(f'assert_equal(c::{name}_apply({left}u32^d,{right}u32,f{idx}),{want}u32);')
                    counts['precomputed_applications']+=1
                counts['verified_factors']+=1
            src=w/'factors.kru'
            src.write_text('use std::bytes::crc32::combine as c;\npub fn main(n:i32)->i32{let d:=cast<u32>(n-1);\n'+'\n'.join(lines)+'ret 19;}')
            ok([CLI,'build','--speed',src,out])
            ok([out],19)
            out.unlink()


def routes(w,counts):
    src=ROOT/'tests/r310/integer_mix.kru'
    mach,fnir=w/'machine',w/'fnir'
    ok([CLI,'typed-machine',src,mach])
    ok([CLI,'typed-fnir',src,fnir])
    image=ok([MACHINE,'--speed'],data=mach.read_bytes())
    for route,inp in [('build',src),('unified-build',src),('fast-build',src),('fnir-build',fnir),('machine-build',mach)]:
        for fused in ('0','1'):
            out=w/'public'
            ok([CLI,route,'--speed',inp,out],env=dict(os.environ,KRU_FUSED=fused))
            assert out.read_bytes()==image
            ok([out],19)
            ok([out,'x'],19)
            out.unlink()
            counts['public_route_matches']+=1
    out=w/'race'
    with ThreadPoolExecutor(max_workers=12) as pool:
        results=list(pool.map(lambda i:call([CLI,'build' if i%2 else 'unified-build','--speed',src,out]),range(12)))
    assert sum(r.returncode==0 for r in results)==1 and min(r.returncode for r in results)>=0 and out.read_bytes()==image
    assert call([CLI,'build','--speed',src,out]).returncode>0 and out.read_bytes()==image
    counts['publishers']=len(results)
    for body,route,status,output in [('fn main()->i32{putc(65);ret 19;}','build',19,b'A'),
        ('struct P{x:i32,y:i32}\nfn f(n:i32)->P{if n==0{ret P{x:11,y:13};}ret f(n-1);}\nfn main()->i32{let p:=f(5);ret p.x+p.y;}','unified-build',24,b'')]:
        wide=w/'wide.kru';wide.write_text(body)
        old=w/'before';new=w/'after'
        pre=call([CLI,route,wide,old]);now=call([CLI,route,'--speed',wide,new])
        assert pre.returncode==now.returncode==0 and pre.stdout==now.stdout==b''
        assert now.stderr==b"kru: --speed used the wide backend's native code and ELF layout\n"+pre.stderr
        assert old.read_bytes()==new.read_bytes() and ok([new],status)==output
        old.unlink();new.unlink();counts['wide_fallbacks']+=1
    src=ROOT/'tests/r310/imported_checked_cast.kru'
    states=[]
    for flag in ('--compact','--speed'):
        out=w/'trap';ok([CLI,'build',flag,src,out])
        p=call([out]);states.append((p.returncode,p.stdout,p.stderr));out.unlink()
    assert states[0]==states[1] and states[0][0]==101 and states[0][2]
    bad=w/'bad.kru';bad.write_text('fn main()->i32{ret missing(;}')
    o=w/'never';p=call([CLI,'build','--speed',bad,o])
    assert p.returncode>0 and p.stderr and not o.exists()
    counts['trap_and_frontend_rejections']=2


def execute_image(path,seeds):
    image=Path(path).read_bytes()
    entry=struct.unpack_from('<Q',image,24)[0]
    ph=struct.unpack_from('<Q',image,32)[0]
    file_offset,vaddr=struct.unpack_from('<QQ',image,ph+8)
    entry=file_offset+entry-vaddr
    assert image[entry:entry+5]==bytes.fromhex('488b3c24e8')
    function=entry+9+struct.unpack_from('<i',image,entry+5)[0]
    with mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC) as mem:
        mem.write(image)
        pointer=ctypes.addressof(ctypes.c_char.from_buffer(mem))+function
        f=ctypes.CFUNCTYPE(ctypes.c_uint64,ctypes.c_uint64)(pointer)
        print(json.dumps([f(v) for v in seeds]))


if __name__=='__main__':
    if sys.argv[1:2]==['--execute']:
        execute_image(sys.argv[2],json.loads(sys.argv[3]))
        raise SystemExit(0)
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--qemu',action='store_true')
    args=parser.parse_args()
    guest=(os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')) if args.qemu else None
    if args.qemu and not guest:parser.error('qemu-x86_64 is required')
    counts=Counter()
    with tempfile.TemporaryDirectory(prefix='kru313-test-') as d:
        w=Path(d)
        native(w,guest,counts)
        combination(w,guest,counts)
        routes(w,counts)
    print(json.dumps(counts,indent=2))
