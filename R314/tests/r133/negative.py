#!/usr/bin/env python3
"""R133 bad-source and forged-IR rejection: fail closed, no published bytes."""
from pathlib import Path
import subprocess,tempfile,struct
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
SRC=ROOT/'compiler/prebuilt/kru-source37.elf'
SSA=ROOT/'compiler/prebuilt/kru-ssa37.elf'
MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'
BAD=[
 'pub fn main()->i32{let x:=f64_add_bits(1i32,2u64);ret 0}',
 'pub fn main()->i32{let x:=f64_add_bits(1i64,2u64);ret 0}',
 'pub fn main()->i32{let x:=f64_mul_bits(1u64,2u32);ret 0}',
 'pub fn main()->i32{let x:=f64_div_bits(1u64);ret 0}',
 'pub fn main()->i32{let x:=f64_sub_bits(1u64,2u64,3u64);ret 0}',
 'pub fn main()->i32{let x:=f64_add_bits(1.0,2.0);ret 0}',
 'pub fn main()->i32{let x:i32:=f64_add_bits(1u64,2u64);ret 0}',
 'fn f64_add_bits(x:u64,y:u64)->u64{ret x+y} pub fn main()->i32{ret 0}',
 'pub fn main()->i32{var f64_mul_bits:=1u64;ret 0}',
 'pub fn main()->i32{let x:=f64_add_bits(1u64,2u64);ret x}',
]
VALID='pub fn main()->i32{let a:=4607182418800017408u64;let b:=4611686018427387904u64;let x:=f64_add_bits(a,b);assert_equal(x,4613937818241073152u64);ret 0}'
def proc(exe,data):
 return subprocess.run([str(exe)]+(['--typed'] if exe==SRC else []),input=data,capture_output=True,timeout=7)
def main():
 with tempfile.TemporaryDirectory(prefix='kru-r133-neg-') as tmp:
  d=Path(tmp)
  for i,source in enumerate(BAD):
   p=proc(SRC,source.encode())
   assert p.returncode!=0 and not p.stdout,('source accepted',i,p.returncode)
   file=d/f'bad{i}.kru';file.write_text(source)
   out=d/f'bad{i}.elf';out.write_bytes(b'previous-good-output')
   for cmd in ('fast-build','build'):
    p=subprocess.run([str(KRU),cmd,str(file),str(out)],capture_output=True,timeout=10)
    assert p.returncode!=0 and out.read_bytes()==b'previous-good-output',('published on failure',i,cmd)
  h=proc(SRC,VALID.encode());assert h.returncode==0 and h.stdout
  ir=bytearray(h.stdout)
  fn,n=struct.unpack_from('<II',ir,8);base=16+fn*8
  target=[j for j in range(n) if ir[base+j*8]==44]
  assert len(target)==1
  j=target[0]
  # Wrong source tag in HIR (same unchanged ABI magic).
  a=bytearray(ir);ty=a.index(b'KRHTYP59');src=a[base+j*8+2];a[ty+16+src]=1
  p=proc(SSA,bytes(a));assert p.returncode!=0 and not p.stdout,'SSA accepted forged source type'
  s=proc(SSA,bytes(ir));assert s.returncode==0
  m=proc(SSA,s.stdout);assert m.returncode==0 and m.stdout[:8]==b'KRMACH62'
  machine=bytearray(m.stdout);fn,n=struct.unpack_from('<II',machine,8);base=16+fn*8
  target=[j for j in range(n) if machine[base+j*8]==44];assert len(target)==1
  ty=machine.index(b'KRMTYP62');r=machine[base+target[0]*8+1]
  for wrong in (0,1,2,4):
   a=bytearray(machine);a[ty+16+17+r]=wrong
   p=proc(MACHINE,bytes(a));assert p.returncode!=0 and not p.stdout,('machine accepted forged tag',wrong)
  # Refuse to re-interpret a floating opcode as KRMACH60 with its older witness.
  a=bytearray(machine);a[:8]=b'KRMACH60'
  p=proc(MACHINE,bytes(a));assert p.returncode!=0 and not p.stdout
 print(f'R133 negative: {len(BAD)} invalid source x 2 CLI modes, 1 forged HIR, 5 forged Machine streams rejected')
if __name__=='__main__':main()
