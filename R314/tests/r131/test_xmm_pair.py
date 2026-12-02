#!/usr/bin/env python3
"""R131 development-only XMM0/XMM1 bit-carrier ABI conformance.

Construct typed Machine IR from first-party Kru .kru source and change
physical ABI opcodes to XMM0/XMM1. This is NOT a source-level float test;
all wire tags remain u64 to identify opaque payloads.
"""
import importlib.util
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('r129',ROOT/'tests/r129/matrix.py')
m=importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
MACHINE=Path(sys.argv[1]) if len(sys.argv)>1 else ROOT/'compiler/prebuilt/kru-machine37.elf'

def run(argv,data=None):
    return subprocess.run([str(x) for x in argv],input=data,stdout=subprocess.PIPE,stderr=subprocess.PIPE,
                          timeout=15,env={'PATH':os.environ.get('PATH','/usr/bin:/bin')})

def success(cmd,data=None):
    p=run(cmd,data)
    assert p.returncode==0,(cmd,p.returncode,p.stderr[-400:])
    return p.stdout

def wire_xmm_pair(original):
    b=bytearray(original)
    assert b[:8]==b'KRMACH62'
    f,n=struct.unpack_from('<II',b,8)
    offset=16+f*8
    call=ret=0
    for i in range(n):
        p=offset+i*8
        if b[p]==38:
            b[p]=42;ret+=1
        elif b[p]==39:
            b[p]=43;call+=1
    assert call and ret
    trailer=offset+n*8
    assert b[trailer:trailer+8]==b'KRMTYP62'
    return b,f,n,call,ret

def rejected(b,context):
    p=run([MACHINE],b)
    assert p.returncode!=0 and not p.stdout,(context,p.returncode,len(p.stdout),p.stderr)

def main():
    count=calls=rets=negative=0
    with tempfile.TemporaryDirectory(prefix='kru-r131-') as d:
        d=Path(d)
        s=d/'source.kru'
        for shape in range(6):
            for values in range(4):
                s.write_text(m.program('u64','u64',shape,values))
                unmodified=success([ROOT/'kru','typed-machine',s,d/'source.machine'])
                original=(d/'source.machine').read_bytes()
                b,f,n,c,r=wire_xmm_pair(original)
                calls+=c;rets+=r
                binary=success([MACHINE],b)
                assert b'\x66\x48\x0f\x6e\xc0' in binary, 'missing movq xmm0, rax'
                assert b'\x66\x48\x0f\x6e\xc8' in binary, 'missing movq xmm1, rax'
                assert b'\x66\x48\x0f\x7e\xc0' in binary, 'missing movq rax, xmm0'
                assert b'\x66\x48\x0f\x7e\xc8' in binary, 'missing movq rax, xmm1'
                executable=d/'xmm_pair.elf';executable.write_bytes(binary);executable.chmod(0o755)
                p=run([executable]);assert (p.returncode,p.stdout,p.stderr)==(0,b'',b''),(shape,values,p)
                # Re-emit and check deterministic bytes.
                assert binary==success([MACHINE],b),'non-deterministic native machine output'
                # Existing R129 GPR/GPR path is unchanged.
                baseline=success([MACHINE],original)
                executable.write_bytes(baseline)
                p=run([executable]);assert (p.returncode,p.stdout,p.stderr)==(0,b'',b''),(shape,values,'baseline',p)
                count+=1
                if shape==0 and values==0:
                    end=16+f*8+n*8
                    type_begin=end+16
                    second=type_begin+273*f
                    # Every typed function returning a pair requires the exact u64/u64 tags.
                    double_fns=[]
                    for j in range(f):
                        if b[second+j]: double_fns.append(j)
                    assert double_fns
                    for j in double_fns:
                        for field in ('low','high'):
                            offset=(type_begin+273*j if field=='low' else second+j)
                            for value in (0,1,2,4):
                                bad=bytearray(b);bad[offset]=value
                                rejected(bad,('wrong pair ABI tag',j,field,value));negative+=1
                    # Mismatched CALL physical class and scalar-only return form.
                    for opcode in (39,41,5):
                        bad=bytearray(b)
                        calloff=next(16+8*f+i*8 for i in range(n) if b[16+8*f+i*8]==43)
                        bad[calloff]=opcode
                        rejected(bad,('wrong call ABI',opcode));negative+=1
                    # All old ABI formats must reject new opcodes and fail closed.
                    for first,secondmagic in ((b'KRMACH60',b'KRMTYP60'),(b'KRMACH31',None)):
                        bad=bytearray(b);bad[:8]=first
                        if secondmagic: bad[end:end+8]=secondmagic
                        rejected(bad,('legacy mixed wire',first));negative+=1
                    # Reject duplicate destination for CALL2XMM to avoid aliasing both outputs.
                    bad=bytearray(b);calloff=next(16+8*f+i*8 for i in range(n) if b[16+8*f+i*8]==43)
                    bad[calloff+1]=253
                    rejected(bad,'invalid pair destination');negative+=1
        print(f'R131 PASS: {count}/24 executable SSE/SSE ABI cases, {calls} CALL2XMM and {rets} RET2XMM, {negative} fail-closed malformed wires')

if __name__=='__main__': main()
