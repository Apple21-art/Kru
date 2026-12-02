#!/usr/bin/env python3
"""R64 independent full-width ABI oracle, including general sibling-tail calls.

Runs only as developer tooling, never as a normal Kru compiler dependency.
Tests the emitted first-party Machine IR result, not a C translation.
"""
from pathlib import Path
import ctypes as C
import mmap
import random
import struct
import subprocess
import tempfile
import sys

ROOT=Path(__file__).resolve().parents[2]
R=random.Random(0x64FACE)
MASK64=(1<<64)-1

def emitted_image(path, source):
    inp=path/'tail.kru';out=path/'tail.kmach'
    inp.write_text(source)
    p=subprocess.run([ROOT/'kru','typed-machine',inp,out],capture_output=True,timeout=20)
    assert p.returncode==0,(source,p.stderr.decode(errors='replace'))
    p=subprocess.run([ROOT/'build/bootstrap/kru-machine37.elf'],input=out.read_bytes(),capture_output=True,timeout=10)
    assert p.returncode==0,(source,p.stderr.decode(errors='replace'))
    binary=p.stdout
    assert binary[:4]==b'\x7fELF'
    entry=0x209+struct.unpack_from('<i',binary,0x205)[0]
    return binary,entry

checks=0;variants=0
with tempfile.TemporaryDirectory(prefix='kru-r64-oracle-') as root:
  work=Path(root)
  for kind in ('i32','u32','i64','u64'):
    bits=32 if '32' in kind else 64
    mask=(1<<bits)-1
    for n in (1,2,3,4,5,6,7,8):
      params=','.join(f'a{i}:{kind}' for i in range(n))
      literal=lambda v:f'{v}{kind}'
      weights=[3+2*i for i in range(n)]
      expr='+'.join(f'a{i}*{literal(weights[i])}' for i in range(n))
      args=','.join('x' if i==0 else f'x+{literal(i)}' for i in range(n))
      forwarded=','.join('z' if i==0 else f'a{i}' for i in range(n))
      source=(f'fn sink({params})->{kind}{{ret {expr}}}\n'
          +f'fn wrap({params})->{kind}{{var z:=a0+{literal(7)};'
          +f'if z=={literal(0)}{{ret {literal(19)}}}'
          +f'ret sink({forwarded})}}\n'
          +f'pub fn main(x:{kind})->{kind}{{ret wrap({args})}}\n')
      binary,entry=emitted_image(work,source)
      region=mmap.mmap(-1,len(binary),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
      region.write(binary)
      address=C.addressof(C.c_char.from_buffer(region))+entry
      func=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(address)
      for v in [0,1,mask,mask-1,mask-7,mask-8,mask//2,1<<(bits-1)]+[R.getrandbits(bits) for _ in range(120)]:
        v&=mask
        z=(v+7)&mask
        inputs=[z]+[(v+i)&mask for i in range(1,n)]
        want=19 if z==0 else sum(x*w for x,w in zip(inputs,weights))&mask
        got=func(v)&mask
        assert got==want,(kind,n,hex(v),hex(got),hex(want))
        checks+=1
      variants+=1
      del func
      region.close()
      print(f'R64 tail oracle {kind} {n} args PASS',flush=True)

  # Function with many simultaneous locals, a loop, a cold early return,
  # and a final sibling call: exercises callee-saved restores and stack slots.
  for kind in ('u32','u64'):
    bits=32 if kind=='u32' else 64
    mask=(1<<bits)-1
    fields=';'.join(f'var v{i}:=x+{i+1}{kind}' for i in range(18))
    sums='+'.join(f'v{i}' for i in range(18))
    src=(f'fn final(a:{kind})->{kind}{{ret a*3{kind}+5{kind}}}\n'
         +f'pub fn main(x:{kind})->{kind}{{{fields};'
         +f'var i:=0;while i<2{{v0+=v17;v1+=v16;i+=1}}'
         +f'let sum:={sums};if sum==0{kind}{{ret 9{kind}}}'
         +f'ret final(sum)}}')
    binary,entry=emitted_image(work,src)
    region=mmap.mmap(-1,len(binary),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    region.write(binary)
    address=C.addressof(C.c_char.from_buffer(region))+entry
    func=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(address)
    for v in [0,1,mask,mask-1]+[R.getrandbits(bits) for _ in range(128)]:
      a=[(v+i+1)&mask for i in range(18)]
      for _ in range(2):
        a[0]=(a[0]+a[17])&mask
        a[1]=(a[1]+a[16])&mask
      s=sum(a)&mask
      want=9 if s==0 else (s*3+5)&mask
      got=func(v)&mask
      assert got==want,(kind,hex(v),hex(got),hex(want))
      checks+=1
    variants+=1
    del func;region.close()
print(f'R64 independent differential PASS: {variants} programs, {checks} full-width ABI calls; 1-8 outgoing arguments, four widths/signs, branches/loops/spills')
