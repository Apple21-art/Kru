#!/usr/bin/env python3
"""A dying noncommutative left operand should remain in its allocated register."""
from pathlib import Path
import ctypes as C,json,mmap,re,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
with tempfile.TemporaryDirectory(prefix='kru-r136-affinity-') as td:
 src=Path(td)/'case.kru';out=Path(td)/'case.elf'
 src.write_text('fn difference(a:u64,b:u64)->u64{ret b-a}pub fn main(x:u64)->u64{ret difference(x,x+7u64)}')
 p=subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True);assert p.returncode==0,p.stderr
 image=out.read_bytes();off=0x209+struct.unpack_from('<i',image,0x205)[0]
 dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',out],text=True)
 assert not re.search(r'\bsub\s+%rcx,%rax',dis),('avoidable two-address fallback remains',dis)
 mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image)
 f=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+off)
 for x in (0,1,7,1<<63,(1<<64)-1):assert f(x)==7,(x,f(x))
 del f;mem.close()
print('R136 affinity PASS: noncommutative source retained, 5 full-width results')
