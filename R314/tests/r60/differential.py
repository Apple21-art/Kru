#!/usr/bin/env python3
"""Full-width SysV tests enter generated functions with independently supplied arguments.

Developer-only Python/ctypes oracle. No host C is used to build Kru programs.
The complete raw position-independent image is mapped together so its internal
relative calls and branches retain exactly their emitted displacements.
"""
from pathlib import Path
import ctypes as C
import mmap
import random
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
MASK32=(1<<32)-1
MASK64=(1<<64)-1
R=random.Random(600060)
def signed(x,bits):
    x &= (1<<bits)-1
    return x-(1<<bits) if x>>(bits-1) else x

def div(a,b):
    return (abs(a)//abs(b))*(-1 if (a<0)!=(b<0) else 1)

def run_source(source,expected,seeds,bits,folder):
    path=folder/'case.kru';machine=folder/'case.kmach'
    path.write_text(source)
    build=subprocess.run([str(ROOT/'kru'),'typed-machine',str(path),str(machine)],capture_output=True,timeout=20)
    assert build.returncode==0,(source,build.stderr)
    emitted=subprocess.run([str(ROOT/'build/bootstrap/kru-machine37.elf')],input=machine.read_bytes(),capture_output=True,timeout=10)
    assert emitted.returncode==0,(source,emitted.stderr)
    image=emitted.stdout
    assert image[:4]==b'\x7fELF' and image[0x200:0x205]==bytes.fromhex('48 8b 3c 24 e8')
    entry=0x209+struct.unpack_from('<i',image,0x205)[0]
    mapping=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    mapping.write(image)
    address=C.addressof(C.c_char.from_buffer(mapping))+entry
    result_type=C.c_uint32 if bits==32 else C.c_uint64
    function=C.CFUNCTYPE(result_type,C.c_uint64)(address)
    for seed in seeds:
        actual=function(seed&MASK64)
        want=expected(seed)&((1<<bits)-1)
        assert actual==want,(source,hex(seed&MASK64),hex(actual),hex(want))
    del function
    mapping.close()

cases=0;executions=0
with tempfile.TemporaryDirectory(prefix='kru-r60-full-width-') as name:
    folder=Path(name)
    for variant in range(12):
        steps=variant+3
        seeds=[0,1,2,3,MASK32,1<<31,MASK64,1<<63]+[R.getrandbits(64) for _ in range(24)]
        src=f'''pub fn main(x:u32)->u32{{var a:=x;var b:=12345u32;var i:=0;
while i<{steps}{{if (a&1u32)==1u32{{a+=3u32}}else{{a=a*5u32+1u32}}b=(b^a)+cast<u32>(i);i+=1}}ret a^b}}'''
        def u32(seed):
            a=seed&MASK32;b=12345
            for i in range(steps):
                a=((a+3) if a&1 else (a*5+1))&MASK32
                b=((b^a)+i)&MASK32
            return a^b
        run_source(src,u32,seeds,32,folder);cases+=1;executions+=len(seeds)
        src=f'''pub fn main(x:i32)->i32{{var a:=x;var i:=0;while i<{steps}{{a=a/3+a%7;a=a^(a>>5);a+=123456789;i+=1}}ret a}}'''
        def i32(seed):
            a=signed(seed,32)
            for _ in range(steps):
                a=div(a,3)+(a-div(a,7)*7)
                a=signed(a^(a>>5),32)
                a=signed(a+123456789,32)
            return a
        run_source(src,i32,seeds,32,folder);cases+=1;executions+=len(seeds)
        src=f'''pub fn main(x:u64)->u64{{var a:=x;var i:=0;while i<{steps}{{a=(a^(a>>11u64))*6364136223846793005u64+1442695040888963407u64;i+=1}}ret a}}'''
        def u64(seed):
            a=seed&MASK64
            for _ in range(steps):a=((a^(a>>11))*6364136223846793005+1442695040888963407)&MASK64
            return a
        run_source(src,u64,seeds,64,folder);cases+=1;executions+=len(seeds)
        src=f'''pub fn main(x:i64)->i64{{var a:=x;var i:=0;while i<{steps}{{a=(a/3i64)^(a>>7i64);a+=123456789012345i64;i+=1}}ret a}}'''
        def i64(seed):
            a=signed(seed,64)
            for _ in range(steps):a=signed((div(a,3)^(a>>7))+123456789012345,64)
            return a
        run_source(src,i64,seeds,64,folder);cases+=1;executions+=len(seeds)
    # Many simultaneous nonconstant values force spills under both register banks.
    width=18
    definitions=';'.join(f'var v{i}:=x+{i+1}u64' for i in range(width))
    updates=';'.join(f'v{i}=v{i}*{2*i+3}u64+v{(i+1)%width}' for i in range(width))
    src=f'pub fn main(x:u64)->u64{{{definitions};var j:=0;while j<4{{{updates};j+=1}}ret '+'+'.join(f'v{i}' for i in range(width))+'}'
    def pressure(seed):
        values=[(seed+i+1)&MASK64 for i in range(width)]
        for _ in range(4):
            for i in range(width):values[i]=(values[i]*(2*i+3)+values[(i+1)%width])&MASK64
        return sum(values)&MASK64
    seeds=[R.getrandbits(64) for _ in range(128)]
    run_source(src,pressure,seeds,64,folder);cases+=1;executions+=len(seeds)
    src='''fn leaf(x:u64)->u64 {ret ((x^(x>>7u64))*6364136223846793005u64)+17u64}
fn mix(x:u64)->u64 {let y:=leaf(x);ret leaf(y)+x}
pub fn main(x:u64)->u64 {let a:=mix(x);let b:=mix(x+1u64);ret (a^b)+x}'''
    def leaf(x):return ((x^(x>>7))*6364136223846793005+17)&MASK64
    def mix(x):return (leaf(leaf(x))+x)&MASK64
    def call(seed):
        x=seed&MASK64
        return ((mix(x)^mix((x+1)&MASK64))+x)&MASK64
    run_source(src,call,seeds,64,folder);cases+=1;executions+=len(seeds)
print(f'R60 differential PASS: {cases} native source programs, {executions} full-width independent SysV entries; all four integer types, shifts/division, CFG, spills and values crossing calls')
