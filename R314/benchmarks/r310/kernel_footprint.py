"""Recover the kernel's encoded length from the same ELF images as the timing run."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import struct
import subprocess
import tempfile

def cmd(args):
    return subprocess.check_output(args,stderr=subprocess.PIPE)

def details(kit, wd, ref):
    case=ref['cases']['92x8192'];data={}
    source=wd/'bench.kru';source.write_text(case['kru'])
    cs=wd/'bench.c';cs.write_text(case['c'])
    start=wd/'crt.S';start.write_text(ref['startup'])
    crt=wd/'crt.o';cmd(['as','--64','-o',crt,start])
    old,=sorted((kit/'.kru-releases').glob('r309-*/kru'))
    for name,stats in case['routes'].items():
        target=wd/name
        if name in ('r309','r310'):
            cmd([old if name=='r309' else kit/'kru','build',source,target])
        else:
            cc=os.getenv('KRU_BENCH_CLANG','clang') if name.startswith('clang') else os.getenv('KRU_BENCH_GCC','gcc')
            extra=[] if not name.endswith('compact') else ['-ffunction-sections','-fdata-sections','-Wl,--gc-sections,-z,nosectionheader',f'-Wl,-T,{kit}/benchmarks/r303/compact.ld']
            cmd([cc,*ref['c_flags'],*extra,cs,crt,'-o',target])
        image=target.read_bytes()
        assert hashlib.sha256(image).hexdigest()==stats['sha256']
        if name in ('r309','r310'):
            # In these exact images, the last direct callee is the final leaf.
            assembly=cmd(['objdump','-D','-b','binary','-m','i386:x86-64','-Mintel','--start-address=512',target]).decode()
            calls=re.findall(r'\bcall\s+0x([0-9a-f]+)',assembly)
            assert len(calls)==2 and image[-1]==0xc3
            offset=int(calls[-1],16);leaf=image[offset:]
        else:
            obj=wd/'kernel.o';text=wd/'code'
            cmd([cc,*ref['c_flags'][:6],'-c',cs,'-o',obj])
            m=re.search(r'^([0-9a-f]+) ([0-9a-f]+) t work$',cmd(['nm','-S',obj]).decode(),re.M)
            assert m;addr,n=(int(v,16) for v in m.groups())
            cmd(['objcopy','-O','binary','--only-section=.text',obj,text])
            leaf=text.read_bytes()[addr:addr+n];offset=image.index(leaf);assert image.count(leaf)==1
        h=struct.unpack_from('<HHIQQQIHHHHHH',image,16)
        pages=set()
        for i in range(h[9]):
            ty,flags,off,addr,pa,fs,ms,align=struct.unpack_from('<IIQQQQQQ',image,h[4]+h[8]*i)
            if ty==1 and ms:pages.update(range(addr//4096,(addr+ms-1)//4096+1))
        data[name]={'elf_bytes':len(image),'kernel_offset':offset,'kernel_bytes':len(leaf),
                    'bytes_outside_kernel':len(image)-len(leaf),'kernel_sha256':hashlib.sha256(leaf).hexdigest(),
                    'load_pages_4096':len(pages)}
    return data

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('kit',type=Path);p.add_argument('report',type=Path);p.add_argument('output',type=Path);a=p.parse_args()
    with tempfile.TemporaryDirectory(prefix='kru310-footprint-') as d:
        a.output.write_text(json.dumps(details(a.kit.resolve(),Path(d),json.loads(a.report.read_text())),indent=2)+'\n')
