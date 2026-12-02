#!/usr/bin/env python3
"""R291 independent source-level, native-ELF and packet regression (offline only)."""
import random
import struct
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TOOL = ROOT/'tools/experimental/r291'
GEN = (TOOL/'CURRENT').read_text().strip()
assert len(GEN)==24 and all(c in '0123456789abcdef' for c in GEN)
BRIDGE = TOOL/'generations'/GEN/'bridge'
EMITTER = TOOL/'generations'/GEN/'emitter'
OLD_GEN = (ROOT/'tools/experimental/r290/CURRENT').read_text().strip()
OLD_BRIDGE = ROOT/'tools/experimental/r290/generations'/OLD_GEN/'bridge'
OLD_EMITTER = ROOT/'tools/experimental/r290/generations'/OLD_GEN/'emitter'
checks = 0

def run(argv, data=b'', expected=0):
    global checks
    p = subprocess.run([str(x) for x in argv],input=data,capture_output=True,timeout=4)
    assert p.returncode == expected, (argv, p.returncode, expected, p.stderr[:400])
    checks += 1
    return p.stdout

def executable_result(p, data, result):
    global checks
    ret=run([p],data)
    assert len(ret)==8 and int.from_bytes(ret,'little') == result, (p,data,ret,result)
    checks += 1

def cmp(a,b,op):
    return {'>':a>b,'<':a<b,'==':a==b,'!=':a!=b,'>=':a>=b,'<=':a<=b}[op]

with tempfile.TemporaryDirectory(prefix='kru-r291-test-') as d:
    d=Path(d)
    rng=random.Random(2912026)
    operators=['>','<','==','!=','>=','<=']
    cases=[(None,None),(0,None),(255,None),
           (0,0),(1,1),(255,255),(0,255),(255,0),(3,2),(2,3)]
    for i in range(120):
        op=operators[i%6]
        swapped=i%2==1
        use_inline=i%10==0
        one_arm=i%7==0
        base=rng.randrange(0,80)
        dt=rng.randrange(1,30)
        df=rng.randrange(31,60)
        if use_inline:
            lhs='getc()'; rhs='getc()'
            # Both source read sites remain distinct in IR32.
            prelude=''
            swapped=False
        else:
            lhs,rhs=('b','a') if swapped else ('a','b')
            prelude='let a:i32=getc();let b:i32=getc();'
        if one_arm:
            body=(f'fn main()->i64{{var v:i64={base};{prelude}'
                  f'if {lhs}{op}{rhs}{{v=v+{dt};}}ret v;}}')
        else:
            body=(f'fn main()->i64{{var v:i64={base};{prelude}'
                  f'if {lhs}{op}{rhs}{{v=v+{dt};}}'
                  f'else{{v=v+{df};}}ret v;}}')
        source=d/f'source{i}.kru';source.write_text(body)
        ir=d/f'source{i}.ir32'
        run([ROOT/'kru','emit-ir32',source,ir])
        packet=run([BRIDGE],ir.read_bytes())
        assert packet[:8]==b'KCFG284!' and struct.unpack_from('<I',packet,8)[0]==4
        checks+=1
        elfraw=run([EMITTER],packet)
        elf=d/f'source{i}.elf';elf.write_bytes(elfraw);elf.chmod(0o700)
        mature=d/f'mature{i}';run([ROOT/'kru','wide-native',source,mature])
        subset=cases if i%5==0 else [cases[j] for j in (0,1,2,3,4,5,6,7)]
        for v1,v2 in subset:
            data=bytes([v for v in (v1,v2) if v is not None])
            # EOF on the first read necessarily means EOF on the second.
            a=-1 if v1 is None else v1
            b=-1 if v2 is None else v2
            # When the first byte is absent, the second getc also returns EOF.
            if v1 is None:b=-1
            # With one byte, the second read sees EOF regardless of intent.
            if v1 is not None and v2 is None:b=-1
            if use_inline:
                lhs_val,rhs_val=a,b
            else:
                lhs_val,rhs_val=(b,a) if swapped else (a,b)
            condition=cmp(lhs_val,rhs_val,op)
            expected=base+(dt if condition else (0 if one_arm else df))
            executable_result(elf,data,expected)
            native=subprocess.run([str(mature)],input=data,capture_output=True,timeout=4)
            assert native.returncode==expected,(body,data,native.returncode,expected)
            checks+=1
    # Verify older format versions and code emission are *byte identical*.
    for fixture in (ROOT/'tests/r290/runtime_gt.kru',ROOT/'tests/r290/runtime_lt.kru',
                    ROOT/'tests/r289/branch_true.kru',ROOT/'tests/r289/branch_false.kru'):
        ir=d/f'{fixture.stem}.old.ir32'
        run([ROOT/'kru','emit-ir32',fixture,ir])
        old=run([OLD_BRIDGE],ir.read_bytes())
        new=run([BRIDGE],ir.read_bytes())
        assert old==new;checks+=1
        assert run([OLD_EMITTER],old)==run([EMITTER],new);checks+=1
    # Malformed packet tests must reject with zero output, no partial ELF.
    packet=run([BRIDGE],(d/'source1.ir32').read_bytes())
    assert struct.unpack_from('<I',packet,8)[0]==4
    cases_bad=[(8,0),(8,5),(40,0),(44,0),(40,8195),(44,8195),
               (48,0),(48,14),(52,2),(52,0xffffffff)]
    for offset,value in cases_bad:
        raw=bytearray(packet);struct.pack_into('<I',raw,offset,value)
        p=subprocess.run([str(EMITTER)],input=raw,capture_output=True,timeout=3)
        assert p.returncode==64 and p.stdout==b'',(offset,value,p.returncode,len(p.stdout))
        checks+=1
    raw=bytearray(packet);struct.pack_into('<I',raw,44,struct.unpack_from('<I',raw,40)[0])
    p=subprocess.run([str(EMITTER)],input=raw,capture_output=True,timeout=3)
    assert p.returncode==64 and p.stdout==b'';checks+=1
    for n in (0,1,8,16,24,40,55,56,len(packet)-1):
        p=subprocess.run([str(EMITTER)],input=packet[:n],capture_output=True,timeout=3)
        assert p.returncode==64 and p.stdout==b'';checks+=1
    negative=(
      # Unsupported effects / expressions must never disappear.
      'fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();let c:i32=getc();if a>b{v=v+5;}else{v=v+8;}ret v;}',
      'fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();if a>0{v=v+5;}else{v=v+8;}ret v;}',
      'fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();if a+1>b{v=v+5;}else{v=v+8;}ret v;}',
    )
    for i,body in enumerate(negative):
        src=d/f'negative{i}.kru';ir=d/f'negative{i}.ir32';src.write_text(body)
        run([ROOT/'kru','emit-ir32',src,ir])
        p=subprocess.run([str(BRIDGE)],input=ir.read_bytes(),capture_output=True,timeout=3)
        assert p.returncode==64 and p.stdout==b'',(body,p.returncode,len(p.stdout))
        checks+=1
print(f'R291 dual runtime-input SSA differential: {checks} assertions passed')
