#!/usr/bin/env python3
"""R263 strict IR32 native encoding: independent observable and byte-size tests.

The compiler and generated executables remain freestanding assembly. Python
constructs fully typed packets, invokes the original R262 and new R263 binaries,
and asserts identical exit/output/trap behavior, including boundary register IDs.
"""
from pathlib import Path
import hashlib, random, struct, subprocess, tempfile, statistics, time
ROOT = Path(__file__).resolve().parents[2]
CURRENT = ROOT/'kru-wide180'
# Test against a provided untouched reference; a missing reference does not
# silently turn differential checks into self comparisons.
import os
BASE = Path(os.environ.get('KRU_R262_REFERENCE','')) if os.environ.get('KRU_R262_REFERENCE') else None
COUNT = 0

def check(cond,context):
    global COUNT
    if not cond: raise AssertionError(context)
    COUNT += 1

def rec(op,d=0,a=0,b=0,imm=0):
    return struct.pack('<BBHIIII',op,0,0,d,a,b,imm & 0xffffffff)

def packet(records, tags, rettag=1):
    n=len(records)
    return (b'KRMIR242'+struct.pack('<II',1,n)+struct.pack('<IIII',0,n,0,0)
            +b''.join(records)+b'KRMTYP42'+struct.pack('<II',1,n)
            +bytes((rettag,))+bytes(16)+struct.pack('<I',len(tags))
            +bytes(tags)+b'\x00')

def execute(compiler,src,out,timeout=15):
    out.unlink(missing_ok=True)
    cp=subprocess.run([str(compiler),str(src),str(out),'--wide-native'],
                      capture_output=True,input=b'',timeout=timeout)
    check(cp.returncode>=0,('compiler signal',compiler,cp.returncode,cp.stderr[-250:]))
    check((cp.returncode==0)==out.exists(),('partial/missing ELF',compiler,cp.returncode,cp.stderr[-250:]))
    if cp.returncode:
        return ('reject',cp.returncode,cp.stderr),0
    run=subprocess.run([str(out)],capture_output=True,input=b'',timeout=timeout)
    check(run.returncode>=0,('executable signal',out,run.returncode,run.stderr[-250:]))
    return (run.returncode,run.stdout,run.stderr),out.stat().st_size

def main():
    random.Random(263)
    cases=[]
    # Signed/unsigned 32/64-bit constants; ensure high values, negative zero
    # and sign extension behave exactly as before, including type tag u32/u64.
    for tag in (1,2,3,4,10):
        for value in (0,1,127,128,255,256,32767,32768,65535,65536,
                      0x7fffffff,0x80000000,0xffffffff):
            records=[rec(1,0,imm=value),rec(6,d=0)]
            cases.append((f'const-t{tag}-{value}',records,[tag],tag,value & 255))
    # Test each side of the 8-bit displacement threshold, and high register
    # indices across the full u32 IR32 format. Some nregs are high but only
    # a handful are initialized; no implicit narrowing is permitted.
    for tag in (1,2,3,4):
        for rid in (0,1,2,3,7,14,15,16,17,31,32,255,256,4095,4096,65535,65536,70000):
            records=[rec(1,rid,imm=0xffffffff),rec(6,d=rid)]
            cases.append((f'id{rid}-tag{tag}',records,[tag]*(rid+1),tag,255))
    # Repeated in-place additions test checked existing values, both
    # displacement widths, operand aliasing and loop-like hot code.
    for rid in (0,1,15,16,20,255,256):
        for n in (1,2,16,64,2000):
            tags=[1]*(rid+2)
            records=[rec(1,rid,imm=0),rec(1,rid+1,imm=1)]
            records.extend([rec(2,rid,rid,rid+1)]*n)
            records.append(rec(6,d=rid))
            cases.append((f'add-r{rid}-{n}',records,tags,1,n & 255))
    # Both operand offsets near the threshold; test optimized ALU store.
    for tag,op in ((1,2),(1,3),(1,4),(1,19),(1,20),(1,21),
                   (2,26),(2,27),(2,28)):
        for rid in (0,14,15,16,31):
            tags=[tag]*(rid+3)
            records=[rec(1,rid,imm=0x12345),rec(1,rid+1,imm=0x55),
                     rec(op,rid+2,rid,rid+1),rec(6,d=rid+2)]
            
            a,b=0x12345,0x55
            oracle={2:a+b,3:a-b,4:a*b,19:a&b,20:a^b,21:a|b,
                    26:a&b,27:a^b,28:a|b}[op] & 255
            cases.append((f'alu-{op}-reg{rid}',records,tags,tag,oracle))
    # Repeated identical operations should substantially reduce size at
    # low register IDs, but must preserve large-register behavior.
    cases.append(('large-low-register-chain',
                  [rec(1,0,imm=0),rec(1,1,imm=1)]+
                  [rec(2,0,0,1)]*12000+[rec(6,d=0)],[1,1],1,12000&255))
    cases.append(('large-high-register-chain',
                  [rec(1,16,imm=0),rec(1,17,imm=1)]+
                  [rec(2,16,16,17)]*12000+[rec(6,d=16)],[1]*18,1,12000&255))
    # Explicit unsafe packets must remain rejected without published ELF.
    cases.append(('uninitialized-reg', [rec(6,d=16)],[1]*17,1,None))
    cases.append(('bad-branch',[rec(7,imm=8),rec(6,d=0)],[1],1,None))
    # A genuine 32-bit IR32 record count (not source's old narrow staging):
    # 70,003 records, including the final return. The hot register IDs remain
    # small so the new encoding should save substantial ELF bytes.
    count=70000
    cases.append(('ir32-70k-records',
                  [rec(1,0,imm=0),rec(1,1,imm=1)]+
                  [rec(2,0,0,1)]*count+[rec(6,d=0)], [1,1],1,count&255))
    # 64 live additions in a loop with backward edges and a branch merge.
    body=[rec(1,0,imm=0),rec(1,1,imm=1),rec(1,2,imm=64000)]
    begin=len(body)
    body.extend([rec(2,0,0,1)]*64)
    body.extend([rec(12,3,0,2),rec(8,a=3,imm=len(body)+2),
                 rec(7,imm=begin),rec(6,d=0)])
    body[-3]=rec(8,a=3,imm=len(body)-1)
    cases.append(('loop-64adds',body,[1]*4,1,64000&255))
    all_savings=[]
    with tempfile.TemporaryDirectory(prefix='kru-r263-encoding-') as temp:
        d=Path(temp)
        for name,records,tags,ret,want in cases:
            src=d/'test.krir32';src.write_bytes(packet(records,tags,ret))
            cur,size=execute(CURRENT,src,d/'new.elf')
            if want is None:
                check(cur[0]=='reject',('malformed IR accepted',name,cur))
            else:
                check(cur==(want,b'',b''),('oracle failure',name,cur,want))
            if BASE:
                old,oldsize=execute(BASE,src,d/'old.elf')
                # Avoid comparing rejection wording; structural behavior only.
                check((cur[0]=='reject')==(old[0]=='reject'),
                      ('acceptance mismatch',name,cur,old))
                if cur[0]!='reject':
                    check(cur==old,('behavior changed',name,cur,old))
                    check(size<=oldsize,('size regression',name,oldsize,size))
                    all_savings.append((name,oldsize,size))
            if name=='large-low-register-chain':
                print('R263 low-ID chain ELF:',size,'bytes',end='')
                if BASE: print(' vs R262:',oldsize,'bytes')
                else: print()
    check(bool(all_savings) if BASE else True,'no differential observations')
    print(f'R263 NATIVE ENCODING PASS: {COUNT} assertions; {len(cases)} packet cases; '
          f'{len(all_savings)} baseline comparisons')
if __name__=='__main__':main()
