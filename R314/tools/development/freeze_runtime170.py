#!/usr/bin/env python3
"""Offline release originator for tiny first-party assembly object families.

Only this development script needs binutils; production `kru runtime object`
reconstructs and authenticates the exact object using its pinned R0/R2 routes.
"""
from hashlib import sha256
from pathlib import Path
import struct
import subprocess

ROOT=Path(__file__).resolve().parents[2]
FAMILIES=('modword170','core170')

def digest(data):return sha256(data).hexdigest()
def heximg(data):return ''.join(data[i:i+32].hex(' ')+'\n' for i in range(0,len(data),32)).encode()

def main():
    rows=(ROOT/'runtime/objects.tsv').read_text().splitlines()
    for name in FAMILIES:
        src=ROOT/f'runtime/{name}/{name}.S'
        obj=ROOT/f'runtime/{name}/{name}.o'
        subprocess.run(['as','--64','-o',str(obj),str(src)],check=True)
        if subprocess.check_output(['nm','-u',str(obj)]).strip():
            raise RuntimeError(f'{name}: undefined symbols')
        binary=obj.read_bytes()
        assert binary.startswith(b'\x7fELF\x02\x01') and len(binary)<=49152
        assert struct.unpack_from('<HH',binary,16)==(1,62)
        header=b'KRUIMG1\0'+struct.pack('<6I',len(binary)+64,len(binary),1,0,0,0)
        header+=struct.pack('<IIIIQQ',0,0,len(binary),4096,0,64)
        assert len(header)==64
        img_rel=f'runtime/{name}/libkru_{name}.o.hex'
        bun_rel=f'runtime/{name}/libkru_{name}.bundle.hex'
        img=heximg(binary);bundle=heximg(header+binary)
        (ROOT/img_rel).write_bytes(img);(ROOT/bun_rel).write_bytes(bundle)
        row=' '.join([name,img_rel,bun_rel,digest(img),digest(bundle),digest(binary)])
        existing=[i for i,old in enumerate(rows) if old.startswith(name+' ')]
        if len(existing)>1:raise RuntimeError('duplicate '+name)
        if existing:rows[existing[0]]=row
        else:rows.append(row)
        print(name, 'native object bytes',len(binary),'SHA256',digest(binary))
    (ROOT/'runtime/objects.tsv').write_text('\n'.join(rows)+'\n')
if __name__=='__main__':main()
