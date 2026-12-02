#!/usr/bin/env python3
"""R242 native staging arenas + 32-bit typed Machine IR format regression.

Python is only the test orchestrator; Kru's compiler is assembly/native Linux.
"""
import os
import re
import struct
import subprocess
import tempfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
BIN=ROOT/'kru-wide180'
REF=Path(os.environ.get('KRU_R241_REF', str(ROOT/'tests/r242/r241-reference')))

def run(*args, timeout=90):
    return subprocess.run([str(x) for x in args],cwd=ROOT,capture_output=True,timeout=timeout)

def good(r, what):
    assert r.returncode==0,(what,r.returncode,r.stderr.decode(errors='replace')[-1500:])

def check_packet(raw):
    assert raw[:8]==b'KRMIR242'
    F,N=struct.unpack_from('<II',raw,8)
    off=16
    first=0
    for i in range(F):
        a,n,argc,reserved=struct.unpack_from('<IIII',raw,off);off+=16
        assert a==first and n>0 and argc<=16 and reserved==0,(i,a,n,argc,reserved)
        first+=n
    assert first==N
    for _ in range(N):
        op,depth,pad,dst,a,b,imm=struct.unpack_from('<BBHIIII',raw,off);off+=20
        assert pad==0
        assert depth<=64
    assert raw[off:off+8]==b'KRMTYP42'
    f2,n2=struct.unpack_from('<II',raw,off+8);off+=16
    assert (f2,n2)==(F,N)
    for i in range(F):
        ret=raw[off]
        tags=raw[off+1:off+17]
        nreg=struct.unpack_from('<I',raw,off+17)[0]
        assert 1<=ret<=10 and nreg>=1
        assert raw[off+21+nreg]==0
        off+=22+nreg
    if off<len(raw):
        assert raw[off:off+8]==b'KRMSTR87'
        length=struct.unpack_from('<I',raw,off+8)[0]
        assert length>0 and off+12+length==len(raw)
        off+=12+length
    assert off==len(raw),(off,len(raw))
    return F,N

def many_functions(count):
    body=[f'fn f{i}(x:i32)->i32 {{ret x+1;}}' for i in range(count)]
    body += ['fn main()->i32 {var x:i32=3;']
    body += [f'x=f{i}(x);' for i in range(count)]
    body += ['ret x%200;}']
    return '\n'.join(body),(count+3)%200

def expected_run(exe,ret,stdout=None):
    r=run(exe)
    assert r.returncode==ret,(exe,r.returncode,ret,r.stderr)
    if stdout is not None: assert r.stdout==stdout


def main():
    with tempfile.TemporaryDirectory(prefix='kru-r242-check-') as td:
        t=Path(td)
        cases=[('small','fn main()->i32 {ret 17;}\n',17,None),
               ('branch','fn main()->i32 {var x:i32=7;if x<2 {x=2;} else {x=31;} ret x;}\n',31,None),
               ('string','fn main()->i32 {puts("hello ir32");ret 21;}\n',21,b'hello ir32'),
               ('heavy','fn main()->i32 {var x:i32=0;\n'+'x=x+1;\n'*5300+'ret x;}\n',5300%256,None)]
        src,code=many_functions(500)
        cases.append(('helpers-501',src,code,None))
        for name,source,code,stdout in cases:
            src=t/(name+'.kru');src.write_text(source)
            orig=t/(name+'-old.elf');new=t/(name+'-new.elf')
            packet=t/(name+'.krir32');replay=t/(name+'-replay.elf');roundtrip=t/(name+'-again.krir32')
            legacy=t/(name+'.krmach');legacy_replay=t/(name+'-legacy-replay.elf')
            good(run(REF,src,orig),f'{name} R241 compile')
            good(run(BIN,src,new,'--resource-report'),f'{name} R242 compile')
            assert new.read_bytes()==orig.read_bytes(),f'{name}: ELF differs from R241'
            expected_run(new,code,stdout)
            good(run(BIN,src,legacy,'--emit-ir'),f'{name}: export legacy IR')
            good(run(REF,legacy,legacy_replay),f'{name}: replay legacy IR')
            good(run(BIN,src,packet,'--emit-ir32'),f'{name}: export IR32')
            assert check_packet(packet.read_bytes())[0]>=1
            good(run(BIN,packet,replay),f'{name}: IR32 compile')
            assert replay.read_bytes()==legacy_replay.read_bytes(),f'{name}: IR32 replay differs from legacy-IR replay'

            good(run(BIN,packet,roundtrip,'--emit-ir32'),f'{name}: canonical roundtrip')
            assert packet.read_bytes()==roundtrip.read_bytes(),f'{name}: IR32 not canonical'
            expected_run(replay,code,stdout)
            if name=='heavy':
                r=run(BIN,src,t/'heavy-report.elf','--resource-report')
                assert b'committed-record-bytes=196608' in r.stderr,(name,r.stderr[-2000:])
            if name=='small':
                r=run(BIN,src,t/'small-report.elf','--resource-report')
                assert b'committed-record-bytes=65536' in r.stderr,r.stderr
            print('PASS',name,'IR32 export/import/executable byte parity and canonical roundtrip')

        # R243 raises the checked legacy lowering ceiling to 32,767 records;
        # verify that it reports the exact count/function and leaves no ELF.
        over=t/'over-cap.kru'
        over.write_text('fn main()->i32 {var x:i32=0;\n'+'x=x+1;\n'*10922+'ret x;}\n')
        denied=t/'over-cap.elf'
        r=run(BIN,over,denied)
        assert r.returncode!=0 and b'limit=32767' in r.stderr and b'function main' in r.stderr
        assert not denied.exists()
        # Pin-verifying public CLI must support new exporter and packet replay.
        public_ir=t/'public.krir32';public_exe=t/'public.elf'
        good(run(ROOT/'kru','emit-ir32',t/'small.kru',public_ir),'public emit-ir32')
        good(run(ROOT/'kru','wide-build',public_ir,public_exe),'public wide-build IR32')
        assert public_ir.read_bytes()==(t/'small.krir32').read_bytes()
        expected_run(public_exe,17)
        print('PASS public CLI pinned roundtrip and named, nonpublishing record-capacity failure')

        good_packet=(t/'small.krir32').read_bytes()
        bad=[]
        for name,mutate in (
            ('F=0',lambda b:struct.pack_into('<I',b,8,0)),
            ('N=0',lambda b:struct.pack_into('<I',b,12,0)),
            ('F huge',lambda b:struct.pack_into('<I',b,8,0xffffffff)),
            ('N huge',lambda b:struct.pack_into('<I',b,12,0xffffffff)),
            ('count over 16383',lambda b:struct.pack_into('<I',b,20,16384)),
            ('first wrong',lambda b:struct.pack_into('<I',b,16,123)),
            ('argc overflow',lambda b:struct.pack_into('<I',b,24,18)),
            ('directory reserved',lambda b:struct.pack_into('<I',b,28,1)),
            ('record reserved',lambda b:struct.pack_into('<H',b,34,1)),
            ('dst over 16 bits',lambda b:struct.pack_into('<I',b,36,70000)),
            ('a over 16 bits',lambda b:struct.pack_into('<I',b,40,70000)),
            ('b over 16 bits',lambda b:struct.pack_into('<I',b,44,70000)),
            ('wrong type magic',lambda b:b.__setitem__(72,0)),
            ('zero register count',lambda b:struct.pack_into('<I',b,105,0)),
            ('oversized register count',lambda b:struct.pack_into('<I',b,105,2**31)),
            ('nonzero terminal',lambda b:b.__setitem__(-1,99)),
        ):
            data=bytearray(good_packet)
            mutate(data);bad.append((name,bytes(data)))
        for cut in (0,1,8,15,16,31,32,51,71,72,87,100,len(good_packet)-1):
            bad.append((f'truncated-{cut}',good_packet[:cut]))
        import random
        rng=random.Random(242)
        for i in range(200):
            data=bytearray(good_packet)
            for j in range(rng.randrange(1,5)):
                pos=rng.randrange(len(data));data[pos]=rng.randrange(256)
            bad.append((f'fuzz-{i}',bytes(data)))
        bad_failures=0;accepted=0
        for i,(name,payload) in enumerate(bad):
            path=t/'malformed.ir32';path.write_bytes(payload)
            dest=t/'malformed.elf'
            if dest.exists():dest.unlink()
            r=run(BIN,path,dest,timeout=15)
            assert r.returncode>=0,(name,'compiler crashed',r.returncode)
            if r.returncode==0:
                # Random bytes may mutate unused data but remain valid.
                # The structural errors in the first 16 cases must reject.
                if i<16: raise AssertionError((name,'accepted known-bad packet'))
                assert dest.exists()
                accepted+=1
            else:
                assert not dest.exists(),(name,'published partial executable')
                bad_failures+=1
        print('PASS malformed packets:',bad_failures,'cleanly rejected;',accepted,'valid mutations accepted')
        print('PASS source record arenas: 64 KiB / 192 KiB committed staging, R241 byte parity')

if __name__=='__main__':main()
