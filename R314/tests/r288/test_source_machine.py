#!/usr/bin/env python3
"""R288 independent source->typed IR32->native SSA Machine oracle. Offline Python only."""
from __future__ import annotations
import random, struct, subprocess, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
KRU = ROOT/'kru'
BRIDGE = ROOT/'tools/experimental/r288/kru-ir32-machine-r288'
MACHINE = ROOT/'tools/experimental/r287/kru-ssa-machine-r287'
CHECKS = 0
MASK=(1<<64)-1

def check(ok, note):
    global CHECKS
    CHECKS+=1
    if not ok: raise AssertionError(note)

def run(args, input=None, timeout=15):
    return subprocess.run([str(a) for a in args],input=input,capture_output=True,timeout=timeout)

def compile_case(source, expected, where:Path, name):
    text=where/f'{name}.kru'; ir=where/f'{name}.krir32'
    direct=where/f'{name}.direct.elf'; packet=where/f'{name}.kcfg'
    elf=where/f'{name}.machine.elf'
    text.write_text(source)
    q=run((KRU,'emit-ir32',text,ir))
    check(q.returncode==0, ('IR export',name,q.returncode,q.stderr))
    raw=ir.read_bytes()
    q=run((BRIDGE,),raw)
    check(q.returncode==0 and q.stdout.startswith(b'KCFG284!'),('bridge',name,q.returncode,q.stderr))
    data=q.stdout;packet.write_bytes(data)
    check(len(data)<131072,('unexpected packet size',name))
    check(struct.unpack_from('<I',data,8)[0]==2,('packet version',name))
    total=struct.unpack_from('<I',data,20)[0]
    cond=struct.unpack_from('<I',data,12)[0]
    obs=struct.unpack_from('<I',data,16)[0]
    trueops=struct.unpack_from('<I',data,32)[0]
    check(0<cond<=total and 0<obs<=total and cond!=obs,('header slot identities',name))
    check(data[40+(cond-1)*8:40+cond*8]==struct.pack('<Q',1),('true dispatch',name))
    emitted=run((MACHINE,),data)
    check(emitted.returncode==0 and emitted.stdout.startswith(b'\x7fELF'),('SSA emitter',name,emitted.returncode,emitted.stderr))
    elf.write_bytes(emitted.stdout);elf.chmod(0o700)
    result=run((elf,))
    check(result.returncode==0 and len(result.stdout)==8,('ELF execution',name,result.returncode,result.stderr))
    actual=struct.unpack('<Q',result.stdout)[0]
    check(actual==expected&MASK,('64-bit arithmetic mismatch',name,hex(actual),hex(expected&MASK)))
    q=run((KRU,'wide-native',text,direct))
    check(q.returncode==0,('mature emit',name,q.returncode,q.stderr))
    q=run((direct,))
    check(q.returncode==(expected&255),('mature reference',name,q.returncode,expected&255))
    # Synthetic false edge is a verifier oracle, not a source CFG; its value
    # must be zero and may not run the true branch's SSA definitions.
    off=40+(cond-1)*8
    negative=bytearray(data);negative[off:off+8]=b'\0'*8
    q=run((MACHINE,),bytes(negative))
    check(q.returncode==0 and q.stdout.startswith(b'\x7fELF'),('false edge linking',name))
    falseelf=where/f'{name}.false.elf';falseelf.write_bytes(q.stdout);falseelf.chmod(0o700)
    q=run((falseelf,))
    check(q.returncode==0 and q.stdout==b'\0'*8,('false edge value',name,q.returncode,q.stdout))
    return raw, data, trueops

def reject(raw,note):
    q=run((BRIDGE,),raw)
    check(q.returncode==64 and q.stdout==b'',('unsafe IR accepted or partial output',note,q.returncode,len(q.stdout),q.stderr))

def main():
    rng=random.Random(0x288C0DE)
    with tempfile.TemporaryDirectory(prefix='kru_r288_') as folder:
        path=Path(folder)
        raw, packet, count=compile_case('fn main()->i64{let a:i64=9;let b:i64=4;let c:i64=a+b;ret c;}',13,path,'smoke')
        check(count>0,'no SSA arithmetic emitted')
        # Full 64-bit immediates are lowered through source IR32 SHL64
        # with a compile-time shift count, then real Machine IMUL modulo 2^64.
        for k,value in enumerate((4294967296,4294967297,4294967295,
                                  1099511627776,8589934591,
                                  9223372036854775807)):
            compile_case(f'fn main()->i64{{ret {value};}}',value,path,f'wideconst{k}')
        compile_case('fn main()->u64{let x:u64=1099511627776;ret x*5;}',
                     1099511627776*5,path,'wide_arithmetic')
        # Signed negatives, wrapping, mutable source-register reuse, and
        # combinations of +,-,* without relying on legacy output alone.
        raw2,_,_=compile_case('fn main()->i64{var a:i64=-7;let b:i64=3;a=a*3;a=a-b;ret a;}',(-7*3)-3,path,'negative')
        test=0
        for i in range(140):
            typ=('i64' if i%2==0 else 'u64')
            a=rng.randrange(-1000,1000) if typ=='i64' else rng.randrange(0,2000)
            body=[f'var accum:{typ}={a};']
            current=a
            for j in range(rng.randrange(3,10)):
                b=rng.randrange(0,100)
                op=rng.choice(('+','-','*'))
                body.append(f'let const{j}:{typ}={b};')
                body.append(f'accum=accum{op}const{j};')
                if op=='+':current+=b
                elif op=='-':current-=b
                else:current*=b
                current&=MASK
            body.append('ret accum;')
            src=f'fn main()->{typ}'+'{'+''.join(body)+'}'
            compile_case(src,current,path,f'random{i:03}')
            test+=1
        # 256-definition boundary: moderate source that creates over 256
        # Machine ops must fail cleanly (the native codegen has a hard bound).
        large='fn main()->i64{var v:i64=1;'+''.join('v=v+1;' for _ in range(150))+'ret v;}'
        src=path/'large.kru';src.write_text(large)
        ir=path/'large.krir32';q=run((KRU,'emit-ir32',src,ir))
        check(q.returncode==0,'large source IR export')
        reject(ir.read_bytes(),'over-budget Machine operations')
        # Source expressions requiring unimplemented CFG, calls, or i32
        # semantics must never enter the experimental emitter.
        unsupported=[
            ('fn main()->i32{ret 7;}','i32 semantics'),
            ('fn main()->i64{var x:i64=3;if x>0{x=x+2;}ret x;}','source branches'),
            ('fn other(n:i64)->i64{ret n+1;}fn main()->i64{ret other(7);}','calls'),
        ]
        for k,(src,reason) in enumerate(unsupported):
            f=path/f'unsupported{k}.kru';out=path/f'unsupported{k}.ir';f.write_text(src)
            q=run((KRU,'emit-ir32',f,out))
            check(q.returncode==0,('unsupported IR source export failed',reason,q.stderr))
            reject(out.read_bytes(),reason)
        # Targeted malformed fields, reserved bits, source/definition provenance,
        # truncation and true 32-bit index overflow.
        reject(b'', 'empty')
        reject(raw[:-1], 'truncated trailer')
        reject(raw+b'X', 'trailing bytes')
        reject(raw+b'\0'*65536,'oversize input')
        for offset in (0,8,16,20,24,28,32+2,32+4,32+8,32+12,32+20*6+4):
            bad=bytearray(raw);bad[offset]^=0x80
            reject(bytes(bad),f'corrupt header/record at {offset}')
        random_accept=0
        for i in range(500):
            bad=bytearray(raw2)
            for _ in range(rng.randint(1,3)):
                index=rng.randrange(len(bad));bad[index]^=1<<rng.randrange(8)
            q=run((BRIDGE,),bytes(bad))
            check(q.returncode in (0,64) and (q.returncode==0 or not q.stdout),
                  ('mutated IR crashed or emitted partial output',i,q.returncode,len(q.stdout)))
            if q.returncode==0:
                random_accept+=1
                check(q.stdout.startswith(b'KCFG284!'),('accepted mutation not a typed packet',i))
        # Read-only, deterministic native packet generation and no dependency
        # on Python for compiler execution.
        q=run((BRIDGE,),raw)
        check(q.returncode==0 and q.stdout==packet, 'nondeterministic translation')
        print(f'R288 source-derived Machine SSA: {CHECKS} assertions passed; {test} randomized source programs; {random_accept} structurally valid mutations')

if __name__=='__main__':main()
