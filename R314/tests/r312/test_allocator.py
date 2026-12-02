"""Compare complete images and computed values across sparse and dense interference graphs."""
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

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'tests/r136'))
import model
import independent_compare
OLD, = (ROOT/'.kru-releases').glob('r311-*/kru-machine')
CURRENT = ROOT/'.kru-current/kru-machine'
MODELS = ('qemu64','Conroe','Nehalem','Haswell-noTSX','Opteron_G3,-misalignsse')


def invoke(cmd, data=None):
    return subprocess.run(cmd,input=data,capture_output=True,timeout=25)


def remap(records, size, seed):
    # Preserve ABI argument v0. Jump targets are instruction indices.
    rng=random.Random(seed)
    ids=[63,64,127,128,191,192,254]
    rest=[i for i in range(1,255) if i not in ids]
    rng.shuffle(rest)
    ids += rest
    m=[0,*ids[:size-1]]
    def field(v):
        return m[v] if v else 0
    return [(op,field(d),field(a),field(b),imm) for op,d,a,b,imm in records]


def pressure(count):
    rec=[]
    for i in range(1,count+1):
        rec.append((2,i,0,i-1,0))
    rec.append((1,251,0,0,0))
    for i in range(count,0,-1):
        rec.append((27,251,251,i,0))
    rec.append((6,251,0,0,0))
    return rec


def fullword_packet(records, x, expected):
    # Wrap a typed model program in an independently checked complete-word main.
    # The original KRMACH31 format accepts the common scalar operation subset.
    def word(dst,tmp,n):
        return [(25,dst,0,0,((n+(1<<31))>>32)&0xffffffff),(1,tmp,0,0,n&0xffffffff),(2,dst,dst,tmp,0)]
    main = word(0,1,x)+[(5,2,1,0,1)]+word(0,1,expected)+[(9,2,2,0,0),(6,2,0,0,0)]
    base=len(main)
    body=[(op,d,a,b,k+base if op in (7,8) else k) for op,d,a,b,k in records]
    desc=struct.pack('<HHB3xHHB3x',0,base,0,base,len(body),1)
    return b'KRMACH31'+struct.pack('<II',2,base+len(body))+desc+b''.join(struct.pack('<4BI',*r) for r in main+body)


def image(packet, flags=()):
    ref=invoke([OLD,*flags],packet)
    new=invoke([CURRENT,*flags],packet)
    assert ref.returncode==new.returncode==0 and not ref.stderr and not new.stderr
    assert ref.stdout==new.stdout and new.stdout.startswith(b'\x7fELF')
    return new.stdout


def check(w, guest):
    counts=Counter()
    out=w/'image'
    rng=random.Random(312)
    seeds=[0,1,2**63-1,2**63,2**64-1]+[rng.getrandbits(64) for _ in range(9)]
    for index in range(48):
        records,n=model.make(index)
        for sparse in (False,True):
            body=remap(records,n,index) if sparse else records
            packet=model.encode(body,255 if sparse else n)
            data=image(packet)
            assert image(packet,['--compact'])[176:]==data[512:]
            counts['mode_image_comparisons']+=2
            out.write_bytes(data)
            result=invoke([sys.executable,ROOT/'tests/r136/model.py','--execute',out,'--seeds',json.dumps(seeds)])
            assert result.returncode==0 and not result.stderr
            assert json.loads(result.stdout)==[model.reference(body,x) for x in seeds]
            counts['loop_full_width_results']+=len(seeds)
    for n in (1,4,5,6,15,16,17,31,32,63,64,65,95,127,128,129,191,192,193,240):
        body=pressure(n)
        for j in range(3):
            x=seeds[(j+n)%len(seeds)]
            expected=model.reference(body,x)
            packet=fullword_packet(body,x,expected if j!=2 else expected^(1<<47))
            data=image(packet,['--compact'])
            out.write_bytes(data)
            out.chmod(0o755)
            r=invoke([out])
            assert (r.returncode,r.stdout,r.stderr)==(1 if j!=2 else 0,b'',b''),(n,j,r)
            counts['pressure_cases']+=1
            if guest and j==0 and n in (5,6,64,128,192,240):
                for cpu in MODELS:
                    r=invoke([guest,'-cpu',cpu,CURRENT,'--compact'],packet)
                    assert (r.returncode,r.stdout,r.stderr)==(0,data,b'')
                    r=invoke([guest,'-cpu',cpu,out])
                    assert (r.returncode,r.stdout,r.stderr)==(1,b'',b'')
                    counts['guest_rebuild_and_execute']+=1
    # Compare typed CALL-capable and leaf frames, branch joins and different widths.
    for kind in independent_compare.KINDS:
        for bank in ('caller','callee'):
            for mode in ('return','fused','live'):
                for mutable in (False,True):
                    packet=independent_compare.wire(kind,5,bank,mode,-129,mutable)
                    image(packet)
                    counts['typed_cfg_image_comparisons']+=1
    for packet in (b'',b'KRMACH31',model.encode([(11,3,252,0,0),(6,3,0,0,0)],255),
                   model.encode([(7,0,0,0,300)],1)):
        r=invoke([CURRENT],packet)
        old=invoke([OLD],packet)
        assert r.returncode==old.returncode>0 and r.stdout==old.stdout==b'' and r.stderr==old.stderr
        counts['invalid_machine_rejections']+=1
    return counts


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--qemu',action='store_true')
    args=parser.parse_args()
    guest=(os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')) if args.qemu else None
    if args.qemu and not guest: parser.error('qemu-x86_64 required')
    with tempfile.TemporaryDirectory(prefix='kru312-allocator-') as temp:
        print(json.dumps(check(Path(temp),guest),indent=2))
