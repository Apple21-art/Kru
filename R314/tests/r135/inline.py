#!/usr/bin/env python3
"""An unsigned rotate-only wrapper must inline with exact type witnesses."""
from pathlib import Path
import struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
with tempfile.TemporaryDirectory(prefix='kru-r135-inline-') as td:
 for op,ty in [('rotl32','u32'),('rotr32','u32'),('rotl64','u64'),('rotr64','u64')]:
  src=Path(td)/'test.kru';ssa=Path(td)/'test.ssa'
  src.write_text(f'fn wrap(x:{ty},n:{ty})->{ty}{{ret {op}(x,n)}}pub fn main()->i32{{let x:=wrap(1{ty},2{ty});ret 0}}')
  p=subprocess.run([ROOT/'kru','typed-ssa',src,ssa],capture_output=True);assert p.returncode==0,p.stderr
  b=ssa.read_bytes();assert b[:8]==b'KRSSA059';h=b[32:];nf,ni=struct.unpack_from('<II',h,8);base=16+nf*8;start,n=struct.unpack_from('<HH',h,16)
  ops=[h[base+j*8] for j in range(start,start+n)]
  assert 5 not in ops,(op,'CALL survives rotate wrapper',ops)
print('R135 inline PASS: 4 rotate wrappers, no remaining main CALL')
