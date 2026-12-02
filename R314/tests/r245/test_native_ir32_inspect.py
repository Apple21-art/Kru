#!/usr/bin/env python3
"""R245: machine-code-only 32-bit transport structural preflight.

This tests wide structural validation, NOT wide code generation or SSA semantics.
Python is solely the development packet constructor and test oracle.
"""
from __future__ import annotations
import os
from pathlib import Path
import random
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
BACK=ROOT/'kru-wide180'
CLI=ROOT/'kru'

def packet(records=2, regs=1, functions=1, *, trailer=b''):
    assert records >= functions and regs >= 1
    directory=b''
    first=0
    for f in range(functions):
        count=records//functions + (f < records%functions)
        directory+=struct.pack('<IIII', first, count,0,0)
        first+=count
    record=struct.pack('<BBHIIII',1,0,0,0,0,0,0)
    # Last record of each function is return opcode 6, but even so this packet
    # is not guaranteed semantically valid (inspector checks structure only).
    records_blob=bytearray(record*records)
    first=0
    for f in range(functions):
        count=records//functions + (f < records%functions)
        records_blob[(first+count-1)*20]=6
        first+=count
    types=b''.join(bytes([1])+bytes(16)+struct.pack('<I',regs)+bytes([1])*regs+b'\0' for _ in range(functions))
    return b'KRMIR242'+struct.pack('<II',functions,records)+directory+records_blob+b'KRMTYP42'+struct.pack('<II',functions,records)+types+trailer

def invoke(src:Path,*,public=False):
    command=[str(CLI),'inspect-ir32',str(src)] if public else [str(BACK),str(src),str(src.with_suffix('.DO_NOT_CREATE')),'--inspect-ir32']
    return subprocess.run(command,cwd=ROOT,capture_output=True,timeout=12)

def main():
    with tempfile.TemporaryDirectory(prefix='r245-check-') as temp:
        d=Path(temp)
        def exercise(payload:bytes,should_pass:bool,label:str):
            f=d/'packet.krir32';f.write_bytes(payload)
            for public in (False,True):
                check=invoke(f,public=public)
                assert (check.returncode==0)==should_pass,(label, public,check.returncode,check.stderr[-200:])
                assert not f.with_suffix('.DO_NOT_CREATE').exists(),label
                assert ('kru IR32 structure: ' in check.stderr.decode())==should_pass,(label,check.stderr)
        baseline=packet()
        exercise(baseline,True,'tiny')
        exercise(packet(100001,120003),True,'over-65k-records-and-registers')
        exercise(packet(150000,220000),True,'over-150k-records')
        exercise(packet(70001,80000,3),True,'multi-function-wide')
        with_big_operand=bytearray(packet(80000,100000))
        struct.pack_into('<I',with_big_operand,16+16+4,90000)
        exercise(bytes(with_big_operand),True,'genuine-wide-operand-field')
        fp=d/'operand.krir32';fp.write_bytes(with_big_operand)
        p=invoke(fp)
        assert b'max-operand-field=90000' in p.stderr,p.stderr
        print('PASS native wide transport above legacy limits: 70K/100K/150K records, 220K register tags, and a 90K operand field',flush=True)
        # Exact structural corruptions, each rejected without output.
        cases={}
        def mutate(base,offset,contents):
            p=bytearray(base);p[offset:offset+len(contents)]=contents;return bytes(p)
        cases['truncated_header']=baseline[:10]
        cases['truncated_record']=baseline[:-39]
        cases['huge_count']=mutate(baseline,12,struct.pack('<I',0xffffffff))
        cases['zero_functions']=mutate(baseline,8,b'\0\0\0\0')
        cases['zero_records']=mutate(baseline,12,b'\0\0\0\0')
        cases['directory_gap']=mutate(baseline,16,struct.pack('<I',1))
        cases['dir_no_records']=mutate(baseline,20,b'\0\0\0\0')
        cases['dir_reserved']=mutate(baseline,28,struct.pack('<I',1))
        cases['invalid_argc']=mutate(baseline,24,struct.pack('<I',17))
        cases['invalid_depth']=mutate(baseline,33,b'\x41')
        cases['record_reserved']=mutate(baseline,34,b'\x01')
        cases['no_final_return']=mutate(baseline,16+16+20,b'\x01')
        types_at=16+16+2*20
        cases['bad_type_magic']=mutate(baseline,types_at,b'KRMTYP99')
        cases['bad_type_record_count']=mutate(baseline,types_at+12,struct.pack('<I',3))
        cases['bad_return_type']=mutate(baseline,types_at+16,b'\x0b')
        cases['bad_param_type']=mutate(baseline,types_at+17,b'\xff')
        cases['zero_vregs']=mutate(baseline,types_at+33,struct.pack('<I',0))
        cases['huge_vregs']=mutate(baseline,types_at+33,struct.pack('<I',0xffffffff))
        cases['bad_value_type']=mutate(baseline,types_at+37,b'\xff')
        cases['bad_sentinel']=mutate(baseline,types_at+38,b'\xff')
        cases['trailing_junk']=baseline+b'corrupt'
        cases['string_bad_length']=baseline+b'KRMSTR87'+struct.pack('<I',100)+b'ab'
        cases['string_empty']=baseline+b'KRMSTR87'+struct.pack('<I',0)
        for key,bad in cases.items():exercise(bad,False,key)
        print(f'PASS {len(cases)} targeted malformed-packet rejection cases',flush=True)
        exercise(baseline+b'KRMSTR87'+struct.pack('<I',3)+b'abc',True,'valid_literal_trailer')
        # Bit mutation sweep: only require no segfault/hang; some mutations
        # remain structurally valid and must not be declared invalid.
        rng=random.Random(0x2452026)
        big=packet(80000,85000)
        for i in range(128):
            p=bytearray(big)
            offset=rng.randrange(len(p));p[offset]^=1<<rng.randrange(8)
            f=d/'fuzz.krir32';f.write_bytes(p)
            result=invoke(f)
            assert result.returncode in (0,1,2,3,64,65), (i,result.returncode,result.stderr[-200:])
            assert not f.with_suffix('.DO_NOT_CREATE').exists()
        print('PASS 128 deterministic bit-flip cases; no crashes/hangs or output publication',flush=True)
        # R246: this exact once-unsupported straight-line integer packet now
        # goes through actual wide native codegen and runs. This is NOT a
        # claim that every structurally valid wide packet is executable.
        f=d/'wide.krir32';f.write_bytes(packet(100001,120003))
        out=d/'wide.elf'
        p=subprocess.run([str(BACK),str(f),str(out)],cwd=ROOT,capture_output=True,timeout=10)
        assert p.returncode==0 and out.exists(),(p.returncode,p.stderr)
        assert subprocess.run([str(out)],timeout=4).returncode==0
        print('PASS R246 wide straight-line executable lowering above 100K records',flush=True)
        # Non-integer, unsupported wide Machine opcodes must still fail
        # without leaving a partially published program.
        bad=bytearray(packet(100001,120003))
        bad[32]=105
        badfile=d/'unsupported.krir32';badfile.write_bytes(bad)
        reject=d/'unsupported.elf'
        p=subprocess.run([str(BACK),str(badfile),str(reject)],cwd=ROOT,capture_output=True,timeout=10)
        assert p.returncode!=0 and not reject.exists(),(p.returncode,reject.exists())
        print('PASS unsupported wide opcode still rejects without output',flush=True)
        src=d/'main.kru';src.write_text('fn main()->i32 {ret 47;}\n')
        program=d/'main.elf'
        result=subprocess.run([str(CLI),'build',str(src),str(program)],capture_output=True,cwd=ROOT,timeout=15)
        assert result.returncode==0,(result.returncode,result.stderr)
        result=subprocess.run([str(program)],cwd=ROOT,timeout=4)
        assert result.returncode==47,result.returncode
        print('PASS inherited native source -> ELF -> execution smoke',flush=True)

if __name__=='__main__':main()
