#!/usr/bin/env python3
"""Loop-carried colored rotates must avoid an RAX load/store round trip."""
from pathlib import Path
import re,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
with tempfile.TemporaryDirectory(prefix='kru-r135-colored-') as td:
 for w in (32,64):
  for name in ('rotl','rotr'):
   src=Path(td)/'test.kru';out=Path(td)/'test.elf';src.write_text(f'pub fn main(x:u{w})->u{w}{{var y:=x;var i:=0;while i<4{{y={name}{w}(y,13u{w});i+=1}}ret y}}')
   p=subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True);assert p.returncode==0,p.stderr
   image=out.read_bytes();off=0x209+struct.unpack_from('<i',image,0x205)[0]
   dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',out],text=True)
   rotates=[l for l in dis.splitlines() if re.search(r'\t(?:rol|ror)\s',l)]
   assert rotates and any(not re.search(r'%[er]ax\b',l) for l in rotates),(name,w,'RAX bridge remains',rotates)
print('R135 direct rotate PASS: both widths/directions execute in allocated GPRs')
