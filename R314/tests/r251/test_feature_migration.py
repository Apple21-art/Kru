#!/usr/bin/env python3
"""R251 native wide feature-migration differential + malicious IR32 tests.

Python is solely a host-side oracle/test runner. The compiler, generated
programs, and runtime are freestanding assembly/machine code.
"""
from pathlib import Path
import subprocess, tempfile, struct, random

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'

def call(*argv,timeout=30):
    return subprocess.run([str(x) for x in argv],cwd=ROOT,capture_output=True,timeout=timeout)

def good_compile(*args):
    p=call(*args)
    assert p.returncode==0,(args,p.returncode,p.stderr[-400:])

def source_case(d,name,source,expected=None,staged=True,stdin=b''):
    src=d/(name+'.kru');src.write_text(source)
    old=d/(name+'.old.elf');new=d/(name+'.wide.elf')
    good_compile(KRU,'build',src,old)
    good_compile(KRU,'ssa-wide-native',src,new)
    a=subprocess.run([old],input=stdin,capture_output=True,timeout=15)
    b=subprocess.run([new],input=stdin,capture_output=True,timeout=15)
    assert (a.returncode,a.stdout,a.stderr)==(b.returncode,b.stdout,b.stderr),(name,(a.returncode,a.stdout,a.stderr),(b.returncode,b.stdout,b.stderr))
    if expected is not None:assert (b.returncode,b.stdout)==expected,(name,b.returncode,b.stdout,expected)
    if staged:
        packet=d/(name+'.krir32');rep=d/(name+'.replay.elf')
        sm=d/(name+'.ssa.machine')
        good_compile(KRU,'emit-ssa-machine',src,sm)
        good_compile(KRU,'emit-ir32',sm,packet)
        good_compile(KRU,'wide-native',packet,rep)
        assert new.read_bytes()==rep.read_bytes(),name+' source/replay differs'
    return b

def rejected(d,name,packet):
    p=d/(name+'.krir32');out=d/(name+'.elf')
    p.write_bytes(packet);out.unlink(missing_ok=True)
    cp=call(KRU,'wide-native',p,out)
    assert cp.returncode!=0 and not out.exists(),(name,cp.returncode,cp.stderr[-300:])

def rec(op,d=0,a=0,b=0,imm=0):
    return struct.pack('<BBHIIII',op,0,0,d,a,b,imm)

def packet(records,tags,ret=1):
    n=len(records)
    return (b'KRMIR242'+struct.pack('<II',1,n)+struct.pack('<IIII',0,n,0,0)
            +b''.join(records)+b'KRMTYP42'+struct.pack('<II',1,n)
            +bytes([ret])+b'\x00'*16+struct.pack('<I',len(tags))+bytes(tags)+b'\x00')

def main():
    counts={'source differential':0,'runtime traps':0,'malicious IR32 rejected':0}
    with tempfile.TemporaryDirectory(prefix='kru-r251-') as temp:
        d=Path(temp)
        # Independent compiled code comparison: escaping, dynamic putc and
        # combined I/O; no source strings in the generated output are trusted
        # until the literal trailer and each offset/length has been verified.
        io_cases=[
            ('hello','fn main()->i32 {puts("Hello");ret 0;}\n',(0,b'Hello')),
            ('escapes','fn main()->i32 {puts("A\\nB\\tC\\rD\\0E\\\\\\\"!");ret 0;}\n',(0,b'A\nB\tC\rD\x00E\\"!')),
            ('two-puts','fn main()->i32 {puts("ABC");puts("xyz");ret 7;}\n',(7,b'ABCxyz')),
            ('char','fn main()->i32 {putc(65);putc(66);ret 3;}\n',(3,b'AB')),
            ('char-zero','fn main()->i32 {putc(0);ret 0;}\n',(0,b'\x00')),
            ('char-max','fn main()->i32 {putc(255);ret 4;}\n',(4,b'\xff')),
            ('char-invalid','fn main()->i32 {putc(256);ret 4;}\n',(101,b'')),
            ('char-neg','fn main()->i32 {putc(0-1);ret 4;}\n',(101,b'')),
        ]
        for name,src,want in io_cases:
            source_case(d,'io-'+name,src,want)
            counts['source differential']+=1
        for i in range(24):
            n=i*i+1
            src=f'fn main()->i32 {{ret sqrt64(float64({n*n}))==float64({n});}}\n'
            source_case(d,'sqrt-'+str(i),src,(1,b''))
            counts['source differential']+=1
        for i in range(40):
            length=1+i%13;index=i%length;value=(i*57)%256
            src=(f'fn main()->i32 {{var b:buffer=buf({length});set(b,{index},{value});'
                 f'ret get(b,{index});}}\n')
            source_case(d,'buffer-'+str(i),src,(value,b''))
            counts['source differential']+=1
        for i in range(18):
            length=1+i%13;index=i%length;value=(i*17)%256
            src=(f'fn main()->i32 {{var b:buffer=buf({length});'
                 f'var alias:buffer=b;set(alias,{index},{value});ret get(b,{index});}}\n')
            source_case(d,'alias-'+str(i),src,(value,b''))
            counts['source differential']+=1
        for i in range(40):
            length=2+i%12;start=i%length;count=length-start
            value=(i*29)%256
            src=(f'fn main()->i32 {{var b:buffer=buf({length});set(b,{start},{value});'
                 f'var v:buffer=subbuf(b,{start},{count});ret get(v,0);}}\n')
            source_case(d,'view-'+str(i),src,(value,b''))
            counts['source differential']+=1
        for i in range(20):
            length=3+i%8;start=i%length;value=(i*31)%256
            src=(f'fn main()->i32 {{var b:buffer=buf({length});set(b,{start},{value});'
                 f'var v:buffer=subbuf(b,{start},{length-start});'
                 'var w:buffer=subbuf(v,0,1);ret get(w,0);}\n')
            source_case(d,'nested-view-'+str(i),src,(value,b''))
            counts['source differential']+=1
        for i in range(15):
            length=1+i
            src=(f'fn main()->i32 {{var b:buffer=buf({length});'
                 f'var v:buffer=subbuf(b,{length},0);ret buflen(v);}}\n')
            source_case(d,'empty-view-'+str(i),src,(0,b''))
            counts['source differential']+=1
        for i in range(20):
            length=i
            src=f'fn main()->i32 {{var b:buffer=buf({length});ret buflen(b);}}\n'
            source_case(d,'buflen-'+str(i),src,(i,b''))
            counts['source differential']+=1
        for i in range(32):
            a=i*i*17+7;b=i+1
            value=a//b
            src=f'fn main()->i32 {{ret {a}/{b};}}\n'
            source_case(d,'divide-'+str(i),src,(value&255,b''))
            counts['source differential']+=1
        for i in range(20):
            a=-(i*i*7+1);b=i+1
            value=-(abs(a)//b)
            src=f'fn main()->i32 {{ret (0-{abs(a)})/{b};}}\n'
            source_case(d,'divide-negative-'+str(i),src,(value&255,b''))
            counts['source differential']+=1
        for i in range(20):
            a=i*i*17+7;b=i+1
            value=a%b
            src=f'fn main()->i32 {{ret {a}%{b};}}\n'
            source_case(d,'modulo-'+str(i),src,(value&255,b''))
            counts['source differential']+=1
        for i,value in enumerate((b'',b'A',b'\x00',b'\xff',b'123')):
            src='fn main()->i32 {ret getc();}\n'
            expected=(-1 if not value else value[0])&255
            source_case(d,'getc-'+str(i),src,(expected,b''),stdin=value)
            counts['source differential']+=1
        for i in range(20):
            value=(i*19)%256
            src=(f'fn helper()->i32 {{own b:buffer=buf(4);set(b,1,{value});'
                 'ret get(b,1);}\nfn main()->i32 {ret helper();}\n')
            source_case(d,'owned-'+str(i),src,(value,b''))
            counts['source differential']+=1
        # Allocate more than one metadata slab's 170 descriptors. This checks
        # the slab fast/slow boundary rather than only single-buffer behavior.
        for n in (170,171,343):
            lines=['fn main()->i32 {']
            for j in range(n):
                lines += [f'var b{j}:buffer=buf(1);',f'set(b{j},0,{j%256});']
            lines += [f'ret get(b{n-1},0);','}']
            source_case(d,'slab-'+str(n),'\n'.join(lines)+'\n',((n-1)%256,b''),staged=False)
            counts['source differential']+=1
        for name,source in {
            'negative-len':'fn main()->i32 {var b:buffer=buf(0-1);ret get(b,0);}\n',
            'negative-index':'fn main()->i32 {var b:buffer=buf(2);ret get(b,0-1);}\n',
            'index-oob':'fn main()->i32 {var b:buffer=buf(2);ret get(b,2);}\n',
            'index-zero-len':'fn main()->i32 {var b:buffer=buf(0);ret get(b,0);}\n',
            'set-oob':'fn main()->i32 {var b:buffer=buf(1);set(b,1,1);ret 0;}\n',
            'set-negative':'fn main()->i32 {var b:buffer=buf(1);set(b,0,0-1);ret 0;}\n',
            'set-256':'fn main()->i32 {var b:buffer=buf(1);set(b,0,256);ret 0;}\n',
        }.items():
            source_case(d,'trap-'+name,source,(101,b''))
            counts['runtime traps']+=1
        # Typed packets can express post-release aliasing that the owner-aware
        # source front end normally rejects. Tombstones MUST exit 101.
        pkt=packet([rec(1,0,imm=2),rec(52,1,0),rec(11,2,1),rec(102,3,2),
                    rec(1,4,imm=0),rec(53,5,2,4),rec(6,5)],[1,9,9,1,1,1])
        file=d/'released.krir32';out=d/'released.elf';file.write_bytes(pkt)
        good_compile(KRU,'wide-native',file,out)
        assert call(out).returncode==101,'use after release did not trap'
        counts['runtime traps']+=1
        pkt=packet([rec(1,0,imm=2),rec(52,1,0),rec(102,2,1),rec(102,3,1),rec(6,3)],[1,9,1,1])
        file.write_bytes(pkt)
        out.unlink(missing_ok=True)
        good_compile(KRU,'wide-native',file,out)
        assert call(out).returncode==101,'double release did not trap'
        counts['runtime traps']+=1
        # Release a root after creating a view: its nested aliases must
        # observe the same revocation marker even though views stay mapped.
        pkt=packet([rec(1,0,imm=2),rec(52,1,0),rec(1,2,imm=0),rec(1,3,imm=1),
                    rec(66,4,1,2,3),rec(102,5,1),rec(53,6,4,2),rec(6,6)],
                    [1,9,1,1,9,1,1])
        file.write_bytes(pkt);out.unlink(missing_ok=True)
        good_compile(KRU,'wide-native',file,out)
        assert call(out).returncode==101,'view of released root did not trap'
        counts['runtime traps']+=1
        # Signed division by zero and the MIN/-1 overflow must trap rather
        # than raise SIGFPE (which would be 136 on Linux).
        for bits,div,mod,tags in [(32,17,18,[1,1,1]),(64,31,32,[2,2,2])]:
            for op in (div,mod):
                for a,b in ((0x80000000 if bits==32 else 0,0xffffffff),
                            (15,0)):
                    records=[rec(1,0,imm=a),rec(1,1,imm=b),rec(op,2,0,1),rec(6,2)] if bits==32 else [rec(25,0,imm=0x80000000),rec(1,1,imm=(0xffffffff if b else 0)),rec(op,2,0,1),rec(6,2)]
                    pkt=packet(records,tags,ret=tags[0]);file.write_bytes(pkt);out.unlink(missing_ok=True)
                    good_compile(KRU,'wide-native',file,out)
                    assert call(out).returncode==101,('divide trap',bits,op,a,b)
                    counts['runtime traps']+=1
        # Invalid trusted-pointer construction and malformed operand IDs.
        malformed=[
            ('forged-buffer',packet([rec(1,0,imm=123),rec(6,1)],[9,1])),
            ('get-undefined',packet([rec(1,1,imm=0),rec(53,2,0,1),rec(6,2)],[9,1,1])),
            ('bad-third-input',packet([rec(1,0,imm=1),rec(52,1,0),rec(1,2,imm=0),rec(54,3,1,2,999),rec(6,3)],[1,9,1,1])),
            ('bad-release-input',packet([rec(1,0,imm=3),rec(102,1,0),rec(6,1)],[1,1])),
            ('invalid-sqrt-type',packet([rec(1,0,imm=1),rec(61,1,0,0),rec(6,1)],[1,1])),
            ('invalid-putc-extra',packet([rec(1,0,imm=42),rec(38,1,0,0,1),rec(6,1)],[1,1])),
        ]
        for name,p in malformed:
            rejected(d,name,p)
            counts['malicious IR32 rejected']+=1
        # Valid literal fixture; mutate length, trailer signature and offsets.
        src=d/'literal.kru';src.write_text('fn main()->i32 {puts("secure");ret 0;}\n')
        pp=d/'literal.krir32';good_compile(KRU,'emit-ir32',src,pp)
        raw=pp.read_bytes();off=raw.index(b'KRMSTR87')
        tampered=[]
        b=bytearray(raw);b[off]^=1;tampered.append(('str-magic',b))
        b=bytearray(raw);struct.pack_into('<I',b,off+8,999999);tampered.append(('str-huge',b))
        b=bytearray(raw);struct.pack_into('<I',b,off+8,0);tampered.append(('str-empty',b))
        b=bytearray(raw);struct.pack_into('<I',b,16+16+8,0xffffffff);tampered.append(('str-bad-length',b))
        b=bytearray(raw);struct.pack_into('<I',b,16+16+12,1);tampered.append(('str-bad-reserved',b))
        b=bytearray(raw);struct.pack_into('<I',b,16+16+16,0xfffffff0);tampered.append(('str-bad-offset',b))
        for name,p in tampered:
            rejected(d,name,p)
            counts['malicious IR32 rejected']+=1
        # Deterministic mutations around the input trailer, including a few
        # cases still legal; for those, execution is not required here.
        rng=random.Random(251)
        for i in range(100):
            b=bytearray(raw)
            pos=rng.randrange(off,len(b))
            b[pos]^=(1<<rng.randrange(8))
            f=d/'mutated.krir32';out=d/'mutated.elf'
            f.write_bytes(b);out.unlink(missing_ok=True)
            cp=call(KRU,'wide-native',f,out)
            assert cp.returncode>=0,('compiler crashed',i,cp.returncode)
            if cp.returncode!=0:assert not out.exists(),('invalid executable published',i)
            counts['malicious IR32 rejected']+=int(cp.returncode!=0)
    print('R251 MIGRATION TESTS PASS',counts,'total deliberate checks',sum(counts.values()))

if __name__=='__main__':main()
