#!/usr/bin/env python3
"""R86 differential oracle for baseline x86-64 arithmetic instruction selection.
Host Python, compiler observations, objdump (optional) are development tools,
not part of Kru compilation. Compares frozen R85 and R86 native stage ELFs.
"""
import ctypes as C
import hashlib
import json
import mmap
import random
import struct
import subprocess
import tempfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
OLD=ROOT/'tests/r86/r85-machine37.elf'
NEW=ROOT/'compiler/prebuilt/kru-machine37.elf'
TYPES={'i32':C.c_int32,'u32':C.c_uint32,'i64':C.c_int64,'u64':C.c_uint64}
SEED=860086

def cmd(*args,input=None):
    p=subprocess.run(list(map(str,args)),input=input,capture_output=True,timeout=25)
    if p.returncode:raise AssertionError((args,p.returncode,p.stderr[-500:]))
    return p.stdout

def norm(x,typ):
    w=int(typ[1:]);x&=(1<<w)-1
    return x-(1<<w) if typ[0]=='i' and x>>(w-1) else x

def function(typ,mult,shape):
    literal=f'{mult}{typ}'
    if shape=='fast':
        return f'pub fn main()->i32 {{ret 0}}\nfn tested(x:{typ})->{typ} {{ret x*{literal}}}\n'
    if shape=='branch':
        return (f'pub fn main()->i32 {{ret 0}}\n'
                f'fn tested(c:i32,x:{typ})->{typ} {{'
                f'if c>0 {{ret x*{literal}}} else {{ret x*{literal}}}'
                f'}}\n')
    raise ValueError(shape)

def load(image,typ,shape):
    assert image[:4]==b'\x7fELF' and image[0x204]==0xe8
    start=0x209+struct.unpack_from('<i',image,0x205)[0]
    mm=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    mm.write(image)
    args=[TYPES[typ]] if shape=='fast' else [C.c_int32,TYPES[typ]]
    f=C.CFUNCTYPE(TYPES[typ],*args)(C.addressof(C.c_char.from_buffer(mm))+start+8)
    return mm,f,start+8

def oracle():
    rnd=random.Random(SEED)
    factors=(0,1,2,3,4,5,7,8,9,16,31,63,125,127,128,255,256,1024,32767,-1,-2,-7,-127,-128,-129)
    results={'seed':SEED,'cases':[],'native_comparisons':0,'smaller_binaries':0,
             'equal_binaries':0,'larger_binaries':0,'old_sha256':hashlib.sha256(OLD.read_bytes()).hexdigest(),
             'new_sha256':hashlib.sha256(NEW.read_bytes()).hexdigest()}
    with tempfile.TemporaryDirectory(prefix='kru-r86-') as t:
        d=Path(t)
        for typ in TYPES:
            w=int(typ[1:]);mask=(1<<w)-1
            edges=[0,1,2,3,7,-1,-2,mask,mask-1,mask>>1,1<<(w-1),1<<(w-1)-1,0x12345678,0xdeadbeef]
            xs=[norm(x,typ) for x in edges]
            xs += [norm(rnd.getrandbits(w),typ) for _ in range(130)]
            for factor in factors:
                if factor<0 and typ[0]=='u':continue
                for shape in ('fast','branch'):
                    # The first-party compiler currently rejects unsupported
                    # source shapes; the gate does not silently skip them.
                    src=d/'sample.kru';src.write_text(function(typ,factor,shape))
                    cmd(ROOT/'kru','typed-ssa',src,d/'sample.ssa')
                    cmd(ROOT/'kru','ssa-machine',d/'sample.ssa',d/'sample.mach')
                    machine=(d/'sample.mach').read_bytes()
                    original=cmd(OLD,input=machine)
                    updated=cmd(NEW,input=machine)
                    om,of,start_old=load(original,typ,shape)
                    nm,nf,start_new=load(updated,typ,shape)
                    count=0
                    for x in xs:
                        for control in ((-1,0,1) if shape=='branch' else (None,)):
                            wanted=norm(x*factor,typ)
                            args=(x,) if control is None else (control,x)
                            a,b=of(*args),nf(*args)
                            if (a,b)!=(wanted,wanted):
                                raise AssertionError((typ,shape,factor,args,wanted,a,b))
                            count+=2
                    del of,nf
                    om.close();nm.close()
                    size_delta=len(updated)-len(original)
                    if size_delta<0:results['smaller_binaries']+=1
                    elif size_delta>0:results['larger_binaries']+=1
                    else:results['equal_binaries']+=1
                    # Literal identity, 0, -1, LEA and imm8 should never
                    # add bytes relative to R85 on its fast-leaf path.
                    if shape=='fast' and factor in (0,1,2,3,4,5,7,8,9,16,31,63,125,127,-1,-2,-7,-127,-128):
                        assert size_delta<=0,(typ,shape,factor,size_delta)
                    results['native_comparisons']+=count
                    results['cases'].append({'type':typ,'factor':factor,'shape':shape,'old_bytes':len(original),
                                             'new_bytes':len(updated),'delta_bytes':size_delta,'calls':count})
                    print(f'PASS {typ:3s} {shape:6s} {factor:5d} {size_delta:+4d} bytes {count} calls',flush=True)
    report=ROOT/'docs/verification/r86/cost-oracle.json'
    report.write_text(json.dumps(results,indent=2)+'\n')
    print('PASS',len(results['cases']),'cases,',results['native_comparisons'],'full-width calls,',results['smaller_binaries'],'smaller,',results['equal_binaries'],'equal,',results['larger_binaries'],'larger',flush=True)

if __name__=='__main__':oracle()
