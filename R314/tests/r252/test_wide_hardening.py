#!/usr/bin/env python3
"""R252 exhaustive bounded integer, verifier and ABI-independent regression.

Runs mature and wide compiled executables independently. Python is only a
host-side differential / malicious-packet test runner. Released executables
remain freestanding native Linux x86-64, with no Python or C dependency.
"""
from pathlib import Path
import collections, random, struct, subprocess, tempfile

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
C=collections.Counter()

def call(*args, data=b'', timeout=12):
    return subprocess.run([str(x) for x in args],cwd=ROOT,input=data,capture_output=True,timeout=timeout)

def source(d, name, s, replay=False):
    p=d/(name+'.kru');p.write_text(s)
    a=d/(name+'.old.elf');b=d/(name+'.new.elf')
    old=call(KRU,'build',p,a)
    new=call(KRU,'ssa-wide-native',p,b)
    assert old.returncode==new.returncode==0,(name,'compile',old.stderr[-300:],new.stderr[-300:])
    outa=call(a);outb=call(b)
    assert (outa.returncode,outa.stdout)==(outb.returncode,outb.stdout),(name,outa,outb)
    assert outa.stderr==outb.stderr,(name,'stderr diagnostic mismatch',outa.stderr,outb.stderr)
    C['source exit/stdout equivalence']+=1
    if replay:
        sm=d/(name+'.ssa.machine');ir=d/(name+'.krir32');z=d/(name+'.replay.elf')
        for args in [(KRU,'emit-ssa-machine',p,sm),(KRU,'emit-ir32',sm,ir),(KRU,'wide-native',ir,z)]:
            r=call(*args)
            assert r.returncode==0,(name,args,r.stderr[-200:])
        assert b.read_bytes()==z.read_bytes(),(name,'staged machine output differs')
        C['staged IR exact output']+=1
    return outb

def rec(op,dest=0,a=0,b=0,imm=0):
    return struct.pack('<BBHIIII',op,0,0,dest,a,b,imm)

def packet(records,tags,ret=1):
    n=len(records)
    return (b'KRMIR242'+struct.pack('<II',1,n)+struct.pack('<IIII',0,n,0,0)+
        b''.join(records)+b'KRMTYP42'+struct.pack('<II',1,n)+
        bytes([ret])+b'\0'*16+struct.pack('<I',len(tags))+bytes(tags)+b'\0')

def ir(d,name,blob,exp=None,reject=False):
    x=d/(name+'.krir32');z=d/(name+'.elf')
    x.write_bytes(blob);z.unlink(missing_ok=True)
    p=call(KRU,'wide-native',x,z)
    if reject:
        assert p.returncode!=0 and not z.exists(),(name,'malformed accepted',p.returncode,p.stderr[-150:])
        assert p.returncode>=0,(name,'compiler crashed',p.returncode)
        C['malformed IR rejected']+=1
        return
    assert p.returncode==0 and z.exists(),(name,'unexpected rejection',p.returncode,p.stderr[-250:])
    q=call(z,timeout=3)
    assert q.returncode==exp,(name,'wrong status',q.returncode,exp,q.stderr)
    C['raw IR semantic checks']+=1

def constreg(val,tag,dest):
    """Simple IR32 constant, with correct sign extension for narrow imm32."""
    assert val in range(0,2**31)
    return rec(1,dest,imm=val)

def run():
    rng=random.Random(252198)
    with tempfile.TemporaryDirectory(prefix='kru-r252-hardening-') as t:
        d=Path(t)
        # Signed/unsigned width-sensitive arithmetic and the signedness tags.
        for typ in ('i32','i64','u32','u64'):
            for op in ('+','-','*','&','|','^'):
                for i in range(8):
                    x=rng.randrange(1,100000);y=rng.randrange(1,100000)
                    p=f'fn main()->{typ} {{var x:{typ}={x};var y:{typ}={y};ret x{op}y;}}\n'
                    source(d,f'alu-{typ}-{op.replace("*","mul")}-{i}',p,replay=i==0 and op in ('+','^'))
        for typ in ('i32','i64','u32','u64'):
            width=32 if typ.endswith('32') else 64
            for op in ('<<','>>'):
                for i,(x,c) in enumerate((
                    (0,0),(1,0),(1,1),(3,7),(17,width-1),(17,width),
                    (113,width+1),(79,3),(0x1234,6),(2,10))):
                    s=f'fn main()->{typ} {{var x:{typ}={x};var c:{typ}={c};ret x{op}c;}}\n'
                    source(d,f'shift-{typ}-{op.replace("<","L").replace(">","R")}-{i}',s,replay=(i in (1,5)))
                    C['shift edge cases']+=1
            if typ[0]=='i':
                for op in ('<<','>>'):
                    source(d,f'shift-negative-count-{typ}-{op.replace("<","L").replace(">","R")}',
                        f'fn main()->{typ} {{var x:{typ}=10;var c:{typ}=0-1;ret x{op}c;}}\n')
                    C['shift edge cases']+=1
        for typ in ('i32','i64','u32','u64'):
            for op in ('/','%'):
                for i,(x,y) in enumerate(((0,1),(1,1),(100,3),(12345,67),
                                           (99999,9),(1,0),(65535,0),(0,0),
                                           (99999,1),(16383,13))):
                    s=f'fn main()->{typ} {{var x:{typ}={x};var y:{typ}={y};ret x{op}y;}}\n'
                    source(d,f'divrem-{typ}-{op.replace("/","div")}-{i}',s,replay=(i==3))
                    C['div/remainder edge cases']+=1
        for typ in ('u32','u64'):
            for i,(x,y) in enumerate(((0,0),(0,1),(1,0),(2,17),
                                      (2147483648,1),(2147483648,2147483648))):
                s=f'fn main()->i32 {{var x:{typ}={x};var y:{typ}={y};if x<y {{ret 1;}} ret 0;}}\n'
                source(d,f'ult-{typ}-{i}',s,replay=i==3)
        # Portable POPCNT, CTZ and CLZ (including zero and full-width bits).
        # Returned values are i32; exercise both frontends as well as IR32.
        for typ,bits,tag in [('u32',32,4),('u64',64,3)]:
            vectors=[0,1,2,3,4,7,8,255,(1 << (bits-1)),(1 << bits)-1,
                     ((1 << bits)-1)^3]
            vectors.extend(rng.getrandbits(bits) for _ in range(30))
            for op,opcode in [('popcnt',80 if bits==32 else 81),
                              ('ctz',82 if bits==32 else 83),
                              ('clz',96 if bits==32 else 97)]:
                for i,value in enumerate(vectors):
                    src=(f'fn main()->i32 {{var x:{typ}={value};'
                         f'var n:i32={op}{bits}(x);ret n;}}\n')
                    source(d,f'bitcount-{bits}-{op}-{i}',src,replay=i==0)
                    C['bit count source edge and random']+=1
                # Keep untrusted packets honest: verify the exact operation
                # and canonical unused slots, even for high bits.
                for i,value in enumerate((0,1,7,255)):
                    records=[rec(1,0,imm=value),rec(opcode,1,0),rec(6,1)]
                    ir(d,f'bitcount-ir-{bits}-{op}-{i}',
                       packet(records,[tag,1]),
                       exp=((value.bit_count() if op=='popcnt' else
                             (bits if value==0 else ((value & -value).bit_length()-1)
                              if op=='ctz' else bits-value.bit_length()))&255))
                    C['bit count raw IR']+=1
        # Type confusions, extra operands and reserved immediate on unary ops.
        for opcode,src_tag in ((80,4),(81,3),(82,4),(83,3),(96,4),(97,3)):
            badtag=3 if src_tag==4 else 4
            for reason,records,tags in [
                ('wrong-source',[rec(1,0,imm=2),rec(opcode,1,0),rec(6,1)],[badtag,1]),
                ('wrong-dest',[rec(1,0,imm=2),rec(opcode,1,0),rec(6,1)],[src_tag,src_tag]),
                ('extra-operand',[rec(1,0,imm=2),rec(opcode,1,0,1),rec(6,1)],[src_tag,1]),
                ('extra-immediate',[rec(1,0,imm=2),rec(opcode,1,0,0,1),rec(6,1)],[src_tag,1])
            ]:
                ir(d,f'bitcount-malformed-{opcode}-{reason}',
                   packet(records,tags,ret=tags[1]),reject=True)
                C['bit count malformed IR rejected']+=1
        # Explicitly verify high bits on unsigned 64-bit operations by
        # comparing the *entire* result using EQ64, not merely process exit.
        for bits,tag,ops in [(32,4,(39,40)),(64,3,(35,36))]:
            for op in ops:
                for i in range(50):
                    x=rng.randrange(0,1<<30);y=rng.randrange(1,1<<20)
                    want=x//y if op in (39,35) else x%y
                    records=[constreg(x,tag,0),constreg(y,tag,1),rec(op,2,0,1),
                             constreg(want,tag,3),rec(14 if bits==32 else 9,4,2,3),rec(6,4)]
                    ir(d,f'unsigned-raw-{bits}-{op}-{i}',packet(records,[tag,tag,tag,tag,1]),exp=1)
            # high-bit input and expected high-bit output via CONST-HIGH.
            records=[rec(25,0,imm=0x80000000),rec(1,1,imm=1),
                     rec(35,2,0,1),rec(25,3,imm=0x80000000),rec(9,4,2,3),rec(6,4)]
            if bits==64:
                ir(d,'u64-high-bit-preservation',packet(records,[3,3,3,3,1]),exp=1)
        # Rotates wrap the count; checked shifts intentionally do not.
        for bits,tag,ops in [(32,4,(48,49)),(64,3,(50,51))]:
            for op in ops:
                for count in (0,1,2,bits-1,bits,bits+1,255,0x1234):
                    records=[rec(1,0,imm=1),rec(1,1,imm=count),rec(op,2,0,1),
                             rec(1,3,imm=(1 << (count % bits)) if op in (48,50) and count % bits < 30 else 1),
                             rec(6,2)]
                    mask=(1<<bits)-1
                    expected=(1 << (count%bits)) & mask if op in (48,50) else ((1>>(count%bits))|(1<<(bits-count%bits))) & mask
                    ir(d,f'rotate-{bits}-{op}-{count}',packet(records,[tag]*4,ret=tag),exp=expected&255)
        # Targeted runtime shift traps on malicious but well-typed IR32.
        for bits,tag,left in ((32,1,22),(32,4,22),(64,2,29),(64,3,29)):
            for c in (bits,bits+1,0xffffffff):
                ir(d,f'shift-trap-{bits}-{tag}-{c}',packet([
                    rec(1,0,imm=3),rec(1,1,imm=c),rec(left,2,0,1),rec(6,2)],
                    [tag]*3,ret=tag),exp=101)
        # Poison opcode shape, wrong type, operand, control and trailer bounds.
        valid=packet([rec(1,0,imm=5),rec(1,1,imm=7),rec(22,2,0,1),rec(6,2)],[1]*3)
        invalid=[
          ('zero-header',b'\0'*len(valid)),('truncated',valid[:-4]),
          ('oversized-record-count',valid[:12]+struct.pack('<I',0xffffffff)+valid[16:]),
          ('bad-type-tag',packet([rec(1,0,imm=1),rec(1,1,imm=1),rec(39,2,0,1),rec(6,2)],[1,1,1])),
          ('mixed-width-shift',packet([rec(1,0,imm=1),rec(1,1,imm=1),rec(22,2,0,1),rec(6,2)],[1,2,1])),
          ('bad-shift-imm',packet([rec(1,0,imm=1),rec(1,1,imm=1),rec(22,2,0,1,1),rec(6,2)],[1]*3)),
          ('bad-rotate-imm',packet([rec(1,0,imm=1),rec(1,1,imm=1),rec(48,2,0,1,2),rec(6,2)],[4]*3,ret=4)),
          ('bad-ult-result',packet([rec(1,0,imm=1),rec(1,1,imm=1),rec(37,2,0,1),rec(6,2)],[4]*3,ret=4)),
          ('bad-div-source',packet([rec(1,0,imm=1),rec(1,1,imm=1),rec(35,2,0,1),rec(6,2)],[3,2,3],ret=3)),
          ('uninit-after-jump',packet([rec(7,imm=2),rec(1,0,imm=3),rec(6,0)],[1])),
        ]
        for name,p in invalid:ir(d,name,p,reject=True)
        # Deterministic byte fuzz. Any accepted mutated packet is valid enough
        # to compile, but never implies semantics match a chosen source.
        for i in range(400):
            b=bytearray(valid)
            for _ in range(rng.randrange(1,4)):
                pos=rng.randrange(len(b));b[pos]^=1<<rng.randrange(8)
            x=d/'fuzz.krir32';z=d/'fuzz.elf';x.write_bytes(b);z.unlink(missing_ok=True)
            p=call(KRU,'wide-native',x,z,timeout=3)
            assert p.returncode>=0,(i,'compiler fatal signal',p.returncode)
            if p.returncode:
                assert not z.exists(),(i,'invalid output leaked')
            else:
                assert z.exists(),(i,'successful compile omitted output')
            C['mutated IR handled without compiler crash']+=1
        print('R252 HARDENING PASS:',dict(sorted(C.items())),'TOTAL',sum(C.values()))

if __name__=='__main__':run()
