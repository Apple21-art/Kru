#!/usr/bin/env python3
"""R270 direct IR32 two-scalar result ABI; no source feature parity implied."""
import hashlib
from pathlib import Path
import random
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
CLI=ROOT/'kru'
CHECKS=0

def check(condition, reason):
    global CHECKS
    if not condition:
        raise AssertionError(reason)
    CHECKS+=1

def ir32(groups, argtypes, regtypes, rettypes):
    nfn=len(groups)
    records=[r for g in groups for r in g]
    assert len(argtypes)==len(regtypes)==len(rettypes)==nfn
    result=b'KRMIR242'+struct.pack('<II',nfn,len(records))
    first=0
    for group,args in zip(groups,argtypes):
        result+=struct.pack('<IIII',first,len(group),len(args),0)
        first+=len(group)
    for opcode,dst,src,extra,imm in records:
        result+=struct.pack('<BBHIIII',opcode,0,0,dst,src,extra,imm)
    result+=b'KRMTYP42'+struct.pack('<II',nfn,len(records))
    for args,tags,ret in zip(argtypes,regtypes,rettypes):
        result+=bytes([ret])+bytes(args)+bytes(16-len(args))
        result+=struct.pack('<I',len(tags))+bytes(tags)+b'\0'
    return result

# Return i32 first and i32 second. Both returned from one call.
def simple(a=3,b=4):
    main=[(1,0,0,0,a),(11,1,0,0,0),(5,2,1,1,1),
          (111,3,0,0,0),(2,4,2,3,0),(6,4,0,0,0)]
    callee=[(1,1,0,0,b),(110,0,1,0,0)]
    return [main,callee],[[],[1]],[[1]*5,[1,1]],[1,1]

# Recursive pair results, with both halves incremented on return.
def recursive(n=4):
    main=[(1,0,0,0,n),(11,1,0,0,0),(5,2,1,1,1),
          (111,3,0,0,0),(2,4,2,3,0),(6,4,0,0,0)]
    helper=[(8,0,0,0,15),(1,1,0,0,1),(3,2,0,1,0),
            (11,3,2,0,0),(5,4,1,3,1),(111,5,0,0,0),
            (2,6,4,1,0),(2,7,5,1,0),(110,6,7,0,0),
            (110,0,0,0,0)]
    return [main,helper],[[],[1]],[[1]*5,[1]*8],[1,1]

def build(source, output, mode='wide-native', baseline=False):
    output.unlink(missing_ok=True)
    cmd=[str(CLI), mode, str(source), str(output)]
    if baseline:cmd.append('--baseline')
    result=subprocess.run(cmd,cwd=ROOT,input=b'',capture_output=True,timeout=12)
    check(result.returncode>=0,('compiler signal',result.returncode,result.stderr))
    check((result.returncode==0)==output.is_file(),
          ('unexpected artifact publication',result.returncode,result.stderr))
    return result

def positive(tmp, name, data, expected):
    s=tmp/'packet.ir32';o=tmp/'result.elf';s.write_bytes(data)
    ref=None
    for baseline in (False,True):
        p=build(s,o,baseline=baseline)
        check(p.returncode==0,(name,p.stderr))
        execution=subprocess.run([str(o)],input=b'',capture_output=True,timeout=6)
        check(execution.returncode==expected,(name,execution.returncode,execution.stderr))
        if ref is None:ref=o.read_bytes()
        else:check(o.read_bytes()==ref,(name,'baseline bytes differ for no-ISA workload'))
    return ref

def negative(tmp,name,data):
    s=tmp/'invalid.ir32';o=tmp/'invalid.elf';s.write_bytes(data)
    for baseline in (False,True):
        p=build(s,o,baseline=baseline)
        check(p.returncode!=0,(name,'malformed packet accepted'))

def main():
    rng=random.Random(270)
    with tempfile.TemporaryDirectory(prefix='kru-r270-') as td:
        tmp=Path(td)
        for n in range(50):
            a=rng.randrange(0,100);b=rng.randrange(0,100)
            positive(tmp,f'simple_{n}',ir32(*simple(a,b)),a+b)
        for n in range(8):
            positive(tmp,f'recursion_{n}',ir32(*recursive(n)),n*2)
        # Mixed i32/i64 and i32/f64 return pairs: the second value must
        # survive in native RDX and preserve its declared width/bits.
        main_i64=[(1,0,0,0,3),(11,1,0,0,0),(5,2,1,1,1),
                  (111,3,0,0,0),(1,4,0,0,4),(9,5,3,4,0),(6,5,0,0,0)]
        callee_i64=[(1,1,0,0,4),(110,0,1,0,0)]
        positive(tmp,'i64_return',ir32([main_i64,callee_i64],[[],[1]],
                                      [[1,1,1,2,2,1],[1,2]],[1,1]),1)
        # CONST_HIGH builds the exact IEEE bits of 1.0 without a floating
        # conversion or a textual constant-parser dependency.
        main_f64=[(1,0,0,0,3),(11,1,0,0,0),(5,2,1,1,1),
                  (111,3,0,0,0),(25,4,0,0,0x3ff00000),
                  (57,5,3,4,0),(6,5,0,0,0)]
        callee_f64=[(25,1,0,0,0x3ff00000),(110,0,1,0,0)]
        positive(tmp,'f64_return',ir32([main_f64,callee_f64],[[],[1]],
                                      [[1,1,1,10,10,1],[1,10]],[1,1]),1)
        data=ir32(*simple())
        original=bytearray(data)
        nf=2
        start=16+nf*16
        # Main CAPTURE2 is record 3; callee PAIRRET is record 7.
        cap=start+3*20
        ret=start+7*20
        call=start+2*20
        def alter(where,fmt,number):
            x=bytearray(original)
            struct.pack_into(fmt,x,where,number)
            return bytes(x)
        bad={
           'capture_missing':alter(cap,'B',11),
           'capture_wrong_opcode':alter(cap,'B',6),
           'capture_uses_input':alter(cap+8,'I',1),
           'capture_has_immediate':alter(cap+16,'I',1),
           'capture_dest_oob':alter(cap+4,'I',99999),
           'capture_overwrites_first':alter(cap+4,'I',2),
           'pair_primary_oob':alter(ret+4,'I',99999),
           'pair_secondary_oob':alter(ret+8,'I',99999),
           'pair_has_extra':alter(ret+12,'I',1),
           'pair_has_immediate':alter(ret+16,'I',1),
           'pair_missing':alter(ret,'B',6),
           'paired_main':alter(start+5*20,'B',110),
           'bad_call_callee':alter(call+8,'I',9999),
           'bad_call_count':alter(call+16,'I',2),
           'unknown_capture':alter(cap,'B',255),
        }
        # A CFG branch into CAPTURE_PAIR must not borrow the stale register
        # state of a call that can be bypassed.
        crafted=ir32(*simple())
        groups,atypes,rtags,ret=simple()
        branch=[groups[0][0],(7,0,0,0,4)]+groups[0][1:]
        bad['jump_into_capture']=ir32([branch,groups[1]],atypes,
                                    rtags,ret)
        # A second field whose type disagrees with the receiving destination
        # is not a valid ABI call, even if both are valid scalar types.
        mixed_g,mixed_a,mixed_t,mixed_r=simple()
        mixed_t[1][1]=2
        bad['wrong_second_type']=ir32(mixed_g,mixed_a,mixed_t,mixed_r)
        # No handle ownership/cleanup contract exists for two-result ABI.
        unsafe_g,unsafe_a,unsafe_t,unsafe_r=simple()
        unsafe_t[1][1]=9
        unsafe_t[0][3]=9
        bad['buffer_handle_second_return']=ir32(unsafe_g,unsafe_a,unsafe_t,unsafe_r)
        for k,v in bad.items():negative(tmp,k,v)
        # Probe malformed packets without claiming that every mutation is
        # invalid: valid mutations must still execute without runtime signal.
        for i in range(320):
            data=bytearray(original)
            for _ in range(1+i%3):
                off=rng.randrange(16+nf*16,len(data))
                data[off]=rng.randrange(256)
            s=tmp/'mutated.ir32';o=tmp/'mutated.elf';s.write_bytes(data)
            r=build(s,o)
            if r.returncode==0:
                ex=subprocess.run([str(o)],input=b'',capture_output=True,timeout=4)
                check(ex.returncode>=0,('accepted mutation signal',i,ex.returncode))
    print(f'R270 strict IR32 pair-return: {CHECKS} checks passed')
if __name__=='__main__':main()
