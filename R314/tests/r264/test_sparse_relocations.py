#!/usr/bin/env python3
"""Kru R264: independent IR32 relocation-family and zero-relocation tests.

Compiles and RUNS native generated ELFs; optional untouched R263 baseline
ensures byte-identical codegen.  Cases include independent control-flow,
function-call, immutable-string and high-record-count witnesses.
"""
import os
import struct
import subprocess
import tempfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru-wide180'
BASE=Path(os.environ['KRU_R263_REFERENCE']) if 'KRU_R263_REFERENCE' in os.environ else None
CHECKS=0

def check(value, description):
    global CHECKS
    if not value:
        raise AssertionError(description)
    CHECKS+=1

def r(op, dst=0, a=0, b=0, imm=0):
    return struct.pack('<BBHIIII',op,0,0,dst,a,b,imm & 0xffffffff)

def ir(functions, literal=b''):
    # entries: (instruction records, return tag, parameter tags, virtual tags)
    n=sum(len(recs) for recs,_,_,_ in functions)
    out=bytearray(b'KRMIR242'+struct.pack('<II',len(functions),n))
    first=0
    for recs,ret,params,tags in functions:
        out.extend(struct.pack('<IIII',first,len(recs),len(params),0))
        first+=len(recs)
    for recs,ret,params,tags in functions:
        out.extend(b''.join(recs))
    out.extend(b'KRMTYP42'+struct.pack('<II',len(functions),n))
    for recs,ret,params,tags in functions:
        check(len(params)<=16 and len(tags)>=len(params),'valid packet param count')
        out.extend(bytes([ret])+bytes(params)+bytes(16-len(params)))
        out.extend(struct.pack('<I',len(tags))+bytes(tags)+b'\0')
    if literal:
        out.extend(b'KRMSTR87'+struct.pack('<I',len(literal))+literal)
    return bytes(out)

def run_one(compiler, packet, directory, name, expected=None):
    src=directory/f'{name}.krir32'
    elf=directory/f'{name}.{compiler.name}.elf'
    src.write_bytes(packet)
    elf.unlink(missing_ok=True)
    compile=subprocess.run([str(compiler),str(src),str(elf),'--wide-native'],
                           input=b'',capture_output=True,timeout=25)
    check(compile.returncode>=0,(name,'compiler crashed',compile.returncode))
    check((compile.returncode==0)==elf.exists(),(name,'partial executable',compile.stderr[-300:]))
    if expected is None:
        check(compile.returncode!=0,(name,'invalid IR accepted'))
        return None,None
    check(compile.returncode==0,(name,'valid IR rejected',compile.stderr[-300:]))
    got=subprocess.run([str(elf)],input=b'',capture_output=True,timeout=25)
    check(got.returncode>=0,(name,'program crashed',got.returncode))
    observed=(got.returncode,got.stdout,got.stderr)
    check(observed==expected,(name,'independent oracle',observed,expected))
    return observed,elf.read_bytes()

def cases():
    yield ('straight-small',ir([([r(1,0,imm=37),r(6,0)],1,[],[1])]),(37,b'',b''))
    # Large straight-line program: 80,003 instructions, NO relocations.
    ops=[r(1,0,imm=3),r(1,1,imm=1)]+[r(2,0,0,1)]*80000+[r(6,0)]
    yield ('straight-80k',ir([(ops,1,[],[1,1])]),((80003)&255,b'',b''))
    # Both CFG forward and backward rel32 targets require the offset map.
    ops=[r(1,0,imm=9),r(1,1,imm=0),r(8,a=1,imm=5),
         r(1,0,imm=80),r(7,imm=6),r(1,0,imm=31),r(6,0)]
    yield ('branch-forward',ir([(ops,1,[],[1,1])]),(31,b'',b''))
    # One backedge plus a forward edge, verified initialized on all paths.
    ops=[r(1,0,imm=0),r(1,1,imm=1),r(1,2,imm=70),
         r(2,0,0,1),r(12,3,0,2),r(8,a=3,imm=7),r(7,imm=3),r(6,0)]
    yield ('branch-loop',ir([(ops,1,[],[1]*4)]),(70,b'',b''))
    # A CALL with no branch needs fixups but not per-instruction offsets.
    main=[r(1,0,imm=3),r(5,1,1,0,1),r(6,1)]
    callee=[r(1,1,imm=42),r(2,2,0,1),r(6,2)]
    yield ('call-only',ir([(main,1,[],[1,1]),(callee,1,[1],[1,1,1])]),(45,b'',b''))
    # A PUTS string literal is relocated but a BR target map is not needed.
    txt=b'kru-r264\n'
    yield ('puts-only',ir([([r(42,0,a=len(txt),imm=0),r(6,0)],1,[],[1])],txt),
           (len(txt),txt,b''))
    yield ('invalid-target',ir([([r(7,imm=99),r(1,0,imm=6),r(6,0)],1,[],[1])]),None)
    yield ('uninitialized',ir([([r(6,0)],1,[],[1])]),None)
    yield ('invalid-opcode',ir([([r(255,0),r(6,0)],1,[],[1])]),None)

def main():
    check(KRU.is_file(),'native compiler present')
    if BASE:
        check(BASE.is_file(),'untouched R263 reference present')
    with tempfile.TemporaryDirectory(prefix='kru-r264-reloc-') as temp:
        d=Path(temp)
        count=0
        for name,pkt,expected in cases():
            current,eb=run_one(KRU,pkt,d,name+'-new',expected)
            if BASE:
                old,oldb=run_one(BASE,pkt,d,name+'-base',expected)
                check((current is None)==(old is None),(name,'accept/reject parity'))
                if expected is not None:
                    check(eb==oldb,(name,'generated ELF changed',len(eb),len(oldb)))
            count+=1
        print(f'R264 RELOCATION ORACLES PASS: {CHECKS} assertions; {count} packet cases; '
              f'untouched-R263 comparison={"enabled" if BASE else "not provided"}')

if __name__=='__main__': main()
