#!/usr/bin/env python3
"""Offline human-readable inspector for the native KMCF282 binary packet."""
from pathlib import Path
import argparse,struct
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('file',type=Path)
p.add_argument('--code',type=Path,help='write raw relocatable x86-64 edge-block code to file')
a=p.parse_args()
b=a.file.read_bytes()
if len(b)<48 or b[:8]!=b'KMCF282!':p.error('not a KMCF282! packet')
v,fn,pred,succ,split,kind,n,m,frame,c=struct.unpack_from('<10I',b,8)
if v!=1 or n<2 or n>8194 or m>8192 or c>114698 or len(b)!=48+8*n+12*m+c:
 p.error('malformed packet sizes/version')
layout=[struct.unpack_from('<II',b,48+8*i) for i in range(n)]
moves=[struct.unpack_from('<III',b,48+8*n+12*i) for i in range(m)]
print(f'KMCF282! v{v}: function={fn} predecessor={pred} successor={succ} split={split} kind={kind}')
print(f'spill slots={n} frame_bytes={frame}, sequential moves={m}, x86 code_bytes={c}')
print('layout: (stack slot, SSA identity, bank)')
for i,(identity,bank) in enumerate(layout,1):print(f'  {i:5d} {identity:10d} {bank}')
print('ordered moves: (destination stack slot, source stack slot, bank)')
for d,s,bank in moves:print(f'  {d:5d} <- {s:5d}  bank={bank}')
if a.code:
 a.code.write_bytes(b[-c:]);print('wrote code:',a.code)
